{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles du designer                               }
{                                                       }
{*******************************************************}

unit WinUI.Controls.Edits;

{ Saisie : TWUIEdit, TWUIMemo, TWUIPasswordEdit, TWUINumberBox, TWUIDatePicker.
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
  WinUI.Controls.Base;

type
  TWUIEdit = class(TWUIControl)
  private
    FText: string;
    FTextHint: string;
    FHeader: string;
    FDescription: string;
    FReadOnly: Boolean;
    FMaxLength: Integer;
    FCharCase: TEditCharCase;
    FOnChange: TNotifyEvent;
    FOnTextChanging: TWUITextChangingEvent;
    function GetText: string;
    procedure SetText(const Value: string);
    procedure SetCharCase(const Value: TEditCharCase);
    procedure SetTextHint(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetDescription(const Value: string);
    procedure SetMaxLength(const Value: Integer);
    procedure SetReadOnly(const Value: Boolean);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
    function IsMultiLine: Boolean; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    function LiveAutoHeight: Boolean; override;
    function GrowsWithText: Boolean; override;
    /// Sélectionne tout le texte (TextBox.SelectAll natif) ; sans effet tant que la
    /// fenêtre n'est pas affichée
    procedure SelectAll;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Casse imposée à la frappe (TextBox.CharacterCasing natif)
    property CharCase: TEditCharCase read FCharCase write SetCharCase default ecNormal;
    property Header: string read FHeader write SetHeader;
    /// Texte d'aide sous le champ (TextBox.Description natif) : consigne, ou message
    /// de validation affiché par code
    property Description: string read FDescription write SetDescription;
    property MaxLength: Integer read FMaxLength write SetMaxLength default 0;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;
    property Text: string read GetText write SetText;
    property TextHint: string read FTextHint write SetTextHint;
    /// Texte changé (TextChanged natif) : asynchrone, après le changement
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Texte en train de changer (TextChanging natif) : synchrone, pendant le changement,
    /// pour une saisie comme pour un Text := par code (Text y vaut déjà le nouveau
    /// texte) ; rien si le texte ne change pas, ni tant que la fenêtre n'est pas affichée
    /// (pas encore de TextBox). Pour réagir avant l'affichage : mise en forme,
    /// validation, champ lié tenu à jour
    property OnTextChanging: TWUITextChangingEvent read FOnTextChanging write FOnTextChanging;
    /// Touche enfoncée dans le champ (PreviewKeyDown : Entrée comprise) ; Key := 0 la consomme
    property OnKeyDown;
  end;

  // ---------------------------------------------------------------- Memo
  TWUIMemo = class(TWUIEdit)
  protected
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    function IsMultiLine: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  // ---------------------------------------------------------------- PasswordEdit
  TWUIPasswordEdit = class(TWUIControl)
  private
    FPassword: string;
    FTextHint: string;
    FHeader: string;
    FOnChange: TNotifyEvent;
    function GetPassword: string;
    procedure SetPassword(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetHeader(const Value: string);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property Header: string read FHeader write SetHeader;
    property Password: string read GetPassword write SetPassword;
    property TextHint: string read FTextHint write SetTextHint;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  /// Champ de date à calendrier déroulant (CalendarDatePicker)
  TWUIDatePicker = class(TWUIControl)
  private
    FDate: TDate;
    FHeader: string;
    FTextHint: string;
    FDescription: string;
    FDateFormat: string;
    FDayOfWeekFormat: string;
    FDisplayMode: TWUICalendarDisplayMode;
    FFirstDayOfWeek: TWUIFirstDayOfWeek;
    FIsGroupLabelVisible: Boolean;
    FIsOutOfScopeEnabled: Boolean;
    FIsTodayHighlighted: Boolean;
    FMinDate: TDate;
    FMaxDate: TDate;
    FOnChange: TNotifyEvent;
    FOnOpened: TNotifyEvent;
    FOnClosed: TNotifyEvent;
    function GetDate: TDate;
    procedure SetDate(const Value: TDate);
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetDescription(const Value: string);
    procedure SetDateFormat(const Value: string);
    procedure SetDayOfWeekFormat(const Value: string);
    procedure SetDisplayMode(const Value: TWUICalendarDisplayMode);
    procedure SetFirstDayOfWeek(const Value: TWUIFirstDayOfWeek);
    procedure SetIsGroupLabelVisible(const Value: Boolean);
    procedure SetIsOutOfScopeEnabled(const Value: Boolean);
    procedure SetIsTodayHighlighted(const Value: Boolean);
    procedure SetMinDate(const Value: TDate);
    procedure SetMaxDate(const Value: TDate);
    function GetIsCalendarOpen: Boolean;
    procedure SetIsCalendarOpen(const Value: Boolean);
    procedure ApplyRange;
    function IsDateStored: Boolean;
  protected
    function XamlTag: string; override;
    function GrowsWithText: Boolean; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    /// True si aucune date n'est choisie (Date = 0)
    function IsEmpty: Boolean;
    /// Calendrier déroulé (lecture et écriture)
    property IsCalendarOpen: Boolean read GetIsCalendarOpen write SetIsCalendarOpen;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Date choisie (partie date seulement) ; 0 = aucune
    property Date: TDate read GetDate write SetDate stored IsDateStored;
    /// Format de la date affichée, au format WinRT (ex. « {day.integer}/{month.integer}/{year.full} ») ;
    /// vide = date courte du système
    property DateFormat: string read FDateFormat write SetDateFormat;
    /// Format des noms de jours du calendrier (ex. « {dayofweek.abbreviated(2)} »)
    property DayOfWeekFormat: string read FDayOfWeekFormat write SetDayOfWeekFormat;
    /// Texte d'aide sous le champ
    property Description: string read FDescription write SetDescription;
    property DisplayMode: TWUICalendarDisplayMode read FDisplayMode write SetDisplayMode default cdmMonth;
    property FirstDayOfWeek: TWUIFirstDayOfWeek read FFirstDayOfWeek write SetFirstDayOfWeek default fdwDefault;
    property Header: string read FHeader write SetHeader;
    /// Nom du mois (ou de l'année) en tête de chaque bloc du calendrier
    property IsGroupLabelVisible: Boolean read FIsGroupLabelVisible write SetIsGroupLabelVisible default False;
    /// Jours hors du mois affiché en grisé
    property IsOutOfScopeEnabled: Boolean read FIsOutOfScopeEnabled write SetIsOutOfScopeEnabled default True;
    property IsTodayHighlighted: Boolean read FIsTodayHighlighted write SetIsTodayHighlighted default True;
    /// Bornes du calendrier (0 = celles de Windows, 100 ans autour d'aujourd'hui)
    property MaxDate: TDate read FMaxDate write SetMaxDate;
    property MinDate: TDate read FMinDate write SetMinDate;
    property TextHint: string read FTextHint write SetTextHint;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Calendrier déroulé, puis refermé
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
    property OnOpened: TNotifyEvent read FOnOpened write FOnOpened;
  end;

  TWUINumberBox = class(TWUIControl)
  private
    FValue: Double;
    FMin: Double;
    FMax: Double;
    FIncrement: Double;
    FHeader: string;
    FTextHint: string;
    FSpinButtons: TWUISpinButtons;
    FDecimals: Integer;
    FNativeFormatter: IInspectable;   // formateur d'origine du NumberBox (Decimals = -1)
    FOnChange: TNotifyEvent;
    procedure SetDecimals(const Value: Integer);
    procedure ApplyFormat;
    function GetValue: Double;
    procedure SetValue(const Value: Double);
    procedure SetMin(const Value: Double);
    procedure SetMax(const Value: Double);
    procedure SetIncrement(const Value: Double);
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetSpinButtons(const Value: TWUISpinButtons);
    function IsValueStored: Boolean;
    function IsMinStored: Boolean;
    function IsMaxStored: Boolean;
    function IsIncrementStored: Boolean;
    function HasRange: Boolean;
    procedure ApplyRange;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Valeur saisie (0 si le champ est vide)
    property Value: Double read GetValue write SetValue stored IsValueStored;
    /// Bornes ; Min = Max = 0 : pas de limite
    property Min: Double read FMin write SetMin stored IsMinStored;
    property Max: Double read FMax write SetMax stored IsMaxStored;
    /// Pas des boutons haut/bas et des flèches du clavier
    property Increment: Double read FIncrement write SetIncrement stored IsIncrementStored;
    property Header: string read FHeader write SetHeader;
    property TextHint: string read FTextHint write SetTextHint;
    property SpinButtons: TWUISpinButtons read FSpinButtons write SetSpinButtons default sbInline;
    /// Nombre de décimales affichées et saisies, valeur arrondie (NumberFormatter
    /// natif : DecimalFormatter + arrondi) ; 0 : entiers ; -1 : format par défaut de WinUI
    property Decimals: Integer read FDecimals write SetDecimals default -1;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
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
  WinUI.Controls.Text, WinUI.Controls.Buttons, WinUI.Controls.Lists, WinUI.Controls.Ranges, WinUI.Controls.Containers;

constructor TWUIEdit.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 32);
end;

function TWUIEdit.XamlTag: string;
begin
  Result := 'TextBox';
end;

function TWUIEdit.IsMultiLine: Boolean;
begin
  Result := False;
end;

procedure TWUIEdit.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Text', FText);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FDescription <> '' then
    Attr(SB, 'Description', FDescription);
  if FReadOnly then
    AttrBool(SB, 'IsReadOnly', True);
  if FMaxLength > 0 then
    Attr(SB, 'MaxLength', IntToStr(FMaxLength));
  case FCharCase of
    ecUpperCase: Attr(SB, 'CharacterCasing', 'Upper');
    ecLowerCase: Attr(SB, 'CharacterCasing', 'Lower');
  end;
end;

procedure TWUIEdit.SetCharCase(const Value: TEditCharCase);
const
  Native: array[TEditCharCase] of CharacterCasing = (CharacterCasing.Normal, CharacterCasing.Upper,
    CharacterCasing.Lower);
begin
  FCharCase := Value;
  if IsLive then
    (Peer as ITextBox).CharacterCasing_ := Native[Value];
end;

procedure TWUIEdit.SelectAll;
begin
  if IsLive then
    (Peer as ITextBox).SelectAll;
end;

procedure TWUIEdit.PeerCreated;
begin
  var A := Alive;
  (Peer as ITextBox).add_TextChanged(TWUITextChangedHandler.Create(
    procedure
    begin
      if not A.IsAlive then
        Exit;
      // TextChanged est asynchrone : un texte différent du dernier connu
      // vient de l'utilisateur (Text := … met FText à jour avant)
      var S := GetText;
      if S <> FText then
      begin
        FText := S;
        ObserverValueChanged(False);
      end;
      if Assigned(FOnChange) then
        FOnChange(Self);
    end));
  (Peer as ITextBox).add_TextChanging(TWUITextChangingHandler.Create(
    procedure(IsContentChanging: Boolean)
    begin
      if A.IsAlive and Assigned(FOnTextChanging) then
        FOnTextChanging(Self, IsContentChanging);
    end, A));
  // Aussi livré quand la fenêtre se ferme, contrôle déjà détruit
  (Peer as IUIElement).add_LostFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      if A.IsAlive then
        ObserverValueCommit;   // OnExit : TWUIControl.HookFocus, ajouté après
    end));
end;

function TWUIEdit.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUIEdit.SavePeerState;
begin
  FText := GetText;
end;

function TWUIEdit.GetText: string;
begin
  if IsLive then
    Result := WUIHStr((Peer as ITextBox).Text)
  else
    Result := FText;
end;

procedure TWUIEdit.SetText(const Value: string);
begin
  FText := Value;
  if IsLive then
    (Peer as ITextBox).Text := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIEdit.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

// Champ d'une ligne dont la hauteur laisse la place d'une Description : hauteur
// naturelle (la zone de saisie n'est pas étirée ; le texte d'aide, affiché ou
// retiré par code, prend la place réservée en dessous)
function TWUIEdit.GrowsWithText: Boolean;
begin
  Result := not IsMultiLine;
end;

function TWUIEdit.LiveAutoHeight: Boolean;
begin
  Result := not IsMultiLine and
    (Height >= Sc(LineHeight + 20) + IfThen(FHeader <> '', Sc(28), 0));
end;

procedure TWUIEdit.SetDescription(const Value: string);
begin
  // conception : la hauteur suit l'ajout ou le retrait du texte d'aide
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    not IsMultiLine and ((FDescription = '') <> (Value = '')) then
    if Value <> '' then
      Height := Height + Sc(24)
    else
      Height := Height - Sc(24);
  FDescription := Value;
  if IsLive then
    (Peer as ITextBox).Description := WUIBoxString(Value)
  else
    Invalidate;
end;

procedure TWUIEdit.SetMaxLength(const Value: Integer);
begin
  FMaxLength := Value;
  if IsLive then
    (Peer as ITextBox).MaxLength := Value;
end;

procedure TWUIEdit.SetReadOnly(const Value: Boolean);
begin
  FReadOnly := Value;
  if IsLive then
    (Peer as ITextBox).IsReadOnly := Value;
end;

procedure TWUIEdit.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIEdit.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Flags: Cardinal;
begin
  PaintHeader(C, R, FHeader);
  // texte d'aide sous le champ (Description)
  if (FDescription <> '') and (R.Height >= Sc(LineHeight + 20)) then
  begin
    PaintText(C, Rect(R.Left, R.Bottom - Sc(20), R.Right, R.Bottom), FDescription,
      clFluentTextSec, 12, False, DT_LEFT or DT_TOP or DT_SINGLELINE);
    R.Bottom := R.Bottom - Sc(24);
  end;
  PaintBox(C, R, clFluentFill, clFluentStroke);
  C.Pen.Color := clFluentStrokeStr;
  C.MoveTo(R.Left + Sc(2), R.Bottom - 1);
  C.LineTo(R.Right - Sc(2), R.Bottom - 1);
  InflateRect(R, -Sc(11), -Sc(5));
  if IsMultiLine then
    Flags := DT_LEFT or DT_TOP or DT_WORDBREAK
  else
    Flags := DT_LEFT or DT_VCENTER or DT_SINGLELINE;
  if FText <> '' then
    PaintText(C, R, FText, clFluentText, 14, False, Flags)
  else
    PaintText(C, R, FTextHint, clFluentTextHint, 14, False, Flags);
end;

constructor TWUIMemo.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 250, 120);
end;

function TWUIMemo.IsMultiLine: Boolean;
begin
  Result := True;
end;

procedure TWUIMemo.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  AttrBool(SB, 'AcceptsReturn', True);
  Attr(SB, 'TextWrapping', 'Wrap');
  Attr(SB, 'ScrollViewer.VerticalScrollBarVisibility', 'Auto');
end;

constructor TWUIPasswordEdit.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 32);
end;

function TWUIPasswordEdit.XamlTag: string;
begin
  Result := 'PasswordBox';
end;

procedure TWUIPasswordEdit.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Password', FPassword);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
end;

procedure TWUIPasswordEdit.PeerCreated;
begin
  var A := Alive;
  (Peer as IPasswordBox).add_PasswordChanged(TWUIRoutedHandler.Create(
    procedure
    begin
      if not A.IsAlive then
        Exit;
      var S := GetPassword;
      if S <> FPassword then
      begin
        FPassword := S;
        ObserverValueChanged(False);
      end;
      if Assigned(FOnChange) then
        FOnChange(Self);
    end));
  (Peer as IUIElement).add_LostFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      if A.IsAlive then
        ObserverValueCommit;
    end));
end;

function TWUIPasswordEdit.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUIPasswordEdit.SavePeerState;
begin
  FPassword := GetPassword;
end;

function TWUIPasswordEdit.GetPassword: string;
begin
  if IsLive then
    Result := WUIHStr((Peer as IPasswordBox).Password)
  else
    Result := FPassword;
end;

procedure TWUIPasswordEdit.SetPassword(const Value: string);
begin
  FPassword := Value;
  if IsLive then
    (Peer as IPasswordBox).Password := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIPasswordEdit.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIPasswordEdit.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIPasswordEdit.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  C.Pen.Color := clFluentStrokeStr;
  C.MoveTo(R.Left + Sc(2), R.Bottom - 1);
  C.LineTo(R.Right - Sc(2), R.Bottom - 1);
  InflateRect(R, -Sc(11), -Sc(5));
  if FPassword <> '' then
    PaintText(C, R, StringOfChar(#$25CF, Length(FPassword)), clFluentText)
  else
    PaintText(C, R, FTextHint, clFluentTextHint);
end;

const
  CalendarDisplayModes: array[TWUICalendarDisplayMode] of string = ('Month', 'Year', 'Decade');
  FirstDaysOfWeek: array[TWUIFirstDayOfWeek] of string = ('', 'Sunday', 'Monday', 'Tuesday',
    'Wednesday', 'Thursday', 'Friday', 'Saturday');

constructor TWUIDatePicker.Create(AOwner: TComponent);
begin
  inherited;
  FIsOutOfScopeEnabled := True;
  FIsTodayHighlighted := True;
  SetBounds(0, 0, 200, 32);
end;

function TWUIDatePicker.GrowsWithText: Boolean;
begin
  Result := True;
end;

function TWUIDatePicker.XamlTag: string;
begin
  Result := 'CalendarDatePicker';
end;

procedure TWUIDatePicker.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FDescription <> '' then
    Attr(SB, 'Description', FDescription);
  if FDateFormat <> '' then
    Attr(SB, 'DateFormat', FDateFormat);
  if FDayOfWeekFormat <> '' then
    Attr(SB, 'DayOfWeekFormat', FDayOfWeekFormat);
  if FDisplayMode <> cdmMonth then
    Attr(SB, 'DisplayMode', CalendarDisplayModes[FDisplayMode]);
  if FFirstDayOfWeek <> fdwDefault then
    Attr(SB, 'FirstDayOfWeek', FirstDaysOfWeek[FFirstDayOfWeek]);
  if FIsGroupLabelVisible then
    AttrBool(SB, 'IsGroupLabelVisible', True);
  if not FIsOutOfScopeEnabled then
    AttrBool(SB, 'IsOutOfScopeEnabled', False);
  if not FIsTodayHighlighted then
    AttrBool(SB, 'IsTodayHighlighted', False);
end;

procedure TWUIDatePicker.ApplyRange;
begin
  if not IsLive then
    Exit;
  if FMinDate <> 0 then
    (Peer as ICalendarDatePicker).MinDate := WUIDateToWinRT(FMinDate);
  if FMaxDate <> 0 then
    (Peer as ICalendarDatePicker).MaxDate := WUIDateToWinRT(FMaxDate);
end;

procedure TWUIDatePicker.PeerCreated;
begin
  ApplyRange;
  if FDate <> 0 then
    SetDate(FDate);
  (Peer as ICalendarDatePicker).add_DateChanged(TWUIDateChangedHandler.Create(
    procedure
    begin
      // OnChange : changement par l'utilisateur seulement, comme TDateTimePicker
      // (et TWUIDateSpinner, TWUITimePicker)
      var D := GetDate;
      if D <> FDate then
      begin
        FDate := D;
        if Assigned(FOnChange) then
          FOnChange(Self);
        ObserverValueChanged(True);
      end;
    end, Alive));
  (Peer as ICalendarDatePicker).add_Opened(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnOpened) then
        FOnOpened(Self);
    end, Alive));
  (Peer as ICalendarDatePicker).add_Closed(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnClosed) then
        FOnClosed(Self);
    end, Alive));
end;

function TWUIDatePicker.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUIDatePicker.SavePeerState;
begin
  FDate := GetDate;
end;

function TWUIDatePicker.GetDate: TDate;
var
  R: IReference_1__DateTime;
begin
  if not IsLive then
    Exit(FDate);
  R := (Peer as ICalendarDatePicker).Date;
  if R = nil then
    Result := 0
  else
    Result := WUIWinRTToDate(R.Value);
end;

procedure TWUIDatePicker.SetDate(const Value: TDate);
begin
  FDate := DateOf(Value);
  if IsLive then
  begin
    if FDate = 0 then
      (Peer as ICalendarDatePicker).Date := nil
    else
      (Peer as ICalendarDatePicker).Date :=
        TPropertyValue.CreateDateTime(WUIDateToWinRT(FDate)) as IReference_1__DateTime;
  end
  else
    Invalidate;
end;

function TWUIDatePicker.IsDateStored: Boolean;
begin
  Result := FDate <> 0;
end;

function TWUIDatePicker.IsEmpty: Boolean;
begin
  Result := Date = 0;
end;

procedure TWUIDatePicker.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIDatePicker.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIDatePicker.SetDescription(const Value: string);
begin
  // conception : la hauteur suit l'ajout ou le retrait du texte d'aide
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    ((FDescription = '') <> (Value = '')) then
    if Value <> '' then
      Height := Height + Sc(24)
    else
      Height := Height - Sc(24);
  FDescription := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).Description := WUIBoxString(Value)
  else
    Invalidate;
end;

procedure TWUIDatePicker.SetDateFormat(const Value: string);
begin
  FDateFormat := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).DateFormat := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIDatePicker.SetDayOfWeekFormat(const Value: string);
begin
  FDayOfWeekFormat := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).DayOfWeekFormat := TWindowsString(Value);
end;

procedure TWUIDatePicker.SetDisplayMode(const Value: TWUICalendarDisplayMode);
begin
  FDisplayMode := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).DisplayMode := CalendarViewDisplayMode(Ord(Value));
end;

procedure TWUIDatePicker.SetFirstDayOfWeek(const Value: TWUIFirstDayOfWeek);
begin
  FFirstDayOfWeek := Value;
  // fdwDefault : la valeur de la langue n'est connue qu'à la création du contrôle
  if IsLive and (Value <> fdwDefault) then
    (Peer as ICalendarDatePicker).FirstDayOfWeek := Winapi.Globalization.DayOfWeek(Ord(Value) - 1);
end;

procedure TWUIDatePicker.SetIsGroupLabelVisible(const Value: Boolean);
begin
  FIsGroupLabelVisible := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).IsGroupLabelVisible := Value;
end;

procedure TWUIDatePicker.SetIsOutOfScopeEnabled(const Value: Boolean);
begin
  FIsOutOfScopeEnabled := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).IsOutOfScopeEnabled := Value;
end;

procedure TWUIDatePicker.SetIsTodayHighlighted(const Value: Boolean);
begin
  FIsTodayHighlighted := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).IsTodayHighlighted := Value;
end;

procedure TWUIDatePicker.SetMinDate(const Value: TDate);
begin
  FMinDate := DateOf(Value);
  ApplyRange;
end;

procedure TWUIDatePicker.SetMaxDate(const Value: TDate);
begin
  FMaxDate := DateOf(Value);
  ApplyRange;
end;

function TWUIDatePicker.GetIsCalendarOpen: Boolean;
begin
  Result := IsLive and (Peer as ICalendarDatePicker).IsCalendarOpen;
end;

procedure TWUIDatePicker.SetIsCalendarOpen(const Value: Boolean);
begin
  if IsLive then
    (Peer as ICalendarDatePicker).IsCalendarOpen := Value;
end;

procedure TWUIDatePicker.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  TR: TRect;
begin
  PaintHeader(C, R, FHeader);
  R.Width := System.Math.Min(R.Width, Sc(200));
  // texte d'aide sous le champ (Description)
  if (FDescription <> '') and (R.Height >= Sc(32 + 20)) then
  begin
    PaintText(C, Rect(R.Left, R.Top + Sc(36), ClientWidth, R.Bottom), FDescription,
      clFluentTextSec, 12, False, DT_LEFT or DT_TOP or DT_SINGLELINE);
    R.Bottom := R.Top + Sc(32);
  end;
  PaintBox(C, R, clFluentFill, clFluentStroke);
  TR := R;
  InflateRect(TR, -Sc(11), 0);
  if FDate <> 0 then
    PaintText(C, TR, FormatDateTime(FormatSettings.ShortDateFormat, FDate), clFluentText)
  else
    PaintText(C, TR, IfThen(FTextHint <> '', FTextHint, XT(sPickDate)), clFluentTextSec);
  PaintGlyph(C, Rect(R.Right - Sc(36), R.Top, R.Right - Sc(4), R.Bottom), #$E787, clFluentTextSec, 14);
end;

constructor TWUINumberBox.Create(AOwner: TComponent);
begin
  inherited;
  FIncrement := 1;
  FSpinButtons := sbInline;
  FDecimals := -1;
  SetBounds(0, 0, 160, 32);
end;

procedure TWUINumberBox.SetDecimals(const Value: Integer);
begin
  // borné à 10 : au-delà, 1/10^-n n'est plus un entier exact en double et
  // IncrementNumberRounder refuse le pas (E_INVALIDARG)
  FDecimals := System.Math.Max(-1, System.Math.Min(Value, 10));
  if IsLive then
    ApplyFormat
  else
    Invalidate;
end;

// Format natif : DecimalFormatter (FractionDigits décimales, sans séparateur de
// milliers) arrondi au pas 10^-Decimals ; Decimals = -1 : formateur par défaut
procedure TWUINumberBox.ApplyFormat;
begin
  var NB := Peer as INumberBox;
  if FNativeFormatter = nil then
    FNativeFormatter := NB.NumberFormatter;
  if FDecimals < 0 then
  begin
    NB.NumberFormatter := FNativeFormatter as NumberFormatting_INumberFormatter2;
    Exit;
  end;
  // classe activée par son nom : TNumberFormatting_DecimalFormatter.Create de la RTL
  // active un PermilleFormatter (même interface instanciable : 1 affiché « 1000 ‰ »)
  var Options := WUIActivateClass('Windows.Globalization.NumberFormatting.DecimalFormatter')
    as NumberFormatting_INumberFormatterOptions;
  Options.IntegerDigits := 1;
  Options.FractionDigits := FDecimals;
  Options.IsGrouped := False;
  try
    var Rounder := TNumberFormatting_IncrementNumberRounder.Create;
    Rounder.Increment := Power(10, -FDecimals);
    Rounder.RoundingAlgorithm := NumberFormatting_RoundingAlgorithm.RoundHalfAwayFromZero;
    (Options as NumberFormatting_INumberRounderOption).NumberRounder := Rounder as NumberFormatting_INumberRounder;
  except
    // pas refusé : formateur sans arrondi au pas (FractionDigits reste appliqué)
  end;
  NB.NumberFormatter := Options as NumberFormatting_INumberFormatter2;
end;

function TWUINumberBox.XamlTag: string;
begin
  Result := 'NumberBox';
end;

function TWUINumberBox.HasRange: Boolean;
begin
  Result := FMax > FMin;
end;

procedure TWUINumberBox.WriteXamlAttributes(SB: TStringBuilder);
const
  Modes: array[TWUISpinButtons] of string = ('Hidden', 'Compact', 'Inline');
begin
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if HasRange then
  begin
    AttrFloat(SB, 'Minimum', FMin);
    AttrFloat(SB, 'Maximum', FMax);
  end;
  AttrFloat(SB, 'SmallChange', FIncrement);
  AttrFloat(SB, 'LargeChange', FIncrement * 10);
  AttrFloat(SB, 'Value', FValue);
  Attr(SB, 'SpinButtonPlacementMode', Modes[FSpinButtons]);
  Attr(SB, 'ValidationMode', 'InvalidInputOverwritten');
end;

// Bornes posées ensemble (Min et Max réglés l'un après l'autre, dans n'importe quel
// ordre) ; sans plage (Max <= Min) : celles de WinUI, sans limite
procedure TWUINumberBox.ApplyRange;
begin
  var NB := Peer as INumberBox;
  CodeChange(
    procedure
    begin
      NB.Minimum := -MaxDouble;
      if HasRange then
      begin
        NB.Maximum := FMax;
        NB.Minimum := FMin;
      end
      else
        NB.Maximum := MaxDouble;
    end);
end;

procedure TWUINumberBox.PeerCreated;
begin
  // Le parseur XAML lit les nombres en simple précision (19.9 -> 19.89999962) :
  // bornes, valeur et pas réappliqués en double précision.
  var NB := Peer as INumberBox;
  NB.SmallChange := FIncrement;
  NB.LargeChange := FIncrement * 10;
  if FDecimals >= 0 then
    ApplyFormat;
  ApplyRange;
  // Pas de NB dans les méthodes anonymes : capturé, il serait gardé par le cadre
  // commun à celle de ValueChanged, que l'élément natif garde (cycle : le contrôle
  // natif et ses gestionnaires n'étaient jamais libérés)
  CodeChange(
    procedure
    begin
      (Peer as INumberBox).Value := FValue;
    end);
  NB.add_ValueChanged(TWUINumberChangedHandler.Create(
    procedure
    begin
      var V := GetValue;
      var User := IsUserChange and not SameValue(V, FValue);
      FValue := V;
      if Assigned(FOnChange) then
        FOnChange(Self);
      if User then
        ObserverValueChanged(True);
    end, Alive));
end;

function TWUINumberBox.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUINumberBox.SavePeerState;
begin
  FValue := GetValue;
  FNativeFormatter := nil;   // celui du prochain contrôle WinUI
end;

function TWUINumberBox.GetValue: Double;
begin
  if not IsLive then
    Exit(FValue);
  Result := (Peer as INumberBox).Value;
  if IsNan(Result) then // champ vide
    Result := 0;
end;

procedure TWUINumberBox.SetValue(const Value: Double);
begin
  FValue := Value;
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as INumberBox).Value := Value;
      end)
  else
    Invalidate;
end;

procedure TWUINumberBox.SetMin(const Value: Double);
begin
  FMin := Value;
  if IsLive then
    ApplyRange;
  Invalidate;
end;

procedure TWUINumberBox.SetMax(const Value: Double);
begin
  FMax := Value;
  if IsLive then
    ApplyRange;
  Invalidate;
end;

procedure TWUINumberBox.SetIncrement(const Value: Double);
begin
  FIncrement := Value;
  if IsLive then
  begin
    (Peer as INumberBox).SmallChange := Value;
    (Peer as INumberBox).LargeChange := Value * 10;
  end;
end;

procedure TWUINumberBox.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUINumberBox.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUINumberBox.SetSpinButtons(const Value: TWUISpinButtons);
begin
  FSpinButtons := Value;
  if IsLive then
    (Peer as INumberBox).SpinButtonPlacementMode := NumberBoxSpinButtonPlacementMode(Ord(Value))
  else
    Invalidate;
end;

function TWUINumberBox.IsValueStored: Boolean;
begin
  Result := FValue <> 0;
end;

function TWUINumberBox.IsMinStored: Boolean;
begin
  Result := FMin <> 0;
end;

function TWUINumberBox.IsMaxStored: Boolean;
begin
  Result := FMax <> 0;
end;

function TWUINumberBox.IsIncrementStored: Boolean;
begin
  Result := FIncrement <> 1;
end;

procedure TWUINumberBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  TR: TRect;
  X: Integer;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  C.Pen.Color := clFluentStrokeStr;
  C.MoveTo(R.Left + Sc(2), R.Bottom - 1);
  C.LineTo(R.Right - Sc(2), R.Bottom - 1);
  X := R.Right;
  case FSpinButtons of
    sbInline:
      begin
        PaintGlyph(C, Rect(X - Sc(36), R.Top, X - Sc(4), R.Bottom), #$E70D, clFluentTextSec, 12);
        PaintGlyph(C, Rect(X - Sc(68), R.Top, X - Sc(36), R.Bottom), #$E70E, clFluentTextSec, 12);
        X := X - Sc(68);
      end;
    sbCompact:
      begin
        PaintGlyph(C, Rect(X - Sc(32), R.Top, X - Sc(4), R.Bottom), #$EC8F, clFluentTextSec, 12);
        X := X - Sc(32);
      end;
  end;
  TR := Rect(R.Left + Sc(11), R.Top, X, R.Bottom);
  if FDecimals >= 0 then
    PaintText(C, TR, FloatToStrF(FValue, ffFixed, 15, FDecimals), clFluentText)
  else
    PaintText(C, TR, FloatToStr(FValue), clFluentText);
end;

function TWUIEdit.CompactHeight: Integer;
begin
  if IsMultiLine then
    Result := 0
  else
    Result := 24;
end;

function TWUIPasswordEdit.CompactHeight: Integer;
begin
  Result := 24;
end;

function TWUINumberBox.CompactHeight: Integer;
begin
  Result := 24;
end;


initialization
  RegisterClasses([TWUIEdit, TWUIMemo, TWUIPasswordEdit]);

end.
