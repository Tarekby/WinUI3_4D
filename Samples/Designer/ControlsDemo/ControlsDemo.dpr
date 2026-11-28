program ControlsDemo;

uses
  Vcl.Forms,
  WinUI.App,
  ControlsMain in 'ControlsMain.pas' {frmControls: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmControls, frmControls);
  Application.Run;
end.
