unit DataGridPage;

// Data grid: TWUIDataGrid (extension of Source\Extensible) in a XAML page. The field of
// the <wui:DataGrid> tag (TXamlDataGrid) is created and bound by the page; its Grid
// property is the designer's grid itself, with all its properties and events.

interface

uses
  System.SysUtils, System.Classes, Data.DB, FireDAC.Comp.Client, FireDAC.Stan.Intf, FireDAC.Stan.Option,
  FireDAC.Comp.DataSet, Winapi.WinRT, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Xaml.Runtime, WinUI.Xaml.Controls, WinUI.Ext.DataGrid,
  WinUI.Ext.XamlDataGrid;

type
  TDataGridPage = class(TXamlPage)
  private
    dgOrders: TXamlDataGrid;
    tsGroup: TXToggleSwitch;
    tsLines: TXToggleSwitch;
    txtStatus: TXTextBlock;
    FTable: TFDMemTable;
    FSource: TDataSource;
    procedure CellClick(Sender: TObject; ARow: Integer; Column: TWUIDataGridColumn);
  protected
    procedure Loaded; override;
  public
    destructor Destroy; override;
  published
    procedure tsGroup_Toggled(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure tsLines_Toggled(Sender: IInspectable; E: TXRoutedEventArgs);
  end;

implementation

{$R *.xaml.res}

const
  Customers: array[0..5] of string = ('Duval Workshop', 'Martin Bakery', 'Harbour Garage',
    'Central Pharmacy', 'Lumiere Books', 'Pine Hotel');
  Channels: array[0..2] of string = ('Store', 'Website', 'Phone');
  Notes: array[0..2] of string = ('Deliver to the pickup point, text the customer first',
    'Payment in three instalments, no fees', '');

destructor TDataGridPage.Destroy;
begin
  // the grid (kit object of the view) still refers to the data source: unbound first
  if dgOrders <> nil then
    dgOrders.DataSource := nil;
  FSource.Free;
  FTable.Free;
  inherited;
end;

procedure TDataGridPage.Loaded;
begin
  FTable := TFDMemTable.Create(nil);
  with FTable.FieldDefs do
  begin
    Add('Number', ftString, 12);
    Add('Customer', ftString, 60);
    Add('Channel', ftString, 30);
    Add('Ordered', ftDate);
    Add('Reminders', ftInteger);
    Add('Amount', ftCurrency);
    Add('Paid', ftBoolean);
    Add('Note', ftString, 200);
  end;
  FTable.CreateDataSet;
  for var I := 1 to 200 do
    FTable.AppendRecord([Format('SO-%.5d', [I]), Customers[I mod 6], Channels[I mod 3],
      EncodeDate(2026, 1 + I mod 12, 1), I mod 4, 1500 + I * 250.5, I mod 4 = 0, Notes[I mod 3]]);
  FTable.First;
  FSource := TDataSource.Create(nil);
  FSource.DataSet := FTable;
  dgOrders.DataSource := FSource;
  dgOrders.Grid.OnCellClick := CellClick;
end;

procedure TDataGridPage.CellClick(Sender: TObject; ARow: Integer; Column: TWUIDataGridColumn);
begin
  txtStatus.Text := Format('Row %d, column "%s": %s',
    [ARow + 1, Column.DisplayTitle, FTable.FieldByName(Column.FieldName).DisplayText]);
end;

procedure TDataGridPage.tsGroup_Toggled(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  if tsGroup.IsOn then
    dgOrders.Grid.GroupBy('Channel')
  else
    dgOrders.Grid.GroupBy('');
end;

procedure TDataGridPage.tsLines_Toggled(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  dgOrders.Grid.GridLines := tsLines.IsOn;
end;

initialization
  XamlRegisterPage(TDataGridPage);
end.
