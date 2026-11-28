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
  System.SysUtils, System.Classes, System.Types, Vcl.Controls, Data.DB, Data.Bind.Grid, Winapi.Microsoft.UI.Xaml,
  WinUI.Xaml.Loader, WinUI.Xaml.Runtime, WinUI.Controls, WinUI.Ext.DataGrid;

type
  /// Grille de données d'une vue XAML ; Grid : la grille (TWUIDataGrid) elle-même
  TXamlDataGrid = class(TXamlKitObject)
  private
    FHost: TWinControl;
    FGrid: TWUIDataGrid;
    FXamlColumns: string;   // colonnes du XAML appliquées (signature)
    FLink: TLinkGridToDataSource;   // lien LiveBindings de l'attribut BindSource
    FBindRef: string;               // BindSource appliqué
    FSourceRef: string;             // DataSource appliqué
    procedure ApplyMarkup(const AKit: TXamlKitElement);
    procedure ApplyData(const AKit: TXamlKitElement);
    function GetDataSource: TDataSource;
    procedure SetDataSource(const Value: TDataSource);
    function GetColumns: TWUIDataGridColumns;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    /// La grille : propriétés, méthodes et événements de TWUIDataGrid
    property Grid: TWUIDataGrid read FGrid;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property Columns: TWUIDataGridColumns read GetColumns;
    /// Lien LiveBindings créé pour l'attribut BindSource (nil sans lui)
    property Link: TLinkGridToDataSource read FLink;
  end;

implementation

uses
  Winapi.Windows, System.TypInfo, Winapi.WinRT, Vcl.Forms, Data.Bind.Components,
  Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.Forms, WinUI.Xaml.Lang, WinUI.Ext.DataGridTags,
  WinUI.Ext.DataGridBind;

const
  sComponentNotFound: TXamlText = (
    EN: '<wui:DataGrid> %0:s="%1:s": component not found (create the data module before the view)';
    FR: '<wui:DataGrid> %0:s="%1:s" : composant introuvable (créer le data module avant la vue)';
    DE: '<wui:DataGrid> %0:s="%1:s": Komponente nicht gefunden (Datenmodul vor der Ansicht erstellen)';
    JA: '<wui:DataGrid> %0:s="%1:s": コンポーネントが見つかりません (ビューより前にデータ モジュールを作成してください)');
  sWrongComponent: TXamlText = (
    EN: '<wui:DataGrid> %0:s="%1:s": %2:s expected, not %3:s';
    FR: '<wui:DataGrid> %0:s="%1:s" : %2:s attendu, pas %3:s';
    DE: '<wui:DataGrid> %0:s="%1:s": %2:s erwartet, nicht %3:s';
    JA: '<wui:DataGrid> %0:s="%1:s": %3:s ではなく %2:s が必要です');

type
  /// Parent VCL de la grille : sa zone d'affichage est la Grid de la balise
  TXamlGridHost = class(TWinControl, IWUIHost)
  private
    FRoot: IPanel;
    FInLayout: Boolean;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  public
    function WUIIsLive: Boolean;
    procedure WUIRequestLayout;
    function WUIChildHost(AContainer: TWinControl): IPanel;
    function WUIDesignOffset: TPointF;
    function WUIDensity: TWUIDensity;
    property Root: IPanel read FRoot write FRoot;
  end;

{ TXamlGridHost }

// Jamais affichée : fenêtre « message-only », comme celles des contrôles du kit
procedure TXamlGridHost.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.Style := Params.Style and not WS_VISIBLE;
  Params.WndParent := HWND_MESSAGE;
end;

function TXamlGridHost.WUIIsLive: Boolean;
begin
  Result := FRoot <> nil;
end;

// Mise en page tout de suite (un seul contrôle) : la grille recréée (colonnes changées…)
// s'étire dans la Grid de la balise sans passer par une taille provisoire
procedure TXamlGridHost.WUIRequestLayout;
var
  FE: IFrameworkElement;
begin
  if (FRoot = nil) or FInLayout then
    Exit;
  FInLayout := True;
  try
    FE := FRoot as IFrameworkElement;
    var Client := TSizeF.Create(FE.ActualWidth, FE.ActualHeight);
    WUILayoutChildren(Self, Client, Client, 96);
  finally
    FInLayout := False;
  end;
end;

function TXamlGridHost.WUIChildHost(AContainer: TWinControl): IPanel;
begin
  if AContainer = Self then
    Result := FRoot
  else
    Result := nil;
end;

function TXamlGridHost.WUIDesignOffset: TPointF;
begin
  Result := PointF(0, 0);
end;

// Densité de l'application XAML (TXamlApplication.SetCompact recharge les pages)
function TXamlGridHost.WUIDensity: TWUIDensity;
begin
  if TXamlApplication.IsCompact then
    Result := wdCompact
  else
    Result := wdDefault;
end;

{ TXamlDataGrid }

constructor TXamlDataGrid.Create;
begin
  inherited;
  FHost := TXamlGridHost.Create(nil);
  FGrid := TWUIDataGrid.Create(FHost);
  FGrid.Align := alClient;
  FGrid.Parent := FHost;
end;

destructor TXamlDataGrid.Destroy;
begin
  FreeAndNil(FLink);   // délie la grille
  Detach;
  FHost.Free;   // libère la grille (propriétaire)
  inherited;
end;

function TXamlDataGrid.GetDataSource: TDataSource;
begin
  Result := FGrid.DataSource;
end;

procedure TXamlDataGrid.SetDataSource(const Value: TDataSource);
begin
  FGrid.DataSource := Value;
end;

function TXamlDataGrid.GetColumns: TWUIDataGridColumns;
begin
  Result := FGrid.Columns;
end;

// Attributs de la balise : propriétés de même nom (RTTI, texte converti), colonnes
// déclarées (remplacent les colonnes quand elles changent : rechargement à chaud)
procedure TXamlDataGrid.ApplyMarkup(const AKit: TXamlKitElement);
const
  Aggregates: array[0..4] of string = ('Sum', 'Average', 'Count', 'Min', 'Max');
  AggValues: array[0..4] of TWUIGridAggregate = (gaSum, gaAverage, gaCount, gaMin, gaMax);
begin
  for var P in AKit.Props do
  begin
    if SameText(P.Key, 'Columns') or SameText(P.Key, 'BindSource') or SameText(P.Key, 'DataSource') or
      P.Value.TrimLeft.StartsWith('{') then
      Continue;
    if IsPublishedProp(FGrid, P.Key) then
      SetPropValue(FGrid, P.Key, P.Value);
  end;
  var Specs := XamlGridColumns(XamlKitProp(AKit.Props, 'Columns', ''), AKit.Items);
  var Sig := string.Join('|', AKit.Items) + '#' + XamlKitProp(AKit.Props, 'Columns', '');
  if (Length(Specs) = 0) or (Sig = FXamlColumns) then
    Exit;
  FXamlColumns := Sig;
  FGrid.Columns.BeginUpdate;
  try
    FGrid.Columns.Clear;
    for var S in Specs do
    begin
      var C := FGrid.Columns.Add(S.FieldName, S.Title, S.Width);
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
    end;
  finally
    FGrid.Columns.EndUpdate;
  end;
end;

// Composant « Module.Composant » (data module ou fiche ouverts), ou « Composant » cherché
// dans les data modules ouverts
function FindAppComponent(const ARef: string): TComponent;
begin
  Result := nil;
  var Dot := ARef.IndexOf('.');
  if Dot < 0 then
  begin
    for var I := 0 to Screen.DataModuleCount - 1 do
    begin
      Result := Screen.DataModules[I].FindComponent(ARef);
      if Result <> nil then
        Exit;
    end;
    Exit;
  end;
  var Owner_ := ARef.Substring(0, Dot);
  var Name_ := ARef.Substring(Dot + 1);
  for var I := 0 to Screen.DataModuleCount - 1 do
    if SameText(Screen.DataModules[I].Name, Owner_) then
      Exit(Screen.DataModules[I].FindComponent(Name_));
  for var I := 0 to Screen.FormCount - 1 do
    if SameText(Screen.Forms[I].Name, Owner_) then
      Exit(Screen.Forms[I].FindComponent(Name_));
end;

function RequireComponent(const AAttr, ARef: string; AClass: TClass): TComponent;
begin
  Result := FindAppComponent(ARef.Trim);
  if Result = nil then
    raise EXamlError.CreateFmt(XT(sComponentNotFound), [AAttr, ARef]);
  if not Result.InheritsFrom(AClass) then
    raise EXamlError.CreateFmt(XT(sWrongComponent), [AAttr, ARef, AClass.ClassName, Result.ClassName]);
end;

// Attributs BindSource (lien LiveBindings, après les colonnes du XAML : un lien sans
// colonnes les garde) et DataSource ; appliqués quand ils changent (rechargement à chaud)
procedure TXamlDataGrid.ApplyData(const AKit: TXamlKitElement);
begin
  var BindRef := XamlKitProp(AKit.Props, 'BindSource', '').Trim;
  if BindRef <> FBindRef then
  begin
    FreeAndNil(FLink);
    FBindRef := '';
    if BindRef <> '' then
    begin
      var Source := RequireComponent('BindSource', BindRef, TBaseLinkingBindSource) as TBaseLinkingBindSource;
      FLink := TLinkGridToDataSource.Create(nil);
      FLink.DataSource := Source;
      FLink.GridControl := FGrid;
      if FLink.CanActivate(FLink) then
        FLink.Active := True;
    end;
    FBindRef := BindRef;
  end;
  var SourceRef := XamlKitProp(AKit.Props, 'DataSource', '').Trim;
  if SourceRef <> FSourceRef then
  begin
    if SourceRef <> '' then
      FGrid.DataSource := RequireComponent('DataSource', SourceRef, TDataSource) as TDataSource
    else if FSourceRef <> '' then
      FGrid.DataSource := nil;
    FSourceRef := SourceRef;
  end;
end;

// La Grid de la balise (aperçu dedans) devient la zone de la grille : vidée, puis la
// grille y est créée par son XAML et reliée, comme sur une fiche
procedure TXamlDataGrid.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
var
  SB: TStringBuilder;
begin
  Detach;
  ApplyMarkup(AKit);
  ApplyData(AKit);
  var Root := AElement as IPanel;
  (Root.Children as IVector_1__IUIElement).Clear;
  TXamlGridHost(FHost).Root := Root;
  FGrid.CaptureDesign;
  SB := TStringBuilder.Create;
  try
    FGrid.BuildXaml(SB, True);
    var Loaded := WUILoadXaml(SB.ToString) as IFrameworkElement;
    (Root.Children as IVector_1__IUIElement).Append(Loaded as IUIElement);
    FGrid.AttachPeer(Loaded, Loaded);
  finally
    SB.Free;
  end;
  TXamlGridHost(FHost).WUIRequestLayout;
end;

procedure TXamlDataGrid.Detach;
var
  Idx: Cardinal;
begin
  var Root := TXamlGridHost(FHost).Root;
  if Root = nil then
    Exit;
  var Peer := FGrid.Element;
  FGrid.DetachPeer;
  if Peer <> nil then
    try
      var Kids := Root.Children as IVector_1__IUIElement;
      if Kids.IndexOf(Peer as IUIElement, Idx) then
        Kids.RemoveAt(Idx);
    except
      // vue déjà détruite
    end;
  TXamlGridHost(FHost).Root := nil;
end;

initialization
  XamlRegisterKitObject('DataGrid', TXamlDataGrid);

end.
