unit PersonPage;

// Page of one person (PersonPage.xaml): the name is the navigation parameter.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TPersonPage = class(TXamlPage)
  private
    Title: TXTextBlock;
    Info: TXTextBlock;
  protected
    procedure NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode); override;
  published
    procedure btnBack_Click;
  end;

implementation

{$R *.xaml.res}

procedure TPersonPage.NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode);
begin
  var Name := WUIUnboxString(AParameter);
  Title.Text := Name;
  Info.Text := Format('Opened by Navigate(TPersonPage, ''%s'') in the WinUI Frame of a ' +
    'TWUIHost. The XAML Back button below and the VCL Back button of the form both go back. ' +
    'E-mail: %s@example.com', [Name, Name.ToLower.Replace(' ', '.')]);
end;

procedure TPersonPage.btnBack_Click;
begin
  GoBack;
end;

initialization
  XamlRegisterPage(TPersonPage);
end.
