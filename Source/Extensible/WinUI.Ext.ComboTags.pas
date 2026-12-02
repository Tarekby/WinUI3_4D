{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ComboTags;

// Extensions WinUI for Delphi : balise XAML <wui:MultiComboBox> (xmlns:wui="using:WinUIForDelphi"),
// développée en XAML natif par le chargeur (WinUI.Xaml.Loader). Unité texte, sans WinRT :
// utilisée par l'aperçu, l'expert de l'IDE et les applications (via WinUI.Ext.XamlCombos).
//
//   <wui:MultiComboBox x:Name="cbTags" Header="Tags" PlaceholderText="Choose…"
//     Items="Urgent;Normal;Low" SearchThreshold="10" Width="300"/>
//   <wui:MultiComboBox Items="Urgent;Normal;Low" Text="{Binding Tags, Mode=TwoWay}"/>
//     choix liés à une propriété texte du modèle de vue (« Urgent;Low »)
//
// Les éléments viennent aussi d'enfants <x:String>. Les autres attributs (Width, Margin,
// Grid.Row…) sont reportés sur la racine Grid produite.

interface

implementation

uses
  System.SysUtils, WinUI.Xaml.Loader, WinUI.Ext.ComboXaml;

// Text : choix séparés par « ; ». Une extension de balisage ({Binding …}, {x:Bind …})
// est reportée sur la propriété native Tag de la Grid racine : la liaison reste celle de
// WinUI (Mode=TwoWay pour que la source suive les choix), TXamlMultiComboBox suit Tag
function ExpandMultiCombo(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
begin
  var Attrs := ANativeAttrs;
  var Text := XamlKitProp(AProps, 'Text', '');
  if Text.TrimLeft.StartsWith('{') then
    Attrs := Attrs + ' Tag="' + ExtXmlEscape(Text) + '"';
  // éléments (Items="a;b" puis enfants <x:String>) écrits dans la liste pour l'aperçu
  var Items: TArray<string> := nil;
  for var S in XamlKitProp(AProps, 'Items', '').Split([';']) do
    if S.Trim <> '' then
      Items := Items + [S.Trim];
  Result := MultiComboXaml(AName, Attrs, XamlKitProp(AProps, 'PlaceholderText', ''),
    XamlKitProp(AProps, 'Header', ''), Items + AItems);
end;

initialization
  // propriété attachée : pas de champ, l'unité est déclarée à part
  XamlRegisterKitUnit('ComboBox.ClearButton', 'WinUI.Ext.XamlCombos');
  XamlRegisterKitTag('MultiComboBox', ['PlaceholderText', 'Header', 'Items', 'SearchThreshold', 'Text'],
    ExpandMultiCombo, 'WinUI.Ext.XamlCombos.TXamlMultiComboBox');
  // palette XAML (catégorie Extensions) de l'aperçu et de l'IDE
  XamlRegisterKitSnippet('ComboBox + ClearButton', '<ComboBox wui:ComboBox.ClearButton="True" Width="200"/>');
  XamlRegisterKitSnippet('MultiComboBox', '<wui:MultiComboBox Items="Item 1;Item 2;Item 3" Width="300"/>');

end.
