unit OrdersData;

// Données de l'exemple : table en mémoire (FireDAC) et sa source LiveBindings. La fenêtre
// XAML s'y lie par son nom : <wui:DataGrid BindSource="dmOrders.bsOrders">.

interface

uses
  System.SysUtils, System.Classes, Data.DB, FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param,
  FireDAC.Stan.Error, FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Comp.DataSet,
  FireDAC.Comp.Client, Data.Bind.Components, Data.Bind.DBScope;

type
  TdmOrders = class(TDataModule)
    tblOrders: TFDMemTable;
    bsOrders: TBindSourceDB;
    procedure DataModuleCreate(Sender: TObject);
  public
    procedure AddOrder;
    procedure DeleteOrder;
  end;

var
  dmOrders: TdmOrders;

implementation

{%CLASSGROUP 'Vcl.Controls.TControl'}

{$R *.dfm}

const
  Customers: array[0..5] of string = ('Duval Workshop', 'Martin Bakery', 'Harbour Garage',
    'Central Pharmacy', 'Lumiere Books', 'Pine Hotel');
  Channels: array[0..2] of string = ('Store', 'Website', 'Phone');

procedure TdmOrders.DataModuleCreate(Sender: TObject);
begin
  tblOrders.CreateDataSet;
  tblOrders.DisableControls;
  try
    for var I := 1 to 60 do
      tblOrders.AppendRecord([Format('SO-%.5d', [I]), Customers[I mod 6], Channels[I mod 3],
        EncodeDate(2026, 1 + I mod 12, 1 + I mod 28), 1500 + I * 250.5, I mod 4 = 0]);
    tblOrders.First;
  finally
    tblOrders.EnableControls;
  end;
end;

// Le jeu de données change : la grille, liée par LiveBindings, suit d'elle-même
procedure TdmOrders.AddOrder;
begin
  tblOrders.Append;
  tblOrders.FieldByName('Number').AsString := Format('SO-%.5d', [tblOrders.RecordCount + 1]);
  tblOrders.FieldByName('Customer').AsString := Customers[Random(6)];
  tblOrders.FieldByName('Channel').AsString := Channels[Random(3)];
  tblOrders.FieldByName('Ordered').AsDateTime := Date;
  tblOrders.FieldByName('Amount').AsCurrency := 1000 + Random(9000);
  tblOrders.FieldByName('Paid').AsBoolean := False;
  tblOrders.Post;
end;

procedure TdmOrders.DeleteOrder;
begin
  if not tblOrders.IsEmpty then
    tblOrders.Delete;
end;

end.
