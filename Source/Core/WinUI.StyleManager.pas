{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   TWUIStyleManager : styles de l'application,         }
{   comme TStyleManager en VCL et FMX                   }
{                                                       }
{*******************************************************}

unit WinUI.StyleManager;

(*
  Un style est un ResourceDictionary XAML : couleurs des jetons Fluent par thème
  (ThemeDictionaries Light et Dark), couleur d'accent, et toute autre ressource
  (styles implicites, CornerRadius…). Rien n'est redessiné : les contrôles gardent leurs
  gabarits, leurs animations et leur accessibilité natifs ; seules les ressources que
  ces gabarits lisent changent. Le contraste élevé de Windows n'est jamais touché.

    <ResourceDictionary xmlns=… xmlns:x=…>
      <x:String x:Key="WUIStyleName">Ardoise</x:String>
      <Color x:Key="SystemAccentColor">#FF0F7B8A</Color>
      <ResourceDictionary.ThemeDictionaries>
        <ResourceDictionary x:Key="Light">
          <Color x:Key="SolidBackgroundFillColorBase">#FFE9EEF3</Color>
        </ResourceDictionary>
        <ResourceDictionary x:Key="Dark"> … </ResourceDictionary>
      </ResourceDictionary.ThemeDictionaries>
    </ResourceDictionary>

  Les pinceaux Fluent prennent la couleur de leur jeton à leur création, dans leur
  propre dictionnaire : redéfinir la couleur ne les change pas. Le kit génère donc,
  pour chaque jeton redéfini, ses pinceaux (TextFillColorPrimaryBrush) et ceux des
  contrôles qui en sont des alias (ButtonForeground…), dégradés compris. Appliqué
  fenêtre ouverte, le style est suivi d'un aller-retour de thème sur chaque racine
  (WUIRefreshThemeResources) : WinUI relit alors ses {ThemeResource}.
*)

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, Winapi.Windows,
  Winapi.CommonTypes, Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, WinUI.Interop;

type
  /// Graines d'un style généré (TWUIStyleManager.Generate) : quelques choix, dont le
  /// kit déduit les jetons Fluent des deux thèmes
  TWUIStyleSeed = record
    /// Nom du style (WUIStyleName)
    Name: string;
    /// Couleur d'accent $RRGGBB ; WUI_ACCENT_SYSTEM : celle de Windows
    Accent: Cardinal;
    /// Teinte des neutres (fonds, couches, cartes, remplissages et traits des
    /// contrôles), $RRGGBB : seule sa nuance compte ; WUI_ACCENT_SYSTEM : gris de Fluent
    Tint: Cardinal;
    /// Saturation des neutres teintés, de 0 (gris) à 1 ; 0,2 par défaut. Leur luminosité
    /// reste celle de Fluent : le contraste du texte est gardé
    TintStrength: Double;
    /// Profondeur des fonds en thème clair, de 0 à 1 (0 par défaut) : les fonds opaques de
    /// la fenêtre s'assombrissent jusqu'à 8 points de luminosité (les fonds acryliques des
    /// fenêtres surgissantes, deux fois moins), et la teinte devient bien visible. Les
    /// cartes et les contrôles, blancs translucides, ressortent alors davantage, comme
    /// dans Fluent. Le thème sombre ne change pas
    TintDepth: Double;
    /// Teinte aussi le texte, deux fois moins
    TintText: Boolean;
    /// Arrondi des contrôles en px (ControlCornerRadius ; fenêtres surgissantes : le
    /// double) ; -1 : celui de Fluent (4)
    CornerRadius: Integer;
    /// Police des contrôles (ContentControlThemeFontFamily) ; '' : celle de Fluent
    FontFamily: string;
    /// Graine sans remplacement (accent de Windows, gris et arrondis de Fluent)
    class function Create(const AName: string): TWUIStyleSeed; static;
    /// Graines en texte (accent=…;tint=…;…), gardées dans le XAML généré
    function ToString: string;
    /// Relit ToString ; False si le texte n'en est pas un
    class function TryParse(const AText: string; out ASeed: TWUIStyleSeed): Boolean; static;
  end;

  /// Couleurs ($RRGGBB) d'un style pour les aperçus du designer (thème clair), déjà
  /// posées sur le fond ; WUI_ACCENT_SYSTEM : le style ne change pas cette couleur
  TWUIStyleDesignColors = record
    Background, Card, Layer, Fill, FillAlt, Selected, Checked, Stroke, StrokeStrong,
    Text, TextSecondary, TextHint, Accent: Cardinal;
    /// Arrondi des contrôles (-1 : celui de Fluent)
    CornerRadius: Integer;
    /// Aucune couleur remplacée
    class function Empty: TWUIStyleDesignColors; static;
  end;

  TWUIStyleManager = class
  private class var
    FNames: TList<string>;                   // ordre d'enregistrement
    FStyles: TDictionary<string, string>;    // nom en majuscules -> XAML
    FActive: string;
    FAccentBefore: Cardinal;                 // accent d'avant le premier style à accent
    FStyleAccent: Boolean;                   // le style actif a imposé l'accent
    FScopes: TList<TPair<IInterface, string>>; // éléments à style de portée (réf. faible, nom)
    FDeferred: TList<TPair<IInterface, Boolean>>; // hors de l'arbre, en attente de Loaded (réf. faible, style à reprendre)
    FVersion: Integer;
  private
    class constructor Create;
    class destructor Destroy;
    class function Find(const AName: string; out AXaml: string): Boolean;
    class function GetActiveStyleName: string; static;
    class procedure Apply(const AName, AXaml: string);
    class procedure ReapplyScope(const AElement: IFrameworkElement; const AName: string);
    class procedure DeferUntilLoaded(const AElement: IFrameworkElement; AReapply: Boolean);
  public const
    /// Style natif de WinUI (Fluent), sans aucun remplacement
    SystemStyleName = 'Fluent';
  public
    /// Noms des styles disponibles : SystemStyleName, les styles fournis, puis ceux
    /// chargés par LoadFrom…
    class function StyleNames: TArray<string>;
    /// Enregistre un style ; son nom vient de <x:String x:Key="WUIStyleName">, sinon
    /// ADefaultName. Renvoie le nom. Un style de même nom est remplacé.
    class function LoadFromString(const AXaml: string; const ADefaultName: string = ''): string;
    /// Fichier .xaml (UTF-8) ; nom par défaut : celui du fichier sans extension
    class function LoadFromFile(const AFileName: string): string;
    /// Ressource RCDATA (StyleOcean RCDATA "Ocean.xaml") ; nom par défaut : AResName
    class function LoadFromResource(const AResName: string; AInstance: HINST = 0): string;
    /// Style de toute l'application. Avant le démarrage de WinUI : appliqué au
    /// démarrage. Pendant : appliqué aussitôt aux fenêtres ouvertes et aux suivantes.
    /// EWUIStyleError si le style est inconnu ou refusé par WinUI.
    class procedure SetStyle(const AName: string);
    /// Comme SetStyle ; False en cas d'échec (erreur affichée si AShowErrorDialog)
    class function TrySetStyle(const AName: string; AShowErrorDialog: Boolean = True): Boolean;
    /// XAML d'un style enregistré ('' pour SystemStyleName ou un nom inconnu)
    class function StyleXaml(const AName: string): string;
    /// Dictionnaire complet d'un style (couleurs, pinceaux générés, ressources du
    /// style), construit à partir des ressources Fluent de l'application : WinUI démarré
    class function BuildDictionary(const AXaml: string): IResourceDictionary;
    /// XAML du style que donnent les graines (enregistrable en .xaml, LoadFromFile)
    class function GenerateXaml(const ASeed: TWUIStyleSeed): string;
    /// Génère le style et l'enregistre (LoadFromString) ; renvoie son nom
    class function Generate(const ASeed: TWUIStyleSeed): string;
    /// Contrastes insuffisants (WCAG, 4,5:1) du style que donnent les graines : texte
    /// principal et secondaire sur le fond, texte des boutons Accent ; vide si tout va bien
    class function ContrastWarnings(const ASeed: TWUIStyleSeed): TArray<string>;
    class property ActiveStyleName: string read GetActiveStyleName;

    { Styles de portée : une fiche, une page, un panneau ou une zone TWUIHost prend un
      autre style que l'application (propriété StyleName des composants du kit) }

    /// True si AName est SystemStyleName ou un style enregistré
    class function StyleExists(const AName: string): Boolean;
    /// Dictionnaire d'un style pour une portée : complet (tout jeton que le style ne
    /// redéfinit pas reprend sa couleur Fluent, comme les arrondis et la police), pour
    /// ne rien hériter du style de l'application. Un style sans accent garde celui de
    /// l'application ; SystemStyleName prend celui de Windows. WinUI démarré
    class function ScopeDictionary(const AName: string): IResourceDictionary;
    /// Pose le style AName sur AElement et ses descendants ('' : celui de l'application ;
    /// nom inconnu : ignoré). L'élément relit aussitôt ses ressources de thème ; il est
    /// repris si le style est rechargé (LoadFromString du même nom)
    class procedure ApplyToElement(const AElement: IFrameworkElement; const AName: string);
    /// Couleurs du style AName pour les aperçus du designer (sans WinUI) ; '' ou
    /// SystemStyleName : aucune couleur remplacée
    class function DesignColors(const AName: string): TWUIStyleDesignColors;
    /// Couleurs pour le designer d'un XAML de style (pas forcément enregistré)
    class function DesignColorsOfXaml(const AXaml: string): TWUIStyleDesignColors;
    /// Nom d'un XAML de style (<x:String x:Key="WUIStyleName">), '' s'il n'en a pas
    class function XamlStyleName(const AXaml: string): string;
    /// Graines gardées dans un XAML de style généré
    class function TryGetSeedOfXaml(const AXaml: string; out ASeed: TWUIStyleSeed): Boolean;
    /// Graines d'un style généré (gardées dans son XAML) ; False pour un style écrit à la main
    class function TryGetSeed(const AName: string; out ASeed: TWUIStyleSeed): Boolean;
    /// Augmente à chaque enregistrement de style (aperçus du designer à recalculer)
    class property Version: Integer read FVersion;
  end;

implementation

uses
  System.Math, System.RegularExpressions, Winapi.WinRT, Winapi.Foundation.Collections, Winapi.UI, WinUI.Xaml.Lang,
  WinUI.StyleTokens, WinUI.Design;

const
  STYLE_NAME_KEY = 'WUIStyleName';
  STYLE_SEED_KEY = 'WUIStyleSeed';
  SCOPE_KEY = 'WUIScopeStyle';

  sStyleNotFound: TXamlText = (
    EN: 'Style "%s" not found';
    FR: 'Style « %s » introuvable';
    DE: 'Stil "%s" nicht gefunden';
    JA: 'スタイル "%s" が見つかりません');
  sStyleNoName: TXamlText = (
    EN: 'Style without a name: add <x:String x:Key="WUIStyleName">…</x:String>';
    FR: 'Style sans nom : ajoutez <x:String x:Key="WUIStyleName">…</x:String>';
    DE: 'Stil ohne Namen: <x:String x:Key="WUIStyleName">…</x:String> hinzufügen';
    JA: '名前のないスタイルです: <x:String x:Key="WUIStyleName">…</x:String> を追加してください');
  sThemeLight: TXamlText = (EN: 'light theme'; FR: 'thème clair'; DE: 'helles Design'; JA: 'ライト テーマ');
  sThemeDark: TXamlText = (EN: 'dark theme'; FR: 'thème sombre'; DE: 'dunkles Design'; JA: 'ダーク テーマ');
  sContrastText: TXamlText = (
    EN: '%s: text contrast on the background %.1f:1 (4.5:1 recommended)';
    FR: '%s : contraste du texte sur le fond %.1f:1 (4,5:1 recommandé)';
    DE: '%s: Textkontrast auf dem Hintergrund %.1f:1 (4,5:1 empfohlen)';
    JA: '%s: 背景上のテキストのコントラスト %.1f:1 (4.5:1 を推奨)');
  sContrastAccent: TXamlText = (
    EN: '%s: text contrast on the accent color %.1f:1 (4.5:1 recommended)';
    FR: '%s : contraste du texte sur la couleur d''accent %.1f:1 (4,5:1 recommandé)';
    DE: '%s: Textkontrast auf der Akzentfarbe %.1f:1 (4,5:1 empfohlen)';
    JA: '%s: アクセント カラー上のテキストのコントラスト %.1f:1 (4.5:1 を推奨)');
  sStyleXamlError: TXamlText = (
    EN: 'Style "%s": %s';
    FR: 'Style « %s » : %s';
    DE: 'Stil "%s": %s';
    JA: 'スタイル "%s": %s');




function Argb(const C: Winapi.CommonTypes.Color): Cardinal;
begin
  Result := (Cardinal(C.A) shl 24) or (Cardinal(C.R) shl 16) or (Cardinal(C.G) shl 8) or C.B;
end;

function Hex(V: Cardinal): string;
begin
  Result := '#' + IntToHex(V, 8);
end;

function Num(V: Double): string;
begin
  Result := FloatToStr(V, TFormatSettings.Invariant);
end;

function MapOf(const D: IResourceDictionary): IMap_2__IInspectable__IInspectable;
begin
  Result := D as IMap_2__IInspectable__IInspectable;
end;

function ColorValue(const V: IInspectable; out AArgb: Cardinal): Boolean;
var
  R: IReference_1__Color;
begin
  Result := Supports(V, IReference_1__Color, R);
  if Result then
    AArgb := Argb(Winapi.CommonTypes.Color(R.Value));
end;

// Clés de ADict (premier niveau), dans l'ordre du parcours
function KeysOf(const ADict: IResourceDictionary): TArray<string>;
begin
  Result := nil;
  var It := (ADict as IIterable_1__IKeyValuePair_2__IInspectable__IInspectable).First;
  while It.HasCurrent do
  begin
    var K := WUIUnboxString(It.Current.Key);
    if K <> '' then
      Result := Result + [K];
    It.MoveNext;
  end;
end;

// Dictionnaire de thème AKeys (premier trouvé) de ADict, nil sinon
function ThemeDict(const ADict: IResourceDictionary; const AKeys: array of string): IResourceDictionary;
begin
  Result := nil;
  var TD := ADict.ThemeDictionaries;
  for var K in AKeys do
  begin
    var BK := WUIBoxString(K);
    if TD.HasKey(BK) then
      Exit(TD.Lookup(BK) as IResourceDictionary);
  end;
end;

var
  GFluentColors: array[Boolean] of TDictionary<string, Cardinal>;   // StyleColorTable, par thème

// Couleur d'origine du jeton Fluent AToken dans le thème (StyleColorTable)
function FluentColor(ADark: Boolean; const AToken: string; out AArgb: Cardinal): Boolean;
begin
  if GFluentColors[False] = nil then
    for var Dark := False to True do
    begin
      GFluentColors[Dark] := TDictionary<string, Cardinal>.Create;
      for var E in StyleColorTable do
      begin
        var V := E.Light;
        if Dark then
          V := E.Dark;
        if V <> '' then
          GFluentColors[Dark].Add(E.Key, StrToUInt('$' + V));
      end;
    end;
  Result := GFluentColors[ADark].TryGetValue(AToken, AArgb);
end;

// Pinceaux et couleurs d'un thème dont la couleur vient d'un jeton redéfini par
// AOverrides (nom de jeton -> ARGB), d'après la table des pinceaux Fluent
// (WinUI.StyleTokens.inc). Rien n'est lu dans les dictionnaires de Fluent : une
// ressource d'un thème non affiché y serait créée avec les références du thème affiché,
// et le resterait (fiche passée ensuite en sombre : pinceaux du thème clair).
// AOwn : clés que le style définit lui-même (jamais générées : le style l'emporte).
function GenerateTheme(ADark: Boolean; AOverrides: TDictionary<string, Cardinal>;
  AOwn: TDictionary<string, Boolean>): string;
var
  SB: TStringBuilder;

  // premier jeton redéfini de la chaîne 'Jeton|AliasDuJeton…'
  function TokenNew(const AChain: string; out ANew: Cardinal): Boolean;
  begin
    for var T in AChain.Split(['|']) do
      if (T <> '') and AOverrides.TryGetValue(T, ANew) then
        Exit(True);
    Result := False;
  end;

  // couleur d'un arrêt : '#AARRGGBB' littéral, ou jetons (redéfini, sinon Fluent)
  function StopColor(const AChain: string; out AColor: Cardinal; out AChanged: Boolean): Boolean;
  begin
    AChanged := False;
    if AChain.StartsWith('#') then
    begin
      AColor := StrToUInt('$' + AChain.Substring(1));
      Exit(True);
    end;
    if TokenNew(AChain, AColor) then
    begin
      AChanged := True;
      Exit(True);
    end;
    for var T in AChain.Split(['|']) do
      if FluentColor(ADark, T, AColor) then
        Exit(True);
    Result := False;
  end;

  procedure EmitSolid(const AKey: string; ANew: Cardinal; const AOpacity: string);
  begin
    SB.Append('<SolidColorBrush x:Key="').Append(AKey).Append('" Color="').Append(Hex(ANew)).Append('"');
    if AOpacity <> '' then
      SB.Append(' Opacity="').Append(AOpacity).Append('"');
    SB.Append('/>');
  end;

  // Mapping;Départ;Arrivée;Opacity;ScaleX,ScaleY,CenterX,CenterY;offset=jetons;…
  procedure EmitGradient(const AKey, ADesc: string);
  begin
    var Parts := ADesc.Split([';']);
    if Length(Parts) < 6 then
      Exit;
    var Stops := TStringBuilder.Create;
    try
      var Changed := False;
      for var I := 5 to High(Parts) do
      begin
        var P := Parts[I].IndexOf('=');
        if P < 0 then
          Exit;
        var C: Cardinal;
        var Ch: Boolean;
        if not StopColor(Parts[I].Substring(P + 1), C, Ch) then
          Exit;   // couleur d'arrêt inconnue : dégradé laissé à Fluent
        Changed := Changed or Ch;
        Stops.Append('<GradientStop Offset="').Append(Parts[I].Substring(0, P)).Append('" Color="')
          .Append(Hex(C)).Append('"/>');
      end;
      if not Changed then
        Exit;
      SB.Append('<LinearGradientBrush x:Key="').Append(AKey).Append('" MappingMode="').Append(Parts[0])
        .Append('" StartPoint="').Append(Parts[1]).Append('" EndPoint="').Append(Parts[2]).Append('"');
      if Parts[3] <> '' then
        SB.Append(' Opacity="').Append(Parts[3]).Append('"');
      SB.Append('>');
      var Sc := Parts[4].Split([',']);
      if Length(Sc) = 4 then
        SB.Append('<LinearGradientBrush.RelativeTransform><ScaleTransform ScaleX="').Append(Sc[0])
          .Append('" ScaleY="').Append(Sc[1]).Append('" CenterX="').Append(Sc[2])
          .Append('" CenterY="').Append(Sc[3]).Append('"/></LinearGradientBrush.RelativeTransform>');
      SB.Append('<LinearGradientBrush.GradientStops>').Append(Stops.ToString)
        .Append('</LinearGradientBrush.GradientStops></LinearGradientBrush>');
    finally
      Stops.Free;
    end;
  end;

  // Teinte;TintOpacity;Repli;TintLuminosityOpacity : pinceau acrylique (listes
  // déroulantes, bulles, suggestions…) recopié si sa teinte ou son repli change
  procedure EmitAcrylic(const AKey, ADesc: string);
  begin
    var Parts := ADesc.Split([';']);
    if Length(Parts) < 4 then
      Exit;
    var Tint, Fallback: Cardinal;
    var ChT, ChF: Boolean;
    if not StopColor(Parts[0], Tint, ChT) or not StopColor(Parts[2], Fallback, ChF) then
      Exit;
    if not (ChT or ChF) then
      Exit;
    SB.Append('<AcrylicBrush x:Key="').Append(AKey).Append('" TintColor="').Append(Hex(Tint))
      .Append('" FallbackColor="').Append(Hex(Fallback)).Append('"');
    if Parts[1] <> '' then
      SB.Append(' TintOpacity="').Append(Parts[1]).Append('"');
    if Parts[3] <> '' then
      SB.Append(' TintLuminosityOpacity="').Append(Parts[3]).Append('"');
    SB.Append('/>');
  end;

begin
  SB := TStringBuilder.Create;
  try
    for var E in WUIDesignTokens do
    begin
      if AOwn.ContainsKey(E.Key) then
        Continue;
      if E.Kind = 'G' then
      begin
        var Desc := E.LightDetail;
        if ADark then
          Desc := E.DarkDetail;
        if Desc <> '' then
          EmitGradient(E.Key, Desc);
      end
      else if E.Kind = 'A' then
      begin
        var Desc := E.LightDetail;
        if ADark then
          Desc := E.DarkDetail;
        if Desc <> '' then
          EmitAcrylic(E.Key, Desc);
      end
      else
      begin
        var Chain := E.Light;
        var Op := E.LightOpacity;
        if ADark then
        begin
          Chain := E.Dark;
          Op := E.DarkOpacity;
        end;
        var N: Cardinal;
        if (Chain <> '') and TokenNew(Chain, N) then
          EmitSolid(E.Key, N, Op);
      end;
    end;
    // couleurs des jetons (pour les pinceaux que les gabarits créent eux-mêmes)
    for var P in AOverrides do
      if not AOwn.ContainsKey(P.Key) then
        SB.Append('<Color x:Key="').Append(P.Key).Append('">').Append(Hex(P.Value)).Append('</Color>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

// Couleurs des jetons Fluent (StyleColorTable) d'un dictionnaire du style -> AOverrides ;
// toutes ses autres clés -> AOwn. Une couleur dont la clé n'est pas un jeton (couleur de
// skin, couleur de l'auteur) reste au style : elle n'est ni régénérée ni recopiée.
procedure ReadStyleColors(const ADict: IResourceDictionary; AOverrides: TDictionary<string, Cardinal>;
  AOwn: TDictionary<string, Boolean>);
begin
  if ADict = nil then
    Exit;
  var Map := MapOf(ADict);
  for var K in KeysOf(ADict) do
  begin
    if K.StartsWith('SystemAccentColor') or (K = STYLE_NAME_KEY) or (K = STYLE_SEED_KEY) then
      Continue;   // accent : WUISetAccentColor (nuances calculées)
    var C, Fluent: Cardinal;
    if (FluentColor(False, K, Fluent) or FluentColor(True, K, Fluent))
      and ColorValue(Map.Lookup(WUIBoxString(K)), C) then
      AOverrides.AddOrSetValue(K, C)
    else
      AOwn.AddOrSetValue(K, True);   // pinceau ou ressource écrits par l'auteur du style
  end;
end;

// Clés que le XAML d'un style définit lui-même (pinceaux d'une skin…), hors nom, graines
// et accent : le dictionnaire d'accent ne doit pas les régénérer
function StyleOwnKeys(const AXaml: string): TArray<string>;
begin
  Result := nil;
  for var M in TRegEx.Matches(AXaml, 'x:Key\s*=\s*"([^"]+)"') do
  begin
    var K := M.Groups[1].Value;
    if (K <> STYLE_NAME_KEY) and (K <> STYLE_SEED_KEY) and not K.StartsWith('SystemAccentColor') then
      Result := Result + [K];
  end;
end;

// Couleur d'accent du style ($RRGGBB), WUI_ACCENT_SYSTEM s'il n'en donne pas
function StyleAccent(const AXaml: string): Cardinal;
begin
  Result := WUI_ACCENT_SYSTEM;
  var M := TRegEx.Match(AXaml, 'x:Key\s*=\s*"SystemAccentColor"[^>]*>\s*#([0-9A-Fa-f]{6,8})\s*<');
  if M.Success then
    Result := StrToInt('$' + M.Groups[1].Value) and $FFFFFF;
end;

function StyleName(const AXaml: string): string;
begin
  Result := '';
  var M := TRegEx.Match(AXaml, 'x:Key\s*=\s*"' + STYLE_NAME_KEY + '"[^>]*>\s*([^<]+?)\s*<');
  if M.Success then
    Result := M.Groups[1].Value;
end;

{ Générateur de styles (graines) }

type
  THsl = record
    H, S, L: Double;   // H en degrés, S et L de 0 à 1
  end;

function RgbToHsl(ARgb: Cardinal): THsl;
begin
  var R := ((ARgb shr 16) and $FF) / 255;
  var G := ((ARgb shr 8) and $FF) / 255;
  var B := (ARgb and $FF) / 255;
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

// Arrondi identique en Win32 (calcul x87 en précision étendue) et en Win64 (double) :
// une valeur à quelques 1e-16 de n,5 tomberait d'un côté ou de l'autre selon la plateforme.
function StableRound(V: Double): Integer;
begin
  Result := Round(V + 1E-9);
end;

function HslToRgb(const C: THsl): Cardinal;

  function Hue(P, Q, T: Double): Double;
  begin
    if T < 0 then T := T + 1;
    if T > 1 then T := T - 1;
    if T < 1 / 6 then Exit(P + (Q - P) * 6 * T);
    if T < 1 / 2 then Exit(Q);
    if T < 2 / 3 then Exit(P + (Q - P) * (2 / 3 - T) * 6);
    Result := P;
  end;

  function Byte255(V: Double): Cardinal;
  begin
    Result := Cardinal(EnsureRange(StableRound(V * 255), 0, 255));
  end;

var
  R, G, B: Double;
begin
  if C.S <= 0 then
  begin
    R := C.L; G := C.L; B := C.L;
  end
  else
  begin
    var Q := IfThen(C.L < 0.5, C.L * (1 + C.S), C.L + C.S - C.L * C.S);
    var P := 2 * C.L - Q;
    var H := C.H / 360;
    R := Hue(P, Q, H + 1 / 3);
    G := Hue(P, Q, H);
    B := Hue(P, Q, H - 1 / 3);
  end;
  Result := (Byte255(R) shl 16) or (Byte255(G) shl 8) or Byte255(B);
end;

// Luminance relative (WCAG) d'une couleur $RRGGBB
function Luminance(ARgb: Cardinal): Double;

  function Lin(C: Cardinal): Double;
  begin
    var V := C / 255;
    if V <= 0.03928 then
      Result := V / 12.92
    else
      Result := Power((V + 0.055) / 1.055, 2.4);
  end;

begin
  Result := 0.2126 * Lin((ARgb shr 16) and $FF) + 0.7152 * Lin((ARgb shr 8) and $FF) +
    0.0722 * Lin(ARgb and $FF);
end;

// AArgb (avec son alpha) posé sur AUnder (opaque) : couleur affichée $RRGGBB
function Composite(AArgb, AUnder: Cardinal): Cardinal;
begin
  var A := (AArgb shr 24) / 255;
  Result := 0;
  for var Shift in [16, 8, 0] do
  begin
    var F := (AArgb shr Shift) and $FF;
    var U := (AUnder shr Shift) and $FF;
    Result := Result or (Cardinal(StableRound(F * A + U * (1 - A))) shl Shift);
  end;
end;

function XmlText(const S: string): string;
begin
  Result := S.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;');
end;

const
  // Jetons neutres que la teinte colore : fonds, couches, cartes, remplissages et
  // traits des contrôles. Les voiles translucides (blanc ou noir à faible opacité)
  // restent neutres : ils prennent la teinte du fond sur lequel ils sont posés.
  NEUTRAL_PREFIXES: array[0..14] of string = ('SolidBackgroundFillColor', 'LayerFillColor',
    'LayerOnMica', 'LayerOnAcrylic', 'CardBackgroundFillColor', 'ControlFillColor',
    'ControlSolidFillColor', 'ControlAltFillColor', 'ControlStrongFillColor', 'SubtleFillColor',
    'ControlStrokeColor', 'CardStrokeColor', 'SurfaceStrokeColor',
    // fonds acryliques (listes déroulantes, bulles, suggestions) : teinte et repli
    'AcrylicBackgroundFillColor', 'AcrylicInAppFillColor');
  TEXT_PREFIXES: array[0..0] of string = ('TextFillColor');

function HasPrefix(const AKey: string; const APrefixes: array of string): Boolean;
begin
  for var P in APrefixes do
    if AKey.StartsWith(P) then
      Exit(True);
  Result := False;
end;

// Couleur neutre AArgb teintée : teinte de ATint, saturation ASaturation, luminosité
// d'origine (le contraste avec le texte est gardé). Une couleur déjà colorée est laissée.
function TintNeutral(AArgb, ATint: Cardinal; ASaturation: Double): Cardinal;
begin
  var C := RgbToHsl(AArgb and $FFFFFF);
  if C.S > 0.08 then
    Exit(AArgb);
  var T := RgbToHsl(ATint);
  C.H := T.H;
  C.S := EnsureRange(ASaturation, 0, 1);
  Result := (AArgb and $FF000000) or HslToRgb(C);
end;

function FluentTableColor(ADark: Boolean; const AKey: string): Cardinal;
begin
  if not FluentColor(ADark, AKey, Result) then
    Result := 0;
end;

{ TWUIStyleSeed }

class function TWUIStyleSeed.Create(const AName: string): TWUIStyleSeed;
begin
  Result.Name := AName;
  Result.Accent := WUI_ACCENT_SYSTEM;
  Result.Tint := WUI_ACCENT_SYSTEM;
  Result.TintStrength := 0.25;
  Result.TintDepth := 0;
  Result.TintText := False;
  Result.CornerRadius := -1;
  Result.FontFamily := '';
end;

function TWUIStyleSeed.ToString: string;

  function C(V: Cardinal): string;
  begin
    if V = WUI_ACCENT_SYSTEM then
      Result := 'system'
    else
      Result := IntToHex(V and $FFFFFF, 6);
  end;

begin
  Result := Format('accent=%s;tint=%s;strength=%s;depth=%s;text=%d;radius=%d;font=%s',
    [C(Accent), C(Tint),
     Num(TintStrength), Num(TintDepth), Ord(TintText), CornerRadius, FontFamily]);
end;

class function TWUIStyleSeed.TryParse(const AText: string; out ASeed: TWUIStyleSeed): Boolean;

  function Color(const V: string): Cardinal;
  begin
    if SameText(V, 'system') then
      Result := WUI_ACCENT_SYSTEM
    else
      Result := StrToUInt('$' + V) and $FFFFFF;
  end;

begin
  ASeed := TWUIStyleSeed.Create('');
  Result := False;
  try
    for var Part in AText.Split([';']) do
    begin
      var P := Part.IndexOf('=');
      if P <= 0 then
        Continue;
      var K := Trim(Part.Substring(0, P)).ToLower;
      var V := Trim(Part.Substring(P + 1));
      if K = 'accent' then
        ASeed.Accent := Color(V)
      else if K = 'tint' then
        ASeed.Tint := Color(V)
      else if K = 'strength' then
        ASeed.TintStrength := StrToFloat(V, TFormatSettings.Invariant)
      else if K = 'depth' then
        ASeed.TintDepth := StrToFloat(V, TFormatSettings.Invariant)
      else if K = 'text' then
        ASeed.TintText := V = '1'
      else if K = 'radius' then
        ASeed.CornerRadius := StrToInt(V)
      else if K = 'font' then
        ASeed.FontFamily := V
      else
        Continue;
      Result := True;
    end;
  except
    Result := False;
  end;
end;

// Couleurs des jetons d'un thème générées par la graine (jeton -> ARGB)
procedure SeedColors(const ASeed: TWUIStyleSeed; ADark: Boolean; AOut: TDictionary<string, Cardinal>);
begin
  if ASeed.Tint = WUI_ACCENT_SYSTEM then
    Exit;
  var Tint := ASeed.Tint and $FFFFFF;
  var Sat := EnsureRange(ASeed.TintStrength, 0, 1);
  for var E in StyleColorTable do
  begin
    var V := E.Light;
    if ADark then
      V := E.Dark;
    if V = '' then
      Continue;
    var S: Double;
    if HasPrefix(E.Key, NEUTRAL_PREFIXES) then
      S := Sat
    else if ASeed.TintText and HasPrefix(E.Key, TEXT_PREFIXES) then
      S := Sat * 0.5
    else
      Continue;
    var Old := StrToUInt('$' + V);
    var New := TintNeutral(Old, Tint, S);
    // profondeur (thème clair), cartes et couches : leur blanc translucide prend la teinte,
    // un peu assombri (trois fois moins que le fond : elles restent plus claires que lui)
    if not ADark and (ASeed.TintDepth > 0) and ((New shr 24) < $FF) and
       (E.Key.StartsWith('CardBackgroundFillColor') or E.Key.StartsWith('LayerFillColor') or
        E.Key.StartsWith('LayerOnMica')) then
    begin
      var C := RgbToHsl(New and $FFFFFF);
      if (C.L > 0.9) and (C.S <= 0.08) then
      begin
        C.H := RgbToHsl(Tint).H;
        C.S := Sat;
        C.L := C.L - 0.035 * EnsureRange(ASeed.TintDepth, 0, 1);
        New := (New and $FF000000) or HslToRgb(C);
      end;
    end;
    // profondeur (thème clair) : fonds opaques de la fenêtre plus sombres, fonds
    // acryliques deux fois moins ; ni les voiles translucides ni les contrôles
    if not ADark and (ASeed.TintDepth > 0) and (New <> Old) and ((New shr 24) = $FF) then
    begin
      var Depth := 0.0;
      if E.Key.StartsWith('SolidBackgroundFillColor') then
        Depth := 0.08
      else if E.Key.StartsWith('AcrylicBackgroundFillColor') or E.Key.StartsWith('AcrylicInAppFillColor') then
        Depth := 0.04;
      if Depth > 0 then
      begin
        var C := RgbToHsl(New and $FFFFFF);
        C.L := EnsureRange(C.L - Depth * EnsureRange(ASeed.TintDepth, 0, 1), 0, 1);
        New := $FF000000 or HslToRgb(C);
      end;
    end;
    if New <> Old then
      AOut.AddOrSetValue(E.Key, New);
  end;
end;

class function TWUIStyleManager.GenerateXaml(const ASeed: TWUIStyleSeed): string;
var
  SB: TStringBuilder;
begin
  if ASeed.Name = '' then
    raise EWUIStyleError.Create(XT(sStyleNoName));
  SB := TStringBuilder.Create;
  try
    SB.Append('<ResourceDictionary ').Append(WUI_XMLNS).Append('>');
    SB.Append('<x:String x:Key="').Append(STYLE_NAME_KEY).Append('">').Append(XmlText(ASeed.Name))
      .Append('</x:String>');
    // graines : le style se rouvre dans un éditeur (TryGetSeed)
    SB.Append('<x:String x:Key="').Append(STYLE_SEED_KEY).Append('">').Append(XmlText(ASeed.ToString))
      .Append('</x:String>');
    if ASeed.Accent <> WUI_ACCENT_SYSTEM then
      SB.Append('<Color x:Key="SystemAccentColor">').Append(Hex($FF000000 or (ASeed.Accent and $FFFFFF)))
        .Append('</Color>');
    // arrondis : contrôles, et fenêtres surgissantes deux fois plus (comme Fluent : 4 et 8)
    if ASeed.CornerRadius >= 0 then
      SB.Append('<CornerRadius x:Key="ControlCornerRadius">').Append(ASeed.CornerRadius)
        .Append('</CornerRadius><CornerRadius x:Key="OverlayCornerRadius">').Append(ASeed.CornerRadius * 2)
        .Append('</CornerRadius>');
    if ASeed.FontFamily <> '' then
      SB.Append('<FontFamily x:Key="ContentControlThemeFontFamily">').Append(XmlText(ASeed.FontFamily))
        .Append('</FontFamily>');
    var Colors := TDictionary<string, Cardinal>.Create;
    try
      SB.Append('<ResourceDictionary.ThemeDictionaries>');
      for var Dark := False to True do
      begin
        Colors.Clear;
        SeedColors(ASeed, Dark, Colors);
        if Dark then
          SB.Append('<ResourceDictionary x:Key="Dark">')
        else
          SB.Append('<ResourceDictionary x:Key="Light">');
        // ordre stable (celui de la table), pour un XAML lisible et comparable
        for var E in StyleColorTable do
        begin
          var C: Cardinal;
          if Colors.TryGetValue(E.Key, C) then
            SB.Append('<Color x:Key="').Append(E.Key).Append('">').Append(Hex(C)).Append('</Color>');
        end;
        SB.Append('</ResourceDictionary>');
      end;
      SB.Append('</ResourceDictionary.ThemeDictionaries>');
    finally
      Colors.Free;
    end;
    SB.Append('</ResourceDictionary>');
    // un élément par ligne : lisible dans un .xaml ou un .dfm (TWUIStyleBook)
    Result := SB.ToString.Replace('><', '>'#13#10'<');
  finally
    SB.Free;
  end;
end;

class function TWUIStyleManager.Generate(const ASeed: TWUIStyleSeed): string;
begin
  Result := LoadFromString(GenerateXaml(ASeed));
end;

class function TWUIStyleManager.ContrastWarnings(const ASeed: TWUIStyleSeed): TArray<string>;
const
  MIN_RATIO = 4.5;

  function Ratio(A, B: Cardinal): Double;
  begin
    var L1 := Luminance(A);
    var L2 := Luminance(B);
    Result := (Max(L1, L2) + 0.05) / (Min(L1, L2) + 0.05);
  end;

begin
  Result := nil;
  var Colors := TDictionary<string, Cardinal>.Create;
  try
    for var Dark := False to True do
    begin
      Colors.Clear;
      SeedColors(ASeed, Dark, Colors);
      var Theme := XT(sThemeLight);
      if Dark then
        Theme := XT(sThemeDark);
      // texte principal sur le fond de la fenêtre et sur une carte
      var Bg, Text: Cardinal;
      if not Colors.TryGetValue('SolidBackgroundFillColorBase', Bg) then
        Bg := FluentTableColor(Dark, 'SolidBackgroundFillColorBase');
      if not Colors.TryGetValue('TextFillColorPrimary', Text) then
        Text := FluentTableColor(Dark, 'TextFillColorPrimary');
      var R := Ratio(Composite(Text, Bg and $FFFFFF), Bg and $FFFFFF);
      // texte secondaire aussi : le premier à souffrir d'un fond plus sombre (TintDepth)
      var Text2: Cardinal;
      if not Colors.TryGetValue('TextFillColorSecondary', Text2) then
        Text2 := FluentTableColor(Dark, 'TextFillColorSecondary');
      R := Min(R, Ratio(Composite(Text2, Bg and $FFFFFF), Bg and $FFFFFF));
      if R < MIN_RATIO then
        Result := Result + [Format(XT(sContrastText), [Theme, R])];
      // texte sur l'accent (boutons Accent) : nuance Dark1 en clair, Light2 en sombre
      if ASeed.Accent <> WUI_ACCENT_SYSTEM then
      begin
        var Shades := WUIAccentShades(ASeed.Accent);
        var Fill := Shades[4];
        if Dark then
          Fill := Shades[2];
        var OnAccent := FluentTableColor(Dark, 'TextOnAccentFillColorPrimary');
        R := Ratio(Composite(OnAccent, Fill), Fill);
        if R < MIN_RATIO then
          Result := Result + [Format(XT(sContrastAccent), [Theme, R])];
      end;
    end;
  finally
    Colors.Free;
  end;
end;

{ TWUIStyleManager }

class constructor TWUIStyleManager.Create;
begin
  FNames := TList<string>.Create;
  FStyles := TDictionary<string, string>.Create;
  FActive := SystemStyleName;
  FAccentBefore := WUI_ACCENT_SYSTEM;
  FScopes := TList<TPair<IInterface, string>>.Create;
  FDeferred := TList<TPair<IInterface, Boolean>>.Create;
  // styles fournis, générés : neutres teintés et accent
  var Seed := TWUIStyleSeed.Create('Slate');
  Seed.Accent := $0F7B8A;
  Seed.Tint := $4A6E8F;
  Seed.TintStrength := 0.22;
  Seed.TintDepth := 0.6;
  Generate(Seed);
  Seed := TWUIStyleSeed.Create('Sand');
  Seed.Accent := $9A4F14;
  Seed.Tint := $A6824F;
  Seed.TintStrength := 0.3;
  Seed.TintDepth := 0.6;
  Generate(Seed);
end;

class destructor TWUIStyleManager.Destroy;
begin
  WUIStyleBuilder := nil;
  FreeAndNil(GFluentColors[False]);
  FreeAndNil(GFluentColors[True]);
  FStyles.Free;
  FNames.Free;
  FreeAndNil(FScopes);     // nil : un Loaded en attente qui arrive après ne fait rien
  FreeAndNil(FDeferred);
end;

class function TWUIStyleManager.Find(const AName: string; out AXaml: string): Boolean;
begin
  Result := FStyles.TryGetValue(AnsiUpperCase(AName), AXaml);
end;

class function TWUIStyleManager.StyleNames: TArray<string>;
begin
  Result := [SystemStyleName] + FNames.ToArray;
end;

class function TWUIStyleManager.StyleXaml(const AName: string): string;
begin
  if not Find(AName, Result) then
    Result := '';
end;

class function TWUIStyleManager.GetActiveStyleName: string;
begin
  Result := FActive;
end;

class function TWUIStyleManager.LoadFromString(const AXaml, ADefaultName: string): string;
begin
  Result := StyleName(AXaml);
  if Result = '' then
    Result := ADefaultName;
  if Result = '' then
    raise EWUIStyleError.Create(XT(sStyleNoName));
  if SameText(Result, SystemStyleName) then
    raise EWUIStyleError.CreateFmt(XT(sStyleXamlError), [Result, SystemStyleName]);
  var Key := AnsiUpperCase(Result);
  if not FStyles.ContainsKey(Key) then
    FNames.Add(Result);
  FStyles.AddOrSetValue(Key, AXaml);
  Inc(FVersion);
  // style actif rechargé : appliqué de nouveau
  if SameText(Result, FActive) then
    Apply(Result, AXaml);
  // portées qui l'utilisent : reprises
  if (FScopes <> nil) and (FScopes.Count > 0) and (WUIAppResources <> nil) then
    for var Pair in FScopes.ToArray do
      if SameText(Pair.Value, Result) then
      begin
        var FE: IFrameworkElement;
        if Supports(WUIResolveWeak(Pair.Key), IFrameworkElement, FE) then
          try
            ReapplyScope(FE, Result);
          except
          end;
      end;
end;

// Portée reprise après un rechargement du style. Un élément hors de l'arbre (page
// quittée, pas encore libérée) n'est pas touché : il reprend le style à son prochain
// Loaded (page en cache), ou jamais s'il est libéré avant.
class procedure TWUIStyleManager.ReapplyScope(const AElement: IFrameworkElement; const AName: string);
begin
  if AElement.IsLoaded then
    ApplyToElement(AElement, AName)
  else
    DeferUntilLoaded(AElement, True);
end;

// Relecture des ressources d'un élément hors de l'arbre reportée à son prochain Loaded.
// Hors de l'arbre, changer ses ressources de thème (bascule de RequestedTheme) fait
// réévaluer les états visuels de ses contrôles sans parent de modèle : une liaison
// TemplatedParent y donne une valeur vide et WinUI plante (Expander, CommandBar :
// ValidateCornerRadiusValue). AReapply : le style suivi est réappliqué (rechargé
// entre-temps), sinon les ressources de thème sont seulement relues.
class procedure TWUIStyleManager.DeferUntilLoaded(const AElement: IFrameworkElement; AReapply: Boolean);
begin
  for var I := 0 to FDeferred.Count - 1 do
    if WUISameObject(WUIResolveWeak(FDeferred[I].Key), AElement) then
    begin
      // déjà en attente : la reprise du style l'emporte
      if AReapply and not FDeferred[I].Value then
        FDeferred[I] := TPair<IInterface, Boolean>.Create(FDeferred[I].Key, True);
      Exit;
    end;
  var Ref := WUIWeakRef(AElement);
  if Ref = nil then
    Exit;
  FDeferred.Add(TPair<IInterface, Boolean>.Create(Ref, AReapply));
  // la méthode anonyme ne garde que la référence faible (l'élément garde le gestionnaire)
  var Token: EventRegistrationToken;
  Token := AElement.add_Loaded(TWUIRoutedHandler.Create(
    procedure
    var
      FE: IFrameworkElement;
    begin
      if FDeferred = nil then
        Exit;
      var Reapply := False;
      var Found := False;
      for var I := FDeferred.Count - 1 downto 0 do
        if FDeferred[I].Key = Ref then
        begin
          Reapply := FDeferred[I].Value;
          FDeferred.Delete(I);
          Found := True;
        end;
      if not Found or not Supports(WUIResolveWeak(Ref), IFrameworkElement, FE) then
        Exit;
      try
        FE.remove_Loaded(Token);
      except
      end;
      try
        if Reapply then
          // toujours suivi : son style actuel (ApplyToElement(…, '') entre-temps : rien)
          for var Pair in FScopes.ToArray do
            if WUISameObject(WUIResolveWeak(Pair.Key), FE) then
            begin
              ApplyToElement(FE, Pair.Value);
              Exit;
            end;
        WUIBounceTheme(FE);
      except
        // élément en cours de destruction
      end;
    end));
end;

class function TWUIStyleManager.LoadFromFile(const AFileName: string): string;
begin
  var L := TStringList.Create;
  try
    L.LoadFromFile(AFileName, TEncoding.UTF8);
    Result := LoadFromString(L.Text, ChangeFileExt(ExtractFileName(AFileName), ''));
  finally
    L.Free;
  end;
end;

class function TWUIStyleManager.LoadFromResource(const AResName: string; AInstance: HINST): string;
begin
  if AInstance = 0 then
    AInstance := HInstance;
  var RS := TResourceStream.Create(AInstance, AResName, RT_RCDATA);
  try
    var L := TStringList.Create;
    try
      L.LoadFromStream(RS, TEncoding.UTF8);
      Result := LoadFromString(L.Text, AResName);
    finally
      L.Free;
    end;
  finally
    RS.Free;
  end;
end;

// Dictionnaire d'un style ; AComplete (style de portée) : tout jeton non redéfini prend
// sa couleur Fluent, et les arrondis et la police les leurs, pour ne rien hériter du
// style de l'application
function BuildStyleDictionary(const AXaml: string; AComplete: Boolean): IResourceDictionary; forward;

class function TWUIStyleManager.BuildDictionary(const AXaml: string): IResourceDictionary;
begin
  Result := BuildStyleDictionary(AXaml, False);
end;

function BuildStyleDictionary(const AXaml: string; AComplete: Boolean): IResourceDictionary;
var
  StyleDict: IResourceDictionary;
  Overrides: array[Boolean] of TDictionary<string, Cardinal>;
  Own: array[Boolean] of TDictionary<string, Boolean>;
begin
  try
    StyleDict := WUILoadXaml(WUIResourceDictionaryXaml(AXaml)) as IResourceDictionary;
  except
    on E: Exception do
      raise EWUIStyleError.CreateFmt(XT(sStyleXamlError), [StyleName(AXaml), E.Message]);
  end;
  var SB := TStringBuilder.Create;
  // (le XAML vide d'un style de portée Fluent donne un dictionnaire vide)
  for var Dark := False to True do
  begin
    Overrides[Dark] := TDictionary<string, Cardinal>.Create;
    Own[Dark] := TDictionary<string, Boolean>.Create;
  end;
  try
    for var Dark := False to True do
    begin
      // couleurs du premier niveau (tous les thèmes), puis celles du thème. Les autres clés
      // du premier niveau (pinceaux, tailles, styles d'une skin) restent dans Own : un
      // pinceau généré des dictionnaires de thème de Result les masquerait (ceux-ci sont
      // cherchés avant StyleDict, fusionné à la fin).
      ReadStyleColors(StyleDict, Overrides[Dark], Own[Dark]);
      if Dark then
        ReadStyleColors(ThemeDict(StyleDict, ['Dark', 'Default']), Overrides[Dark], Own[Dark])
      else
        ReadStyleColors(ThemeDict(StyleDict, ['Light']), Overrides[Dark], Own[Dark]);
    end;
    if AComplete then
      for var Dark := False to True do
        for var E in StyleColorTable do
          if not Overrides[Dark].ContainsKey(E.Key) then
          begin
            var C: Cardinal;
            if FluentColor(Dark, E.Key, C) then
              Overrides[Dark].Add(E.Key, C);
          end;
    // jeton redéfini dans un seul thème : l'autre thème garde la couleur Fluent du sien,
    // écrite aussi, pour que les deux dictionnaires de thème aient les mêmes clés
    for var Dark := False to True do
      for var P in Overrides[not Dark] do
        if not Overrides[Dark].ContainsKey(P.Key) then
        begin
          var C: Cardinal;
          if FluentColor(Dark, P.Key, C) then
            Overrides[Dark].Add(P.Key, C);
        end;
    SB.Append('<ResourceDictionary ').Append(WUI_XMLNS).Append('>');
    if AComplete then
    begin
      // valeurs de Fluent de ce que le style ne donne pas (Own[False] : clés du thème clair ;
      // celles du premier niveau sont dans StyleDict)
      var Top := MapOf(StyleDict);
      if not Top.HasKey(WUIBoxString('ControlCornerRadius')) then
        SB.Append('<CornerRadius x:Key="ControlCornerRadius">4</CornerRadius>');
      if not Top.HasKey(WUIBoxString('OverlayCornerRadius')) then
        SB.Append('<CornerRadius x:Key="OverlayCornerRadius">8</CornerRadius>');
      if not Top.HasKey(WUIBoxString('ContentControlThemeFontFamily')) then
        SB.Append('<FontFamily x:Key="ContentControlThemeFontFamily">XamlAutoFontFamily</FontFamily>');
    end;
    SB.Append('<ResourceDictionary.ThemeDictionaries>');
    for var Dark := False to True do
    begin
      if Dark then
        SB.Append('<ResourceDictionary x:Key="Dark">')
      else
        SB.Append('<ResourceDictionary x:Key="Light">');
      SB.Append(GenerateTheme(Dark, Overrides[Dark], Own[Dark])).Append('</ResourceDictionary>');
    end;
    SB.Append('</ResourceDictionary.ThemeDictionaries></ResourceDictionary>');
    Result := WUILoadXaml(SB.ToString) as IResourceDictionary;
  finally
    for var Dark := False to True do
    begin
      Own[Dark].Free;
      Overrides[Dark].Free;
    end;
    SB.Free;
  end;
  // ressources propres du style (styles implicites, pinceaux écrits à la main…) : les
  // clés générées, au premier niveau de Result, ne les masquent pas (Own)
  Result.MergedDictionaries.Append(StyleDict);
end;

class procedure TWUIStyleManager.Apply(const AName, AXaml: string);
begin
  // pinceaux que le style définit lui-même (skins) : le dictionnaire d'accent ne les
  // masque pas
  WUISetAccentSkipKeys(StyleOwnKeys(AXaml));
  // accent du style ; sans accent : celui d'avant le style
  var Accent := StyleAccent(AXaml);
  if Accent <> WUI_ACCENT_SYSTEM then
  begin
    if not FStyleAccent then
      FAccentBefore := WUIAccentColor;
    FStyleAccent := True;
    WUISetAccentColor(Accent);
  end
  else if FStyleAccent then
  begin
    FStyleAccent := False;
    WUISetAccentColor(FAccentBefore);
  end;
  if AXaml = '' then
    WUIStyleBuilder := nil
  else
    WUIStyleBuilder :=
      function: IResourceDictionary
      begin
        Result := BuildDictionary(AXaml);
      end;
  // WinUI démarré : dictionnaire remplacé, puis ressources de thème relues
  if WUIAppResources <> nil then
  begin
    // style précédent retiré avant de construire le nouveau : une variante qu'il redéfinit
    // (x:Key="AccentButtonStyle" BasedOn="{StaticResource AccentButtonStyle}") cherche sa
    // base au chargement, et prendrait sinon celle du style précédent (son modèle, ses
    // bordures) au lieu de celle de Fluent. Nouveau style refusé : SetStyle remet le
    // précédent
    WUISetStyleDictionary(nil);
    if AXaml <> '' then
      WUISetStyleDictionary(BuildDictionary(AXaml));
    WUIRefreshThemeResources;
  end;
end;

class procedure TWUIStyleManager.SetStyle(const AName: string);
var
  Xaml: string;
begin
  if SameText(AName, SystemStyleName) then
    Xaml := ''
  else if not Find(AName, Xaml) then
    raise EWUIStyleError.CreateFmt(XT(sStyleNotFound), [AName]);
  var Previous := FActive;
  var PreviousXaml := StyleXaml(Previous);
  try
    if Xaml = '' then
      FActive := SystemStyleName
    else
      FActive := StyleName(Xaml);
    if FActive = '' then
      FActive := AName;
    Apply(FActive, Xaml);
  except
    // style refusé : le précédent reste en place
    FActive := Previous;
    try
      Apply(Previous, PreviousXaml);
    except
    end;
    raise;
  end;
end;

class function TWUIStyleManager.StyleExists(const AName: string): Boolean;
var
  X: string;
begin
  Result := SameText(AName, SystemStyleName) or Find(AName, X);
end;

class function TWUIStyleManager.ScopeDictionary(const AName: string): IResourceDictionary;
var
  Xaml: string;
begin
  var Fluent := SameText(AName, SystemStyleName);
  if Fluent then
    Xaml := ''
  else if not Find(AName, Xaml) then
    raise EWUIStyleError.CreateFmt(XT(sStyleNotFound), [AName]);
  Result := WUILoadXaml('<ResourceDictionary ' + WUI_XMLNS + '><x:String x:Key="' + SCOPE_KEY + '">' +
    XmlText(AName) + '</x:String></ResourceDictionary>') as IResourceDictionary;
  Result.MergedDictionaries.Append(BuildStyleDictionary(Xaml, True));
  // accent : celui du style, de Windows pour Fluent, sinon celui de l'application
  var Accent := StyleAccent(Xaml);
  if Fluent or (Accent <> WUI_ACCENT_SYSTEM) then
    Result.MergedDictionaries.Append(WUILoadXaml(WUIAccentDictionaryXaml(Accent, StyleOwnKeys(Xaml))) as IResourceDictionary);
end;

class procedure TWUIStyleManager.ApplyToElement(const AElement: IFrameworkElement; const AName: string);
var
  NewDict: IResourceDictionary;
begin
  if AElement = nil then
    Exit;
  NewDict := nil;
  if (AName <> '') and StyleExists(AName) then
    NewDict := ScopeDictionary(AName);   // avant tout retrait : une erreur laisse l'ancien
  var Merged := AElement.Resources.MergedDictionaries;
  var Changed := False;
  for var I := Integer(Merged.Size) - 1 downto 0 do
    if MapOf(Merged.GetAt(I)).HasKey(WUIBoxString(SCOPE_KEY)) then
    begin
      Merged.RemoveAt(I);
      Changed := True;
    end;
  // suivi : références mortes et ancienne entrée de l'élément retirées
  for var I := FScopes.Count - 1 downto 0 do
  begin
    var FE: IFrameworkElement;
    if not Supports(WUIResolveWeak(FScopes[I].Key), IFrameworkElement, FE) or WUISameObject(FE, AElement) then
      FScopes.Delete(I);
  end;
  if NewDict <> nil then
  begin
    Merged.Append(NewDict);
    Changed := True;
    var Ref := WUIWeakRef(AElement);
    if Ref <> nil then
      FScopes.Add(TPair<IInterface, string>.Create(Ref, AName));
  end;
  // hors de l'arbre (page quittée, élément pas encore inséré) : relu à son chargement
  if Changed then
    if AElement.IsLoaded then
      WUIBounceTheme(AElement)
    else
      DeferUntilLoaded(AElement, False);
end;

// Couleurs (ARGB) du thème clair que donne le XAML d'un style : premier niveau, puis
// dictionnaire de thème Light (lecture du texte : le designer n'a pas WinUI)
procedure XamlLightColors(const AXaml: string; AOut: TDictionary<string, Cardinal>);
const
  COLOR_RE = '<Color\s+x:Key\s*=\s*"([^"]+)"\s*>\s*#([0-9A-Fa-f]{6,8})\s*</Color>';

  procedure Collect(const AText: string);
  begin
    for var M in TRegEx.Matches(AText, COLOR_RE) do
    begin
      var V := M.Groups[2].Value;
      if Length(V) = 6 then
        V := 'FF' + V;
      AOut.AddOrSetValue(M.Groups[1].Value, StrToUInt('$' + V));
    end;
  end;

begin
  var Top := AXaml;
  var Light := '';
  var TD := TRegEx.Match(AXaml, '<ResourceDictionary\.ThemeDictionaries>(.*?)</ResourceDictionary\.ThemeDictionaries>',
    [roSingleLine]);
  if TD.Success then
  begin
    Top := AXaml.Remove(TD.Index - 1, TD.Length);
    var L := TRegEx.Match(TD.Groups[1].Value, '<ResourceDictionary\s+x:Key\s*=\s*"Light"\s*>(.*?)</ResourceDictionary>',
      [roSingleLine]);
    if L.Success then
      Light := L.Groups[1].Value;
  end;
  Collect(Top);
  Collect(Light);
end;

class function TWUIStyleDesignColors.Empty: TWUIStyleDesignColors;
begin
  Result.Background := WUI_ACCENT_SYSTEM;
  Result.Card := WUI_ACCENT_SYSTEM;
  Result.Layer := WUI_ACCENT_SYSTEM;
  Result.Fill := WUI_ACCENT_SYSTEM;
  Result.FillAlt := WUI_ACCENT_SYSTEM;
  Result.Selected := WUI_ACCENT_SYSTEM;
  Result.Checked := WUI_ACCENT_SYSTEM;
  Result.Stroke := WUI_ACCENT_SYSTEM;
  Result.StrokeStrong := WUI_ACCENT_SYSTEM;
  Result.Text := WUI_ACCENT_SYSTEM;
  Result.TextSecondary := WUI_ACCENT_SYSTEM;
  Result.TextHint := WUI_ACCENT_SYSTEM;
  Result.Accent := WUI_ACCENT_SYSTEM;
  Result.CornerRadius := -1;
end;

class function TWUIStyleManager.XamlStyleName(const AXaml: string): string;
begin
  Result := StyleName(AXaml);
end;

class function TWUIStyleManager.DesignColors(const AName: string): TWUIStyleDesignColors;
var
  Xaml: string;
begin
  Result := TWUIStyleDesignColors.Empty;
  if (AName = '') or SameText(AName, SystemStyleName) or not Find(AName, Xaml) then
    Exit;
  Result := DesignColorsOfXaml(Xaml);
end;

class function TWUIStyleManager.DesignColorsOfXaml(const AXaml: string): TWUIStyleDesignColors;
var
  Xaml: string;
  Colors: TDictionary<string, Cardinal>;
  Bg: Cardinal;

  // couleur du jeton posée sur le fond ; WUI_ACCENT_SYSTEM si le style ne la change pas
  function Token(const AKey: string; AOver: Cardinal): Cardinal;
  var
    C: Cardinal;
  begin
    if not Colors.TryGetValue(AKey, C) then
      Exit(WUI_ACCENT_SYSTEM);
    Result := Composite(C, AOver);
  end;

begin
  Result := TWUIStyleDesignColors.Empty;
  Xaml := AXaml;
  if Trim(Xaml) = '' then
    Exit;
  Colors := TDictionary<string, Cardinal>.Create;
  try
    XamlLightColors(Xaml, Colors);
    Bg := FluentTableColor(False, 'SolidBackgroundFillColorBase') and $FFFFFF;
    Result.Background := Token('SolidBackgroundFillColorBase', Bg);
    if Result.Background <> WUI_ACCENT_SYSTEM then
      Bg := Result.Background;
    Result.Card := Token('CardBackgroundFillColorDefault', Bg);
    Result.Layer := Token('LayerFillColorDefault', Bg);
    Result.Fill := Token('ControlFillColorDefault', Bg);
    Result.FillAlt := Token('ControlFillColorSecondary', Bg);
    Result.Selected := Token('SubtleFillColorSecondary', Bg);
    Result.Checked := Token('SubtleFillColorTertiary', Bg);
    Result.Stroke := Token('CardStrokeColorDefault', Bg);
    Result.StrokeStrong := Token('ControlStrongStrokeColorDefault', Bg);
    Result.Text := Token('TextFillColorPrimary', Bg);
    Result.TextSecondary := Token('TextFillColorSecondary', Bg);
    Result.TextHint := Token('TextFillColorTertiary', Bg);
    // accent : nuance Dark1, celle des boutons Accent en thème clair
    var Accent := StyleAccent(Xaml);
    if Accent <> WUI_ACCENT_SYSTEM then
      Result.Accent := WUIAccentShades(Accent)[4];
    var M := TRegEx.Match(Xaml, 'x:Key\s*=\s*"ControlCornerRadius"[^>]*>\s*(\d+)');
    if M.Success then
      Result.CornerRadius := StrToIntDef(M.Groups[1].Value, -1);
  finally
    Colors.Free;
  end;
end;

class function TWUIStyleManager.TryGetSeed(const AName: string; out ASeed: TWUIStyleSeed): Boolean;
var
  Xaml: string;
begin
  ASeed := TWUIStyleSeed.Create(AName);
  if not Find(AName, Xaml) then
    Exit(False);
  Result := TryGetSeedOfXaml(Xaml, ASeed);
  if Result and (ASeed.Name = '') then
    ASeed.Name := AName;
end;

class function TWUIStyleManager.TryGetSeedOfXaml(const AXaml: string; out ASeed: TWUIStyleSeed): Boolean;
var
  Xaml: string;
begin
  Result := False;
  Xaml := AXaml;
  ASeed := TWUIStyleSeed.Create('');
  var M := TRegEx.Match(Xaml, 'x:Key\s*=\s*"' + STYLE_SEED_KEY + '"[^>]*>\s*([^<]+?)\s*<');
  if not M.Success then
    Exit;
  Result := TWUIStyleSeed.TryParse(M.Groups[1].Value.Replace('&amp;', '&'), ASeed);
  ASeed.Name := StyleName(Xaml);
end;

class function TWUIStyleManager.TrySetStyle(const AName: string; AShowErrorDialog: Boolean): Boolean;
begin
  try
    SetStyle(AName);
    Result := True;
  except
    on E: Exception do
    begin
      Result := False;
      if AShowErrorDialog then
        WUIShowException(E);
    end;
  end;
end;

end.
