unit VolumePage;

// Gros volume : PageSize > 0 ne lit que la première page à l'ouverture, la suite
// au défilement (comme le chargement incrémental natif d'une ListView). Un
// déplacement par code au-delà (Last) lit jusqu'au curseur ; LoadAll lit le reste.
// PageSize = 0 : tout est lu à l'ouverture. Temps d'ouverture mesuré.

interface

uses
  System.SysUtils, System.Classes, System.Diagnostics, Vcl.Controls, Vcl.ExtCtrls, Data.DB,
  FireDAC.Comp.Client, WinUI.Controls, WinUI.Pages, WinUI.Ext.DataGrid;

type
  TVolumePage = class(TWinUIPage)
    lblTitle: TWUILabel;
    lblHelp: TWUILabel;
    pnlTools: TWUIPanel;
    nbRows: TWUINumberBox;
    nbPage: TWUINumberBox;
    btnOpen: TWUIButton;
    btnLast: TWUIButton;
    btnLoadAll: TWUIButton;
    ibStats: TWUIInfoBar;
    grid: TWUIDataGrid;
    dsBig: TDataSource;
    tmStats: TTimer;
    procedure btnOpenClick(Sender: TObject);
    procedure btnLastClick(Sender: TObject);
    procedure btnLoadAllClick(Sender: TObject);
    procedure tmStatsTimer(Sender: TObject);
  private
    FBig: TFDMemTable;
    FOpenMs: Double;
  end;

implementation

{$R *.dfm}

uses
  ShowcaseData;

procedure TVolumePage.btnOpenClick(Sender: TObject);
begin
  dsBig.DataSet := nil;
  FreeAndNil(FBig);
  FBig := NewCommandes(Self, Round(nbRows.Value));
  grid.PageSize := Round(nbPage.Value);
  var SW := TStopwatch.StartNew;
  dsBig.DataSet := FBig;
  FOpenMs := SW.Elapsed.TotalMilliseconds;
  tmStatsTimer(nil);
end;

procedure TVolumePage.btnLastClick(Sender: TObject);
begin
  if FBig <> nil then
    FBig.Last;
  tmStatsTimer(nil);
end;

procedure TVolumePage.btnLoadAllClick(Sender: TObject);
begin
  grid.LoadAll;
  tmStatsTimer(nil);
end;

procedure TVolumePage.tmStatsTimer(Sender: TObject);
begin
  if FBig = nil then
    Exit;
  var Mode := 'tout lu';
  if grid.HasMoreRows then
    Mode := 'la suite se lit au défilement';
  ibStats.Message := Format('Ouverture : %.0f ms ; %d lignes chargées sur %d (%s)',
    [FOpenMs, grid.RowCount, FBig.RecordCount, Mode]);
end;

initialization
  RegisterClass(TVolumePage);

end.
