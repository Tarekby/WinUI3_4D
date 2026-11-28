program DataModuleGrid;

// Exemple WinUI for Delphi : data module (FDMemTable + TBindSourceDB) et fenêtre XAML
// dont la grille (<wui:DataGrid BindSource="dmOrders.bsOrders">) est reliée par
// LiveBindings : la grille crée le lien TLinkGridToDataSource (WinUI.Ext.DataGridBind).

{$R 'MainWindow.res' 'MainWindow.rc'}

uses
  WinUI.Xaml.Runtime,
  WinUI.Ext.XamlDataGrid,
  OrdersData in 'OrdersData.pas' {dmOrders: TDataModule},
  MainWindow in 'MainWindow.pas';

begin
  // le data module existe avant la vue : BindSource le retrouve par son nom
  dmOrders := TdmOrders.Create(nil);
  try
    TXamlApplication.Run(TMainWindow);
  finally
    dmOrders.Free;
  end;
end.
