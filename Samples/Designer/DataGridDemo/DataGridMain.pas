unit DataGridMain;

{ TWUIDataGrid : grille maître (colonnes déclarées, tri par en-tête) et grille
  détail (colonnes automatiques) reliées par MasterSource, comme deux TDBGrid.
  Grille détail modifiable (ReadOnly = False) : double-clic ou F2 sur une cellule,
  Entrée valide, Échap abandonne ; erreurs affichées dans la page (ibSaisie). }

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  Data.DB,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Comp.DataSet, FireDAC.Comp.Client,
  WinUI.Forms, WinUI.Controls, WinUI.Ext.DataGrid;

type
  TfrmDataGrid = class(TWinUIForm)
    lblTitre: TWUILabel;
    tsCompact: TWUIToggleSwitch;
    lblMaitre: TWUILabel;
    gridCommandes: TWUIDataGrid;
    lblDetail: TWUILabel;
    gridLignes: TWUIDataGrid;
    lblStatut: TWUILabel;
    ibSaisie: TWUIInfoBar;
    dsCommandes: TDataSource;
    dsLignes: TDataSource;
    procedure FormCreate(Sender: TObject);
    procedure tsCompactClick(Sender: TObject);
    procedure gridCommandesChange(Sender: TObject);
    procedure gridCommandesDblClick(Sender: TObject);
    procedure gridLignesValidateCell(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
      var AText: string; var AError: string);
  private
    FCommandes: TFDMemTable;
    FLignes: TFDMemTable;
  end;

var
  frmDataGrid: TfrmDataGrid;

implementation

{$R *.dfm}

procedure TfrmDataGrid.FormCreate(Sender: TObject);
const
  Clients: array[0..3] of string = ('Atelier Duval', 'Boulangerie Martin', 'Garage du Port', 'Pharmacie Centrale');
  Canaux: array[0..2] of string = ('Boutique', 'Site web', 'T'#233'l'#233'phone');
  Produits: array[0..2] of string = ('Ordinateur portable', #201'cran 27 pouces', 'Clavier sans fil');
begin
  FCommandes := TFDMemTable.Create(Self);
  with FCommandes.FieldDefs do
  begin
    Add('NumCommande', ftString, 12);
    Add('Client', ftString, 60);
    Add('Canal', ftString, 30);
    Add('DateCommande', ftDate);
    Add('Echeance', ftDate);
    Add('Relances', ftInteger);
    Add('Montant', ftCurrency);
  end;
  FCommandes.CreateDataSet;
  for var I := 1 to 40 do
    FCommandes.AppendRecord([Format('CMD-%.4d', [I]), Clients[I mod 4], Canaux[I mod 3],
      EncodeDate(2025, 1 + I mod 12, 1 + I mod 28), EncodeDate(2025, 1 + I mod 12, 1 + I mod 28) + 30, I mod 4, 1500 + I * 250.5]);
  FCommandes.First;
  (FCommandes.FieldByName('Montant') as TCurrencyField).DisplayFormat := '#,##0.00 '#8364;

  FLignes := TFDMemTable.Create(Self);
  with FLignes.FieldDefs do
  begin
    Add('NumCommande', ftString, 12);
    Add('Produit', ftString, 40);
    Add('Quantite', ftInteger);
    Add('Livre', ftBoolean);
  end;
  FLignes.CreateDataSet;
  for var I := 1 to 40 do
    for var J := 0 to I mod 3 do
      FLignes.AppendRecord([Format('CMD-%.4d', [I]), Produits[J], 1 + (I + J) mod 4, Odd(I + J)]);
  FLignes.FieldByName('NumCommande').Visible := False;
  FLignes.FieldByName('Produit').Required := True;
  FLignes.FieldByName('Quantite').DisplayLabel := 'Quantit'#233;
  FLignes.FieldByName('Livre').DisplayLabel := 'Livr'#233;

  dsCommandes.DataSet := FCommandes;
  FLignes.IndexFieldNames := 'NumCommande';
  FLignes.MasterSource := dsCommandes;
  FLignes.MasterFields := 'NumCommande';
  dsLignes.DataSet := FLignes;
end;

procedure TfrmDataGrid.tsCompactClick(Sender: TObject);
begin
  if tsCompact.Checked then
    Density := wdCompact
  else
    Density := wdDefault;
end;

procedure TfrmDataGrid.gridCommandesChange(Sender: TObject);
begin
  lblStatut.Caption := Format('Ligne %d / %d  -  commande %s  -  %d ligne(s)',
    [gridCommandes.RowIndex + 1, gridCommandes.RowCount, FCommandes.FieldByName('NumCommande').AsString, FLignes.RecordCount]);
end;

// Règle métier vérifiée avant l'écriture : message affiché sous la cellule
procedure TfrmDataGrid.gridLignesValidateCell(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
  var AText: string; var AError: string);
begin
  if SameText(Field.FieldName, 'Quantite') then
  begin
    var N: Integer;
    if not TryStrToInt(Trim(AText), N) or (N < 1) or (N > 20) then
      AError := 'Quantit'#233' : nombre entier de 1 '#224' 20';
  end;
end;

procedure TfrmDataGrid.gridCommandesDblClick(Sender: TObject);
begin
  ShowMessage('Commande ' + FCommandes.FieldByName('NumCommande').AsString + ' : ' + FCommandes.FieldByName('Client').AsString);
end;

end.
