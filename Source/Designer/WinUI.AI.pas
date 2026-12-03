{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   IA locale de Windows : texte dans une image (OCR),  }
{   résumé, réécriture, description d'image            }
{                                                       }
{*******************************************************}

unit WinUI.AI;

(*
  Composants non visuels pour les fonctions d'IA locales de Windows : tout s'exécute
  sur le PC, sans service en ligne.

    TWUITextRecognizer  texte d'une image (OCR). Deux moteurs :
                        - Windows AI (Microsoft.Windows.AI.Imaging.TextRecognizer, Windows
                          App SDK 1.8+) : PC Copilot+ (NPU), plus précis ;
                        - OCR classique de Windows (Windows.Media.Ocr) : tout PC Windows 10+,
                          avec les langues OCR installées.
                        Engine = oeAuto : Windows AI s'il est prêt, sinon l'OCR classique.
    TWUILanguageModel   modèle de langage local (Phi Silica) : Summarize, Rewrite.
                        PC Copilot+ seulement.
    TWUIImageDescriber  description d'une image (brève, détaillée, schéma, accessibilité).
                        PC Copilot+ seulement.

  Disponibilité : State renvoie aisReady, aisNotReady (modèle à préparer : EnsureReady),
  aisNotSupported (matériel insuffisant), aisDisabledByUser (désactivé dans Windows) ou
  aisUnavailable (fonction absente de ce Windows : PC non Copilot+, ou Windows App SDK
  trop ancien). StateText donne une explication lisible. Les appels attendent le
  résultat en laissant vivre l'interface (messages traités) ; une fonction indisponible
  lève EWUIAIError avec cette explication.
*)

interface

uses
  System.SysUtils, System.Classes, System.Types, Vcl.Graphics;

type
  EWUIAIError = class(Exception);

  TWUIAIState = (aisReady, aisNotReady, aisNotSupported, aisDisabledByUser, aisUnavailable);

  TWUIOcrEngine = (oeAuto, oeWindowsAI, oeClassic);

  TWUIRecognizedWord = record
    Text: string;
    Bounds: TRectF;        // en pixels de l'image
  end;

  TWUIRecognizedLine = record
    Text: string;
    Bounds: TRectF;
    Words: TArray<TWUIRecognizedWord>;
  end;

  TWUIRecognizedText = record
    Lines: TArray<TWUIRecognizedLine>;
    /// Moteur réellement utilisé : 'Windows AI' ou 'Windows.Media.Ocr'
    Engine: string;
    /// Texte complet, une ligne par ligne reconnue
    function Text: string;
  end;

  TWUITextRecognizer = class(TComponent)
  private
    FEngine: TWUIOcrEngine;
    FLanguage: string;
    function RecognizeAI(ABitmap: TBitmap): TWUIRecognizedText;
    function RecognizeClassic(ABitmap: TBitmap): TWUIRecognizedText;
  public
    /// État du moteur Windows AI (l'OCR classique est toujours présent)
    function AIState: TWUIAIState;
    function Recognize(AGraphic: TGraphic): TWUIRecognizedText;
    /// Image (.png, .jpg, .bmp, .tif, .gif…) : chargée par la VCL (WIC)
    function RecognizeFile(const AFileName: string): TWUIRecognizedText;
    /// Langues de l'OCR classique installées (balises BCP-47 : fr-FR, en-US…)
    class function ClassicLanguages: TArray<string>;
  published
    property Engine: TWUIOcrEngine read FEngine write FEngine default oeAuto;
    /// Langue de l'OCR classique (fr-FR…) ; '' : langues du profil de l'utilisateur
    property Language: string read FLanguage write FLanguage;
  end;

  TWUILanguageModel = class(TComponent)
  private
    FModel: IInterface;
    function Model: IInterface;
    function Run(const AFactoryClass: string; const AFactoryIID: TGUID; AKind: Integer; const AText: string): string;
  public
    function State: TWUIAIState;
    function StateText: string;
    /// Prépare le modèle (téléchargement par Windows si besoin) ; True s'il est prêt
    function EnsureReady: Boolean;
    /// Résumé (points clés) d'un texte ou d'une conversation
    function Summarize(const AText: string): string;
    /// Résumé en un paragraphe
    function SummarizeParagraph(const AText: string): string;
    /// Texte réécrit (plus clair, mieux tourné)
    function Rewrite(const AText: string): string;
  end;

  TWUIImageDescriptionKind = (idkBrief, idkDetailed, idkDiagram, idkAccessible);

  TWUIImageDescriber = class(TComponent)
  private
    FKind: TWUIImageDescriptionKind;
  public
    function State: TWUIAIState;
    function StateText: string;
    function EnsureReady: Boolean;
    function Describe(AGraphic: TGraphic): string;
    function DescribeFile(const AFileName: string): string;
  published
    property Kind: TWUIImageDescriptionKind read FKind write FKind default idkBrief;
  end;

/// Explication lisible d'un état (langue du kit)
function WUIAIStateText(AState: TWUIAIState): string;

implementation

uses
  Winapi.Windows, Winapi.ActiveX, System.Win.ComObj, System.Win.WinRT, Winapi.WinRT, Winapi.CommonTypes, Winapi.Foundation,
  Winapi.GraphicsRT, Winapi.Media, Winapi.Globalization, Winapi.Security.Cryptography, Vcl.Imaging.pngimage,
  Vcl.Imaging.jpeg, System.Math, WinUI.Interop, WinUI.Xaml.Lang;

const
  sReady: TXamlText = (EN: 'Ready'; FR: 'Prêt'; DE: 'Bereit'; JA: '準備完了');
  sNotReady: TXamlText = (EN: 'Not ready yet: the model must be prepared (EnsureReady, downloaded by Windows)';
    FR: 'Pas encore prêt : le modèle doit être préparé (EnsureReady, téléchargé par Windows)';
    DE: 'Noch nicht bereit: Das Modell muss vorbereitet werden (EnsureReady, von Windows heruntergeladen)';
    JA: '準備ができていません: モデルを準備する必要があります (EnsureReady、Windows によるダウンロード)');
  sNotSupported: TXamlText = (EN: 'Not supported on this PC (requires a Copilot+ PC with an NPU)';
    FR: 'Non pris en charge sur ce PC (nécessite un PC Copilot+ avec NPU)';
    DE: 'Auf diesem PC nicht unterstützt (erfordert einen Copilot+ PC mit NPU)';
    JA: 'この PC ではサポートされていません (NPU 搭載の Copilot+ PC が必要)');
  sDisabled: TXamlText = (EN: 'Disabled in Windows settings'; FR: 'Désactivé dans les paramètres de Windows';
    DE: 'In den Windows-Einstellungen deaktiviert'; JA: 'Windows の設定で無効になっています');
  sUnavailable: TXamlText = (EN: 'Unavailable on this Windows (Copilot+ PC and Windows App SDK AI components required, 64-bit application)';
    FR: 'Indisponible sur ce Windows (PC Copilot+ et composants d''IA du Windows App SDK requis, application 64 bits)';
    DE: 'Auf diesem Windows nicht verfügbar (Copilot+ PC und KI-Komponenten des Windows App SDK erforderlich, 64-Bit-Anwendung)';
    JA: 'この Windows では利用できません (Copilot+ PC、Windows App SDK の AI コンポーネント、64 ビット アプリケーションが必要)');
  sNoOcr: TXamlText = (EN: 'No OCR language installed (Settings > Time & language > Language)';
    FR: 'Aucune langue OCR installée (Paramètres > Heure et langue > Langue)';
    DE: 'Keine OCR-Sprache installiert (Einstellungen > Zeit und Sprache > Sprache)';
    JA: 'OCR 言語がインストールされていません (設定 > 時刻と言語 > 言語)');
  sFailed: TXamlText = (EN: 'The operation failed (%s)'; FR: 'L''opération a échoué (%s)'; DE: 'Der Vorgang ist fehlgeschlagen (%s)';
    JA: '操作に失敗しました (%s)');
  sBlocked: TXamlText = (EN: 'Result blocked by content moderation or policy (status %d)';
    FR: 'Résultat bloqué par la modération du contenu ou une stratégie (état %d)';
    DE: 'Ergebnis durch Inhaltsmoderation oder Richtlinie blockiert (Status %d)';
    JA: 'コンテンツのモデレーションまたはポリシーで結果がブロックされました (状態 %d)');

type
  // --- Interfaces des API d'IA (Windows App SDK 1.8+, Microsoft.Windows.AI.*.winmd ; absentes du runtime x86 2.x). Les
  // opérations asynchrones génériques sont reçues telles quelles (même table de méthodes
  // que IAsyncOperation<T> / IAsyncOperationWithProgress<T, P>) : jamais demandées par
  // QueryInterface, leur GUID ici n'est qu'un repère.
  IWUIAsyncOp = interface(IInspectable)
  ['{C1D3D1A2-0000-4000-8000-000000000001}']
    procedure put_Completed(handler: IInspectable); safecall;
    function get_Completed: IInspectable; safecall;
    function GetResults: IInspectable; safecall;
  end;

  IWUIAsyncOpProgress = interface(IInspectable)
  ['{C1D3D1A2-0000-4000-8000-000000000002}']
    procedure put_Progress(handler: IInspectable); safecall;
    function get_Progress: IInspectable; safecall;
    procedure put_Completed(handler: IInspectable); safecall;
    function get_Completed: IInspectable; safecall;
    function GetResults: IInspectable; safecall;
  end;

  // statiques communes : LanguageModel, TextRecognizer, ImageDescriptionGenerator
  IWUIAIFeatureStatics = interface(IInspectable)
  ['{8F18F9AF-6095-553B-8D9D-6BCC98026546}']
    function GetReadyState: Integer; safecall;
    function EnsureReadyAsync: IWUIAsyncOpProgress; safecall;
    function CreateAsync: IWUIAsyncOp; safecall;
  end;

  IWUIAIFeatureReadyResult = interface(IInspectable)
  ['{936A78A6-C242-5937-9814-E512D4193A6D}']
    function get_Error: HRESULT; safecall;
    function get_ErrorDisplayText: HSTRING; safecall;
    function get_ExtendedError: HRESULT; safecall;
    function get_Status: Integer; safecall;
  end;

  IWUILanguageModelResponseResult = interface(IInspectable)
  ['{3A256FFF-A426-5D3B-8E4B-3AC84162471E}']
    function get_Text: HSTRING; safecall;
    function get_Status: Integer; safecall;
    function get_ExtendedError: HRESULT; safecall;
  end;

  // TextSummarizer (SummarizeAsync, SummarizeParagraphAsync) et TextRewriter (RewriteAsync)
  IWUITextSummarizer = interface(IInspectable)
  ['{EEF548C5-D7BC-50BE-A8AB-29E241B78BD1}']
    function SummarizeAsync(text: HSTRING): IWUIAsyncOpProgress; safecall;
    function SummarizeParagraphAsync(text: HSTRING): IWUIAsyncOpProgress; safecall;
  end;

  IWUITextRewriter = interface(IInspectable)
  ['{EB1E7CF0-E110-506C-B0EA-7A288D8E7778}']
    function RewriteAsync(text: HSTRING): IWUIAsyncOpProgress; safecall;
  end;

  // fabrique : CreateInstance(LanguageModel) -> TextSummarizer / TextRewriter
  IWUILanguageModelToolFactory = interface(IInspectable)
  ['{B6A75913-4A1E-59E7-856A-AE7AB2383864}']
    function CreateInstance(languageModel: IInspectable): IInspectable; safecall;
  end;

  IWUIImageBufferStatics = interface(IInspectable)
  ['{35B17BD3-F346-529F-8C0F-3BF96C56EB13}']
    function CreateForBuffer(buffer: IInspectable; pixelFormat: Integer; width, height, rowStride: Integer): IInspectable; safecall;
    function CreateForSoftwareBitmap(softwareBitmap: Imaging_ISoftwareBitmap): IInspectable; safecall;
  end;

  TWUIAIPoint = record
    X, Y: Single;
  end;

  TWUIAIBoundingBox = record
    BottomLeft, BottomRight, TopLeft, TopRight: TWUIAIPoint;
  end;

  IWUITextRecognizer = interface(IInspectable)
  ['{BE7BF6C0-30F6-570D-BD92-3FFE5665D933}']
    function RecognizeTextFromImageAsync(imageBuffer: IInspectable): IWUIAsyncOp; safecall;
    function RecognizeTextFromImage(imageBuffer: IInspectable): IInspectable; safecall;
  end;

  IWUIRecognizedText = interface(IInspectable)
  ['{AE4766D3-2924-57A6-B3D3-B866F59B9972}']
    function get_Lines(out ASize: Cardinal; out AItems: Pointer): HRESULT; stdcall;
    function get_TextAngle(out AValue: Single): HRESULT; stdcall;
  end;

  IWUIRecognizedLine = interface(IInspectable)
  ['{612A6BE6-F6BB-53C9-84CE-F0A5E565FAA7}']
    function get_Text(out AValue: HSTRING): HRESULT; stdcall;
    function get_BoundingBox(out AValue: TWUIAIBoundingBox): HRESULT; stdcall;
    function get_Words(out ASize: Cardinal; out AItems: Pointer): HRESULT; stdcall;
  end;

  IWUIRecognizedWord = interface(IInspectable)
  ['{6B53DAAB-3410-5088-826A-0788A1EE3B52}']
    function get_Text(out AValue: HSTRING): HRESULT; stdcall;
    function get_BoundingBox(out AValue: TWUIAIBoundingBox): HRESULT; stdcall;
  end;

  IWUIImageDescriptionGenerator = interface(IInspectable)
  ['{576B989E-9829-5682-91B0-A7110FA7D51E}']
    function DescribeAsync(image: IInspectable; kind: Integer; contentFilterOptions: IInspectable): IWUIAsyncOpProgress; safecall;
  end;

  IWUIImageDescriptionResult = interface(IInspectable)
  ['{A066DD0C-110B-5275-A635-52BED7519A2F}']
    function get_Description: HSTRING; safecall;
    function get_Status: Integer; safecall;
  end;

const
  CLS_LANGUAGE_MODEL = 'Microsoft.Windows.AI.Text.LanguageModel';
  CLS_TEXT_SUMMARIZER = 'Microsoft.Windows.AI.Text.TextSummarizer';
  CLS_TEXT_REWRITER = 'Microsoft.Windows.AI.Text.TextRewriter';
  CLS_TEXT_RECOGNIZER = 'Microsoft.Windows.AI.Imaging.TextRecognizer';
  CLS_IMAGE_DESCRIBER = 'Microsoft.Windows.AI.Imaging.ImageDescriptionGenerator';
  CLS_IMAGE_BUFFER = 'Microsoft.Graphics.Imaging.ImageBuffer';
  CLS_CONTENT_FILTER = 'Microsoft.Windows.AI.ContentSafety.ContentFilterOptions';
  IID_TEXT_RECOGNIZER_STATICS: TGUID = '{3788C2FD-E496-53AB-85A7-E54A135824E9}';
  IID_IMAGE_DESCRIBER_STATICS: TGUID = '{5FB50B2A-5700-55A7-B413-6073B4B7F175}';
  IID_LANGUAGE_MODEL_STATICS: TGUID = '{8F18F9AF-6095-553B-8D9D-6BCC98026546}';
  IID_TEXT_REWRITER_FACTORY: TGUID = '{F452E60D-EF50-5BC9-B483-217D5B4E7151}';
  IID_TEXT_SUMMARIZER_FACTORY: TGUID = '{B6A75913-4A1E-59E7-856A-AE7AB2383864}';

function WUIAIStateText(AState: TWUIAIState): string;
begin
  case AState of
    aisReady: Result := XT(sReady);
    aisNotReady: Result := XT(sNotReady);
    aisNotSupported: Result := XT(sNotSupported);
    aisDisabledByUser: Result := XT(sDisabled);
  else
    Result := XT(sUnavailable);
  end;
end;

// Statiques d'une fonction d'IA (runtime Windows App SDK chargé) ; nil : absente
function FeatureStatics(const AClass: string; const AIID: TGUID): IWUIAIFeatureStatics;
var
  F: IInspectable;
begin
  Result := nil;
  try
    WUIBootstrapRuntime;
  except
    Exit;
  end;
  if Succeeded(RoGetActivationFactory(TWindowsString(AClass), AIID, F)) and (F <> nil) then
    Result := IWUIAIFeatureStatics(Pointer(F));   // même table que l'IID demandé
end;

function StateOf(const AStatics: IWUIAIFeatureStatics): TWUIAIState;
begin
  if AStatics = nil then
    Exit(aisUnavailable);
  try
    case AStatics.GetReadyState of
      0: Result := aisReady;
      1: Result := aisNotReady;
      2: Result := aisNotSupported;
      3: Result := aisDisabledByUser;
    else
      Result := aisUnavailable;
    end;
  except
    Result := aisUnavailable;
  end;
end;

// Attend une opération asynchrone (messages traités) ; son résultat, ou EWUIAIError
function AwaitResult(const AOp: IInspectable; AWithProgress: Boolean): IInspectable;
begin
  if not WUIAwaitAsync(AOp) then
  begin
    var Info := AOp as IAsyncInfo;
    raise EWUIAIError.CreateFmt(XT(sFailed), [IntToHex(Info.ErrorCode, 8)]);
  end;
  if AWithProgress then
    Result := IWUIAsyncOpProgress(Pointer(AOp)).GetResults
  else
    Result := IWUIAsyncOp(Pointer(AOp)).GetResults;
end;

function EnsureFeature(const AStatics: IWUIAIFeatureStatics): Boolean;
var
  R: IWUIAIFeatureReadyResult;
begin
  case StateOf(AStatics) of
    aisReady: Exit(True);
    aisNotReady: ;
  else
    Exit(False);
  end;
  var Op := AStatics.EnsureReadyAsync;
  var Res := AwaitResult(Op, True);
  Result := Supports(Res, IWUIAIFeatureReadyResult, R) and (R.get_Status = 1);   // Success
end;

procedure RequireFeature(const AStatics: IWUIAIFeatureStatics);
begin
  var S := StateOf(AStatics);
  if S = aisNotReady then
    if EnsureFeature(AStatics) then
      S := aisReady;
  if S <> aisReady then
    raise EWUIAIError.Create(WUIAIStateText(S));
end;

{ Images : TGraphic -> SoftwareBitmap BGRA8 }

function ToBitmap(AGraphic: TGraphic): Vcl.Graphics.TBitmap;
begin
  Result := Vcl.Graphics.TBitmap.Create;
  try
    Result.PixelFormat := pf32bit;
    Result.SetSize(AGraphic.Width, AGraphic.Height);
    // fond blanc : la transparence d'un PNG ne doit pas devenir du noir
    Result.Canvas.Brush.Color := clWhite;
    Result.Canvas.FillRect(Rect(0, 0, Result.Width, Result.Height));
    Result.Canvas.Draw(0, 0, AGraphic);
  except
    Result.Free;
    raise;
  end;
end;

function LoadGraphicFile(const AFileName: string): Vcl.Graphics.TBitmap;
begin
  var P := TPicture.Create;
  try
    P.LoadFromFile(AFileName);
    Result := ToBitmap(P.Graphic);
  finally
    P.Free;
  end;
end;

function SoftwareBitmapOf(ABitmap: Vcl.Graphics.TBitmap; AMaxDim: Cardinal = 0): Imaging_ISoftwareBitmap;
var
  Src: Vcl.Graphics.TBitmap;
begin
  Src := ABitmap;
  // trop grande pour le moteur : réduite
  if (AMaxDim > 0) and ((Cardinal(ABitmap.Width) > AMaxDim) or (Cardinal(ABitmap.Height) > AMaxDim)) then
  begin
    var K := AMaxDim / Max(ABitmap.Width, ABitmap.Height);
    Src := Vcl.Graphics.TBitmap.Create;
    Src.PixelFormat := pf32bit;
    Src.SetSize(Max(1, Trunc(ABitmap.Width * K)), Max(1, Trunc(ABitmap.Height * K)));
    SetStretchBltMode(Src.Canvas.Handle, HALFTONE);
    StretchBlt(Src.Canvas.Handle, 0, 0, Src.Width, Src.Height, ABitmap.Canvas.Handle, 0, 0, ABitmap.Width, ABitmap.Height, SRCCOPY);
  end;
  try
    Src.PixelFormat := pf32bit;
    var W := Src.Width;
    var H := Src.Height;
    var Bytes: TBytes;
    SetLength(Bytes, W * H * 4);
    for var Y := 0 to H - 1 do
    begin
      var Row: PByte := Src.ScanLine[Y];
      Move(Row^, Bytes[Y * W * 4], W * 4);
      // alpha opaque
      for var X := 0 to W - 1 do
        Bytes[Y * W * 4 + X * 4 + 3] := 255;
    end;
    var Buf := TCryptographicBuffer.CreateFromByteArray(Length(Bytes), @Bytes[0]);
    Result := TImaging_SoftwareBitmap.CreateCopyFromBuffer(Buf, Imaging_BitmapPixelFormat.Bgra8, W, H);
  finally
    if Src <> ABitmap then
      Src.Free;
  end;
end;

function BoxRect(const B: TWUIAIBoundingBox): TRectF;
begin
  Result.Left := Min(B.TopLeft.X, B.BottomLeft.X);
  Result.Top := Min(B.TopLeft.Y, B.TopRight.Y);
  Result.Right := Max(B.TopRight.X, B.BottomRight.X);
  Result.Bottom := Max(B.BottomLeft.Y, B.BottomRight.Y);
end;

{ TWUIRecognizedText }

function TWUIRecognizedText.Text: string;
begin
  Result := '';
  for var I := 0 to High(Lines) do
  begin
    if I > 0 then
      Result := Result + sLineBreak;
    Result := Result + Lines[I].Text;
  end;
end;

{ TWUITextRecognizer }

function TWUITextRecognizer.AIState: TWUIAIState;
begin
  Result := StateOf(FeatureStatics(CLS_TEXT_RECOGNIZER, IID_TEXT_RECOGNIZER_STATICS));
end;

class function TWUITextRecognizer.ClassicLanguages: TArray<string>;
begin
  Result := nil;
  var L := TOcr_OcrEngine.AvailableRecognizerLanguages;
  for var I := 0 to Integer(L.Size) - 1 do
    Result := Result + [WUITakeHString(L.GetAt(I).LanguageTag)];
end;

function TWUITextRecognizer.RecognizeFile(const AFileName: string): TWUIRecognizedText;
begin
  var B := LoadGraphicFile(AFileName);
  try
    Result := Recognize(B);
  finally
    B.Free;
  end;
end;

function TWUITextRecognizer.Recognize(AGraphic: TGraphic): TWUIRecognizedText;
begin
  var B := ToBitmap(AGraphic);
  try
    var UseAI := FEngine = oeWindowsAI;
    if FEngine = oeAuto then
      UseAI := AIState = aisReady;
    if UseAI then
      Result := RecognizeAI(B)
    else
      Result := RecognizeClassic(B);
  finally
    B.Free;
  end;
end;

function TWUITextRecognizer.RecognizeClassic(ABitmap: Vcl.Graphics.TBitmap): TWUIRecognizedText;
var
  Engine: Ocr_IOcrEngine;
begin
  Result.Lines := nil;
  Result.Engine := 'Windows.Media.Ocr';
  if FLanguage <> '' then
  begin
    var Lang := TLanguage.CreateLanguage(TWindowsString(FLanguage));
    if TOcr_OcrEngine.IsLanguageSupported(Lang) then
      Engine := TOcr_OcrEngine.TryCreateFromLanguage(Lang);
  end;
  if Engine = nil then
    Engine := TOcr_OcrEngine.TryCreateFromUserProfileLanguages;
  if Engine = nil then
    raise EWUIAIError.Create(XT(sNoOcr));
  var SB := SoftwareBitmapOf(ABitmap, TOcr_OcrEngine.MaxImageDimension);
  // réduite : les rectangles sont remis à l'échelle de l'image d'origine
  var K := ABitmap.Width / Max(1, SB.PixelWidth);
  var Op := Engine.RecognizeAsync(SB);
  if not WUIAwaitAsync(Op) then
    raise EWUIAIError.CreateFmt(XT(sFailed), [IntToHex((Op as IAsyncInfo).ErrorCode, 8)]);
  var R := Op.GetResults;
  var Lines := R.Lines;
  for var I := 0 to Integer(Lines.Size) - 1 do
  begin
    var L := Lines.GetAt(I);
    var Line: TWUIRecognizedLine;
    Line.Text := WUITakeHString(L.Text);
    Line.Words := nil;
    Line.Bounds := TRectF.Empty;
    var Words := L.Words;
    for var J := 0 to Integer(Words.Size) - 1 do
    begin
      var W := Words.GetAt(J);
      var Wd: TWUIRecognizedWord;
      Wd.Text := WUITakeHString(W.Text);
      // Windows.Foundation.Rect projeté en TRectF : X, Y, largeur, hauteur
      var Rc := W.BoundingRect;
      Wd.Bounds := TRectF.Create(Rc.Left * K, Rc.Top * K, (Rc.Left + Rc.Right) * K, (Rc.Top + Rc.Bottom) * K);
      Line.Words := Line.Words + [Wd];
      if J = 0 then
        Line.Bounds := Wd.Bounds
      else
        Line.Bounds.Union(Wd.Bounds);
    end;
    Result.Lines := Result.Lines + [Line];
  end;
end;

function TWUITextRecognizer.RecognizeAI(ABitmap: Vcl.Graphics.TBitmap): TWUIRecognizedText;
var
  Size: Cardinal;
  Items: Pointer;
  H: HSTRING;
  Box: TWUIAIBoundingBox;
begin
  Result.Lines := nil;
  Result.Engine := 'Windows AI';
  var St := FeatureStatics(CLS_TEXT_RECOGNIZER, IID_TEXT_RECOGNIZER_STATICS);
  RequireFeature(St);
  var Recognizer := AwaitResult(St.CreateAsync, False) as IWUITextRecognizer;
  var BufStatics: IInspectable;
  OleCheck(RoGetActivationFactory(TWindowsString(CLS_IMAGE_BUFFER), IWUIImageBufferStatics, BufStatics));
  var Buffer := (BufStatics as IWUIImageBufferStatics).CreateForSoftwareBitmap(SoftwareBitmapOf(ABitmap));
  var Text := Recognizer.RecognizeTextFromImage(Buffer) as IWUIRecognizedText;
  OleCheck(Text.get_Lines(Size, Items));
  try
    for var I := 0 to Integer(Size) - 1 do
    begin
      var L := IInspectable(PPointerArray(Items)[I]) as IWUIRecognizedLine;
      var Line: TWUIRecognizedLine;
      OleCheck(L.get_Text(H));
      Line.Text := WUITakeHString(H);
      OleCheck(L.get_BoundingBox(Box));
      Line.Bounds := BoxRect(Box);
      Line.Words := nil;
      var WSize: Cardinal;
      var WItems: Pointer;
      if Succeeded(L.get_Words(WSize, WItems)) and (WItems <> nil) then
      try
        for var J := 0 to Integer(WSize) - 1 do
        begin
          var W := IInspectable(PPointerArray(WItems)[J]) as IWUIRecognizedWord;
          var Wd: TWUIRecognizedWord;
          OleCheck(W.get_Text(H));
          Wd.Text := WUITakeHString(H);
          OleCheck(W.get_BoundingBox(Box));
          Wd.Bounds := BoxRect(Box);
          Line.Words := Line.Words + [Wd];
        end;
      finally
        // tableau conforme : éléments puis tableau libérés par l'appelant
        for var J := 0 to Integer(WSize) - 1 do
          IUnknown(PPointerArray(WItems)[J])._Release;
        CoTaskMemFree(WItems);
      end;
      Result.Lines := Result.Lines + [Line];
    end;
  finally
    if Items <> nil then
    begin
      for var I := 0 to Integer(Size) - 1 do
        IUnknown(PPointerArray(Items)[I])._Release;
      CoTaskMemFree(Items);
    end;
  end;
end;

{ TWUILanguageModel }

function TWUILanguageModel.State: TWUIAIState;
begin
  Result := StateOf(FeatureStatics(CLS_LANGUAGE_MODEL, IID_LANGUAGE_MODEL_STATICS));
end;

function TWUILanguageModel.StateText: string;
begin
  Result := WUIAIStateText(State);
end;

function TWUILanguageModel.EnsureReady: Boolean;
begin
  Result := EnsureFeature(FeatureStatics(CLS_LANGUAGE_MODEL, IID_LANGUAGE_MODEL_STATICS));
end;

function TWUILanguageModel.Model: IInterface;
begin
  if FModel = nil then
  begin
    var St := FeatureStatics(CLS_LANGUAGE_MODEL, IID_LANGUAGE_MODEL_STATICS);
    RequireFeature(St);
    FModel := AwaitResult(St.CreateAsync, False);
  end;
  Result := FModel;
end;

// AKind : 0 résumé, 1 résumé en un paragraphe, 2 réécriture
function TWUILanguageModel.Run(const AFactoryClass: string; const AFactoryIID: TGUID; AKind: Integer;
  const AText: string): string;
var
  F: IInspectable;
  R: IWUILanguageModelResponseResult;
begin
  var M := Model as IInspectable;
  OleCheck(RoGetActivationFactory(TWindowsString(AFactoryClass), AFactoryIID, F));
  var Tool := IWUILanguageModelToolFactory(Pointer(F)).CreateInstance(M);
  var Op: IWUIAsyncOpProgress;
  case AKind of
    0: Op := (Tool as IWUITextSummarizer).SummarizeAsync(TWindowsString(AText));
    1: Op := (Tool as IWUITextSummarizer).SummarizeParagraphAsync(TWindowsString(AText));
  else
    Op := (Tool as IWUITextRewriter).RewriteAsync(TWindowsString(AText));
  end;
  if not Supports(AwaitResult(Op, True), IWUILanguageModelResponseResult, R) then
    raise EWUIAIError.CreateFmt(XT(sFailed), ['?']);
  if R.get_Status <> 0 then
    raise EWUIAIError.CreateFmt(XT(sBlocked), [R.get_Status]);
  Result := WUITakeHString(R.get_Text);
end;

function TWUILanguageModel.Summarize(const AText: string): string;
begin
  Result := Run(CLS_TEXT_SUMMARIZER, IID_TEXT_SUMMARIZER_FACTORY, 0, AText);
end;

function TWUILanguageModel.SummarizeParagraph(const AText: string): string;
begin
  Result := Run(CLS_TEXT_SUMMARIZER, IID_TEXT_SUMMARIZER_FACTORY, 1, AText);
end;

function TWUILanguageModel.Rewrite(const AText: string): string;
begin
  Result := Run(CLS_TEXT_REWRITER, IID_TEXT_REWRITER_FACTORY, 2, AText);
end;

{ TWUIImageDescriber }

function TWUIImageDescriber.State: TWUIAIState;
begin
  Result := StateOf(FeatureStatics(CLS_IMAGE_DESCRIBER, IID_IMAGE_DESCRIBER_STATICS));
end;

function TWUIImageDescriber.StateText: string;
begin
  Result := WUIAIStateText(State);
end;

function TWUIImageDescriber.EnsureReady: Boolean;
begin
  Result := EnsureFeature(FeatureStatics(CLS_IMAGE_DESCRIBER, IID_IMAGE_DESCRIBER_STATICS));
end;

function TWUIImageDescriber.DescribeFile(const AFileName: string): string;
begin
  var B := LoadGraphicFile(AFileName);
  try
    Result := Describe(B);
  finally
    B.Free;
  end;
end;

function TWUIImageDescriber.Describe(AGraphic: TGraphic): string;
var
  R: IWUIImageDescriptionResult;
begin
  var St := FeatureStatics(CLS_IMAGE_DESCRIBER, IID_IMAGE_DESCRIBER_STATICS);
  RequireFeature(St);
  var Gen := AwaitResult(St.CreateAsync, False) as IWUIImageDescriptionGenerator;
  var B := ToBitmap(AGraphic);
  try
    var BufStatics: IInspectable;
    OleCheck(RoGetActivationFactory(TWindowsString(CLS_IMAGE_BUFFER), IWUIImageBufferStatics, BufStatics));
    var Buffer := (BufStatics as IWUIImageBufferStatics).CreateForSoftwareBitmap(SoftwareBitmapOf(B));
    var Filter := WUIActivateClass(CLS_CONTENT_FILTER);
    var Op := Gen.DescribeAsync(Buffer, Ord(FKind), Filter);
    if not Supports(AwaitResult(Op, True), IWUIImageDescriptionResult, R) then
      raise EWUIAIError.CreateFmt(XT(sFailed), ['?']);
    if R.get_Status <> 0 then
      raise EWUIAIError.CreateFmt(XT(sBlocked), [R.get_Status]);
    Result := WUITakeHString(R.get_Description);
  finally
    B.Free;
  end;
end;

end.
