program ComboDemo;
// Extensions WinUI for Delphi (Source\Extensible) : ComboBox avec bouton d'effacement
// (TWUIClearComboBox), ComboBox à sélection multiple en puces (TWUIMultiComboBox) et
// ComboBox à icônes, groupes et recherche (TWUIComboBoxEx).
uses
  Vcl.Forms,
  WinUI.App,
  ComboMain in 'ComboMain.pas' {frmCombo: TWinUIForm};

begin
  Application.Initialize;
  Application.CreateForm(TfrmCombo, frmCombo);
  Application.Run;
end.
