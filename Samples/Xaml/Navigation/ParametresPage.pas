unit ParametresPage;

// Paramètres : NavigationCacheMode="Required" dans le XAML, le Frame garde la
// page ; aucun code pour conserver les réglages entre deux visites.

interface

uses
  WinUI.Xaml.Runtime;

type
  TParametresPage = class(TXamlPage)
  end;

implementation

{$R *.xaml.res}

initialization
  XamlRegisterPage(TParametresPage);
end.
