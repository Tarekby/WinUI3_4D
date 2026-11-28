program VclStyleBridge;

// Application VCL habillée d'un style VCL, avec une zone WinUI 3 (TWUIHost) : le pont
// TWUIVclStyleBridge accorde le style WinUI de la zone au style VCL choisi, et le suit.
// Les styles VCL proposés sont ceux de RAD Studio (Redist\styles\vcl).

uses
  Winapi.Windows,
  Vcl.Forms,
  Vcl.Styles,
  BridgeMain in 'BridgeMain.pas' {frmBridge};

begin
  // net à 125 ou 150 % (pas de manifeste sans .dproj)
  SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.CreateForm(TfrmBridge, frmBridge);
  Application.Run;
end.
