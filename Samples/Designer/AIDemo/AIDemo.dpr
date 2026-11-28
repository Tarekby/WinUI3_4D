program AIDemo;

// IA locale de Windows dans une fiche WinUI : texte d'une image (OCR, tout PC),
// résumé et réécriture (Phi Silica), description d'image (PC Copilot+).

uses
  WinUI.App,
  AIMain in 'AIMain.pas' {frmAI};

begin
  Application.Initialize;
  Application.CreateForm(TfrmAI, frmAI);
  Application.Run;
end.
