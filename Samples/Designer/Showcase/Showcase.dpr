program Showcase;

// WinUI for Delphi showcase: the same application as Samples\Xaml\Showcase, built the
// VCL way (forms and dialogs designed in the IDE).

uses
  Vcl.Forms,
  WinUI.App,
  ShowcaseMain in 'ShowcaseMain.pas' {frmShowcase: TWinUIForm},
  CustomerDialog in 'CustomerDialog.pas' {frmCustomer: TWinUIDialog},
  SignInDialog in 'SignInDialog.pas' {frmSignIn: TWinUIDialog},
  AboutForm in 'AboutForm.pas' {frmAbout: TWinUIForm},
  WinUI.Windowing;

begin
  // single instance (native AppInstance): a second launch hands its command line to
  // the first one, which comes back to the front, and stops here
  if not WUISingleInstance then
    Exit;
  Application.Initialize;
  Application.CreateForm(TfrmShowcase, frmShowcase);
  Application.Run;
end.
