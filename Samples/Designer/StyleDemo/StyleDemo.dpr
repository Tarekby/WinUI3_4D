program StyleDemo;

// Styles de l'application (TWUIStyleManager) : choix du style et du thème, chargement
// d'un style .xaml ; les contrôles de l'aperçu changent sans être recréés.

uses
  Vcl.Forms,
  WinUI.App,
  StyleMain in 'StyleMain.pas' {frmStyles: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmStyles, frmStyles);
  Application.Run;
end.
