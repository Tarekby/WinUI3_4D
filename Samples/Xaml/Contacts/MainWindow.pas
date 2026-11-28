unit MainWindow;

// Code-behind de MainWindow.xaml : les champs sont reliés par x:Name, les
// méthodes publiées par les gestionnaires du XAML (Click="btnAdd_Click"…).

interface

uses
  System.SysUtils, System.StrUtils, System.Classes, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TMainWindow = class(TXamlWindow)
  private
    txtSearch: TXAutoSuggestBox;
    btnAdd: TXButton;
    tsFavorites: TXToggleSwitch;
    lvContacts: TXListView;
    info: TXInfoBar;
    txtName: TXTextBox;
    txtMail: TXTextBox;
    FContacts: TStringList;
    FFavorites: TStringList;
    procedure Fill;
  protected
    procedure Loaded; override;
  public
    destructor Destroy; override;
  published
    procedure btnAdd_Click(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure txtSearch_TextChanged(Sender: TXAutoSuggestBox; E: TXAutoSuggestBoxTextChangedEventArgs);
    procedure tsFavorites_Toggled(Sender: IInspectable; E: TXRoutedEventArgs);
    procedure lvContacts_SelectionChanged(Sender: IInspectable; E: TXSelectionChangedEventArgs);
  end;

implementation

procedure TMainWindow.Loaded;
begin
  FContacts := TStringList.Create;
  FContacts.CommaText := '"Alice Martin","Bruno Petit","Chloé Durand","David Leroy","Emma Bonnet","Fanny Mercier"';
  FFavorites := TStringList.Create;
  FFavorites.CommaText := '"Bruno Petit","Emma Bonnet"';
  Fill;
  SetSize(1000, 640);
end;

destructor TMainWindow.Destroy;
begin
  FContacts.Free;
  FFavorites.Free;
  inherited;
end;

// Liste : contacts filtrés par la recherche et, si demandé, par les favoris
procedure TMainWindow.Fill;
var
  Items: IVector_1__IInspectable;
  Filter: string;
begin
  Filter := txtSearch.Text.Trim.ToLower;
  Items := lvContacts.Items as IVector_1__IInspectable;
  Items.Clear;
  for var Name in FContacts do
    if ((Filter = '') or Name.ToLower.Contains(Filter)) and
      (not tsFavorites.IsOn or (FFavorites.IndexOf(Name) >= 0)) then
      Items.Append(WUIBoxString(Name));
end;

procedure TMainWindow.btnAdd_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  var Name := 'Nouveau contact ' + IntToStr(FContacts.Count + 1);
  FContacts.Add(Name);
  Fill;
  info.Severity := InfoBarSeverity.Success;
  info.Message := Name + ' ajouté.';
end;

procedure TMainWindow.txtSearch_TextChanged(Sender: TXAutoSuggestBox; E: TXAutoSuggestBoxTextChangedEventArgs);
begin
  Fill;
end;

procedure TMainWindow.tsFavorites_Toggled(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  Fill;
end;

procedure TMainWindow.lvContacts_SelectionChanged(Sender: IInspectable; E: TXSelectionChangedEventArgs);
begin
  var Selected := WUIUnboxString(lvContacts.SelectedItem);
  if Selected = '' then
    Exit;
  txtName.Text := Selected;
  txtMail.Text := Selected.ToLower.Replace(' ', '.') + '@example.com';
  info.Severity := InfoBarSeverity.Informational;
  info.Message := Selected + IfThen(FFavorites.IndexOf(Selected) >= 0, ' (favori)', '');
end;

end.
