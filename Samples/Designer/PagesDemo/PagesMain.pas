unit PagesMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Navigation, WinUI.Pages, WinUI.App;

type
  TfrmPages = class(TWinUIForm)
    nav: TWUINavigationView;
    fraMain: TWUIFrame;
    procedure fraMainNavigated(Sender: TObject; Page: TWinUIPage; Mode: TWUINavigationMode);
  end;

var
  frmPages: TfrmPages;

implementation

{$R *.dfm}

const
  ModeNames: array[TWUINavigationMode] of string = ('nouvelle', 'retour', 'suivant', 'actualisation');

// Après chaque navigation : titre de la fenêtre
procedure TfrmPages.fraMainNavigated(Sender: TObject; Page: TWinUIPage; Mode: TWUINavigationMode);
begin
  Caption := Format('PagesDemo - %s (navigation %s, historique : %d)',
    [Page.ClassName.Substring(1), ModeNames[Mode], fraMain.BackStackDepth]);
end;

end.
