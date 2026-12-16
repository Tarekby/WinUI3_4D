unit SignupMain;

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.App, WinUI.Ext.ExtraControls;

type
  TfrmSignup = class(TWinUIForm)
    lblTitle: TWUILabel;
    psOrder: TWUIProgressSteps;
    btnPrevious: TWUIButton;
    btnNext: TWUIButton;
    chkError: TWUICheckBox;
    cbCode: TWUICodeBox;
    pwNew: TWUIPasswordStrength;
    hbDelete: TWUIHoldButton;
    psAccount: TWUIProgressSteps;
    lblStatus: TWUILabel;
    procedure FormCreate(Sender: TObject);
    procedure btnPreviousClick(Sender: TObject);
    procedure btnNextClick(Sender: TObject);
    procedure chkErrorClick(Sender: TObject);
    procedure psOrderChange(Sender: TObject);
    procedure cbCodeComplete(Sender: TObject);
    procedure pwNewChange(Sender: TObject);
    procedure hbDeleteConfirm(Sender: TObject);
  private
    procedure ShowState(const AWhat: string);
  end;

var
  frmSignup: TfrmSignup;

implementation

{$R *.dfm}

procedure TfrmSignup.FormCreate(Sender: TObject);
begin
  ShowState('Ready');
end;

procedure TfrmSignup.ShowState(const AWhat: string);
begin
  lblStatus.Caption := Format('%s  |  step: %d of %d  |  code: "%s"  |  password strength: %d/4',
    [AWhat, psOrder.CurrentStep + 1, psOrder.Steps.Count, cbCode.Value, pwNew.Score]);
end;

procedure TfrmSignup.btnPreviousClick(Sender: TObject);
begin
  psOrder.Previous;
end;

procedure TfrmSignup.btnNextClick(Sender: TObject);
begin
  psOrder.Next;
end;

procedure TfrmSignup.chkErrorClick(Sender: TObject);
begin
  psOrder.HasError := chkError.Checked;
end;

procedure TfrmSignup.psOrderChange(Sender: TObject);
begin
  ShowState('OnChange psOrder');
end;

procedure TfrmSignup.cbCodeComplete(Sender: TObject);
begin
  ShowState('OnComplete');
end;

procedure TfrmSignup.pwNewChange(Sender: TObject);
begin
  ShowState('OnChange ' + pwNew.StrengthText);
end;

procedure TfrmSignup.hbDeleteConfirm(Sender: TObject);
begin
  ShowState('OnConfirm at ' + TimeToStr(Time));
end;

end.
