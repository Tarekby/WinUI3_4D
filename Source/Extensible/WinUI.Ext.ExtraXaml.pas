{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ExtraXaml;

// Extensions WinUI for Delphi : XAML de ProgressSteps, CodeBox, PasswordStrength et
// HoldButton, en texte pur (sans WinRT), partagé par les composants du designer
// (WinUI.Ext.ExtraControls), les balises XAML (WinUI.Ext.ExtraTags) et le moteur
// d'exécution (WinUI.Ext.Extras).
//
// Uniquement des éléments natifs, aucun dessin du kit :
// - les couleurs viennent des ressources de thème de Fluent ({ThemeResource}) : clair,
//   sombre, contraste élevé et styles du kit (TWUIStyleManager) s'appliquent d'eux-mêmes ;
// - l'état d'une partie se change en changeant son Style (styles locaux de la racine) ;
// - les animations sont celles du moteur de composition de WinUI : transition de
//   couleur (BrushTransition), transition d'échelle (Vector3Transition), Storyboard.
// Les parties portent le nom de l'élément suivi de « __Partie ».

interface

uses
  System.SysUtils, System.StrUtils, System.Math, System.Character, WinUI.Xaml.Lang;

const
  /// Parties communes
  EX_HEADER = '__Header';
  /// ProgressSteps : grille des étapes (remplacée quand les étapes changent)
  PS_STEPS = '__Steps';
  PS_STEP = '__Step';       // + numéro : Button de l'étape
  PS_CIRCLE = '__Circle';   // + numéro : Border rond
  PS_NUM = '__Num';         // + numéro : TextBlock du numéro
  PS_GLYPH = '__Glyph';     // + numéro : FontIcon (coche, erreur)
  PS_TITLE = '__Title';     // + numéro
  PS_LINE = '__Line';       // + numéro : trait rempli entre l'étape et la suivante
  /// CodeBox
  CB_BOXES = '__Boxes';
  CB_BOX = '__Box';         // + numéro : TextBox d'un caractère
  /// PasswordStrength
  PW_BOX = '__Box';
  PW_SEG = '__Seg';         // + numéro (0..PW_SEG_COUNT - 1)
  PW_LABEL = '__Label';
  PW_SEG_COUNT = 4;
  /// HoldButton
  HB_BUTTON = '__Button';
  HB_FILL = '__Fill';
  HB_SCALE = '__Scale';
  HB_TEXT = '__Text';
  HB_STORYBOARD = 'WuiHoldStoryboard';

  /// Styles locaux (clés)
  PS_CIRCLE_STYLES: array[0..3] of string = ('PsCircleTodo', 'PsCircleCurrent', 'PsCircleDone', 'PsCircleError');
  PS_NUM_STYLES: array[0..3] of string = ('PsNumTodo', 'PsNumCurrent', 'PsNumTodo', 'PsNumTodo');
  PS_TITLE_STYLES: array[0..3] of string = ('PsTitleTodo', 'PsTitleCurrent', 'PsTitleDone', 'PsTitleError');
  PW_SEG_STYLES: array[0..3] of string = ('PwSegOff', 'PwSegWeak', 'PwSegFair', 'PwSegGood');
  PW_LABEL_STYLES: array[0..3] of string = ('PwLabelWeak', 'PwLabelWeak', 'PwLabelFair', 'PwLabelGood');

  /// Glyphes Segoe Fluent Icons
  PS_GLYPH_DONE = #$E73E;    // CheckMark
  PS_GLYPH_ERROR = #$E711;   // Cancel

  sPsStepOf: TXamlText = (EN: 'Step %d of %d: %s'; FR: 'Étape %d sur %d : %s'; DE: 'Schritt %d von %d: %s';
    JA: 'ステップ %d / %d: %s');
  sPsStates: array[0..3] of TXamlText = (
    (EN: 'not started'; FR: 'à venir'; DE: 'ausstehend'; JA: '未開始'),
    (EN: 'current'; FR: 'en cours'; DE: 'aktuell'; JA: '現在'),
    (EN: 'completed'; FR: 'terminée'; DE: 'abgeschlossen'; JA: '完了'),
    (EN: 'error'; FR: 'en erreur'; DE: 'Fehler'; JA: 'エラー'));
  sCbChar: TXamlText = (EN: 'Character %d of %d'; FR: 'Caractère %d sur %d'; DE: 'Zeichen %d von %d';
    JA: '%d / %d 文字目');
  sPwLevels: array[1..4] of TXamlText = (
    (EN: 'Weak'; FR: 'Faible'; DE: 'Schwach'; JA: '弱い'),
    (EN: 'Fair'; FR: 'Moyen'; DE: 'Mittel'; JA: '普通'),
    (EN: 'Good'; FR: 'Bon'; DE: 'Gut'; JA: '良い'),
    (EN: 'Strong'; FR: 'Fort'; DE: 'Stark'; JA: '強い'));
  sPwStrength: TXamlText = (EN: 'Password strength: %s'; FR: 'Force du mot de passe : %s'; DE: 'Kennwortstärke: %s';
    JA: 'パスワードの強度: %s');
  sHbDefault: TXamlText = (EN: 'Hold to confirm'; FR: 'Maintenir pour confirmer'; DE: 'Halten zum Bestätigen';
    JA: '長押しで確定');
  sPsDefaults: array[0..3] of TXamlText = (
    (EN: 'Cart'; FR: 'Panier'; DE: 'Warenkorb'; JA: 'カート'),
    (EN: 'Delivery'; FR: 'Livraison'; DE: 'Lieferung'; JA: '配送'),
    (EN: 'Payment'; FR: 'Paiement'; DE: 'Zahlung'; JA: '支払い'),
    (EN: 'Confirmation'; FR: 'Confirmation'; DE: 'Bestätigung'; JA: '確認'));
  sHbHelp: TXamlText = (EN: 'Press and hold to confirm'; FR: 'Maintenir appuyé pour confirmer';
    DE: 'Zum Bestätigen gedrückt halten'; JA: '長押しして確定');
  sHbConfirm: TXamlText = (EN: 'Confirm'; FR: 'Confirmer'; DE: 'Bestätigen'; JA: '確定');

type
  /// État d'une étape (indice dans les tableaux de styles)
  TWUIStepState = (ssTodo, ssCurrent, ssDone, ssError);
  /// Aspect d'un HoldButton
  TWUIHoldKind = (hkDefault, hkAccent, hkCritical);

const
  /// Styles locaux du remplissage d'un HoldButton
  HB_FILL_STYLES: array[TWUIHoldKind] of string = ('HbFillDefault', 'HbFillAccent', 'HbFillCritical');

/// Titre et description d'une étape « Titre;Description »
procedure StepSplit(const ALine: string; out ATitle, ADescription: string);
/// État de l'étape AIndex quand ACurrent est l'étape en cours (ACurrent >= nombre
/// d'étapes : toutes terminées) ; AError : l'étape en cours est en erreur
function StepState(AIndex, ACurrent: Integer; AError: Boolean): TWUIStepState;
/// Nom accessible d'une étape (« Étape 2 sur 4 : Livraison, en cours »)
function StepAccessibleName(AIndex, ACount: Integer; const ATitle: string; AState: TWUIStepState): string;
/// Grille des étapes (chargeable seule) : AName + PS_STEPS
function ProgressStepsContentXaml(const AName: string; const ASteps: TArray<string>; ACurrent: Integer;
  AVertical, AError, AClickable: Boolean): string;
function ProgressStepsXaml(const AName, ANativeAttrs: string; const ASteps: TArray<string>; ACurrent: Integer;
  AVertical, AError, AClickable: Boolean): string;

/// Cases d'un CodeBox (StackPanel AName + CB_BOXES, chargeable seul). AGroupSize > 0 :
/// un tiret toutes les AGroupSize cases
function CodeBoxesXaml(const AName: string; ALength, AGroupSize: Integer; ADigits: Boolean): string;
function CodeBoxContentXaml(const AName, AHeader: string; ALength, AGroupSize: Integer; ADigits: Boolean): string;
function CodeBoxXaml(const AName, ANativeAttrs, AHeader: string; ALength, AGroupSize: Integer;
  ADigits: Boolean): string;
/// Texte saisi ramené aux caractères admis (chiffres seuls si ADigits, sinon lettres et
/// chiffres, en majuscules)
function CodeFilter(const S: string; ADigits: Boolean): string;

/// Force d'un mot de passe : 0 (vide) à 4 (fort)
function PasswordScore(const APassword: string): Integer;
function PasswordStrengthContentXaml(const AName, AHeader, APlaceholder: string): string;
function PasswordStrengthXaml(const AName, ANativeAttrs, AHeader, APlaceholder: string): string;

function HoldButtonContentXaml(const AName, ACaption: string; AKind: TWUIHoldKind; AHoldMs: Integer): string;
function HoldButtonXaml(const AName, ANativeAttrs, ACaption: string; AKind: TWUIHoldKind; AHoldMs: Integer): string;
/// Durée XAML (« 0:0:1.2 »)
function XamlDuration(AMs: Integer): string;

implementation

uses
  WinUI.Ext.ComboXaml;

const
  XMLNS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" ' +
    'xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"';

function Vis(AVisible: Boolean): string;
begin
  if AVisible then
    Result := 'Visible'
  else
    Result := 'Collapsed';
end;

function BoolXaml(AValue: Boolean): string;
begin
  if AValue then
    Result := 'True'
  else
    Result := 'False';
end;

function GlyphXaml(const AGlyph: string): string;
begin
  Result := '&#x' + IntToHex(Ord(AGlyph[1]), 4) + ';';
end;

function XamlDuration(AMs: Integer): string;
begin
  Result := '0:0:' + FormatFloat('0.###', Max(AMs, 1) / 1000, TFormatSettings.Invariant);
end;

function StyleXaml(const AKey, ATarget: string; const ASetters: array of string): string;
begin
  Result := '<Style x:Key="' + AKey + '" TargetType="' + ATarget + '">';
  var I := 0;
  while I < High(ASetters) do
  begin
    Result := Result + '<Setter Property="' + ASetters[I] + '" Value="' + ASetters[I + 1] + '"/>';
    Inc(I, 2);
  end;
  Result := Result + '</Style>';
end;

// Racine : Grid nommée, attributs natifs (Width, Margin, Grid.Row…) reportés
function RootXaml(const AName, ANativeAttrs, AContent: string; ALeft: Boolean): string;
var
  Attrs: string;
begin
  Attrs := ANativeAttrs;
  if ALeft and not Attrs.Contains('HorizontalAlignment=') then
    Attrs := Attrs + ' HorizontalAlignment="Left"';
  Result := '<Grid ' + XMLNS + ' x:Name="' + AName + '"' + Attrs + '>' + AContent + '</Grid>';
end;

function HeaderXaml(const AName, AHeader: string): string;
begin
  Result := '<TextBlock x:Name="' + AName + EX_HEADER + '" Text="' + ExtXmlEscape(AHeader) + '" Margin="0,0,0,8"' +
    ' Foreground="{ThemeResource TextFillColorPrimaryBrush}" TextWrapping="Wrap" Visibility="' + Vis(AHeader <> '') + '"/>';
end;

{ ProgressSteps }

procedure StepSplit(const ALine: string; out ATitle, ADescription: string);
begin
  var P := Pos(';', ALine);
  if P = 0 then
  begin
    ATitle := ALine.Trim;
    ADescription := '';
  end
  else
  begin
    ATitle := Copy(ALine, 1, P - 1).Trim;
    ADescription := Copy(ALine, P + 1, MaxInt).Trim;
  end;
end;

function StepState(AIndex, ACurrent: Integer; AError: Boolean): TWUIStepState;
begin
  if AIndex < ACurrent then
    Result := ssDone
  else if AIndex = ACurrent then
  begin
    if AError then
      Result := ssError
    else
      Result := ssCurrent;
  end
  else
    Result := ssTodo;
end;

function StepAccessibleName(AIndex, ACount: Integer; const ATitle: string; AState: TWUIStepState): string;
begin
  Result := Format(XT(sPsStepOf), [AIndex + 1, ACount, ATitle]) + ', ' + XT(sPsStates[Ord(AState)]);
end;

function StepsResourcesXaml: string;
begin
  Result := '<Grid.Resources>' +
    StyleXaml('PsCircleTodo', 'Border', ['Background', '{ThemeResource ControlFillColorDefaultBrush}',
      'BorderBrush', '{ThemeResource ControlStrongStrokeColorDefaultBrush}', 'BorderThickness', '1']) +
    StyleXaml('PsCircleCurrent', 'Border', ['Background', '{ThemeResource ControlFillColorDefaultBrush}',
      'BorderBrush', '{ThemeResource AccentFillColorDefaultBrush}', 'BorderThickness', '2']) +
    StyleXaml('PsCircleDone', 'Border', ['Background', '{ThemeResource AccentFillColorDefaultBrush}',
      'BorderBrush', '{ThemeResource AccentFillColorDefaultBrush}', 'BorderThickness', '1']) +
    StyleXaml('PsCircleError', 'Border', ['Background', '{ThemeResource SystemFillColorCriticalBrush}',
      'BorderBrush', '{ThemeResource SystemFillColorCriticalBrush}', 'BorderThickness', '1']) +
    StyleXaml('PsNumTodo', 'TextBlock', ['Foreground', '{ThemeResource TextFillColorSecondaryBrush}']) +
    StyleXaml('PsNumCurrent', 'TextBlock', ['Foreground', '{ThemeResource AccentTextFillColorPrimaryBrush}',
      'FontWeight', 'SemiBold']) +
    StyleXaml('PsTitleTodo', 'TextBlock', ['Foreground', '{ThemeResource TextFillColorSecondaryBrush}']) +
    StyleXaml('PsTitleCurrent', 'TextBlock', ['Foreground', '{ThemeResource TextFillColorPrimaryBrush}',
      'FontWeight', 'SemiBold']) +
    StyleXaml('PsTitleDone', 'TextBlock', ['Foreground', '{ThemeResource TextFillColorPrimaryBrush}']) +
    StyleXaml('PsTitleError', 'TextBlock', ['Foreground', '{ThemeResource SystemFillColorCriticalBrush}',
      'FontWeight', 'SemiBold']) +
    '</Grid.Resources>';
end;

// Une étape : bouton discret (cliquable seulement pour revenir à une étape terminée),
// rond numéroté puis titre et description
function StepXaml(const AName: string; AIndex, ACount: Integer; const ALine: string; AState: TWUIStepState;
  AClickable: Boolean; const APlace: string): string;
var
  Title, Desc: string;
begin
  StepSplit(ALine, Title, Desc);
  var N := IntToStr(AIndex);
  var Glyph := PS_GLYPH_DONE;
  if AState = ssError then
    Glyph := PS_GLYPH_ERROR;
  Result :=
    '<Button x:Name="' + AName + PS_STEP + N + '"' + APlace + ' Style="{StaticResource SubtleButtonStyle}"' +
    ' Padding="4" VerticalAlignment="Top" HorizontalContentAlignment="Left"' +
    ' IsEnabled="' + BoolXaml(AClickable and (AState = ssDone)) + '"' +
    ' AutomationProperties.Name="' + ExtXmlEscape(StepAccessibleName(AIndex, ACount, Title, AState)) + '">' +
    '<StackPanel Orientation="Horizontal" Spacing="10">' +
    '<Border x:Name="' + AName + PS_CIRCLE + N + '" Width="32" Height="32" CornerRadius="16"' +
    ' VerticalAlignment="Top" Style="{StaticResource ' + PS_CIRCLE_STYLES[Ord(AState)] + '}">' +
    '<Border.BackgroundTransition><BrushTransition Duration="0:0:0.25"/></Border.BackgroundTransition>' +
    '<Grid>' +
    '<TextBlock x:Name="' + AName + PS_NUM + N + '" Text="' + IntToStr(AIndex + 1) + '" HorizontalAlignment="Center"' +
    ' VerticalAlignment="Center" Style="{StaticResource ' + PS_NUM_STYLES[Ord(AState)] + '}"' +
    ' Visibility="' + Vis(AState in [ssTodo, ssCurrent]) + '"/>' +
    '<FontIcon x:Name="' + AName + PS_GLYPH + N + '" Glyph="' + GlyphXaml(Glyph) + '" FontSize="14"' +
    ' Foreground="{ThemeResource TextOnAccentFillColorPrimaryBrush}" Visibility="' +
    Vis(AState in [ssDone, ssError]) + '"/>' +
    '</Grid></Border>' +
    '<StackPanel VerticalAlignment="Center" MinHeight="32">' +
    '<TextBlock x:Name="' + AName + PS_TITLE + N + '" Text="' + ExtXmlEscape(Title) + '" TextWrapping="NoWrap"' +
    ' Margin="0,6,0,0" Style="{StaticResource ' + PS_TITLE_STYLES[Ord(AState)] + '}"/>' +
    '<TextBlock Text="' + ExtXmlEscape(Desc) + '" FontSize="12" TextWrapping="Wrap" MaxWidth="240"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}" Visibility="' + Vis(Desc <> '') + '"/>' +
    '</StackPanel></StackPanel></Button>';
end;

// Trait entre deux étapes : fond, et remplissage d'accent dont l'échelle s'anime
// (0 : vide, 1 : plein) ; aligné sur le centre des ronds (marge du bouton 4 + rayon 16)
function LineXaml(const AName: string; AIndex: Integer; AFilled, AVertical: Boolean; const APlace: string): string;
var
  Box, Scale: string;
begin
  if AVertical then
  begin
    Box := ' Width="2" MinHeight="16" HorizontalAlignment="Left" Margin="19,0,0,0"';
    Scale := IfThen(AFilled, '1,1,1', '1,0,1');
  end
  else
  begin
    Box := ' Height="2" MinWidth="24" VerticalAlignment="Top" Margin="4,19,4,0"';
    Scale := IfThen(AFilled, '1,1,1', '0,1,1');
  end;
  Result := '<Grid' + APlace + Box + ' IsHitTestVisible="False">' +
    '<Rectangle Fill="{ThemeResource ControlStrongStrokeColorDefaultBrush}" RadiusX="1" RadiusY="1"/>' +
    '<Rectangle x:Name="' + AName + PS_LINE + IntToStr(AIndex) + '" Fill="{ThemeResource AccentFillColorDefaultBrush}"' +
    ' RadiusX="1" RadiusY="1" Scale="' + Scale + '">' +
    '<Rectangle.ScaleTransition><Vector3Transition Duration="0:0:0.35"/></Rectangle.ScaleTransition>' +
    '</Rectangle></Grid>';
end;

function ProgressStepsContentXaml(const AName: string; const ASteps: TArray<string>; ACurrent: Integer;
  AVertical, AError, AClickable: Boolean): string;
var
  SB: TStringBuilder;
begin
  var Count := Length(ASteps);
  SB := TStringBuilder.Create;
  try
    SB.Append('<Grid ' + XMLNS + ' x:Name="' + AName + PS_STEPS + '">');
    SB.Append(StepsResourcesXaml);
    // étapes et traits alternés : colonnes (Auto, *) à l'horizontale, lignes à la verticale
    if AVertical then
      SB.Append('<Grid.RowDefinitions>')
    else
      SB.Append('<Grid.ColumnDefinitions>');
    for var I := 0 to Count - 1 do
    begin
      if AVertical then
      begin
        SB.Append('<RowDefinition Height="Auto"/>');
        if I < Count - 1 then
          SB.Append('<RowDefinition Height="Auto"/>');
      end
      else
      begin
        SB.Append('<ColumnDefinition Width="Auto"/>');
        if I < Count - 1 then
          SB.Append('<ColumnDefinition Width="*"/>');
      end;
    end;
    if AVertical then
      SB.Append('</Grid.RowDefinitions>')
    else
      SB.Append('</Grid.ColumnDefinitions>');
    for var I := 0 to Count - 1 do
    begin
      var Place := IfThen(AVertical, ' Grid.Row="', ' Grid.Column="') + IntToStr(I * 2) + '"';
      SB.Append(StepXaml(AName, I, Count, ASteps[I], StepState(I, ACurrent, AError), AClickable, Place));
      if I < Count - 1 then
      begin
        Place := IfThen(AVertical, ' Grid.Row="', ' Grid.Column="') + IntToStr(I * 2 + 1) + '"';
        SB.Append(LineXaml(AName, I, I < ACurrent, AVertical, Place));
      end;
    end;
    SB.Append('</Grid>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function ProgressStepsXaml(const AName, ANativeAttrs: string; const ASteps: TArray<string>; ACurrent: Integer;
  AVertical, AError, AClickable: Boolean): string;
begin
  Result := RootXaml(AName, ANativeAttrs,
    ProgressStepsContentXaml(AName, ASteps, ACurrent, AVertical, AError, AClickable), AVertical);
end;

{ CodeBox }

function CodeFilter(const S: string; ADigits: Boolean): string;
begin
  Result := '';
  for var C in S do
    if CharInSet(C, ['0'..'9']) or (not ADigits and CharInSet(C, ['A'..'Z', 'a'..'z'])) then
      Result := Result + UpCase(C);
end;

function CodeBoxesXaml(const AName: string; ALength, AGroupSize: Integer; ADigits: Boolean): string;
begin
  Result := '<StackPanel ' + XMLNS + ' x:Name="' + AName + CB_BOXES + '" Orientation="Horizontal" Spacing="8">';
  for var I := 0 to ALength - 1 do
  begin
    if (AGroupSize > 0) and (I > 0) and (I mod AGroupSize = 0) then
      Result := Result + '<TextBlock Text="–" VerticalAlignment="Center" FontSize="18"' +
        ' Foreground="{ThemeResource TextFillColorSecondaryBrush}" IsHitTestVisible="False"/>';
    Result := Result + '<TextBox x:Name="' + AName + CB_BOX + IntToStr(I) + '" Width="44" MinWidth="0"' +
      ' TextAlignment="Center" FontSize="20" Padding="0,6,0,6" IsSpellCheckEnabled="False"' +
      ' IsTextPredictionEnabled="False"' + IfThen(ADigits, ' InputScope="Number"', '') +
      ' AutomationProperties.Name="' + ExtXmlEscape(Format(XT(sCbChar), [I + 1, ALength])) + '"/>';
  end;
  Result := Result + '</StackPanel>';
end;

function CodeBoxContentXaml(const AName, AHeader: string; ALength, AGroupSize: Integer; ADigits: Boolean): string;
begin
  Result := '<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>' +
    HeaderXaml(AName, AHeader) +
    '<Grid Grid.Row="1">' + CodeBoxesXaml(AName, ALength, AGroupSize, ADigits) + '</Grid>';
end;

function CodeBoxXaml(const AName, ANativeAttrs, AHeader: string; ALength, AGroupSize: Integer;
  ADigits: Boolean): string;
begin
  Result := RootXaml(AName, ANativeAttrs, CodeBoxContentXaml(AName, AHeader, ALength, AGroupSize, ADigits), True);
end;

{ PasswordStrength }

function PasswordScore(const APassword: string): Integer;
var
  Lower, Upper, Digit, Other: Boolean;
begin
  if APassword = '' then
    Exit(0);
  Lower := False;
  Upper := False;
  Digit := False;
  Other := False;
  for var C in APassword do
    if CharInSet(C, ['a'..'z']) then
      Lower := True
    else if CharInSet(C, ['A'..'Z']) then
      Upper := True
    else if CharInSet(C, ['0'..'9']) then
      Digit := True
    else if C.IsLetter then
    begin
      // lettre accentuée ou d'un autre alphabet : selon sa casse
      if C.IsUpper then
        Upper := True
      else
        Lower := True;
    end
    else
      Other := True;
  var Kinds := Ord(Lower) + Ord(Upper) + Ord(Digit) + Ord(Other);
  var Len := Length(APassword);
  Result := 1;
  if Len >= 8 then
    Inc(Result);
  if Len >= 12 then
    Inc(Result);
  if Kinds >= 3 then
    Inc(Result);
  if Kinds = 4 then
    Inc(Result);
  // trop court ou d'une seule sorte de caractères : faible quoi qu'il arrive
  if (Len < 8) or (Kinds = 1) then
    Result := Min(Result, 2);
  if Len < 6 then
    Result := 1;
  Result := Min(Result, 4);
end;

function PasswordStrengthContentXaml(const AName, AHeader, APlaceholder: string): string;
var
  Segs: string;
begin
  Segs := '';
  for var I := 0 to PW_SEG_COUNT - 1 do
    Segs := Segs + '<Border x:Name="' + AName + PW_SEG + IntToStr(I) + '" Grid.Column="' + IntToStr(I) + '"' +
      ' Height="4" CornerRadius="2" Style="{StaticResource PwSegOff}">' +
      '<Border.BackgroundTransition><BrushTransition Duration="0:0:0.2"/></Border.BackgroundTransition></Border>';
  Result := '<Grid.Resources>' +
    StyleXaml('PwSegOff', 'Border', ['Background', '{ThemeResource ControlStrongFillColorDisabledBrush}']) +
    StyleXaml('PwSegWeak', 'Border', ['Background', '{ThemeResource SystemFillColorCriticalBrush}']) +
    StyleXaml('PwSegFair', 'Border', ['Background', '{ThemeResource SystemFillColorCautionBrush}']) +
    StyleXaml('PwSegGood', 'Border', ['Background', '{ThemeResource SystemFillColorSuccessBrush}']) +
    StyleXaml('PwLabelWeak', 'TextBlock', ['Foreground', '{ThemeResource SystemFillColorCriticalBrush}']) +
    StyleXaml('PwLabelFair', 'TextBlock', ['Foreground', '{ThemeResource SystemFillColorCautionBrush}']) +
    StyleXaml('PwLabelGood', 'TextBlock', ['Foreground', '{ThemeResource SystemFillColorSuccessBrush}']) +
    '</Grid.Resources>' +
    '<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/>' +
    '<RowDefinition Height="Auto"/></Grid.RowDefinitions>' +
    '<PasswordBox x:Name="' + AName + PW_BOX + '" Header="' + ExtXmlEscape(AHeader) + '"' +
    ' PlaceholderText="' + ExtXmlEscape(APlaceholder) + '"/>' +
    '<Grid Grid.Row="1" Margin="0,8,0,0" ColumnSpacing="4" IsHitTestVisible="False">' +
    '<Grid.ColumnDefinitions><ColumnDefinition/><ColumnDefinition/><ColumnDefinition/><ColumnDefinition/>' +
    '</Grid.ColumnDefinitions>' + Segs + '</Grid>' +
    '<TextBlock x:Name="' + AName + PW_LABEL + '" Grid.Row="2" FontSize="12" Margin="0,4,0,0"' +
    ' Visibility="Collapsed" AutomationProperties.LiveSetting="Polite" Style="{StaticResource PwLabelWeak}"/>';
end;

function PasswordStrengthXaml(const AName, ANativeAttrs, AHeader, APlaceholder: string): string;
begin
  Result := RootXaml(AName, ANativeAttrs, PasswordStrengthContentXaml(AName, AHeader, APlaceholder), True);
end;

{ HoldButton }

function HoldButtonContentXaml(const AName, ACaption: string; AKind: TWUIHoldKind; AHoldMs: Integer): string;
begin
  Result := '<Grid.Resources>' +
    StyleXaml(HB_FILL_STYLES[hkDefault], 'Border', ['Background', '{ThemeResource AccentFillColorDefaultBrush}']) +
    StyleXaml(HB_FILL_STYLES[hkAccent], 'Border', ['Background', '{ThemeResource TextOnAccentFillColorPrimaryBrush}']) +
    StyleXaml(HB_FILL_STYLES[hkCritical], 'Border', ['Background', '{ThemeResource SystemFillColorCriticalBrush}']) +
    '<Storyboard x:Key="' + HB_STORYBOARD + '">' +
    '<DoubleAnimation Storyboard.TargetName="' + AName + HB_SCALE + '" Storyboard.TargetProperty="ScaleX"' +
    ' From="0" To="1" Duration="' + XamlDuration(AHoldMs) + '"/></Storyboard></Grid.Resources>' +
    '<Button x:Name="' + AName + HB_BUTTON + '"' + IfThen(AKind = hkAccent, ' Style="{StaticResource AccentButtonStyle}"', '') +
    ' Padding="0" HorizontalAlignment="Stretch"' +
    ' VerticalAlignment="Stretch" HorizontalContentAlignment="Stretch" VerticalContentAlignment="Stretch"' +
    ' AutomationProperties.HelpText="' + ExtXmlEscape(XT(sHbHelp)) + '">' +
    // activé sans appui maintenu (Narrateur, Accès vocal, Entrée) : confirmation dans un
    // menu volant natif, qui reçoit le focus (TWUIHoldButtonCore)
    '<FlyoutBase.AttachedFlyout><Flyout><StackPanel Spacing="12" MaxWidth="320">' +
    '<TextBlock Text="' + ExtXmlEscape(ACaption) + '" TextWrapping="Wrap"/>' +
    '<Button Content="' + ExtXmlEscape(XT(sHbConfirm)) + '" Style="{StaticResource AccentButtonStyle}"' +
    ' HorizontalAlignment="Right"/>' +
    '</StackPanel></Flyout></FlyoutBase.AttachedFlyout>' +
    '<Grid>' +
    '<Border x:Name="' + AName + HB_FILL + '" Style="{StaticResource ' + HB_FILL_STYLES[AKind] + '}" Opacity="0.35"' +
    ' IsHitTestVisible="False" CornerRadius="{ThemeResource ControlCornerRadius}">' +
    '<Border.RenderTransform><ScaleTransform x:Name="' + AName + HB_SCALE + '" ScaleX="0"/></Border.RenderTransform>' +
    '</Border>' +
    '<TextBlock x:Name="' + AName + HB_TEXT + '" Text="' + ExtXmlEscape(ACaption) + '" Margin="11,5,11,6"' +
    ' HorizontalAlignment="Center" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>' +
    '</Grid></Button>';
end;

function HoldButtonXaml(const AName, ANativeAttrs, ACaption: string; AKind: TWUIHoldKind; AHoldMs: Integer): string;
begin
  Result := RootXaml(AName, ANativeAttrs, HoldButtonContentXaml(AName, ACaption, AKind, AHoldMs), True);
end;

end.
