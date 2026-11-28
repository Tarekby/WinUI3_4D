{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   TWinUIPage : page conçue au designer comme un       }
{   cadre (TFrame), affichée par la navigation native   }
{   d'un Frame WinUI (TWUIFrame)                        }
{                                                       }
{*******************************************************}

unit WinUI.Pages;

{
  L'équivalent designer des pages XAML (TXamlPage) :

  - TWinUIPage est un TFrame : chaque page a son unité et son .dfm, conçus au
    designer avec la palette WinUI 3 (Fichier > Nouveau > Autre > WinUI for Delphi >
    Page WinUI 3).
  - TWUIFrame est le Frame natif de WinUI, posé sur la fiche (souvent dans une
    TWUINavigationView, Align = alClient) : Frame1.Navigate(TPageClient, 42).
    Historique, Retour / Suivant et transitions sont ceux de WinUI.
  - Chaque page reçoit NavigatedTo (paramètre, mode), NavigatingFrom (annulable) et
    NavigatedFrom, comme une page XAML ; OnNavigatedTo… au designer.
  - CacheMode reprend NavigationCacheMode : pcDisabled (par défaut, natif) crée une
    nouvelle instance à chaque navigation, y compris au retour ; pcRequired garde
    l'instance (une par classe) ; pcEnabled aussi, dans la limite de CacheSize.

  À l'exécution, le Frame navigue vers une Page native ; le contenu de la page Delphi
  (ses contrôles, construits en XAML comme ceux d'une fiche) y est posé. L'entrée
  d'historique ne porte qu'un jeton : la classe et le paramètre restent côté Delphi.
}

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Variants,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop,
  WinUI.Motion,
  WinUI.Controls,
  WinUI.Forms;

type
  /// Mode d'une navigation (Navigation.NavigationMode natif)
  TWUINavigationMode = (nmNew, nmBack, nmForward, nmRefresh);
  /// Instance gardée d'une navigation à l'autre (Page.NavigationCacheMode natif)
  TWUIPageCacheMode = (pcDisabled, pcEnabled, pcRequired);
  /// Transition native d'une navigation (WinUI.Motion), redéclarée pour les unités des pages
  TWUINavTransition = WinUI.Motion.TWUINavTransition;

const
  ntDefault = WinUI.Motion.ntDefault;
  ntEntrance = WinUI.Motion.ntEntrance;
  ntDrillIn = WinUI.Motion.ntDrillIn;
  ntSlideFromRight = WinUI.Motion.ntSlideFromRight;
  ntSlideFromLeft = WinUI.Motion.ntSlideFromLeft;
  ntSlideFromBottom = WinUI.Motion.ntSlideFromBottom;
  ntSuppress = WinUI.Motion.ntSuppress;

type
  TWUIFrame = class;
  TWinUIPage = class;
  TWinUIPageClass = class of TWinUIPage;

  TWUINavigatedEvent = procedure(Sender: TObject; const Parameter: Variant;
    Mode: TWUINavigationMode) of object;
  TWUINavigatedFromEvent = procedure(Sender: TObject; Mode: TWUINavigationMode) of object;
  TWUINavigatingFromEvent = procedure(Sender: TObject; Mode: TWUINavigationMode;
    var Cancel: Boolean) of object;
  TWUIFrameNavigatedEvent = procedure(Sender: TObject; Page: TWinUIPage;
    Mode: TWUINavigationMode) of object;

  /// Composant prévenu des navigations d'un TWUIFrame (TWUINavigationView liée)
  IWUIFrameClient = interface
    ['{4D7C2B91-0E6A-4F3D-8B25-9A1C6E3F7D40}']
    procedure FrameNavigated(AFrame: TWUIFrame);
  end;

  /// Page conçue au designer (cadre), affichée dans un TWUIFrame
  TWinUIPage = class(Vcl.Forms.TFrame, IWUIHost, IWUIStyleScope)
  private
    FStyleName: string;
    FFrame: TWUIFrame;
    FRoot: IFrameworkElement;
    FDesignClient: TSizeF;
    FLiveClient: TSizeF;
    FInLayout: Boolean;
    FLayoutPending: Boolean;
    FDensity: TWUIDensity;
    FCacheMode: TWUIPageCacheMode;
    FParameter: Variant;
    FAlive: IWUIAlive;
    FOnCreate: TNotifyEvent;
    FOnDestroy: TNotifyEvent;
    FOnNavigatedTo: TWUINavigatedEvent;
    FOnNavigatingTo: TWUINavigatedEvent;
    FOnNavigatedFrom: TWUINavigatedFromEvent;
    FOnNavigatingFrom: TWUINavigatingFromEvent;
    function Alive: IWUIAlive;
    function BuildRootXaml: string;
    procedure DoLayout;
    procedure SetDensity(const Value: TWUIDensity);
    procedure SetWinUIStyleName(const Value: string);
    function WUIStyleName: string;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMWUILayout(var Message: TMessage); message WM_WUI_LAYOUT;
    /// Contenu construit et posé dans la Page native ANative
    procedure AttachLive(const ANative: IInspectable);
    /// Contrôles WinUI détachés (état recopié) ; le XAML reste à la Page native, que
    /// le Frame relâche (transition de sortie intacte)
    procedure DetachLive;
  protected
    /// Page sur le point d'être affichée, contenu WinUI pas encore construit : les valeurs
    /// posées ici passent dans le contenu sans événement de changement (comme l'OnShow
    /// d'une fiche, avant sa fenêtre)
    procedure NavigatingTo(const AParameter: Variant; AMode: TWUINavigationMode); virtual;
    /// Page affichée (après son contenu) : AMode nmNew, nmBack…
    procedure NavigatedTo(const AParameter: Variant; AMode: TWUINavigationMode); virtual;
    /// Navigation demandée vers une autre page : ACancel := True la refuse
    procedure NavigatingFrom(AMode: TWUINavigationMode; var ACancel: Boolean); virtual;
    /// Page quittée (son contenu n'est plus lié)
    procedure NavigatedFrom(AMode: TWUINavigationMode); virtual;
    { IWUIHost }
    function WUIIsLive: Boolean;
    procedure WUIRequestLayout;
    function WUIChildHost(AContainer: TWinControl): IPanel;
    function WUIDesignOffset: TPointF;
    function WUIDensity: TWUIDensity;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AfterConstruction; override;
    procedure BeforeDestruction; override;
    /// Navigation dans le Frame de la page (raccourci de Frame.Navigate)
    function Navigate(APage: TWinUIPageClass): Boolean; overload;
    function Navigate(APage: TWinUIPageClass; const AParameter: Variant): Boolean; overload;
    function Navigate(APage: TWinUIPageClass; const AParameter: Variant;
      ATransition: TWUINavTransition): Boolean; overload;
    /// Retour à la page précédente du Frame (sans effet s'il n'y en a pas)
    procedure GoBack;
    /// Applique tout de suite la mise en page en attente (comme TWinUIForm.UpdateLayout)
    procedure UpdateLayout;
    /// Frame qui affiche la page (nil hors navigation)
    property Frame: TWUIFrame read FFrame;
    /// Paramètre de la dernière navigation vers la page
    property Parameter: Variant read FParameter;
    /// Racine XAML (Grid) du contenu affiché, nil hors affichage
    property RootElement: IFrameworkElement read FRoot;
  published
    /// Instance gardée (NavigationCacheMode) : pcDisabled, une nouvelle page à chaque
    /// navigation (même au retour) ; pcRequired, toujours la même ; pcEnabled, gardée
    /// dans la limite de TWUIFrame.CacheSize
    property CacheMode: TWUIPageCacheMode read FCacheMode write FCacheMode default pcDisabled;
    /// wdCompact : contrôles de la page en densité compacte ; wdDefault : celle de la fiche
    property Density: TWUIDensity read FDensity write SetDensity default wdDefault;
    /// Style de la page (TWUIStyleManager.StyleNames) ; '' : celui de la fiche qui
    /// l'affiche, sinon de l'application. Les aperçus du designer le prennent
    property WinUIStyleName: string read FStyleName write SetWinUIStyleName;
    /// Page créée (contrôles du .dfm chargés), avant toute navigation
    property OnCreate: TNotifyEvent read FOnCreate write FOnCreate;
    property OnDestroy: TNotifyEvent read FOnDestroy write FOnDestroy;
    /// Page affichée : Parameter, celui de Navigate ; Mode : nmNew, nmBack, nmForward
    property OnNavigatedTo: TWUINavigatedEvent read FOnNavigatedTo write FOnNavigatedTo;
    /// Avant l'affichage, contenu pas encore construit (voir NavigatingTo)
    property OnNavigatingTo: TWUINavigatedEvent read FOnNavigatingTo write FOnNavigatingTo;
    /// Page quittée
    property OnNavigatedFrom: TWUINavigatedFromEvent read FOnNavigatedFrom write FOnNavigatedFrom;
    /// Avant de quitter la page : Cancel := True la garde (saisie non enregistrée…)
    property OnNavigatingFrom: TWUINavigatingFromEvent read FOnNavigatingFrom write FOnNavigatingFrom;
  end;

  /// Frame natif de WinUI : affiche des TWinUIPage, avec l'historique de navigation
  TWUIFrame = class(TWUIControl)
  private type
    TEntry = record
      PageClass: TWinUIPageClass;
      Parameter: Variant;
    end;
  private
    FStartPage: string;
    FTransition: TWUINavTransition;
    FCacheSize: Integer;
    FEntries: TDictionary<Integer, TEntry>;
    FNextToken: Integer;
    FCurrent: TWinUIPage;
    FCurrentToken: Integer;
    FCache: TList<TWinUIPage>;      // pages gardées (CacheMode), la plus récente en dernier
    FDoomed: TList<TWinUIPage>;     // pages quittées, libérées après le traitement en cours
    FFlushQueued: Boolean;
    FPurgeQueued: Boolean;
    FPending: Boolean;              // navigation demandée avant l'affichage
    FPendingEntry: TEntry;
    FPendingTransition: TWUINavTransition;
    FClients: TList<TComponent>;
    FNavigatedToken: EventRegistrationToken;
    FNavigatingToken: EventRegistrationToken;
    FOnNavigated: TWUIFrameNavigatedEvent;
    function NewToken(APage: TWinUIPageClass; const AParameter: Variant): Integer;
    function NavigateEntry(AToken: Integer; ATransition: TWUINavTransition): Boolean;
    function TakeCached(AClass: TWinUIPageClass): TWinUIPage;
    procedure Keep(APage: TWinUIPage);
    procedure Doom(APage: TWinUIPage);
    procedure FlushDoomed;
    procedure PurgeEntries;
    procedure FreePages;
    procedure NavigatingLive(const AArgs: Navigation_INavigatingCancelEventArgs);
    procedure NavigatedLive(const AArgs: Navigation_INavigationEventArgs);
    procedure NotifyClients;
    function GetCanGoBack: Boolean;
    function GetCanGoForward: Boolean;
    function GetBackStackDepth: Integer;
    procedure SetCacheSize(const Value: Integer);
    procedure SetStartPage(const Value: string);
  protected
    function XamlTag: string; override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Affiche la page APage (nouvelle entrée d'historique). AParameter : valeur
    /// remise à NavigatedTo (nombre, texte, date… : un identifiant plutôt qu'un objet,
    /// comme en XAML). Avant l'affichage de la fenêtre, la navigation est faite à son
    /// ouverture. ATransition : ntDefault, celle de Transition
    function Navigate(APage: TWinUIPageClass): Boolean; overload;
    function Navigate(APage: TWinUIPageClass; const AParameter: Variant): Boolean; overload;
    function Navigate(APage: TWinUIPageClass; const AParameter: Variant;
      ATransition: TWUINavTransition): Boolean; overload;
    /// Même chose par le nom de la classe ('TPageClient', ou 'PageClient'), enregistrée
    /// par RegisterClass (fait par l'unité créée par l'assistant)
    function Navigate(const APageName: string): Boolean; overload;
    function Navigate(const APageName: string; const AParameter: Variant): Boolean; overload;
    procedure GoBack;
    procedure GoForward;
    /// Vide l'historique (Retour et Suivant)
    procedure ClearHistory;
    /// Instance d'une page gardée (CacheMode pcRequired ou pcEnabled) avant de naviguer vers
    /// elle, pour préparer ses données (ex. : ne l'afficher que si une recherche trouve
    /// quelque chose) : la page affichée si elle est de cette classe, sinon celle du cache,
    /// sinon une nouvelle, mise dans le cache. La navigation suivante vers APage la reprend.
    /// Libérée avec le Frame, comme les autres pages gardées. Exception si pcDisabled
    function Prepare(APage: TWinUIPageClass): TWinUIPage;
    /// Libère une page gardée qui n'est plus affichée (ex. page ouverte par Prepare pour
    /// une seule saisie, dont l'appelant a lu le résultat) : retirée du cache, libérée après
    /// le traitement en cours. Sans effet sur la page affichée ou une page hors du cache
    procedure Discard(APage: TWinUIPage);
    /// Classe de page enregistrée de ce nom (avec ou sans T), nil si aucune
    class function FindPageClass(const AName: string): TWinUIPageClass;
    /// Prévenu après chaque navigation (TWUINavigationView liée)
    procedure AddClient(AClient: TComponent);
    procedure RemoveClient(AClient: TComponent);
    /// Page affichée (nil avant la première navigation)
    property CurrentPage: TWinUIPage read FCurrent;
    property CanGoBack: Boolean read GetCanGoBack;
    property CanGoForward: Boolean read GetCanGoForward;
    property BackStackDepth: Integer read GetBackStackDepth;
  published
    property Align default alClient;
    /// Page affichée à l'ouverture de la fenêtre (nom de classe enregistrée), si aucune
    /// navigation n'a été demandée avant ; '' : aucune
    property StartPage: string read FStartPage write SetStartPage;
    /// Transition des navigations sans transition explicite (ntDefault : celle du Frame)
    property Transition: TWUINavTransition read FTransition write FTransition default ntDefault;
    /// Nombre de pages pcEnabled gardées (Frame.CacheSize natif)
    property CacheSize: Integer read FCacheSize write SetCacheSize default 10;
    /// Après chaque navigation (Page : la page affichée)
    property OnNavigated: TWUIFrameNavigatedEvent read FOnNavigated write FOnNavigated;
  end;

implementation

uses
  System.Math,
  System.Win.WinRT,
  WinUI.MenuEntries,
  WinUI.Xaml.Lang;

const
  PAGE_TOKEN = 'wui.page:';
  PAGE_COLOR = $00F3F3F3;   // ApplicationPageBackgroundThemeBrush, thème clair (designer)

  sFrameHint: TXamlText = (
    EN: 'Frame: TWinUIPage pages shown at run time (Navigate)';
    FR: 'Frame : pages TWinUIPage affichées à l''exécution (Navigate)';
    DE: 'Frame: TWinUIPage-Seiten zur Laufzeit angezeigt (Navigate)';
    JA: 'Frame: 実行時に TWinUIPage ページを表示 (Navigate)');
  sFrameStart: TXamlText = (
    EN: 'Start page: %s';
    FR: 'Page de départ : %s';
    DE: 'Startseite: %s';
    JA: '開始ページ: %s');
  sPageNotFound: TXamlText = (
    EN: 'Page "%s" not found: its unit must be in the project and call RegisterClass(T%s)';
    FR: 'Page « %s » introuvable : son unité doit être dans le projet et appeler RegisterClass(T%s)';
    DE: 'Seite "%s" nicht gefunden: ihre Unit muss im Projekt sein und RegisterClass(T%s) aufrufen';
    JA: 'ページ "%s" が見つかりません: ユニットをプロジェクトに含め、RegisterClass(T%s) を呼び出してください');
  sPrepareNotCached: TXamlText = (
    EN: 'TWUIFrame.Prepare: %s is not kept (CacheMode = pcDisabled); a navigation would create another one';
    FR: 'TWUIFrame.Prepare : %s n''est pas gardée (CacheMode = pcDisabled) ; une navigation en créerait une autre';
    DE: 'TWUIFrame.Prepare: %s wird nicht behalten (CacheMode = pcDisabled); eine Navigation würde eine andere erstellen';
    JA: 'TWUIFrame.Prepare: %s は保持されません (CacheMode = pcDisabled)。ナビゲーションで別のインスタンスが作成されます');

type
  TWUIFrameNavigatedHandler = class(TWUIProcHandler<Navigation_INavigationEventArgs>,
    Navigation_NavigatedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Navigation_INavigationEventArgs); safecall;
  end;

  TWUIFrameNavigatingHandler = class(TWUIProcHandler<Navigation_INavigatingCancelEventArgs>,
    Navigation_NavigatingCancelEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Navigation_INavigatingCancelEventArgs); safecall;
  end;

procedure TWUIFrameNavigatedHandler.Invoke(sender: IInspectable; e: Navigation_INavigationEventArgs);
begin
  Fire(e);
end;

procedure TWUIFrameNavigatingHandler.Invoke(sender: IInspectable; e: Navigation_INavigatingCancelEventArgs);
begin
  Fire(e);
end;

function ModeOf(AMode: Navigation_NavigationMode): TWUINavigationMode;
begin
  case AMode of
    Navigation_NavigationMode.Back: Result := nmBack;
    Navigation_NavigationMode.Forward: Result := nmForward;
    Navigation_NavigationMode.Refresh: Result := nmRefresh;
  else
    Result := nmNew;
  end;
end;

// Jeton d'une entrée d'historique (paramètre natif de la navigation), -1 si l'entrée
// ne vient pas d'un TWUIFrame
function TokenOf(const AParameter: IInspectable): Integer;
var
  S: string;
begin
  Result := -1;
  if AParameter = nil then
    Exit;
  try
    S := WUIUnboxString(AParameter);
  except
    Exit;
  end;
  if S.StartsWith(PAGE_TOKEN) then
    Result := StrToIntDef(Copy(S, Length(PAGE_TOKEN) + 1, MaxInt), -1);
end;

{ TWinUIPage }

// Un .dfm existe pour cette classe ou une classe parente jusqu'à TWinUIPage
function HasPageResource(AClass: TClass): Boolean;
begin
  while (AClass <> nil) and (AClass <> TWinUIPage) do
  begin
    if FindResource(FindResourceHInstance(FindClassHInstance(AClass)), PChar(AClass.ClassName),
      RT_RCDATA) <> 0 then
      Exit(True);
    AClass := AClass.ClassParent;
  end;
  Result := False;
end;

constructor TWinUIPage.Create(AOwner: TComponent);
var
  NoDfm: Boolean;
begin
  // Page sans .dfm (TWinUIPage elle-même, ou classe dont les contrôles sont créés
  // par code) : TCustomFrame.Create exigerait une ressource ; créée comme au designer
  NoDfm := not (csDesignInstance in ComponentState) and not HasPageResource(ClassType);
  if NoDfm then
    SetDesignInstance(True);
  try
    inherited;
  finally
    if NoDfm then
      SetDesignInstance(False);
  end;
  // fond Fluent de page au designer, comme une TWinUIForm (sans effet à l'exécution :
  // le cadre VCL n'est jamais affiché)
  ParentBackground := False;
  ParentColor := False;
  Color := PAGE_COLOR;
end;

destructor TWinUIPage.Destroy;
begin
  if FRoot <> nil then
    try
      DetachLive;
    except
    end;
  if FAlive <> nil then
    FAlive.Kill;
  inherited;
end;

procedure TWinUIPage.AfterConstruction;
begin
  inherited;
  if not (csDesigning in ComponentState) and Assigned(FOnCreate) then
    FOnCreate(Self);
end;

procedure TWinUIPage.BeforeDestruction;
begin
  if not (csDesigning in ComponentState) and Assigned(FOnDestroy) then
    FOnDestroy(Self);
  inherited;
end;

function TWinUIPage.Alive: IWUIAlive;
begin
  if FAlive = nil then
    FAlive := WUINewAlive;
  Result := FAlive;
end;

function TWinUIPage.BuildRootXaml: string;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    // fond transparent : celui de la fenêtre (ou de la NavigationView) reste visible
    SB.Append('<Grid ').Append(WUI_XMLNS).Append(' x:Name="wui__root" Background="Transparent">');
    for var I := 0 to ControlCount - 1 do
      if Controls[I] is TWUIControl then
        TWUIControl(Controls[I]).BuildXaml(SB);
    SB.Append('</Grid>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

procedure TWinUIPage.AttachLive(const ANative: IInspectable);
var
  PPI: Integer;
begin
  if FRoot <> nil then
    DetachLive;
  PPI := CurrentPPI;
  if PPI <= 0 then
    PPI := 96;
  // taille de conception : celle du cadre au designer (ancrages, alignements)
  FDesignClient := TSizeF.Create(Width * 96 / PPI, Height * 96 / PPI);
  FLiveClient := FDesignClient;
  WUICaptureChildren(Self);
  try
    FRoot := WUILoadXaml(BuildRootXaml) as IFrameworkElement;
  except
    on E: Exception do
      raise WUIXamlLoadError(Name, E);
  end;
  if WUIDensity = wdCompact then
    WUISetCompactResources(FRoot, True);
  if FStyleName <> '' then
    WUIApplyScopeStyle(FRoot, FStyleName);
  // raccourcis des actions de la page sans commande ni menu (actifs tant qu'elle est affichée)
  WUIInstallActionAccelerators(Self, FRoot, Alive);
  (ANative as IUserControl).Content := FRoot as IUIElement;
  WUIAttachChildren(Self, FRoot);
  FRoot.add_SizeChanged(TWUISizeChangedHandler.Create(
    procedure(W, H: Double)
    begin
      FLiveClient := TSizeF.Create(W, H);
      DoLayout;
    end, Alive));
  DoLayout;
end;

procedure TWinUIPage.DetachLive;
begin
  if FRoot = nil then
    Exit;
  WUIDetachChildren(Self, True);
  FRoot := nil;
  // gestionnaires encore posés sur l'ancien contenu (SizeChanged) : sans effet
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
end;

procedure TWinUIPage.DoLayout;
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

procedure TWinUIPage.WMWUILayout(var Message: TMessage);
begin
  if FLayoutPending then
    DoLayout;
end;

procedure TWinUIPage.UpdateLayout;
begin
  if FLayoutPending then
    DoLayout;
  if FRoot <> nil then
    (FRoot as IUIElement).UpdateLayout;
end;

procedure TWinUIPage.SetDensity(const Value: TWUIDensity);
begin
  if FDensity = Value then
    Exit;
  FDensity := Value;
  if FRoot <> nil then
  begin
    WUIDensityChanged(Self);
    WUISetCompactResources(FRoot, WUIDensity = wdCompact);
    for var I := 0 to ControlCount - 1 do
      if Controls[I] is TWUIControl then
        TWUIControl(Controls[I]).RecreatePeer;
    WUIRequestLayout;
  end
  else if (csDesigning in ComponentState) and not (csLoading in ComponentState) then
    WUIDensityChanged(Self);
end;

procedure TWinUIPage.NavigatingTo(const AParameter: Variant; AMode: TWUINavigationMode);
begin
  if Assigned(FOnNavigatingTo) then
    FOnNavigatingTo(Self, AParameter, AMode);
end;

procedure TWinUIPage.NavigatedTo(const AParameter: Variant; AMode: TWUINavigationMode);
begin
  if Assigned(FOnNavigatedTo) then
    FOnNavigatedTo(Self, AParameter, AMode);
end;

procedure TWinUIPage.NavigatingFrom(AMode: TWUINavigationMode; var ACancel: Boolean);
begin
  if Assigned(FOnNavigatingFrom) then
    FOnNavigatingFrom(Self, AMode, ACancel);
end;

procedure TWinUIPage.NavigatedFrom(AMode: TWUINavigationMode);
begin
  if Assigned(FOnNavigatedFrom) then
    FOnNavigatedFrom(Self, AMode);
end;

function TWinUIPage.Navigate(APage: TWinUIPageClass): Boolean;
begin
  Result := Navigate(APage, Null, ntDefault);
end;

function TWinUIPage.Navigate(APage: TWinUIPageClass; const AParameter: Variant): Boolean;
begin
  Result := Navigate(APage, AParameter, ntDefault);
end;

function TWinUIPage.Navigate(APage: TWinUIPageClass; const AParameter: Variant;
  ATransition: TWUINavTransition): Boolean;
begin
  Result := (FFrame <> nil) and FFrame.Navigate(APage, AParameter, ATransition);
end;

procedure TWinUIPage.GoBack;
begin
  if FFrame <> nil then
    FFrame.GoBack;
end;

function TWinUIPage.WUIIsLive: Boolean;
begin
  Result := FRoot <> nil;
end;

procedure TWinUIPage.WUIRequestLayout;
begin
  if (FRoot = nil) or FLayoutPending then
    Exit;
  FLayoutPending := True;
  if not HandleAllocated or not PostMessage(Handle, WM_WUI_LAYOUT, 0, 0) then
    DoLayout;
end;

function TWinUIPage.WUIChildHost(AContainer: TWinControl): IPanel;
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

function TWinUIPage.WUIDesignOffset: TPointF;
begin
  Result := PointF(0, 0);
end;

function TWinUIPage.WUIStyleName: string;
begin
  Result := FStyleName;
end;

procedure TWinUIPage.SetWinUIStyleName(const Value: string);
begin
  if FStyleName = Value then
    Exit;
  FStyleName := Value;
  if FRoot <> nil then
    WUIApplyScopeStyle(FRoot, Value)
  else if csDesigning in ComponentState then
    WUIRefreshDesignPreviews;
end;

// Designer : fond par défaut aux couleurs du style de la page (ou de l'application)
procedure TWinUIPage.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  if (csDesigning in ComponentState) and (Color = PAGE_COLOR) then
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

// Densité de la page, sinon celle de la fiche (ou de la zone) qui affiche son Frame
function TWinUIPage.WUIDensity: TWUIDensity;
var
  H: IWUIHost;
  P: TWinControl;
begin
  Result := FDensity;
  if (Result = wdDefault) and (FFrame <> nil) then
  begin
    P := FFrame.Parent;
    while (P <> nil) and not Supports(P, IWUIHost, H) do
      P := P.Parent;
    if H <> nil then
      Result := H.WUIDensity;
  end;
end;

{ TWUIFrame }

constructor TWUIFrame.Create(AOwner: TComponent);
begin
  inherited;
  FCacheSize := 10;
  FEntries := TDictionary<Integer, TEntry>.Create;
  FCache := TList<TWinUIPage>.Create;
  FDoomed := TList<TWinUIPage>.Create;
  FClients := TList<TComponent>.Create;
  Align := alClient;
  SetBounds(0, 0, 400, 300);
end;

destructor TWUIFrame.Destroy;
begin
  // avant inherited : TWinControl.Destroy libérerait les pages (enfants VCL) en
  // laissant les listes pointer sur elles
  FreePages;
  for var C in FClients do
    C.RemoveFreeNotification(Self);
  FreeAndNil(FClients);
  FreeAndNil(FDoomed);
  FreeAndNil(FCache);
  FreeAndNil(FEntries);
  inherited;
end;

procedure TWUIFrame.FreePages;
begin
  if FCurrent <> nil then
  begin
    FCurrent.FFrame := nil;
    FreeAndNil(FCurrent);
  end;
  if FCache <> nil then
  begin
    for var P in FCache do
      P.Free;
    FCache.Clear;
  end;
  if FDoomed <> nil then
  begin
    for var P in FDoomed do
      P.Free;
    FDoomed.Clear;
  end;
end;

function TWUIFrame.XamlTag: string;
begin
  Result := 'Frame';
end;

procedure TWUIFrame.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FClients <> nil) then
    FClients.Remove(AComponent);
end;

procedure TWUIFrame.AddClient(AClient: TComponent);
begin
  if (AClient <> nil) and (FClients.IndexOf(AClient) < 0) then
  begin
    FClients.Add(AClient);
    AClient.FreeNotification(Self);
  end;
end;

procedure TWUIFrame.RemoveClient(AClient: TComponent);
begin
  if (FClients <> nil) and (FClients.Remove(AClient) >= 0) then
    AClient.RemoveFreeNotification(Self);
end;

procedure TWUIFrame.NotifyClients;
var
  C: IWUIFrameClient;
begin
  for var Client in FClients.ToArray do
    if Supports(Client, IWUIFrameClient, C) then
      C.FrameNavigated(Self);
end;

procedure TWUIFrame.SetCacheSize(const Value: Integer);
begin
  FCacheSize := Max(0, Value);
end;

procedure TWUIFrame.SetStartPage(const Value: string);
begin
  FStartPage := Trim(Value);
  Invalidate;
end;

class function TWUIFrame.FindPageClass(const AName: string): TWinUIPageClass;
var
  C: TPersistentClass;
begin
  Result := nil;
  if AName = '' then
    Exit;
  C := GetClass(AName);
  if (C = nil) and not AName.StartsWith('T', True) then
    C := GetClass('T' + AName);
  if (C <> nil) and C.InheritsFrom(TWinUIPage) then
    Result := TWinUIPageClass(C);
end;

function TWUIFrame.NewToken(APage: TWinUIPageClass; const AParameter: Variant): Integer;
var
  E: TEntry;
begin
  Inc(FNextToken);
  E.PageClass := APage;
  E.Parameter := AParameter;
  FEntries.Add(FNextToken, E);
  Result := FNextToken;
end;

function TWUIFrame.Navigate(APage: TWinUIPageClass): Boolean;
begin
  Result := Navigate(APage, Null, ntDefault);
end;

function TWUIFrame.Navigate(APage: TWinUIPageClass; const AParameter: Variant): Boolean;
begin
  Result := Navigate(APage, AParameter, ntDefault);
end;

function TWUIFrame.Navigate(APage: TWinUIPageClass; const AParameter: Variant;
  ATransition: TWUINavTransition): Boolean;
begin
  if APage = nil then
    raise EArgumentNilException.Create('APage');
  // classe connue par son nom (StartPage, éléments de NavigationView)
  if GetClass(APage.ClassName) = nil then
    RegisterClass(APage);
  if not IsLive then
  begin
    // fenêtre pas encore affichée : navigation faite à l'ouverture
    FPending := True;
    FPendingEntry.PageClass := APage;
    FPendingEntry.Parameter := AParameter;
    FPendingTransition := ATransition;
    Exit(True);
  end;
  Result := NavigateEntry(NewToken(APage, AParameter), ATransition);
end;

function TWUIFrame.Navigate(const APageName: string): Boolean;
begin
  Result := Navigate(APageName, Null);
end;

function TWUIFrame.Navigate(const APageName: string; const AParameter: Variant): Boolean;
var
  C: TWinUIPageClass;
  N: string;
begin
  C := FindPageClass(APageName);
  if C = nil then
  begin
    N := APageName;
    if N.StartsWith('T', True) then
      Delete(N, 1, 1);
    raise Exception.CreateFmt(XT(sPageNotFound), [APageName, N]);
  end;
  Result := Navigate(C, AParameter, ntDefault);
end;

// Navigation native vers une Page ; le contenu Delphi y est posé dans NavigatedLive
function TWUIFrame.NavigateEntry(AToken: Integer; ATransition: TWUINavTransition): Boolean;
var
  TN: Interop_TypeName;
begin
  if ATransition = ntDefault then
    ATransition := FTransition;
  var Name := TWindowsString('Microsoft.UI.Xaml.Controls.Page');   // gardé jusqu'à la fin de l'appel
  TN.Name := Name;
  TN.Kind := Interop_TypeKind.Metadata;
  var Param := WUIBoxString(PAGE_TOKEN + IntToStr(AToken));
  var Info := WUINavigationTransition(ATransition);
  if Info = nil then
    Result := (Peer as IFrame).Navigate(TN, Param)
  else
    Result := (Peer as IFrame).Navigate(TN, Param, Info);
end;

procedure TWUIFrame.PeerCreated;
var
  E: TEntry;
begin
  FNavigatingToken := (Peer as IFrame).add_Navigating(TWUIFrameNavigatingHandler.Create(
    procedure(A: Navigation_INavigatingCancelEventArgs)
    begin
      NavigatingLive(A);
    end, Alive));
  FNavigatedToken := (Peer as IFrame).add_Navigated(TWUIFrameNavigatedHandler.Create(
    procedure(A: Navigation_INavigationEventArgs)
    begin
      NavigatedLive(A);
    end, Alive));
  // Première page : navigation demandée avant l'ouverture, sinon la page affichée
  // avant une fermeture (fiche rouverte, contrôle recréé), sinon StartPage
  if FPending then
  begin
    FPending := False;
    NavigateEntry(NewToken(FPendingEntry.PageClass, FPendingEntry.Parameter), FPendingTransition);
  end
  else if (FCurrent <> nil) and FEntries.TryGetValue(FCurrentToken, E) then
  begin
    // instance reprise : passée par le cache, quel que soit son CacheMode
    FCache.Add(FCurrent);
    FCurrent := nil;
    NavigateEntry(NewToken(E.PageClass, E.Parameter), ntSuppress);
  end
  else if FStartPage <> '' then
    Navigate(FStartPage);
end;

procedure TWUIFrame.DetachPeer;
begin
  if Peer <> nil then
    try
      if FNavigatedToken.Value <> 0 then
        (Peer as IFrame).remove_Navigated(FNavigatedToken);
      if FNavigatingToken.Value <> 0 then
        (Peer as IFrame).remove_Navigating(FNavigatingToken);
    except
      // Frame déjà détruit
    end;
  FNavigatedToken.Value := 0;
  FNavigatingToken.Value := 0;
  // contenu de la page affichée détaché ; l'instance reste (reprise à la réouverture)
  if FCurrent <> nil then
    FCurrent.DetachLive;
  inherited;
end;

function TWUIFrame.TakeCached(AClass: TWinUIPageClass): TWinUIPage;
begin
  for var I := FCache.Count - 1 downto 0 do
    if FCache[I].ClassType = AClass then
    begin
      Result := FCache[I];
      FCache.Delete(I);
      Exit;
    end;
  Result := nil;
end;

// Page quittée gardée selon son CacheMode ; pages pcEnabled au-delà de CacheSize libérées
procedure TWUIFrame.Keep(APage: TWinUIPage);
var
  Count: Integer;
begin
  if APage.CacheMode = pcDisabled then
  begin
    Doom(APage);
    Exit;
  end;
  // une seule instance gardée par classe (comme le cache natif, par type de page)
  var Old := TakeCached(TWinUIPageClass(APage.ClassType));
  if Old <> nil then
    Doom(Old);
  FCache.Add(APage);
  Count := 0;
  for var I := FCache.Count - 1 downto 0 do
    if FCache[I].CacheMode = pcEnabled then
    begin
      Inc(Count);
      if Count > FCacheSize then
      begin
        var P := FCache[I];
        FCache.Delete(I);
        Doom(P);
      end;
    end;
end;

// Libérée après le traitement en cours : la navigation vient souvent d'un clic dans
// la page quittée (son gestionnaire n'est pas encore terminé)
procedure TWUIFrame.Doom(APage: TWinUIPage);
begin
  APage.FFrame := nil;
  FDoomed.Add(APage);
  if not FFlushQueued then
  begin
    FFlushQueued := True;
    WUIRunLater(FlushDoomed, Alive);
  end;
end;

procedure TWUIFrame.FlushDoomed;
begin
  FFlushQueued := False;
  var Pages := FDoomed.ToArray;
  FDoomed.Clear;
  for var P in Pages do
    P.Free;
end;

procedure TWUIFrame.NavigatingLive(const AArgs: Navigation_INavigatingCancelEventArgs);
var
  Cancel: Boolean;
begin
  if FCurrent = nil then
    Exit;
  Cancel := False;
  FCurrent.NavigatingFrom(ModeOf(AArgs.NavigationMode), Cancel);
  if Cancel then
    AArgs.Cancel := True;
end;

procedure TWUIFrame.NavigatedLive(const AArgs: Navigation_INavigationEventArgs);
var
  Token: Integer;
  E: TEntry;
  Mode: TWUINavigationMode;
  Page: TWinUIPage;
begin
  Token := TokenOf(AArgs.Parameter);
  if (Token < 0) or not FEntries.TryGetValue(Token, E) then
    Exit;
  Mode := ModeOf(AArgs.NavigationMode);
  // page quittée : contrôles détachés, puis gardée ou libérée
  if FCurrent <> nil then
  begin
    var Left := FCurrent;
    FCurrent := nil;
    Left.DetachLive;
    Left.NavigatedFrom(Mode);
    Keep(Left);
  end;
  Page := TakeCached(E.PageClass);
  if Page = nil then
  begin
    Page := E.PageClass.Create(nil);
    try
      // le cadre garde sa taille de conception (mise en page : WinUI)
      Page.Align := alNone;
      Page.Visible := True;
      Page.Parent := Self;
    except
      Page.Free;
      raise;
    end;
  end;
  Page.FFrame := Self;
  Page.FParameter := E.Parameter;
  FCurrent := Page;
  FCurrentToken := Token;
  Page.NavigatingTo(E.Parameter, Mode);
  Page.AttachLive(AArgs.Content);
  Page.NavigatedTo(E.Parameter, Mode);
  NotifyClients;
  // entrées abandonnées par l'historique natif (nouvelle navigation après un retour…)
  if not FPurgeQueued then
  begin
    FPurgeQueued := True;
    WUIRunLater(PurgeEntries, Alive);
  end;
  if Assigned(FOnNavigated) then
    FOnNavigated(Self, Page, Mode);
end;

// FEntries ne garde que les entrées encore atteignables : page affichée, historiques
// Retour et Suivant du Frame natif. Sinon il grossirait à chaque navigation
procedure TWUIFrame.PurgeEntries;
var
  Keep: TList<Integer>;

  procedure AddStack(const AStack: IVector_1__Navigation_IPageStackEntry);
  begin
    if AStack = nil then
      Exit;
    for var I := 0 to Integer(AStack.Size) - 1 do
    begin
      var T := TokenOf(AStack.GetAt(I).Parameter);
      if T >= 0 then
        Keep.Add(T);
    end;
  end;

begin
  FPurgeQueued := False;
  if not IsLive then
    Exit;   // historique natif indisponible : rien de sûr à retirer
  Keep := TList<Integer>.Create;
  try
    Keep.Add(FCurrentToken);
    AddStack((Peer as IFrame).BackStack);
    AddStack((Peer as IFrame).ForwardStack);
    for var T in FEntries.Keys.ToArray do
      if not Keep.Contains(T) then
        FEntries.Remove(T);
  finally
    Keep.Free;
  end;
end;

function TWUIFrame.GetCanGoBack: Boolean;
begin
  Result := IsLive and (Peer as IFrame).CanGoBack;
end;

function TWUIFrame.GetCanGoForward: Boolean;
begin
  Result := IsLive and (Peer as IFrame).CanGoForward;
end;

function TWUIFrame.GetBackStackDepth: Integer;
begin
  if IsLive then
    Result := (Peer as IFrame).BackStackDepth
  else
    Result := 0;
end;

procedure TWUIFrame.GoBack;
begin
  if CanGoBack then
    (Peer as IFrame).GoBack;
end;

procedure TWUIFrame.GoForward;
begin
  if CanGoForward then
    (Peer as IFrame).GoForward;
end;

procedure TWUIFrame.ClearHistory;
begin
  if IsLive then
  begin
    (Peer as IFrame).BackStack.Clear;
    (Peer as IFrame).ForwardStack.Clear;
    PurgeEntries;
  end;
  NotifyClients;
end;

function TWUIFrame.Prepare(APage: TWinUIPageClass): TWinUIPage;
begin
  if APage = nil then
    raise EArgumentNilException.Create('APage');
  // page affichée
  if (FCurrent <> nil) and (FCurrent.ClassType = APage) then
    Exit(FCurrent);
  // page gardée (laissée dans le cache : TakeCached la reprendra à la navigation)
  for var I := FCache.Count - 1 downto 0 do
    if FCache[I].ClassType = APage then
      Exit(FCache[I]);
  // nouvelle instance, créée comme à la navigation (NavigatedLive)
  Result := APage.Create(nil);
  try
    if Result.CacheMode = pcDisabled then
      raise EInvalidOperation.CreateFmt(XT(sPrepareNotCached), [APage.ClassName]);
    Result.Align := alNone;
    Result.Visible := True;
    Result.Parent := Self;
  except
    Result.Free;
    raise;
  end;
  FCache.Add(Result);
end;

procedure TWUIFrame.Discard(APage: TWinUIPage);
var
  I: Integer;
begin
  if (APage = nil) or (APage = FCurrent) then
    Exit;
  I := FCache.IndexOf(APage);
  if I < 0 then
    Exit;
  FCache.Delete(I);
  Doom(APage);
end;

procedure TWUIFrame.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  S: string;
begin
  // cadre pointillé : zone où les pages s'affichent
  C.Brush.Style := bsClear;
  C.Pen.Color := clFluentStroke;
  C.Pen.Style := psDot;
  C.Rectangle(R);
  C.Pen.Style := psSolid;
  S := XT(sFrameHint);
  if FStartPage <> '' then
    S := S + #13#10 + Format(XT(sFrameStart), [FStartPage]);
  C.Font.Name := 'Segoe UI';
  C.Font.Color := clFluentTextHint;
  C.Font.Height := -Sc(12);
  var TR := R;
  InflateRect(TR, -Sc(8), -Sc(8));
  var Calc := TR;
  DrawText(C.Handle, PChar(S), -1, Calc, DT_CENTER or DT_WORDBREAK or DT_CALCRECT or DT_NOPREFIX);
  OffsetRect(Calc, (TR.Left + TR.Right - Calc.Right - Calc.Left) div 2,
    (TR.Top + TR.Bottom - Calc.Bottom - Calc.Top) div 2);
  DrawText(C.Handle, PChar(S), -1, Calc, DT_CENTER or DT_WORDBREAK or DT_NOPREFIX);
end;

initialization
  RegisterClass(TWUIFrame);

end.
