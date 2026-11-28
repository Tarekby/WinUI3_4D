unit AIMain;

interface

uses
  System.SysUtils, System.StrUtils, System.Classes, System.IOUtils, System.Types, Vcl.Graphics, Vcl.Controls,
  WinUI.Forms, WinUI.Controls, WinUI.Extras, WinUI.Tabs, WinUI.Pickers, WinUI.Inputs, WinUI.AI;

type
  TfrmAI = class(TWinUIForm)
    pgMain: TWUIPageControl;
    tabOcr: TWUITabSheet;
    tabText: TWUITabSheet;
    tabImage: TWUITabSheet;
    btnOpen: TWUIButton;
    btnSample: TWUIButton;
    imgOcr: TWUIImage;
    memOcr: TWUIMemo;
    ibOcr: TWUIInfoBar;
    memInput: TWUIMemo;
    btnSummarize: TWUIButton;
    btnRewrite: TWUIButton;
    memOutput: TWUIMemo;
    ibText: TWUIInfoBar;
    btnDescribe: TWUIButton;
    imgDescribe: TWUIImage;
    memDescription: TWUIMemo;
    ibImage: TWUIInfoBar;
    odImage: TWUIFileOpenPicker;
    ocr: TWUITextRecognizer;
    lm: TWUILanguageModel;
    describer: TWUIImageDescriber;
    procedure FormShow(Sender: TObject);
    procedure btnOpenClick(Sender: TObject);
    procedure btnSampleClick(Sender: TObject);
    procedure btnSummarizeClick(Sender: TObject);
    procedure btnRewriteClick(Sender: TObject);
    procedure btnDescribeClick(Sender: TObject);
  private
    FImageFile: string;
    procedure Recognize(const AFile: string);
    procedure ShowState(AInfo: TWUIInfoBar; AState: TWUIAIState; const AFeature: string);
  end;

var
  frmAI: TfrmAI;

implementation

{$R *.dfm}

procedure TfrmAI.ShowState(AInfo: TWUIInfoBar; AState: TWUIAIState; const AFeature: string);
begin
  AInfo.Title := AFeature;
  AInfo.Message := WUIAIStateText(AState);
  if AState = aisReady then
    AInfo.Severity := isSuccess
  else if AState = aisNotReady then
    AInfo.Severity := isInformational
  else
    AInfo.Severity := isWarning;
end;

procedure TfrmAI.FormShow(Sender: TObject);
begin
  // état des fonctions : ce qui marche sur ce PC est dit tout de suite
  ShowState(ibText, lm.State, 'Phi Silica');
  btnSummarize.Enabled := lm.State in [aisReady, aisNotReady];
  btnRewrite.Enabled := btnSummarize.Enabled;
  ShowState(ibImage, describer.State, 'Description d''image');
  btnDescribe.Enabled := describer.State in [aisReady, aisNotReady];
  ibOcr.Title := 'OCR';
  ibOcr.Message := 'Moteur : ' + IfThen(ocr.AIState = aisReady, 'Windows AI (NPU)',
    'OCR classique de Windows (langues : ' + string.Join(', ', TWUITextRecognizer.ClassicLanguages) + ')');
  ibOcr.Severity := isInformational;
end;

procedure TfrmAI.Recognize(const AFile: string);
begin
  imgOcr.Source := AFile;
  try
    var R := ocr.RecognizeFile(AFile);
    memOcr.Text := R.Text;
    ibOcr.Message := Format('%d ligne(s) reconnue(s) par %s', [Length(R.Lines), R.Engine]);
    ibOcr.Severity := isSuccess;
  except
    on E: Exception do
    begin
      ibOcr.Message := E.Message;
      ibOcr.Severity := isError;
    end;
  end;
end;

procedure TfrmAI.btnOpenClick(Sender: TObject);
begin
  if odImage.PickSingleFile then
  begin
    FImageFile := odImage.Path;
    Recognize(FImageFile);
    imgDescribe.Source := FImageFile;
  end;
end;

procedure TfrmAI.btnSampleClick(Sender: TObject);
begin
  // image d'exemple : un texte dessiné, enregistré en PNG
  var B := TBitmap.Create;
  try
    B.SetSize(900, 300);
    B.Canvas.Brush.Color := clWhite;
    B.Canvas.FillRect(Rect(0, 0, B.Width, B.Height));
    B.Canvas.Font.Name := 'Georgia';
    B.Canvas.Font.Height := -44;
    B.Canvas.TextOut(30, 30, 'Facture n' + #176 + ' 2026-1142');
    B.Canvas.Font.Name := 'Segoe UI';
    B.Canvas.Font.Height := -32;
    B.Canvas.TextOut(30, 120, 'Montant : 1 250,00 EUR');
    B.Canvas.TextOut(30, 180, 'Échéance : 31 décembre 2026');
    FImageFile := TPath.Combine(TPath.GetTempPath, 'WinUIAIDemo.png');
    var P := TWICImage.Create;
    try
      P.Assign(B);
      P.ImageFormat := wifPng;
      P.SaveToFile(FImageFile);
    finally
      P.Free;
    end;
  finally
    B.Free;
  end;
  Recognize(FImageFile);
  imgDescribe.Source := FImageFile;
end;

procedure TfrmAI.btnSummarizeClick(Sender: TObject);
begin
  try
    memOutput.Text := lm.Summarize(memInput.Text);
  except
    on E: Exception do
      ShowState(ibText, lm.State, E.Message);
  end;
end;

procedure TfrmAI.btnRewriteClick(Sender: TObject);
begin
  try
    memOutput.Text := lm.Rewrite(memInput.Text);
  except
    on E: Exception do
      ShowState(ibText, lm.State, E.Message);
  end;
end;

procedure TfrmAI.btnDescribeClick(Sender: TObject);
begin
  if FImageFile = '' then
    Exit;
  try
    memDescription.Text := describer.DescribeFile(FImageFile);
  except
    on E: Exception do
      ShowState(ibImage, describer.State, E.Message);
  end;
end;

end.
