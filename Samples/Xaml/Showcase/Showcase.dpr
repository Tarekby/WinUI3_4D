program Showcase;

// WinUI for Delphi showcase: a Delphi application whose whole user interface is native
// WinUI 3, written in XAML (one main window, a second window, eleven pages and a
// shared style dictionary).

{$R 'Styles.xaml.res'}

uses
  WinUI.Xaml.Runtime,
  WinUI.CrashReport,   // rapport et minidump si l'application plante
  AppModel in 'AppModel.pas',
  ShellWindow in 'ShellWindow.pas',
  AboutWindow in 'AboutWindow.pas',
  HomePage in 'HomePage.pas',
  ControlsPage in 'ControlsPage.pas',
  CustomersPage in 'CustomersPage.pas',
  CustomerPage in 'CustomerPage.pas',
  CollectionsPage in 'CollectionsPage.pas',
  DialogsPage in 'DialogsPage.pas',
  SettingsPage in 'SettingsPage.pas',
  StylesPage in 'StylesPage.pas',
  ExtensionsPage in 'ExtensionsPage.pas',   // extensions (Source\Extensible)
  WinUI.Ext.XamlCombos,
  WinUI.Ext.XamlPickers,
  WinUI.Ext.XamlComboEx,
  WinUI.Ext.XamlExtras,
  DataGridPage in 'DataGridPage.pas',       // data grid (extension)
  WinUI.Ext.XamlDataGrid,
  MotionPage in 'MotionPage.pas',
  TransferPage in 'TransferPage.pas',
  WinUI.Windowing;

begin
  // single instance (native AppInstance): a second launch hands its command line to
  // the first one, which comes back to the front, and stops here
  if not WUISingleInstance then
    Exit;
  // shared styles and colors (Styles.xaml), like an App.xaml
  TXamlApplication.AddResources('Styles');
  TXamlApplication.Run(TShellWindow);
end.
