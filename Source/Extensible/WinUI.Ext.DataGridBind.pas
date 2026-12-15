{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.DataGridBind;

// Extensions WinUI for Delphi : LiveBindings de la grille de données (TWUIDataGrid).
// Un TLinkGridToDataSource relie la grille à un TBindSourceDB, sur une fiche, dans un
// data module, ou en XAML (attribut BindSource de <wui:DataGrid>, voir
// WinUI.Ext.XamlDataGrid) :
//
//   LinkGridToDataSource1.DataSource := dmData.bsOrders;   // TBindSourceDB
//   LinkGridToDataSource1.GridControl := WUIDataGrid1;
//
// La grille garde son propre accès aux données (tri, filtres, regroupement, saisie,
// pages…) : le lien lui donne la source (le TDataSource du TBindSourceDB) et ses
// colonnes, sans recopier les cellules. Colonnes du lien (Columns : MemberName, Header,
// Width, Visible, Alignment, ReadOnly) : elles remplacent celles de la grille ; lien sans colonnes :
// la grille garde les siennes, sinon une colonne par champ. Lien actif : grille reliée ;
// lien désactivé ou détruit : grille déliée.
//
// Unité ajoutée à la clause uses par le concepteur LiveBindings (UsesUnits).
//
// Point d'extension : un composant qui contient une TWUIDataGrid se rend
// liable en enregistrant ses propres fabriques (TLinkGridToDataSourceColumnFactory et
// TBindEditorFactory) qui renvoient WUIGridColumnManager / WUIGridBindEditor de sa grille.

interface

uses
  WinUI.Ext.DataGrid;

/// Gestion des colonnes du lien (ILinkGridToDataSourceControlManager) pour AGrid
function WUIGridColumnManager(AGrid: TWUIDataGrid): IInterface;
/// Éditeur de liste du lien (IBindListEditorCommon, IBindListEditor) pour AGrid
function WUIGridBindEditor(AGrid: TWUIDataGrid): IInterface;

implementation

uses
  System.SysUtils, System.Classes, System.Rtti, System.Bindings.EvalProtocol, Data.DB, Data.Bind.Components, Data.Bind.Grid,
  Data.Bind.DBScope, WinUI.Xaml.Lang;

const
  sDfm = 'DFM';
  sNotDataSetSource: TXamlText = (
    EN: '%s: a data grid is linked to a TBindSourceDB (data set), not to %s';
    FR: '%s : une grille de données se lie à un TBindSourceDB (jeu de données), pas à %s';
    DE: '%s: ein Datenraster wird an eine TBindSourceDB (Datenmenge) gebunden, nicht an %s';
    JA: '%s: データグリッドは TBindSourceDB (データセット) にリンクします。%s にはリンクできません');

type
  /// État du lien d'une grille (composant possédé par la grille : libéré avec elle)
  TGridLinkState = class(TComponent)
  public
    Source: TDataSource;      // source donnée par le lien (nil : aucune)
    LinkColumns: Boolean;     // colonnes actuelles créées par le lien
    Cleared: Boolean;         // ClearColumns reçu, colonnes du lien pas encore posées
  end;

  /// Colonnes du lien -> colonnes de la grille
  TWUIGridColumnManager = class(TInterfacedObject, ILinkGridToDataSourceControlManager)
  private
    FGrid: TWUIDataGrid;
    FDefaultColumnWidth: Integer;
    procedure Bind(ADataSource: TBaseLinkingBindSource);
    function Add(const ADescription: TCreateColumnDescription; ACollection: Boolean): Integer;
    procedure Apply(AColumn: TWUIDataGridColumn; const ADescription: TCreateColumnDescription);
    function Describe(AIndex: Integer; const ADescription: TCreateColumnDescription): TLinkGridColumnDescription;
  public
    constructor Create(AGrid: TWUIDataGrid);
    function GetDefaultColumnWidth: Integer;
    procedure SetDefaultColumnWidth(AWidth: Integer);
    procedure BeginUpdate;
    procedure EndUpdate;
    procedure ClearColumns;
    function CanAddColumn(AColumn: TBaseLinkGridToDataSourceColumn): Boolean; overload;
    function CanAddColumn(ADataSource: TBaseLinkingBindSource; const AMemberName: string): Boolean; overload;
    function AddColumn(AColumn: TBaseLinkGridToDataSourceColumn): Integer; overload;
    function AddColumn(ADataSource: TBaseLinkingBindSource; const AMemberName: string): Integer; overload;
    procedure UpdateColumn(AIndex: Integer; AColumn: TBaseLinkGridToDataSourceColumn); overload;
    procedure UpdateColumn(AIndex: Integer; ADataSource: TBaseLinkingBindSource; const AMemberName: string); overload;
    function DescribeColumn(AIndex: Integer; AColumn: TBaseLinkGridToDataSourceColumn): TLinkGridColumnDescription; overload;
    function DescribeColumn(AIndex: Integer; ADataSource: TBaseLinkingBindSource;
      const AMemberName: string): TLinkGridColumnDescription; overload;
  end;

  TWUIGridColumnFactory = class(TLinkGridToDataSourceColumnFactory)
  public
    function FrameworkExt: string; override;
    function GridClasses: TArray<TComponentClass>; override;
    function Supports(AIntf: TGuid; AGrid: TComponent): Boolean; override;
    function UsesUnits: TArray<string>; override;
    function CreateFactory(AIntf: TGuid; AGrid: TComponent): IInterface; override;
  end;

  /// Éditeur de liste du lien : la grille lit elle-même le jeu de données (aucune
  /// expression de cellule, aucune ligne recopiée) ; il relie et délie la grille
  TWUIGridBindEditor = class(TInterfacedObject, IBindListEditorCommon, IBindListEditor)
  private
    FGrid: TWUIDataGrid;
  public
    constructor Create(AGrid: TWUIDataGrid);
    { IBindListEditorCommon }
    procedure BeginUpdate;
    procedure EndUpdate;
    function GetRowCount: Integer;
    procedure ClearList;
    function GetSelectedItem: TObject;
    function GetSelectedText: string;
    function GetSelectedValue: TValue;
    function GetPositionGetter(var AGetter: string; var ABase: Integer): Boolean;
    function GetPositionSetter(var ASetter: string; var ABase: Integer): Boolean;
    { IBindListEditor }
    procedure SetSelectedValue(const AValue: TValue);
    procedure SetSelectedText(const AValue: string);
    function AddItem(Select: Boolean = False): IScope;
    function InsertItem(Select: Boolean = False): IScope;
    function CanInsertItem: Boolean;
    procedure DeleteToEnd;
    function UpdateNeeded(ARecordEnumerator: IScopeRecordEnumerator): Boolean;
    function RefreshNeeded(ARecordEnumerator: IScopeRecordEnumerator): Boolean;
    procedure UpdateList(ARecordEnumerator: IScopeRecordEnumerator; AFormatProc: TFormatCallback);
    procedure FillList(ARecordEnumerator: IScopeRecordEnumerator; AFormatProc: TFormatCallback);
    function CurrentItem: IScope;
    function MoveNext: Boolean;
    procedure SetExpectedRowCount(ARowCount: Integer);
  end;

  TWUIGridEditorFactory = class(TBindEditorFactory)
  public
    function Supports(AIntf: TGuid; AObject: TObject): Boolean; override;
    function CreateEditor(AIntf: TGuid; AObject: TObject): IInterface; override;
  end;

function StateOf(AGrid: TWUIDataGrid; ACreate: Boolean): TGridLinkState;
begin
  for var I := 0 to AGrid.ComponentCount - 1 do
    if AGrid.Components[I] is TGridLinkState then
      Exit(TGridLinkState(AGrid.Components[I]));
  if ACreate then
  begin
    Result := TGridLinkState.Create(AGrid);
    Result.Cleared := True;   // premier ajout : choix entre colonnes du lien et de la grille
  end
  else
    Result := nil;
end;

// Le lien actif relie la grille à la source retenue (rien si elle l'est déjà)
procedure ApplySource(AGrid: TWUIDataGrid);
begin
  var State := StateOf(AGrid, False);
  if (State <> nil) and (State.Source <> nil) and (AGrid.DataSource <> State.Source) then
    AGrid.DataSource := State.Source;
end;

{ TWUIGridColumnManager }

constructor TWUIGridColumnManager.Create(AGrid: TWUIDataGrid);
begin
  inherited Create;
  FGrid := AGrid;
  FDefaultColumnWidth := 120;
end;

// Source du lien : le TDataSource du TBindSourceDB, retenu pour la grille et posé
procedure TWUIGridColumnManager.Bind(ADataSource: TBaseLinkingBindSource);
begin
  if ADataSource = nil then
    Exit;
  if not (ADataSource is TBindSourceDB) then
    raise EBindCompError.CreateFmt(XT(sNotDataSetSource), [FGrid.Name, ADataSource.ClassName]);
  StateOf(FGrid, True).Source := TBindSourceDB(ADataSource).DataSource;
  ApplySource(FGrid);
end;

procedure TWUIGridColumnManager.Apply(AColumn: TWUIDataGridColumn; const ADescription: TCreateColumnDescription);
begin
  AColumn.FieldName := ADescription.MemberName;
  AColumn.Title := ADescription.Header;
  if ADescription.Width > 0 then
    AColumn.Width := ADescription.Width
  else
    AColumn.Width := FDefaultColumnWidth;
  AColumn.Visible := ADescription.Visible;
  AColumn.ReadOnly := ADescription.ReadOnly;
  if not ADescription.DefaultAlignment then
    AColumn.Alignment := ADescription.Alignment;
end;

// Colonnes du lien (ACollection) : remplacent celles de la grille. Colonnes par défaut
// (une par champ) : seulement si la grille n'a pas les siennes (XAML, concepteur)
function TWUIGridColumnManager.Add(const ADescription: TCreateColumnDescription; ACollection: Boolean): Integer;
begin
  Bind(ADescription.DataSource);
  var State := StateOf(FGrid, True);
  if State.Cleared then
  begin
    State.Cleared := False;
    if ACollection or State.LinkColumns then
    begin
      FGrid.Columns.Clear;
      State.LinkColumns := True;
    end
    else
      State.LinkColumns := FGrid.Columns.Count = 0;
  end;
  if not State.LinkColumns then
  begin
    // colonnes de la grille gardées : index de la colonne du même champ
    for var I := 0 to FGrid.Columns.Count - 1 do
      if SameText(FGrid.Columns[I].FieldName, ADescription.MemberName) then
        Exit(I);
    Exit(-1);
  end;
  var C := FGrid.Columns.Add;
  Apply(C, ADescription);
  Result := C.Index;
end;

// Aucune expression : la grille lit et écrit elle-même les champs
function TWUIGridColumnManager.Describe(AIndex: Integer;
  const ADescription: TCreateColumnDescription): TLinkGridColumnDescription;
begin
  Result := TLinkGridColumnDescription.Create(nil, '', AIndex, '', ADescription.MemberName,
    ADescription.ColumnStyle, nil, nil, nil);
end;

function TWUIGridColumnManager.GetDefaultColumnWidth: Integer;
begin
  Result := FDefaultColumnWidth;
end;

// 64 (valeur par défaut du lien, pensée pour un TStringGrid) : largeur de la grille
procedure TWUIGridColumnManager.SetDefaultColumnWidth(AWidth: Integer);
begin
  if (AWidth > 0) and (AWidth <> 64) then
    FDefaultColumnWidth := AWidth
  else
    FDefaultColumnWidth := 120;
end;

procedure TWUIGridColumnManager.BeginUpdate;
begin
  FGrid.Columns.BeginUpdate;
end;

procedure TWUIGridColumnManager.EndUpdate;
begin
  FGrid.Columns.EndUpdate;
end;

// Avant de poser les colonnes, et à la destruction du lien : les colonnes créées par le
// lien sont retirées au prochain ajout (pas tout de suite : pas de grille vide entre deux)
procedure TWUIGridColumnManager.ClearColumns;
begin
  if csDestroying in FGrid.ComponentState then
    Exit;
  StateOf(FGrid, True).Cleared := True;
end;

function TWUIGridColumnManager.CanAddColumn(AColumn: TBaseLinkGridToDataSourceColumn): Boolean;
begin
  Result := True;
end;

function TWUIGridColumnManager.CanAddColumn(ADataSource: TBaseLinkingBindSource; const AMemberName: string): Boolean;
begin
  Result := True;
end;

function TWUIGridColumnManager.AddColumn(AColumn: TBaseLinkGridToDataSourceColumn): Integer;
begin
  Result := Add(TCreateColumnDescription.Create(AColumn as TLinkGridToDataSourceColumn), True);
end;

function TWUIGridColumnManager.AddColumn(ADataSource: TBaseLinkingBindSource; const AMemberName: string): Integer;
begin
  Result := Add(TCreateColumnDescription.Create(ADataSource, AMemberName), False);
end;

procedure TWUIGridColumnManager.UpdateColumn(AIndex: Integer; AColumn: TBaseLinkGridToDataSourceColumn);
begin
  var State := StateOf(FGrid, False);
  if (State <> nil) and State.LinkColumns and (AIndex >= 0) and (AIndex < FGrid.Columns.Count) then
    Apply(FGrid.Columns[AIndex], TCreateColumnDescription.Create(AColumn as TLinkGridToDataSourceColumn));
end;

procedure TWUIGridColumnManager.UpdateColumn(AIndex: Integer; ADataSource: TBaseLinkingBindSource;
  const AMemberName: string);
begin
  var State := StateOf(FGrid, False);
  if (State <> nil) and State.LinkColumns and (AIndex >= 0) and (AIndex < FGrid.Columns.Count) then
    Apply(FGrid.Columns[AIndex], TCreateColumnDescription.Create(ADataSource, AMemberName));
end;

function TWUIGridColumnManager.DescribeColumn(AIndex: Integer;
  AColumn: TBaseLinkGridToDataSourceColumn): TLinkGridColumnDescription;
begin
  Result := Describe(AIndex, TCreateColumnDescription.Create(AColumn as TLinkGridToDataSourceColumn));
end;

function TWUIGridColumnManager.DescribeColumn(AIndex: Integer; ADataSource: TBaseLinkingBindSource;
  const AMemberName: string): TLinkGridColumnDescription;
begin
  Result := Describe(AIndex, TCreateColumnDescription.Create(ADataSource, AMemberName));
end;

{ TWUIGridColumnFactory }

function TWUIGridColumnFactory.FrameworkExt: string;
begin
  Result := sDfm;
end;

function TWUIGridColumnFactory.GridClasses: TArray<TComponentClass>;
begin
  Result := TArray<TComponentClass>.Create(TWUIDataGrid);
end;

function TWUIGridColumnFactory.Supports(AIntf: TGuid; AGrid: TComponent): Boolean;
begin
  Result := (AIntf = ILinkGridToDataSourceControlManager) and (AGrid is TWUIDataGrid);
end;

function TWUIGridColumnFactory.UsesUnits: TArray<string>;
begin
  Result := TArray<string>.Create('WinUI.Ext.DataGridBind');
end;

function TWUIGridColumnFactory.CreateFactory(AIntf: TGuid; AGrid: TComponent): IInterface;
begin
  Result := TWUIGridColumnManager.Create(TWUIDataGrid(AGrid));
end;

{ TWUIGridBindEditor }

constructor TWUIGridBindEditor.Create(AGrid: TWUIDataGrid);
begin
  inherited Create;
  FGrid := AGrid;
end;

procedure TWUIGridBindEditor.BeginUpdate;
begin
end;

procedure TWUIGridBindEditor.EndUpdate;
begin
end;

function TWUIGridBindEditor.GetRowCount: Integer;
begin
  Result := 0;
  if (FGrid.DataSource <> nil) and (FGrid.DataSource.DataSet <> nil) and FGrid.DataSource.DataSet.Active then
    Result := FGrid.DataSource.DataSet.RecordCount;
end;

// Lien désactivé (jeu de données fermé, lien détruit) : grille déliée de sa source
procedure TWUIGridBindEditor.ClearList;
begin
  if csDestroying in FGrid.ComponentState then
    Exit;
  var State := StateOf(FGrid, False);
  if (State <> nil) and (State.Source <> nil) and (FGrid.DataSource = State.Source) then
    FGrid.DataSource := nil;
end;

function TWUIGridBindEditor.GetSelectedItem: TObject;
begin
  Result := nil;
end;

function TWUIGridBindEditor.GetSelectedText: string;
begin
  Result := '';
end;

function TWUIGridBindEditor.GetSelectedValue: TValue;
begin
  Result := TValue.Empty;
end;

// La grille suit le curseur du jeu de données elle-même : pas d'expression de position
function TWUIGridBindEditor.GetPositionGetter(var AGetter: string; var ABase: Integer): Boolean;
begin
  Result := False;
end;

function TWUIGridBindEditor.GetPositionSetter(var ASetter: string; var ABase: Integer): Boolean;
begin
  Result := False;
end;

procedure TWUIGridBindEditor.SetSelectedValue(const AValue: TValue);
begin
end;

procedure TWUIGridBindEditor.SetSelectedText(const AValue: string);
begin
end;

function TWUIGridBindEditor.AddItem(Select: Boolean): IScope;
begin
  Result := nil;
end;

function TWUIGridBindEditor.InsertItem(Select: Boolean): IScope;
begin
  Result := nil;
end;

function TWUIGridBindEditor.CanInsertItem: Boolean;
begin
  Result := False;
end;

procedure TWUIGridBindEditor.DeleteToEnd;
begin
end;

function TWUIGridBindEditor.UpdateNeeded(ARecordEnumerator: IScopeRecordEnumerator): Boolean;
begin
  Result := False;
end;

function TWUIGridBindEditor.RefreshNeeded(ARecordEnumerator: IScopeRecordEnumerator): Boolean;
begin
  Result := False;
end;

procedure TWUIGridBindEditor.UpdateList(ARecordEnumerator: IScopeRecordEnumerator; AFormatProc: TFormatCallback);
begin
  ApplySource(FGrid);
end;

// Remplissage (activation du lien, jeu de données rouvert) : la grille, reliée à la
// source, charge elle-même ses lignes
procedure TWUIGridBindEditor.FillList(ARecordEnumerator: IScopeRecordEnumerator; AFormatProc: TFormatCallback);
begin
  ApplySource(FGrid);
end;

function TWUIGridBindEditor.CurrentItem: IScope;
begin
  Result := nil;
end;

function TWUIGridBindEditor.MoveNext: Boolean;
begin
  Result := False;
end;

procedure TWUIGridBindEditor.SetExpectedRowCount(ARowCount: Integer);
begin
end;

{ TWUIGridEditorFactory }

function TWUIGridEditorFactory.Supports(AIntf: TGuid; AObject: TObject): Boolean;
begin
  Result := ((AIntf = IBindListEditorCommon) or (AIntf = IBindListEditor)) and (AObject is TWUIDataGrid);
end;

function TWUIGridEditorFactory.CreateEditor(AIntf: TGuid; AObject: TObject): IInterface;
begin
  Result := TWUIGridBindEditor.Create(TWUIDataGrid(AObject));
end;

function WUIGridColumnManager(AGrid: TWUIDataGrid): IInterface;
begin
  Result := TWUIGridColumnManager.Create(AGrid) as ILinkGridToDataSourceControlManager;
end;

function WUIGridBindEditor(AGrid: TWUIDataGrid): IInterface;
begin
  Result := TWUIGridBindEditor.Create(AGrid) as IBindListEditor;
end;

initialization
  RegisterLinkGridToDataSourceColumnFactory([TWUIGridColumnFactory]);
  RegisterBindEditorFactory([TWUIGridEditorFactory]);

finalization
  UnregisterBindEditorFactory([TWUIGridEditorFactory]);
  UnregisterLinkGridToDataSourceColumnFactory([TWUIGridColumnFactory]);

end.
