{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Version du kit et licence                           }
{                                                       }
{*******************************************************}

unit WinUI.Version;

// Source unique de la version : l'IDE (écran d'accueil, À propos), les informations de
// version des paquets (Tools\version-rc.ps1 lit ces constantes) et les applications
// (WUIVersion, WUIVersionString).
//
// Numérotation : majeure.mineure.correctif (versionnage sémantique) ; Build : 0 pour une
// version publiée.

interface

const
  WUIVersionMajor = 1;
  WUIVersionMinor = 0;
  WUIVersionPatch = 0;
  WUIVersionBuild = 0;
  /// Étiquette de préversion (ex. 'beta.1') ; vide pour une version publiée
  WUIVersionLabel = '';

  WUIProductName = 'WinUI for Delphi';
  WUICopyright = 'Copyright (c) 2026 WinUI for Delphi contributors';
  /// Identifiant SPDX de la licence
  WUILicenseId = 'MPL-2.0';
  WUILicenseName = 'Mozilla Public License 2.0';
  WUILicenseUrl = 'https://mozilla.org/MPL/2.0/';

  /// Version numérique comparable : $MMmmPPBB (ex. $01000000 pour 1.0.0)
  WUIVersion = (WUIVersionMajor shl 24) or (WUIVersionMinor shl 16) or (WUIVersionPatch shl 8) or
    WUIVersionBuild;

/// « 1.0.0 », ou « 1.1.0-beta.1 » avec une étiquette de préversion
function WUIVersionString: string;

implementation

uses
  System.SysUtils;

function WUIVersionString: string;
begin
  Result := Format('%d.%d.%d', [WUIVersionMajor, WUIVersionMinor, WUIVersionPatch]);
  if WUIVersionLabel <> '' then
    Result := Result + '-' + WUIVersionLabel;
end;

end.
