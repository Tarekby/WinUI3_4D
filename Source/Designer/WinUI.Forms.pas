{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   TWinUIForm : fiche conçue au designer VCL,          }
{   affichée dans une vraie fenêtre WinUI 3             }
{                                                       }
{*******************************************************}

unit WinUI.Forms;

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Winapi.WinRT,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  Winapi.Microsoft.UI.Xaml,
  WinUI.Controls,
  WinUI.Menus,
  WinUI.Windowing,
  WinUI.Dialogs;

const
  /// Réactivation différée de la fenêtre WinUI quand la fenêtre VCL cachée de la
  /// fiche a été activée (TWinUIForm.WMActivate)
  WM_WUI_REACTIVATE = WM_APP + $3A59;
  /// Fiche désactivée sous la souris par une fenêtre modale VCL (TWinUIForm.WMWUIModalHover)
  WM_WUI_MODALHOVER = WM_APP + $3A5A;

type
  /// Présentation de la fenêtre et taille d'incrustation (WinUI.Windowing), redéclarées
  /// pour les unités des fiches
  TWUIWindowMode = WinUI.Windowing.TWUIWindowMode;
  TWUICompactSize = WinUI.Windowing.TWUICompactSize;
  /// AppWindow native (Microsoft.UI.Windowing.AppWindow) : la déclaration de
  /// Winapi.Microsoft.UI.Xaml, celle que renvoient WUIAppWindowOf et WinUI.Windowing
  /// (Winapi.Microsoft.UI en déclare une autre, de même nom)
  TWUIAppWindow = Winapi.Microsoft.UI.Xaml.Windowing_IAppWindow;

  TWUITheme = (wtDefault, wtLight, wtDark);
  /// Fond système de la fenêtre (Window.SystemBackdrop)
  TWUIBackdrop = (bdNone, bdMica, bdMicaAlt, bdAcrylic);

  TWinUIForm = class(TForm, IWUIHost, IWUIStyleScope)
  private
    FStyleName: string;
    FTheme: TWUITheme;
    FBackdrop: TWUIBackdrop;
    FDensity: TWUIDensity;
    FCompactFlyouts: Boolean;   // roulettes date/heure compactes demandées (WUICompactPickerFlyouts)
    FTitleBar: TWUIControl;       // barre de titre WinUI (TWUITitleBar) de la fenêtre affichée
    FTitleBarHeight: Single;      // sa hauteur de conception (DIP)
    FWindow: IWindow;
    FWindowInner: IInspectable;
    FWindowOuter: IInspectable;
    FRoot: IFrameworkElement;
    FContent: IFrameworkElement;  // contenu de la fenêtre : menu + racine
    FMenuBinding: TWUIMenuBinding;
    FMenuHeight: Single;
    FDesignClient: TSizeF;
    FLiveClient: TSizeF;
    FHandleWnd: HWND;
    FClosingFromCode: Boolean;
    FBuildingWindow: Boolean;   // fenêtre WinUI en construction (avant Window.Closed relié)
    FInLayout: Boolean;
    FLayoutPending: Boolean;
    FModal: Boolean;
    FModalOwner: HWND;
    FDisabledWnds: TArray<HWND>;
    FVclDisableDone: Boolean;   // désactivée après la sortie de la souris (modale VCL) : rien à refaire
    FAlwaysOnTop: Boolean;
    FWindowMode: TWUIWindowMode;
    FCompactSize: TWUICompactSize;
    FOnWindowModeChange: TNotifyEvent;
    FRememberPlacement: Boolean;
    FAlive: IWUIAlive;   // témoin des gestionnaires WinUI (WinUI.Controls)
    function Alive: IWUIAlive;
    procedure SetWinUIStyleName(const Value: string);
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure ApplyPresenter;
    procedure ApplyBorderStyle;
    procedure SetAlwaysOnTop(const Value: Boolean);
    procedure SetWindowMode(const Value: TWUIWindowMode);
    procedure SetCompactSize(const Value: TWUICompactSize);
    function GetAppWindow: TWUIAppWindow;
    function RestorePlacement: Boolean;
    procedure RestoreModalOwners;
    procedure ReleaseExtendedTitleBar;
    procedure HandleEnterKey(const E: Input_IKeyRoutedEventArgs);
    procedure CMVisibleChanged(var Message: TMessage); message CM_VISIBLECHANGED;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    procedure WMWUILayout(var Message: TMessage); message WM_WUI_LAYOUT;
    procedure WMWindowPosChanging(var Message: TWMWindowPosChanging); message WM_WINDOWPOSCHANGING;
    procedure WMActivate(var Message: TWMActivate); message WM_ACTIVATE;
    procedure WMWUIReactivate(var Message: TMessage); message WM_WUI_REACTIVATE;
    procedure WMWUIModalHover(var Message: TMessage); message WM_WUI_MODALHOVER;
    procedure SetTheme(const Value: TWUITheme);
    procedure ApplyTitleBarTheme;
    /// Theme de la fiche, ou le thème de l'application (WUISetAppTheme) si wtDefault
    function EffectiveTheme: TWUITheme;
    /// Thème effectif appliqué au contenu et à la barre de titre (fenêtre ouverte)
    procedure ApplyEffectiveTheme;
    procedure SetBackdrop(const Value: TWUIBackdrop);
    procedure SetDensity(const Value: TWUIDensity);
    procedure SetCompactFlyouts(AOn: Boolean);
    procedure ApplyBackdrop;
    function FindTitleBar: TWUIControl;
    procedure ApplyWindowIcon;
    procedure ShowWinUIWindow;
    procedure ShowWinUIWindowCore;
    procedure AbortWinUIWindow;
    procedure CloseWinUIWindow;
    function BuildRootXaml: string;
    /// Taille et position de conception (bornées à la zone de travail) ; AMaximiser :
    /// applique ensuite WindowState = wsMaximized
    procedure SizeWindow(AMaximiser: Boolean = True);
    function LiveBackColor: TColor;
    function HandleWindowClosed: Boolean;
    procedure DoLayout;
  protected
    /// Comme la VCL au repos : OnUpdate des actions liées (menus, boutons,
    /// commandes). Appelé périodiquement tant que la fenêtre est ouverte.
    procedure UpdateActions; override;
    { IWUIHost }
    function WUIIsLive: Boolean;
    procedure WUIRequestLayout;
    function WUIChildHost(AContainer: TWinControl): IPanel;
    function WUIDesignOffset: TPointF;
    function WUIDensity: TWUIDensity;
    { IWUIStyleScope }
    function WUIStyleName: string;
  public
    constructor CreateNew(AOwner: TComponent; Dummy: Integer = 0); override;
    destructor Destroy; override;
    /// Comme la VCL : affiche la fiche, désactive les autres fenêtres WinUI et
    /// attend que ModalResult soit renseigné (TWUIButton.ModalResult) ou que
    /// la fenêtre soit fermée (mrCancel).
    function ShowModal: Integer; override;
    /// Comme UIElement.UpdateLayout : applique tout de suite la mise en page
    /// en attente. Les contrôles créés, déplacés ou masqués par code sont placés
    /// en une seule passe, juste après le traitement en cours ; appeler
    /// UpdateLayout pour lire aussitôt leurs tailles réelles (ActualWidth…).
    procedure UpdateLayout;
    /// Fenêtre WinUI 3 (nil tant que la fiche n'est pas affichée)
    property Window: IWindow read FWindow;
    /// HWND de la fenêtre WinUI 3
    property WindowHandle: HWND read FHandleWnd;
    /// Élément racine XAML (Grid) de la fenêtre
    property RootElement: IFrameworkElement read FRoot;
    /// AppWindow native de la fenêtre (nil tant qu'elle n'est pas affichée) :
    /// TitleBar, Move, Resize, présentateurs (WinUI.Windowing)
    property AppWindow: TWUIAppWindow read GetAppWindow;
  published
    /// Position, taille et état (agrandie) retrouvés à la prochaine ouverture : enregistrés à
    /// la fermeture, sous le nom de la fiche (WUIRememberWindowPlacement), et ramenés sur
    /// un écran présent. Remplace alors Position et WindowState
    property RememberPlacement: Boolean read FRememberPlacement write FRememberPlacement default False;
    /// Toujours au premier plan (natif : OverlappedPresenter.IsAlwaysOnTop) ;
    /// FormStyle = fsStayOnTop fait de même à l'ouverture
    property AlwaysOnTop: Boolean read FAlwaysOnTop write SetAlwaysOnTop default False;
    /// Présentation native : wmNormal, wmFullScreen (plein écran, sans barre de titre),
    /// wmCompactOverlay (petite fenêtre « image dans l'image », toujours au premier plan)
    property WindowMode: TWUIWindowMode read FWindowMode write SetWindowMode default wmNormal;
    /// Taille de la fenêtre incrustée (wmCompactOverlay)
    property CompactSize: TWUICompactSize read FCompactSize write SetCompactSize default csMedium;
    /// WindowMode a changé fenêtre ouverte (par code, ou Échap qui ramène la fenêtre
    /// normale depuis le plein écran ou l'incrustation)
    property OnWindowModeChange: TNotifyEvent read FOnWindowModeChange write FOnWindowModeChange;
    property Theme: TWUITheme read FTheme write SetTheme default wtDefault;
    /// Fond Mica / Acrylic de la fenêtre (la page devient transparente)
    property Backdrop: TWUIBackdrop read FBackdrop write SetBackdrop default bdNone;
    /// wdCompact : contrôles de saisie et listes en densité compacte (styles natifs
    /// DensityStyles/Compact.xaml). Une boîte TWinUIDialog en wdDefault prend la
    /// densité de la fiche qui l'ouvre.
    property Density: TWUIDensity read FDensity write SetDensity default wdDefault;
    /// Style de la fiche (TWUIStyleManager.StyleNames), autre que celui de l'application ;
    /// '' : celui de l'application. Changé fenêtre ouverte : appliqué aussitôt. Une boîte
    /// TWinUIDialog sans style propre prend celui de la fiche qui l'ouvre. Les aperçus du
    /// designer le prennent. Avec Backdrop (Mica, Acrylic), le fond reste celui de Windows
    property WinUIStyleName: string read FStyleName write SetWinUIStyleName;
  end;

  TWinUIFormClass = class of TWinUIForm;

  // Boutons du ContentDialog : déclarés dans WinUI.Dialogs (TWUIContentDialog),
  // repris ici pour les unités qui n'utilisent que WinUI.Forms
  TWUIDialogButton = WinUI.Dialogs.TWUIDialogButton;
  TWUIDialogButtonEvent = WinUI.Dialogs.TWUIDialogButtonEvent;
  TWUIContentDialog = WinUI.Dialogs.TWUIContentDialog;

const
  dbNone = WinUI.Dialogs.dbNone;
  dbPrimary = WinUI.Dialogs.dbPrimary;
  dbSecondary = WinUI.Dialogs.dbSecondary;
  dbClose = WinUI.Dialogs.dbClose;

type
  /// Boîte de dialogue conçue au designer comme une fiche, affichée par
  /// ShowModal dans un ContentDialog natif, au-dessus de la fenêtre WinUI active.
  /// Les boutons du ContentDialog renvoient PrimaryResult / SecondaryResult /
  /// CloseResult ; un TWUIButton du contenu avec ModalResult la ferme aussi.
  /// Après fermeture, les contrôles gardent leurs valeurs (comme en VCL).
  /// WinUI n'affiche qu'un ContentDialog à la fois par fenêtre : une question (MessageDlg…)
  /// ou une autre boîte ouverte depuis celle-ci l'efface le temps de son affichage, puis
  /// elle revient telle quelle (IWUIStackedDialog de WinUI.Dialogs).
  TWinUIDialog = class(TWinUIForm, IWUIStackedDialog)
  private
    FOwnerWnd: HWND;
    FShowOp: IAsyncOperation_1__ContentDialogResult;
    FSuspending: Boolean;   // masquée pour un autre dialogue : pas de CloseQuery
    FSuspended: Boolean;
    FShowCount: Integer;    // n° d'affichage (clics différés d'un affichage précédent ignorés)
    FOpen: Boolean;         // ContentDialog réellement ouvert (Opened) : Hide possible
    FAborted: Boolean;      // fenêtre en fermeture : boîte fermée, plus rouverte
    FInClosing: Integer;    // dans l'événement Closing (CloseQuery / OnClose)
    FCloseRequested: Boolean; // bouton à résultat mrNone traité par son gestionnaire : fermeture native
    FPrimaryButtonText: string;
    FSecondaryButtonText: string;
    FCloseButtonText: string;
    FDefaultButton: TWUIDialogButton;
    FPrimaryResult: TModalResult;
    FSecondaryResult: TModalResult;
    FCloseResult: TModalResult;
    FPrimaryButtonEnabled: Boolean;
    FSecondaryButtonEnabled: Boolean;
    FDialog: IInspectable;
    FOnPrimaryButtonClick: TWUIDialogButtonEvent;
    FOnSecondaryButtonClick: TWUIDialogButtonEvent;
    FOnCloseButtonClick: TWUIDialogButtonEvent;
    procedure SetPrimaryButtonEnabled(const Value: Boolean);
    procedure SetSecondaryButtonEnabled(const Value: Boolean);
    procedure SetPrimaryButtonText(const Value: string);
    procedure SetSecondaryButtonText(const Value: string);
    procedure SetCloseButtonText(const Value: string);
    function BuildDialogXaml: string;
    function DialogButtonClicked(AButton: TWUIDialogButton): Boolean;
    { IWUIStackedDialog }
    function StackedDialogWnd: HWND;
    function SuspendStackedDialog: Boolean;
    procedure ResumeStackedDialog;
    procedure AbortStackedDialog;
  protected
    // Appelé par Create (fiche du DFM) comme par CreateNew : valeurs par défaut
    procedure InitializeNewForm; override;
  public
    /// Affiche la boîte et attend sa fermeture ; renvoie le ModalResult
    function ShowModal: Integer; override;
    /// ContentDialog affiché (nil en dehors de ShowModal)
    property Dialog: IInspectable read FDialog;
  published
    /// Textes des boutons : modifiables boîte affichée (un texte vide masque le bouton)
    property CloseButtonText: string read FCloseButtonText write SetCloseButtonText;
    property CloseResult: TModalResult read FCloseResult write FCloseResult default mrCancel;
    property DefaultButton: TWUIDialogButton read FDefaultButton write FDefaultButton default dbPrimary;
    /// Bouton principal actif (ex. désactivé tant que la saisie est incomplète)
    property PrimaryButtonEnabled: Boolean read FPrimaryButtonEnabled write SetPrimaryButtonEnabled default True;
    property PrimaryButtonText: string read FPrimaryButtonText write SetPrimaryButtonText;
    property PrimaryResult: TModalResult read FPrimaryResult write FPrimaryResult default mrOk;
    property SecondaryButtonEnabled: Boolean read FSecondaryButtonEnabled write SetSecondaryButtonEnabled default True;
    property SecondaryButtonText: string read FSecondaryButtonText write SetSecondaryButtonText;
    property SecondaryResult: TModalResult read FSecondaryResult write FSecondaryResult default mrNo;
    /// Clic sur le bouton principal : Cancel := True garde la boîte ouverte (validation)
    property OnPrimaryButtonClick: TWUIDialogButtonEvent read FOnPrimaryButtonClick write FOnPrimaryButtonClick;
    property OnSecondaryButtonClick: TWUIDialogButtonEvent read FOnSecondaryButtonClick write FOnSecondaryButtonClick;
    /// Clic sur le bouton de fermeture (aussi Échap) : Cancel := True garde la boîte ouverte
    property OnCloseButtonClick: TWUIDialogButtonEvent read FOnCloseButtonClick write FOnCloseButtonClick;
  end;
  // Comme Vcl.Dialogs : types et constantes non qualifiés pour MessageDlg
  TMsgDlgType = System.UITypes.TMsgDlgType;
  TMsgDlgBtn = System.UITypes.TMsgDlgBtn;
  TMsgDlgButtons = System.UITypes.TMsgDlgButtons;

const
  mtWarning      = System.UITypes.TMsgDlgType.mtWarning;
  mtError        = System.UITypes.TMsgDlgType.mtError;
  mtInformation  = System.UITypes.TMsgDlgType.mtInformation;
  mtConfirmation = System.UITypes.TMsgDlgType.mtConfirmation;
  mtCustom       = System.UITypes.TMsgDlgType.mtCustom;

  mbYes      = System.UITypes.TMsgDlgBtn.mbYes;
  mbNo       = System.UITypes.TMsgDlgBtn.mbNo;
  mbOK       = System.UITypes.TMsgDlgBtn.mbOK;
  mbCancel   = System.UITypes.TMsgDlgBtn.mbCancel;
  mbAbort    = System.UITypes.TMsgDlgBtn.mbAbort;
  mbRetry    = System.UITypes.TMsgDlgBtn.mbRetry;
  mbIgnore   = System.UITypes.TMsgDlgBtn.mbIgnore;
  mbAll      = System.UITypes.TMsgDlgBtn.mbAll;
  mbNoToAll  = System.UITypes.TMsgDlgBtn.mbNoToAll;
  mbYesToAll = System.UITypes.TMsgDlgBtn.mbYesToAll;
  mbHelp     = System.UITypes.TMsgDlgBtn.mbHelp;
  mbClose    = System.UITypes.TMsgDlgBtn.mbClose;

  mbYesNo = [mbYes, mbNo];
  mbYesNoCancel = [mbYes, mbNo, mbCancel];
  mbOKCancel = [mbOK, mbCancel];
  mbAbortRetryIgnore = [mbAbort, mbRetry, mbIgnore];

var
  // Appelé quand la fiche principale est fermée (positionné par WinUI.App)
  WUIMainFormClosed: TProc<TWinUIForm>;
  // Appelé après un changement de WUISetAppTheme (positionné par WinUI.Host : zones
  // TWUIHost ouvertes en wtDefault)
  WUIAppThemeChanged: TProc;

var
  // Titre par défaut et bouton d'interruption de la fenêtre d'attente ; vides : textes
  // du kit dans la langue de Windows (« Chargement en cours », « Arrêter »…)
  WUIBusyTitle: string = '';
  WUIBusyCancelCaption: string = '';

var
  // Libellés des boutons et titres de MessageDlg / InputQuery : ceux de la VCL
  // (Vcl.Consts, traduits par ses fichiers de ressources), modifiables ; les mêmes
  // variables que WinUI.Dialogs
  WUIDialogButtonCaptions: array[TMsgDlgBtn] of string absolute WinUI.Dialogs.WUIDialogButtonCaptions;
  WUIDialogTitles: array[TMsgDlgType] of string absolute WinUI.Dialogs.WUIDialogTitles;

/// Mise en page Align / Anchors façon VCL, en DIP, des contrôles WinUI for Delphi d'un
/// conteneur (fiche WinUI, TWUIHost, conteneur WinUI for Delphi). APPI : DPI des marges VCL.
procedure WUILayoutChildren(AContainer: TWinControl; const AClient, ADesignClient: TSizeF; APPI: Integer);

/// Fiche WinUI active (premier plan), ou à défaut la dernière affichée
function WUIActiveForm: TWinUIForm;

/// Fenêtre d'attente : petite fenêtre sans bordure, centrée sur la fiche active,
/// avec un titre, un anneau de progression et un texte. Les fiches WinUI sont
/// désactivées tant qu'elle est affichée (comme une fenêtre modale), mais l'appel
/// rend la main : le traitement se fait ensuite, sur le thread principal.
/// Les appels s'imbriquent : la fenêtre se ferme au dernier WUIBusyHide.
/// AOnCancel : bouton « Arrêter » (appelé pendant les ProcessMessages du traitement).
/// Une boîte de dialogue ou une fiche modale ouverte pendant l'attente masque la
/// fenêtre le temps de la saisie.
procedure WUIBusyShow(const AText: string; const ATitle: string = ''; const AOnCancel: TProc = nil);
/// Thème de l'application (mode clair / mode nuit) : appliqué aussitôt aux fiches et boîtes
/// WinUI dont Theme vaut wtDefault, ouvertes ou ouvertes ensuite. wtDefault : suit Windows.
/// Propre au module : une DLL WinUI a sa propre copie du kit ; l'exe lui passe son
/// thème en paramètre de la fonction exportée, et la DLL appelle WUISetAppTheme.
procedure WUISetAppTheme(const Value: TWUITheme);
/// Thème de l'application (celui fixé par WUISetAppTheme dans ce module)
function WUIAppTheme: TWUITheme;
/// Thème réellement affiché pour un thème donné (wtDefault : celui de Windows)
function WUIIsDarkTheme(const ATheme: TWUITheme): Boolean;
/// Texte de la fenêtre d'attente (avancement) ; sans effet si elle n'est pas affichée
procedure WUIBusyText(const AText: string);
procedure WUIBusyHide;
function WUIBusyActive: Boolean;
/// Affiche la fenêtre d'attente, laisse quelques images pour qu'elle s'affiche,
/// exécute AProc puis la ferme. Pendant une autre attente : AProc seulement.
procedure WUIBusyRun(const AText: string; const AProc: TProc; const ATitle: string = '');

/// Boîtes de dialogue WinUI 3 (ContentDialog) modales, relais de WinUI.Dialogs : sur la
/// fenêtre WinUI active (fiche ou fenêtre XAML) ; MessageBox Windows si aucune n'est affichée.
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
/// Un ContentDialog ouvert empêche d'en afficher un autre (voir WinUI.Dialogs.WUIDialogBusy)
function WUIDialogBusy(AWnd: HWND = 0): Boolean;

const
  /// Valeur XAML de RequestedTheme
  WUIThemeNames: array[TWUITheme] of string = ('Default', 'Light', 'Dark');

/// Exception levée quand le XAML généré pour un conteneur (fiche, boîte, zone
/// TWUIHost) ne se charge pas
function WUIXamlLoadError(const AName: string; E: Exception): Exception;

implementation

uses
  System.Math,
  System.Generics.Defaults,
  Vcl.Menus,
  WinUI.MenuEntries,
  Winapi.MultiMon,
  System.Win.Registry,
  System.Win.WinRT,
  Winapi.DwmApi,
  Winapi.Foundation,
  Winapi.Microsoft.UI.Xaml.Media,
  Winapi.Microsoft.UI.Text,
  Winapi.Microsoft.UI,        // IconId (ApplyWindowIcon) ; AppWindow : TWUIAppWindow (celui de Xaml)
  WinUI.Interop,
  WinUI.Xaml.Lang;

const
  // Textes visibles du kit : EN / FR / DE / JA
  sXamlLoadError: TXamlText = (
    EN: 'Invalid XAML for %s: %s'#13#10'%s';
    FR: 'XAML invalide pour %s : %s'#13#10'%s';
    DE: 'Ungültiges XAML für %s: %s'#13#10'%s';
    JA: '%s の XAML が無効です: %s'#13#10'%s');
  sDialogNoWindow: TXamlText = (
    EN: 'TWinUIDialog.ShowModal: no WinUI window is displayed.';
    FR: 'TWinUIDialog.ShowModal : aucune fenêtre WinUI n''est affichée.';
    DE: 'TWinUIDialog.ShowModal: es wird kein WinUI-Fenster angezeigt.';
    JA: 'TWinUIDialog.ShowModal: WinUI ウィンドウが表示されていません。');
  sFormAlreadyVisible: TXamlText = (
    EN: 'Cannot make a visible form modal.';
    FR: 'Impossible de rendre modale une fiche déjà visible.';
    DE: 'Ein sichtbares Formular kann nicht modal gemacht werden.';
    JA: '表示されているフォームはモーダルにできません。');
  sDialogShown: TXamlText = (
    EN: 'This dialog box is already displayed.';
    FR: 'Cette boîte de dialogue est déjà affichée.';
    DE: 'Dieses Dialogfeld wird bereits angezeigt.';
    JA: 'このダイアログ ボックスは既に表示されています。');
  sWinUINotStarted: TXamlText = (
    EN: 'WinUI 3 is not started: use Application.Run (WinUI.App).';
    FR: 'WinUI 3 n''est pas démarré : utilisez Application.Run (WinUI.App).';
    DE: 'WinUI 3 ist nicht gestartet: verwenden Sie Application.Run (WinUI.App).';
    JA: 'WinUI 3 が開始されていません: Application.Run (WinUI.App) を使用してください。');
  // fenêtre d'attente : titre et bouton par défaut (WUIBusyTitle / WUIBusyCancelCaption vides)
  sBusyTitle: TXamlText = (EN: 'Loading'; FR: 'Chargement en cours'; DE: 'Wird geladen'; JA: '読み込み中');
  sBusyCancel: TXamlText = (EN: 'Stop'; FR: 'Arrêter'; DE: 'Abbrechen'; JA: '中止');

var
  // Fiches dont la fenêtre WinUI est ouverte, dans l'ordre d'affichage
  GLiveForms: TList<TWinUIForm>;
  // Thème de l'application (WUISetAppTheme), pour les fiches en wtDefault
  GAppTheme: TWUITheme = wtDefault;
  // Mise à jour des actions : la boucle WinUI n'a pas d'« idle » VCL
  // (TApplication.DoActionIdle), on utilise un minuteur Windows.
  GActionTimer: UINT_PTR;
  GUpdatingActions: Boolean;
  // Fenêtre d'attente (WUIBusyShow)
  GBusyCount: Integer;           // WUIBusyShow / WUIBusyHide imbriqués
  GBusyWindow: IWindow;
  GBusyInner: IInspectable;
  GBusyOuter: IInspectable;
  GBusyContent: IFrameworkElement;
  GBusyWnd: HWND;
  GBusyOwner: HWND;              // fenêtre sur laquelle elle est centrée
  GBusyDisabled: TArray<HWND>;   // fiches désactivées pendant l'attente
  GBusyCancel: TProc;
  GBusyClosing: Boolean;
  GBusySuspended: Boolean;       // masquée pendant une boîte de dialogue

const
  ACTION_UPDATE_MS = 200;

procedure ActionTimerProc(Wnd: HWND; Msg: UINT; IdEvent: UINT_PTR; Time: DWORD); stdcall;
begin
  if GUpdatingActions or (GLiveForms = nil) then
    Exit;
  GUpdatingActions := True;
  try
    for var F in GLiveForms.ToArray do
      if (F.FHandleWnd <> 0) and IsWindowEnabled(F.FHandleWnd) then
        F.UpdateActions;
  except
    on E: Exception do
    begin
      // pas de rafale de messages : le minuteur est suspendu pendant l'affichage
      KillTimer(0, GActionTimer);
      GActionTimer := 0;
      WUIShowException(E);
      if (GLiveForms <> nil) and (GLiveForms.Count > 0) then
        GActionTimer := SetTimer(0, 0, ACTION_UPDATE_MS, @ActionTimerProc);
    end;
  end;
  GUpdatingActions := False;
end;

{ Fond de la fenêtre pendant un agrandissement : le contenu WinUI est rendu
  de façon asynchrone dans une fenêtre enfant (DesktopChildSiteBridge). La bande
  découverte par l'agrandissement est d'abord peinte par la fenêtre principale,
  avec le blanc système de sa classe : flash blanc le long des bords et de la
  barre de commandes. On la peint avec le fond réel de la page WinUI. }

function SystemUsesDarkApps: Boolean;
var
  Reg: TRegistry;
begin
  Result := False;
  Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly('Software\Microsoft\Windows\CurrentVersion\Themes\Personalize') and
      Reg.ValueExists('AppsUseLightTheme') then
      Result := Reg.ReadInteger('AppsUseLightTheme') = 0;
  finally
    Reg.Free;
  end;
end;

{ Désactivation après la sortie de la souris }

// Une fenêtre WinUI désactivée (EnableWindow) alors que la souris est dessus ne reçoit
// jamais la sortie du pointeur : WinUI garde sa dernière position et la rejoue toutes
// les 500 ms dans toutes les fenêtres du thread (CCoreServices::ReplayPreviousPointerUpdate).
// Le survol quitte alors l'élément pressé dans une autre fenêtre : élément de menu sans
// Click, survol qui clignote. Une fiche modale, la fenêtre d'attente ou une modale VCL
// laissent donc cette fenêtre active, contenu sans clic (WUIBlockWindowInput), et ne la
// désactivent qu'une fois la souris sortie depuis 150 ms, ou aussitôt si elle est
// activée (clic dans sa barre de titre : la fenêtre modale reprend le premier plan).
type
  TWUIDeferKind = (
    dkModal,   // TWinUIForm.ShowModal : réactivée avec les autres à la fermeture
    dkBusy,    // fenêtre d'attente : réactivée à la fin de l'attente
    dkVcl);    // modale VCL (DisableTaskWindows) : réactivée par EnableTaskWindows
  TWUIDeferredDisable = record
    Wnd: HWND;
    Kind: TWUIDeferKind;
    Modal: TWinUIForm;   // dkModal : la fiche modale
    Front: HWND;         // dkVcl : la fenêtre modale
    Pos: TPoint;         // souris à la mise en attente
    OutSince: UInt64;    // souris hors de la fenêtre depuis (0 : dessus)
  end;

var
  GDeferred: TArray<TWUIDeferredDisable>;
  GDeferTimer: UINT_PTR;

function IsDisableDeferred(AWnd: HWND): Boolean;
begin
  for var D in GDeferred do
    if D.Wnd = AWnd then
      Exit(True);
  Result := False;
end;

procedure RemoveDeferred(AIndex: Integer; AUnblock: Boolean);
begin
  var H := GDeferred[AIndex].Wnd;
  Delete(GDeferred, AIndex, 1);
  if AUnblock and IsWindow(H) then
    WUIBlockWindowInput(H, False);
end;

// Désactivation faite : la fenêtre rejoint la liste de ce qui la réactivera
procedure DisableDeferredNow(const D: TWUIDeferredDisable);
begin
  // fiche : pas de nouvelle attente à ce WM_ENABLE (WindowSubclassProc), jusqu'à sa réactivation
  if GLiveForms <> nil then
    for var F in GLiveForms do
      if F.FHandleWnd = D.Wnd then
        F.FVclDisableDone := True;
  EnableWindow(D.Wnd, False);
  case D.Kind of
    dkModal:
      D.Modal.FDisabledWnds := D.Modal.FDisabledWnds + [D.Wnd];
    dkBusy:
      if not TArray.Contains<HWND>(GBusyDisabled, D.Wnd) then
        GBusyDisabled := GBusyDisabled + [D.Wnd];
  end;
end;

function DeferredFront(const D: TWUIDeferredDisable): HWND;
begin
  case D.Kind of
    dkModal: Result := D.Modal.FHandleWnd;
    dkBusy:
      if GBusySuspended then
        Result := 0     // fenêtre d'attente masquée (boîte de dialogue)
      else
        Result := GBusyWnd;
  else
    Result := D.Front;
  end;
end;

// Position de la fenêtre AWnd dans GDeferred ; -1 : absente
function DeferredIndex(AWnd: HWND): Integer;
begin
  for var I := 0 to High(GDeferred) do
    if GDeferred[I].Wnd = AWnd then
      Exit(I);
  Result := -1;
end;

procedure DeferTick(Wnd: HWND; Msg: UINT; Id: UINT_PTR; Time: DWORD); stdcall;
var
  P: TPoint;
  I: Integer;
begin
  // aucune exception ne doit sortir d'une procédure de minuteur
  try
  GetCursorPos(P);
  // une seule fois, avant la boucle : WindowFromPoint envoie WM_NCHITTEST
  var Under := GetAncestor(WindowFromPoint(P), GA_ROOT);
  // Copie : EnableWindow et SetForegroundWindow envoient des messages synchrones qui
  // peuvent modifier GDeferred ; chaque entrée est retrouvée par sa fenêtre.
  for var Item in Copy(GDeferred) do
  begin
    I := DeferredIndex(Item.Wnd);
    if I < 0 then
      Continue;
    var D := GDeferred[I];
    if not IsWindow(D.Wnd) then
    begin
      RemoveDeferred(I, False);
      Continue;
    end;
    // modale étrangère fermée entre-temps (fenêtre modale masquée ou détruite ; à défaut
    // de fenêtre connue, plus de modale VCL) : la fenêtre reste active
    if (D.Kind = dkVcl) and (((D.Front <> 0) and (not IsWindow(D.Front) or not IsWindowVisible(D.Front))) or
       ((D.Front = 0) and (Application.ModalLevel = 0))) then
    begin
      RemoveDeferred(I, True);
      Continue;
    end;
    var Activated := GetForegroundWindow = D.Wnd;
    if not Activated then
    begin
      if (P = D.Pos) or (Under = D.Wnd) then
      begin
        GDeferred[I].OutSince := 0;
        Continue;
      end;
      if D.OutSince = 0 then
      begin
        GDeferred[I].OutSince := GetTickCount64;
        Continue;
      end;
      if GetTickCount64 - D.OutSince < 150 then
        Continue;
    end;
    RemoveDeferred(I, True);
    DisableDeferredNow(D);
    var Front := DeferredFront(D);
    if Activated and (Front <> 0) and IsWindow(Front) and IsWindowEnabled(Front) then
      SetForegroundWindow(Front);
  end;
  if (GDeferred = nil) and (GDeferTimer <> 0) then
  begin
    KillTimer(0, GDeferTimer);
    GDeferTimer := 0;
  end;
  except
    on E: Exception do
    begin
      // pas de rafale de messages : le minuteur est suspendu pendant l'affichage
      if GDeferTimer <> 0 then
        KillTimer(0, GDeferTimer);
      GDeferTimer := 0;
      WUIShowException(E);
      if (GDeferred <> nil) and (GDeferTimer = 0) then
        GDeferTimer := SetTimer(0, 0, 40, @DeferTick);
    end;
  end;
end;

// Fenêtre AWnd sous la souris à désactiver : attente de la sortie de la souris. False
// (à désactiver tout de suite) si son contenu ne peut pas être rendu insensible aux clics.
function DeferDisable(AWnd: HWND; AKind: TWUIDeferKind; AModal: TWinUIForm; AFront: HWND): Boolean;
var
  D: TWUIDeferredDisable;
begin
  Result := IsDisableDeferred(AWnd);
  if Result or not WUIBlockWindowInput(AWnd, True) then
    Exit;
  D.Wnd := AWnd;
  D.Kind := AKind;
  D.Modal := AModal;
  D.Front := AFront;
  GetCursorPos(D.Pos);
  D.OutSince := 0;
  GDeferred := GDeferred + [D];
  if GDeferTimer = 0 then
    GDeferTimer := SetTimer(0, 0, 40, @DeferTick);
  Result := True;
end;

// Fenêtre racine sous la souris
function RootUnderCursor: HWND;
var
  P: TPoint;
begin
  GetCursorPos(P);
  Result := GetAncestor(WindowFromPoint(P), GA_ROOT);
end;

// Fin de la modale ou de l'attente : les fenêtres encore en attente restent actives
procedure CancelDeferred(AKind: TWUIDeferKind; AModal: TWinUIForm = nil; AOnly: HWND = 0);
begin
  for var I := High(GDeferred) downto 0 do
    if (GDeferred[I].Kind = AKind) and ((AModal = nil) or (GDeferred[I].Modal = AModal)) and
       ((AOnly = 0) or (GDeferred[I].Wnd = AOnly)) then
      RemoveDeferred(I, True);
end;

// WUIBlockWindowInput : fiches WinUI de ce module
function FormInputBlocker(AWnd: HWND; ABlocked: Boolean): Boolean;
begin
  Result := False;
  if GLiveForms <> nil then
    for var F in GLiveForms do
      if (F.FHandleWnd = AWnd) and (F.FContent <> nil) then
      begin
        // conteneur créé par la fiche (menu + racine) : toujours sensible aux clics
        // en dehors du blocage, rien à mémoriser
        WUISetContentInputBlocked(F.FContent, ABlocked);
        Exit(True);
      end;
end;

// Sous-classement classique (SetWindowSubclass n'est pas disponible sans
// manifeste comctl32 v6) : procédure d'origine de WinUI et fiche par fenêtre
type
  TWUIWndHook = class
    OldProc: Pointer;
    Form: TWinUIForm;   // nil une fois la fiche détachée (fenêtre fermée)
    LastColor: TColor;
  end;

var
  GWndHooks: TObjectDictionary<HWND, TWUIWndHook>;

// Constraints de la fiche (comme une TForm VCL : taille extérieure, en pixels de
// conception) appliquées à la fenêtre WinUI, au DPI de son écran
procedure ApplyConstraints(AForm: TWinUIForm; Wnd: HWND; MMI: PMinMaxInfo);
var
  Dpi, PPI: Integer;
  C: TSizeConstraints;
begin
  // plein écran, incrustation : la taille est celle du présentateur
  if AForm.FWindowMode <> wmNormal then
    Exit;
  C := AForm.Constraints;
  Dpi := GetDpiForWindow(Wnd);
  if Dpi = 0 then
    Dpi := 96;
  PPI := AForm.CurrentPPI;
  if PPI <= 0 then
    PPI := 96;
  if C.MinWidth > 0 then
    MMI.ptMinTrackSize.X := MulDiv(C.MinWidth, Dpi, PPI);
  if C.MinHeight > 0 then
    MMI.ptMinTrackSize.Y := MulDiv(C.MinHeight, Dpi, PPI);
  if C.MaxWidth > 0 then
    MMI.ptMaxTrackSize.X := MulDiv(C.MaxWidth, Dpi, PPI);
  if C.MaxHeight > 0 then
    MMI.ptMaxTrackSize.Y := MulDiv(C.MaxHeight, Dpi, PPI);
end;

function WindowSubclassProc(Wnd: HWND; Msg: UINT; WParam: WPARAM; LParam: LPARAM): LRESULT; stdcall;
var
  Hook: TWUIWndHook;
  R: TRect;
  Br: HBRUSH;
begin
  if (GWndHooks = nil) or not GWndHooks.TryGetValue(Wnd, Hook) then
    Exit(DefWindowProc(Wnd, Msg, WParam, LParam));
  case Msg of
    WM_ERASEBKGND:
      begin
        if Hook.Form <> nil then
          Hook.LastColor := Hook.Form.LiveBackColor;
        GetClientRect(Wnd, R);
        Br := CreateSolidBrush(ColorToRGB(Hook.LastColor));
        FillRect(HDC(WParam), R, Br);
        DeleteObject(Br);
        Exit(1);
      end;
    WM_GETMINMAXINFO:
      begin
        Result := CallWindowProc(Hook.OldProc, Wnd, Msg, WParam, LParam);
        if Hook.Form <> nil then
          ApplyConstraints(Hook.Form, Wnd, PMinMaxInfo(LParam));
        Exit;
      end;
    WM_ENABLE:
      // Désactivée par une fenêtre modale VCL (TForm.ShowModal : DisableTaskWindows)
      // alors que la souris est dessus : voir TWinUIForm.WMWUIModalHover
      if Hook.Form <> nil then
        if WParam <> 0 then
          Hook.Form.FVclDisableDone := False
        // toute désactivation qui ne vient pas du kit (ses fiches modales et sa fenêtre
        // d'attente attendent déjà la sortie de la souris, ou désactivent avec
        // FVclDisableDone) : modale VCL, MessageBox Windows, fenêtre modale d'une DLL
        else if not Hook.Form.FVclDisableDone and not IsDisableDeferred(Wnd) and
           (GBusyWnd = 0) and Hook.Form.HandleAllocated and (RootUnderCursor = Wnd) then
          // même test que le reste du correctif : fenêtre réellement sous la souris
          // (pas une autre fenêtre placée au-dessus de son rectangle)
          PostMessage(Hook.Form.Handle, WM_WUI_MODALHOVER, 0, 0);
    WM_NCDESTROY:
      begin
        var Old := Hook.OldProc;
        SetWindowLongPtr(Wnd, GWLP_WNDPROC, LONG_PTR(Old));
        GWndHooks.Remove(Wnd);
        Exit(CallWindowProc(Old, Wnd, Msg, WParam, LParam));
      end;
  end;
  Result := CallWindowProc(Hook.OldProc, Wnd, Msg, WParam, LParam);
end;

procedure HookWindow(Wnd: HWND; AForm: TWinUIForm);
var
  Hook: TWUIWndHook;
begin
  if GWndHooks = nil then
    GWndHooks := TObjectDictionary<HWND, TWUIWndHook>.Create([doOwnsValues]);
  Hook := TWUIWndHook.Create;
  Hook.Form := AForm;
  Hook.LastColor := AForm.LiveBackColor;
  GWndHooks.AddOrSetValue(Wnd, Hook);
  Hook.OldProc := Pointer(SetWindowLongPtr(Wnd, GWLP_WNDPROC, LONG_PTR(@WindowSubclassProc)));
end;

// La fenêtre peut survivre un instant à la fiche : on garde la dernière couleur
procedure UnhookWindowForm(Wnd: HWND);
var
  Hook: TWUIWndHook;
begin
  if (GWndHooks <> nil) and GWndHooks.TryGetValue(Wnd, Hook) then
    Hook.Form := nil;
end;

function TWinUIForm.LiveBackColor: TColor;
var
  Panel: IPanel;
  Brush: ISolidColorBrush;
begin
  // fond réel (ApplicationPageBackgroundThemeBrush, suit le thème)
  try
    if (FContent <> nil) and Supports(FContent, IPanel, Panel) and
      Supports(Panel.Background, ISolidColorBrush, Brush) then
    begin
      var C := Brush.get_Color;
      if C.A = 255 then
        Exit(RGB(C.R, C.G, C.B));
    end;
  except
    // fenêtre en cours de destruction : couleur par défaut du thème
  end;
  if WUIIsDarkTheme(EffectiveTheme) then
    Result := TColor($202020)
  else
    Result := TColor($F3F3F3);
end;

procedure StartActionTimer;
begin
  if GActionTimer = 0 then
    GActionTimer := SetTimer(0, 0, ACTION_UPDATE_MS, @ActionTimerProc);
end;

procedure StopActionTimerIfIdle;
begin
  if (GActionTimer <> 0) and ((GLiveForms = nil) or (GLiveForms.Count = 0)) then
  begin
    KillTimer(0, GActionTimer);
    GActionTimer := 0;
  end;
end;

function WUIXamlLoadError(const AName: string; E: Exception): Exception;
begin
  Result := Exception.CreateFmt(XT(sXamlLoadError), [AName, E.Message, WUIRestrictedErrorText]);
end;

// Fiche dont la fenêtre est AWnd (fenêtre d'attente : la fiche sur laquelle elle est
// centrée) ; nil : aucune
function FormOfWindow(AWnd: HWND): TWinUIForm;
begin
  Result := nil;
  if GLiveForms = nil then
    Exit;
  if (GBusyWnd <> 0) and (AWnd = GBusyWnd) then
    AWnd := GBusyOwner;
  for var F in GLiveForms do
    if F.FHandleWnd = AWnd then
      Exit(F);
end;

// Fiche affichée la plus récente ; nil : aucune
function LastForm: TWinUIForm;
begin
  if (GLiveForms = nil) or (GLiveForms.Count = 0) then
    Result := nil
  else
    Result := GLiveForms.Last;
end;

function WUIActiveForm: TWinUIForm;
begin
  Result := FormOfWindow(GetForegroundWindow);
  if Result = nil then
    Result := LastForm;
end;

{ Fenêtre d'attente }

const
  BUSY_WIDTH = 360;           // DIP
  BUSY_HEIGHT = 190;
  BUSY_CANCEL_HEIGHT = 52;    // bouton Arrêter

procedure BusyDisableForms;
begin
  GBusyDisabled := nil;
  if GLiveForms = nil then
    Exit;
  // fiche sous la souris : désactivée après sa sortie (voir DeferDisable)
  var Under := RootUnderCursor;
  for var F in GLiveForms do
    if (F.FHandleWnd <> 0) and IsWindowEnabled(F.FHandleWnd) and
       not ((F.FHandleWnd = Under) and DeferDisable(Under, dkBusy, nil, 0)) then
    begin
      EnableWindow(F.FHandleWnd, False);
      GBusyDisabled := GBusyDisabled + [F.FHandleWnd];
    end;
end;

procedure BusyEnableForms;
begin
  CancelDeferred(dkBusy);
  for var H in GBusyDisabled do
    if IsWindow(H) then
      EnableWindow(H, True);
  GBusyDisabled := nil;
end;

// Taille selon le DPI, centrée sur la fiche (ou l'écran), dans la zone de travail
procedure BusyPlace;
var
  Dpi: Cardinal;
  R, Work: TRect;
  W, H, X, Y: Integer;
  Ref: HWND;
  MI: TMonitorInfo;
begin
  if GBusyWnd = 0 then
    Exit;
  Ref := GBusyOwner;
  if (Ref = 0) or not IsWindow(Ref) then
    Ref := GBusyWnd;
  Dpi := GetDpiForWindow(Ref);
  if Dpi = 0 then
    Dpi := 96;
  W := MulDiv(BUSY_WIDTH, Dpi, 96);
  H := BUSY_HEIGHT;
  if Assigned(GBusyCancel) then
    Inc(H, BUSY_CANCEL_HEIGHT);
  H := MulDiv(H, Dpi, 96);
  MI.cbSize := SizeOf(MI);
  GetMonitorInfo(MonitorFromWindow(Ref, MONITOR_DEFAULTTONEAREST), @MI);
  Work := MI.rcWork;
  if Ref <> GBusyWnd then
    GetWindowRect(Ref, R)
  else
    R := Work;
  X := EnsureRange(R.Left + (R.Width - W) div 2, Work.Left, Max(Work.Left, Work.Right - W));
  Y := EnsureRange(R.Top + (R.Height - H) div 2, Work.Top, Max(Work.Top, Work.Bottom - H));
  SetWindowPos(GBusyWnd, 0, X, Y, W, H, SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
end;

function BusyXaml(const ATitle, AText: string; ACancel: Boolean): string;
begin
  Result := '<Grid ' + WUI_XMLNS + ' Background="{ThemeResource SolidBackgroundFillColorBaseBrush}"' +
    ' Padding="24,20,24,20"><StackPanel VerticalAlignment="Center" Spacing="16">' +
    '<TextBlock Style="{StaticResource SubtitleTextBlockStyle}" HorizontalAlignment="Center"' +
    ' TextAlignment="Center" TextTrimming="CharacterEllipsis" Text="' + WUIXamlText(ATitle) + '"/>' +
    '<ProgressRing IsActive="True" Width="40" Height="40" HorizontalAlignment="Center"/>' +
    '<TextBlock x:Name="wui__texte" Style="{StaticResource CaptionTextBlockStyle}"' +
    ' HorizontalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap" MaxLines="2"' +
    ' Text="' + WUIXamlText(AText) + '"/>';
  if ACancel then
  begin
    var Cap := WUIBusyCancelCaption;
    if Cap = '' then
      Cap := XT(sBusyCancel);
    Result := Result + '<Button x:Name="wui__arreter" HorizontalAlignment="Center" MinWidth="120"' +
      ' Content="' + WUIXamlText(Cap) + '"/>';
  end;
  Result := Result + '</StackPanel></Grid>';
end;

// Fermeture : les fiches sont réactivées AVANT (sinon Windows active une autre
// application, comme pour une fiche modale), puis la fiche reprend le premier plan
procedure BusyRelease;
var
  Owner: HWND;
begin
  Owner := GBusyOwner;
  BusyEnableForms;
  if GBusyWindow <> nil then
  begin
    GBusyClosing := True;
    try
      try
        GBusyWindow.Close;
      except
      end;
    finally
      GBusyClosing := False;
    end;
  end;
  // Même ordre que TWinUIForm : contenu, fenêtre (enveloppe), puis objets interne et
  // externe de l'agrégation COM. L'enveloppe libérée après eux appellerait un objet
  // détruit (violation d'accès dans IntfClear, selon la réutilisation de la mémoire).
  // libérations différées, dans cet ordre (comme HandleWindowClosed) : on peut être
  // dans un événement de cette fenêtre (bouton Arrêter, Alt+F4)
  WUIDeferRelease(GBusyContent);
  WUIDeferRelease(GBusyWindow);
  WUIDeferRelease(GBusyInner);
  WUIDeferRelease(GBusyOuter);
  GBusyContent := nil;
  GBusyWindow := nil;
  GBusyInner := nil;
  GBusyOuter := nil;
  GBusyWnd := 0;
  GBusyOwner := 0;
  GBusyCancel := nil;
  GBusySuspended := False;
  if (Owner <> 0) and IsWindow(Owner) and IsWindowEnabled(Owner) then
    SetForegroundWindow(Owner);
end;

procedure WUIBusyShow(const AText, ATitle: string; const AOnCancel: TProc);
var
  Owner: TWinUIForm;
  Title: string;
  Corner: DWORD;
  Btn: IInspectable;
begin
  Inc(GBusyCount);
  if GBusyCount > 1 then
  begin
    WUIBusyText(AText);
    Exit;
  end;
  Title := ATitle;
  if Title = '' then
    Title := WUIBusyTitle;
  if Title = '' then
    Title := XT(sBusyTitle);
  GBusyCancel := AOnCancel;
  Owner := WUIActiveForm;
  if Owner <> nil then
    GBusyOwner := Owner.FHandleWnd
  else
    GBusyOwner := 0;
  try
    GBusyOuter := TInspectableObject.Create;
    GBusyWindow := TWindow.Factory.CreateInstance(GBusyOuter, GBusyInner);
    GBusyWnd := WUIWindowHandle(GBusyInner);
    if GBusyWnd = 0 then
      GBusyWnd := WUIWindowHandle(GBusyWindow);
    // sans barre de titre ni bordure de redimensionnement, coins arrondis (Windows 11)
    SetWindowLong(GBusyWnd, GWL_STYLE, Integer((Cardinal(GetWindowLong(GBusyWnd, GWL_STYLE)) and not
      (WS_CAPTION or WS_THICKFRAME or WS_SYSMENU or WS_MINIMIZEBOX or WS_MAXIMIZEBOX)) or WS_POPUP));
    Corner := DWMWCP_ROUND;
    DwmSetWindowAttribute(GBusyWnd, DWMWA_WINDOW_CORNER_PREFERENCE, @Corner, SizeOf(Corner));
    // au-dessus de la fiche, sans bouton dans la barre des tâches
    if GBusyOwner <> 0 then
      SetWindowLongPtr(GBusyWnd, GWLP_HWNDPARENT, LONG_PTR(GBusyOwner));
    GBusyContent := WUILoadXaml(BusyXaml(Title, AText, Assigned(AOnCancel))) as IFrameworkElement;
    if (Owner <> nil) and (Owner.EffectiveTheme <> wtDefault) then
      GBusyContent.RequestedTheme := ElementTheme(Ord(Owner.EffectiveTheme))
    else if WUIAppTheme <> wtDefault then
      GBusyContent.RequestedTheme := ElementTheme(Ord(WUIAppTheme));
    Btn := GBusyContent.FindName(TWindowsString('wui__arreter'));
    if Btn <> nil then
      (Btn as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
        procedure
        begin
          // copie locale : un WUIBusyHide appelé par l'annulation libère GBusyCancel
          var Annule := GBusyCancel;
          if Assigned(Annule) then
            Annule();
        end));
    GBusyWindow.Content := GBusyContent as IUIElement;
    // Alt+F4 : la fenêtre reste (le traitement continue), l'interruption est demandée
    GBusyWindow.add_Closed(TWUIWindowClosedHandler.Create(
      function: Boolean
      begin
        Result := not GBusyClosing;
        var Annule := GBusyCancel;
        if Result and Assigned(Annule) then
          Annule();
      end));
    GBusyWindow.Title := TWindowsString(Title);
    BusyDisableForms;
    BusyPlace;
    GBusyWindow.Activate;
    // le premier Activate applique la taille par défaut de WinUI
    BusyPlace;
  except
    // fenêtre d'attente indisponible : le traitement se fait sans elle
    BusyRelease;
  end;
end;

procedure WUIBusyText(const AText: string);
var
  E: IInspectable;
begin
  if GBusyContent = nil then
    Exit;
  try
    E := GBusyContent.FindName(TWindowsString('wui__texte'));
    if E <> nil then
      (E as ITextBlock).Text := TWindowsString(AText);
  except
  end;
end;

procedure WUIBusyHide;
begin
  if GBusyCount = 0 then
    Exit;
  Dec(GBusyCount);
  if GBusyCount = 0 then
    BusyRelease;
end;

function WUIBusyActive: Boolean;
begin
  Result := GBusyCount > 0;
end;

procedure WUIBusyRun(const AText: string; const AProc: TProc; const ATitle: string);
var
  Debut: Cardinal;
begin
  if GBusyCount > 0 then
  begin
    AProc();
    Exit;
  end;
  WUIBusyShow(AText, ATitle);
  try
    // quelques images pour que la fenêtre s'affiche avant le traitement
    Debut := GetTickCount;
    if not WUIProcessMessagesUntil(
      function: Boolean
      begin
        Result := GetTickCount - Debut >= 80;
      end) then
      Exit;   // fin de l'application
    AProc();
  finally
    WUIBusyHide;
  end;
end;

// Boîte de dialogue ou fiche modale pendant l'attente : la fenêtre d'attente est
// masquée et les fiches réactivées le temps de la saisie
// Seule la fiche de l'attente (celle qui porte la boîte) est réactivée : les autres
// restent bloquées, aucun traitement ne peut être relancé pendant la saisie. Sans
// fiche connue, toutes le sont (la boîte doit rester utilisable).
function BusySuspend: Boolean;
begin
  Result := (GBusyWnd <> 0) and not GBusySuspended;
  if not Result then
    Exit;
  GBusySuspended := True;
  if (GBusyOwner <> 0) and IsWindow(GBusyOwner) then
  begin
    CancelDeferred(dkBusy, nil, GBusyOwner);
    EnableWindow(GBusyOwner, True);
  end
  else
    BusyEnableForms;
  Winapi.Windows.ShowWindow(GBusyWnd, SW_HIDE);
  if (GBusyOwner <> 0) and IsWindow(GBusyOwner) then
    SetForegroundWindow(GBusyOwner);
end;

procedure BusyResume(ASuspended: Boolean);
begin
  if not ASuspended or not GBusySuspended then
    Exit;
  GBusySuspended := False;
  // fenêtre d'attente détruite entre-temps (fiche propriétaire fermée) : fin de l'attente
  if (GBusyWnd = 0) or not IsWindow(GBusyWnd) then
  begin
    BusyEnableForms;
    Exit;
  end;
  // même condition que BusySuspend : seule la fiche de l'attente avait été réactivée
  if (GBusyOwner <> 0) and IsWindow(GBusyOwner) then
  begin
    // sous la souris (fermeture de la boîte) : désactivée après sa sortie
    if not ((GBusyOwner = RootUnderCursor) and DeferDisable(GBusyOwner, dkBusy, nil, 0)) then
    begin
      EnableWindow(GBusyOwner, False);
      // absente de la liste si sa désactivation était encore en attente à la suspension
      if not TArray.Contains<HWND>(GBusyDisabled, GBusyOwner) then
        GBusyDisabled := GBusyDisabled + [GBusyOwner];
    end;
  end
  else
    BusyDisableForms;
  Winapi.Windows.ShowWindow(GBusyWnd, SW_SHOW);
  SetForegroundWindow(GBusyWnd);
end;

{ Dialogues (WinUI.Dialogs) : les fiches WinUI sont des hôtes possibles }

// Fiche dont la fenêtre est AForeground (fenêtre d'attente au premier plan : la fiche
// sur laquelle elle est centrée) ; AAny : à défaut, la plus récente
function FormDialogHost(AForeground: HWND; AAny: Boolean; out AHost: TWUIDialogHost): Boolean;
var
  Form: TWinUIForm;
begin
  AHost := Default(TWUIDialogHost);
  if AAny then
    Form := LastForm
  else
    Form := FormOfWindow(AForeground);
  Result := (Form <> nil) and (Form.FRoot <> nil);
  if not Result then
    Exit;
  AHost.Wnd := Form.FHandleWnd;
  AHost.Root := Form.FRoot as IUIElement;
  AHost.Theme := ElementTheme(Ord(Form.EffectiveTheme));
end;

{ TWinUIForm }

constructor TWinUIForm.CreateNew(AOwner: TComponent; Dummy: Integer);
begin
  inherited;
  // Fond Fluent (ApplicationPageBackgroundThemeBrush, thème clair) dans le designer
  Color := $00F3F3F3;
  FCompactSize := csMedium;
end;

destructor TWinUIForm.Destroy;
begin
  if FWindow <> nil then
    CloseWinUIWindow;
  // après la fermeture (Window.Closed doit encore être traité) : les gestionnaires
  // livrés ensuite par WinUI ne touchent plus la fiche
  if FAlive <> nil then
    FAlive.Kill;
  if GLiveForms <> nil then
    GLiveForms.Remove(Self);
  StopActionTimerIfIdle;
  inherited;
end;

function TWinUIForm.Alive: IWUIAlive;
begin
  if FAlive = nil then
    FAlive := WUINewAlive;
  Result := FAlive;
end;

procedure TWinUIForm.UpdateActions;
var
  Seen: TList<TWUICustomContextFlyout>;   // menu partagé : mis à jour une fois

  procedure UpdateMenu(AItem: TMenuItem);
  begin
    for var I := 0 to AItem.Count - 1 do
    begin
      AItem[I].InitiateAction;
      UpdateMenu(AItem[I]);
    end;
  end;

  procedure TraverseClients(Container: TWinControl);
  var
    Control: Vcl.Controls.TControl;
  begin
    for var I := 0 to Container.ControlCount - 1 do
    begin
      Control := Container.Controls[I];
      if (csActionClient in Control.ControlStyle) and Control.Visible then
        Control.InitiateAction;
      if (Control is TWUIControl) and (TWUIControl(Control).PopupMenu <> nil) then
      begin
        UpdateMenu(TWUIControl(Control).PopupMenu.Items);
        TWUIControl(Control).CheckMenuChanges;
      end;
      if (Control is TWUIControl) and (TWUIControl(Control).ContextMenu <> nil) and
        not Seen.Contains(TWUIControl(Control).ContextMenu) then
      begin
        Seen.Add(TWUIControl(Control).ContextMenu);
        TWUIControl(Control).ContextMenu.UpdateActions;
      end;
      if (Control is TWinControl) and (TWinControl(Control).ControlCount > 0) then
        TraverseClients(TWinControl(Control));
    end;
  end;

begin
  // TCustomForm.UpdateActions ne fait rien : la fiche VCL n'est jamais « Showing »
  if (csDesigning in ComponentState) or (FWindow = nil) then
    Exit;
  InitiateAction;
  // Tous les niveaux : WinUI ne prévient pas de l'ouverture d'un sous-menu
  if Menu <> nil then
    UpdateMenu(Menu.Items);
  // Checked / Visible changés par code : TMenuItem ne le signale pas
  if FMenuBinding <> nil then
    FMenuBinding.CheckChanges;
  Seen := TList<TWUICustomContextFlyout>.Create;
  try
    TraverseClients(Self);
  finally
    Seen.Free;
  end;
end;

// Dialogues : ceux de WinUI.Dialogs (la fenêtre d'attente est masquée le temps de la
// saisie par WUIDialogBefore / WUIDialogAfter)
procedure ShowMessage(const Msg: string);
begin
  WinUI.Dialogs.ShowMessage(Msg);
end;

function MessageDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons): Integer;
begin
  Result := WinUI.Dialogs.MessageDlg(Msg, DlgType, Buttons);
end;

function MessageDlg(const Msg: string; DlgType: TMsgDlgType; Buttons: TMsgDlgButtons;
  HelpCtx: Longint): Integer;
begin
  Result := WinUI.Dialogs.MessageDlg(Msg, DlgType, Buttons, HelpCtx);
end;

function InputQuery(const ACaption, APrompt: string; var Value: string): Boolean;
begin
  Result := WinUI.Dialogs.InputQuery(ACaption, APrompt, Value);
end;

function WUIButtonsDlg(const Msg: string; DlgType: TMsgDlgType; const Captions: TArray<string>;
  const Results: TArray<Integer>): Integer;
begin
  Result := WinUI.Dialogs.WUIButtonsDlg(Msg, DlgType, Captions, Results);
end;

function WUIButtonsDlg(const Msg: string; DlgType: TMsgDlgType; const Captions: TArray<string>;
  const Results: TArray<Integer>; const ATitle: string): Integer;
begin
  Result := WinUI.Dialogs.WUIButtonsDlg(Msg, DlgType, Captions, Results, ATitle);
end;

function WUIDialogBusy(AWnd: HWND): Boolean;
begin
  Result := WinUI.Dialogs.WUIDialogBusy(AWnd);
end;

// EnumThreadWindows (ShowModal) : désactive une fenêtre visible et active du thread
function DisableThreadWindow(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
var
  Form: TWinUIForm;
  Cls: array[0..63] of Char;
begin
  Result := True;
  Form := TWinUIForm(Param);
  if (Wnd = Form.FHandleWnd) or IsDisableDeferred(Wnd) or not IsWindowVisible(Wnd) or
     not IsWindowEnabled(Wnd) then
    Exit;
  // Fenêtre cachée (taille nulle) de TApplication, de ce module ou de l'application
  // hôte : laissée active. Désactivée, WinUI ne traite plus la sortie du pointeur de la
  // fiche sous la souris (rejouée ensuite toutes les 500 ms) et, si la fiche modale est
  // déjà affichée, plus aucune de ses entrées.
  GetClassName(Wnd, Cls, Length(Cls));
  if string(Cls) = 'TApplication' then
    Exit;
  // fenêtre XAML sous la souris : désactivée après sa sortie (voir DeferDisable)
  if (Wnd = RootUnderCursor) and DeferDisable(Wnd, dkModal, Form, 0) then
    Exit;
  EnableWindow(Wnd, False);
  Form.FDisabledWnds := Form.FDisabledWnds + [Wnd];
end;

// Fenêtre d'une fiche de ce module : fiche VCL (FindControl) ou fiche WinUI
function IsOwnModuleWindow(AWnd: HWND): Boolean;
begin
  if FindControl(AWnd) <> nil then
    Exit(True);
  if GLiveForms <> nil then
    for var F in GLiveForms do
      if F.FHandleWnd = AWnd then
        Exit(True);
  Result := False;
end;

// Fiche désactivée sous la souris par une fenêtre modale VCL (TForm.ShowModal,
// DisableTaskWindows, voir WindowSubclassProc) : réactivée, contenu sans clic, puis
// désactivée de nouveau après la sortie de la souris (voir DeferDisable) ;
// EnableTaskWindows la réactive à la fermeture de la modale.
// Aussi pour une modale qui n'est pas une fiche VCL de ce module (MessageBox Windows,
// fenêtre modale d'une DLL : Application.ModalLevel reste à 0) : sans ce correctif, la
// fiche désactivée sous la souris ne réagissait plus aux clics après la fermeture de la
// boîte, jusqu'à une réactivation de la fenêtre. La fin est la disparition de la fenêtre
// modale (DeferTick).
procedure TWinUIForm.WMWUIModalHover(var Message: TMessage);
var
  Front: HWND;
begin
  if FVclDisableDone or (FHandleWnd = 0) or not IsWindow(FHandleWnd) or IsWindowEnabled(FHandleWnd) or
     (GBusyWnd <> 0) then
    Exit;
  Front := GetActiveWindow;
  if Front = FHandleWnd then
    Front := 0;
  // ni fenêtre modale connue ni modale VCL : rien à attendre
  if (Front = 0) and (Application.ModalLevel = 0) then
    Exit;
  // sans modale VCL, une fenêtre active de ce module (fiche VCL ou WinUI) n'est pas
  // modale : la fiche est désactivée par le code (Enabled := False), pas par une
  // modale. L'attente prendrait fin à la disparition de cette fenêtre, et la fiche
  // réactivée entre-temps par le code serait désactivée pour de bon à la sortie de
  // la souris.
  if (Application.ModalLevel = 0) and (Front <> 0) and IsOwnModuleWindow(Front) then
    Exit;
  if DeferDisable(FHandleWnd, dkVcl, nil, Front) then
    EnableWindow(FHandleWnd, True);
end;

function TWinUIForm.ShowModal: Integer;
begin
  var Busy := BusySuspend;
  try
  if (FWindow <> nil) or Visible then
    raise EInvalidOperation.Create(XT(sFormAlreadyVisible));
  // Comme la VCL : la fenêtre active à l'appel est la propriétaire, réactivée à
  // la fermeture. WUIActiveForm peut se rabattre sur une fiche WinUI désactivée
  // (ShowModal lancé depuis une fiche VCL modale) : seulement à défaut.
  FModalOwner := Winapi.Windows.GetActiveWindow;
  if (FModalOwner <> 0) and not Winapi.Windows.IsWindowVisible(FModalOwner) then
    FModalOwner := 0;
  if (FModalOwner = 0) and (WUIActiveForm <> nil) then
    FModalOwner := WUIActiveForm.FHandleWnd;
  // Désactive les autres fenêtres pendant la saisie : fiches WinUI de ce module et,
  // comme DisableTaskWindows de la VCL, toutes les fenêtres visibles du thread (fiche
  // ouverte par une DLL : celles de l'application hôte).
  // Fenêtre WinUI (fiche, fenêtre XAML) sous la souris : désactivée seulement une fois
  // la souris sortie, contenu sans clic en attendant (voir DeferDisable).
  FDisabledWnds := nil;
  var Under := RootUnderCursor;
  for var F in GLiveForms do
    if IsWindowEnabled(F.FHandleWnd) and not ((F.FHandleWnd = Under) and DeferDisable(Under, dkModal, Self, 0)) then
    begin
      EnableWindow(F.FHandleWnd, False);
      FDisabledWnds := FDisabledWnds + [F.FHandleWnd];
    end;
  EnumThreadWindows(GetCurrentThreadId, @DisableThreadWindow, LPARAM(Self));
  ModalResult := mrNone;
  FModal := True;
  try
    try
      Show;
    except
      // Exception pendant l'affichage (OnShow, création du contenu) : la fenêtre n'est
      // jamais entrée dans la boucle modale. Elle est fermée et la propriétaire réactivée
      // AVANT de relancer l'exception : sinon la fenêtre en erreur reste la fenêtre active,
      // donc la propriétaire de la boîte d'erreur (WUIShowException, MessageBox sur
      // GetActiveWindow), et sa libération par l'appelant (Release) ferme la boîte avant
      // que l'utilisateur ne la voie.
      FModal := False;
      RestoreModalOwners;   // avant la fermeture (voir RestoreModalOwners)
      CloseWinUIWindow;
      if (FModalOwner <> 0) and IsWindow(FModalOwner) and IsWindowEnabled(FModalOwner) then
        SetForegroundWindow(FModalOwner);
      FModalOwner := 0;
      raise;
    end;
    WUIProcessMessagesUntil(
      function: Boolean
      var
        Action: TCloseAction;
      begin
        // Comme TCustomForm.CloseModal : ModalResult renseigné => fermeture
        if (ModalResult <> mrNone) and (FWindow <> nil) then
        begin
          Action := caHide;
          if CloseQuery then
            DoClose(Action)
          else
            Action := caNone;
          if Action = caNone then
            ModalResult := mrNone
          else
          begin
            RestoreModalOwners;
            CloseWinUIWindow;
          end;
        end;
        // fenêtre détruite par Windows sans Closed (propriétaire fermée) : fin
        Result := (FWindow = nil) or ((FHandleWnd <> 0) and not IsWindow(FHandleWnd));
      end);
  finally
    FModal := False;
    RestoreModalOwners;
  end;
  // propriétaire détruite ou désactivée (repli sur une fiche WinUI désactivée) :
  // ne pas l'activer
  if (FModalOwner <> 0) and IsWindow(FModalOwner) and IsWindowEnabled(FModalOwner) then
    SetForegroundWindow(FModalOwner);
  FModalOwner := 0;
  if ModalResult = mrNone then
    ModalResult := mrCancel;
  Result := ModalResult;
  finally
    BusyResume(Busy);
  end;
end;

// Entrée : clique le bouton Default visible, sauf si le focus est sur un
// contrôle qui utilise lui-même Entrée (bouton, liste déroulante, multiligne).
procedure TWinUIForm.HandleEnterKey(const E: Input_IKeyRoutedEventArgs);

  function FindDefault(AParent: TWinControl): TWUIButton;
  begin
    Result := nil;
    for var I := 0 to AParent.ControlCount - 1 do
    begin
      var C := AParent.Controls[I];
      if not (C.Visible and C.Enabled) then
        Continue;
      // page (TWinUIPage) gardée par un Frame mais pas affichée : ses boutons ne comptent pas
      var Host: IWUIHost;
      if Supports(C, IWUIHost, Host) and not Host.WUIIsLive then
        Continue;
      if (C is TWUIButton) and TWUIButton(C).Default then
        Exit(TWUIButton(C));
      if C is TWinControl then
      begin
        Result := FindDefault(TWinControl(C));
        if Result <> nil then
          Exit;
      end;
    end;
  end;

var
  Src: IInspectable;
  TB: ITextBox;
  Btn: TWUIButton;
begin
  Src := (E as IRoutedEventArgs).OriginalSource;
  if Supports(Src, Primitives_IButtonBase) or Supports(Src, IComboBox) then
    Exit;
  if Supports(Src, ITextBox, TB) and TB.AcceptsReturn then
    Exit;
  Btn := FindDefault(Self);
  if Btn = nil then
    Exit;
  E.Handled := True;
  Btn.Click;
end;

// À faire AVANT de fermer la fenêtre modale : sinon Windows active une autre
// application, faute de fenêtre propriétaire activable.
procedure TWinUIForm.RestoreModalOwners;
begin
  CancelDeferred(dkModal, Self);
  for var H in FDisabledWnds do
    if IsWindow(H) then
      EnableWindow(H, True);
  FDisabledWnds := nil;
end;

procedure TWinUIForm.SetTheme(const Value: TWUITheme);
begin
  FTheme := Value;
  ApplyEffectiveTheme;
end;

function TWinUIForm.EffectiveTheme: TWUITheme;
begin
  if FTheme <> wtDefault then
    Result := FTheme
  else
    Result := WUIAppTheme;
end;

procedure TWinUIForm.ApplyEffectiveTheme;
begin
  if FContent <> nil then
    FContent.RequestedTheme := ElementTheme(Ord(EffectiveTheme));
  ApplyTitleBarTheme;
end;

function WUIIsDarkTheme(const ATheme: TWUITheme): Boolean;
begin
  Result := (ATheme = wtDark) or ((ATheme = wtDefault) and SystemUsesDarkApps);
end;

function WUIAppTheme: TWUITheme;
begin
  Result := GAppTheme;
end;

procedure WUISetAppTheme(const Value: TWUITheme);
begin
  if Value = GAppTheme then
    Exit;
  GAppTheme := Value;
  if GLiveForms <> nil then
    for var F in GLiveForms.ToArray do
      if F.FTheme = wtDefault then
        F.ApplyEffectiveTheme;
  // fenêtre d'attente ouverte
  if GBusyContent <> nil then
    GBusyContent.RequestedTheme := ElementTheme(Ord(Value));
  if Assigned(WUIAppThemeChanged) then
    WUIAppThemeChanged();
end;

type
  // Microsoft.UI.Windowing.IAppWindowTitleBar2 (hauteur des boutons système)
  IWUIAppWindowTitleBar2 = interface(IInspectable)
  ['{86FAED38-748A-5B4B-9CCF-3BA0496C9041}']
    function get_PreferredHeightOption: Integer; safecall;
    procedure put_PreferredHeightOption(value: Integer); safecall;
  end;

  TGetIconIdFromIcon = function(hicon: HICON; out iconId: UInt64): HRESULT; stdcall;

// Boutons système (réduire, agrandir, fermer) à la hauteur de la barre de titre
// WinUI : « Tall » (48) pour une TitleBar standard, sinon « Standard » (32)
procedure ApplyTitleBarHeight(const AInner, AWindow: IInspectable; AHeight: Single);
var
  AW: TWUIAppWindow;
  TB: IWUIAppWindowTitleBar2;
begin
  try
    AW := WUIAppWindowOf(AInner, AWindow);
    if (AW <> nil) and Supports(AW.TitleBar, IWUIAppWindowTitleBar2, TB) then
      if AHeight >= 40 then
        TB.put_PreferredHeightOption(1)
      else
        TB.put_PreferredHeightOption(0);
  except
  end;
end;

// Barre de titre native (boutons, fond) au thème de la fiche : wtDefault suit le
// mode clair / sombre de Windows, y compris quand il change
procedure TWinUIForm.ApplyTitleBarTheme;
begin
  if FWindow <> nil then
    WUISetTitleBarTheme(FWindowInner, FWindow, ElementTheme(Ord(EffectiveTheme)));
end;

var
  GGetIconIdFromIcon: TGetIconIdFromIcon;

// Icône de la fenêtre (barre de titre, barre des tâches, Alt+Tab) : Icon de la
// fiche si elle en a une, sinon l'icône de l'application (MAINICON, options du projet)
procedure TWinUIForm.ApplyWindowIcon;
var
  H: HICON;
  Lib: HMODULE;
  Id: Winapi.Microsoft.UI.IconId;
  V: UInt64;
  AW: TWUIAppWindow;
begin
  if FWindow = nil then
    Exit;
  if (Icon <> nil) and not Icon.Empty then
    H := Icon.Handle
  else
    H := LoadImage(MainInstance, 'MAINICON', IMAGE_ICON, GetSystemMetrics(SM_CXICON),
      GetSystemMetrics(SM_CYICON), LR_DEFAULTCOLOR or LR_SHARED);
  if H = 0 then
    Exit;
  if not Assigned(GGetIconIdFromIcon) then
  begin
    Lib := GetModuleHandle('Microsoft.Internal.FrameworkUdk.dll');
    if Lib <> 0 then
      @GGetIconIdFromIcon := GetProcAddress(Lib, 'Windowing_GetIconIdFromIcon');
  end;
  try
    AW := WUIAppWindowOf(FWindowInner, FWindow);
    if (AW <> nil) and Assigned(GGetIconIdFromIcon) and Succeeded(GGetIconIdFromIcon(H, V)) then
    begin
      Id.Value := V;
      AW.SetIcon(Id);
    end
    else if FHandleWnd <> 0 then
    begin
      SendMessage(FHandleWnd, WM_SETICON, ICON_BIG, LPARAM(H));
      SendMessage(FHandleWnd, WM_SETICON, ICON_SMALL, LPARAM(H));
    end;
  except
    // pas d'icône : celle par défaut de Windows
  end;
end;

function TWinUIForm.WUIDesignOffset: TPointF;
begin
  Result := PointF(0, FTitleBarHeight);
end;

function TWinUIForm.WUIDensity: TWUIDensity;
begin
  Result := FDensity;
end;

function TWinUIForm.WUIStyleName: string;
begin
  Result := FStyleName;
end;

procedure TWinUIForm.SetWinUIStyleName(const Value: string);
begin
  if FStyleName = Value then
    Exit;
  FStyleName := Value;
  if FContent <> nil then
    WUIApplyScopeStyle(FContent, Value)
  else if csDesigning in ComponentState then
    WUIRefreshDesignPreviews;
end;

// Designer : fond par défaut (Mica clair) aux couleurs du style de la fiche
procedure TWinUIForm.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  if (csDesigning in ComponentState) and (Color = TColor($F3F3F3)) then
  begin
    WUISelectDesignStyle(FStyleName);
    var R: TRect;
    Winapi.Windows.GetClientRect(Handle, R);
    var Br := CreateSolidBrush(ColorToRGB(clFluentBackground));
    FillRect(Message.DC, R, Br);
    DeleteObject(Br);
    Message.Result := 1;
  end
  else
    inherited;
end;

procedure TWinUIForm.SetCompactFlyouts(AOn: Boolean);
begin
  WUISetHostCompactFlyouts(FCompactFlyouts, AOn);
end;

// Fenêtre ouverte : densité native posée sur la racine, contrôles recréés (un
// gabarit déjà appliqué ne change pas) ; au designer : hauteurs et aperçus
procedure TWinUIForm.SetDensity(const Value: TWUIDensity);
begin
  if FDensity = Value then
    Exit;
  FDensity := Value;
  if FRoot <> nil then
  begin
    WUIDensityChanged(Self);   // hauteurs d'une ligne (32 ou 24), comme au designer
    WUISetCompactResources(FRoot, Value = wdCompact);
    SetCompactFlyouts(Value = wdCompact);
    for var I := 0 to ControlCount - 1 do
      if (Controls[I] is TWUIControl) and not TWUIControl(Controls[I]).IsWindowTitleBar then
        TWUIControl(Controls[I]).RecreatePeer;
    WUIRequestLayout;
  end
  else if (csDesigning in ComponentState) and not (csLoading in ComponentState) then
    WUIDensityChanged(Self);
end;

function TWinUIForm.FindTitleBar: TWUIControl;
begin
  for var I := 0 to ControlCount - 1 do
    if (Controls[I] is TWUIControl) and Controls[I].Visible and
      TWUIControl(Controls[I]).IsWindowTitleBar then
      Exit(TWUIControl(Controls[I]));
  Result := nil;
end;

procedure TWinUIForm.SetBackdrop(const Value: TWUIBackdrop);
begin
  FBackdrop := Value;
  if FContent <> nil then
  begin
    var Bg := FContent.FindName(TWindowsString('wui__pagebg'));
    if Bg <> nil then
      if Value = bdNone then
        (Bg as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
      else
        (Bg as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    ApplyBackdrop;
  end;
end;

// Fond système natif (Window.SystemBackdrop) : Mica, Mica Alt ou Acrylic
procedure TWinUIForm.ApplyBackdrop;
const
  Xaml: array[TWUIBackdrop] of string = ('', '<MicaBackdrop %s/>', '<MicaBackdrop %s Kind="BaseAlt"/>',
    '<DesktopAcrylicBackdrop %s/>');
var
  W2: IWindow2;
begin
  if FWindow = nil then
    Exit;
  if not (Supports(FWindowInner, IWindow2, W2) or Supports(FWindow, IWindow2, W2)) then
    Exit;
  try
    if FBackdrop = bdNone then
      W2.SystemBackdrop := nil
    else
      W2.SystemBackdrop := WUILoadXaml(Format(Xaml[FBackdrop], [WUI_XMLNS])) as ISystemBackdrop;
  except
    // Mica indisponible (Windows 10) : fond uni de la page
  end;
end;

function TWinUIForm.WUIIsLive: Boolean;
begin
  Result := FRoot <> nil;
end;

// Une seule mise en page pour une série de changements faits par code (500
// contrôles créés : une passe au lieu de 500, chacune sur tous les contrôles)
procedure TWinUIForm.WUIRequestLayout;
begin
  if (FRoot = nil) or FLayoutPending then
    Exit;
  FLayoutPending := True;
  if not PostMessage(Handle, WM_WUI_LAYOUT, 0, 0) then
    DoLayout;
end;

procedure TWinUIForm.WMWUILayout(var Message: TMessage);
begin
  if FLayoutPending then
    DoLayout;
end;

procedure TWinUIForm.UpdateLayout;
begin
  if FLayoutPending then
    DoLayout;
  if FRoot <> nil then
    (FRoot as Winapi.Microsoft.CommonTypes.IUIElement).UpdateLayout;
end;

function TWinUIForm.WUIChildHost(AContainer: TWinControl): IPanel;
begin
  if FRoot = nil then
    Exit(nil);
  if AContainer = Self then
    Result := FRoot as IPanel
  else if AContainer is TWUICustomContainer then
    Result := TWUICustomContainer(AContainer).ChildHost
  else
    Result := nil;
end;

// La fiche VCL n'est jamais montrée : Visible pilote la fenêtre WinUI.
procedure TWinUIForm.CMVisibleChanged(var Message: TMessage);
begin
  if csDesigning in ComponentState then
  begin
    inherited;
    Exit;
  end;
  if Visible then
    ShowWinUIWindow
  else if FWindow <> nil then
    CloseWinUIWindow;
end;

// La fenêtre VCL de la fiche reste cachée même si on l'affiche directement
// (ShowWindow, SetWindowPos) : la VCL le fait pour la fiche principale (restauration
// de l'application, fin d'une boîte modale VCL…) et une fenêtre vide apparaissait à
// côté de la fenêtre WinUI, avec son propre bouton dans la barre des tâches.
procedure TWinUIForm.WMWindowPosChanging(var Message: TWMWindowPosChanging);
begin
  // La fenêtre VCL de la fiche reste cachée : jamais montrée, jamais activée. Sans
  // SWP_NOACTIVATE, un BringToFront (ou FormStyle := fsStayOnTop) hérité de la VCL
  // la rendait active à la place de la fenêtre WinUI, qui perdait alors le premier
  // clic (consommé par sa propre activation).
  if not (csDesigning in ComponentState) and (Message.WindowPos <> nil) then
    Message.WindowPos^.flags := (Message.WindowPos^.flags and not SWP_SHOWWINDOW) or SWP_NOACTIVATE;
  inherited;
end;

// Filet de sécurité : la fenêtre VCL cachée activée malgré tout (SetFocus, SetActiveWindow
// sur son handle…) rend l'activation à la fenêtre WinUI, après le traitement en cours.
procedure TWinUIForm.WMActivate(var Message: TWMActivate);
begin
  inherited;
  if not (csDesigning in ComponentState) and (Message.Active <> WA_INACTIVE) and (FHandleWnd <> 0) then
    PostMessage(Handle, WM_WUI_REACTIVATE, 0, 0);
end;

procedure TWinUIForm.WMWUIReactivate(var Message: TMessage);
begin
  if (FHandleWnd <> 0) and IsWindow(FHandleWnd) and IsWindowVisible(FHandleWnd) and IsWindowEnabled(FHandleWnd) and
     (GetActiveWindow = Handle) then
    SetForegroundWindow(FHandleWnd);
end;

procedure TWinUIForm.CMTextChanged(var Message: TMessage);
begin
  if FWindow <> nil then
  begin
    FWindow.Title := TWindowsString(Caption);
    if FTitleBar <> nil then
      FTitleBar.WindowCaptionChanged;
  end
  else
    inherited;
end;

function TWinUIForm.BuildRootXaml: string;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    // Grille de la fenêtre : MenuBar (Form.Menu) puis la zone client "wui__root"
    SB.Append('<Grid ').Append(WUI_XMLNS)
      .Append(' x:Name="wui__window"')
      .Append(' RequestedTheme="').Append(WUIThemeNames[EffectiveTheme]).Append('"');
    SB.Append(' Background="Transparent">')
      .Append('<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/>' +
        '<RowDefinition Height="*"/></Grid.RowDefinitions>');
    // fond de page (suit le thème), masqué avec un fond Mica / Acrylic ; toujours
    // le premier enfant (dessous)
    SB.Append('<Border x:Name="wui__pagebg" Grid.RowSpan="3"' +
      ' Background="{ThemeResource ApplicationPageBackgroundThemeBrush}"');
    if FBackdrop <> bdNone then
      SB.Append(' Visibility="Collapsed"');
    SB.Append('/>');
    // ligne 0 : barre de titre WinUI ; ligne 1 : MenuBar ; ligne 2 : zone client
    if FTitleBar <> nil then
    begin
      SB.Append('<Grid x:Name="wui__titlerow">');
      FTitleBar.BuildXaml(SB);
      SB.Append('</Grid>');
    end;
    if (Menu <> nil) and WUIMenuHasItems(Menu) then
      SB.Append(WUIMenuBarXaml(Menu, 'menu'));
    SB.Append('<Grid x:Name="wui__root" Grid.Row="2">');
    for var I := 0 to ControlCount - 1 do
      if (Controls[I] is TWUIControl) and (Controls[I] <> FTitleBar) then
        TWUIControl(Controls[I]).BuildXaml(SB);
    SB.Append('</Grid>');
    SB.Append('</Grid>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

// Fenêtre WinUI créée et affichée ; si sa construction échoue (DFM, XAML invalide),
// tout ce qui a été posé est défait : un Show suivant recommence au lieu d'activer une
// fenêtre vide
procedure TWinUIForm.ShowWinUIWindow;
begin
  try
    ShowWinUIWindowCore;
  except
    if FBuildingWindow then
    begin
      FBuildingWindow := False;
      AbortWinUIWindow;
      // la fiche redevient cachée (Visible) : sinon le Show suivant ne fait rien
      try
        Visible := False;
      except
      end;
    end;
    raise;
  end;
end;

procedure TWinUIForm.AbortWinUIWindow;
begin
  WUIDetachChildren(Self, True);
  FreeAndNil(FMenuBinding);
  GLiveForms.Remove(Self);
  StopActionTimerIfIdle;
  if FHandleWnd <> 0 then
    UnhookWindowForm(FHandleWnd);
  if FWindow <> nil then
  begin
    FClosingFromCode := True;
    try
      try
        FWindow.Close;
      except
      end;
    finally
      FClosingFromCode := False;
    end;
  end;
  SetCompactFlyouts(False);
  FRoot := nil;
  FContent := nil;
  FTitleBar := nil;
  FWindow := nil;
  FWindowInner := nil;
  FWindowOuter := nil;
  FHandleWnd := 0;
end;

procedure TWinUIForm.ShowWinUIWindowCore;
var
  Xaml: string;
begin
  if FWindow <> nil then
  begin
    FWindow.Activate;
    Exit;
  end;
  // DLL chargée par une application WinUI : application de l'hôte
  if not WUIXamlRunning and not WUIAttachHostXaml then
    raise Exception.Create(XT(sWinUINotStarted));
  FBuildingWindow := True;
  // nouvelle fenêtre, active : l'état d'une fenêtre précédente fermée désactivée
  // (sans WM_ENABLE de réactivation) ne vaut plus
  FVclDisableDone := False;

  // Géométrie de conception, en pixels effectifs (DIP). Une barre de titre WinUI
  // (TWUITitleBar en haut de la fiche) est placée à part, au-dessus du menu.
  FTitleBar := FindTitleBar;
  if FTitleBar <> nil then
    FTitleBarHeight := FTitleBar.Height * 96 / CurrentPPI
  else
    FTitleBarHeight := 0;
  FDesignClient := TSizeF.Create(ClientWidth * 96 / CurrentPPI, ClientHeight * 96 / CurrentPPI - FTitleBarHeight);
  FLiveClient := FDesignClient;
  WUICaptureChildren(Self);

  FWindowOuter := TInspectableObject.Create;
  FWindow := TWindow.Factory.CreateInstance(FWindowOuter, FWindowInner);
  // IWindowNative est porté par l'objet interne (agrégation COM), pas par l'outer
  FHandleWnd := WUIWindowHandle(FWindowInner);
  if FHandleWnd = 0 then
    FHandleWnd := WUIWindowHandle(FWindow);
  if FHandleWnd <> 0 then
    HookWindow(FHandleWnd, Self);
  GLiveForms.Add(Self);
  // Fiche modale : reste au-dessus de sa propriétaire, sans bouton de barre des tâches
  if FModal and (FModalOwner <> 0) then
    SetWindowLongPtr(FHandleWnd, GWLP_HWNDPARENT, LONG_PTR(FModalOwner));
  // bordure et boutons dès maintenant : SizeWindow calcule la taille extérieure
  // d'après le style de la fenêtre (bordure de redimensionnement ou non)
  ApplyBorderStyle;

  Xaml := BuildRootXaml;
  try
    FContent := WUILoadXaml(Xaml) as IFrameworkElement;
    FRoot := FContent.FindName(TWindowsString('wui__root')) as IFrameworkElement;
    // raccourcis des actions sans commande ni menu (ex. F3 d'une action sans bouton)
    WUIInstallActionAccelerators(Self, FRoot, Alive);
    if WUITraceActive then
      WUITracePointeur(FContent, 'fenetre ' + Name);
    WUITrackContentTheme(FContent, Alive);   // couleur d'accent du thème affiché
    // avant la première mise en page (application des gabarits)
    if FDensity = wdCompact then
    begin
      WUISetCompactResources(FRoot, True);
      SetCompactFlyouts(True);
    end;
    if FStyleName <> '' then
      WUIApplyScopeStyle(FContent, FStyleName);
  except
    on E: Exception do
      raise WUIXamlLoadError(Name, E);
  end;
  FWindow.Content := FContent as IUIElement;
  var BarFound := FContent.FindName(TWindowsString('wui__menubar'));
  if BarFound <> nil then
    TGrid.SetRow(BarFound as IFrameworkElement, 1);
  if BarFound <> nil then
    FMenuHeight := 40
  else
    FMenuHeight := 0;
  // Liaison même si le menu est encore vide : des éléments ajoutés par code
  // feront apparaître la MenuBar
  if Menu <> nil then
  begin
    FMenuBinding := TWUIMenuBinding.Create(Menu, FContent, 'menu');
    // éléments ajoutés / supprimés par code : la MenuBar est régénérée et
    // remplace l'ancienne (ligne 0 de la grille de la fenêtre), ou disparaît
    // si le menu n'a plus d'élément visible
    var CurrentBar: IUIElement := nil;
    if BarFound <> nil then
      CurrentBar := BarFound as IUIElement;
    FMenuBinding.OnReplace :=
      procedure(const ANewRoot: IInspectable)
      var
        Children: IVector_1__IUIElement;
        Idx: Cardinal;
        HasOld: Boolean;
      begin
        if FContent = nil then
          Exit;
        Children := (FContent as IPanel).Children as IVector_1__IUIElement;
        HasOld := (CurrentBar <> nil) and Children.IndexOf(CurrentBar, Idx);
        if WUIMenuHasItems(Menu) then
        begin
          if HasOld then
            Children.SetAt(Idx, ANewRoot as IUIElement)
          else
            Children.InsertAt(Min(1, Children.Size), ANewRoot as IUIElement);  // au-dessus du fond de page
          TGrid.SetRow(ANewRoot as IFrameworkElement, 1);
          CurrentBar := ANewRoot as IUIElement;
        end
        else
        begin
          if HasOld then
            Children.RemoveAt(Idx);
          CurrentBar := nil;
        end;
      end;
  end;

  WUIAttachChildren(Self, FRoot);
  // Barre de titre WinUI : remplace la barre système (contenu étendu dans la
  // zone de titre ; la TitleBar devient la zone de déplacement de la fenêtre)
  if (FTitleBar <> nil) and (FTitleBar.Element <> nil) then
  begin
    var TBE := FTitleBar.Element;
    TBE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Stretch);
    TBE.Width := NaN;
    TBE.Height := FTitleBarHeight;
    var M: Thickness;
    M.Left := 0; M.Top := 0; M.Right := 0; M.Bottom := 0;
    TBE.Margin := M;
    FWindow.ExtendsContentIntoTitleBar := True;
    FWindow.SetTitleBar(FTitleBar.Peer as IUIElement);
    ApplyTitleBarHeight(FWindowInner, FWindow, FTitleBarHeight);
  end;
  ApplyBackdrop;
  // État initial des actions (Enabled…) avant le premier affichage
  UpdateActions;
  StartActionTimer;

  FRoot.add_SizeChanged(TWUISizeChangedHandler.Create(
    procedure(W, H: Double)
    begin
      FLiveClient := TSizeF.Create(W, H);
      DoLayout;
      if Assigned(OnResize) then
        OnResize(Self);
    end, Alive));

  // Entrée => bouton Default (comme TButton.Default)
  (FRoot as IUIElement).add_PreviewKeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      if Ord(E.Key) = VK_RETURN then
        HandleEnterKey(E);
    end, Alive));

  // Échap non traitée par un contrôle (liste ouverte, menu…) : retour à la fenêtre
  // normale depuis le plein écran ou l'incrustation, comme les applications Windows
  (FRoot as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      if (Ord(E.Key) = VK_ESCAPE) and (FWindowMode <> wmNormal) then
      begin
        E.Handled := True;
        WindowMode := wmNormal;
      end;
    end, Alive));

  // désormais, une erreur (OnShow…) laisse la fenêtre ouverte, comme en VCL
  FBuildingWindow := False;
  FWindow.add_Closed(TWUIWindowClosedHandler.Create(
    function: Boolean
    begin
      Result := HandleWindowClosed;
    end, Alive));

  FWindow.Title := TWindowsString(Caption);
  ApplyWindowIcon;
  ApplyTitleBarTheme;
  // taille normale seulement : maximisée dès maintenant, la fenêtre serait redimensionnée par
  // le second SizeWindow en gardant l'état maximisé (rectangle faux, bordures visibles)
  SizeWindow(False);
  DoLayout;
  FWindow.Activate;
  // Le premier Activate applique la taille par défaut de WinUI : on réapplique la nôtre,
  // ou la place enregistrée de la fenêtre
  if not RestorePlacement then
    SizeWindow;
  // présentateur natif : toujours au premier plan, boutons, plein écran, incrustation
  ApplyPresenter;
  DoShow;
end;

// Présentateur d'AppWindow : mode de la fenêtre, puis réglages de la fenêtre normale
// (OverlappedPresenter). Retour à wmNormal (Échap depuis le plein écran…) : WinUI
// crée un OverlappedPresenter neuf, aux réglages par défaut, d'où ApplyBorderStyle
procedure TWinUIForm.ApplyPresenter;
begin
  if FWindow = nil then
    Exit;
  try
    var AW := WUIAppWindowOf(FWindowInner, FWindow);
    if AW = nil then
      Exit;
    if FWindowMode <> WUIGetWindowMode(AW) then
      WUISetWindowMode(AW, FWindowMode, FCompactSize);
    if WUIOverlapped(AW) = nil then
      Exit;   // plein écran ou incrustation
    WUISetAlwaysOnTop(AW, FAlwaysOnTop or (FormStyle = fsStayOnTop));
    ApplyBorderStyle;
  except
    // Windows App SDK sans AppWindow : fenêtre ordinaire
  end;
end;

// BorderStyle et BorderIcons, en natif (OverlappedPresenter) : bsDialog / bsToolWindow
// ni redimensionnables, ni agrandissables, ni réductibles ; bsSingle ni redimensionnable
// ni agrandissable ; sans biMaximize / biMinimize, bouton retiré. Les autres styles
// (bsSizeable, bsSizeToolWin, bsNone) gardent la fenêtre WinUI ordinaire.
procedure TWinUIForm.ApplyBorderStyle;
begin
  if FWindow = nil then
    Exit;
  try
    var P := WUIOverlapped(WUIAppWindowOf(FWindowInner, FWindow));
    if P = nil then
      Exit;
    P.put_IsResizable(not (BorderStyle in [bsDialog, bsToolWindow, bsSingle]));
    P.put_IsMaximizable((biMaximize in BorderIcons) and not (BorderStyle in [bsDialog, bsToolWindow, bsSingle]));
    P.put_IsMinimizable((biMinimize in BorderIcons) and not (BorderStyle in [bsDialog, bsToolWindow]));
  except
    // Windows App SDK sans AppWindow : fenêtre ordinaire
  end;
end;

procedure TWinUIForm.SetAlwaysOnTop(const Value: Boolean);
begin
  if FAlwaysOnTop = Value then
    Exit;
  FAlwaysOnTop := Value;
  ApplyPresenter;
end;

procedure TWinUIForm.SetWindowMode(const Value: TWUIWindowMode);
begin
  if FWindowMode = Value then
    Exit;
  FWindowMode := Value;
  ApplyPresenter;
  if (FWindow <> nil) and Assigned(FOnWindowModeChange) then
    FOnWindowModeChange(Self);
end;

procedure TWinUIForm.SetCompactSize(const Value: TWUICompactSize);
begin
  if FCompactSize = Value then
    Exit;
  FCompactSize := Value;
  // nouvelle taille : l'incrustation est rappliquée (rien d'autre à régler : pas
  // d'OverlappedPresenter en incrustation)
  if (FWindowMode = wmCompactOverlay) and (FWindow <> nil) then
    WUISetWindowMode(WUIAppWindowOf(FWindowInner, FWindow), wmCompactOverlay, FCompactSize);
end;

// Place enregistrée (RememberPlacement), et suivi jusqu'à la fermeture. False : rien
// d'enregistré, la fiche prend sa taille et sa position de conception
function TWinUIForm.RestorePlacement: Boolean;
begin
  Result := False;
  if not FRememberPlacement or (FWindow = nil) then
    Exit;
  try
    var Key := Name;
    if Key = '' then
      Key := ClassName;
    Result := WUIRememberWindowPlacement(WUIAppWindowOf(FWindowInner, FWindow), Key);
  except
    // Windows App SDK sans AppWindow : taille de conception
  end;
end;

function TWinUIForm.GetAppWindow: TWUIAppWindow;
begin
  if FWindow = nil then
    Exit(nil);
  Result := WUIAppWindowOf(FWindowInner, FWindow);
end;

procedure TWinUIForm.SizeWindow(AMaximiser: Boolean);
var
  Dpi: Cardinal;
  R, WorkArea: TRect;
  W, H, X, Y: Integer;
  Mon: HMONITOR;
  MI: TMonitorInfo;
begin
  if FHandleWnd = 0 then
    Exit;
  Dpi := GetDpiForWindow(FHandleWnd);
  if Dpi = 0 then
    Dpi := 96;
  R := Rect(0, 0, Round(FDesignClient.Width * Dpi / 96),
    Round((FDesignClient.Height + FMenuHeight + FTitleBarHeight) * Dpi / 96));
  // barre de titre WinUI : la zone cliente couvre aussi la zone de titre
  if FTitleBar <> nil then
    AdjustWindowRectExForDpi(R, GetWindowLong(FHandleWnd, GWL_STYLE) and not WS_CAPTION, False,
      GetWindowLong(FHandleWnd, GWL_EXSTYLE), Dpi)
  else
    AdjustWindowRectExForDpi(R, GetWindowLong(FHandleWnd, GWL_STYLE), False,
      GetWindowLong(FHandleWnd, GWL_EXSTYLE), Dpi);
  W := R.Width;
  H := R.Height;

  Mon := MonitorFromWindow(FHandleWnd, MONITOR_DEFAULTTONEAREST);
  MI.cbSize := SizeOf(MI);
  GetMonitorInfo(Mon, @MI);
  WorkArea := MI.rcWork;
  // fenêtre conçue plus grande que la zone de travail de l'écran (forte mise à
  // l'échelle, petit écran) : bornée à cette zone, comme le fait WinUI pour une
  // fenêtre redimensionnée ; la mise en page vivante répartit la place restante
  W := Min(W, WorkArea.Width);
  H := Min(H, WorkArea.Height);

  if (Position in [poMainFormCenter, poOwnerFormCenter]) and (FModalOwner <> 0) then
  begin
    GetWindowRect(FModalOwner, R);
    X := EnsureRange(R.Left + (R.Width - W) div 2, WorkArea.Left, Max(WorkArea.Left, WorkArea.Right - W));
    Y := EnsureRange(R.Top + (R.Height - H) div 2, WorkArea.Top, Max(WorkArea.Top, WorkArea.Bottom - H));
    SetWindowPos(FHandleWnd, 0, X, Y, W, H, SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
  end
  else if Position in [poScreenCenter, poDesktopCenter, poMainFormCenter, poOwnerFormCenter] then
  begin
    X := WorkArea.Left + (WorkArea.Width - W) div 2;
    Y := WorkArea.Top + (WorkArea.Height - H) div 2;
    SetWindowPos(FHandleWnd, 0, X, Y, W, H, SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
  end
  else if Position = poDesigned then
  begin
    X := EnsureRange(WorkArea.Left + MulDiv(Left, Dpi, CurrentPPI), WorkArea.Left, WorkArea.Right - W);
    Y := EnsureRange(WorkArea.Top + MulDiv(Top, Dpi, CurrentPPI), WorkArea.Top, WorkArea.Bottom - H);
    SetWindowPos(FHandleWnd, 0, X, Y, W, H, SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
  end
  else
    SetWindowPos(FHandleWnd, 0, 0, 0, W, H, SWP_NOZORDER or SWP_NOACTIVATE or SWP_NOMOVE or SWP_FRAMECHANGED);

  if AMaximiser and (WindowState = wsMaximized) then
    Winapi.Windows.ShowWindow(FHandleWnd, SW_MAXIMIZE);
end;

// Bogue du Windows App SDK (microsoft-ui-xaml #12210) : une fenêtre au contenu étendu
// sous la barre de titre (TWUITitleBar) ne libère jamais sa barre de titre native
// (AppWindowTitleBar : périphérique DirectComposition, une trentaine de handles,
// 0,5 à 3 Mo) une fois fermée. La barre rendue à son état par défaut avant la
// destruction est libérée ; la fenêtre est d'abord cachée (sinon le retour à la barre
// système se voit, et WinUI échoue à la fermeture qui suit)
procedure TWinUIForm.ReleaseExtendedTitleBar;
begin
  if FWindow = nil then
    Exit;
  try
    if not FWindow.ExtendsContentIntoTitleBar then
      Exit;
    var AW := WUIAppWindowOf(FWindowInner, FWindow);
    if AW = nil then
      Exit;
    AW.Hide;
    FWindow.ExtendsContentIntoTitleBar := False;
    AW.TitleBar.ResetToDefault;
  except
    // fenêtre déjà détruite : rien à rendre
  end;
end;

procedure TWinUIForm.CloseWinUIWindow;
begin
  if FWindow = nil then
    Exit;
  FClosingFromCode := True;
  try
    FWindow.Close;
  finally
    FClosingFromCode := False;
  end;
end;

// Bogue WinUI : un champ de texte qui a le focus avec une sélection non vide reste
// retenu par le service de texte (CTextCore, « dernier élément sélectionné ») jusqu'à
// l'arrêt du moteur XAML, qui le détruit après la fenêtre de saisie : violation
// d'accès dans Microsoft.UI.Xaml.dll à la fermeture de l'application. Réduire la
// sélection pendant que la fenêtre existe encore le fait relâcher aussitôt.
procedure ReleaseTextSelection(const ARoot: IFrameworkElement);
var
  Focused: IInspectable;
  TB: ITextBox;
  RE: IRichEditBox;
begin
  if (ARoot = nil) or ((ARoot as IUIElement).XamlRoot = nil) then
    Exit;
  try
    Focused := TInput_FocusManager.GetFocusedElement((ARoot as IUIElement).XamlRoot);
    if Supports(Focused, ITextBox, TB) then
    begin
      if TB.SelectionLength > 0 then
        TB.SelectionLength := 0;
    end
    else if Supports(Focused, IRichEditBox, RE) then
    begin
      var Sel := RE.Document.Selection as ITextRange;
      if Sel.Length <> 0 then
        Sel.Collapse(True);
    end;
  except
    // fermeture : un échec ici ne doit pas l'empêcher
  end;
end;

// Window.Closed : renvoie True pour annuler la fermeture
function TWinUIForm.HandleWindowClosed: Boolean;
var
  Action: TCloseAction;
begin
  Result := False;
  Action := caHide;
  if not FClosingFromCode then
  begin
    if not CloseQuery then
      Exit(True);
    DoClose(Action);
    if Action = caNone then
      Exit(True);
    // caMinimize : la fenêtre est réduite au lieu d'être fermée, comme en VCL
    if Action = caMinimize then
    begin
      if FHandleWnd <> 0 then
        Winapi.Windows.ShowWindow(FHandleWnd, SW_MINIMIZE);
      Exit(True);
    end;
  end;

  // boîtes TWinUIDialog encore ouvertes sur la fenêtre (ex. fermeture de l'application
  // depuis la barre de titre pendant une boîte) : fermées avant la destruction du contenu
  // XAML, sinon échec de WinUI (0xC0000409 dans Microsoft.UI.Xaml.dll)
  WUIAbortStackedDialogs(FHandleWnd);

  if FModal then
  begin
    if ModalResult = mrNone then
      ModalResult := mrCancel;
    RestoreModalOwners;
    // Comme la VCL : la fenêtre propriétaire est activée pendant que la fenêtre
    // modale a encore le premier plan. Activée après sa destruction (fin de
    // ShowModal), elle arrivait trop tard : Windows avait déjà donné le premier
    // plan à une autre application, et la fenêtre principale restait derrière.
    if (FModalOwner <> 0) and IsWindow(FModalOwner) and IsWindowEnabled(FModalOwner) then
      SetForegroundWindow(FModalOwner);
  end;
  ReleaseTextSelection(FRoot);
  ReleaseExtendedTitleBar;
  GLiveForms.Remove(Self);
  StopActionTimerIfIdle;

  WUIDetachChildren(Self);
  // Nous sommes dans Window.Closed : libérer la fenêtre maintenant ferait un
  // use-after-free dans WinUI. Libération différée en fin de boucle WinUI.
  FreeAndNil(FMenuBinding);
  // la fiche peut être libérée avant la destruction effective de la fenêtre
  if FHandleWnd <> 0 then
    UnhookWindowForm(FHandleWnd);
  WUIDeferRelease(FRoot);
  WUIDeferRelease(FContent);
  WUIDeferRelease(FWindow);
  WUIDeferRelease(FWindowInner);
  WUIDeferRelease(FWindowOuter);
  SetCompactFlyouts(False);
  FRoot := nil;
  FContent := nil;
  FTitleBar := nil;
  FWindow := nil;
  FWindowInner := nil;
  FWindowOuter := nil;
  FHandleWnd := 0;

  // Repasse Visible à False sans retraverser CMVisibleChanged
  if Visible then
  begin
    FClosingFromCode := True;
    try
      Visible := False;
    finally
      FClosingFromCode := False;
    end;
  end;
  DoHide;

  if Assigned(WUIMainFormClosed) then
    WUIMainFormClosed(Self);
  // caFree (bouton X de la fenêtre) : la fiche est libérée après l'événement, comme Release
  if Action = caFree then
    Release;
end;

{ TWinUIDialog }

type
  // Fermeture du ContentDialog : FProc renvoie True pour l'annuler (OnCloseQuery, OnClose)
  TDialogClosingHandler = class(TInterfacedObject,
    TypedEventHandler_2__IContentDialog__IContentDialogClosingEventArgs)
  private
    FProc: TFunc<ContentDialogResult, Boolean>;   // reçoit le bouton (None : Échap, Hide) ; True : rester ouvert
  public
    constructor Create(const AProc: TFunc<ContentDialogResult, Boolean>);
    procedure Invoke(sender: IContentDialog; args: IContentDialogClosingEventArgs); safecall;
  end;

constructor TDialogClosingHandler.Create(const AProc: TFunc<ContentDialogResult, Boolean>);
begin
  inherited Create;
  FProc := AProc;
end;

procedure TDialogClosingHandler.Invoke(sender: IContentDialog; args: IContentDialogClosingEventArgs);
begin
  try
    if FProc(args.Result) then
      args.Cancel := True;
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

type
  TDialogOpenedHandler = class(TInterfacedObject,
    TypedEventHandler_2__IContentDialog__IContentDialogOpenedEventArgs)
  private
    FProc: TProc;
  public
    constructor Create(const AProc: TProc);
    procedure Invoke(sender: IContentDialog; args: IContentDialogOpenedEventArgs); safecall;
  end;

constructor TDialogOpenedHandler.Create(const AProc: TProc);
begin
  inherited Create;
  FProc := AProc;
end;

procedure TDialogOpenedHandler.Invoke(sender: IContentDialog; args: IContentDialogOpenedEventArgs);
begin
  try
    FProc();
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

type
  TDialogButtonHandler = class(TInterfacedObject,
    TypedEventHandler_2__IContentDialog__IContentDialogButtonClickEventArgs)
  private
    FProc: TFunc<Boolean>;   // renvoie True pour garder la boîte ouverte
  public
    constructor Create(const AProc: TFunc<Boolean>);
    procedure Invoke(sender: IContentDialog; args: IContentDialogButtonClickEventArgs); safecall;
  end;

constructor TDialogButtonHandler.Create(const AProc: TFunc<Boolean>);
begin
  inherited Create;
  FProc := AProc;
end;

procedure TDialogButtonHandler.Invoke(sender: IContentDialog; args: IContentDialogButtonClickEventArgs);
begin
  try
    if FProc() then
      args.Cancel := True;
  except
    on E: Exception do
    begin
      args.Cancel := True;
      WUIShowException(E);
    end;
  end;
end;

procedure TWinUIDialog.InitializeNewForm;
begin
  inherited;
  FDefaultButton := dbPrimary;
  FPrimaryResult := mrOk;
  FSecondaryResult := mrNo;
  FCloseResult := mrCancel;
  FPrimaryButtonEnabled := True;
  FSecondaryButtonEnabled := True;
end;

function TWinUIDialog.BuildDialogXaml: string;
const
  Defaults: array[TWUIDialogButton] of string = ('None', 'Primary', 'Secondary', 'Close');
var
  SB: TStringBuilder;
  Close: string;

  procedure A(const AName, AValue: string);
  begin
    if AValue <> '' then
      SB.Append(' ').Append(AName).Append('="').Append(WUIXamlText(AValue)).Append('"');
  end;

begin
  Close := FCloseButtonText;
  // sans aucun bouton, la boîte ne pourrait pas être fermée
  if (FPrimaryButtonText = '') and (FSecondaryButtonText = '') and (Close = '') then
    Close := WUIDialogButtonCaptions[TMsgDlgBtn.mbClose];
  SB := TStringBuilder.Create;
  try
    SB.Append('<ContentDialog ').Append(WUI_XMLNS)
      .Append(' Style="{StaticResource DefaultContentDialogStyle}"');
    A('Title', Caption);
    A('PrimaryButtonText', FPrimaryButtonText);
    A('SecondaryButtonText', FSecondaryButtonText);
    A('CloseButtonText', Close);
    A('DefaultButton', Defaults[FDefaultButton]);
    if not FPrimaryButtonEnabled then
      A('IsPrimaryButtonEnabled', 'False');
    if not FSecondaryButtonEnabled then
      A('IsSecondaryButtonEnabled', 'False');
    if FTheme <> wtDefault then
      A('RequestedTheme', WUIThemeNames[FTheme]);
    SB.Append('>');
    // largeur maximale native (548) relevée : la taille conçue est respectée
    SB.Append('<ContentDialog.Resources><x:Double x:Key="ContentDialogMaxWidth">4000</x:Double>' +
      '<x:Double x:Key="ContentDialogMaxHeight">4000</x:Double></ContentDialog.Resources>');
    SB.Append('<Grid x:Name="wui__root"');
    SB.Append(' Width="').Append(WUIFloatStr(FDesignClient.Width)).Append('"');
    SB.Append(' Height="').Append(WUIFloatStr(FDesignClient.Height)).Append('">');
    for var I := 0 to ControlCount - 1 do
      if Controls[I] is TWUIControl then
        TWUIControl(Controls[I]).BuildXaml(SB);
    SB.Append('</Grid></ContentDialog>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function TWinUIDialog.ShowModal: Integer;
var
  OwnerForm: TWinUIForm;
  Hiding: Boolean;
  ClosedAsNone: Boolean;   // Hide demandé pour un bouton à résultat mrNone
  Res: ContentDialogResult;
  Busy: Boolean;
  Stacked: IWUIStackedDialog;
begin
  if FRoot <> nil then
    raise EInvalidOperation.Create(XT(sDialogShown));
  Busy := BusySuspend;
  try
  OwnerForm := WUIActiveForm;
  if (OwnerForm = nil) or (OwnerForm = Self) or (OwnerForm.FRoot = nil) then
    raise Exception.Create(XT(sDialogNoWindow));
  // fiche tout juste affichée (Show puis ShowModal) : son contenu n'est pas encore
  // chargé, sa XamlRoot vaut nil et le ContentDialog ne pourrait pas s'y ouvrir
  if not WUIWaitXamlRoot(OwnerForm.FRoot as IUIElement, OwnerForm.FHandleWnd) then
    raise Exception.Create(XT(sDialogNoWindow));

  // Géométrie de conception (DIP) : la zone client devient le contenu de la boîte
  FTitleBar := nil;
  FTitleBarHeight := 0;
  FDesignClient := TSizeF.Create(ClientWidth * 96 / CurrentPPI, ClientHeight * 96 / CurrentPPI);
  FLiveClient := FDesignClient;
  WUICaptureChildren(Self);

  try
    try
      FDialog := WUILoadXaml(BuildDialogXaml());
    except
      on E: Exception do
        raise WUIXamlLoadError(Name, E);
    end;
    FContent := FDialog as IFrameworkElement;
    FRoot := FContent.FindName(TWindowsString('wui__root')) as IFrameworkElement;
    // raccourcis des actions sans commande ni menu
    WUIInstallActionAccelerators(Self, FRoot, Alive);
    // densité propre, sinon celle de la fiche qui ouvre la boîte
    if (FDensity = wdCompact) or ((FDensity = wdDefault) and (OwnerForm.FDensity = wdCompact)) then
    begin
      WUISetCompactResources(FRoot, True);
      SetCompactFlyouts(True);
    end;
    // style propre, sinon celui de la fiche (le popup n'est pas dans son arbre)
    if FStyleName <> '' then
      WUIApplyScopeStyle(FContent, FStyleName)
    else if OwnerForm.FStyleName <> '' then
      WUIApplyScopeStyle(FContent, OwnerForm.FStyleName);
    (FDialog as IUIElement).XamlRoot := (OwnerForm.FRoot as IUIElement).XamlRoot;
    // le popup n'hérite pas du thème de la fenêtre
    if (FTheme = wtDefault) and (OwnerForm.EffectiveTheme <> wtDefault) then
      FContent.RequestedTheme := ElementTheme(Ord(OwnerForm.EffectiveTheme));
  except
    // boîte pas ouverte : pas restée « déjà affichée » (FRoot), ShowModal possible ensuite
    SetCompactFlyouts(False);
    FRoot := nil;
    FContent := nil;
    FDialog := nil;
    raise;
  end;

  ModalResult := mrNone;
  Hiding := False;
  ClosedAsNone := False;
  FCloseRequested := False;
  try
    WUIAttachChildren(Self, FRoot);
    FRoot.add_SizeChanged(TWUISizeChangedHandler.Create(
      procedure(W, H: Double)
      begin
        FLiveClient := TSizeF.Create(W, H);
        DoLayout;
      end, Alive));
    // Boutons du ContentDialog : gestionnaires Delphi exécutés juste après l'événement
    // natif (DialogButtonClicked)
    Inc(FShowCount);
    FAborted := False;
    // Hide avant l'ouverture effective (ModalResult posé aussitôt après ShowAsync, ou
    // après le retour d'une boîte effacée) : WinUI ferme sans Closing, donc sans CloseQuery
    FOpen := False;
    (FDialog as IContentDialog).add_Opened(TDialogOpenedHandler.Create(
      procedure
      begin
        FOpen := True;
      end));
    (FDialog as IContentDialog).add_PrimaryButtonClick(TDialogButtonHandler.Create(
      function: Boolean
      begin
        Result := DialogButtonClicked(dbPrimary);
      end));
    (FDialog as IContentDialog).add_CloseButtonClick(TDialogButtonHandler.Create(
      function: Boolean
      begin
        Result := DialogButtonClicked(dbClose);
      end));
    (FDialog as IContentDialog).add_SecondaryButtonClick(TDialogButtonHandler.Create(
      function: Boolean
      begin
        Result := DialogButtonClicked(dbSecondary);
      end));
    // OnCloseQuery et OnClose, comme TForm.ShowModal : la fermeture peut être refusée
    (FDialog as IContentDialog).add_Closing(TDialogClosingHandler.Create(
      function(AResult: ContentDialogResult): Boolean
      var
        Action: TCloseAction;
      begin
        // masquée le temps d'un autre dialogue : elle reviendra
        if FSuspending then
          Exit(False);
        // Échap (ni bouton ni fermeture demandée par la boîte) avec un OnCloseButtonClick :
        // traité comme le bouton de fermeture (la boîte reste ouverte, décision ensuite)
        if (AResult = ContentDialogResult.None) and (ModalResult = mrNone) and not Hiding and
           Assigned(FOnCloseButtonClick) and DialogButtonClicked(dbClose) then
          Exit(True);
        Inc(FInClosing);
        try
          Action := caHide;
          Result := not CloseQuery;
          if not Result then
          begin
            DoClose(Action);
            Result := Action = caNone;
          end;
        finally
          Dec(FInClosing);
        end;
        if Result then
        begin
          // le dialogue reste ouvert : une nouvelle demande de fermeture est possible
          ModalResult := mrNone;
          Hiding := False;
        end;
      end));
    DoLayout;
    DoShow;

    // une autre boîte TWinUIDialog ouverte sur la fenêtre (celle-ci est ouverte par un de
    // ses boutons) s'efface le temps de celle-ci
    FOwnerWnd := OwnerForm.FHandleWnd;
    Stacked := WUISuspendStackedDialog(FOwnerWnd);
    try
      FSuspended := False;
      FShowOp := (FDialog as IContentDialog).ShowAsync;
      WUIPushStackedDialog(Self);
      try
        WUIProcessMessagesUntil(
          function: Boolean
          begin
            // TWUIButton.ModalResult (ou ModalResult := … par code) : fermeture
            if ((ModalResult <> mrNone) or FCloseRequested) and not Hiding and not FSuspended and FOpen then
            begin
              Hiding := True;
              ClosedAsNone := FCloseRequested;
              FCloseRequested := False;
              (FDialog as IContentDialog).Hide;
            end;
            // FShowOp : celui du dernier affichage (la boîte a pu être effacée puis rouverte) ;
            // fenêtre fermée (AbortStackedDialog, ou détruite) : fin
            Result := ((not FSuspended) and ((FShowOp as IAsyncInfo).Status <> AsyncStatus.Started)) or
              ((FOwnerWnd <> 0) and not IsWindow(FOwnerWnd));
          end);
      finally
        WUIPopStackedDialog(Self);
      end;
      Res := ContentDialogResult.None;
      if (FShowOp as IAsyncInfo).Status = AsyncStatus.Completed then
        Res := FShowOp.GetResults;
    finally
      FShowOp := nil;
      FSuspended := False;
      if Stacked <> nil then
        Stacked.ResumeStackedDialog;
    end;
    // fermée pour un bouton à résultat mrNone : ShowModal rend mrNone, comme la
    // fermeture native
    if (ModalResult = mrNone) and not (ClosedAsNone and Hiding) then
      case Res of
        ContentDialogResult.Primary: ModalResult := FPrimaryResult;
        ContentDialogResult.Secondary: ModalResult := FSecondaryResult;
      else
        ModalResult := FCloseResult;   // bouton de fermeture ou Échap
      end;
  finally
    // valeurs recopiées dans les contrôles Delphi (lisibles après ShowModal)
    WUIDetachChildren(Self);
    SetCompactFlyouts(False);
    FRoot := nil;
    FContent := nil;
    FDialog := nil;
  end;
  DoHide;
  Result := ModalResult;
  finally
    BusyResume(Busy);
  end;
end;

procedure TWinUIDialog.SetPrimaryButtonEnabled(const Value: Boolean);
begin
  FPrimaryButtonEnabled := Value;
  if FDialog <> nil then
    (FDialog as IContentDialog).IsPrimaryButtonEnabled := Value;
end;

procedure TWinUIDialog.SetSecondaryButtonEnabled(const Value: Boolean);
begin
  FSecondaryButtonEnabled := Value;
  if FDialog <> nil then
    (FDialog as IContentDialog).IsSecondaryButtonEnabled := Value;
end;

procedure TWinUIDialog.SetPrimaryButtonText(const Value: string);
begin
  FPrimaryButtonText := Value;
  if FDialog <> nil then
    (FDialog as IContentDialog).PrimaryButtonText := TWindowsString(Value);
end;

procedure TWinUIDialog.SetSecondaryButtonText(const Value: string);
begin
  FSecondaryButtonText := Value;
  if FDialog <> nil then
    (FDialog as IContentDialog).SecondaryButtonText := TWindowsString(Value);
end;

procedure TWinUIDialog.SetCloseButtonText(const Value: string);
begin
  FCloseButtonText := Value;
  if FDialog <> nil then
    (FDialog as IContentDialog).CloseButtonText := TWindowsString(Value);
end;

// Clic sur un bouton du ContentDialog (aussi Échap pour le bouton de fermeture). Sans
// gestionnaire Delphi : False, fermeture native avec ce bouton, comme avant. Avec : True
// (la boîte reste ouverte) et le gestionnaire est appelé juste après l'événement natif,
// par la boucle de messages ; Cancel laissé à False : ModalResult du bouton, la boucle de
// ShowModal ferme la boîte. Pendant l'événement natif, une question posée par le
// gestionnaire effacerait la boîte (Hide) puis la rouvrirait (ShowAsync) : WinUI ne le
// supporte pas pendant le Click de ses propres boutons (violation d'accès dans
// Microsoft.UI.Xaml.dll).
function TWinUIDialog.DialogButtonClicked(AButton: TWUIDialogButton): Boolean;
var
  Show: Integer;
begin
  case AButton of
    dbPrimary: Result := Assigned(FOnPrimaryButtonClick);
    dbSecondary: Result := Assigned(FOnSecondaryButtonClick);
  else
    Result := Assigned(FOnCloseButtonClick);
  end;
  if not Result then
    Exit;
  Show := FShowCount;
  WUIRunLater(
    procedure
    var
      Ev: TWUIDialogButtonEvent;
      Res: TModalResult;
      Cancel: Boolean;
    begin
      // boîte fermée, rouverte depuis, ou déjà en fermeture
      if (Show <> FShowCount) or (FDialog = nil) or FSuspended or (ModalResult <> mrNone) then
        Exit;
      case AButton of
        dbPrimary: begin Ev := FOnPrimaryButtonClick; Res := FPrimaryResult; end;
        dbSecondary: begin Ev := FOnSecondaryButtonClick; Res := FSecondaryResult; end;
      else
        Ev := FOnCloseButtonClick;
        Res := FCloseResult;
      end;
      if not Assigned(Ev) then
        Exit;
      Cancel := False;
      try
        Ev(Self, Cancel);
      except
        on E: Exception do
        begin
          Cancel := True;
          WUIShowException(E);
        end;
      end;
      if not Cancel and (Show = FShowCount) and (FDialog <> nil) and (ModalResult = mrNone) then
      begin
        if Res <> mrNone then
          ModalResult := Res
        else
          // résultat mrNone : ModalResult ne fermerait pas la boîte ; la boucle de
          // ShowModal la ferme quand même (fermeture native, comme sans gestionnaire)
          FCloseRequested := True;
      end;
    end, Alive);
end;

function TWinUIDialog.StackedDialogWnd: HWND;
begin
  Result := FOwnerWnd;
end;

// Un autre dialogue va s'afficher sur la fenêtre : la boîte se masque (sans CloseQuery
// ni OnClose) ; ses contrôles et leurs valeurs restent (même ContentDialog)
function TWinUIDialog.SuspendStackedDialog: Boolean;
var
  Info: IAsyncInfo;
begin
  Result := False;
  // dans l'événement Closing (question d'un OnCloseQuery) : la boîte ne peut pas être
  // effacée puis rouverte pendant sa propre fermeture ; l'appelant se replie sur une
  // boîte Windows
  if FSuspended or (FDialog = nil) or (FShowOp = nil) or (FInClosing > 0) then
    Exit;
  Info := FShowOp as IAsyncInfo;
  if Info.Status <> AsyncStatus.Started then
    Exit;
  FSuspending := True;
  try
    FOpen := False;
    (FDialog as IContentDialog).Hide;
    WUIProcessMessagesUntil(
      function: Boolean
      begin
        Result := (Info.Status <> AsyncStatus.Started) or
          ((FOwnerWnd <> 0) and not IsWindow(FOwnerWnd));
      end);
  finally
    FSuspending := False;
  end;
  FSuspended := True;
  Result := True;
end;

// La fenêtre se ferme (fermeture acceptée) : la boîte se ferme (CloseResult) sans
// CloseQuery, avant la destruction du contenu XAML de la fenêtre
procedure TWinUIDialog.AbortStackedDialog;
var
  Info: IAsyncInfo;
  T0: UInt64;
begin
  FAborted := True;
  if ModalResult = mrNone then
    ModalResult := FCloseResult;
  if FSuspended or (FDialog = nil) or (FShowOp = nil) then
    Exit;
  Info := FShowOp as IAsyncInfo;
  if Info.Status <> AsyncStatus.Started then
    Exit;
  FSuspending := True;   // pas de CloseQuery : la fermeture est déjà décidée
  try
    try
      (FDialog as IContentDialog).Hide;
    except
      Exit;
    end;
    T0 := GetTickCount64;
    WUIProcessMessagesUntil(
      function: Boolean
      begin
        Result := (Info.Status <> AsyncStatus.Started) or (GetTickCount64 - T0 > 2000);
      end);
  finally
    FSuspending := False;
  end;
end;

// L'autre dialogue est fermé : la boîte revient. Fenêtre fermée entre-temps : la boîte
// se termine (CloseResult)
procedure TWinUIDialog.ResumeStackedDialog;
begin
  if not FSuspended then
    Exit;
  if FAborted then
  begin
    // fenêtre en fermeture : la boîte n'est pas rouverte, ShowModal se termine
    FSuspended := False;
    Exit;
  end;
  FOpen := False;
  try
    if (FDialog <> nil) and ((FOwnerWnd = 0) or IsWindow(FOwnerWnd)) then
      FShowOp := (FDialog as IContentDialog).ShowAsync;
  except
    if ModalResult = mrNone then
      ModalResult := FCloseResult;
  end;
  if (FDialog = nil) or ((FOwnerWnd <> 0) and not IsWindow(FOwnerWnd)) then
    if ModalResult = mrNone then
      ModalResult := FCloseResult;
  FSuspended := False;
end;

{ Mise en page : Align / Anchors façon VCL, en DIP }

procedure TWinUIForm.DoLayout;
begin
  if (FRoot = nil) or FInLayout then
    Exit;
  FLayoutPending := False;
  FInLayout := True;
  try
    WUILayoutChildren(Self, FLiveClient, FDesignClient, CurrentPPI);
  finally
    FInLayout := False;
  end;
end;

procedure WUILayoutChildren(AContainer: TWinControl; const AClient, ADesignClient: TSizeF; APPI: Integer);
var
  Items: TList<TWUIControl>;
  Avail: TRectF;
  DX, DY: Single;
  K: Single;

  // Un contrôle lié au bord droit (ou bas) du conteneur est confié à WinUI
  // (Stretch / Right / Bottom + marges) : il suit le redimensionnement dans la
  // même passe de mise en page que la fenêtre. Avec une largeur imposée après
  // SizeChanged, il aurait un temps de retard (contrôle rogné, scintillement).
  procedure Place(C: TWUIControl; const R: TRectF);
  var
    M: Thickness;
    FE: IFrameworkElement;
    StretchH, StretchV, ToRight, ToBottom: Boolean;
  begin
    FE := C.Element;
    if FE = nil then
      Exit;
    case C.Align of
      alTop, alBottom, alClient:
        begin
          StretchH := True;
          ToRight := False;
        end;
      alLeft:
        begin
          StretchH := False;
          ToRight := False;
        end;
      alRight:
        begin
          StretchH := False;
          ToRight := True;
        end;
    else
      StretchH := (akLeft in C.Anchors) and (akRight in C.Anchors);
      ToRight := not (akLeft in C.Anchors) and (akRight in C.Anchors);
    end;
    case C.Align of
      alLeft, alRight, alClient:
        begin
          StretchV := True;
          ToBottom := False;
        end;
      alTop:
        begin
          StretchV := False;
          ToBottom := False;
        end;
      alBottom:
        begin
          StretchV := False;
          ToBottom := True;
        end;
    else
      StretchV := (akTop in C.Anchors) and (akBottom in C.Anchors);
      ToBottom := not (akTop in C.Anchors) and (akBottom in C.Anchors);
    end;

    M.Left := 0;
    M.Top := 0;
    M.Right := 0;
    M.Bottom := 0;
    if StretchH then
    begin
      M.Left := R.Left;
      M.Right := AClient.Width - R.Right;
      FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Stretch);
      FE.Width := NaN;
    end
    else if ToRight then
    begin
      M.Right := AClient.Width - R.Right;
      FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Right);
      FE.Width := Max(0, R.Width);
    end
    else
    begin
      M.Left := R.Left;
      FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Left);
      FE.Width := Max(0, R.Width);
    end;
    if StretchV then
    begin
      M.Top := R.Top;
      M.Bottom := AClient.Height - R.Bottom;
      FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Stretch);
      FE.Height := NaN;
    end
    else if ToBottom then
    begin
      M.Bottom := AClient.Height - R.Bottom;
      FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Bottom);
      FE.Height := Max(0, R.Height);
    end
    else
    begin
      M.Top := R.Top;
      FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Top);
      FE.Height := Max(0, R.Height);
    end;
    // hauteur décidée par WinUI (Expander qui se replie, texte agrandi dans Windows…)
    if not StretchV then
      C.ApplyLiveHeight(FE, R.Height);
    FE.Margin := M;
    if C is TWUICustomContainer then
      WUILayoutChildren(TWUICustomContainer(C),
        TWUICustomContainer(C).LiveClientSize(TSizeF.Create(Max(0, R.Width), Max(0, R.Height))),
        TWUICustomContainer(C).DesignClientSize, APPI);
  end;

  procedure DoAlign(AAlign: TAlign);
  var
    Sorted: TList<TWUIControl>;
    C: TWUIControl;
    D: TRectF;
    M: TRectF;
  begin
    Sorted := TList<TWUIControl>.Create;
    try
      for C in Items do
        if C.Align = AAlign then
          Sorted.Add(C);
      Sorted.Sort(TComparer<TWUIControl>.Construct(
        function(const A, B: TWUIControl): Integer
        begin
          case AAlign of
            alTop:    Result := CompareValue(A.DesignRect.Top, B.DesignRect.Top);
            alBottom: Result := CompareValue(B.DesignRect.Bottom, A.DesignRect.Bottom);
            alLeft:   Result := CompareValue(A.DesignRect.Left, B.DesignRect.Left);
            alRight:  Result := CompareValue(B.DesignRect.Right, A.DesignRect.Right);
          else
            Result := 0;
          end;
        end));
      for C in Sorted do
      begin
        D := C.DesignRect;
        // hauteur réelle d'un contrôle à hauteur automatique : les suivants se décalent
        if C.LiveGrows and (AAlign in [alTop, alBottom]) and (C.Element <> nil) and
          (C.Element.ActualHeight > 0) then
          D.Height := C.Element.ActualHeight;
        // AlignWithMargins : marges VCL (pixels de conception) converties en DIP
        if C.AlignWithMargins then
          M := RectF(C.Margins.Left * K, C.Margins.Top * K, C.Margins.Right * K, C.Margins.Bottom * K)
        else
          M := TRectF.Empty;
        case AAlign of
          alTop:
            begin
              Place(C, RectF(Avail.Left + M.Left, Avail.Top + M.Top, Avail.Right - M.Right,
                Avail.Top + M.Top + D.Height));
              Avail.Top := Avail.Top + M.Top + D.Height + M.Bottom;
            end;
          alBottom:
            begin
              Place(C, RectF(Avail.Left + M.Left, Avail.Bottom - M.Bottom - D.Height,
                Avail.Right - M.Right, Avail.Bottom - M.Bottom));
              Avail.Bottom := Avail.Bottom - M.Bottom - D.Height - M.Top;
            end;
          alLeft:
            begin
              Place(C, RectF(Avail.Left + M.Left, Avail.Top + M.Top, Avail.Left + M.Left + D.Width,
                Avail.Bottom - M.Bottom));
              Avail.Left := Avail.Left + M.Left + D.Width + M.Right;
            end;
          alRight:
            begin
              Place(C, RectF(Avail.Right - M.Right - D.Width, Avail.Top + M.Top, Avail.Right - M.Right,
                Avail.Bottom - M.Bottom));
              Avail.Right := Avail.Right - M.Right - D.Width - M.Left;
            end;
          alClient:
            Place(C, RectF(Avail.Left + M.Left, Avail.Top + M.Top, Avail.Right - M.Right,
              Avail.Bottom - M.Bottom));
        end;
      end;
    finally
      Sorted.Free;
    end;
  end;

var
  C: TWUIControl;
  D: TRectF;
  L, T, W, H: Single;
begin
  // conteneur à mise en page propre (pile, grille à cellules…)
  if (AContainer is TWUICustomContainer) and TWUICustomContainer(AContainer).ArrangeChildren(AClient, APPI) then
    Exit;
  Items := TList<TWUIControl>.Create;
  try
    for var I := 0 to AContainer.ControlCount - 1 do
      // la barre de titre WinUI de la fenêtre est placée par la fiche, au-dessus
      if (AContainer.Controls[I] is TWUIControl) and AContainer.Controls[I].Visible and
        not TWUIControl(AContainer.Controls[I]).IsWindowTitleBar then
        Items.Add(TWUIControl(AContainer.Controls[I]));

    // Conversion pixels de conception -> DIP, et Padding du conteneur
    if APPI <= 0 then
      APPI := 96;
    K := 96 / APPI;
    Avail := RectF(AContainer.Padding.Left * K, AContainer.Padding.Top * K,
      AClient.Width - AContainer.Padding.Right * K, AClient.Height - AContainer.Padding.Bottom * K);
    DoAlign(alTop);
    DoAlign(alBottom);
    DoAlign(alLeft);
    DoAlign(alRight);
    DoAlign(alClient);

    DX := AClient.Width - ADesignClient.Width;
    DY := AClient.Height - ADesignClient.Height;
    for C in Items do
      if C.Align in [alNone, alCustom] then
      begin
        D := C.DesignRect;
        L := D.Left;
        T := D.Top;
        W := D.Width;
        H := D.Height;
        if akRight in C.Anchors then
        begin
          if akLeft in C.Anchors then
            W := W + DX
          else
            L := L + DX;
        end
        else if not (akLeft in C.Anchors) then
          L := L + DX / 2;
        if akBottom in C.Anchors then
        begin
          if akTop in C.Anchors then
            H := H + DY
          else
            T := T + DY;
        end
        else if not (akTop in C.Anchors) then
          T := T + DY / 2;
        Place(C, RectF(L, T, L + W, T + H));
      end;
  finally
    Items.Free;
  end;
end;

initialization
  WUIRegisterDialogHostProvider(FormDialogHost);
  WUIRegisterInputBlocker(FormInputBlocker);
  WUIDialogBefore := BusySuspend;
  WUIDialogAfter := BusyResume;
  WUILayoutChildrenProc := WUILayoutChildren;
  RegisterClass(TWinUIForm);
  RegisterClass(TWinUIDialog);
  GLiveForms := TList<TWinUIForm>.Create;

finalization
  if GActionTimer <> 0 then
    KillTimer(0, GActionTimer);
  if GDeferTimer <> 0 then
    KillTimer(0, GDeferTimer);
  FreeAndNil(GLiveForms);
  if (GWndHooks <> nil) and (GWndHooks.Count = 0) then
    FreeAndNil(GWndHooks);

end.
