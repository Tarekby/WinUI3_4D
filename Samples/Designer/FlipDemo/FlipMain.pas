unit FlipMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Extras, WinUI.Layout,
  WinUI.Paging, WinUI.App;

type
  TfrmFlip = class(TWinUIForm)
    lblTitle: TWUILabel;
    fvTour: TWUIFlipView;
    pgWelcome: TWUIFlipViewPage;
    lblWelcome: TWUILabel;
    lblWelcomeText: TWUILabel;
    btnStart: TWUIButton;
    pgOptions: TWUIFlipViewPage;
    lblOptions: TWUILabel;
    tsDark: TWUIToggleSwitch;
    chkNews: TWUICheckBox;
    ppTour: TWUIPipsPager;
    btnPrev: TWUIButton;
    btnNext: TWUIButton;
    lblState: TWUILabel;
    ppVertical: TWUIPipsPager;
    procedure fvTourChange(Sender: TObject);
    procedure btnStartClick(Sender: TObject);
    procedure btnPrevClick(Sender: TObject);
    procedure btnNextClick(Sender: TObject);
    procedure FormCreate(Sender: TObject);
  end;

var
  frmFlip: TfrmFlip;

implementation

{$R *.dfm}

procedure TfrmFlip.FormCreate(Sender: TObject);
begin
  fvTourChange(nil);
end;

procedure TfrmFlip.fvTourChange(Sender: TObject);
begin
  lblState.Caption := Format('Élément %d / %d', [fvTour.SelectedIndex + 1, fvTour.ItemCount]);
end;

procedure TfrmFlip.btnStartClick(Sender: TObject);
begin
  fvTour.SelectNext;
end;

procedure TfrmFlip.btnPrevClick(Sender: TObject);
begin
  fvTour.SelectPrevious;
end;

procedure TfrmFlip.btnNextClick(Sender: TObject);
begin
  fvTour.SelectNext;
end;

end.
