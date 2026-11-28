program CommandDemo;

uses
  Vcl.Forms,
  WinUI.App,
  CommandMain in 'CommandMain.pas' {frmCommands: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmCommands, frmCommands);
  Application.Run;
end.
