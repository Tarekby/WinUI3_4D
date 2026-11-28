{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Pont des styles VCL : un style WinUI déduit du      }
{   style VCL (applications mixtes VCL + TWUIHost)      }
{                                                       }
{*******************************************************}

unit WinUI.VclStyles;

(*
  Une application VCL habillée par un style VCL (TStyleManager) et qui contient des zones
  WinUI (TWUIHost) : les zones prennent un style WinUI accordé, sans rien redessiner.

    TWUIVclStyleBridge.Apply;              // style VCL actif -> style WinUI + thème
    TWUIVclStyleBridge.Follow := True;     // et à chaque TStyleManager.SetStyle

  Le style WinUI est généré par graines (TWUIStyleManager.Generate) :
    - couleur d'accent : la couleur de sélection du style VCL (clHighlight), assombrie si
      le texte des boutons Accent n'y serait pas lisible ;
    - teinte et intensité : la nuance et la saturation du fond des fiches (clBtnFace) ;
    - thème clair ou sombre : selon la couleur du texte des fiches (WUISetAppTheme) ;
    - profondeur (thème clair) : l'écart de luminosité entre ce fond et celui de Fluent.
  Les contrôles WinUI gardent leurs gabarits et leurs contrastes (vérifiés par le
  générateur) : le style WinUI s'accorde au style VCL, il ne le copie pas pixel par pixel.
  Le style VCL système (« Windows ») donne Fluent, et le thème de Windows.
*)

interface

uses
  System.SysUtils, System.Classes, WinUI.StyleManager;

type
  TWUIVclStyleBridge = class
  private class var
    FFollow: Boolean;
    FWatcher: TComponent;
    FLastVclStyle: string;
  private
    class procedure SetFollow(const Value: Boolean); static;
    class destructor Destroy;
  public
    /// Graines du style WinUI accordé au style VCL AVclStyle ('' : le style VCL actif)
    class function SeedOf(const AVclStyle: string = ''): TWUIStyleSeed;
    /// True si le style VCL est sombre (texte des fiches clair)
    class function IsDark(const AVclStyle: string = ''): Boolean;
    /// True pour le style VCL système (« Windows ») : rien à accorder
    class function IsSystem(const AVclStyle: string = ''): Boolean;
    /// Génère et enregistre le style WinUI accordé ; renvoie son nom (« <style VCL> (VCL) »),
    /// ou TWUIStyleManager.SystemStyleName pour le style VCL système
    class function Generate(const AVclStyle: string = ''): string;
    /// Generate, puis style de l'application (TWUIStyleManager.SetStyle) et thème
    /// (WUISetAppTheme : sombre ou clair selon le style VCL ; wtDefault pour « Windows »)
    class procedure Apply(const AVclStyle: string = '');
    /// True : Apply au style VCL actif tout de suite, puis à chaque changement de style
    /// VCL (TStyleManager.SetStyle : message CM_CUSTOMSTYLECHANGED des fiches)
    class property Follow: Boolean read FFollow write SetFollow;
  end;

implementation

uses
  Winapi.Windows, Winapi.Messages, System.Math, Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.Themes,
  WinUI.Interop, WinUI.Forms, WinUI.Xaml.Lang;

const
  sVclStyleNotFound: TXamlText = (
    EN: 'VCL style "%s" not found';
    FR: 'Style VCL « %s » introuvable';
    DE: 'VCL-Stil "%s" nicht gefunden';
    JA: 'VCL スタイル "%s" が見つかりません');
  VCL_SUFFIX = ' (VCL)';
  FLUENT_LIGHT_L = 0.953;   // luminosité de SolidBackgroundFillColorBase clair (#F3F3F3)

type
  THslF = record
    H, S, L: Double;
  end;

function Hsl(AColor: TColor): THslF;
begin
  var C := ColorToRGB(AColor);
  var R := GetRValue(C) / 255;
  var G := GetGValue(C) / 255;
  var B := GetBValue(C) / 255;
  var MaxC := Max(R, Max(G, B));
  var MinC := Min(R, Min(G, B));
  Result.L := (MaxC + MinC) / 2;
  Result.H := 0;
  Result.S := 0;
  var D := MaxC - MinC;
  if D < 1E-9 then
    Exit;
  if Result.L > 0.5 then
    Result.S := D / (2 - MaxC - MinC)
  else
    Result.S := D / (MaxC + MinC);
  if MaxC = R then
    Result.H := (G - B) / D + IfThen(G < B, 6, 0)
  else if MaxC = G then
    Result.H := (B - R) / D + 2
  else
    Result.H := (R - G) / D + 4;
  Result.H := Result.H * 60;
end;

function HslToRgb24(const C: THslF): Cardinal;

  function Hue(P, Q, T: Double): Double;
  begin
    if T < 0 then T := T + 1;
    if T > 1 then T := T - 1;
    if T < 1 / 6 then Exit(P + (Q - P) * 6 * T);
    if T < 1 / 2 then Exit(Q);
    if T < 2 / 3 then Exit(P + (Q - P) * (2 / 3 - T) * 6);
    Result := P;
  end;

  function B255(V: Double): Cardinal;
  begin
    Result := Cardinal(EnsureRange(Round(V * 255), 0, 255));
  end;

begin
  var L := EnsureRange(C.L, 0, 1);
  if C.S <= 0 then
    Exit((B255(L) shl 16) or (B255(L) shl 8) or B255(L));
  var Q := IfThen(L < 0.5, L * (1 + C.S), L + C.S - L * C.S);
  var P := 2 * L - Q;
  var H := C.H / 360;
  Result := (B255(Hue(P, Q, H + 1 / 3)) shl 16) or (B255(Hue(P, Q, H)) shl 8) or B255(Hue(P, Q, H - 1 / 3));
end;

function Rgb24(AColor: TColor): Cardinal;
begin
  var C := ColorToRGB(AColor);
  Result := (Cardinal(GetRValue(C)) shl 16) or (Cardinal(GetGValue(C)) shl 8) or GetBValue(C);
end;

function StyleOf(const AVclStyle: string): TCustomStyleServices;
begin
  if AVclStyle = '' then
    Result := TStyleManager.ActiveStyle
  else
  begin
    Result := TStyleManager.Style[AVclStyle];
    if Result = nil then
      raise EWUIStyleError.CreateFmt(XT(sVclStyleNotFound), [AVclStyle]);
  end;
end;

function NameOf(const AVclStyle: string): string;
begin
  Result := AVclStyle;
  if Result = '' then
    Result := TStyleManager.ActiveStyle.Name;
end;

{ Fenêtre de veille : TStyleManager.SetStyle envoie CM_CUSTOMSTYLECHANGED à toutes les
  fiches (Screen.Forms) ; TCustomForm.WndProc le traite, puis le répartit sous le nom
  CM_STYLECHANGED : c'est celui-là qui arrive ici }

type
  TVclStyleWatcher = class(TForm)
  protected
    procedure CMStyleChanged(var Message: TMessage); message CM_STYLECHANGED;
  end;

procedure TVclStyleWatcher.CMStyleChanged(var Message: TMessage);
begin
  inherited;
  HandleNeeded;   // toujours une fenêtre pour le prochain changement
  // style VCL réellement changé (le message arrive aussi pour d'autres raisons)
  var N := TStyleManager.ActiveStyle.Name;
  if not SameText(N, TWUIVclStyleBridge.FLastVclStyle) then
    try
      TWUIVclStyleBridge.Apply;
    except
      on E: Exception do
        Application.HandleException(E);
    end;
end;

{ TWUIVclStyleBridge }

class destructor TWUIVclStyleBridge.Destroy;
begin
  FreeAndNil(FWatcher);
end;

class function TWUIVclStyleBridge.IsSystem(const AVclStyle: string): Boolean;
begin
  Result := StyleOf(AVclStyle).IsSystemStyle;
end;

class function TWUIVclStyleBridge.IsDark(const AVclStyle: string): Boolean;
begin
  var S := StyleOf(AVclStyle);
  // texte clair : style sombre (le fond seul trompe : « Windows10 Blue » a des fonds bleus
  // moyens et un texte blanc)
  Result := not S.IsSystemStyle and (Hsl(S.GetSystemColor(clBtnText)).L > 0.5);
end;

class function TWUIVclStyleBridge.SeedOf(const AVclStyle: string): TWUIStyleSeed;
begin
  var S := StyleOf(AVclStyle);
  Result := TWUIStyleSeed.Create(NameOf(AVclStyle) + VCL_SUFFIX);
  if S.IsSystemStyle then
    Exit;
  var Face := S.GetSystemColor(clBtnFace);
  var F := Hsl(Face);
  // accent : la sélection du style ; grise (styles neutres) : celui de Windows
  var Hi := S.GetSystemColor(clHighlight);
  if Hsl(Hi).S >= 0.15 then
    Result.Accent := Rgb24(Hi);
  // neutres : nuance et saturation du fond des fiches
  if F.S >= 0.03 then
  begin
    Result.Tint := Rgb24(Face);
    Result.TintStrength := EnsureRange(F.S * 1.2, 0.08, 0.6);
  end;
  // thème clair : les fonds se rapprochent de la luminosité du style VCL
  if not IsDark(AVclStyle) then
    Result.TintDepth := EnsureRange((FLUENT_LIGHT_L - F.L) / 0.08, 0, 1);
  // sélection pâle (styles clairs) : texte des boutons Accent illisible ; l'accent est
  // assombri, nuance gardée, jusqu'à un contraste suffisant (ContrastWarnings)
  if Result.Accent <> WUI_ACCENT_SYSTEM then
  begin
    var NoAccent := Result;
    NoAccent.Accent := WUI_ACCENT_SYSTEM;
    var Base := Length(TWUIStyleManager.ContrastWarnings(NoAccent));
    var A := Hsl(RGB((Result.Accent shr 16) and $FF, (Result.Accent shr 8) and $FF, Result.Accent and $FF));
    while (Length(TWUIStyleManager.ContrastWarnings(Result)) > Base) and (A.L > 0.15) do
    begin
      A.L := A.L - 0.04;
      Result.Accent := HslToRgb24(A);
    end;
  end;
end;

class function TWUIVclStyleBridge.Generate(const AVclStyle: string): string;
begin
  if IsSystem(AVclStyle) then
    Exit(TWUIStyleManager.SystemStyleName);
  Result := TWUIStyleManager.Generate(SeedOf(AVclStyle));
end;

class procedure TWUIVclStyleBridge.Apply(const AVclStyle: string);
begin
  var Name := Generate(AVclStyle);
  FLastVclStyle := NameOf(AVclStyle);
  if IsSystem(AVclStyle) then
    WUISetAppTheme(wtDefault)
  else if IsDark(AVclStyle) then
    WUISetAppTheme(wtDark)
  else
    WUISetAppTheme(wtLight);
  TWUIStyleManager.SetStyle(Name);
end;

class procedure TWUIVclStyleBridge.SetFollow(const Value: Boolean);
begin
  if FFollow = Value then
    Exit;
  FFollow := Value;
  if Value then
  begin
    if FWatcher = nil then
    begin
      FWatcher := TVclStyleWatcher.CreateNew(nil);
      // hors des styles VCL : sinon chaque changement de style recrée sa fenêtre, et une
      // fiche cachée sans fenêtre ne reçoit plus le message suivant
      TVclStyleWatcher(FWatcher).StyleElements := [];
      TVclStyleWatcher(FWatcher).HandleNeeded;
    end;
    Apply;
  end
  else
    FreeAndNil(FWatcher);
end;

end.
