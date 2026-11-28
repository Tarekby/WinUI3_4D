unit AddressDialog;

// Dialog built in the form designer (TWinUIDialog): ShowModal displays it
// in a native ContentDialog, over the active window.

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls;

type
  TfrmAddress = class(TWinUIDialog)
    edtStreet: TWUIEdit;
    edtZip: TWUIEdit;
    cbCity: TWUIComboBox;
    chkMain: TWUICheckBox;
    ibError: TWUIInfoBar;
    procedure FormPrimaryButtonClick(Sender: TObject; var Cancel: Boolean);
  end;

implementation

{$R *.dfm}

// Validation: the dialog stays open while the input is incomplete
procedure TfrmAddress.FormPrimaryButtonClick(Sender: TObject; var Cancel: Boolean);
begin
  Cancel := (Trim(edtStreet.Text) = '') or (cbCity.ItemIndex < 0);
  ibError.Visible := Cancel;
end;

end.