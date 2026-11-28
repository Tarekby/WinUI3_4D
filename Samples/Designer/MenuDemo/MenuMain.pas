unit MenuMain;

interface

uses
  System.SysUtils, System.StrUtils, System.Classes, System.UITypes, Vcl.Controls, Vcl.Menus,
  WinUI.Forms, WinUI.Controls, WinUI.Menus, WinUI.App;

type
  TfrmMenu = class(TWinUIForm)
    MainMenu1: TWUIMainMenu;
    mnuFile: TMenuItem;
    mnuNew: TMenuItem;
    mnuInsertDate: TMenuItem;
    N1: TMenuItem;
    mnuQuit: TMenuItem;
    mnuView: TMenuItem;
    mnuDark: TMenuItem;
    mnuStatus: TMenuItem;
    mnuSize: TMenuItem;
    mnuSmall: TMenuItem;
    mnuNormal: TMenuItem;
    mnuLarge: TMenuItem;
    mnuHelp: TMenuItem;
    mnuAbout: TMenuItem;
    PopupMenu1: TWUIPopupMenu;
    popUpper: TMenuItem;
    popLower: TMenuItem;
    N2: TMenuItem;
    popClear: TMenuItem;
    memText: TWUIMemo;
    lblStatus: TWUILabel;
    mnuRecent: TMenuItem;
    mnuRecentEmpty: TMenuItem;
    mnuClearRecent: TMenuItem;
    mnuAddPopup: TMenuItem;
    procedure mnuClearRecentClick(Sender: TObject);
    procedure mnuAddPopupClick(Sender: TObject);
    procedure mnuNewClick(Sender: TObject);
    procedure mnuInsertDateClick(Sender: TObject);
    procedure mnuQuitClick(Sender: TObject);
    procedure mnuDarkClick(Sender: TObject);
    procedure mnuStatusClick(Sender: TObject);
    procedure SizeClick(Sender: TObject);
    procedure mnuAboutClick(Sender: TObject);
    procedure popUpperClick(Sender: TObject);
    procedure popLowerClick(Sender: TObject);
    procedure popClearClick(Sender: TObject);
    procedure memTextChange(Sender: TObject);
  private
    FDocCount: Integer;
    FPopupCount: Integer;
    procedure AddRecent(const ACaption: string);
    procedure RecentClick(Sender: TObject);
    procedure AddedPopupClick(Sender: TObject);
  end;

var
  frmMenu: TfrmMenu;

implementation

{$R *.dfm}

procedure TfrmMenu.mnuNewClick(Sender: TObject);
begin
  if (memText.Text = '') or
     (MessageDlg('Effacer le texte actuel ?', mtConfirmation, [mbYes, mbNo]) = mrYes) then
  begin
    memText.Text := '';
    Inc(FDocCount);
    AddRecent('Document ' + IntToStr(FDocCount));
  end;
end;

{ Éléments de menu créés / supprimés par code, fenêtre ouverte }

procedure TfrmMenu.AddRecent(const ACaption: string);
var
  MI: TWUIMenuItem;
begin
  mnuRecentEmpty.Visible := False;
  MI := TWUIMenuItem.Create(Self);
  MI.Caption := ACaption;
  MI.Glyph := 'Page';
  MI.OnClick := RecentClick;
  mnuRecent.Insert(0, MI);   // le plus récent en tête
end;

procedure TfrmMenu.RecentClick(Sender: TObject);
begin
  lblStatus.Caption := 'Ouvrir : ' + StripHotkey((Sender as TMenuItem).Caption);
end;

procedure TfrmMenu.mnuClearRecentClick(Sender: TObject);
begin
  for var I := mnuRecent.Count - 1 downto 0 do
    if mnuRecent[I] <> mnuRecentEmpty then
      mnuRecent[I].Free;
  mnuRecentEmpty.Visible := True;
  lblStatus.Caption := 'Documents récents vidés';
end;

procedure TfrmMenu.mnuAddPopupClick(Sender: TObject);
var
  MI: TWUIMenuItem;
begin
  Inc(FPopupCount);
  MI := TWUIMenuItem.Create(Self);
  MI.Caption := 'Ajout ' + IntToStr(FPopupCount);
  MI.Glyph := 'Favorite';
  MI.OnClick := AddedPopupClick;
  PopupMenu1.Items.Add(MI);
  lblStatus.Caption := MI.Caption + ' ajouté au menu contextuel';
end;

// Glyph modifié par code : l'icône native change aussitôt (étoile pleine / vide)
procedure TfrmMenu.AddedPopupClick(Sender: TObject);
var
  MI: TWUIMenuItem;
begin
  MI := Sender as TWUIMenuItem;
  MI.Glyph := IfThen(MI.Glyph = 'Favorite', 'UnFavorite', 'Favorite');
  lblStatus.Caption := 'Clic : ' + StripHotkey(MI.Caption) + ' (' + MI.Glyph + ')';
end;

procedure TfrmMenu.mnuInsertDateClick(Sender: TObject);
begin
  memText.Text := memText.Text + DateTimeToStr(Now) + sLineBreak;
end;

procedure TfrmMenu.mnuQuitClick(Sender: TObject);
begin
  Close;
end;

procedure TfrmMenu.mnuDarkClick(Sender: TObject);
begin
  // AutoCheck : Checked est déjà inversé
  if mnuDark.Checked then
    Theme := wtDark
  else
    Theme := wtLight;
end;

procedure TfrmMenu.mnuStatusClick(Sender: TObject);
begin
  lblStatus.Visible := mnuStatus.Checked;
end;

procedure TfrmMenu.SizeClick(Sender: TObject);
begin
  // RadioItem + AutoCheck : l'élément cliqué est coché, les autres décochés
  mnuInsertDate.Enabled := not mnuLarge.Checked;
  lblStatus.Caption := 'Taille : ' + StripHotkey((Sender as TMenuItem).Caption) +
    IfThen(mnuLarge.Checked, ' (Insérer la date désactivé)', '');
end;

procedure TfrmMenu.mnuAboutClick(Sender: TObject);
begin
  ShowMessage('MenuDemo' + sLineBreak + 'TMainMenu et TPopupMenu VCL affichés en MenuBar / MenuFlyout WinUI 3.');
end;

procedure TfrmMenu.popUpperClick(Sender: TObject);
begin
  memText.Text := memText.Text.ToUpper;
end;

procedure TfrmMenu.popLowerClick(Sender: TObject);
begin
  memText.Text := memText.Text.ToLower;
end;

procedure TfrmMenu.popClearClick(Sender: TObject);
begin
  memText.Text := '';
end;

procedure TfrmMenu.memTextChange(Sender: TObject);
begin
  lblStatus.Caption := Format('%d caractère(s)', [memText.Text.Length]);
end;

end.
