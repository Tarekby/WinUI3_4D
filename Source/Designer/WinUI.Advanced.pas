{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles natifs avancés :                          }
{   ColorPicker, CalendarView, TeachingTip,             }
{   SelectorBar, RichEditBox                            }
{                                                       }
{*******************************************************}

unit WinUI.Advanced;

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
  WinUI.Controls;

type
  // ---------------------------------------------------------------- ColorPicker
  TWUIColorSpectrumShape = (cssBox, cssRing);

  /// Sélecteur de couleur (ColorPicker)
  TWUIColorPicker = class(TWUIControl)
  private
    FColor: TColor;
    FAlpha: Byte;
    FAlphaEnabled: Boolean;
    FMoreButtonVisible: Boolean;
    FHexInputVisible: Boolean;
    FChannelInputVisible: Boolean;
    FSpectrumShape: TWUIColorSpectrumShape;
    FOnChange: TNotifyEvent;
    function GetColor: TColor;
    procedure SetColor(const Value: TColor);
    function GetAlpha: Byte;
    procedure SetAlpha(const Value: Byte);
    procedure SetAlphaEnabled(const Value: Boolean);
    procedure SetSpectrumShape(const Value: TWUIColorSpectrumShape);
    procedure SetChannelInputVisible(const Value: Boolean);
    procedure SetHexInputVisible(const Value: Boolean);
    procedure SetMoreButtonVisible(const Value: Boolean);
    procedure ApplyColor;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Opacité (0..255), avec AlphaEnabled
    property Alpha: Byte read GetAlpha write SetAlpha default 255;
    property AlphaEnabled: Boolean read FAlphaEnabled write SetAlphaEnabled default False;
    property ChannelInputVisible: Boolean read FChannelInputVisible write SetChannelInputVisible default True;
    property Color: TColor read GetColor write SetColor default clWhite;
    property HexInputVisible: Boolean read FHexInputVisible write SetHexInputVisible default True;
    /// Bouton « Plus » qui replie / déplie les champs de saisie
    property MoreButtonVisible: Boolean read FMoreButtonVisible write SetMoreButtonVisible default False;
    property SpectrumShape: TWUIColorSpectrumShape read FSpectrumShape write SetSpectrumShape default cssBox;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- CalendarView
  TWUICalendarSelection = (csNone, csSingle, csMultiple);

  /// Calendrier affiché en permanence (CalendarView)
  TWUICalendarView = class(TWUIControl)
  private
    FDate: TDate;
    FSelectionMode: TWUICalendarSelection;
    FMinDate: TDate;
    FMaxDate: TDate;
    FTodayHighlighted: Boolean;
    FOnChange: TNotifyEvent;
    function GetDate: TDate;
    procedure SetDate(const Value: TDate);
    procedure SetMinDate(const Value: TDate);
    procedure SetMaxDate(const Value: TDate);
    function GetSelectedDates: TArray<TDate>;
    procedure SetTodayHighlighted(const Value: Boolean);
    procedure SetSelectionMode(const Value: TWUICalendarSelection);
    procedure ApplyRange;
    function IsDateStored: Boolean;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    /// Dates choisies (SelectionMode = csMultiple)
    property SelectedDates: TArray<TDate> read GetSelectedDates;
  published
    /// Date choisie (0 = aucune) ; le calendrier s'ouvre sur son mois
    property Date: TDate read GetDate write SetDate stored IsDateStored;
    /// Bornes (0 = aucune)
    property MaxDate: TDate read FMaxDate write SetMaxDate;
    property MinDate: TDate read FMinDate write SetMinDate;
    property SelectionMode: TWUICalendarSelection read FSelectionMode write SetSelectionMode default csSingle;
    property TodayHighlighted: Boolean read FTodayHighlighted write SetTodayHighlighted default True;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- TeachingTip
  TWUITipPlacement = (tpAuto, tpTop, tpBottom, tpLeft, tpRight, tpTopRight, tpTopLeft,
    tpBottomRight, tpBottomLeft, tpLeftTop, tpLeftBottom, tpRightTop, tpRightBottom, tpCenter);

  /// Bulle d'aide (TeachingTip), non visuelle comme un TBalloonHint : pointée
  /// sur Target (ou centrée dans la fenêtre), affichée par Show
  TWUITeachingTip = class(TComponent)
  private
    FTitle: string;
    FSubtitle: string;
    FText: string;
    FGlyph: string;
    FTarget: TWUIControl;
    FActionCaption: string;
    FCloseCaption: string;
    FPlacement: TWUITipPlacement;
    FLightDismiss: Boolean;
    FPeer: IInspectable;
    FHostPanel: IInspectable;     // panneau qui contient la bulle (fenêtre en cours)
    FPeerXaml: string;            // XAML de la bulle affichée (propriétés à jour ?)
    FAlive: IWUIAlive;
    FOnActionClick: TNotifyEvent;
    FOnCloseClick: TNotifyEvent;
    FOnClosed: TNotifyEvent;
    procedure SetTarget(const Value: TWUIControl);
    function RootPanel: IInspectable;
    function TipXaml: string;
    procedure EnsurePeer;
    procedure RemovePeer;
    function GetIsOpen: Boolean;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Affiche la bulle (fenêtre WinUI affichée)
    procedure Show;
    procedure Hide;
    property IsOpen: Boolean read GetIsOpen;
  published
    /// Libellé du bouton d'action (vide : pas de bouton)
    property ActionCaption: string read FActionCaption write FActionCaption;
    /// Libellé du bouton de fermeture (vide : simple croix)
    property CloseCaption: string read FCloseCaption write FCloseCaption;
    property Glyph: string read FGlyph write FGlyph;
    /// Se ferme d'un clic ailleurs
    property LightDismiss: Boolean read FLightDismiss write FLightDismiss default False;
    property Placement: TWUITipPlacement read FPlacement write FPlacement default tpAuto;
    property Subtitle: string read FSubtitle write FSubtitle;
    property Target: TWUIControl read FTarget write SetTarget;
    /// Texte du corps de la bulle
    property Text: string read FText write FText;
    property Title: string read FTitle write FTitle;
    property OnActionClick: TNotifyEvent read FOnActionClick write FOnActionClick;
    property OnCloseClick: TNotifyEvent read FOnCloseClick write FOnCloseClick;
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
  end;

  // ---------------------------------------------------------------- SelectorBar
  TWUISelectorBar = class;

  TWUISelectorBarItem = class(TCollectionItem)
  private
    FCaption: string;
    FGlyph: string;
    procedure SetCaption(const Value: string);
    procedure SetGlyph(const Value: string);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    property Caption: string read FCaption write SetCaption;
    property Glyph: string read FGlyph write SetGlyph;
  end;

  TWUISelectorBarItems = class(TOwnedCollection)
  protected
    procedure Update(Item: TCollectionItem); override;
  end;

  /// Barre de sélection (SelectorBar) : quelques vues d'une même page
  TWUISelectorBar = class(TWUIControl)
  private
    FItems: TWUISelectorBarItems;
    FItemIndex: Integer;
    FLoaded: Boolean;      // sélection initiale (chargement) : pas d'OnChange
    FOnChange: TNotifyEvent;
    procedure SetItems(const Value: TWUISelectorBarItems);
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    procedure ItemsChanged;
    function ItemXaml(Index: Integer; Standalone: Boolean): string;
  protected
    function XamlTag: string; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  published
    property ItemIndex: Integer read GetItemIndex write SetItemIndex default 0;
    property Items: TWUISelectorBarItems read FItems write SetItems;
    /// Choix de l'utilisateur (ItemIndex := … ne le déclenche pas)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- RichEditBox
  /// Texte mis en forme (RichEditBox) : gras, italique, souligné (Ctrl+B / I / U),
  /// texte brut (Text) ou RTF (RtfText, LoadFromFile / SaveToFile)
  TWUIRichEdit = class(TWUIControl)
  private
    FText: string;
    FRtf: string;            // contenu RTF conservé quand la fenêtre est fermée
    FHeader: string;
    FTextHint: string;
    FReadOnly: Boolean;
    FWordWrap: Boolean;
    FSpellCheck: Boolean;
    FUpdating: Boolean;
    FLoaded: Boolean;        // document prêt (Loaded) : avant, le texte est seulement gardé
    FOnChange: TNotifyEvent;
    function GetText: string;
    procedure SetText(const Value: string);
    function DocumentReady: Boolean;
    function GetRtfText: string;
    procedure SetRtfText(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetReadOnly(const Value: Boolean);
    procedure SetWordWrap(const Value: Boolean);
    function Document: IInspectable;
    procedure ToggleFormat(Which: Integer);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    /// Mise en forme de la sélection (comme Ctrl+B / Ctrl+I / Ctrl+U)
    procedure ToggleBold;
    procedure ToggleItalic;
    procedure ToggleUnderline;
    /// Fichier .rtf (mis en forme) ou texte brut (autre extension)
    procedure LoadFromFile(const AFileName: string);
    procedure SaveToFile(const AFileName: string);
    /// Contenu au format RTF
    property RtfText: string read GetRtfText write SetRtfText;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property Header: string read FHeader write SetHeader;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;
    property SpellCheck: Boolean read FSpellCheck write FSpellCheck default True;
    /// Texte brut
    property Text: string read GetText write SetText;
    property TextHint: string read FTextHint write SetTextHint;
    property WordWrap: Boolean read FWordWrap write SetWordWrap default True;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  System.DateUtils,
  System.IOUtils,
  System.Win.ComObj,
  Vcl.Forms,
  System.Win.WinRT,
  Winapi.Foundation,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Text,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop,
  WinUI.Xaml.Lang;

const
  // textes visibles (EN/FR/DE/JA)
  sTipNotShown: TXamlText = (
    EN: 'TWUITeachingTip.Show: the WinUI window is not shown.';
    FR: 'TWUITeachingTip.Show : la fenêtre WinUI n''est pas affichée.';
    DE: 'TWUITeachingTip.Show: Das WinUI-Fenster wird nicht angezeigt.';
    JA: 'TWUITeachingTip.Show: WinUI ウィンドウが表示されていません。');

function HexColor(AColor: TColor; AAlpha: Byte): string;
var
  C: TColor;
begin
  C := ColorToRGB(AColor);
  Result := Format('#%.2x%.2x%.2x%.2x', [AAlpha, GetRValue(C), GetGValue(C), GetBValue(C)]);
end;

type
  TColorChangedHandler = class(TWUIProcHandler, TypedEventHandler_2__IColorPicker__IColorChangedEventArgs)
  public
    procedure Invoke(sender: IColorPicker; args: IColorChangedEventArgs); safecall;
  end;

  TCalendarChangedHandler = class(TWUIProcHandler,
    TypedEventHandler_2__ICalendarView__ICalendarViewSelectedDatesChangedEventArgs)
  public
    procedure Invoke(sender: ICalendarView; args: ICalendarViewSelectedDatesChangedEventArgs); safecall;
  end;

  TTipButtonHandler = class(TWUIProcHandler, TypedEventHandler_2__ITeachingTip__IInspectable)
  public
    procedure Invoke(sender: ITeachingTip; args: IInspectable); safecall;
  end;

  TTipClosedHandler = class(TWUIProcHandler, TypedEventHandler_2__ITeachingTip__ITeachingTipClosedEventArgs)
  public
    procedure Invoke(sender: ITeachingTip; args: ITeachingTipClosedEventArgs); safecall;
  end;

  TSelectorBarHandler = class(TWUIProcHandler,
    TypedEventHandler_2__ISelectorBar__ISelectorBarSelectionChangedEventArgs)
  public
    procedure Invoke(sender: ISelectorBar; args: ISelectorBarSelectionChangedEventArgs); safecall;
  end;

procedure TColorChangedHandler.Invoke(sender: IColorPicker; args: IColorChangedEventArgs);
begin
  Fire;
end;

procedure TCalendarChangedHandler.Invoke(sender: ICalendarView; args: ICalendarViewSelectedDatesChangedEventArgs);
begin
  Fire;
end;

procedure TTipButtonHandler.Invoke(sender: ITeachingTip; args: IInspectable);
begin
  Fire;
end;

procedure TTipClosedHandler.Invoke(sender: ITeachingTip; args: ITeachingTipClosedEventArgs);
begin
  Fire;
end;

procedure TSelectorBarHandler.Invoke(sender: ISelectorBar; args: ISelectorBarSelectionChangedEventArgs);
begin
  Fire;
end;

{ TWUIColorPicker }

constructor TWUIColorPicker.Create(AOwner: TComponent);
begin
  inherited;
  FColor := clWhite;
  FAlpha := 255;
  FHexInputVisible := True;
  FChannelInputVisible := True;
  SetBounds(0, 0, 320, 460);
end;

function TWUIColorPicker.XamlTag: string;
begin
  Result := 'ColorPicker';
end;

procedure TWUIColorPicker.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Color', HexColor(FColor, FAlpha));
  if FAlphaEnabled then
    AttrBool(SB, 'IsAlphaEnabled', True);
  if FMoreButtonVisible then
    AttrBool(SB, 'IsMoreButtonVisible', True);
  if not FHexInputVisible then
    AttrBool(SB, 'IsHexInputVisible', False);
  if not FChannelInputVisible then
    AttrBool(SB, 'IsColorChannelTextInputVisible', False);
  if FSpectrumShape = cssRing then
    Attr(SB, 'ColorSpectrumShape', 'Ring');
end;

procedure TWUIColorPicker.PeerCreated;
begin
  (Peer as IColorPicker).add_ColorChanged(TColorChangedHandler.Create(
    procedure
    var
      C: TColor;
      A: Byte;
    begin
      // Color / Alpha posés par code (ColorChanged est synchrone) : ni OnChange ni
      // LiveBindings, et FColor garde sa valeur (clBtnFace…)
      if not IsUserChange then
        Exit;
      C := GetColor;
      A := GetAlpha;
      if (C <> FColor) or (A <> FAlpha) then
      begin
        FColor := C;
        FAlpha := A;
        ObserverValueChanged(True);
        if Assigned(FOnChange) then
          FOnChange(Self);
      end;
    end, Alive));
end;

procedure TWUIColorPicker.SavePeerState;
begin
  FColor := GetColor;
  FAlpha := GetAlpha;
end;

function TWUIColorPicker.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUIColorPicker.GetColor: TColor;
begin
  if IsLive then
  begin
    var C := (Peer as IColorPicker).get_Color;
    Result := RGB(C.R, C.G, C.B);
  end
  else
    Result := FColor;
end;

function TWUIColorPicker.GetAlpha: Byte;
begin
  if IsLive then
    Result := (Peer as IColorPicker).get_Color.A
  else
    Result := FAlpha;
end;

procedure TWUIColorPicker.ApplyColor;
var
  RGBValue: TColor;
begin
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  var C := (Peer as IColorPicker).get_Color;
  RGBValue := ColorToRGB(FColor);
  C.A := FAlpha;
  C.R := GetRValue(RGBValue);
  C.G := GetGValue(RGBValue);
  C.B := GetBValue(RGBValue);
  CodeChange(
    procedure
    begin
      (Peer as IColorPicker).put_Color(C);
    end);
end;

procedure TWUIColorPicker.SetChannelInputVisible(const Value: Boolean);
begin
  FChannelInputVisible := Value;
  if IsLive then
    (Peer as IColorPicker).put_IsColorChannelTextInputVisible(Value)
  else
    Invalidate;
end;

procedure TWUIColorPicker.SetHexInputVisible(const Value: Boolean);
begin
  FHexInputVisible := Value;
  if IsLive then
    (Peer as IColorPicker).put_IsHexInputVisible(Value)
  else
    Invalidate;
end;

procedure TWUIColorPicker.SetMoreButtonVisible(const Value: Boolean);
begin
  FMoreButtonVisible := Value;
  if IsLive then
    (Peer as IColorPicker).put_IsMoreButtonVisible(Value)
  else
    Invalidate;
end;

procedure TWUIColorPicker.SetColor(const Value: TColor);
begin
  FColor := Value;
  ApplyColor;
end;

procedure TWUIColorPicker.SetAlpha(const Value: Byte);
begin
  FAlpha := Value;
  ApplyColor;
end;

procedure TWUIColorPicker.SetAlphaEnabled(const Value: Boolean);
begin
  FAlphaEnabled := Value;
  if IsLive then
    (Peer as IColorPicker).put_IsAlphaEnabled(Value);
end;

procedure TWUIColorPicker.SetSpectrumShape(const Value: TWUIColorSpectrumShape);
begin
  FSpectrumShape := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

// Aperçu : spectre teinte / saturation, aperçu de la couleur, curseur de luminosité
procedure TWUIColorPicker.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);

  function HsvToColor(H, S, V: Double): TColor;
  var
    I: Integer;
    F, P, Q, T: Double;
    Rr, Gg, Bb: Double;
  begin
    H := H * 6;
    I := Floor(H) mod 6;
    F := H - Floor(H);
    P := V * (1 - S);
    Q := V * (1 - F * S);
    T := V * (1 - (1 - F) * S);
    case I of
      0: begin Rr := V; Gg := T; Bb := P; end;
      1: begin Rr := Q; Gg := V; Bb := P; end;
      2: begin Rr := P; Gg := V; Bb := T; end;
      3: begin Rr := P; Gg := Q; Bb := V; end;
      4: begin Rr := T; Gg := P; Bb := V; end;
    else
      begin Rr := V; Gg := P; Bb := Q; end;
    end;
    Result := RGB(Round(Rr * 255), Round(Gg * 255), Round(Bb * 255));
  end;

var
  Sz, X, Y, Step: Integer;
  Spec, Prev: TRect;
begin
  Sz := Min(R.Width - Sc(44), Sc(256));
  if Sz < Sc(40) then
    Exit;
  Spec := Rect(R.Left, R.Top, R.Left + Sz, R.Top + Sz);
  Step := Max(2, Sc(4));
  C.Brush.Style := bsSolid;
  if FSpectrumShape = cssRing then
  begin
    // anneau des teintes
    X := 0;
    while X < Sz do
    begin
      Y := 0;
      while Y < Sz do
      begin
        var DX := (X - Sz / 2) / (Sz / 2);
        var DY := (Y - Sz / 2) / (Sz / 2);
        var Dist := Sqrt(DX * DX + DY * DY);
        if Dist <= 1 then
        begin
          C.Brush.Color := HsvToColor((ArcTan2(DY, DX) + Pi) / (2 * Pi), Dist, 1);
          C.FillRect(Rect(Spec.Left + X, Spec.Top + Y, Spec.Left + X + Step, Spec.Top + Y + Step));
        end;
        Inc(Y, Step);
      end;
      Inc(X, Step);
    end;
  end
  else
  begin
    X := 0;
    while X < Sz do
    begin
      Y := 0;
      while Y < Sz do
      begin
        C.Brush.Color := HsvToColor(X / Sz, 1 - Y / Sz, 1);
        C.FillRect(Rect(Spec.Left + X, Spec.Top + Y, Spec.Left + X + Step, Spec.Top + Y + Step));
        Inc(Y, Step);
      end;
      Inc(X, Step);
    end;
  end;
  // aperçu de la couleur, à droite
  Prev := Rect(Spec.Right + Sc(12), Spec.Top, Spec.Right + Sc(36), Spec.Bottom);
  PaintBox(C, Prev, FColor, clFluentStroke);
  // curseur de luminosité
  Y := Spec.Bottom + Sc(16);
  if Y + Sc(12) < R.Bottom then
  begin
    for X := 0 to Sz - 1 do
    begin
      C.Pen.Color := HsvToColor(0, 0, X / Sz);
      C.MoveTo(Spec.Left + X, Y);
      C.LineTo(Spec.Left + X, Y + Sc(12));
    end;
  end;
  if FHexInputVisible and (Y + Sc(56) < R.Bottom) then
  begin
    PaintBox(C, Rect(Spec.Left, Y + Sc(28), Spec.Left + Sc(140), Y + Sc(60)), clFluentFill, clFluentStroke);
    PaintText(C, Rect(Spec.Left + Sc(10), Y + Sc(28), Spec.Left + Sc(140), Y + Sc(60)),
      Copy(HexColor(FColor, FAlpha), 4, 6), clFluentText);
  end;
end;

{ TWUICalendarView }

constructor TWUICalendarView.Create(AOwner: TComponent);
begin
  inherited;
  FSelectionMode := csSingle;
  FTodayHighlighted := True;
  SetBounds(0, 0, 300, 380);
end;

function TWUICalendarView.XamlTag: string;
begin
  Result := 'CalendarView';
end;

function TWUICalendarView.IsDateStored: Boolean;
begin
  Result := FDate <> 0;
end;

procedure TWUICalendarView.SetSelectionMode(const Value: TWUICalendarSelection);
begin
  FSelectionMode := Value;
  if IsLive then
    (Peer as ICalendarView).put_SelectionMode(CalendarViewSelectionMode(Ord(Value)))
  else
    Invalidate;
end;

procedure TWUICalendarView.WriteXamlAttributes(SB: TStringBuilder);
const
  Modes: array[TWUICalendarSelection] of string = ('None', 'Single', 'Multiple');
begin
  Attr(SB, 'SelectionMode', Modes[FSelectionMode]);
  if not FTodayHighlighted then
    AttrBool(SB, 'IsTodayHighlighted', False);
end;

procedure TWUICalendarView.ApplyRange;
begin
  if not IsLive then
    Exit;
  if FMinDate <> 0 then
    (Peer as ICalendarView).put_MinDate(WUIDateToWinRT(FMinDate));
  if FMaxDate <> 0 then
    (Peer as ICalendarView).put_MaxDate(WUIDateToWinRT(FMaxDate));
end;

procedure TWUICalendarView.PeerCreated;
begin
  ApplyRange;
  if FDate <> 0 then
    SetDate(FDate);
  (Peer as ICalendarView).add_SelectedDatesChanged(TCalendarChangedHandler.Create(
    procedure
    var
      Dates: TArray<TDate>;
    begin
      Dates := GetSelectedDates;
      if Length(Dates) > 0 then
        FDate := Dates[High(Dates)]
      else
        FDate := 0;
      if IsUserChange then
      begin
        ObserverValueChanged(True);
        if Assigned(FOnChange) then
          FOnChange(Self);
      end;
    end, Alive));
end;

procedure TWUICalendarView.SavePeerState;
begin
  FDate := GetDate;
end;

function TWUICalendarView.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUICalendarView.GetSelectedDates: TArray<TDate>;
var
  V: IVector_1__DateTime;
begin
  Result := nil;
  if not IsLive then
  begin
    if FDate <> 0 then
      Result := [FDate];
    Exit;
  end;
  V := (Peer as ICalendarView).get_SelectedDates;
  for var I := 0 to Integer(V.Size) - 1 do
    Result := Result + [WUIWinRTToDate(V.GetAt(I))];
end;

function TWUICalendarView.GetDate: TDate;
var
  Dates: TArray<TDate>;
begin
  if IsLive then
  begin
    Dates := GetSelectedDates;
    if Length(Dates) > 0 then
      Exit(Dates[High(Dates)]);
    Exit(0);
  end;
  Result := FDate;
end;

// Par code : pas d'OnChange (comme les autres contrôles)
procedure TWUICalendarView.SetDate(const Value: TDate);
begin
  FDate := DateOf(Value);
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  CodeChange(
    procedure
    var
      V: IVector_1__DateTime;
    begin
      V := (Peer as ICalendarView).get_SelectedDates;
      V.Clear;
      if FDate <> 0 then
      begin
        V.Append(WUIDateToWinRT(FDate));
        (Peer as ICalendarView).SetDisplayDate(WUIDateToWinRT(FDate));
      end;
    end);
end;

procedure TWUICalendarView.SetMinDate(const Value: TDate);
begin
  FMinDate := DateOf(Value);
  ApplyRange;
end;

procedure TWUICalendarView.SetMaxDate(const Value: TDate);
begin
  FMaxDate := DateOf(Value);
  ApplyRange;
end;

procedure TWUICalendarView.SetTodayHighlighted(const Value: Boolean);
begin
  FTodayHighlighted := Value;
  if IsLive then
    (Peer as ICalendarView).put_IsTodayHighlighted(Value)
  else
    Invalidate;
end;

// Aperçu : mois de la date choisie (ou du jour), lundi en premier
procedure TWUICalendarView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Shown, First, D: TDate;
  CellW, CellH, Col, Row, X, Y, Offset: Integer;
  Cell: TRect;
  Fmt: TFormatSettings;
begin
  PaintBox(C, R, clFluentFill, clFluentStroke, 8);
  Fmt := TFormatSettings.Create;
  if FDate <> 0 then
    Shown := FDate
  else
    Shown := System.SysUtils.Date;
  First := StartOfTheMonth(Shown);
  PaintText(C, Rect(R.Left + Sc(16), R.Top, R.Right, R.Top + Sc(48)),
    FormatDateTime('mmmm yyyy', Shown, Fmt), clFluentText, 14, True);
  CellW := (R.Width - Sc(16)) div 7;
  CellH := (R.Height - Sc(84)) div 6;
  if (CellW <= 0) or (CellH <= 0) then
    Exit;
  // initiales des jours (lundi..dimanche)
  for Col := 0 to 6 do
  begin
    X := R.Left + Sc(8) + Col * CellW;
    PaintText(C, Rect(X, R.Top + Sc(48), X + CellW, R.Top + Sc(76)),
      Copy(Fmt.ShortDayNames[(Col + 1) mod 7 + 1], 1, 2), clFluentTextSec, 11, False,
      DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
  Offset := (DayOfTheWeek(First) - 1);   // ISO : 1 = lundi
  for Row := 0 to 5 do
    for Col := 0 to 6 do
    begin
      D := First + Row * 7 + Col - Offset;
      X := R.Left + Sc(8) + Col * CellW;
      Y := R.Top + Sc(80) + Row * CellH;
      Cell := Rect(X, Y, X + CellW, Y + CellH);
      if (FDate <> 0) and SameDate(D, FDate) then
      begin
        C.Brush.Style := bsClear;
        C.Pen.Color := clFluentAccent;
        C.Pen.Width := Sc(2);
        var Dm := Min(CellW, CellH) - Sc(4);
        C.Ellipse(X + (CellW - Dm) div 2, Y + (CellH - Dm) div 2,
          X + (CellW + Dm) div 2, Y + (CellH + Dm) div 2);
        C.Pen.Width := 1;
      end
      else if FTodayHighlighted and SameDate(D, System.SysUtils.Date) then
      begin
        C.Brush.Style := bsSolid;
        C.Brush.Color := clFluentAccent;
        C.Pen.Color := clFluentAccent;
        var Dm := Min(CellW, CellH) - Sc(4);
        C.Ellipse(X + (CellW - Dm) div 2, Y + (CellH - Dm) div 2,
          X + (CellW + Dm) div 2, Y + (CellH + Dm) div 2);
      end;
      if FTodayHighlighted and SameDate(D, System.SysUtils.Date) and
        not ((FDate <> 0) and SameDate(D, FDate)) then
        PaintText(C, Cell, IntToStr(DayOf(D)), clWhite, 12, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE)
      else if MonthOf(D) = MonthOf(Shown) then
        PaintText(C, Cell, IntToStr(DayOf(D)), clFluentText, 12, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE)
      else
        PaintText(C, Cell, IntToStr(DayOf(D)), clFluentTextHint, 12, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    end;
end;

{ TWUITeachingTip }

constructor TWUITeachingTip.Create(AOwner: TComponent);
begin
  inherited;
  FAlive := WUINewAlive;
end;

// Bulle libérée fenêtre ouverte : refermée et retirée du panneau (ses gestionnaires
// ne visent plus ce composant)
destructor TWUITeachingTip.Destroy;
begin
  FAlive.Kill;
  RemovePeer;
  inherited;
end;

procedure TWUITeachingTip.RemovePeer;
var
  Idx: Cardinal;
begin
  if FPeer = nil then
    Exit;
  try
    (FPeer as ITeachingTip).put_IsOpen(False);
    if FHostPanel <> nil then
      with (FHostPanel as IPanel).Children as IVector_1__IUIElement do
        if IndexOf(FPeer as IUIElement, Idx) then
          RemoveAt(Idx);
  except
    // fenêtre déjà fermée
  end;
  FPeer := nil;
  FHostPanel := nil;
end;

procedure TWUITeachingTip.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FTarget) then
    FTarget := nil;
end;

procedure TWUITeachingTip.SetTarget(const Value: TWUIControl);
begin
  if FTarget <> nil then
    FTarget.RemoveFreeNotification(Self);
  FTarget := Value;
  if FTarget <> nil then
    FTarget.FreeNotification(Self);
end;

// Panneau racine de la fenêtre WinUI (fiche WinUI ou zone TWUIHost) qui
// contient la cible, à défaut le propriétaire
function TWUITeachingTip.RootPanel: IInspectable;
var
  P: TWinControl;
  H: IWUIHost;
begin
  Result := nil;
  if FTarget <> nil then
    P := FTarget.Parent
  else if Owner is TWinControl then
    P := TWinControl(Owner)
  else
    P := nil;
  while (P <> nil) and not Supports(P, IWUIHost, H) do
    P := P.Parent;
  if (P <> nil) and H.WUIIsLive then
    Result := H.WUIChildHost(P);
end;

function TWUITeachingTip.TipXaml: string;
const
  Places: array[TWUITipPlacement] of string = ('Auto', 'Top', 'Bottom', 'Left', 'Right', 'TopRight',
    'TopLeft', 'BottomRight', 'BottomLeft', 'LeftTop', 'LeftBottom', 'RightTop', 'RightBottom', 'Center');
var
  SB: TStringBuilder;
  G: string;
begin
  SB := TStringBuilder.Create;
  try
    SB.Append('<TeachingTip ').Append(WUI_XMLNS);
    SB.Append(' Title="').Append(WUIXamlText(FTitle)).Append('"');
    if FSubtitle <> '' then
      SB.Append(' Subtitle="').Append(WUIXamlText(FSubtitle)).Append('"');
    if FActionCaption <> '' then
      SB.Append(' ActionButtonContent="').Append(WUIXamlText(FActionCaption)).Append('"');
    if FCloseCaption <> '' then
      SB.Append(' CloseButtonContent="').Append(WUIXamlText(FCloseCaption)).Append('"');
    SB.Append(' PreferredPlacement="').Append(Places[FPlacement]).Append('"');
    if FLightDismiss then
      SB.Append(' IsLightDismissEnabled="True"');
    SB.Append('>');
    G := WUIGlyphXaml(FGlyph, 'FontIconSource');
    if G <> '' then
      SB.Append('<TeachingTip.IconSource>').Append(G).Append('</TeachingTip.IconSource>');
    if FText <> '' then
      SB.Append('<TextBlock TextWrapping="Wrap" Text="').Append(WUIXamlText(FText)).Append('"/>');
    SB.Append('</TeachingTip>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

// Bulle créée au premier affichage, et de nouveau si la fenêtre a été rouverte ou si
// une propriété (texte, icône, boutons, placement…) a changé depuis
procedure TWUITeachingTip.EnsurePeer;
var
  Panel: IInspectable;
  Xaml: string;
begin
  Panel := RootPanel;
  if Panel = nil then
    raise Exception.Create(XT(sTipNotShown));
  Xaml := TipXaml;
  if (FPeer <> nil) and (Panel = FHostPanel) and (Xaml = FPeerXaml) then
    Exit;
  if Panel = FHostPanel then
    RemovePeer
  else
  begin
    FPeer := nil;   // ancienne fenêtre
    FHostPanel := nil;
  end;
  FPeer := WUILoadXaml(Xaml);
  FPeerXaml := Xaml;
  ((Panel as IPanel).Children as IVector_1__IUIElement).Append(FPeer as IUIElement);
  FHostPanel := Panel;
  (FPeer as ITeachingTip).add_ActionButtonClick(TTipButtonHandler.Create(
    procedure
    begin
      if Assigned(FOnActionClick) then
        FOnActionClick(Self);
    end, FAlive));
  (FPeer as ITeachingTip).add_CloseButtonClick(TTipButtonHandler.Create(
    procedure
    begin
      if Assigned(FOnCloseClick) then
        FOnCloseClick(Self);
    end, FAlive));
  (FPeer as ITeachingTip).add_Closed(TTipClosedHandler.Create(
    procedure
    begin
      if Assigned(FOnClosed) then
        FOnClosed(Self);
    end, FAlive));
end;

procedure TWUITeachingTip.Show;
var
  Tip: ITeachingTip;
begin
  EnsurePeer;
  Tip := FPeer as ITeachingTip;
  if (FTarget <> nil) and (FTarget.Element <> nil) then
    Tip.put_Target(FTarget.Element)
  else
    Tip.put_Target(nil);
  Tip.put_IsOpen(True);
end;

procedure TWUITeachingTip.Hide;
begin
  if FPeer <> nil then
    (FPeer as ITeachingTip).put_IsOpen(False);
end;

function TWUITeachingTip.GetIsOpen: Boolean;
begin
  Result := (FPeer <> nil) and (RootPanel = FHostPanel) and (FPeer as ITeachingTip).get_IsOpen;
end;

{ TWUISelectorBarItem }

procedure TWUISelectorBarItem.Assign(Source: TPersistent);
begin
  if Source is TWUISelectorBarItem then
  begin
    FCaption := TWUISelectorBarItem(Source).FCaption;
    FGlyph := TWUISelectorBarItem(Source).FGlyph;
    Changed(False);
  end
  else
    inherited;
end;

function TWUISelectorBarItem.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

procedure TWUISelectorBarItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  Changed(False);
end;

procedure TWUISelectorBarItem.SetGlyph(const Value: string);
begin
  FGlyph := Value;
  Changed(False);
end;

procedure TWUISelectorBarItems.Update(Item: TCollectionItem);
begin
  inherited;
  if GetOwner is TWUISelectorBar then
    TWUISelectorBar(GetOwner).ItemsChanged;
end;

{ TWUISelectorBar }

constructor TWUISelectorBar.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUISelectorBarItems.Create(Self, TWUISelectorBarItem);
  SetBounds(0, 0, 360, 40);
end;

destructor TWUISelectorBar.Destroy;
begin
  FreeAndNil(FItems);
  inherited;
end;

function TWUISelectorBar.XamlTag: string;
begin
  Result := 'SelectorBar';
end;

function TWUISelectorBar.ItemXaml(Index: Integer; Standalone: Boolean): string;
var
  It: TWUISelectorBarItem;
  G: string;
begin
  It := TWUISelectorBarItem(FItems.Items[Index]);
  Result := '<SelectorBarItem';
  if Standalone then
    Result := Result + ' ' + WUI_XMLNS;
  Result := Result + ' Text="' + WUIXamlText(It.Caption) + '"';
  if Index = FItemIndex then
    Result := Result + ' IsSelected="True"';
  G := WUIGlyphXaml(It.Glyph, 'FontIcon');
  if G <> '' then
    Result := Result + '><SelectorBarItem.Icon>' + G + '</SelectorBarItem.Icon></SelectorBarItem>'
  else
    Result := Result + '/>';
end;

procedure TWUISelectorBar.WriteXamlContent(SB: TStringBuilder);
begin
  for var I := 0 to FItems.Count - 1 do
    SB.Append(ItemXaml(I, False));
end;

procedure TWUISelectorBar.PeerCreated;
begin
  FLoaded := False;
  (Peer as IFrameworkElement).add_Loaded(TWUIRoutedHandler.Create(
    procedure
    begin
      FLoaded := True;
    end, Alive));
  (Peer as ISelectorBar).add_SelectionChanged(TSelectorBarHandler.Create(
    procedure
    begin
      FItemIndex := GetItemIndex;
      if FLoaded and IsUserChange and Assigned(FOnChange) then
        FOnChange(Self);
    end, Alive));
end;

procedure TWUISelectorBar.SavePeerState;
begin
  FItemIndex := GetItemIndex;
end;

function TWUISelectorBar.GetItemIndex: Integer;
var
  Sel: ISelectorBarItem;
  V: IVector_1__ISelectorBarItem;
  Idx: Cardinal;
begin
  if not IsLive then
    Exit(FItemIndex);
  Sel := (Peer as ISelectorBar).get_SelectedItem;
  V := (Peer as ISelectorBar).get_Items;
  if (Sel <> nil) and V.IndexOf(Sel, Idx) then
    Result := Idx
  else
    Result := -1;
end;

procedure TWUISelectorBar.SetItemIndex(const Value: Integer);
begin
  FItemIndex := Value;
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  CodeChange(
    procedure
    var
      V: IVector_1__ISelectorBarItem;
    begin
      V := (Peer as ISelectorBar).get_Items;
      if (Value >= 0) and (Value < Integer(V.Size)) then
        (Peer as ISelectorBar).put_SelectedItem(V.GetAt(Value))
      else
        (Peer as ISelectorBar).put_SelectedItem(nil);
    end);
end;

// Éléments modifiés fenêtre ouverte : liste WinUI reconstruite
procedure TWUISelectorBar.ItemsChanged;
begin
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  CodeChange(
    procedure
    var
      V: IVector_1__ISelectorBarItem;
    begin
      V := (Peer as ISelectorBar).get_Items;
      V.Clear;
      for var I := 0 to FItems.Count - 1 do
        V.Append(WUILoadXaml(ItemXaml(I, True)) as ISelectorBarItem);
    end);
end;

procedure TWUISelectorBar.SetItems(const Value: TWUISelectorBarItems);
begin
  FItems.Assign(Value);
end;

procedure TWUISelectorBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  X, W, G: Integer;
  It: TWUISelectorBarItem;
begin
  X := R.Left + Sc(4);
  for var I := 0 to FItems.Count - 1 do
  begin
    It := TWUISelectorBarItem(FItems.Items[I]);
    C.Font.Name := 'Segoe UI';
    C.Font.Height := -Sc(14);
    W := C.TextWidth(It.Caption) + Sc(24);
    G := WUIIconGlyph(It.Glyph);
    if G <> 0 then
      Inc(W, Sc(24));
    if G <> 0 then
      PaintGlyph(C, Rect(X + Sc(12), R.Top, X + Sc(28), R.Bottom), Char(G), clFluentText, 14);
    PaintText(C, Rect(X + Sc(12) + IfThen(G <> 0, Sc(24), 0), R.Top, X + W, R.Bottom), It.Caption,
      IfThen(I = FItemIndex, clFluentText, clFluentTextSec), 14, I = FItemIndex);
    if I = FItemIndex then
      PaintBox(C, Rect(X + W div 2 - Sc(8), R.Bottom - Sc(4), X + W div 2 + Sc(8), R.Bottom - Sc(1)),
        clFluentAccent, clFluentAccent, 1);
    Inc(X, W + Sc(4));
  end;
end;

{ TWUIRichEdit }

constructor TWUIRichEdit.Create(AOwner: TComponent);
begin
  inherited;
  FWordWrap := True;
  FSpellCheck := True;
  SetBounds(0, 0, 400, 200);
end;

function TWUIRichEdit.XamlTag: string;
begin
  Result := 'RichEditBox';
end;

procedure TWUIRichEdit.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if not FWordWrap then
    Attr(SB, 'TextWrapping', 'NoWrap');
  if not FSpellCheck then
    AttrBool(SB, 'IsSpellCheckEnabled', False);
  // IsReadOnly est appliqué après le texte (PeerCreated) : un document en
  // lecture seule refuse SetText
end;

function TWUIRichEdit.Document: IInspectable;
begin
  Result := (Peer as IRichEditBox).get_Document;
end;

function TWUIRichEdit.DocumentReady: Boolean;
begin
  Result := IsLive and FLoaded;
end;

procedure TWUIRichEdit.PeerCreated;
begin
  // Le document n'accepte du texte qu'une fois le contrôle chargé
  // (sinon E_ILLEGAL_METHOD_CALL) : Text, RtfText, LoadFromFile appelés avant (OnShow…)
  // sont gardés, puis posés dans Loaded
  FLoaded := False;
  var A := Alive;
  (Peer as IFrameworkElement).add_Loaded(TWUIRoutedHandler.Create(
    procedure
    begin
      if not IsLive or FLoaded then
        Exit;
      FLoaded := True;
      FUpdating := True;
      try
        if FRtf <> '' then
          (Document as Winapi.Microsoft.UI.Text.ITextDocument).SetText(TextSetOptions.FormatRtf, TWindowsString(FRtf))
        else if FText <> '' then
          (Document as Winapi.Microsoft.UI.Text.ITextDocument).SetText(TextSetOptions.None, TWindowsString(FText));
      finally
        FUpdating := False;
      end;
      if FReadOnly then
        (Peer as IRichEditBox).put_IsReadOnly(True);
    end, A));
  // TextChanged : livré de façon asynchrone, même après la fermeture (témoin de vie)
  (Peer as IRichEditBox).add_TextChanged(TWUIRoutedHandler.Create(
    procedure
    begin
      if FUpdating or not DocumentReady then
        Exit;
      FText := GetText;
      ObserverValueChanged(False);
      if Assigned(FOnChange) then
        FOnChange(Self);
    end, A));
end;

procedure TWUIRichEdit.SavePeerState;
begin
  FText := GetText;
  FRtf := GetRtfText;
end;

function TWUIRichEdit.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

// Texte brut, fins de ligne CRLF, sans la marque de fin de document
function TWUIRichEdit.GetText: string;
var
  H: HSTRING;
begin
  if not DocumentReady or FUpdating then
    Exit(FText);
  (Document as Winapi.Microsoft.UI.Text.ITextDocument).GetText(
    TextGetOptions(Ord(TextGetOptions.AdjustCrlf) or Ord(TextGetOptions.UseCrlf)), H);
  Result := WUIHStr(H);
  if Result.EndsWith(#13#10) then
    SetLength(Result, Length(Result) - 2)
  else if Result.EndsWith(#13) then
    SetLength(Result, Length(Result) - 1);
end;

procedure TWUIRichEdit.SetText(const Value: string);
begin
  FText := Value;
  FRtf := '';
  if not DocumentReady then
  begin
    Invalidate;
    Exit;
  end;
  FUpdating := True;
  try
    (Peer as IRichEditBox).put_IsReadOnly(False);
    (Document as Winapi.Microsoft.UI.Text.ITextDocument).SetText(TextSetOptions.None, TWindowsString(Value));
    (Peer as IRichEditBox).put_IsReadOnly(FReadOnly);
  finally
    FUpdating := False;
  end;
end;

function TWUIRichEdit.GetRtfText: string;
var
  H: HSTRING;
begin
  if not DocumentReady or FUpdating then
    Exit(FRtf);
  (Document as Winapi.Microsoft.UI.Text.ITextDocument).GetText(TextGetOptions.FormatRtf, H);
  Result := WUIHStr(H);
end;

procedure TWUIRichEdit.SetRtfText(const Value: string);
begin
  FRtf := Value;
  if not DocumentReady then
    Exit;
  FUpdating := True;
  try
    (Peer as IRichEditBox).put_IsReadOnly(False);
    (Document as Winapi.Microsoft.UI.Text.ITextDocument).SetText(TextSetOptions.FormatRtf, TWindowsString(Value));
    (Peer as IRichEditBox).put_IsReadOnly(FReadOnly);
  finally
    FUpdating := False;
  end;
  FText := GetText;
end;

// 0 = gras, 1 = italique, 2 = souligné
procedure TWUIRichEdit.ToggleFormat(Which: Integer);
var
  Sel: IInspectable;
  F: Winapi.Microsoft.UI.Text.ITextCharacterFormat;
begin
  if not DocumentReady then
    Exit;
  Sel := (Document as Winapi.Microsoft.UI.Text.ITextDocument).get_Selection;
  F := (Sel as Winapi.Microsoft.UI.Text.ITextRange).get_CharacterFormat;
  case Which of
    0: F.put_Bold(FormatEffect.Toggle);
    1: F.put_Italic(FormatEffect.Toggle);
  else
    if F.get_Underline = UnderlineType.None then
      F.put_Underline(UnderlineType.Single)
    else
      F.put_Underline(UnderlineType.None);
  end;
  (Sel as Winapi.Microsoft.UI.Text.ITextRange).put_CharacterFormat(F);
end;

procedure TWUIRichEdit.ToggleBold;
begin
  ToggleFormat(0);
end;

procedure TWUIRichEdit.ToggleItalic;
begin
  ToggleFormat(1);
end;

procedure TWUIRichEdit.ToggleUnderline;
begin
  ToggleFormat(2);
end;

procedure TWUIRichEdit.LoadFromFile(const AFileName: string);
begin
  if SameText(ExtractFileExt(AFileName), '.rtf') then
    RtfText := TFile.ReadAllText(AFileName, TEncoding.ANSI)
  else
    Text := TFile.ReadAllText(AFileName);
end;

procedure TWUIRichEdit.SaveToFile(const AFileName: string);
begin
  if SameText(ExtractFileExt(AFileName), '.rtf') then
    TFile.WriteAllText(AFileName, RtfText, TEncoding.ANSI)
  else
    TFile.WriteAllText(AFileName, Text, TEncoding.UTF8);
end;

procedure TWUIRichEdit.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value, False);
end;

procedure TWUIRichEdit.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIRichEdit.SetReadOnly(const Value: Boolean);
begin
  FReadOnly := Value;
  if IsLive then
    (Peer as IRichEditBox).put_IsReadOnly(Value);
end;

procedure TWUIRichEdit.SetWordWrap(const Value: Boolean);
begin
  FWordWrap := Value;
  if IsLive then
  begin
    if Value then
      (Peer as IRichEditBox).put_TextWrapping(TextWrapping.Wrap)
    else
      (Peer as IRichEditBox).put_TextWrapping(TextWrapping.NoWrap);
  end
  else
    Invalidate;
end;

procedure TWUIRichEdit.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  TR: TRect;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  TR := R;
  InflateRect(TR, -Sc(11), -Sc(6));
  if FText <> '' then
    PaintText(C, TR, FText, clFluentText, 14, False, DT_LEFT or DT_TOP or DT_WORDBREAK or DT_NOPREFIX)
  else
    PaintText(C, TR, FTextHint, clFluentTextSec, 14, False, DT_LEFT or DT_TOP or DT_SINGLELINE);
end;

end.
