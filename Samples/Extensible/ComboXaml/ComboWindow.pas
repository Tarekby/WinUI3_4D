unit ComboWindow;

// Code-behind de ComboWindow.xaml. cbTags et cbCities (TXamlMultiComboBox) sont créés
// et reliés par la vue d'après le XAML, comme les champs des éléments natifs.

interface

uses
  System.SysUtils, System.Classes, Winapi.WinRT, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls, WinUI.Ext.XamlCombos;

type
  TComboWindow = class(TXamlWindow)
  private
    cbCountry: TXComboBox;
    cbTags: TXamlMultiComboBox;
    cbCities: TXamlMultiComboBox;
    txtStatus: TXTextBlock;
    procedure TagsChanged(Sender: TObject);
    procedure ShowState(const AWhat: string);
  protected
    procedure Loaded; override;
  published
    procedure cbCountry_SelectionChanged(Sender: IInspectable; E: TXSelectionChangedEventArgs);
  end;

implementation

{$R *.xaml.res}

procedure TComboWindow.Loaded;
begin
  cbTags.OnChange := TagsChanged;
  cbCities.OnChange := TagsChanged;
  cbCities.SelectedItems := ['Lisbon', 'Paris'];
  SetSize(760, 560);
  ShowState('Ready');
end;

procedure TComboWindow.ShowState(const AWhat: string);
var
  Country: string;
begin
  if cbCountry.SelectedItem <> nil then
    Country := WUIUnboxString(cbCountry.SelectedItem)
  else
    Country := '';
  txtStatus.Text := Format('%s  |  country: %s  |  tags: %s  |  cities: %s',
    [AWhat, Country, string.Join(', ', cbTags.SelectedItems), string.Join(', ', cbCities.SelectedItems)]);
end;

procedure TComboWindow.TagsChanged(Sender: TObject);
begin
  if Sender = cbTags then
    ShowState('OnChange cbTags')
  else
    ShowState('OnChange cbCities');
end;

procedure TComboWindow.cbCountry_SelectionChanged(Sender: IInspectable; E: TXSelectionChangedEventArgs);
begin
  ShowState('SelectionChanged');
end;

end.
