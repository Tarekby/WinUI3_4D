unit ContactEdit;

interface

uses
  System.SysUtils, System.Classes, System.UITypes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls;

type
  TfrmContact = class(TWinUIForm)
    lblTitle: TWUILabel;
    edtName: TWUIEdit;
    edtMail: TWUIEdit;
    btnOk: TWUIButton;
    btnCancel: TWUIButton;
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
  end;

implementation

{$R *.dfm}

procedure TfrmContact.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if (ModalResult = mrOk) and not edtMail.Text.Contains('@') then
  begin
    MessageDlg('Adresse e-mail invalide.', mtWarning, [mbOK]);
    CanClose := False;
  end;
end;

end.
