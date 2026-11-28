{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.DataGridTags;

// Extensions WinUI for Delphi : balise XAML <wui:DataGrid> (xmlns:wui="using:WinUIForDelphi"),
// développée par le chargeur (WinUI.Xaml.Loader). Unité texte, sans WinRT : utilisée par
// l'aperçu, l'expert de l'IDE et les applications (via WinUI.Ext.XamlDataGrid).
//
//   <wui:DataGrid x:Name="dgOrders" ColumnFilter="True" FrozenColumns="1" GridLines="True">
//     <x:String>NumCommande;Order;130</x:String>
//     <x:String>Client;Customer;*</x:String>
//     <x:String>Montant;Amount;120;Right;Sum</x:String>
//   </wui:DataGrid>
//
// Une colonne : « Champ;Titre;Largeur;Alignement;Total;Genre;ReadOnly » (enfants
// <x:String>, ou attribut Columns séparé par « | ») ; seul le champ est obligatoire.
// Largeur : pixels, « * » ou 0 = partage de la place restante, vide = 120. Alignement :
// Left, Right, Center. Total : Sum, Average, Count, Min, Max. Genre : Text, Check, Image,
// Bar. ReadOnly (ou True) : colonne non modifiable dans une grille modifiable.
// Données : BindSource="dmData.bsOrders" (TBindSourceDB d'un data module : lien
// LiveBindings TLinkGridToDataSource créé par la grille), ou DataSource="dmData.dsOrders"
// (TDataSource), ou par code (champ TXamlDataGrid de la vue). « Module.Composant », ou le
// nom seul d'un composant d'un data module ouvert.
// Les autres attributs déclarés (ReadOnly, MultiSelect, FrozenColumns…) sont les
// propriétés de même nom de TWUIDataGrid. Width, Margin, Grid.Row… vont sur la racine produite.
//
// Développée, la balise est une Grid : à l'aperçu, la ligne des titres ; à l'exécution,
// TXamlDataGrid y place la vraie grille (TWUIDataGrid).

interface

type
  /// Colonne déclarée dans le XAML
  TXamlGridColumnSpec = record
    FieldName: string;
    Title: string;
    Width: Integer;        // 0 : partage de la place restante
    Alignment: string;     // Left, Right, Center ('' : Left)
    Aggregate: string;     // Sum, Average, Count, Min, Max ('' : aucun)
    Kind: string;          // Text, Check, Image, Bar ('' : Text)
    ReadOnly: Boolean;     // colonne non modifiable
  end;

const
  /// Attributs propres de <wui:DataGrid> : Columns, BindSource, DataSource, puis les
  /// propriétés de même nom de TWUIDataGrid
  XamlDataGridProps: array[0..28] of string = ('Columns', 'BindSource', 'DataSource', 'ReadOnly', 'MultiSelect', 'CellFontSize', 'CellHeight',
    'CellPadding', 'ImageSize', 'TextLines', 'GridLines', 'TextHints', 'ShowHeader', 'Selectable', 'DragRows',
    'AcceptRows', 'DropCaption', 'ColumnResize', 'TitleSort', 'GroupField', 'EmptyText', 'ColumnFilter',
    'FrozenColumns', 'ColumnMenu', 'ColumnMove', 'PageSize', 'AllowInsert', 'AllowDelete', 'ConfirmDelete');

/// Colonnes d'une balise : enfants <x:String>, puis attribut Columns (« | »)
function XamlGridColumns(const AColumnsAttr: string; const AItems: TArray<string>): TArray<TXamlGridColumnSpec>;

implementation

uses
  System.SysUtils, WinUI.Xaml.Loader, WinUI.Xaml.Lang, WinUI.Ext.ComboXaml;

const
  sDgPreview: TXamlText = (
    EN: 'Data grid: rows of the DataSource set in code';
    FR: 'Grille de données : lignes du DataSource donné par code';
    DE: 'Datenraster: Zeilen der im Code gesetzten DataSource';
    JA: 'データグリッド: コードで設定した DataSource の行');

function ParseColumn(const S: string; out C: TXamlGridColumnSpec): Boolean;
begin
  var Parts := S.Split([';']);
  C := Default(TXamlGridColumnSpec);
  C.Width := 120;
  if (Length(Parts) = 0) or (Parts[0].Trim = '') then
    Exit(False);
  C.FieldName := Parts[0].Trim;
  C.Title := C.FieldName;
  if (Length(Parts) > 1) and (Parts[1].Trim <> '') then
    C.Title := Parts[1].Trim;
  if Length(Parts) > 2 then
  begin
    var W := Parts[2].Trim;
    if W = '*' then
      C.Width := 0
    else if W <> '' then
      C.Width := StrToIntDef(W, 120);
  end;
  if Length(Parts) > 3 then
    C.Alignment := Parts[3].Trim;
  if Length(Parts) > 4 then
    C.Aggregate := Parts[4].Trim;
  if Length(Parts) > 5 then
    C.Kind := Parts[5].Trim;
  if Length(Parts) > 6 then
    C.ReadOnly := SameText(Parts[6].Trim, 'ReadOnly') or SameText(Parts[6].Trim, 'True');
  Result := True;
end;

function XamlGridColumns(const AColumnsAttr: string; const AItems: TArray<string>): TArray<TXamlGridColumnSpec>;
var
  C: TXamlGridColumnSpec;
begin
  Result := nil;
  for var S in AItems do
    if ParseColumn(S, C) then
      Result := Result + [C];
  if AColumnsAttr.Trim <> '' then
    for var S in AColumnsAttr.Split(['|']) do
      if ParseColumn(S, C) then
        Result := Result + [C];
end;

function TextAlignmentOf(const AAlign: string): string;
begin
  if SameText(AAlign, 'Right') then
    Result := 'Right'
  else if SameText(AAlign, 'Center') then
    Result := 'Center'
  else
    Result := 'Left';
end;

// Aperçu : carte de la grille, ligne des titres et message ; remplacé à l'exécution
// (TXamlDataGrid vide la Grid racine et y place la grille)
function ExpandDataGrid(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
var
  SB: TStringBuilder;
  Cols: TArray<TXamlGridColumnSpec>;
  HasStar: Boolean;
begin
  Cols := XamlGridColumns(XamlKitProp(AProps, 'Columns', ''), AItems);
  SB := TStringBuilder.Create;
  try
    SB.Append('<Grid ').Append(ANameAttr).Append('="').Append(AName).Append('"').Append(ANativeAttrs).Append('>');
    SB.Append('<Border BorderThickness="1" CornerRadius="4" BorderBrush="{ThemeResource ControlStrokeColorDefaultBrush}"' +
      ' Background="{ThemeResource CardBackgroundFillColorDefaultBrush}">');
    SB.Append('<Grid><Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/></Grid.RowDefinitions>');
    SB.Append('<Grid Padding="4,0,4,0" MinHeight="36" Background="{ThemeResource LayerFillColorDefaultBrush}"' +
      ' BorderThickness="0,0,0,1" BorderBrush="{ThemeResource ControlStrokeColorDefaultBrush}">');
    SB.Append('<Grid.ColumnDefinitions>');
    HasStar := False;
    for var C in Cols do
      if C.Width > 0 then
        SB.Append('<ColumnDefinition Width="').Append(C.Width).Append('"/>')
      else
      begin
        SB.Append('<ColumnDefinition Width="*" MinWidth="60"/>');
        HasStar := True;
      end;
    if not HasStar then
      SB.Append('<ColumnDefinition Width="*"/>');
    SB.Append('</Grid.ColumnDefinitions>');
    for var I := 0 to High(Cols) do
      SB.Append('<TextBlock Grid.Column="').Append(I).Append('" Margin="8,0" VerticalAlignment="Center"' +
        ' FontWeight="SemiBold" TextTrimming="CharacterEllipsis" TextAlignment="')
        .Append(TextAlignmentOf(Cols[I].Alignment)).Append('" Text="').Append(ExtXmlEscape(Cols[I].Title)).Append('"/>');
    SB.Append('</Grid>');
    SB.Append('<TextBlock Grid.Row="1" Margin="16" HorizontalAlignment="Center" VerticalAlignment="Center"' +
      ' TextWrapping="Wrap" TextAlignment="Center" Foreground="{ThemeResource TextFillColorTertiaryBrush}" Text="')
      .Append(ExtXmlEscape(XT(sDgPreview))).Append('"/>');
    SB.Append('</Grid></Border></Grid>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

initialization
  XamlRegisterKitTag('DataGrid', XamlDataGridProps, ExpandDataGrid,
    'WinUI.Ext.XamlDataGrid.TXamlDataGrid');
  // palette XAML (catégorie Extensions) de l'aperçu et de l'IDE
  XamlRegisterKitSnippet('DataGrid', '<wui:DataGrid ColumnFilter="True" Height="300" ' +
    'Columns="Name;Name;*|City;City;140|Amount;Amount;120;Right;Sum"/>');

end.
