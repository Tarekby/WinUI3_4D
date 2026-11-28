unit VisualPage;

// Images et barres : colonnes ckBar (barre de couleur, pinceau WUISolidBrush) et
// ckImage (icône), fournies par OnGetCellImage avec leur infobulle ; texte sur
// plusieurs lignes (TextLines) et hauteur de ligne (CellHeight) ; grille sans ligne
// sélectionnable pour une légende (Selectable = False, ShowHeader = False).

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, System.Math, Vcl.Graphics, Vcl.Controls,
  Vcl.Imaging.pngimage, Data.DB, FireDAC.Comp.Client, Winapi.WinRT,
  WinUI.Controls, WinUI.Pages, WinUI.Extras, WinUI.Ext.DataGrid;

type
  TVisualPage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblHelp: TWUILabel;
    pnlOptions: TWUIPanel;
    tsTwoLines: TWUIToggleSwitch;
    grid: TWUIDataGrid;
    lblLegend: TWUILabel;
    gridLegend: TWUIDataGrid;
    dsCommandes: TDataSource;
    dsLegend: TDataSource;
    procedure gridGetCellImage(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
      var AImage: IInspectable; var AHint: string);
    procedure tsTwoLinesClick(Sender: TObject);
  private
    FCommandes, FLegend: TFDMemTable;
    FBrushes: TDictionary<string, IInspectable>;   // une source par valeur : partagée par les lignes
    FIcons: TDictionary<string, IInspectable>;
    function StatusColor(const AStatus: string): TColor;
    function TypeIcon(const AType: string): IInspectable;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

implementation

{$R *.dfm}

uses
  ShowcaseData;

constructor TVisualPage.Create(AOwner: TComponent);
begin
  inherited;
  FBrushes := TDictionary<string, IInspectable>.Create;
  FIcons := TDictionary<string, IInspectable>.Create;
  FCommandes := NewCommandes(Self, 80);
  dsCommandes.DataSet := FCommandes;
  // légende : une ligne par statut
  FLegend := TFDMemTable.Create(Self);
  FLegend.FieldDefs.Add('Statut', ftString, 20);
  FLegend.FieldDefs.Add('Sens', ftString, 80);
  FLegend.CreateDataSet;
  FLegend.AppendRecord([Statuts[0], 'Commande réglée']);
  FLegend.AppendRecord([Statuts[1], 'Paiement attendu à l''échéance']);
  FLegend.AppendRecord([Statuts[2], 'Commande annulée par le client']);
  FLegend.AppendRecord([Statuts[3], 'Échéance dépassée : livraisons suspendues']);
  dsLegend.DataSet := FLegend;
end;

destructor TVisualPage.Destroy;
begin
  FBrushes.Free;
  FIcons.Free;
  inherited;
end;

function TVisualPage.StatusColor(const AStatus: string): TColor;
begin
  if AStatus = Statuts[0] then
    Result := $3C9A2E          // vert
  else if AStatus = Statuts[1] then
    Result := $1E8BE6          // orange
  else if AStatus = Statuts[2] then
    Result := $8A8A8A          // gris
  else
    Result := $2E2ED6;         // rouge
end;

// Icône ronde à initiale, PNG transparent dessiné une fois par canal de vente
function TVisualPage.TypeIcon(const AType: string): IInspectable;
const
  Size = 40;
var
  Png: TPngImage;
  Pic: TPicture;
  Color: TColor;
begin
  if FIcons.TryGetValue(AType, Result) then
    Exit;
  if AType = Canaux[0] then
    Color := $C06A1F
  else if AType = Canaux[1] then
    Color := $5E9A2A
  else
    Color := $9C3D8E;
  Png := TPngImage.CreateBlank(COLOR_RGBALPHA, 8, Size, Size);
  Pic := TPicture.Create;
  try
    // disque lissé : opacité selon la distance au centre
    for var Y := 0 to Size - 1 do
    begin
      var A := Png.AlphaScanline[Y];
      for var X := 0 to Size - 1 do
      begin
        var D := Sqrt(Sqr(X + 0.5 - Size / 2) + Sqr(Y + 0.5 - Size / 2));
        var Alpha := EnsureRange(Round((Size / 2 - D) * 255), 0, 255);
        A[X] := Alpha;
        Png.Pixels[X, Y] := Color;
      end;
    end;
    Png.Canvas.Brush.Style := bsClear;
    Png.Canvas.Font.Name := 'Segoe UI';
    Png.Canvas.Font.Style := [fsBold];
    Png.Canvas.Font.Height := -24;
    Png.Canvas.Font.Color := clWhite;
    var Letter := AType.Substring(0, 1);
    Png.Canvas.TextOut((Size - Png.Canvas.TextWidth(Letter)) div 2, (Size - Png.Canvas.TextHeight(Letter)) div 2, Letter);
    Pic.Assign(Png);
    Result := WUIImageSourceFromPicture(Pic);
    FIcons.Add(AType, Result);
  finally
    Pic.Free;
    Png.Free;
  end;
end;

// Cellules ckBar et ckImage : une source par valeur, gardée en cache
procedure TVisualPage.gridGetCellImage(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
  var AImage: IInspectable; var AHint: string);
begin
  if Field = nil then
    Exit;
  var V := Field.AsString;
  AHint := V;
  if Column.Kind = ckBar then
  begin
    if not FBrushes.TryGetValue(V, AImage) then
    begin
      AImage := WUISolidBrush(StatusColor(V));
      FBrushes.Add(V, AImage);
    end;
  end
  else
    AImage := TypeIcon(V);
end;

procedure TVisualPage.tsTwoLinesClick(Sender: TObject);
begin
  if tsTwoLines.Checked then
  begin
    grid.TextLines := 2;
    grid.CellHeight := 56;
  end
  else
  begin
    grid.TextLines := 1;
    grid.CellHeight := 0;
  end;
end;

initialization
  RegisterClass(TVisualPage);

end.
