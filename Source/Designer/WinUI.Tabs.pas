{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Onglets : PageControl / TabSheet (TabView)          }
{                                                       }
{*******************************************************}

unit WinUI.Tabs;

// TWUIPageControl  Contrôle à onglets (équivalent de TPageControl), rendu par
//                  un TabView natif : barre d'onglets, puis zone des pages.
// TWUITabSheet     Onglet (équivalent de TTabSheet) : on y pose les contrôles ;
//                  en-tête = TabViewItem (Caption, Icon).

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop,
  WinUI.Controls;

type
  // ---------------------------------------------------------------- PageControl (TabView)
  TWUIPageControl = class;

  /// Onglet d'un TWUIPageControl (équivalent de TTabSheet)
  TWUITabSheet = class(TWUICustomContainer)
  private
    FPageControl: TWUIPageControl;
    FIcon: string;
    FTabPeer: IInspectable;
    FTabVisible: Boolean;
    procedure SetIcon(const Value: string);
    procedure SetTabVisible(const Value: Boolean);
    function GetPageIndex: Integer;
    procedure SetPageIndex(const Value: Integer);
    procedure SetPageControl(const Value: TWUIPageControl);
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
  protected
    function XamlTag: string; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    function IsXamlControl: Boolean; override;
    procedure CaptionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure SetParent(AParent: TWinControl); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Fond des contrôles posés sur l'onglet au designer : zone des pages du TabView
    function DesignChildBackColor: TColor; override;
    /// TabViewItem WinUI (en-tête de l'onglet)
    property TabPeer: IInspectable read FTabPeer;
    property PageControl: TWUIPageControl read FPageControl write SetPageControl;
    property PageIndex: Integer read GetPageIndex write SetPageIndex;
  published
    property Caption;
    /// Nom de symbole WinUI (Home, Mail, Setting…) ou code de glyphe hexa (ex. E80F)
    property Icon: string read FIcon write SetIcon;
    property Padding;
    /// Onglet affiché dans la barre (Visibility du TabViewItem natif) ; caché, il
    /// reste dans Pages. Toujours dessiné au designer
    property TabVisible: Boolean read FTabVisible write SetTabVisible default True;
  end;

  TWUITabWidthMode = (twEqual, twSizeToContent, twCompact);
  TWUITabChangingEvent = procedure(Sender: TObject; var AllowChange: Boolean) of object;

  /// Contrôle à onglets (équivalent de TPageControl), rendu par un TabView WinUI
  TWUIPageControl = class(TWUICustomContainer)
  private
    FPages: TList<TWUITabSheet>;
    FActivePage: TWUITabSheet;
    FTabWidthMode: TWUITabWidthMode;
    FOnChange: TNotifyEvent;
    FOnChanging: TWUITabChangingEvent;
    FTabView: IInspectable;
    FSyncing: Boolean;
    function GetPage(Index: Integer): TWUITabSheet;
    function GetPageCount: Integer;
    function GetActivePageIndex: Integer;
    procedure SetActivePageIndex(const Value: Integer);
    procedure SetActivePage(const Value: TWUITabSheet);
    procedure SetTabWidthMode(const Value: TWUITabWidthMode);
    procedure InsertPage(Page: TWUITabSheet);
    procedure RemovePage(Page: TWUITabSheet);
    procedure MovePage(Page: TWUITabSheet; NewIndex: Integer);
    procedure ShowActivePage;
    procedure SelectTab(Index: Integer);
    procedure SelectionChangedLive;
    function TabRect(Index: Integer): TRect;
    function TabAt(X, Y: Integer): Integer;
    procedure WriteTabXaml(SB: TStringBuilder; Page: TWUITabSheet; Standalone: Boolean);
    procedure CMDesignHitTest(var Message: TCMDesignHitTest); message CM_DESIGNHITTEST;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    function IsXamlControl: Boolean; override;
    procedure ChildrenAttached; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Loaded; override;
    /// Comme TPageControl : le designer (Structure) affiche l'onglet d'un contrôle sélectionné
    procedure ShowControl(AControl: Vcl.Controls.TControl); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    function DesignContentOffset: TPointF; override;
    function LiveClientSize(const AOuter: TSizeF): TSizeF; override;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    /// Active l'onglet suivant (ou précédent), en bouclant
    procedure SelectNextPage(GoForward: Boolean);
    property ActivePageIndex: Integer read GetActivePageIndex write SetActivePageIndex;
    property PageCount: Integer read GetPageCount;
    property Pages[Index: Integer]: TWUITabSheet read GetPage;
    /// TabView WinUI (barre d'onglets)
    property TabView: IInspectable read FTabView;
  published
    property ActivePage: TWUITabSheet read FActivePage write SetActivePage;
    property TabWidthMode: TWUITabWidthMode read FTabWidthMode write SetTabWidthMode default twEqual;
    /// Déclenché après un changement d'onglet par l'utilisateur
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Déclenché avant un changement d'onglet par l'utilisateur ; AllowChange := False l'annule
    property OnChanging: TWUITabChangingEvent read FOnChanging write FOnChanging;
  end;

implementation

uses
  System.Math,
  System.Character,
  Vcl.Forms,
  System.Win.WinRT,
  WinUI.Xaml.Lang;

const
  // Texte visible de l'aperçu : EN / FR / DE / JA
  sHintNewTab: TXamlText = (
    EN: 'Right-click > "New tab"';
    FR: 'Clic droit > "Nouvel onglet"';
    DE: 'Rechtsklick > "Neue Registerkarte"';
    JA: '右クリック > [新しいタブ]');

// XAML d'une icône d'onglet (SymbolIconSource ou FontIconSource), '' si aucune
function IconSourceXaml(const AIcon: string; Standalone: Boolean): string;
var
  Sym: string;
  Glyph: Integer;
  NS: string;
begin
  Result := '';
  WUIResolveIcon(AIcon, Sym, Glyph);
  if Standalone then
    NS := ' ' + WUI_XMLNS
  else
    NS := '';
  if Sym <> '' then
    Result := '<SymbolIconSource' + NS + ' Symbol="' + Sym + '"/>'
  else if Glyph <> 0 then
    Result := '<FontIconSource' + NS + ' Glyph="&#x' + IntToHex(Glyph, 4) + ';"/>';
end;

{ TWUITabSheet }

constructor TWUITabSheet.Create(AOwner: TComponent);
begin
  inherited;
  Align := alClient;
  FTabVisible := True;
end;

procedure TWUITabSheet.SetTabVisible(const Value: Boolean);
begin
  if FTabVisible = Value then
    Exit;
  FTabVisible := Value;
  if FTabPeer <> nil then
  begin
    if Value then
      (FTabPeer as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
    else
      (FTabPeer as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    // onglet actif caché : le suivant visible prend sa place
    if not Value and (FPageControl <> nil) and (FPageControl.ActivePage = Self) then
      FPageControl.SelectNextPage(True);
  end;
end;

destructor TWUITabSheet.Destroy;
begin
  if FPageControl <> nil then
    FPageControl.RemovePage(Self);
  inherited;
end;

function TWUITabSheet.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUITabSheet.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUITabSheet.WriteXamlContent(SB: TStringBuilder);
begin
  WriteChildrenXaml(SB);
end;

procedure TWUITabSheet.DetachPeer;
begin
  FTabPeer := nil;
  inherited;
end;

procedure TWUITabSheet.SetParent(AParent: TWinControl);
begin
  if (AParent <> Parent) and (FPageControl <> nil) then
  begin
    FPageControl.RemovePage(Self);
    FPageControl := nil;
  end;
  inherited;
  if (AParent is TWUIPageControl) and (FPageControl = nil) then
  begin
    FPageControl := TWUIPageControl(AParent);
    FPageControl.InsertPage(Self);
  end;
end;

procedure TWUITabSheet.SetPageControl(const Value: TWUIPageControl);
begin
  Parent := Value;
end;

function TWUITabSheet.GetPageIndex: Integer;
begin
  if FPageControl <> nil then
    Result := FPageControl.FPages.IndexOf(Self)
  else
    Result := -1;
end;

procedure TWUITabSheet.SetPageIndex(const Value: Integer);
begin
  if FPageControl <> nil then
    FPageControl.MovePage(Self, Value);
end;

procedure TWUITabSheet.CMTextChanged(var Message: TMessage);
begin
  inherited;
  if (FPageControl <> nil) and not IsLive then
    FPageControl.Invalidate;
end;

procedure TWUITabSheet.CaptionChanged;
begin
  if FTabPeer <> nil then
    (FTabPeer as ITabViewItem).Header := WUIBoxString(Caption);
end;

procedure TWUITabSheet.SetIcon(const Value: string);
var
  X: string;
begin
  FIcon := Value;
  if FTabPeer <> nil then
  begin
    X := IconSourceXaml(Value, True);
    if X = '' then
      (FTabPeer as ITabViewItem).IconSource := nil
    else
      (FTabPeer as ITabViewItem).IconSource := WUILoadXaml(X) as IIconSource;
  end
  else if FPageControl <> nil then
    FPageControl.Invalidate;
end;

procedure TWUITabSheet.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  // zone des pages : bordure sur les côtés et en bas, coins inférieurs arrondis
  PaintBox(C, Rect(R.Left, R.Top - Sc(16), R.Right, R.Bottom), clFluentFillAlt, clFluentStroke, 8);
end;

{ TWUIPageControl }

const
  TAB_STRIP_H = 40; // hauteur de la barre d'onglets du TabView (DIP)

constructor TWUIPageControl.Create(AOwner: TComponent);
begin
  inherited;
  // comme TPageControl : on dépose les contrôles sur les onglets, pas sur le contrôle
  ControlStyle := ControlStyle - [csAcceptsControls];
  FPages := TList<TWUITabSheet>.Create;
  SetBounds(0, 0, 400, 280);
end;

destructor TWUIPageControl.Destroy;
begin
  for var P in FPages do
    P.FPageControl := nil;
  FreeAndNil(FPages);
  inherited;
end;

function TWUIPageControl.GetPage(Index: Integer): TWUITabSheet;
begin
  Result := FPages[Index];
end;

function TWUIPageControl.GetPageCount: Integer;
begin
  Result := FPages.Count;
end;

function TWUIPageControl.GetActivePageIndex: Integer;
begin
  Result := FPages.IndexOf(FActivePage);
end;

procedure TWUIPageControl.SetActivePageIndex(const Value: Integer);
begin
  if (Value >= 0) and (Value < FPages.Count) then
    ActivePage := FPages[Value]
  else
    ActivePage := nil;
end;

procedure TWUIPageControl.SelectNextPage(GoForward: Boolean);
var
  I: Integer;
begin
  if FPages.Count = 0 then
    Exit;
  I := ActivePageIndex;
  // onglets cachés (TabVisible = False) sautés ; aucun visible : pas de changement
  for var N := 1 to FPages.Count do
  begin
    if GoForward then
      I := (I + 1) mod FPages.Count
    else if I <= 0 then
      I := FPages.Count - 1
    else
      Dec(I);
    if FPages[I].TabVisible then
    begin
      if FPages[I] <> FActivePage then
        ActivePageIndex := I;
      Exit;
    end;
  end;
end;

procedure TWUIPageControl.SetActivePage(const Value: TWUITabSheet);
begin
  if (Value <> nil) and (Value.FPageControl <> Self) then
    Exit;
  FActivePage := Value;
  if csLoading in ComponentState then
    Exit;
  if FTabView <> nil then
    SelectTab(ActivePageIndex);
  ShowActivePage;
  if IsLive then
    RequestLayout
  else
    Invalidate;
end;

procedure TWUIPageControl.SetTabWidthMode(const Value: TWUITabWidthMode);
begin
  FTabWidthMode := Value;
  if FTabView <> nil then
    (FTabView as ITabView).TabWidthMode := TabViewWidthMode(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIPageControl.InsertPage(Page: TWUITabSheet);
var
  SB: TStringBuilder;
begin
  FPages.Add(Page);
  // onglet créé par code alors que la fenêtre est affichée
  if FTabView <> nil then
  begin
    SB := TStringBuilder.Create;
    try
      WriteTabXaml(SB, Page, True);
      Page.FTabPeer := WUILoadXaml(SB.ToString());
    finally
      SB.Free;
    end;
    FSyncing := True;
    try
      (FTabView as ITabView).TabItems.Append(Page.FTabPeer);
    finally
      FSyncing := False;
    end;
  end;
  if csLoading in ComponentState then
    Exit;
  if FActivePage = nil then
    ActivePage := Page
  else
  begin
    ShowActivePage;
    Invalidate;
  end;
end;

procedure TWUIPageControl.RemovePage(Page: TWUITabSheet);
var
  I: Integer;
  Idx: Cardinal;
begin
  if FPages = nil then
    Exit;
  I := FPages.IndexOf(Page);
  if I < 0 then
    Exit;
  if (FTabView <> nil) and (Page.FTabPeer <> nil) then
  begin
    FSyncing := True;
    try
      var Items := (FTabView as ITabView).TabItems;
      if Items.IndexOf(Page.FTabPeer, Idx) then
        Items.RemoveAt(Idx);
      // le TabView ne recalcule pas ses boutons de défilement après une
      // suppression : un changement de TabWidthMode force le recalcul
      var Mode := (FTabView as ITabView).TabWidthMode;
      if Mode = TabViewWidthMode.Compact then
        (FTabView as ITabView).TabWidthMode := TabViewWidthMode.Equal
      else
        (FTabView as ITabView).TabWidthMode := TabViewWidthMode.Compact;
      (FTabView as ITabView).TabWidthMode := Mode;
    finally
      FSyncing := False;
    end;
  end;
  Page.FTabPeer := nil;
  FPages.Delete(I);
  if csDestroying in ComponentState then
    Exit;
  if FActivePage = Page then
  begin
    FActivePage := nil;
    if FPages.Count > 0 then
      ActivePage := FPages[Min(I, FPages.Count - 1)]
    else
      Invalidate;
  end
  else
    Invalidate;
end;

procedure TWUIPageControl.MovePage(Page: TWUITabSheet; NewIndex: Integer);
var
  Old: Integer;
  Idx: Cardinal;
begin
  Old := FPages.IndexOf(Page);
  NewIndex := EnsureRange(NewIndex, 0, FPages.Count - 1);
  if (Old < 0) or (Old = NewIndex) then
    Exit;
  FPages.Move(Old, NewIndex);
  if (FTabView <> nil) and (Page.FTabPeer <> nil) then
  begin
    FSyncing := True;
    try
      var Items := (FTabView as ITabView).TabItems;
      if Items.IndexOf(Page.FTabPeer, Idx) then
        Items.RemoveAt(Idx);
      Items.InsertAt(NewIndex, Page.FTabPeer);
      (FTabView as ITabView).SelectedIndex := ActivePageIndex;
    finally
      FSyncing := False;
    end;
  end;
  Invalidate;
end;

// DFM : onglets enregistrés dans l'ordre des pages (et non dans l'ordre Z)
procedure TWUIPageControl.GetChildren(Proc: TGetChildProc; Root: TComponent);
begin
  for var P in FPages do
    if P.Owner = Root then
      Proc(P);
end;

procedure TWUIPageControl.Loaded;
begin
  inherited;
  if (FActivePage = nil) and (FPages.Count > 0) then
    FActivePage := FPages[0];
  ShowActivePage;
end;

procedure TWUIPageControl.ShowControl(AControl: Vcl.Controls.TControl);
begin
  if (AControl is TWUITabSheet) and (TWUITabSheet(AControl).PageControl = Self) and
    (AControl <> FActivePage) then
    ActivePage := TWUITabSheet(AControl);
  inherited;
end;

// Au design : onglet actif au premier plan. À l'exécution : seul l'onglet
// actif est visible.
procedure TWUIPageControl.ShowActivePage;
begin
  if csLoading in ComponentState then
    Exit;
  for var P in FPages do
    if IsLive then
      P.Visible := P = FActivePage
    // seulement s'il n'est pas déjà devant : BringToFront (SetWindowPos sans
    // SWP_NOACTIVATE) vole le focus de l'inspecteur d'objets
    else if (P = FActivePage) and (P.Parent <> nil) and
      (P.Parent.Controls[P.Parent.ControlCount - 1] <> P) then
      P.BringToFront;
end;

function TWUIPageControl.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIPageControl.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIPageControl.WriteXamlAttributes(SB: TStringBuilder);
begin
end;

procedure TWUIPageControl.WriteTabXaml(SB: TStringBuilder; Page: TWUITabSheet; Standalone: Boolean);
var
  Icon: string;
begin
  SB.Append('<TabViewItem');
  if Standalone then
    SB.Append(' ').Append(WUI_XMLNS)
  else
    Attr(SB, 'x:Name', Page.XamlName + '__tab');
  Attr(SB, 'Header', Page.Caption);
  AttrBool(SB, 'IsClosable', False);
  if not Page.TabVisible then
    Attr(SB, 'Visibility', 'Collapsed');
  Icon := IconSourceXaml(Page.Icon, False);
  if Icon = '' then
    SB.Append('/>')
  else
    SB.Append('><TabViewItem.IconSource>').Append(Icon).Append('</TabViewItem.IconSource></TabViewItem>');
end;

// Grille à deux lignes : barre d'onglets (TabView sans contenu), puis zone
// des pages (TWUITabSheet), dont seule l'active est visible.
procedure TWUIPageControl.WriteXamlContent(SB: TStringBuilder);
const
  Modes: array[TWUITabWidthMode] of string = ('Equal', 'SizeToContent', 'Compact');
begin
  SB.Append('<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>');
  SB.Append('<TabView');
  Attr(SB, 'x:Name', XamlName + '__tabs');
  Attr(SB, 'VerticalAlignment', 'Top');
  Attr(SB, 'TabWidthMode', Modes[FTabWidthMode]);
  AttrBool(SB, 'IsAddTabButtonVisible', False);
  AttrBool(SB, 'CanReorderTabs', False);
  AttrBool(SB, 'CanDragTabs', False);
  SB.Append('><TabView.TabItems>');
  for var P in FPages do
    WriteTabXaml(SB, P, False);
  SB.Append('</TabView.TabItems></TabView>');
  // fond de la zone des pages, de la couleur de l'onglet sélectionné
  SB.Append('<Border Grid.Row="1" Background="{ThemeResource TabViewItemHeaderBackgroundSelected}"' +
    ' BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}" BorderThickness="1,0,1,1" CornerRadius="0,0,8,8"/>');
  SB.Append('<Grid Grid.Row="1"');
  Attr(SB, 'x:Name', HostName);
  SB.Append('>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

procedure TWUIPageControl.ChildrenAttached;
var
  Scope: IFrameworkElement;
begin
  Scope := Element;
  FTabView := Scope.FindName(TWindowsString(XamlName + '__tabs'));
  if FTabView = nil then
    Exit;
  for var P in FPages do
    P.FTabPeer := Scope.FindName(TWindowsString(P.XamlName + '__tab'));
  (FTabView as ITabView).add_SelectionChanged(TWUISelectionChangedHandler.Create(
    procedure
    begin
      if not FSyncing then
        SelectionChangedLive;
    end, Alive));
  // page active à onglet caché avant l'affichage : la suivante visible la remplace
  if (FActivePage <> nil) and not FActivePage.TabVisible then
    SelectNextPage(True);
  SelectTab(ActivePageIndex);
  ShowActivePage;
end;

procedure TWUIPageControl.DetachPeer;
begin
  FTabView := nil;
  inherited;
end;

procedure TWUIPageControl.SelectTab(Index: Integer);
begin
  if FTabView = nil then
    Exit;
  FSyncing := True;
  try
    (FTabView as ITabView).SelectedIndex := Index;
  finally
    FSyncing := False;
  end;
end;

// Onglet choisi par l'utilisateur
procedure TWUIPageControl.SelectionChangedLive;
var
  I: Integer;
  Allow: Boolean;
begin
  I := (FTabView as ITabView).SelectedIndex;
  if (I < 0) or (I >= FPages.Count) or (FPages[I] = FActivePage) then
    Exit;
  Allow := True;
  if Assigned(FOnChanging) then
    FOnChanging(Self, Allow);
  if not Allow then
  begin
    // retour à l'onglet précédent
    SelectTab(ActivePageIndex);
    Exit;
  end;
  FActivePage := FPages[I];
  ShowActivePage;
  RequestLayout;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TWUIPageControl.DesignContentOffset: TPointF;
begin
  Result := PointF(0, TAB_STRIP_H);
end;

function TWUIPageControl.LiveClientSize(const AOuter: TSizeF): TSizeF;
var
  FE: IFrameworkElement;
begin
  if Supports(ChildHost, IFrameworkElement, FE) and (FE.ActualWidth > 0) and (FE.ActualHeight > 0) then
    Result := TSizeF.Create(FE.ActualWidth, FE.ActualHeight)
  else
    Result := TSizeF.Create(AOuter.Width, Max(0, AOuter.Height - TAB_STRIP_H));
end;

procedure TWUIPageControl.AdjustClientRect(var Rect: TRect);
begin
  inherited;
  Inc(Rect.Top, Sc(TAB_STRIP_H));
end;

// Rectangle (pixels) de l'en-tête d'un onglet, approximation du TabView
function TWUIPageControl.TabRect(Index: Integer): TRect;
var
  X, W, N: Integer;

  function ContentWidth(P: TWUITabSheet): Integer;
  begin
    Result := Sc(12) + Canvas.TextWidth(P.Caption) + Sc(12);
    if P.Icon <> '' then
      Inc(Result, Sc(16 + 8));
  end;

begin
  Result := TRect.Empty;
  N := FPages.Count;
  if (Index < 0) or (Index >= N) then
    Exit;
  Canvas.Font.Name := 'Segoe UI';
  Canvas.Font.Height := -Sc(14);
  Canvas.Font.Style := [];
  X := Sc(8);
  for var I := 0 to Index do
  begin
    case FTabWidthMode of
      twEqual:
        W := EnsureRange((ClientWidth - Sc(16)) div N, Sc(100), Sc(240));
      twCompact:
        if FPages[I] = FActivePage then
          W := ContentWidth(FPages[I])
        else
          W := Sc(48);
    else
      W := ContentWidth(FPages[I]);
    end;
    if I = Index then
      Exit(Rect(X, Sc(8), X + W, Sc(TAB_STRIP_H)));
    Inc(X, W);
  end;
end;

function TWUIPageControl.TabAt(X, Y: Integer): Integer;
begin
  for var I := 0 to FPages.Count - 1 do
    if TabRect(I).Contains(Point(X, Y)) then
      Exit(I);
  Result := -1;
end;

procedure TWUIPageControl.CMDesignHitTest(var Message: TCMDesignHitTest);
begin
  // Au designer, un clic sur un onglet l'active (comme TPageControl)
  if TabAt(Message.XPos, Message.YPos) >= 0 then
    Message.Result := 1
  else
    inherited;
end;

procedure TWUIPageControl.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
  F: TCustomForm;
begin
  inherited;
  if not (csDesigning in ComponentState) or (Button <> mbLeft) then
    Exit;
  I := TabAt(X, Y);
  if (I < 0) or (FPages[I] = FActivePage) then
    Exit;
  ActivePage := FPages[I];
  F := GetParentForm(Self);
  if (F <> nil) and (F.Designer <> nil) then
    F.Designer.Modified;
end;

procedure TWUIPageControl.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Content, TR, GR: TRect;
  Sym: string;
  Glyph: Integer;
  P: TWUITabSheet;
begin
  // zone des pages (visible tant qu'il n'y a pas d'onglet)
  Content := Rect(R.Left, R.Top + Sc(TAB_STRIP_H), R.Right, R.Bottom);
  PaintBox(C, Content, clFluentFillAlt, clFluentStroke, 8);
  for var I := 0 to FPages.Count - 1 do
  begin
    P := FPages[I];
    TR := TabRect(I);
    if P = FActivePage then
    begin
      // onglet sélectionné : arrondi en haut, fondu avec la zone des pages
      PaintBox(C, Rect(TR.Left, TR.Top, TR.Right, TR.Bottom + Sc(8)), clFluentFillAlt, clFluentStroke, 8);
      C.Brush.Color := clFluentFillAlt;
      C.FillRect(Rect(TR.Left + 1, TR.Bottom - 1, TR.Right - 1, TR.Bottom + Sc(8)));
    end
    else if (I + 1 < FPages.Count) and (FPages[I + 1] <> FActivePage) then
    begin
      // séparateur entre deux onglets non sélectionnés
      C.Pen.Color := clFluentStroke;
      C.MoveTo(TR.Right - 1, TR.Top + Sc(8));
      C.LineTo(TR.Right - 1, TR.Bottom - Sc(8));
    end;
    GR := Rect(TR.Left + Sc(12), TR.Top, TR.Left + Sc(28), TR.Bottom);
    WUIResolveIcon(P.Icon, Sym, Glyph);
    if Glyph <> 0 then
    begin
      PaintGlyph(C, GR, Char.ConvertFromUtf32(Glyph), clFluentText);
      TR.Left := GR.Right + Sc(8);
    end
    else
      TR.Left := TR.Left + Sc(12);
    if (FTabWidthMode <> twCompact) or (P = FActivePage) or (Glyph = 0) then
      PaintText(C, Rect(TR.Left, TR.Top, TR.Right - Sc(8), TR.Bottom), P.Caption, clFluentText);
  end;
  if (FPages.Count = 0) and (csDesigning in ComponentState) then
    PaintPlaceholder(C, Content, XT(sHintNewTab), 14);
end;

{ Hôte de conception : fond des contrôles posés sur l'onglet }

// Zone des pages du TabView (même teinte que l'onglet sélectionné)
function TWUITabSheet.DesignChildBackColor: TColor;
begin
  Result := clFluentFillAlt;
end;

initialization
  RegisterClasses([TWUIPageControl, TWUITabSheet]);

end.
