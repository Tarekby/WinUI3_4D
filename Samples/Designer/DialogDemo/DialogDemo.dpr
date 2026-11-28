program DialogDemo;

uses
  Vcl.Forms,
  WinUI.App,
  DialogMain in 'DialogMain.pas' {frmDialogs: TWinUIForm},
  ContactEdit in 'ContactEdit.pas' {frmContact: TWinUIForm},
  AddressDialog in 'AddressDialog.pas' {frmAddress: TWinUIDialog};

begin
  Application.Initialize;
  Application.CreateForm(TfrmDialogs, frmDialogs);
  Application.Run;
end.
