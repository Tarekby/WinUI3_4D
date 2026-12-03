{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   TWUIHost : zone WinUI 3 dans une fiche VCL          }
{   (îlot XAML, DesktopWindowXamlSource)                }
{                                                       }
{*******************************************************}

unit WinUI.Host;

{
  Une application VCL classique garde sa fiche, ses contrôles et son TApplication.
  TWUIHost est un contrôle VCL qui affiche une zone WinUI 3 (« îlot XAML ») :
  on y pose au designer les contrôles WinUI for Delphi, comme sur une TWinUIForm.

  À l'exécution, l'îlot est une fenêtre enfant du TWUIHost ; les contrôles
  WinUI for Delphi y sont créés par XAML et mis en page (Align / Anchors) comme dans
  une fiche WinUI. Leur fenêtre VCL est invisible (message-only).

  La zone peut aussi afficher du XAML écrit à la main : XamlContent (n'importe quel
  élément WinUI), ou une page XAML (TXamlPage) avec l'unité WinUI.Xaml.VclHost :
  XamlPage = 'NomDeLaPage' dans l'inspecteur d'objets, ou WUIHost1.Navigate(TMaPage).
  Ce contenu remplit la zone, sous les contrôles WinUI for Delphi qui y sont posés.
}

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Graphics,
  Vcl.Controls,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Controls,
  WinUI.Forms;

type
  /// Zone WinUI 3 dans une fiche VCL
  TWUIHost = class(TCustomControl, IWUIHost, IWUIStyleScope)
  private
    FTheme: TWUITheme;
    FStyleName: string;
    FDensity: TWUIDensity;
    FCompactFlyouts: Boolean;   // roulettes date/heure compactes demandées
    FSource: Hosting_IDesktopWindowXamlSource;
    FSourceInner: IInspectable;
    FBridge: IInterface;            // Microsoft.UI.Content.IDesktopSiteBridge
    FRoot: IFrameworkElement;
    FDesignClient: TSizeF;
    FDesignCaptured: Boolean;
    FLiveClient: TSizeF;
    FInLayout: Boolean;
    FLayoutPending: Boolean;
    FCreatingIsland: Boolean;
    FXamlContent: IUIElement;   // contenu XAML sous les contrôles (page, Frame…)
    FXamlPage: string;
    FAlive: IWUIAlive;   // témoin des gestionnaires WinUI de l'îlot
    function Alive: IWUIAlive;
    procedure SetTheme(const Value: TWUITheme);
    function EffectiveTheme: TWUITheme;
    procedure SetXamlContent(const Value: IUIElement);
    procedure SetXamlPage(const Value: string);
    procedure AttachXamlContent;
    procedure DetachXamlContent;
    procedure SetDensity(const Value: TWUIDensity);
    procedure SetWinUIStyleName(const Value: string);
    function WUIStyleName: string;
    procedure CreateIsland;
    procedure DestroyIsland;
    procedure ResizeIsland;
    procedure DoLayout;
    function BuildRootXaml: string;
    procedure CaptureDesignClient;
    procedure WMSize(var Message: TWMSize); message WM_SIZE;
    procedure WMSetFocus(var Message: TWMSetFocus); message WM_SETFOCUS;
    procedure WMEraseBkgnd(var Message: TWMEraseBkgnd); message WM_ERASEBKGND;
    procedure WMWUILayout(var Message: TMessage); message WM_WUI_LAYOUT;
  protected
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure Loaded; override;
    procedure Paint; override;
    procedure AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect); override;
    { IWUIHost }
    function WUIIsLive: Boolean;
    procedure WUIRequestLayout;
    function WUIChildHost(AContainer: TWinControl): IPanel;
    function WUIDesignOffset: TPointF;
    function WUIDensity: TWUIDensity;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Comme UIElement.UpdateLayout : applique tout de suite la mise en page en
    /// attente (contrôles créés, déplacés ou masqués par code)
    procedure UpdateLayout;
    /// Élément racine XAML (Grid) de la zone, nil tant qu'elle n'est pas affichée
    property RootElement: IFrameworkElement read FRoot;
    /// Contenu XAML qui remplit la zone, sous les contrôles WinUI for Delphi
    /// (élément créé par XamlReader, Frame d'une page…) ; affecté avant l'affichage,
    /// il est posé à la création de la zone
    property XamlContent: IUIElement read FXamlContent write SetXamlContent;
  published
    property Align;
    property AlignWithMargins;
    property Anchors;
    property Color default $F3F3F3;
    property Constraints;
    property Enabled;
    property Margins;
    property Padding;
    property ParentColor default False;
    property TabOrder;
    property TabStop default True;
    /// wdCompact : contrôles de saisie et listes en densité compacte (styles natifs)
    property Density: TWUIDensity read FDensity write SetDensity default wdDefault;
    /// Thème de la zone (wtDefault : celui de l'application, WUIAppTheme ; dans une DLL,
    /// celui que l'exe lui a passé ; à défaut celui de Windows)
    property Theme: TWUITheme read FTheme write SetTheme default wtDefault;
    /// Style de la zone (TWUIStyleManager.StyleNames) ; '' : celui de l'application.
    /// Les aperçus du designer le prennent
    property WinUIStyleName: string read FStyleName write SetWinUIStyleName;
    /// Page XAML affichée dans la zone (nom court d'une TXamlPage enregistrée par
    /// XamlRegisterPage, ex. 'CustomersPage') ; demande l'unité WinUI.Xaml.VclHost
    property XamlPage: string read FXamlPage write SetXamlPage;
    property Visible;
    property OnEnter;
    property OnExit;
    property OnResize;
  end;

  /// Contenu d'une page XAML nommée (TWUIHost.XamlPage) : fourni par WinUI.Xaml.VclHost
  TWUIHostPageLoader = function(AHost: TWUIHost; const APageName: string): IUIElement;

var
  WUIHostPageLoader: TWUIHostPageLoader;

implementation

uses
  System.Math,
  System.Win.ComObj,
  Vcl.Forms,
  Vcl.AppEvnts,
  System.Win.WinRT,
  Winapi.Foundation,
  Winapi.Microsoft.UI,
  WinUI.Interop,
  WinUI.Xaml.Lang;

const
  sHostHint: TXamlText = (
    EN: 'WinUI 3 area: drop controls from the WinUI 3 palette here';
    FR: 'Zone WinUI 3 : posez ici des contrôles de la palette WinUI 3';
    DE: 'WinUI 3-Bereich: Steuerelemente aus der Palette WinUI 3 hier ablegen';
    JA: 'WinUI 3 領域: WinUI 3 パレットのコントロールをここに配置します');
  sHostPage: TXamlText = (
    EN: 'XAML page %s (shown at run time)';
    FR: 'Page XAML %s (affichée à l''exécution)';
    DE: 'XAML-Seite %s (zur Laufzeit angezeigt)';
    JA: 'XAML ページ %s (実行時に表示)');
  sNoPageLoader: TXamlText = (
    EN: '%s: XamlPage = ''%s'' needs the unit WinUI.Xaml.VclHost in the project (uses clause)';
    FR: '%s : XamlPage = ''%s'' demande l''unité WinUI.Xaml.VclHost dans le projet (clause uses)';
    DE: '%s: XamlPage = ''%s'' benötigt die Unit WinUI.Xaml.VclHost im Projekt (uses-Klausel)';
    JA: '%s: XamlPage = ''%s'' にはプロジェクトにユニット WinUI.Xaml.VclHost が必要です (uses 節)');

type
  // Microsoft.UI.Content.IDesktopSiteBridge (absente des en-têtes Delphi ;
  // IID et ordre des méthodes relevés dans Microsoft.UI.winmd 1.8, inchangés en 2.7)
  IWUIDesktopSiteBridge = interface(IInspectable)
  ['{F0AE8750-905C-50A2-8A12-4545C6245BB4}']
    function get_IsEnabled: Boolean; safecall;
    function get_IsVisible: Boolean; safecall;
    function get_WindowId: UInt64; safecall;
    procedure Connect(content: IInspectable); safecall;
    procedure Disable; safecall;
    procedure Enable; safecall;
    procedure Hide; safecall;
    procedure MoveAndResize(rect: Winapi.CommonTypes.RectInt32); safecall;
    procedure MoveInZOrderAtBottom; safecall;
    procedure MoveInZOrderAtTop; safecall;
    procedure MoveInZOrderBelow(windowId: UInt64); safecall;
    procedure Show; safecall;
  end;

  TContentPreTranslateMessage = function(const msg: TMsg): BOOL; stdcall;

  TTakeFocusHandler = class(TInterfacedObject,
    TypedEventHandler_2__Hosting_IDesktopWindowXamlSource__Hosting_IDesktopWindowXamlSourceTakeFocusRequestedEventArgs)
  private
    FHost: TWUIHost;
    FAlive: IWUIAlive;
  public
    constructor Create(AHost: TWUIHost);
    procedure Invoke(sender: Hosting_IDesktopWindowXamlSource;
      args: Hosting_IDesktopWindowXamlSourceTakeFocusRequestedEventArgs); safecall;
  end;

  // Prétraitement clavier des îlots dans la boucle de messages VCL
  TWUIMessageHook = class
    procedure AppMessage(var Msg: TMsg; var Handled: Boolean);
  end;

  TWinControlAccess = class(TWinControl);

var
  GPreTranslate: TContentPreTranslateMessage;
  GHook: TWUIMessageHook;
  GAppEvents: TApplicationEvents;
  GLiveHosts: TList;   // TWUIHost dont l'îlot est ouvert
  GContentHosts: TList;   // TWUIHost qui gardent un contenu XAML (XamlContent)

function WindowIdOf(H: HWND): Winapi.CommonTypes.WindowId;
begin
  Result.Value := WUIWindowIdOf(H);
end;

procedure InstallMessageHook;
var
  Lib: HMODULE;
begin
  if GHook <> nil then
    Exit;
  // export de Microsoft.UI.Windowing.Core.dll (Microsoft.UI.Dispatching.lib)
  for var Dll in ['Microsoft.UI.Windowing.Core.dll', 'CoreMessagingXP.dll'] do
  begin
    Lib := GetModuleHandle(PChar(Dll));
    if Lib = 0 then
      Lib := LoadLibrary(PChar(Dll));
    if Lib <> 0 then
      @GPreTranslate := GetProcAddress(Lib, 'ContentPreTranslateMessage');
    if Assigned(GPreTranslate) then
      Break;
  end;
  GHook := TWUIMessageHook.Create;
  GAppEvents := TApplicationEvents.Create(nil);
  GAppEvents.OnMessage := GHook.AppMessage;
end;

procedure TWUIMessageHook.AppMessage(var Msg: TMsg; var Handled: Boolean);
begin
  // Raccourcis, Tab et touches système destinés à un îlot WinUI
  if Assigned(GPreTranslate) and GPreTranslate(Msg) then
    Handled := True;
end;

constructor TTakeFocusHandler.Create(AHost: TWUIHost);
begin
  inherited Create;
  FHost := AHost;
  FAlive := AHost.Alive;
end;

// Tab au-delà du dernier (ou avant le premier) contrôle WinUI : le focus
// passe au contrôle VCL suivant (ou précédent)
procedure TTakeFocusHandler.Invoke(sender: Hosting_IDesktopWindowXamlSource;
  args: Hosting_IDesktopWindowXamlSourceTakeFocusRequestedEventArgs);
var
  F: TCustomForm;
  Next: TWinControl;
begin
  if not FAlive.IsAlive then
    Exit;   // zone détruite entre-temps
  try
    F := GetParentForm(FHost);
    if F = nil then
      Exit;
    Next := TWinControlAccess(F).FindNextControl(FHost,
      args.Request.Reason <> Hosting_XamlSourceFocusNavigationReason.Last, True, False);
    if (Next <> nil) and (Next <> FHost) then
    begin
      F.ActiveControl := Next;
      // la VCL ne déplace le focus Windows que si la fiche est active
      Winapi.Windows.SetFocus(Next.Handle);
    end;
  except
    on E: Exception do
      Application.HandleException(E);
  end;
end;

{ TWUIHost }

constructor TWUIHost.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csAcceptsControls, csOpaque];
  Color := $F3F3F3;
  ParentColor := False;
  TabStop := True;
  DoubleBuffered := True;
  SetBounds(0, 0, 320, 240);
end;

destructor TWUIHost.Destroy;
begin
  DestroyIsland;
  // les gestionnaires livrés ensuite par WinUI ne touchent plus la zone
  if FAlive <> nil then
    FAlive.Kill;
  if GContentHosts <> nil then
    GContentHosts.Remove(Self);
  if not WUIIslandsReady then
    Pointer(FXamlContent) := nil;   // moteur XAML arrêté ou abandonné : référence perdue
  inherited;
end;

function TWUIHost.Alive: IWUIAlive;
begin
  if FAlive = nil then
    FAlive := WUINewAlive;
  Result := FAlive;
end;

procedure TWUIHost.Loaded;
begin
  inherited;
  CaptureDesignClient;
end;

// Taille de conception (DIP) : référence des ancres des contrôles WinUI
procedure TWUIHost.CaptureDesignClient;
var
  PPI, W, H: Integer;
begin
  PPI := CurrentPPI;
  if PPI <= 0 then
    PPI := 96;
  // ClientWidth passe par Handle (TWinControl.GetClientRect) : appelé depuis
  // Loaded, il créait la fenêtre, donc l'îlot et le moteur XAML, dès le
  // chargement du DFM, avant tout affichage. Sans handle, la zone cliente est
  // la taille du contrôle (pas de bordure non cliente).
  if HandleAllocated then
  begin
    W := ClientWidth;
    H := ClientHeight;
  end
  else
  begin
    W := Width - 2 * BorderWidth;
    H := Height - 2 * BorderWidth;
  end;
  FDesignClient := TSizeF.Create(W * 96 / PPI, H * 96 / PPI);
  FDesignCaptured := True;
end;

// À l'exécution, la VCL ne déplace pas les contrôles WinUI : WinUI for Delphi les
// place dans l'îlot (mêmes règles Align / Anchors, sans retard au redimensionnement)
procedure TWUIHost.AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect);
begin
  if csDesigning in ComponentState then
    inherited;
end;

procedure TWUIHost.CreateWnd;
begin
  inherited;
  if not (csDesigning in ComponentState) then
    CreateIsland;
end;

procedure TWUIHost.DestroyWnd;
begin
  DestroyIsland;
  inherited;
end;

function TWUIHost.BuildRootXaml: string;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    SB.Append('<Grid ').Append(WUI_XMLNS)
      .Append(' x:Name="wui__root"')
      .Append(' Background="{ThemeResource ApplicationPageBackgroundThemeBrush}"')
      .Append(' RequestedTheme="').Append(WUIThemeNames[EffectiveTheme]).Append('">');
    for var I := 0 to ControlCount - 1 do
      if Controls[I] is TWUIControl then
        TWUIControl(Controls[I]).BuildXaml(SB);
    SB.Append('</Grid>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

procedure TWUIHost.CreateIsland;
var
  Xaml: string;
begin
  if (FSource <> nil) or FCreatingIsland then
    Exit;
  FCreatingIsland := True;
  try
    WUIInitializeIslands;
    InstallMessageHook;

    if not FDesignCaptured then
      CaptureDesignClient;
    FLiveClient := FDesignClient;
    WUICaptureChildren(Self);

    FSource := THosting_DesktopWindowXamlSource.CreateInstance(nil, FSourceInner);
    // échec (XAML invalide…) : l'îlot est défait, une nouvelle création reste possible
    // (sinon FSource <> nil laisserait la zone vide pour toujours)
    try
      FSource.Initialize(WindowIdOf(Handle));

      Xaml := BuildRootXaml;
      try
        FRoot := WUILoadXaml(Xaml) as IFrameworkElement;
        WUITrackContentTheme(FRoot, Alive);   // couleur d'accent du thème affiché
        if FDensity = wdCompact then
        begin
          WUISetCompactResources(FRoot, True);
          WUISetHostCompactFlyouts(FCompactFlyouts, True);
        end;
        if FStyleName <> '' then
          WUIApplyScopeStyle(FRoot, FStyleName);
      except
        on E: Exception do
          raise WUIXamlLoadError(Name, E);
      end;
      FSource.Content := FRoot as IUIElement;

      WUIAttachChildren(Self, FRoot);

      // contenu XAML (sous les contrôles) : affecté par code, sinon la page XamlPage
      if (FXamlContent = nil) and (FXamlPage <> '') then
      begin
        if not Assigned(WUIHostPageLoader) then
          raise Exception.CreateFmt(XT(sNoPageLoader), [Name, FXamlPage]);
        XamlContent := WUIHostPageLoader(Self, FXamlPage);
      end
      else
        AttachXamlContent;

      FRoot.add_SizeChanged(TWUISizeChangedHandler.Create(
        procedure(W, H: Double)
        begin
          FLiveClient := TSizeF.Create(W, H);
          DoLayout;
        end, Alive));
      FSource.add_TakeFocusRequested(TTakeFocusHandler.Create(Self));

      FBridge := FSource.SiteBridge as IWUIDesktopSiteBridge;
      ResizeIsland;
      (FBridge as IWUIDesktopSiteBridge).Show;
      GLiveHosts.Add(Self);
      DoLayout;
    except
      DestroyIsland;
      raise;
    end;
  finally
    FCreatingIsland := False;
  end;
end;

procedure TWUIHost.DestroyIsland;
var
  C: IClosable;
begin
  if FSource = nil then
    Exit;
  if GLiveHosts <> nil then   // nil : liste libérée par la finalisation (DLL)
    GLiveHosts.Remove(Self);
  if FCompactFlyouts then
  begin
    FCompactFlyouts := False;
    if WUIIslandsReady then   // pas d'appel à WinUI dans DllMain (îlots abandonnés)
      WUICompactPickerFlyouts(False);
  end;
  if not WUIIslandsReady then
  begin
    // Îlots abandonnés (fin d'une DLL, voir WUIAbandonIslands) : la fiche est
    // détruite par la finalisation de Vcl.Forms, encore dans DllMain. Fermer
    // l'îlot ou relâcher ses objets y appellerait WinUI : références perdues.
    Pointer(FRoot) := nil;
    Pointer(FXamlContent) := nil;
    Pointer(FBridge) := nil;
    Pointer(FSource) := nil;
    Pointer(FSourceInner) := nil;
    Exit;
  end;
  WUIDetachChildren(Self);
  // le contenu XAML survit à la zone (fenêtre recréée : il est reposé)
  try
    DetachXamlContent;
  except
    // racine déjà détruite
  end;
  if Supports(FSource, IClosable, C) then
    try
      C.Close;
    except
      // îlot déjà détruit avec sa fenêtre parente
    end;
  FRoot := nil;
  FBridge := nil;
  FSource := nil;
  FSourceInner := nil;
end;

// L'îlot occupe toute la zone cliente du TWUIHost (pixels physiques)
procedure TWUIHost.ResizeIsland;
var
  R: Winapi.CommonTypes.RectInt32;
begin
  if FBridge = nil then
    Exit;
  R.X := 0;
  R.Y := 0;
  R.Width := ClientWidth;
  R.Height := ClientHeight;
  (FBridge as IWUIDesktopSiteBridge).MoveAndResize(R);
end;

procedure TWUIHost.WMSize(var Message: TWMSize);
begin
  inherited;
  ResizeIsland;
end;

// Le focus VCL entre dans la zone (Tab, clic sur le cadre, SetFocus) : il est
// transmis au premier (ou, avec Maj+Tab, au dernier) contrôle WinUI
procedure TWUIHost.WMSetFocus(var Message: TWMSetFocus);
var
  Reason: Hosting_XamlSourceFocusNavigationReason;
  Island: HWND;
begin
  inherited;
  if FSource = nil then
    Exit;
  // Le focus Windows doit être sur la fenêtre de l'îlot (pont
  // DesktopChildSiteBridge, enfant du TWUIHost) : resté sur le TWUIHost, il
  // empêchait toute saisie au clavier dans les contrôles WinUI, NavigateFocus
  // ne le déplaçant pas
  Island := GetWindow(Handle, GW_CHILD);
  if Island <> 0 then
    Winapi.Windows.SetFocus(Island);
  if GetKeyState(VK_SHIFT) < 0 then
    Reason := Hosting_XamlSourceFocusNavigationReason.Last
  else
    Reason := Hosting_XamlSourceFocusNavigationReason.First;
  try
    FSource.NavigateFocus(THosting_XamlSourceFocusNavigationRequest.CreateInstance(Reason));
  except
    // pas d'élément focalisable : le focus reste sur le TWUIHost
  end;
end;

procedure TWUIHost.WMEraseBkgnd(var Message: TWMEraseBkgnd);
begin
  // l'îlot recouvre toute la zone : pas d'effacement (évite un flash)
  if FSource <> nil then
    Message.Result := 1
  else
    inherited;
end;

procedure TWUIHost.Paint;
var
  R: TRect;
begin
  Canvas.Brush.Style := bsSolid;
  Canvas.Brush.Color := Color;
  if csDesigning in ComponentState then
  begin
    // fond par défaut aux couleurs du style de la zone
    WUISelectDesignStyle(FStyleName);
    if Color = TColor($F3F3F3) then
      Canvas.Brush.Color := clFluentBackground;
  end;
  Canvas.FillRect(ClientRect);
  if csDesigning in ComponentState then
  begin
    // cadre pointillé : limite de la zone WinUI
    R := ClientRect;
    Canvas.Brush.Style := bsClear;
    Canvas.Pen.Color := $C8C8C8;
    Canvas.Pen.Style := psDot;
    Canvas.Rectangle(R);
    Canvas.Pen.Style := psSolid;
    if (ControlCount = 0) or (FXamlPage <> '') then
    begin
      Canvas.Font.Name := 'Segoe UI';
      Canvas.Font.Color := clFluentTextHint;
      Canvas.Font.Height := -MulDiv(12, CurrentPPI, 96);
      var S: string;
      if FXamlPage <> '' then
        S := Format(XT(sHostPage), [FXamlPage])
      else
        S := XT(sHostHint);
      DrawText(Canvas.Handle, PChar(S), -1, R, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    end;
  end;
end;

procedure TWUIHost.SetTheme(const Value: TWUITheme);
begin
  FTheme := Value;
  if FRoot <> nil then
    FRoot.RequestedTheme := ElementTheme(Ord(EffectiveTheme));
end;

// Theme, sinon celui de l'application (WUIAppTheme ; dans une DLL, celui passé par l'exe)
function TWUIHost.EffectiveTheme: TWUITheme;
begin
  if FTheme <> wtDefault then
    Result := FTheme
  else
    Result := WUIAppTheme;
end;

procedure TWUIHost.SetXamlPage(const Value: string);
begin
  if FXamlPage = Value then
    Exit;
  FXamlPage := Value;
  if csDesigning in ComponentState then
    Invalidate;
end;

procedure TWUIHost.SetXamlContent(const Value: IUIElement);
begin
  if FXamlContent = Value then
    Exit;
  DetachXamlContent;
  FXamlContent := Value;
  if (Value <> nil) and (GContentHosts <> nil) and (GContentHosts.IndexOf(Self) < 0) then
    GContentHosts.Add(Self);
  AttachXamlContent;
end;

// Premier enfant de la racine : il remplit la zone, les contrôles WinUI for Delphi
// (enfants suivants) restent au-dessus
procedure TWUIHost.AttachXamlContent;
var
  Idx: Cardinal;
begin
  if (FRoot = nil) or (FXamlContent = nil) then
    Exit;
  var Children := (FRoot as IPanel).Children as IVector_1__IUIElement;
  if not Children.IndexOf(FXamlContent, Idx) then
    Children.InsertAt(0, FXamlContent);
end;

procedure TWUIHost.DetachXamlContent;
var
  Idx: Cardinal;
begin
  if (FRoot = nil) or (FXamlContent = nil) then
    Exit;
  var Children := (FRoot as IPanel).Children as IVector_1__IUIElement;
  if Children.IndexOf(FXamlContent, Idx) then
    Children.RemoveAt(Idx);
end;

procedure TWUIHost.DoLayout;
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

function TWUIHost.WUIDesignOffset: TPointF;
begin
  Result := PointF(0, 0);
end;

function TWUIHost.WUIDensity: TWUIDensity;
begin
  Result := FDensity;
end;

function TWUIHost.WUIStyleName: string;
begin
  Result := FStyleName;
end;

procedure TWUIHost.SetWinUIStyleName(const Value: string);
begin
  if FStyleName = Value then
    Exit;
  FStyleName := Value;
  if FRoot <> nil then
    WUIApplyScopeStyle(FRoot, Value)
  else if csDesigning in ComponentState then
    WUIRefreshDesignPreviews;
end;

// Zone affichée : densité native posée sur la racine, contrôles recréés ; au
// designer : hauteurs et aperçus
procedure TWUIHost.SetDensity(const Value: TWUIDensity);
begin
  if FDensity = Value then
    Exit;
  FDensity := Value;
  if FRoot <> nil then
  begin
    WUIDensityChanged(Self);   // hauteurs d'une ligne (32 ou 24), comme au designer
    WUISetCompactResources(FRoot, Value = wdCompact);
    WUISetHostCompactFlyouts(FCompactFlyouts, Value = wdCompact);
    for var I := 0 to ControlCount - 1 do
      if Controls[I] is TWUIControl then
        TWUIControl(Controls[I]).RecreatePeer;
    WUIRequestLayout;
  end
  else if (csDesigning in ComponentState) and not (csLoading in ComponentState) then
    WUIDensityChanged(Self);
end;

function TWUIHost.WUIIsLive: Boolean;
begin
  Result := FRoot <> nil;
end;

// Une seule mise en page pour une série de changements faits par code
procedure TWUIHost.WUIRequestLayout;
begin
  if (FRoot = nil) or FLayoutPending then
    Exit;
  FLayoutPending := True;
  if not PostMessage(Handle, WM_WUI_LAYOUT, 0, 0) then
    DoLayout;
end;

procedure TWUIHost.WMWUILayout(var Message: TMessage);
begin
  if FLayoutPending then
    DoLayout;
end;

procedure TWUIHost.UpdateLayout;
begin
  if FLayoutPending then
    DoLayout;
  if FRoot <> nil then
    (FRoot as Winapi.Microsoft.CommonTypes.IUIElement).UpdateLayout;
end;

function TWUIHost.WUIChildHost(AContainer: TWinControl): IPanel;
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

{ Fin d'une DLL }

var
  GPrevDllProc: TDLLProcEx;
  GProcessExiting: Boolean;   // DLL déchargée par la fin du processus (et non FreeLibrary)

// DllMain (DLL_PROCESS_DETACH) avant la finalisation des unités : Reserved <> nil
// quand le déchargement vient de la fin du processus
procedure HostDllProc(Reason: Integer; Reserved: Pointer);
begin
  if (Reason = DLL_PROCESS_DETACH) and (Reserved <> nil) then
    GProcessExiting := True;
  if Assigned(GPrevDllProc) then
    GPrevDllProc(Reason, Reserved);
end;

// Fenêtres oubliées sans être détruites (Windows les supprime avec le processus)
procedure ForgetWindowHandles(AControl: TWinControl);
begin
  for var I := 0 to AControl.ControlCount - 1 do
    if AControl.Controls[I] is TWinControl then
      ForgetWindowHandles(TWinControl(AControl.Controls[I]));
  TWinControlAccess(AControl).WindowHandle := 0;
end;

// Fin du processus dans une DLL : Windows a déjà finalisé les DLL WinUI, chargées
// après celle-ci. WinUI a sous-classé les fenêtres des fiches qui portent un îlot :
// le moindre message (destruction de la fiche par Vcl.Forms, encore dans DllMain)
// passe par sa procédure et provoque une violation d'accès, puis l'arrêt brutal du
// processus (0xC0000409). Ces fiches perdent donc leurs fenêtres sans les détruire.
procedure ForgetIslandWindows;
begin
  for var I := 0 to GLiveHosts.Count - 1 do
  begin
    var Host := TWUIHost(GLiveHosts[I]);
    var Form := GetParentForm(Host, False);
    if Form <> nil then
      ForgetWindowHandles(Form)
    else
      ForgetWindowHandles(Host);
  end;
end;

initialization
  RegisterClass(TWUIHost);
  GLiveHosts := TList.Create;
  // thème de l'application changé : zones ouvertes en wtDefault
  WUIAppThemeChanged :=
    procedure
    begin
      if GLiveHosts <> nil then
        for var I := 0 to GLiveHosts.Count - 1 do
        begin
          var H := TWUIHost(GLiveHosts[I]);
          if H.FTheme = wtDefault then
            H.SetTheme(wtDefault);
        end;
    end;
  GContentHosts := TList.Create;
  if IsLibrary then
  begin
    GPrevDllProc := DllProcEx;
    DllProcEx := HostDllProc;
  end;

finalization
  WUIAppThemeChanged := nil;
  if IsLibrary then
    // DLL : finalisation dans DllMain, sous le verrou du chargeur. Fermer les
    // îlots ou arrêter le moteur XAML y bloque ou plante (voir
    // WUIAbandonIslands) : le moteur est abandonné avec le processus. Une DLL
    // qui doit être déchargée en cours de processus appelle d'abord elle-même
    // la fermeture de ses fiches et WUIShutdownIslands, hors de DllMain.
    // À la fin du processus, les fenêtres des fiches à îlot sont en plus oubliées
    // (voir ForgetIslandWindows).
  begin
    if GProcessExiting then
      ForgetIslandWindows;
    WUIAbandonIslands;
    // listes libérées seulement si plus aucune fiche n'a d'îlot ni de contenu XAML
    // (fiches déjà libérées par la DLL) ; sinon gardées pour leurs destructeurs
    if GLiveHosts.Count = 0 then
      FreeAndNil(GLiveHosts);
    if GContentHosts.Count = 0 then
      FreeAndNil(GContentHosts);
  end
  else
  begin
    // Fin de l'application VCL (les fiches existent encore) : îlots fermés, puis
    // arrêt du moteur XAML du thread avant le déchargement des DLL WinUI
    while GLiveHosts.Count > 0 do
      TWUIHost(GLiveHosts.Last).DestroyIsland;
    // contenus XAML (pages…) relâchés avant l'arrêt du moteur : les fiches, détruites
    // plus tard par Vcl.Forms, n'appellent plus WinUI
    for var I := 0 to GContentHosts.Count - 1 do
      TWUIHost(GContentHosts[I]).FXamlContent := nil;
    GContentHosts.Clear;
    WUIShutdownIslands;
    FreeAndNil(GLiveHosts);
    FreeAndNil(GContentHosts);
  end;
  FreeAndNil(GAppEvents);
  FreeAndNil(GHook);

end.
