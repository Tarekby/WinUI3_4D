unit MasterDetailPage;

// Maître-détail : deux grilles sur deux TFDMemTable reliés par MasterSource, comme
// deux TDBGrid. La ligne choisie dans le maître place son curseur, ce qui
// rafraîchit le détail ; le détail est en colonnes automatiques (booléen : case).

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Data.DB, FireDAC.Comp.Client,
  WinUI.Controls, WinUI.Pages, WinUI.Ext.DataGrid;

type
  TMasterDetailPage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblHelp: TWUILabel;
    gridCommandes: TWUIDataGrid;
    lblDetail: TWUILabel;
    gridLignes: TWUIDataGrid;
    lblStatus: TWUILabel;
    dsCommandes: TDataSource;
    dsLignes: TDataSource;
    procedure gridCommandesChange(Sender: TObject);
  private
    FCommandes, FLignes: TFDMemTable;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

{$R *.dfm}

uses
  ShowcaseData;

constructor TMasterDetailPage.Create(AOwner: TComponent);
begin
  inherited;
  FCommandes := NewCommandes(Self, 60);
  dsCommandes.DataSet := FCommandes;
  FLignes := NewLignes(Self, dsCommandes, 60);
  dsLignes.DataSet := FLignes;
end;

procedure TMasterDetailPage.gridCommandesChange(Sender: TObject);
begin
  lblStatus.Caption := Format('Commande %s (%s) : %d ligne(s)', [FCommandes.FieldByName('NumCommande').AsString,
    FCommandes.FieldByName('Client').AsString, FLignes.RecordCount]);
end;

initialization
  RegisterClass(TMasterDetailPage);

end.
