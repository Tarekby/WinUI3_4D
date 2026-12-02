{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ComboExTags;

// Extensions WinUI for Delphi : balise XAML <wui:ComboBoxEx> (xmlns:wui="using:WinUIForDelphi"),
// développée en ComboBox natif par le chargeur (WinUI.Xaml.Loader). Unité texte, sans
// WinRT : utilisée par l'aperçu, l'expert de l'IDE et les applications (via
// WinUI.Ext.XamlComboEx).
//
//   <wui:ComboBoxEx x:Name="cbCity" Header="City" PlaceholderText="Choose…"
//     SearchMode="Contains" IsEditable="True" Width="260">
//     <x:String>Lisbon;Europe;&#xE909;</x:String>
//     <x:String>Tokyo;Asia;&#xE774;</x:String>
//     <x:String>Paris;Europe;;flags/fr.png</x:String>
//   </wui:ComboBoxEx>
//
// Un élément : « Texte;Groupe;Icône;Image;Description » (enfants <x:String>, ou attribut
// Items séparé par « | ») ; seul le texte est obligatoire. Icône : caractère (&#xE909;) ou
// code hexa (E909). Image : fichier (relatif au dossier de l'exécutable) ou URI.
// Description : deuxième ligne.
// Attributs propres : Items, SearchMode (None, StartsWith, Contains), Grouped (True par
// défaut), ImageSize, ImageShape (Square, Circle : PersonPicture natif, photo ou
// initiales), SelectedIndex (index de l'élément, en-têtes non comptés). Les autres
// (Header, PlaceholderText, IsEditable, Width, Margin…) restent ceux du ComboBox natif.

interface

uses
  WinUI.Xaml.Loader, WinUI.Ext.ComboExXaml;

/// Éléments déclarés : attribut Items (« | » entre éléments) puis enfants <x:String>
function XamlComboExEntries(const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): TArray<TWUIComboExEntry>;
/// SearchMode écrit dans le XAML (StartsWith par défaut)
function XamlComboExSearchMode(const AValue: string): TWUIComboSearchMode;
/// ImageShape écrit dans le XAML (Square par défaut)
function XamlComboExImageShape(const AValue: string): TWUIComboImageShape;

implementation

uses
  System.SysUtils;

function XamlComboExEntries(const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): TArray<TWUIComboExEntry>;
begin
  Result := nil;
  for var S in XamlKitProp(AProps, 'Items', '').Split(['|']) do
    if S.Trim <> '' then
      Result := Result + [ComboExParseEntry(S)];
  for var S in AItems do
    if S.Trim <> '' then
      Result := Result + [ComboExParseEntry(S)];
end;

function XamlComboExSearchMode(const AValue: string): TWUIComboSearchMode;
begin
  if SameText(AValue, 'None') then
    Result := csmNone
  else if SameText(AValue, 'Contains') then
    Result := csmContains
  else
    Result := csmStartsWith;
end;

function XamlComboExImageShape(const AValue: string): TWUIComboImageShape;
begin
  if SameText(AValue, 'Circle') then
    Result := cisCircle
  else
    Result := cisSquare;
end;

// ComboBox natif avec ses éléments : l'aperçu les affiche ; à l'exécution,
// TXamlComboBoxEx les reprend (recherche, sélection par élément)
function ExpandComboEx(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
begin
  var Entries := XamlComboExEntries(AProps, AItems);
  var Attrs := ANativeAttrs;
  // SelectedIndex : index de l'élément ; la ligne native compte les en-têtes
  var Sel := StrToIntDef(XamlKitProp(AProps, 'SelectedIndex', ''), -1);
  var Grouped := not SameText(XamlKitProp(AProps, 'Grouped', ''), 'False');
  if (Sel >= 0) and (Sel < Length(Entries)) then
  begin
    var Slots := ComboExLayout(Entries, Grouped);
    for var I := 0 to High(Slots) do
      if Slots[I].Entry = Sel then
        Attrs := Attrs + Format(' SelectedIndex="%d"', [I]);
  end;
  Result := ComboExXaml(ANameAttr, AName, Attrs, Entries, Grouped,
    StrToIntDef(XamlKitProp(AProps, 'ImageSize', ''), CBX_IMAGE_SIZE),
    XamlComboExImageShape(XamlKitProp(AProps, 'ImageShape', '')));
end;

initialization
  XamlRegisterKitTag('ComboBoxEx', ['Items', 'SearchMode', 'Grouped', 'ImageSize', 'ImageShape',
    'SelectedIndex'],
    ExpandComboEx, 'WinUI.Ext.XamlComboEx.TXamlComboBoxEx');
  // palette XAML (catégorie Extensions) de l'aperçu et de l'IDE
  XamlRegisterKitSnippet('ComboBoxEx', '<wui:ComboBoxEx SearchMode="Contains" IsEditable="True" Width="260" ' +
    'Items="Lisbon;Europe;E909|Paris;Europe;E909|Tokyo;Asia;E774|Kyoto;Asia;E774"/>');

end.
