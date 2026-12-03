unit MainWindow;

// Code-behind de MainWindow.xaml. La grille n'a besoin d'aucun code pour ses données :
// son attribut BindSource la lie par LiveBindings au TBindSourceDB du data module.
// Les boutons agissent sur le jeu de données ; la grille suit d'elle-même.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes, Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.Xaml.Runtime,
  WinUI.Xaml.Controls, WinUI.Ext.DataGrid, WinUI.Ext.XamlDataGrid;

type
  TMainWindow = class(TXamlWindow)
  private
    dgOrders: TXamlDataGrid;
    info: TXInfoBar;
    procedure ShowCount;
    procedure CellClick(Sender: TObject; ARow: Integer; Column: TWUIDataGridColumn);
  protected
    procedure Loaded; override;
  published
    procedure btnAdd_Click(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure btnDelete_Click(Sender: IInspectable; E: TXRoutedEventArgs);
  end;

implementation

{$R *.xaml.res}

uses
  OrdersData;

procedure TMainWindow.Loaded;
begin
  SetSize(1100, 700);
  // toute l'API de TWUIDataGrid reste disponible (événements, tri, regroupement…)
  dgOrders.Grid.OnCellClick := CellClick;
  ShowCount;
end;

procedure TMainWindow.ShowCount;
begin
  info.Severity := InfoBarSeverity.Informational;
  info.Message := Format('%d orders', [dmOrders.tblOrders.RecordCount]);
end;

procedure TMainWindow.CellClick(Sender: TObject; ARow: Integer; Column: TWUIDataGridColumn);
begin
  info.Severity := InfoBarSeverity.Informational;
  info.Message := Format('%s, %s: %s', [dmOrders.tblOrders.FieldByName('Number').AsString,
    Column.DisplayTitle, dmOrders.tblOrders.FieldByName(Column.FieldName).DisplayText]);
end;

procedure TMainWindow.btnAdd_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  dmOrders.AddOrder;
  ShowCount;
  info.Severity := InfoBarSeverity.Success;
end;

procedure TMainWindow.btnDelete_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  dmOrders.DeleteOrder;
  ShowCount;
end;

end.
