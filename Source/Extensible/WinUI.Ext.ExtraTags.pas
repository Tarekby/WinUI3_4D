{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ExtraTags;

// Extensions WinUI for Delphi : balises XAML <wui:ProgressSteps>, <wui:CodeBox>,
// <wui:PasswordStrength> et <wui:HoldButton> (xmlns:wui="using:WinUIForDelphi"),
// développées en XAML natif par le chargeur (WinUI.Xaml.Loader). Unité texte, sans
// WinRT : utilisée par l'aperçu, l'expert de l'IDE et les applications (via
// WinUI.Ext.XamlExtras).
//
//   <wui:ProgressSteps x:Name="psOrder" CurrentStep="{Binding Step, Mode=TwoWay}"
//     AllowStepClick="True" Orientation="Horizontal">
//     <x:String>Cart</x:String>
//     <x:String>Delivery;Address and date</x:String>
//     <x:String>Payment</x:String>
//   </wui:ProgressSteps>
//     étapes « Titre;Description » (enfants <x:String>, ou Items séparés par « | ») ;
//     HasError="True" : l'étape en cours est en erreur.
//
//   <wui:CodeBox x:Name="cbOtp" Header="Code" Length="6" GroupSize="3" Digits="True"
//     Value="{Binding Code, Mode=TwoWay}"/>
//   <wui:PasswordStrength x:Name="psPassword" Header="Password"
//     Password="{Binding Password, Mode=TwoWay}"/>
//   <wui:HoldButton x:Name="hbDelete" Content="Hold to delete" Kind="Critical" HoldTime="1500"/>
//
// Une extension de balisage ({Binding …}) est reportée sur la propriété native Tag de la
// racine : la liaison reste celle de WinUI. Les autres attributs (Width, Margin,
// Grid.Row…) sont reportés sur la racine Grid.

interface

/// Étapes d'une balise : enfants <x:String>, sinon Items séparés par « | »
function ExtraStepsOf(const AItems: TArray<string>; const AItemsAttr: string): TArray<string>;
/// Aspect d'un HoldButton écrit en XAML (Default, Accent, Critical)
function ExtraHoldKindOf(const S: string): Integer;

implementation

uses
  System.SysUtils, WinUI.Xaml.Loader, WinUI.Ext.ComboXaml, WinUI.Ext.ExtraXaml;

function IsMarkup(const S: string): Boolean;
begin
  Result := S.TrimLeft.StartsWith('{');
end;

function IsTrue(const S: string): Boolean;
begin
  Result := SameText(S.Trim, 'True');
end;

function ExtraStepsOf(const AItems: TArray<string>; const AItemsAttr: string): TArray<string>;
begin
  if Length(AItems) > 0 then
    Exit(Copy(AItems));
  Result := nil;
  if AItemsAttr.Trim = '' then
    Exit;
  for var S in AItemsAttr.Split(['|']) do
    Result := Result + [S];
end;

function ExtraHoldKindOf(const S: string): Integer;
begin
  if SameText(S.Trim, 'Accent') then
    Result := Ord(hkAccent)
  else if SameText(S.Trim, 'Critical') then
    Result := Ord(hkCritical)
  else
    Result := Ord(hkDefault);
end;

// Attribut lié : sur Tag de la racine (attributs natifs)
function BoundTag(const AAttrs, AValue: string): string;
begin
  Result := AAttrs;
  if IsMarkup(AValue) then
    Result := Result + ' Tag="' + ExtXmlEscape(AValue) + '"';
end;

function ExpandSteps(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
begin
  var Current := XamlKitProp(AProps, 'CurrentStep', '0');
  Result := ProgressStepsXaml(AName, BoundTag(ANativeAttrs, Current),
    ExtraStepsOf(AItems, XamlKitProp(AProps, 'Items', '')), StrToIntDef(Current.Trim, 0),
    SameText(XamlKitProp(AProps, 'Orientation', '').Trim, 'Vertical'), IsTrue(XamlKitProp(AProps, 'HasError', '')),
    IsTrue(XamlKitProp(AProps, 'AllowStepClick', '')));
end;

function ExpandCodeBox(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
begin
  Result := CodeBoxXaml(AName, BoundTag(ANativeAttrs, XamlKitProp(AProps, 'Value', '')),
    XamlKitProp(AProps, 'Header', ''), StrToIntDef(XamlKitProp(AProps, 'Length', '6'), 6),
    StrToIntDef(XamlKitProp(AProps, 'GroupSize', '0'), 0), not SameText(XamlKitProp(AProps, 'Digits', 'True').Trim, 'False'));
end;

function ExpandPassword(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
begin
  Result := PasswordStrengthXaml(AName, BoundTag(ANativeAttrs, XamlKitProp(AProps, 'Password', '')),
    XamlKitProp(AProps, 'Header', ''), XamlKitProp(AProps, 'PlaceholderText', ''));
end;

function ExpandHold(const ANameAttr, AName, ANativeAttrs: string;
  const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;
begin
  Result := HoldButtonXaml(AName, ANativeAttrs, XamlKitProp(AProps, 'Content', ''),
    TWUIHoldKind(ExtraHoldKindOf(XamlKitProp(AProps, 'Kind', ''))),
    StrToIntDef(XamlKitProp(AProps, 'HoldTime', '1200'), 1200));
end;

initialization
  XamlRegisterKitTag('ProgressSteps', ['Items', 'CurrentStep', 'HasError', 'AllowStepClick', 'Orientation'],
    ExpandSteps, 'WinUI.Ext.XamlExtras.TXamlProgressSteps');
  XamlRegisterKitTag('CodeBox', ['Header', 'Length', 'GroupSize', 'Digits', 'Value'], ExpandCodeBox,
    'WinUI.Ext.XamlExtras.TXamlCodeBox');
  XamlRegisterKitTag('PasswordStrength', ['Header', 'PlaceholderText', 'Password'], ExpandPassword,
    'WinUI.Ext.XamlExtras.TXamlPasswordStrength');
  XamlRegisterKitTag('HoldButton', ['Content', 'Kind', 'HoldTime'], ExpandHold,
    'WinUI.Ext.XamlExtras.TXamlHoldButton');
  // palette XAML (catégorie Extensions) de l'aperçu et de l'IDE
  XamlRegisterKitSnippet('ProgressSteps', '<wui:ProgressSteps Items="Cart|Delivery|Payment|Confirmation" CurrentStep="1"/>');
  XamlRegisterKitSnippet('CodeBox', '<wui:CodeBox Header="Code" Length="6" GroupSize="3"/>');
  XamlRegisterKitSnippet('PasswordStrength', '<wui:PasswordStrength Header="Password" Width="300"/>');
  XamlRegisterKitSnippet('HoldButton', '<wui:HoldButton Content="Hold to delete" Kind="Critical"/>');

end.
