unit NavMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Navigation, WinUI.App;

type
  TfrmNav = class(TWinUIForm)
    nav: TWUINavigationView;
    pgHome: TWUIPanel;
    pgDocs: TWUIPanel;
    pgContacts: TWUIPanel;
    pgHelp: TWUIPanel;
    pgSettings: TWUIPanel;
    lblHome: TWUILabel;
    lblHomeSub: TWUILabel;
    btnGoDocs: TWUIButton;
    lblDocs: TWUILabel;
    lstDocs: TWUIListBox;
    lblContacts: TWUILabel;
    edtSearch: TWUIEdit;
    lstContacts: TWUIListBox;
    lblHelp: TWUILabel;
    lblSettings: TWUILabel;
    tsDark: TWUIToggleSwitch;
    pgInvoices: TWUIPanel;
    lblInvoices: TWUILabel;
    lblInvoicesSub: TWUILabel;
    pgContracts: TWUIPanel;
    lblContracts: TWUILabel;
    btnGoInvoices: TWUIButton;
    procedure FormCreate(Sender: TObject);
    procedure navChange(Sender: TObject);
    procedure btnGoDocsClick(Sender: TObject);
    procedure tsDarkClick(Sender: TObject);
    procedure edtSearchChange(Sender: TObject);
    procedure btnGoInvoicesClick(Sender: TObject);
  end;

var
  frmNav: TfrmNav;

implementation

{$R *.dfm}

const
  AllContacts: array[0..5] of string = ('Ada Lovelace', 'Alan Turing', 'Grace Hopper',
    'Niklaus Wirth', 'Anders Hejlsberg', 'Margaret Hamilton');

procedure TfrmNav.FormCreate(Sender: TObject);
begin
  navChange(nav);   // titre de la page affichée au départ
end;

// Changement de page par l'utilisateur ; appelé aussi après une navigation par code
procedure TfrmNav.navChange(Sender: TObject);
begin
  if nav.SettingsSelected then
    Caption := 'NavDemo - Paramètres'
  else if nav.ItemIndex >= 0 then
    Caption := 'NavDemo - ' + nav.Items[nav.ItemIndex].Caption;
end;

procedure TfrmNav.btnGoDocsClick(Sender: TObject);
begin
  nav.ItemIndex := 1;   // par code : pas d'OnChange (comme TPageControl)
  navChange(nav);
end;

// Sous-page : la NavigationView déplie « Documents » pour la sélectionner
procedure TfrmNav.btnGoInvoicesClick(Sender: TObject);
begin
  nav.ItemIndex := 2;
  navChange(nav);
end;

procedure TfrmNav.tsDarkClick(Sender: TObject);
begin
  if tsDark.Checked then
    Theme := wtDark
  else
    Theme := wtLight;
end;

procedure TfrmNav.edtSearchChange(Sender: TObject);
begin
  lstContacts.Items.BeginUpdate;
  try
    lstContacts.Items.Clear;
    for var S in AllContacts do
      if S.ToLower.Contains(edtSearch.Text.ToLower) then
        lstContacts.Items.Add(S);
  finally
    lstContacts.Items.EndUpdate;
  end;
end;

end.
