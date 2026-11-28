unit TabMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Tabs, WinUI.App;

type
  TfrmTabs = class(TWinUIForm)
    pgcMain: TWUIPageControl;
    tabGeneral: TWUITabSheet;
    edtName: TWUIEdit;
    chkStartup: TWUICheckBox;
    chkLock: TWUICheckBox;
    tabLook: TWUITabSheet;
    tglDark: TWUIToggleSwitch;
    sldSize: TWUISlider;
    tabAdvanced: TWUITabSheet;
    infAdvanced: TWUIInfoBar;
    btnAddTab: TWUIButton;
    btnRemoveTab: TWUIButton;
    pnlBottom: TWUIPanel;
    lblStatus: TWUILabel;
    btnPrev: TWUIButton;
    btnNext: TWUIButton;
    procedure FormCreate(Sender: TObject);
    procedure pgcMainChange(Sender: TObject);
    procedure pgcMainChanging(Sender: TObject; var AllowChange: Boolean);
    procedure tglDarkClick(Sender: TObject);
    procedure btnAddTabClick(Sender: TObject);
    procedure btnRemoveTabClick(Sender: TObject);
    procedure btnPrevClick(Sender: TObject);
    procedure btnNextClick(Sender: TObject);
  private
    FAdded: Integer;
    procedure UpdateStatus;
  end;

var
  frmTabs: TfrmTabs;

implementation

{$R *.dfm}

procedure TfrmTabs.FormCreate(Sender: TObject);
begin
  UpdateStatus;
end;

procedure TfrmTabs.UpdateStatus;
begin
  if pgcMain.ActivePage <> nil then
    lblStatus.Caption := Format('Onglet %d/%d : %s',
      [pgcMain.ActivePageIndex + 1, pgcMain.PageCount, pgcMain.ActivePage.Caption])
  else
    lblStatus.Caption := 'Aucun onglet';
end;

procedure TfrmTabs.pgcMainChange(Sender: TObject);
begin
  UpdateStatus;
end;

procedure TfrmTabs.pgcMainChanging(Sender: TObject; var AllowChange: Boolean);
begin
  AllowChange := not chkLock.Checked;
  if not AllowChange then
    lblStatus.Caption := 'Changement d''onglet bloqué';
end;

procedure TfrmTabs.tglDarkClick(Sender: TObject);
begin
  if tglDark.Checked then
    Theme := wtDark
  else
    Theme := wtLight;
end;

// Onglet créé par code, fenêtre affichée : comme avec un TTabSheet VCL
procedure TfrmTabs.btnAddTabClick(Sender: TObject);
var
  Sheet: TWUITabSheet;
  Lbl: TWUILabel;
begin
  Inc(FAdded);
  Sheet := TWUITabSheet.Create(Self);
  Sheet.Caption := 'Nouveau ' + IntToStr(FAdded);
  Sheet.Icon := 'Document';
  Sheet.PageControl := pgcMain;
  Lbl := TWUILabel.Create(Self);
  Lbl.SetBounds(16, 16, 400, 40);
  Lbl.TextStyle := tsSubtitle;
  Lbl.Caption := 'Onglet ajouté par code n° ' + IntToStr(FAdded);
  Lbl.Parent := Sheet;
  pgcMain.ActivePage := Sheet;
  UpdateStatus;
end;

procedure TfrmTabs.btnRemoveTabClick(Sender: TObject);
begin
  if pgcMain.PageCount > 3 then
  begin
    pgcMain.Pages[pgcMain.PageCount - 1].Free;
    UpdateStatus;
  end;
end;

procedure TfrmTabs.btnPrevClick(Sender: TObject);
begin
  pgcMain.SelectNextPage(False);
  UpdateStatus;
end;

procedure TfrmTabs.btnNextClick(Sender: TObject);
begin
  pgcMain.SelectNextPage(True);
  UpdateStatus;
end;

end.
