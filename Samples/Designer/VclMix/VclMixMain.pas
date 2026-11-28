unit VclMixMain;

// VCL + WinUI 3 in one form.
//  - VCL side: search box, buttons, check box, customer list (TListView), status bar;
//    in the dark theme, the black VCL style "Windows10 Dark" (VCLSTYLE resource).
//  - WinUI side: a TWUIHost area with native WinUI 3 controls (PersonPicture, TextBox,
//    ComboBox, NumberBox, ToggleSwitch, RatingControl, accent Button, InfoBar).
// Nothing special is needed to make them talk: WinUI events are ordinary Delphi
// events of the form, and WinUI properties are set from VCL code like any other.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Generics.Collections,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls,
  Vcl.Themes, Vcl.Styles, WinUI.Controls, WinUI.Inputs, WinUI.Extras, WinUI.Host;

type
  TCustomer = record
    Name, City: string;
    Credit: Double;
    Active: Boolean;
    Rating: Double;
  end;

  TfrmMix = class(TForm)
    pnlTop: TPanel;
    lblApp: TLabel;
    edtSearch: TEdit;
    btnNew: TButton;
    chkLock: TCheckBox;
    btnTheme: TButton;
    lvCustomers: TListView;
    splitter: TSplitter;
    host: TWUIHost;
    ppAvatar: TWUIPersonPicture;
    lblName: TWUILabel;
    lblSub: TWUILabel;
    edtName: TWUIEdit;
    cbCity: TWUIComboBox;
    nbCredit: TWUINumberBox;
    tsActive: TWUIToggleSwitch;
    rtRating: TWUIRating;
    btnSave: TWUIButton;
    ibInfo: TWUIInfoBar;
    StatusBar: TStatusBar;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure lvCustomersSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
    procedure edtSearchChange(Sender: TObject);
    procedure btnNewClick(Sender: TObject);
    procedure chkLockClick(Sender: TObject);
    procedure btnThemeClick(Sender: TObject);
    procedure WinUIChanged(Sender: TObject);
    procedure btnSaveClick(Sender: TObject);
  private
    FCustomers: TList<TCustomer>;
    FCurrent: Integer;      // index in FCustomers, -1 if none
    FLoading: Boolean;      // filling the WinUI card from code
    procedure FillList;
    procedure ShowCustomer(AIndex: Integer);
    procedure UpdateItem(AItem: TListItem; const C: TCustomer);
    procedure Status(const S: string);
  end;

var
  frmMix: TfrmMix;

implementation

uses
  WinUI.Forms;   // TWUITheme (wtLight, wtDark) of TWUIHost.Theme

{$R *.dfm}

function Customer(const AName, ACity: string; ACredit: Double; AActive: Boolean;
  ARating: Double): TCustomer;
begin
  Result.Name := AName;
  Result.City := ACity;
  Result.Credit := ACredit;
  Result.Active := AActive;
  Result.Rating := ARating;
end;

procedure TfrmMix.FormCreate(Sender: TObject);
begin
  FCustomers := TList<TCustomer>.Create;
  FCustomers.AddRange([
    Customer('Alice Martin', 'Paris', 12000, True, 4),
    Customer('Bruno Keller', 'Zurich', 8500, True, 3),
    Customer('Chloé Dubois', 'Lyon', 25000, False, 5),
    Customer('Daniel Weber', 'Berlin', 4000, True, 2),
    Customer('Emma Rossi', 'Milan', 15500, True, 4),
    Customer('Hiro Tanaka', 'Tokyo', 30000, True, 5),
    Customer('Lucas Moreau', 'Brussels', 6000, False, 3)]);
  FCurrent := -1;
  FillList;
  if lvCustomers.Items.Count > 0 then
    lvCustomers.Items[0].Selected := True;
  Status('Ready: VCL list on the left, WinUI 3 card on the right');
end;

procedure TfrmMix.FormDestroy(Sender: TObject);
begin
  FCustomers.Free;
end;

procedure TfrmMix.Status(const S: string);
begin
  StatusBar.Panels[0].Text := S;
end;

procedure TfrmMix.UpdateItem(AItem: TListItem; const C: TCustomer);
begin
  AItem.Caption := C.Name;
  AItem.SubItems.Clear;
  AItem.SubItems.Add(C.City);
  AItem.SubItems.Add(FormatFloat('#,##0 €', C.Credit));
  AItem.SubItems.Add(BoolToStr(C.Active, True));
  AItem.SubItems.Add(StringOfChar('★', Round(C.Rating)));
end;

// VCL list, filtered by the VCL search box
procedure TfrmMix.FillList;
begin
  var Filter := Trim(edtSearch.Text).ToLower;
  lvCustomers.Items.BeginUpdate;
  try
    lvCustomers.Items.Clear;
    for var I := 0 to FCustomers.Count - 1 do
      if (Filter = '') or FCustomers[I].Name.ToLower.Contains(Filter) or
        FCustomers[I].City.ToLower.Contains(Filter) then
      begin
        var Item := lvCustomers.Items.Add;
        Item.Data := Pointer(I);
        UpdateItem(Item, FCustomers[I]);
      end;
  finally
    lvCustomers.Items.EndUpdate;
  end;
  StatusBar.Panels[1].Text := Format('%d of %d customers', [lvCustomers.Items.Count, FCustomers.Count]);
end;

// VCL -> WinUI: the selected row fills the WinUI card
procedure TfrmMix.ShowCustomer(AIndex: Integer);
begin
  FCurrent := AIndex;
  FLoading := True;
  try
    var C := FCustomers[AIndex];
    ppAvatar.DisplayName := C.Name;
    lblName.Caption := C.Name;
    edtName.Text := C.Name;
    cbCity.ItemIndex := cbCity.Items.IndexOf(C.City);
    nbCredit.Value := C.Credit;
    tsActive.Checked := C.Active;
    rtRating.Value := C.Rating;
    ibInfo.Visible := False;
  finally
    FLoading := False;
  end;
end;

procedure TfrmMix.lvCustomersSelectItem(Sender: TObject; Item: TListItem; Selected: Boolean);
begin
  if Selected and (Item <> nil) then
  begin
    ShowCustomer(Integer(Item.Data));
    Status('VCL → WinUI: ' + Item.Caption + ' shown in the WinUI card');
  end;
end;

procedure TfrmMix.edtSearchChange(Sender: TObject);
begin
  FillList;
  Status('VCL search: "' + edtSearch.Text + '"');
end;

procedure TfrmMix.btnNewClick(Sender: TObject);
begin
  FCustomers.Add(Customer('New customer', 'Paris', 0, True, 0));
  edtSearch.Text := '';
  FillList;
  lvCustomers.Items[lvCustomers.Items.Count - 1].Selected := True;
  edtName.SetFocus;
  Status('VCL button → new customer, WinUI text box focused');
end;

// VCL -> WinUI: a VCL check box enables or disables the WinUI controls
procedure TfrmMix.chkLockClick(Sender: TObject);
begin
  for var Ctl in TArray<TWUIControl>.Create(edtName, cbCity, nbCredit, tsActive, rtRating, btnSave) do
    Ctl.Enabled := not chkLock.Checked;
  if chkLock.Checked then
    Status('VCL check box → WinUI controls locked')
  else
    Status('VCL check box → WinUI controls unlocked');
end;

// One click switches both worlds: the VCL style (black "Windows10 Dark", or the
// native Windows look) and the theme of the WinUI area (TWUIHost)
procedure TfrmMix.btnThemeClick(Sender: TObject);
begin
  if host.Theme = wtDark then
  begin
    TStyleManager.TrySetStyle('Windows', False);
    host.Theme := wtLight;
    btnTheme.Caption := 'Dark theme';
  end
  else
  begin
    TStyleManager.TrySetStyle('Windows10 Dark', False);
    host.Theme := wtDark;
    btnTheme.Caption := 'Light theme';
  end;
  Status('Theme switched for VCL and WinUI together');
end;

// WinUI -> VCL: every edit in the WinUI card shows up live in the VCL status bar
procedure TfrmMix.WinUIChanged(Sender: TObject);
begin
  if FLoading or (FCurrent < 0) then
    Exit;
  // WinUI raises some change events asynchronously (TextBox.TextChanged), after the
  // card was filled from code: only real differences from the customer count
  var C := FCustomers[FCurrent];
  var What := '';
  if (Sender = edtName) and (edtName.Text <> C.Name) then What := 'name = ' + edtName.Text
  else if (Sender = cbCity) and (cbCity.Text <> C.City) then What := 'city = ' + cbCity.Text
  else if (Sender = nbCredit) and (nbCredit.Value <> C.Credit) then What := 'credit = ' + FormatFloat('#,##0 €', nbCredit.Value)
  else if (Sender = tsActive) and (tsActive.Checked <> C.Active) then What := 'active = ' + BoolToStr(tsActive.Checked, True)
  else if (Sender = rtRating) and (rtRating.Value <> C.Rating) then What := 'rating = ' + FloatToStr(rtRating.Value);
  if What = '' then
    Exit;
  lblName.Caption := edtName.Text;
  ppAvatar.DisplayName := edtName.Text;
  Status('WinUI → VCL: ' + What + ' (not saved)');
end;

// WinUI -> VCL: the WinUI Save button updates the VCL list row
procedure TfrmMix.btnSaveClick(Sender: TObject);
begin
  if FCurrent < 0 then
    Exit;
  var C := FCustomers[FCurrent];
  C.Name := edtName.Text;
  C.City := cbCity.Text;
  C.Credit := nbCredit.Value;
  C.Active := tsActive.Checked;
  C.Rating := rtRating.Value;
  FCustomers[FCurrent] := C;
  for var I := 0 to lvCustomers.Items.Count - 1 do
    if Integer(lvCustomers.Items[I].Data) = FCurrent then
      UpdateItem(lvCustomers.Items[I], C);
  ibInfo.Title := 'Saved';
  ibInfo.Message := C.Name + ' updated in the VCL list.';
  ibInfo.Severity := isSuccess;
  ibInfo.Visible := True;
  Status('WinUI Save → VCL list row updated');
end;

end.
