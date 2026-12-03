unit AboutWindow;

// Second window: TAboutWindow.Open shows it; WinUI for Delphi frees it after it closes
// (a closed WinUI window cannot be shown again).

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TAboutWindow = class(TXamlWindow)
  private
    Opened: TXTextBlock;
  protected
    procedure Loaded; override;
  public
    class procedure Open;
  published
    procedure Close_Click;
  end;

implementation

{$R *.xaml.res}

// Opened once the click is over: when the click comes from a NavigationView item,
// the item takes the focus after the event and the main window would come back
// in front of a window activated during the event.
class procedure TAboutWindow.Open;
begin
  WUIRunLater(
    procedure
    begin
      TAboutWindow.Create.Activate;
    end);
end;

procedure TAboutWindow.Loaded;
begin
  SetSize(460, 400);
  Opened.Text := 'Opened at ' + FormatDateTime('hh:nn:ss', Now);
end;

procedure TAboutWindow.Close_Click;
begin
  Close;
end;

end.
