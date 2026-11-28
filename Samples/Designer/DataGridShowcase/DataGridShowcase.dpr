program DataGridShowcase;

// Tous les aspects de TWUIDataGrid, une page par thème (NavigationView + Frame) :
// lecture, tri, colonnes et sélection ; maître-détail ; saisie en place (éditeurs
// texte, date, liste, cases, validation, ajout, suppression) ; gros volume par
// pages ; images et barres de couleur ; mise en forme conditionnelle ;
// glisser-déposer de lignes entre grilles.

uses
  Vcl.Forms,
  WinUI.App,
  ShowcaseData in 'ShowcaseData.pas',
  MainForm in 'MainForm.pas' {frmMain: TWinUIForm},
  ReadPage in 'ReadPage.pas' {ReadPage: TWinUIPage},
  MasterDetailPage in 'MasterDetailPage.pas' {MasterDetailPage: TWinUIPage},
  EditPage in 'EditPage.pas' {EditPage: TWinUIPage},
  VolumePage in 'VolumePage.pas' {VolumePage: TWinUIPage},
  VisualPage in 'VisualPage.pas' {VisualPage: TWinUIPage},
  StylePage in 'StylePage.pas' {StylePage: TWinUIPage},
  DragPage in 'DragPage.pas' {DragPage: TWinUIPage};

begin
  Application.Initialize;
  Application.CreateForm(TfrmMain, frmMain);
  Application.Run;
end.
