unit ShellWindow;

// Coquille de navigation : NavigationView + Frame. Chaque élément du menu porte
// dans Tag le nom de sa page ; XamlNavigate(ContentFrame, Tag) l'affiche par la
// navigation native du Frame (pile arrière, transitions, cache des pages).

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TShellWindow = class(TXamlWindow)
  private
    Nav: TXNavigationView;
    ContentFrame: TXFrame;
  protected
    procedure Loaded; override;
  published
    procedure Nav_SelectionChanged(Sender: TXNavigationView; E: TXNavigationViewSelectionChangedEventArgs);
    procedure Nav_BackRequested;
    procedure ContentFrame_Navigated;
  end;

implementation

{$R *.xaml.res}

uses
  AccueilPage;

const
  SettingsPage = 'ParametresPage';

function PageName(APage: TXamlPage): string;
begin
  Result := APage.ClassName.Substring(1);
end;

procedure TShellWindow.Loaded;
begin
  SetSize(900, 600);
  XamlNavigate(ContentFrame, TAccueilPage);
end;

procedure TShellWindow.Nav_SelectionChanged(Sender: TXNavigationView;
  E: TXNavigationViewSelectionChangedEventArgs);
var
  Target: string;
begin
  if E.IsSettingsSelected then
    Target := SettingsPage
  else if E.SelectedItem <> nil then
    Target := TXNavigationViewItem(E.SelectedItem).Tag
  else
    Exit;
  // sélection posée par ContentFrame_Navigated : la page est déjà affichée
  var Current := XamlCurrentPage(ContentFrame);
  if (Current <> nil) and SameText(PageName(Current), Target) then
    Exit;
  XamlNavigate(ContentFrame, Target);
end;

procedure TShellWindow.Nav_BackRequested;
begin
  if ContentFrame.CanGoBack then
    ContentFrame.GoBack;
end;

// Après chaque navigation (y compris Retour) : le menu suit la page affichée
procedure TShellWindow.ContentFrame_Navigated;
begin
  var Current := XamlCurrentPage(ContentFrame);
  if Current = nil then
    Exit;
  var Name := PageName(Current);
  if SameText(Name, SettingsPage) then
  begin
    Nav.SelectedItem := Nav.SettingsItem;
    Exit;
  end;
  var Items := Nav.MenuItems;
  for var I := 0 to Integer(Items.Size) - 1 do
    if SameText(string(TXContentControl(Items.GetAt(I)).Tag), Name) then
      Nav.SelectedItem := Items.GetAt(I);
end;

end.
