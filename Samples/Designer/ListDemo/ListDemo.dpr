program ListDemo;

uses
  Vcl.Forms,
  WinUI.App,
  ListMain in 'ListMain.pas' {frmList: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmList, frmList);
  Application.Run;
end.
