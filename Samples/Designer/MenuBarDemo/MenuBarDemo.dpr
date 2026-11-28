program MenuBarDemo;

uses
  Vcl.Forms,
  WinUI.App,
  MenuBarMain in 'MenuBarMain.pas' {frmMenuBar: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmMenuBar, frmMenuBar);
  Application.Run;
end.
