{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Rôles de design : surfaces, textes, mouvement       }
{                                                       }
{*******************************************************}

unit WinUI.Design;

(*
  Un style (WinUI.StyleManager) habille les contrôles. Les rôles de design décrivent le
  reste de l'interface, pour qu'un style change aussi l'allure des pages : des rôles
  nommés, que l'application pose et que le style définit. Tout reste natif : pinceaux,
  arrondis, ombres ThemeShadow et transitions de thème de WinUI.

  Surfaces (TWUIPanel.Surface ; en XAML Style="{StaticResource WUISurfaceCard}" sur un
  Border) : Page, Section, Card, Inset, Hero, Tile, Badge. Chacune lit les ressources

    WUISurface<Rôle>Background, …BorderBrush, …Foreground   pinceaux (par thème)
    WUISurface<Rôle>BorderThickness                          Thickness
    WUISurface<Rôle>CornerRadius                             CornerRadius
    WUISurface<Rôle>Elevation                                x:Double (profondeur de
                                                             l'ombre ThemeShadow, 0 : aucune)

  Textes (TWUILabel.TextStyle ; en XAML Style="{ThemeResource WUITextTitle}") :
  WUITextBody, BodyStrong, Caption, Subtitle, Title, TitleLarge, Display, Number ;
  par défaut, les styles de texte de Fluent (Number : TitleLarge, chiffres fins).

  Mouvement : <x:String x:Key="WUIMotion">Calm|Lively|None</x:String>. Lively : les
  contrôles d'une page ou d'une section entrent en cascade (EntranceThemeTransition).
  Les animations de thème suivent le réglage de Windows (effets d'animation).

  Les valeurs par défaut (WUIDesignDefaultsXaml) sont celles de Fluent : un style qui ne
  définit aucun rôle ne change rien. Les pinceaux des surfaces sont aussi régénérés avec
  ceux de Fluent quand un style change leurs jetons (WUIDesignTokens) ou l'accent.
  L'élévation et le mouvement sont lus dans le XAML du style à la création du panneau.
*)

interface

uses
  System.SysUtils, WinUI.StyleTokens;

type
  /// Rôle d'une surface ; sfNone : aucun (TWUIPanel.PanelStyle s'applique)
  TWUISurface = (sfNone, sfPage, sfSection, sfCard, sfInset, sfHero, sfTile, sfBadge);
  /// Profil de mouvement d'un style (ressource WUIMotion)
  TWUIMotionProfile = (mpCalm, mpLively, mpNone);

const
  WUISurfaceNames: array[TWUISurface] of string = ('', 'Page', 'Section', 'Card', 'Inset',
    'Hero', 'Tile', 'Badge');
  WUIMotionNames: array[TWUIMotionProfile] of string = ('Calm', 'Lively', 'None');
  /// Clé du profil de mouvement d'un style
  WUI_MOTION_KEY = 'WUIMotion';

type
  /// Ressource d'un rôle de design, décrite pour un éditeur de styles
  TWUIDesignResource = record
    Key: string;       // WUISurfaceCardBackground, WUITextTitle, WUIMotion
    Role: string;      // rôle : WUISurfaceCard, WUITextTitle, WUIMotion
    Prop: string;      // propriété du rôle (Background, CornerRadius…) ; '' : style de texte
    ResType: string;   // Brush, Thickness, CornerRadius, Double, String ou Style
    /// Valeur par défaut. Pinceau : '=Jeton' Fluent (couleur de StyleColorTable ou
    /// nuance d'accent) ou Transparent, par thème. Style : style Fluent de base (Light)
    Light, Dark: string;
    /// Style : Setters propres au rôle, « Propriété=Valeur » séparés par « ; »
    Setters: string;
  end;

/// Clé d'une ressource de surface : WUISurfaceCardBackground (APart = 'Background')
function WUISurfaceKey(ASurface: TWUISurface; const APart: string): string;
/// <ResourceDictionary> des valeurs par défaut des rôles (celles de Fluent), fusionné
/// par le kit après les ressources Fluent, avant le style de l'application
function WUIDesignDefaultsXaml: string;
/// Pinceaux de Fluent (WinUI.StyleTokens) suivis des pinceaux des surfaces, dans la même
/// forme : pour régénérer ceux-ci avec ceux-là (jetons d'un style, couleur d'accent)
function WUIDesignTokens: TArray<TWUIStyleTokenInfo>;
/// Ressources des rôles (surfaces, textes, mouvement) et leurs valeurs par défaut
function WUIDesignResources: TArray<TWUIDesignResource>;
/// Valeur d'une ressource simple du premier niveau d'un XAML de style
/// (<x:Double x:Key="…">8</x:Double>, <x:String …>) ; ADefault si absente
function WUIDesignValueOfXaml(const AXaml, AKey, ADefault: string): string;
/// Élévation (profondeur ThemeShadow) d'une surface dans un XAML de style
function WUISurfaceElevationOfXaml(const AXaml: string; ASurface: TWUISurface): Single;
/// Profil de mouvement d'un XAML de style (mpCalm par défaut)
function WUIMotionOfXaml(const AXaml: string): TWUIMotionProfile;

implementation

uses
  System.RegularExpressions;

const
  XMLNS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" ' +
    'xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"';

type
  TSurfaceDefault = record
    Background, Border, Foreground: string;   // jeton ('' : transparent)
    Thickness, Radius: string;
  end;

const
  // jetons Fluent de chaque rôle. Hero et Badge : remplissage d'accent (thème clair :
  // nuance Dark1, sombre : Light2, comme AccentFillColorDefaultBrush)
  ACCENT_FILL = '@accent';
  SURFACE_DEFAULTS: array[sfPage..sfBadge] of TSurfaceDefault = (
    (Background: ''; Border: ''; Foreground: 'TextFillColorPrimary'; Thickness: '0'; Radius: '0'),
    (Background: 'LayerFillColorDefault'; Border: 'CardStrokeColorDefault';
      Foreground: 'TextFillColorPrimary'; Thickness: '1'; Radius: '8'),
    (Background: 'CardBackgroundFillColorDefault'; Border: 'CardStrokeColorDefault';
      Foreground: 'TextFillColorPrimary'; Thickness: '1'; Radius: '8'),
    (Background: 'SubtleFillColorSecondary'; Border: ''; Foreground: 'TextFillColorPrimary';
      Thickness: '0'; Radius: '4'),
    (Background: ACCENT_FILL; Border: ''; Foreground: 'TextOnAccentFillColorPrimary';
      Thickness: '0'; Radius: '8'),
    (Background: 'ControlFillColorDefault'; Border: 'ControlStrokeColorDefault';
      Foreground: 'TextFillColorPrimary'; Thickness: '1'; Radius: '8'),
    (Background: ACCENT_FILL; Border: ''; Foreground: 'TextOnAccentFillColorPrimary';
      Thickness: '0'; Radius: '12'));

  TEXT_ROLES: array[0..7] of record Key, Fluent: string; end = (
    (Key: 'WUITextBody'; Fluent: 'BodyTextBlockStyle'),
    (Key: 'WUITextBodyStrong'; Fluent: 'BodyStrongTextBlockStyle'),
    (Key: 'WUITextCaption'; Fluent: 'CaptionTextBlockStyle'),
    (Key: 'WUITextSubtitle'; Fluent: 'SubtitleTextBlockStyle'),
    (Key: 'WUITextTitle'; Fluent: 'TitleTextBlockStyle'),
    (Key: 'WUITextTitleLarge'; Fluent: 'TitleLargeTextBlockStyle'),
    (Key: 'WUITextDisplay'; Fluent: 'DisplayTextBlockStyle'),
    (Key: 'WUITextNumber'; Fluent: 'TitleLargeTextBlockStyle'));

function WUISurfaceKey(ASurface: TWUISurface; const APart: string): string;
begin
  Result := 'WUISurface' + WUISurfaceNames[ASurface] + APart;
end;

// couleur Fluent d'origine d'un jeton (StyleColorTable)
function TableColor(const AToken: string; ADark: Boolean): string;
begin
  for var C in StyleColorTable do
    if C.Key = AToken then
    begin
      if ADark then
        Result := C.Dark
      else
        Result := C.Light;
      if Result <> '' then
        Exit('#' + Result);
    end;
  Result := '#00000000';
end;

// pinceau d'un rôle dans un thème ('Light', 'Dark', 'HighContrast')
function BrushXaml(const AKey, AToken, ATheme: string; AForeground: Boolean): string;
var
  Color: string;
begin
  if AToken = '' then
    Color := 'Transparent'
  else if ATheme = 'HighContrast' then
  begin
    // couleurs système du contraste élevé : fond de fenêtre, texte, sélection
    if AToken = ACCENT_FILL then
      Color := '{ThemeResource SystemColorHighlightColor}'
    else if AToken = 'TextOnAccentFillColorPrimary' then
      Color := '{ThemeResource SystemColorHighlightTextColor}'
    else if AForeground or AToken.Contains('Stroke') then
      Color := '{ThemeResource SystemColorWindowTextColor}'
    else
      Color := '{ThemeResource SystemColorWindowColor}';
  end
  else if AToken = ACCENT_FILL then
  begin
    if ATheme = 'Dark' then
      Color := '{ThemeResource SystemAccentColorLight2}'
    else
      Color := '{ThemeResource SystemAccentColorDark1}';
  end
  else
    Color := TableColor(AToken, ATheme = 'Dark');
  Result := '<SolidColorBrush x:Key="' + AKey + '" Color="' + Color + '"/>';
end;

function WUIDesignDefaultsXaml: string;
const
  THEMES: array[0..2] of string = ('Light', 'Dark', 'HighContrast');
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    SB.Append('<ResourceDictionary ').Append(XMLNS).Append('>');
    SB.Append('<x:String x:Key="').Append(WUI_MOTION_KEY).Append('">Calm</x:String>');
    for var S := sfPage to sfBadge do
    begin
      var D := SURFACE_DEFAULTS[S];
      SB.Append('<Thickness x:Key="').Append(WUISurfaceKey(S, 'BorderThickness')).Append('">')
        .Append(D.Thickness).Append('</Thickness>');
      SB.Append('<CornerRadius x:Key="').Append(WUISurfaceKey(S, 'CornerRadius')).Append('">')
        .Append(D.Radius).Append('</CornerRadius>');
      SB.Append('<x:Double x:Key="').Append(WUISurfaceKey(S, 'Elevation')).Append('">0</x:Double>');
      // style d'un Border en XAML : Style="{StaticResource WUISurfaceCard}"
      SB.Append('<Style x:Key="WUISurface').Append(WUISurfaceNames[S]).Append('" TargetType="Border">');
      for var P in ['Background', 'BorderBrush', 'BorderThickness', 'CornerRadius'] do
        SB.Append('<Setter Property="').Append(P).Append('" Value="{ThemeResource ')
          .Append(WUISurfaceKey(S, P)).Append('}"/>');
      SB.Append('</Style>');
    end;
    for var R in TEXT_ROLES do
    begin
      SB.Append('<Style x:Key="').Append(R.Key).Append('" TargetType="TextBlock" BasedOn="{StaticResource ')
        .Append(R.Fluent).Append('}"');
      if R.Key = 'WUITextNumber' then
        SB.Append('><Setter Property="FontWeight" Value="SemiLight"/></Style>')
      else
        SB.Append('/>');
    end;
    SB.Append('<ResourceDictionary.ThemeDictionaries>');
    for var T in THEMES do
    begin
      SB.Append('<ResourceDictionary x:Key="').Append(T).Append('">');
      for var S := sfPage to sfBadge do
      begin
        var D := SURFACE_DEFAULTS[S];
        SB.Append(BrushXaml(WUISurfaceKey(S, 'Background'), D.Background, T, False));
        SB.Append(BrushXaml(WUISurfaceKey(S, 'BorderBrush'), D.Border, T, False));
        SB.Append(BrushXaml(WUISurfaceKey(S, 'Foreground'), D.Foreground, T, True));
      end;
      SB.Append('</ResourceDictionary>');
    end;
    SB.Append('</ResourceDictionary.ThemeDictionaries></ResourceDictionary>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function WUIDesignResources: TArray<TWUIDesignResource>;

  procedure Add(const AKey, ARole, AProp, AType, ALight, ADark: string; const ASetters: string = '');
  var
    R: TWUIDesignResource;
  begin
    R.Key := AKey;
    R.Role := ARole;
    R.Prop := AProp;
    R.ResType := AType;
    R.Light := ALight;
    R.Dark := ADark;
    R.Setters := ASetters;
    Result := Result + [R];
  end;

  function Token(const AToken: string; ADark: Boolean): string;
  begin
    if AToken = '' then
      Result := 'Transparent'
    else if AToken = ACCENT_FILL then
    begin
      if ADark then
        Result := '=SystemAccentColorLight2'
      else
        Result := '=SystemAccentColorDark1';
    end
    else
      Result := '=' + AToken;
  end;

begin
  Result := nil;
  for var S := sfPage to sfBadge do
  begin
    var D := SURFACE_DEFAULTS[S];
    var Role := 'WUISurface' + WUISurfaceNames[S];
    Add(WUISurfaceKey(S, 'Background'), Role, 'Background', 'Brush', Token(D.Background, False),
      Token(D.Background, True));
    Add(WUISurfaceKey(S, 'BorderBrush'), Role, 'BorderBrush', 'Brush', Token(D.Border, False),
      Token(D.Border, True));
    Add(WUISurfaceKey(S, 'Foreground'), Role, 'Foreground', 'Brush', Token(D.Foreground, False),
      Token(D.Foreground, True));
    Add(WUISurfaceKey(S, 'BorderThickness'), Role, 'BorderThickness', 'Thickness', D.Thickness, '');
    Add(WUISurfaceKey(S, 'CornerRadius'), Role, 'CornerRadius', 'CornerRadius', D.Radius, '');
    Add(WUISurfaceKey(S, 'Elevation'), Role, 'Elevation', 'Double', '0', '');
  end;
  for var R in TEXT_ROLES do
    if R.Key = 'WUITextNumber' then
      Add(R.Key, R.Key, '', 'Style', R.Fluent, '', 'FontWeight=SemiLight')
    else
      Add(R.Key, R.Key, '', 'Style', R.Fluent, '');
  Add(WUI_MOTION_KEY, WUI_MOTION_KEY, '', 'String', WUIMotionNames[mpCalm], '');
end;

var
  GTokens: TArray<TWUIStyleTokenInfo>;

function WUIDesignTokens: TArray<TWUIStyleTokenInfo>;

  procedure Add(const AKey, AToken: string);
  var
    E: TWUIStyleTokenInfo;
  begin
    if AToken = '' then
      Exit;
    E := Default(TWUIStyleTokenInfo);
    E.Key := AKey;
    E.Kind := 'S';
    if AToken = ACCENT_FILL then
    begin
      E.Light := 'SystemAccentColorDark1';
      E.Dark := 'SystemAccentColorLight2';
    end
    else
    begin
      E.Light := AToken;
      E.Dark := AToken;
    end;
    GTokens := GTokens + [E];
  end;

begin
  if GTokens = nil then
  begin
    SetLength(GTokens, Length(StyleTokenTable));
    for var I := 0 to High(StyleTokenTable) do
      GTokens[I] := StyleTokenTable[I];
    for var S := sfPage to sfBadge do
    begin
      Add(WUISurfaceKey(S, 'Background'), SURFACE_DEFAULTS[S].Background);
      Add(WUISurfaceKey(S, 'BorderBrush'), SURFACE_DEFAULTS[S].Border);
      Add(WUISurfaceKey(S, 'Foreground'), SURFACE_DEFAULTS[S].Foreground);
    end;
  end;
  Result := GTokens;
end;

function WUIDesignValueOfXaml(const AXaml, AKey, ADefault: string): string;
begin
  Result := ADefault;
  if AXaml = '' then
    Exit;
  var M := TRegEx.Match(AXaml, '<x:(?:Double|String)\s+x:Key\s*=\s*"' + TRegEx.Escape(AKey) +
    '"\s*>\s*([^<]*?)\s*</x:(?:Double|String)>');
  if M.Success then
    Result := M.Groups[1].Value;
end;

function WUISurfaceElevationOfXaml(const AXaml: string; ASurface: TWUISurface): Single;
begin
  Result := 0;
  if ASurface = sfNone then
    Exit;
  var V := WUIDesignValueOfXaml(AXaml, WUISurfaceKey(ASurface, 'Elevation'), '0');
  if not TryStrToFloat(V, Result, TFormatSettings.Invariant) or (Result < 0) then
    Result := 0;
end;

function WUIMotionOfXaml(const AXaml: string): TWUIMotionProfile;
begin
  var V := WUIDesignValueOfXaml(AXaml, WUI_MOTION_KEY, '');
  for var M := Low(TWUIMotionProfile) to High(TWUIMotionProfile) do
    if SameText(V, WUIMotionNames[M]) then
      Exit(M);
  Result := mpCalm;
end;

end.
