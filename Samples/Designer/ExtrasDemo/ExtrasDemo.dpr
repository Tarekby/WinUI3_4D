program ExtrasDemo;

uses
  Vcl.Forms,
  WinUI.App,
  ExtrasMain in 'ExtrasMain.pas' {frmExtras: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmExtras, frmExtras);
  Application.Run;
end.