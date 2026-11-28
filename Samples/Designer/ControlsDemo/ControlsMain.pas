unit ControlsMain;

interface

uses
  System.SysUtils, System.Classes, System.DateUtils, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.App;

type
  TfrmControls = class(TWinUIForm)
    lblTitle: TWUILabel;
    pnlForm: TWUIPanel;
    dtBirth: TWUIDatePicker;
    nbQty: TWUINumberBox;
    nbPrice: TWUINumberBox;
    lblAge: TWUILabel;
    lblTotal: TWUILabel;
    ring: TWUIProgressRing;
    btnBusy: TWUIButton;
    lnkDoc: TWUIHyperlink;
    pnlBottom: TWUIPanel;
    btnClose: TWUIButton;
    procedure FormCreate(Sender: TObject);
    procedure dtBirthChange(Sender: TObject);
    procedure AmountChange(Sender: TObject);
    procedure btnBusyClick(Sender: TObject);
    procedure btnCloseClick(Sender: TObject);
  end;

var
  frmControls: TfrmControls;

implementation

{$R *.dfm}

procedure TfrmControls.FormCreate(Sender: TObject);
begin
  dtBirth.Date := EncodeDate(1990, 6, 15);
  dtBirthChange(nil);
  AmountChange(nil);
end;

procedure TfrmControls.dtBirthChange(Sender: TObject);
begin
  if dtBirth.IsEmpty then
    lblAge.Caption := 'Aucune date choisie'
  else
    lblAge.Caption := Format('Né(e) le %s : %d ans', [DateToStr(dtBirth.Date),
      YearsBetween(Date, dtBirth.Date)]);
end;

procedure TfrmControls.AmountChange(Sender: TObject);
begin
  lblTotal.Caption := Format('Total : %d × %.2f € = %.2f €',
    [Round(nbQty.Value), nbPrice.Value, Round(nbQty.Value) * nbPrice.Value]);
end;

procedure TfrmControls.btnBusyClick(Sender: TObject);
begin
  ring.Active := not ring.Active;
  if ring.Active then
    btnBusy.Caption := 'Arrêter'
  else
    btnBusy.Caption := 'Démarrer';
end;

procedure TfrmControls.btnCloseClick(Sender: TObject);
begin
  Close;
end;

end.
