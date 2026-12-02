unit ControlsPage;

// Controls: each x:Name gives a typed field, each handler written in the XAML is
// the published method of the same name. Handlers take no parameter, Sender, or
// Sender and the event arguments, as the code needs.

interface

uses
  System.SysUtils, System.StrUtils, System.Math, System.DateUtils, Winapi.WinRT, System.Win.WinRT,
  Winapi.CommonTypes, Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls, WinUI.Xaml.Binding;

type
  TControlsPage = class(TXamlPage)
  private
    Status: TXInfoBar;
    Toggle: TXToggleButton;
    RepeatCount: TXTextBlock;
    Terms: TXCheckBox;
    Shipping: TXRadioButtons;
    Busy: TXToggleSwitch;
    Country: TXComboBox;
    Volume: TXSlider;
    Quantity: TXNumberBox;
    Stars: TXRatingControl;
    Comment: TXTextBox;
    Secret: TXPasswordBox;
    Birthday: TXDatePicker;
    Alarm: TXTimePicker;
    Picker: TXColorPicker;
    FRepeats: Integer;
    procedure Report(const AText: string);
  published
    procedure Button_Click(Sender: TXButton);
    procedure Toggle_Click;
    procedure Repeat_Click;
    procedure Split_Click;
    procedure Menu_Click(Sender: TXMenuFlyoutItem);
    procedure Terms_Click;
    procedure Shipping_SelectionChanged;
    procedure Busy_Toggled;
    procedure Country_SelectionChanged;
    procedure Volume_ValueChanged;
    procedure Quantity_ValueChanged;
    procedure Stars_ValueChanged;
    procedure Comment_TextChanged;
    procedure Secret_PasswordChanged;
    procedure Fruit_TextChanged(Sender: TXAutoSuggestBox; E: TXAutoSuggestBoxTextChangedEventArgs);
    procedure Fruit_QuerySubmitted(Sender: TXAutoSuggestBox; E: TXAutoSuggestBoxQuerySubmittedEventArgs);
    procedure Due_DateChanged(Sender: TXCalendarDatePicker; E: TXCalendarDatePickerDateChangedEventArgs);
    procedure Birthday_DateChanged;
    procedure Alarm_TimeChanged;
    procedure Picker_ColorChanged;
  end;

implementation

{$R *.xaml.res}

const
  Fruits: array[0..11] of string = ('Apple', 'Apricot', 'Avocado', 'Banana', 'Blackberry',
    'Blueberry', 'Cherry', 'Grape', 'Lemon', 'Mango', 'Orange', 'Strawberry');

// WinRT DateTime: 100 ns ticks since 1601-01-01 (UTC)
function WinRTToDate(ATicks: Int64): TDateTime;
begin
  Result := EncodeDate(1601, 1, 1) + ATicks / 864000000000;
end;

function CheckState(const AButton: Primitives_IToggleButton): string;
begin
  var State := AButton.IsChecked;
  if State = nil then
    Result := 'indeterminate'
  else
    Result := IfThen(State.Value, 'checked', 'unchecked');
end;

procedure TControlsPage.Report(const AText: string);
begin
  Status.Message := AText;
end;

procedure TControlsPage.Button_Click(Sender: TXButton);
begin
  Report('Clicked "' + string(Sender.Content) + '"');
end;

procedure TControlsPage.Toggle_Click;
begin
  Report('Toggle button ' + CheckState(Toggle));
end;

procedure TControlsPage.Repeat_Click;
begin
  Inc(FRepeats);
  RepeatCount.Text := IntToStr(FRepeats);
  Report(Format('Repeat button: %d clicks', [FRepeats]));
end;

procedure TControlsPage.Split_Click;
begin
  Report('Split button: main part clicked');
end;

procedure TControlsPage.Menu_Click(Sender: TXMenuFlyoutItem);
begin
  var Text := Sender.Text;
  // ToggleMenuFlyoutItem: a MenuFlyoutItem that can be checked
  if Supports(Sender.Native, IToggleMenuFlyoutItem) then
    Text := Text + IfThen(TXToggleMenuFlyoutItem(Sender.Native).IsChecked, ' (on)', ' (off)');
  Report('Menu item "' + Text + '"');
end;

procedure TControlsPage.Terms_Click;
begin
  Report('Check box ' + CheckState(Terms));
end;

procedure TControlsPage.Shipping_SelectionChanged;
begin
  if Shipping.SelectedItem <> nil then
    Report('Shipping: ' + string(Shipping.SelectedItem));
end;

procedure TControlsPage.Busy_Toggled;
begin
  Report('Toggle switch ' + IfThen(Busy.IsOn, 'on: the ring turns', 'off'));
end;

procedure TControlsPage.Country_SelectionChanged;
begin
  if Country.SelectedItem <> nil then
    Report('Country: ' + string(Country.SelectedItem));
end;

procedure TControlsPage.Volume_ValueChanged;
begin
  if Status <> nil then           // first value arrives while the page loads
    Report(Format('Volume: %.0f', [Volume.Value]));
end;

procedure TControlsPage.Quantity_ValueChanged;
begin
  if IsNan(Quantity.Value) then
    Report('Quantity: empty')
  else
    Report(Format('Quantity: %.0f', [Quantity.Value]));
end;

procedure TControlsPage.Stars_ValueChanged;
begin
  if Stars.Value < 0 then
    Report('Rating cleared')
  else
    Report(Format('Rating: %.0f star(s)', [Stars.Value]));
end;

procedure TControlsPage.Comment_TextChanged;
begin
  Report(Format('Comment: %d character(s)', [Length(Comment.Text)]));
end;

procedure TControlsPage.Secret_PasswordChanged;
begin
  Report(Format('Password: %d character(s), never shown', [Length(Secret.Password)]));
end;

// Suggestions: only when the user types (not when a suggestion is chosen)
procedure TControlsPage.Fruit_TextChanged(Sender: TXAutoSuggestBox; E: TXAutoSuggestBoxTextChangedEventArgs);
begin
  if E.Reason <> AutoSuggestionBoxTextChangeReason.UserInput then
    Exit;
  var Typed := Sender.Text.Trim.ToLower;
  var Matches := TXamlList.Create;
  if Typed <> '' then
    for var F in Fruits do
      if F.ToLower.Contains(Typed) then
        Matches.Add(F);
  Sender.ItemsSource := Matches;
end;

procedure TControlsPage.Fruit_QuerySubmitted(Sender: TXAutoSuggestBox;
  E: TXAutoSuggestBoxQuerySubmittedEventArgs);
begin
  if E.ChosenSuggestion <> nil then
    Report('Fruit chosen: ' + string(E.ChosenSuggestion))
  else
    Report('Fruit searched: ' + E.QueryText);
end;

procedure TControlsPage.Due_DateChanged(Sender: TXCalendarDatePicker; E: TXCalendarDatePickerDateChangedEventArgs);
begin
  if E.NewDate = nil then
    Report('Due date cleared')
  else
    Report('Due date: ' + FormatDateTime('yyyy-mm-dd', WinRTToDate(E.NewDate.Value.UniversalTime)));
end;

procedure TControlsPage.Birthday_DateChanged;
begin
  Report('Birthday: ' + FormatDateTime('yyyy-mm-dd', WinRTToDate(Birthday.Date.UniversalTime)));
end;

procedure TControlsPage.Alarm_TimeChanged;
begin
  var Minutes := Alarm.Time.Duration div 600000000;
  Report(Format('Alarm: %.2d:%.2d', [Minutes div 60, Minutes mod 60]));
end;

procedure TControlsPage.Picker_ColorChanged;
begin
  var C := Picker.Color;
  Report(Format('Color: #%.2x%.2x%.2x', [C.R, C.G, C.B]));
end;

initialization
  XamlRegisterPage(TControlsPage);
end.
