program FlipDemo;

// Défilement de pages WinUI : FlipView (pages conçues au designer puis
// images) et PipsPager relié, sans code de synchronisation.

uses
  Vcl.Forms,
  WinUI.App,
  FlipMain in 'FlipMain.pas' {frmFlip: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmFlip, frmFlip);
  Application.Run;
end.
