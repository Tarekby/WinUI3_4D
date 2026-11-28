unit BridgeMain;

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.IOUtils, Vcl.Graphics, Vcl.Controls,
  Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Themes,
  WinUI.Controls, WinUI.Inputs, WinUI.Extras, WinUI.Host, WinUI.StyleManager, WinUI.VclStyles;

type
  TfrmBridge = class(TForm)
    pnlVcl: TPanel;
    lblVcl: TLabel;
    lblStyle: TLabel;
    cbVclStyle: TComboBox;
    edtVcl: TEdit;
    btnVcl: TButton;
    chkVcl: TCheckBox;
    rbOne: TRadioButton;
    rbTwo: TRadioButton;
    lstVcl: TListBox;
    tbVcl: TTrackBar;
    pbVcl: TProgressBar;
    host: TWUIHost;
    lblWinUI: TWUILabel;
    btnNormal: TWUIButton;
    btnAccent: TWUIButton;
    edName: TWUIEdit;
    cbCity: TWUIComboBox;
    chkOption: TWUICheckBox;
    tsWifi: TWUIToggleSwitch;
    sldVolume: TWUISlider;
    lstItems: TWUIListBox;
    ibInfo: TWUIInfoBar;
    StatusBar: TStatusBar;
    procedure FormCreate(Sender: TObject);
    procedure cbVclStyleChange(Sender: TObject);
  private
    procedure ShowState;
  end;

var
  frmBridge: TfrmBridge;

implementation

{$R *.dfm}

procedure TfrmBridge.FormCreate(Sender: TObject);
begin
  // styles VCL de RAD Studio
  var Dir := GetEnvironmentVariable('BDS');
  if Dir = '' then
    Dir := 'C:\Program Files (x86)\Embarcadero\Studio\37.0';
  Dir := TPath.Combine(Dir, 'Redist\styles\vcl');
  if TDirectory.Exists(Dir) then
    for var F in TDirectory.GetFiles(Dir, '*.vsf') do
      try
        if TStyleManager.IsValidStyle(F) then
          TStyleManager.LoadFromFile(F);
      except
        // style déjà chargé ou refusé
      end;
  var Names := TStringList.Create;
  try
    for var N in TStyleManager.StyleNames do
      Names.Add(N);
    Names.Sort;
    cbVclStyle.Items.Assign(Names);
  finally
    Names.Free;
  end;
  // style VCL de départ en paramètre (ex. VclStyleBridge "Windows10 Dark")
  if (ParamCount > 0) and (cbVclStyle.Items.IndexOf(ParamStr(1)) >= 0) then
    TStyleManager.TrySetStyle(ParamStr(1));
  cbVclStyle.ItemIndex := cbVclStyle.Items.IndexOf(TStyleManager.ActiveStyle.Name);
  // la zone WinUI suit le style VCL (style WinUI accordé et thème clair / sombre)
  TWUIVclStyleBridge.Follow := True;
  ShowState;
end;

procedure TfrmBridge.cbVclStyleChange(Sender: TObject);
begin
  if cbVclStyle.ItemIndex < 0 then
    Exit;
  // le pont reçoit CM_CUSTOMSTYLECHANGED et accorde la zone WinUI
  TStyleManager.TrySetStyle(cbVclStyle.Items[cbVclStyle.ItemIndex]);
  ShowState;
end;

procedure TfrmBridge.ShowState;
begin
  var Theme := 'clair';
  if TWUIVclStyleBridge.IsSystem then
    Theme := 'celui de Windows'
  else if TWUIVclStyleBridge.IsDark then
    Theme := 'sombre';
  StatusBar.SimpleText := Format('Style VCL : %s    Style WinUI : %s    Thème : %s',
    [TStyleManager.ActiveStyle.Name, TWUIStyleManager.ActiveStyleName, Theme]);
end;

end.
