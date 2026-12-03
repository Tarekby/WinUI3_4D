unit HomePage;

// Home: figures of the shared store by {Binding}, and shortcuts to the samples
// (Navigate from a page, the shell menu follows).

interface

uses
  Winapi.WinRT, System.Win.WinRT, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  THomePage = class(TXamlPage)
  private
    Intro: TXInfoBar;
  protected
    procedure Loaded; override;
  public
    /// Single instance: another launch of the application is reported in the InfoBar
    procedure ShowLaunchedAgain(const AArguments: string);
  published
    procedure OpenControls_Click;
    procedure OpenCustomers_Click;
    procedure OpenCollections_Click;
    procedure OpenDialogs_Click;
  end;

implementation

{$R *.xaml.res}

uses
  AppModel, ControlsPage, CustomersPage, CollectionsPage, DialogsPage;

procedure THomePage.Loaded;
begin
  DataContext := Store;
end;

procedure THomePage.ShowLaunchedAgain(const AArguments: string);
begin
  Intro.Title := 'Already running';
  if AArguments <> '' then
    Intro.Message := 'Launched again with: ' + AArguments
  else
    Intro.Message := 'Launched again: the first window came back instead of a second one.';
  Intro.IsOpen := True;
end;

procedure THomePage.OpenControls_Click;
begin
  Navigate(TControlsPage);
end;

procedure THomePage.OpenCustomers_Click;
begin
  Navigate(TCustomersPage);
end;

procedure THomePage.OpenCollections_Click;
begin
  Navigate(TCollectionsPage);
end;

procedure THomePage.OpenDialogs_Click;
begin
  Navigate(TDialogsPage);
end;

initialization
  XamlRegisterPage(THomePage);
end.
