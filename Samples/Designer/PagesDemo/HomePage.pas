unit HomePage;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Variants, Vcl.Controls,
  WinUI.Controls, WinUI.Pages;

type
  THomePage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblText: TWUILabel;
    btnCustomers: TWUIButton;
    btnCustomer: TWUIButton;
    lblInstance: TWUILabel;
    procedure WinUIPageCreate(Sender: TObject);
    procedure btnCustomersClick(Sender: TObject);
    procedure btnCustomerClick(Sender: TObject);
  end;

implementation

{$R *.dfm}

uses
  CustomersPage, CustomerPage;

var
  GInstances: Integer;

// CacheMode = pcDisabled (par défaut, comme en XAML) : une nouvelle instance à
// chaque navigation vers la page, retour compris
procedure THomePage.WinUIPageCreate(Sender: TObject);
begin
  Inc(GInstances);
  lblInstance.Caption := Format('Instance n° %d de cette page (CacheMode = pcDisabled : ' +
    'une nouvelle à chaque navigation)', [GInstances]);
end;

procedure THomePage.btnCustomersClick(Sender: TObject);
begin
  Navigate(TCustomersPage);
end;

// Paramètre de navigation : un identifiant (ici le nom), comme en XAML
procedure THomePage.btnCustomerClick(Sender: TObject);
begin
  Navigate(TCustomerPage, 'Grace Hopper', ntDrillIn);
end;

initialization
  // nom connu de TWUIFrame.StartPage et de TWUINavItem.PageClass
  RegisterClass(THomePage);

end.
