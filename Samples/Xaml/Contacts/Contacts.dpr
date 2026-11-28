program Contacts;

// Exemple WinUI for Delphi : interface en XAML (MainWindow.xaml), code-behind Delphi.

{$R 'MainWindow.res' 'MainWindow.rc'}

uses
  WinUI.Xaml.Runtime,
  MainWindow in 'MainWindow.pas';

begin
  TXamlApplication.Run(TMainWindow);
end.
