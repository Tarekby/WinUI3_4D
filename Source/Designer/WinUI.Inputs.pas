{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles de saisie et de commande :                }
{   TimePicker, ToggleButton, DropDownButton,           }
{   SplitButton, ToggleSplitButton, RepeatButton,       }
{   RatingControl, AutoSuggestBox, DatePicker           }
{                                                       }
{*******************************************************}

unit WinUI.Inputs;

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
  WinUI.Controls,
  WinUI.MenuEntries;

type
  // ---------------------------------------------------------------- DatePicker
  /// Sélecteur de date à roulettes jour / mois / année (DatePicker) ; voir
  /// TWUIDatePicker pour la saisie avec calendrier (CalendarDatePicker)
  TWUIDateSpinner = class(TWUIControl)
  private
    FDate: TDate;
    FHeader: string;
    FDayVisible: Boolean;
    FMonthVisible: Boolean;
    FYearVisible: Boolean;
    FMinYear: Integer;
    FMaxYear: Integer;
    FOnChange: TNotifyEvent;
    function GetDate: TDate;
    procedure SetDate(const Value: TDate);
    procedure SetHeader(const Value: string);
    procedure SetDayVisible(const Value: Boolean);
    procedure SetMonthVisible(const Value: Boolean);
    procedure SetYearVisible(const Value: Boolean);
    procedure SetMinYear(const Value: Integer);
    procedure SetMaxYear(const Value: Integer);
    procedure ApplyDate;
    procedure ApplyYearRange;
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
    /// True si aucune date n'est choisie (Date = 0)
    function IsEmpty: Boolean;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Date choisie (partie date seulement) ; 0 = aucune (« jour mois année »)
    property Date: TDate read GetDate write SetDate stored IsDateStored;
    property DayVisible: Boolean read FDayVisible write SetDayVisible default True;
    property Header: string read FHeader write SetHeader;
    /// Années proposées ; 0 = valeur WinUI (100 ans avant et après aujourd'hui)
    property MaxYear: Integer read FMaxYear write SetMaxYear default 0;
    property MinYear: Integer read FMinYear write SetMinYear default 0;
    property MonthVisible: Boolean read FMonthVisible write SetMonthVisible default True;
    property YearVisible: Boolean read FYearVisible write SetYearVisible default True;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- TimePicker
  TWUIClockFormat = (cfDefault, cf24Hour, cf12Hour);

  /// Sélecteur d'heure (TimePicker)
  TWUITimePicker = class(TWUIControl)
  private
    FTime: TTime;
    FHasTime: Boolean;
    FHeader: string;
    FClockFormat: TWUIClockFormat;
    FMinuteIncrement: Integer;
    FOnChange: TNotifyEvent;
    function GetTime: TTime;
    procedure SetTime(const Value: TTime);
    procedure SetHeader(const Value: string);
    procedure SetClockFormat(const Value: TWUIClockFormat);
    procedure SetMinuteIncrement(const Value: Integer);
    procedure ApplyTime;
    function IsTimeStored: Boolean;
    procedure ReadMidnight(Reader: TReader);
    procedure WriteMidnight(Writer: TWriter);
  protected
    procedure DefineProperties(Filer: TFiler); override;
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    /// Aucune heure choisie (l'heure s'affiche en « heure : minute »)
    procedure Clear;
    function IsEmpty: Boolean;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property ClockFormat: TWUIClockFormat read FClockFormat write SetClockFormat default cfDefault;
    property Header: string read FHeader write SetHeader;
    property MinuteIncrement: Integer read FMinuteIncrement write SetMinuteIncrement default 1;
    /// Heure choisie (partie heure seulement)
    property Time: TTime read GetTime write SetTime stored IsTimeStored;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- ToggleButton
  /// Bouton à deux états (ToggleButton)
  /// Base des boutons à contenu icône + texte (ToggleButton, boutons à menu,
  /// RepeatButton) : Glyph, contenu natif, nom accessible
  TWUICustomGlyphButton = class(TWUIControl)
  private
    FGlyph: string;
    procedure SetGlyph(const Value: string);
  protected
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure CaptionChanged; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Caption;
    /// Icône à gauche du texte (symbole WinUI ou code hexa)
    property Glyph: string read FGlyph write SetGlyph;
  end;

  TWUIToggleButton = class(TWUICustomGlyphButton)
  private
    FChecked: Boolean;
    procedure SetChecked(const Value: Boolean);
    function GetChecked: Boolean;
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
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property Checked: Boolean read GetChecked write SetChecked default False;
    property OnClick;
  end;

  // ---------------------------------------------------------------- DropDownButton / SplitButton
  /// Base des boutons à menu : le menu est un TWUIContextMenu
  TWUICustomMenuButton = class(TWUICustomGlyphButton)
  private
    FDropDownMenu: TWUICustomContextFlyout;
    procedure SetDropDownMenu(const Value: TWUICustomContextFlyout);
  protected
    procedure PeerCreated; override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure PaintButton(C: Vcl.Graphics.TCanvas; R: TRect; Split: Boolean);
  public
    constructor Create(AOwner: TComponent); override;
    procedure DetachPeer; override;
  published
    /// Menu affiché sous le bouton : TWUIContextMenu ou TWUICommandBarFlyout
    property DropDownMenu: TWUICustomContextFlyout read FDropDownMenu write SetDropDownMenu;
  end;

  /// Bouton qui ouvre un menu (DropDownButton)
  TWUIDropDownButton = class(TWUICustomMenuButton)
  protected
    function XamlTag: string; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  end;

  /// Bouton avec action principale (OnClick) et menu (flèche) : SplitButton
  TWUISplitButton = class(TWUICustomMenuButton)
  protected
    function XamlTag: string; override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property OnClick;
  end;

  /// SplitButton à deux états (ToggleSplitButton) : la partie principale bascule
  /// IsChecked, la flèche ouvre le menu
  TWUIToggleSplitButton = class(TWUICustomMenuButton)
  private
    FIsChecked: Boolean;
    FOnChange: TNotifyEvent;
    function GetIsChecked: Boolean;
    procedure SetIsChecked(const Value: Boolean);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property IsChecked: Boolean read GetIsChecked write SetIsChecked default False;
    /// IsChecked changé (par l'utilisateur ou par code)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnClick;
  end;

  // ---------------------------------------------------------------- RepeatButton
  /// Bouton qui répète OnClick tant qu'il reste enfoncé (RepeatButton) :
  /// premier clic, puis Delay ms, puis un clic toutes les Interval ms
  TWUIRepeatButton = class(TWUICustomGlyphButton)
  private
    FDelay: Integer;
    FInterval: Integer;
    procedure SetDelay(const Value: Integer);
    procedure SetInterval(const Value: Integer);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Attente avant la répétition, en millisecondes (natif : 250)
    property Delay: Integer read FDelay write SetDelay default 250;
    /// Intervalle entre deux répétitions, en millisecondes (natif : 33)
    property Interval: Integer read FInterval write SetInterval default 33;
    property OnClick;
  end;

  // ---------------------------------------------------------------- RatingControl
  /// Notation par étoiles (RatingControl)
  TWUIRating = class(TWUIControl)
  private
    FValue: Double;
    FMaxRating: Integer;
    FCaption: string;
    FAllowClear: Boolean;
    FReadOnly: Boolean;
    FPlaceholderValue: Double;
    FOnChange: TNotifyEvent;
    function GetValue: Double;
    procedure SetValue(const Value: Double);
    procedure SetMaxRating(const Value: Integer);
    procedure SetCaption(const Value: string);
    procedure SetAllowClear(const Value: Boolean);
    procedure SetReadOnly(const Value: Boolean);
    procedure SetPlaceholderValue(const Value: Double);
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
    /// Un nouveau clic sur la note actuelle l'efface (Value = -1)
    property AllowClear: Boolean read FAllowClear write SetAllowClear default True;
    /// Texte à droite des étoiles
    property Caption: string read FCaption write SetCaption;
    property MaxRating: Integer read FMaxRating write SetMaxRating default 5;
    /// Note affichée en gris tant que Value = -1 (ex. moyenne des avis)
    property PlaceholderValue: Double read FPlaceholderValue write SetPlaceholderValue;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;
    /// Note (1..MaxRating) ; -1 = aucune
    property Value: Double read GetValue write SetValue;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- AutoSuggestBox
  TWUITextEvent = procedure(Sender: TObject; const AText: string) of object;

  /// Zone de recherche avec suggestions (AutoSuggestBox)
  TWUIAutoSuggestBox = class(TWUIControl)
  private
    FText: string;
    FTextHint: string;
    FHeader: string;
    FGlyph: string;
    FSuggestions: TStringList;
    FAutoFilter: Boolean;
    FSource: IInspectable;   // ItemsSource : suggestions affichées
    FSourceOwner: IInspectable; // ItemsControl propriétaire de FSource (à garder vivant)
    FOnChange: TNotifyEvent;
    FOnSubmit: TWUITextEvent;
    FOnSuggestionChosen: TWUITextEvent;
    function GetText: string;
    procedure SetText(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetGlyph(const Value: string);
    procedure SetSuggestions(const Value: TStringList);
    procedure SuggestionsChanged(Sender: TObject);
    procedure FilterSuggestions;
    procedure UserTextChanged(ATyped: Boolean);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Remplace la liste affichée (suggestions calculées par code, AutoFilter = False)
    procedure ShowSuggestions(const AItems: array of string);
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Filtre Suggestions selon le texte saisi (contient, sans casse)
    property AutoFilter: Boolean read FAutoFilter write FAutoFilter default True;
    /// Icône du bouton de recherche (défaut : Find, la loupe)
    property Glyph: string read FGlyph write SetGlyph;
    property Header: string read FHeader write SetHeader;
    property Suggestions: TStringList read FSuggestions write SetSuggestions;
    property Text: string read GetText write SetText;
    property TextHint: string read FTextHint write SetTextHint;
    /// Texte modifié par l'utilisateur
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Entrée ou clic sur la loupe
    property OnSubmit: TWUITextEvent read FOnSubmit write FOnSubmit;
    /// Suggestion choisie dans la liste
    property OnSuggestionChosen: TWUITextEvent read FOnSuggestionChosen write FOnSuggestionChosen;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  System.DateUtils,
  System.Win.WinRT,
  Winapi.Foundation,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop,
  WinUI.Xaml.Lang;

const
  // textes visibles (EN/FR/DE/JA) : nom accessible, aperçu de conception
  sRatingName: TXamlText = (EN: 'Rating'; FR: 'Note'; DE: 'Bewertung'; JA: '評価');
  sDayPart: TXamlText = (EN: 'day'; FR: 'jour'; DE: 'Tag'; JA: '日');
  sMonthPart: TXamlText = (EN: 'month'; FR: 'mois'; DE: 'Monat'; JA: '月');
  sYearPart: TXamlText = (EN: 'year'; FR: 'année'; DE: 'Jahr'; JA: '年');
  sHourPart: TXamlText = (EN: 'hour'; FR: 'heure'; DE: 'Stunde'; JA: '時');
  sMinutePart: TXamlText = (EN: 'minute'; FR: 'minute'; DE: 'Minute'; JA: '分');

const
  TICKS_PER_DAY = Int64(864000000000);   // TimeSpan : unités de 100 ns

function TimeToSpan(T: TTime): TimeSpan;
begin
  Result.Duration := Round(Frac(T) * TICKS_PER_DAY);
end;

function SpanToTime(const S: TimeSpan): TTime;
begin
  Result := Frac(S.Duration / TICKS_PER_DAY);
end;

// Contenu d'un bouton : texte, avec une icône à gauche si Glyph
function ButtonContentXaml(const ACaption, AGlyph: string; Standalone: Boolean): string;
var
  G: Integer;
  NS: string;
begin
  G := WUIIconGlyph(AGlyph);
  if Standalone then
    NS := ' ' + WUI_XMLNS
  else
    NS := '';
  if G = 0 then
    Result := '<TextBlock' + NS + ' Text="' + WUIXamlText(ACaption) + '"/>'
  else
  begin
    Result := '<StackPanel' + NS + ' Orientation="Horizontal" Spacing="8">' +
      '<FontIcon Glyph="&#x' + IntToHex(G, 4) + ';" FontSize="16"/>';
    if ACaption <> '' then
      Result := Result + '<TextBlock Text="' + WUIXamlText(ACaption) + '" VerticalAlignment="Center"/>';
    Result := Result + '</StackPanel>';
  end;
end;

procedure SetButtonContent(const APeer: IInspectable; const ACaption, AGlyph: string);
begin
  (APeer as IContentControl).Content :=
    WUILoadXaml(ButtonContentXaml(ACaption, AGlyph, True));
  // nom accessible : un contenu icône + texte n'en fournit pas au bouton
  TAutomation_AutomationProperties.SetName(APeer as IDependencyObject, TWindowsString(ACaption));
end;

type
  TDateChangedHandler = class(TWUIProcHandler,
    TypedEventHandler_2__IDatePicker__IDatePickerSelectedValueChangedEventArgs)
  public
    procedure Invoke(sender: IDatePicker; args: IDatePickerSelectedValueChangedEventArgs); safecall;
  end;

  TTimeChangedHandler = class(TWUIProcHandler,
    TypedEventHandler_2__ITimePicker__ITimePickerSelectedValueChangedEventArgs)
  public
    procedure Invoke(sender: ITimePicker; args: ITimePickerSelectedValueChangedEventArgs); safecall;
  end;

  TPropertyChangedHandler = class(TWUIProcHandler, DependencyPropertyChangedCallback)
  public
    procedure Invoke(sender: IDependencyObject; dp: IDependencyProperty); safecall;
  end;

  TSplitClickHandler = class(TWUIProcHandler, TypedEventHandler_2__ISplitButton__ISplitButtonClickEventArgs)
  public
    procedure Invoke(sender: ISplitButton; args: ISplitButtonClickEventArgs); safecall;
  end;

  // Fire(True) : saisie de l'utilisateur ; Fire(False) : suggestion choisie
  TSuggestTextHandler = class(TWUIProcHandler<Boolean>,
    TypedEventHandler_2__IAutoSuggestBox__IAutoSuggestBoxTextChangedEventArgs)
  public
    procedure Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxTextChangedEventArgs); safecall;
  end;

  TSuggestQueryHandler = class(TWUIProcHandler<string>,
    TypedEventHandler_2__IAutoSuggestBox__IAutoSuggestBoxQuerySubmittedEventArgs)
  public
    procedure Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxQuerySubmittedEventArgs); safecall;
  end;

  TSuggestChosenHandler = class(TWUIProcHandler<string>,
    TypedEventHandler_2__IAutoSuggestBox__IAutoSuggestBoxSuggestionChosenEventArgs)
  public
    procedure Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxSuggestionChosenEventArgs); safecall;
  end;

procedure TDateChangedHandler.Invoke(sender: IDatePicker; args: IDatePickerSelectedValueChangedEventArgs);
begin
  Fire;
end;

procedure TTimeChangedHandler.Invoke(sender: ITimePicker; args: ITimePickerSelectedValueChangedEventArgs);
begin
  Fire;
end;

procedure TPropertyChangedHandler.Invoke(sender: IDependencyObject; dp: IDependencyProperty);
begin
  Fire;
end;

procedure TSplitClickHandler.Invoke(sender: ISplitButton; args: ISplitButtonClickEventArgs);
begin
  Fire;
end;

// Seuls les changements de l'utilisateur comptent (pas ceux faits par code)
procedure TSuggestTextHandler.Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxTextChangedEventArgs);
begin
  case args.Reason of
    AutoSuggestionBoxTextChangeReason.UserInput: Fire(True);
    AutoSuggestionBoxTextChangeReason.SuggestionChosen: Fire(False);
  end;
end;

procedure TSuggestQueryHandler.Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxQuerySubmittedEventArgs);
begin
  Fire(WUIHStr(args.QueryText));
end;

procedure TSuggestChosenHandler.Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxSuggestionChosenEventArgs);
begin
  Fire(WUIUnboxString(args.SelectedItem));
end;

{ TWUITimePicker }

{ TWUIDateSpinner }

constructor TWUIDateSpinner.Create(AOwner: TComponent);
begin
  inherited;
  FDayVisible := True;
  FMonthVisible := True;
  FYearVisible := True;
  SetBounds(0, 0, 296, 32);
end;

function TWUIDateSpinner.XamlTag: string;
begin
  Result := 'DatePicker';
end;

procedure TWUIDateSpinner.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if not FDayVisible then
    AttrBool(SB, 'DayVisible', False);
  if not FMonthVisible then
    AttrBool(SB, 'MonthVisible', False);
  if not FYearVisible then
    AttrBool(SB, 'YearVisible', False);
end;

procedure TWUIDateSpinner.ApplyDate;
begin
  CodeChange(
    procedure
    begin
      if FDate = 0 then
        (Peer as IDatePicker).SelectedDate := nil
      else
        (Peer as IDatePicker).SelectedDate :=
          TPropertyValue.CreateDateTime(WUIDateToWinRT(FDate)) as IReference_1__DateTime;
    end);
end;

// Bornes en milieu d'année : un décalage horaire ne change pas l'année. Par code :
// une date ramenée dans les nouvelles bornes par WinUI n'est pas une saisie
procedure TWUIDateSpinner.ApplyYearRange;
begin
  CodeChange(
    procedure
    begin
      if FMinYear > 0 then
        (Peer as IDatePicker).MinYear := WUIDateToWinRT(EncodeDate(FMinYear, 7, 1));
      if FMaxYear > 0 then
        (Peer as IDatePicker).MaxYear := WUIDateToWinRT(EncodeDate(FMaxYear, 7, 1));
    end);
end;

procedure TWUIDateSpinner.PeerCreated;
begin
  ApplyYearRange;
  ApplyDate;
  (Peer as IDatePicker).add_SelectedDateChanged(TDateChangedHandler.Create(
    procedure
    begin
      var D := GetDate;
      // saisie de l'utilisateur : la valeur Delphi n'était pas encore à jour ;
      // date ramenée dans les bornes par WinUI (CodeChange) : suivie sans OnChange
      if D <> FDate then
      begin
        FDate := D;
        if not IsUserChange then
          Exit;
        if Assigned(FOnChange) then
          FOnChange(Self);
        ObserverValueChanged(True);
      end;
    end, Alive));
end;

procedure TWUIDateSpinner.SavePeerState;
begin
  FDate := GetDate;
end;

function TWUIDateSpinner.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUIDateSpinner.GetDate: TDate;
var
  R: IReference_1__DateTime;
begin
  if not IsLive then
    Exit(FDate);
  R := (Peer as IDatePicker).SelectedDate;
  if R = nil then
    Result := 0
  else
    Result := WUIWinRTToDate(R.Value);
end;

procedure TWUIDateSpinner.SetDate(const Value: TDate);
begin
  FDate := DateOf(Value);
  if IsLive then
    ApplyDate
  else
    Invalidate;
end;

function TWUIDateSpinner.IsDateStored: Boolean;
begin
  Result := FDate <> 0;
end;

function TWUIDateSpinner.IsEmpty: Boolean;
begin
  Result := Date = 0;
end;

procedure TWUIDateSpinner.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIDateSpinner.SetDayVisible(const Value: Boolean);
begin
  FDayVisible := Value;
  if IsLive then
    (Peer as IDatePicker).DayVisible := Value
  else
    Invalidate;
end;

procedure TWUIDateSpinner.SetMonthVisible(const Value: Boolean);
begin
  FMonthVisible := Value;
  if IsLive then
    (Peer as IDatePicker).MonthVisible := Value
  else
    Invalidate;
end;

procedure TWUIDateSpinner.SetYearVisible(const Value: Boolean);
begin
  FYearVisible := Value;
  if IsLive then
    (Peer as IDatePicker).YearVisible := Value
  else
    Invalidate;
end;

procedure TWUIDateSpinner.SetMinYear(const Value: Integer);
begin
  FMinYear := EnsureRange(Value, 0, 9998);
  if IsLive then
    ApplyYearRange;
end;

procedure TWUIDateSpinner.SetMaxYear(const Value: Integer);
begin
  FMaxYear := EnsureRange(Value, 0, 9998);
  if IsLive then
    ApplyYearRange;
end;

procedure TWUIDateSpinner.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Parts: TArray<string>;
  W, X: Integer;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, DesignColor(Background, clFluentFill), DesignColor(BorderColor, clFluentStroke));
  // segments jour | mois | année, comme le DatePicker (ordre de la langue de Windows)
  Parts := [];
  if FDayVisible then
    Parts := Parts + [IfThen(FDate <> 0, FormatDateTime('d', FDate), XT(sDayPart))];
  if FMonthVisible then
    Parts := Parts + [IfThen(FDate <> 0, FormatDateTime('mmmm', FDate), XT(sMonthPart))];
  if FYearVisible then
    Parts := Parts + [IfThen(FDate <> 0, FormatDateTime('yyyy', FDate), XT(sYearPart))];
  if Parts = nil then
    Exit;
  W := R.Width div Length(Parts);
  for var I := 0 to High(Parts) do
  begin
    X := R.Left + I * W;
    PaintText(C, Rect(X, R.Top, X + W, R.Bottom), Parts[I],
      IfThen(FDate <> 0, DesignColor(Foreground, clFluentText), clFluentTextSec), 14, False,
      DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    if I > 0 then
    begin
      C.Pen.Color := clFluentStroke;
      C.MoveTo(X, R.Top + 1);
      C.LineTo(X, R.Bottom - 1);
    end;
  end;
end;

{ TWUITimePicker }

constructor TWUITimePicker.Create(AOwner: TComponent);
begin
  inherited;
  FMinuteIncrement := 1;
  SetBounds(0, 0, 240, 32);
end;

function TWUITimePicker.XamlTag: string;
begin
  Result := 'TimePicker';
end;

procedure TWUITimePicker.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  case FClockFormat of
    cf24Hour: Attr(SB, 'ClockIdentifier', '24HourClock');
    cf12Hour: Attr(SB, 'ClockIdentifier', '12HourClock');
  end;
  if FMinuteIncrement > 1 then
    Attr(SB, 'MinuteIncrement', IntToStr(FMinuteIncrement));
end;

procedure TWUITimePicker.ApplyTime;
begin
  if FHasTime then
    (Peer as ITimePicker).SelectedTime :=
      TPropertyValue.CreateTimeSpan(TimeToSpan(FTime)) as IReference_1__TimeSpan
  else
    (Peer as ITimePicker).SelectedTime := nil;
end;

procedure TWUITimePicker.PeerCreated;
begin
  ApplyTime;
  (Peer as ITimePicker).add_SelectedTimeChanged(TTimeChangedHandler.Create(
    procedure
    var
      R: IReference_1__TimeSpan;
      Old: TTime;
      OldHas: Boolean;
    begin
      Old := FTime;
      OldHas := FHasTime;
      R := (Peer as ITimePicker).SelectedTime;
      FHasTime := R <> nil;
      if FHasTime then
        FTime := SpanToTime(R.Value);
      // saisie de l'utilisateur : la valeur Delphi n'était pas encore à jour
      if (FHasTime <> OldHas) or not SameValue(FTime, Old, 1 / 86400 / 2) then
      begin
        if Assigned(FOnChange) then
          FOnChange(Self);
        ObserverValueChanged(True);
      end;
    end, Alive));
end;

procedure TWUITimePicker.SavePeerState;
begin
  FTime := GetTime;
end;

function TWUITimePicker.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUITimePicker.GetTime: TTime;
var
  R: IReference_1__TimeSpan;
begin
  if IsLive then
  begin
    R := (Peer as ITimePicker).SelectedTime;
    if R <> nil then
      Exit(SpanToTime(R.Value));
    Exit(0);
  end;
  Result := FTime;
end;

procedure TWUITimePicker.SetTime(const Value: TTime);
begin
  FTime := Frac(Value);
  FHasTime := True;
  if IsLive then
    ApplyTime
  else
    Invalidate;
end;

procedure TWUITimePicker.Clear;
begin
  FHasTime := False;
  FTime := 0;
  if IsLive then
    ApplyTime
  else
    Invalidate;
end;

function TWUITimePicker.IsEmpty: Boolean;
begin
  if IsLive then
    Result := (Peer as ITimePicker).SelectedTime = nil
  else
    Result := not FHasTime;
end;

function TWUITimePicker.IsTimeStored: Boolean;
begin
  Result := FHasTime;
end;

// Time = 0 (minuit) : une propriété flottante nulle n'est jamais écrite dans le
// DFM ; sans cette marque, le sélecteur serait vide au rechargement
procedure TWUITimePicker.DefineProperties(Filer: TFiler);
begin
  inherited;
  Filer.DefineProperty('Midnight', ReadMidnight, WriteMidnight, FHasTime and (FTime = 0));
end;

procedure TWUITimePicker.ReadMidnight(Reader: TReader);
begin
  if Reader.ReadBoolean then
    Time := 0;
end;

procedure TWUITimePicker.WriteMidnight(Writer: TWriter);
begin
  Writer.WriteBoolean(True);
end;

procedure TWUITimePicker.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUITimePicker.SetClockFormat(const Value: TWUIClockFormat);
const
  Ids: array[TWUIClockFormat] of string = ('', '24HourClock', '12HourClock');
begin
  FClockFormat := Value;
  if IsLive and (Value <> cfDefault) then
    (Peer as ITimePicker).ClockIdentifier := TWindowsString(Ids[Value])
  else
    Invalidate;
end;

procedure TWUITimePicker.SetMinuteIncrement(const Value: Integer);
begin
  FMinuteIncrement := EnsureRange(Value, 1, 59);
  if IsLive then
    (Peer as ITimePicker).MinuteIncrement := FMinuteIncrement;
end;

procedure TWUITimePicker.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Parts: TArray<string>;
  W: Integer;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, DesignColor(Background, clFluentFill), DesignColor(BorderColor, clFluentStroke));
  // segments heure | minute (| AM/PM), comme le TimePicker
  if FHasTime then
  begin
    if FClockFormat = cf12Hour then
      Parts := [FormatDateTime('h', FTime), FormatDateTime('nn', FTime), FormatDateTime('am/pm', FTime)]
    else
      Parts := [FormatDateTime('hh', FTime), FormatDateTime('nn', FTime)];
  end
  else if FClockFormat = cf12Hour then
    Parts := [XT(sHourPart), XT(sMinutePart), 'AM']
  else
    Parts := [XT(sHourPart), XT(sMinutePart)];
  W := R.Width div Length(Parts);
  for var I := 0 to High(Parts) do
  begin
    PaintText(C, Rect(R.Left + I * W, R.Top, R.Left + (I + 1) * W, R.Bottom), Parts[I],
      IfThen(FHasTime, DesignColor(Foreground, clFluentText), clFluentTextSec), 14, False,
      DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    if I > 0 then
    begin
      C.Pen.Color := clFluentStroke;
      C.MoveTo(R.Left + I * W, R.Top + 1);
      C.LineTo(R.Left + I * W, R.Bottom - 1);
    end;
  end;
end;

{ TWUICustomGlyphButton }

constructor TWUICustomGlyphButton.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csSetCaption];
end;

procedure TWUICustomGlyphButton.WriteXamlAttributes(SB: TStringBuilder);
begin
  // nom accessible : un contenu icône + texte n'en fournit pas au bouton
  Attr(SB, 'AutomationProperties.Name', Caption);
end;

procedure TWUICustomGlyphButton.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append('<').Append(XamlTag).Append('.Content>').Append(ButtonContentXaml(Caption, FGlyph, False))
    .Append('</').Append(XamlTag).Append('.Content>');
end;

procedure TWUICustomGlyphButton.SetGlyph(const Value: string);
begin
  FGlyph := Value;
  if IsLive then
    SetButtonContent(Peer, Caption, FGlyph)
  else
    Invalidate;
end;

procedure TWUICustomGlyphButton.CaptionChanged;
begin
  SetButtonContent(Peer, Caption, FGlyph);
end;

{ TWUIToggleButton }

constructor TWUIToggleButton.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 120, 32);
end;

function TWUIToggleButton.XamlTag: string;
begin
  Result := 'ToggleButton';
end;

procedure TWUIToggleButton.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FChecked then
    AttrBool(SB, 'IsChecked', True);
end;

procedure TWUIToggleButton.PeerCreated;
begin
  (Peer as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      // l'utilisateur a basculé le bouton : la valeur Delphi suit
      FChecked := GetChecked;
      ObserverValueChanged(True);
      Click;
    end, Alive));
end;

procedure TWUIToggleButton.SavePeerState;
begin
  FChecked := GetChecked;
end;

function TWUIToggleButton.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUIToggleButton.GetChecked: Boolean;
var
  R: IReference_1__Boolean;
begin
  if IsLive then
  begin
    R := (Peer as Primitives_IToggleButton).IsChecked;
    Result := (R <> nil) and R.Value;
  end
  else
    Result := FChecked;
end;

procedure TWUIToggleButton.SetChecked(const Value: Boolean);
begin
  FChecked := Value;
  if IsLive then
    (Peer as Primitives_IToggleButton).IsChecked :=
      TPropertyValue.CreateBoolean(Value) as IReference_1__Boolean
  else
    Invalidate;
end;


procedure PaintButtonFace(Ctl: TWUIControl; C: Vcl.Graphics.TCanvas; R: TRect;
  const ACaption, AGlyph: string; Accent: Boolean; TextRight: Integer); forward;

procedure TWUIToggleButton.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  PaintButtonFace(Self, C, R, Caption, FGlyph, FChecked, R.Right);
end;

{ Aperçu commun des boutons }

type
  TWUIControlAccess = class(TWUIControl);

procedure PaintButtonFace(Ctl: TWUIControl; C: Vcl.Graphics.TCanvas; R: TRect;
  const ACaption, AGlyph: string; Accent: Boolean; TextRight: Integer);
var
  A: TWUIControlAccess;
  G: Integer;
  Color: TColor;
  CR, TR: TRect;
  W: Integer;
begin
  A := TWUIControlAccess(Ctl);
  // couleurs publiées (Background, Foreground, BorderColor), comme TWUIButton
  if Accent then
  begin
    A.PaintBox(C, R, A.DesignColor(A.Background, clFluentAccent),
      A.DesignColor(A.BorderColor, A.DesignColor(A.Background, clFluentAccent)));
    Color := A.DesignColor(A.Foreground, clWhite);
  end
  else
  begin
    A.PaintBox(C, R, A.DesignColor(A.Background, clFluentFill),
      A.DesignColor(A.BorderColor, clFluentStroke));
    Color := A.DesignColor(A.Foreground, clFluentText);
  end;
  G := WUIIconGlyph(AGlyph);
  CR := Rect(R.Left, R.Top, TextRight, R.Bottom);
  C.Font.Name := 'Segoe UI';
  C.Font.Height := -A.Sc(14);
  W := C.TextWidth(ACaption);
  if G <> 0 then
    Inc(W, A.Sc(24));
  TR := Rect(CR.Left + (CR.Width - W) div 2, CR.Top, CR.Left + (CR.Width + W) div 2, CR.Bottom);
  if G <> 0 then
  begin
    A.PaintGlyph(C, Rect(TR.Left, TR.Top, TR.Left + A.Sc(16), TR.Bottom), Char(G), Color, 16);
    Inc(TR.Left, A.Sc(24));
  end;
  A.PaintText(C, TR, ACaption, Color, 14);
end;

{ TWUICustomMenuButton }

constructor TWUICustomMenuButton.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 140, 32);
end;

procedure TWUICustomMenuButton.PeerCreated;
begin
  if FDropDownMenu <> nil then
    FDropDownMenu.Attach(Self, Peer, True);
end;

procedure TWUICustomMenuButton.DetachPeer;
begin
  if (FDropDownMenu <> nil) and (Peer <> nil) then
    FDropDownMenu.Detach(Peer);
  inherited;
end;

procedure TWUICustomMenuButton.SetDropDownMenu(const Value: TWUICustomContextFlyout);
begin
  if FDropDownMenu = Value then
    Exit;
  if FDropDownMenu <> nil then
  begin
    if IsLive then
      FDropDownMenu.Detach(Peer);
    FDropDownMenu.RemoveFreeNotification(Self);
  end;
  FDropDownMenu := Value;
  if FDropDownMenu <> nil then
  begin
    FDropDownMenu.FreeNotification(Self);
    if IsLive then
      FDropDownMenu.Attach(Self, Peer, True);
  end;
end;

procedure TWUICustomMenuButton.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FDropDownMenu) then
    FDropDownMenu := nil;
end;


procedure TWUICustomMenuButton.PaintButton(C: Vcl.Graphics.TCanvas; R: TRect; Split: Boolean);
var
  ArrowW: Integer;
begin
  ArrowW := Sc(32);
  PaintButtonFace(Self, C, R, Caption, FGlyph, False, R.Right - ArrowW);
  if Split then
  begin
    C.Pen.Color := clFluentStroke;
    C.MoveTo(R.Right - ArrowW, R.Top + 1);
    C.LineTo(R.Right - ArrowW, R.Bottom - 1);
  end;
  PaintGlyph(C, Rect(R.Right - ArrowW, R.Top, R.Right, R.Bottom), #$E70D, clFluentTextSec, 10);
end;

{ TWUIDropDownButton }

function TWUIDropDownButton.XamlTag: string;
begin
  Result := 'DropDownButton';
end;

procedure TWUIDropDownButton.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  PaintButton(C, R, False);
end;

{ TWUISplitButton }

function TWUISplitButton.XamlTag: string;
begin
  Result := 'SplitButton';
end;

procedure TWUISplitButton.PeerCreated;
begin
  inherited;
  (Peer as ISplitButton).add_Click(TSplitClickHandler.Create(
    procedure
    begin
      Click;
    end, Alive));
end;

procedure TWUISplitButton.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  PaintButton(C, R, True);
end;

{ TWUIToggleSplitButton }

type
  TToggleSplitCheckedHandler = class(TWUIProcHandler,
    TypedEventHandler_2__IToggleSplitButton__IToggleSplitButtonIsCheckedChangedEventArgs)
  public
    procedure Invoke(sender: IToggleSplitButton; args: IToggleSplitButtonIsCheckedChangedEventArgs); safecall;
  end;

procedure TToggleSplitCheckedHandler.Invoke(sender: IToggleSplitButton;
  args: IToggleSplitButtonIsCheckedChangedEventArgs);
begin
  Fire;
end;

function TWUIToggleSplitButton.XamlTag: string;
begin
  Result := 'ToggleSplitButton';
end;

procedure TWUIToggleSplitButton.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FIsChecked then
    AttrBool(SB, 'IsChecked', True);
end;

procedure TWUIToggleSplitButton.PeerCreated;
begin
  inherited;
  (Peer as ISplitButton).add_Click(TSplitClickHandler.Create(
    procedure
    begin
      Click;
    end, Alive));
  (Peer as IToggleSplitButton).add_IsCheckedChanged(TToggleSplitCheckedHandler.Create(
    procedure
    begin
      var V := GetIsChecked;
      if V = FIsChecked then
        Exit;
      // l'utilisateur a basculé le bouton : la valeur Delphi suit
      FIsChecked := V;
      ObserverValueChanged(True);
      if Assigned(FOnChange) then
        FOnChange(Self);
    end, Alive));
end;

procedure TWUIToggleSplitButton.SavePeerState;
begin
  FIsChecked := GetIsChecked;
end;

function TWUIToggleSplitButton.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUIToggleSplitButton.GetIsChecked: Boolean;
begin
  if IsLive then
    Result := (Peer as IToggleSplitButton).IsChecked
  else
    Result := FIsChecked;
end;

procedure TWUIToggleSplitButton.SetIsChecked(const Value: Boolean);
begin
  if Value = FIsChecked then
    Exit;
  FIsChecked := Value;
  if IsLive then
  begin
    (Peer as IToggleSplitButton).IsChecked := Value;
    if Assigned(FOnChange) then
      FOnChange(Self);
  end
  else
    Invalidate;
end;

procedure TWUIToggleSplitButton.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  ArrowW: Integer;
begin
  if not FIsChecked then
  begin
    PaintButton(C, R, True);
    Exit;
  end;
  // coché : fond accent, comme le contrôle natif
  ArrowW := Sc(32);
  PaintButtonFace(Self, C, R, Caption, Glyph, True, R.Right - ArrowW);
  C.Pen.Color := clWhite;
  C.MoveTo(R.Right - ArrowW, R.Top + 1);
  C.LineTo(R.Right - ArrowW, R.Bottom - 1);
  PaintGlyph(C, Rect(R.Right - ArrowW, R.Top, R.Right, R.Bottom), #$E70D, clWhite, 10);
end;

{ TWUIRepeatButton }

constructor TWUIRepeatButton.Create(AOwner: TComponent);
begin
  inherited;
  FDelay := 250;
  FInterval := 33;
  SetBounds(0, 0, 120, 32);
end;

function TWUIRepeatButton.XamlTag: string;
begin
  Result := 'RepeatButton';
end;

procedure TWUIRepeatButton.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FDelay <> 250 then
    Attr(SB, 'Delay', IntToStr(FDelay));
  if FInterval <> 33 then
    Attr(SB, 'Interval', IntToStr(FInterval));
end;


procedure TWUIRepeatButton.PeerCreated;
begin
  (Peer as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      Click;
    end, Alive));
end;


procedure TWUIRepeatButton.SetDelay(const Value: Integer);
begin
  FDelay := Max(Value, 0);
  if IsLive then
    (Peer as Primitives_IRepeatButton).Delay := FDelay;
end;

procedure TWUIRepeatButton.SetInterval(const Value: Integer);
begin
  FInterval := Max(Value, 1);
  if IsLive then
    (Peer as Primitives_IRepeatButton).Interval := FInterval;
end;

procedure TWUIRepeatButton.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  PaintButtonFace(Self, C, R, Caption, FGlyph, False, R.Right);
end;

{ TWUIRating }

constructor TWUIRating.Create(AOwner: TComponent);
begin
  inherited;
  FValue := -1;
  FMaxRating := 5;
  FAllowClear := True;
  FPlaceholderValue := -1;
  SetBounds(0, 0, 200, 32);
end;

function TWUIRating.XamlTag: string;
begin
  Result := 'RatingControl';
end;

procedure TWUIRating.WriteXamlAttributes(SB: TStringBuilder);
begin
  // nom accessible (le RatingControl n'en a pas par défaut)
  Attr(SB, 'AutomationProperties.Name', IfThen(FCaption <> '', FCaption, XT(sRatingName)));
  if FMaxRating <> 5 then
    Attr(SB, 'MaxRating', IntToStr(FMaxRating));
  if FCaption <> '' then
    Attr(SB, 'Caption', FCaption);
  if not FAllowClear then
    AttrBool(SB, 'IsClearEnabled', False);
  if FReadOnly then
    AttrBool(SB, 'IsReadOnly', True);
end;

procedure TWUIRating.PeerCreated;
begin
  // valeurs Double appliquées par code (le XAML les lit en simple précision)
  (Peer as IRatingControl).PlaceholderValue := FPlaceholderValue;
  (Peer as IRatingControl).Value := FValue;
  // Changement de la propriété Value, quelle qu'en soit l'origine : l'événement
  // natif ValueChanged ne part pas quand la note est modifiée par UI Automation
  // (Narrateur, outils d'accessibilité).
  (Peer as IDependencyObject).RegisterPropertyChangedCallback(TRatingControl.ValueProperty,
    TPropertyChangedHandler.Create(
      procedure
      var
        V: Double;
      begin
        V := (Peer as IRatingControl).Value;
        if not SameValue(V, FValue) then
        begin
          FValue := V;
          // note ramenée dans les bornes par WinUI (CodeChange) : suivie sans OnChange
          if not IsUserChange then
            Exit;
          ObserverValueChanged(True);
          if Assigned(FOnChange) then
            FOnChange(Self);
        end;
      end, Alive));
end;

procedure TWUIRating.SavePeerState;
begin
  FValue := GetValue;
end;

function TWUIRating.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUIRating.GetValue: Double;
begin
  if IsLive then
    Result := (Peer as IRatingControl).Value
  else
    Result := FValue;
end;

procedure TWUIRating.SetValue(const Value: Double);
begin
  FValue := Value;
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as IRatingControl).Value := Value;
      end)
  else
    Invalidate;
end;

procedure TWUIRating.SetMaxRating(const Value: Integer);
begin
  FMaxRating := Max(1, Value);
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as IRatingControl).MaxRating := FMaxRating;
      end)
  else
    Invalidate;
end;

procedure TWUIRating.SetCaption(const Value: string);
begin
  FCaption := Value;
  if IsLive then
    (Peer as IRatingControl).Caption := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIRating.SetAllowClear(const Value: Boolean);
begin
  FAllowClear := Value;
  if IsLive then
    (Peer as IRatingControl).IsClearEnabled := Value;
end;

procedure TWUIRating.SetReadOnly(const Value: Boolean);
begin
  FReadOnly := Value;
  if IsLive then
    (Peer as IRatingControl).IsReadOnly := Value;
end;

procedure TWUIRating.SetPlaceholderValue(const Value: Double);
begin
  FPlaceholderValue := Value;
  if IsLive then
    (Peer as IRatingControl).PlaceholderValue := Value
  else
    Invalidate;
end;

procedure TWUIRating.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  X, S: Integer;
  Shown: Double;
  Color: TColor;
begin
  S := Sc(28);
  X := R.Left;
  Shown := FValue;
  Color := clFluentAccent;
  if Shown < 0 then
  begin
    Shown := FPlaceholderValue;
    Color := clFluentTextHint;
  end;
  for var I := 1 to FMaxRating do
  begin
    if I <= Shown then
      PaintGlyph(C, Rect(X, R.Top, X + S, R.Bottom), #$E735, Color, 18)        // étoile pleine
    else
    begin
      PaintGlyph(C, Rect(X, R.Top, X + S, R.Bottom), #$E734, clFluentTextSec, 18); // étoile vide
      if I - Shown <= 0.5 then
        PaintGlyph(C, Rect(X, R.Top, X + S, R.Bottom), #$E7C6, Color, 18);     // demi-étoile
    end;
    Inc(X, S);
  end;
  if FCaption <> '' then
    PaintText(C, Rect(X + Sc(8), R.Top, R.Right, R.Bottom), FCaption, clFluentTextSec, 14);
end;

{ TWUIAutoSuggestBox }

constructor TWUIAutoSuggestBox.Create(AOwner: TComponent);
begin
  inherited;
  FSuggestions := TStringList.Create;
  FSuggestions.OnChange := SuggestionsChanged;
  FAutoFilter := True;
  FGlyph := 'Find';
  SetBounds(0, 0, 260, 32);
end;

destructor TWUIAutoSuggestBox.Destroy;
begin
  FreeAndNil(FSuggestions);
  inherited;
end;

function TWUIAutoSuggestBox.XamlTag: string;
begin
  Result := 'AutoSuggestBox';
end;

procedure TWUIAutoSuggestBox.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FText <> '' then
    Attr(SB, 'Text', FText);
end;

procedure TWUIAutoSuggestBox.WriteXamlContent(SB: TStringBuilder);
var
  G: Integer;
begin
  G := WUIIconGlyph(FGlyph);
  if G <> 0 then
    SB.Append('<AutoSuggestBox.QueryIcon><FontIcon Glyph="&#x').Append(IntToHex(G, 4))
      .Append(';" FontSize="14"/></AutoSuggestBox.QueryIcon>');
end;

procedure TWUIAutoSuggestBox.PeerCreated;
var
  ASB: IAutoSuggestBox;
begin
  // TextChanged vient d'un TextBox interne, livré de façon asynchrone : le témoin
  // de vie écarte les événements arrivés après la destruction (comme TWUIEdit)
  var A := Alive;
  ASB := Peer as IAutoSuggestBox;
  ASB.add_TextChanged(TSuggestTextHandler.Create(
    procedure(ATyped: Boolean)
    begin
      UserTextChanged(ATyped);
    end, A));
  ASB.add_QuerySubmitted(TSuggestQueryHandler.Create(
    procedure(AText: string)
    begin
      FText := AText;
      ObserverValueCommit;
      if Assigned(FOnSubmit) then
        FOnSubmit(Self, AText);
    end, A));
  ASB.add_SuggestionChosen(TSuggestChosenHandler.Create(
    procedure(AText: string)
    begin
      if Assigned(FOnSuggestionChosen) then
        FOnSuggestionChosen(Self, AText);
    end, A));
  // saisie validée en quittant le champ, comme TWUIEdit (LiveBindings)
  (Peer as IUIElement).add_LostFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      ObserverValueCommit;
    end, A));
end;

// ATyped : saisie (liste filtrée) ; sinon texte de la suggestion choisie
procedure TWUIAutoSuggestBox.UserTextChanged(ATyped: Boolean);
begin
  FText := GetText;
  if ATyped and FAutoFilter then
    FilterSuggestions;
  ObserverValueChanged(False);
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

// Suggestions contenant le texte saisi (sans casse) ; rien si le texte est vide
procedure TWUIAutoSuggestBox.FilterSuggestions;
var
  Matches: TArray<string>;
begin
  Matches := nil;
  if FText <> '' then
    for var S in FSuggestions do
      if ContainsText(S, FText) then
        Matches := Matches + [S];
  ShowSuggestions(Matches);
end;

procedure TWUIAutoSuggestBox.ShowSuggestions(const AItems: array of string);
var
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
begin
  if not IsLive then
    Exit;
  // Le modèle de l'AutoSuggestBox affiche ItemsSource (pas Items). Collection
  // observable WinUI : celle d'un ItemsControl créé pour cela (gardé vivant :
  // sinon la collection lève E_UNEXPECTED à la modification suivante).
  if FSource = nil then
  begin
    FSourceOwner := WUILoadXaml('<ItemsControl ' + WUI_XMLNS + '/>');
    FSource := (FSourceOwner as IItemsControl).Items;
    (Peer as IItemsControl).ItemsSource := FSource;
  end;
  Vec := FSource as Winapi.CommonTypes.IVector_1__IInspectable;
  Vec.Clear;
  for var S in AItems do
    Vec.Append(WUIBoxString(S));
  (Peer as IAutoSuggestBox).IsSuggestionListOpen := Length(AItems) > 0;end;

procedure TWUIAutoSuggestBox.SuggestionsChanged(Sender: TObject);
begin
  if IsLive and FAutoFilter and (FText <> '') then
    FilterSuggestions;
end;

procedure TWUIAutoSuggestBox.SavePeerState;
begin
  FText := GetText;
end;

procedure TWUIAutoSuggestBox.DetachPeer;
begin
  inherited;
  // après SavePeerState, même s'il a échoué : le contrôle recréé aura sa propre liste
  FSource := nil;
  FSourceOwner := nil;
end;

function TWUIAutoSuggestBox.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUIAutoSuggestBox.GetText: string;
begin
  if IsLive then
    Result := WUIHStr((Peer as IAutoSuggestBox).Text)
  else
    Result := FText;
end;

procedure TWUIAutoSuggestBox.SetText(const Value: string);
begin
  FText := Value;
  if IsLive then
    (Peer as IAutoSuggestBox).Text := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIAutoSuggestBox.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIAutoSuggestBox.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIAutoSuggestBox.SetGlyph(const Value: string);
var
  G: Integer;
begin
  FGlyph := Value;
  if IsLive then
  begin
    G := WUIIconGlyph(Value);
    if G = 0 then
      (Peer as IAutoSuggestBox).QueryIcon := nil
    else
      (Peer as IAutoSuggestBox).QueryIcon := WUILoadXaml(
        '<FontIcon ' + WUI_XMLNS + ' Glyph="&#x' + IntToHex(G, 4) + ';" FontSize="14"/>') as IIconElement;
  end
  else
    Invalidate;
end;

procedure TWUIAutoSuggestBox.SetSuggestions(const Value: TStringList);
begin
  FSuggestions.Assign(Value);
end;

function TWUIAutoSuggestBox.CompactHeight: Integer;
begin
  Result := 24;   // TextBox interne (TextControlThemeMinHeight compact)
end;

procedure TWUIAutoSuggestBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  TR: TRect;
  G: Integer;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, DesignColor(Background, clFluentFill), DesignColor(BorderColor, clFluentStroke));
  TR := R;
  InflateRect(TR, -Sc(11), 0);
  if FText <> '' then
    PaintText(C, TR, FText, DesignColor(Foreground, clFluentText))
  else
    PaintText(C, TR, FTextHint, clFluentTextSec);
  G := WUIIconGlyph(FGlyph);
  if G <> 0 then
    PaintGlyph(C, Rect(R.Right - Sc(36), R.Top, R.Right - Sc(4), R.Bottom), Char(G), clFluentTextSec, 14);
end;

end.
