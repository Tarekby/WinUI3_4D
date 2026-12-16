program Gallery;

uses
  Vcl.Forms,
  System.SysUtils,
  WinUI.App,
  WinUI.Windowing,
  WinUI.CrashReport,   // rapport et minidump si l'application plante
  GalleryMain in 'GalleryMain.pas' {frmGallery: TWinUIForm},
  AddressDialog in 'AddressDialog.pas' {frmAddress: TWinUIDialog},
  GallerySkins in 'GallerySkins.pas';

// /skin=Name, -skin=Name or /skin Name: several skins side by side, one process each
function HasSkinParam: Boolean;
begin
  for var I := 1 to ParamCount do
    if ParamStr(I).StartsWith('/skin', True) or ParamStr(I).StartsWith('-skin', True) then
      Exit(True);
  Result := False;
end;

begin
  // single instance: a second launch, a link or a file of the Activation page goes to the
  // running Gallery (WUIOnActivated), which comes to the foreground
  if not HasSkinParam and not WUISingleInstance then
    Exit;
  Application.Initialize;
  // skins of the Skins folder, and the one of the command line (/skin=Name): set before
  // the form is created, its controls take the skin's sizes and templates
  LoadGallerySkins;
  Application.CreateForm(TfrmGallery, frmGallery);
  Application.Run;
end.