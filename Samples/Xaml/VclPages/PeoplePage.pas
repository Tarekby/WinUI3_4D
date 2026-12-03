unit PeoplePage;

// List of people (PeoplePage.xaml). The VCL form adds names with AddPerson; a click
// opens PersonPage and tells the VCL side through OnPersonClick.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TPeoplePage = class(TXamlPage)
  private
    List: TXListView;   // x:Name="List"
  public
    /// Set by the VCL form: called with the clicked name
    class var OnPersonClick: TProc<string>;
    /// Called by the VCL form: adds a name at the end of the XAML list
    procedure AddPerson(const AName: string);
  published
    procedure List_ItemClick(Sender: IInspectable; E: TXItemClickEventArgs);
  end;

implementation

{$R *.xaml.res}

uses
  PersonPage;

procedure TPeoplePage.AddPerson(const AName: string);
begin
  var Items := List.Items as Winapi.CommonTypes.IVector_1__IInspectable;
  Items.Append(WUIBoxString(AName));
  List.ScrollIntoView(Items.GetAt(Items.Size - 1));
end;

procedure TPeoplePage.List_ItemClick(Sender: IInspectable; E: TXItemClickEventArgs);
begin
  if Assigned(OnPersonClick) then
    OnPersonClick(WUIUnboxString(E.ClickedItem));
  Navigate(TPersonPage, E.ClickedItem);
end;

initialization
  XamlRegisterPage(TPeoplePage);
end.
