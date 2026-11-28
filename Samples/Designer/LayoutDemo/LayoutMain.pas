unit LayoutMain;

interface

uses
  System.SysUtils, System.Classes, System.StrUtils, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Layout, WinUI.App;

type
  TfrmLayout = class(TWinUIForm)
    sv: TWUISplitView;
    svPane: TWUISplitViewPart;
    spNav: TWUIStackPanel;
    lblNav: TWUILabel;
    btnHome: TWUIButton;
    btnCustomers: TWUIButton;
    btnOrders: TWUIButton;
    btnTogglePane: TWUIButton;
    svContent: TWUISplitViewPart;
    sb: TWUIScrollBox;
    lblTitle: TWUILabel;
    btnFilter: TWUIButton;
    gp: TWUIGrid;
    lblName: TWUILabel;
    edtName: TWUIEdit;
    lblCompany: TWUILabel;
    edtCompany: TWUIEdit;
    lblEmail: TWUILabel;
    edtEmail: TWUIEdit;
    lblPhone: TWUILabel;
    edtPhone: TWUIEdit;
    lblStreet: TWUILabel;
    edtStreet: TWUIEdit;
    lblZip: TWUILabel;
    edtZip: TWUIEdit;
    lblCity: TWUILabel;
    edtCity: TWUIEdit;
    lblCountry: TWUILabel;
    edtCountry: TWUIEdit;
    lblNotes: TWUILabel;
    edtNotes: TWUIEdit;
    lblLast: TWUILabel;
    edtLast: TWUIEdit;
    flyFilter: TWUIFlyout;
    chkActive: TWUICheckBox;
    chkOrders: TWUICheckBox;
    btnApply: TWUIButton;
    procedure btnTogglePaneClick(Sender: TObject);
    procedure btnApplyClick(Sender: TObject);
  end;

var
  frmLayout: TfrmLayout;

implementation

{$R *.dfm}

procedure TfrmLayout.btnTogglePaneClick(Sender: TObject);
begin
  sv.IsPaneOpen := not sv.IsPaneOpen;
end;

procedure TfrmLayout.btnApplyClick(Sender: TObject);
begin
  flyFilter.Hide;
  lblTitle.Caption := 'Fiche client (filtres : ' + IfThen(chkActive.Checked, 'actifs', 'tous') +
    IfThen(chkOrders.Checked, ', avec commandes', '') + ')';
end;

end.
