unit CustomersPage;

// Customer list (MVVM): bound to the shared store. The only code opens the
// selected customer in its own page, passed as the navigation parameter.

interface

uses
  WinUI.Xaml.Runtime;

type
  TCustomersPage = class(TXamlPage)
  private
    procedure OpenSelected;
  protected
    procedure Loaded; override;
  published
    procedure List_DoubleTapped;
    procedure Open_Click;
  end;

implementation

{$R *.xaml.res}

uses
  AppModel, CustomerPage;

procedure TCustomersPage.Loaded;
begin
  DataContext := Store;
end;

procedure TCustomersPage.OpenSelected;
begin
  if Store.Selected <> nil then
    Navigate(TCustomerPage, Store.Selected);
end;

procedure TCustomersPage.List_DoubleTapped;
begin
  OpenSelected;
end;

procedure TCustomersPage.Open_Click;
begin
  OpenSelected;
end;

initialization
  XamlRegisterPage(TCustomersPage);
end.
