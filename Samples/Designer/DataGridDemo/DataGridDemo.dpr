program DataGridDemo;

uses
  Vcl.Forms,
  WinUI.App,
  DataGridMain in 'DataGridMain.pas' {frmDataGrid: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmDataGrid, frmDataGrid);
  Application.Run;
end.
