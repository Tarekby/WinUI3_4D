unit ReadPage;

// Lecture : colonnes déclarées (largeur, alignement), tri par
// en-tête (Maj+clic : plusieurs colonnes), regroupement (groupes natifs), largeur à la souris (double-clic : ajustée au contenu), menu de l'en-tête
// (colonnes masquées, déplacement), colonnes déplacées en glissant l'en-tête,
// disposition retenue d'un lancement à l'autre (Layout dans un fichier INI),
// colonnes figées à gauche pendant le défilement horizontal (FrozenColumns),
// infobulles des textes tronqués, traits, densité, sélection simple ou multiple,
// filtre du DataSet avec message de grille vide, clic sur une cellule, Ctrl+C.

interface

uses
  System.SysUtils, System.Classes, System.IOUtils, System.IniFiles, Vcl.Controls, Data.DB, FireDAC.Comp.Client,
  WinUI.Controls, WinUI.Pages, WinUI.Ext.DataGrid;

type
  TReadPage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblHelp: TWUILabel;
    pnlOptions: TWUIPanel;
    tsGridLines: TWUIToggleSwitch;
    tsTextHints: TWUIToggleSwitch;
    tsMulti: TWUIToggleSwitch;
    tsCompact: TWUIToggleSwitch;
    tsResize: TWUIToggleSwitch;
    tsGroup: TWUIToggleSwitch;
    edtFilter: TWUIEdit;
    grid: TWUIDataGrid;
    ibStatus: TWUIInfoBar;
    dsCommandes: TDataSource;
    procedure tsGridLinesClick(Sender: TObject);
    procedure tsTextHintsClick(Sender: TObject);
    procedure tsMultiClick(Sender: TObject);
    procedure tsCompactClick(Sender: TObject);
    procedure tsResizeClick(Sender: TObject);
    procedure tsGroupClick(Sender: TObject);
    procedure edtFilterChange(Sender: TObject);
    procedure gridChange(Sender: TObject);
    procedure gridCellClick(Sender: TObject; ARow: Integer; Column: TWUIDataGridColumn);
    procedure gridColumnResized(Sender: TObject; Column: TWUIDataGridColumn);
    procedure gridLayoutChanged(Sender: TObject);
    procedure gridFilterChanged(Sender: TObject);
  private
    FCommandes: TFDMemTable;
    procedure FilterRecord(DataSet: TDataSet; var Accept: Boolean);
    procedure ShowStatus(const AText: string);
    function LayoutFile: string;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

{$R *.dfm}

uses
  ShowcaseData;

constructor TReadPage.Create(AOwner: TComponent);
begin
  inherited;
  FCommandes := NewCommandes(Self, 300);
  FCommandes.OnFilterRecord := FilterRecord;
  dsCommandes.DataSet := FCommandes;
  // disposition du dernier lancement (colonnes, largeurs, tri)
  if TFile.Exists(LayoutFile) then
  begin
    var Ini := TMemIniFile.Create(LayoutFile);
    try
      grid.LoadLayout(Ini, 'Lecture');
    finally
      Ini.Free;
    end;
  end;
  tsGroup.Checked := grid.GroupField <> '';
end;

function TReadPage.LayoutFile: string;
begin
  Result := TPath.Combine(TPath.Combine(TPath.GetHomePath, 'WinUIForDelphi'), 'DataGridShowcase.ini');
end;

// Disposition changée par l'utilisateur : enregistrée tout de suite
procedure TReadPage.gridLayoutChanged(Sender: TObject);
begin
  ForceDirectories(ExtractFilePath(LayoutFile));
  var Ini := TMemIniFile.Create(LayoutFile);
  try
    grid.SaveLayout(Ini, 'Lecture');
    Ini.UpdateFile;
  finally
    Ini.Free;
  end;
  // regroupement choisi par le menu de l'en-tête : l'interrupteur suit
  tsGroup.Checked := grid.GroupField <> '';
  ShowStatus('Disposition enregistrée (DataGridShowcase.ini, dossier de l''utilisateur)');
end;

procedure TReadPage.ShowStatus(const AText: string);
begin
  ibStatus.Message := AText;
end;

procedure TReadPage.tsGridLinesClick(Sender: TObject);
begin
  grid.GridLines := tsGridLines.Checked;
end;

procedure TReadPage.tsTextHintsClick(Sender: TObject);
begin
  grid.TextHints := tsTextHints.Checked;
end;

procedure TReadPage.tsMultiClick(Sender: TObject);
begin
  grid.MultiSelect := tsMulti.Checked;
end;

procedure TReadPage.tsCompactClick(Sender: TObject);
begin
  if tsCompact.Checked then
    Density := wdCompact
  else
    Density := wdDefault;
end;

// Poignées de largeur dans l'en-tête (colonnes à largeur fixe) : glisser le trait
// vertical au bord droit ; OnColumnResized donne la nouvelle largeur (à mémoriser)
procedure TReadPage.tsResizeClick(Sender: TObject);
begin
  grid.ColumnResize := tsResize.Checked;
end;

// Groupes natifs de la ListView (en-têtes collants) : DataSet trié d'abord sur le
// type ; l'en-tête de chaque groupe donne le nombre de commandes et la somme des
// montants (Aggregate des colonnes). Aussi par le menu de l'en-tête de chaque colonne.
procedure TReadPage.tsGroupClick(Sender: TObject);
begin
  if tsGroup.Checked = (grid.GroupField <> '') then
    Exit;
  if tsGroup.Checked then
    grid.GroupField := 'Canal'
  else
    grid.GroupField := '';
  gridLayoutChanged(grid);
end;

// Filtre de l'application (OnFilterRecord) : la grille se recharge d'elle-même. Les
// filtres de colonne (entonnoirs) passent aussi par le DataSet : la grille appelle
// ce gestionnaire d'abord. Filtered reste à True (False suspendrait les entonnoirs) ;
// le basculer refiltre
procedure TReadPage.FilterRecord(DataSet: TDataSet; var Accept: Boolean);
begin
  // Contains('') vaut False en Delphi (Pos) : texte vide = tout accepter
  var T := edtFilter.Text.Trim.ToLower;
  Accept := (T = '') or DataSet.FieldByName('Client').AsString.ToLower.Contains(T);
end;

procedure TReadPage.edtFilterChange(Sender: TObject);
begin
  FCommandes.Filtered := False;
  FCommandes.Filtered := True;
  ShowStatus(Format('%d commande(s) affichée(s)', [grid.RowCount]));
end;

procedure TReadPage.gridFilterChanged(Sender: TObject);
begin
  ShowStatus(Format('%d commande(s) affichée(s)', [grid.RowCount]));
end;

procedure TReadPage.gridChange(Sender: TObject);
begin
  if grid.MultiSelect and (grid.SelCount > 1) then
    ShowStatus(Format('%d lignes sélectionnées (Ctrl / Maj + clic, Ctrl+A)', [grid.SelCount]))
  else
    ShowStatus(Format('Ligne %d / %d : commande %s', [grid.RowIndex + 1, grid.RowCount,
      FCommandes.FieldByName('NumCommande').AsString]));
end;

procedure TReadPage.gridCellClick(Sender: TObject; ARow: Integer; Column: TWUIDataGridColumn);
begin
  ShowStatus(Format('Cellule cliquée : ligne %d, colonne « %s » = %s', [ARow + 1, Column.DisplayTitle,
    FCommandes.FieldByName(Column.FieldName).DisplayText]));
end;

procedure TReadPage.gridColumnResized(Sender: TObject; Column: TWUIDataGridColumn);
begin
  ShowStatus(Format('Colonne « %s » : %d px', [Column.DisplayTitle, Column.Width]));
end;

initialization
  RegisterClass(TReadPage);

end.
