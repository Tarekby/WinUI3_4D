{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.PickerXaml;

// Extensions WinUI for Delphi : XAML de LookupComboBox et DateRangePicker, en texte pur
// (sans WinRT), partagé par les composants du designer (WinUI.Ext.PickerControls), les
// balises XAML (WinUI.Ext.PickerTags) et le moteur d'exécution (WinUI.Ext.Pickers).
//
// Même principe que le MultiComboBox (WinUI.Ext.ComboXaml) : uniquement des éléments
// natifs. Un Button à l'aspect d'un ComboBox affiche le choix ; son Flyout contient
// - LookupComboBox : une recherche, les titres des colonnes et une ListView en
//   sélection simple dont chaque ligne aligne plusieurs colonnes ;
// - DateRangePicker : des plages prédéfinies et un CalendarView natif en sélection
//   multiple (la plage du premier au dernier jour y est cochée).
// Les parties portent le nom de l'élément suivi de « __Partie ».

interface

uses
  System.SysUtils, System.StrUtils, System.Math, WinUI.Xaml.Lang;

const
  /// Parties communes
  PK_HEADER = '__Header';
  PK_BOX = '__Box';
  PK_CONTENT = '__Content';
  PK_PLACEHOLDER = '__Placeholder';
  PK_TEXT = '__Text';
  PK_CLEAR = '__Clear';
  PK_FLYOUT = '__Flyout';
  PK_PANEL = '__Panel';
  /// LookupComboBox
  LK_SEARCH = '__Search';
  LK_COLUMNS = '__Columns';
  LK_LIST = '__List';
  LK_EMPTY = '__Empty';
  /// DateRangePicker
  DR_PRESETS = '__Presets';
  DR_PRESET = '__Preset';     // + numéro (0..DR_PRESET_COUNT - 1)
  DR_CALENDAR = '__Calendar';
  DR_HINT = '__Hint';
  DR_PRESET_COUNT = 6;
  /// Écart entre deux colonnes d'une ligne de LookupComboBox
  LK_COLUMN_GAP = 16;

  sLkNoMatch: TXamlText = (EN: 'No match'; FR: 'Aucun résultat'; DE: 'Keine Treffer'; JA: '一致する項目はありません');
  sDrFirst: TXamlText = (EN: 'Click the first day, then the last one'; FR: 'Cliquez sur le premier jour, puis sur le dernier';
    DE: 'Klicken Sie auf den ersten, dann auf den letzten Tag'; JA: '最初の日、続いて最後の日をクリックします');
  sDrLast: TXamlText = (EN: 'Now click the last day'; FR: 'Cliquez maintenant sur le dernier jour';
    DE: 'Klicken Sie jetzt auf den letzten Tag'; JA: '最後の日をクリックします');
  sDrPresets: array[0..DR_PRESET_COUNT - 1] of TXamlText = (
    (EN: 'Today'; FR: 'Aujourd''hui'; DE: 'Heute'; JA: '今日'),
    (EN: 'Last 7 days'; FR: '7 derniers jours'; DE: 'Letzte 7 Tage'; JA: '過去 7 日間'),
    (EN: 'Last 30 days'; FR: '30 derniers jours'; DE: 'Letzte 30 Tage'; JA: '過去 30 日間'),
    (EN: 'This month'; FR: 'Ce mois-ci'; DE: 'Dieser Monat'; JA: '今月'),
    (EN: 'Last month'; FR: 'Le mois dernier'; DE: 'Letzter Monat'; JA: '先月'),
    (EN: 'This year'; FR: 'Cette année'; DE: 'Dieses Jahr'; JA: '今年'));

/// Contenu (enfants) de la racine Grid d'un LookupComboBox nommé AName
function LookupComboContentXaml(const AName, APlaceholder, AHeader: string): string;

/// Élément complet : <Grid x:Name="AName" ANativeAttrs> + contenu
function LookupComboXaml(const AName, ANativeAttrs, APlaceholder, AHeader: string): string;

/// Lignes de la liste (ListViewItem, Tag = numéro de la ligne) dans un StackPanel
/// chargeable seul. AWidths : largeur de chaque colonne (DIP) ; AMain : colonne affichée
/// dans la zone (texte principal, les autres en texte secondaire)
function LookupRowsXaml(const ARows: TArray<TArray<string>>; const AWidths: TArray<Single>; AMain: Integer): string;

/// Titres des colonnes (enfants d'un StackPanel horizontal), chargeables seuls
function LookupTitlesXaml(const ATitles: TArray<string>; const AWidths: TArray<Single>): string;

/// Contenu (enfants) de la racine Grid d'un DateRangePicker nommé AName
function DateRangeContentXaml(const AName, APlaceholder, AHeader: string; AShowPresets: Boolean): string;

/// Élément complet : <Grid x:Name="AName" ANativeAttrs> + contenu
function DateRangeXaml(const AName, ANativeAttrs, APlaceholder, AHeader: string; AShowPresets: Boolean): string;

/// Texte d'une plage (« 12/03/2026 – 18/03/2026 », un seul jour : « 12/03/2026 ») ;
/// '' sans plage. AFormat : format de FormatDateTime ('' : date courte de la langue)
function DateRangeText(AStart, AEnd: TDateTime; const AFormat: string): string;

/// Plage prédéfinie AIndex (sDrPresets) autour de AToday
procedure DateRangePreset(AIndex: Integer; AToday: TDateTime; out AStart, AEnd: TDateTime);

implementation

uses
  System.DateUtils, WinUI.Ext.ComboXaml;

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

// En-tête + zone (Button à l'aspect d'un ComboBox, comme le MultiComboBox) avec son
// Flyout AFlyout ; contenu : texte indicatif ou texte choisi, effacement, glyphe AGlyph
function BoxXaml(const AName, APlaceholder, AHeader, AFlyout, AGlyph: string; AGlyphSize: Integer): string;
begin
  Result :=
    '<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>' +
    '<TextBlock x:Name="' + AName + PK_HEADER + '" Text="' + ExtXmlEscape(AHeader) + '" Margin="0,0,0,8"' +
    ' Foreground="{ThemeResource ComboBoxHeaderForeground}" Visibility="' + Vis(AHeader <> '') + '" TextWrapping="Wrap"/>' +
    '<Button x:Name="' + AName + PK_BOX + '" Grid.Row="1" HorizontalAlignment="Stretch"' +
    ' HorizontalContentAlignment="Stretch" VerticalContentAlignment="Stretch" Padding="12,0,0,0"' +
    ' MinHeight="{ThemeResource ComboBoxMinHeight}" MinWidth="{ThemeResource ComboBoxThemeMinWidth}"' +
    ' CornerRadius="{ThemeResource ControlCornerRadius}" BorderThickness="{ThemeResource ComboBoxBorderThemeThickness}"' +
    ' AutomationProperties.Name="' + ExtXmlEscape(IfThen(AHeader <> '', AHeader, APlaceholder)) + '">' +
    '<Button.Flyout><Flyout x:Name="' + AName + PK_FLYOUT + '" Placement="BottomEdgeAlignedLeft">' +
    '<Flyout.FlyoutPresenterStyle><Style TargetType="FlyoutPresenter">' +
    '<Setter Property="Padding" Value="4"/><Setter Property="MaxWidth" Value="100000"/>' +
    '<Setter Property="CornerRadius" Value="{ThemeResource OverlayCornerRadius}"/></Style></Flyout.FlyoutPresenterStyle>' +
    AFlyout + '</Flyout></Button.Flyout>' +
    '<Grid x:Name="' + AName + PK_CONTENT + '" Background="Transparent">' +
    '<Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>' +
    '<ColumnDefinition Width="38"/></Grid.ColumnDefinitions>' +
    '<TextBlock x:Name="' + AName + PK_PLACEHOLDER + '" Text="' + ExtXmlEscape(APlaceholder) + '"' +
    ' Foreground="{ThemeResource ComboBoxPlaceHolderForeground}" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>' +
    '<TextBlock x:Name="' + AName + PK_TEXT + '" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"' +
    ' Visibility="Collapsed"/>' +
    ExtSubtleCloseButton(AName + PK_CLEAR, ' Grid.Column="1" Margin="2,0,0,0" Visibility="Collapsed"', 28, 24, 10,
      XT(sCbClear)) +
    '<FontIcon Grid.Column="2" Glyph="' + AGlyph + '" FontSize="' + IntToStr(AGlyphSize) + '" Margin="0,0,14,0"' +
    ' HorizontalAlignment="Right" VerticalAlignment="Center" IsHitTestVisible="False"' +
    ' Foreground="{ThemeResource ComboBoxDropDownGlyphForeground}"/>' +
    '</Grid></Button>';
end;

function RootXaml(const AName, ANativeAttrs, AContent: string): string;
var
  Attrs: string;
begin
  // aligné à gauche par défaut, comme un ComboBox (une Grid s'étire et se centre)
  Attrs := ANativeAttrs;
  if not Attrs.Contains('HorizontalAlignment=') then
    Attrs := Attrs + ' HorizontalAlignment="Left"';
  Result := '<Grid ' + XMLNS + ' x:Name="' + AName + '"' + Attrs + '>' + AContent + '</Grid>';
end;

{ LookupComboBox }

function LookupComboContentXaml(const AName, APlaceholder, AHeader: string): string;
begin
  Result := BoxXaml(AName, APlaceholder, AHeader,
    '<StackPanel x:Name="' + AName + PK_PANEL + '" MinWidth="160" Spacing="4">' +
    '<TextBox x:Name="' + AName + LK_SEARCH + '" PlaceholderText="' + ExtXmlEscape(XT(sMcbSearch)) + '"' +
    ' Visibility="Collapsed" Margin="4,4,4,0"/>' +
    // titres : alignés sur le contenu des lignes (marge intérieure d'un ListViewItem)
    '<StackPanel x:Name="' + AName + LK_COLUMNS + '" Orientation="Horizontal" Margin="16,4,12,0"' +
    ' Visibility="Collapsed"/>' +
    '<ListView x:Name="' + AName + LK_LIST + '" SelectionMode="Single" IsItemClickEnabled="True" MaxHeight="320"/>' +
    '<TextBlock x:Name="' + AName + LK_EMPTY + '" Text="' + ExtXmlEscape(XT(sLkNoMatch)) + '" Margin="16,4,12,8"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}" Visibility="Collapsed"/>' +
    '</StackPanel>', '&#xE70D;', 12);
end;

function LookupComboXaml(const AName, ANativeAttrs, APlaceholder, AHeader: string): string;
begin
  Result := RootXaml(AName, ANativeAttrs, LookupComboContentXaml(AName, APlaceholder, AHeader));
end;

function CellsXaml(const ACells: TArray<string>; const AWidths: TArray<Single>; AMain: Integer;
  const AExtra: string): string;
var
  W: Single;
begin
  Result := '';
  for var C := 0 to High(AWidths) do
  begin
    W := AWidths[C];
    var S := '';
    if C <= High(ACells) then
      S := ACells[C];
    Result := Result + '<TextBlock Text="' + ExtXmlEscape(S) + '"' +
      Format(' Width="%d"', [Ceil(W)]) + ' TextTrimming="CharacterEllipsis" VerticalAlignment="Center"' + AExtra;
    if C < High(AWidths) then
      Result := Result + Format(' Margin="0,0,%d,0"', [LK_COLUMN_GAP]);
    if (AMain >= 0) and (C <> AMain) then
      Result := Result + ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"';
    Result := Result + '/>';
  end;
end;

function LookupRowsXaml(const ARows: TArray<TArray<string>>; const AWidths: TArray<Single>; AMain: Integer): string;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    SB.Append('<StackPanel ' + XMLNS + '>');
    for var R := 0 to High(ARows) do
    begin
      SB.Append('<ListViewItem Tag="' + IntToStr(R) + '"');
      // nom accessible : toutes les colonnes
      SB.Append(' AutomationProperties.Name="' + ExtXmlEscape(string.Join(', ', ARows[R])) + '">');
      // ItemClick d'un élément qui est son propre conteneur : ClickedItem est son contenu
      SB.Append('<StackPanel Orientation="Horizontal" Tag="' + IntToStr(R) + '">');
      SB.Append(CellsXaml(ARows[R], AWidths, AMain, ''));
      SB.Append('</StackPanel></ListViewItem>');
    end;
    SB.Append('</StackPanel>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function LookupTitlesXaml(const ATitles: TArray<string>; const AWidths: TArray<Single>): string;
begin
  Result := '<StackPanel ' + XMLNS + ' Orientation="Horizontal">' +
    CellsXaml(ATitles, AWidths, -1, ' FontSize="12" Foreground="{ThemeResource TextFillColorSecondaryBrush}"') +
    '</StackPanel>';
end;

{ DateRangePicker }

function DateRangeContentXaml(const AName, APlaceholder, AHeader: string; AShowPresets: Boolean): string;
var
  Presets: string;
begin
  Presets := '';
  for var I := 0 to DR_PRESET_COUNT - 1 do
    Presets := Presets + '<Button x:Name="' + AName + DR_PRESET + IntToStr(I) + '" Style="{StaticResource SubtleButtonStyle}"' +
      ' HorizontalAlignment="Stretch" HorizontalContentAlignment="Left" Padding="11,6"' +
      ' Content="' + ExtXmlEscape(XT(sDrPresets[I])) + '"/>';
  Result := BoxXaml(AName, APlaceholder, AHeader,
    '<Grid x:Name="' + AName + PK_PANEL + '">' +
    '<Grid.ColumnDefinitions><ColumnDefinition Width="Auto"/><ColumnDefinition Width="Auto"/></Grid.ColumnDefinitions>' +
    // plages prédéfinies, séparées du calendrier par un trait
    '<Border x:Name="' + AName + DR_PRESETS + '" BorderThickness="0,0,1,0" Padding="0,4,4,4" Margin="0,0,4,0"' +
    ' BorderBrush="{ThemeResource DividerStrokeColorDefaultBrush}" Visibility="' + Vis(AShowPresets) + '">' +
    '<StackPanel Spacing="2" MinWidth="140">' + Presets + '</StackPanel></Border>' +
    '<StackPanel Grid.Column="1">' +
    '<CalendarView x:Name="' + AName + DR_CALENDAR + '" SelectionMode="Multiple" BorderThickness="0"' +
    ' Background="Transparent"/>' +
    '<TextBlock x:Name="' + AName + DR_HINT + '" Text="' + ExtXmlEscape(XT(sDrFirst)) + '" FontSize="12"' +
    ' Margin="12,0,12,8" TextWrapping="Wrap" MaxWidth="280" Foreground="{ThemeResource TextFillColorSecondaryBrush}"/>' +
    '</StackPanel></Grid>', '&#xE787;', 14);
end;

function DateRangeXaml(const AName, ANativeAttrs, APlaceholder, AHeader: string; AShowPresets: Boolean): string;
begin
  Result := RootXaml(AName, ANativeAttrs, DateRangeContentXaml(AName, APlaceholder, AHeader, AShowPresets));
end;

function DateRangeText(AStart, AEnd: TDateTime; const AFormat: string): string;

  function F(D: TDateTime): string;
  begin
    if AFormat <> '' then
      Result := FormatDateTime(AFormat, D)
    else
      Result := DateToStr(D);
  end;

begin
  if AStart = 0 then
    Exit('');
  if (AEnd = 0) or (DateOf(AEnd) = DateOf(AStart)) then
    Exit(F(AStart));
  Result := F(AStart) + ' – ' + F(AEnd);
end;

procedure DateRangePreset(AIndex: Integer; AToday: TDateTime; out AStart, AEnd: TDateTime);
var
  T: TDateTime;
begin
  T := DateOf(AToday);
  AEnd := T;
  case AIndex of
    1: AStart := T - 6;
    2: AStart := T - 29;
    3:
      begin
        AStart := StartOfTheMonth(T);
        AEnd := DateOf(EndOfTheMonth(T));
      end;
    4:
      begin
        AStart := StartOfTheMonth(IncMonth(T, -1));
        AEnd := DateOf(EndOfTheMonth(AStart));
      end;
    5:
      begin
        AStart := StartOfTheYear(T);
        AEnd := DateOf(EndOfTheYear(T));
      end;
  else
    AStart := T;
  end;
end;

end.
