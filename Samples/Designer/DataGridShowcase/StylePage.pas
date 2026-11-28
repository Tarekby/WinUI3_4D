unit StylePage;

// Mise en forme conditionnelle : OnGetCellStyle donne, pour chaque cellule de
// l'enregistrement courant, le ton du texte et du fond (couleurs du thème Fluent,
// qui suivent le mode clair / sombre), le gras et l'italique. Comme OnDrawColumnCell
// d'un TDBGrid, sans dessin : la cellule reste un TextBlock natif.

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Data.DB, FireDAC.Comp.Client,
  WinUI.Controls, WinUI.Pages, WinUI.Ext.DataGrid;

type
  TStylePage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblHelp: TWUILabel;
    pnlOptions: TWUIPanel;
    tsStyle: TWUIToggleSwitch;
    tsLines: TWUIToggleSwitch;
    lblLegend: TWUILabel;
    grid: TWUIDataGrid;
    dsCommandes: TDataSource;
    procedure gridGetCellStyle(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
      var AStyle: TWUIGridCellStyle);
    procedure tsStyleClick(Sender: TObject);
    procedure tsLinesClick(Sender: TObject);
  private
    FCommandes: TFDMemTable;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

{$R *.dfm}

uses
  ShowcaseData;

constructor TStylePage.Create(AOwner: TComponent);
begin
  inherited;
  FCommandes := NewCommandes(Self, 200);
  dsCommandes.DataSet := FCommandes;
end;

procedure TStylePage.gridGetCellStyle(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
  var AStyle: TWUIGridCellStyle);
begin
  if Field = nil then
    Exit;
  if Field.FieldName = 'Statut' then
  begin
    if Field.AsString = Statuts[0] then          // payée
    begin
      AStyle.Tone := ctSuccess;
      AStyle.BackTone := ctSuccess;
    end
    else if Field.AsString = Statuts[1] then     // en attente
    begin
      AStyle.Tone := ctCaution;
      AStyle.BackTone := ctCaution;
    end
    else if Field.AsString = Statuts[2] then     // annulée
    begin
      AStyle.Tone := ctSubtle;
      AStyle.Italic := True;
    end
    else                                         // impayée
    begin
      AStyle.Tone := ctCritical;
      AStyle.BackTone := ctCritical;
      AStyle.Bold := True;
    end;
  end
  else if Field.FieldName = 'Echeance' then
  begin
    if Field.AsDateTime < EncodeDate(2026, 6, 1) then
      AStyle.Tone := ctCaution;
  end
  else if Field.FieldName = 'Montant' then
  begin
    if Field.AsCurrency >= 20000 then
    begin
      AStyle.Tone := ctAccent;
      AStyle.Bold := True;
    end;
  end
  else if Field.FieldName = 'Relances' then
  begin
    if Field.AsInteger = 0 then
      AStyle.Tone := ctSubtle;
  end;
end;

// Sans gestionnaire : cellules à l'aspect par défaut (la grille se refait)
procedure TStylePage.tsStyleClick(Sender: TObject);
begin
  if tsStyle.Checked then
    grid.OnGetCellStyle := gridGetCellStyle
  else
    grid.OnGetCellStyle := nil;
end;

procedure TStylePage.tsLinesClick(Sender: TObject);
begin
  grid.GridLines := tsLines.Checked;
end;

initialization
  RegisterClass(TStylePage);

end.
