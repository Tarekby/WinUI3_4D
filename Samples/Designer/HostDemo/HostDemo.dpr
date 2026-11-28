program HostDemo;

// Application VCL classique : WinUI.Host affiche des zones WinUI 3
// (TWUIHost) dans des fiches VCL.
uses
  Vcl.Forms,
  HostMain in 'HostMain.pas' {frmHost};

{$R *.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TfrmHost, frmHost);
  Application.Run;
end.