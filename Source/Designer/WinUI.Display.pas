{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Affichage : formes, texte riche                     }
{                                                       }
{*******************************************************}

unit WinUI.Display;

// Éléments d'affichage WinUI natifs :
//  TWUIShape     Rectangle / Ellipse     (TShape)
//  TWUIRichText  RichTextBlock           texte mis en forme par un balisage simple

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Graphics,
  Vcl.Controls,
  WinUI.Controls;

type
  // ---------------------------------------------------------------- Shape
  TWUIShapeType = (wstRectangle, wstEllipse);

  /// Forme (Rectangle ou Ellipse), comme un TShape. Couleurs : clDefault = couleur
  /// du thème (accent pour le fond, trait marqué pour le contour), clNone = aucune.
  TWUIShape = class(TWUIControl)
  private
    FShape: TWUIShapeType;
    FFill: TColor;
    FStroke: TColor;
    FStrokeThickness: Integer;
    FRadiusX: Integer;
    FRadiusY: Integer;
    procedure SetShape(const Value: TWUIShapeType);
    procedure SetFill(const Value: TColor);
    procedure SetStroke(const Value: TColor);
    procedure SetStrokeThickness(const Value: Integer);
    procedure SetRadiusX(const Value: Integer);
    procedure SetRadiusY(const Value: Integer);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Arrondi des coins d'un rectangle, horizontal et vertical
    property RadiusX: Integer read FRadiusX write SetRadiusX default 0;
    property RadiusY: Integer read FRadiusY write SetRadiusY default 0;
    property Fill: TColor read FFill write SetFill default clDefault;
    property Shape: TWUIShapeType read FShape write SetShape default wstRectangle;
    property Stroke: TColor read FStroke write SetStroke default clNone;
    property StrokeThickness: Integer read FStrokeThickness write SetStrokeThickness default 1;
  end;

  // ---------------------------------------------------------------- RichText
  TWUITextWrapping = (twNoWrap, twWrap, twWrapWholeWords);

  /// Texte mis en forme (RichTextBlock), écrit dans Lines avec un balisage simple :
  ///   **gras**  *italique*  __souligné__  `code`  [lien](https://…)
  ///   # Titre (ligne entière)   - élément de liste (ligne entière)
  ///   une ligne vide sépare deux paragraphes ; \ protège le caractère suivant
  TWUIRichText = class(TWUIControl)
  private
    FLines: TStrings;
    FTextWrapping: TWUITextWrapping;
    FIsTextSelectionEnabled: Boolean;
    FFontSize: Integer;
    procedure SetLines(const Value: TStrings);
    procedure SetTextWrapping(const Value: TWUITextWrapping);
    procedure SetIsTextSelectionEnabled(const Value: Boolean);
    procedure SetFontSize(const Value: Integer);
    procedure LinesChanged(Sender: TObject);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Texte sans balisage
    function PlainText: string;
    /// Position verticale (DIP) du paragraphe Index (titre, bloc de lignes, puce)
    /// dans le contrôle, une fois la mise en page faite ; -1 sinon
    function ParagraphTop(Index: Integer): Double;
  published
    property FontSize: Integer read FFontSize write SetFontSize default 14;
    property Lines: TStrings read FLines write SetLines;
    /// Sélection et copie du texte (IsTextSelectionEnabled)
    property IsTextSelectionEnabled: Boolean read FIsTextSelectionEnabled write SetIsTextSelectionEnabled default True;
    property TextWrapping: TWUITextWrapping read FTextWrapping write SetTextWrapping default twWrap;
  end;

  // ---------------------------------------------------------------- FontIcon
  /// Icône seule (FontIcon natif) : symbole WinUI ou glyphe Segoe Fluent, à la
  /// taille et dans la couleur de thème voulues ; décorative (pas de nom accessible)
  TWUIFontIcon = class(TWUIControl)
  private
    FGlyph: string;
    FSize: Integer;
    FTextColor: TWUITextColor;
    procedure SetGlyph(const Value: string);
    procedure SetSize(const Value: Integer);
    procedure SetTextColor(const Value: TWUITextColor);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Couleur du texte (clDefault : celle du thème ; remplace TextColor)
    property Foreground;
    /// Nom de symbole WinUI (Info, Home, Mail…) ou code hexa (E946)
    property Glyph: string read FGlyph write SetGlyph;
    /// Taille du glyphe (FontSize, en pixels effectifs)
    property Size: Integer read FSize write SetSize default 20;
    /// Couleur (pinceau de thème : accent, secondaire…)
    property TextColor: TWUITextColor read FTextColor write SetTextColor default tcDefault;
  end;

/// XAML des paragraphes (Paragraph) d'un texte au balisage de TWUIRichText
function WUIRichTextXaml(ALines: TStrings): string;

implementation

uses
  WinUI.Controls.Base,   // expansion inline de TWUIControl.IsLive (sinon H2443)
  System.Math,
  System.Character,
  System.StrUtils,
  System.Win.WinRT,
  Winapi.WinRT,
  Winapi.CommonTypes,   // inline expansion of TUri.CreateUri (H2443 otherwise)
  Winapi.Foundation,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop;

{ TWUIShape }

constructor TWUIShape.Create(AOwner: TComponent);
begin
  inherited;
  FFill := clDefault;
  FStroke := clNone;
  FStrokeThickness := 1;
  SetBounds(0, 0, 100, 100);
end;

{ TWUIFontIcon }

constructor TWUIFontIcon.Create(AOwner: TComponent);
begin
  inherited;
  FGlyph := 'Info';
  FSize := 20;
  SetBounds(0, 0, 32, 32);
end;

function TWUIFontIcon.XamlTag: string;
begin
  Result := 'FontIcon';
end;

function TWUIFontIcon.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIFontIcon.WriteXamlAttributes(SB: TStringBuilder);
begin
  var G := WUIIconGlyph(FGlyph);
  if G <> 0 then
    SB.Append(' Glyph="&#x').Append(IntToHex(G, 4)).Append(';"');
  Attr(SB, 'FontSize', IntToStr(FSize));
  if FTextColor <> tcDefault then
    Attr(SB, 'Foreground', '{ThemeResource ' + WUITextColorResource(FTextColor) + '}');
end;

procedure TWUIFontIcon.SetGlyph(const Value: string);
begin
  FGlyph := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIFontIcon.SetSize(const Value: Integer);
begin
  FSize := System.Math.Max(1, Value);
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIFontIcon.SetTextColor(const Value: TWUITextColor);
begin
  FTextColor := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIFontIcon.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  var G := WUIIconGlyph(FGlyph);
  if G <> 0 then
    // Foreground publié : prioritaire sur TextColor, comme à l'exécution
    PaintGlyph(C, Rect(R.Left, R.Top, R.Left + Sc(FSize) + Sc(4), R.Bottom), Char.ConvertFromUtf32(G),
      DesignColor(Foreground, WUITextColorDesign(FTextColor)), FSize);
end;

{ TWUIShape }

function TWUIShape.XamlTag: string;
begin
  if FShape = wstEllipse then
    Result := 'Ellipse'
  else
    Result := 'Rectangle';
end;

function TWUIShape.IsXamlControl: Boolean;
begin
  Result := False;
end;

function FillXaml(AColor: TColor): string;
begin
  if AColor = clDefault then
    Result := '{ThemeResource AccentFillColorDefaultBrush}'
  else
    Result := WUIColorXaml(AColor);
end;

function StrokeXaml(AColor: TColor): string;
begin
  if AColor = clDefault then
    Result := '{ThemeResource ControlStrongStrokeColorDefaultBrush}'
  else
    Result := WUIColorXaml(AColor);
end;

procedure TWUIShape.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FFill <> clNone then
    Attr(SB, 'Fill', FillXaml(FFill));
  if FStroke <> clNone then
  begin
    Attr(SB, 'Stroke', StrokeXaml(FStroke));
    Attr(SB, 'StrokeThickness', IntToStr(FStrokeThickness));
  end;
  if (FShape = wstRectangle) and (FRadiusX > 0) then
    Attr(SB, 'RadiusX', IntToStr(FRadiusX));
  if (FShape = wstRectangle) and (FRadiusY > 0) then
    Attr(SB, 'RadiusY', IntToStr(FRadiusY));
end;

// Une couleur clDefault (ressource de thème) ne se pose que par le XAML
procedure TWUIShape.SetFill(const Value: TColor);
begin
  FFill := Value;
  if IsLive and (Value <> clDefault) then
    (Peer as Shapes_IShape).Fill := WUISolidBrush(Value) as IBrush
  else if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIShape.SetStroke(const Value: TColor);
begin
  FStroke := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIShape.SetStrokeThickness(const Value: Integer);
begin
  FStrokeThickness := Max(Value, 0);
  if IsLive then
    (Peer as Shapes_IShape).StrokeThickness := FStrokeThickness
  else
    Invalidate;
end;

procedure TWUIShape.SetShape(const Value: TWUIShapeType);
begin
  FShape := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIShape.SetRadiusX(const Value: Integer);
begin
  FRadiusX := Max(Value, 0);
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIShape.SetRadiusY(const Value: Integer);
begin
  FRadiusY := Max(Value, 0);
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIShape.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Half: Integer;
begin
  if FFill = clNone then
    C.Brush.Style := bsClear
  else
  begin
    C.Brush.Style := bsSolid;
    C.Brush.Color := IfThen(FFill = clDefault, clFluentAccent, FFill);
  end;
  if FStroke = clNone then
    C.Pen.Style := psClear
  else
  begin
    C.Pen.Style := psSolid;
    C.Pen.Color := IfThen(FStroke = clDefault, clFluentStrokeStr, FStroke);
    C.Pen.Width := Max(Sc(FStrokeThickness), 1);
    // le trait WinUI est tracé à l'intérieur de la forme
    Half := C.Pen.Width div 2;
    InflateRect(R, -Half, -Half);
  end;
  // psClear : le rectangle GDI s'arrête un pixel avant le bord
  if C.Pen.Style = psClear then
  begin
    Inc(R.Right);
    Inc(R.Bottom);
  end;
  if FShape = wstEllipse then
    C.Ellipse(R)
  else if (FRadiusX > 0) and (FRadiusY > 0) then
    C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, Sc(FRadiusX * 2), Sc(FRadiusY * 2))
  else
    C.Rectangle(R);
  C.Pen.Style := psSolid;
  C.Pen.Width := 1;
  C.Brush.Style := bsSolid;
  // forme vide : un cadre pointillé pour la retrouver au designer
  if (FFill = clNone) and (FStroke = clNone) then
  begin
    C.Pen.Style := psDot;
    C.Pen.Color := clFluentStrokeStr;
    C.Brush.Style := bsClear;
    C.Rectangle(ClientRect);
    C.Pen.Style := psSolid;
    C.Brush.Style := bsSolid;
  end;
end;

// ---------------------------------------------------------------- Balisage
type
  TRichRun = record
    Text: string;
    Bold, Italic, Underline, Code: Boolean;
    Url: string;
  end;

  TRichKind = (rkText, rkTitle, rkBullet);

  TRichPara = record
    Kind: TRichKind;
    Lines: TArray<TArray<TRichRun>>;
  end;

function ParseInline(const S: string): TArray<TRichRun>;
var
  Runs: TArray<TRichRun>;
  Cur: TRichRun;
  Buf: TStringBuilder;
  I, Close, Paren: Integer;

  procedure Flush;
  begin
    if Buf.Length > 0 then
    begin
      Cur.Text := Buf.ToString;
      Runs := Runs + [Cur];
      Buf.Clear;
    end;
  end;

begin
  Runs := nil;
  Cur := Default(TRichRun);
  Buf := TStringBuilder.Create;
  try
    I := 1;
    while I <= Length(S) do
    begin
      // dans `code`, le texte est pris tel quel (\ compris, C:\dir)
      if Cur.Code then
      begin
        if S[I] = '`' then
        begin
          Flush;
          Cur.Code := False;
        end
        else
          Buf.Append(S[I]);
        Inc(I);
        Continue;
      end;
      if (S[I] = '\') and (I < Length(S)) then
      begin
        Buf.Append(S[I + 1]);
        Inc(I, 2);
        Continue;
      end;
      if S[I] = '`' then
      begin
        Flush;
        Cur.Code := True;
        Inc(I);
      end
      else if Copy(S, I, 2) = '**' then
      begin
        Flush;
        Cur.Bold := not Cur.Bold;
        Inc(I, 2);
      end
      else if Copy(S, I, 2) = '__' then
      begin
        Flush;
        Cur.Underline := not Cur.Underline;
        Inc(I, 2);
      end
      else if S[I] = '*' then
      begin
        Flush;
        Cur.Italic := not Cur.Italic;
        Inc(I);
      end
      else if S[I] = '[' then
      begin
        // [texte](adresse) ; sinon le crochet est du texte
        Close := PosEx('](', S, I + 1);
        Paren := 0;
        if Close > 0 then
          Paren := PosEx(')', S, Close + 2);
        if (Close > 0) and (Paren > 0) then
        begin
          Flush;
          var Link := Cur;
          Link.Text := Copy(S, I + 1, Close - I - 1);
          Link.Url := Copy(S, Close + 2, Paren - Close - 2);
          if Link.Text = '' then
            Link.Text := Link.Url;
          Runs := Runs + [Link];
          I := Paren + 1;
        end
        else
        begin
          Buf.Append(S[I]);
          Inc(I);
        end;
      end
      else
      begin
        Buf.Append(S[I]);
        Inc(I);
      end;
    end;
    Flush;
  finally
    Buf.Free;
  end;
  Result := Runs;
end;

function ParseMarkup(ALines: TStrings): TArray<TRichPara>;
var
  Paras: TArray<TRichPara>;
  P: TRichPara;
  Open: Boolean;

  procedure EndPara;
  begin
    if Open then
      Paras := Paras + [P];
    Open := False;
  end;

  procedure NewPara(AKind: TRichKind; const AText: string);
  begin
    P := Default(TRichPara);
    P.Kind := AKind;
    P.Lines := [ParseInline(AText)];
    Open := True;
  end;

var
  S: string;
begin
  Paras := nil;
  Open := False;
  for var L in ALines do
  begin
    S := TrimRight(L);
    if Trim(S) = '' then
      EndPara
    else if StartsStr('# ', S) then
    begin
      EndPara;
      NewPara(rkTitle, Copy(S, 3, MaxInt));
      EndPara;
    end
    else if StartsStr('- ', S) then
    begin
      EndPara;
      NewPara(rkBullet, Copy(S, 3, MaxInt));
      EndPara;
    end
    else if Open and (P.Kind = rkText) then
      P.Lines := P.Lines + [ParseInline(S)]
    else
    begin
      EndPara;
      NewPara(rkText, S);
    end;
  end;
  EndPara;
  Result := Paras;
end;

// Adresse acceptée par Uri : sinon NavigateUri ferait échouer le XAML de toute la fiche
function ValidUri(const AUrl: string): Boolean;
begin
  try
    Result := TUri.CreateUri(TWindowsString(AUrl)) <> nil;
  except
    Result := False;
  end;
end;

function RunXaml(const R: TRichRun): string;
begin
  Result := '<Run Text="' + WUIXamlText(R.Text) + '"';
  if R.Bold then
    Result := Result + ' FontWeight="SemiBold"';
  if R.Italic then
    Result := Result + ' FontStyle="Italic"';
  if R.Underline then
    Result := Result + ' TextDecorations="Underline"';
  if R.Code then
    Result := Result + ' FontFamily="Cascadia Mono, Consolas"';
  Result := Result + '/>';
  if R.Url = '' then
    Exit;
  if ValidUri(R.Url) then
    Result := '<Hyperlink NavigateUri="' + WUIXamlText(R.Url) + '">' + Result + '</Hyperlink>'
  else
    Result := '<Hyperlink>' + Result + '</Hyperlink>';   // lien sans adresse valide : texte seul
end;

function WUIRichTextXaml(ALines: TStrings): string;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    for var P in ParseMarkup(ALines) do
    begin
      SB.Append('<Paragraph');
      case P.Kind of
        rkTitle:  SB.Append(' FontSize="20" FontWeight="SemiBold" Margin="0,0,0,8"');
        rkBullet: SB.Append(' TextIndent="-14" Margin="14,0,0,4"');
      else
        SB.Append(' Margin="0,0,0,12"');
      end;
      SB.Append('>');
      if P.Kind = rkBullet then
        SB.Append('<Run Text="&#x2022;  "/>');
      for var I := 0 to High(P.Lines) do
      begin
        if I > 0 then
          SB.Append('<LineBreak/>');
        for var R in P.Lines[I] do
          SB.Append(RunXaml(R));
      end;
      SB.Append('</Paragraph>');
    end;
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

{ TWUIRichText }

constructor TWUIRichText.Create(AOwner: TComponent);
begin
  inherited;
  FLines := TStringList.Create;
  TStringList(FLines).OnChange := LinesChanged;
  FTextWrapping := twWrap;
  FIsTextSelectionEnabled := True;
  FFontSize := 14;
  SetBounds(0, 0, 320, 120);
end;

destructor TWUIRichText.Destroy;
begin
  FLines.Free;
  inherited;
end;

function TWUIRichText.XamlTag: string;
begin
  Result := 'RichTextBlock';
end;

function TWUIRichText.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIRichText.WriteXamlAttributes(SB: TStringBuilder);
begin
  case FTextWrapping of
    twNoWrap:         Attr(SB, 'TextWrapping', 'NoWrap');
    twWrapWholeWords: Attr(SB, 'TextWrapping', 'WrapWholeWords');
  end;
  if not FIsTextSelectionEnabled then
    AttrBool(SB, 'IsTextSelectionEnabled', False);
  if FFontSize <> 14 then
    Attr(SB, 'FontSize', IntToStr(FFontSize));
end;

procedure TWUIRichText.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append(WUIRichTextXaml(FLines));
end;

// Les paragraphes ne se décrivent que par le XAML : le contrôle est recréé
procedure TWUIRichText.LinesChanged(Sender: TObject);
begin
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIRichText.SetLines(const Value: TStrings);
begin
  FLines.Assign(Value);
end;

procedure TWUIRichText.SetTextWrapping(const Value: TWUITextWrapping);
const
  Wraps: array[TWUITextWrapping] of Winapi.Microsoft.CommonTypes.TextWrapping =
    (Winapi.Microsoft.CommonTypes.TextWrapping.NoWrap, Winapi.Microsoft.CommonTypes.TextWrapping.Wrap,
     Winapi.Microsoft.CommonTypes.TextWrapping.WrapWholeWords);
begin
  FTextWrapping := Value;
  if IsLive then
    (Peer as IRichTextBlock).TextWrapping_ := Wraps[Value]
  else
    Invalidate;
end;

procedure TWUIRichText.SetIsTextSelectionEnabled(const Value: Boolean);
begin
  FIsTextSelectionEnabled := Value;
  if IsLive then
    (Peer as IRichTextBlock).IsTextSelectionEnabled := Value;
end;

procedure TWUIRichText.SetFontSize(const Value: Integer);
begin
  FFontSize := EnsureRange(Value, 6, 200);
  if IsLive then
    (Peer as IRichTextBlock).FontSize := FFontSize
  else
    Invalidate;
end;

function TWUIRichText.ParagraphTop(Index: Integer): Double;
var
  Blocks: IVector_1__Documents_IBlock;
begin
  Result := -1;
  if not IsLive then
    Exit;
  Blocks := (Peer as IRichTextBlock).Blocks;
  if (Index < 0) or (Cardinal(Index) >= Blocks.Size) then
    Exit;
  var R := (Blocks.GetAt(Index) as Documents_ITextElement).ContentStart.
    GetCharacterRect(Documents_LogicalDirection.Forward);
  // Rect WinRT (X, Y, Width, Height) lu dans un TRectF : Top = Y, Bottom = hauteur.
  // Rectangle vide tant que le texte n'est pas mis en page
  if R.Bottom > 0 then
    Result := R.Top;
end;

function TWUIRichText.PlainText: string;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    for var P in ParseMarkup(FLines) do
    begin
      if SB.Length > 0 then
        SB.AppendLine;
      if P.Kind = rkBullet then
        SB.Append(#$2022' ');
      for var I := 0 to High(P.Lines) do
      begin
        if I > 0 then
          SB.AppendLine;
        for var R in P.Lines[I] do
          SB.Append(R.Text);
      end;
    end;
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

// Aperçu : mots posés un à un avec leur style, retour à la ligne à la largeur
procedure TWUIRichText.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  X, Y, LineH, Indent: Integer;

  procedure SetRunFont(const ARun: TRichRun; AKind: TRichKind);
  var
    St: TFontStyles;
  begin
    if ARun.Code then
      C.Font.Name := 'Consolas'
    else
      C.Font.Name := 'Segoe UI';
    if AKind = rkTitle then
      C.Font.Height := -Sc(20)
    else
      C.Font.Height := -Sc(FFontSize);
    St := [];
    if ARun.Bold or (AKind = rkTitle) then
      Include(St, fsBold);
    if ARun.Italic then
      Include(St, fsItalic);
    if ARun.Underline or (ARun.Url <> '') then
      Include(St, fsUnderline);
    C.Font.Style := St;
    if ARun.Url <> '' then
      C.Font.Color := clFluentLink
    else
      C.Font.Color := clFluentText;
  end;

  procedure NewLine;
  begin
    X := R.Left + Indent;
    Inc(Y, LineH);
  end;

  procedure DrawWord(const W: string);
  var
    Ext: TSize;
  begin
    Ext := C.TextExtent(W);
    LineH := Max(LineH, Ext.cy);
    if (FTextWrapping <> twNoWrap) and (X > R.Left + Indent) and (X + Ext.cx > R.Right) and (Trim(W) <> '') then
      NewLine;
    if (X = R.Left + Indent) and (Trim(W) = '') then
      Exit;
    C.TextOut(X, Y, W);
    Inc(X, Ext.cx);
  end;

var
  Words: TArray<string>;
  Paras: TArray<TRichPara>;
begin
  C.Brush.Style := bsClear;
  Paras := ParseMarkup(FLines);
  if Paras = nil then
  begin
    C.Pen.Style := psDot;
    C.Pen.Color := clFluentStrokeStr;
    C.Rectangle(R);
    C.Pen.Style := psSolid;
    PaintText(C, R, 'RichTextBlock', clFluentTextSec, 12, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    Exit;
  end;
  IntersectClipRect(C.Handle, R.Left, R.Top, R.Right, R.Bottom);
  Y := R.Top;
  for var P in Paras do
  begin
    Indent := IfThen(P.Kind = rkBullet, Sc(14), 0);
    X := R.Left;
    LineH := 0;
    if P.Kind = rkBullet then
    begin
      SetRunFont(Default(TRichRun), P.Kind);
      C.TextOut(X, Y, #$2022);
      LineH := C.TextHeight('Ag');
      X := R.Left + Indent;
    end;
    for var I := 0 to High(P.Lines) do
    begin
      if I > 0 then
        NewLine;
      for var Run in P.Lines[I] do
      begin
        SetRunFont(Run, P.Kind);
        LineH := Max(LineH, C.TextHeight('Ag'));
        // découpe en mots en gardant les espaces
        Words := nil;
        var W := '';
        for var Ch in Run.Text do
        begin
          W := W + Ch;
          if Ch = ' ' then
          begin
            Words := Words + [W];
            W := '';
          end;
        end;
        if W <> '' then
          Words := Words + [W];
        for var Wd in Words do
          DrawWord(Wd);
      end;
    end;
    Inc(Y, LineH + Sc(IfThen(P.Kind = rkBullet, 4, IfThen(P.Kind = rkTitle, 8, 12))));
    if Y > R.Bottom then
      Break;
  end;
  SelectClipRgn(C.Handle, 0);
  C.Font.Style := [];
  C.Brush.Style := bsSolid;
end;

end.
