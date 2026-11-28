unit BindMain;

interface

uses
  System.SysUtils, System.Classes, System.Rtti, System.Bindings.Outputs, Vcl.Controls,
  Data.DB, Data.Bind.EngExt, Vcl.Bind.DBEngExt, Data.Bind.Components, Data.Bind.DBScope,
  Vcl.Bind.Editors,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Comp.DataSet, FireDAC.Comp.Client,
  WinUI.Forms, WinUI.Controls, WinUI.Lists, WinUI.Bind, WinUI.App;

type
  TfrmBind = class(TWinUIForm)
    lvContacts: TWUIListView;
    pnlDetail: TWUIPanel;
    edtName: TWUIEdit;
    edtEmail: TWUIEdit;
    nbAge: TWUINumberBox;
    dtBirth: TWUIDatePicker;
    chkActive: TWUICheckBox;
    pnlBottom: TWUIPanel;
    lblState: TWUILabel;
    btnNew: TWUIButton;
    btnPost: TWUIButton;
    btnDelete: TWUIButton;
    mtContacts: TFDMemTable;
    BindSourceDB1: TBindSourceDB;
    BindingsList1: TBindingsList;
    LinkListControlToField1: TLinkListControlToField;
    LinkControlToField1: TLinkControlToField;
    LinkControlToField2: TLinkControlToField;
    LinkControlToField3: TLinkControlToField;
    LinkControlToField4: TLinkControlToField;
    LinkControlToField5: TLinkControlToField;
    lv1: TWUIListView;
    LinkListControlToField2: TLinkListControlToField;
    mtPays: TFDMemTable;
    BindSourcePays: TBindSourceDB;
    cbPays: TWUIComboBox;
    LinkFillControlToField1: TLinkFillControlToField;
    procedure FormCreate(Sender: TObject);
    procedure mtContactsStateChange(DataSet: TDataSet);
    procedure btnNewClick(Sender: TObject);
    procedure btnPostClick(Sender: TObject);
    procedure btnDeleteClick(Sender: TObject);
  end;

var
  frmBind: TfrmBind;

implementation

{$R *.dfm}

procedure TfrmBind.FormCreate(Sender: TObject);

  procedure Add(const AName, AMail: string; AAge: Integer; ABirth: TDate; AActive: Boolean;
    const ACountry: string);
  begin
    mtContacts.AppendRecord([AName, AMail, AAge, ABirth, AActive, ACountry]);
  end;

begin
  // Table de référence du lookup (cbPays) : ouverte avant les contacts
  mtPays.CreateDataSet;
  mtPays.AppendRecord(['FR', 'France']);
  mtPays.AppendRecord(['BE', 'Belgique']);
  mtPays.AppendRecord(['CH', 'Suisse']);
  mtPays.AppendRecord(['CA', 'Canada']);
  mtPays.First;

  mtContacts.CreateDataSet;
  for var I := 0 to 100 do
  begin
  Add('Alice Martin'+I.tostring, 'alice.martin@exemple.fr', 34, EncodeDate(1992, 3, 14), True, 'FR');
  Add('Bruno Petit'+I.tostring, 'bruno.petit@exemple.fr', 41, EncodeDate(1985, 7, 2), False, 'BE');
  Add('Chloé Durand'+I.tostring, 'chloe.durand@exemple.fr', 28, EncodeDate(1998, 11, 23), True, 'CH');
  Add('David Leroy'+I.tostring, 'david.leroy@exemple.fr', 52, EncodeDate(1974, 1, 9), True, 'CA');
  end;
  mtContacts.First;
  // Lookup : comme en VCL, un TLinkFillControlToField ne se remplit que si ses
  // tables sont ouvertes quand il s'active ; elles le sont ici après le
  // chargement de la fiche, on réactive donc le lien.
  LinkFillControlToField1.Active := False;
  LinkFillControlToField1.Active := True;
end;

procedure TfrmBind.mtContactsStateChange(DataSet: TDataSet);
var
  S: string;
begin
  case mtContacts.State of
    dsEdit:   S := 'modification';
    dsInsert: S := 'ajout';
  else
    S := 'consultation';
  end;
  lblState.Caption := Format('Fiche %d/%d - %s', [mtContacts.RecNo, mtContacts.RecordCount, S]);
end;

procedure TfrmBind.btnNewClick(Sender: TObject);
begin
  mtContacts.Append;
  mtContacts.FieldByName('Nom').AsString := 'Nouveau contact';
  mtContacts.FieldByName('Actif').AsBoolean := True;
end;

procedure TfrmBind.btnPostClick(Sender: TObject);
begin
  if mtContacts.State in dsEditModes then
    mtContacts.Post;
end;

procedure TfrmBind.btnDeleteClick(Sender: TObject);
begin
  if not mtContacts.IsEmpty then
    mtContacts.Delete;
end;

end.
