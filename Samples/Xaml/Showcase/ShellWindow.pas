unit ShellWindow;

// Main window: NavigationView + Frame. Each menu item carries the name of its
// page in Tag; XamlNavigate(ContentFrame, Tag) shows it by the native navigation
// of the Frame (back stack, transitions, page cache). "About" opens a second window.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Windowing, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TShellWindow = class(TXamlWindow)
  private
    Nav: TXNavigationView;
    ContentFrame: TXFrame;
  protected
    procedure Loaded; override;
    procedure Closed; override;
  published
    procedure Nav_SelectionChanged(Sender: TXNavigationView; E: TXNavigationViewSelectionChangedEventArgs);
    procedure Nav_ItemInvoked(Sender: TXNavigationView; E: TXNavigationViewItemInvokedEventArgs);
    procedure Nav_BackRequested;
    procedure Nav_Loaded;
    procedure ContentFrame_Navigated;
    procedure FindBox_QuerySubmitted(Sender: TXAutoSuggestBox; E: TXAutoSuggestBoxQuerySubmittedEventArgs);
    procedure Escape_Invoked;
  end;

var
  /// The main window (window settings of the Settings page)
  Shell: TShellWindow;

implementation

{$R *.xaml.res}

uses
  AppModel, HomePage, CustomersPage, AboutWindow;

const
  SettingsPageName = 'SettingsPage';

function PageName(APage: TXamlPage): string;
begin
  Result := APage.ClassName.Substring(1);
end;

procedure TShellWindow.Loaded;
begin
  Shell := Self;
  SetSize(1180, 780);
  DataContext := Store;              // badge of the Customers item
  XamlNavigate(ContentFrame, THomePage);
  // single instance (Showcase.dpr): another launch hands its command line over
  WUIOnSecondInstance :=
    procedure(AArguments: string)
    begin
      XamlNavigate(ContentFrame, THomePage);
      var Home := XamlCurrentPage(ContentFrame);
      if Home is THomePage then
        THomePage(Home).ShowLaunchedAgain(AArguments);
    end;
end;

// Esc (KeyboardAccelerator of the NavigationView): back to the normal window
procedure TShellWindow.Escape_Invoked;
begin
  if GetWindowMode <> wmNormal then
    SetWindowMode(wmNormal);
end;

procedure TShellWindow.Closed;
begin
  Shell := nil;
  WUIOnSecondInstance := nil;
  inherited;
  ReleaseStore;
end;

procedure TShellWindow.Nav_SelectionChanged(Sender: TXNavigationView;
  E: TXNavigationViewSelectionChangedEventArgs);
var
  Target: string;
begin
  if E.IsSettingsSelected then
    Target := SettingsPageName
  else if E.SelectedItem <> nil then
    Target := TXNavigationViewItem(E.SelectedItem).Tag
  else
    Exit;
  // selection set by ContentFrame_Navigated: the page is already shown
  var Current := XamlCurrentPage(ContentFrame);
  if (Current <> nil) and SameText(PageName(Current), Target) then
    Exit;
  XamlNavigate(ContentFrame, Target);
end;

// "About" does not select: it opens a second window, freed when it closes
procedure TShellWindow.Nav_ItemInvoked(Sender: TXNavigationView; E: TXNavigationViewItemInvokedEventArgs);
begin
  // InvokedItem is the Content of the item
  if not E.IsSettingsInvoked and SameText(string(E.InvokedItem), 'About') then
    TAboutWindow.Open;
end;

// The Settings item is created with the template, in the language of Windows
procedure TShellWindow.Nav_Loaded;
begin
  if Nav.SettingsItem = nil then
    Exit;
  var Settings := TXNavigationViewItem(Nav.SettingsItem);
  Settings.Content := 'Settings';
  // the accessible name (screen readers, UI Automation) keeps the language of Windows
  TAutomation_AutomationProperties.SetName(Settings, XS('Settings'));
end;

procedure TShellWindow.Nav_BackRequested;
begin
  if ContentFrame.CanGoBack then
    ContentFrame.GoBack;
end;

// After each navigation (Back included): the menu follows the page shown
procedure TShellWindow.ContentFrame_Navigated;
begin
  var Current := XamlCurrentPage(ContentFrame);
  if Current = nil then
    Exit;
  var Name := PageName(Current);
  if SameText(Name, SettingsPageName) then
  begin
    Nav.SelectedItem := Nav.SettingsItem;
    Exit;
  end;
  // the customer page belongs to the Customers item
  if SameText(Name, 'CustomerPage') then
    Name := 'CustomersPage';
  var Items := Nav.MenuItems;
  for var I := 0 to Integer(Items.Size) - 1 do
    if SameText(string(TXContentControl(Items.GetAt(I)).Tag), Name) then
      Nav.SelectedItem := Items.GetAt(I);
end;

// Search box of the pane: filters the customer list and shows it
procedure TShellWindow.FindBox_QuerySubmitted(Sender: TXAutoSuggestBox;
  E: TXAutoSuggestBoxQuerySubmittedEventArgs);
begin
  Store.Search := E.QueryText;
  var Current := XamlCurrentPage(ContentFrame);
  if (Current = nil) or not (Current is TCustomersPage) then
    XamlNavigate(ContentFrame, TCustomersPage);
end;

end.
