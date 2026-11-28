program InputsDemo;

uses
  Vcl.Forms,
  WinUI.App,
  InputsMain in 'InputsMain.pas' {frmInputs: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmInputs, frmInputs);
  Application.Run;
end.
