unit ComboMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.App, WinUI.Ext.ComboControls;

type
  TfrmCombo = class(TWinUIForm)
    lblTitle: TWUILabel;
    cbCountry: TWUIClearComboBox;
    cbEditable: TWUIClearComboBox;
    mcbTags: TWUIMultiComboBox;
    mcbCities: TWUIMultiComboBox;
    lblStatus: TWUILabel;
    btnSelect: TWUIButton;
    btnClear: TWUIButton;
    procedure FormCreate(Sender: TObject);
    procedure cbCountryChange(Sender: TObject);
    procedure cbCountryClear(Sender: TObject);
    procedure mcbTagsChange(Sender: TObject);
    procedure btnSelectClick(Sender: TObject);
    procedure btnClearClick(Sender: TObject);
  private
    procedure ShowState(const AWhat: string);
  end;

var
  frmCombo: TfrmCombo;

implementation

{$R *.dfm}

const
  Cities: array[0..23] of string = ('Amsterdam', 'Athens', 'Barcelona', 'Berlin', 'Brussels',
    'Budapest', 'Copenhagen', 'Dublin', 'Edinburgh', 'Florence', 'Geneva', 'Hamburg', 'Helsinki',
    'Lisbon', 'London', 'Lyon', 'Madrid', 'Milan', 'Munich', 'Oslo', 'Paris', 'Prague', 'Rome', 'Vienna');

procedure TfrmCombo.FormCreate(Sender: TObject);
begin
  // liste longue : la recherche apparaît (SearchThreshold = 10)
  for var C in Cities do
    mcbCities.Items.Add(C);
  mcbCities.SelectedItems := ['Lisbon', 'Paris'];
  ShowState('Ready');
end;

procedure TfrmCombo.ShowState(const AWhat: string);
begin
  lblStatus.Caption := Format('%s  |  country: %s  |  tags: %s  |  cities: %s',
    [AWhat, cbCountry.Text, string.Join(', ', mcbTags.SelectedItems), string.Join(', ', mcbCities.SelectedItems)]);
end;

procedure TfrmCombo.cbCountryChange(Sender: TObject);
begin
  ShowState('OnChange');
end;

procedure TfrmCombo.cbCountryClear(Sender: TObject);
begin
  ShowState('OnClear');
end;

procedure TfrmCombo.mcbTagsChange(Sender: TObject);
begin
  ShowState('OnChange ' + (Sender as TComponent).Name);
end;

procedure TfrmCombo.btnSelectClick(Sender: TObject);
begin
  mcbTags.SelectAll;
  ShowState('SelectAll');
end;

procedure TfrmCombo.btnClearClick(Sender: TObject);
begin
  mcbTags.ClearSelection;
  mcbCities.ClearSelection;
  cbCountry.ItemIndex := -1;
  ShowState('ClearSelection');
end;

end.
