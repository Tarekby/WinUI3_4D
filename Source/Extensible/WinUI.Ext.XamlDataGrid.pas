{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.XamlDataGrid;

// Extensions WinUI for Delphi : grille de données (TWUIDataGrid) dans les fenêtres et
// pages XAML (WinUI.Xaml.Runtime). Ajouter cette unité à la clause uses du projet.
// Balise : voir WinUI.Ext.DataGridTags.
//
//   <wui:DataGrid x:Name="dgOrders" ColumnFilter="True" FrozenColumns="1">
//     <x:String>NumCommande;Order;130</x:String>
//     <x:String>Montant;Amount;120;Right;Sum</x:String>
//   </wui:DataGrid>
//
//   champ de la vue : dgOrders: TXamlDataGrid ; dans Loaded :
//     dgOrders.DataSource := dsOrders;
//     dgOrders.Grid.OnCellClick := OrdersCellClick;   // toute l'API de TWUIDataGrid
//
// Données d'un data module, sans code : BindSource="dmData.bsOrders" (TBindSourceDB :
// la grille crée un lien LiveBindings TLinkGridToDataSource, voir WinUI.Ext.DataGridBind)
// ou DataSource="dmData.dsOrders" (TDataSource). Le data module est créé avant la vue
// (programme, ou Loaded d'une vue précédente).
//
// C'est la grille du designer elle-même (même code, même comportement : tri,
// regroupement, filtres, colonnes figées, saisie, disposition…), hébergée dans la Grid
// produite par la balise : un conteneur VCL invisible (fenêtre « message-only ») lui
// sert de parent et lui donne cette Grid comme zone d'affichage (IWUIHost).

interface

uses
  System.SysUtils, System.Classes, Data.DB, Data.Bind.Grid, WinUI.Xaml.Loader, WinUI.Xaml.Runtime, WinUI.Controls,
  WinUI.Ext.DataGrid, WinUI.Ext.XamlControl;

type
  /// Données d'une grille déclarées dans le XAML : attributs BindSource (lien
  /// LiveBindings TLinkGridToDataSource) et DataSource, appliqués quand ils changent
  /// (rechargement à chaud). Aussi pour les balises qui contiennent une grille du kit
  TXamlGridData = class
  private
    FLink: TLinkGridToDataSource;
    FBindRef: string;
    FSourceRef: string;
  public
    destructor Destroy; override;
    /// À appeler après les colonnes (un lien sans colonnes les garde)
    procedure Apply(AGrid: TWUIDataGrid; const AKit: TXamlKitElement);
    property Link: TLinkGridToDataSource read FLink;
  end;

  /// Grille de données d'une vue XAML ; Grid : la grille (TWUIDataGrid) elle-même
  TXamlDataGrid = class(TXamlKitControl)
  private
    FXamlColumns: string;   // colonnes du XAML appliquées (signature)
    FData: TXamlGridData;
    function GetGrid: TWUIDataGrid;
    function GetDataSource: TDataSource;
    procedure SetDataSource(const Value: TDataSource);
    function GetColumns: TWUIDataGridColumns;
    function GetLink: TLinkGridToDataSource;
  protected
    function CreateControl(AOwner: TComponent): TWUIControl; override;
    function IsSpecialProp(const AName, AValue: string): Boolean; override;
    procedure ApplyMarkup(const AKit: TXamlKitElement); override;
  public
    constructor Create; override;
    destructor Destroy; override;
    /// La grille : propriétés, méthodes et événements de TWUIDataGrid
    property Grid: TWUIDataGrid read GetGrid;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property Columns: TWUIDataGridColumns read GetColumns;
    /// Lien LiveBindings créé pour l'attribut BindSource (nil sans lui)
    property Link: TLinkGridToDataSource read GetLink;
  end;

/// Colonnes déclarées dans le XAML (enfants <x:String>, attribut Columns) appliquées à
/// AGrid quand elles changent (ASignature : signature des colonnes déjà appliquées)
procedure XamlApplyGridColumns(AGrid: TWUIDataGrid; const AKit: TXamlKitElement; var ASignature: string);

implementation

uses
  Data.Bind.Components, WinUI.Ext.DataGridTags, WinUI.Ext.DataGridBind;

procedure XamlApplyGridColumns(AGrid: TWUIDataGrid; const AKit: TXamlKitElement; var ASignature: string);
const
  Aggregates: array[0..4] of string = ('Sum', 'Average', 'Count', 'Min', 'Max');
  AggValues: array[0..4] of TWUIGridAggregate = (gaSum, gaAverage, gaCount, gaMin, gaMax);
begin
  var Specs := XamlGridColumns(XamlKitProp(AKit.Props, 'Columns', ''), AKit.Items);
  var Sig := string.Join('|', AKit.Items) + '#' + XamlKitProp(AKit.Props, 'Columns', '');
  if (Length(Specs) = 0) or (Sig = ASignature) then
    Exit;
  ASignature := Sig;
  AGrid.Columns.BeginUpdate;
  try
    AGrid.Columns.Clear;
    for var S in Specs do
    begin
      var C := AGrid.Columns.Add(S.FieldName, S.Title, S.Width);
      if SameText(S.Alignment, 'Right') then
        C.Alignment := taRightJustify
      else if SameText(S.Alignment, 'Center') then
        C.Alignment := taCenter;
      for var I := 0 to High(Aggregates) do
        if SameText(S.Aggregate, Aggregates[I]) then
          C.Aggregate := AggValues[I];
      if SameText(S.Kind, 'Check') then
        C.Kind := ckCheck
      else if SameText(S.Kind, 'Image') then
        C.Kind := ckImage
      else if SameText(S.Kind, 'Bar') then
        C.Kind := ckBar;
      C.ReadOnly := S.ReadOnly;
      C.Band := S.Band;
    end;
  finally
    AGrid.Columns.EndUpdate;
  end;
end;

{ TXamlGridData }

destructor TXamlGridData.Destroy;
begin
  FreeAndNil(FLink);   // délie la grille
  inherited;
end;

procedure TXamlGridData.Apply(AGrid: TWUIDataGrid; const AKit: TXamlKitElement);
begin
  var BindRef := XamlKitProp(AKit.Props, 'BindSource', '').Trim;
  if BindRef <> FBindRef then
  begin
    FreeAndNil(FLink);
    FBindRef := '';
    if BindRef <> '' then
    begin
      var Source := XamlRequireComponent(AKit.Kind, 'BindSource', BindRef, TBaseLinkingBindSource) as
        TBaseLinkingBindSource;
      FLink := TLinkGridToDataSource.Create(nil);
      FLink.DataSource := Source;
      FLink.GridControl := AGrid;
      if FLink.CanActivate(FLink) then
        FLink.Active := True;
    end;
    FBindRef := BindRef;
  end;
  var SourceRef := XamlKitProp(AKit.Props, 'DataSource', '').Trim;
  if SourceRef <> FSourceRef then
  begin
    if SourceRef <> '' then
      AGrid.DataSource := XamlRequireComponent(AKit.Kind, 'DataSource', SourceRef, TDataSource) as TDataSource
    else if FSourceRef <> '' then
      AGrid.DataSource := nil;
    FSourceRef := SourceRef;
  end;
end;

{ TXamlDataGrid }

constructor TXamlDataGrid.Create;
begin
  inherited;
  FData := TXamlGridData.Create;
end;

destructor TXamlDataGrid.Destroy;
begin
  FreeAndNil(FData);   // délie la grille avant sa libération
  inherited;
end;

function TXamlDataGrid.CreateControl(AOwner: TComponent): TWUIControl;
begin
  Result := TWUIDataGrid.Create(AOwner);
end;

function TXamlDataGrid.GetGrid: TWUIDataGrid;
begin
  Result := Control as TWUIDataGrid;
end;

function TXamlDataGrid.GetDataSource: TDataSource;
begin
  Result := Grid.DataSource;
end;

procedure TXamlDataGrid.SetDataSource(const Value: TDataSource);
begin
  Grid.DataSource := Value;
end;

function TXamlDataGrid.GetColumns: TWUIDataGridColumns;
begin
  Result := Grid.Columns;
end;

function TXamlDataGrid.GetLink: TLinkGridToDataSource;
begin
  Result := FData.Link;
end;

function TXamlDataGrid.IsSpecialProp(const AName, AValue: string): Boolean;
begin
  Result := inherited or SameText(AName, 'Columns') or SameText(AName, 'BindSource') or
    SameText(AName, 'DataSource');
end;

// Attributs : propriétés de même nom (RTTI), colonnes déclarées (remplacent les
// colonnes quand elles changent), puis BindSource / DataSource
procedure TXamlDataGrid.ApplyMarkup(const AKit: TXamlKitElement);
begin
  inherited;
  XamlApplyGridColumns(Grid, AKit, FXamlColumns);
  FData.Apply(Grid, AKit);
end;

initialization
  XamlRegisterKitObject('DataGrid', TXamlDataGrid);

end.
