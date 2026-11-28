program WinUIDemo;

uses
  WinUI.App,
  Main in 'Main.pas' {frmMain: TWinUIForm};

begin
  Application.Initialize;
  Application.Title := 'WinUI for Delphi Démo';
  Application.CreateForm(TfrmMain, frmMain);
  Application.Run;
end.
