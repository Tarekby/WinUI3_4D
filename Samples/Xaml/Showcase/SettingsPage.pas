unit SettingsPage;

// Settings: the theme applies to the whole window (RequestedTheme of its root
// element); the compact density to the whole app (TXamlApplication.SetCompact, the
// pages are reloaded, this one included: Loaded shows the current values again); the
// other settings are kept by the page cache alone.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TSettingsPage = class(TXamlPage)
  private
    Theme: TXRadioButtons;
    OnTop: TXToggleSwitch;
    WindowMode: TXRadioButtons;
    Compact: TXToggleSwitch;
  protected
    procedure Loaded; override;
    procedure NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode); override;
  published
    procedure Theme_SelectionChanged;
    procedure About_Click;
    procedure OnTop_Toggled;
    procedure WindowMode_SelectionChanged;
    procedure Compact_Toggled;
  end;

implementation

{$R *.xaml.res}

uses
  WinUI.Windowing, AboutWindow, ShellWindow;

var
  GOnTop: Boolean;

// First display, or page reloaded after a density change: current values
procedure TSettingsPage.Loaded;
begin
  inherited;
  if (Shell <> nil) and (Shell.Content <> nil) then
    case Shell.Content.RequestedTheme of
      ElementTheme.Light: Theme.SelectedIndex := 0;
      ElementTheme.Dark: Theme.SelectedIndex := 1;
    else
      Theme.SelectedIndex := 2;
    end;
  OnTop.IsOn := GOnTop;
  Compact.IsOn := TXamlApplication.IsCompact;
  if Shell <> nil then
    WindowMode.SelectedIndex := Ord(Shell.GetWindowMode);
end;

// The page is cached: Esc may have brought the normal window back meanwhile
procedure TSettingsPage.NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode);
begin
  inherited;
  if (Shell <> nil) and (WindowMode <> nil) then
    WindowMode.SelectedIndex := Ord(Shell.GetWindowMode);
end;

procedure TSettingsPage.OnTop_Toggled;
begin
  if (Shell <> nil) and (OnTop <> nil) and (OnTop.IsOn <> GOnTop) then
  begin
    GOnTop := OnTop.IsOn;
    Shell.SetAlwaysOnTop(GOnTop);
  end;
end;

procedure TSettingsPage.Compact_Toggled;
begin
  if Compact <> nil then
    TXamlApplication.SetCompact(Compact.IsOn);
end;

procedure TSettingsPage.WindowMode_SelectionChanged;
const
  Modes: array[0..2] of TWUIWindowMode = (wmNormal, wmFullScreen, wmCompactOverlay);
begin
  if (Shell = nil) or (WindowMode = nil) or (WindowMode.SelectedIndex < 0) then
    Exit;
  if Shell.GetWindowMode <> Modes[WindowMode.SelectedIndex] then
    Shell.SetWindowMode(Modes[WindowMode.SelectedIndex]);
end;

procedure TSettingsPage.Theme_SelectionChanged;
const
  Themes: array[0..2] of ElementTheme = (ElementTheme.Light, ElementTheme.Dark, ElementTheme.Default);
begin
  if (Shell = nil) or (Shell.Content = nil) or (Theme.SelectedIndex < 0) then
    Exit;
  if Shell.Content.RequestedTheme <> Themes[Theme.SelectedIndex] then
    Shell.Content.RequestedTheme := Themes[Theme.SelectedIndex];
end;

procedure TSettingsPage.About_Click;
begin
  TAboutWindow.Open;
end;

initialization
  XamlRegisterPage(TSettingsPage);
end.
