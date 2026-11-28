{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit PreviewDictionaries;

// Dictionnaires de ressources du projet, pour l'aperçu XAML.
// Dictionnaires (racine <ResourceDictionary>) du dossier du fichier affiché : fusionnés
// dans les ressources de la racine de la page rendue (XamlInjectRootResources), comme
// TXamlApplication.AddResources à l'exécution, pour que les {StaticResource} des pages
// se résolvent. Ils restent limités à la page : leurs styles implicites, couleurs
// d'accent ou clés de style léger ne changent pas l'interface de l'aperçu lui-même
// (barre d'outils, palette, inspecteur). Seule la version enregistrée sur disque est
// fusionnée ; le dossier est scruté par le minuteur (TPreviewWindow.Tick), qui rend de
// nouveau la page quand un dictionnaire change.

interface

/// Scrute le dossier de AFile : dictionnaires ajoutés, modifiés (date, taille) ou retirés
procedure ScanProjectDictionaries(const AFile: string);

/// Dictionnaires du dossier à fusionner dans la page AFile (elle exceptée), dans l'ordre
/// des noms de fichiers
function ProjectDictionaries(const AFile: string): string;

/// True si le dossier de AFile est celui déjà scruté (sinon : à scruter avant le rendu)
function ProjectDictionariesScanned(const AFile: string): Boolean;

implementation

uses
  System.SysUtils, System.IOUtils, System.Generics.Collections, Winapi.WinRT,
  WinUI.Xaml.Loader, WinUI.Xaml.Native;

type
  TPreviewDictFile = record
    Stamp: TDateTime;
    Size: Int64;
    Markup: string;   // dictionnaire valide sur une ligne (XamlRootInline), vide sinon
  end;

var
  // fichier .xaml du dossier scruté (minuscules) -> état lu
  GPreviewDicts: TDictionary<string, TPreviewDictFile>;
  GPreviewDictDir: string;   // dossier scruté

// Texte préparé d'un dictionnaire, chargé seul pour le valider : sur une ligne s'il est
// accepté, vide sinon
function DictionaryMarkup(const AText: string): string;
var
  Obj: IInspectable;
  ErrText: string;
  ErrLine, ErrCol: Integer;
begin
  Result := '';
  // simple préfiltre (évite PrepareXaml sur les autres pages du dossier) : la racine
  // est vérifiée par l'analyseur commun (PrepareXaml -> RootKind) juste après
  if Pos('<ResourceDictionary', AText) = 0 then
    Exit;
  var P := PrepareXaml(AText);
  if (P.RootKind = xrkResourceDictionary) and LoadXaml(P.Xaml, Obj, ErrText, ErrLine, ErrCol) then
    Result := XamlRootInline(P.Xaml, 'ResourceDictionary');
end;

procedure ScanProjectDictionaries(const AFile: string);
var
  Item: TPreviewDictFile;
begin
  if GPreviewDicts = nil then
    GPreviewDicts := TDictionary<string, TPreviewDictFile>.Create;
  var Dir := '';
  if AFile <> '' then
    Dir := ExtractFileDir(AFile);
  if not SameText(Dir, GPreviewDictDir) then
  begin
    GPreviewDicts.Clear;
    GPreviewDictDir := Dir;
  end;
  if (Dir = '') or not TDirectory.Exists(Dir) then
  begin
    GPreviewDicts.Clear;
    Exit;
  end;
  var Seen := THashSet<string>.Create;
  try
    for var F in TDirectory.GetFiles(Dir, '*.xaml') do
    begin
      var Key := LowerCase(F);
      Seen.Add(Key);
      var Stamp: TDateTime;
      var Size: Int64;
      try
        Stamp := TFile.GetLastWriteTime(F);
        Size := TFile.GetSize(F);
      except
        Continue;   // verrouillé un instant : relu au tour suivant
      end;
      if GPreviewDicts.TryGetValue(Key, Item) and (Item.Stamp = Stamp) and (Item.Size = Size) then
        Continue;
      Item.Stamp := Stamp;
      Item.Size := Size;
      Item.Markup := '';
      try
        Item.Markup := DictionaryMarkup(XamlReadTextFile(F));
      except
        // illisible ou refusé : ignoré (l'aperçu des pages signalera la clé introuvable)
      end;
      GPreviewDicts.AddOrSetValue(Key, Item);
    end;
    // fichiers disparus
    for var Key in GPreviewDicts.Keys.ToArray do
      if not Seen.Contains(Key) then
        GPreviewDicts.Remove(Key);
  finally
    Seen.Free;
  end;
end;

function ProjectDictionaries(const AFile: string): string;
begin
  Result := '';
  if (GPreviewDicts = nil) or (GPreviewDicts.Count = 0) then
    Exit;
  var Keys := GPreviewDicts.Keys.ToArray;
  TArray.Sort<string>(Keys);
  var Own := LowerCase(AFile);
  for var Key in Keys do
    if Key <> Own then
      Result := Result + GPreviewDicts[Key].Markup;
end;

function ProjectDictionariesScanned(const AFile: string): Boolean;
begin
  Result := SameText(ExtractFileDir(AFile), GPreviewDictDir) and (GPreviewDicts <> nil);
end;

initialization

finalization
  GPreviewDicts.Free;

end.
