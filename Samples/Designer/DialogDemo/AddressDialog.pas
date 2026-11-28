unit AddressDialog;

// Boîte de dialogue conçue au designer (TWinUIDialog) : affichée par ShowModal
// dans un ContentDialog natif, au-dessus de la fenêtre active.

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

// Validation : la boîte reste ouverte tant que la saisie est incomplète
procedure TfrmAddress.FormPrimaryButtonClick(Sender: TObject; var Cancel: Boolean);
begin
  Cancel := (Trim(edtStreet.Text) = '') or (cbCity.ItemIndex < 0);
  ibError.Visible := Cancel;
end;

end.