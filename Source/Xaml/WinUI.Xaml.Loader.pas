{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Loader;

// Préparation d'un fichier .xaml écrit à la main (VS Code, Delphi) pour
// XamlReader.Load, qui n'accepte pas tout ce qu'accepte le compilateur XAML de C# :
//   - x:Class (classe de code-behind) est retiré ;
//   - les gestionnaires d'événements (Click="btnSave_Click") sont retirés et
//     listés, pour être reliés par le code Delphi ;
//   - une racine <Window> (non chargeable) devient une Grid, ses attributs et
//     propriétés propres (Title, Window.SystemBackdrop…) sont retirés ;
//   - les attributs de conception d:X sont retirés, ou, pour l'aperçu, remplacent
//     la valeur réelle de X (d:Text="Exemple") ; d:DataContext désigne un fichier
//     JSON de données d'exemple (WinUI.Xaml.DesignData).
// Le texte retiré est remplacé par des espaces (les sauts de ligne sont gardés) :
// les numéros de ligne et de colonne des erreurs de XamlReader restent ceux du
// fichier d'origine.
// Toutes les lectures de balises passent par un seul analyseur (XamlTokenize,
// XamlParseTag) : commentaires, CDATA et instructions de traitement ignorés, « > » et
// « < » permis dans une valeur, guillemets doubles ou simples.
// Unité purement texte (sans WinRT) : utilisée aussi par l'expert de l'IDE.
// Le chargement par XamlReader est dans WinUI.Xaml.Native.

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections;

const
  /// Espaces de noms XAML par défaut (XAML construit par code). Même valeur que
  /// WUI_XMLNS (WinUI.Interop), recopiée ici : l'unité reste sans dépendance WinRT
  /// (analyseur partagé avec l'expert) ; le code WinRT utilise WUI_XMLNS
  XAML_XMLNS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" ' +
    'xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"';

type
  TXamlRootKind = (xrkElement, xrkWindow, xrkPage, xrkUserControl, xrkResourceDictionary);

  /// Attribut d'une balise ouvrante (positions 1-based dans le texte analysé)
  TXamlAttribute = record
    Name: string;
    Value: string;      // tel qu'écrit (entités XML non décodées)
    Pos: Integer;       // début du nom
    Len: Integer;       // jusqu'au guillemet fermant compris
    ValuePos: Integer;  // début de la valeur (après le guillemet)
    Quote: Char;        // délimiteur : " ou '
  end;

  /// Balise du texte (voir XamlTokenize)
  TXamlTag = record
    Closing: Boolean;      // </X>
    Name: string;          // tel qu'écrit (avec préfixe éventuel)
    Start: Integer;        // « < »
    Finish: Integer;       // juste après « > »
    SelfClosing: Boolean;  // <X … />
    AttrEnd: Integer;      // « / » de « /> » ou « > » final : un attribut s'ajoute avant
    Attrs: TArray<TXamlAttribute>;
    Parent: Integer;       // index de la balise ouvrante qui la contient, -1 : aucune
    Match: Integer;        // ouvrante : index de sa fermante (-1 : auto-fermante ou non fermée) ;
                           // fermante : index de son ouvrante
    InTemplate: Boolean;   // dans un modèle (DataTemplate, ControlTemplate…) : hors de l'arbre
                           // nommé de la racine
  end;

  /// Gestionnaire d'événement trouvé dans le XAML
  TXamlEventRef = record
    ElementName: string;   // x:Name de l'élément (vide s'il n'en a pas)
    ElementType: string;   // balise (Button, ListView…)
    EventName: string;     // Click, SelectionChanged…
    Handler: string;       // nom de la méthode
    Line: Integer;
    IsRoot: Boolean;       // porté par la racine (une racine Window : la fenêtre elle-même)
  end;

  /// Élément nommé (x:Name ou Name) du XAML
  TXamlNamedElement = record
    Name: string;
    ElementType: string;   // balise, sans préfixe
    Line: Integer;
    IsRoot: Boolean;
  end;

  /// Élément objet du source (aperçu : sélection et inspecteur) ; les positions
  /// (1-based) sont celles du texte d'origine
  TXamlSourceElement = record
    Tag: string;           // balise telle qu'écrite (avec préfixe éventuel)
    Start: Integer;        // « < » de la balise ouvrante
    StartTagEnd: Integer;  // juste après le « > » de la balise ouvrante
    Finish: Integer;       // juste après la balise fermante (ou « /> »)
    Line, Col: Integer;    // de « < »
    Parent: Integer;       // index de l'élément objet parent (-1 : racine)
    Name: string;          // nom dans l'arbre chargé (x:Name, Name, ou marque __xkdN) ; vide : non repérable
  end;

  TXamlKitProp = TPair<string, string>;

  /// Élément du kit trouvé dans le XAML (espace de noms XAML_KIT_NAMESPACE) : balise
  /// développée en XAML natif (<wui:MultiComboBox>), ou propriété attachée posée sur un
  /// élément natif (wui:ComboBox.ClearButton="True"). Les deux sont déclarées par des
  /// unités d'extension (XamlRegisterKitTag ; WinUI.Xaml.Runtime pour l'exécution)
  TXamlKitElement = record
    Name: string;                  // x:Name de l'élément (généré s'il n'en avait pas)
    Kind: string;                  // nom local de la balise, ou « Type.Propriété » attachée
    Value: string;                 // propriété attachée : sa valeur
    Props: TArray<TXamlKitProp>;   // balise : ses attributs propres (déclarés)
    Items: TArray<string>;         // balise : textes des éléments <x:String> enfants
    Line: Integer;
  end;

  TXamlPrepared = record
    Xaml: string;                     // texte prêt pour XamlReader.Load
    RootKind: TXamlRootKind;
    RootTag: string;                  // balise racine d'origine
    ClassName: string;                // valeur de x:Class (vide si absent)
    Title: string;                    // Title d'une racine Window
    Backdrop: string;                 // XAML de Window.SystemBackdrop (MicaBackdrop…), chargeable seul
    Events: TArray<TXamlEventRef>;    // gestionnaires retirés (hors modèles)
    Names: TArray<TXamlNamedElement>; // éléments nommés de l'arbre de la racine (hors modèles et noms générés)
    DesignData: string;               // d:DataContext="{d:DesignData Source=fichier.json}" : fichier
    Elements: TArray<TXamlSourceElement>;  // ADesign : éléments objets, dans l'ordre du source
    Kit: TArray<TXamlKitElement>;     // éléments du kit (balises développées, propriétés attachées)
  end;

const
  /// Espace de noms XAML des éléments du kit : xmlns:wui="using:WinUIForDelphi" (préfixe
  /// libre). Retiré du texte chargé, comme les balises et attributs qu'il préfixe
  XAML_KIT_NAMESPACE = 'using:WinUIForDelphi';

type
  /// Développe une balise du kit en XAML natif (texte chargeable, sans saut de ligne de
  /// préférence). ANameAttr : 'x:Name' ou 'Name' ; AName : nom de l'élément (à poser sur
  /// la racine produite) ; ANativeAttrs : autres attributs (Width, Margin, Grid.Row…),
  /// tels qu'écrits, à reporter sur la racine produite ; AProps : attributs déclarés.
  /// Référence de fonction : une fonction globale convient, une méthode anonyme aussi
  /// (balises d'un greffon de l'aperçu, WinUI.Xaml.Plugins)
  TXamlKitTagExpander = reference to function(const ANameAttr, AName, ANativeAttrs: string;
    const AProps: TArray<TXamlKitProp>; const AItems: TArray<string>): string;

/// Déclare une balise du kit (nom local, ex. 'MultiComboBox'). AKnownProps : attributs
/// qui lui sont propres, passés à AExpander ; les autres sont reportés tels quels.
/// AFieldType : type Delphi du champ d'un élément nommé (générateur de code)
procedure XamlRegisterKitTag(const ALocalName: string; const AKnownProps: array of string;
  AExpander: TXamlKitTagExpander; const AFieldType: string = '');
/// Retire une balise déclarée. À appeler dans la finalization d'un paquet ou d'une DLL
/// qui a déclaré la balise : l'expandeur (référence de fonction) est une interface dont
/// le code est dans ce module ; relâchée après son déchargement (fermeture de l'IDE),
/// elle provoquerait une violation d'accès
procedure XamlUnregisterKitTag(const ALocalName: string);
/// Type Delphi déclaré pour une balise du kit ('' : balise inconnue)
function XamlKitTagFieldType(const ALocalName: string): string;
/// Balises du kit déclarées (noms locaux)
function XamlKitTagNames: TArray<string>;
/// Déclaration d'une balise (False si inconnue)
function XamlKitTagInfo(const ALocalName: string; out AKnownProps: TArray<string>;
  out AExpander: TXamlKitTagExpander; out AFieldType: string): Boolean;
/// Unité d'exécution d'un élément du kit (AKind : nom local d'une balise, ou
/// « Type.Propriété » d'une propriété attachée) : celle qui l'enregistre auprès de
/// WinUI.Xaml.Runtime. Le générateur de code l'ajoute à la clause uses dès que
/// l'élément est employé, nommé ou non
procedure XamlRegisterKitUnit(const AKind, AUnit: string);
/// Unités déclarées (Key : AKind, Value : unité)
function XamlKitUnits: TArray<TXamlKitProp>;
/// Unité déclarée pour AKind ; pour une balise, à défaut, l'unité de son type de champ
/// ('' : inconnue)
function XamlKitUnit(const AKind: string): string;
/// Entrée de la palette XAML (catégorie Extensions) : ASnippet est le XAML inséré, écrit
/// avec le préfixe wui: (XamlInsertChild déclare l'espace de noms, ou reprend le préfixe
/// déjà déclaré pour XAML_KIT_NAMESPACE)
procedure XamlRegisterKitSnippet(const ACaption, ASnippet: string);
/// Retire une entrée de la palette XAML (finalization du module qui l'a déclarée)
procedure XamlUnregisterKitSnippet(const ACaption: string);
/// Entrées déclarées (Key : libellé, Value : XAML), dans l'ordre de déclaration
function XamlKitSnippets: TArray<TXamlKitProp>;
/// Valeur d'un attribut du kit (AProps), ADefault s'il est absent
function XamlKitProp(const AProps: TArray<TXamlKitProp>; const AName, ADefault: string): string;

/// Prépare un texte XAML (voir l'en-tête de l'unité). ADesign : mode aperçu (d:X,
/// liste Elements). AMark (aperçu) : balises (nom local) à repérer dans l'arbre
/// chargé ; celles sans nom reçoivent x:Name="__xkdN", ce qui décale les colonnes
/// (pas les lignes) des erreurs sur leur ligne. Un gestionnaire dans un modèle
/// (DataTemplate…) est retiré sans être relié : l'élément n'est pas dans l'arbre de
/// la racine (une commande liée le remplace).
function PrepareXaml(const ASource: string; ADesign: Boolean = False;
  const AMark: TFunc<string, Boolean> = nil): TXamlPrepared;

type
  /// x:Name employé une seconde fois dans le même arbre de noms
  TXamlNameClash = record
    Name: string;
    Pos, Len: Integer;     // attribut fautif (x:Name="…" ou Name="…"), 1-based
    Line, Col: Integer;    // de l'attribut fautif
    FirstLine: Integer;    // ligne de la première occurrence
  end;

/// Noms (x:Name ou Name) déjà employés plus haut dans le même arbre de noms : la racine
/// et chaque modèle (DataTemplate, ControlTemplate…) ont le leur. Une entrée par
/// occurrence en trop, dans l'ordre du texte
function XamlNameClashes(const AXaml: string): TArray<TXamlNameClash>;

/// True si AName est un événement d'un élément WinUI
function IsXamlEventName(const AName: string): Boolean;

/// Balises du texte, dans l'ordre, avec leur imbrication
function XamlTokenize(const AXaml: string): TArray<TXamlTag>;

/// Balise (ouvrante ou fermante) qui commence à AStart (« < ») ; False sinon
/// (Parent, Match et InTemplate ne sont remplis que par XamlTokenize)
function XamlParseTag(const AXaml: string; AStart: Integer; out ATag: TXamlTag): Boolean;

/// Index de la balise de ATags qui commence à AStart, -1 si aucune
function XamlTagAt(const ATags: TArray<TXamlTag>; AStart: Integer): Integer;

/// Fin (après la balise fermante, ou après « /> ») de l'élément ouvert par ATags[AIndex]
function XamlElementEnd(const ATags: TArray<TXamlTag>; AIndex: Integer): Integer;

/// Nom local d'une balise ou d'un attribut (sans préfixe d'espace de noms)
function XamlLocalName(const ATag: string): string;

/// Élément propriété (Grid.RowDefinitions…), pas un objet
function XamlIsPropertyElement(const ATag: string): Boolean;

/// Début de la ligne (1-based) qui contient APos
function XamlLineBegin(const S: string; APos: Integer): Integer;

/// Fin de ligne du texte : #13#10 s'il en contient, sinon #10
function XamlEolOf(const S: string): string;

/// Texte d'un fichier : encodage de son BOM, sinon UTF-8 s'il est valide, sinon ANSI
/// (lecteur commun de l'aperçu, des données de conception et du runtime)
function XamlReadTextFile(const AFile: string; out AEncoding: TEncoding; out ABom: Boolean): string; overload;
function XamlReadTextFile(const AFile: string): string; overload;

/// Élément racine de AXaml (texte préparé par PrepareXaml), sans prologue <?xml?> ni
/// commentaire autour, sur une seule ligne (sauts de ligne et tabulations -> espaces) :
/// prêt à être inséré dans un autre XAML sans en décaler les lignes. Vide si la racine
/// n'est pas une balise <ATag> (ATag vide : quelle qu'elle soit)
function XamlRootInline(const AXaml: string; const ATag: string = ''): string;

/// AMerged (dictionnaires <ResourceDictionary> sur une ligne, voir XamlRootInline)
/// ajoutés en tête des MergedDictionaries des ressources de la racine de AXaml :
/// <Racine.Resources> est créé au besoin, un contenu implicite est enveloppé dans un
/// <ResourceDictionary> explicite. Rien n'est ajouté sur une nouvelle ligne : les lignes
/// des erreurs de XamlReader restent celles de AXaml (seules les colonnes qui suivent
/// l'insertion, sur sa ligne, sont décalées). AXaml inchangé si sa racine est auto-fermante
/// ou non fermée.
function XamlInjectRootResources(const AXaml, AMerged: string): string;

implementation

uses
  Winapi.Windows, System.IOUtils, System.RegularExpressions, System.Generics.Defaults, System.Character, System.StrUtils;

{$I WinUI.Xaml.Events.inc}

var
  GEvents: TDictionary<string, Boolean>;

function IsXamlEventName(const AName: string): Boolean;
begin
  if GEvents = nil then
  begin
    GEvents := TDictionary<string, Boolean>.Create;
    for var N in XamlEventNames do
      GEvents.AddOrSetValue(N, True);
  end;
  Result := GEvents.ContainsKey(AName);
end;

// Remplace S[AStart..AStart+ALen-1] par des espaces, en gardant les sauts de ligne
procedure Blank(var S: string; AStart, ALen: Integer);
begin
  for var I := AStart to AStart + ALen - 1 do
    if not CharInSet(S[I], [#13, #10]) then
      S[I] := ' ';
end;

function XamlLocalName(const ATag: string): string;
begin
  Result := ATag.Substring(ATag.IndexOf(':') + 1);
end;

{ Balises du kit }

type
  TKitTagInfo = record
    Expander: TXamlKitTagExpander;
    Known: TArray<string>;
    FieldType: string;
  end;

var
  GKitTags: TDictionary<string, TKitTagInfo>;

procedure XamlRegisterKitTag(const ALocalName: string; const AKnownProps: array of string;
  AExpander: TXamlKitTagExpander; const AFieldType: string);
var
  Info: TKitTagInfo;
begin
  if GKitTags = nil then
    GKitTags := TDictionary<string, TKitTagInfo>.Create;
  Info.Expander := AExpander;
  SetLength(Info.Known, Length(AKnownProps));
  for var I := 0 to High(AKnownProps) do
    Info.Known[I] := AKnownProps[I];
  Info.FieldType := AFieldType;
  GKitTags.AddOrSetValue(ALocalName, Info);
end;

procedure XamlUnregisterKitTag(const ALocalName: string);
begin
  if GKitTags <> nil then
    GKitTags.Remove(ALocalName);
end;

function XamlKitTagFieldType(const ALocalName: string): string;
var
  Info: TKitTagInfo;
begin
  if (GKitTags <> nil) and GKitTags.TryGetValue(ALocalName, Info) then
    Result := Info.FieldType
  else
    Result := '';
end;

function XamlKitTagNames: TArray<string>;
begin
  if GKitTags = nil then
    Result := nil
  else
    Result := GKitTags.Keys.ToArray;
end;

function XamlKitTagInfo(const ALocalName: string; out AKnownProps: TArray<string>;
  out AExpander: TXamlKitTagExpander; out AFieldType: string): Boolean;
var
  Info: TKitTagInfo;
begin
  Result := (GKitTags <> nil) and GKitTags.TryGetValue(ALocalName, Info);
  if Result then
  begin
    AKnownProps := Info.Known;
    AExpander := Info.Expander;
    AFieldType := Info.FieldType;
  end;
end;

var
  GKitUnits: TDictionary<string, string>;

function XamlKitUnits: TArray<TXamlKitProp>;
begin
  if GKitUnits = nil then
    Result := nil
  else
    Result := GKitUnits.ToArray;
end;

procedure XamlRegisterKitUnit(const AKind, AUnit: string);
begin
  if GKitUnits = nil then
    GKitUnits := TDictionary<string, string>.Create;
  GKitUnits.AddOrSetValue(AKind, AUnit);
end;

function XamlKitUnit(const AKind: string): string;
begin
  if (GKitUnits <> nil) and GKitUnits.TryGetValue(AKind, Result) then
    Exit;
  Result := XamlKitTagFieldType(AKind);
  var P := Result.LastIndexOf('.');
  if P > 0 then
    Result := Result.Substring(0, P)
  else
    Result := '';
end;

var
  GKitSnippets: TArray<TXamlKitProp>;

procedure XamlRegisterKitSnippet(const ACaption, ASnippet: string);
begin
  for var I := 0 to High(GKitSnippets) do
    if GKitSnippets[I].Key = ACaption then
    begin
      GKitSnippets[I] := TXamlKitProp.Create(ACaption, ASnippet);
      Exit;
    end;
  GKitSnippets := GKitSnippets + [TXamlKitProp.Create(ACaption, ASnippet)];
end;

procedure XamlUnregisterKitSnippet(const ACaption: string);
begin
  for var I := High(GKitSnippets) downto 0 do
    if GKitSnippets[I].Key = ACaption then
      Delete(GKitSnippets, I, 1);
end;

function XamlKitSnippets: TArray<TXamlKitProp>;
begin
  Result := GKitSnippets;
end;

function XamlKitProp(const AProps: TArray<TXamlKitProp>; const AName, ADefault: string): string;
begin
  for var P in AProps do
    if SameText(P.Key, AName) then
      Exit(P.Value);
  Result := ADefault;
end;

// Entités XML d'une valeur ou d'un texte écrits dans le source
function DecodeXmlText(const S: string): string;
begin
  Result := S;
  if not Result.Contains('&') then
    Exit;
  Result := Result.Replace('&lt;', '<').Replace('&gt;', '>').Replace('&quot;', '"')
    .Replace('&apos;', '''').Replace('&amp;', '&');
end;

function XamlIsPropertyElement(const ATag: string): Boolean;
begin
  Result := XamlLocalName(ATag).Contains('.');
end;

function XamlLineBegin(const S: string; APos: Integer): Integer;
begin
  Result := APos;
  while (Result > 1) and (S[Result - 1] <> #10) do
    Dec(Result);
end;

function XamlEolOf(const S: string): string;
begin
  if S.Contains(#13#10) then
    Result := #13#10
  else
    Result := #10;
end;

function XamlReadTextFile(const AFile: string; out AEncoding: TEncoding; out ABom: Boolean): string;
begin
  var Bytes := TFile.ReadAllBytes(AFile);
  AEncoding := nil;
  var BomLen := TEncoding.GetBufferEncoding(Bytes, AEncoding);
  ABom := BomLen > 0;
  if not ABom then
    if (Length(Bytes) = 0) or
      (MultiByteToWideChar(CP_UTF8, MB_ERR_INVALID_CHARS, @Bytes[0], Length(Bytes), nil, 0) > 0) then
      AEncoding := TEncoding.UTF8
    else
      AEncoding := TEncoding.ANSI;
  Result := AEncoding.GetString(Bytes, BomLen, Length(Bytes) - BomLen);
end;

function XamlReadTextFile(const AFile: string): string;
var
  Encoding: TEncoding;
  Bom: Boolean;
begin
  Result := XamlReadTextFile(AFile, Encoding, Bom);
end;

{ Analyseur }

function IsNameStart(C: Char): Boolean; inline;
begin
  Result := C.IsLetter or (C = '_');
end;

function IsNameChar(C: Char): Boolean; inline;
begin
  Result := C.IsLetterOrDigit or CharInSet(C, ['_', '.', ':', '-']);
end;

function IsBlank(C: Char): Boolean; inline;
begin
  Result := CharInSet(C, [' ', #9, #13, #10]);
end;

function XamlParseTag(const AXaml: string; AStart: Integer; out ATag: TXamlTag): Boolean;
var
  N, P, B: Integer;
  A: TXamlAttribute;
begin
  Result := False;
  ATag := Default(TXamlTag);
  ATag.Parent := -1;
  ATag.Match := -1;
  N := Length(AXaml);
  if (AStart < 1) or (AStart >= N) or (AXaml[AStart] <> '<') then
    Exit;
  P := AStart + 1;
  if AXaml[P] = '/' then
  begin
    ATag.Closing := True;
    Inc(P);
  end;
  if (P > N) or not IsNameStart(AXaml[P]) then
    Exit;
  B := P;
  while (P <= N) and IsNameChar(AXaml[P]) do
    Inc(P);
  ATag.Name := Copy(AXaml, B, P - B);
  ATag.Start := AStart;
  while True do
  begin
    while (P <= N) and IsBlank(AXaml[P]) do
      Inc(P);
    if P > N then
      Exit;
    if AXaml[P] = '>' then
    begin
      ATag.AttrEnd := P;
      ATag.Finish := P + 1;
      Exit(True);
    end;
    if (AXaml[P] = '/') and not ATag.Closing then
    begin
      if (P >= N) or (AXaml[P + 1] <> '>') then
        Exit;
      ATag.SelfClosing := True;
      ATag.AttrEnd := P;
      ATag.Finish := P + 2;
      Exit(True);
    end;
    // attribut : nom = "valeur" ou nom = 'valeur'
    if ATag.Closing or not IsNameStart(AXaml[P]) then
      Exit;
    A := Default(TXamlAttribute);
    A.Pos := P;
    while (P <= N) and IsNameChar(AXaml[P]) do
      Inc(P);
    A.Name := Copy(AXaml, A.Pos, P - A.Pos);
    while (P <= N) and IsBlank(AXaml[P]) do
      Inc(P);
    if (P > N) or (AXaml[P] <> '=') then
      Exit;
    Inc(P);
    while (P <= N) and IsBlank(AXaml[P]) do
      Inc(P);
    if (P > N) or not CharInSet(AXaml[P], ['"', '''']) then
      Exit;
    A.Quote := AXaml[P];
    A.ValuePos := P + 1;
    var Q := Pos(A.Quote, AXaml, A.ValuePos);
    if Q = 0 then
      Exit;
    A.Value := Copy(AXaml, A.ValuePos, Q - A.ValuePos);
    P := Q + 1;
    A.Len := P - A.Pos;
    ATag.Attrs := ATag.Attrs + [A];
  end;
end;

// Élément objet qui définit un modèle : ce qu'il contient n'est pas dans l'arbre de la racine
function IsTemplateTag(const ATag: string): Boolean;
begin
  var Local := XamlLocalName(ATag);
  Result := not Local.Contains('.') and Local.EndsWith('Template');
end;

function XamlTokenize(const AXaml: string): TArray<TXamlTag>;
var
  List: TList<TXamlTag>;
  Stack: TList<Integer>;   // balises ouvrantes en cours
  T: TXamlTag;
begin
  List := TList<TXamlTag>.Create;
  Stack := TList<Integer>.Create;
  try
    var N := Length(AXaml);
    var P := Pos('<', AXaml);
    while (P > 0) and (P < N) do
    begin
      // commentaire, CDATA, DOCTYPE, instruction de traitement : sautés
      var Skip := '';
      if Copy(AXaml, P, 4) = '<!--' then
        Skip := '-->'
      else if Copy(AXaml, P, 9) = '<![CDATA[' then
        Skip := ']]>'
      else if AXaml[P + 1] = '!' then
        Skip := '>'
      else if AXaml[P + 1] = '?' then
        Skip := '?>';
      if Skip <> '' then
      begin
        var E := Pos(Skip, AXaml, P + 2);
        if E = 0 then
          Break;
        P := Pos('<', AXaml, E + Length(Skip));
        Continue;
      end;
      if not XamlParseTag(AXaml, P, T) then
      begin
        P := Pos('<', AXaml, P + 1);
        Continue;
      end;
      if T.Closing then
      begin
        // referme jusqu'à la balise ouvrante de même nom
        for var K := Stack.Count - 1 downto 0 do
          if List[Stack[K]].Name = T.Name then
          begin
            var Open := List[Stack[K]];
            Open.Match := List.Count;
            List[Stack[K]] := Open;
            T.Match := Stack[K];
            T.Parent := Open.Parent;
            T.InTemplate := Open.InTemplate;
            Stack.Count := K;
            Break;
          end;
        List.Add(T);
      end
      else
      begin
        if Stack.Count > 0 then
        begin
          T.Parent := Stack.Last;
          T.InTemplate := List[T.Parent].InTemplate or IsTemplateTag(List[T.Parent].Name);
        end;
        List.Add(T);
        if not T.SelfClosing then
          Stack.Add(List.Count - 1);
      end;
      P := Pos('<', AXaml, T.Finish);
    end;
    Result := List.ToArray;
  finally
    Stack.Free;
    List.Free;
  end;
end;

function XamlTagAt(const ATags: TArray<TXamlTag>; AStart: Integer): Integer;
begin
  // recherche dichotomique : les balises sont dans l'ordre du texte
  var Lo := 0;
  var Hi := High(ATags);
  while Lo <= Hi do
  begin
    var Mid := (Lo + Hi) div 2;
    if ATags[Mid].Start = AStart then
      Exit(Mid);
    if ATags[Mid].Start < AStart then
      Lo := Mid + 1
    else
      Hi := Mid - 1;
  end;
  Result := -1;
end;

function XamlElementEnd(const ATags: TArray<TXamlTag>; AIndex: Integer): Integer;
begin
  var T := ATags[AIndex];
  if not T.SelfClosing and (T.Match >= 0) then
    Result := ATags[T.Match].Finish
  else
    Result := T.Finish;
end;

// Première balise ouvrante de ATags (racine), -1 si aucune
function RootTagIndex(const ATags: TArray<TXamlTag>): Integer;
begin
  for var I := 0 to High(ATags) do
    if not ATags[I].Closing then
      Exit(I);
  Result := -1;
end;

function XamlRootInline(const AXaml: string; const ATag: string): string;
begin
  Result := '';
  var Tags := XamlTokenize(AXaml);
  var Root := RootTagIndex(Tags);
  if (Root < 0) or ((ATag <> '') and (XamlLocalName(Tags[Root].Name) <> ATag)) then
    Exit;
  if not Tags[Root].SelfClosing and (Tags[Root].Match < 0) then
    Exit;   // racine non fermée : rien de sûr à insérer
  Result := Copy(AXaml, Tags[Root].Start, XamlElementEnd(Tags, Root) - Tags[Root].Start);
  for var I := 1 to Length(Result) do
    if CharInSet(Result[I], [#13, #10, #9]) then
      Result[I] := ' ';
end;

function XamlInjectRootResources(const AXaml, AMerged: string): string;
const
  RD = 'ResourceDictionary';
var
  Tags: TArray<TXamlTag>;
  Res: string;

  // AContent au début du contenu de Tags[AIndex] ; une balise auto-fermante <X …/>
  // devient <X …>AContent</X>
  procedure InsertInto(AIndex: Integer; const AContent: string);
  begin
    var T := Tags[AIndex];
    if T.SelfClosing then
    begin
      Delete(Res, T.AttrEnd, 2);   // « /> »
      Insert('>' + AContent + '</' + T.Name + '>', Res, T.AttrEnd);
    end
    else
      Insert(AContent, Res, T.Finish);
  end;

  // Premier enfant direct (balise ouvrante) de Tags[AIndex] dont le nom local vaut ALocal
  // (ALocal vide : le premier enfant), -1 si aucun
  function ChildOf(AIndex: Integer; const ALocal: string): Integer;
  begin
    Result := -1;
    if Tags[AIndex].SelfClosing or (Tags[AIndex].Match < 0) then
      Exit;
    for var I := AIndex + 1 to Tags[AIndex].Match - 1 do
      if not Tags[I].Closing and (Tags[I].Parent = AIndex) and
        ((ALocal = '') or (XamlLocalName(Tags[I].Name) = ALocal)) then
        Exit(I);
  end;

begin
  Result := AXaml;
  if AMerged = '' then
    Exit;
  Tags := XamlTokenize(AXaml);
  var Root := RootTagIndex(Tags);
  if (Root < 0) or Tags[Root].SelfClosing or (Tags[Root].Match < 0) then
    Exit;
  var RootName := Tags[Root].Name;
  var Merged := '<' + RD + '.MergedDictionaries>' + AMerged + '</' + RD + '.MergedDictionaries>';
  Res := AXaml;
  // <Racine.Resources> (écrit avec le nom de la racine ou celui d'un type de base)
  var ResIdx := -1;
  for var I := Root + 1 to Tags[Root].Match - 1 do
    if not Tags[I].Closing and (Tags[I].Parent = Root) and XamlLocalName(Tags[I].Name).EndsWith('.Resources') then
    begin
      ResIdx := I;
      Break;
    end;
  if ResIdx < 0 then
    // pas de ressources : ajoutées en tête du contenu de la racine (avant tout
    // {StaticResource}, résolu à la lecture)
    Insert('<' + RootName + '.Resources><' + RD + '>' + Merged + '</' + RD + '></' + RootName + '.Resources>',
      Res, Tags[Root].Finish)
  else if Tags[ResIdx].SelfClosing or (Tags[ResIdx].Match < 0) then
  begin
    if Tags[ResIdx].SelfClosing then
      InsertInto(ResIdx, '<' + RD + '>' + Merged + '</' + RD + '>')
    else
      Exit;   // <Racine.Resources> non fermé : XamlReader le signalera
  end
  else
  begin
    var First := ChildOf(ResIdx, '');
    if (First >= 0) and (XamlLocalName(Tags[First].Name) = RD) then
    begin
      // <ResourceDictionary> explicite : en tête de ses MergedDictionaries (ceux de la
      // page, après, l'emportent), créés au besoin
      var MergedIdx := ChildOf(First, RD + '.MergedDictionaries');
      if MergedIdx >= 0 then
        InsertInto(MergedIdx, AMerged)
      else
        InsertInto(First, Merged);
    end
    else
    begin
      // contenu implicite : enveloppé dans un <ResourceDictionary> explicite (la fin
      // d'abord, les positions du début restent valides)
      Insert('</' + RD + '>', Res, Tags[Tags[ResIdx].Match].Start);
      Insert('<' + RD + '>' + Merged, Res, Tags[ResIdx].Finish);
    end;
  end;
  Result := Res;
end;

{ Préparation }

function XamlNameClashes(const AXaml: string): TArray<TXamlNameClash>;
begin
  Result := nil;
  var Tags := XamlTokenize(AXaml);
  // clé : arbre de noms (index du modèle le plus proche, -1 : racine) + nom -> ligne
  var Seen := TDictionary<string, Integer>.Create;
  // lignes comptées au fil du texte (les attributs viennent dans l'ordre)
  var Scan := 1;
  var Line := 1;
  var LineStart := 1;
  try
    for var I := 0 to High(Tags) do
    begin
      if Tags[I].Closing then
        Continue;
      var Scope := -1;
      var P := Tags[I].Parent;
      while P >= 0 do
      begin
        if IsTemplateTag(Tags[P].Name) then
        begin
          Scope := P;
          Break;
        end;
        P := Tags[P].Parent;
      end;
      for var A in Tags[I].Attrs do
        if ((A.Name = 'x:Name') or (A.Name = 'Name')) and (A.Value <> '') then
        begin
          while Scan < A.Pos do
          begin
            if AXaml[Scan] = #10 then
            begin
              Inc(Line);
              LineStart := Scan + 1;
            end;
            Inc(Scan);
          end;
          var Key := IntToStr(Scope) + '|' + A.Value;
          var First: Integer;
          if Seen.TryGetValue(Key, First) then
          begin
            var C: TXamlNameClash;
            C.Name := A.Value;
            C.Pos := A.Pos;
            C.Len := A.Len;
            C.Line := Line;
            C.Col := A.Pos - LineStart + 1;
            C.FirstLine := First;
            Result := Result + [C];
          end
          else
            Seen.Add(Key, Line);
          Break;   // x:Name et Name ensemble : WinUI le refuse de lui-même
        end;
    end;
  finally
    Seen.Free;
  end;
end;

function IsIdentifier(const S: string): Boolean;
begin
  Result := (S <> '') and IsNameStart(S[1]);
  for var I := 2 to Length(S) do
    if not (S[I].IsLetterOrDigit or (S[I] = '_')) then
      Exit(False);
end;

function PrepareXaml(const ASource: string; ADesign: Boolean; const AMark: TFunc<string, Boolean>): TXamlPrepared;
type
  TInsert = TPair<Integer, string>;   // position, texte inséré
var
  S: string;
  Tags: TArray<TXamlTag>;
  LineStarts: TList<Integer>;
  Inserts: TList<TInsert>;
  Names: TList<TXamlNamedElement>;
  Events: TList<TXamlEventRef>;
  Elements: TList<TXamlSourceElement>;
  Kit: TList<TXamlKitElement>;
  KitPrefix: string;            // préfixe déclaré pour XAML_KIT_NAMESPACE ('' : aucun)
  KitSkipTo: Integer;           // fin de la dernière balise du kit développée
  ElementOf: TArray<Integer>;   // balise -> index de Elements, -1
  Root: Integer;

  function LineAt(APos: Integer): Integer;
  begin
    var Lo := 0;
    var Hi := LineStarts.Count - 1;
    while Lo < Hi do
    begin
      var Mid := (Lo + Hi + 1) div 2;
      if LineStarts[Mid] <= APos then
        Lo := Mid
      else
        Hi := Mid - 1;
    end;
    Result := Lo + 1;
  end;

  // Dans une propriété de la racine Window (<Window.SystemBackdrop>…) : retirée en bloc
  function InWindowProperty(AIndex: Integer): Boolean;
  begin
    Result := False;
    var P := Tags[AIndex].Parent;
    var Self_ := AIndex;
    while P >= 0 do
    begin
      if P = Root then
        Exit(XamlIsPropertyElement(Tags[Self_].Name));
      Self_ := P;
      P := Tags[P].Parent;
    end;
  end;

begin
  Result := Default(TXamlPrepared);
  S := ASource;
  // BOM éventuel
  if (S <> '') and (S[1] = #$FEFF) then
    S[1] := ' ';
  Tags := XamlTokenize(S);
  Root := RootTagIndex(Tags);
  if Root < 0 then
  begin
    Result.Xaml := S;
    Exit;
  end;
  Result.RootTag := Tags[Root].Name;
  var Local := XamlLocalName(Result.RootTag);
  if Local = 'Window' then
    Result.RootKind := xrkWindow
  else if Local = 'Page' then
    Result.RootKind := xrkPage
  else if Local = 'UserControl' then
    Result.RootKind := xrkUserControl
  else if Local = 'ResourceDictionary' then
    Result.RootKind := xrkResourceDictionary
  else
    Result.RootKind := xrkElement;
  var IsWindow := Result.RootKind = xrkWindow;
  // nom injecté : x:Name si le préfixe x est déclaré ou employé, sinon Name
  var NameAttr := 'Name';
  if ASource.Contains('xmlns:x=') or TRegEx.IsMatch(ASource, '\sx:\w+\s*=') then
    NameAttr := 'x:Name';

  LineStarts := TList<Integer>.Create;
  Inserts := TList<TInsert>.Create;
  Names := TList<TXamlNamedElement>.Create;
  Events := TList<TXamlEventRef>.Create;
  Elements := TList<TXamlSourceElement>.Create;
  Kit := TList<TXamlKitElement>.Create;
  try
    LineStarts.Add(1);
    for var I := 1 to Length(S) do
      if S[I] = #10 then
        LineStarts.Add(I + 1);
    // --- espace de noms du kit : son préfixe, et sa déclaration retirée
    KitPrefix := '';
    KitSkipTo := 0;
    for var T in Tags do
      if not T.Closing then
        for var A in T.Attrs do
          if A.Name.StartsWith('xmlns:') and (A.Value = XAML_KIT_NAMESPACE) then
          begin
            KitPrefix := A.Name.Substring(6);
            Blank(S, A.Pos, A.Len);
          end;
    SetLength(ElementOf, Length(Tags));
    var AutoName := 0;
    for var I := 0 to High(Tags) do
    begin
      ElementOf[I] := -1;
      var T := Tags[I];
      if T.Closing then
        Continue;
      // contenu d'une balise du kit, déjà développée
      if T.Start < KitSkipTo then
        Continue;

      // --- balise du kit (<wui:MultiComboBox …>) : remplacée par le XAML natif de son
      // extension ; ses attributs déclarés et ses <x:String> enfants sont relevés
      var KitInfo: TKitTagInfo;
      if (KitPrefix <> '') and T.Name.StartsWith(KitPrefix + ':') and not XamlIsPropertyElement(T.Name) and
        (GKitTags <> nil) and GKitTags.TryGetValue(XamlLocalName(T.Name), KitInfo) then
      begin
        var KE: TXamlKitElement;
        KE.Kind := XamlLocalName(T.Name);
        KE.Value := '';
        KE.Line := LineAt(T.Start);
        KE.Name := '';
        var NativeAttrs := '';
        var Props := TList<TXamlKitProp>.Create;
        try
          for var A in T.Attrs do
            if (A.Name = 'x:Name') or (A.Name = 'Name') then
              KE.Name := A.Value
            else if A.Name.StartsWith('d:') or A.Name.StartsWith('xmlns') then
              Continue
            else if MatchText(A.Name, KitInfo.Known) then
              Props.Add(TXamlKitProp.Create(A.Name, DecodeXmlText(A.Value)))
            else
              NativeAttrs := NativeAttrs + ' ' + Copy(S, A.Pos, A.Len);
          KE.Props := Props.ToArray;
        finally
          Props.Free;
        end;
        var Items := TList<string>.Create;
        try
          for var J := I + 1 to High(Tags) do
            if not Tags[J].Closing and (Tags[J].Parent = I) and (XamlLocalName(Tags[J].Name) = 'String') and
              (Tags[J].Match >= 0) then
              Items.Add(DecodeXmlText(Copy(S, Tags[J].Finish, Tags[Tags[J].Match].Start - Tags[J].Finish)).Trim);
          KE.Items := Items.ToArray;
        finally
          Items.Free;
        end;
        if KE.Name = '' then
        begin
          Inc(AutoName);
          KE.Name := Format('__xkk%d', [AutoName]);
        end
        else if not T.InTemplate then
        begin
          var Named: TXamlNamedElement;
          Named.Name := KE.Name;
          Named.ElementType := KE.Kind;
          Named.Line := KE.Line;
          Named.IsRoot := I = Root;
          Names.Add(Named);
        end;
        var EndPos := XamlElementEnd(Tags, I);
        Blank(S, T.Start, EndPos - T.Start);
        Inserts.Add(TInsert.Create(T.Start, KitInfo.Expander(NameAttr, KE.Name, NativeAttrs, KE.Props, KE.Items)));
        KitSkipTo := EndPos;
        if not T.InTemplate then
          Kit.Add(KE);
        // élément objet de la conception (structure, sélection, inspecteur) : la racine
        // développée porte KE.Name, par lequel l'aperçu la retrouve ; ses <x:String>
        // enfants ne sont pas des éléments
        if ADesign then
        begin
          var E: TXamlSourceElement;
          E.Tag := T.Name;
          E.Start := T.Start;
          E.StartTagEnd := T.Finish;
          E.Finish := EndPos;
          E.Line := KE.Line;
          E.Col := T.Start - LineStarts[E.Line - 1] + 1;
          E.Parent := -1;
          var P := T.Parent;
          while (P >= 0) and (ElementOf[P] < 0) do
            P := Tags[P].Parent;
          if P >= 0 then
            E.Parent := ElementOf[P];
          E.Name := KE.Name;
          ElementOf[I] := Elements.Count;
          Elements.Add(E);
        end;
        Continue;
      end;
      var IsRoot := I = Root;
      // contenu d'une propriété de Window : retiré plus bas, sans rien relier
      if IsWindow and not IsRoot and InWindowProperty(I) then
        Continue;
      var ElemType := XamlLocalName(T.Name);

      // --- x:Class (racine)
      if IsRoot then
        for var A in T.Attrs do
          if A.Name = 'x:Class' then
          begin
            Result.ClassName := A.Value;
            Blank(S, A.Pos, A.Len);
          end;

      // --- nom
      var ElemName := '';
      var NameLine := 0;
      for var A in T.Attrs do
        if (A.Name = 'x:Name') or (A.Name = 'Name') then
        begin
          ElemName := A.Value;
          NameLine := LineAt(A.Pos);
        end;
      if (ElemName <> '') and not T.InTemplate then
      begin
        var Named: TXamlNamedElement;
        Named.Name := ElemName;
        Named.ElementType := ElemType;
        Named.Line := NameLine;
        Named.IsRoot := IsRoot;
        Names.Add(Named);
      end;

      // --- gestionnaires d'événements : Événement="Identifiant". Un élément (hors racine)
      // sans nom reçoit x:Name="__xkN" : le code le retrouve par FindName
      var First := True;
      for var A in T.Attrs do
        if not A.Name.Contains(':') and not A.Name.Contains('.') and IsXamlEventName(A.Name) and
          IsIdentifier(A.Value) then
        begin
          Blank(S, A.Pos, A.Len);
          if T.InTemplate then
            Continue;
          if First and (ElemName = '') and not IsRoot then
          begin
            Inc(AutoName);
            ElemName := Format('__xk%d', [AutoName]);
            Inserts.Add(TInsert.Create(T.Start + 1 + Length(T.Name), ' ' + NameAttr + '="' + ElemName + '"'));
          end;
          First := False;
          var Ev: TXamlEventRef;
          Ev.ElementName := ElemName;
          Ev.ElementType := ElemType;
          Ev.EventName := A.Name;
          Ev.Handler := A.Value;
          Ev.Line := LineAt(A.Pos);
          Ev.IsRoot := IsRoot;
          Events.Add(Ev);
        end;

      // --- propriétés attachées du kit (wui:ComboBox.ClearButton="True") : retirées et
      // relevées pour l'exécution ; l'élément reçoit x:Name="__xkkN" s'il n'a pas de nom
      if KitPrefix <> '' then
        for var A in T.Attrs do
          if A.Name.StartsWith(KitPrefix + ':') then
          begin
            Blank(S, A.Pos, A.Len);
            if T.InTemplate then
              Continue;
            if ElemName = '' then
            begin
              Inc(AutoName);
              ElemName := Format('__xkk%d', [AutoName]);
              Inserts.Add(TInsert.Create(T.Start + 1 + Length(T.Name), ' ' + NameAttr + '="' + ElemName + '"'));
            end;
            var KA: TXamlKitElement;
            KA.Name := ElemName;
            KA.Kind := A.Name.Substring(Length(KitPrefix) + 1);
            KA.Value := DecodeXmlText(A.Value);
            KA.Props := nil;
            KA.Items := nil;
            KA.Line := LineAt(A.Pos);
            Kit.Add(KA);
          end;

      // --- attributs de conception d:X (espace de noms Blend, ignoré par mc:Ignorable) :
      // retirés à l'exécution ; dans l'aperçu (ADesign), d:X="v" remplace X
      for var A in T.Attrs do
        if A.Name.StartsWith('d:') then
        begin
          var N := A.Name.Substring(2);
          if N = 'DataContext' then
          begin
            var DM := TRegEx.Match(A.Value, '^\{\s*\w+:DesignData\s+(?:Source\s*=\s*)?([^,}]+)');
            if DM.Success then
              Result.DesignData := DM.Groups[1].Value.Trim;
            Blank(S, A.Pos, A.Len);
          end
          else if not ADesign or N.StartsWith('Design') then
            Blank(S, A.Pos, A.Len)   // DesignWidth, DesignHeight : sans équivalent
          else
          begin
            // la valeur réelle (X="…") s'efface, d:X devient X
            for var R in T.Attrs do
              if R.Name = N then
                Blank(S, R.Pos, R.Len);
            Blank(S, A.Pos, 2);
          end;
        end;

      // --- éléments objets (aperçu : sélection et inspecteur)
      if ADesign and not XamlIsPropertyElement(T.Name) then
      begin
        var E: TXamlSourceElement;
        E.Tag := T.Name;
        E.Start := T.Start;
        E.StartTagEnd := T.Finish;
        E.Finish := XamlElementEnd(Tags, I);
        E.Line := LineAt(T.Start);
        E.Col := T.Start - LineStarts[E.Line - 1] + 1;
        E.Parent := -1;
        var P := T.Parent;
        while (P >= 0) and (ElementOf[P] < 0) do
          P := Tags[P].Parent;
        if P >= 0 then
          E.Parent := ElementOf[P];
        E.Name := ElemName;
        if (E.Name = '') and Assigned(AMark) and AMark(ElemType) then
        begin
          E.Name := Format('__xkd%d', [Elements.Count + 1]);
          Inserts.Add(TInsert.Create(T.Start + 1 + Length(T.Name), ' ' + NameAttr + '="' + E.Name + '"'));
        end;
        ElementOf[I] := Elements.Count;
        Elements.Add(E);
      end;
    end;

    // --- racine <Window> : devient une Grid (même longueur de texte)
    if IsWindow then
    begin
      var RootT := Tags[Root];
      var Tag := RootT.Name;
      // attributs propres à Window (tout sauf xmlns, x:Name, mc:, d:)
      for var A in RootT.Attrs do
      begin
        if A.Name = 'Title' then
          Result.Title := A.Value;
        if A.Name.StartsWith('xmlns') or (A.Name = 'x:Name') or A.Name.StartsWith('mc:') or A.Name.StartsWith('d:') then
          Continue;
        Blank(S, A.Pos, A.Len);
      end;
      // propriétés de Window en éléments (<Window.SystemBackdrop>…</Window.SystemBackdrop>)
      for var I := Root + 1 to High(Tags) do
        if not Tags[I].Closing and (Tags[I].Parent = Root) and Tags[I].Name.StartsWith(Tag + '.') then
        begin
          var Close := Tags[I].Match;
          // fond de fenêtre : gardé pour être appliqué à la vraie fenêtre
          if (Tags[I].Name = Tag + '.SystemBackdrop') and (Close >= 0) then
            Result.Backdrop := TRegEx.Replace(Copy(ASource, Tags[I].Finish, Tags[Close].Start - Tags[I].Finish).Trim,
              '^<([\w:.]+)', '<$1 ' + XAML_XMLNS);
          var E := XamlElementEnd(Tags, I);
          Blank(S, Tags[I].Start, E - Tags[I].Start);
        end;
      // <Window → <Grid  , </Window> → </Grid>  (même longueur)
      var Prefix := Copy(Tag, 1, Length(Tag) - Length('Window'));
      var NewTag := Prefix + 'Grid' + StringOfChar(' ', Length('Window') - Length('Grid'));
      for var K := 1 to Length(NewTag) do
        S[RootT.Start + K] := NewTag[K];
      if RootT.Match >= 0 then
        for var K := 1 to Length(NewTag) do
          S[Tags[RootT.Match].Start + 1 + K] := NewTag[K];
    end;

    // --- insertions (noms), de la fin vers le début : les positions précédentes restent valides
    Inserts.Sort(TComparer<TInsert>.Construct(
      function(const A, B: TInsert): Integer
      begin
        Result := B.Key - A.Key;
      end));
    for var Ins in Inserts do
      Insert(Ins.Value, S, Ins.Key);

    Result.Names := Names.ToArray;
    Result.Events := Events.ToArray;
    Result.Kit := Kit.ToArray;
    if ADesign then
    begin
      Result.Elements := Elements.ToArray;
      // racine Window devenue Grid : la balise d'origine pour l'inspecteur
      if IsWindow and (Length(Result.Elements) > 0) then
        Result.Elements[0].Tag := Result.RootTag;
    end;
  finally
    Kit.Free;
    Elements.Free;
    Events.Free;
    Names.Free;
    Inserts.Free;
    LineStarts.Free;
  end;
  Result.Xaml := S;
end;

initialization

finalization
  GEvents.Free;
  GKitTags.Free;
  GKitUnits.Free;

end.
