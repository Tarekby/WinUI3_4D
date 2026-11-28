unit ListMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Lists, WinUI.App;

type
  TfrmList = class(TWinUIForm)
    tvFolders: TWUITreeView;
    lvContacts: TWUIListView;
    pnlBottom: TWUIPanel;
    lblInfo: TWUILabel;
    chkMulti: TWUICheckBox;
    btnAdd: TWUIButton;
    btnRename: TWUIButton;
    btnDelete: TWUIButton;
    procedure FormCreate(Sender: TObject);
    procedure tvFoldersChange(Sender: TObject; Node: TWUITreeNode);
    procedure tvFoldersItemClick(Sender: TObject; Node: TWUITreeNode);
    procedure lvContactsChange(Sender: TObject);
    procedure lvContactsDblClick(Sender: TObject);
    procedure chkMultiClick(Sender: TObject);
    procedure btnAddClick(Sender: TObject);
    procedure btnRenameClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
  private
    FCount: Integer;
  end;

var
  frmList: TfrmList;

implementation

{$R *.dfm}

procedure TfrmList.FormCreate(Sender: TObject);
begin
  // éléments ajoutés par code, en plus de ceux du DFM
  lvContacts.Items.Add('Emma Moreau', 'emma.moreau@exemple.fr', 'Contact');
  tvFolders.Items[1].AddChild('Vacances', 'Pictures');
  lblInfo.Caption := Format('%d contacts', [lvContacts.Items.Count]);
end;

procedure TfrmList.tvFoldersChange(Sender: TObject; Node: TWUITreeNode);
begin
  if Node <> nil then
    lblInfo.Caption := Format('Dossier : %s (niveau %d)', [Node.Caption, Node.Level]);
end;

procedure TfrmList.tvFoldersItemClick(Sender: TObject; Node: TWUITreeNode);
begin
  if Node.HasChildren then
    Node.Expanded := not Node.Expanded;
end;

procedure TfrmList.lvContactsChange(Sender: TObject);
begin
  if lvContacts.Checkboxes then
    lblInfo.Caption := Format('%d contact(s) coché(s)', [lvContacts.SelCount])
  else if lvContacts.Selected <> nil then
    lblInfo.Caption := 'Contact : ' + lvContacts.Selected.Caption;
end;

procedure TfrmList.lvContactsDblClick(Sender: TObject);
begin
  if lvContacts.Selected <> nil then
    ShowMessage(lvContacts.Selected.Caption + sLineBreak + lvContacts.Selected.Description);
end;

procedure TfrmList.chkMultiClick(Sender: TObject);
begin
  lvContacts.Checkboxes := chkMulti.Checked;
end;

procedure TfrmList.btnAddClick(Sender: TObject);
begin
  Inc(FCount);
  var Item := lvContacts.Items.Add('Nouveau contact ' + IntToStr(FCount),
    Format('contact%d@exemple.fr', [FCount]), 'AddFriend');
  lvContacts.Selected := Item;
  lvContacts.ScrollIntoView(Item);
  // et un sous-dossier dans le dossier sélectionné
  if tvFolders.Selected <> nil then
    tvFolders.Selected := tvFolders.Selected.AddChild('Dossier ' + IntToStr(FCount), 'Folder');
end;

procedure TfrmList.btnRenameClick(Sender: TObject);
begin
  if lvContacts.Selected <> nil then
    lvContacts.Selected.Caption := UpperCase(lvContacts.Selected.Caption);
  if tvFolders.Selected <> nil then
    tvFolders.Selected.Caption := tvFolders.Selected.Caption + ' *';
end;

procedure TfrmList.btnDeleteClick(Sender: TObject);
begin
  if lvContacts.Selected <> nil then
    lvContacts.Selected.Free;
  if (tvFolders.Selected <> nil) and (tvFolders.Selected.Level > 0) then
    tvFolders.Selected.Free;
end;

end.
