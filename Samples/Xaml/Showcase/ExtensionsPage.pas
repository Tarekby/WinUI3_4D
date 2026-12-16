unit ExtensionsPage;

// Extensions: components of Source\Extensible in XAML. The fields of the kit tags
// (TXamlMultiComboBox, TXamlComboBoxEx) are created and bound by the page, like those of
// native elements.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls, WinUI.Xaml.Binding, WinUI.Ext.XamlCombos,
  WinUI.Ext.XamlPickers, WinUI.Ext.XamlComboEx, WinUI.Ext.XamlExtras;

type
  /// View model of the page: the bound MultiComboBox and the TextBox share Tags; the
  /// lookup gives Country (its key), the date range picker StayFrom and StayTo
  TTagsModel = class(TXamlViewModel)
  private
    FTags: string;
    FCountry: string;
    FStayFrom: TDateTime;
    FStayTo: TDateTime;
    FStep: Integer;
    FCode: string;
    FEvent: string;
    procedure SetStep(const Value: Integer);
    procedure SetCode(const Value: string);
    function GetStepsSummary: string;
    procedure SetTags(const Value: string);
    procedure SetCountry(const Value: string);
    procedure SetStayFrom(const Value: TDateTime);
    procedure SetStayTo(const Value: TDateTime);
    function GetSummary: string;
  published
    /// Choices separated by ";"
    property Tags: string read FTags write SetTags;
    /// Country code ("FR")
    property Country: string read FCountry write SetCountry;
    property StayFrom: TDateTime read FStayFrom write SetStayFrom;
    property StayTo: TDateTime read FStayTo write SetStayTo;
    /// What the view model holds (read only)
    property Summary: string read GetSummary;
    /// Current step of the order (ProgressSteps, bound both ways)
    property Step: Integer read FStep write SetStep;
    /// Verification code (CodeBox, bound both ways)
    property Code: string read FCode write SetCode;
    /// Step, code and last event of the card (read only)
    property StepsSummary: string read GetStepsSummary;
  end;

  TExtensionsPage = class(TXamlPage)
  private
    cbCountry: TXComboBox;
    mcbTags: TXamlMultiComboBox;
    mcbCities: TXamlMultiComboBox;
    cbxCity: TXamlComboBoxEx;
    cbxStatus: TXamlComboBoxEx;
    txtResult: TXTextBlock;
    psOrder: TXamlProgressSteps;
    cbOtp: TXamlCodeBox;
    pwNew: TXamlPasswordStrength;
    hbDelete: TXamlHoldButton;
    chkStepError: TXCheckBox;
    FModel: TTagsModel;   // held by DataContext
    procedure MultiChanged(Sender: TObject);
    procedure ComboExChanged(Sender: TObject);
    procedure CodeComplete(Sender: TObject);
    procedure PasswordChanged(Sender: TObject);
    procedure DeleteConfirmed(Sender: TObject);
    procedure ShowEvent(const AText: string);
  protected
    procedure Loaded; override;
  published
    procedure cbCountry_SelectionChanged(Sender: IInspectable; E: TXSelectionChangedEventArgs);
    procedure SelectAll_Click(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure ClearAll_Click(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure NextWeek_Click(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure StepBack_Click(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure StepNext_Click(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure StepError_Click(Sender: IInspectable; E: TXRoutedEventArgs);
  end;

implementation

{$R *.xaml.res}

uses
  System.DateUtils, Winapi.Foundation;

procedure TTagsModel.SetTags(const Value: string);
begin
  SetField(FTags, Value, 'Tags');
end;

procedure TTagsModel.SetCountry(const Value: string);
begin
  if SetField(FCountry, Value, 'Country') then
    Changed('Summary');
end;

procedure TTagsModel.SetStayFrom(const Value: TDateTime);
begin
  if SetField(FStayFrom, Value, 'StayFrom') then
    Changed('Summary');
end;

procedure TTagsModel.SetStayTo(const Value: TDateTime);
begin
  if SetField(FStayTo, Value, 'StayTo') then
    Changed('Summary');
end;

procedure TTagsModel.SetStep(const Value: Integer);
begin
  if SetField(FStep, Value, 'Step') then
    Changed('StepsSummary');
end;

procedure TTagsModel.SetCode(const Value: string);
begin
  if SetField(FCode, Value, 'Code') then
    Changed('StepsSummary');
end;

function TTagsModel.GetStepsSummary: string;
begin
  Result := Format('View model: Step = %d, Code = "%s"', [FStep, FCode]);
  if FEvent <> '' then
    Result := Result + '. ' + FEvent;
end;

function TTagsModel.GetSummary: string;
begin
  Result := 'View model: Country = "' + FCountry + '", StayFrom = ';
  if FStayFrom = 0 then
    Result := Result + '(none)'
  else
    Result := Result + DateToStr(FStayFrom);
  Result := Result + ', StayTo = ';
  if FStayTo = 0 then
    Result := Result + '(none)'
  else
    Result := Result + DateToStr(FStayTo);
end;

procedure TExtensionsPage.Loaded;
begin
  var Model := TTagsModel.Create;
  Model.Tags := 'Work;Urgent';
  Model.Country := 'JP';
  Model.StayFrom := Date + 7;
  Model.StayTo := Date + 10;
  DataContext := Model;
  FModel := Model;
  mcbTags.OnChange := MultiChanged;
  mcbCities.OnChange := MultiChanged;
  mcbCities.SelectedItems := ['Lisbon', 'Paris'];
  cbxCity.OnChange := ComboExChanged;
  cbxStatus.OnChange := ComboExChanged;
  Model.Step := 1;
  cbOtp.OnComplete := CodeComplete;
  pwNew.OnChange := PasswordChanged;
  hbDelete.OnConfirm := DeleteConfirmed;
end;

procedure TExtensionsPage.ShowEvent(const AText: string);
begin
  FModel.FEvent := AText;
  FModel.Changed('StepsSummary');
end;

procedure TExtensionsPage.CodeComplete(Sender: TObject);
begin
  ShowEvent('Code complete: ' + cbOtp.Value);
end;

procedure TExtensionsPage.PasswordChanged(Sender: TObject);
begin
  ShowEvent(Format('Password strength: %d/4 (%s)', [pwNew.Score, pwNew.StrengthText]));
end;

procedure TExtensionsPage.DeleteConfirmed(Sender: TObject);
begin
  ShowEvent('Hold button confirmed at ' + TimeToStr(Time));
end;

// The view model changes: the bound ProgressSteps follows
procedure TExtensionsPage.StepBack_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  if FModel.Step > 0 then
    FModel.Step := FModel.Step - 1;
end;

procedure TExtensionsPage.StepNext_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  if FModel.Step < psOrder.Count then
    FModel.Step := FModel.Step + 1;
end;

procedure TExtensionsPage.StepError_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  psOrder.HasError := (chkStepError.IsChecked <> nil) and chkStepError.IsChecked.Value;
end;

procedure TExtensionsPage.ComboExChanged(Sender: TObject);
var
  Box: TXamlComboBoxEx;
begin
  Box := Sender as TXamlComboBoxEx;
  if Box.ItemIndex < 0 then
    txtResult.Text := 'Result: no item chosen'
  else
    txtResult.Text := Format('Result: %s (group "%s", item %d)',
      [Box.Text, Box.Items[Box.ItemIndex].Group, Box.ItemIndex]);
end;

procedure TExtensionsPage.MultiChanged(Sender: TObject);
var
  Box: TXamlMultiComboBox;
  Name: string;
begin
  Box := Sender as TXamlMultiComboBox;
  if Box = mcbTags then
    Name := 'tags'
  else
    Name := 'cities';
  txtResult.Text := Format('Result: %d %s chosen: %s', [Box.SelectedCount, Name, string.Join(', ', Box.SelectedItems)]);
end;

procedure TExtensionsPage.cbCountry_SelectionChanged(Sender: IInspectable; E: TXSelectionChangedEventArgs);
begin
  if cbCountry.SelectedItem <> nil then
    txtResult.Text := 'Result: country ' + WUIUnboxString(cbCountry.SelectedItem)
  else
    txtResult.Text := 'Result: country cleared';
end;

procedure TExtensionsPage.SelectAll_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  mcbTags.SelectAll;   // by code: no OnChange, as in the VCL
  txtResult.Text := 'Result: all tags selected (SelectAll)';
end;

procedure TExtensionsPage.ClearAll_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  cbCountry.SelectedIndex := -1;
  mcbTags.ClearSelection;
  mcbCities.ClearSelection;
  txtResult.Text := 'Result: everything cleared';
end;

// The view model changes: the bound controls follow
procedure TExtensionsPage.NextWeek_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  var Monday := StartOfTheWeek(Date) + 7;
  FModel.StayFrom := Monday;
  FModel.StayTo := Monday + 6;
end;

initialization
  XamlRegisterPage(TExtensionsPage);
end.
