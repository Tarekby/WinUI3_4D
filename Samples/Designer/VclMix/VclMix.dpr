program VclMix;

// VCL + WinUI 3 in the same window: a classic VCL application that hosts
// native WinUI 3 controls in a TWUIHost area.
// Both sides talk to each other through ordinary Delphi properties and events.

uses
  Vcl.Forms,
  VclMixMain in 'VclMixMain.pas' {frmMix};

{$R VclMixRes.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'VCL + WinUI';
  Application.CreateForm(TfrmMix, frmMix);
  Application.Run;
end.
