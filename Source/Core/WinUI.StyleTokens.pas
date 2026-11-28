{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Tables des pinceaux Fluent et de leurs jetons       }
{                                                       }
{*******************************************************}

unit WinUI.StyleTokens;

// Pinceaux des ressources Fluent de WinUI et jetons de couleur dont ils tirent leur
// couleur, tirés des *_themeresources.xaml de microsoft-ui-xaml (table générée WinUI.StyleTokens.inc).
//
// À l'exécution, ces liens sont perdus (seule la couleur reste), et lire les
// dictionnaires de thème de Fluent est à proscrire : une ressource d'un thème qui n'est
// pas affiché y est créée avec ses références résolues dans le thème affiché, et le
// reste. WinUI.StyleManager (pinceaux d'un style) et la couleur d'accent de
// WinUI.Interop s'appuient donc sur ces tables.

interface

type
  /// Un pinceau Fluent
  TWUIStyleTokenInfo = record
    Key: string;
    Kind: string;            // S pinceau uni, G dégradé, A acrylique
    Light: string;           // pinceau uni : jeton(s) en thème clair, le plus précis
    Dark: string;            //   d'abord, alias séparés par |
    LightOpacity: string;    // Opacity ('' : 1)
    DarkOpacity: string;
    LightDetail: string;     // dégradé : Mapping;Départ;Arrivée;Opacity;Échelle;offset=jetons;…
    DarkDetail: string;      // acrylique : Teinte;TintOpacity;Repli;TintLuminosityOpacity
  end;

  /// Couleur d'origine d'un jeton Fluent
  TWUIStyleColorInfo = record
    Key: string;
    Light: string;           // ARGB hexa, '' : absent du thème
    Dark: string;
  end;

{$I WinUI.StyleTokens.inc}

implementation

end.
