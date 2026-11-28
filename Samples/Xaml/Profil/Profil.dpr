program Profil;

// Exemple WinUI for Delphi MVVM : XAML lié par {Binding} à un modèle de vue Delphi.

{$R 'ProfilWindow.res' 'ProfilWindow.rc'}

uses
  WinUI.Xaml.Runtime,
  ProfilWindow in 'ProfilWindow.pas';

begin
  TXamlApplication.Run(TProfilWindow);
end.
