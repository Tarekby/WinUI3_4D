program PagesDemo;

// Pages conçues au designer comme des cadres (TWinUIPage), affichées par la
// navigation native d'un Frame WinUI (TWUIFrame) : l'équivalent designer des pages
// XAML. La NavigationView ouvre une page par élément (PageClass), le bouton Retour
// suit l'historique du Frame.

uses
  Vcl.Forms,
  WinUI.App,
  PagesMain in 'PagesMain.pas' {frmPages: TWinUIForm},
  HomePage in 'HomePage.pas' {HomePage: TWinUIPage},
  CustomersPage in 'CustomersPage.pas' {CustomersPage: TWinUIPage},
  CustomerPage in 'CustomerPage.pas' {CustomerPage: TWinUIPage},
  SettingsPage in 'SettingsPage.pas' {SettingsPage: TWinUIPage};

begin
  Application.Initialize;
  Application.CreateForm(TfrmPages, frmPages);
  Application.Run;
end.
