unit GallerySkins;

// Skins made with WinUI Skin Designer, in the Gallery. A skin changes the look of the
// controls, not only their colors: sizes, implicit styles and templates. Each .xaml of the
// Skins folder is registered as a kit style (TWUIStyleManager.LoadFromFile); the one of
// the command line (/skin=Name) is set before WinUI starts. Sizes and templates are read
// when the controls are created: a skin chosen with the window open is followed by the
// re-creation of its controls (TfrmGallery.ApplySkin).
//
// The form places its controls itself (Left, Top, Height of the .dfm): a skin that
// changes the height of the input fields (TextControlThemeMinHeight) also needs the
// one-line controls resized, as the compact density does (FitLineHeights).

interface

uses
  Vcl.Controls;

type
  /// Sizes of the one-line controls with a skin, at 96 dpi
  TSkinLines = record
    /// Field height (TextControlThemeMinHeight): 32 with Fluent
    Line: Integer;
    /// Header above a text box (TWUIEdit, TWUIPasswordEdit, TWUINumberBox): its text line
    /// and TextBoxTopHeaderMargin; 28 with Fluent, as the kit counts it
    TextHeader: Integer;
    /// Header above another one-line control (combo box, suggest box…), whose template
    /// keeps a wider margin
    OtherHeader: Integer;
    class function Fluent: TSkinLines; static;
    function IsFluent: Boolean;
    /// Row height of a TWUIDataGrid (CellHeight): 0 with Fluent (the grid's own 36,
    /// 28 compact), else the field height and 4, as Fluent's 36 for 32
    function GridRow: Integer;
  end;

/// Registers the skins of the Skins folder and sets the one of the command line
/// (/skin=Name). Call it before Application.CreateForm
procedure LoadGallerySkins;
/// Names of the registered skins, sorted
function GallerySkinNames: TArray<string>;
/// Skin in use (TWUIStyleManager.SystemStyleName: none)
function GallerySkinName: string;
/// Sets the skin AName (SystemStyleName: none) for the whole application; False if
/// WinUI refuses it (the error is shown, the previous skin stays)
function SetGallerySkin(const AName: string): Boolean;
/// Sizes of the one-line controls with the skin AName (Fluent's if it changes neither
/// the text size nor the field height)
function SkinLines(const AName: string): TSkinLines;
/// One-line controls (fields, combo boxes: those with a compact height) of AContainer
/// and its children, sized for AFrom (with or without header), get the sizes of ATo
procedure FitLineHeights(AContainer: TWinControl; const AFrom, ATo: TSkinLines);

implementation

uses
  System.SysUtils, System.IOUtils, System.Math, System.RegularExpressions,
  System.Generics.Collections, System.Generics.Defaults, WinUI.Interop, WinUI.StyleManager,
  WinUI.Controls;

type
  // access to the protected line height and scaling of the controls
  TControlAccess = class(TWUIControl);

var
  GNames: TArray<string>;
  GActive: string;

// Skins folder: next to the exe, or one level up for the Win32 / Win64 builds
function SkinsFolder: string;
begin
  for var Rel in ['Skins', '..\Skins'] do
  begin
    Result := TPath.GetFullPath(TPath.Combine(ExtractFilePath(ParamStr(0)), Rel));
    if TDirectory.Exists(Result) then
      Exit;
  end;
  Result := '';
end;

// /skin=Name, -skin=Name or /skin Name
function SkinParam: string;
begin
  Result := '';
  for var I := 1 to ParamCount do
  begin
    var P := ParamStr(I);
    if (P.Length > 6) and CharInSet(P[1], ['/', '-']) and SameText(P.Substring(1, 5), 'skin=') then
      Exit(P.Substring(6).Trim)
    else if (I < ParamCount) and (SameText(P, '/skin') or SameText(P, '-skin')) then
      Exit(ParamStr(I + 1).Trim);
  end;
end;

procedure LoadGallerySkins;
begin
  GActive := TWUIStyleManager.SystemStyleName;
  var Dir := SkinsFolder;
  if Dir <> '' then
    for var F in TDirectory.GetFiles(Dir, '*.xaml') do
      try
        GNames := GNames + [TWUIStyleManager.LoadFromFile(F)];
      except
        on E: Exception do
          WUIShowException(E);   // a skin that cannot be read is left out
      end;
  TArray.Sort<string>(GNames, TComparer<string>.Construct(
    function(const A, B: string): Integer
    begin
      Result := CompareText(A, B);
    end));
  var Wanted := SkinParam;
  for var N in GNames do
    if SameText(N, Wanted) then
      SetGallerySkin(N);
end;

function GallerySkinNames: TArray<string>;
begin
  Result := GNames;
end;

function GallerySkinName: string;
begin
  Result := GActive;
end;

function SetGallerySkin(const AName: string): Boolean;
begin
  Result := TWUIStyleManager.TrySetStyle(AName);
  if Result then
    GActive := AName;
end;

// Text of the resource AKey of the skin AName, '' if the skin does not define it
function SkinResource(const AName, AKey: string): string;
begin
  var M := TRegEx.Match(TWUIStyleManager.StyleXaml(AName), 'x:Key="' + AKey + '"\s*>\s*([^<]+?)\s*<');
  if M.Success then
    Result := M.Groups[1].Value
  else
    Result := '';
end;

function SkinNumber(const AName, AKey: string; ADefault: Double): Double;
begin
  if not TryStrToFloat(SkinResource(AName, AKey), Result, TFormatSettings.Invariant) then
    Result := ADefault;
end;

{ TSkinLines }

class function TSkinLines.Fluent: TSkinLines;
begin
  Result.Line := 32;
  Result.TextHeader := 28;
  Result.OtherHeader := 28;
end;

function TSkinLines.IsFluent: Boolean;
begin
  Result := (Line = 32) and (TextHeader = 28) and (OtherHeader = 28);
end;

function TSkinLines.GridRow: Integer;
begin
  if IsFluent then
    Result := 0
  else
    Result := Line + 4;
end;

function SkinLines(const AName: string): TSkinLines;
const
  FluentText = 14;
  FluentMargin = 8;    // TextBoxTopHeaderMargin 0,0,0,8
begin
  Result := TSkinLines.Fluent;
  var Size := SkinNumber(AName, 'ControlContentThemeFontSize', FluentText);
  var Margin := FluentMargin;
  var Parts := SkinResource(AName, 'TextBoxTopHeaderMargin').Split([',']);
  if Length(Parts) = 4 then
    Margin := Round(StrToFloatDef(Parts[3].Trim, FluentMargin, TFormatSettings.Invariant));
  Result.Line := Round(SkinNumber(AName, 'TextControlThemeMinHeight', 32));
  if (Size = FluentText) and (Margin = FluentMargin) then
    Exit;
  // header: a text line (4/3 of the text size) and the margin under it
  var TextLine := Round(Size * 4 / 3);
  Result.TextHeader := TextLine + Margin;
  Result.OtherHeader := TextLine + 10;
end;

procedure FitLineHeights(AContainer: TWinControl; const AFrom, ATo: TSkinLines);
begin
  for var I := 0 to AContainer.ControlCount - 1 do
  begin
    var C := AContainer.Controls[I];
    // the title bar keeps its own layout (and is not created again with the skin)
    if (C is TWUIControl) and TWUIControl(C).IsWindowTitleBar then
      Continue;
    if (C is TWUIControl) and (TControlAccess(C).CompactHeight > 0) then
    begin
      var W := TControlAccess(C);
      var TextBox := (C is TWUIEdit) or (C is TWUIPasswordEdit) or (C is TWUINumberBox);
      var FromHeader := IfThen(TextBox, AFrom.TextHeader, AFrom.OtherHeader);
      var ToHeader := IfThen(TextBox, ATo.TextHeader, ATo.OtherHeader);
      if W.Height = W.Sc(AFrom.Line) then
        W.Height := W.Sc(ATo.Line)
      else if W.Height = W.Sc(AFrom.Line + FromHeader) then
        W.Height := W.Sc(ATo.Line + ToHeader);
    end;
    if C is TWinControl then
      FitLineHeights(TWinControl(C), AFrom, ATo);
  end;
end;

end.
