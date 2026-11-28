unit HostMain;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Graphics, Vcl.Controls, Vcl.Forms,
  Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, System.StrUtils,
  WinUI.Controls, WinUI.Inputs, WinUI.Extras, WinUI.Host;

type
  TfrmHost = class(TForm)
    pnlVcl: TPanel;
    lblVcl: TLabel;
    chkEnable: TCheckBox;
    edtVcl: TEdit;
    btnVcl: TButton;
    memLog: TMemo;
    splitter: TSplitter;
    host: TWUIHost;
    lblTitle: TWUILabel;
    edtName: TWUIEdit;
    tsNotify: TWUIToggleSwitch;
    cbCountry: TWUIComboBox;
    rtNote: TWUIRating;
    btnSend: TWUIButton;
    StatusBar: TStatusBar;
    procedure FormCreate(Sender: TObject);
    procedure chkEnableClick(Sender: TObject);
    procedure btnVclClick(Sender: TObject);
    procedure btnSendClick(Sender: TObject);
    procedure edtNameChange(Sender: TObject);
    procedure tsNotifyClick(Sender: TObject);
    procedure rtNoteChange(Sender: TObject);
  private
    procedure Log(const S: string);
  end;

var
  frmHost: TfrmHost;

implementation

{$R *.dfm}

procedure TfrmHost.Log(const S: string);
begin
  memLog.Lines.Add(FormatDateTime('hh:nn:ss  ', Now) + S);
end;

procedure TfrmHost.FormCreate(Sender: TObject);
begin
  Log('Fiche VCL avec une zone WinUI 3 (TWUIHost)');
end;

// VCL -> WinUI
procedure TfrmHost.chkEnableClick(Sender: TObject);
begin
  btnSend.Enabled := chkEnable.Checked;
  Log('Bouton WinUI ' + IfThen(chkEnable.Checked, 'activé', 'désactivé') + ' depuis la VCL');
end;

procedure TfrmHost.btnVclClick(Sender: TObject);
begin
  edtName.Text := edtVcl.Text;
  Log('Texte copié de la VCL vers WinUI : ' + edtVcl.Text);
end;

// WinUI -> VCL
procedure TfrmHost.btnSendClick(Sender: TObject);
begin
  Log(Format('Envoyé depuis WinUI : %s, %s, note %g', [edtName.Text, cbCountry.Text, rtNote.Value]));
end;

procedure TfrmHost.edtNameChange(Sender: TObject);
begin
  StatusBar.SimpleText := 'Nom (WinUI) : ' + edtName.Text;
end;

procedure TfrmHost.tsNotifyClick(Sender: TObject);
begin
  Log('Notifications : ' + IfThen(tsNotify.Checked, 'oui', 'non'));
end;

procedure TfrmHost.rtNoteChange(Sender: TObject);
begin
  Log(Format('Note : %g', [rtNote.Value]));
end;

end.