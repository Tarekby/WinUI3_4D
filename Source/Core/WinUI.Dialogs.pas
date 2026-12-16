{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Dialogs;

// Boîtes de dialogue WinUI 3 natives (ContentDialog), modales et bloquantes comme en
// VCL : ShowMessage, MessageDlg, InputQuery, WUIButtonsDlg.
//  - Affichées sur la fenêtre WinUI active, quelle qu'elle soit : fiche WinUI
//    (TWinUIForm, WinUI.Forms) ou fenêtre XAML (TXamlWindow, WinUI.Xaml.Runtime). Chaque
//    sorte de fenêtre se déclare par WUIRegisterDialogHostProvider.
//  - Thème de la fenêtre suivi ; libellés des boutons et titres : ceux de la VCL
//    (Vcl.Consts, traduits par ses fichiers de ressources), modifiables.
//  - Sans fenêtre WinUI affichée (ou fenêtre désactivée) : boîte Windows.
//  - WinUI n'ouvre qu'un ContentDialog à la fois par fenêtre : une boîte TWinUIDialog
//    ouverte (IWUIStackedDialog) s'efface le temps du dialogue suivant (question posée
//    par un de ses boutons, autre boîte ouverte depuis elle), puis revient telle quelle.
//    Un autre ContentDialog déjà ouvert : boîte Windows.
// WinUI.Forms reprend ces noms : une application à fiches n'a rien à changer.
// TWUIContentDialog : le même ContentDialog en composant non visuel (comme TTaskDialog).

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.UITypes, Winapi.WinRT,
  Winapi.Microsoft.CommonTypes, WinUI.Interop;

type
  /// Fenêtre qui reçoit un dialogue : sa fenêtre Windows, la racine de son contenu
  /// (XamlRoot du dialogue) et son thème (ElementTheme.Default : celui du système)
  TWUIDialogHost = record
    Wnd: HWND;
    Root: IUIElement;
    Theme: ElementTheme;
  end;

  /// Fenêtres d'une sorte (fiches WinUI, fenêtres XAML) : celle dont la fenêtre Windows
  /// est AForeground ; AAny : à défaut, la plus récente. False : aucune
  TWUIDialogHostProvider = function(AForeground: HWND; AAny: Boolean; out AHost: TWUIDialogHost): Boolean;

  /// Bouton d'un ContentDialog (ContentDialogButton) : bouton par défaut, bouton cliqué
  TWUIDialogButton = (dbNone, dbPrimary, dbSecondary, dbClose);
  /// Clic sur un bouton du dialogue : Cancel := True le garde ouvert (validation)
  TWUIDialogButtonEvent = procedure(Sender: TObject; var Cancel: Boolean) of object;

  /// ContentDialog ouvert qui s'efface le temps d'un autre dialogue sur la même fenêtre
  /// (WinUI n'en affiche qu'un à la fois), puis revient tel quel (TWinUIDialog)
  IWUIStackedDialog = interface
    ['{5B7C2E41-9A0D-4F3B-8C6E-2D1A7F49B0C3}']
    /// Fenêtre Windows sur laquelle le dialogue est affiché
    function StackedDialogWnd: HWND;
    /// Masque le dialogue et attend sa fermeture ; False : il n'est pas affiché
    function SuspendStackedDialog: Boolean;
    /// Le rouvre (après SuspendStackedDialog)
    procedure ResumeStackedDialog;
    /// Sa fenêtre se ferme : le dialogue se ferme aussitôt (annulation), sans être rouvert
    procedure AbortStackedDialog;
  end;

  /// ContentDialog WinUI 3 natif en composant non visuel (comme TTaskDialog) : titre,
  /// texte et jusqu'à trois boutons réglés dans l'inspecteur d'objets. Execute
  /// l'affiche sur la fenêtre WinUI active (fiche WinUI ou fenêtre XAML), attend sa
  /// fermeture et renvoie le bouton cliqué. Pour un contenu conçu au designer
  /// (champs de saisie…), voir TWinUIDialog (WinUI.Forms).
  TWUIContentDialog = class(TComponent)
  private
    FTitle: string;
    FContent: string;
    FContentXaml: string;
    FPrimaryButtonText: string;
    FSecondaryButtonText: string;
    FCloseButtonText: string;
    FDefaultButton: TWUIDialogButton;
    FPrimaryButtonEnabled: Boolean;
    FSecondaryButtonEnabled: Boolean;
    FFullSizeDesired: Boolean;
    FDialog: IInspectable;
    FOnPrimaryButtonClick: TWUIDialogButtonEvent;
    FOnSecondaryButtonClick: TWUIDialogButtonEvent;
    FOnCloseButtonClick: TWUIDialogButtonEvent;
    FOnShow: TNotifyEvent;
    FOnClose: TNotifyEvent;
    FOnPrepare: TNotifyEvent;
    FAlive: IWUIAlive;   // témoin des gestionnaires du dialogue et d'Execute (libération pendant l'affichage)
    procedure SetPrimaryButtonEnabled(const Value: Boolean);
    procedure SetSecondaryButtonEnabled(const Value: Boolean);
    function BuildXaml: string;
    procedure ButtonClicked(AButton: TWUIDialogButton; var Cancel: Boolean);
    /// Nom du composant pour les messages d'erreur (classe s'il n'en a pas)
    function DisplayName: string;
  public
    constructor Create(AOwner: TComponent); override;
    /// Libéré pendant l'affichage : le dialogue est fermé, Execute rend dbClose (ou le
    /// bouton déjà cliqué) sans plus toucher le composant (ni OnClose)
    destructor Destroy; override;
    /// Affiche le dialogue et attend sa fermeture. Renvoie dbPrimary, dbSecondary, ou
    /// dbClose (bouton de fermeture, Échap, Hide). Exception si aucune fenêtre WinUI
    /// utilisable n'est affichée, ou si un ContentDialog y est déjà ouvert.
    function Execute: TWUIDialogButton;
    /// Ferme le dialogue ouvert (résultat dbClose)
    procedure Hide;
    /// ContentDialog affiché (nil en dehors d'Execute)
    property Dialog: IInspectable read FDialog;
    /// Contenu en XAML (un élément racine, espaces de noms WinUI et x: déjà déclarés),
    /// à la place de Content : formulaire, éditeur… Ses éléments nommés se trouvent par
    /// (Dialog as IFrameworkElement).FindName, dès OnPrepare
    property ContentXaml: string read FContentXaml write FContentXaml;
    /// Dialogue créé, pas encore affiché : Dialog disponible pour brancher les
    /// gestionnaires du contenu (ContentXaml) ou le remplir
    property OnPrepare: TNotifyEvent read FOnPrepare write FOnPrepare;
  published
    property CloseButtonText: string read FCloseButtonText write FCloseButtonText;
    /// Texte du dialogue (plusieurs lignes possibles)
    property Content: string read FContent write FContent;
    /// Bouton activé par Entrée, en style Accent (natif : aucun)
    property DefaultButton: TWUIDialogButton read FDefaultButton write FDefaultButton default dbNone;
    /// Dialogue en pleine hauteur de la fenêtre
    property FullSizeDesired: Boolean read FFullSizeDesired write FFullSizeDesired default False;
    /// Bouton principal actif (modifiable pendant l'affichage)
    property PrimaryButtonEnabled: Boolean read FPrimaryButtonEnabled write SetPrimaryButtonEnabled default True;
    property PrimaryButtonText: string read FPrimaryButtonText write FPrimaryButtonText;
    property SecondaryButtonEnabled: Boolean read FSecondaryButtonEnabled write SetSecondaryButtonEnabled default True;
    property SecondaryButtonText: string read FSecondaryButtonText write FSecondaryButtonText;
    property Title: string read FTitle write FTitle;
    property OnCloseButtonClick: TWUIDialogButtonEvent read FOnCloseButtonClick write FOnCloseButtonClick;
    /// Clic sur le bouton principal : Cancel := True garde le dialogue ouvert
    property OnPrimaryButtonClick: TWUIDialogButtonEvent read FOnPrimaryButtonClick write FOnPrimaryButtonClick;
    property OnSecondaryButtonClick: TWUIDialogButtonEvent read FOnSecondaryButtonClick write FOnSecondaryButtonClick;
    /// Dialogue affiché (ContentDialog.Opened)
    property OnShow: TNotifyEvent read FOnShow write FOnShow;
    /// Dialogue fermé, juste avant le retour d'Execute
    property OnClose: TNotifyEvent read FOnClose write FOnClose;
  end;

/// Déclare une sorte de fenêtres pouvant recevoir les dialogues
procedure WUIRegisterDialogHostProvider(AProvider: TWUIDialogHostProvider);

/// Fenêtre WinUI active (au premier plan, sinon la plus récente) ; False : aucune
function WUIActiveDialogHost(out AHost: TWUIDialogHost): Boolean;

/// Contenu ARoot d'une fenêtre prêt à recevoir un dialogue (XamlRoot attribuée). Juste
/// après l'affichage de la fenêtre, son contenu n'est pas encore chargé et XamlRoot vaut
/// nil : attend son chargement (boucle de messages), au plus ATimeoutMs. False : fenêtre
/// AWnd fermée entre-temps, ou délai dépassé
function WUIWaitXamlRoot(const ARoot: IUIElement; AWnd: HWND; ATimeoutMs: Cardinal = 2000): Boolean;

/// Dialogue ouvert (WUIPushStackedDialog après son affichage, WUIPopStackedDialog avant
/// son retour) : le dialogue suivant sur la même fenêtre l'efface le temps de s'afficher
procedure WUIPushStackedDialog(const ADialog: IWUIStackedDialog);
procedure WUIPopStackedDialog(const ADialog: IWUIStackedDialog);
/// Efface le dernier dialogue ouvert sur AWnd pour en afficher un autre ; à rouvrir par
/// ResumeStackedDialog quand l'autre est fermé. nil : aucun (ou déjà effacé)
function WUISuspendStackedDialog(AWnd: HWND): IWUIStackedDialog;
/// La fenêtre AWnd se ferme : ses dialogues ouverts (ou effacés) se ferment avant la
/// destruction de son contenu XAML (un ContentDialog ouvert à ce moment fait échouer WinUI)
procedure WUIAbortStackedDialogs(AWnd: HWND);
/// Un ContentDialog ouvert (RunContentDialog, TWUIContentDialog…) empêche d'en afficher un
/// autre sur la fenêtre AWnd, ou sur n'importe quelle fenêtre si AWnd = 0 (WinUI n'en
/// affiche qu'un à la fois). Une boîte TWinUIDialog seule ne compte pas : elle s'efface le
/// temps du suivant. Pour ignorer une commande qui en ouvrirait un (raccourci, UI Automation)
function WUIDialogBusy(AWnd: HWND = 0): Boolean;

var
  // Libellés des boutons et titres de MessageDlg / InputQuery : ceux de la VCL
  // (Vcl.Consts, traduits par ses fichiers de ressources), modifiables
  WUIDialogButtonCaptions: array[TMsgDlgBtn] of string;
  WUIDialogTitles: array[TMsgDlgType] of string;

  /// Avant et après chaque dialogue (WinUI.Forms : fenêtre d'attente masquée pendant la
  /// saisie). Before renvoie l'état que reçoit After
  WUIDialogBefore: function: Boolean = nil;
  WUIDialogAfter: procedure(ABefore: Boolean) = nil;

/// Boîtes de dialogue WinUI 3 (ContentDialog) modales, sur la fenêtre WinUI active ;
/// MessageBox Windows si aucune fenêtre WinUI n'est affichée.
procedure ShowMessage(const Msg: string);
function MessageDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons): Integer; overload;
function MessageDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons;
  HelpCtx: Longint): Integer; overload;
function InputQuery(const ACaption, APrompt: string; var Value: string): Boolean;
/// Dialogue à boutons libres (CreateMessageDialog aux boutons renommés) : Captions
/// dans l'ordre d'affichage, le dernier sert d'annulation (Échap) ; renvoie le
/// Results correspondant au bouton cliqué, -1 si aucune fenêtre WinUI n'est affichée
/// ou si un dialogue est déjà ouvert (l'appelant affiche alors sa propre boîte).
/// Les « & » des libellés (raccourcis VCL) sont retirés. ATitle : titre (vide : selon DlgType).
function WUIButtonsDlg(const Msg: string; DlgType: TMsgDlgType; const Captions: TArray<string>;
  const Results: TArray<Integer>): Integer; overload;
function WUIButtonsDlg(const Msg: string; DlgType: TMsgDlgType; const Captions: TArray<string>;
  const Results: TArray<Integer>; const ATitle: string): Integer; overload;

implementation

uses
  System.Win.ComObj, System.Math, System.Win.WinRT, Winapi.Foundation, Winapi.Microsoft.UI.Xaml.ControlsRT,
  Vcl.Consts, WinUI.Xaml.Lang;

const
  sDialogXamlError: TXamlText = (
    EN: 'Invalid dialog XAML: %s'#13#10'%s';
    FR: 'XAML de dialogue invalide : %s'#13#10'%s';
    DE: 'Ungültiges Dialog-XAML: %s'#13#10'%s';
    JA: 'ダイアログの XAML が無効です: %s'#13#10'%s');
  sInputQueryNoWindow: TXamlText = (
    EN: 'InputQuery: no WinUI window is displayed.';
    FR: 'InputQuery : aucune fenêtre WinUI n''est affichée.';
    DE: 'InputQuery: es wird kein WinUI-Fenster angezeigt.';
    JA: 'InputQuery: WinUI ウィンドウが表示されていません。');
  sContentDialogNoWindow: TXamlText = (
    EN: '%s: no usable WinUI window is displayed.';
    FR: '%s : aucune fenêtre WinUI utilisable n''est affichée.';
    DE: '%s: es wird kein verwendbares WinUI-Fenster angezeigt.';
    JA: '%s: 使用できる WinUI ウィンドウが表示されていません。');
  sContentDialogBusy: TXamlText = (
    EN: '%s: a dialog is already open on this window.';
    FR: '%s : un dialogue est déjà ouvert sur cette fenêtre.';
    DE: '%s: in diesem Fenster ist bereits ein Dialog geöffnet.';
    JA: '%s: このウィンドウでは既にダイアログが開いています。');
  sContentDialogShown: TXamlText = (
    EN: '%s: the dialog is already displayed.';
    FR: '%s : le dialogue est déjà affiché.';
    DE: '%s: der Dialog wird bereits angezeigt.';
    JA: '%s: ダイアログは既に表示されています。');

var
  GProviders: TArray<TWUIDialogHostProvider>;
  GStacked: TArray<IWUIStackedDialog>;

procedure WUIPushStackedDialog(const ADialog: IWUIStackedDialog);
begin
  SetLength(GStacked, Length(GStacked) + 1);
  GStacked[High(GStacked)] := ADialog;
end;

procedure WUIPopStackedDialog(const ADialog: IWUIStackedDialog);
begin
  for var I := High(GStacked) downto 0 do
    if GStacked[I] = ADialog then
    begin
      Delete(GStacked, I, 1);
      Exit;
    end;
end;

function WUISuspendStackedDialog(AWnd: HWND): IWUIStackedDialog;
begin
  Result := nil;
  if AWnd = 0 then
    Exit;
  // le plus récent sur cette fenêtre (les précédents sont déjà effacés par lui)
  for var I := High(GStacked) downto 0 do
    if GStacked[I].StackedDialogWnd = AWnd then
    begin
      if GStacked[I].SuspendStackedDialog then
        Result := GStacked[I];
      Exit;
    end;
end;

procedure WUIAbortStackedDialogs(AWnd: HWND);
begin
  if AWnd = 0 then
    Exit;
  // copie : un dialogue fermé se retire de la pile
  var L := Copy(GStacked);
  for var I := High(L) downto 0 do
    if L[I].StackedDialogWnd = AWnd then
      L[I].AbortStackedDialog;
end;


procedure WUIRegisterDialogHostProvider(AProvider: TWUIDialogHostProvider);
begin
  // pas « GProviders + [AProvider] » : AProvider y serait appelée
  SetLength(GProviders, Length(GProviders) + 1);
  GProviders[High(GProviders)] := AProvider;
end;

function WUIActiveDialogHost(out AHost: TWUIDialogHost): Boolean;
begin
  AHost := Default(TWUIDialogHost);
  var Fg := GetForegroundWindow;
  // la fenêtre au premier plan, de quelque sorte qu'elle soit ; à défaut la plus récente
  for var P in GProviders do
    if P(Fg, False, AHost) then
      Exit(True);
  for var P in GProviders do
    if P(Fg, True, AHost) then
      Exit(True);
  Result := False;
end;

function WUIWaitXamlRoot(const ARoot: IUIElement; AWnd: HWND; ATimeoutMs: Cardinal): Boolean;
var
  T0: UInt64;
begin
  if ARoot = nil then
    Exit(False);
  if ARoot.XamlRoot <> nil then
    Exit(True);
  T0 := GetTickCount64;
  WUIProcessMessagesUntil(
    function: Boolean
    begin
      Result := (ARoot.XamlRoot <> nil) or ((AWnd <> 0) and not IsWindow(AWnd)) or
        (GetTickCount64 - T0 > ATimeoutMs);
    end);
  Result := (ARoot.XamlRoot <> nil) and ((AWnd = 0) or IsWindow(AWnd));
end;

{ Dialogues }

type
  // ContentDialog déjà ouvert sur la fenêtre (WinUI n'en accepte qu'un)
  EWUIDialogBusy = class(Exception);

  // ContentDialog.Opened : donne le focus à un élément du contenu (bouton par
  // défaut d'un WUIButtonsDlg à plus de 3 boutons : Entrée l'active, comme
  // DefaultButton). Ne retient pas le dialogue : le sender suffit.
  TDialogFocusOnOpen = class(TInterfacedObject,
    TypedEventHandler_2__IContentDialog__IContentDialogOpenedEventArgs)
  private
    FName: string;
  public
    constructor Create(const AName: string);
    procedure Invoke(sender: IContentDialog; args: IContentDialogOpenedEventArgs); safecall;
  end;

constructor TDialogFocusOnOpen.Create(const AName: string);
begin
  inherited Create;
  FName := AName;
end;

procedure TDialogFocusOnOpen.Invoke(sender: IContentDialog; args: IContentDialogOpenedEventArgs);
var
  Elem: IInspectable;
begin
  try
    Elem := (sender as IFrameworkElement).FindName(TWindowsString(FName));
    if Elem <> nil then
      (Elem as IUIElement).Focus(FocusState.Programmatic);
  except
    // focus initial : un échec ne doit pas gêner l'ouverture du dialogue
  end;
end;

function AppTitle: string;
begin
  Result := ChangeFileExt(ExtractFileName(ParamStr(0)), '');
end;

// Titre d'un dialogue : ATitle, sinon celui de DlgType, sinon le nom de l'application
function DialogTitle(const ATitle: string; DlgType: TMsgDlgType): string;
begin
  Result := ATitle;
  if Result = '' then
    Result := WUIDialogTitles[DlgType];
  if Result = '' then
    Result := AppTitle;
end;

const
  // Colonnes du contenu de MessageDlg / WUIButtonsDlg : icône, puis message
  MessageColumnsXaml = '<Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/>' +
    '<ColumnDefinition Width="*"/></Grid.ColumnDefinitions>';

// Icône selon DlgType (aucune pour mtCustom) et message, dans la grille de MessageColumnsXaml
function MessageContentXaml(const Msg: string; DlgType: TMsgDlgType): string;
const
  Glyphs: array[TMsgDlgType] of string = ('&#xE7BA;', '&#xEA39;', '&#xE946;', '&#xE9CE;', '');
  Brushes: array[TMsgDlgType] of string = ('SystemFillColorCautionBrush',
    'SystemFillColorCriticalBrush', 'AccentFillColorDefaultBrush', 'AccentFillColorDefaultBrush', '');
begin
  Result := '';
  if Glyphs[DlgType] <> '' then
    Result := '<FontIcon Glyph="' + Glyphs[DlgType] + '" FontSize="32" VerticalAlignment="Top"' +
      ' Foreground="{ThemeResource ' + Brushes[DlgType] + '}"/>';
  Result := Result + '<TextBlock Grid.Column="1" TextWrapping="Wrap" IsTextSelectionEnabled="True"' +
    ' VerticalAlignment="Center" Text="' + WUIXamlText(Msg) + '"/>';
end;

function DialogXaml(const ATitle, APrimary, ASecondary, AClose, ADefault, ABody: string): string;
var
  SB: TStringBuilder;

  procedure Attr(const AName, AValue: string);
  begin
    if AValue <> '' then
      SB.Append(' ').Append(AName).Append('="').Append(WUIXamlText(AValue)).Append('"');
  end;

begin
  SB := TStringBuilder.Create;
  try
    SB.Append('<ContentDialog ').Append(WUI_XMLNS)
      .Append(' Style="{StaticResource DefaultContentDialogStyle}"');
    Attr('Title', ATitle);
    Attr('PrimaryButtonText', APrimary);
    Attr('SecondaryButtonText', ASecondary);
    Attr('CloseButtonText', AClose);
    Attr('DefaultButton', ADefault);
    SB.Append('>').Append(ABody).Append('</ContentDialog>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

type
  // ContentDialog de RunContentDialog inscrit dans la pile le temps de son attente : si
  // la fenêtre se ferme (WUIAbortStackedDialogs), il est fermé avant la destruction du
  // contenu XAML. Il ne s'efface pas pour un autre dialogue (repli sur une boîte Windows).
  TRunningDialog = class(TInterfacedObject, IWUIStackedDialog)
  private
    FWnd: HWND;
    FDialog: IContentDialog;
    FInfo: IAsyncInfo;
  public
    constructor Create(AWnd: HWND; const ADialog: IContentDialog; const AInfo: IAsyncInfo);
    function StackedDialogWnd: HWND;
    function SuspendStackedDialog: Boolean;
    procedure ResumeStackedDialog;
    procedure AbortStackedDialog;
  end;

constructor TRunningDialog.Create(AWnd: HWND; const ADialog: IContentDialog; const AInfo: IAsyncInfo);
begin
  inherited Create;
  FWnd := AWnd;
  FDialog := ADialog;
  FInfo := AInfo;
end;

function TRunningDialog.StackedDialogWnd: HWND;
begin
  Result := FWnd;
end;

function TRunningDialog.SuspendStackedDialog: Boolean;
begin
  Result := False;
end;

procedure TRunningDialog.ResumeStackedDialog;
begin
end;

procedure TRunningDialog.AbortStackedDialog;
var
  T0: UInt64;
begin
  if FInfo.Status <> AsyncStatus.Started then
    Exit;
  try
    FDialog.Hide;
  except
    Exit;
  end;
  T0 := GetTickCount64;
  WUIProcessMessagesUntil(
    function: Boolean
    begin
      Result := (FInfo.Status <> AsyncStatus.Started) or (GetTickCount64 - T0 > 2000);
    end);
end;

function WUIDialogBusy(AWnd: HWND): Boolean;
begin
  for var D in GStacked do
    if ((AWnd = 0) or (D.StackedDialogWnd = AWnd)) and ((D as TObject) is TRunningDialog) then
      Exit(True);
  Result := False;
end;

// Affiche un ContentDialog sur la fenêtre et attend sa fermeture (boucle imbriquée)
function RunContentDialog(const AHost: TWUIDialogHost; const AXaml: string;
  out ADialog: IFrameworkElement; const APrepare: TProc<IFrameworkElement> = nil): ContentDialogResult;
var
  Op: IAsyncOperation_1__ContentDialogResult;
  Info: IAsyncInfo;
  Wnd: HWND;
  Stacked, Running: IWUIStackedDialog;
begin
  Result := ContentDialogResult.None;
  Wnd := AHost.Wnd;  // la fenêtre peut être fermée pendant l'attente
  // fenêtre tout juste affichée : contenu pas encore chargé (XamlRoot nil, ShowAsync
  // échouerait) ; jamais prête : l'appelant se replie sur une boîte Windows
  if not WUIWaitXamlRoot(AHost.Root, Wnd) then
    raise EWUIDialogBusy.Create('ContentDialog');
  try
    ADialog := WUILoadXaml(AXaml) as IFrameworkElement;
  except
    on E: Exception do
      raise Exception.CreateFmt(XT(sDialogXamlError), [E.Message, WUIRestrictedErrorText]);
  end;
  (ADialog as IUIElement).XamlRoot := AHost.Root.XamlRoot;
  // Le popup n'hérite pas du thème de la racine
  if AHost.Theme <> ElementTheme.Default then
    ADialog.RequestedTheme := AHost.Theme;
  if Assigned(APrepare) then
    APrepare(ADialog);
  // WinUI n'ouvre qu'un ContentDialog à la fois par fenêtre : une boîte TWinUIDialog
  // ouverte (ShowMessage dans un de ses boutons…) s'efface le temps de celui-ci ; un
  // autre ContentDialog ouvert : l'appelant se replie sur une boîte Windows
  Stacked := WUISuspendStackedDialog(Wnd);
  try
    try
      Op := (ADialog as IContentDialog).ShowAsync;
    except
      raise EWUIDialogBusy.Create('ContentDialog');
    end;
    // Comme WUIAwaitAsync, mais l'attente cesse aussi si la fenêtre a été fermée
    // pendant le dialogue : résultat None (fermeture / Échap, soit l'annulation pour
    // les appelants)
    Info := Op as IAsyncInfo;
    // inscrit le temps de l'attente : fermé avec sa fenêtre (WUIAbortStackedDialogs),
    // même quand il recouvre une boîte TWinUIDialog effacée
    Running := TRunningDialog.Create(Wnd, ADialog as IContentDialog, Info);
    WUIPushStackedDialog(Running);
    try
      WUIProcessMessagesUntil(
        function: Boolean
        begin
          Result := (Info.Status <> AsyncStatus.Started) or ((Wnd <> 0) and not IsWindow(Wnd));
        end);
    finally
      WUIPopStackedDialog(Running);
    end;
    if Info.Status = AsyncStatus.Completed then
      Result := Op.GetResults;
  finally
    if Stacked <> nil then
      Stacked.ResumeStackedDialog;
  end;
end;

// Dialogue de 1 à 3 boutons natifs, ACaptions dans l'ordre d'affichage : le premier en
// bouton principal (par défaut), le dernier en bouton de fermeture (aussi Échap), celui
// du milieu en secondaire. Renvoie l'index du bouton cliqué (fermeture : le dernier).
function RunChoiceDialog(const AHost: TWUIDialogHost; const ATitle, ABody: string;
  const ACaptions: array of string): Integer;
var
  Caps: array[0..2] of string;   // principal, secondaire, fermeture
  DefaultBtn: string;
  Dialog: IFrameworkElement;
begin
  Result := High(ACaptions);
  Caps[2] := ACaptions[Result];
  if Result = 0 then
    DefaultBtn := 'Close'
  else
  begin
    Caps[0] := ACaptions[0];
    if Result = 2 then
      Caps[1] := ACaptions[1];
    DefaultBtn := 'Primary';
  end;
  case RunContentDialog(AHost, DialogXaml(ATitle, Caps[0], Caps[1], Caps[2], DefaultBtn, ABody), Dialog) of
    ContentDialogResult.Primary: Result := 0;
    ContentDialogResult.Secondary: Result := 1;
  end;
end;

function MessageBoxDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons): Integer;
var
  Flags: Cardinal;
begin
  case DlgType of
    TMsgDlgType.mtWarning: Flags := MB_ICONWARNING;
    TMsgDlgType.mtError: Flags := MB_ICONERROR;
    TMsgDlgType.mtConfirmation: Flags := MB_ICONQUESTION;
  else
    Flags := MB_ICONINFORMATION;
  end;
  if Buttons = [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo, TMsgDlgBtn.mbCancel] then
    Flags := Flags or MB_YESNOCANCEL
  else if Buttons = [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo] then
    Flags := Flags or MB_YESNO
  else if Buttons = [TMsgDlgBtn.mbOK, TMsgDlgBtn.mbCancel] then
    Flags := Flags or MB_OKCANCEL
  else
    Flags := Flags or MB_OK;
  case MessageBox(GetActiveWindow, PChar(Msg), PChar(AppTitle), Flags) of
    IDYES: Result := mrYes;
    IDNO: Result := mrNo;
    IDCANCEL: Result := mrCancel;
  else
    Result := mrOk;
  end;
end;

// Fenêtre WinUI active et utilisable : False si aucune, ou si elle est désactivée
// (repli derrière une fiche VCL modale ou une boîte Windows : un ContentDialog y
// serait inaccessible)
function UsableHost(out AHost: TWUIDialogHost): Boolean;
begin
  Result := WUIActiveDialogHost(AHost) and (AHost.Root <> nil) and IsWindowEnabled(AHost.Wnd);
end;

procedure ShowMessageCore(const Msg: string);
var
  Host: TWUIDialogHost;
begin
  if not UsableHost(Host) then
  begin
    MessageBox(GetActiveWindow, PChar(Msg), PChar(AppTitle), MB_OK or MB_ICONINFORMATION);
    Exit;
  end;
  try
    RunChoiceDialog(Host, AppTitle, '<TextBlock TextWrapping="Wrap" IsTextSelectionEnabled="True"' +
      ' MaxWidth="420" Text="' + WUIXamlText(Msg) + '"/>', [WUIDialogButtonCaptions[TMsgDlgBtn.mbOK]]);
  except
    on EWUIDialogBusy do
      MessageBox(Host.Wnd, PChar(Msg), PChar(AppTitle), MB_OK or MB_ICONINFORMATION);
  end;
end;

function MessageDlgCore(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons): Integer;
const
  Results: array[TMsgDlgBtn] of Integer = (mrYes, mrNo, mrOk, mrCancel, mrAbort, mrRetry,
    mrIgnore, mrAll, mrNoToAll, mrYesToAll, mrNone, mrClose);
  ButtonOrder: array[0..10] of TMsgDlgBtn = (TMsgDlgBtn.mbYes, TMsgDlgBtn.mbYesToAll, TMsgDlgBtn.mbOK,
    TMsgDlgBtn.mbRetry, TMsgDlgBtn.mbAll, TMsgDlgBtn.mbIgnore,
    TMsgDlgBtn.mbNo, TMsgDlgBtn.mbNoToAll, TMsgDlgBtn.mbAbort, TMsgDlgBtn.mbClose, TMsgDlgBtn.mbCancel);
var
  Host: TWUIDialogHost;
  Btns: TArray<TMsgDlgBtn>;
  Caps: TArray<string>;
begin
  // fenêtre WinUI absente ou désactivée : boîte Windows (voir ShowMessage)
  if not UsableHost(Host) then
    Exit(MessageBoxDlg(Msg, DlgType, Buttons));

  // ContentDialog : 3 boutons au plus (principal, secondaire, fermeture).
  // Ordre Windows : boutons affirmatifs d'abord, l'annulation en dernier
  // (bouton de fermeture, aussi déclenché par Échap).
  for var B in ButtonOrder do
    if (B in Buttons) and (Length(Btns) < 3) then
      Btns := Btns + [B];
  if Btns = nil then
    Btns := [TMsgDlgBtn.mbOK];
  SetLength(Caps, Length(Btns));
  for var I := 0 to High(Btns) do
    Caps[I] := WUIDialogButtonCaptions[Btns[I]];

  try
    Result := Results[Btns[RunChoiceDialog(Host, DialogTitle('', DlgType),
      '<Grid ColumnSpacing="16" MaxWidth="440">' + MessageColumnsXaml +
      MessageContentXaml(Msg, DlgType) + '</Grid>', Caps)]];
  except
    // un ContentDialog est déjà ouvert sur la fenêtre : boîte Windows
    on EWUIDialogBusy do
      Result := MessageBoxDlg(Msg, DlgType, Buttons);
  end;
end;

function InputQueryCore(const ACaption, APrompt: string; var Value: string): Boolean;
var
  Host: TWUIDialogHost;
  Dialog: IFrameworkElement;
  Body: string;
begin
  if not WUIActiveDialogHost(Host) or (Host.Root = nil) then
    raise Exception.Create(XT(sInputQueryNoWindow));
  Body := '<TextBox x:Name="wui__input" MinWidth="320" Header="' + WUIXamlText(APrompt) +
    '" Text="' + WUIXamlText(Value) + '"/>';
  Result := RunContentDialog(Host, DialogXaml(ACaption, WUIDialogButtonCaptions[TMsgDlgBtn.mbOK], '',
    WUIDialogButtonCaptions[TMsgDlgBtn.mbCancel], 'Primary', Body), Dialog) = ContentDialogResult.Primary;
  if Result then
    Value := WUITakeHString((Dialog.FindName(TWindowsString('wui__input')) as ITextBox).Text);
end;

// Libellé de bouton VCL : « & » (accélérateur) retiré, « && » donne un « & »
function ButtonsDlgCaption(const S: string): string;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(S) do
  begin
    if S[I] = '&' then
    begin
      if (I < Length(S)) and (S[I + 1] = '&') then
      begin
        Result := Result + '&';
        Inc(I);
      end;
    end
    else
      Result := Result + S[I];
    Inc(I);
  end;
end;

// Clic d'un bouton de WUIButtonsDlg : une fonction à part pour que chaque
// closure ait son propre cadre, donc son propre index. Des variables déclarées
// dans la boucle seraient remontées dans un cadre unique, partagé par toutes.
function ButtonsDlgClickProc(AIndex: Integer; AOnClick: TProc<Integer>): TProc;
begin
  Result :=
    procedure
    begin
      AOnClick(AIndex);
    end;
end;

// Boutons « wui__btn0 »… de ACaptions (sauf le dernier, bouton de fermeture du
// dialogue) alignés à droite sous le message, le premier en style Accent
function ButtonRowXaml(const ACaptions: TArray<string>): string;
begin
  Result := '<StackPanel Grid.Row="1" Grid.ColumnSpan="2" Orientation="Horizontal" Spacing="8"' +
    ' HorizontalAlignment="Right">';
  for var I := 0 to High(ACaptions) - 1 do
  begin
    Result := Result + '<Button x:Name="wui__btn' + IntToStr(I) + '" MinWidth="96" Content="' +
      WUIXamlText(ACaptions[I]) + '"';
    if I = 0 then
      Result := Result + ' Style="{StaticResource AccentButtonStyle}"';
    Result := Result + '/>';
  end;
  Result := Result + '</StackPanel>';
end;

// Dialogue de plus de 3 boutons : ceux de ButtonRowXaml dans ABody, le dernier en
// bouton de fermeture. Renvoie l'index du bouton cliqué (fermeture, Échap : le dernier).
function RunButtonRowDialog(const AHost: TWUIDialogHost; const ATitle, ABody: string;
  const ACaptions: TArray<string>): Integer;
var
  Dialog: IFrameworkElement;
  Clique, Count: Integer;
  Shown: IContentDialog;   // dialogue ouvert, remis à nil après
begin
  Clique := -1;
  Count := Length(ACaptions);
  // Le gestionnaire de clic ne capture pas le dialogue (cycle COM : dialogue
  // -> bouton -> closure -> dialogue) mais Shown, remis à nil à la sortie.
  try
    RunContentDialog(AHost, DialogXaml(ATitle, '', '', ACaptions[Count - 1], '', ABody), Dialog,
      procedure(D: IFrameworkElement)
      begin
        Shown := D as IContentDialog;
        for var I := 0 to Count - 2 do
          (D.FindName(TWindowsString('wui__btn' + IntToStr(I))) as Primitives_IButtonBase).add_Click(
            TWUIRoutedHandler.Create(ButtonsDlgClickProc(I,
              procedure(AIndex: Integer)
              begin
                Clique := AIndex;
                if Shown <> nil then
                  Shown.Hide;
              end)));
        // Entrée active le bouton qui a le focus : focus au premier (style
        // Accent) à l'ouverture, comme DefaultButton pour les autres cas
        Shown.add_Opened(TDialogFocusOnOpen.Create('wui__btn0'));
      end);
  finally
    Shown := nil;
  end;
  if Clique >= 0 then
    Result := Clique
  else
    Result := Count - 1;   // bouton de fermeture ou Échap
end;

function WUIButtonsDlgCore(const Msg: string; DlgType: TMsgDlgType; const Captions: TArray<string>;
  const Results: TArray<Integer>; const ATitle: string): Integer;
var
  Host: TWUIDialogHost;
  Caps: TArray<string>;
  Body, Title: string;
  N: Integer;
begin
  Result := -1;
  N := Min(Length(Captions), Length(Results));
  // fenêtre WinUI absente ou désactivée : -1, l'appelant affiche sa propre boîte
  if not UsableHost(Host) or (N = 0) then
    Exit;
  SetLength(Caps, N);
  for var I := 0 to N - 1 do
    Caps[I] := ButtonsDlgCaption(Captions[I]);

  Body := '<Grid ColumnSpacing="16" RowSpacing="16" MaxWidth="520">' + MessageColumnsXaml +
    '<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>' +
    MessageContentXaml(Msg, DlgType);
  // plus de 3 boutons : tous sauf le dernier dans le contenu, le dernier en fermeture
  if N > 3 then
    Body := Body + ButtonRowXaml(Caps);
  Body := Body + '</Grid>';

  Title := DialogTitle(ATitle, DlgType);
  try
    if N <= 3 then
      Result := Results[RunChoiceDialog(Host, Title, Body, Caps)]
    else
      Result := Results[RunButtonRowDialog(Host, Title, Body, Caps)];
  except
    on EWUIDialogBusy do
      Result := -1;
  end;
end;

{ Points d'entrée : WUIDialogBefore / WUIDialogAfter autour de chaque dialogue }

function DialogBefore: Boolean;
begin
  Result := Assigned(WUIDialogBefore) and WUIDialogBefore;
end;

procedure DialogAfter(ABefore: Boolean);
begin
  if Assigned(WUIDialogAfter) then
    WUIDialogAfter(ABefore);
end;

procedure ShowMessage(const Msg: string);
begin
  var B := DialogBefore;
  try
    ShowMessageCore(Msg);
  finally
    DialogAfter(B);
  end;
end;

function MessageDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons): Integer;
begin
  var B := DialogBefore;
  try
    Result := MessageDlgCore(Msg, DlgType, Buttons);
  finally
    DialogAfter(B);
  end;
end;

function MessageDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons;
  HelpCtx: Longint): Integer;
begin
  Result := MessageDlg(Msg, DlgType, Buttons);
end;

function InputQuery(const ACaption, APrompt: string; var Value: string): Boolean;
begin
  var B := DialogBefore;
  try
    Result := InputQueryCore(ACaption, APrompt, Value);
  finally
    DialogAfter(B);
  end;
end;

function WUIButtonsDlg(const Msg: string; DlgType: TMsgDlgType; const Captions: TArray<string>;
  const Results: TArray<Integer>): Integer;
begin
  Result := WUIButtonsDlg(Msg, DlgType, Captions, Results, '');
end;

function WUIButtonsDlg(const Msg: string; DlgType: TMsgDlgType; const Captions: TArray<string>;
  const Results: TArray<Integer>; const ATitle: string): Integer;
begin
  var B := DialogBefore;
  try
    Result := WUIButtonsDlgCore(Msg, DlgType, Captions, Results, ATitle);
  finally
    DialogAfter(B);
  end;
end;

{ TWUIContentDialog }

type
  // Clic sur un bouton natif du dialogue : événement du composant, Cancel le garde ouvert
  TContentDialogClick = class(TInterfacedObject,
    TypedEventHandler_2__IContentDialog__IContentDialogButtonClickEventArgs)
  private
    FOwner: TWUIContentDialog;
    FButton: TWUIDialogButton;
    FAlive: IWUIAlive;   // FOwner encore vivant
  public
    constructor Create(AOwner: TWUIContentDialog; AButton: TWUIDialogButton; const AAlive: IWUIAlive);
    procedure Invoke(sender: IContentDialog; args: IContentDialogButtonClickEventArgs); safecall;
  end;

  // ContentDialog.Opened : OnShow
  TContentDialogOpened = class(TInterfacedObject,
    TypedEventHandler_2__IContentDialog__IContentDialogOpenedEventArgs)
  private
    FProc: TProc;
  public
    constructor Create(const AProc: TProc);
    procedure Invoke(sender: IContentDialog; args: IContentDialogOpenedEventArgs); safecall;
  end;

constructor TContentDialogClick.Create(AOwner: TWUIContentDialog; AButton: TWUIDialogButton;
  const AAlive: IWUIAlive);
begin
  inherited Create;
  FOwner := AOwner;
  FButton := AButton;
  FAlive := AAlive;
end;

procedure TContentDialogClick.Invoke(sender: IContentDialog; args: IContentDialogButtonClickEventArgs);
var
  Cancel: Boolean;
begin
  // composant libéré pendant l'affichage : plus rien à appeler
  if not FAlive.IsAlive then
    Exit;
  Cancel := False;
  try
    FOwner.ButtonClicked(FButton, Cancel);
  except
    on E: Exception do
    begin
      // erreur dans le gestionnaire : le dialogue reste ouvert
      Cancel := True;
      WUIShowException(E);
    end;
  end;
  if Cancel then
    args.Cancel := True;
end;

constructor TContentDialogOpened.Create(const AProc: TProc);
begin
  inherited Create;
  FProc := AProc;
end;

procedure TContentDialogOpened.Invoke(sender: IContentDialog; args: IContentDialogOpenedEventArgs);
begin
  try
    FProc();
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

constructor TWUIContentDialog.Create(AOwner: TComponent);
begin
  inherited;
  FPrimaryButtonEnabled := True;
  FSecondaryButtonEnabled := True;
  FAlive := WUINewAlive;
end;

destructor TWUIContentDialog.Destroy;
begin
  // d'abord : les gestionnaires et la fin d'Execute ne touchent plus le composant
  if FAlive <> nil then
    FAlive.Kill;
  // affiché (Execute en attente dans sa boucle) : fermé
  if FDialog <> nil then
    try
      (FDialog as IContentDialog).Hide;
    except
      // contenu détruit avec sa fenêtre
      on EOleSysError do
        ;
      on ESafecallException do
        ;
    end;
  FDialog := nil;
  inherited;
end;

procedure TWUIContentDialog.SetPrimaryButtonEnabled(const Value: Boolean);
begin
  FPrimaryButtonEnabled := Value;
  if FDialog <> nil then
    (FDialog as IContentDialog).IsPrimaryButtonEnabled := Value;
end;

procedure TWUIContentDialog.SetSecondaryButtonEnabled(const Value: Boolean);
begin
  FSecondaryButtonEnabled := Value;
  if FDialog <> nil then
    (FDialog as IContentDialog).IsSecondaryButtonEnabled := Value;
end;

function TWUIContentDialog.BuildXaml: string;
const
  Defaults: array[TWUIDialogButton] of string = ('', 'Primary', 'Secondary', 'Close');
var
  Close, Body: string;
begin
  Close := FCloseButtonText;
  // sans aucun bouton, le dialogue ne pourrait être fermé que par Échap
  if (FPrimaryButtonText = '') and (FSecondaryButtonText = '') and (Close = '') then
    Close := WUIDialogButtonCaptions[TMsgDlgBtn.mbClose];
  Body := '';
  if FContentXaml <> '' then
    Body := FContentXaml
  else if FContent <> '' then
    Body := '<TextBlock TextWrapping="Wrap" IsTextSelectionEnabled="True" Text="' +
      WUIXamlText(FContent) + '"/>';
  Result := DialogXaml(FTitle, FPrimaryButtonText, FSecondaryButtonText, Close,
    Defaults[FDefaultButton], Body);
end;

procedure TWUIContentDialog.ButtonClicked(AButton: TWUIDialogButton; var Cancel: Boolean);
var
  Ev: TWUIDialogButtonEvent;
begin
  case AButton of
    dbPrimary: Ev := FOnPrimaryButtonClick;
    dbSecondary: Ev := FOnSecondaryButtonClick;
  else
    Ev := FOnCloseButtonClick;
  end;
  if Assigned(Ev) then
    Ev(Self, Cancel);
end;

function TWUIContentDialog.DisplayName: string;
begin
  Result := Name;
  if Result = '' then
    Result := ClassName;
end;

function TWUIContentDialog.Execute: TWUIDialogButton;
var
  Host: TWUIDialogHost;
  D: IFrameworkElement;
  Res: ContentDialogResult;
  B: Boolean;
  Alive: IWUIAlive;
begin
  if FDialog <> nil then
    raise EInvalidOperation.CreateFmt(XT(sContentDialogShown), [DisplayName]);
  // copie locale : reste lisible si le composant est libéré pendant l'affichage
  Alive := FAlive;
  B := DialogBefore;
  try
    // fenêtre WinUI absente ou désactivée (derrière une fiche VCL modale) : le
    // dialogue y serait inaccessible
    if not UsableHost(Host) then
      raise Exception.CreateFmt(XT(sContentDialogNoWindow), [DisplayName]);
    try
      Res := RunContentDialog(Host, BuildXaml, D,
        procedure(AD: IFrameworkElement)
        var
          CD: IContentDialog;
        begin
          FDialog := AD;
          CD := AD as IContentDialog;
          if not FPrimaryButtonEnabled then
            CD.IsPrimaryButtonEnabled := False;
          if not FSecondaryButtonEnabled then
            CD.IsSecondaryButtonEnabled := False;
          if FFullSizeDesired then
            CD.FullSizeDesired := True;
          CD.add_PrimaryButtonClick(TContentDialogClick.Create(Self, dbPrimary, Alive));
          CD.add_SecondaryButtonClick(TContentDialogClick.Create(Self, dbSecondary, Alive));
          CD.add_CloseButtonClick(TContentDialogClick.Create(Self, dbClose, Alive));
          if Assigned(FOnPrepare) then
            FOnPrepare(Self);
          CD.add_Opened(TContentDialogOpened.Create(
            procedure
            begin
              if Alive.IsAlive and Assigned(FOnShow) then
                FOnShow(Self);
            end));
        end);
    except
      on EWUIDialogBusy do
        raise Exception.CreateFmt(XT(sContentDialogBusy), [DisplayName]);
    end;
  finally
    // composant libéré pendant l'affichage : Self n'est plus accessible
    if Alive.IsAlive then
      FDialog := nil;
    DialogAfter(B);
  end;
  case Res of
    ContentDialogResult.Primary: Result := dbPrimary;
    ContentDialogResult.Secondary: Result := dbSecondary;
  else
    Result := dbClose;
  end;
  if Alive.IsAlive and Assigned(FOnClose) then
    FOnClose(Self);
end;

procedure TWUIContentDialog.Hide;
begin
  if FDialog <> nil then
    (FDialog as IContentDialog).Hide;
end;

// Textes de Vcl.Consts, dans l'ordre de TMsgDlgBtn / TMsgDlgType (comme Vcl.Dialogs).
// Valeurs passées en tableau ouvert : un tableau constant d'adresses (@SMsgDlgYes) ne
// compile pas dans un paquet (E2201, ressources importées d'un autre paquet)
procedure InitDialogTexts;

  procedure SetCaptions(const ACaptions: array of string);
  begin
    // sans le « & » des raccourcis VCL (« &Yes »)
    for var B := Low(TMsgDlgBtn) to High(TMsgDlgBtn) do
      WUIDialogButtonCaptions[B] := ACaptions[Ord(B)].Replace('&', '');
  end;

  procedure SetTitles(const ATitles: array of string);
  begin
    for var T := Low(TMsgDlgType) to Pred(TMsgDlgType.mtCustom) do
      WUIDialogTitles[T] := ATitles[Ord(T)];
  end;

begin
  SetCaptions([SMsgDlgYes, SMsgDlgNo, SMsgDlgOK, SMsgDlgCancel, SMsgDlgAbort, SMsgDlgRetry,
    SMsgDlgIgnore, SMsgDlgAll, SMsgDlgNoToAll, SMsgDlgYesToAll, SMsgDlgHelp, SMsgDlgClose]);
  SetTitles([SMsgDlgWarning, SMsgDlgError, SMsgDlgInformation, SMsgDlgConfirm]);
end;

initialization
  InitDialogTexts;

end.
