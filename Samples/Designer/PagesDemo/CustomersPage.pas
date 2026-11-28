unit CustomersPage;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Variants, Vcl.Controls,
  WinUI.Controls, WinUI.Pages;

type
  TCustomersPage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblCache: TWUILabel;
    edtSearch: TWUIEdit;
    lstCustomers: TWUIListBox;
    procedure edtSearchChange(Sender: TObject);
    procedure lstCustomersClick(Sender: TObject);
  end;

implementation

{$R *.dfm}

uses
  CustomerPage;

const
  AllCustomers: array[0..7] of string = ('Ada Lovelace', 'Alan Turing', 'Grace Hopper',
    'Niklaus Wirth', 'Anders Hejlsberg', 'Margaret Hamilton', 'Edsger Dijkstra', 'Barbara Liskov');

procedure TCustomersPage.edtSearchChange(Sender: TObject);
begin
  lstCustomers.Items.BeginUpdate;
  try
    lstCustomers.Items.Clear;
    for var S in AllCustomers do
      if S.ToLower.Contains(edtSearch.Text.ToLower) then
        lstCustomers.Items.Add(S);
  finally
    lstCustomers.Items.EndUpdate;
  end;
end;

// Vers le détail : zoom avant (DrillIn), le nom en paramètre
procedure TCustomersPage.lstCustomersClick(Sender: TObject);
begin
  if lstCustomers.ItemIndex >= 0 then
    Navigate(TCustomerPage, lstCustomers.Items[lstCustomers.ItemIndex], ntDrillIn);
end;

initialization
  // nom connu de TWUIFrame.StartPage et de TWUINavItem.PageClass
  RegisterClass(TCustomersPage);

end.
