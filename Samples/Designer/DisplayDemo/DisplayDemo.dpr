program DisplayDemo;

// Affichage et média WinUI : formes, texte riche, sélecteur de date à
// roulettes, lecteur multimédia, notifications Windows, fond de TWUIPanel.

uses
  Vcl.Forms,
  WinUI.App,
  DisplayMain in 'DisplayMain.pas' {frmDisplay: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmDisplay, frmDisplay);
  Application.Run;
end.
