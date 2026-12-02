unit CustomerPage;

// Customer detail: the navigation parameter (the TCustomer of the list) becomes
// the DataContext. Delete asks first with a native ContentDialog.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Xaml.Runtime, WinUI.Xaml.Controls, WinUI.Xaml.Binding;

type
  TCustomerPage = class(TXamlPage)
  private
    Path: TXBreadcrumbBar;
    ConfirmDelete: TXContentDialog;
    FDeleted: Boolean;
  protected
    procedure NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode); override;
  published
    procedure Path_ItemClicked(Sender: TXBreadcrumbBar; E: TXBreadcrumbBarItemClickedEventArgs);
    procedure Back_Click;
    procedure Delete_Click;
    procedure ConfirmDelete_PrimaryButtonClick;
    procedure ConfirmDelete_Closed;
  end;

implementation

{$R *.xaml.res}

uses
  AppModel;

procedure TCustomerPage.NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode);
begin
  DataContext := AParameter;
  var Items := TXamlList.Create;
  Items.Add('Customers');
  Items.Add(XamlObjectOf(AParameter).ToString);
  Path.ItemsSource := Items;
end;

// Breadcrumb: the first item goes back to the list
procedure TCustomerPage.Path_ItemClicked(Sender: TXBreadcrumbBar; E: TXBreadcrumbBarItemClickedEventArgs);
begin
  if E.Index = 0 then
    GoBack;
end;

procedure TCustomerPage.Back_Click;
begin
  GoBack;
end;

procedure TCustomerPage.Delete_Click;
begin
  ConfirmDelete.ShowAsync;
end;

procedure TCustomerPage.ConfirmDelete_PrimaryButtonClick;
begin
  var Customer := XamlObjectOf(DataContext) as TCustomer;
  if Customer <> nil then
    Store.RemoveCustomer(Customer);
  FDeleted := True;
end;

// Leave the page once the dialog is closed, not while it closes
procedure TCustomerPage.ConfirmDelete_Closed;
begin
  if FDeleted then
    GoBack;
end;

initialization
  XamlRegisterPage(TCustomerPage);
end.
