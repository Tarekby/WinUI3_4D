unit DragPage;

// Glisser-déposer de lignes entre deux grilles (DragRows / AcceptRows) : les lignes
// sélectionnées (sélection multiple) passent d'une liste à l'autre. OnRowsDrop
// reçoit la grille source (DraggedRows) ; OnDropCaption, le texte sous la souris
// selon la position d'insertion.

interface

uses
  System.SysUtils, System.StrUtils, System.Classes, System.Variants, Vcl.Controls, Data.DB, FireDAC.Comp.Client,
  WinUI.Controls, WinUI.Pages, WinUI.Ext.DataGrid;

type
  TDragPage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblHelp: TWUILabel;
    pnlLeft: TWUIPanel;
    lblLeft: TWUILabel;
    gridTodo: TWUIDataGrid;
    pnlRight: TWUIPanel;
    lblRight: TWUILabel;
    gridDone: TWUIDataGrid;
    lblStatus: TWUILabel;
    dsTodo: TDataSource;
    dsDone: TDataSource;
    procedure GridRowsDrop(Sender: TObject; ASource: TWUIDataGrid);
    procedure GridDropCaption(Sender: TObject; ARow: Integer; var ACaption: string);
  private
    FTodo, FDone: TFDMemTable;
    function NewList(AFrom, ACount: Integer): TFDMemTable;
  public
    constructor Create(AOwner: TComponent); override;
  end;

implementation

{$R *.dfm}

uses
  ShowcaseData;

function TDragPage.NewList(AFrom, ACount: Integer): TFDMemTable;
begin
  Result := TFDMemTable.Create(Self);
  Result.FieldDefs.Add('NumCommande', ftString, 12);
  Result.FieldDefs.Add('Client', ftString, 60);
  Result.FieldDefs.Add('Canal', ftString, 30);
  Result.CreateDataSet;
  Result.FieldByName('NumCommande').DisplayLabel := 'N° commande';
  Result.FieldByName('Client').DisplayLabel := 'Client';
  Result.FieldByName('Canal').DisplayLabel := 'Canal';
  for var I := AFrom to AFrom + ACount - 1 do
    Result.AppendRecord([Format('CMD-%.5d', [I]), Clients[I mod 6], Canaux[I mod 3]]);
  Result.First;
end;

constructor TDragPage.Create(AOwner: TComponent);
begin
  inherited;
  FTodo := NewList(1, 15);
  FDone := NewList(100, 3);
  dsTodo.DataSet := FTodo;
  dsDone.DataSet := FDone;
end;

// Lignes de ASource déposées sur Sender : copiées dans le jeu cible, retirées du
// jeu source
procedure TDragPage.GridRowsDrop(Sender: TObject; ASource: TWUIDataGrid);
var
  Target: TWUIDataGrid;
  Src, Dst: TDataSet;
  Rows: TArray<TArray<Variant>>;
begin
  Target := Sender as TWUIDataGrid;
  if ASource = Target then
    Exit;   // même grille : pas de réordonnancement dans cette démo
  Src := ASource.DataSource.DataSet;
  Dst := Target.DataSource.DataSet;
  // valeurs des lignes glissées (DraggedRows : lignes de la source, dans l'ordre)
  for var R in ASource.DraggedRows do
  begin
    ASource.RowIndex := R;
    var Values: TArray<Variant>;
    SetLength(Values, Src.FieldCount);
    for var F := 0 to Src.FieldCount - 1 do
      Values[F] := Src.Fields[F].Value;
    Rows := Rows + [Values];
  end;
  for var V in Rows do
  begin
    Dst.Append;
    for var F := 0 to High(V) do
      Dst.Fields[F].Value := V[F];
    Dst.Post;
    if Src.Locate('NumCommande', V[0], []) then
      Src.Delete;
  end;
  lblStatus.Caption := Format('%d ligne(s) déplacée(s) vers « %s » (position de dépôt : %d)',
    [Length(Rows), IfThen(Target = gridDone, 'Expédiées', 'À expédier'), Target.DropRow + 1]);
end;

procedure TDragPage.GridDropCaption(Sender: TObject; ARow: Integer; var ACaption: string);
begin
  if Sender = gridDone then
    ACaption := Format('Programmer (position %d)', [ARow + 1])
  else
    ACaption := 'Remettre à programmer';
end;

initialization
  RegisterClass(TDragPage);

end.
