unit MenuBarMain;

interface

uses
  System.SysUtils, System.StrUtils, System.Classes, System.UITypes, System.Actions,
  Vcl.ActnList, Vcl.Controls, Vcl.Menus,
  WinUI.Forms, WinUI.Controls, WinUI.MenuEntries, WinUI.MenuBar, WinUI.App;

type
  TfrmMenuBar = class(TWinUIForm)
    mbMain: TWUIMenuBar;
    memText: TWUIMemo;
    lblStatus: TWUILabel;
    cmText: TWUIContextMenu;
    ActionList1: TActionList;
    actClear: TAction;
    procedure FormCreate(Sender: TObject);
    procedure mbMainItems1Click(Sender: TObject);
    procedure mbMainItems2Click(Sender: TObject);
    procedure mbMainItems5Click(Sender: TObject);
    procedure mbMainItems7Click(Sender: TObject);
    procedure mbMainItems9Click(Sender: TObject);
    procedure mbMainItems10Click(Sender: TObject);
    procedure SizeClick(Sender: TObject);
    procedure mbMainItems16Click(Sender: TObject);
    procedure cmTextItems0Click(Sender: TObject);
    procedure cmTextItems1Click(Sender: TObject);
    procedure cmTextPopup(Sender: TObject);
    procedure actClearExecute(Sender: TObject);
    procedure actClearUpdate(Sender: TObject);
    procedure memTextChange(Sender: TObject);
  private
    FDocCount: Integer;
    // éléments utilisés par code (les indices bougent quand on insère)
    FInsertDate, FRecent, FNone, FDark, FStatusBar, FLarge: TWUIMenuEntry;
    function RecentEntry: TWUIMenuEntry;
    procedure RecentClick(Sender: TObject);
    procedure Status(const S: string);
  end;

var
  frmMenuBar: TfrmMenuBar;

implementation

{$R *.dfm}

const
  TAG_RECENT = 1;   // éléments « Document N » créés par code

procedure TfrmMenuBar.FormCreate(Sender: TObject);
begin
  FInsertDate := mbMain.Items[2];
  FRecent := mbMain.Items[3];
  FNone := mbMain.Items[4];
  FDark := mbMain.Items[9];
  FStatusBar := mbMain.Items[10];
  FLarge := mbMain.Items[14];
  Status('Prêt');
end;

procedure TfrmMenuBar.Status(const S: string);
begin
  lblStatus.Caption := S;
end;

function TfrmMenuBar.RecentEntry: TWUIMenuEntry;
begin
  Result := FRecent;
end;

// Fichier > Nouveau : ajoute « Document N » en tête des documents récents
procedure TfrmMenuBar.mbMainItems1Click(Sender: TObject);
var
  E: TWUIMenuEntry;
begin
  memText.Text := '';
  Inc(FDocCount);
  // une seule régénération du menu natif pour l'ensemble des changements
  mbMain.Items.BeginUpdate;
  try
    FNone.Visible := False;   // « (aucun) »
    E := mbMain.Items.Insert(RecentEntry.Index + 1) as TWUIMenuEntry;
    E.Caption := 'Document ' + IntToStr(FDocCount);
    E.Glyph := 'Page';
    E.Level := 2;
    E.Tag := TAG_RECENT;
    E.OnClick := RecentClick;
  finally
    mbMain.Items.EndUpdate;
  end;
  Status('Nouveau document');
end;

procedure TfrmMenuBar.RecentClick(Sender: TObject);
begin
  Status('Ouvrir : ' + (Sender as TWUIMenuEntry).Caption);
end;

// Fichier > Insérer la date
procedure TfrmMenuBar.mbMainItems2Click(Sender: TObject);
begin
  memText.Text := memText.Text + DateTimeToStr(Now) + sLineBreak;
end;

// Fichier > Vider les récents
procedure TfrmMenuBar.mbMainItems5Click(Sender: TObject);
begin
  mbMain.Items.BeginUpdate;
  try
    for var I := mbMain.Items.Count - 1 downto 0 do
      if mbMain.Items[I].Tag = TAG_RECENT then
        mbMain.Items.Delete(I);
    FNone.Visible := True;   // « (aucun) »
  finally
    mbMain.Items.EndUpdate;
  end;
  Status('Documents récents vidés');
end;

// Fichier > Quitter
procedure TfrmMenuBar.mbMainItems7Click(Sender: TObject);
begin
  Close;
end;

// Affichage > Thème sombre (case à cocher : Checked est déjà inversé)
procedure TfrmMenuBar.mbMainItems9Click(Sender: TObject);
begin
  if FDark.Checked then
    Theme := wtDark
  else
    Theme := wtLight;
end;

// Affichage > Barre d'état
procedure TfrmMenuBar.mbMainItems10Click(Sender: TObject);
begin
  lblStatus.Visible := FStatusBar.Checked;
end;

// Affichage > Taille du texte : boutons radio (un seul coché)
procedure TfrmMenuBar.SizeClick(Sender: TObject);
begin
  FInsertDate.Enabled := not FLarge.Checked;
  Status('Taille : ' + StripHotkey((Sender as TWUIMenuEntry).Caption) +
    IfThen(FLarge.Checked, ' (Insérer la date désactivé)', ''));
end;

// Aide > À propos
procedure TfrmMenuBar.mbMainItems16Click(Sender: TObject);
begin
  ShowMessage('MenuBarDemo' + sLineBreak + 'TWUIMenuBar et TWUIContextMenu : menus WinUI 3 natifs.');
end;

// Menu contextuel
procedure TfrmMenuBar.cmTextItems0Click(Sender: TObject);
begin
  memText.Text := memText.Text.ToUpper;
end;

procedure TfrmMenuBar.cmTextItems1Click(Sender: TObject);
begin
  memText.Text := memText.Text.ToLower;
end;

procedure TfrmMenuBar.cmTextPopup(Sender: TObject);
begin
  if cmText.PopupComponent <> nil then
    Status('Menu contextuel de ' + cmText.PopupComponent.Name);
end;

// Action liée à « Effacer » (menu contextuel) : grisée quand le texte est vide
procedure TfrmMenuBar.actClearExecute(Sender: TObject);
begin
  memText.Text := '';
  Status('Texte effacé');
end;

procedure TfrmMenuBar.actClearUpdate(Sender: TObject);
begin
  actClear.Enabled := memText.Text <> '';
end;

procedure TfrmMenuBar.memTextChange(Sender: TObject);
begin
  Status(Format('%d caractère(s)', [memText.Text.Length]));
end;

end.
