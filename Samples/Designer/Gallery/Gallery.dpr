program Gallery;

uses
  Vcl.Forms,
  WinUI.App,
  WinUI.CrashReport,   // rapport et minidump si l'application plante
  GalleryMain in 'GalleryMain.pas' {frmGallery: TWinUIForm},
  AddressDialog in 'AddressDialog.pas' {frmAddress: TWinUIDialog};

begin
  Application.Initialize;
  Application.CreateForm(TfrmGallery, frmGallery);
  Application.Run;
end.