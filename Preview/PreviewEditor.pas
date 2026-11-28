{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit PreviewEditor;

// Éditeur XAML de l'aperçu : Monaco (l'éditeur de VS Code) dans un WebView2, le
// contrôle web natif de WinUI. Page Monaco\editor.html (+ winuixaml.js), chargée depuis
// le disque. Échanges :
//  - vers la page : ExecuteScriptAsync('xk.…(…)') ;
//  - depuis la page : postMessage -> événement WebMessageReceived du WebView2.
// Texte synchronisé par versions (WinUI.Xaml.Ipc) : l'hôte fait foi, la page suit ;
// une frappe pas encore traitée par l'hôte n'est jamais écrasée par un texte de l'hôte.
// Le WebView2 a besoin de Microsoft.Web.WebView2.Core.dll et WebView2Loader.dll, cherchées
// à côté de l'exe, puis dans ..\..\Redist\x86 (sources).

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.IOUtils, System.JSON, Winapi.WinRT,
  System.Win.WinRT, Winapi.CommonTypes, Winapi.Foundation, Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.Xaml.Ipc;

type
  TXamlEditor = class
  private
    FView: IWebView2;
    FElement: IUIElement;
    FReady: Boolean;
    FText: string;            // dernier texte connu de l'éditeur
    FTextVersion: Cardinal;   // version de la page de ce texte (frappe), 0 : venu de l'hôte
    FTextBase: Cardinal;      // version de l'hôte sur laquelle il se fonde
    FSync: TXamlSyncAuthority;
    FPendingScripts: TStringList;
    FOnText: TProc<string>;
    FOnCaret: TProc<Integer, Integer>;
    FOnSave: TProc;
    FOnKey: TProc<Boolean>;
    FOnComplete: TFunc<string, string, string>;   // avant, après -> JSON (prefix, items)
    procedure Script(const AJs: string);
    procedure Handle(const AMessage: TJSONObject);
  public
    /// Crée l'éditeur dans AHost ; False (AError) si WebView2 ou Monaco manque
    constructor Create(const AHost: IBorder);
    destructor Destroy; override;
    /// Texte de l'hôte (IDE, fichier, conception), versionné : la page le refuse si elle
    /// a une frappe plus récente ; seule la partie changée est remplacée. Sans effet si
    /// c'est déjà le dernier texte envoyé et qu'aucun accusé n'est dû
    procedure SetText(const AText: string);
    /// Dernière frappe reçue confrontée au texte actuel de l'hôte ACurrent (modifié
    /// entre-temps ?) : texte à garder (frappe, fusion, ou ACurrent si elles se
    /// chevauchent). L'hôte répond ensuite par SetText (accusé)
    function ResolveTyping(const ACurrent: string): string;
    /// Sélectionne et montre une plage (balise de l'élément sélectionné)
    procedure Reveal(ALine1, ACol1, ALine2, ACol2: Integer);
    /// Erreur à souligner (ALine = 0 : aucune)
    procedure SetError(ALine, ACol: Integer; const AMessage: string);
    /// Diagnostics (x:Name en double, champs sans élément) : JSON de XamlDiagnosticsJson
    procedure SetDiagnostics(const AJson: string);
    procedure SetTheme(ADark: Boolean);
    /// Script quelconque (tests)
    procedure RunScript(const AJs: string);
    /// Événement WebMessageReceived du WebView2 (relié par XamlAddHandler)
    procedure MessageReceived(Sender: IInspectable; Args: IInspectable);
    property Text: string read FText;
    property Element: IUIElement read FElement;
    property OnText: TProc<string> read FOnText write FOnText;
    property OnCaret: TProc<Integer, Integer> read FOnCaret write FOnCaret;
    property OnSave: TProc read FOnSave write FOnSave;
    /// F12 (False) ou Alt+F12 (True) dans l'éditeur
    property OnKey: TProc<Boolean> read FOnKey write FOnKey;
    property OnComplete: TFunc<string, string, string> read FOnComplete write FOnComplete;
  end;

/// Dossier de Monaco (editor.html), vide s'il est introuvable
function MonacoFolder: string;

/// Charge les DLL du SDK WebView2 ; message d'erreur, vide si tout va bien
function LoadWebView2: string;

implementation

uses
  WinUI.Xaml.Runtime, WinUI.Xaml.Lang;

const
  sNotFound: TXamlText = (EN: '%s not found'; FR: '%s introuvable'; DE: '%s nicht gefunden'; JA: '%s が見つかりません');
  sNoMonaco: TXamlText = (EN: 'Monaco folder not found (editor.html)'; FR: 'dossier Monaco introuvable (editor.html)';
    DE: 'Monaco-Ordner nicht gefunden (editor.html)'; JA: 'Monaco フォルダーが見つかりません (editor.html)');
  sEditorUnavailable: TXamlText = (EN: 'XAML editor unavailable: %s'; FR: 'Éditeur XAML indisponible : %s';
    DE: 'XAML-Editor nicht verfügbar: %s'; JA: 'XAML エディターを使用できません: %s');

type
  // Microsoft.Web.WebView2.Core.ICoreWebView2WebMessageReceivedEventArgs (relevé dans
  // Microsoft.Web.WebView2.Core.winmd 1.0.3179.45)
  ICoreWebView2WebMessageReceivedEventArgs = interface(IInspectable)
  ['{EB066159-B725-5D5B-ADC8-F5D7B9290304}']
    function get_Source: HSTRING; safecall;
    function get_WebMessageAsJson: HSTRING; safecall;
    function TryGetWebMessageAsString: HSTRING; safecall;
  end;

  // Début de ICoreWebView2 et de ICoreWebView2Settings (même métadonnée) : outils de
  // développement coupés, F12 étant le raccourci de l'IDE (code-behind)
  ICoreWebView2Settings = interface(IInspectable)
  ['{003B325E-74CD-52DD-8024-EBB8BE38E48E}']
    function get_IsScriptEnabled: Boolean; safecall;
    procedure put_IsScriptEnabled(value: Boolean); safecall;
    function get_IsWebMessageEnabled: Boolean; safecall;
    procedure put_IsWebMessageEnabled(value: Boolean); safecall;
    function get_AreDefaultScriptDialogsEnabled: Boolean; safecall;
    procedure put_AreDefaultScriptDialogsEnabled(value: Boolean); safecall;
    function get_IsStatusBarEnabled: Boolean; safecall;
    procedure put_IsStatusBarEnabled(value: Boolean); safecall;
    function get_AreDevToolsEnabled: Boolean; safecall;
    procedure put_AreDevToolsEnabled(value: Boolean); safecall;
  end;

  ICoreWebView2 = interface(IInspectable)
  ['{3A3F559A-E5E9-5338-BB67-4EB0504A4F14}']
    function get_Settings: ICoreWebView2Settings; safecall;
  end;

var
  GWebView2Error: string;
  GWebView2Loaded: Boolean;

function MonacoFolder: string;
begin
  // à côté de l'exe (paquet installé), sinon Preview\Monaco (exe dans Preview\Win32)
  var Exe := ExtractFilePath(ParamStr(0));
  for var Dir in [TPath.Combine(Exe, 'Monaco'), TPath.GetFullPath(TPath.Combine(Exe, '..\Monaco'))] do
    if TFile.Exists(TPath.Combine(Dir, 'editor.html')) then
      Exit(Dir);
  Result := '';
end;

function LoadWebView2: string;
begin
  if GWebView2Loaded then
    Exit(GWebView2Error);
  GWebView2Loaded := True;
  GWebView2Error := Format(XT(sNotFound), ['Microsoft.Web.WebView2.Core.dll']);
  for var Dir in [ExtractFilePath(ParamStr(0)),
    TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), '..\..\Redist\x86'))] do
    if TFile.Exists(TPath.Combine(Dir, 'Microsoft.Web.WebView2.Core.dll')) then
    begin
      // chargées une fois, elles sont trouvées par leur nom (activation WinRT)
      if (LoadLibrary(PChar(TPath.Combine(Dir, 'WebView2Loader.dll'))) = 0) or
        (LoadLibrary(PChar(TPath.Combine(Dir, 'Microsoft.Web.WebView2.Core.dll'))) = 0) then
        GWebView2Error := SysErrorMessage(GetLastError)
      else
        GWebView2Error := '';
      Break;
    end;
  // données du navigateur hors du dossier de l'exe (souvent celui des paquets)
  if GWebView2Error = '' then
  begin
    var Data := TPath.Combine(TPath.GetCachePath, 'WinUIForDelphi\PreviewWebView2');
    ForceDirectories(Data);
    SetEnvironmentVariable('WEBVIEW2_USER_DATA_FOLDER', PChar(Data));
  end;
  Result := GWebView2Error;
end;

function FileUrl(const APath: string): string;
begin
  Result := 'file:///' + APath.Replace('\', '/').Replace(' ', '%20');
end;

{ TXamlEditor }

constructor TXamlEditor.Create(const AHost: IBorder);
begin
  inherited Create;
  FPendingScripts := TStringList.Create;
  FSync := TXamlSyncAuthority.Create;
  var Err := LoadWebView2;
  var Dir := MonacoFolder;
  if Err = '' then
  begin
    if Dir = '' then
      Err := XT(sNoMonaco);
  end;
  if Err <> '' then
  begin
    var Msg := WUILoadXaml(Format('<TextBlock %s Margin="12" TextWrapping="Wrap" ' +
      'Text="%s"/>', [WUI_XMLNS, WUIXmlEscape(Format(XT(sEditorUnavailable), [Err]))])) as IUIElement;
    AHost.Child := Msg;
    FElement := Msg;
    Exit;
  end;
  FElement := WUILoadXaml('<WebView2 ' + WUI_XMLNS + '/>') as IUIElement;
  FView := FElement as IWebView2;
  AHost.Child := FElement;
  XamlAddHandler(FView, 'WebMessageReceived', Self, 'MessageReceived');
  // langue de l'interface pour les menus de Monaco
  FView.put_Source(TUri.CreateUri(TWindowsString(FileUrl(TPath.Combine(Dir, 'editor.html')) + '?lang=' +
    XamlLanguageCode(XamlLanguage).ToLower)));
end;

destructor TXamlEditor.Destroy;
begin
  FPendingScripts.Free;
  FSync.Free;
  inherited;
end;

// Avant « ready » (Monaco en chargement), les appels attendent
procedure TXamlEditor.Script(const AJs: string);
begin
  if FView = nil then
    Exit;
  if not FReady then
  begin
    FPendingScripts.Add(AJs);
    Exit;
  end;
  FView.ExecuteScriptAsync(TWindowsString(AJs));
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

procedure TXamlEditor.SetText(const AText: string);
var
  Ack: Cardinal;
begin
  if not FSync.AckPending and FSync.IsLastSent('', AText) then
    Exit;
  var Version := FSync.Outgoing('', AText, Ack);
  // texte supposé de la page, sauf si elle a une frappe pas encore traitée (elle le
  // refusera) ; une frappe encore en route le remplacera à son arrivée
  if FTextVersion <= FSync.PeerVersion then
    FText := AText;
  // seul le dernier texte compte
  for var I := FPendingScripts.Count - 1 downto 0 do
    if FPendingScripts[I].StartsWith('xk.setText(') then
      FPendingScripts.Delete(I);
  Script(Format('xk.setText(%s,%u,%u)', [JsonStr(AText), Version, Ack]));
end;

function TXamlEditor.ResolveTyping(const ACurrent: string): string;
begin
  if FTextVersion = 0 then
    Exit(FText);   // rien de la page (ancienne page sans versions : texte repris)
  Result := FSync.Resolve(FTextVersion, FTextBase, '', FText, ACurrent);
end;

procedure TXamlEditor.Reveal(ALine1, ACol1, ALine2, ACol2: Integer);
begin
  Script(Format('xk.reveal(%d,%d,%d,%d)', [ALine1, ACol1, ALine2, ACol2]));
end;

procedure TXamlEditor.SetError(ALine, ACol: Integer; const AMessage: string);
begin
  if ALine <= 0 then
    Script('xk.setErrors([])')
  else
    Script(Format('xk.setErrors([{line:%d,col:%d,message:%s}])', [ALine, ACol, JsonStr(AMessage)]));
end;

procedure TXamlEditor.SetDiagnostics(const AJson: string);
begin
  Script('xk.setDiagnostics(' + AJson + ')');
end;

procedure TXamlEditor.RunScript(const AJs: string);
begin
  Script(AJs);
end;

procedure TXamlEditor.SetTheme(ADark: Boolean);
begin
  Script('xk.setTheme(' + BoolToStr(ADark, True).ToLower + ')');
end;

procedure TXamlEditor.MessageReceived(Sender: IInspectable; Args: IInspectable);
var
  A: ICoreWebView2WebMessageReceivedEventArgs;
begin
  if not Supports(Args, ICoreWebView2WebMessageReceivedEventArgs, A) then
    Exit;
  var Value := TJSONObject.ParseJSONValue(TWindowsString.HStringToString(A.get_WebMessageAsJson));
  try
    if Value is TJSONObject then
      Handle(TJSONObject(Value));
  finally
    Value.Free;
  end;
end;

procedure TXamlEditor.Handle(const AMessage: TJSONObject);
begin
  var Kind := AMessage.GetValue<string>('type', '');
  if Kind = 'ready' then
  begin
    FReady := True;
    // F12 n'ouvre pas les outils de développement : la page la relaie (OnKey)
    var Core: ICoreWebView2;
    if Supports(FView.CoreWebView2, ICoreWebView2, Core) then
      Core.get_Settings.put_AreDevToolsEnabled(False);
    for var S in FPendingScripts do
      FView.ExecuteScriptAsync(TWindowsString(S));
    FPendingScripts.Clear;
  end
  else if Kind = 'text' then
  begin
    FText := AMessage.GetValue<string>('text', '');
    FTextVersion := Cardinal(AMessage.GetValue<Int64>('ver', 0));
    FTextBase := Cardinal(AMessage.GetValue<Int64>('base', 0));
    if Assigned(FOnText) then
      FOnText(FText);
  end
  else if Kind = 'caret' then
  begin
    if Assigned(FOnCaret) then
      FOnCaret(AMessage.GetValue<Integer>('line', 0), AMessage.GetValue<Integer>('col', 0));
  end
  else if Kind = 'key' then
  begin
    if Assigned(FOnKey) then
      FOnKey(AMessage.GetValue<Boolean>('alt', False));
  end
  else if Kind = 'save' then
  begin
    if Assigned(FOnSave) then
      FOnSave();
  end
  else if Kind = 'complete' then
  begin
    var Id := AMessage.GetValue<Integer>('id', 0);
    var Reply := '"",[]';
    if Assigned(FOnComplete) then
      Reply := FOnComplete(AMessage.GetValue<string>('before', ''), AMessage.GetValue<string>('after', ''));
    Script(Format('xk.completion(%d,%s)', [Id, Reply]));
  end;
end;

end.
