{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Lang;

// Langue des messages de WinUI for Delphi : celle de RAD Studio dans l'expert et l'aperçu
// (réglée par BDSSetLang), celle de Windows dans les applications.
// Chaque texte est un TXamlText (une valeur par langue) ; XT le traduit.

interface

type
  TXamlLanguage = (xlEnglish, xlFrench, xlGerman, xlJapanese);

  TXamlText = record
    EN, FR, DE, JA: string;
  end;

var
  /// Langue courante ; par défaut celle de Windows (XamlIdeLanguage dans l'IDE)
  XamlLanguage: TXamlLanguage;

/// Texte dans la langue courante (anglais si la traduction manque)
function XT(const AText: TXamlText): string;

/// « Libellé : texte » avec la ponctuation de la langue (espace avant « : » en français)
function XamlLabel(const ALabel, AText: string): string;

/// Langue de l'interface de Windows (anglais si elle n'est pas prise en charge)
function XamlSystemLanguage: TXamlLanguage;
/// Langue de RAD Studio (HKCU\Software\Embarcadero\Locales pour bds.exe, sinon
/// InstallLanguage), sinon celle de Windows
function XamlIdeLanguage: TXamlLanguage;
/// Code à deux lettres : EN, FR, DE, JA
function XamlLanguageCode(ALanguage: TXamlLanguage): string;
/// Langue d'un code (EN, FR, fr-FR, DE, JA…) ; False si inconnu
function XamlLanguageFromCode(const ACode: string; out ALanguage: TXamlLanguage): Boolean;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Win.Registry;

const
  Codes: array[TXamlLanguage] of string = ('EN', 'FR', 'DE', 'JA');

function XamlLabel(const ALabel, AText: string): string;
const
  sLabelFmt: TXamlText = (EN: '%0:s: %1:s'; FR: '%0:s : %1:s'; DE: '%0:s: %1:s'; JA: '%0:s: %1:s');
begin
  Result := Format(XT(sLabelFmt), [ALabel, AText]);
end;

function XT(const AText: TXamlText): string;
begin
  case XamlLanguage of
    xlFrench: Result := AText.FR;
    xlGerman: Result := AText.DE;
    xlJapanese: Result := AText.JA;
  else
    Result := AText.EN;
  end;
  if Result = '' then
    Result := AText.EN;
end;

function XamlLanguageCode(ALanguage: TXamlLanguage): string;
begin
  Result := Codes[ALanguage];
end;

function XamlLanguageFromCode(const ACode: string; out ALanguage: TXamlLanguage): Boolean;
begin
  var Code := ACode.Trim.Substring(0, 2).ToUpper;
  for var L := Low(TXamlLanguage) to High(TXamlLanguage) do
    if Codes[L] = Code then
    begin
      ALanguage := L;
      Exit(True);
    end;
  Result := False;
end;

function XamlSystemLanguage: TXamlLanguage;
begin
  case GetUserDefaultUILanguage and $3FF of    // langue principale
    LANG_FRENCH: Result := xlFrench;
    LANG_GERMAN: Result := xlGerman;
    LANG_JAPANESE: Result := xlJapanese;
  else
    Result := xlEnglish;
  end;
end;

function XamlIdeLanguage: TXamlLanguage;
var
  Reg: TRegistry;
  Keys: TStringList;
  App, Code: string;
begin
  Reg := TRegistry.Create(KEY_READ);
  Keys := TStringList.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    // installation la plus récente de RAD Studio
    if Reg.OpenKeyReadOnly('Software\Embarcadero\BDS') then
    begin
      Reg.GetKeyNames(Keys);
      Reg.CloseKey;
    end;
    // numéro le plus grand (37.0 > 9.0 : pas l'ordre alphabétique)
    var Base := '';
    var Best := 0.0;
    for var K in Keys do
    begin
      var V := StrToFloatDef(K, 0, TFormatSettings.Invariant);
      if V > Best then
      begin
        Best := V;
        Base := 'Software\Embarcadero\BDS\' + K;
      end;
    end;
    // dans l'IDE, bds.exe est le programme courant ; ailleurs (aperçu), celui du registre
    App := ParamStr(0);
    if not SameText(ExtractFileName(App), 'bds.exe') and (Base <> '') and Reg.OpenKeyReadOnly(Base) then
    begin
      if Reg.ValueExists('App') then
        App := Reg.ReadString('App');
      Reg.CloseKey;
    end;
    Code := '';
    if Reg.OpenKeyReadOnly('Software\Embarcadero\Locales') then
    begin
      if Reg.ValueExists(App) then
        Code := Reg.ReadString(App);
      Reg.CloseKey;
    end;
    if (Code = '') and (Base <> '') and Reg.OpenKeyReadOnly(Base) then
    begin
      if Reg.ValueExists('InstallLanguage') then
        Code := Reg.ReadString('InstallLanguage');
      Reg.CloseKey;
    end;
    if not XamlLanguageFromCode(Code, Result) then
      Result := XamlSystemLanguage;
  finally
    Keys.Free;
    Reg.Free;
  end;
end;

initialization
  XamlLanguage := XamlSystemLanguage;

end.
