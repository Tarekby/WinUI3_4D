program BindDemo;

uses
  Vcl.Forms,
  WinUI.App,
  BindMain in 'BindMain.pas' {frmBind: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmBind, frmBind);
  Application.Run;
end.
