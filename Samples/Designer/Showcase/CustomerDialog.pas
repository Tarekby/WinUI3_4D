unit CustomerDialog;

// Customer edit: a dialog designed as a form (TWinUIDialog), shown by ShowModal in
// a native ContentDialog. Save is refused while the input is not valid.

interface

uses
  System.SysUtils, System.Classes, System.UITypes, System.RegularExpressions, Vcl.Controls,
  Data.DB, WinUI.Forms, WinUI.Controls, WinUI.Extras;

type
  TfrmCustomer = class(TWinUIDialog)
    ppAvatar: TWUIPersonPicture;
    lblRevenue: TWUILabel;
    edtName: TWUIEdit;
    edtCompany: TWUIEdit;
    edtCity: TWUIEdit;
    edtEmail: TWUIEdit;
    cbTier: TWUIComboBox;
    nbRevenue: TWUINumberBox;
    tsActive: TWUIToggleSwitch;
    procedure FormPrimaryButtonClick(Sender: TObject; var Cancel: Boolean);
    procedure edtNameChange(Sender: TObject);
  public
    /// Edits the current record of ADataSet: mrOk (saved), mrAbort (delete asked)
    /// or mrCancel
    class function Execute(ADataSet: TDataSet): TModalResult;
  end;

implementation

{$R *.dfm}

class function TfrmCustomer.Execute(ADataSet: TDataSet): TModalResult;
var
  D: TfrmCustomer;
begin
  D := TfrmCustomer.Create(nil);
  try
    D.edtName.Text := ADataSet.FieldByName('Name').AsString;
    D.edtCompany.Text := ADataSet.FieldByName('Company').AsString;
    D.edtCity.Text := ADataSet.FieldByName('City').AsString;
    D.edtEmail.Text := ADataSet.FieldByName('Email').AsString;
    D.cbTier.ItemIndex := D.cbTier.Items.IndexOf(ADataSet.FieldByName('Tier').AsString);
    D.nbRevenue.Value := ADataSet.FieldByName('Revenue').AsFloat;
    D.tsActive.Checked := ADataSet.FieldByName('Active').AsBoolean;
    D.lblRevenue.Caption := ADataSet.FieldByName('Revenue').DisplayText;
    D.edtNameChange(nil);
    Result := D.ShowModal;
    if Result = mrOk then
    begin
      ADataSet.Edit;
      ADataSet.FieldByName('Name').AsString := D.edtName.Text.Trim;
      ADataSet.FieldByName('Company').AsString := D.edtCompany.Text.Trim;
      ADataSet.FieldByName('City').AsString := D.edtCity.Text.Trim;
      ADataSet.FieldByName('Email').AsString := D.edtEmail.Text.Trim;
      if D.cbTier.ItemIndex >= 0 then
        ADataSet.FieldByName('Tier').AsString := D.cbTier.Text;
      ADataSet.FieldByName('Revenue').AsFloat := D.nbRevenue.Value;
      ADataSet.FieldByName('Active').AsBoolean := D.tsActive.Checked;
      ADataSet.Post;
    end;
  finally
    D.Free;
  end;
end;

// The avatar follows the name as it is typed (initials drawn by PersonPicture)
procedure TfrmCustomer.edtNameChange(Sender: TObject);
begin
  ppAvatar.DisplayName := edtName.Text;
  Caption := edtName.Text;
end;

// Validation: messages in the Description of the fields, the dialog stays open
procedure TfrmCustomer.FormPrimaryButtonClick(Sender: TObject; var Cancel: Boolean);
var
  Name, Email: string;
begin
  Name := edtName.Text.Trim;
  Email := edtEmail.Text.Trim;
  if Name = '' then
    edtName.Description := 'Name is required'
  else if Length(Name) < 2 then
    edtName.Description := 'Use at least 2 characters'
  else
    edtName.Description := '';
  if (Email <> '') and not TRegEx.IsMatch(Email, '^[^@\s]+@[^@\s]+\.[^@\s]+$') then
    edtEmail.Description := 'Not a valid e-mail address'
  else
    edtEmail.Description := '';
  Cancel := (edtName.Description <> '') or (edtEmail.Description <> '');
end;

end.
