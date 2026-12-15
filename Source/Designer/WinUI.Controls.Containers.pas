{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles du designer                               }
{                                                       }
{*******************************************************}

unit WinUI.Controls.Containers;

{ Conteneurs : TWUIPanel, TWUIInfoBar.
  Base commune : WinUI.Controls.Base ; WinUI.Controls réexporte tous les contrôles. }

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
  Vcl.StdCtrls,     // TCheckBoxState (TWUICheckBox.State), placée avant WinRT
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Menus,
  WinUI.MenuEntries,
  WinUI.Interop,
  WinUI.Motion,
  WinUI.DataTransfer,
  WinUI.Design,
  WinUI.Controls.Base;

type
  // ---------------------------------------------------------------- Conteneurs
  // Contrôle qui héberge des contrôles enfants dans une Grid XAML "<Nom>__host"
  TWUICustomContainer = class(TWUIControl)
  private
    FChildHost: IPanel;
  protected
    /// Nom XAML du panneau qui reçoit les enfants (le contrôle lui-même s'il est un Panel)
    function HostName: string; virtual;
    /// XAML des enfants directs TWUIControl (BuildXaml de chacun), dans l'ordre de
    /// Controls, visibles ou non (un enfant caché s'écrit Visibility="Collapsed")
    procedure WriteChildControlsXaml(SB: TStringBuilder);
    /// <Grid x:Name="HostName"> contenant les enfants (WriteChildControlsXaml)
    procedure WriteChildrenXaml(SB: TStringBuilder);
    /// Appelé quand le contrôle et tous ses enfants sont liés à WinUI
    procedure ChildrenAttached; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    procedure CaptureDesign; override;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); override;
    procedure DetachPeer; override;
    /// Décalage (DIP) de la zone de contenu par rapport au coin du contrôle
    function DesignContentOffset: TPointF; virtual;
    /// Taille (DIP) de la zone de contenu au design
    function DesignClientSize: TSizeF; virtual;
    /// Taille réelle de la zone de contenu, pour une taille extérieure donnée
    function LiveClientSize(const AOuter: TSizeF): TSizeF; virtual;
    /// Fond de la zone de contenu au design (clNone : selon le parent)
    function DesignChildBackColor: TColor; virtual;
    /// Mise en page propre au conteneur (pile, cellules de grille…) : True si
    /// les enfants sont placés ici, False pour la mise en page Align / Anchors
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; virtual;
    property ChildHost: IPanel read FChildHost;
  end;

  /// Fond système d'un panneau (SystemBackdropElement, Windows App SDK 2.0+) : Mica,
  /// Mica Alt ou Acrylic sous ses contrôles ; pbNone : fond du style (PanelStyle)
  TWUIPanelBackdrop = (pbNone, pbMica, pbMicaAlt, pbAcrylic);

  TWUIPanel = class(TWUICustomContainer, IWUIStyleScope)
  private
    FPanelStyle: TWUIPanelStyle;
    FSurface: TWUISurface;
    FBackdrop: TWUIPanelBackdrop;
    FDensity: TWUIDensity;
    FAutoScroll: Boolean;
    FStyleName: string;
    procedure SetWinUIStyleName(const Value: string);
    function WUIStyleName: string;
    procedure SetPanelStyle(const Value: TWUIPanelStyle);
    procedure SetBackground(const Value: TColor);
    function GetBackground: TColor;
    procedure SetDensity(const Value: TWUIDensity);
    procedure SetAutoScroll(const Value: Boolean);
    procedure SetBackdrop(const Value: TWUIPanelBackdrop);
    procedure SetSurface(const Value: TWUISurface);
    function ContentHeight: Single;
    function UsesBackdrop: Boolean;
    function DesignStyleXaml: string;
    function SurfaceRes(const APart: string): string;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    function IsXamlControl: Boolean; override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function DesignClientSize: TSizeF; override;
    function LiveClientSize(const AOuter: TSizeF): TSizeF; override;
  published
    /// True : barre de défilement verticale native (ScrollViewer) quand la fenêtre est
    /// moins haute que le contenu (la zone de conception, ou plus bas que les enfants
    /// qui la dépassent). Ex. une page de TWUINavigationView
    property AutoScroll: Boolean read FAutoScroll write SetAutoScroll default False;
    /// Fond système natif du panneau (Windows App SDK 2.0+, sans effet en 1.8) : Mica,
    /// Mica Alt ou Acrylic, aux coins de la carte ; il remplace le fond du style
    property Backdrop: TWUIPanelBackdrop read FBackdrop write SetBackdrop default pbNone;
    /// Couleur de fond ; clDefault : celle du style (suit le thème clair / sombre) ;
    /// clNone : transparent. Champ de TWUIControl, mais setter propre : le fond est
    /// changé sur le Border affiché (sans recréer le panneau et ses enfants)
    property Background: TColor read GetBackground write SetBackground default clDefault;
    /// wdCompact : contrôles du panneau en densité compacte (wdDefault : celle de la fiche)
    property Density: TWUIDensity read FDensity write SetDensity default wdDefault;
    property PanelStyle: TWUIPanelStyle read FPanelStyle write SetPanelStyle default psCard;
    /// Rôle de design du panneau (WinUI.Design) : Page, Section, Card, Inset, Hero, Tile,
    /// Badge. Fond, trait, arrondi, couleur du texte et ombre viennent du style de
    /// l'application, qui peut les redéfinir ; sfNone : PanelStyle s'applique
    property Surface: TWUISurface read FSurface write SetSurface default sfNone;
    property Padding;
    /// Style du panneau et de ses contrôles (TWUIStyleManager.StyleNames), autre que celui
    /// de la fiche ou de l'application ; '' : celui du conteneur. Les aperçus du designer
    /// le prennent
    property WinUIStyleName: string read FStyleName write SetWinUIStyleName;
  end;

  TWUIInfoBar = class(TWUIControl)
  private
    FTitle: string;
    FMessage: string;
    FSeverity: TWUIInfoSeverity;
    FClosable: Boolean;
    procedure SetTitle(const Value: string);
    procedure SetMessage(const Value: string);
    procedure SetSeverity(const Value: TWUIInfoSeverity);
    procedure SetClosable(const Value: Boolean);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    function UsesVisibility: Boolean; override;
    procedure VisibleChangedLive; override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Bouton de fermeture : l'InfoBar fermée par l'utilisateur passe à Visible = False
    /// (Visible := True la rouvre)
    property Closable: Boolean read FClosable write SetClosable default True;
    property Message: string read FMessage write SetMessage;
    property Severity: TWUIInfoSeverity read FSeverity write SetSeverity default isInformational;
    property Title: string read FTitle write SetTitle;
  end;

implementation

uses
  System.Math,
  System.DateUtils,
  System.StrUtils,
  System.Character,
  Vcl.Forms,
  System.Win.WinRT,
  Winapi.Foundation,
  Winapi.Globalization,
  Winapi.Microsoft.UI.Xaml.Media,
  WinUI.Xaml.Lang,
  WinUI.StyleManager,
  WinUI.Controls.Text, WinUI.Controls.Buttons, WinUI.Controls.Edits, WinUI.Controls.Lists, WinUI.Controls.Ranges;

constructor TWUICustomContainer.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csAcceptsControls];
end;

function TWUICustomContainer.HostName: string;
begin
  Result := XamlName() + '__host';
end;

procedure TWUICustomContainer.WriteChildControlsXaml(SB: TStringBuilder);
begin
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      TWUIControl(Controls[I]).BuildXaml(SB);
end;

procedure TWUICustomContainer.WriteChildrenXaml(SB: TStringBuilder);
begin
  SB.Append('<Grid');
  Attr(SB, 'x:Name', HostName);
  SB.Append('>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

procedure TWUICustomContainer.CaptureDesign;
begin
  inherited;
  WUICaptureChildren(Self);
end;

procedure TWUICustomContainer.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
begin
  inherited;
  if Peer = nil then
    Exit;
  var HostInsp := Scope.FindName(TWindowsString(HostName()));
  if HostInsp = nil then
    Exit;
  FChildHost := HostInsp as IPanel;
  (HostInsp as IFrameworkElement).add_SizeChanged(TWUISizeChangedHandler.Create(
    procedure(W, H: Double)
    begin
      RequestLayout;
    end, Alive));
  WUIAttachChildren(Self, Scope);
  ChildrenAttached;
end;

procedure TWUICustomContainer.ChildrenAttached;
begin
end;

procedure TWUICustomContainer.DetachPeer;
begin
  WUIDetachChildren(Self);
  FChildHost := nil;
  inherited;
end;

function TWUICustomContainer.DesignContentOffset: TPointF;
begin
  Result := PointF(0, 0);
end;

function TWUICustomContainer.DesignClientSize: TSizeF;
var
  O: TPointF;
begin
  O := DesignContentOffset;
  Result := TSizeF.Create(Max(0, DesignRect.Width - O.X), Max(0, DesignRect.Height - O.Y));
end;

function TWUICustomContainer.LiveClientSize(const AOuter: TSizeF): TSizeF;
begin
  Result := AOuter;
end;

function TWUICustomContainer.DesignChildBackColor: TColor;
begin
  Result := clNone;
end;

function TWUICustomContainer.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
begin
  Result := False;
end;

constructor TWUIPanel.Create(AOwner: TComponent);
begin
  inherited;   // Background : clDefault (TWUIControl)
  SetBounds(0, 0, 300, 200);
end;

function TWUIPanel.XamlTag: string;
begin
  Result := 'Border';
end;

function TWUIPanel.IsXamlControl: Boolean;
begin
  Result := False;
end;

// XAML du style qui donne l'élévation et le mouvement : celui du panneau, sinon celui
// de l'application
function TWUIPanel.DesignStyleXaml: string;
begin
  if FStyleName <> '' then
    Result := TWUIStyleManager.StyleXaml(FStyleName)
  else
    Result := TWUIStyleManager.StyleXaml(TWUIStyleManager.ActiveStyleName);
end;

// {ThemeResource WUISurface<Rôle><Partie>}
function TWUIPanel.SurfaceRes(const APart: string): string;
begin
  Result := '{ThemeResource ' + WUISurfaceKey(FSurface, APart) + '}';
end;

procedure TWUIPanel.WriteXamlAttributes(SB: TStringBuilder);
begin
  // Background choisi : remplace le fond du style (un attribut XAML ne peut figurer
  // qu'une fois). clNone : Transparent (WUIColorXaml) ; une autre couleur est
  // réécrite à l'identique par WriteCommonAttributes (couleurs de TWUIControl)
  if FBackground <> clDefault then
    Attr(SB, 'Background', WUIColorXaml(FBackground));
  // rôle de design : ressources du style (WinUI.Design), ombre ThemeShadow native
  if FSurface <> sfNone then
  begin
    if (FBackground = clDefault) and not UsesBackdrop then
      Attr(SB, 'Background', SurfaceRes('Background'));
    Attr(SB, 'CornerRadius', SurfaceRes('CornerRadius'));
    var Depth := WUISurfaceElevationOfXaml(DesignStyleXaml, FSurface);
    if Depth > 0 then
      Attr(SB, 'Translation', '0,0,' + FloatToStr(Depth, TFormatSettings.Invariant));
    Exit;
  end;
  case FPanelStyle of
    psCard:
      begin
        if (FBackground = clDefault) and not UsesBackdrop then
          Attr(SB, 'Background', '{ThemeResource CardBackgroundFillColorDefaultBrush}');
        Attr(SB, 'CornerRadius', '8');
      end;
    psLayer:
      begin
        if (FBackground = clDefault) and not UsesBackdrop then
          Attr(SB, 'Background', '{ThemeResource LayerFillColorDefaultBrush}');
        Attr(SB, 'CornerRadius', '8');
      end;
  end;
end;

procedure TWUIPanel.WriteXamlContent(SB: TStringBuilder);
const
  BackdropXaml: array[TWUIPanelBackdrop] of string = ('', '<MicaBackdrop/>',
    '<MicaBackdrop Kind="BaseAlt"/>', '<DesktopAcrylicBackdrop/>');
var
  Wrap, Card, Surf: Boolean;
begin
  Surf := FSurface <> sfNone;
  Card := not Surf and (FPanelStyle in [psCard, psLayer]);
  // ombre native d'une surface élevée (Translation Z posée par WriteXamlAttributes)
  if Surf and (WUISurfaceElevationOfXaml(DesignStyleXaml, FSurface) > 0) then
    SB.Append('<Border.Shadow><ThemeShadow/></Border.Shadow>');
  // Fond système (SystemBackdropElement) en premier enfant d'une Grid : sous le trait de
  // la carte et sous les contrôles ; il ne reçoit pas les clics
  Wrap := Card or Surf or UsesBackdrop;
  if Wrap then
    SB.Append('<Grid>');
  if UsesBackdrop then
  begin
    SB.Append('<SystemBackdropElement IsHitTestVisible="False"');
    if Surf then
      Attr(SB, 'CornerRadius', SurfaceRes('CornerRadius'))
    else if Card then
      Attr(SB, 'CornerRadius', '8');
    SB.Append('><SystemBackdropElement.SystemBackdrop>').Append(BackdropXaml[FBackdrop])
      .Append('</SystemBackdropElement.SystemBackdrop></SystemBackdropElement>');
  end;
  // Carte / calque : le trait (1 DIP) est une Border superposée, hors de la mise en
  // page : la zone des enfants est toute la zone client VCL. Un BorderThickness sur la
  // racine la réduirait d'un trait arrondi au pixel (1,333 DIP à 150 %), qu'aucune
  // marge fixe ne compense : un enfant alClient ou ancré en bas serait rogné
  if Surf then
  begin
    SB.Append('<Border IsHitTestVisible="False"');
    Attr(SB, 'BorderBrush', SurfaceRes('BorderBrush'));
    Attr(SB, 'BorderThickness', SurfaceRes('BorderThickness'));
    Attr(SB, 'CornerRadius', SurfaceRes('CornerRadius'));
    SB.Append('/>');
    // couleur du texte de la surface (héritée par les libellés) : un Border n'a pas de
    // Foreground, un ContentPresenter si
    SB.Append('<ContentPresenter HorizontalContentAlignment="Stretch" VerticalContentAlignment="Stretch"');
    Attr(SB, 'Foreground', SurfaceRes('Foreground'));
    SB.Append('>');
  end
  else if Card then
    SB.Append('<Border BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}"' +
      ' BorderThickness="1" CornerRadius="8" IsHitTestVisible="False"/>');
  // AutoScroll : défilement vertical natif ; la zone des enfants ne descend pas sous la
  // hauteur du contenu (LiveClientSize)
  if FAutoScroll then
    SB.Append('<ScrollViewer HorizontalScrollMode="Disabled" HorizontalScrollBarVisibility="Disabled"' +
      ' VerticalScrollMode="Enabled" VerticalScrollBarVisibility="Auto" ZoomMode="Disabled">');
  SB.Append('<Grid');
  Attr(SB, 'x:Name', HostName);
  if FAutoScroll then
    AttrFloat(SB, 'MinHeight', ContentHeight);
  SB.Append('>');
  // mouvement Lively : les contrôles d'une page ou d'une section entrent en cascade
  // (transition de thème native, coupée quand Windows désactive les animations)
  if (FSurface in [sfPage, sfSection]) and (WUIMotionOfXaml(DesignStyleXaml) = mpLively) then
    SB.Append('<Grid.ChildrenTransitions><TransitionCollection>' +
      '<EntranceThemeTransition IsStaggeringEnabled="True"/>' +
      '</TransitionCollection></Grid.ChildrenTransitions>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
  if FAutoScroll then
    SB.Append('</ScrollViewer>');
  if Surf then
    SB.Append('</ContentPresenter>');
  if Wrap then
    SB.Append('</Grid>');
end;

// Fond système demandé et disponible (SystemBackdropElement : Windows App SDK 2.0+)
function TWUIPanel.UsesBackdrop: Boolean;
begin
  {$IFDEF WUI_SDK18}
  Result := False;
  {$ELSE}
  Result := FBackdrop <> pbNone;
  {$ENDIF}
end;

procedure TWUIPanel.SetBackdrop(const Value: TWUIPanelBackdrop);
begin
  if FBackdrop = Value then
    Exit;
  FBackdrop := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

// Hauteur du contenu (DIP) : ce que les enfants occupent réellement, pas la hauteur de
// conception du panneau (une page dessinée haute défilerait sans rien à montrer)
function TWUIPanel.ContentHeight: Single;
var
  PPI: Integer;
  PanelH, Pad, Need: Single;
  R: TRectF;
  C: Vcl.Controls.TControl;
begin
  PPI := CurrentPPI;
  if PPI <= 0 then
    PPI := 96;
  // rectangles de conception (DesignRect) : à l'exécution, les bornes VCL suivent la
  // taille de la fenêtre
  PanelH := DesignRect.Height;
  Pad := Padding.Bottom * 96 / PPI;
  Result := 0;
  for var I := 0 to ControlCount - 1 do
  begin
    C := Controls[I];
    if not ((C is TWUIControl) and C.Visible) then
      Continue;
    R := TWUIControl(C).DesignRect;
    case C.Align of
      // étirés sur la hauteur : n'imposent que leur haut et la marge du bas
      alClient, alLeft, alRight:
        Need := R.Top + (PanelH - R.Bottom);
      // collés en bas : leur hauteur et la marge du bas
      alBottom:
        Need := R.Height + (PanelH - R.Bottom);
    else
      if akBottom in C.Anchors then
        if akTop in C.Anchors then
          Need := R.Top + (PanelH - R.Bottom)
        else
          Need := R.Height + (PanelH - R.Bottom)
      else
        Need := R.Bottom + Pad;
    end;
    Result := Max(Result, Need);
  end;
end;

function TWUIPanel.DesignClientSize: TSizeF;
begin
  Result := inherited DesignClientSize;
  if FAutoScroll then
    Result.Height := Max(Result.Height, ContentHeight);
end;

// Défilement : le contenu garde au moins sa hauteur de conception, la fenêtre peut
// être moins haute
function TWUIPanel.LiveClientSize(const AOuter: TSizeF): TSizeF;
begin
  Result := AOuter;
  if FAutoScroll then
    Result.Height := Max(AOuter.Height, ContentHeight);
end;

procedure TWUIPanel.SetAutoScroll(const Value: Boolean);
begin
  if FAutoScroll = Value then
    Exit;
  FAutoScroll := Value;
  if IsLive then
    RecreatePeer;
end;

procedure TWUIPanel.PeerCreated;
begin
  inherited;
  // avant l'application des gabarits des contrôles du panneau (première mise en page)
  if FDensity = wdCompact then
    WUISetCompactResources(Element, True);
  if FStyleName <> '' then
    WUIApplyScopeStyle(Element, FStyleName);
end;

function TWUIPanel.WUIStyleName: string;
begin
  Result := FStyleName;
end;

procedure TWUIPanel.SetWinUIStyleName(const Value: string);
begin
  if FStyleName = Value then
    Exit;
  FStyleName := Value;
  if IsLive then
    WUIApplyScopeStyle(Element, Value)
  else if csDesigning in ComponentState then
    WUIRefreshDesignPreviews;
end;

procedure TWUIPanel.SetDensity(const Value: TWUIDensity);
begin
  if FDensity = Value then
    Exit;
  FDensity := Value;
  if IsLive then
  begin
    WUIDensityChanged(Self);   // hauteurs d'une ligne (32 ou 24), comme au designer
    RecreatePeer;   // contrôles recréés avec le gabarit de la nouvelle densité
  end
  else if (csDesigning in ComponentState) and not (csLoading in ComponentState) then
    WUIDensityChanged(Self);
end;

procedure TWUIPanel.SetSurface(const Value: TWUISurface);
begin
  if FSurface = Value then
    Exit;
  FSurface := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIPanel.SetPanelStyle(const Value: TWUIPanelStyle);
begin
  if FPanelStyle = Value then
    Exit;
  FPanelStyle := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

// Fenêtre affichée : pinceau posé sur le Border (clNone : transparent), sans recréer
// le panneau ; clDefault : panneau recréé avec le fond de son style
function TWUIPanel.GetBackground: TColor;
begin
  Result := FBackground;   // champ de TWUIControl (même unité)
end;

procedure TWUIPanel.SetBackground(const Value: TColor);
begin
  FBackground := Value;
  if IsLive and (Value <> clDefault) then
    (Peer as IBorder).Background := WUISolidBrush(Value) as IBrush
  else if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIPanel.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
const
  // teintes approchées du fond système (thème clair), aperçu du designer seulement
  BackdropTint: array[TWUIPanelBackdrop] of TColor = (clNone, TColor($F2EEEB), TColor($EBE6E3),
    TColor($F7F4F2));
var
  Fill: TColor;
  Framed: Boolean;
begin
  case FPanelStyle of
    psCard:  Fill := clFluentCard;
    psLayer: Fill := clFluentFillAlt;
  else
    Fill := clNone;
  end;
  Framed := FPanelStyle <> psNone;
  // rôle de design : teintes de Fluent approchées (le style n'est pas lu au designer)
  case FSurface of
    sfPage:    begin Fill := clNone; Framed := False; end;
    sfSection: begin Fill := clFluentFillAlt; Framed := True; end;
    sfCard, sfTile: begin Fill := clFluentCard; Framed := True; end;
    sfInset:   begin Fill := clFluentFillAlt; Framed := False; end;
    sfHero, sfBadge: begin Fill := clFluentAccentDefault; Framed := False; end;
  end;
  if FBackdrop <> pbNone then
    Fill := BackdropTint[FBackdrop];
  if FBackground <> clDefault then
    Fill := FBackground;
  if Fill = clNone then
  begin
    if Framed then
    begin
      C.Brush.Style := bsClear;
      C.Pen.Color := clFluentStroke;
      C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, Sc(16), Sc(16));
    end;
  end
  else if not Framed then
    PaintBox(C, R, Fill, Fill, 0)
  else
    PaintBox(C, R, Fill, clFluentStroke, 8);
end;

constructor TWUIInfoBar.Create(AOwner: TComponent);
begin
  inherited;
  FClosable := True;
  SetBounds(0, 0, 400, 52);
end;

function TWUIInfoBar.XamlTag: string;
begin
  Result := 'InfoBar';
end;

function TWUIInfoBar.UsesVisibility: Boolean;
begin
  Result := False;
end;

procedure TWUIInfoBar.WriteXamlAttributes(SB: TStringBuilder);
const
  Sev: array[TWUIInfoSeverity] of string = ('Informational', 'Success', 'Warning', 'Error');
begin
  AttrBool(SB, 'IsOpen', Visible);
  Attr(SB, 'Title', FTitle);
  Attr(SB, 'Message', FMessage);
  Attr(SB, 'Severity', Sev[FSeverity]);
  AttrBool(SB, 'IsClosable', FClosable);
end;

procedure TWUIInfoBar.VisibleChangedLive;
begin
  (Peer as IInfoBar).IsOpen := Visible;
end;

procedure TWUIInfoBar.PeerCreated;
begin
  (Peer as IInfoBar).add_Closed(TWUIDelegate.New<TypedEventHandler_2__IInfoBar__IInfoBarClosedEventArgs>(
    procedure
    begin
      // fermée par l'utilisateur (ou IsOpen := False) : Visible suit
      if Visible and IsLive and not (Peer as IInfoBar).IsOpen then
        Visible := False;
    end, Alive));
end;

procedure TWUIInfoBar.SetClosable(const Value: Boolean);
begin
  FClosable := Value;
  if IsLive then
    (Peer as IInfoBar).IsClosable := Value;
end;

procedure TWUIInfoBar.SetMessage(const Value: string);
begin
  FMessage := Value;
  if IsLive then
    (Peer as IInfoBar).Message := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIInfoBar.SetSeverity(const Value: TWUIInfoSeverity);
begin
  FSeverity := Value;
  if IsLive then
    (Peer as IInfoBar).Severity := InfoBarSeverity(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIInfoBar.SetTitle(const Value: string);
begin
  FTitle := Value;
  if IsLive then
    (Peer as IInfoBar).Title := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIInfoBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
const
  Fills: array[TWUIInfoSeverity] of TColor = (TColor($F6F6F6), TColor($D2F2DF), TColor($CEF4FF), TColor($E9E7FD));
  // succès : #0F7C10, légèrement différent de clFluentSuccess (gardé tel quel)
  Icons: array[TWUIInfoSeverity] of TColor = (clFluentAccentDefault, TColor($107C0F), clFluentCaution, clFluentCritical);
  Glyphs: array[TWUIInfoSeverity] of string = ('i', #$2713, '!', #$2715);
var
  IR: TRect;
begin
  PaintBox(C, R, Fills[FSeverity], clFluentStroke);
  IR := Rect(R.Left + Sc(16), R.Top + (R.Height - Sc(16)) div 2, R.Left + Sc(32), R.Top + (R.Height + Sc(16)) div 2);
  C.Brush.Color := Icons[FSeverity];
  C.Pen.Color := Icons[FSeverity];
  C.Ellipse(IR);
  PaintText(C, IR, Glyphs[FSeverity], clWhite, 10, True, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  R.Left := IR.Right + Sc(12);
  PaintText(C, R, FTitle, clFluentText, 14, True);
  R.Left := R.Left + C.TextWidth(FTitle) + Sc(12);
  PaintText(C, R, FMessage, clFluentText);
end;


initialization
  RegisterClasses([TWUIPanel, TWUIInfoBar]);

end.
