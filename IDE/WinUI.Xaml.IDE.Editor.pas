{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE.Editor;

// Expert WinUI for Delphi : éditeur XAML de l'onglet Conception. Monaco (l'éditeur de VS Code)
// dans un TEdgeBrowser (WebView2, composant VCL de Delphi), sous ou à côté de l'aperçu.
//  - Il travaille sur le tampon du .xaml de l'IDE : la frappe y est écrite (une
//    modification annulable, après une courte pause), Ctrl+S l'enregistre, et une
//    modification faite ailleurs (éditeur Delphi, inspecteur) revient dans Monaco.
//    Synchronisation versionnée (WinUI.Xaml.Ipc) : le volet (tampon) fait foi, Monaco
//    suit ; une frappe pas encore écrite dans le tampon n'est jamais écrasée, et une
//    frappe fondée sur un texte dépassé est fusionnée avec le tampon.
//  - Complétion : celle de l'éditeur Delphi (WinUI.Xaml.CodeGen.XamlCompletionItems).
//  - Curseur -> élément sélectionné dans l'aperçu ; clic dans l'aperçu -> balise
//    sélectionnée ici ; erreurs de chargement soulignées.
// Pourquoi dans l'IDE : le WebView2 de WinUI échoue dans l'aperçu incrusté (fenêtre
// enfant d'un autre processus) ; ici, c'est un contrôle VCL ordinaire.
// Fichiers (copiés par build-ide.bat à côté du paquet) : Monaco\editor.html,
// WinUIForDelphiWebView2\WebView2Loader.dll (de l'architecture de l'IDE).

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Controls, Vcl.ExtCtrls, Vcl.StdCtrls, Vcl.Edge,
  WinUI.Xaml.Ipc;

type
  TXamlCodePane = class(TPanel)
  private
    FEdge: TEdgeBrowser;
    FMessage: TLabel;
    FReady: Boolean;
    FPending: TStringList;     // scripts en attente du chargement de Monaco
    FFile: string;             // .xaml édité
    FText: string;             // dernier texte de Monaco
    FTextVersion: Cardinal;    // sa version (frappe de Monaco), 0 : aucune
    FTextBase: Cardinal;       // version du volet sur laquelle il se fonde
    FSync: TXamlSyncAuthority; // versions des textes envoyés à Monaco
    FTimer: TTimer;            // pause de frappe avant l'écriture dans le tampon
    FKeyAlt: Boolean;          // touche F12 en attente (QueuedKey) : avec Alt
    FCheckTimer: TTimer;       // diagnostics (x:Name en double, champs sans élément)
    FChecked: string;          // XAML + code-behind des derniers diagnostics
    FDiagnostics: string;      // derniers diagnostics envoyés (JSON)
    procedure CheckTick(Sender: TObject);
    procedure QueuedSync;
    procedure QueuedKey;
    procedure Script(const AJs: string);
    /// Texte du tampon envoyé à Monaco, versionné (AForce : autre fichier)
    procedure SendText(const AText: string; AForce: Boolean);
    procedure EdgeCreated(Sender: TCustomEdgeBrowser; AResult: HResult);
    procedure EdgeMessage(Sender: TCustomEdgeBrowser; Args: TWebMessageReceivedEventArgs);
    procedure HandleMessage(Args: TWebMessageReceivedEventArgs);
    procedure FlushEdit(Sender: TObject);
    procedure Fail(const AText: string);
    procedure HandleKey(AAlt: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Fichier .xaml à éditer, avec le texte de son tampon
    procedure Load(const AXamlFile, AText: string);
    /// Texte du .xaml changé dans l'IDE (autre éditeur, inspecteur, écriture de la
    /// frappe) : envoyé à Monaco, qui le refuse s'il a une frappe plus récente
    procedure ExternalText(const AFile, AText: string);
    /// Balise de l'élément sélectionné dans l'aperçu
    procedure Reveal(ALine1, ACol1, ALine2, ACol2: Integer);
    /// Erreur de chargement soulignée (ALine = 0 : aucune)
    procedure SetError(ALine, ACol: Integer; const AMessage: string);
    procedure FocusEditor;
    property XamlFile: string read FFile;
  end;

var
  /// Volet de l'onglet Conception affiché (nil : aucun)
  GActiveCodePane: TXamlCodePane;

implementation

uses
  System.IOUtils, System.JSON, System.StrUtils, Winapi.ActiveX, Winapi.WebView2, Winapi.EdgeUtils, ToolsAPI,
  WinUI.Xaml.IDE, WinUI.Xaml.IDE.Code, WinUI.Xaml.IDE.Buffer, WinUI.Xaml.CodeGen, WinUI.Xaml.Lang;

const
  sEditorUnavailable: TXamlText = (EN: 'XAML editor unavailable: %s'; FR: 'Éditeur XAML indisponible : %s';
    DE: 'XAML-Editor nicht verfügbar: %s'; JA: 'XAML エディターを使用できません: %s');
  sNotFound: TXamlText = (EN: '%s not found'; FR: '%s introuvable'; DE: '%s nicht gefunden'; JA: '%s が見つかりません');
  sLoaderNotFound: TXamlText = (
    EN: 'WinUIForDelphiWebView2\WebView2Loader.dll not found next to the package';
    FR: 'WinUIForDelphiWebView2\WebView2Loader.dll introuvable à côté du paquet';
    DE: 'WinUIForDelphiWebView2\WebView2Loader.dll neben dem Package nicht gefunden';
    JA: 'パッケージと同じ場所に WinUIForDelphiWebView2\WebView2Loader.dll が見つかりません');
  sNoWebView2: TXamlText = (
    EN: 'WebView2 (0x%.8x): is the Edge WebView2 runtime installed?';
    FR: 'WebView2 (0x%.8x) : le runtime Edge WebView2 est-il installé ?';
    DE: 'WebView2 (0x%.8x): ist die Edge WebView2-Laufzeitumgebung installiert?';
    JA: 'WebView2 (0x%.8x): Edge WebView2 ランタイムはインストールされていますか?');

var
  GLoaderLoaded: Boolean;
  // volets vivants : un rappel de WebView2 arrivé après la destruction d'un volet l'ignore
  GPanes: TList;

// (fusion de la frappe avec le tampon : XamlMergeEdit, via TXamlSyncAuthority.Resolve)

function PackageDir: string;
begin
  Result := ExtractFilePath(GetModuleName(HInstance));
end;

// WebView2Loader.dll de l'architecture de l'IDE, chargée par son chemin : Vcl.Edge la
// demande ensuite par son nom et trouve celle-ci
function LoadLoader: Boolean;
begin
  if not GLoaderLoaded then
  begin
    var Dll := TPath.Combine(PackageDir, 'WinUIForDelphiWebView2\WebView2Loader.dll');
    GLoaderLoaded := TFile.Exists(Dll) and (LoadLibrary(PChar(Dll)) <> 0);
  end;
  Result := GLoaderLoaded;
end;

function JsonStr(const S: string): string;
begin
  var J := TJSONString.Create(S);
  try
    Result := J.ToJSON;
  finally
    J.Free;
  end;
end;

{ TXamlCodePane }

constructor TXamlCodePane.Create(AOwner: TComponent);
begin
  inherited;
  BevelOuter := bvNone;
  Caption := '';
  FPending := TStringList.Create;
  FSync := TXamlSyncAuthority.Create;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := 250;
  FTimer.OnTimer := FlushEdit;
  // le code-behind peut changer sans le XAML (champ retiré) : relu régulièrement
  FCheckTimer := TTimer.Create(Self);
  FCheckTimer.Interval := 700;
  FCheckTimer.OnTimer := CheckTick;
  if GPanes = nil then
    GPanes := TList.Create;
  GPanes.Add(Self);
end;

destructor TXamlCodePane.Destroy;
begin
  // F12 en attente : ne doit pas s'exécuter sur un volet détruit
  TThread.RemoveQueuedEvents(QueuedKey);
  TThread.RemoveQueuedEvents(QueuedSync);
  if GPanes <> nil then
    GPanes.Remove(Self);
  if GActiveCodePane = Self then
    GActiveCodePane := nil;
  FPending.Free;
  FSync.Free;
  inherited;
end;

procedure TXamlCodePane.Fail(const AText: string);
begin
  if FMessage = nil then
  begin
    FMessage := TLabel.Create(Self);
    FMessage.Parent := Self;
    FMessage.Align := alClient;
    FMessage.WordWrap := True;
    FMessage.AlignWithMargins := True;
  end;
  FMessage.Caption := Format(XT(sEditorUnavailable), [AText]);
end;

procedure TXamlCodePane.Load(const AXamlFile, AText: string);
begin
  var OtherFile := not SameText(AXamlFile, FFile);
  // autre fichier : la frappe en attente de l'ancien est abandonnée (comme avant)
  if OtherFile then
    FTimer.Enabled := False;
  FFile := AXamlFile;
  GActiveCodePane := Self;
  if FEdge = nil then
  begin
    var Page := TPath.Combine(PackageDir, 'Monaco\editor.html');
    if not TFile.Exists(Page) then
    begin
      Fail(Format(XT(sNotFound), [Page]));
      Exit;
    end;
    if not LoadLoader then
    begin
      Fail(XT(sLoaderNotFound));
      Exit;
    end;
    FEdge := TEdgeBrowser.Create(Self);
    FEdge.Parent := Self;
    FEdge.Align := alClient;
    FEdge.UserDataFolder := TPath.Combine(TPath.GetCachePath, 'WinUIForDelphi\IDEWebView2');
    FEdge.OnCreateWebViewCompleted := EdgeCreated;
    FEdge.OnWebMessageReceived := EdgeMessage;
    // langue de l'IDE pour les menus de Monaco
    FEdge.Navigate('file:///' + Page.Replace('\', '/').Replace(' ', '%20') + '?lang=' +
      XamlLanguageCode(XamlLanguage).ToLower);
  end;
  // même fichier (onglet de nouveau affiché) : une frappe en attente sera fusionnée
  SendText(AText, OtherFile);
end;

procedure TXamlCodePane.SendText(const AText: string; AForce: Boolean);
var
  Ack: Cardinal;
begin
  // déjà envoyé, et Monaco n'attend pas d'accusé : rien de nouveau
  if not AForce and not FSync.AckPending and FSync.IsLastSent(FFile, AText) then
    Exit;
  var Version := FSync.Outgoing(FFile, AText, Ack);
  // texte supposé de Monaco, sauf s'il a une frappe pas encore traitée (il le refusera)
  if AForce or (FTextVersion <= FSync.PeerVersion) then
    FText := AText;
  Script(Format('xk.setText(%s,%u,%u,%s)', [JsonStr(AText), Version, Ack, IfThen(AForce, 'true', 'false')]));
end;

procedure TXamlCodePane.EdgeCreated(Sender: TCustomEdgeBrowser; AResult: HResult);
begin
  if Failed(AResult) then
    Fail(Format(XT(sNoWebView2), [Cardinal(AResult)]))
  else
  begin
    // F12 est le raccourci de l'IDE (code-behind), pas celui des outils de développement
    FEdge.SettingsInterface.Set_AreDevToolsEnabled(0);
    // F12 / Alt+F12 pris avant le navigateur et la page (raccourcis du contrôleur)
    var Token: EventRegistrationToken;
    FEdge.ControllerInterface.add_AcceleratorKeyPressed(
      Callback<ICoreWebView2, ICoreWebView2AcceleratorKeyPressedEventArgs>.CreateAs<ICoreWebView2AcceleratorKeyPressedEventHandler>(
        function(const Sender: ICoreWebView2; const Args: ICoreWebView2AcceleratorKeyPressedEventArgs): HResult stdcall
        var
          Kind: COREWEBVIEW2_KEY_EVENT_KIND;
          Key: SYSUINT;
        begin
          Result := S_OK;
          // rappel COM : aucune exception ne doit en sortir ; volet détruit : ignoré
          try
            if (GPanes = nil) or (GPanes.IndexOf(Self) < 0) then
              Exit;
            if Succeeded(Args.Get_KeyEventKind(Kind)) and Succeeded(Args.Get_VirtualKey(Key)) and (Key = VK_F12) then
            begin
              Args.Set_Handled(1);
              if (Kind = COREWEBVIEW2_KEY_EVENT_KIND_KEY_DOWN) or (Kind = COREWEBVIEW2_KEY_EVENT_KIND_SYSTEM_KEY_DOWN) then
              begin
                // méthode (pas une closure) : retirée de la file par le destructeur
                FKeyAlt := Kind = COREWEBVIEW2_KEY_EVENT_KIND_SYSTEM_KEY_DOWN;
                TThread.RemoveQueuedEvents(QueuedKey);
                TThread.ForceQueue(nil, QueuedKey);
              end;
            end;
          except
            // ne jamais gêner l'IDE
          end;
        end), Token);
  end;
end;

// Avant « ready » (Monaco en chargement), les appels attendent ; seul le dernier
// texte compte
procedure TXamlCodePane.Script(const AJs: string);
begin
  if not FReady or (FEdge = nil) then
  begin
    if AJs.StartsWith('xk.setText(') then
      for var I := FPending.Count - 1 downto 0 do
        if FPending[I].StartsWith('xk.setText(') then
          FPending.Delete(I);
    FPending.Add(AJs);
    Exit;
  end;
  FEdge.ExecuteScript(AJs);
end;

procedure TXamlCodePane.ExternalText(const AFile, AText: string);
begin
  // pendant la frappe (pause en cours), l'accusé porté par ce texte est antérieur à la
  // frappe : Monaco le refuse, FlushEdit fusionnera ensuite
  if SameText(AFile, FFile) then
    SendText(AText, False);
end;

procedure TXamlCodePane.Reveal(ALine1, ACol1, ALine2, ACol2: Integer);
begin
  Script(Format('xk.reveal(%d,%d,%d,%d)', [ALine1, ACol1, ALine2, ACol2]));
end;

procedure TXamlCodePane.SetError(ALine, ACol: Integer; const AMessage: string);
begin
  if ALine <= 0 then
    Script('xk.setErrors([])')
  else
    Script(Format('xk.setErrors([{line:%d,col:%d,message:%s}])', [ALine, ACol, JsonStr(AMessage)]));
end;

// Diagnostics du XAML affiché, avec le code-behind (tampon s'il est ouvert) ; envoyés
// à Monaco seulement s'ils changent
procedure TXamlCodePane.CheckTick(Sender: TObject);
begin
  if not FReady or (FFile = '') or not Showing then
    Exit;
  try
    var Pas := '';
    var PasFile := ChangeFileExt(FFile, '.pas');
    if (XamlFindSourceEditor(PasFile) <> nil) or TFile.Exists(PasFile) then
      Pas := XamlBufferText(PasFile);
    var Key := FText + #0 + Pas;
    if Key = FChecked then
      Exit;
    FChecked := Key;
    var Json := XamlDiagnosticsJson(XamlDiagnostics(FText, Pas));
    if Json = FDiagnostics then
      Exit;
    FDiagnostics := Json;
    Script('xk.setDiagnostics(' + Json + ')');
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

procedure TXamlCodePane.FocusEditor;
begin
  if FEdge <> nil then
  begin
    if FEdge.CanFocus then
      FEdge.SetFocus;
    Script('xk.focus()');
  end;
end;

// Pause de frappe écoulée : le tampon du .xaml prend la frappe de Monaco. Si le tampon
// a changé depuis le texte dont elle part (inspecteur, autre éditeur, aperçu), seule la
// frappe y est reportée ; si les deux se chevauchent, le tampon gagne. Monaco reçoit
// toujours la réponse (accusé, avec le texte du tampon)
procedure TXamlCodePane.FlushEdit(Sender: TObject);
begin
  FTimer.Enabled := False;
  if FFile = '' then
    Exit;
  try
    var Editor := XamlFindSourceEditor(FFile, True);
    if Editor = nil then
      Exit;
    var Current := XamlReaderText(Editor.CreateReader);
    var Text := Current;
    if FTextVersion > 0 then
      Text := FSync.Resolve(FTextVersion, FTextBase, FFile, FText, Current);
    // écrit dans le tampon : l'IDE renvoie le texte (XamlPreviewShowText -> ExternalText)
    if XamlNormEol(Text) <> XamlNormEol(Current) then
      XamlApplyText(FFile, Text);
    // accusé pas encore envoyé (rien d'écrit, ou volet inactif) : texte du tampon
    if FSync.AckPending then
      SendText(XamlReaderText(Editor.CreateReader), False);
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

// « Synchroniser le code XAML » du menu contextuel : la frappe en attente d'abord,
// puis comme le menu Voir
procedure TXamlCodePane.QueuedSync;
begin
  try
    FlushEdit(nil);
    if FFile <> '' then
      SyncXamlCode(FFile, ChangeFileExt(FFile, '.pas'), False);
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

// F12 relayé par WebView2 (hors de son rappel)
procedure TXamlCodePane.QueuedKey;
begin
  try
    HandleKey(FKeyAlt);
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

// F12 : onglet Code de l'unité ; Alt+F12 : le .xaml dans l'éditeur Delphi
procedure TXamlCodePane.HandleKey(AAlt: Boolean);
begin
  FlushEdit(nil);
  if FFile = '' then
    Exit;
  if AAlt then
    (BorlandIDEServices as IOTAActionServices).OpenFile(FFile)
  else
    ShowXamlCode(ChangeFileExt(FFile, '.pas'));
end;

function CompletionReply(const AFile, ABefore, AAfter: string): string;
const
  Kinds: array[TXamlItemKind] of string = ('tag', 'property', 'event', 'attached', 'value', 'directive', 'handler',
    'markup', 'resource');
begin
  var Pas := '';
  var PasFile := ChangeFileExt(AFile, '.pas');
  try
    if (XamlFindSourceEditor(PasFile) <> nil) or TFile.Exists(PasFile) then
      Pas := XamlBufferText(PasFile);
  except
  end;
  var Prefix: string;
  var Items := XamlCompletionItems(ABefore, AAfter, Pas, AFile, Prefix);
  var List := TJSONArray.Create;
  try
    for var I in Items do
      List.AddElement(TJSONObject.Create.AddPair('t', I.Text).AddPair('d', I.Detail).AddPair('i', I.Insert)
        .AddPair('c', TJSONNumber.Create(I.CaretBack)).AddPair('k', Kinds[I.Kind]));
    Result := JsonStr(Prefix) + ',' + List.ToJSON;
  finally
    List.Free;
  end;
end;

procedure TXamlCodePane.EdgeMessage(Sender: TCustomEdgeBrowser; Args: TWebMessageReceivedEventArgs);
begin
  // rappel de WebView2 : aucune exception ne remonte dans l'IDE
  try
    HandleMessage(Args);
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

procedure TXamlCodePane.HandleMessage(Args: TWebMessageReceivedEventArgs);
var
  Raw: PWideChar;
begin
  if Failed(Args.ArgsInterface.Get_WebMessageAsJson(Raw)) then
    Exit;
  var Json := string(Raw);
  CoTaskMemFree(Raw);
  var Value := TJSONObject.ParseJSONValue(Json);
  try
    if not (Value is TJSONObject) then
      Exit;
    var Msg := TJSONObject(Value);
    var Kind := Msg.GetValue<string>('type', '');
    if Kind = 'ready' then
    begin
      FReady := True;
      for var S in FPending do
        FEdge.ExecuteScript(S);
      FPending.Clear;
      // commandes de l'IDE en tête du menu contextuel de Monaco
      Script('xk.setActions([{id:"sync",label:' + JsonStr(XamlSyncCaption) + '}])');
    end
    else if Kind = 'action' then
    begin
      // Synchroniser le code XAML : hors du rappel de WebView2 (dialogue possible)
      if Msg.GetValue<string>('id', '') = 'sync' then
      begin
        TThread.RemoveQueuedEvents(QueuedSync);
        TThread.ForceQueue(nil, QueuedSync);
      end;
    end
    else if Kind = 'text' then
    begin
      FText := Msg.GetValue<string>('text', '');
      FTextVersion := Cardinal(Msg.GetValue<Int64>('ver', 0));
      FTextBase := Cardinal(Msg.GetValue<Int64>('base', 0));
      // pause de frappe : limite les écritures dans le tampon (pas un filtre d'écho)
      FTimer.Enabled := False;
      FTimer.Interval := XamlTypingPause;
      FTimer.Enabled := True;
    end
    else if Kind = 'caret' then
    begin
      if FTimer.Enabled then
        FlushEdit(nil);
      XamlPreviewSend(COPYDATA_CARET, Format('%d;%d', [Msg.GetValue<Integer>('line', 0),
        Msg.GetValue<Integer>('col', 0)]));
      XamlOutlineCaret(Msg.GetValue<Integer>('line', 0), Msg.GetValue<Integer>('col', 0));
    end
    else if Kind = 'save' then
    begin
      FlushEdit(nil);
      var Module := (BorlandIDEServices as IOTAModuleServices).FindModule(FFile);
      if Module <> nil then
        Module.Save(False, True);
    end
    else if Kind = 'key' then
    begin
      HandleKey(Msg.GetValue<Boolean>('alt', False));
    end
    else if Kind = 'complete' then
      Script(Format('xk.completion(%d,%s)', [Msg.GetValue<Integer>('id', 0),
        CompletionReply(FFile, Msg.GetValue<string>('before', ''), Msg.GetValue<string>('after', ''))]));
  finally
    Value.Free;
  end;
end;

initialization

finalization
  FreeAndNil(GPanes);

end.
