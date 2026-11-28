program NavDemo;

uses
  Vcl.Forms,
  WinUI.App,
  NavMain in 'NavMain.pas' {frmNav: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmNav, frmNav);
  Application.Run;
end.

