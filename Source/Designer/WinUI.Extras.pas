{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles natifs complémentaires :                  }
{   Expander, RadioButtons, Image, PersonPicture,       }
{   InfoBadge, BreadcrumbBar                            }
{                                                       }
{*******************************************************}

unit WinUI.Extras;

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
  WinUI.Controls;

type
  TWUIIndexEvent = procedure(Sender: TObject; Index: Integer) of object;

  // ---------------------------------------------------------------- Expander
  /// Zone repliable (Expander) : un en-tête (Caption) et des contrôles enfants.
  /// La hauteur suit l'état replié / déplié : avec Align = alTop, les contrôles
  /// suivants remontent quand l'Expander se replie.
  TWUIExpander = class(TWUICustomContainer)
  private
    FExpanded: Boolean;
    FOnExpand: TNotifyEvent;
    FOnCollapse: TNotifyEvent;
    function GetExpanded: Boolean;
    procedure SetExpanded(const Value: Boolean);
    function ContentHeight: Single;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure CaptionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure AdjustClientRect(var Rect: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function LiveAutoHeight: Boolean; override;
    function DesignContentOffset: TPointF; override;
    function DesignClientSize: TSizeF; override;
    function LiveClientSize(const AOuter: TSizeF): TSizeF; override;
    function DesignChildBackColor: TColor; override;
  published
    property Caption;
    property Expanded: Boolean read GetExpanded write SetExpanded default True;
    property Padding;
    /// L'utilisateur déplie la zone (avant l'animation)
    property OnExpand: TNotifyEvent read FOnExpand write FOnExpand;
    /// L'utilisateur a replié la zone
    property OnCollapse: TNotifyEvent read FOnCollapse write FOnCollapse;
  end;

  // ---------------------------------------------------------------- RadioButtons
  /// Groupe de boutons radio (RadioButtons), comme un TRadioGroup
  TWUIRadioButtons = class(TWUICustomList)
  private
    FHeader: string;
    FColumns: Integer;
    FOnChange: TNotifyEvent;
    procedure SetHeader(const Value: string);
    procedure SetColumns(const Value: Integer);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure SelectionChanged; override;
    function PeerItems: IInspectable; override;
    function PeerSelectedIndex: Integer; override;
    procedure SetPeerSelectedIndex(Value: Integer); override;
    procedure HookPeerSelection(const AProc: TProc); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Nombre de colonnes (MaxColumns), comme TRadioGroup.Columns
    property Columns: Integer read FColumns write SetColumns default 1;
    property Header: string read FHeader write SetHeader;
    /// Choix modifié par l'utilisateur (ItemIndex := … ne le déclenche pas)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- Image
  TWUIImageStretch = (isNone, isFill, isUniform, isUniformToFill);
  /// Rendu de la miniature d'un fichier (ThumbnailMode de Windows)
  TWUIThumbnailMode = (tmPicturesView, tmVideosView, tmMusicView, tmDocumentsView, tmListView, tmSingleItem);

  /// Image : Picture (enregistrée dans le DFM, comme TImage) ou Source (fichier,
  /// relatif au dossier de l'exe, ou adresse http/https)
  TWUIImage = class(TWUIControl)
  private
    FPicture: TPicture;
    FSource: string;
    FStretch: TWUIImageStretch;
    FDesignSource: TPicture;   // aperçu designer de Source
    procedure SetPicture(const Value: TPicture);
    procedure SetSource(const Value: string);
    procedure SetStretch(const Value: TWUIImageStretch);
    procedure PictureChanged(Sender: TObject);
    procedure ApplySource;
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Affiche la miniature Windows d'un fichier (photo, vidéo, pochette, icône de
    /// document), de ASize pixels ; False si le fichier n'en a pas dans ce mode.
    /// Fenêtre affichée seulement ; attend la réponse (boucle de messages active).
    function LoadThumbnail(const AFileName: string; ASize: Integer = 256;
      AMode: TWUIThumbnailMode = tmSingleItem): Boolean;
  published
    property Picture: TPicture read FPicture write SetPicture;
    property Source: string read FSource write SetSource;
    property Stretch: TWUIImageStretch read FStretch write SetStretch default isUniform;
  end;

  // ---------------------------------------------------------------- PersonPicture
  /// Avatar (PersonPicture) : photo, sinon initiales tirées de DisplayName
  TWUIPersonPicture = class(TWUIControl)
  private
    FDisplayName: string;
    FInitials: string;
    FPicture: TPicture;
    FSource: string;
    FBadgeNumber: Integer;
    FBadgeGlyph: string;
    FIsGroup: Boolean;
    procedure SetDisplayName(const Value: string);
    procedure SetInitials(const Value: string);
    procedure SetPicture(const Value: TPicture);
    procedure SetSource(const Value: string);
    procedure SetBadgeNumber(const Value: Integer);
    procedure SetBadgeGlyph(const Value: string);
    procedure SetIsGroup(const Value: Boolean);
    procedure PictureChanged(Sender: TObject);
    procedure ApplyPicture;
    function ShownInitials: string;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    /// Glyphe affiché dans la pastille (nom de symbole ou code hexa)
    property BadgeGlyph: string read FBadgeGlyph write SetBadgeGlyph;
    /// Nombre affiché dans la pastille (0 = pas de pastille)
    property BadgeNumber: Integer read FBadgeNumber write SetBadgeNumber default 0;
    property DisplayName: string read FDisplayName write SetDisplayName;
    /// Initiales imposées (sinon calculées depuis DisplayName)
    property Initials: string read FInitials write SetInitials;
    /// Icône de groupe au lieu d'une personne
    property IsGroup: Boolean read FIsGroup write SetIsGroup default False;
    property Picture: TPicture read FPicture write SetPicture;
    property Source: string read FSource write SetSource;
  end;

  // ---------------------------------------------------------------- InfoBadge
  TWUIBadgeKind = (bkValue, bkIcon, bkDot);
  TWUIBadgeSeverity = (bsAttention, bsInformational, bsSuccess, bsCritical);

  /// Pastille de notification (InfoBadge) : nombre, icône ou point
  TWUIInfoBadge = class(TWUIControl)
  private
    FValue: Integer;
    FKind: TWUIBadgeKind;
    FSeverity: TWUIBadgeSeverity;
    FGlyph: string;
    procedure SetValue(const Value: Integer);
    procedure SetKind(const Value: TWUIBadgeKind);
    procedure SetSeverity(const Value: TWUIBadgeSeverity);
    procedure SetGlyph(const Value: string);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Icône de la pastille bkIcon (vide : icône standard de la sévérité)
    property Glyph: string read FGlyph write SetGlyph;
    property Kind: TWUIBadgeKind read FKind write SetKind default bkValue;
    property Severity: TWUIBadgeSeverity read FSeverity write SetSeverity default bsAttention;
    property Value: Integer read FValue write SetValue default 0;
  end;

  // ---------------------------------------------------------------- BreadcrumbBar
  /// Fil d'Ariane (BreadcrumbBar) : le dernier élément est l'emplacement courant
  TWUIBreadcrumbBar = class(TWUIControl)
  private
    FItems: TStrings;
    FSource: IInspectable;       // ItemsSource : collection observable WinUI
    FSourceOwner: IInspectable;  // ItemsControl propriétaire (gardé vivant)
    FOnItemClick: TWUIIndexEvent;
    procedure SetItems(const Value: TStrings);
    procedure ItemsChanged(Sender: TObject);
    procedure FillSource;
  protected
    function XamlTag: string; override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property Items: TStrings read FItems write SetItems;
    /// Clic sur un élément (Index dans Items). Le contrôle ne tronque pas la
    /// liste lui-même : à l'application de le faire si elle le souhaite.
    property OnItemClick: TWUIIndexEvent read FOnItemClick write FOnItemClick;
  end;

  // ---------------------------------------------------------------- TitleBar
  /// Barre de titre WinUI (contrôle natif TitleBar). Posée en haut d'une fiche
  /// WinUI, elle remplace la barre de titre système : titre, sous-titre, icône,
  /// boutons Retour et volet ; les boutons réduire / agrandir / fermer restent
  /// ceux de Windows.
  /// Contrôles posés dedans : zones natives de la TitleBar selon leur Align
  /// (alLeft : LeftHeader, alRight : RightHeader, sinon Content au centre).
  TWUITitleBar = class(TWUIControl)
  private
    FTitle: string;
    FSubtitle: string;
    FGlyph: string;
    FShowIcon: Boolean;
    FShowBackButton: Boolean;
    FBackEnabled: Boolean;
    FShowPaneToggle: Boolean;
    FOnBackRequested: TNotifyEvent;
    FOnPaneToggleRequested: TNotifyEvent;
    function ShownTitle: string;
    procedure ApplyIcon;
    procedure SetTitle(const Value: string);
    procedure SetSubtitle(const Value: string);
    procedure SetGlyph(const Value: string);
    procedure SetShowIcon(const Value: Boolean);
    procedure SetShowBackButton(const Value: Boolean);
    procedure SetBackEnabled(const Value: Boolean);
    procedure SetShowPaneToggle(const Value: Boolean);
    function SlotChildren(ASlot: Integer): TArray<TWUIControl>;
    function SlotOf(C: TWUIControl): Integer;
    procedure ArrangeSlotChildren;
    function LeftButtonsWidth: Integer;
  private
    FPresDroite: IInspectable;  // présentateur natif de la zone de droite (PART_RightHeaderPresenter)
    FPassNatif: TArray<TRect>;   // passthrough déclaré par le TitleBar natif
    FPassEcrit: TArray<TRect>;   // passthrough posé par AjustePassage
    FPassPose: Boolean;          // FPassEcrit posé (sinon : zones natives en place)
    procedure AjusteReserveDroite;
    procedure AjustePassage;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure AdjustClientRect(var Rect: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function IsWindowTitleBar: Boolean; override;
    procedure WindowCaptionChanged; override;
    procedure CaptureDesign; override;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); override;
    procedure DetachPeer; override;
    procedure ChildHitTestChanged; override;
  published
    property Align default alTop;
    /// Bouton Retour actif
    property BackEnabled: Boolean read FBackEnabled write SetBackEnabled default True;
    /// Icône (nom de symbole ou code hexa) ; vide : icône de l'application
    property Glyph: string read FGlyph write SetGlyph;
    /// False : pas d'icône native (16 px) ; une image plus grande peut être posée
    /// à gauche (contrôle alLeft, zone LeftHeader)
    property ShowIcon: Boolean read FShowIcon write SetShowIcon default True;
    property ShowBackButton: Boolean read FShowBackButton write SetShowBackButton default False;
    /// Bouton du volet (« hamburger ») : à relier à une NavigationView dans OnPaneToggleRequested
    property ShowPaneToggle: Boolean read FShowPaneToggle write SetShowPaneToggle default False;
    property Subtitle: string read FSubtitle write SetSubtitle;
    /// Titre ; vide : Caption de la fiche
    property Title: string read FTitle write SetTitle;
    property OnBackRequested: TNotifyEvent read FOnBackRequested write FOnBackRequested;
    property OnPaneToggleRequested: TNotifyEvent read FOnPaneToggleRequested write FOnPaneToggleRequested;
  end;

/// Source d'image WinUI (IImageSource) d'un fichier (relatif au dossier de l'exe)
/// ou d'une adresse http(s) ; nil si le fichier n'existe pas
function WUIImageSourceFromSource(const ASource: string): IInspectable;

/// Source d'image WinUI (IImageSource) d'un TPicture ; nil si vide
function WUIImageSourceFromPicture(APicture: TPicture): IInspectable;

/// Rectangle de dessin d'une image W x H dans R selon l'étirement (centré, comme WinUI)
function WUIStretchRect(const R: TRect; W, H: Integer; Mode: TWUIImageStretch): TRect;

/// Aperçu designer d'une Source (fichier existant uniquement) ; False si rien de chargé
function WUILoadDesignSource(var APic: TPicture; const ASource: string): Boolean;

const
  /// Valeur XAML de Stretch (Image, MediaPlayerElement, Viewbox…)
  WUIStretchNames: array[TWUIImageStretch] of string = ('None', 'Fill', 'Uniform', 'UniformToFill');

implementation

uses
  Vcl.Forms,
  System.Math,
  System.StrUtils,
  System.IOUtils,
  Winapi.ActiveX,
  System.Win.ComObj,
  Vcl.Imaging.pngimage,
  Vcl.Imaging.jpeg,
  Vcl.Imaging.GIFImg,
  System.Win.WinRT,
  Winapi.Foundation,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Storage,
  Winapi.Microsoft.UI.Xaml.Media,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop,
  WinUI.Forms;

const
  // Gabarit de l'Expander (Microsoft.UI.Xaml, thème Fluent) : en-tête de 48,
  // contenu avec une marge intérieure de 16 et une bordure de 1
  EXP_HEADER_H = 48;
  EXP_PAD = 16;
  EXP_BORDER = 1;

function CreateRandomAccessStreamOverStream(stream: IStream; options: DWORD;
  const riid: TGUID; out ppv): HRESULT; stdcall; external 'shcore.dll';

{ Sources d'image }

// Image WinUI chargée depuis un flux (PNG, JPEG, GIF, BMP, ICO…)
function StreamImageSource(AStream: TMemoryStream): IImageSource;
var
  Stm: IStream;
  RAS: Winapi.CommonTypes.IRandomAccessStream;
  BI: IInspectable;
begin
  AStream.Position := 0;
  Stm := TStreamAdapter.Create(AStream, soOwned);
  OleCheck(CreateRandomAccessStreamOverStream(Stm, 0, Winapi.CommonTypes.IRandomAccessStream, RAS));
  BI := WUILoadXaml('<BitmapImage ' + WUI_XMLNS + '/>');
  (BI as Imaging_IBitmapSource).SetSource(RAS);
  Result := BI as IImageSource;
end;

function PictureImageSource(P: TPicture): IImageSource;
var
  MS: TMemoryStream;
  B: TBitmap;
begin
  Result := nil;
  if (P = nil) or (P.Graphic = nil) or P.Graphic.Empty then
    Exit;
  MS := TMemoryStream.Create;
  try
    if (P.Graphic is TMetafile) then
    begin
      // format non lu par WIC : rendu en bitmap
      B := TBitmap.Create;
      try
        B.SetSize(P.Width, P.Height);
        B.Canvas.Draw(0, 0, P.Graphic);
        B.SaveToStream(MS);
      finally
        B.Free;
      end;
    end
    else
      P.Graphic.SaveToStream(MS);
  except
    MS.Free;
    raise;
  end;
  Result := StreamImageSource(MS);   // le flux appartient à l'adaptateur
end;

function IsWebAddress(const S: string): Boolean;
begin
  Result := StartsText('http://', S) or StartsText('https://', S);
end;

// Fichier (relatif au dossier de l'exe) ou adresse web
function SourceImageSource(const ASource: string): IImageSource;
var
  Path: string;
  MS: TMemoryStream;
begin
  Result := nil;
  if ASource = '' then
    Exit;
  if IsWebAddress(ASource) then
    Exit(WUILoadXaml('<BitmapImage ' + WUI_XMLNS +
      ' UriSource="' + WUIXmlEscape(ASource) + '"/>') as IImageSource);
  Path := ASource;
  if not TPath.IsPathRooted(Path) then
    Path := TPath.Combine(ExtractFilePath(ParamStr(0)), Path);
  if not FileExists(Path) then
    Exit;
  MS := TMemoryStream.Create;
  try
    MS.LoadFromFile(Path);
  except
    MS.Free;
    raise;
  end;
  Result := StreamImageSource(MS);
end;

// Rectangle de dessin selon le mode d'étirement (centré, comme WinUI)
function StretchRect(const R: TRect; W, H: Integer; Mode: TWUIImageStretch): TRect;
var
  K: Double;
  DW, DH: Integer;
begin
  if (W <= 0) or (H <= 0) then
    Exit(R);
  case Mode of
    isFill: Exit(R);
    isNone: K := 1;
    isUniform: K := Min(R.Width / W, R.Height / H);
  else
    K := Max(R.Width / W, R.Height / H);
  end;
  DW := Round(W * K);
  DH := Round(H * K);
  Result := Rect(R.Left + (R.Width - DW) div 2, R.Top + (R.Height - DH) div 2, 0, 0);
  Result.Right := Result.Left + DW;
  Result.Bottom := Result.Top + DH;
end;

// Aperçu designer d'une Source (fichier existant uniquement)
function LoadDesignSource(var APic: TPicture; const ASource: string): Boolean;
begin
  FreeAndNil(APic);
  Result := False;
  if (ASource = '') or IsWebAddress(ASource) or not FileExists(ASource) then
    Exit;
  APic := TPicture.Create;
  try
    APic.LoadFromFile(ASource);
    Result := True;
  except
    FreeAndNil(APic);
  end;
end;

function WUIImageSourceFromSource(const ASource: string): IInspectable;
begin
  Result := SourceImageSource(ASource);
end;

function WUIImageSourceFromPicture(APicture: TPicture): IInspectable;
begin
  Result := PictureImageSource(APicture);
end;

function WUIStretchRect(const R: TRect; W, H: Integer; Mode: TWUIImageStretch): TRect;
begin
  Result := StretchRect(R, W, H, Mode);
end;

function WUILoadDesignSource(var APic: TPicture; const ASource: string): Boolean;
begin
  Result := LoadDesignSource(APic, ASource);
end;

type
  TExpandingHandler = class(TWUIProcHandler, TypedEventHandler_2__IExpander__IExpanderExpandingEventArgs)
  public
    procedure Invoke(sender: IExpander; args: IExpanderExpandingEventArgs); safecall;
  end;

  TCollapsedHandler = class(TWUIProcHandler, TypedEventHandler_2__IExpander__IExpanderCollapsedEventArgs)
  public
    procedure Invoke(sender: IExpander; args: IExpanderCollapsedEventArgs); safecall;
  end;

  TBreadcrumbClickHandler = class(TWUIProcHandler<Integer>,
    TypedEventHandler_2__IBreadcrumbBar__IBreadcrumbBarItemClickedEventArgs)
  public
    procedure Invoke(sender: IBreadcrumbBar; args: IBreadcrumbBarItemClickedEventArgs); safecall;
  end;

procedure TExpandingHandler.Invoke(sender: IExpander; args: IExpanderExpandingEventArgs);
begin
  Fire;
end;

procedure TCollapsedHandler.Invoke(sender: IExpander; args: IExpanderCollapsedEventArgs);
begin
  Fire;
end;

procedure TBreadcrumbClickHandler.Invoke(sender: IBreadcrumbBar; args: IBreadcrumbBarItemClickedEventArgs);
begin
  Fire(args.Index);
end;

{ TWUIExpander }

constructor TWUIExpander.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csSetCaption];
  FExpanded := True;
  SetBounds(0, 0, 360, 200);
end;

function TWUIExpander.XamlTag: string;
begin
  Result := 'Expander';
end;

function TWUIExpander.LiveAutoHeight: Boolean;
begin
  Result := True;
end;

function TWUIExpander.DesignContentOffset: TPointF;
begin
  Result := PointF(EXP_BORDER + EXP_PAD, EXP_HEADER_H + EXP_PAD);
end;

function TWUIExpander.DesignClientSize: TSizeF;
begin
  Result := TSizeF.Create(Max(0, DesignRect.Width - 2 * (EXP_BORDER + EXP_PAD)), ContentHeight);
end;

// Hauteur de la zone de contenu : celle du designer (l'Expander s'adapte)
function TWUIExpander.ContentHeight: Single;
begin
  Result := Max(0, DesignRect.Height - EXP_HEADER_H - 2 * EXP_PAD - EXP_BORDER);
end;

function TWUIExpander.LiveClientSize(const AOuter: TSizeF): TSizeF;
begin
  Result := TSizeF.Create(Max(0, AOuter.Width - 2 * (EXP_BORDER + EXP_PAD)), ContentHeight);
end;

function TWUIExpander.DesignChildBackColor: TColor;
begin
  Result := clFluentFillAlt;
end;

procedure TWUIExpander.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Header', Caption);
  AttrBool(SB, 'IsExpanded', FExpanded);
  Attr(SB, 'HorizontalContentAlignment', 'Stretch');
end;

procedure TWUIExpander.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append('<Grid');
  Attr(SB, 'x:Name', HostName);
  AttrFloat(SB, 'Height', ContentHeight);
  SB.Append('>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

procedure TWUIExpander.PeerCreated;
begin
  var A := Alive;
  (Peer as IExpander).add_Expanding(TExpandingHandler.Create(
    procedure
    begin
      FExpanded := True;
      if Assigned(FOnExpand) then
        FOnExpand(Self);
    end, A));
  (Peer as IExpander).add_Collapsed(TCollapsedHandler.Create(
    procedure
    begin
      FExpanded := False;
      if Assigned(FOnCollapse) then
        FOnCollapse(Self);
    end, A));
  // la hauteur change avec l'état : les contrôles alignés suivants se recalent
  (Peer as IFrameworkElement).add_SizeChanged(TWUISizeChangedHandler.Create(
    procedure(W, H: Double)
    begin
      RequestLayout;
    end, A));
end;

procedure TWUIExpander.SavePeerState;
begin
  FExpanded := GetExpanded;
end;

function TWUIExpander.GetExpanded: Boolean;
begin
  if IsLive then
    Result := (Peer as IExpander).IsExpanded
  else
    Result := FExpanded;
end;

procedure TWUIExpander.SetExpanded(const Value: Boolean);
begin
  FExpanded := Value;
  if IsLive then
    (Peer as IExpander).IsExpanded := Value
  else
    Invalidate;
end;

procedure TWUIExpander.CaptionChanged;
begin
  (Peer as IExpander).Header := WUIBoxString(Caption);
end;

procedure TWUIExpander.AdjustClientRect(var Rect: TRect);
var
  O: TPointF;
begin
  inherited;
  O := DesignContentOffset;
  Inc(Rect.Left, Sc(Round(O.X)));
  Inc(Rect.Top, Sc(Round(O.Y)));
  Dec(Rect.Right, Sc(EXP_BORDER + EXP_PAD));
  Dec(Rect.Bottom, Sc(EXP_BORDER + EXP_PAD));
end;

procedure TWUIExpander.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  HR, CR: TRect;
begin
  HR := Rect(R.Left, R.Top, R.Right, R.Top + Sc(EXP_HEADER_H));
  CR := Rect(R.Left, HR.Bottom - Sc(4), R.Right, R.Bottom);
  // contenu (sous l'en-tête), puis en-tête par-dessus
  PaintBox(C, CR, clFluentFillAlt, clFluentStroke);
  PaintBox(C, HR, clFluentCard, clFluentStroke);
  PaintText(C, Rect(HR.Left + Sc(16), HR.Top, HR.Right - Sc(48), HR.Bottom), Caption, clFluentText);
  // chevron : haut si déplié (cliquer replie), bas si replié
  if FExpanded then
    PaintGlyph(C, Rect(HR.Right - Sc(44), HR.Top, HR.Right - Sc(12), HR.Bottom), #$E70E, clFluentText, 12)
  else
    PaintGlyph(C, Rect(HR.Right - Sc(44), HR.Top, HR.Right - Sc(12), HR.Bottom), #$E70D, clFluentText, 12);
end;

{ TWUIRadioButtons }

constructor TWUIRadioButtons.Create(AOwner: TComponent);
begin
  inherited;
  FColumns := 1;
  SetBounds(0, 0, 200, 128);
end;

function TWUIRadioButtons.XamlTag: string;
begin
  Result := 'RadioButtons';
end;

procedure TWUIRadioButtons.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FColumns > 1 then
    Attr(SB, 'MaxColumns', IntToStr(FColumns));
end;

function TWUIRadioButtons.PeerItems: IInspectable;
begin
  Result := (Peer as IRadioButtons).Items;
end;

function TWUIRadioButtons.PeerSelectedIndex: Integer;
begin
  Result := (Peer as IRadioButtons).SelectedIndex;
end;

procedure TWUIRadioButtons.SetPeerSelectedIndex(Value: Integer);
begin
  (Peer as IRadioButtons).SelectedIndex := Value;
end;

procedure TWUIRadioButtons.HookPeerSelection(const AProc: TProc);
begin
  (Peer as IRadioButtons).add_SelectionChanged(TWUISelectionChangedHandler.Create(AProc, Alive));
end;

procedure TWUIRadioButtons.SelectionChanged;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUIRadioButtons.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value, False);
end;

procedure TWUIRadioButtons.SetColumns(const Value: Integer);
begin
  FColumns := Max(1, Value);
  if IsLive then
    (Peer as IRadioButtons).MaxColumns := FColumns
  else
    Invalidate;
end;

procedure TWUIRadioButtons.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Rows, Col, Row, ColW, X, Y, D: Integer;
  Circle: TRect;
begin
  PaintHeader(C, R, FHeader);
  if Items.Count = 0 then
    Exit;
  Rows := (Items.Count + FColumns - 1) div FColumns;
  ColW := R.Width div FColumns;
  D := Sc(20);
  for var I := 0 to Items.Count - 1 do
  begin
    // RadioButtons remplit colonne par colonne
    Col := I div Rows;
    Row := I mod Rows;
    X := R.Left + Col * ColW;
    Y := R.Top + Row * Sc(40);
    Circle := Rect(X, Y + (Sc(40) - D) div 2, X + D, Y + (Sc(40) - D) div 2 + D);
    C.Pen.Width := 1;
    if I = ItemIndex then
    begin
      C.Brush.Style := bsSolid;
      C.Brush.Color := clFluentAccent;
      C.Pen.Color := clFluentAccent;
      C.Ellipse(Circle);
      InflateRect(Circle, -Sc(5), -Sc(5));
      C.Brush.Color := clFluentFill;
      C.Pen.Color := clFluentFill;
      C.Ellipse(Circle);
    end
    else
    begin
      C.Brush.Style := bsSolid;
      C.Brush.Color := clFluentFillAlt;
      C.Pen.Color := clFluentStrokeStr;
      C.Ellipse(Circle);
    end;
    PaintText(C, Rect(X + D + Sc(8), Y, X + ColW, Y + Sc(40)), Items[I], clFluentText);
  end;
end;

{ TWUIImage }

constructor TWUIImage.Create(AOwner: TComponent);
begin
  inherited;
  FPicture := TPicture.Create;
  FPicture.OnChange := PictureChanged;
  FStretch := isUniform;
  SetBounds(0, 0, 160, 120);
end;

destructor TWUIImage.Destroy;
begin
  FreeAndNil(FDesignSource);
  FreeAndNil(FPicture);
  inherited;
end;

function TWUIImage.XamlTag: string;
begin
  Result := 'Image';
end;

function TWUIImage.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIImage.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Stretch', WUIStretchNames[FStretch]);
end;

procedure TWUIImage.PeerCreated;
begin
  ApplySource;
end;

// Picture prioritaire ; sinon Source
procedure TWUIImage.ApplySource;
var
  Src: IImageSource;
begin
  if not IsLive then
    Exit;
  Src := PictureImageSource(FPicture);
  if Src = nil then
    Src := SourceImageSource(FSource);
  (Peer as IImage).Source := Src;
end;

procedure TWUIImage.PictureChanged(Sender: TObject);
begin
  if IsLive then
    ApplySource
  else
    Invalidate;
end;

procedure TWUIImage.SetPicture(const Value: TPicture);
begin
  FPicture.Assign(Value);
end;

procedure TWUIImage.SetSource(const Value: string);
begin
  FSource := Value;
  if IsLive then
    ApplySource
  else
  begin
    if csDesigning in ComponentState then
      LoadDesignSource(FDesignSource, Value);
    Invalidate;
  end;
end;

procedure TWUIImage.SetStretch(const Value: TWUIImageStretch);
begin
  FStretch := Value;
  if IsLive then
    (Peer as IImage).Stretch_ := Winapi.Microsoft.UI.Xaml.Media.Stretch(Ord(Value))
  else
    Invalidate;
end;

// StorageFile (Windows.Storage) : les sélecteurs du Windows App SDK renvoient un
// chemin, la miniature passe par l'API de fichiers de Windows
function TWUIImage.LoadThumbnail(const AFileName: string; ASize: Integer;
  AMode: TWUIThumbnailMode): Boolean;
var
  FileOp: IAsyncOperation_1__IStorageFile;
  ThumbOp: IAsyncOperation_1__IRandomAccessStreamWithContentType;
  Stream: IRandomAccessStreamWithContentType;
  BI: IInspectable;
begin
  Result := False;
  if not IsLive or (AFileName = '') then
    Exit;
  // les attentes pompent les messages : la fiche peut être fermée, le contrôle libéré
  var A := Alive;
  FileOp := TStorageFile.GetFileFromPathAsync(TWindowsString(AFileName));
  if not WUIAwaitAsync(FileOp) or not A.IsAlive or not IsLive then
    Exit;
  ThumbOp := (FileOp.GetResults as IStorageItemProperties).GetThumbnailAsync(
    FileProperties_ThumbnailMode(Ord(AMode)), Max(ASize, 16), FileProperties_ThumbnailOptions.UseCurrentScale);
  // certains modes échouent selon le type de fichier (ex. PicturesView sur un .txt)
  if not WUIAwaitAsync(ThumbOp) or not A.IsAlive or not IsLive then
    Exit;
  Stream := ThumbOp.GetResults;
  if Stream = nil then
    Exit;
  BI := WUILoadXaml('<BitmapImage ' + WUI_XMLNS + '/>');
  (BI as Imaging_IBitmapSource).SetSource(Stream as Winapi.CommonTypes.IRandomAccessStream);
  (Peer as IImage).Source := BI as IImageSource;
  Result := True;
end;

procedure TWUIImage.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  P: TPicture;
begin
  P := nil;
  if (FPicture.Graphic <> nil) and not FPicture.Graphic.Empty then
    P := FPicture
  else if (FSource <> '') and (csDesigning in ComponentState) then
  begin
    if FDesignSource = nil then
      LoadDesignSource(FDesignSource, FSource);
    P := FDesignSource;
  end;
  if P = nil then
  begin
    // emplacement vide : cadre pointillé et icône image
    C.Brush.Style := bsClear;
    C.Pen.Color := clFluentStrokeStr;
    C.Pen.Style := psDot;
    C.Rectangle(R);
    C.Pen.Style := psSolid;
    PaintGlyph(C, R, #$EB9F, clFluentTextSec, 24);
    Exit;
  end;
  SaveDC(C.Handle);
  try
    IntersectClipRect(C.Handle, R.Left, R.Top, R.Right, R.Bottom);
    C.StretchDraw(StretchRect(R, Sc(P.Width), Sc(P.Height), FStretch), P.Graphic);
  finally
    RestoreDC(C.Handle, -1);
  end;
end;

{ TWUIPersonPicture }

constructor TWUIPersonPicture.Create(AOwner: TComponent);
begin
  inherited;
  FPicture := TPicture.Create;
  FPicture.OnChange := PictureChanged;
  SetBounds(0, 0, 72, 72);
end;

destructor TWUIPersonPicture.Destroy;
begin
  FreeAndNil(FPicture);
  inherited;
end;

function TWUIPersonPicture.XamlTag: string;
begin
  Result := 'PersonPicture';
end;

procedure TWUIPersonPicture.WriteXamlAttributes(SB: TStringBuilder);
var
  G: Integer;
begin
  if FDisplayName <> '' then
    Attr(SB, 'DisplayName', FDisplayName);
  if FInitials <> '' then
    Attr(SB, 'Initials', FInitials);
  if FIsGroup then
    AttrBool(SB, 'IsGroup', True);
  if FBadgeNumber <> 0 then
    Attr(SB, 'BadgeNumber', IntToStr(FBadgeNumber));
  G := WUIIconGlyph(FBadgeGlyph);
  if G <> 0 then
    SB.Append(' BadgeGlyph="&#x').Append(IntToHex(G, 4)).Append(';"');
end;

procedure TWUIPersonPicture.PeerCreated;
begin
  ApplyPicture;
end;

procedure TWUIPersonPicture.ApplyPicture;
var
  Src: IImageSource;
begin
  if not IsLive then
    Exit;
  Src := PictureImageSource(FPicture);
  if Src = nil then
    Src := SourceImageSource(FSource);
  (Peer as IPersonPicture).ProfilePicture := Src;
end;

procedure TWUIPersonPicture.PictureChanged(Sender: TObject);
begin
  if IsLive then
    ApplyPicture
  else
    Invalidate;
end;

procedure TWUIPersonPicture.SetPicture(const Value: TPicture);
begin
  FPicture.Assign(Value);
end;

procedure TWUIPersonPicture.SetSource(const Value: string);
begin
  FSource := Value;
  if IsLive then
    ApplyPicture
  else
    Invalidate;
end;

procedure TWUIPersonPicture.SetDisplayName(const Value: string);
begin
  FDisplayName := Value;
  if IsLive then
    (Peer as IPersonPicture).DisplayName := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIPersonPicture.SetInitials(const Value: string);
begin
  FInitials := Value;
  if IsLive then
    (Peer as IPersonPicture).Initials := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIPersonPicture.SetIsGroup(const Value: Boolean);
begin
  FIsGroup := Value;
  if IsLive then
    (Peer as IPersonPicture).IsGroup := Value
  else
    Invalidate;
end;

procedure TWUIPersonPicture.SetBadgeNumber(const Value: Integer);
begin
  FBadgeNumber := Value;
  if IsLive then
    (Peer as IPersonPicture).BadgeNumber := Value
  else
    Invalidate;
end;

procedure TWUIPersonPicture.SetBadgeGlyph(const Value: string);
var
  G: Integer;
begin
  FBadgeGlyph := Value;
  if IsLive then
  begin
    G := WUIIconGlyph(Value);
    if G = 0 then
      (Peer as IPersonPicture).BadgeGlyph := TWindowsString('')
    else
      (Peer as IPersonPicture).BadgeGlyph := TWindowsString(Char(G));
  end
  else
    Invalidate;
end;

// Comme PersonPicture : 1re lettre du premier et du dernier mot
function TWUIPersonPicture.ShownInitials: string;
var
  Words: TArray<string>;
begin
  if FInitials <> '' then
    Exit(FInitials);
  Result := '';
  Words := FDisplayName.Split([' '], TStringSplitOptions.ExcludeEmpty);
  if Length(Words) > 0 then
    Result := Words[0][1];
  if Length(Words) > 1 then
    Result := Result + Words[High(Words)][1];
  Result := AnsiUpperCase(Result);
end;

procedure TWUIPersonPicture.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  D: Integer;
  E, BR: TRect;
  Rgn: HRGN;
  S: string;
  G: Integer;
begin
  D := Min(R.Width, R.Height);
  E := Rect(R.Left + (R.Width - D) div 2, R.Top + (R.Height - D) div 2, 0, 0);
  E.Right := E.Left + D;
  E.Bottom := E.Top + D;
  if (FPicture.Graphic <> nil) and not FPicture.Graphic.Empty then
  begin
    SaveDC(C.Handle);
    Rgn := CreateEllipticRgn(E.Left, E.Top, E.Right + 1, E.Bottom + 1);
    try
      SelectClipRgn(C.Handle, Rgn);
      C.StretchDraw(StretchRect(E, FPicture.Width, FPicture.Height, isUniformToFill), FPicture.Graphic);
    finally
      RestoreDC(C.Handle, -1);
      DeleteObject(Rgn);
    end;
  end
  else
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := TColor($E0E0E0);
    C.Pen.Color := TColor($E0E0E0);
    C.Ellipse(E);
    S := ShownInitials;
    if FIsGroup then
      PaintGlyph(C, E, #$E716, clFluentText, D * 4 div 10 * 96 div CurrentPPI)
    else if S = '' then
      PaintGlyph(C, E, #$E77B, clFluentText, D * 4 div 10 * 96 div CurrentPPI)
    else
      PaintText(C, E, S, clFluentText, D * 4 div 10 * 96 div CurrentPPI, False,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
  // pastille en haut à droite
  G := WUIIconGlyph(FBadgeGlyph);
  if (FBadgeNumber <> 0) or (G <> 0) then
  begin
    BR := Rect(E.Right - D * 3 div 10, E.Top, E.Right, E.Top + D * 3 div 10);
    C.Brush.Color := clFluentAccent;
    C.Pen.Color := clFluentFill;
    C.Ellipse(BR);
    if G <> 0 then
      PaintGlyph(C, BR, Char(G), clFluentFill, Max(8, BR.Height * 6 div 10 * 96 div CurrentPPI))
    else
      PaintText(C, BR, IntToStr(FBadgeNumber), clFluentFill, Max(8, BR.Height * 6 div 10 * 96 div CurrentPPI),
        False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
end;

{ TWUIInfoBadge }

const
  BadgeSeverityNames: array[TWUIBadgeSeverity] of string =
    ('Attention', 'Informational', 'Success', 'Critical');
  BadgeKindNames: array[TWUIBadgeKind] of string = ('Value', 'Icon', 'Dot');
  // icônes standard des styles *IconInfoBadgeStyle
  BadgeIcons: array[TWUIBadgeSeverity] of Char = (#$EA38, #$F13F, #$F13E, #$F13C);

// Couleurs du thème clair (aperçu designer) : Attention suit l'accent de la fiche
// (clFluentAccent, AccentColor du TWUIStyleBook)
function BadgeColor(ASeverity: TWUIBadgeSeverity): TColor;
begin
  case ASeverity of
    bsAttention: Result := clFluentAccent;
    bsSuccess: Result := clFluentSuccess;
    bsCritical: Result := clFluentCritical;
  else
    Result := TColor($8A8A8A);   // bsInformational
  end;
end;

constructor TWUIInfoBadge.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 16, 16);
end;

function TWUIInfoBadge.XamlTag: string;
begin
  Result := 'InfoBadge';
end;

procedure TWUIInfoBadge.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Style', '{ThemeResource ' + BadgeSeverityNames[FSeverity] + BadgeKindNames[FKind] +
    'InfoBadgeStyle}');
  if FKind = bkValue then
    Attr(SB, 'Value', IntToStr(FValue));
end;

procedure TWUIInfoBadge.WriteXamlContent(SB: TStringBuilder);
var
  G: Integer;
begin
  G := WUIIconGlyph(FGlyph);
  if (FKind = bkIcon) and (G <> 0) then
    SB.Append('<InfoBadge.IconSource><FontIconSource Glyph="&#x').Append(IntToHex(G, 4))
      .Append(';"/></InfoBadge.IconSource>');
end;

procedure TWUIInfoBadge.SetValue(const Value: Integer);
begin
  FValue := Value;
  if IsLive then
  begin
    if FKind = bkValue then
      (Peer as IInfoBadge).Value := Value;
  end
  else
    Invalidate;
end;

// Style et icône ne se changent que par le XAML : contrôle recréé
procedure TWUIInfoBadge.SetKind(const Value: TWUIBadgeKind);
begin
  if Value = FKind then
    Exit;
  FKind := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIInfoBadge.SetSeverity(const Value: TWUIBadgeSeverity);
begin
  if Value = FSeverity then
    Exit;
  FSeverity := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIInfoBadge.SetGlyph(const Value: string);
begin
  if Value = FGlyph then
    Exit;
  FGlyph := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIInfoBadge.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Col: TColor;
  G: Integer;
  D: Integer;
  B: TRect;
begin
  Col := BadgeColor(FSeverity);
  C.Brush.Style := bsSolid;
  C.Brush.Color := Col;
  C.Pen.Color := Col;
  case FKind of
    bkDot:
      begin
        D := Min(Sc(8), Min(R.Width, R.Height));
        B := Rect(R.Left + (R.Width - D) div 2, R.Top + (R.Height - D) div 2, 0, 0);
        B.Right := B.Left + D;
        B.Bottom := B.Top + D;
        C.Ellipse(B);
      end;
    bkIcon:
      begin
        C.Ellipse(R);
        G := WUIIconGlyph(FGlyph);
        if G = 0 then
          G := Ord(BadgeIcons[FSeverity]);
        PaintGlyph(C, R, Char(G), clFluentFill, Max(6, R.Height * 6 div 10 * 96 div CurrentPPI));
      end;
  else
    C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, R.Height, R.Height);
    PaintText(C, R, IntToStr(FValue), clFluentFill, Max(8, R.Height * 7 div 10 * 96 div CurrentPPI),
      False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
end;

{ TWUIBreadcrumbBar }

constructor TWUIBreadcrumbBar.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TStringList.Create;
  TStringList(FItems).OnChange := ItemsChanged;
  SetBounds(0, 0, 400, 32);
end;

destructor TWUIBreadcrumbBar.Destroy;
begin
  FreeAndNil(FItems);
  inherited;
end;

function TWUIBreadcrumbBar.XamlTag: string;
begin
  Result := 'BreadcrumbBar';
end;

procedure TWUIBreadcrumbBar.PeerCreated;
begin
  FillSource;
  (Peer as IBreadcrumbBar).add_ItemClicked(TBreadcrumbClickHandler.Create(
    procedure(AIndex: Integer)
    begin
      if Assigned(FOnItemClick) then
        FOnItemClick(Self, AIndex);
    end, Alive));
end;

// ItemsSource : l'Items (observable) d'un ItemsControl créé pour cela, gardé
// vivant (sinon la collection lève E_UNEXPECTED à la modification suivante)
procedure TWUIBreadcrumbBar.FillSource;
var
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
begin
  if not IsLive then
    Exit;
  if FSource = nil then
  begin
    FSourceOwner := WUILoadXaml('<ItemsControl ' + WUI_XMLNS + '/>');
    FSource := (FSourceOwner as IItemsControl).Items;
    (Peer as IBreadcrumbBar).ItemsSource := FSource;
  end;
  Vec := FSource as Winapi.CommonTypes.IVector_1__IInspectable;
  Vec.Clear;
  for var S in FItems do
    Vec.Append(WUIBoxString(S));
end;

procedure TWUIBreadcrumbBar.ItemsChanged(Sender: TObject);
begin
  if IsLive then
    FillSource
  else
    Invalidate;
end;

procedure TWUIBreadcrumbBar.SavePeerState;
begin
  FSource := nil;
  FSourceOwner := nil;
end;

procedure TWUIBreadcrumbBar.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

procedure TWUIBreadcrumbBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  X, W: Integer;
  Last: Boolean;
begin
  X := R.Left;
  for var I := 0 to FItems.Count - 1 do
  begin
    Last := I = FItems.Count - 1;
    C.Font.Name := 'Segoe UI';
    C.Font.Height := -Sc(14);
    W := C.TextWidth(FItems[I]);
    if Last then
      PaintText(C, Rect(X, R.Top, X + W + Sc(2), R.Bottom), FItems[I], clFluentText)
    else
      PaintText(C, Rect(X, R.Top, X + W + Sc(2), R.Bottom), FItems[I], clFluentTextSec);
    Inc(X, W);
    if not Last then
    begin
      PaintGlyph(C, Rect(X, R.Top, X + Sc(28), R.Bottom), #$E76C, clFluentTextSec, 10);
      Inc(X, Sc(28));
    end;
    if X >= R.Right then
      Break;
  end;
end;

{ TWUITitleBar }

type
  TTitleBarEventHandler = class(TWUIProcHandler, TypedEventHandler_2__ITitleBar__IInspectable)
  public
    procedure Invoke(sender: ITitleBar; args: IInspectable); safecall;
  end;

procedure TTitleBarEventHandler.Invoke(sender: ITitleBar; args: IInspectable);
begin
  Fire;
end;

// Icône de l'application (ressource MAINICON de l'exe) en image WinUI : l'entrée
// la plus proche de 32 px est reconstituée en fichier .ico, lu par WIC
function AppIconImageSource: IImageSource;
type
  TGrpEntry = packed record
    Width, Height, ColorCount, Reserved: Byte;
    Planes, BitCount: Word;
    BytesInRes: DWORD;
    Id: Word;
  end;
  PGrpEntry = ^TGrpEntry;
var
  Res, IconRes: HRSRC;
  P: PByte;
  Count, BestId: Word;
  Best: TGrpEntry;
  BestScore, Score, W: Integer;
  Data: Pointer;
  Size: DWORD;
  MS: TMemoryStream;
  V16: Word;
  V32: DWORD;
begin
  Result := nil;
  Res := FindResource(MainInstance, 'MAINICON', RT_GROUP_ICON);
  if Res = 0 then
    Exit;
  P := LockResource(LoadResource(MainInstance, Res));
  if P = nil then
    Exit;
  Count := PWord(P + 4)^;
  BestScore := MaxInt;
  BestId := 0;
  for var I := 0 to Count - 1 do
  begin
    var E := PGrpEntry(P + 6 + I * SizeOf(TGrpEntry))^;
    W := E.Width;
    if W = 0 then
      W := 256;
    Score := Abs(W - 32) * 100 - E.BitCount;
    if Score < BestScore then
    begin
      BestScore := Score;
      Best := E;
      BestId := E.Id;
    end;
  end;
  if BestId = 0 then
    Exit;
  IconRes := FindResource(MainInstance, MAKEINTRESOURCE(BestId), RT_ICON);
  if IconRes = 0 then
    Exit;
  Data := LockResource(LoadResource(MainInstance, IconRes));
  Size := SizeofResource(MainInstance, IconRes);
  MS := TMemoryStream.Create;
  try
    V16 := 0; MS.WriteBuffer(V16, 2);          // ICONDIR
    V16 := 1; MS.WriteBuffer(V16, 2);
    V16 := 1; MS.WriteBuffer(V16, 2);
    MS.WriteBuffer(Best, 8);                    // largeur … nombre de bits
    V32 := Size; MS.WriteBuffer(V32, 4);
    V32 := 22; MS.WriteBuffer(V32, 4);          // décalage de l'image
    MS.WriteBuffer(Data^, Size);
  except
    MS.Free;
    raise;
  end;
  Result := StreamImageSource(MS);
end;

constructor TWUITitleBar.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csAcceptsControls];
  FBackEnabled := True;
  FShowIcon := True;
  Align := alTop;
  SetBounds(0, 0, 400, 48);
end;

function TWUITitleBar.XamlTag: string;
begin
  Result := 'TitleBar';
end;

// Barre de la fenêtre seulement si elle est posée directement sur la fiche
function TWUITitleBar.IsWindowTitleBar: Boolean;
begin
  Result := Parent is TCustomForm;
end;

function TWUITitleBar.ShownTitle: string;
var
  F: TCustomForm;
begin
  Result := FTitle;
  if Result = '' then
  begin
    F := GetParentForm(Self);
    if F <> nil then
      Result := F.Caption;
  end;
end;

procedure TWUITitleBar.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Title', ShownTitle);
  if FSubtitle <> '' then
    Attr(SB, 'Subtitle', FSubtitle);
  if FShowBackButton then
    AttrBool(SB, 'IsBackButtonVisible', True);
  if not FBackEnabled then
    AttrBool(SB, 'IsBackButtonEnabled', False);
  if FShowPaneToggle then
    AttrBool(SB, 'IsPaneToggleButtonVisible', True);
end;

procedure TWUITitleBar.PeerCreated;
begin
  ApplyIcon;
  var A := Alive;
  (Peer as ITitleBar).add_BackRequested(TTitleBarEventHandler.Create(
    procedure
    begin
      if Assigned(FOnBackRequested) then
        FOnBackRequested(Self);
    end, A));
  (Peer as ITitleBar).add_PaneToggleRequested(TTitleBarEventHandler.Create(
    procedure
    begin
      if Assigned(FOnPaneToggleRequested) then
        FOnPaneToggleRequested(Self);
    end, A));
end;

procedure TWUITitleBar.ApplyIcon;
var
  G: Integer;
  Src: IImageSource;
  Icon: IInspectable;
begin
  if not IsLive then
    Exit;
  if not FShowIcon then
  begin
    (Peer as ITitleBar).put_IconSource(nil);
    Exit;
  end;
  G := WUIIconGlyph(FGlyph);
  try
    if G <> 0 then
      Icon := WUILoadXaml('<FontIconSource ' + WUI_XMLNS +
        ' Glyph="&#x' + IntToHex(G, 4) + ';"/>')
    else
    begin
      Src := AppIconImageSource;
      if Src <> nil then
      begin
        Icon := WUILoadXaml('<ImageIconSource ' + WUI_XMLNS + '/>');
        (Icon as IImageIconSource).ImageSource := Src;
      end;
    end;
    if Icon <> nil then
      (Peer as ITitleBar).put_IconSource(Icon as IIconSource)
    else
      (Peer as ITitleBar).put_IconSource(nil);
  except
    // pas d'icône
  end;
end;

procedure TWUITitleBar.WindowCaptionChanged;
begin
  if IsLive and (FTitle = '') then
    (Peer as ITitleBar).put_Title(TWindowsString(ShownTitle()));
end;

procedure TWUITitleBar.SetTitle(const Value: string);
begin
  FTitle := Value;
  if IsLive then
    (Peer as ITitleBar).put_Title(TWindowsString(ShownTitle()))
  else
    Invalidate;
end;

procedure TWUITitleBar.SetSubtitle(const Value: string);
begin
  FSubtitle := Value;
  if IsLive then
    (Peer as ITitleBar).put_Subtitle(TWindowsString(Value))
  else
    Invalidate;
end;

procedure TWUITitleBar.SetGlyph(const Value: string);
begin
  FGlyph := Value;
  if IsLive then
    ApplyIcon
  else
    Invalidate;
end;

procedure TWUITitleBar.SetShowIcon(const Value: Boolean);
begin
  FShowIcon := Value;
  if IsLive then
    ApplyIcon
  else
    Invalidate;
end;

procedure TWUITitleBar.SetShowBackButton(const Value: Boolean);
begin
  FShowBackButton := Value;
  if IsLive then
    (Peer as ITitleBar).put_IsBackButtonVisible(Value)
  else
    Invalidate;
end;

procedure TWUITitleBar.SetBackEnabled(const Value: Boolean);
begin
  FBackEnabled := Value;
  if IsLive then
    (Peer as ITitleBar).put_IsBackButtonEnabled(Value)
  else
    Invalidate;
end;

procedure TWUITitleBar.SetShowPaneToggle(const Value: Boolean);
begin
  FShowPaneToggle := Value;
  if IsLive then
    (Peer as ITitleBar).put_IsPaneToggleButtonVisible(Value)
  else
    Invalidate;
end;

{ Contenu de la barre : zones natives LeftHeader / Content / RightHeader }

const
  SLOT_LEFT = 0;
  SLOT_CONTENT = 1;
  SLOT_RIGHT = 2;

function TWUITitleBar.SlotOf(C: TWUIControl): Integer;
begin
  case C.Align of
    alLeft: Result := SLOT_LEFT;
    alRight: Result := SLOT_RIGHT;
  else
    Result := SLOT_CONTENT;
  end;
end;

// Contrôles d'une zone, de gauche à droite (ordre du designer)
function TWUITitleBar.SlotChildren(ASlot: Integer): TArray<TWUIControl>;
var
  T: TWUIControl;
begin
  Result := nil;
  for var I := 0 to ControlCount - 1 do
    if (Controls[I] is TWUIControl) and Controls[I].Visible and (SlotOf(TWUIControl(Controls[I])) = ASlot) then
      Result := Result + [TWUIControl(Controls[I])];
  for var I := 1 to High(Result) do
    for var J := I downto 1 do
      if Result[J].Left < Result[J - 1].Left then
      begin
        T := Result[J];
        Result[J] := Result[J - 1];
        Result[J - 1] := T;
      end
      else
        Break;
end;

procedure TWUITitleBar.WriteXamlContent(SB: TStringBuilder);
const
  Slots: array[SLOT_LEFT..SLOT_RIGHT] of string = ('LeftHeader', 'Content', 'RightHeader');
var
  Items: TArray<TWUIControl>;
  HasClient: Boolean;
begin
  // zone de glisser minimale entre la zone de droite et les boutons de la fenêtre (48 par
  // défaut) : de la marge pure ici, la barre laisse déjà de la place pour déplacer la fenêtre
  SB.Append('<TitleBar.Resources><x:Double xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"' +
    ' x:Key="TitleBarMinDragRegionWidth">0</x:Double></TitleBar.Resources>');
  for var S := SLOT_LEFT to SLOT_RIGHT do
  begin
    Items := SlotChildren(S);
    if Length(Items) = 0 then
      Continue;
    SB.Append('<TitleBar.').Append(Slots[S]).Append('>');
    if S = SLOT_CONTENT then
    begin
      // Content : un contrôle alClient s'étire, les autres sont centrés
      HasClient := False;
      for var C in Items do
        HasClient := HasClient or (C.Align = alClient);
      SB.Append('<Grid>');
      if HasClient then
        for var C in Items do
          C.BuildXaml(SB)
      else
      begin
        SB.Append('<StackPanel Orientation="Horizontal" Spacing="8" HorizontalAlignment="Center" VerticalAlignment="Center">');
        for var C in Items do
          C.BuildXaml(SB);
        SB.Append('</StackPanel>');
      end;
      SB.Append('</Grid>');
    end
    else if S = SLOT_LEFT then
    begin
      // zone de gauche (logo, icône en grand) : décollée du bord de la fenêtre
      SB.Append('<StackPanel Orientation="Horizontal" Spacing="10" Margin="10,0,4,0" VerticalAlignment="Center">');
      for var C in Items do
        C.BuildXaml(SB);
      SB.Append('</StackPanel>');
    end
    else
    begin
      // zone de droite (nom, photo) : un peu d'air avant les boutons de la fenêtre (la marge
      // droite est ajustée par AjusteReserveDroite)
      SB.Append('<StackPanel Orientation="Horizontal" Spacing="6" Margin="4,0,8,0" VerticalAlignment="Center">');
      for var C in Items do
        C.BuildXaml(SB);
      SB.Append('</StackPanel>');
    end;
    SB.Append('</TitleBar.').Append(Slots[S]).Append('>');
  end;
end;

procedure TWUITitleBar.CaptureDesign;
begin
  inherited;
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      TWUIControl(Controls[I]).CaptureDesign;
end;

procedure TWUITitleBar.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
begin
  inherited;
  if Peer = nil then
    Exit;
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      TWUIControl(Controls[I]).AttachPeer(Scope);
  ArrangeSlotChildren;
  FPresDroite := nil;
  FPassNatif := nil;
  FPassEcrit := nil;
  FPassPose := False;
  (Peer as IFrameworkElement).add_LayoutUpdated(TWUIEventHandler.Create(
    procedure
    begin
      AjusteReserveDroite;
      AjustePassage;
    end, Alive));
end;

procedure TWUITitleBar.ChildHitTestChanged;
begin
  AjustePassage;
end;

// Zones de déplacement de la fenêtre. Le TitleBar natif déclare ses zones de contenu
// (gauche, centre, droite) en passthrough : le clic y va au contenu, la fenêtre ne bouge
// pas, même sur une image, un texte ou le vide de la zone. Dans une zone qui contient un
// enfant à HitTest False, seuls les enfants cliquables (HitTest True) restent en
// passthrough : le reste déplace la fenêtre comme la barre vide (glisser, double-clic, menu
// système). Calculé à partir des zones natives retenues : refait après chaque mise en page
// (la barre redéclare ses zones quand elle change de taille) et à chaque HitTest modifié.
procedure TWUITitleBar.AjustePassage;

  function Pareil(const A, B: TArray<TRect>): Boolean;
  begin
    Result := (Length(A) = Length(B)) and ((A = nil) or CompareMem(@A[0], @B[0], Length(A) * SizeOf(TRect)));
  end;

  function Touche(const L: TArray<TRect>; const R: TRect): Boolean;
  var
    I: TRect;
  begin
    for var X in L do
      if IntersectRect(I, X, R) then
        Exit(True);
    Result := False;
  end;

var
  Hors, Garde, Avant, Apres: TArray<TRect>;
  F: TCustomForm;
  AW: TWUIAppWindow;
begin
  try
    // enfants affichés, en pixels physiques dans le repère de la fenêtre (contenu étendu
    // sous la barre) : Hors (HitTest False) et Garde (cliquables)
    Hors := nil;
    Garde := nil;
    for var I := 0 to ControlCount - 1 do
    begin
      if not (Controls[I] is TWUIControl) or not Controls[I].Visible then
        Continue;
      var C := TWUIControl(Controls[I]);
      if C.Element = nil then
        Continue;
      var U := C.Element as IUIElement;
      if (U.XamlRoot = nil) or (C.Element.ActualWidth <= 0) or (C.Element.ActualHeight <= 0) then
        Continue;
      var S := U.XamlRoot.RasterizationScale;
      var P := U.TransformToVisual(nil).TransformPoint(TPointF.Create(0, 0));
      var R := Rect(Floor(P.X * S), Floor(P.Y * S), Ceil((P.X + C.Element.ActualWidth) * S),
        Ceil((P.Y + C.Element.ActualHeight) * S));
      if C.HitTest then
        Garde := Garde + [R]
      else
        Hors := Hors + [R];
    end;
    // rien à retirer, rien posé : zones natives telles quelles
    if (Hors = nil) and not FPassPose then
      Exit;
    F := GetParentForm(Self);
    if not (F is TWinUIForm) then
      Exit;
    AW := TWinUIForm(F).AppWindow;
    if AW = nil then
      Exit;
    var Id := AW.Id.Value;
    Avant := WUIGetPassthroughRects(Id);
    // zones différentes de celles posées ici : redéclarées par le TitleBar natif
    if not FPassPose or not Pareil(Avant, FPassEcrit) then
      FPassNatif := Avant;
    Apres := nil;
    for var A in FPassNatif do
    begin
      // zone native sans enfant à HitTest False (boutons Retour et volet, zone ordinaire) :
      // telle quelle
      if not Touche(Hors, A) then
      begin
        Apres := Apres + [A];
        Continue;
      end;
      // sinon seuls ses enfants cliquables restent en passthrough : le vide de la zone
      // (souvent bien plus large que son contenu) et les enfants à HitTest False déplacent
      // la fenêtre
      for var G in Garde do
      begin
        var X: TRect;
        if IntersectRect(X, A, G) then
          Apres := Apres + [X];
      end;
    end;
    if Hors = nil then
    begin
      // plus rien à retirer : zones natives rendues, la barre reprend la main
      if not Pareil(Avant, FPassNatif) then
        WUISetPassthroughRects(Id, FPassNatif);
      FPassEcrit := nil;
      FPassNatif := nil;
      FPassPose := False;
      Exit;
    end;
    if not Pareil(Apres, Avant) then
      WUISetPassthroughRects(Id, Apres);
    FPassEcrit := Apres;
    FPassPose := True;
  except
    // fenêtre en cours de fermeture : sans objet
  end;
end;

// Le TitleBar natif réserve à droite AppWindow.TitleBar.RightInset (pixels physiques) comme
// s'il s'agissait de DIP : à 150 %, 216 au lieu de 144 pour les boutons de la fenêtre, soit
// un vide de 72 DIP entre la zone de droite (nom, photo) et ces boutons. La réserve réelle
// (largeur de la barre - bord droit de la zone de droite, compensation déjà appliquée
// déduite) est comparée à la réserve juste (RightInset / échelle) ; le surplus est repris par
// une marge droite négative du présentateur natif de la zone (pas de son contenu, qui serait
// alors rogné). Sans surplus (100 %, ou correction future de WinUI), pas de marge.
procedure TWUITitleBar.AjusteReserveDroite;

  function Cherche(const E: IDependencyObject; const ANom: string; AProf: Integer): IDependencyObject;
  var
    FE: IFrameworkElement;
  begin
    Result := nil;
    if (E = nil) or (AProf > 4) then
      Exit;
    if Supports(E, IFrameworkElement, FE) and (WUIHStr(FE.Name) = ANom) then
      Exit(E);
    for var I := 0 to TVisualTreeHelper.GetChildrenCount(E) - 1 do
    begin
      Result := Cherche(TVisualTreeHelper.GetChild(E, I), ANom, AProf + 1);
      if Result <> nil then
        Exit;
    end;
  end;

var
  TB, Pres: IFrameworkElement;
  UE: IUIElement;
  F: TCustomForm;
  AW: TWUIAppWindow;
  Echelle, Juste, Reserve, Voulue: Double;
  M: Thickness;
begin
  try
    if not Supports(Peer, IFrameworkElement, TB) then
      Exit;
    if FPresDroite = nil then
    begin
      var D := Cherche(TB as IDependencyObject, 'PART_RightHeaderPresenter', 0);
      if D = nil then
        Exit;
      FPresDroite := D as IInspectable;
    end;
    Pres := FPresDroite as IFrameworkElement;
    UE := TB as IUIElement;
    if (UE.XamlRoot = nil) or (TB.ActualWidth <= 0) or (Pres.ActualWidth <= 0) then
      Exit;
    F := GetParentForm(Self);
    if not (F is TWinUIForm) then
      Exit;
    AW := TWinUIForm(F).AppWindow;
    if AW = nil then
      Exit;
    Echelle := UE.XamlRoot.RasterizationScale;
    if Echelle <= 0 then
      Exit;
    Juste := AW.TitleBar.RightInset / Echelle;
    M := Pres.Margin;
    // bord droit de la colonne de la zone = bord droit du présentateur + sa marge droite
    // (position dans le repère de la barre : ActualOffset est relatif au parent direct)
    Reserve := TB.ActualWidth - ((Pres as IUIElement).TransformToVisual(UE).TransformPoint(
      TPointF.Create(0, 0)).X + Pres.ActualWidth + M.Right);
    Voulue := -Max(0, Reserve - Juste);
    if Abs(M.Right - Voulue) > 0.5 then
    begin
      M.Right := Voulue;
      Pres.Margin := M;
    end;
  except
    // mise en page pendant la fermeture de la fenêtre : sans objet
  end;
end;

procedure TWUITitleBar.DetachPeer;
begin
  FPresDroite := nil;
  FPassNatif := nil;
  FPassEcrit := nil;
  FPassPose := False;
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      TWUIControl(Controls[I]).DetachPeer;
  inherited;
end;

// Dans les zones de la TitleBar, la position vient de la zone : pas de marge,
// centrage vertical, taille de conception (alClient : largeur de la zone ; label :
// hauteur naturelle)
procedure TWUITitleBar.ArrangeSlotChildren;
var
  FE: IFrameworkElement;
  M: Thickness;
begin
  M.Left := 0; M.Top := 0; M.Right := 0; M.Bottom := 0;
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
    begin
      var C := TWUIControl(Controls[I]);
      FE := C.Element;
      if FE = nil then
        Continue;
      FE.Margin := M;
      FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Center);
      // texte : hauteur naturelle, sinon il s'affiche en haut de la hauteur de conception
      // (l'IDE étire les contrôles alLeft / alRight sur toute la hauteur de la barre)
      if C is TWUILabel then
        FE.Height := NaN
      else
        FE.Height := C.DesignRect.Height;
      if C.Align = alClient then
      begin
        FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Stretch);
        FE.Width := NaN;
      end
      else
      begin
        if SlotOf(C) = SLOT_CONTENT then
          FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Center);
        FE.Width := C.DesignRect.Width;
      end;
    end;
end;

// Boutons Retour et volet, à gauche
function TWUITitleBar.LeftButtonsWidth: Integer;
begin
  Result := Sc(8);
  if FShowBackButton then
    Inc(Result, Sc(40));
  if FShowPaneToggle then
    Inc(Result, Sc(40));
end;

// Au designer : les contrôles alignés évitent les boutons de gauche et les
// boutons système (aperçu)
procedure TWUITitleBar.AdjustClientRect(var Rect: TRect);
begin
  inherited;
  Inc(Rect.Left, LeftButtonsWidth);
  if IsWindowTitleBar then
    Dec(Rect.Right, Sc(3 * 46));
end;

procedure TWUITitleBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  X, G, BW: Integer;
  TR: TRect;
begin
  X := R.Left + Sc(8);
  if FShowBackButton then
  begin
    PaintGlyph(C, Rect(X, R.Top, X + Sc(40), R.Bottom), #$E72B, clFluentText, 12);
    Inc(X, Sc(40));
  end;
  if FShowPaneToggle then
  begin
    PaintGlyph(C, Rect(X, R.Top, X + Sc(40), R.Bottom), #$E700, clFluentText, 14);
    Inc(X, Sc(40));
  end;
  // LeftHeader (contrôles alLeft) avant l'icône et le titre, comme la TitleBar
  for var Ctl in SlotChildren(SLOT_LEFT) do
    X := Max(X, Ctl.Left + Ctl.Width + Sc(4));
  // icône : Glyph, sinon emplacement de l'icône de l'application
  G := WUIIconGlyph(FGlyph);
  Inc(X, Sc(8));
  if G <> 0 then
    PaintGlyph(C, Rect(X, R.Top, X + Sc(16), R.Bottom), Char(G), clFluentText, 16)
  else
    PaintBox(C, Rect(X, R.Top + (R.Height - Sc(16)) div 2, X + Sc(16),
      R.Top + (R.Height + Sc(16)) div 2), clFluentAccent, clFluentAccent, 3);
  Inc(X, Sc(28));
  // titre et sous-titre
  C.Font.Name := 'Segoe UI';
  C.Font.Height := -Sc(12);
  TR := Rect(X, R.Top, R.Right, R.Bottom);
  PaintText(C, TR, ShownTitle, clFluentText, 12);
  if FSubtitle <> '' then
  begin
    Inc(TR.Left, C.TextWidth(ShownTitle) + Sc(8));
    PaintText(C, TR, FSubtitle, clFluentTextSec, 12);
  end;
  // boutons système (aperçu)
  if IsWindowTitleBar then
  begin
    BW := Sc(46);
    PaintGlyph(C, Rect(R.Right - 3 * BW, R.Top, R.Right - 2 * BW, R.Bottom), #$E921, clFluentText, 10);
    PaintGlyph(C, Rect(R.Right - 2 * BW, R.Top, R.Right - BW, R.Bottom), #$E922, clFluentText, 10);
    PaintGlyph(C, Rect(R.Right - BW, R.Top, R.Right, R.Bottom), #$E8BB, clFluentText, 10);
  end;
end;
end.
