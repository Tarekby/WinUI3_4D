unit CollectionsPage;

// Collections: TabView, TreeView (path in a BreadcrumbBar), GridView, FlipView
// with PipsPager, CalendarView. The handlers only describe what was picked.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  Winapi.Foundation, WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls, WinUI.Xaml.Binding;

type
  TCollectionsPage = class(TXamlPage)
  private
    Status: TXTextBlock;
    FolderPath: TXBreadcrumbBar;
    Swatches: TXGridView;
    Flip: TXFlipView;
    Calendar: TXCalendarView;
    procedure Report(const AText: string);
  protected
    procedure Loaded; override;
  published
    procedure Tabs_SelectionChanged(Sender: TXTabView);
    procedure Folders_ItemInvoked(Sender: TXTreeView; E: TXTreeViewItemInvokedEventArgs);
    procedure Swatches_SelectionChanged;
    procedure Flip_SelectionChanged;
    procedure Calendar_SelectedDatesChanged;
  end;

implementation

{$R *.xaml.res}

procedure TCollectionsPage.Report(const AText: string);
begin
  if Status <> nil then
    Status.Text := AText;
end;

procedure TCollectionsPage.Loaded;
begin
  var Items := TXamlList.Create;
  Items.Add('Folders');
  FolderPath.ItemsSource := Items;
end;

procedure TCollectionsPage.Tabs_SelectionChanged(Sender: TXTabView);
begin
  if Sender.SelectedItem <> nil then
    Report('Tab: ' + string(TXTabViewItem(Sender.SelectedItem).Header));
end;

// Path of the node, from the root, shown in the breadcrumb
procedure TCollectionsPage.Folders_ItemInvoked(Sender: TXTreeView; E: TXTreeViewItemInvokedEventArgs);
begin
  var Node := E.InvokedItem.Native as ITreeViewNode;
  var Names: TArray<string>;
  while (Node <> nil) and (Node.Content <> nil) do
  begin
    Names := [WUIUnboxString(Node.Content)] + Names;
    Node := Node.Parent;
  end;
  var Items := TXamlList.Create;
  Items.Add('Folders');
  for var N in Names do
    Items.Add(N);
  FolderPath.ItemsSource := Items;
  Report('Folder: ' + string.Join(' / ', Names));
end;

procedure TCollectionsPage.Swatches_SelectionChanged;
begin
  if Swatches.SelectedItem <> nil then
    Report('Color: ' + string(TXBorder(Swatches.SelectedItem).Tag));
end;

procedure TCollectionsPage.Flip_SelectionChanged;
begin
  Report(Format('Slide %d of 4', [Flip.SelectedIndex + 1]));
end;

procedure TCollectionsPage.Calendar_SelectedDatesChanged;
begin
  Report(Format('%d date(s) selected in the calendar', [Calendar.SelectedDates.Size]));
end;

initialization
  XamlRegisterPage(TCollectionsPage);
end.
