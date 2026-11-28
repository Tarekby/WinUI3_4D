unit ExtrasMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Extras, WinUI.App;

type
  TfrmExtras = class(TWinUIForm)
    pnlLeft: TWUIPanel;
    lblTitle: TWUILabel;
    bcPath: TWUIBreadcrumbBar;
    expDelivery: TWUIExpander;
    rbDelivery: TWUIRadioButtons;
    expTeam: TWUIExpander;
    ppJeanne: TWUIPersonPicture;
    ppGroup: TWUIPersonPicture;
    ppPhoto: TWUIPersonPicture;
    ibMessages: TWUIInfoBadge;
    ibAlert: TWUIInfoBadge;
    ibOnline: TWUIInfoBadge;
    btnMessage: TWUIButton;
    lblLog: TWUILabel;
    pnlRight: TWUIPanel;
    rbStretch: TWUIRadioButtons;
    imgPhoto: TWUIImage;
    procedure bcPathItemClick(Sender: TObject; Index: Integer);
    procedure rbDeliveryChange(Sender: TObject);
    procedure rbStretchChange(Sender: TObject);
    procedure btnMessageClick(Sender: TObject);
    procedure expDeliveryExpand(Sender: TObject);
    procedure expDeliveryCollapse(Sender: TObject);
  private
    procedure Log(const S: string);
  end;

var
  frmExtras: TfrmExtras;

implementation

{$R *.dfm}

procedure TfrmExtras.Log(const S: string);
begin
  lblLog.Caption := S;
end;

// Fil d'Ariane : revenir à un niveau supprime les suivants
procedure TfrmExtras.bcPathItemClick(Sender: TObject; Index: Integer);
begin
  bcPath.Items.BeginUpdate;
  try
    while bcPath.Items.Count > Index + 1 do
      bcPath.Items.Delete(bcPath.Items.Count - 1);
  finally
    bcPath.Items.EndUpdate;
  end;
  Log('Emplacement : ' + bcPath.Items[Index]);
end;

procedure TfrmExtras.rbDeliveryChange(Sender: TObject);
begin
  Log('Livraison : ' + rbDelivery.Text);
end;

procedure TfrmExtras.rbStretchChange(Sender: TObject);
const
  Modes: array[0..3] of TWUIImageStretch = (isUniform, isUniformToFill, isFill, isNone);
begin
  if rbStretch.ItemIndex >= 0 then
    imgPhoto.Stretch := Modes[rbStretch.ItemIndex];
end;

procedure TfrmExtras.btnMessageClick(Sender: TObject);
begin
  ibMessages.Value := ibMessages.Value + 1;
  ppJeanne.BadgeNumber := ibMessages.Value;
  // au-delà de 5 messages, la pastille passe en « critique »
  if ibMessages.Value > 5 then
    ibMessages.Severity := bsCritical;
  Log(Format('%d messages', [ibMessages.Value]));
end;

procedure TfrmExtras.expDeliveryExpand(Sender: TObject);
begin
  Log('Livraison : dépliée');
end;

procedure TfrmExtras.expDeliveryCollapse(Sender: TObject);
begin
  Log('Livraison : repliée');
end;

end.
