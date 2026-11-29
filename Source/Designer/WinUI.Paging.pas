{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Défilement de pages : FlipView, PipsPager           }
{                                                       }
{*******************************************************}

unit WinUI.Paging;

// TWUIFlipView      FlipView : une page à la fois, flèches et balayage natifs.
//                   Éléments = pages posées au designer (TWUIFlipViewPage, comme
//                   des onglets) puis images (Images : fichiers ou adresses).
// TWUIPipsPager     PipsPager : points de pagination ; relié à un FlipView par
//                   la propriété FlipView, les deux restent synchronisés.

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
  WinUI.Controls,
  WinUI.Extras,
  WinUI.Layout;

type
  TWUIFlipView = class;
  TWUIPipsPager = class;

  // ---------------------------------------------------------------- FlipView
  /// Page d'un TWUIFlipView : on y pose des contrôles, comme sur un onglet
  TWUIFlipViewPage = class(TWUICustomContainer)
  private
    FFlipView: TWUIFlipView;
    function GetPageIndex: Integer;
    procedure SetPageIndex(const Value: Integer);
    procedure SetFlipView(const Value: TWUIFlipView);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    function HostName: string; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure SetParent(AParent: TWinControl); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BuildXaml(SB: TStringBuilder; Standalone: Boolean = False); override;
    property FlipView: TWUIFlipView read FFlipView write SetFlipView;
    property PageIndex: Integer read GetPageIndex write SetPageIndex;
  published
    property Padding;
  end;

  /// Diaporama (FlipView) : un élément à la fois, avec les flèches de navigation
  /// et le balayage natifs. Les éléments sont les pages (TWUIFlipViewPage), puis
  /// les images de Images.
  TWUIFlipView = class(TWUICustomContainer)
  private
    FPages: TList<TWUIFlipViewPage>;
    FImages: TStrings;
    FStretch: TWUIImageStretch;
    FSelectedIndex: Integer;
    FUseTouchAnimations: Boolean;
    FPagers: TList<TWUIPipsPager>;
    FDesignPic: TPicture;
    FDesignPicSource: string;
    FOnChange: TNotifyEvent;
    function GetPage(Index: Integer): TWUIFlipViewPage;
    function GetPageCount: Integer;
    function GetItemCount: Integer;
    function GetSelectedIndex: Integer;
    procedure SetSelectedIndex(const Value: Integer);
    procedure SetImages(const Value: TStrings);
    procedure SetStretch(const Value: TWUIImageStretch);
    procedure SetUseTouchAnimations(const Value: Boolean);
    procedure ImagesChanged(Sender: TObject);
    procedure InsertPage(Page: TWUIFlipViewPage);
    procedure RemovePage(Page: TWUIFlipViewPage);
    procedure MovePage(Page: TWUIFlipViewPage; NewIndex: Integer);
    procedure ShowSelectedPage;
    procedure ApplyImageSources;
    procedure ItemsChanged;
    procedure SelectionChangedLive;
  protected
    function XamlTag: string; override;
    function HostName: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure Loaded; override;
    procedure ShowControl(AControl: Vcl.Controls.TControl); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); override;
    procedure GetChildren(Proc: TGetChildProc; Root: TComponent); override;
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; override;
    /// Élément suivant ou précédent (sans boucler, comme les flèches natives)
    procedure SelectNext;
    procedure SelectPrevious;
    /// Nombre d'éléments : pages puis images
    property ItemCount: Integer read GetItemCount;
    property PageCount: Integer read GetPageCount;
    property Pages[Index: Integer]: TWUIFlipViewPage read GetPage;
  published
    /// Images ajoutées après les pages : fichier (relatif au dossier de l'exe) ou
    /// adresse http(s), une par ligne
    property Images: TStrings read FImages write SetImages;
    /// Élément affiché (pages puis images) ; -1 si aucun élément
    property SelectedIndex: Integer read GetSelectedIndex write SetSelectedIndex default 0;
    /// Étirement des images de Images
    property Stretch: TWUIImageStretch read FStretch write SetStretch default isUniform;
    /// Animation de balayage aussi pour la souris et le clavier (natif : True)
    property UseTouchAnimationsForAllNavigation: Boolean read FUseTouchAnimations
      write SetUseTouchAnimations default True;
    /// Élément changé par l'utilisateur (pas par code)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- PipsPager
  TWUIPipsPagerButtonVisibility = (pbVisible, pbVisibleOnPointerOver, pbCollapsed);

  /// Points de pagination (PipsPager). Avec FlipView, NumberOfPages suit le
  /// nombre d'éléments et la page reste synchronisée dans les deux sens.
  TWUIPipsPager = class(TWUIControl)
  private
    FNumberOfPages: Integer;
    FSelectedPageIndex: Integer;
    FMaxVisiblePips: Integer;
    FOrientation: TWUIOrientation;
    FPreviousButtonVisibility: TWUIPipsPagerButtonVisibility;
    FNextButtonVisibility: TWUIPipsPagerButtonVisibility;
    FFlipView: TWUIFlipView;
    FOnChange: TNotifyEvent;
    function GetNumberOfPages: Integer;
    procedure SetNumberOfPages(const Value: Integer);
    function GetSelectedPageIndex: Integer;
    procedure SetSelectedPageIndex(const Value: Integer);
    procedure SetMaxVisiblePips(const Value: Integer);
    procedure SetOrientation(const Value: TWUIOrientation);
    procedure SetPreviousButtonVisibility(const Value: TWUIPipsPagerButtonVisibility);
    procedure SetNextButtonVisibility(const Value: TWUIPipsPagerButtonVisibility);
    procedure SetFlipView(const Value: TWUIFlipView);
    procedure ApplyPageCount;
    procedure ApplySelection;
    function IsNumberOfPagesStored: Boolean;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Appelé par le FlipView relié (éléments ou sélection changés)
    procedure FlipViewChanged;
  published
    /// FlipView piloté : nombre de pages et page affichée synchronisés
    property FlipView: TWUIFlipView read FFlipView write SetFlipView;
    property MaxVisiblePips: Integer read FMaxVisiblePips write SetMaxVisiblePips default 5;
    property NextButtonVisibility: TWUIPipsPagerButtonVisibility read FNextButtonVisibility
      write SetNextButtonVisibility default pbCollapsed;
    /// Nombre de pages (ignoré si FlipView est renseigné)
    property NumberOfPages: Integer read GetNumberOfPages write SetNumberOfPages stored IsNumberOfPagesStored;
    property Orientation: TWUIOrientation read FOrientation write SetOrientation default orHorizontal;
    property PreviousButtonVisibility: TWUIPipsPagerButtonVisibility read FPreviousButtonVisibility
      write SetPreviousButtonVisibility default pbCollapsed;
    property SelectedPageIndex: Integer read GetSelectedPageIndex write SetSelectedPageIndex default 0;
    /// Page changée par l'utilisateur (pas par code)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  System.Win.WinRT,
  Vcl.Forms,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.Media,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop,
  WinUI.Xaml.Lang;

const
  // textes de l'aperçu de conception (EN/FR/DE/JA)
  sPageFmt: TXamlText = (EN: 'Page %d'; FR: 'Page %d'; DE: 'Seite %d'; JA: 'ページ %d');
  sFlipViewEmpty: TXamlText = (
    EN: 'Right-click > "New page", or Images';
    FR: 'Clic droit > "Nouvelle page", ou Images';
    DE: 'Rechtsklick > "Neue Seite", oder Images';
    JA: '右クリック > "新しいページ"、または Images');

type
  TPipsChangedHandler = class(TWUIProcHandler,
    TypedEventHandler_2__IPipsPager__IPipsPagerSelectedIndexChangedEventArgs)
  public
    procedure Invoke(sender: IPipsPager; args: IPipsPagerSelectedIndexChangedEventArgs); safecall;
  end;

procedure TPipsChangedHandler.Invoke(sender: IPipsPager; args: IPipsPagerSelectedIndexChangedEventArgs);
begin
  Fire;
end;

// Flèche de navigation dessinée au designer (bouton natif du FlipView)
procedure PaintFlipArrow(Ctl: TWUIControl; C: Vcl.Graphics.TCanvas; R: TRect; Next: Boolean);
var
  B: TRect;
  W, H: Integer;
begin
  W := MulDiv(16, Ctl.CurrentPPI, 96);
  H := MulDiv(38, Ctl.CurrentPPI, 96);
  if Next then
    B := Rect(R.Right - W - 4, (R.Top + R.Bottom - H) div 2, R.Right - 4, (R.Top + R.Bottom + H) div 2)
  else
    B := Rect(R.Left + 4, (R.Top + R.Bottom - H) div 2, R.Left + W + 4, (R.Top + R.Bottom + H) div 2);
  C.Brush.Style := bsSolid;
  C.Brush.Color := clWhite;
  C.Pen.Color := clFluentStroke;
  C.RoundRect(B.Left, B.Top, B.Right, B.Bottom, 6, 6);
  C.Brush.Style := bsClear;
  C.Font.Name := 'Segoe Fluent Icons';
  C.Font.Height := -MulDiv(8, Ctl.CurrentPPI, 96);
  C.Font.Color := clFluentTextSec;
  C.Font.Style := [];
  DrawText(C.Handle, PChar(IfThen(Next, #$EDDA, #$EDD9)), 1, B, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  C.Brush.Style := bsSolid;
end;

{ TWUIFlipViewPage }

constructor TWUIFlipViewPage.Create(AOwner: TComponent);
begin
  inherited;
  Align := alClient;
end;

destructor TWUIFlipViewPage.Destroy;
begin
  if FFlipView <> nil then
    FFlipView.RemovePage(Self);
  inherited;
end;

function TWUIFlipViewPage.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIFlipViewPage.IsXamlControl: Boolean;
begin
  Result := False;
end;

function TWUIFlipViewPage.HostName: string;
begin
  Result := XamlName;
end;

// Élément du FlipView : une Grid qui remplit l'élément (FlipViewItem)
procedure TWUIFlipViewPage.BuildXaml(SB: TStringBuilder; Standalone: Boolean);
begin
  SB.Append('<Grid');
  var AttrStart := SB.Length;
  if Standalone then
    SB.Append(' ').Append(WUI_XMLNS);
  Attr(SB, 'x:Name', XamlName);
  Attr(SB, 'Background', 'Transparent');
  // attributs et contenu communs (ToolTip, Visible, StyleKey, couleurs, Motion,
  // ContextFlyout du PopupMenu) ; pas de placement : la page remplit l'élément
  WriteCommonAttributes(SB, AttrStart);
  SB.Append('>');
  WriteCommonContent(SB);
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

procedure TWUIFlipViewPage.SetParent(AParent: TWinControl);
begin
  if (AParent <> Parent) and (FFlipView <> nil) then
  begin
    FFlipView.RemovePage(Self);
    FFlipView := nil;
  end;
  inherited;
  if (AParent is TWUIFlipView) and (FFlipView = nil) then
  begin
    FFlipView := TWUIFlipView(AParent);
    FFlipView.InsertPage(Self);
  end;
end;

procedure TWUIFlipViewPage.SetFlipView(const Value: TWUIFlipView);
begin
  Parent := Value;
end;

function TWUIFlipViewPage.GetPageIndex: Integer;
begin
  if FFlipView <> nil then
    Result := FFlipView.FPages.IndexOf(Self)
  else
    Result := -1;
end;

procedure TWUIFlipViewPage.SetPageIndex(const Value: Integer);
begin
  if FFlipView <> nil then
    FFlipView.MovePage(Self, Value);
end;

procedure TWUIFlipViewPage.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  C.Brush.Color := clFluentFillAlt;
  C.FillRect(R);
  if ControlCount = 0 then
    PaintPlaceholder(C, R, Format(XT(sPageFmt), [PageIndex + 1]));
  // flèches natives, au-dessus du contenu de la page
  if (FFlipView <> nil) and (FFlipView.ItemCount > 1) then
  begin
    if PageIndex > 0 then
      PaintFlipArrow(Self, C, R, False);
    if PageIndex < FFlipView.ItemCount - 1 then
      PaintFlipArrow(Self, C, R, True);
  end;
end;

{ TWUIFlipView }

constructor TWUIFlipView.Create(AOwner: TComponent);
begin
  inherited;
  // comme un TPageControl : on dépose les contrôles sur les pages
  ControlStyle := ControlStyle - [csAcceptsControls];
  FPages := TList<TWUIFlipViewPage>.Create;
  FPagers := TList<TWUIPipsPager>.Create;
  FImages := TStringList.Create;
  TStringList(FImages).OnChange := ImagesChanged;
  FStretch := isUniform;
  FUseTouchAnimations := True;
  SetBounds(0, 0, 400, 270);
end;

destructor TWUIFlipView.Destroy;
begin
  for var P in FPages do
    P.FFlipView := nil;
  for var Pg in FPagers do
    Pg.FFlipView := nil;
  FreeAndNil(FPages);
  FreeAndNil(FPagers);
  FreeAndNil(FImages);
  FreeAndNil(FDesignPic);
  inherited;
end;

function TWUIFlipView.GetPage(Index: Integer): TWUIFlipViewPage;
begin
  Result := FPages[Index];
end;

function TWUIFlipView.GetPageCount: Integer;
begin
  Result := FPages.Count;
end;

function TWUIFlipView.GetItemCount: Integer;
begin
  Result := FPages.Count + FImages.Count;
end;

function TWUIFlipView.XamlTag: string;
begin
  Result := 'FlipView';
end;

// Pas de panneau hôte : les pages sont des éléments du FlipView
function TWUIFlipView.HostName: string;
begin
  Result := XamlName + '__pages';
end;

procedure TWUIFlipView.WriteXamlAttributes(SB: TStringBuilder);
begin
  if not FUseTouchAnimations then
    AttrBool(SB, 'UseTouchAnimationsForAllNavigation', False);
end;

procedure TWUIFlipView.WriteXamlContent(SB: TStringBuilder);
begin
  for var P in FPages do
    P.BuildXaml(SB);
  // la source des images est posée après le chargement (fichiers lus en mémoire)
  for var I := 0 to FImages.Count - 1 do
    SB.Append('<Image x:Name="').Append(XamlName).Append('__img').Append(I)
      .Append('" Stretch="').Append(WUIStretchNames[FStretch]).Append('"/>');
end;

procedure TWUIFlipView.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
begin
  inherited;
  if Peer = nil then
    Exit;
  for var P in FPages do
    P.AttachPeer(Scope);
end;

procedure TWUIFlipView.ApplyImageSources;
var
  Img: IInspectable;
begin
  for var I := 0 to FImages.Count - 1 do
  begin
    Img := Element.FindName(TWindowsString(XamlName + '__img' + IntToStr(I)));
    if Img <> nil then
      (Img as IImage).Source := WUIImageSourceFromSource(Trim(FImages[I])) as IImageSource;
  end;
end;

procedure TWUIFlipView.PeerCreated;
begin
  ApplyImageSources;
  // l'index est posé après les éléments (un SelectedIndex XAML serait lu avant eux)
  if (FSelectedIndex >= 0) and (FSelectedIndex < ItemCount) then
    (Peer as Primitives_ISelector).SelectedIndex := FSelectedIndex;
  (Peer as Primitives_ISelector).add_SelectionChanged(TWUISelectionChangedHandler.Create(
    procedure
    begin
      if IsUserChange then
        SelectionChangedLive;
    end, Alive));
end;

procedure TWUIFlipView.SelectionChangedLive;
var
  I: Integer;
begin
  I := (Peer as Primitives_ISelector).SelectedIndex;
  if I = FSelectedIndex then
    Exit;
  FSelectedIndex := I;
  for var Pg in FPagers do
    Pg.FlipViewChanged;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUIFlipView.SavePeerState;
begin
  FSelectedIndex := GetSelectedIndex;
end;

function TWUIFlipView.GetSelectedIndex: Integer;
begin
  if IsLive then
    Result := (Peer as Primitives_ISelector).SelectedIndex
  else
    Result := FSelectedIndex;
end;

procedure TWUIFlipView.SetSelectedIndex(const Value: Integer);
begin
  if csLoading in ComponentState then
  begin
    FSelectedIndex := Value;
    Exit;
  end;
  FSelectedIndex := EnsureRange(Value, -1, ItemCount - 1);
  if IsLive then
  begin
    CodeChange(
      procedure
      begin
        (Peer as Primitives_ISelector).SelectedIndex := FSelectedIndex;
      end);
    // changement par code : pas d'OnChange (réservé à l'utilisateur)
    for var Pg in FPagers do
      Pg.FlipViewChanged;
  end
  else
  begin
    ShowSelectedPage;
    for var Pg in FPagers do
      Pg.FlipViewChanged;
    Invalidate;
  end;
end;

procedure TWUIFlipView.SelectNext;
begin
  if SelectedIndex < ItemCount - 1 then
    SelectedIndex := SelectedIndex + 1;
end;

procedure TWUIFlipView.SelectPrevious;
begin
  if SelectedIndex > 0 then
    SelectedIndex := SelectedIndex - 1;
end;

procedure TWUIFlipView.SetImages(const Value: TStrings);
begin
  FImages.Assign(Value);
end;

// Les éléments ne se décrivent que par le XAML : le FlipView est recréé
procedure TWUIFlipView.ItemsChanged;
begin
  if csLoading in ComponentState then
    Exit;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
  for var Pg in FPagers do
    Pg.FlipViewChanged;
end;

procedure TWUIFlipView.ImagesChanged(Sender: TObject);
begin
  FreeAndNil(FDesignPic);
  FDesignPicSource := '';
  ItemsChanged;
end;

procedure TWUIFlipView.SetStretch(const Value: TWUIImageStretch);
var
  Img: IInspectable;
begin
  FStretch := Value;
  if IsLive then
  begin
    for var I := 0 to FImages.Count - 1 do
    begin
      Img := Element.FindName(TWindowsString(XamlName + '__img' + IntToStr(I)));
      if Img <> nil then
        (Img as IImage).Stretch_ := Winapi.Microsoft.UI.Xaml.Media.Stretch(Ord(Value));
    end;
  end
  else
    Invalidate;
end;

procedure TWUIFlipView.SetUseTouchAnimations(const Value: Boolean);
begin
  FUseTouchAnimations := Value;
  if IsLive then
    (Peer as IFlipView).UseTouchAnimationsForAllNavigation := Value;
end;

procedure TWUIFlipView.InsertPage(Page: TWUIFlipViewPage);
begin
  FPages.Add(Page);
  if csLoading in ComponentState then
    Exit;
  ShowSelectedPage;
  ItemsChanged;
end;

procedure TWUIFlipView.RemovePage(Page: TWUIFlipViewPage);
begin
  if (FPages = nil) or (FPages.IndexOf(Page) < 0) then
    Exit;
  FPages.Remove(Page);
  if csDestroying in ComponentState then
    Exit;
  ShowSelectedPage;
  ItemsChanged;
end;

procedure TWUIFlipView.MovePage(Page: TWUIFlipViewPage; NewIndex: Integer);
var
  Old: Integer;
begin
  Old := FPages.IndexOf(Page);
  NewIndex := EnsureRange(NewIndex, 0, FPages.Count - 1);
  if (Old < 0) or (Old = NewIndex) then
    Exit;
  FPages.Move(Old, NewIndex);
  ItemsChanged;
end;

// DFM : pages enregistrées dans leur ordre (et non dans l'ordre Z)
procedure TWUIFlipView.GetChildren(Proc: TGetChildProc; Root: TComponent);
begin
  for var P in FPages do
    if P.Owner = Root then
      Proc(P);
end;

procedure TWUIFlipView.Loaded;
begin
  inherited;
  ShowSelectedPage;
end;

// Au designer : la page affichée passe au premier plan
procedure TWUIFlipView.ShowSelectedPage;
begin
  if (csLoading in ComponentState) or IsLive then
    Exit;
  if (FSelectedIndex >= 0) and (FSelectedIndex < FPages.Count) then
  begin
    var P := FPages[FSelectedIndex];
    // seulement si elle n'est pas déjà devant : BringToFront (SetWindowPos sans
    // SWP_NOACTIVATE) vole le focus de l'inspecteur d'objets
    if (P.Parent <> nil) and (P.Parent.Controls[P.Parent.ControlCount - 1] <> P) then
      P.BringToFront;
  end;
end;

procedure TWUIFlipView.ShowControl(AControl: Vcl.Controls.TControl);
begin
  if (AControl is TWUIFlipViewPage) and (TWUIFlipViewPage(AControl).FlipView = Self) then
    SelectedIndex := TWUIFlipViewPage(AControl).PageIndex;
  inherited;
end;

// Chaque page occupe tout le FlipView
function TWUIFlipView.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
begin
  Result := True;
  if Assigned(WUILayoutChildrenProc) then
    for var P in FPages do
      WUILayoutChildrenProc(P, AClient, P.DesignClientSize, APPI);
end;

procedure TWUIFlipView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Src: string;
  Idx: Integer;
begin
  PaintBox(C, R, clFluentFillAlt, clFluentStroke, 4);
  // sans page au premier plan : l'image affichée (ou la première)
  Idx := FSelectedIndex - FPages.Count;
  if (Idx < 0) or (Idx >= FImages.Count) then
    Idx := 0;
  if FImages.Count > 0 then
  begin
    Src := Trim(FImages[Idx]);
    if (FDesignPic = nil) or (FDesignPicSource <> Src) then
    begin
      FDesignPicSource := Src;
      WUILoadDesignSource(FDesignPic, Src);
    end;
    if FDesignPic <> nil then
    begin
      SaveDC(C.Handle);
      try
        IntersectClipRect(C.Handle, R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom - 1);
        C.StretchDraw(WUIStretchRect(R, Sc(FDesignPic.Width), Sc(FDesignPic.Height), FStretch),
          FDesignPic.Graphic);
      finally
        RestoreDC(C.Handle, -1);
      end;
    end
    else
    begin
      PaintGlyph(C, R, #$EB9F, clFluentTextSec, 32);
      PaintText(C, Rect(R.Left + Sc(8), R.Bottom - Sc(32), R.Right - Sc(8), R.Bottom - Sc(8)),
        Format('%d image(s) : %s', [FImages.Count, ExtractFileName(ReplaceStr(Src, '/', '\'))]),
        clFluentTextSec, 12, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    end;
  end
  else if (FPages.Count = 0) and (csDesigning in ComponentState) then
    PaintPlaceholder(C, R, XT(sFlipViewEmpty), 14);
  if ItemCount > 1 then
  begin
    PaintFlipArrow(Self, C, R, False);
    PaintFlipArrow(Self, C, R, True);
  end;
end;

{ TWUIPipsPager }

const
  PipsButtonNames: array[TWUIPipsPagerButtonVisibility] of string = ('Visible', 'VisibleOnPointerOver', 'Collapsed');
  PipsOrientations: array[TWUIOrientation] of string = ('Vertical', 'Horizontal');

constructor TWUIPipsPager.Create(AOwner: TComponent);
begin
  inherited;
  FNumberOfPages := 5;
  FMaxVisiblePips := 5;
  FOrientation := orHorizontal;
  FPreviousButtonVisibility := pbCollapsed;
  FNextButtonVisibility := pbCollapsed;
  SetBounds(0, 0, 120, 24);
end;

destructor TWUIPipsPager.Destroy;
begin
  SetFlipView(nil);
  inherited;
end;

function TWUIPipsPager.XamlTag: string;
begin
  Result := 'PipsPager';
end;

procedure TWUIPipsPager.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'NumberOfPages', IntToStr(NumberOfPages));
  if FMaxVisiblePips <> 5 then
    Attr(SB, 'MaxVisiblePips', IntToStr(FMaxVisiblePips));
  if FOrientation <> orHorizontal then
    Attr(SB, 'Orientation', PipsOrientations[FOrientation]);
  if FPreviousButtonVisibility <> pbCollapsed then
    Attr(SB, 'PreviousButtonVisibility', PipsButtonNames[FPreviousButtonVisibility]);
  if FNextButtonVisibility <> pbCollapsed then
    Attr(SB, 'NextButtonVisibility', PipsButtonNames[FNextButtonVisibility]);
end;

procedure TWUIPipsPager.PeerCreated;
begin
  if FFlipView <> nil then
    FSelectedPageIndex := Max(FFlipView.SelectedIndex, 0);
  ApplySelection;
  (Peer as IPipsPager).add_SelectedIndexChanged(TPipsChangedHandler.Create(
    procedure
    var
      I: Integer;
    begin
      if not IsUserChange then
        Exit;
      I := (Peer as IPipsPager).SelectedPageIndex;
      if I = FSelectedPageIndex then
        Exit;
      FSelectedPageIndex := I;
      // clic de l'utilisateur sur un point : c'est aussi un changement
      // utilisateur pour le FlipView relié
      if (FFlipView <> nil) and (FFlipView.SelectedIndex <> I) then
      begin
        FFlipView.SelectedIndex := I;
        if Assigned(FFlipView.FOnChange) then
          FFlipView.FOnChange(FFlipView);
      end;
      if Assigned(FOnChange) then
        FOnChange(Self);
    end, Alive));
end;

procedure TWUIPipsPager.SavePeerState;
begin
  FSelectedPageIndex := GetSelectedPageIndex;
end;

procedure TWUIPipsPager.ApplySelection;
begin
  if not IsLive then
    Exit;
  CodeChange(
    procedure
    begin
      (Peer as IPipsPager).SelectedPageIndex := FSelectedPageIndex;
    end);
end;

procedure TWUIPipsPager.ApplyPageCount;
begin
  if not IsLive then
    Exit;
  CodeChange(
    procedure
    begin
      (Peer as IPipsPager).NumberOfPages := NumberOfPages;
    end);
end;

function TWUIPipsPager.GetNumberOfPages: Integer;
begin
  if FFlipView <> nil then
    Result := FFlipView.ItemCount
  else
    Result := FNumberOfPages;
end;

procedure TWUIPipsPager.SetNumberOfPages(const Value: Integer);
begin
  FNumberOfPages := Max(Value, 0);
  if IsLive then
    ApplyPageCount
  else
    Invalidate;
end;

function TWUIPipsPager.IsNumberOfPagesStored: Boolean;
begin
  Result := (FFlipView = nil) and (FNumberOfPages <> 5);
end;

function TWUIPipsPager.GetSelectedPageIndex: Integer;
begin
  if IsLive then
    Result := (Peer as IPipsPager).SelectedPageIndex
  else
    Result := FSelectedPageIndex;
end;

procedure TWUIPipsPager.SetSelectedPageIndex(const Value: Integer);
begin
  FSelectedPageIndex := Max(Value, 0);
  if csLoading in ComponentState then
    Exit;
  if IsLive then
  begin
    ApplySelection;
    // changement par code : pas d'OnChange (réservé à l'utilisateur)
    if (FFlipView <> nil) and (FFlipView.SelectedIndex <> FSelectedPageIndex) then
      FFlipView.SelectedIndex := FSelectedPageIndex;
  end
  else
    Invalidate;
end;

procedure TWUIPipsPager.SetMaxVisiblePips(const Value: Integer);
begin
  FMaxVisiblePips := Max(Value, 1);
  if IsLive then
    (Peer as IPipsPager).MaxVisiblePips := FMaxVisiblePips
  else
    Invalidate;
end;

procedure TWUIPipsPager.SetOrientation(const Value: TWUIOrientation);
const
  Orients: array[TWUIOrientation] of Winapi.Microsoft.UI.Xaml.ControlsRT.Orientation =
    (Winapi.Microsoft.UI.Xaml.ControlsRT.Orientation.Vertical, Winapi.Microsoft.UI.Xaml.ControlsRT.Orientation.Horizontal);
begin
  FOrientation := Value;
  if IsLive then
    (Peer as IPipsPager).Orientation_ := Orients[Value]
  else
    Invalidate;
end;

procedure TWUIPipsPager.SetPreviousButtonVisibility(const Value: TWUIPipsPagerButtonVisibility);
begin
  FPreviousButtonVisibility := Value;
  if IsLive then
    (Peer as IPipsPager).PreviousButtonVisibility := PipsPagerButtonVisibility(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIPipsPager.SetNextButtonVisibility(const Value: TWUIPipsPagerButtonVisibility);
begin
  FNextButtonVisibility := Value;
  if IsLive then
    (Peer as IPipsPager).NextButtonVisibility := PipsPagerButtonVisibility(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIPipsPager.SetFlipView(const Value: TWUIFlipView);
begin
  if Value = FFlipView then
    Exit;
  if FFlipView <> nil then
  begin
    if FFlipView.FPagers <> nil then
      FFlipView.FPagers.Remove(Self);
    FFlipView.RemoveFreeNotification(Self);
  end;
  FFlipView := Value;
  if FFlipView <> nil then
  begin
    FFlipView.FPagers.Add(Self);
    FFlipView.FreeNotification(Self);
    FlipViewChanged;
  end
  else
    Invalidate;
end;

procedure TWUIPipsPager.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FFlipView) then
    FFlipView := nil;
end;

procedure TWUIPipsPager.FlipViewChanged;
begin
  if FFlipView = nil then
    Exit;
  FSelectedPageIndex := Max(FFlipView.SelectedIndex, 0);
  if IsLive then
  begin
    ApplyPageCount;
    ApplySelection;
  end
  else
    Invalidate;
end;

procedure TWUIPipsPager.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  N, Sel, First, Pip, Step, X, Y: Integer;
  Horz: Boolean;
  Body: TRect;
begin
  N := Min(NumberOfPages, FMaxVisiblePips);
  Sel := EnsureRange(FSelectedPageIndex, 0, Max(NumberOfPages - 1, 0));
  // fenêtre de points visibles autour de la page choisie
  First := EnsureRange(Sel - FMaxVisiblePips div 2, 0, Max(NumberOfPages - N, 0));
  Horz := FOrientation = orHorizontal;
  Step := Sc(12);
  Body := R;
  if Horz then
  begin
    if FPreviousButtonVisibility = pbVisible then
    begin
      PaintGlyph(C, Rect(R.Left, R.Top, R.Left + Sc(24), R.Bottom), #$EDD9, clFluentTextSec, 8);
      Inc(Body.Left, Sc(24));
    end;
    if FNextButtonVisibility = pbVisible then
      PaintGlyph(C, Rect(Body.Left + N * Step, R.Top, Body.Left + N * Step + Sc(24), R.Bottom), #$EDDA,
        clFluentTextSec, 8);
  end
  else
  begin
    if FPreviousButtonVisibility = pbVisible then
    begin
      PaintGlyph(C, Rect(R.Left, R.Top, R.Right, R.Top + Sc(24)), #$EDDB, clFluentTextSec, 8);
      Inc(Body.Top, Sc(24));
    end;
    if FNextButtonVisibility = pbVisible then
      PaintGlyph(C, Rect(R.Left, Body.Top + N * Step, R.Right, Body.Top + N * Step + Sc(24)), #$EDDC,
        clFluentTextSec, 8);
  end;
  C.Pen.Style := psClear;
  for var I := 0 to N - 1 do
  begin
    Pip := First + I;
    if Horz then
    begin
      X := Body.Left + I * Step + Step div 2;
      Y := (R.Top + R.Bottom) div 2;
    end
    else
    begin
      X := (R.Left + R.Right) div 2;
      Y := Body.Top + I * Step + Step div 2;
    end;
    if Pip = Sel then
    begin
      C.Brush.Color := clFluentTextSec;
      C.Ellipse(X - Sc(3), Y - Sc(3), X + Sc(4), Y + Sc(4));
    end
    else
    begin
      C.Brush.Color := clFluentStrokeStr;
      C.Ellipse(X - Sc(2), Y - Sc(2), X + Sc(2), Y + Sc(2));
    end;
  end;
  C.Pen.Style := psSolid;
end;

end.
