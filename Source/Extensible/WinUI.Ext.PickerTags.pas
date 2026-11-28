{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.PickerTags;

// Extensions WinUI for Delphi : balises XAML <wui:LookupComboBox> et <wui:DateRangePicker>
// (xmlns:wui="using:WinUIForDelphi"), développées en XAML natif par le chargeur
// (WinUI.Xaml.Loader). Unité texte, sans WinRT : utilisée par l'aperçu, l'expert de l'IDE
// et les applications (via WinUI.Ext.XamlPickers).
//
//   <wui:LookupComboBox x:Name="lcbCountry" Header="Country" ColumnTitles="Country;Capital"
//     ListFieldIndex="0" KeyValue="{Binding Country, Mode=TwoWay}" Width="300">
//     <x:String>FR=France;Paris</x:String>
//     <x:String>DE=Germany;Berlin</x:String>
//   </wui:LookupComboBox>
//     lignes « Clé=Colonne1;Colonne2 » (enfants <x:String>, ou Items séparés par « | ») ;
//
//   <wui:DateRangePicker x:Name="drpStay" Header="Stay" StartDate="{Binding From, Mode=TwoWay}"
//     EndDate="{Binding To, Mode=TwoWay}" ShowPresets="True"/>
//     dates au format 2026-03-12, ou liées (TDateTime ou texte du modèle de vue).
//
// Une extension de balisage ({Binding …}) est reportée sur la propriété native Tag d'un
// élément produit (racine, ou zone pour EndDate) : la liaison reste celle de WinUI. Les
// autres attributs (Width, Margin, Grid.Row…) sont reportés sur la racine Grid.

interface

implementation

uses
  System.SysUtils, WinUI.Xaml.Loader, WinUI.Ext.ComboXaml, WinUI.Ext.PickerXaml;

function IsMarkup(const S: string): Boolean;
begin
  Result := S.TrimLeft.StartsWith('{');
end;

function ExpandLookup(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
begin
  var Attrs := ANativeAttrs;
  var Key := XamlKitProp(AProps, 'KeyValue', '');
  if IsMarkup(Key) then
    Attrs := Attrs + ' Tag="' + ExtXmlEscape(Key) + '"';
  Result := LookupComboXaml(AName, Attrs, XamlKitProp(AProps, 'PlaceholderText', ''),
    XamlKitProp(AProps, 'Header', ''));
end;

function ExpandDateRange(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
begin
  var Attrs := ANativeAttrs;
  var StartDate := XamlKitProp(AProps, 'StartDate', '');
  if IsMarkup(StartDate) then
    Attrs := Attrs + ' Tag="' + ExtXmlEscape(StartDate) + '"';
  Result := DateRangeXaml(AName, Attrs, XamlKitProp(AProps, 'PlaceholderText', ''),
    XamlKitProp(AProps, 'Header', ''), not SameText(XamlKitProp(AProps, 'ShowPresets', 'True'), 'False'));
  // EndDate lié : sur la zone (Button)
  var EndDate := XamlKitProp(AProps, 'EndDate', '');
  if IsMarkup(EndDate) then
  begin
    var BoxName := 'x:Name="' + AName + PK_BOX + '"';
    Result := Result.Replace(BoxName, BoxName + ' Tag="' + ExtXmlEscape(EndDate) + '"', []);
  end;
end;

initialization
  XamlRegisterKitTag('LookupComboBox', ['PlaceholderText', 'Header', 'Items', 'ColumnTitles', 'ListFieldIndex',
    'KeyValue', 'SearchThreshold', 'ClearButton'], ExpandLookup, 'WinUI.Ext.XamlPickers.TXamlLookupComboBox');
  XamlRegisterKitTag('DateRangePicker', ['PlaceholderText', 'Header', 'StartDate', 'EndDate', 'MinDate', 'MaxDate',
    'DateFormat', 'ShowPresets'], ExpandDateRange, 'WinUI.Ext.XamlPickers.TXamlDateRangePicker');
  // palette XAML (catégorie Extensions) de l'aperçu et de l'IDE
  XamlRegisterKitSnippet('LookupComboBox', '<wui:LookupComboBox ColumnTitles="Name;Detail" ' +
    'Items="1=Item 1;Detail 1|2=Item 2;Detail 2" Width="300"/>');
  XamlRegisterKitSnippet('DateRangePicker', '<wui:DateRangePicker Header="Period" Width="300"/>');

end.
