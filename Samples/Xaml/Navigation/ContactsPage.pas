unit ContactsPage;

// Liste de contacts : un clic ouvre la fiche, le nom est le paramètre de navigation.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TContactsPage = class(TXamlPage)
  published
    procedure Liste_ItemClick(Sender: IInspectable; E: TXItemClickEventArgs);
  end;

implementation

{$R *.xaml.res}

uses
  DetailPage;

procedure TContactsPage.Liste_ItemClick(Sender: IInspectable; E: TXItemClickEventArgs);
begin
  Navigate(TDetailPage, E.ClickedItem);
end;

initialization
  XamlRegisterPage(TContactsPage);
end.
