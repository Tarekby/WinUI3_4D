unit DialogMain;

interface

uses
  System.SysUtils, System.StrUtils, System.Classes, System.UITypes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.App;

type
  TfrmDialogs = class(TWinUIForm)
    lblTitle: TWUILabel;
    btnMessage: TWUIButton;
    btnConfirm: TWUIButton;
    btnError: TWUIButton;
    btnInput: TWUIButton;
    btnModal: TWUIButton;
    btnDialog: TWUIButton;
    tsDark: TWUIToggleSwitch;
    lblResult: TWUILabel;
    procedure btnMessageClick(Sender: TObject);
    procedure btnConfirmClick(Sender: TObject);
    procedure btnErrorClick(Sender: TObject);
    procedure btnInputClick(Sender: TObject);
    procedure btnModalClick(Sender: TObject);
    procedure btnDialogClick(Sender: TObject);
    procedure tsDarkClick(Sender: TObject);
  end;

var
  frmDialogs: TfrmDialogs;

implementation

{$R *.dfm}

uses
  ContactEdit, AddressDialog;

procedure TfrmDialogs.btnMessageClick(Sender: TObject);
begin
  ShowMessage('Bonjour depuis un ContentDialog WinUI 3 !');
  lblResult.Caption := 'ShowMessage terminé';
end;

procedure TfrmDialogs.btnConfirmClick(Sender: TObject);
begin
  case MessageDlg('Enregistrer les modifications avant de quitter ?', mtConfirmation,
    [mbYes, mbNo, mbCancel]) of
    mrYes: lblResult.Caption := 'Réponse : Oui';
    mrNo: lblResult.Caption := 'Réponse : Non';
  else
    lblResult.Caption := 'Réponse : Annuler';
  end;
end;

procedure TfrmDialogs.btnErrorClick(Sender: TObject);
begin
  if MessageDlg('Le fichier est introuvable.'#13#10'Réessayer ?', mtError, [mbRetry, mbCancel]) = mrRetry then
    lblResult.Caption := 'Réponse : Réessayer'
  else
    lblResult.Caption := 'Réponse : Annuler';
end;

procedure TfrmDialogs.btnInputClick(Sender: TObject);
var
  S: string;
begin
  S := 'Ada';
  if InputQuery('Identification', 'Votre prénom', S) then
    lblResult.Caption := 'Bonjour ' + S
  else
    lblResult.Caption := 'Saisie annulée';
end;

procedure TfrmDialogs.btnModalClick(Sender: TObject);
var
  F: TfrmContact;
begin
  F := TfrmContact.Create(nil);
  try
    F.edtName.Text := 'Grace Hopper';
    if F.ShowModal = mrOk then
      lblResult.Caption := 'Contact : ' + F.edtName.Text + ' <' + F.edtMail.Text + '>'
    else
      lblResult.Caption := 'Fiche contact annulée';
  finally
    F.Free;
  end;
end;

// Boîte de dialogue conçue au designer : ContentDialog natif
procedure TfrmDialogs.btnDialogClick(Sender: TObject);
var
  D: TfrmAddress;
begin
  D := TfrmAddress.Create(nil);
  try
    if D.ShowModal = mrOk then
      lblResult.Caption := Format('Adresse : %s, %s %s%s', [D.edtStreet.Text, D.edtZip.Text, D.cbCity.Text,
        IfThen(D.chkMain.Checked, ' (principale)', '')])
    else
      lblResult.Caption := 'Adresse annulée';
  finally
    D.Free;
  end;
end;

procedure TfrmDialogs.tsDarkClick(Sender: TObject);
begin
  if tsDark.Checked then
    Theme := wtDark
  else
    Theme := wtLight;
end;

end.
