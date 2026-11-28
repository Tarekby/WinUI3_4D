unit EditPage;

// Saisie en place (ReadOnly = False) : l'éditeur natif suit le champ
//   Nom : TextBox (obligatoire)        Naissance : CalendarDatePicker (date)
//   Ville : ComboBox (champ lookup)    Statut : ComboBox (PickList de la colonne)
//   Actif : case à cocher (ckCheck)    Salaire : TextBox, règle dans OnValidateCell
// Clavier : double-clic ou F2, Entrée, Échap, Tab / Maj+Tab, Haut / Bas ; Inser ou
// Bas après la dernière ligne : ajout ; Ctrl+Suppr : suppression confirmée. Les
// erreurs s'affichent dans la page (sous la cellule et dans l'InfoBar).

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Data.DB, FireDAC.Comp.Client,
  WinUI.Controls, WinUI.Pages, WinUI.Ext.DataGrid;

type
  TEditPage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblHelp: TWUILabel;
    pnlTools: TWUIPanel;
    btnAdd: TWUIButton;
    btnDelete: TWUIButton;
    btnEdit: TWUIButton;
    tsReadOnly: TWUIToggleSwitch;
    tsConfirm: TWUIToggleSwitch;
    ibErrors: TWUIInfoBar;
    grid: TWUIDataGrid;
    lblStatus: TWUILabel;
    dsPersonnes: TDataSource;
    procedure btnAddClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
    procedure btnEditClick(Sender: TObject);
    procedure tsReadOnlyClick(Sender: TObject);
    procedure tsConfirmClick(Sender: TObject);
    procedure gridValidateCell(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
      var AText: string; var AError: string);
    procedure gridChange(Sender: TObject);
  private
    FVilles, FPersonnes: TFDMemTable;
    procedure DataChange(Sender: TObject; Field: TField);
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

{$R *.dfm}

uses
  ShowcaseData;

constructor TEditPage.Create(AOwner: TComponent);
begin
  inherited;
  FVilles := NewVilles(Self);
  FPersonnes := NewPersonnes(Self, FVilles);
  dsPersonnes.OnDataChange := DataChange;
  dsPersonnes.DataSet := FPersonnes;
  grid.Columns[3].PickList.CommaText := 'Prospect,Client,"Ancien client"';
end;

procedure TEditPage.btnAddClick(Sender: TObject);
begin
  grid.AppendRow;
end;

procedure TEditPage.btnDeleteClick(Sender: TObject);
begin
  grid.DeleteRow(grid.RowIndex);
end;

// Saisie par code : première cellule modifiable de la ligne courante
procedure TEditPage.btnEditClick(Sender: TObject);
begin
  if grid.RowIndex >= 0 then
    grid.EditCell(grid.RowIndex, grid.Columns[0]);
end;

procedure TEditPage.tsReadOnlyClick(Sender: TObject);
begin
  grid.EndEdit(False);
  grid.CancelNewRow;
  grid.ReadOnly := tsReadOnly.Checked;
  btnAdd.Enabled := not grid.ReadOnly;
  btnDelete.Enabled := not grid.ReadOnly;
  btnEdit.Enabled := not grid.ReadOnly;
end;

procedure TEditPage.tsConfirmClick(Sender: TObject);
begin
  grid.ConfirmDelete := tsConfirm.Checked;
end;

// Règles métier, vérifiées avant l'écriture dans le champ : le message s'affiche
// sous la cellule, la saisie reste ouverte
procedure TEditPage.gridValidateCell(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
  var AText: string; var AError: string);
var
  N: Currency;
begin
  if SameText(Field.FieldName, 'NOM') then
  begin
    AText := AText.Trim;
    if (AText <> '') and (Length(AText) < 2) then
      AError := 'Le nom doit compter au moins deux caractères';
  end
  else if SameText(Field.FieldName, 'SALAIRE') and (AText.Trim <> '') then
  begin
    // le format d'affichage (« 28 000 € ») est accepté à la saisie
    AText := AText.Replace('€', '').Replace(' ', '').Replace(#$202F, '').Replace(#$A0, '').Trim;
    if not TryStrToCurr(AText, N) or (N < 0) or (N > 500000) then
      AError := 'Salaire : montant de 0 à 500 000 €';
  end;
end;

procedure TEditPage.gridChange(Sender: TObject);
begin
  DataChange(nil, nil);
end;

procedure TEditPage.DataChange(Sender: TObject; Field: TField);
var
  State: string;
begin
  case FPersonnes.State of
    dsBrowse: State := 'consultation';
    dsEdit: State := 'modification';
    dsInsert: State := 'ajout (ligne nouvelle : enregistrée en la quittant, Échap l''annule)';
  else
    State := '';
  end;
  lblStatus.Caption := Format('%d personne(s) ; DataSet en %s', [FPersonnes.RecordCount, State]);
end;

initialization
  RegisterClass(TEditPage);

end.
