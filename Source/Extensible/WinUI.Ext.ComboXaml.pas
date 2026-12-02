{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ComboXaml;

// Extensions WinUI for Delphi : XAML des ComboBox étendus, en texte pur (sans WinRT),
// partagé par le composant du designer (WinUI.Ext.ComboControls), la balise XAML
// <wui:MultiComboBox> (WinUI.Ext.ComboTags) et le moteur d'exécution (WinUI.Ext.Combos).
//
// MultiComboBox : uniquement des éléments natifs. Un Button à l'aspect d'un ComboBox
// (pinceaux ComboBox* du thème, par ressources légères) affiche les éléments choisis en
// puces ; son Flyout contient une recherche et une ListView en sélection multiple.
// Les parties portent le nom de l'élément suivi de « __Partie ».

interface

uses
  System.SysUtils, System.StrUtils, System.Math, WinUI.Xaml.Lang;

const
  /// Parties du MultiComboBox (nom de l'élément + suffixe)
  MCB_HEADER = '__Header';
  MCB_BOX = '__Box';
  MCB_CONTENT = '__Content';
  MCB_PLACEHOLDER = '__Placeholder';
  MCB_CHIPS = '__Chips';
  MCB_MORE = '__More';
  MCB_CLEAR = '__Clear';
  MCB_FLYOUT = '__Flyout';
  MCB_PANEL = '__Panel';
  MCB_SEARCH = '__Search';
  MCB_LIST = '__List';
  /// Seuil par défaut d'affichage de la recherche (nombre d'éléments)
  MCB_SEARCH_THRESHOLD = 10;
  /// Marque (Tag) du bouton d'effacement inséré dans un ComboBox
  CLEAR_BUTTON_TAG = 'wui-clear';

  sMcbSearch: TXamlText = (EN: 'Search'; FR: 'Rechercher'; DE: 'Suchen'; JA: '検索');
  sMcbClear: TXamlText = (EN: 'Clear selection'; FR: 'Effacer la sélection'; DE: 'Auswahl löschen';
    JA: '選択をクリア');
  sMcbRemove: TXamlText = (EN: 'Remove %s'; FR: 'Retirer %s'; DE: '%s entfernen'; JA: '%s を削除');
  sMcbMore: TXamlText = (EN: '%d more: %s'; FR: '%d de plus : %s'; DE: '%d weitere: %s'; JA: 'ほか %d 件: %s');
  sCbClear: TXamlText = (EN: 'Clear'; FR: 'Effacer'; DE: 'Löschen'; JA: 'クリア');

/// Texte pour un attribut ou un nœud XAML
function ExtXmlEscape(const S: string): string;

/// Contenu (enfants) de la racine Grid d'un MultiComboBox nommé AName ; AItems : éléments
/// initiaux de la liste (aperçu sans code)
function MultiComboContentXaml(const AName, APlaceholder, AHeader: string;
  const AItems: TArray<string>): string;

/// Élément complet : <Grid x:Name="AName" ANativeAttrs> + contenu
function MultiComboXaml(const AName, ANativeAttrs, APlaceholder, AHeader: string;
  const AItems: TArray<string>): string;

/// Puce d'un élément choisi (texte + bouton ✕), chargeable seule (espaces de noms inclus).
/// AHeight : hauteur de la puce (selon la densité, voir ExtChipHeight)
function MultiComboChipXaml(const AText: string; AHeight: Integer): string;

/// Bouton ✕ inséré dans le gabarit d'un ComboBox (ligne 1, colonne 0, à droite) ;
/// AHeight : sa hauteur (selon la densité, voir ExtChipHeight)
function ClearButtonXaml(AHeight: Integer): string;

/// Hauteur d'une puce ou d'un bouton ✕ dans une zone de hauteur minimale AMinHeight
/// (ComboBoxMinHeight : 32, ou 24 en densité compacte) : 24, ou 18 en compact
function ExtChipHeight(AMinHeight: Double): Integer;

/// Bouton ✕ discret (SubtleButtonStyle, glyphe Cancel), partagé par les extensions
function ExtSubtleCloseButton(const AName, AExtra: string; AWidth, AHeight: Integer; AGlyphSize: Integer;
  const ATip: string): string;

implementation

const
  XMLNS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" ' +
    'xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"';

function ExtXmlEscape(const S: string): string;
begin
  Result := S.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;')
    .Replace(#13#10, '&#10;').Replace(#10, '&#10;').Replace(#13, '&#10;');
end;

function ExtChipHeight(AMinHeight: Double): Integer;
begin
  if (AMinHeight > 0) and (AMinHeight < 30) then
    Result := 18    // densité compacte (ComboBoxMinHeight = 24)
  else
    Result := 24;
end;

// Bouton ✕ discret : style natif SubtleButtonStyle (fond transparent, survol et appui
// natifs, suit le thème), texte secondaire ; glyphe Cancel
function ExtSubtleCloseButton(const AName, AExtra: string; AWidth, AHeight: Integer; AGlyphSize: Integer;
  const ATip: string): string;
begin
  Result := '<Button';
  if AName <> '' then
    Result := Result + ' x:Name="' + AName + '"';
  Result := Result + ' Style="{StaticResource SubtleButtonStyle}"' +
    Format(' Width="%d" Height="%d" Padding="0" MinWidth="0" MinHeight="0" IsTabStop="False"', [AWidth, AHeight]) +
    ' VerticalAlignment="Center" Foreground="{ThemeResource TextFillColorSecondaryBrush}"' +
    ' ToolTipService.ToolTip="' + ExtXmlEscape(ATip) + '" AutomationProperties.Name="' + ExtXmlEscape(ATip) + '"' +
    AExtra + Format('><FontIcon Glyph="&#xE711;" FontSize="%d"/></Button>', [AGlyphSize]);
end;

function MultiComboContentXaml(const AName, APlaceholder, AHeader: string;
  const AItems: TArray<string>): string;
var
  HeaderVis, Items: string;
begin
  // éléments écrits dans la ListView : visibles là où aucun code ne la remplit (aperçu
  // de l'IDE) ; à l'exécution, TWUIMultiComboCore la reconstruit
  Items := '';
  for var S in AItems do
    Items := Items + '<x:String>' + ExtXmlEscape(S) + '</x:String>';
  if AHeader = '' then
    HeaderVis := 'Collapsed'
  else
    HeaderVis := 'Visible';
  Result :=
    '<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>' +
    // en-tête : comme celui du ComboBox natif
    '<TextBlock x:Name="' + AName + MCB_HEADER + '" Text="' + ExtXmlEscape(AHeader) + '" Margin="0,0,0,8"' +
    ' Foreground="{ThemeResource ComboBoxHeaderForeground}" Visibility="' + HeaderVis + '" TextWrapping="Wrap"/>' +
    // zone : un Button natif. Ses couleurs sont celles du ComboBox dans tous les états
    // et tous les thèmes (mêmes ressources ControlFill*, ControlElevationBorderBrush) :
    // rien à redéfinir. Hauteur : ComboBoxMinHeight (32, 24 en densité compacte)
    '<Button x:Name="' + AName + MCB_BOX + '" Grid.Row="1" HorizontalAlignment="Stretch"' +
    ' HorizontalContentAlignment="Stretch" VerticalContentAlignment="Stretch" Padding="12,0,0,0"' +
    ' MinHeight="{ThemeResource ComboBoxMinHeight}" MinWidth="{ThemeResource ComboBoxThemeMinWidth}"' +
    ' CornerRadius="{ThemeResource ControlCornerRadius}" BorderThickness="{ThemeResource ComboBoxBorderThemeThickness}"' +
    ' AutomationProperties.Name="' + ExtXmlEscape(AHeader + IfThen(AHeader <> '', '', APlaceholder)) + '">' +
    // liste déroulante : recherche + ListView à cases à cocher
    '<Button.Flyout><Flyout x:Name="' + AName + MCB_FLYOUT + '" Placement="BottomEdgeAlignedLeft">' +
    '<Flyout.FlyoutPresenterStyle><Style TargetType="FlyoutPresenter">' +
    '<Setter Property="Padding" Value="4"/><Setter Property="MaxWidth" Value="100000"/>' +
    '<Setter Property="CornerRadius" Value="{ThemeResource OverlayCornerRadius}"/></Style></Flyout.FlyoutPresenterStyle>' +
    '<StackPanel x:Name="' + AName + MCB_PANEL + '" MinWidth="160" Spacing="4">' +
    '<TextBox x:Name="' + AName + MCB_SEARCH + '" PlaceholderText="' + ExtXmlEscape(XT(sMcbSearch)) + '"' +
    ' Visibility="Collapsed" Margin="4,4,4,0"/>' +
    '<ListView x:Name="' + AName + MCB_LIST + '" SelectionMode="Multiple" MaxHeight="320">' + Items +
    '</ListView></StackPanel></Flyout></Button.Flyout>' +
    // contenu de la zone : texte indicatif ou puces, « +N », effacement, flèche
    '<Grid x:Name="' + AName + MCB_CONTENT + '" Background="Transparent">' +
    '<Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>' +
    '<ColumnDefinition Width="38"/></Grid.ColumnDefinitions>' +
    '<TextBlock x:Name="' + AName + MCB_PLACEHOLDER + '" Text="' + ExtXmlEscape(APlaceholder) + '"' +
    ' Foreground="{ThemeResource ComboBoxPlaceHolderForeground}" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/>' +
    // puces, puis « +N » juste après la dernière puce affichée
    '<StackPanel Orientation="Horizontal" Spacing="6" VerticalAlignment="Center" HorizontalAlignment="Left">' +
    '<StackPanel x:Name="' + AName + MCB_CHIPS + '" Orientation="Horizontal" Spacing="4" VerticalAlignment="Center"/>' +
    '<TextBlock x:Name="' + AName + MCB_MORE + '" VerticalAlignment="Center" FontSize="12"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}" Visibility="Collapsed"/>' +
    '</StackPanel>' +
    ExtSubtleCloseButton(AName + MCB_CLEAR, ' Grid.Column="1" Margin="2,0,0,0" Visibility="Collapsed"', 28, 24, 10,
      XT(sMcbClear)) +
    '<FontIcon Grid.Column="2" Glyph="&#xE70D;" FontSize="12" Margin="0,0,14,0" HorizontalAlignment="Right"' +
    ' VerticalAlignment="Center" IsHitTestVisible="False" Foreground="{ThemeResource ComboBoxDropDownGlyphForeground}"/>' +
    '</Grid></Button>';
end;

function MultiComboXaml(const AName, ANativeAttrs, APlaceholder, AHeader: string;
  const AItems: TArray<string>): string;
var
  Attrs: string;
begin
  // aligné à gauche par défaut, comme un ComboBox (une Grid s'étire et se centre)
  Attrs := ANativeAttrs;
  if not Attrs.Contains('HorizontalAlignment=') then
    Attrs := Attrs + ' HorizontalAlignment="Left"';
  Result := '<Grid ' + XMLNS + ' x:Name="' + AName + '"' + Attrs + '>' +
    MultiComboContentXaml(AName, APlaceholder, AHeader, AItems) + '</Grid>';
end;

function MultiComboChipXaml(const AText: string; AHeight: Integer): string;
begin
  var Btn := AHeight - 4;   // bouton ✕ : 20 (14 en compact)
  Result := '<Border ' + XMLNS + Format(' Height="%d" Padding="%d,0,1,0" BorderThickness="1"', [AHeight, AHeight div 3]) +
    ' CornerRadius="{ThemeResource ControlCornerRadius}" Background="{ThemeResource ControlFillColorSecondaryBrush}"' +
    ' BorderBrush="{ThemeResource ControlStrokeColorDefaultBrush}">' +
    '<StackPanel Orientation="Horizontal" Spacing="2">' +
    '<TextBlock Text="' + ExtXmlEscape(AText) + '" FontSize="12" VerticalAlignment="Center" MaxWidth="160"' +
    ' TextTrimming="CharacterEllipsis"/>' +
    ExtSubtleCloseButton('', '', Btn, Btn, IfThen(AHeight < 24, 7, 8), Format(XT(sMcbRemove), [AText])) +
    '</StackPanel></Border>';
end;

function ClearButtonXaml(AHeight: Integer): string;
begin
  Result := ExtSubtleCloseButton('', ' Tag="' + CLEAR_BUTTON_TAG + '" Grid.Row="1" Grid.Column="0"' +
    ' HorizontalAlignment="Right" Margin="0,0,2,0" Visibility="Collapsed"', AHeight + 4, AHeight, 10, XT(sCbClear));
  Result := Result.Replace('<Button ', '<Button ' + XMLNS + ' ');
end;

end.
