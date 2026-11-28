unit CommandMain;

interface

uses
  System.SysUtils, System.Classes, System.Actions, Vcl.ActnList, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Commands, WinUI.App;

type
  TfrmCommands = class(TWinUIForm)
    cbMain: TWUICommandBar;
    memText: TWUIMemo;
    pnlBottom: TWUIPanel;
    lblStatus: TWUILabel;
    btnSave: TWUIButton;
    ActionList1: TActionList;
    actNew: TAction;
    actSave: TAction;
    actBold: TAction;
    procedure FormCreate(Sender: TObject);
    procedure memTextChange(Sender: TObject);
    procedure actNewExecute(Sender: TObject);
    procedure actSaveExecute(Sender: TObject);
    procedure actSaveUpdate(Sender: TObject);
    procedure actBoldExecute(Sender: TObject);
    procedure cbMainItems1Click(Sender: TObject);
    procedure cbMainItems5Click(Sender: TObject);
    procedure cbMainItems7Click(Sender: TObject);
    procedure cbMainItems8Click(Sender: TObject);
    procedure cbMainItems9Click(Sender: TObject);
    procedure cbMainItems10Click(Sender: TObject);
    procedure cbMainItemClick(Sender: TObject; Item: TWUICommandItem);
    procedure cbMainOverflowClick(Sender: TObject);
  private
    FModified: Boolean;
    FSaveCount: Integer;
    procedure Status(const S: string);
  end;

var
  frmCommands: TfrmCommands;

implementation

{$R *.dfm}

procedure TfrmCommands.FormCreate(Sender: TObject);
begin
  memText.Text := 'Modifiez ce texte : la commande « Enregistrer » (barre et bouton) ' +
    's''active toute seule grâce à TAction.OnUpdate.';
  FModified := False;
  Status('Prêt');
end;

procedure TfrmCommands.Status(const S: string);
begin
  lblStatus.Caption := S;
end;

procedure TfrmCommands.memTextChange(Sender: TObject);
begin
  FModified := True;
end;

procedure TfrmCommands.actNewExecute(Sender: TObject);
begin
  memText.Text := '';
  FModified := False;
  Status('Nouveau document');
end;

procedure TfrmCommands.actSaveExecute(Sender: TObject);
begin
  Inc(FSaveCount);
  FModified := False;
  Status(Format('Enregistré (%d fois)', [FSaveCount]));
end;

procedure TfrmCommands.actSaveUpdate(Sender: TObject);
begin
  actSave.Enabled := FModified;
end;

procedure TfrmCommands.actBoldExecute(Sender: TObject);
begin
  if actBold.Checked then
    Status('Gras : activé')
  else
    Status('Gras : désactivé');
end;

// Ouvrir
procedure TfrmCommands.cbMainItems1Click(Sender: TObject);
begin
  Status('Ouvrir…');
end;

// Italique (bascule sans action : Checked suit le bouton)
procedure TfrmCommands.cbMainItems5Click(Sender: TObject);
begin
  if TWUICommandItem(Sender).Checked then
    Status('Italique : activé')
  else
    Status('Italique : désactivé');
end;

// Supprimer
procedure TfrmCommands.cbMainItems7Click(Sender: TObject);
begin
  memText.Text := '';
  Status('Texte effacé');
end;

// Icônes seules (menu « … »)
procedure TfrmCommands.cbMainItems8Click(Sender: TObject);
begin
  if TWUICommandItem(Sender).Checked then
    cbMain.LabelPosition := lpCollapsed
  else
    cbMain.LabelPosition := lpRight;
end;

// Débordement dynamique (menu « … ») : commandes déplacées dans « … » si la place manque
procedure TfrmCommands.cbMainOverflowClick(Sender: TObject);
begin
  cbMain.DynamicOverflow := TWUICommandItem(Sender).Checked;
end;

// Ajouter une commande (menu « … ») : création par code, fenêtre affichée
procedure TfrmCommands.cbMainItems9Click(Sender: TObject);
var
  Item: TWUICommandItem;
begin
  Item := cbMain.Items.Add('Commande ' + IntToStr(cbMain.Items.Count), 'Favorite');
  Status('Commande ajoutée : ' + Item.Caption);
end;

// À propos
procedure TfrmCommands.cbMainItems10Click(Sender: TObject);
begin
  ShowMessage('CommandDemo - TWUICommandBar (CommandBar WinUI 3) + TActionList');
end;

// Toutes les commandes : utile pour celles créées par code (sans OnClick)
procedure TfrmCommands.cbMainItemClick(Sender: TObject; Item: TWUICommandItem);
begin
  if not Assigned(Item.OnClick) then
    Status('Clic : ' + Item.Caption);
end;

end.
