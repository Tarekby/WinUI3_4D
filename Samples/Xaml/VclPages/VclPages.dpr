program VclPages;

// XAML pages in a VCL form: a classic VCL application (TApplication, VCL controls,
// TActionList) whose TWUIHost shows hand-written XAML pages (TXamlPage), with the
// native WinUI navigation (Frame, back stack, transitions).
//
// - PagesMain.dfm: WUIHost1.XamlPage = 'PeoplePage', set in the Object Inspector;
// - the VCL toolbar adds names to the XAML list and goes back in the WinUI Frame;
// - the XAML page reports the clicked name to the VCL status bar.

uses
  Vcl.Forms,
  WinUI.Xaml.VclHost,
  PagesMain in 'PagesMain.pas' {frmPages},
  PeoplePage in 'PeoplePage.pas',
  PersonPage in 'PersonPage.pas';

{$R VclPagesRes.res}

begin
  Application.Initialize;
  Application.MainFormOnTaskbar := True;
  Application.Title := 'XAML pages in a VCL form';
  Application.CreateForm(TfrmPages, frmPages);
  Application.Run;
end.
