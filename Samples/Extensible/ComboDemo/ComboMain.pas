unit ComboMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.App, WinUI.Ext.ComboControls, WinUI.Ext.ComboExControls;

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
    cbxCity: TWUIComboBoxEx;
    cbxStatus: TWUIComboBoxEx;
    cbxPeople: TWUIComboBoxEx;
    procedure FormCreate(Sender: TObject);
    procedure cbCountryChange(Sender: TObject);
    procedure cbCountryClear(Sender: TObject);
    procedure mcbTagsChange(Sender: TObject);
    procedure btnSelectClick(Sender: TObject);
    procedure btnClearClick(Sender: TObject);
    procedure cbxChange(Sender: TObject);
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
  // ComboBoxEx : villes groupées par continent, icône par groupe ; éditable, la liste
  // ne garde que les villes qui contiennent le texte saisi (SearchMode = smContains)
  cbxCity.ItemsEx.BeginUpdate;
  try
    for var C in Cities do
      cbxCity.ItemsEx.AddItem(C, 'Europe', 'Globe');
    for var C in ['Kyoto', 'Osaka', 'Seoul', 'Singapore', 'Tokyo'] do
      cbxCity.ItemsEx.AddItem(C, 'Asia', 'World');
    for var C in ['Lima', 'Montreal', 'New York', 'Rio de Janeiro', 'Toronto'] do
      cbxCity.ItemsEx.AddItem(C, 'Americas', 'Street');
  finally
    cbxCity.ItemsEx.EndUpdate;
  end;
  // personnes : photos rondes (PersonPicture natif), fonction en deuxième ligne ; sans
  // photo, les initiales. Images à côté de l'exe, ou dans ComboDemo\images
  var Dir := ExtractFilePath(ParamStr(0)) + 'images\';
  if not DirectoryExists(Dir) then
    Dir := ExtractFilePath(ParamStr(0)) + '..\images\';
  cbxPeople.ItemsEx.BeginUpdate;
  try
    cbxPeople.ItemsEx.AddItem('Anne Dodsworth', '', '', Dir + 'anne.png', 'Developer');
    cbxPeople.ItemsEx.AddItem('Andrew Fuller', '', '', Dir + 'andrew.png', 'Team Lead');
    cbxPeople.ItemsEx.AddItem('Emilia Alvaro', '', '', Dir + 'emilia.png', 'Product Manager');
    cbxPeople.ItemsEx.AddItem('Janet Leverling', '', '', '', 'HR');
    cbxPeople.ItemsEx.AddItem('Laura Callahan', '', '', Dir + 'laura.png', 'Product Manager');
    cbxPeople.ItemsEx.AddItem('Robert King', '', '', '', 'Sales');
  finally
    cbxPeople.ItemsEx.EndUpdate;
  end;
  cbxPeople.ItemIndex := 1;
  ShowState('Ready');
end;

procedure TfrmCombo.ShowState(const AWhat: string);
begin
  lblStatus.Caption := Format('%s  |  country: %s  |  tags: %s  |  cities: %s  |  city: %s  |  status: %s  |  person: %s',
    [AWhat, cbCountry.Text, string.Join(', ', mcbTags.SelectedItems), string.Join(', ', mcbCities.SelectedItems),
    cbxCity.Text, cbxStatus.Text, cbxPeople.Text]);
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

procedure TfrmCombo.cbxChange(Sender: TObject);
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
