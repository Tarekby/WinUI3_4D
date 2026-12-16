{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Conteneurs de mise en page                          }
{                                                       }
{*******************************************************}

unit WinUI.Layout;

// Conteneurs WinUI natifs, posés au designer comme des panneaux VCL :
//  TWUIScrollBox   ScrollViewer         (TScrollBox)
//  TWUIStackPanel  StackPanel           (TFlowPanel en une seule direction)
//  TWUIGrid   Grid lignes/colonnes (TGridPanel)
//  TWUISplitView   SplitView            (TSplitView) : volet + contenu
//  TWUIFlyout      Flyout               volet volant attaché à un bouton

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Math,
  System.StrUtils,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.Forms,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  WinUI.Controls,
  WinUI.Extras;

type
  // ---------------------------------------------------------------- ScrollBox
  TWUIScrollBarVisibility = (sbvAuto, sbvVisible, sbvHidden, sbvDisabled);

  /// Zone à défilement (ScrollViewer), comme un TScrollBox : le contenu garde au
  /// moins sa taille de conception et défile quand la zone est plus petite.
  /// Par défaut, défilement vertical seulement (comme WinUI).
  TWUIScrollBox = class(TWUICustomContainer)
  private
    FHorzVisibility: TWUIScrollBarVisibility;
    FVertVisibility: TWUIScrollBarVisibility;
    procedure SetHorzVisibility(const Value: TWUIScrollBarVisibility);
    procedure SetVertVisibility(const Value: TWUIScrollBarVisibility);
    function ContentExtent: TSizeF;
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function DesignClientSize: TSizeF; override;
    function LiveClientSize(const AOuter: TSizeF): TSizeF; override;
  published
    property HorizontalScrollBarVisibility: TWUIScrollBarVisibility read FHorzVisibility
      write SetHorzVisibility default sbvDisabled;
    property VerticalScrollBarVisibility: TWUIScrollBarVisibility read FVertVisibility
      write SetVertVisibility default sbvAuto;
    property Padding;
  end;

  // ---------------------------------------------------------------- StackPanel
  TWUIOrientation = (orVertical, orHorizontal);

  /// Pile (StackPanel) : les enfants se suivent dans l'ordre de leur position,
  /// séparés par Spacing. En vertical, un enfant aligné (alTop, alClient) ou ancré
  /// à gauche et à droite prend toute la largeur ; sinon il garde sa largeur.
  TWUIStackPanel = class(TWUICustomContainer)
  private
    FOrientation: TWUIOrientation;
    FSpacing: Integer;
    FArranging: Boolean;
    procedure SetOrientation(const Value: TWUIOrientation);
    procedure SetSpacing(const Value: Integer);
    function SortedChildren(AMoving: Vcl.Controls.TControl = nil): TArray<TWUIControl>;
    function Stretches(C: TWUIControl): Boolean;
    procedure SyncChildOrder(const ASorted: TArray<TWUIControl>);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    function HostName: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; override;
  published
    property Orientation: TWUIOrientation read FOrientation write SetOrientation default orVertical;
    property Padding;
    /// Espace entre deux enfants (pixels de conception)
    property Spacing: Integer read FSpacing write SetSpacing default 8;
  end;

  // ---------------------------------------------------------------- Grid
  TWUIGridSizeKind = (gsAuto, gsPixel, gsStar);

  /// Ligne ou colonne : Auto (taille du contenu), Pixel (fixe) ou Star (part de
  /// l'espace restant, comme 2* en XAML)
  TWUIGridLength = class(TCollectionItem)
  private
    FKind: TWUIGridSizeKind;
    FValue: Double;
    procedure SetKind(const Value: TWUIGridSizeKind);
    procedure SetValue(const Value: Double);
    function IsValueStored: Boolean;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    function XamlValue: string;
  published
    property Kind: TWUIGridSizeKind read FKind write SetKind default gsStar;
    /// Pixels (gsPixel), part (gsStar) ; pour gsAuto, taille estimée au designer
    property Value: Double read FValue write SetValue stored IsValueStored;
  end;

  TWUIGridLengths = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUIGridLength;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TWUIGridLength;
    property Items[Index: Integer]: TWUIGridLength read GetItem; default;
  end;

  /// Grille à lignes et colonnes (Grid), comme un TGridPanel : chaque enfant
  /// occupe la cellule où il est posé au designer, et s'étend sur les cellules
  /// qu'il recouvre. Dans sa cellule, Anchors règle l'alignement (gauche et
  /// droite : étiré) et Align = alClient l'étire dans les deux sens.
  TWUIGrid = class(TWUICustomContainer)
  private
    FColumns: TWUIGridLengths;
    FRows: TWUIGridLengths;
    FColumnSpacing: Integer;
    FRowSpacing: Integer;
    FCells: TObject;   // TWUIGridCells : cellule de chaque enfant à l'exécution
    procedure SetColumns(const Value: TWUIGridLengths);
    procedure RunCellOf(C: TWUIControl; out ACol, ARow, AColSpan, ARowSpan: Integer;
      out AOffsets: Winapi.Microsoft.CommonTypes.Thickness);
    function CellOffsets(C: TWUIControl; ACol, ARow, AColSpan, ARowSpan: Integer): Winapi.Microsoft.CommonTypes.Thickness;
    procedure ClearCells;
    procedure PaddingChanged(Sender: TObject);
    procedure CMControlListChange(var Message: TCMControlListChange); message CM_CONTROLLISTCHANGE;
    procedure SetRows(const Value: TWUIGridLengths);
    procedure SetColumnSpacing(const Value: Integer);
    procedure SetRowSpacing(const Value: Integer);
    procedure WriteDefinitions(SB: TStringBuilder);
    procedure ApplyDefinitions;
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    function HostName: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Limites (DIP) des colonnes ou des lignes pour une taille totale donnée
    function Bounds(ALengths: TWUIGridLengths; ATotal, ASpacing: Double): TArray<Double>;
    /// Cellule et étendue d'un enfant, d'après sa position de conception
    procedure CellOf(C: TWUIControl; out ACol, ARow, AColSpan, ARowSpan: Integer);
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; override;
  published
    property Columns: TWUIGridLengths read FColumns write SetColumns;
    property ColumnSpacing: Integer read FColumnSpacing write SetColumnSpacing default 0;
    property Padding;
    property Rows: TWUIGridLengths read FRows write SetRows;
    property RowSpacing: Integer read FRowSpacing write SetRowSpacing default 0;
  end;

  // ---------------------------------------------------------------- SplitView
  TWUISplitViewDisplayMode = (sdOverlay, sdInline, sdCompactOverlay, sdCompactInline);
  TWUISplitViewPlacement = (spLeft, spRight);
  TWUISplitViewPartKind = (spkPane, spkContent);

  TWUISplitView = class;

  /// Zone d'un conteneur à volets (SplitView, TwoPaneView) : une Grid qui reçoit
  /// les contrôles et remplit la zone native
  TWUIPartPanel = class(TWUICustomContainer)
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    function HostName: string; override;
    /// Genre de zone changé : le conteneur se réaligne
    procedure PartChanged;
  public
    procedure BuildXaml(SB: TStringBuilder; Standalone: Boolean = False); override;
  end;

  /// Zone d'un TWUISplitView : le volet (Pane) ou le contenu (Content)
  TWUISplitViewPart = class(TWUIPartPanel)
  private
    FPart: TWUISplitViewPartKind;
    procedure SetPart(const Value: TWUISplitViewPartKind);
  protected
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function SplitView: TWUISplitView;
  published
    property Part: TWUISplitViewPartKind read FPart write SetPart default spkContent;
    property Padding;
  end;

  // ---------------------------------------------------------------- TwoPaneView
  TWUITwoPaneViewPartKind = (tpkPane1, tpkPane2);
  /// Volet affiché seul quand la place manque (TwoPaneViewPriority)
  TWUITwoPaneViewPriority = (tppPane1, tppPane2);
  /// Disposition en cours (TwoPaneViewMode)
  TWUITwoPaneViewMode = (tpmSinglePane, tpmWide, tpmTall);
  /// Disposition côte à côte (TwoPaneViewWideModeConfiguration)
  TWUITwoPaneViewWideModeConfiguration = (wmcSinglePane, wmcLeftRight, wmcRightLeft);
  /// Disposition empilée (TwoPaneViewTallModeConfiguration)
  TWUITwoPaneViewTallModeConfiguration = (tmcSinglePane, tmcTopBottom, tmcBottomTop);

  TWUITwoPaneView = class;

  /// Longueur d'un volet (GridLength) : automatique, en pixels ou proportionnelle
  TWUIPaneLength = class(TPersistent)
  private
    FKind: TWUIGridSizeKind;
    FValue: Double;
    FDefaultKind: TWUIGridSizeKind;
    FOnChange: TNotifyEvent;
    procedure SetKind(const Value: TWUIGridSizeKind);
    procedure SetValue(const Value: Double);
    function IsKindStored: Boolean;
    function IsValueStored: Boolean;
    procedure Changed;
  public
    constructor Create(ADefaultKind: TWUIGridSizeKind);
    procedure Assign(Source: TPersistent); override;
    function XamlValue: string;
    function Native: GridLength;
  published
    property Kind: TWUIGridSizeKind read FKind write SetKind stored IsKindStored;
    /// Pixels (gsPixel), part (gsStar) ; pour gsAuto, taille estimée au designer
    /// (0 : étendue des contrôles du volet)
    property Value: Double read FValue write SetValue stored IsValueStored;
  end;

  /// Volet d'un TWUITwoPaneView (Pane1 ou Pane2)
  TWUITwoPaneViewPart = class(TWUIPartPanel)
  private
    FPart: TWUITwoPaneViewPartKind;
    procedure SetPart(const Value: TWUITwoPaneViewPartKind);
  protected
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function TwoPaneView: TWUITwoPaneView;
  published
    property Part: TWUITwoPaneViewPartKind read FPart write SetPart default tpkPane1;
    property Padding;
  end;

  /// Deux volets qui s'adaptent à la place disponible (TwoPaneView) : côte à
  /// côte si le composant est plus large que MinWideModeWidth, empilés s'il est
  /// plus haut que MinTallModeHeight, sinon le volet PanePriority seul. Les deux
  /// volets sont créés au dépôt sur la fiche.
  TWUITwoPaneView = class(TWUICustomContainer)
  private
    FPane1Length: TWUIPaneLength;
    FPane2Length: TWUIPaneLength;
    FPanePriority: TWUITwoPaneViewPriority;
    FWideModeConfiguration: TWUITwoPaneViewWideModeConfiguration;
    FTallModeConfiguration: TWUITwoPaneViewTallModeConfiguration;
    FMinWideModeWidth: Double;
    FMinTallModeHeight: Double;
    FDesignMode: TWUITwoPaneViewMode;
    FOnModeChanged: TNotifyEvent;
    FArranging: Boolean;
    procedure LengthChanged(Sender: TObject);
    procedure SetPane1Length(const Value: TWUIPaneLength);
    procedure SetPane2Length(const Value: TWUIPaneLength);
    procedure SetPanePriority(const Value: TWUITwoPaneViewPriority);
    procedure SetWideModeConfiguration(const Value: TWUITwoPaneViewWideModeConfiguration);
    procedure SetTallModeConfiguration(const Value: TWUITwoPaneViewTallModeConfiguration);
    procedure SetMinWideModeWidth(const Value: Double);
    procedure SetMinTallModeHeight(const Value: Double);
    function IsMinWideStored: Boolean;
    function IsMinTallStored: Boolean;
    function GetMode: TWUITwoPaneViewMode;
    function GetPane1: TWUITwoPaneViewPart;
    function GetPane2: TWUITwoPaneViewPart;
    procedure CreateParts;
    function AutoExtent(P: TWUITwoPaneViewPart; Horizontal: Boolean): Integer;
    procedure ResolveLengths(Total: Integer; Horizontal: Boolean; out L1, L2: Integer);
  protected
    function XamlTag: string; override;
    function HostName: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure CreateWnd; override;
    procedure AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); override;
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; override;
    function FindPart(AKind: TWUITwoPaneViewPartKind): TWUITwoPaneViewPart;
    /// Disposition en cours (au designer : celle que donnera la taille actuelle)
    property Mode: TWUITwoPaneViewMode read GetMode;
    property Pane1: TWUITwoPaneViewPart read GetPane1;
    property Pane2: TWUITwoPaneViewPart read GetPane2;
  published
    /// Largeur à partir de laquelle les volets sont côte à côte (DIP)
    property MinWideModeWidth: Double read FMinWideModeWidth write SetMinWideModeWidth stored IsMinWideStored;
    /// Hauteur à partir de laquelle les volets sont empilés (DIP)
    property MinTallModeHeight: Double read FMinTallModeHeight write SetMinTallModeHeight stored IsMinTallStored;
    /// Taille du volet 1 (natif : automatique)
    property Pane1Length: TWUIPaneLength read FPane1Length write SetPane1Length;
    /// Taille du volet 2 (natif : le reste, 1*)
    property Pane2Length: TWUIPaneLength read FPane2Length write SetPane2Length;
    property PanePriority: TWUITwoPaneViewPriority read FPanePriority write SetPanePriority default tppPane1;
    property TallModeConfiguration: TWUITwoPaneViewTallModeConfiguration read FTallModeConfiguration
      write SetTallModeConfiguration default tmcTopBottom;
    property WideModeConfiguration: TWUITwoPaneViewWideModeConfiguration read FWideModeConfiguration
      write SetWideModeConfiguration default wmcLeftRight;
    /// Disposition changée (Mode)
    property OnModeChanged: TNotifyEvent read FOnModeChanged write FOnModeChanged;
  end;

  /// Volet repliable (SplitView), comme un TSplitView : deux zones créées au
  /// dépôt sur la fiche, le volet (Pane) et le contenu (Content).
  TWUISplitView = class(TWUICustomContainer)
  private
    FIsPaneOpen: Boolean;
    FDisplayMode: TWUISplitViewDisplayMode;
    FOpenPaneLength: Integer;
    FCompactPaneLength: Integer;
    FPanePlacement: TWUISplitViewPlacement;
    FOnPaneOpened: TNotifyEvent;
    FOnPaneClosed: TNotifyEvent;
    FArranging: Boolean;
    FPaneAnnounced: Boolean;     // dernier état annoncé par OnPaneOpened / OnPaneClosed
    FPaneCheckDue: UInt64;       // vérification de l'annonce (GetTickCount64), 0 : aucune
    procedure PaneStateChanged;
    procedure AnnouncePane(AOpen: Boolean);
    procedure CheckPaneAnnounced;
    function GetIsPaneOpen: Boolean;
    procedure SetIsPaneOpen(const Value: Boolean);
    procedure SetDisplayMode(const Value: TWUISplitViewDisplayMode);
    procedure SetOpenPaneLength(const Value: Integer);
    procedure SetCompactPaneLength(const Value: Integer);
    procedure SetPanePlacement(const Value: TWUISplitViewPlacement);
    procedure CreateParts;
    function GetPane: TWUISplitViewPart;
    function GetContent: TWUISplitViewPart;
  protected
    function XamlTag: string; override;
    function HostName: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure CreateWnd; override;
    procedure AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); override;
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; override;
    function FindPart(AKind: TWUISplitViewPartKind): TWUISplitViewPart;
    property Pane: TWUISplitViewPart read GetPane;
    property Content: TWUISplitViewPart read GetContent;
  published
    property CompactPaneLength: Integer read FCompactPaneLength write SetCompactPaneLength default 48;
    property DisplayMode: TWUISplitViewDisplayMode read FDisplayMode write SetDisplayMode default sdInline;
    property IsPaneOpen: Boolean read GetIsPaneOpen write SetIsPaneOpen default True;
    property OpenPaneLength: Integer read FOpenPaneLength write SetOpenPaneLength default 260;
    property PanePlacement: TWUISplitViewPlacement read FPanePlacement write SetPanePlacement default spLeft;
    property OnPaneOpened: TNotifyEvent read FOnPaneOpened write FOnPaneOpened;
    property OnPaneClosed: TNotifyEvent read FOnPaneClosed write FOnPaneClosed;
  end;

  // ---------------------------------------------------------------- Flyout
  TWUIFlyoutPlacement = (fpAuto, fpTop, fpBottom, fpLeft, fpRight, fpBottomEdgeAlignedLeft,
    fpBottomEdgeAlignedRight);

  /// Volet volant (Flyout) : son contenu se dessine au designer comme un
  /// panneau, mais n'apparaît pas dans la fenêtre. Il s'ouvre au clic sur
  /// Target si c'est un bouton (Button.Flyout), ou par ShowAt.
  TWUIFlyout = class(TWUICustomContainer)
  private
    FTarget: TWUIControl;
    FPlacement: TWUIFlyoutPlacement;
    FOnOpened: TNotifyEvent;
    FOnClosed: TNotifyEvent;
    procedure SetTarget(const Value: TWUIControl);
    procedure LinkTarget;
    procedure AdoptXamlRoot(const AElement: IFrameworkElement);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure PeerCreated; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    /// Hors de l'arbre de la fenêtre : le XAML est construit par AttachPeer
    procedure BuildXaml(SB: TStringBuilder; Standalone: Boolean = False); override;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); override;
    function DesignClientSize: TSizeF; override;
    /// Ouvre le volet près de AControl (Target si nil)
    procedure ShowAt(AControl: TWUIControl = nil);
    procedure Hide;
    function IsOpen: Boolean;
  published
    property Padding;
    property Placement: TWUIFlyoutPlacement read FPlacement write FPlacement default fpAuto;
    /// Contrôle auquel le volet est attaché ; un bouton l'ouvre au clic
    property Target: TWUIControl read FTarget write SetTarget;
    property OnOpened: TNotifyEvent read FOnOpened write FOnOpened;
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
  end;

  // ---------------------------------------------------------------- Canvas
  /// Surface à positions absolues (Canvas) : les enfants gardent leur position et
  /// leur taille de conception (Align et Anchors ignorés), dans l'ordre Z de la
  /// fiche, et peuvent dépasser du cadre (pas de découpe, comme en natif)
  TWUICanvas = class(TWUICustomContainer)
  private
    FBackground: TColor;
    procedure SetBackground(const Value: TColor);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    function HostName: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; override;
  published
    /// Fond ; clNone : transparent (natif)
    property Background: TColor read FBackground write SetBackground default clNone;
  end;

  // ---------------------------------------------------------------- Viewbox
  TWUIStretchDirection = (stdUpOnly, stdDownOnly, stdBoth);

  /// Agrandit ou réduit son contenu (Viewbox) : les enfants sont mis en page à la
  /// taille de conception du Viewbox, puis l'ensemble est mis à l'échelle de sa
  /// taille réelle (Stretch, StretchDirection)
  TWUIViewbox = class(TWUICustomContainer)
  private
    FStretch: TWUIImageStretch;
    FStretchDirection: TWUIStretchDirection;
    procedure SetStretch(const Value: TWUIImageStretch);
    procedure SetStretchDirection(const Value: TWUIStretchDirection);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function LiveClientSize(const AOuter: TSizeF): TSizeF; override;
  published
    property Padding;
    property Stretch: TWUIImageStretch read FStretch write SetStretch default isUniform;
    property StretchDirection: TWUIStretchDirection read FStretchDirection
      write SetStretchDirection default stdBoth;
  end;

  // ---------------------------------------------------------------- ScrollView
  TWUIScrollingContentOrientation = (scoVertical, scoHorizontal, scoNone, scoBoth);
  TWUIScrollingScrollBarVisibility = (ssbAuto, ssbVisible, ssbHidden);
  TWUIScrollingZoomMode = (szmEnabled, szmDisabled);

  /// Zone à défilement moderne (ScrollView) : comme TWUIScrollBox, avec en plus
  /// le zoom (Ctrl + molette, pincement) et le défilement animé par code
  TWUIScrollView = class(TWUICustomContainer)
  private
    FContentOrientation: TWUIScrollingContentOrientation;
    FHorzVisibility: TWUIScrollingScrollBarVisibility;
    FVertVisibility: TWUIScrollingScrollBarVisibility;
    FZoomMode: TWUIScrollingZoomMode;
    FMinZoomFactor: Double;
    FMaxZoomFactor: Double;
    FOnViewChanged: TNotifyEvent;
    FOnExtentChanged: TNotifyEvent;
    FPeerAlive: IWUIAlive;   // témoin du contrôle natif courant (tué au détachement)
    FViewChangedToken: EventRegistrationToken;
    FExtentChangedToken: EventRegistrationToken;
    procedure SetContentOrientation(const Value: TWUIScrollingContentOrientation);
    procedure SetHorzVisibility(const Value: TWUIScrollingScrollBarVisibility);
    procedure SetVertVisibility(const Value: TWUIScrollingScrollBarVisibility);
    procedure SetZoomMode(const Value: TWUIScrollingZoomMode);
    procedure SetMinZoomFactor(const Value: Double);
    procedure SetMaxZoomFactor(const Value: Double);
    function IsMinZoomStored: Boolean;
    function IsMaxZoomStored: Boolean;
    function ContentExtent: TSizeF;
    function ScrollsHorizontally: Boolean;
    function ScrollsVertically: Boolean;
    function GetHorizontalOffset: Double;
    function GetVerticalOffset: Double;
    function GetZoomFactor: Double;
    function GetExtentWidth: Double;
    function GetExtentHeight: Double;
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure DetachPeer; override;
    function DesignClientSize: TSizeF; override;
    function LiveClientSize(const AOuter: TSizeF): TSizeF; override;
    /// Fait défiler jusqu'à la position (DIP) ; Animate : animation native
    procedure ScrollTo(AHorizontalOffset, AVerticalOffset: Double; Animate: Boolean = True);
    procedure ScrollBy(AHorizontalDelta, AVerticalDelta: Double; Animate: Boolean = True);
    /// Facteur de zoom (1 = 100 %) ; ZoomMode doit être szmEnabled
    procedure ZoomTo(AZoomFactor: Double; Animate: Boolean = True);
    property HorizontalOffset: Double read GetHorizontalOffset;
    property VerticalOffset: Double read GetVerticalOffset;
    property ZoomFactor: Double read GetZoomFactor;
    /// Taille du contenu à défiler (DIP), connue après la mise en page
    property ExtentWidth: Double read GetExtentWidth;
    property ExtentHeight: Double read GetExtentHeight;
  published
    /// Sens du défilement : vertical (natif), horizontal, les deux, aucun
    property ContentOrientation: TWUIScrollingContentOrientation read FContentOrientation
      write SetContentOrientation default scoVertical;
    property HorizontalScrollBarVisibility: TWUIScrollingScrollBarVisibility read FHorzVisibility
      write SetHorzVisibility default ssbAuto;
    property MaxZoomFactor: Double read FMaxZoomFactor write SetMaxZoomFactor stored IsMaxZoomStored;
    property MinZoomFactor: Double read FMinZoomFactor write SetMinZoomFactor stored IsMinZoomStored;
    property Padding;
    property VerticalScrollBarVisibility: TWUIScrollingScrollBarVisibility read FVertVisibility
      write SetVertVisibility default ssbAuto;
    /// Zoom par l'utilisateur (natif : désactivé)
    property ZoomMode: TWUIScrollingZoomMode read FZoomMode write SetZoomMode default szmDisabled;
    /// Position ou zoom changés (défilement, zoom, animation)
    property OnViewChanged: TNotifyEvent read FOnViewChanged write FOnViewChanged;
    /// Taille du contenu changée (ExtentWidth, ExtentHeight)
    property OnExtentChanged: TNotifyEvent read FOnExtentChanged write FOnExtentChanged;
  end;

  // ---------------------------------------------------------------- AnnotatedScrollBar
  /// Repère d'un TWUIAnnotatedScrollBar : texte affiché à une position de défilement
  TWUIScrollBarLabel = class(TCollectionItem)
  private
    FContent: string;
    FScrollOffset: Double;
    procedure SetContent(const Value: string);
    procedure SetScrollOffset(const Value: Double);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    property Content: string read FContent write SetContent;
    /// Position verticale du repère dans le contenu (DIP)
    property ScrollOffset: Double read FScrollOffset write SetScrollOffset;
  end;

  TWUIDetailLabelEvent = procedure(Sender: TObject; ScrollOffset: Double; var Text: string) of object;

  /// Barre de défilement à repères (AnnotatedScrollBar), comme la frise des dates
  /// de l'application Photos : elle pilote le défilement vertical d'un
  /// TWUIScrollView (propriété ScrollView), dont elle remplace la barre
  TWUIAnnotatedScrollBar = class(TWUIControl)
  private
    FLabels: TOwnedCollection;
    FScrollView: TWUIScrollView;
    FSmallChange: Double;
    FOnDetailLabelRequested: TWUIDetailLabelEvent;
    FLinkedPresenter: Pointer; // ScrollPresenter lié (refaire la liaison s'il change)
    FAppliedExtent: Double; // étendue du contenu pour laquelle les repères ont été posés
    procedure SetLabels(const Value: TOwnedCollection);
    procedure SetScrollView(const Value: TWUIScrollView);
    procedure SetSmallChange(const Value: Double);
    function IsSmallChangeStored: Boolean;
    procedure ApplyLabels;
    procedure LinkScrollView;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Repères modifiés par code alors que la fenêtre est affichée
    procedure LabelsChanged;
  published
    /// Repères (TWUIScrollBarLabel : Content, ScrollOffset)
    property Labels: TOwnedCollection read FLabels write SetLabels;
    /// Zone à défilement pilotée (sa barre verticale est masquée)
    property ScrollView: TWUIScrollView read FScrollView write SetScrollView;
    /// Pas des flèches de la barre (DIP)
    property SmallChange: Double read FSmallChange write SetSmallChange stored IsSmallChangeStored;
    /// Texte de la bulle affichée pendant le glissement, pour une position
    property OnDetailLabelRequested: TWUIDetailLabelEvent read FOnDetailLabelRequested
      write FOnDetailLabelRequested;
  end;

/// Garde en vie un contrôle natif détaché qui contient un ScrollView (ScrollView,
/// ItemsView…) le temps que sa minuterie de masquage des barres ne puisse plus se
/// déclencher (défaut de WinUI 1.8), puis le libère. Sans effet si APeer = nil.
procedure KeepScrollViewAlive(const APeer: IInspectable);

implementation

uses
  WinUI.Controls.Base,   // expansion inline de TWUIControl.IsLive (sinon H2443)
  System.Generics.Collections,
  System.Win.WinRT,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.Media,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.MenuEntries,
  WinUI.Interop;


// Pixels de conception -> DIP
function ToDip(V: Integer; APPI: Integer): Double;
begin
  if APPI <= 0 then
    APPI := 96;
  Result := V * 96 / APPI;
end;

function PaddingXaml(C: TWinControl; APPI: Integer): string;
begin
  Result := WUIFloatStr(ToDip(C.Padding.Left, APPI)) + ',' + WUIFloatStr(ToDip(C.Padding.Top, APPI)) + ',' +
    WUIFloatStr(ToDip(C.Padding.Right, APPI)) + ',' + WUIFloatStr(ToDip(C.Padding.Bottom, APPI));
end;

// Marges d'un enfant placé par son conteneur (AlignWithMargins : marges VCL)
function ChildMargin(C: TWUIControl; APPI: Integer): Thickness;
begin
  Result.Left := 0; Result.Top := 0; Result.Right := 0; Result.Bottom := 0;
  if C.AlignWithMargins then
  begin
    Result.Left := ToDip(C.Margins.Left, APPI);
    Result.Top := ToDip(C.Margins.Top, APPI);
    Result.Right := ToDip(C.Margins.Right, APPI);
    Result.Bottom := ToDip(C.Margins.Bottom, APPI);
  end;
end;

// Sous-conteneur d'un enfant : mise en page Align / Anchors (ou la sienne)
procedure LayoutNested(C: TWUIControl; const ASize: TSizeF; APPI: Integer);
begin
  if (C is TWUICustomContainer) and Assigned(WUILayoutChildrenProc) then
    WUILayoutChildrenProc(C, TWUICustomContainer(C).LiveClientSize(ASize),
      TWUICustomContainer(C).DesignClientSize, APPI);
end;

{ TWUIScrollBox }

constructor TWUIScrollBox.Create(AOwner: TComponent);
begin
  inherited;
  FHorzVisibility := sbvDisabled;
  FVertVisibility := sbvAuto;
  SetBounds(0, 0, 300, 200);
end;

function TWUIScrollBox.XamlTag: string;
begin
  Result := 'ScrollViewer';
end;

function TWUIScrollBox.IsXamlControl: Boolean;
begin
  Result := True;
end;

const
  ScrollVis: array[TWUIScrollBarVisibility] of string = ('Auto', 'Visible', 'Hidden', 'Disabled');

procedure TWUIScrollBox.WriteXamlAttributes(SB: TStringBuilder);
const
  Mode: array[Boolean] of string = ('Enabled', 'Disabled');
begin
  Attr(SB, 'HorizontalScrollBarVisibility', ScrollVis[FHorzVisibility]);
  Attr(SB, 'VerticalScrollBarVisibility', ScrollVis[FVertVisibility]);
  Attr(SB, 'HorizontalScrollMode', Mode[FHorzVisibility = sbvDisabled]);
  Attr(SB, 'VerticalScrollMode', Mode[FVertVisibility = sbvDisabled]);
  Attr(SB, 'ZoomMode', 'Disabled');
end;

// Étendue du contenu (DIP) : la zone de conception, agrandie jusqu'aux enfants
// qui la dépassent
function TWUIScrollBox.ContentExtent: TSizeF;
var
  PPI: Integer;
begin
  PPI := CurrentPPI;
  Result := TSizeF.Create(DesignRect.Width, DesignRect.Height);
  for var I := 0 to ControlCount - 1 do
    if (Controls[I] is TWUIControl) and Controls[I].Visible then
    begin
      Result.Width := Max(Result.Width, ToDip(Controls[I].Left + Controls[I].Width + Padding.Right, PPI));
      Result.Height := Max(Result.Height, ToDip(Controls[I].Top + Controls[I].Height + Padding.Bottom, PPI));
    end;
end;

function TWUIScrollBox.DesignClientSize: TSizeF;
begin
  Result := ContentExtent;
end;

// Dans le sens du défilement, le contenu ne descend pas sous sa taille de conception
function TWUIScrollBox.LiveClientSize(const AOuter: TSizeF): TSizeF;
var
  E: TSizeF;
begin
  E := ContentExtent;
  Result := AOuter;
  if FHorzVisibility <> sbvDisabled then
    Result.Width := Max(AOuter.Width, E.Width);
  if FVertVisibility <> sbvDisabled then
    Result.Height := Max(AOuter.Height, E.Height);
end;

procedure TWUIScrollBox.WriteXamlContent(SB: TStringBuilder);
var
  E: TSizeF;
begin
  E := ContentExtent;
  SB.Append('<Grid');
  Attr(SB, 'x:Name', HostName);
  if FHorzVisibility <> sbvDisabled then
    AttrFloat(SB, 'MinWidth', E.Width);
  if FVertVisibility <> sbvDisabled then
    AttrFloat(SB, 'MinHeight', E.Height);
  SB.Append('>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

procedure TWUIScrollBox.SetHorzVisibility(const Value: TWUIScrollBarVisibility);
begin
  FHorzVisibility := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIScrollBox.SetVertVisibility(const Value: TWUIScrollBarVisibility);
begin
  FVertVisibility := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIScrollBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  B: TRect;
begin
  C.Pen.Color := clFluentStroke;
  C.Pen.Style := psDash;
  C.Brush.Style := bsClear;
  C.Rectangle(R);
  C.Pen.Style := psSolid;
  // barre de défilement indicative
  if FVertVisibility <> sbvDisabled then
  begin
    B := Rect(R.Right - Sc(6), R.Top + Sc(4), R.Right - Sc(3), R.Top + Max(Sc(20), R.Height div 3));
    PaintBox(C, B, clFluentStrokeStr, clFluentStrokeStr, 2);
  end;
  if FHorzVisibility <> sbvDisabled then
  begin
    B := Rect(R.Left + Sc(4), R.Bottom - Sc(6), R.Left + Max(Sc(20), R.Width div 3), R.Bottom - Sc(3));
    PaintBox(C, B, clFluentStrokeStr, clFluentStrokeStr, 2);
  end;
end;

{ TWUIStackPanel }

constructor TWUIStackPanel.Create(AOwner: TComponent);
begin
  inherited;
  FSpacing := 8;
  SetBounds(0, 0, 240, 200);
end;

function TWUIStackPanel.XamlTag: string;
begin
  Result := 'StackPanel';
end;

function TWUIStackPanel.IsXamlControl: Boolean;
begin
  Result := False;
end;

// Le StackPanel reçoit lui-même les enfants
function TWUIStackPanel.HostName: string;
begin
  Result := XamlName;
end;

procedure TWUIStackPanel.WriteXamlAttributes(SB: TStringBuilder);
const
  Orient: array[TWUIOrientation] of string = ('Vertical', 'Horizontal');
begin
  Attr(SB, 'Orientation', Orient[FOrientation]);
  AttrFloat(SB, 'Spacing', ToDip(FSpacing, CurrentPPI));
  Attr(SB, 'Padding', PaddingXaml(Self, CurrentPPI));
end;

// Ordre de la pile : position de conception (haut, ou gauche en horizontal).
// AMoving (contrôle qu'on vient de déplacer au designer) se place avant le
// premier enfant dont il dépasse le milieu ; les autres gardent leur ordre.
function TWUIStackPanel.SortedChildren(AMoving: Vcl.Controls.TControl): TArray<TWUIControl>;
var
  L: TArray<TWUIControl>;
  Moving: TWUIControl;

  function Pos(C: Vcl.Controls.TControl): Integer;
  begin
    if FOrientation = orVertical then Result := C.Top else Result := C.Left;
  end;

  function Mid(C: Vcl.Controls.TControl): Integer;
  begin
    if FOrientation = orVertical then Result := C.Top + C.Height div 2 else Result := C.Left + C.Width div 2;
  end;

begin
  L := nil;
  Moving := nil;
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      if Controls[I] = AMoving then
        Moving := TWUIControl(Controls[I])
      else
        L := L + [TWUIControl(Controls[I])];
  // tri stable par position
  for var I := 1 to High(L) do
  begin
    var C := L[I];
    var J := I - 1;
    while (J >= 0) and (Pos(L[J]) > Pos(C)) do
    begin
      L[J + 1] := L[J];
      Dec(J);
    end;
    L[J + 1] := C;
  end;
  if Moving <> nil then
  begin
    var K := 0;
    while (K <= High(L)) and (Pos(Moving) >= Mid(L[K])) do
      Inc(K);
    Insert(Moving, L, K);
  end;
  Result := L;
end;

procedure TWUIStackPanel.WriteXamlContent(SB: TStringBuilder);
begin
  for var C in SortedChildren do
    C.BuildXaml(SB);
end;

// Prend toute la largeur (pile verticale) ou toute la hauteur (horizontale)
function TWUIStackPanel.Stretches(C: TWUIControl): Boolean;
begin
  if FOrientation = orVertical then
    Result := (C.Align in [alTop, alBottom, alClient]) or ((akLeft in C.Anchors) and (akRight in C.Anchors))
  else
    Result := (C.Align in [alLeft, alRight, alClient]) or ((akTop in C.Anchors) and (akBottom in C.Anchors));
end;

function TWUIStackPanel.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
var
  FE: IFrameworkElement;
  W, H, Inner: Double;
begin
  Result := True;
  if FOrientation = orVertical then
    Inner := AClient.Width - ToDip(Padding.Left + Padding.Right, APPI)
  else
    Inner := AClient.Height - ToDip(Padding.Top + Padding.Bottom, APPI);
  var Sorted := SortedChildren;
  SyncChildOrder(Sorted);
  for var C in Sorted do
  begin
    FE := C.Element;
    if FE = nil then
      Continue;
    FE.Margin := ChildMargin(C, APPI);
    W := C.DesignRect.Width;
    H := C.DesignRect.Height;
    if FOrientation = orVertical then
    begin
      if Stretches(C) then
      begin
        FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Stretch);
        FE.Width := NaN;
        W := Inner;
      end
      else
      begin
        FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Left);
        FE.Width := W;
      end;
      FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Top);
      C.ApplyLiveHeight(FE, H);
    end
    else
    begin
      if Stretches(C) then
      begin
        FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Stretch);
        FE.Height := NaN;
        H := Inner;
      end
      else
      begin
        FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Top);
        FE.Height := H;
      end;
      FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Left);
      FE.Width := W;
    end;
    LayoutNested(C, TSizeF.Create(W, H), APPI);
  end;
end;

// L'ordre de la pile WinUI est celui de ses enfants : enfant créé par code (ajouté
// à la fin), orientation changée… Seuls les éléments mal placés sont déplacés.
procedure TWUIStackPanel.SyncChildOrder(const ASorted: TArray<TWUIControl>);
var
  Kids: IVector_1__IUIElement;
  Want: TArray<IUIElement>;
  Idx: Cardinal;
begin
  if ChildHost = nil then
    Exit;
  Kids := ChildHost.Children as IVector_1__IUIElement;
  Want := nil;
  for var C in ASorted do
    if C.Peer <> nil then
      Want := Want + [C.Peer as IUIElement];
  if Kids.Size <> Cardinal(Length(Want)) then
    Exit;   // autres éléments dans la pile : ordre laissé tel quel
  for var I := 0 to High(Want) do
    if not WUISameObject(Kids.GetAt(I), Want[I]) and Kids.IndexOf(Want[I], Idx) and (Idx > Cardinal(I)) then
    begin
      Kids.RemoveAt(Idx);
      Kids.InsertAt(I, Want[I]);
    end;
end;

// Au designer, la pile se range comme à l'exécution (glisser un enfant au-dessus
// d'un autre change l'ordre)
procedure TWUIStackPanel.AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect);
var
  Pos, S: Integer;
begin
  if not (csDesigning in ComponentState) or FArranging then
  begin
    if not (csDesigning in ComponentState) then
      inherited;
    Exit;
  end;
  FArranging := True;
  try
    S := MulDiv(FSpacing, CurrentPPI, 96);
    if FOrientation = orVertical then
      Pos := Padding.Top
    else
      Pos := Padding.Left;
    for var C in SortedChildren(AControl) do
    begin
      if not C.Visible then
        Continue;
      if FOrientation = orVertical then
      begin
        if Stretches(C) then
          C.SetBounds(Padding.Left, Pos, ClientWidth - Padding.Left - Padding.Right, C.Height)
        else
          C.SetBounds(Padding.Left, Pos, C.Width, C.Height);
        Inc(Pos, C.Height + S);
      end
      else
      begin
        if Stretches(C) then
          C.SetBounds(Pos, Padding.Top, C.Width, ClientHeight - Padding.Top - Padding.Bottom)
        else
          C.SetBounds(Pos, Padding.Top, C.Width, C.Height);
        Inc(Pos, C.Width + S);
      end;
    end;
  finally
    FArranging := False;
  end;
end;

// Réglages natifs du StackPanel : les enfants ne sont pas recréés
procedure TWUIStackPanel.SetOrientation(const Value: TWUIOrientation);
begin
  FOrientation := Value;
  if IsLive then
  begin
    (Peer as IStackPanel).Orientation_ := Winapi.Microsoft.UI.Xaml.ControlsRT.Orientation(Ord(Value));
    RequestLayout;
  end
  else
  begin
    Realign;
    Invalidate;
  end;
end;

procedure TWUIStackPanel.SetSpacing(const Value: Integer);
begin
  FSpacing := Max(0, Value);
  if IsLive then
  begin
    (Peer as IStackPanel).Spacing := ToDip(FSpacing, CurrentPPI);
    RequestLayout;
  end
  else
  begin
    Realign;
    Invalidate;
  end;
end;

procedure TWUIStackPanel.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  C.Pen.Color := clFluentStroke;
  C.Pen.Style := psDash;
  C.Brush.Style := bsClear;
  C.Rectangle(R);
  C.Pen.Style := psSolid;
  if ControlCount = 0 then
    PaintPlaceholder(C, R, IfThen(FOrientation = orVertical, 'StackPanel ' + #$2195, 'StackPanel ' + #$2194));
end;

{ TWUIGridLength }

constructor TWUIGridLength.Create(Collection: TCollection);
begin
  inherited;
  FKind := gsStar;
  FValue := 1;
end;

procedure TWUIGridLength.Assign(Source: TPersistent);
begin
  if Source is TWUIGridLength then
  begin
    FKind := TWUIGridLength(Source).Kind;
    FValue := TWUIGridLength(Source).Value;
    Changed(False);
  end
  else
    inherited;
end;

function TWUIGridLength.IsValueStored: Boolean;
begin
  Result := FValue <> 1;
end;

function TWUIGridLength.GetDisplayName: string;
begin
  Result := XamlValue;
end;

// Valeur XAML d'une longueur de Grid (GridLength) : Auto, pixels, n*
function GridLengthXaml(AKind: TWUIGridSizeKind; AValue: Double): string;
begin
  case AKind of
    gsAuto: Result := 'Auto';
    gsPixel: Result := WUIFloatStr(AValue);
  else
    if AValue = 1 then
      Result := '*'
    else
      Result := WUIFloatStr(AValue) + '*';
  end;
end;

function TWUIGridLength.XamlValue: string;
begin
  Result := GridLengthXaml(FKind, FValue);
end;

procedure TWUIGridLength.SetKind(const Value: TWUIGridSizeKind);
begin
  FKind := Value;
  Changed(False);
end;

procedure TWUIGridLength.SetValue(const Value: Double);
begin
  FValue := Max(0, Value);
  Changed(False);
end;

{ TWUIGridLengths }

function TWUIGridLengths.Add: TWUIGridLength;
begin
  Result := TWUIGridLength(inherited Add);
end;

function TWUIGridLengths.GetItem(Index: Integer): TWUIGridLength;
begin
  Result := TWUIGridLength(inherited GetItem(Index));
end;

procedure TWUIGridLengths.Update(Item: TCollectionItem);
begin
  inherited;
  if GetOwner is TWUIGrid then
    with TWUIGrid(GetOwner) do
    begin
      ClearCells;
      if IsLive then
        ApplyDefinitions
      else
        Invalidate;
    end;
end;

{ TWUIGrid }

type
  TWUIGridCell = record
    Col, Row, ColSpan, RowSpan: Integer;
    Offsets: Winapi.Microsoft.CommonTypes.Thickness;   // décalages dans la cellule (CellOffsets)
    GridSize: TPoint;   // taille cliente de la grille au calcul
    Bounds: TRect;      // position de l'enfant au calcul
  end;
  TWUIGridCells = class(TDictionary<Vcl.Controls.TControl, TWUIGridCell>);

constructor TWUIGrid.Create(AOwner: TComponent);
begin
  inherited;
  FColumns := TWUIGridLengths.Create(Self, TWUIGridLength);
  FRows := TWUIGridLengths.Create(Self, TWUIGridLength);
  // comme un TGridPanel : 2 colonnes et 2 lignes égales
  FColumns.Add; FColumns.Add;
  FRows.Add; FRows.Add;
  // remplace TWinControl.DoPaddingChange (privée), qui ne fait que Realign
  Padding.OnChange := PaddingChanged;
  SetBounds(0, 0, 300, 200);
end;

destructor TWUIGrid.Destroy;
begin
  FColumns.Free;
  FRows.Free;
  // nil : la destruction des enfants (inherited) passe encore par CMControlListChange
  FreeAndNil(FCells);
  inherited;
end;

// Cellules mémorisées oubliées : définition de la grille changée (colonnes, lignes,
// espacements, Padding), elles sont recalculées à la prochaine mise en page
procedure TWUIGrid.ClearCells;
begin
  if FCells <> nil then
    TWUIGridCells(FCells).Clear;
end;

procedure TWUIGrid.PaddingChanged(Sender: TObject);
begin
  ClearCells;
  Realign;
end;

// Enfant retiré (libéré ou reparenté) : son entrée est oubliée, l'adresse pouvant
// être réutilisée par un autre contrôle
procedure TWUIGrid.CMControlListChange(var Message: TCMControlListChange);
begin
  if not Message.Inserting and (FCells <> nil) then
    TWUIGridCells(FCells).Remove(Message.Control);
  inherited;
end;

// Cellule d'un enfant à l'exécution. Quand la grille change de taille (alignement,
// fenêtre redimensionnée, voisin masqué), la VCL étire les enfants ancrés des deux
// côtés de tout l'écart, sans tenir compte des colonnes : leur position ne dit plus
// leur cellule. La cellule calculée (et les décalages dans la cellule, qui dépendent
// aussi de la position) est donc gardée tant que la grille seule a changé de taille ;
// elle est recalculée si l'enfant a été déplacé, grille de même taille.
procedure TWUIGrid.RunCellOf(C: TWUIControl; out ACol, ARow, AColSpan, ARowSpan: Integer;
  out AOffsets: Winapi.Microsoft.CommonTypes.Thickness);
var
  Cells: TWUIGridCells;
  E: TWUIGridCell;
begin
  if FCells = nil then
    FCells := TWUIGridCells.Create;
  Cells := TWUIGridCells(FCells);
  if Cells.TryGetValue(C, E) and ((E.GridSize <> Point(ClientWidth, ClientHeight)) or
    (E.Bounds = C.BoundsRect)) then
  begin
    ACol := E.Col; ARow := E.Row; AColSpan := E.ColSpan; ARowSpan := E.RowSpan;
    AOffsets := E.Offsets;
    // taille et position actuelles retenues : un déplacement par code de l'enfant,
    // grille de même taille, sera encore détecté
    E.GridSize := Point(ClientWidth, ClientHeight);
    E.Bounds := C.BoundsRect;
    Cells.AddOrSetValue(C, E);
    Exit;
  end;
  CellOf(C, ACol, ARow, AColSpan, ARowSpan);
  AOffsets := CellOffsets(C, ACol, ARow, AColSpan, ARowSpan);
  E.Col := ACol; E.Row := ARow; E.ColSpan := AColSpan; E.RowSpan := ARowSpan;
  E.Offsets := AOffsets;
  E.GridSize := Point(ClientWidth, ClientHeight);
  E.Bounds := C.BoundsRect;
  Cells.AddOrSetValue(C, E);
end;

// Position de conception dans la cellule (comme au designer) : décalage de chaque bord
// de l'enfant depuis le bord correspondant de sa plage de cellules (DIP, 0 au moins).
// ArrangeChildren ajoute à la marge celui du bord auquel l'enfant est accroché.
function TWUIGrid.CellOffsets(C: TWUIControl; ACol, ARow, AColSpan, ARowSpan: Integer): Winapi.Microsoft.CommonTypes.Thickness;
var
  PPI: Integer;
  DCB, DRB: TArray<Double>;   // colonnes et lignes à la taille de conception (CellOf)

  // Fin de la plage de cellules (sans l'espacement qui suit, sauf en dernière)
  function SpanEnd(const ABounds: TArray<Double>; AFirst, ASpan: Integer; ASpacing: Integer): Double;
  begin
    Result := ABounds[Min(AFirst + ASpan, High(ABounds))];
    if AFirst + ASpan < High(ABounds) then
      Result := Result - ToDip(ASpacing, PPI);
  end;

begin
  Result.Left := 0; Result.Top := 0; Result.Right := 0; Result.Bottom := 0;
  PPI := CurrentPPI;
  DCB := Bounds(FColumns, ToDip(ClientWidth - Padding.Left - Padding.Right, PPI), ToDip(FColumnSpacing, PPI));
  DRB := Bounds(FRows, ToDip(ClientHeight - Padding.Top - Padding.Bottom, PPI), ToDip(FRowSpacing, PPI));
  if Length(DCB) > 1 then
  begin
    Result.Left := Max(0, ToDip(C.Left - Padding.Left, PPI) - DCB[ACol]);
    Result.Right := Max(0, SpanEnd(DCB, ACol, AColSpan, FColumnSpacing) -
      ToDip(C.Left + C.Width - Padding.Left, PPI));
  end;
  if Length(DRB) > 1 then
  begin
    Result.Top := Max(0, ToDip(C.Top - Padding.Top, PPI) - DRB[ARow]);
    Result.Bottom := Max(0, SpanEnd(DRB, ARow, ARowSpan, FRowSpacing) -
      ToDip(C.Top + C.Height - Padding.Top, PPI));
  end;
end;

function TWUIGrid.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIGrid.IsXamlControl: Boolean;
begin
  Result := False;
end;

function TWUIGrid.HostName: string;
begin
  Result := XamlName;
end;

procedure TWUIGrid.WriteXamlAttributes(SB: TStringBuilder);
begin
  AttrFloat(SB, 'ColumnSpacing', ToDip(FColumnSpacing, CurrentPPI));
  AttrFloat(SB, 'RowSpacing', ToDip(FRowSpacing, CurrentPPI));
  Attr(SB, 'Padding', PaddingXaml(Self, CurrentPPI));
end;

procedure TWUIGrid.WriteDefinitions(SB: TStringBuilder);
begin
  SB.Append('<Grid.ColumnDefinitions>');
  for var I := 0 to FColumns.Count - 1 do
    SB.Append('<ColumnDefinition Width="').Append(FColumns[I].XamlValue).Append('"/>');
  SB.Append('</Grid.ColumnDefinitions><Grid.RowDefinitions>');
  for var I := 0 to FRows.Count - 1 do
    SB.Append('<RowDefinition Height="').Append(FRows[I].XamlValue).Append('"/>');
  SB.Append('</Grid.RowDefinitions>');
end;

// Colonnes et lignes changées à l'exécution : définitions natives remplacées, les
// enfants restent en place (ni recréés ni rechargés)
procedure TWUIGrid.ApplyDefinitions;
var
  G: IGrid;
begin
  G := Peer as IGrid;
  G.ColumnDefinitions.Clear;
  for var I := 0 to FColumns.Count - 1 do
    G.ColumnDefinitions.Append(WUILoadXaml('<ColumnDefinition ' + WUI_XMLNS +
      ' Width="' + FColumns[I].XamlValue + '"/>') as IColumnDefinition);
  G.RowDefinitions.Clear;
  for var I := 0 to FRows.Count - 1 do
    G.RowDefinitions.Append(WUILoadXaml('<RowDefinition ' + WUI_XMLNS +
      ' Height="' + FRows[I].XamlValue + '"/>') as IRowDefinition);
  RequestLayout;
end;

procedure TWUIGrid.WriteXamlContent(SB: TStringBuilder);
begin
  WriteDefinitions(SB);
  WriteChildControlsXaml(SB);
end;

// Limites cumulées : Bounds[i] = début de la colonne i, Bounds[Count] = fin.
// Auto compte pour sa valeur estimée, Star se partage le reste.
function TWUIGrid.Bounds(ALengths: TWUIGridLengths; ATotal, ASpacing: Double): TArray<Double>;
var
  Fixed, Stars, Remain, P: Double;
begin
  SetLength(Result, ALengths.Count + 1);
  Fixed := 0;
  Stars := 0;
  for var I := 0 to ALengths.Count - 1 do
    if ALengths[I].Kind = gsStar then
      Stars := Stars + ALengths[I].Value
    else
      Fixed := Fixed + ALengths[I].Value;
  Remain := Max(0, ATotal - Fixed - ASpacing * Max(0, ALengths.Count - 1));
  P := 0;
  for var I := 0 to ALengths.Count - 1 do
  begin
    Result[I] := P;
    if ALengths[I].Kind = gsStar then
    begin
      if Stars > 0 then
        P := P + Remain * ALengths[I].Value / Stars;
    end
    else
      P := P + ALengths[I].Value;
    P := P + ASpacing;
  end;
  Result[ALengths.Count] := P - ASpacing;
end;

procedure TWUIGrid.CellOf(C: TWUIControl; out ACol, ARow, AColSpan, ARowSpan: Integer);
var
  PPI: Integer;
  CB, RB: TArray<Double>;
  L, T, R, B: Double;

  function Index(const ABounds: TArray<Double>; V: Double): Integer;
  begin
    Result := 0;
    while (Result < High(ABounds) - 1) and (V >= ABounds[Result + 1]) do
      Inc(Result);
  end;

  // Retrait appliqué aux bords de l'enfant avant de chercher sa cellule. Le designer
  // de l'IDE étire les enfants ancrés quand la grille change de taille, sans les
  // déplacer, alors que les limites des colonnes en étoile se déplacent : un bord
  // peut déborder de quelques pixels sur la cellule voisine. On regarde donc un quart
  // de l'enfant à l'intérieur de ses bords, sans dépasser la moitié de la plus petite
  // cellule (2 DIP au moins).
  function Retrait(const ABounds: TArray<Double>; ASpacing, ASize: Double): Double;
  var
    Plus: Double;
  begin
    Plus := MaxDouble;
    for var I := 0 to High(ABounds) - 1 do
      Plus := Min(Plus, ABounds[I + 1] - ABounds[I] - IfThen(I < High(ABounds) - 1, ASpacing, 0));
    Result := Max(2, Min(ASize / 4, Plus / 2));
  end;

var
  DX, DY: Double;
begin
  PPI := CurrentPPI;
  CB := Bounds(FColumns, ToDip(ClientWidth - Padding.Left - Padding.Right, PPI), ToDip(FColumnSpacing, PPI));
  RB := Bounds(FRows, ToDip(ClientHeight - Padding.Top - Padding.Bottom, PPI), ToDip(FRowSpacing, PPI));
  DX := Retrait(CB, ToDip(FColumnSpacing, PPI), ToDip(C.Width, PPI));
  DY := Retrait(RB, ToDip(FRowSpacing, PPI), ToDip(C.Height, PPI));
  L := ToDip(C.Left - Padding.Left, PPI) + DX;
  T := ToDip(C.Top - Padding.Top, PPI) + DY;
  R := ToDip(C.Left + C.Width - Padding.Left, PPI) - DX;
  B := ToDip(C.Top + C.Height - Padding.Top, PPI) - DY;
  ACol := 0; ARow := 0; AColSpan := 1; ARowSpan := 1;
  if FColumns.Count > 0 then
  begin
    ACol := Index(CB, L);
    AColSpan := Max(1, Index(CB, R) - ACol + 1);
  end;
  if FRows.Count > 0 then
  begin
    ARow := Index(RB, T);
    ARowSpan := Max(1, Index(RB, B) - ARow + 1);
  end;
end;

function TWUIGrid.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
var
  FE: IFrameworkElement;
  Col, Row, ColSpan, RowSpan: Integer;
  StretchH, StretchV: Boolean;
  CB, RB: TArray<Double>;
  W, H: Double;
  M, Offsets: Thickness;
begin
  Result := True;
  CB := Bounds(FColumns, AClient.Width - ToDip(Padding.Left + Padding.Right, APPI), ToDip(FColumnSpacing, APPI));
  RB := Bounds(FRows, AClient.Height - ToDip(Padding.Top + Padding.Bottom, APPI), ToDip(FRowSpacing, APPI));
  for var I := 0 to ControlCount - 1 do
  begin
    if not (Controls[I] is TWUIControl) then
      Continue;
    var C := TWUIControl(Controls[I]);
    FE := C.Element;
    if FE = nil then
      Continue;
    if csDesigning in ComponentState then
    begin
      CellOf(C, Col, Row, ColSpan, RowSpan);
      Offsets := CellOffsets(C, Col, Row, ColSpan, RowSpan);
    end
    else
      RunCellOf(C, Col, Row, ColSpan, RowSpan, Offsets);
    TGrid.SetColumn(FE, Col);
    TGrid.SetRow(FE, Row);
    TGrid.SetColumnSpan(FE, ColSpan);
    TGrid.SetRowSpan(FE, RowSpan);
    StretchH := (C.Align = alClient) or ((akLeft in C.Anchors) and (akRight in C.Anchors));
    StretchV := (C.Align = alClient) or ((akTop in C.Anchors) and (akBottom in C.Anchors));
    // Position de conception dans la cellule (comme au designer) : décalage depuis le
    // bord auquel le contrôle est accroché (CellOffsets, mémorisé avec la cellule à
    // l'exécution), ajouté à la marge
    M := ChildMargin(C, APPI);
    if not StretchH then
      if akRight in C.Anchors then
        M.Right := M.Right + Offsets.Right
      else if akLeft in C.Anchors then
        M.Left := M.Left + Offsets.Left;
    if not StretchV then
      if akBottom in C.Anchors then
        M.Bottom := M.Bottom + Offsets.Bottom
      else if akTop in C.Anchors then
        M.Top := M.Top + Offsets.Top;
    FE.Margin := M;
    W := C.DesignRect.Width;
    H := C.DesignRect.Height;
    if StretchH then
    begin
      FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Stretch);
      FE.Width := NaN;
      // CB[i] : début de la colonne i (espacement compris), sauf la fin de la dernière
      if Length(CB) > 1 then
        W := CB[Min(Col + ColSpan, High(CB))] - CB[Col] -
          IfThen(Col + ColSpan < High(CB), ToDip(FColumnSpacing, APPI), 0);
    end
    else
    begin
      if akRight in C.Anchors then
        FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Right)
      else if not (akLeft in C.Anchors) then
        FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Center)
      else
        FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Left);
      FE.Width := W;
    end;
    if StretchV then
    begin
      FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Stretch);
      FE.Height := NaN;
      if Length(RB) > 1 then
        H := RB[Min(Row + RowSpan, High(RB))] - RB[Row] -
          IfThen(Row + RowSpan < High(RB), ToDip(FRowSpacing, APPI), 0);
    end
    else
    begin
      if akBottom in C.Anchors then
        FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Bottom)
      else if not (akTop in C.Anchors) then
        FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Center)
      else
        FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Top);
      C.ApplyLiveHeight(FE, H);
    end;
    LayoutNested(C, TSizeF.Create(W, H), APPI);
  end;
end;

procedure TWUIGrid.SetColumns(const Value: TWUIGridLengths);
begin
  FColumns.Assign(Value);
end;

procedure TWUIGrid.SetRows(const Value: TWUIGridLengths);
begin
  FRows.Assign(Value);
end;

procedure TWUIGrid.SetColumnSpacing(const Value: Integer);
begin
  FColumnSpacing := Max(0, Value);
  ClearCells;
  if IsLive then
  begin
    (Peer as IGrid).ColumnSpacing := ToDip(FColumnSpacing, CurrentPPI);
    RequestLayout;
  end
  else
    Invalidate;
end;

procedure TWUIGrid.SetRowSpacing(const Value: Integer);
begin
  FRowSpacing := Max(0, Value);
  ClearCells;
  if IsLive then
  begin
    (Peer as IGrid).RowSpacing := ToDip(FRowSpacing, CurrentPPI);
    RequestLayout;
  end
  else
    Invalidate;
end;

// Lignes de la grille en pointillés, comme un TGridPanel
procedure TWUIGrid.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  PPI: Integer;
  CB, RB: TArray<Double>;
  K: Double;
begin
  PPI := CurrentPPI;
  K := PPI / 96;
  C.Brush.Style := bsClear;
  C.Pen.Color := clFluentStroke;
  C.Pen.Style := psDash;
  C.Rectangle(R);
  CB := Bounds(FColumns, ToDip(ClientWidth - Padding.Left - Padding.Right, PPI), ToDip(FColumnSpacing, PPI));
  RB := Bounds(FRows, ToDip(ClientHeight - Padding.Top - Padding.Bottom, PPI), ToDip(FRowSpacing, PPI));
  C.Pen.Color := clFluentStrokeStr;
  C.Pen.Style := psDot;
  for var I := 1 to High(CB) - 1 do
  begin
    var X := R.Left + Padding.Left + Round(CB[I] * K);
    C.MoveTo(X, R.Top);
    C.LineTo(X, R.Bottom);
  end;
  for var I := 1 to High(RB) - 1 do
  begin
    var Y := R.Top + Padding.Top + Round(RB[I] * K);
    C.MoveTo(R.Left, Y);
    C.LineTo(R.Right, Y);
  end;
  C.Pen.Style := psSolid;
end;

{ TWUIPartPanel }

function TWUIPartPanel.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIPartPanel.IsXamlControl: Boolean;
begin
  Result := False;
end;

function TWUIPartPanel.HostName: string;
begin
  Result := XamlName;
end;

// Une Grid qui remplit la zone native et reçoit les contrôles
// (sans placement, mais avec les attributs et le contenu communs : ToolTip,
// Visible, StyleKey, couleurs, Motion, ContextFlyout du PopupMenu)
procedure TWUIPartPanel.BuildXaml(SB: TStringBuilder; Standalone: Boolean);
begin
  SB.Append('<Grid');
  var AttrStart := SB.Length;
  if Standalone then
    SB.Append(' ').Append(WUI_XMLNS);
  Attr(SB, 'x:Name', XamlName);
  WriteCommonAttributes(SB, AttrStart);
  SB.Append('>');
  WriteCommonContent(SB);
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

procedure TWUIPartPanel.PartChanged;
begin
  if Parent <> nil then
    Parent.Realign;
  Invalidate;
end;

{ TWUISplitViewPart }

constructor TWUISplitViewPart.Create(AOwner: TComponent);
begin
  inherited;
  FPart := spkContent;
end;

function TWUISplitViewPart.SplitView: TWUISplitView;
begin
  if Parent is TWUISplitView then
    Result := TWUISplitView(Parent)
  else
    Result := nil;
end;

procedure TWUISplitViewPart.SetPart(const Value: TWUISplitViewPartKind);
begin
  FPart := Value;
  PartChanged;
end;

procedure TWUISplitViewPart.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  if FPart = spkPane then
  begin
    C.Brush.Color := clFluentFillAlt;
    C.FillRect(R);
    C.Pen.Color := clFluentStroke;
    if (SplitView <> nil) and (SplitView.PanePlacement = spRight) then
    begin
      C.MoveTo(R.Left, R.Top);
      C.LineTo(R.Left, R.Bottom);
    end
    else
    begin
      C.MoveTo(R.Right - 1, R.Top);
      C.LineTo(R.Right - 1, R.Bottom);
    end;
  end;
  if ControlCount = 0 then
    PaintPlaceholder(C, R, IfThen(FPart = spkPane, 'Pane', 'Content'));
end;

{ TWUISplitView }

constructor TWUISplitView.Create(AOwner: TComponent);
begin
  inherited;
  FIsPaneOpen := True;
  FDisplayMode := sdInline;
  FOpenPaneLength := 260;
  FCompactPaneLength := 48;
  SetBounds(0, 0, 600, 360);
end;

function TWUISplitView.XamlTag: string;
begin
  Result := 'SplitView';
end;

// Pas de panneau hôte : les deux zones sont reliées par AttachPeer
function TWUISplitView.HostName: string;
begin
  Result := XamlName + '__parts';
end;

function TWUISplitView.FindPart(AKind: TWUISplitViewPartKind): TWUISplitViewPart;
begin
  for var I := 0 to ControlCount - 1 do
    if (Controls[I] is TWUISplitViewPart) and (TWUISplitViewPart(Controls[I]).Part = AKind) then
      Exit(TWUISplitViewPart(Controls[I]));
  Result := nil;
end;

const
  SplitModes: array[TWUISplitViewDisplayMode] of string = ('Overlay', 'Inline', 'CompactOverlay', 'CompactInline');
  SplitPlacements: array[TWUISplitViewPlacement] of string = ('Left', 'Right');

procedure TWUISplitView.WriteXamlAttributes(SB: TStringBuilder);
begin
  AttrBool(SB, 'IsPaneOpen', FIsPaneOpen);
  Attr(SB, 'DisplayMode', SplitModes[FDisplayMode]);
  AttrFloat(SB, 'OpenPaneLength', FOpenPaneLength);
  AttrFloat(SB, 'CompactPaneLength', FCompactPaneLength);
  Attr(SB, 'PanePlacement', SplitPlacements[FPanePlacement]);
  Attr(SB, 'PaneBackground', '{ThemeResource LayerFillColorDefaultBrush}');
end;

procedure TWUISplitView.WriteXamlContent(SB: TStringBuilder);
var
  P: TWUISplitViewPart;
begin
  P := FindPart(spkPane);
  if P <> nil then
  begin
    SB.Append('<SplitView.Pane>');
    P.BuildXaml(SB);
    SB.Append('</SplitView.Pane>');
  end;
  P := FindPart(spkContent);
  if P <> nil then
    P.BuildXaml(SB);
end;

procedure TWUISplitView.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
begin
  inherited;
  if Peer = nil then
    Exit;
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      TWUIControl(Controls[I]).AttachPeer(Scope);
end;

// Volets dont l'annonce (OnPaneOpened / OnPaneClosed) est à vérifier : WinUI lève
// PaneOpened avant la fin de la transition d'ouverture ; un volet refermé pendant
// celle-ci (double clic sur le bouton du volet, fermeture dans OnPaneOpened) ne lève
// jamais PaneClosed. Chaque changement d'état est donc vérifié peu après, et annoncé
// par le composant si WinUI ne l'a pas fait (une seule fois : FPaneAnnounced).
const
  PaneCheckMs = 800;

var
  GPaneChecks: TList<TWUISplitView>;
  GPaneTimer: UINT_PTR;

procedure PaneCheckTimerProc(Wnd: HWND; Msg: UINT; IdEvent: UINT_PTR; Time: DWORD); stdcall;
begin
  if GPaneChecks = nil then
    Exit;
  var NowMs := GetTickCount64;
  for var SV in GPaneChecks.ToArray do
    if SV.FPaneCheckDue <= NowMs then
    begin
      GPaneChecks.Remove(SV);
      SV.FPaneCheckDue := 0;
      SV.CheckPaneAnnounced;
    end;
  if (GPaneChecks.Count = 0) and (GPaneTimer <> 0) then
  begin
    KillTimer(0, GPaneTimer);
    GPaneTimer := 0;
  end;
end;

procedure TWUISplitView.PeerCreated;
begin
  FPaneAnnounced := (Peer as ISplitView).IsPaneOpen;
  (Peer as ISplitView).add_PaneOpened(TWUIDelegate.New<TypedEventHandler_2__ISplitView__IInspectable>(
    procedure
    begin
      AnnouncePane(True);
    end, Alive));
  (Peer as ISplitView).add_PaneClosed(TWUIDelegate.New<TypedEventHandler_2__ISplitView__IInspectable>(
    procedure
    begin
      AnnouncePane(False);
    end, Alive));
  // tout changement d'IsPaneOpen (code, bouton du volet, fermeture légère) : vérifié
  (Peer as IDependencyObject).RegisterPropertyChangedCallback(TSplitView.IsPaneOpenProperty,
    TWUIDelegate.New<DependencyPropertyChangedCallback>(
      procedure
      begin
        PaneStateChanged;
      end, Alive));
end;

destructor TWUISplitView.Destroy;
begin
  if GPaneChecks <> nil then
    GPaneChecks.Remove(Self);
  inherited;
end;

// IsPaneOpen a changé : l'annonce correspondante est vérifiée dans PaneCheckMs
procedure TWUISplitView.PaneStateChanged;
begin
  if GPaneChecks = nil then
    GPaneChecks := TList<TWUISplitView>.Create;
  FPaneCheckDue := GetTickCount64 + PaneCheckMs;
  if not GPaneChecks.Contains(Self) then
    GPaneChecks.Add(Self);
  if GPaneTimer = 0 then
    GPaneTimer := SetTimer(0, 0, 100, @PaneCheckTimerProc);
end;

// État AOpen atteint : OnPaneOpened ou OnPaneClosed, une seule fois par changement
procedure TWUISplitView.AnnouncePane(AOpen: Boolean);
begin
  FIsPaneOpen := AOpen;
  if FPaneAnnounced = AOpen then
    Exit;
  FPaneAnnounced := AOpen;
  RequestLayout;
  try
    if AOpen and Assigned(FOnPaneOpened) then
      FOnPaneOpened(Self)
    else if not AOpen and Assigned(FOnPaneClosed) then
      FOnPaneClosed(Self);
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

// Vérification : l'état du volet n'a pas été annoncé par WinUI : il l'est ici
procedure TWUISplitView.CheckPaneAnnounced;
begin
  if not IsLive then
    Exit;
  try
    AnnouncePane((Peer as ISplitView).IsPaneOpen);
  except
    // volet en cours de destruction : sans objet
  end;
end;

procedure TWUISplitView.SavePeerState;
begin
  FIsPaneOpen := GetIsPaneOpen;
end;

// Chaque zone est mise en page à sa taille réelle (le volet et le contenu
// changent avec l'ouverture et le mode d'affichage)
function TWUISplitView.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
var
  S: TSizeF;
begin
  Result := True;
  for var Kind := Low(TWUISplitViewPartKind) to High(TWUISplitViewPartKind) do
  begin
    var P := FindPart(Kind);
    if (P = nil) or (P.Element = nil) then
      Continue;
    S := TSizeF.Create(P.Element.ActualWidth, P.Element.ActualHeight);
    if (S.Width <= 0) or (S.Height <= 0) then
      if Kind = spkPane then
        S := TSizeF.Create(FOpenPaneLength, AClient.Height)
      else if FDisplayMode = sdInline then
        S := TSizeF.Create(Max(0, AClient.Width - FOpenPaneLength), AClient.Height)
      else
        S := AClient;
    if Assigned(WUILayoutChildrenProc) then
      WUILayoutChildrenProc(P, S, P.DesignClientSize, APPI);
  end;
end;

// Au designer : volet ouvert à gauche (ou à droite), contenu à côté
procedure TWUISplitView.AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect);
var
  PW: Integer;
  P: TWUISplitViewPart;
begin
  if not (csDesigning in ComponentState) or FArranging then
  begin
    if not (csDesigning in ComponentState) then
      inherited;
    Exit;
  end;
  FArranging := True;
  try
    PW := Min(MulDiv(FOpenPaneLength, CurrentPPI, 96), ClientWidth);
    P := FindPart(spkPane);
    if P <> nil then
      if FPanePlacement = spLeft then
        P.SetBounds(0, 0, PW, ClientHeight)
      else
        P.SetBounds(ClientWidth - PW, 0, PW, ClientHeight);
    P := FindPart(spkContent);
    if P <> nil then
      if FPanePlacement = spLeft then
        P.SetBounds(PW, 0, ClientWidth - PW, ClientHeight)
      else
        P.SetBounds(0, 0, ClientWidth - PW, ClientHeight);
  finally
    FArranging := False;
  end;
end;

// Déposé sur la fiche : le volet et le contenu sont créés, comme les deux
// zones d'un TSplitView
procedure TWUISplitView.CreateWnd;
begin
  inherited;
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    (ControlCount = 0) then
    CreateParts;
end;

procedure TWUISplitView.CreateParts;
var
  F: TCustomForm;
  P: TWUISplitViewPart;
begin
  F := GetParentForm(Self);
  if (F = nil) or (F.Designer = nil) or (Owner = nil) then
    Exit;
  for var Kind := Low(TWUISplitViewPartKind) to High(TWUISplitViewPartKind) do
  begin
    P := TWUISplitViewPart.Create(Owner);
    P.Name := F.Designer.UniqueName(IfThen(Kind = spkPane, 'SplitViewPane', 'SplitViewContent'));
    P.Part := Kind;
    P.Parent := Self;
  end;
  Realign;
end;

function TWUISplitView.GetPane: TWUISplitViewPart;
begin
  Result := FindPart(spkPane);
end;

function TWUISplitView.GetContent: TWUISplitViewPart;
begin
  Result := FindPart(spkContent);
end;

function TWUISplitView.GetIsPaneOpen: Boolean;
begin
  if IsLive then
    Result := (Peer as ISplitView).IsPaneOpen
  else
    Result := FIsPaneOpen;
end;

procedure TWUISplitView.SetIsPaneOpen(const Value: Boolean);
begin
  FIsPaneOpen := Value;
  if IsLive then
    (Peer as ISplitView).IsPaneOpen := Value
  else
    Invalidate;
end;

procedure TWUISplitView.SetDisplayMode(const Value: TWUISplitViewDisplayMode);
begin
  FDisplayMode := Value;
  if IsLive then
    (Peer as ISplitView).DisplayMode := SplitViewDisplayMode(Ord(Value))
  else
    Invalidate;
end;

procedure TWUISplitView.SetOpenPaneLength(const Value: Integer);
begin
  FOpenPaneLength := Max(0, Value);
  if IsLive then
    (Peer as ISplitView).OpenPaneLength := FOpenPaneLength
  else
  begin
    Realign;
    Invalidate;
  end;
end;

procedure TWUISplitView.SetCompactPaneLength(const Value: Integer);
begin
  FCompactPaneLength := Max(0, Value);
  if IsLive then
    (Peer as ISplitView).CompactPaneLength := FCompactPaneLength
  else
    Invalidate;
end;

procedure TWUISplitView.SetPanePlacement(const Value: TWUISplitViewPlacement);
begin
  FPanePlacement := Value;
  if IsLive then
    (Peer as ISplitView).PanePlacement := SplitViewPanePlacement(Ord(Value))
  else
  begin
    Realign;
    Invalidate;
  end;
end;

procedure TWUISplitView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  C.Pen.Color := clFluentStroke;
  C.Brush.Style := bsClear;
  C.Rectangle(R);
end;

{ TWUIPaneLength }

constructor TWUIPaneLength.Create(ADefaultKind: TWUIGridSizeKind);
begin
  inherited Create;
  FDefaultKind := ADefaultKind;
  FKind := ADefaultKind;
  if FKind = gsStar then
    FValue := 1;
end;

procedure TWUIPaneLength.Assign(Source: TPersistent);
begin
  if Source is TWUIPaneLength then
  begin
    FKind := TWUIPaneLength(Source).Kind;
    FValue := TWUIPaneLength(Source).Value;
    Changed;
  end
  else
    inherited;
end;

procedure TWUIPaneLength.Changed;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUIPaneLength.SetKind(const Value: TWUIGridSizeKind);
begin
  FKind := Value;
  Changed;
end;

procedure TWUIPaneLength.SetValue(const Value: Double);
begin
  FValue := Max(0, Value);
  Changed;
end;

function TWUIPaneLength.IsKindStored: Boolean;
begin
  Result := FKind <> FDefaultKind;
end;

function TWUIPaneLength.IsValueStored: Boolean;
begin
  if FKind = gsStar then
    Result := FValue <> 1
  else
    Result := FValue <> 0;
end;

function TWUIPaneLength.XamlValue: string;
begin
  Result := GridLengthXaml(FKind, FValue);
end;

function TWUIPaneLength.Native: GridLength;
begin
  case FKind of
    gsAuto:
      begin
        Result.Value := 1;
        Result.GridUnitType := GridUnitType.Auto;
      end;
    gsPixel:
      begin
        Result.Value := FValue;
        Result.GridUnitType := GridUnitType.Pixel;
      end;
  else
    Result.Value := FValue;
    Result.GridUnitType := GridUnitType.Star;
  end;
end;

{ TWUITwoPaneViewPart }

constructor TWUITwoPaneViewPart.Create(AOwner: TComponent);
begin
  inherited;
  FPart := tpkPane1;
end;

function TWUITwoPaneViewPart.TwoPaneView: TWUITwoPaneView;
begin
  if Parent is TWUITwoPaneView then
    Result := TWUITwoPaneView(Parent)
  else
    Result := nil;
end;

procedure TWUITwoPaneViewPart.SetPart(const Value: TWUITwoPaneViewPartKind);
begin
  FPart := Value;
  PartChanged;
end;

// Conception : un contrôle ajouté, déplacé ou redimensionné change la taille d'un
// volet automatique (Pane1Length / Pane2Length = gsAuto) : disposition recalculée
procedure TWUITwoPaneViewPart.AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect);
begin
  inherited;
  if (csDesigning in ComponentState) and (TwoPaneView <> nil) and not TwoPaneView.FArranging then
    TwoPaneView.Realign;
end;

procedure TWUITwoPaneViewPart.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  if FPart = tpkPane2 then
  begin
    C.Brush.Color := clFluentFillAlt;
    C.FillRect(R);
  end;
  if ControlCount = 0 then
    PaintPlaceholder(C, R, IfThen(FPart = tpkPane1, 'Pane1', 'Pane2'));
end;

{ TWUITwoPaneView }

const
  DefaultMinModeLength = 641;   // MinWideModeWidth / MinTallModeHeight natifs
  TwoPanePriorities: array[TWUITwoPaneViewPriority] of string = ('Pane1', 'Pane2');
  TwoPaneWideConfigs: array[TWUITwoPaneViewWideModeConfiguration] of string = ('SinglePane', 'LeftRight', 'RightLeft');
  TwoPaneTallConfigs: array[TWUITwoPaneViewTallModeConfiguration] of string = ('SinglePane', 'TopBottom', 'BottomTop');

constructor TWUITwoPaneView.Create(AOwner: TComponent);
begin
  inherited;
  FPane1Length := TWUIPaneLength.Create(gsAuto);
  FPane1Length.FOnChange := LengthChanged;
  FPane2Length := TWUIPaneLength.Create(gsStar);
  FPane2Length.FOnChange := LengthChanged;
  FWideModeConfiguration := wmcLeftRight;
  FTallModeConfiguration := tmcTopBottom;
  FMinWideModeWidth := DefaultMinModeLength;
  FMinTallModeHeight := DefaultMinModeLength;
  SetBounds(0, 0, 720, 400);
end;

destructor TWUITwoPaneView.Destroy;
begin
  FreeAndNil(FPane1Length);
  FreeAndNil(FPane2Length);
  inherited;
end;

function TWUITwoPaneView.XamlTag: string;
begin
  Result := 'TwoPaneView';
end;

// Pas de panneau hôte : les deux volets sont reliés par AttachPeer
function TWUITwoPaneView.HostName: string;
begin
  Result := XamlName + '__parts';
end;

function TWUITwoPaneView.FindPart(AKind: TWUITwoPaneViewPartKind): TWUITwoPaneViewPart;
begin
  for var I := 0 to ControlCount - 1 do
    if (Controls[I] is TWUITwoPaneViewPart) and (TWUITwoPaneViewPart(Controls[I]).Part = AKind) then
      Exit(TWUITwoPaneViewPart(Controls[I]));
  Result := nil;
end;

function TWUITwoPaneView.GetPane1: TWUITwoPaneViewPart;
begin
  Result := FindPart(tpkPane1);
end;

function TWUITwoPaneView.GetPane2: TWUITwoPaneViewPart;
begin
  Result := FindPart(tpkPane2);
end;

procedure TWUITwoPaneView.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FPane1Length.IsKindStored or FPane1Length.IsValueStored then
    Attr(SB, 'Pane1Length', FPane1Length.XamlValue);
  if FPane2Length.IsKindStored or FPane2Length.IsValueStored then
    Attr(SB, 'Pane2Length', FPane2Length.XamlValue);
  if FPanePriority <> tppPane1 then
    Attr(SB, 'PanePriority', TwoPanePriorities[FPanePriority]);
  if FWideModeConfiguration <> wmcLeftRight then
    Attr(SB, 'WideModeConfiguration', TwoPaneWideConfigs[FWideModeConfiguration]);
  if FTallModeConfiguration <> tmcTopBottom then
    Attr(SB, 'TallModeConfiguration', TwoPaneTallConfigs[FTallModeConfiguration]);
  if IsMinWideStored then
    AttrFloat(SB, 'MinWideModeWidth', FMinWideModeWidth);
  if IsMinTallStored then
    AttrFloat(SB, 'MinTallModeHeight', FMinTallModeHeight);
end;

procedure TWUITwoPaneView.WriteXamlContent(SB: TStringBuilder);
var
  P: TWUITwoPaneViewPart;
begin
  P := FindPart(tpkPane1);
  if P <> nil then
  begin
    SB.Append('<TwoPaneView.Pane1>');
    P.BuildXaml(SB);
    SB.Append('</TwoPaneView.Pane1>');
  end;
  P := FindPart(tpkPane2);
  if P <> nil then
  begin
    SB.Append('<TwoPaneView.Pane2>');
    P.BuildXaml(SB);
    SB.Append('</TwoPaneView.Pane2>');
  end;
end;

procedure TWUITwoPaneView.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
begin
  inherited;
  if Peer = nil then
    Exit;
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      TWUIControl(Controls[I]).AttachPeer(Scope);
end;

procedure TWUITwoPaneView.PeerCreated;
begin
  (Peer as ITwoPaneView).add_ModeChanged(TWUIDelegate.New<TypedEventHandler_2__ITwoPaneView__IInspectable>(
    procedure
    begin
      RequestLayout;
      if Assigned(FOnModeChanged) then
        FOnModeChanged(Self);
    end, Alive));
end;

// Chaque volet est mis en page à sa taille réelle (elle change avec la
// disposition) ; un volet masqué (disposition à un volet) est ignoré
function TWUITwoPaneView.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
begin
  Result := True;
  for var Kind := Low(TWUITwoPaneViewPartKind) to High(TWUITwoPaneViewPartKind) do
  begin
    var P := FindPart(Kind);
    if (P = nil) or (P.Element = nil) then
      Continue;
    var S := TSizeF.Create(P.Element.ActualWidth, P.Element.ActualHeight);
    if (S.Width <= 0) or (S.Height <= 0) then
      Continue;
    if Assigned(WUILayoutChildrenProc) then
      WUILayoutChildrenProc(P, S, P.DesignClientSize, APPI);
  end;
end;

function TWUITwoPaneView.GetMode: TWUITwoPaneViewMode;
begin
  if IsLive then
    Result := TWUITwoPaneViewMode(Ord((Peer as ITwoPaneView).Mode))
  else
    Result := FDesignMode;
end;

// Taille estimée d'un volet automatique au designer : Value, sinon l'étendue de
// ses contrôles
function TWUITwoPaneView.AutoExtent(P: TWUITwoPaneViewPart; Horizontal: Boolean): Integer;
var
  Len: TWUIPaneLength;
begin
  if (P <> nil) and (P.Part = tpkPane2) then
    Len := FPane2Length
  else
    Len := FPane1Length;
  if Len.Value > 0 then
    Exit(MulDiv(Round(Len.Value), CurrentPPI, 96));
  Result := 0;
  if P <> nil then
    for var I := 0 to P.ControlCount - 1 do
      if Horizontal then
        Result := Max(Result, P.Controls[I].Left + P.Controls[I].Width)
      else
        Result := Max(Result, P.Controls[I].Top + P.Controls[I].Height);
  if Result = 0 then
    Result := MulDiv(240, CurrentPPI, 96)
  else
    Inc(Result, MulDiv(8, CurrentPPI, 96));
end;

// Longueurs des deux volets sur Total pixels (comme les colonnes d'une Grid)
procedure TWUITwoPaneView.ResolveLengths(Total: Integer; Horizontal: Boolean; out L1, L2: Integer);
var
  Fixed: Integer;
  Stars: Double;
  function FixedLen(Len: TWUIPaneLength; P: TWUITwoPaneViewPart): Integer;
  begin
    case Len.Kind of
      gsPixel: Result := MulDiv(Round(Len.Value), CurrentPPI, 96);
      gsAuto: Result := AutoExtent(P, Horizontal);
    else
      Result := 0;
    end;
  end;
begin
  L1 := FixedLen(FPane1Length, Pane1);
  L2 := FixedLen(FPane2Length, Pane2);
  Fixed := 0;
  Stars := 0;
  if FPane1Length.Kind = gsStar then Stars := Stars + FPane1Length.Value else Inc(Fixed, L1);
  if FPane2Length.Kind = gsStar then Stars := Stars + FPane2Length.Value else Inc(Fixed, L2);
  if Stars > 0 then
  begin
    var Rest := Max(0, Total - Fixed);
    if FPane1Length.Kind = gsStar then L1 := Round(Rest * FPane1Length.Value / Stars);
    if FPane2Length.Kind = gsStar then L2 := Round(Rest * FPane2Length.Value / Stars);
  end;
  L1 := Min(L1, Total);
  L2 := Min(L2, Total - L1);
end;

// Au designer : la disposition que donnera la taille du composant, selon la même
// règle que WinUI (largeur > MinWideModeWidth : côte à côte ; hauteur >
// MinTallModeHeight : empilés ; sinon le volet prioritaire seul)
procedure TWUITwoPaneView.AlignControls(AControl: Vcl.Controls.TControl; var Rect: TRect);
var
  W, H, L1, L2: Integer;
  P1, P2: TWUITwoPaneViewPart;
begin
  if not (csDesigning in ComponentState) or FArranging then
  begin
    if not (csDesigning in ComponentState) then
      inherited;
    Exit;
  end;
  FArranging := True;
  try
    W := ClientWidth;
    H := ClientHeight;
    P1 := Pane1;
    P2 := Pane2;
    if (W > MulDiv(Round(FMinWideModeWidth), CurrentPPI, 96)) and (FWideModeConfiguration <> wmcSinglePane) then
    begin
      FDesignMode := tpmWide;
      ResolveLengths(W, True, L1, L2);
      if FWideModeConfiguration = wmcRightLeft then
      begin
        if P2 <> nil then P2.SetBounds(0, 0, L2, H);
        if P1 <> nil then P1.SetBounds(L2, 0, W - L2, H);
      end
      else
      begin
        if P1 <> nil then P1.SetBounds(0, 0, L1, H);
        if P2 <> nil then P2.SetBounds(L1, 0, W - L1, H);
      end;
    end
    else if (H > MulDiv(Round(FMinTallModeHeight), CurrentPPI, 96)) and (FTallModeConfiguration <> tmcSinglePane) then
    begin
      FDesignMode := tpmTall;
      ResolveLengths(H, False, L1, L2);
      if FTallModeConfiguration = tmcBottomTop then
      begin
        if P2 <> nil then P2.SetBounds(0, 0, W, L2);
        if P1 <> nil then P1.SetBounds(0, L2, W, H - L2);
      end
      else
      begin
        if P1 <> nil then P1.SetBounds(0, 0, W, L1);
        if P2 <> nil then P2.SetBounds(0, L1, W, H - L1);
      end;
    end
    else
    begin
      // un seul volet : l'autre est réduit (agrandir le composant pour l'éditer)
      FDesignMode := tpmSinglePane;
      if FPanePriority = tppPane2 then
      begin
        if P2 <> nil then P2.SetBounds(0, 0, W, H);
        if P1 <> nil then P1.SetBounds(0, 0, 0, 0);
      end
      else
      begin
        if P1 <> nil then P1.SetBounds(0, 0, W, H);
        if P2 <> nil then P2.SetBounds(0, 0, 0, 0);
      end;
    end;
  finally
    FArranging := False;
  end;
end;

// Déposé sur la fiche : les deux volets sont créés
procedure TWUITwoPaneView.CreateWnd;
begin
  inherited;
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    (ControlCount = 0) then
    CreateParts;
end;

procedure TWUITwoPaneView.CreateParts;
var
  F: TCustomForm;
  P: TWUITwoPaneViewPart;
begin
  F := GetParentForm(Self);
  if (F = nil) or (F.Designer = nil) or (Owner = nil) then
    Exit;
  for var Kind := Low(TWUITwoPaneViewPartKind) to High(TWUITwoPaneViewPartKind) do
  begin
    P := TWUITwoPaneViewPart.Create(Owner);
    P.Name := F.Designer.UniqueName(IfThen(Kind = tpkPane1, 'TwoPaneViewPane1', 'TwoPaneViewPane2'));
    P.Part := Kind;
    P.Parent := Self;
  end;
  Realign;
end;

procedure TWUITwoPaneView.LengthChanged(Sender: TObject);
begin
  if IsLive then
  begin
    (Peer as ITwoPaneView).Pane1Length := FPane1Length.Native;
    (Peer as ITwoPaneView).Pane2Length := FPane2Length.Native;
  end
  else
  begin
    Realign;
    Invalidate;
  end;
end;

procedure TWUITwoPaneView.SetPane1Length(const Value: TWUIPaneLength);
begin
  FPane1Length.Assign(Value);
end;

procedure TWUITwoPaneView.SetPane2Length(const Value: TWUIPaneLength);
begin
  FPane2Length.Assign(Value);
end;

procedure TWUITwoPaneView.SetPanePriority(const Value: TWUITwoPaneViewPriority);
begin
  FPanePriority := Value;
  if IsLive then
    (Peer as ITwoPaneView).PanePriority := TwoPaneViewPriority(Ord(Value))
  else
    Realign;
end;

procedure TWUITwoPaneView.SetWideModeConfiguration(const Value: TWUITwoPaneViewWideModeConfiguration);
begin
  FWideModeConfiguration := Value;
  if IsLive then
    (Peer as ITwoPaneView).WideModeConfiguration := TwoPaneViewWideModeConfiguration(Ord(Value))
  else
    Realign;
end;

procedure TWUITwoPaneView.SetTallModeConfiguration(const Value: TWUITwoPaneViewTallModeConfiguration);
begin
  FTallModeConfiguration := Value;
  if IsLive then
    (Peer as ITwoPaneView).TallModeConfiguration := TwoPaneViewTallModeConfiguration(Ord(Value))
  else
    Realign;
end;

procedure TWUITwoPaneView.SetMinWideModeWidth(const Value: Double);
begin
  FMinWideModeWidth := Max(0, Value);
  if IsLive then
    (Peer as ITwoPaneView).MinWideModeWidth := FMinWideModeWidth
  else
    Realign;
end;

procedure TWUITwoPaneView.SetMinTallModeHeight(const Value: Double);
begin
  FMinTallModeHeight := Max(0, Value);
  if IsLive then
    (Peer as ITwoPaneView).MinTallModeHeight := FMinTallModeHeight
  else
    Realign;
end;

function TWUITwoPaneView.IsMinWideStored: Boolean;
begin
  Result := FMinWideModeWidth <> DefaultMinModeLength;
end;

function TWUITwoPaneView.IsMinTallStored: Boolean;
begin
  Result := FMinTallModeHeight <> DefaultMinModeLength;
end;

procedure TWUITwoPaneView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  C.Pen.Color := clFluentStroke;
  C.Brush.Style := bsClear;
  C.Rectangle(R);
end;

{ TWUIFlyout }

constructor TWUIFlyout.Create(AOwner: TComponent);
begin
  inherited;
  FPlacement := fpAuto;
  SetBounds(0, 0, 280, 180);
end;

function TWUIFlyout.XamlTag: string;
begin
  Result := 'Flyout';
end;

function TWUIFlyout.IsXamlControl: Boolean;
begin
  Result := False;
end;

// Le volet n'est pas un élément de la fenêtre : rien ici, volontairement (pas de
// WriteCommonAttributes / WriteCommonContent) ; son XAML est construit dans AttachPeer
procedure TWUIFlyout.BuildXaml(SB: TStringBuilder; Standalone: Boolean);
begin
end;

function TWUIFlyout.DesignClientSize: TSizeF;
var
  PPI: Integer;
begin
  PPI := CurrentPPI;
  Result := TSizeF.Create(ToDip(ClientWidth, PPI), ToDip(ClientHeight, PPI));
end;

const
  FlyoutPlacements: array[TWUIFlyoutPlacement] of string = ('Auto', 'Top', 'Bottom', 'Left', 'Right',
    'BottomEdgeAlignedLeft', 'BottomEdgeAlignedRight');

// Construit le Flyout et son contenu (une Grid de la taille de conception),
// puis relie et place les enfants comme dans un panneau
procedure TWUIFlyout.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
var
  SB: TStringBuilder;
  Obj: IInspectable;
  Content: IFrameworkElement;
  S: TSizeF;
begin
  if Self_ <> nil then
  begin
    inherited;
    Exit;
  end;
  if IsLive then
    Exit;
  CaptureDesign;
  S := DesignClientSize;
  SB := TStringBuilder.Create;
  try
    // Le contenu est chargé seul (racine XAML = Grid) : FindName y retrouve les
    // enfants, ce qui n'est pas le cas sous une racine Flyout
    SB.Append('<Grid ').Append(WUI_XMLNS);
    Attr(SB, 'x:Name', HostName);
    AttrFloat(SB, 'Width', S.Width);
    AttrFloat(SB, 'Height', S.Height);
    SB.Append('>');
    WriteChildControlsXaml(SB);
    SB.Append('</Grid>');
    Content := WUILoadXaml(SB.ToString()) as IFrameworkElement;
    SB.Clear;
    SB.Append('<Flyout ').Append(WUI_XMLNS);
    // Placement="Auto" est refusé à l'ouverture (E_INVALIDARG) : défaut de WinUI
    if FPlacement <> fpAuto then
      Attr(SB, 'Placement', FlyoutPlacements[FPlacement]);
    SB.Append('/>');
    Obj := WUILoadXaml(SB.ToString());
  finally
    SB.Free;
  end;
  (Obj as IFlyout).Content := Content as IUIElement;
  inherited AttachPeer(Content, Obj);
  if Assigned(WUILayoutChildrenProc) then
    WUILayoutChildrenProc(Self, S, S, CurrentPPI);
  // la cible peut être reliée après le Flyout : liaison au tour suivant
  WUIRunLater(LinkTarget, Alive);
end;

procedure TWUIFlyout.PeerCreated;
begin
  (Peer as Primitives_IFlyoutBase).add_Opened(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnOpened) then
        FOnOpened(Self);
    end, Alive));
  (Peer as Primitives_IFlyoutBase).add_Closed(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnClosed) then
        FOnClosed(Self);
    end, Alive));
end;

// Créé hors de l'arbre, le Flyout doit connaître la racine XAML de la fenêtre
// (comme le ContentDialog) : sinon son ouverture échoue (E_INVALIDARG)
procedure TWUIFlyout.AdoptXamlRoot(const AElement: IFrameworkElement);
var
  R: IXamlRoot;
  Token: EventRegistrationToken;
begin
  if (AElement = nil) or not IsLive then
    Exit;
  R := (AElement as IUIElement).XamlRoot;
  if R <> nil then
    (Peer as Primitives_IFlyoutBase).XamlRoot := R
  else
  begin
    // élément pas encore chargé : racine transmise au chargement. L'élément est gardé
    // sans référence : capturé, il serait gardé par le cadre de la méthode anonyme,
    // que l'élément garde lui-même (cycle : ni l'un ni l'autre n'était libéré). Le
    // gestionnaire est celui de l'élément, qui existe donc tant qu'il peut être appelé.
    // Une fois servi, il se retire (sinon un par appel : LinkTarget, ShowAt)
    var E: Pointer := Pointer(AElement);
    Token := AElement.add_Loaded(TWUIRoutedHandler.Create(
      procedure
      begin
        if IsLive and ((Peer as Primitives_IFlyoutBase).XamlRoot = nil) then
          (Peer as Primitives_IFlyoutBase).XamlRoot := (IFrameworkElement(E) as IUIElement).XamlRoot;
        IFrameworkElement(E).remove_Loaded(Token);
      end, Alive));
  end;
end;

// Bouton cible : le Flyout s'ouvre au clic, sans code (Button.Flyout)
procedure TWUIFlyout.LinkTarget;
var
  B: IButton;
begin
  if not IsLive or (FTarget = nil) or (FTarget.Peer = nil) then
    Exit;
  AdoptXamlRoot(FTarget.Element);
  if Supports(FTarget.Peer, IButton, B) then
    B.Flyout := Peer as Primitives_IFlyoutBase;
end;

procedure TWUIFlyout.ShowAt(AControl: TWUIControl);
begin
  if AControl = nil then
    AControl := FTarget;
  if not IsLive or (AControl = nil) or (AControl.Element = nil) then
    Exit;
  AdoptXamlRoot(AControl.Element);
  (Peer as Primitives_IFlyoutBase).ShowAt(AControl.Element);
end;

procedure TWUIFlyout.Hide;
begin
  if IsLive then
    (Peer as Primitives_IFlyoutBase).Hide;
end;

function TWUIFlyout.IsOpen: Boolean;
begin
  Result := IsLive and (Peer as Primitives_IFlyoutBase).IsOpen;
end;

procedure TWUIFlyout.SetTarget(const Value: TWUIControl);
begin
  if FTarget = Value then
    Exit;
  if FTarget <> nil then
    FTarget.RemoveFreeNotification(Self);
  FTarget := Value;
  if FTarget <> nil then
    FTarget.FreeNotification(Self);
  LinkTarget;
end;

procedure TWUIFlyout.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FTarget) then
    FTarget := nil;
end;

procedure TWUIFlyout.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  HR: TRect;
  S: string;
begin
  PaintBox(C, R, clFluentFill, clFluentStrokeStr, 8);
  // étiquette en bas à droite : le contenu commence en haut à gauche.
  // (pas d'IfThen : il évaluerait FTarget.Name même sans cible)
  S := 'Flyout';
  if FTarget <> nil then
    S := S + ' ' + #$2192 + ' ' + FTarget.Name;
  HR := Rect(R.Left + Sc(10), R.Bottom - Sc(18), R.Right - Sc(10), R.Bottom - Sc(2));
  PaintText(C, HR, S, clFluentTextHint, 11, False, DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
end;

{ TWUICanvas }

constructor TWUICanvas.Create(AOwner: TComponent);
begin
  inherited;
  FBackground := clNone;
  SetBounds(0, 0, 300, 200);
end;

function TWUICanvas.XamlTag: string;
begin
  Result := 'Canvas';
end;

function TWUICanvas.IsXamlControl: Boolean;
begin
  Result := False;
end;

// Le Canvas reçoit lui-même les enfants
function TWUICanvas.HostName: string;
begin
  Result := XamlName;
end;

procedure TWUICanvas.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FBackground <> clNone then
    Attr(SB, 'Background', WUIColorXaml(FBackground));
end;

// Enfants directement dans le Canvas (pas de Grid intermédiaire, qui porterait le
// même x:Name), placés par leur Margin
procedure TWUICanvas.WriteXamlContent(SB: TStringBuilder);
begin
  WriteChildControlsXaml(SB);
end;

// Positions et tailles de conception (Margin et Width / Height du XAML) :
// seuls les sous-conteneurs sont mis en page, à leur taille de conception
function TWUICanvas.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
begin
  Result := True;
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      LayoutNested(TWUIControl(Controls[I]),
        TSizeF.Create(TWUIControl(Controls[I]).DesignRect.Width, TWUIControl(Controls[I]).DesignRect.Height), APPI);
end;

procedure TWUICanvas.SetBackground(const Value: TColor);
begin
  FBackground := Value;
  if IsLive then
    (Peer as IPanel).Background := WUISolidBrush(Value) as IBrush
  else
    Invalidate;
end;

procedure TWUICanvas.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  if FBackground <> clNone then
  begin
    C.Brush.Color := FBackground;
    C.FillRect(R);
  end;
  C.Pen.Color := clFluentStroke;
  C.Pen.Style := psDot;
  C.Brush.Style := bsClear;
  C.Rectangle(R);
  C.Pen.Style := psSolid;
  if ControlCount = 0 then
    PaintPlaceholder(C, R, 'Canvas');
end;

{ TWUIViewbox }

const
  ViewDirections: array[TWUIStretchDirection] of string = ('UpOnly', 'DownOnly', 'Both');

constructor TWUIViewbox.Create(AOwner: TComponent);
begin
  inherited;
  FStretch := isUniform;
  FStretchDirection := stdBoth;
  SetBounds(0, 0, 300, 200);
end;

function TWUIViewbox.XamlTag: string;
begin
  Result := 'Viewbox';
end;

function TWUIViewbox.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIViewbox.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FStretch <> isUniform then
    Attr(SB, 'Stretch', WUIStretchNames[FStretch]);
  if FStretchDirection <> stdBoth then
    Attr(SB, 'StretchDirection', ViewDirections[FStretchDirection]);
end;

// Contenu : une Grid à la taille de conception, que le Viewbox met à l'échelle
procedure TWUIViewbox.WriteXamlContent(SB: TStringBuilder);
var
  S: TSizeF;
begin
  S := DesignClientSize;
  SB.Append('<Grid');
  Attr(SB, 'x:Name', HostName);
  AttrFloat(SB, 'Width', S.Width);
  AttrFloat(SB, 'Height', S.Height);
  SB.Append('>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

// Les enfants restent mis en page à la taille de conception : c'est le Viewbox
// qui adapte l'échelle à sa taille réelle
function TWUIViewbox.LiveClientSize(const AOuter: TSizeF): TSizeF;
begin
  Result := DesignClientSize;
end;

procedure TWUIViewbox.SetStretch(const Value: TWUIImageStretch);
begin
  FStretch := Value;
  if IsLive then
    (Peer as IViewbox).Stretch_ := Winapi.Microsoft.UI.Xaml.Media.Stretch(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIViewbox.SetStretchDirection(const Value: TWUIStretchDirection);
begin
  FStretchDirection := Value;
  if IsLive then
    (Peer as IViewbox).StretchDirection_ := Winapi.Microsoft.UI.Xaml.ControlsRT.StretchDirection(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIViewbox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  C.Pen.Color := clFluentStroke;
  C.Pen.Style := psDash;
  C.Brush.Style := bsClear;
  C.Rectangle(R);
  C.Pen.Style := psSolid;
  // coins d'agrandissement : le contenu est mis à l'échelle à l'exécution
  PaintGlyph(C, Rect(R.Right - Sc(24), R.Bottom - Sc(24), R.Right - Sc(4), R.Bottom - Sc(4)), #$E740,
    clFluentTextHint, 12);
  if ControlCount = 0 then
    PaintPlaceholder(C, R, 'Viewbox');
end;

{ TWUIScrollView }

const
  ScrollOrientations: array[TWUIScrollingContentOrientation] of string = ('Vertical', 'Horizontal', 'None', 'Both');
  ScrollBarVis: array[TWUIScrollingScrollBarVisibility] of string = ('Auto', 'Visible', 'Hidden');

constructor TWUIScrollView.Create(AOwner: TComponent);
begin
  inherited;
  FZoomMode := szmDisabled;
  FMinZoomFactor := 0.1;
  FMaxZoomFactor := 10;
  SetBounds(0, 0, 300, 200);
end;

function TWUIScrollView.XamlTag: string;
begin
  Result := 'ScrollView';
end;

function TWUIScrollView.IsXamlControl: Boolean;
begin
  Result := True;
end;

function TWUIScrollView.ScrollsHorizontally: Boolean;
begin
  Result := FContentOrientation in [scoHorizontal, scoBoth];
end;

function TWUIScrollView.ScrollsVertically: Boolean;
begin
  Result := FContentOrientation in [scoVertical, scoBoth];
end;

procedure TWUIScrollView.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FContentOrientation <> scoVertical then
    Attr(SB, 'ContentOrientation', ScrollOrientations[FContentOrientation]);
  if FHorzVisibility <> ssbAuto then
    Attr(SB, 'HorizontalScrollBarVisibility', ScrollBarVis[FHorzVisibility]);
  if FVertVisibility <> ssbAuto then
    Attr(SB, 'VerticalScrollBarVisibility', ScrollBarVis[FVertVisibility]);
  if FZoomMode = szmEnabled then
    Attr(SB, 'ZoomMode', 'Enabled');
  if IsMinZoomStored then
    AttrFloat(SB, 'MinZoomFactor', FMinZoomFactor);
  if IsMaxZoomStored then
    AttrFloat(SB, 'MaxZoomFactor', FMaxZoomFactor);
end;

// Étendue du contenu (DIP) : la zone de conception, agrandie jusqu'aux enfants
// qui la dépassent (comme TWUIScrollBox)
function TWUIScrollView.ContentExtent: TSizeF;
var
  PPI: Integer;
begin
  PPI := CurrentPPI;
  Result := TSizeF.Create(DesignRect.Width, DesignRect.Height);
  for var I := 0 to ControlCount - 1 do
    if (Controls[I] is TWUIControl) and Controls[I].Visible then
    begin
      Result.Width := Max(Result.Width, ToDip(Controls[I].Left + Controls[I].Width + Padding.Right, PPI));
      Result.Height := Max(Result.Height, ToDip(Controls[I].Top + Controls[I].Height + Padding.Bottom, PPI));
    end;
end;

function TWUIScrollView.DesignClientSize: TSizeF;
begin
  Result := ContentExtent;
end;

// Dans le sens du défilement (ou avec le zoom), le contenu garde au moins sa
// taille de conception
function TWUIScrollView.LiveClientSize(const AOuter: TSizeF): TSizeF;
var
  E: TSizeF;
begin
  E := ContentExtent;
  Result := AOuter;
  if ScrollsHorizontally or (FZoomMode = szmEnabled) then
    Result.Width := Max(AOuter.Width, E.Width);
  if ScrollsVertically or (FZoomMode = szmEnabled) then
    Result.Height := Max(AOuter.Height, E.Height);
end;

procedure TWUIScrollView.WriteXamlContent(SB: TStringBuilder);
var
  E: TSizeF;
begin
  E := ContentExtent;
  SB.Append('<Grid');
  Attr(SB, 'x:Name', HostName);
  if ScrollsHorizontally or (FZoomMode = szmEnabled) then
    AttrFloat(SB, 'MinWidth', E.Width);
  if ScrollsVertically or (FZoomMode = szmEnabled) then
    AttrFloat(SB, 'MinHeight', E.Height);
  SB.Append('>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

// Défaut de WinUI 1.8 (ScrollView.cpp) : la minuterie qui masque les barres de
// défilement (m_hideIndicatorsTimer, intervalle s_noIndicatorCountdown = 2 s) est bien
// arrêtée par ~ScrollView, mais un Tick déjà déclenché reste dans la file du
// dispatcher XAML et s'exécute ensuite sur l'objet libéré (violation d'accès dans
// ScrollView::OnHideIndicatorsTimerTick, à la fermeture de la fenêtre ou après
// RecreatePeer). Détaché, le contrôle ne relance plus la minuterie (IsLoaded) : il est
// gardé en vie un intervalle de minuterie plus une marge, puis libéré.
//
// Libération par un minuteur Windows du thread de l'interface (comme WUIRunLater) :
// distribué par la boucle de messages WinUI ou VCL, sans autre thread, et WM_TIMER
// n'est traité qu'une fois la file vide (le Tick déjà en attente passe avant). Si
// WinUI est arrêté entre-temps (fin de la boucle, îlots arrêtés ou abandonnés), les
// références sont abandonnées sans Release, comme en finalisation.
const
  ScrollViewReleaseDelayMs = 2000 + 500;
  ScrollViewReleaseCheckMs = 250;

type
  TDetachedView = record
    Due: UInt64;          // GetTickCount64 à partir duquel le contrôle est libéré
    View: IInspectable;
  end;

var
  GDetachedViews: TList<TDetachedView>;
  GDetachedTimer: UINT_PTR;

procedure DetachedViewsTimerProc(Wnd: HWND; Msg: UINT; IdEvent: UINT_PTR; Time: DWORD); stdcall;
var
  Running: Boolean;
  NowMs: UInt64;
  Released: TArray<IInspectable>;
  I: Integer;
begin
  if GDetachedViews = nil then
    Exit;
  Running := WUIXamlRunning or WUIIslandsReady;
  NowMs := GetTickCount64;
  I := 0;
  while I < GDetachedViews.Count do
    if not Running then
    begin
      // WinUI arrêté : pas de Release
      PPointer(@GDetachedViews.List[I].View)^ := nil;
      GDetachedViews.Delete(I);
    end
    else if GDetachedViews[I].Due <= NowMs then
    begin
      Released := Released + [GDetachedViews[I].View];
      GDetachedViews.Delete(I);
    end
    else
      Inc(I);
  if GDetachedViews.Count = 0 then
  begin
    KillTimer(0, GDetachedTimer);
    GDetachedTimer := 0;
  end;
  // dernières références : contrôles natifs libérés, une fois la liste à jour
  Released := nil;
end;

procedure KeepScrollViewAlive(const APeer: IInspectable);
var
  E: TDetachedView;
begin
  if APeer = nil then
    Exit;
  if GDetachedViews = nil then
    GDetachedViews := TList<TDetachedView>.Create;
  E.Due := GetTickCount64 + ScrollViewReleaseDelayMs;
  E.View := APeer;
  GDetachedViews.Add(E);
  if GDetachedTimer = 0 then
    GDetachedTimer := SetTimer(0, 0, ScrollViewReleaseCheckMs, @DetachedViewsTimerProc);
end;

procedure TWUIScrollView.DetachPeer;
var
  SV: IScrollView;
begin
  // événements de l'ancien contrôle natif (gardé en vie, ou remplacé par RecreatePeer)
  // ignorés puis désabonnés
  if FPeerAlive <> nil then
  begin
    FPeerAlive.Kill;
    FPeerAlive := nil;
  end;
  if Supports(Peer, IScrollView, SV) then
    try
      if FViewChangedToken.Value <> 0 then
        SV.remove_ViewChanged(FViewChangedToken);
      if FExtentChangedToken.Value <> 0 then
        SV.remove_ExtentChanged(FExtentChangedToken);
    except
      // contrôle natif déjà détruit : le témoin suffit
    end;
  FViewChangedToken.Value := 0;
  FExtentChangedToken.Value := 0;
  // aussi appelé à la destruction (Destroy -> RemoveLivePeer -> DetachPeer)
  KeepScrollViewAlive(Peer);   // sans effet si le contrôle natif n'existe pas
  inherited;
end;

procedure TWUIScrollView.PeerCreated;
var
  SV: IScrollView;
begin
  // témoin propre à ce contrôle natif : tué par DetachPeer (fermeture, RecreatePeer,
  // destruction), alors que le ScrollView peut encore vivre ScrollViewReleaseDelayMs
  if FPeerAlive <> nil then
    FPeerAlive.Kill;
  FPeerAlive := WUINewAlive;
  SV := Peer as IScrollView;
  FViewChangedToken := SV.add_ViewChanged(TWUIDelegate.New<TypedEventHandler_2__IScrollView__IInspectable>(
    procedure
    begin
      if Assigned(FOnViewChanged) then
        FOnViewChanged(Self);
    end, FPeerAlive));
  FExtentChangedToken := SV.add_ExtentChanged(TWUIDelegate.New<TypedEventHandler_2__IScrollView__IInspectable>(
    procedure
    begin
      if Assigned(FOnExtentChanged) then
        FOnExtentChanged(Self);
    end, FPeerAlive));
end;

// Ces réglages changent la mise en page du contenu : le contrôle est recréé
procedure TWUIScrollView.SetContentOrientation(const Value: TWUIScrollingContentOrientation);
begin
  FContentOrientation := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIScrollView.SetHorzVisibility(const Value: TWUIScrollingScrollBarVisibility);
begin
  FHorzVisibility := Value;
  if IsLive then
    (Peer as IScrollView).HorizontalScrollBarVisibility := ScrollingScrollBarVisibility(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIScrollView.SetVertVisibility(const Value: TWUIScrollingScrollBarVisibility);
begin
  FVertVisibility := Value;
  if IsLive then
    (Peer as IScrollView).VerticalScrollBarVisibility := ScrollingScrollBarVisibility(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIScrollView.SetZoomMode(const Value: TWUIScrollingZoomMode);
begin
  FZoomMode := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIScrollView.SetMinZoomFactor(const Value: Double);
begin
  FMinZoomFactor := Max(Value, 0.01);
  if IsLive then
    (Peer as IScrollView).MinZoomFactor := FMinZoomFactor;
end;

procedure TWUIScrollView.SetMaxZoomFactor(const Value: Double);
begin
  FMaxZoomFactor := Max(Value, FMinZoomFactor);
  if IsLive then
    (Peer as IScrollView).MaxZoomFactor := FMaxZoomFactor;
end;

function TWUIScrollView.IsMinZoomStored: Boolean;
begin
  Result := not SameValue(FMinZoomFactor, 0.1);
end;

function TWUIScrollView.IsMaxZoomStored: Boolean;
begin
  Result := not SameValue(FMaxZoomFactor, 10);
end;

function ScrollOptions(Animate: Boolean): IScrollingScrollOptions;
var
  Inner: IInspectable;
begin
  if Animate then
    Result := TScrollingScrollOptions.CreateInstance(ScrollingAnimationMode.Enabled, nil, Inner)
  else
    Result := TScrollingScrollOptions.CreateInstance(ScrollingAnimationMode.Disabled, nil, Inner);
end;

procedure TWUIScrollView.ScrollTo(AHorizontalOffset, AVerticalOffset: Double; Animate: Boolean);
begin
  if IsLive then
    (Peer as IScrollView).ScrollTo(AHorizontalOffset, AVerticalOffset, ScrollOptions(Animate));
end;

procedure TWUIScrollView.ScrollBy(AHorizontalDelta, AVerticalDelta: Double; Animate: Boolean);
begin
  if IsLive then
    (Peer as IScrollView).ScrollBy(AHorizontalDelta, AVerticalDelta, ScrollOptions(Animate));
end;

procedure TWUIScrollView.ZoomTo(AZoomFactor: Double; Animate: Boolean);
var
  Inner: IInspectable;
  Options: IScrollingZoomOptions;
begin
  if not IsLive then
    Exit;
  if Animate then
    Options := TScrollingZoomOptions.CreateInstance(ScrollingAnimationMode.Enabled, nil, Inner)
  else
    Options := TScrollingZoomOptions.CreateInstance(ScrollingAnimationMode.Disabled, nil, Inner);
  (Peer as IScrollView).ZoomTo(AZoomFactor, nil, Options);
end;

function TWUIScrollView.GetHorizontalOffset: Double;
begin
  if IsLive then
    Result := (Peer as IScrollView).HorizontalOffset
  else
    Result := 0;
end;

function TWUIScrollView.GetVerticalOffset: Double;
begin
  if IsLive then
    Result := (Peer as IScrollView).VerticalOffset
  else
    Result := 0;
end;

function TWUIScrollView.GetZoomFactor: Double;
begin
  if IsLive then
    Result := (Peer as IScrollView).ZoomFactor
  else
    Result := 1;
end;

function TWUIScrollView.GetExtentWidth: Double;
begin
  if IsLive then
    Result := (Peer as IScrollView).ExtentWidth
  else
    Result := 0;
end;

function TWUIScrollView.GetExtentHeight: Double;
begin
  if IsLive then
    Result := (Peer as IScrollView).ExtentHeight
  else
    Result := 0;
end;

procedure TWUIScrollView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  B: TRect;
begin
  C.Pen.Color := clFluentStroke;
  C.Pen.Style := psDash;
  C.Brush.Style := bsClear;
  C.Rectangle(R);
  C.Pen.Style := psSolid;
  // barres indicatives (fines, comme les barres natives au repos)
  if ScrollsVertically and (FVertVisibility <> ssbHidden) then
  begin
    B := Rect(R.Right - Sc(5), R.Top + Sc(4), R.Right - Sc(3), R.Top + Max(Sc(20), R.Height div 3));
    PaintBox(C, B, clFluentStrokeStr, clFluentStrokeStr, 1);
  end;
  if ScrollsHorizontally and (FHorzVisibility <> ssbHidden) then
  begin
    B := Rect(R.Left + Sc(4), R.Bottom - Sc(5), R.Left + Max(Sc(20), R.Width div 3), R.Bottom - Sc(3));
    PaintBox(C, B, clFluentStrokeStr, clFluentStrokeStr, 1);
  end;
  if FZoomMode = szmEnabled then
    PaintGlyph(C, Rect(R.Right - Sc(26), R.Bottom - Sc(26), R.Right - Sc(6), R.Bottom - Sc(6)), #$E71E,
      clFluentTextHint, 12);
end;

{ TWUIScrollBarLabel }

procedure TWUIScrollBarLabel.Assign(Source: TPersistent);
begin
  if Source is TWUIScrollBarLabel then
  begin
    FContent := TWUIScrollBarLabel(Source).FContent;
    FScrollOffset := TWUIScrollBarLabel(Source).FScrollOffset;
    Changed(False);
  end
  else
    inherited;
end;

function TWUIScrollBarLabel.GetDisplayName: string;
begin
  if FContent <> '' then
    Result := Format('%s (%s)', [FContent, WUIFloatStr(FScrollOffset)])
  else
    Result := inherited GetDisplayName;
end;

procedure TWUIScrollBarLabel.SetContent(const Value: string);
begin
  FContent := Value;
  Changed(False);
end;

procedure TWUIScrollBarLabel.SetScrollOffset(const Value: Double);
begin
  FScrollOffset := Max(Value, 0);
  Changed(False);
end;

{ TWUIAnnotatedScrollBar }

type
  TScrollBarLabels = class(TOwnedCollection)
  protected
    procedure Update(Item: TCollectionItem); override;
  end;

// Texte des repères : le modèle natif lie « {Binding Content} » sur l'objet
// repère, liaison qui échoue sans erreur hors application empaquetée (texte vide).
// Le modèle du kit lie l'objet entier et ce convertisseur en extrait le Content.
type
  TLabelTextConverter = class(TInspectableObject, Winapi.Microsoft.CommonTypes.Data_IValueConverter)
  public
    function Convert(value: IInspectable; targetType: Winapi.CommonTypes.Interop_TypeName;
      parameter: IInspectable; language: HSTRING): IInspectable; safecall;
    function ConvertBack(value: IInspectable; targetType: Winapi.CommonTypes.Interop_TypeName;
      parameter: IInspectable; language: HSTRING): IInspectable; safecall;
  end;

var
  // convertisseur unique (sans état) posé dans Application.Resources. WinUI relâche
  // de façon différée les liaisons des repères affichés : il peut encore le tenir en
  // fin de processus (voir la finalisation)
  GLabelConverter: TLabelTextConverter;
  GLabelConverterRef: IInspectable;

function LabelConverter: IInspectable;
begin
  if GLabelConverterRef = nil then
  begin
    GLabelConverter := TLabelTextConverter.Create;
    GLabelConverterRef := GLabelConverter;
  end;
  Result := GLabelConverterRef;
end;

function TLabelTextConverter.Convert(value: IInspectable; targetType: Winapi.CommonTypes.Interop_TypeName;
  parameter: IInspectable; language: HSTRING): IInspectable;
var
  L: IAnnotatedScrollBarLabel;
begin
  if Supports(value, IAnnotatedScrollBarLabel, L) then
    Result := L.Content
  else
    Result := value;
end;

function TLabelTextConverter.ConvertBack(value: IInspectable; targetType: Winapi.CommonTypes.Interop_TypeName;
  parameter: IInspectable; language: HSTRING): IInspectable;
begin
  Result := value;
end;

procedure TScrollBarLabels.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TWUIAnnotatedScrollBar then
    TWUIAnnotatedScrollBar(Owner).LabelsChanged;
end;

constructor TWUIAnnotatedScrollBar.Create(AOwner: TComponent);
begin
  inherited;
  FLabels := TScrollBarLabels.Create(Self, TWUIScrollBarLabel);
  FSmallChange := 8;
  // largeur native (LabelsGridMinWidth) : seule la colonne des repères reçoit
  // les clics, le pouce se pose sur son bord droit
  SetBounds(0, 0, 44, 300);
end;

destructor TWUIAnnotatedScrollBar.Destroy;
begin
  FreeAndNil(FLabels);
  inherited;
end;

function TWUIAnnotatedScrollBar.XamlTag: string;
begin
  Result := 'AnnotatedScrollBar';
end;

procedure TWUIAnnotatedScrollBar.WriteXamlAttributes(SB: TStringBuilder);
begin
  if IsSmallChangeStored then
    AttrFloat(SB, 'SmallChange', FSmallChange);
end;

procedure TWUIAnnotatedScrollBar.ApplyLabels;
var
  V: IVector_1__IAnnotatedScrollBarLabel;
  L: TWUIScrollBarLabel;
begin
  V := (Peer as IAnnotatedScrollBar).Labels;
  V.Clear;
  for var I := 0 to FLabels.Count - 1 do
  begin
    L := TWUIScrollBarLabel(FLabels.Items[I]);
    V.Append(TAnnotatedScrollBarLabel.CreateInstance(WUIBoxString(L.Content), L.ScrollOffset));
  end;
end;

procedure TWUIAnnotatedScrollBar.LabelsChanged;
begin
  if IsLive then
    ApplyLabels
  else
    Invalidate;
end;

// Le ScrollPresenter du ScrollView n'existe qu'une fois son modèle appliqué, ce qui
// peut arriver bien après son chargement (ex. onglet masqué au démarrage) : la
// liaison est tentée au chargement de la barre puis à chaque mise en page, et
// refaite si le ScrollView change de ScrollPresenter
procedure TWUIAnnotatedScrollBar.LinkScrollView;
var
  SV: IScrollView;
  Presenter: Primitives_IScrollPresenter;
begin
  if not IsLive or (FScrollView = nil) or not FScrollView.IsLive then
    Exit;
  SV := FScrollView.Peer as IScrollView;
  Presenter := SV.ScrollPresenter;
  if (Presenter = nil) or (Pointer(Presenter) = FLinkedPresenter) then
    Exit;
  FLinkedPresenter := Pointer(Presenter);
  // la barre native du ScrollView est remplacée. Elle est masquée AVANT la liaison :
  // changer sa visibilité après coup fait reprendre la main au ScrollView, et la
  // barre à repères ne reçoit plus les valeurs de défilement
  SV.VerticalScrollBarVisibility := ScrollingScrollBarVisibility.Hidden;
  Presenter.VerticalScrollController := (Peer as IAnnotatedScrollBar).ScrollController;
  // repères reposés après la mise en page suivante (voir LayoutUpdated)
  FAppliedExtent := 0;
end;

procedure TWUIAnnotatedScrollBar.PeerCreated;
begin
  WUIAddAppResource('WUIAnnotatedLabelText', LabelConverter);
  (Peer as IAnnotatedScrollBar).LabelTemplate := WUILoadXaml(
    '<DataTemplate ' + WUI_XMLNS + '><TextBlock Style="{ThemeResource CaptionTextBlockStyle}"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"' +
    ' Text="{Binding Converter={StaticResource WUIAnnotatedLabelText}}"/></DataTemplate>') as IElementFactory;
  // LayoutUpdated est un événement global : le témoin de vie écarte les appels
  // arrivés après la libération du contrôle (fenêtre encore ouverte)
  var A := Alive;
  ApplyLabels;
  (Peer as IAnnotatedScrollBar).add_DetailLabelRequested(TWUIDelegate.New<TypedEventHandler_2__IAnnotatedScrollBar__IAnnotatedScrollBarDetailLabelRequestedEventArgs, IAnnotatedScrollBarDetailLabelRequestedEventArgs>(
    procedure(Args: IAnnotatedScrollBarDetailLabelRequestedEventArgs)
    var
      S: string;
    begin
      if not Assigned(FOnDetailLabelRequested) then
        Exit;
      S := '';
      FOnDetailLabelRequested(Self, Args.ScrollOffset, S);
      if S <> '' then
        Args.Content := WUIBoxString(S);
    end, A));
  (Peer as IFrameworkElement).add_Loaded(TWUIRoutedHandler.Create(
    procedure
    begin
      LinkScrollView;
    end, A));
  (Peer as IFrameworkElement).add_LayoutUpdated(TWUIEventHandler.Create(
    procedure
    begin
      LinkScrollView;
      // la barre écarte les repères au-delà de l'étendue qu'elle connaît : ils sont
      // reposés après chaque changement d'étendue, une fois la mise en page faite (au
      // moment d'ExtentChanged, la barre n'a pas encore reçu la nouvelle étendue, ni
      // pendant cette mise en page : ils sont posés juste après)
      if (FScrollView <> nil) and FScrollView.IsLive and
        ((FScrollView.Peer as IScrollView).ExtentHeight > 0) then
      begin
        var E := (FScrollView.Peer as IScrollView).ExtentHeight;
        if E <> FAppliedExtent then
        begin
          FAppliedExtent := E;
          WUIRunLater(
            procedure
            begin
              if IsLive then
                ApplyLabels;
            end, A);
        end;
      end;
    end, A));
end;

procedure TWUIAnnotatedScrollBar.SetLabels(const Value: TOwnedCollection);
begin
  FLabels.Assign(Value);
end;

procedure TWUIAnnotatedScrollBar.SetScrollView(const Value: TWUIScrollView);
begin
  if FScrollView = Value then
    Exit;
  if FScrollView <> nil then
    FScrollView.RemoveFreeNotification(Self);
  FScrollView := Value;
  FLinkedPresenter := nil;
  if FScrollView <> nil then
  begin
    FScrollView.FreeNotification(Self);
    LinkScrollView;
  end;
end;

procedure TWUIAnnotatedScrollBar.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FScrollView) then
  begin
    FScrollView := nil;
    FLinkedPresenter := nil;
  end;
end;

procedure TWUIAnnotatedScrollBar.SetSmallChange(const Value: Double);
begin
  FSmallChange := Max(Value, 0);
  if IsLive then
    (Peer as IAnnotatedScrollBar).SmallChange := FSmallChange;
end;

function TWUIAnnotatedScrollBar.IsSmallChangeStored: Boolean;
begin
  Result := not SameValue(FSmallChange, 8);
end;

// Aperçu : rail à droite, repères répartis selon leur position
procedure TWUIAnnotatedScrollBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  MaxOffset: Double;
  Y, RailX: Integer;
  L: TWUIScrollBarLabel;
begin
  RailX := R.Right - Sc(8);
  C.Pen.Color := clFluentStroke;
  C.MoveTo(RailX, R.Top + Sc(8));
  C.LineTo(RailX, R.Bottom - Sc(8));
  MaxOffset := 0;
  for var I := 0 to FLabels.Count - 1 do
    MaxOffset := Max(MaxOffset, TWUIScrollBarLabel(FLabels.Items[I]).ScrollOffset);
  for var I := 0 to FLabels.Count - 1 do
  begin
    L := TWUIScrollBarLabel(FLabels.Items[I]);
    if MaxOffset > 0 then
      Y := R.Top + Sc(8) + Round((R.Height - Sc(24)) * L.ScrollOffset / MaxOffset)
    else
      Y := R.Top + Sc(8) + I * Sc(20);
    PaintText(C, Rect(R.Left, Y, RailX - Sc(8), Y + Sc(16)), L.Content, clFluentTextSec, 11, False,
      DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
    C.Brush.Color := clFluentStrokeStr;
    C.FillRect(Rect(RailX - Sc(2), Y + Sc(7), RailX + Sc(2), Y + Sc(9)));
  end;
  if FLabels.Count = 0 then
    PaintPlaceholder(C, R, 'Labels');
end;

initialization

finalization
  if GPaneTimer <> 0 then
    KillTimer(0, GPaneTimer);
  GPaneChecks.Free;
  // Pas de Release en fin de processus : WinUI est déjà arrêté (cf. WUIAbandonIslands)
  if GDetachedTimer <> 0 then
  begin
    KillTimer(0, GDetachedTimer);
    GDetachedTimer := 0;
  end;
  if GDetachedViews <> nil then
  begin
    for var I := 0 to GDetachedViews.Count - 1 do
      PPointer(@GDetachedViews.List[I].View)^ := nil;
    GDetachedViews.Free;   // la liste ne contient plus de références
    GDetachedViews := nil;
  end;
  // Convertisseur encore tenu par WinUI (liaisons pas encore relâchées) : laissé à
  // WinUI et déclaré au gestionnaire de mémoire, comme dans WUIAbandonIslands. Une
  // seule instance par processus : rien ne s'accumule.
  if GLabelConverterRef <> nil then
    if GLabelConverter.RefCount > 1 then
    begin
      {$WARN SYMBOL_PLATFORM OFF}
      RegisterExpectedMemoryLeak(GLabelConverter);
      {$WARN SYMBOL_PLATFORM DEFAULT}
      Pointer(GLabelConverterRef) := nil;   // la référence passe à WinUI
    end
    else
      GLabelConverterRef := nil;
  GLabelConverter := nil;

end.
