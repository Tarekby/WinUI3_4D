unit SettingsPage;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Variants, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Pages;

type
  TSettingsPage = class(TWinUIPage)
    lblTitle: TWUILabel;
    tsDark: TWUIToggleSwitch;
    procedure tsDarkClick(Sender: TObject);
  end;

implementation

{$R *.dfm}

// Thème de l'application : la fiche (Theme = wtDefault) et ses pages suivent
procedure TSettingsPage.tsDarkClick(Sender: TObject);
begin
  if tsDark.Checked then
    WUISetAppTheme(wtDark)
  else
    WUISetAppTheme(wtLight);
end;

initialization
  // nom connu de TWUIFrame.StartPage et de TWUINavItem.PageClass
  RegisterClass(TSettingsPage);

end.
