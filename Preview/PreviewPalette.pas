{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit PreviewPalette;

// Palette de contrôles de l'aperçu (comme la palette d'outils de la VCL) : modèle de
// vue (WinUI.Xaml.Binding) d'une ListView native dont les éléments se glissent sur
// l'aperçu (CanDragItems, glisser-déposer de WinUI). Chaque élément porte le XAML
// inséré. Hors filtre : une sélection rangée par catégorie ; avec un filtre : en plus,
// toutes les balises visuelles de WinUI qui correspondent.

interface

uses
  System.SysUtils, System.Generics.Collections, Winapi.WinRT, WinUI.Xaml.Binding, WinUI.Xaml.CodeGen,
  WinUI.Xaml.Lang, WinUI.Xaml.Loader;

type
  TPaletteItem = class(TXamlViewModel)
  private
    FName: string;
    FSnippet: string;
    FIsHeader: Boolean;
    function GetItemVisibility: string;
    function GetHeaderVisibility: string;
  public
    constructor Create(const AName, ASnippet: string; AIsHeader: Boolean);
    function ToString: string; override;
    /// XAML inséré (vide : titre de catégorie)
    property Snippet: string read FSnippet;
    property IsHeader: Boolean read FIsHeader;
  published
    property Name: string read FName;
    property Tip: string read FSnippet;
    property ItemVisibility: string read GetItemVisibility;
    property HeaderVisibility: string read GetHeaderVisibility;
  end;

  TPalette = class(TXamlViewModel)
  private
    FFilter: string;
    FItems: TXamlList;
    FItemsRef: IInspectable;
    FAll: TList<IInspectable>;
    procedure SetFilter(const AValue: string);
    procedure ApplyFilter;
  public
    constructor Create;
    destructor Destroy; override;
  published
    property Filter: string read FFilter write SetFilter;
    property Items: TXamlList read FItems;
  end;

implementation

type
  TPaletteEntry = record
    Category: Integer;
    Snippet: string;
  end;

const
  sCategories: array[0..7] of TXamlText = (
    (EN: 'Common'; FR: 'Courants'; DE: 'Allgemein'; JA: '一般'),
    (EN: 'Text'; FR: 'Texte'; DE: 'Text'; JA: 'テキスト'),
    (EN: 'Collections'; FR: 'Collections'; DE: 'Sammlungen'; JA: 'コレクション'),
    (EN: 'Date and time'; FR: 'Date et heure'; DE: 'Datum und Uhrzeit'; JA: '日付と時刻'),
    (EN: 'Status and info'; FR: 'État et informations'; DE: 'Status und Info'; JA: '状態と情報'),
    (EN: 'Media'; FR: 'Médias'; DE: 'Medien'; JA: 'メディア'),
    (EN: 'Layout'; FR: 'Disposition'; DE: 'Layout'; JA: 'レイアウト'),
    (EN: 'Shapes'; FR: 'Formes'; DE: 'Formen'; JA: '図形'));
  sExtensions: TXamlText = (EN: 'Extensions'; FR: 'Extensions'; DE: 'Erweiterungen'; JA: '拡張機能');
  sOtherTags: TXamlText = (EN: 'All controls'; FR: 'Tous les contrôles'; DE: 'Alle Steuerelemente';
    JA: 'すべてのコントロール');

  // XAML inséré : le nom de la balise sert de texte (comme le concepteur de Visual Studio)
  Entries: array[0..40] of TPaletteEntry = (
    (Category: 0; Snippet: '<Button Content="Button"/>'),
    (Category: 0; Snippet: '<ToggleButton Content="ToggleButton"/>'),
    (Category: 0; Snippet: '<DropDownButton Content="DropDownButton"/>'),
    (Category: 0; Snippet: '<HyperlinkButton Content="HyperlinkButton"/>'),
    (Category: 0; Snippet: '<CheckBox Content="CheckBox"/>'),
    (Category: 0; Snippet: '<RadioButton Content="RadioButton"/>'),
    (Category: 0; Snippet: '<ToggleSwitch/>'),
    (Category: 0; Snippet: '<ComboBox Width="200"/>'),
    (Category: 0; Snippet: '<Slider Width="200"/>'),
    (Category: 1; Snippet: '<TextBlock Text="TextBlock"/>'),
    (Category: 1; Snippet: '<TextBox Width="200"/>'),
    (Category: 1; Snippet: '<PasswordBox Width="200"/>'),
    (Category: 1; Snippet: '<NumberBox Width="200"/>'),
    (Category: 1; Snippet: '<AutoSuggestBox Width="200"/>'),
    (Category: 1; Snippet: '<RichEditBox Width="200" Height="100"/>'),
    (Category: 2; Snippet: '<ListView Height="200"/>'),
    (Category: 2; Snippet: '<GridView Height="200"/>'),
    (Category: 2; Snippet: '<TreeView Height="200"/>'),
    (Category: 2; Snippet: '<FlipView Height="200"/>'),
    (Category: 3; Snippet: '<CalendarDatePicker/>'),
    (Category: 3; Snippet: '<DatePicker/>'),
    (Category: 3; Snippet: '<TimePicker/>'),
    (Category: 3; Snippet: '<CalendarView/>'),
    (Category: 4; Snippet: '<ProgressBar Width="200" Value="50"/>'),
    (Category: 4; Snippet: '<ProgressRing IsActive="True"/>'),
    (Category: 4; Snippet: '<InfoBar Title="InfoBar" IsOpen="True"/>'),
    (Category: 4; Snippet: '<RatingControl/>'),
    (Category: 4; Snippet: '<InfoBadge Value="1"/>'),
    (Category: 5; Snippet: '<Image Width="100" Height="100"/>'),
    (Category: 5; Snippet: '<PersonPicture/>'),
    (Category: 6; Snippet: '<Grid MinHeight="100"/>'),
    (Category: 6; Snippet: '<StackPanel MinHeight="40" Spacing="8"/>'),
    (Category: 6; Snippet: '<Canvas Height="200"/>'),
    (Category: 6; Snippet: '<RelativePanel MinHeight="100"/>'),
    (Category: 6; Snippet: '<Border MinHeight="40" Padding="8" BorderThickness="1" BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}"/>'),
    (Category: 6; Snippet: '<ScrollViewer Height="200"/>'),
    (Category: 6; Snippet: '<Expander Header="Expander"/>'),
    (Category: 6; Snippet: '<Viewbox Height="100"/>'),
    (Category: 7; Snippet: '<Rectangle Width="100" Height="60" Fill="{ThemeResource AccentFillColorDefaultBrush}"/>'),
    (Category: 7; Snippet: '<Ellipse Width="80" Height="80" Fill="{ThemeResource AccentFillColorDefaultBrush}"/>'),
    (Category: 7; Snippet: '<Line X2="100" Stroke="{ThemeResource TextFillColorPrimaryBrush}"/>'));

function TagOf(const ASnippet: string): string;
begin
  Result := ASnippet.Substring(1);
  var P := Result.IndexOfAny([' ', '/', '>']);
  if P >= 0 then
    Result := Result.Substring(0, P);
end;

{ TPaletteItem }

constructor TPaletteItem.Create(const AName, ASnippet: string; AIsHeader: Boolean);
begin
  inherited Create;
  FName := AName;
  FSnippet := ASnippet;
  FIsHeader := AIsHeader;
end;

function TPaletteItem.ToString: string;
begin
  Result := FName;
end;

function TPaletteItem.GetItemVisibility: string;
begin
  if FIsHeader then
    Result := 'Collapsed'
  else
    Result := 'Visible';
end;

function TPaletteItem.GetHeaderVisibility: string;
begin
  if FIsHeader then
    Result := 'Visible'
  else
    Result := 'Collapsed';
end;

{ TPalette }

constructor TPalette.Create;
begin
  inherited Create;
  FItems := TXamlList.Create;
  FItemsRef := FItems;
  FAll := TList<IInspectable>.Create;
  ApplyFilter;
end;

destructor TPalette.Destroy;
begin
  FAll.Free;
  inherited;
end;

procedure TPalette.SetFilter(const AValue: string);
begin
  if AValue = FFilter then
    Exit;
  FFilter := AValue;
  ApplyFilter;
end;

procedure TPalette.ApplyFilter;
var
  Items: TArray<IInspectable>;
begin
  // les objets vivent dans FAll tant que la liste les affiche
  FAll.Clear;
  var F := FFilter.Trim.ToLower;
  var Known := TDictionary<string, Boolean>.Create;
  try
    var Elements := XamlElementTags;
    for var C := Low(sCategories) to High(sCategories) do
    begin
      var Header := False;
      for var E in Entries do
      begin
        var Tag := TagOf(E.Snippet);
        Known.AddOrSetValue(Tag, True);
        // balise absente de cette version de WinUI : pas proposée
        if (E.Category <> C) or (TArray.IndexOf<string>(Elements, Tag) < 0) or
          ((F <> '') and not Tag.ToLower.Contains(F)) then
          Continue;
        if not Header then
        begin
          Header := True;
          FAll.Add(TPaletteItem.Create(XT(sCategories[C]), '', True));
        end;
        FAll.Add(TPaletteItem.Create(Tag, E.Snippet, False));
      end;
    end;
    // extensions (Source\Extensible…) : entrées déclarées par XamlRegisterKitSnippet
    var ExtHeader := False;
    for var K in XamlKitSnippets do
    begin
      if (F <> '') and not K.Key.ToLower.Contains(F) then
        Continue;
      if not ExtHeader then
      begin
        ExtHeader := True;
        FAll.Add(TPaletteItem.Create(XT(sExtensions), '', True));
      end;
      FAll.Add(TPaletteItem.Create(K.Key, K.Value, False));
    end;
    // recherche : toutes les autres balises visuelles qui correspondent
    if F <> '' then
    begin
      var Header := False;
      for var Tag in Elements do
        if not Known.ContainsKey(Tag) and Tag.ToLower.Contains(F) and XamlIsUIElement(Tag) and (Tag <> 'Window') then
        begin
          if not Header then
          begin
            Header := True;
            FAll.Add(TPaletteItem.Create(XT(sOtherTags), '', True));
          end;
          FAll.Add(TPaletteItem.Create(Tag, '<' + Tag + '/>', False));
        end;
    end;
  finally
    Known.Free;
  end;
  Items := FAll.ToArray;
  FItems.SetItems(Items);
end;

end.
