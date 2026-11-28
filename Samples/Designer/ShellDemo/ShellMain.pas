unit ShellMain;

// Fenêtre « moderne » : barre de titre WinUI (TWUITitleBar), fond Mica,
// NavigationView dont le volet et l'historique sont pilotés par la barre de titre.

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Navigation, WinUI.Inputs, WinUI.Extras, WinUI.App;

type
  TfrmShell = class(TWinUIForm)
    tbMain: TWUITitleBar;
    asbSearch: TWUIAutoSuggestBox;
    ppUser: TWUIPersonPicture;
    nav: TWUINavigationView;
    pgHome: TWUIPanel;
    lblHome: TWUILabel;
    lblHomeText: TWUILabel;
    pgDocs: TWUIPanel;
    lblDocs: TWUILabel;
    lstDocs: TWUIListBox;
    pgSettings: TWUIPanel;
    lblSettings: TWUILabel;
    rbTheme: TWUIRadioButtons;
    rbBackdrop: TWUIRadioButtons;
    procedure FormCreate(Sender: TObject);
    procedure FormDestroy(Sender: TObject);
    procedure navChange(Sender: TObject);
    procedure tbMainBackRequested(Sender: TObject);
    procedure tbMainPaneToggleRequested(Sender: TObject);
    procedure rbThemeChange(Sender: TObject);
    procedure rbBackdropChange(Sender: TObject);
    procedure asbSearchSubmit(Sender: TObject; const AText: string);
  private
    FHistory: TStack<Integer>;
    FCurrent: Integer;
    procedure UpdateTitle;
  end;

var
  frmShell: TfrmShell;

implementation

{$R *.dfm}

procedure TfrmShell.FormCreate(Sender: TObject);
begin
  FHistory := TStack<Integer>.Create;
  FCurrent := nav.ItemIndex;
  tbMain.BackEnabled := False;
end;

procedure TfrmShell.FormDestroy(Sender: TObject);
begin
  FHistory.Free;
end;

procedure TfrmShell.UpdateTitle;
begin
  if nav.SettingsSelected then
    tbMain.Subtitle := 'Paramètres'
  else if nav.ItemIndex >= 0 then
    tbMain.Subtitle := nav.Items[nav.ItemIndex].Caption;
end;

// Historique pour le bouton Retour de la barre de titre
procedure TfrmShell.navChange(Sender: TObject);
begin
  if (FCurrent >= 0) and (FCurrent <> nav.ItemIndex) then
    FHistory.Push(FCurrent);
  if nav.SettingsSelected then
    FCurrent := -1
  else
    FCurrent := nav.ItemIndex;
  tbMain.BackEnabled := FHistory.Count > 0;
  UpdateTitle;
end;

procedure TfrmShell.tbMainBackRequested(Sender: TObject);
begin
  if FHistory.Count = 0 then
    Exit;
  FCurrent := FHistory.Pop;
  nav.ItemIndex := FCurrent;    // par code : pas d'OnChange
  tbMain.BackEnabled := FHistory.Count > 0;
  UpdateTitle;
end;

// Recherche dans la barre de titre : aller à la page nommée
procedure TfrmShell.asbSearchSubmit(Sender: TObject; const AText: string);
begin
  for var I := 0 to nav.Items.Count - 1 do
    if SameText(nav.Items[I].Caption, AText) then
    begin
      nav.ItemIndex := I;   // par code : pas d'OnChange
      navChange(nav);
      Exit;
    end;
end;

procedure TfrmShell.tbMainPaneToggleRequested(Sender: TObject);
begin
  nav.PaneOpen := not nav.PaneOpen;
end;

procedure TfrmShell.rbThemeChange(Sender: TObject);
const
  Themes: array[0..2] of TWUITheme = (wtDefault, wtLight, wtDark);
begin
  if rbTheme.ItemIndex >= 0 then
    Theme := Themes[rbTheme.ItemIndex];
end;

procedure TfrmShell.rbBackdropChange(Sender: TObject);
const
  Backdrops: array[0..3] of TWUIBackdrop = (bdNone, bdMica, bdMicaAlt, bdAcrylic);
begin
  if rbBackdrop.ItemIndex >= 0 then
    Backdrop := Backdrops[rbBackdrop.ItemIndex];
end;

end.