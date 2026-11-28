program AdvancedDemo;

uses
  Vcl.Forms,
  WinUI.App,
  AdvancedMain in 'AdvancedMain.pas' {frmAdvanced: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmAdvanced, frmAdvanced);
  Application.Run;
end.