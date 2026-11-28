unit AccueilPage;

// Page d'accueil. Sans NavigationCacheMode, le Frame recrée la page à chaque
// visite (le compteur d'instances le montre).

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TAccueilPage = class(TXamlPage)
  private
    test2: TXTextBlock;
    txtbTest: TXTextBlock;
    btnContacts: TXButton;
    class var FInstances: Integer;
  private
    Visites: TXTextBlock;
  protected
    procedure Loaded; override;
  published
    procedure btnContacts_Click;
  end;

implementation

uses
  ContactsPage;

procedure TAccueilPage.Loaded;
begin
  Inc(FInstances);
  Visites.Text := Format('Instance n° %d de la page', [FInstances]);
end;

procedure TAccueilPage.btnContacts_Click;
begin
  test2.Text:= 'terse';
  Navigate(TContactsPage);
end;

initialization
  XamlRegisterPage(TAccueilPage);
end.
