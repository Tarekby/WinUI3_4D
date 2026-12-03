unit DetailPage;

// Fiche d'un contact : reçoit le nom par le paramètre de navigation.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TDetailPage = class(TXamlPage)
  private
    Titre: TXTextBlock;
    Info: TXTextBlock;
  protected
    procedure NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode); override;
  published
    procedure btnRetour_Click;
  end;

implementation

{$R *.xaml.res}

procedure TDetailPage.NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode);
const
  Modes: array[Navigation_NavigationMode] of string = ('New', 'Back', 'Forward', 'Refresh');
begin
  var Nom := WUIUnboxString(AParameter);
  Titre.Text := Nom;
  Info.Text := Format('Ouverte par Navigate(TDetailPage, ''%s''), mode %s. ' +
    'Courriel : %s@example.com', [Nom, Modes[AMode], Nom.ToLower.Replace(' ', '.')]);
end;

procedure TDetailPage.btnRetour_Click;
begin
  GoBack;
end;

initialization
  XamlRegisterPage(TDetailPage);
end.
