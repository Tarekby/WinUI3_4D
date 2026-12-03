unit StylesPage;

// Styles and colors: the accent color of the whole application is set from Delphi
// (TXamlApplication.SetAccentColor) and every control that follows it changes at once.
// The named styles come from Styles.xaml (TXamlApplication.AddResources in Showcase.dpr).

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TStylesPage = class(TXamlPage)
  published
    procedure Swatch_Click(Sender: TXButton);
  end;

implementation

{$R *.xaml.res}

// Tag of the swatch: the color as RRGGBB, empty for the color of Windows
procedure TStylesPage.Swatch_Click(Sender: TXButton);
begin
  var Color: string := Sender.Tag;
  if Color = '' then
    TXamlApplication.SetAccentColor(WUI_ACCENT_SYSTEM)
  else
    TXamlApplication.SetAccentColor(StrToInt('$' + Color));
end;

initialization
  XamlRegisterPage(TStylesPage);
end.
