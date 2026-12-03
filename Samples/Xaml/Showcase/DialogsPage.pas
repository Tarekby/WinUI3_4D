unit DialogsPage;

// Dialogs and menus: MenuBar with accelerators, CommandBar, InfoBar severities,
// ContentDialog, TeachingTip, Flyout and context menu, all declared in XAML.

interface

uses
  System.SysUtils, System.StrUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Runtime, WinUI.Xaml.Controls;

type
  TDialogsPage = class(TXamlPage)
  private
    Bar: TXInfoBar;
    Confirm: TXContentDialog;
    SignIn: TXContentDialog;
    UserName: TXTextBox;
    Tip: TXTeachingTip;
    TipTarget: TXButton;
    procedure Report(ASeverity: InfoBarSeverity; const AText: string);
  published
    procedure Command_Click(Sender: IInspectable);
    procedure Severity_Click(Sender: TXButton);
    procedure Confirm_Click;
    procedure Confirm_PrimaryButtonClick;
    procedure Confirm_SecondaryButtonClick;
    procedure Confirm_CloseButtonClick;
    procedure SignIn_Click;
    procedure SignIn_PrimaryButtonClick;
    procedure ShowTip_Click;
    procedure Tip_ActionButtonClick;
  end;

implementation

{$R *.xaml.res}

procedure TDialogsPage.Report(ASeverity: InfoBarSeverity; const AText: string);
begin
  Bar.Severity := ASeverity;
  Bar.Message := AText;
  Bar.IsOpen := True;
end;

// Menu items, menu bar items and app bar buttons share this handler
procedure TDialogsPage.Command_Click(Sender: IInspectable);
var
  Text: string;
begin
  if Supports(Sender, IToggleMenuFlyoutItem) then
    Text := 'Menu "' + TXToggleMenuFlyoutItem(Sender).Text + '"' +
      IfThen(TXToggleMenuFlyoutItem(Sender).IsChecked, ' checked', ' unchecked')
  else if Supports(Sender, IMenuFlyoutItem) then
    Text := 'Menu "' + TXMenuFlyoutItem(Sender).Text + '"'
  else if Supports(Sender, IAppBarButton) then
    Text := 'Command "' + TXAppBarButton(Sender).&Label + '"'
  else if Supports(Sender, IAppBarToggleButton) then
    Text := 'Command "' + TXAppBarToggleButton(Sender).&Label + '"'
  else
    Text := 'Command';
  Report(InfoBarSeverity.Informational, Text);
end;

procedure TDialogsPage.Severity_Click(Sender: TXButton);
const
  Names: array[0..3] of string = ('An information', 'It worked', 'Be careful', 'Something failed');
begin
  var Level := StrToIntDef(string(Sender.Tag), 0);
  Report(InfoBarSeverity(Level), Names[Level] + ': severity ' + IntToStr(Level));
end;

procedure TDialogsPage.Confirm_Click;
begin
  Confirm.ShowAsync;
end;

procedure TDialogsPage.Confirm_PrimaryButtonClick;
begin
  Report(InfoBarSeverity.Error, 'Dialog: Delete chosen (nothing was deleted)');
end;

procedure TDialogsPage.Confirm_SecondaryButtonClick;
begin
  Report(InfoBarSeverity.Warning, 'Dialog: Archive chosen');
end;

procedure TDialogsPage.Confirm_CloseButtonClick;
begin
  Report(InfoBarSeverity.Informational, 'Dialog: cancelled');
end;

procedure TDialogsPage.SignIn_Click;
begin
  SignIn.ShowAsync;
end;

procedure TDialogsPage.SignIn_PrimaryButtonClick;
begin
  var Name := UserName.Text.Trim;
  if Name = '' then
    Report(InfoBarSeverity.Warning, 'Sign in: no user name given')
  else
    Report(InfoBarSeverity.Success, 'Signed in as ' + Name);
end;

procedure TDialogsPage.ShowTip_Click;
begin
  Tip.Target := TipTarget;
  Tip.IsOpen := True;
end;

procedure TDialogsPage.Tip_ActionButtonClick;
begin
  Tip.IsOpen := False;
  Report(InfoBarSeverity.Success, 'Teaching tip acknowledged');
end;

initialization
  XamlRegisterPage(TDialogsPage);
end.
