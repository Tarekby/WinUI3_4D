{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ComboExXaml;

// Extensions WinUI for Delphi : XAML du ComboBoxEx, en texte pur (sans WinRT), partagé
// par le composant du designer (WinUI.Ext.ComboExControls), la balise XAML
// <wui:ComboBoxEx> (WinUI.Ext.ComboExTags) et le moteur d'exécution (WinUI.Ext.ComboEx).
//
// Le ComboBoxEx est un vrai ComboBox natif. Chaque élément est un ComboBoxItem dont le
// contenu reste son texte (recherche au clavier, texte d'un ComboBox éditable et
// accessibilité natifs) ; son ContentTemplate y ajoute l'image ou l'icône, que la zone
// fermée affiche aussi. Les en-têtes de groupe sont des ComboBoxItem désactivés.
// Images rondes (ImageShape = cisCircle) : PersonPicture natif (photo, ou initiales du
// texte sans photo). Description : deuxième ligne, en texte secondaire ; la zone fermée
// garde alors une ligne (petite image et texte, ComboExSelectionXaml).

interface

uses
  System.SysUtils, System.StrUtils, WinUI.Xaml.Lang;

type
  /// Recherche dans la liste : aucune, par le début du texte, ou texte contenu
  TWUIComboSearchMode = (csmNone, csmStartsWith, csmContains);

  /// Forme des images : carrée (Image), ou ronde (PersonPicture : photo ou initiales)
  TWUIComboImageShape = (cisSquare, cisCircle);

  /// Élément d'un ComboBoxEx
  TWUIComboExEntry = record
    Text: string;
    Group: string;     // '' : sans groupe (placé avant les groupes)
    Glyph: Integer;    // point de code d'une icône Segoe (0 : aucune)
    Image: string;     // fichier ou URI d'une image ('' : aucune)
    Description: string;   // deuxième ligne ('' : aucune)
  end;

  /// Place d'une ligne de la liste native : un élément (Entry >= 0) ou l'en-tête d'un
  /// groupe (Entry = -1)
  TWUIComboExSlot = record
    Entry: Integer;
    Group: string;
  end;

const
  /// Taille par défaut des images et des icônes
  CBX_IMAGE_SIZE = 20;

/// Lignes de la liste native : sans regroupement, les éléments dans l'ordre ; avec
/// (AGrouped et au moins un groupe), les éléments sans groupe, puis chaque groupe (ordre
/// de première apparition) précédé de son en-tête, ses éléments dans leur ordre
function ComboExLayout(const AEntries: TArray<TWUIComboExEntry>; AGrouped: Boolean): TArray<TWUIComboExSlot>;

/// Vrai si au moins un élément a une image ou une icône
function ComboExHasVisuals(const AEntries: TArray<TWUIComboExEntry>): Boolean;

/// ComboBoxItem d'un élément, chargeable seul (espaces de noms inclus). AImageSize :
/// taille de l'image ou de l'icône ; AIndent : place réservée à gauche quand l'élément
/// n'en a pas mais que d'autres en ont (textes alignés)
function ComboExItemXaml(const AEntry: TWUIComboExEntry; AImageSize: Integer; AIndent: Boolean;
  AShape: TWUIComboImageShape = cisSquare): string;

/// Vrai si les lignes de la liste sont plus hautes que la zone fermée (description, ou
/// image de plus de 28 pixels) : la zone fermée prend alors ComboExSelectionXaml
function ComboExIsRich(const AEntries: TArray<TWUIComboExEntry>; AImageSize: Integer): Boolean;

/// DataTemplate de la zone fermée d'une liste riche : petite image (20) et texte, sur une
/// ligne ; chargeable seul
function ComboExSelectionXaml(const AEntry: TWUIComboExEntry; AShape: TWUIComboImageShape): string;

/// En-tête de groupe (ComboBoxItem désactivé), chargeable seul
function ComboExHeaderXaml(const AGroup: string): string;

/// Élément complet pour la balise XAML et l'aperçu : <ComboBox x:Name="AName" …> avec ses
/// éléments et en-têtes
function ComboExXaml(const ANameAttr, AName, ANativeAttrs: string; const AEntries: TArray<TWUIComboExEntry>;
  AGrouped: Boolean; AImageSize: Integer; AShape: TWUIComboImageShape = cisSquare): string;

/// Élément décrit par « Texte;Groupe;Icône;Image;Description » (seul le texte est obligatoire).
/// Icône : le caractère lui-même (&#xE909; dans le XAML) ou son code hexa (E909)
function ComboExParseEntry(const ASpec: string): TWUIComboExEntry;

/// Point de code d'une icône écrite comme un caractère ou un code hexa ; 0 sinon
function ComboExGlyphCode(const S: string): Integer;

/// URI d'une image : http(s), ms-appx, file… tels quels ; un chemin de fichier (relatif :
/// au dossier de l'exécutable) devient une URI file:///
function ComboExImageUri(const APath: string): string;

/// Recherche : AText correspond-il à AFilter (déjà en minuscules) selon AMode
function ComboExMatches(const AText, AFilter: string; AMode: TWUIComboSearchMode): Boolean;

implementation

uses
  System.Math, WinUI.Ext.ComboXaml;   // ExtXmlEscape

const
  XMLNS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" ' +
    'xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"';

// Valeur d'attribut : une valeur commençant par « { » serait lue comme une extension de
// balisage (« {} » la garde littérale)
function AttrText(const S: string): string;
begin
  Result := ExtXmlEscape(S);
  if S.StartsWith('{') then
    Result := '{}' + Result;
end;

function ComboExLayout(const AEntries: TArray<TWUIComboExEntry>; AGrouped: Boolean): TArray<TWUIComboExSlot>;
var
  Groups: TArray<string>;
  Slot: TWUIComboExSlot;
begin
  Result := nil;
  Groups := nil;
  if AGrouped then
    for var E in AEntries do
      if (E.Group <> '') and not MatchStr(E.Group, Groups) then
        Groups := Groups + [E.Group];
  if Groups = nil then
  begin
    SetLength(Result, Length(AEntries));
    for var I := 0 to High(AEntries) do
    begin
      Result[I].Entry := I;
      Result[I].Group := AEntries[I].Group;
    end;
    Exit;
  end;
  for var I := 0 to High(AEntries) do
    if AEntries[I].Group = '' then
    begin
      Slot.Entry := I;
      Slot.Group := '';
      Result := Result + [Slot];
    end;
  for var G in Groups do
  begin
    Slot.Entry := -1;
    Slot.Group := G;
    Result := Result + [Slot];
    for var I := 0 to High(AEntries) do
      if AEntries[I].Group = G then
      begin
        Slot.Entry := I;
        Result := Result + [Slot];
      end;
  end;
end;

function ComboExHasVisuals(const AEntries: TArray<TWUIComboExEntry>): Boolean;
begin
  for var E in AEntries do
    if (E.Glyph <> 0) or (E.Image <> '') then
      Exit(True);
  Result := False;
end;

function ComboExIsRich(const AEntries: TArray<TWUIComboExEntry>; AImageSize: Integer): Boolean;
begin
  if AImageSize > 28 then
    Exit(True);
  for var E in AEntries do
    if E.Description <> '' then
      Exit(True);
  Result := False;
end;

// Image, icône, initiales (rond) ou retrait d'un élément ; '' : rien
function VisualXaml(const AEntry: TWUIComboExEntry; ASize: Integer; AIndent: Boolean;
  AShape: TWUIComboImageShape): string;
begin
  if (AShape = cisCircle) and (AEntry.Glyph = 0) then
  begin
    // PersonPicture natif : la photo, ou les initiales du texte
    Result := Format('<PersonPicture Width="%d" Height="%d" VerticalAlignment="Center" IsTabStop="False"' +
      ' DisplayName="%s"', [ASize, ASize, ExtXmlEscape(AEntry.Text)]);
    if AEntry.Image <> '' then
      Result := Result + ' ProfilePicture="' + ExtXmlEscape(ComboExImageUri(AEntry.Image)) + '"';
    Exit(Result + '/>');
  end;
  if AEntry.Image <> '' then
    Result := Format('<Image Width="%d" Height="%d" Stretch="UniformToFill" VerticalAlignment="Center" Source="%s"/>',
      [ASize, ASize, ExtXmlEscape(ComboExImageUri(AEntry.Image))])
  else if AEntry.Glyph <> 0 then
    Result := Format('<FontIcon Width="%d" Glyph="&#x%x;" FontSize="%d" VerticalAlignment="Center"/>',
      [ASize, AEntry.Glyph, Round(Min(ASize, 40) * 0.8)])
  else if AIndent then
    Result := Format('<Border Width="%d"/>', [ASize])
  else
    Result := '';
end;

function ComboExItemXaml(const AEntry: TWUIComboExEntry; AImageSize: Integer; AIndent: Boolean;
  AShape: TWUIComboImageShape): string;
var
  Visual, Text: string;
begin
  if AImageSize <= 0 then
    AImageSize := CBX_IMAGE_SIZE;
  Visual := VisualXaml(AEntry, AImageSize, AIndent, AShape);
  Result := '<ComboBoxItem ' + XMLNS + ' Content="' + AttrText(AEntry.Text) + '"';
  if (Visual = '') and (AEntry.Description = '') then
    Exit(Result + '/>');
  // le contenu reste le texte : {Binding} l'affiche à côté de l'image, la description
  // en dessous
  Text := '<TextBlock Text="{Binding}" TextTrimming="CharacterEllipsis"/>';
  if AEntry.Description <> '' then
    Text := '<StackPanel VerticalAlignment="Center">' + Text + '<TextBlock Text="' + ExtXmlEscape(AEntry.Description) +
      '" Style="{StaticResource CaptionTextBlockStyle}" Foreground="{ThemeResource TextFillColorSecondaryBrush}"' +
      ' TextTrimming="CharacterEllipsis"/></StackPanel>'
  else
    Text := Text.Replace('<TextBlock ', '<TextBlock VerticalAlignment="Center" ');
  Result := Result + '><ComboBoxItem.ContentTemplate><DataTemplate>' +
    Format('<StackPanel Orientation="Horizontal" Spacing="%d"', [IfThen(AImageSize > 28, 14, 10)]);
  if AImageSize > 28 then
    Result := Result + ' Padding="0,4"';
  Result := Result + '>' + Visual + Text + '</StackPanel></DataTemplate></ComboBoxItem.ContentTemplate></ComboBoxItem>';
end;

function ComboExSelectionXaml(const AEntry: TWUIComboExEntry; AShape: TWUIComboImageShape): string;
begin
  Result := '<DataTemplate ' + XMLNS + '><StackPanel Orientation="Horizontal" Spacing="10">' +
    VisualXaml(AEntry, CBX_IMAGE_SIZE, False, AShape) +
    '<TextBlock Text="{Binding}" VerticalAlignment="Center" TextTrimming="CharacterEllipsis"/></StackPanel></DataTemplate>';
end;

function ComboExHeaderXaml(const AGroup: string): string;
begin
  // désactivé : ni sélectionnable ni atteint au clavier ; texte secondaire explicite
  // (sinon celui, grisé, d'un élément désactivé)
  Result := '<ComboBoxItem ' + XMLNS + ' IsEnabled="False" IsTabStop="False" Padding="12,10,12,2" MinHeight="0">' +
    '<TextBlock Text="' + ExtXmlEscape(AGroup) + '" Style="{StaticResource CaptionTextBlockStyle}" FontWeight="SemiBold"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"/></ComboBoxItem>';
end;

function ComboExXaml(const ANameAttr, AName, ANativeAttrs: string; const AEntries: TArray<TWUIComboExEntry>;
  AGrouped: Boolean; AImageSize: Integer; AShape: TWUIComboImageShape): string;
var
  SB: TStringBuilder;
begin
  var Indent := ComboExHasVisuals(AEntries);
  SB := TStringBuilder.Create;
  try
    SB.Append('<ComboBox ').Append(ANameAttr).Append('="').Append(AName).Append('"').Append(ANativeAttrs).Append('>');
    for var Slot in ComboExLayout(AEntries, AGrouped) do
      if Slot.Entry < 0 then
        SB.Append(ComboExHeaderXaml(Slot.Group).Replace(' ' + XMLNS, ''))
      else
        SB.Append(ComboExItemXaml(AEntries[Slot.Entry], AImageSize, Indent, AShape).Replace(' ' + XMLNS, ''));
    SB.Append('</ComboBox>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function ComboExGlyphCode(const S: string): Integer;
var
  T: string;
begin
  Result := 0;
  T := S.Trim;
  if T = '' then
    Exit;
  if T.StartsWith('&#x', True) and T.EndsWith(';') then
    T := T.Substring(3, T.Length - 4);
  // un seul caractère (ou une paire de substituts) : le glyphe lui-même
  if (T.Length = 1) and (Ord(T[1]) > $7F) then
    Exit(Ord(T[1]));
  if (T.Length = 2) and (Ord(T[1]) >= $D800) and (Ord(T[1]) <= $DBFF) and (Ord(T[2]) >= $DC00) and
    (Ord(T[2]) <= $DFFF) then
    Exit((Ord(T[1]) - $D800) shl 10 + (Ord(T[2]) - $DC00) + $10000);
  if (T.Length >= 4) and (T.Length <= 5) and TryStrToInt('$' + T, Result) then
    Exit;
  Result := 0;
end;

// Entités numériques (&#xE909; &#59;) remplacées par leur caractère : leur « ; » ne doit
// pas séparer les champs
function DecodeCharRefs(const S: string): string;
var
  I, J, Code: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(S) do
  begin
    if (S[I] = '&') and (I < Length(S)) and (S[I + 1] = '#') then
    begin
      J := I + 2;
      while (J <= Length(S)) and (S[J] <> ';') and (J - I < 10) do
        Inc(J);
      if (J <= Length(S)) and (S[J] = ';') then
      begin
        var Num := Copy(S, I + 2, J - I - 2);
        if Num.StartsWith('x', True) then
          Num := '$' + Num.Substring(1);
        if TryStrToInt(Num, Code) and (Code > 0) and (Code <= $10FFFF) then
        begin
          if Code > $FFFF then
            Result := Result + Char($D800 + (Code - $10000) shr 10) + Char($DC00 + (Code - $10000) and $3FF)
          else
            Result := Result + Char(Code);
          I := J + 1;
          Continue;
        end;
      end;
    end;
    Result := Result + S[I];
    Inc(I);
  end;
end;

function ComboExParseEntry(const ASpec: string): TWUIComboExEntry;
var
  Parts: TArray<string>;
begin
  Result := Default(TWUIComboExEntry);
  Parts := DecodeCharRefs(ASpec).Split([';']);
  if Length(Parts) > 0 then
    Result.Text := Parts[0].Trim;
  if Length(Parts) > 1 then
    Result.Group := Parts[1].Trim;
  if Length(Parts) > 2 then
    Result.Glyph := ComboExGlyphCode(Parts[2]);
  if Length(Parts) > 3 then
    Result.Image := Parts[3].Trim;
  if Length(Parts) > 4 then
    Result.Description := Parts[4].Trim;
end;

function ComboExImageUri(const APath: string): string;
var
  P: string;
begin
  P := APath.Trim;
  if (P = '') or P.Contains('://') or P.StartsWith('ms-appx:', True) or P.StartsWith('ms-appdata:', True) then
    Exit(P);
  if ExtractFileDrive(P) = '' then
    P := ExpandFileName(ExtractFilePath(ParamStr(0)) + P);
  Result := 'file:///' + P.Replace('\', '/');
end;

function ComboExMatches(const AText, AFilter: string; AMode: TWUIComboSearchMode): Boolean;
begin
  case AMode of
    csmStartsWith: Result := AText.ToLower.StartsWith(AFilter);
    csmContains: Result := AText.ToLower.Contains(AFilter);
  else
    Result := True;
  end;
end;

end.
