unit CustomerPage;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Variants, Vcl.Controls,
  WinUI.Controls, WinUI.Pages;

type
  TCustomerPage = class(TWinUIPage)
    lblName: TWUILabel;
    lblParam: TWUILabel;
    edtNote: TWUIEdit;
    chkDirty: TWUICheckBox;
    ibBlocked: TWUIInfoBar;
    btnBack: TWUIButton;
    procedure WinUIPageNavigatedTo(Sender: TObject; const Parameter: Variant; Mode: TWUINavigationMode);
    procedure WinUIPageNavigatingFrom(Sender: TObject; Mode: TWUINavigationMode; var Cancel: Boolean);
    procedure btnBackClick(Sender: TObject);
  end;

implementation

{$R *.dfm}

const
  ModeNames: array[TWUINavigationMode] of string = ('nouvelle', 'retour', 'suivant', 'actualisation');

procedure TCustomerPage.WinUIPageNavigatedTo(Sender: TObject; const Parameter: Variant;
  Mode: TWUINavigationMode);
begin
  lblName.Caption := VarToStr(Parameter);
  lblParam.Caption := Format('Paramètre reçu : « %s » (navigation %s)', [VarToStr(Parameter), ModeNames[Mode]]);
  ibBlocked.Visible := False;
end;

// Saisie non enregistrée : la navigation est refusée (Retour, volet, code)
procedure TCustomerPage.WinUIPageNavigatingFrom(Sender: TObject; Mode: TWUINavigationMode;
  var Cancel: Boolean);
begin
  Cancel := chkDirty.Checked;
  ibBlocked.Visible := Cancel;
end;

procedure TCustomerPage.btnBackClick(Sender: TObject);
begin
  GoBack;
end;

initialization
  // nom connu de TWUIFrame.StartPage et de TWUINavItem.PageClass
  RegisterClass(TCustomerPage);

end.
