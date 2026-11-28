program Navigation;

// Exemple WinUI for Delphi : pages XAML et navigation native (NavigationView + Frame).

{$R 'ShellWindow.res' 'ShellWindow.rc'}
{$R 'AccueilPage.res' 'AccueilPage.rc'}
{$R 'ContactsPage.res' 'ContactsPage.rc'}
{$R 'DetailPage.res' 'DetailPage.rc'}
{$R 'ParametresPage.res' 'ParametresPage.rc'}

uses
  WinUI.Xaml.Runtime,
  ShellWindow in 'ShellWindow.pas',
  AccueilPage in 'AccueilPage.pas',
  ContactsPage in 'ContactsPage.pas',
  DetailPage in 'DetailPage.pas',
  ParametresPage in 'ParametresPage.pas';

begin
  TXamlApplication.Run(TShellWindow);
end.
