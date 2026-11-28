program ShellDemo;

uses
  Vcl.Forms,
  WinUI.App,
  ShellMain in 'ShellMain.pas' {frmShell: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmShell, frmShell);
  Application.Run;
end.