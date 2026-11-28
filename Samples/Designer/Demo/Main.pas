unit Main;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.App;

type
  TfrmMain = class(TWinUIForm)
    lblTitle: TWUILabel;
    InfoBar1: TWUIInfoBar;
    pnlForm: TWUIPanel;
    edtNom: TWUIEdit;
    edtPassword: TWUIPasswordEdit;
    cbPays: TWUIComboBox;
    chkNews: TWUICheckBox;
    tsDark: TWUIToggleSwitch;
    sldVolume: TWUISlider;
    pbVolume: TWUIProgressBar;
    lstLog: TWUIListBox;
    btnOK: TWUIButton;
    btnAjouter: TWUIButton;
    procedure FormCreate(Sender: TObject);
    procedure btnOKClick(Sender: TObject);
    procedure btnAjouterClick(Sender: TObject);
    procedure edtNomChange(Sender: TObject);
    procedure tsDarkClick(Sender: TObject);
    procedure sldVolumeChange(Sender: TObject);
    procedure cbPaysChange(Sender: TObject);
    procedure chkNewsClick(Sender: TObject);
  private
    FCount: Integer;
    procedure Log(const S: string);
  end;

var
  frmMain: TfrmMain;

implementation

{$R *.dfm}

procedure TfrmMain.FormCreate(Sender: TObject);
begin
  // Comme en VCL : les propriétés réglées dans OnCreate se retrouvent dans l'UI WinUI
  lblTitle.Caption := 'Bonjour depuis Delphi + WinUI 3';
end;

procedure TfrmMain.Log(const S: string);
begin
  lstLog.Items.Insert(0, FormatDateTime('hh:nn:ss', Now) + '  ' + S);
end;

procedure TfrmMain.btnOKClick(Sender: TObject);
begin
  InfoBar1.Severity := isSuccess;
  InfoBar1.Title := 'Enregistré';
  InfoBar1.Message := Format('%s (%s), volume %d', [edtNom.Text, cbPays.Text, sldVolume.Position]);
  InfoBar1.Visible := True;
  Log('OK cliqué');
end;

procedure TfrmMain.btnAjouterClick(Sender: TObject);
var
  B: TWUIButton;
begin
  // Création dynamique d'un contrôle pendant l'exécution
  Inc(FCount);
  B := TWUIButton.Create(Self);
  B.Caption := 'Dynamique ' + IntToStr(FCount);
  B.SetBounds(16 + (FCount - 1) * 130 mod 520, 300, 120, 32);
  B.OnClick := btnOKClick;
  B.Parent := pnlForm;
  Log('Bouton créé : ' + B.Caption);
end;

procedure TfrmMain.edtNomChange(Sender: TObject);
begin
  btnOK.Enabled := edtNom.Text <> '';
end;

procedure TfrmMain.tsDarkClick(Sender: TObject);
begin
  if tsDark.Checked then
    Theme := wtDark
  else
    Theme := wtLight;
  Log('Thème : ' + BoolToStr(tsDark.Checked, True));
end;

procedure TfrmMain.sldVolumeChange(Sender: TObject);
begin
  pbVolume.Position := sldVolume.Position;
end;

procedure TfrmMain.cbPaysChange(Sender: TObject);
begin
  Log('Pays : ' + cbPays.Text);
end;

procedure TfrmMain.chkNewsClick(Sender: TObject);
begin
  Log('Newsletter : ' + BoolToStr(chkNews.Checked, True));
end;

end.
