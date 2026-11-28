{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Native;

// Chargement d'un XAML préparé (WinUI.Xaml.Loader) par XamlReader.Load de WinUI.

interface

uses
  Winapi.WinRT;

/// Charge un XAML préparé avec XamlReader.Load. En cas d'échec, AError reçoit le
/// message complet de XamlReader et ALine / ACol sa position (0 si inconnue).
/// L'appel se fait sans « safecall » : la conversion en exception de Delphi
/// effacerait le détail de l'erreur WinRT (IRestrictedErrorInfo).
function LoadXaml(const AXaml: string; out AObject: IInspectable; out AError: string;
  out ALine, ACol: Integer): Boolean;

implementation

uses
  Winapi.Windows, System.SysUtils, System.RegularExpressions, System.Win.WinRT,
  Winapi.Microsoft.UI.Xaml, WinUI.Interop;

type
  // Markup.IXamlReaderStatics avec des méthodes sans safecall (HRESULT brut)
  IXamlReaderStaticsRaw = interface(IInspectable)
  ['{82A4CD9E-435E-5AEB-8C4F-300CECE45CAE}']
    function Load(xaml: HSTRING; out res: IInspectable): HRESULT; stdcall;
  end;

function LoadXaml(const AXaml: string; out AObject: IInspectable; out AError: string;
  out ALine, ACol: Integer): Boolean;
var
  Reader: IXamlReaderStaticsRaw;
  Hr: HRESULT;
  Desc, RDesc: string;
begin
  AObject := nil;
  AError := '';
  ALine := 0;
  ACol := 0;
  Reader := TMarkup_XamlReader.Statics as IXamlReaderStaticsRaw;
  Hr := Reader.Load(TWindowsString(AXaml), AObject);
  Result := Succeeded(Hr) and (AObject <> nil);
  if Result then
    Exit;
  // message détaillé de XamlReader (ligne, position), sinon la description
  if WUIRestrictedErrorDetails(Desc, RDesc) then
  begin
    AError := RDesc;
    if AError = '' then
      AError := Desc;
  end;
  if AError = '' then
    AError := SysErrorMessage(Cardinal(Hr));
  if AError = '' then
    AError := Format('0x%.8x', [Cardinal(Hr)]);
  AError := AError.Trim;
  var M := TRegEx.Match(AError, '\[Line:\s*(\d+)\s+Position:\s*(\d+)\]');
  if M.Success then
  begin
    ALine := StrToIntDef(M.Groups[1].Value, 0);
    ACol := StrToIntDef(M.Groups[2].Value, 0);
  end;
end;

end.
