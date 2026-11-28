program TabDemo;

uses
  Vcl.Forms,
  WinUI.App,
  TabMain in 'TabMain.pas' {frmTabs: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmTabs, frmTabs);
  Application.Run;
end.
