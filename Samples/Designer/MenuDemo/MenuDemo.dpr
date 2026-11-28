program MenuDemo;

uses
  Vcl.Forms,
  WinUI.App,
  MenuMain in 'MenuMain.pas' {frmMenu: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmMenu, frmMenu);
  Application.Run;
end.
