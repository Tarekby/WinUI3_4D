{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.CodeGen;

// Génération du code Delphi d'une fenêtre XAML (sans WinRT : utilisée par l'expert
// de l'IDE, testable seule).
//  - Modèles : nouvelle fenêtre (.xaml, .pas) et nouveau projet (.dpr).
//  - Ressource du XAML : <Nom>.xaml.res, générée avant la compilation (XamlWriteRes)
//    et liée par {$R *.xaml.res} dans l'unité, comme {$R *.dfm} : pas de .rc.
//  - Synchronisation du code-behind : ajoute à la classe TXamlWindow les champs des
//    éléments nommés (x:Name) et les méthodes des gestionnaires (Click="btn_Click")
//    qui manquent, avec leurs types Delphi, et les unités qui les déclarent. Rien
//    n'est retiré d'office (XamlRemoveFields : à la demande). Les types viennent des tables générées depuis les
//    métadonnées WinUI et les en-têtes Delphi.

interface

uses
  System.SysUtils, System.Classes, WinUI.Xaml.Lang, WinUI.Xaml.Loader;

type
  EXamlCodeGen = class(Exception);

  /// Texte à insérer à la position Pos (1-based) du code d'origine
  TXamlCodeInsert = record
    Pos: Integer;
    Text: string;
  end;

/// Interface Delphi d'une balise XAML (IInspectable si inconnue) et son unité
function XamlTypeIntf(const ATag: string; out AUnit: string): string;
/// Type du champ d'un élément nommé : enveloppe TX<Balise> (WinUI.Xaml.Controls) ou interface
function XamlFieldType(const ATag: string; out AUnit: string): string;

/// Type Delphi de l'argument E de l'événement AEvent d'une balise, et son unité
function XamlEventArgs(const ATag, AEvent: string; out AUnit: string): string;
/// Type de E dans un gestionnaire généré : l'enveloppe TX… de l'argument (TXRoutedEventArgs,
/// WinUI.Xaml.Controls) si elle existe, sinon l'interface de XamlEventArgs
function XamlHandlerArgs(const ATag, AEvent: string; out AUnit: string): string;

/// Nouvelle fenêtre : ABaseName nomme les fichiers, la ressource et la classe (T + ABaseName)
function XamlWindowTemplate(const ABaseName, ATitle: string): string;
function XamlUnitTemplate(const ABaseName: string): string;

const
  /// Directive de l'unité qui lie son XAML à l'exécutable, comme {$R *.dfm}
  XamlResDirective = '{$R *.xaml.res}';
  /// Extension du fichier de ressource généré d'un .xaml (Nom.xaml -> Nom.xaml.res)
  XamlResExt = '.xaml.res';

/// Fichier .res Win32 qui contient AData en ressource RCDATA nommée AName (en
/// majuscules, comme brcc32 ; langue neutre)
function XamlResBytes(const AName: string; const AData: TBytes): TBytes;
/// Ressource d'un .xaml : AOutDir\Nom.xaml.res, ressource « Nom » (celle que charge
/// TXamlWindow / TXamlPage). Réécrite seulement si son contenu change ; True si elle
/// a été écrite.
function XamlWriteRes(const AXamlFile, AOutDir: string): Boolean;

/// Nouvelle page (racine <Page>, classe T + ABaseName dérivée de TXamlPage,
/// enregistrée pour la navigation par nom)
function XamlPageTemplate(const ABaseName, ATitle: string): string;
function XamlPageUnitTemplate(const ABaseName: string): string;

/// Source d'un projet dont la fenêtre principale est T + ABaseName (l'unité de la
/// fenêtre est ajoutée ensuite au projet, qui la place dans la clause uses)
function XamlProjectTemplate(const AProgram, ABaseName: string): string;

/// Complète le code-behind APas d'après le XAML AXaml ; ALog (facultatif) reçoit
/// une ligne par ajout. Lève EXamlCodeGen si la classe TXamlWindow est introuvable.
function SyncCode(const APas, AXaml: string; ALog: TStrings = nil): string;

/// Comme SyncCode, mais rend les insertions (positions croissantes) au lieu du
/// texte : l'éditeur de l'IDE les applique sans toucher au reste du tampon
function SyncInserts(const APas, AXaml: string; ALog: TStrings = nil): TArray<TXamlCodeInsert>;

/// Champs de contrôle du code-behind sans élément x:Name correspondant dans le XAML
/// (resteraient à nil) : champs de type interface WinUI ou IInspectable dont le nom
/// ne suit pas la convention FNom des champs privés. Rend les noms, dans l'ordre.
function OrphanFields(const APas, AXaml: string): TArray<string>;

{ Complétion dans l'éditeur XAML }

type
  TXamlCompletionKind = (
    xckNone,
    xckAttribute,  // nom d'attribut dans une balise ouvrante : propriétés et événements
    xckHandler,    // valeur d'un attribut d'événement : nom du gestionnaire
    xckValue,      // valeur d'une propriété (énumération, booléen)
    xckTag,        // nom de balise après « < » (élément, ou Balise.Propriété)
    xckCloseTag);  // nom de balise après « </ »

  TXamlCompletion = record
    Kind: TXamlCompletionKind;
    Tag: string;                  // balise, sans préfixe
    ParentTag: string;            // élément parent, sans préfixe (Grid pour Grid.Row)
    CloseTag: string;             // xckCloseTag : balise ouverte à fermer, telle qu'écrite
    ElementName: string;          // x:Name de l'élément (vide s'il n'en a pas)
    EventName: string;            // xckHandler : l'événement dont on écrit la valeur
    PropertyName: string;         // xckValue : la propriété dont on écrit la valeur
    // xckValue dans une extension de balisage : '{' = nom de l'extension en cours
    // (« {Sta ») ; 'StaticResource' / 'ThemeResource' = clé de ressource en cours
    // (« {StaticResource Ti ») ; vide = valeur simple. Prefix est alors ce mot seul.
    Markup: string;
    Nested: Boolean;              // extension dans une autre (Converter={StaticResource …})
    Prefix: string;               // ce qui est déjà tapé
    Attributes: TArray<string>;   // attributs déjà présents dans la balise
  end;

  TXamlEventSummary = record
    Name: string;
    Args: string;    // type Delphi de E
    Owner: string;   // classe WinUI qui le déclare
  end;

  TXamlPropertySummary = record
    Name: string;
    PropType: string;   // type WinUI, nom court (String, Double, Thickness, Visibility, Double?…)
    Owner: string;
  end;

/// Propriétés modifiables d'une balise (attributs XAML), héritées comprises, par
/// ordre alphabétique (aucune si la balise est inconnue). AIncludeReadOnly : aussi
/// celles en lecture seule (collections remplies en élément propriété : Grid.RowDefinitions)
function XamlPropertiesOf(const ATag: string; AIncludeReadOnly: Boolean = False): TArray<TXamlPropertySummary>;

/// Propriétés attachées utiles sur un élément dont le parent est AParentTag :
/// celles du parent et de ses classes de base (Grid.Row dans une Grid), celles de
/// ToolTipService et AutomationProperties, et celles de AOwner s'il est donné
/// (« Grid. » tapé). Name = « Propriétaire.Propriété ».
function XamlAttachedFor(const AParentTag, AOwner: string): TArray<TXamlPropertySummary>;

/// Balises d'éléments instanciables en XAML (Button, Grid…), par ordre alphabétique
function XamlElementTags: TArray<string>;

/// Valeurs possibles d'une propriété : valeurs de son énumération, True/False pour
/// un booléen, rien sinon
function XamlPropertyValues(const ATag, AProperty: string): TArray<string>;

/// Contexte de complétion au curseur : ABefore = texte avant, AAfter = texte après
function XamlCompletionAt(const ABefore, AAfter: string): TXamlCompletion;

/// Événements d'une balise, hérités compris, par ordre alphabétique (tous les
/// événements connus si la balise est inconnue)
function XamlEventsOf(const ATag: string): TArray<TXamlEventSummary>;

{ Inspecteur de l'aperçu : attributs d'une balise }

type
  /// Attribut d'une balise ouvrante (lu par l'analyseur de WinUI.Xaml.Loader)
  TXamlAttribute = WinUI.Xaml.Loader.TXamlAttribute;

  /// Remplacement de Len caractères à Pos (1-based) par Text
  TXamlTextEdit = record
    Pos: Integer;
    Len: Integer;
    Text: string;
  end;

/// True si la balise (nom local ou préfixé) est un élément visuel (dérive de UIElement)
function XamlIsUIElement(const ATag: string): Boolean;

/// Attributs de la balise ouvrante qui commence (« < ») à AStart dans AXaml
function XamlTagAttributes(const AXaml: string; AStart: Integer): TArray<TXamlAttribute>;

/// Modification qui donne la valeur AValue (texte brut, encodé ici) à l'attribut
/// AName de la balise qui commence à AStart : remplacement de la valeur, ajout en
/// fin de balise, ou retrait si AValue est vide. False si rien ne change.
function XamlSetAttribute(const AXaml: string; AStart: Integer; const AName, AValue: string;
  out AEdit: TXamlTextEdit): Boolean;

/// Événement par défaut d'une balise, comme le double-clic sur un composant VCL :
/// Click (boutons), TextChanged (zones de texte), Toggled, SelectionChanged,
/// ValueChanged… ; Loaded à défaut ; '' si la balise n'a pas d'événement connu
function XamlDefaultEvent(const ATag: string): string;

{ Diagnostics de l'éditeur XAML et nettoyage du code-behind }

type
  /// Problème souligné dans l'éditeur XAML
  TXamlDiagnostic = record
    Line, Col, EndCol: Integer;  // 1-based ; EndCol : juste après le passage souligné
    IsError: Boolean;            // erreur ; sinon avertissement
    Code: string;                // WUI1xx : erreur, WUI2xx : avertissement (WinUI.Xaml.Lint)
    Message: string;
  end;

/// Problèmes que XamlReader ne signale pas : x:Name en double (erreur, sur l'attribut
/// en trop) et, si le code-behind APas est donné, ses champs de contrôle sans élément
/// x:Name (avertissement, sur la balise racine : l'application s'arrêtera au démarrage)
function XamlDiagnostics(const AXaml, APas: string): TArray<TXamlDiagnostic>; overload;
/// Idem, plus les vérifications de WinUI.Xaml.Lint (gestionnaires, événements,
/// accessibilité, ressources, bindings). AXamlFile : chemin du .xaml (dictionnaires du
/// dossier) ; ASources : autres sources du projet (.pas : modèles de vue ; .xaml : ressources)
function XamlDiagnostics(const AXaml, APas, AXamlFile: string;
  const ASources: TArray<string>): TArray<TXamlDiagnostic>; overload;

/// Classe du code-behind de AXaml dans APas (x:Class, sinon la première TXamlWindow ou
/// TXamlPage) : nom, début (ligne après l'en-tête) et fin (ligne du « end; ») du corps ;
/// False si introuvable
function XamlCodeClass(const APas, AXaml: string; out AName: string;
  out ABodyStart, ABodyEnd: Integer): Boolean;
/// La balise puis ses classes de base connues, de la plus dérivée à la plus générale
function XamlTypeChain(const ATag: string): TArray<string>;

/// True si le champ AName est employé dans APas ailleurs que dans sa déclaration
/// (commentaires et chaînes ignorés)
function XamlFieldUsed(const APas, AName: string): Boolean;

/// Modifications (positions croissantes) qui retirent de la classe du code-behind
/// les déclarations des champs ANames : la ligne entière, ou le nom seul dans
/// « a, b: T; »
function XamlRemoveFields(const APas, AXaml: string; const ANames: TArray<string>): TArray<TXamlTextEdit>;

type
  // xikMarkup : extension de balisage ({StaticResource …}) ; xikResource : clé de
  // ressource (du fichier, des dictionnaires du projet, puis des thèmes WinUI)
  TXamlItemKind = (xikTag, xikProperty, xikEvent, xikAttached, xikValue, xikDirective, xikHandler,
    xikMarkup, xikResource);

  /// Proposition de complétion, prête à afficher (éditeur XAML de l'aperçu)
  TXamlCompletionItem = record
    Kind: TXamlItemKind;
    Text: string;        // libellé, et texte filtré par ce qui est tapé
    Detail: string;      // type, classe
    Insert: string;      // texte inséré à la place de ce qui est tapé
    CaretBack: Integer;  // recul du curseur après insertion (entre les guillemets)
  end;

/// Propositions au curseur (texte avant ABefore, après AAfter), comme la complétion de
/// l'éditeur Delphi : balises, attributs (propriétés, événements, attachées, d:),
/// valeurs, gestionnaires. APas : code-behind (gestionnaires existants), AXamlFile :
/// nom du .xaml (d:DataContext). APrefix reçoit ce qui est déjà tapé.
function XamlCompletionItems(const ABefore, AAfter, APas, AXamlFile: string;
  out APrefix: string): TArray<TXamlCompletionItem>;

/// Gestionnaires d'événements déclarés dans le code-behind APas (méthodes
/// « procedure Nom(Sender… » de la classe), dans l'ordre du texte : ceux que la
/// complétion propose dans la valeur d'un événement
function XamlCodeHandlers(const APas: string): TArray<string>;

/// Renommage du champ AOld (élément x:Name renommé dans le XAML) en ANew dans le
/// code-behind APas : la déclaration (« AOld: IType ») et toutes les utilisations de
/// l'identifiant, hors chaînes et commentaires. Modifications par positions croissantes ;
/// False (AError renseigné) si AOld n'est pas un champ déclaré, si ANew n'est pas un
/// identifiant ou s'il existe déjà dans l'unité.
function XamlRenameField(const APas, AOld, ANew: string; out AEdits: TArray<TXamlTextEdit>;
  out AError: string): Boolean;

/// Texte d'un .dproj où le .xaml de chaque unité de AUnits (chemins tels
/// qu'écrits dans le projet : Fenetre.pas, Vues\Fenetre.pas) reçoivent la métadonnée
/// <DependentUpon> : le gestionnaire de projets les range sous l'unité, comme un .dfm.
/// Les éléments absents ou déjà rattachés sont laissés tels quels.
function XamlLinkProjectItems(const ADproj: string; const AUnits: array of string): string;

/// Texte d'une valeur d'attribut (entités &amp; &lt; &gt; &quot; &apos; &#…; décodées)
function XamlDecodeValue(const AValue: string): string;

/// Valeur d'attribut encodée pour le XML (& < > ")
function XamlEncodeValue(const AValue: string): string;

/// Nom de gestionnaire proposé (Element_Evenement, ou Balise_Evenement), rendu unique
/// par un suffixe _1, _2… s'il apparaît déjà dans AUsed (XAML et code-behind)
function XamlHandlerName(const AElementName, ATag, AEvent, AUsed: string): string;

/// Convertisseurs de WinUI for Delphi proposés comme balises (« wx:Not »…), avec le préfixe que
/// le XAML AXaml déclare pour xmlns:…="using:WinUI.Xaml" ; vide s'il n'en déclare pas
function XamlConverterTags(const AXaml: string): TArray<string>;

{ Conception : glisser-déposer dans l'aperçu (texte seul, comme l'inspecteur) }

type
  /// Ce qu'un élément accepte comme enfants déposés
  TXamlContainerKind = (
    xcNone,     // aucun (contrôle, élément de texte…)
    xcPanel,    // plusieurs enfants : Grid, StackPanel, Canvas, RelativePanel…
    xcSingle);  // un seul contenu : Border, ScrollViewer, Viewbox, Expander, racine…

  /// Élément du texte : de « < » (Start) à après sa fin (Finish), 1-based
  TXamlSpan = record
    Start: Integer;
    Finish: Integer;
  end;

/// True si la balise ATag est ABase ou en dérive (nom local, ex. 'Panel', 'Grid')
function XamlIsKindOf(const ATag, ABase: string): Boolean;

/// Enfants que l'élément ATag accepte (voir TXamlContainerKind)
function XamlContainerKind(const ATag: string): TXamlContainerKind;

/// Enfants (contenu) de l'élément qui commence à AStart, hors éléments propriétés
/// (Grid.RowDefinitions…) et commentaires
function XamlContentChildren(const AXaml: string; AStart: Integer): TArray<TXamlSpan>;

/// Texte où ASnippet (un élément XAML) devient l'enfant n° AIndex (-1 : le dernier) de
/// l'élément qui commence à AParentStart, sur sa propre ligne et indenté comme ses
/// voisins ; une balise auto-fermante (<StackPanel/>) est ouverte. ANewStart : « < » de
/// l'élément inséré dans le résultat. '' si AParentStart n'est pas une balise.
function XamlInsertChild(const AXaml: string; AParentStart, AIndex: Integer; const ASnippet: string;
  out ANewStart: Integer): string;

/// Texte sans l'élément [AStart, AFinish), et sans sa ligne s'il est seul dessus
function XamlRemoveElement(const AXaml: string; AStart, AFinish: Integer): string;

/// Texte où l'élément [AStart, AFinish) devient l'enfant n° AIndex (-1 : le dernier,
/// rang compté avant son retrait) de l'élément qui commence à AParentStart ; son
/// indentation suit. '' si le parent est l'élément lui-même ou l'un de ses enfants.
function XamlMoveElement(const AXaml: string; AStart, AFinish, AParentStart, AIndex: Integer;
  out ANewStart: Integer): string;

/// Texte où la balise qui commence à AStart reçoit les attributs ANameValues (nom,
/// valeur, nom, valeur… ; valeur vide : attribut retiré)
function XamlSetAttributes(const AXaml: string; AStart: Integer; const ANameValues: array of string): string;

{ Commandes sur l'élément sélectionné (menus de la Structure XAML et de l'aperçu) }

type
  TXamlElementCommand = (xecCut, xecCopy, xecPaste, xecDuplicate, xecDelete, xecMoveUp, xecMoveDown,
    xecSelectParent);

  /// Effet d'une commande : texte à écrire, élément à sélectionner, texte à copier
  TXamlCommandResult = record
    Text: string;       // nouveau XAML ; '' : texte inchangé
    Select: Integer;    // « < » de l'élément à sélectionner (dans Text, sinon dans le texte d'origine) ; 0 : aucun
    Copy: string;       // pour le presse-papiers ; '' : rien
  end;

const
  XamlElementCommandTexts: array[TXamlElementCommand] of TXamlText = (
    (EN: 'Cut'; FR: 'Couper'; DE: 'Ausschneiden'; JA: '切り取り'),
    (EN: 'Copy'; FR: 'Copier'; DE: 'Kopieren'; JA: 'コピー'),
    (EN: 'Paste'; FR: 'Coller'; DE: 'Einfügen'; JA: '貼り付け'),
    (EN: 'Duplicate'; FR: 'Dupliquer'; DE: 'Duplizieren'; JA: '複製'),
    (EN: 'Delete'; FR: 'Supprimer'; DE: 'Löschen'; JA: '削除'),
    (EN: 'Move up'; FR: 'Monter'; DE: 'Nach oben'; JA: '上へ移動'),
    (EN: 'Move down'; FR: 'Descendre'; DE: 'Nach unten'; JA: '下へ移動'),
    (EN: 'Select container'; FR: 'Sélectionner le conteneur'; DE: 'Container auswählen'; JA: 'コンテナーを選択'));
  /// Raccourcis affichés dans les menus (WinUI ; la VCL nomme les siens elle-même)
  XamlElementCommandKeys: array[TXamlElementCommand] of TXamlText = (
    (EN: 'Ctrl+X'; FR: 'Ctrl+X'; DE: 'Strg+X'; JA: 'Ctrl+X'),
    (EN: 'Ctrl+C'; FR: 'Ctrl+C'; DE: 'Strg+C'; JA: 'Ctrl+C'),
    (EN: 'Ctrl+V'; FR: 'Ctrl+V'; DE: 'Strg+V'; JA: 'Ctrl+V'),
    (EN: 'Ctrl+D'; FR: 'Ctrl+D'; DE: 'Strg+D'; JA: 'Ctrl+D'),
    (EN: 'Del'; FR: 'Suppr'; DE: 'Entf'; JA: 'Del'),
    (EN: 'Ctrl+Up'; FR: 'Ctrl+Haut'; DE: 'Strg+Nach-oben'; JA: 'Ctrl+Up'),
    (EN: 'Ctrl+Down'; FR: 'Ctrl+Bas'; DE: 'Strg+Nach-unten'; JA: 'Ctrl+Down'),
    (EN: 'Esc'; FR: 'Échap'; DE: 'Esc'; JA: 'Esc'));

/// Texte de l'élément [AStart, AFinish), sans l'indentation de sa ligne (lignes
/// séparées par #10) : ce que Copier met dans le presse-papiers
function XamlElementSnippet(const AXaml: string; AStart, AFinish: Integer): string;

/// True si ASnippet est un seul élément objet XAML (balise équilibrée, pas un élément
/// propriété) : seul un tel texte se colle
function XamlIsElementSnippet(const ASnippet: string): Boolean;

/// ASnippet où chaque x:Name / Name déjà employé dans AXaml reçoit un numéro libre
/// (btnOk -> btnOk2), pour coller ou dupliquer sans nom en double
function XamlUniqueNames(const AXaml, ASnippet: string): string;

/// True si l'élément qui commence à AStart peut recevoir un enfant de plus (panneau, ou
/// conteneur à contenu unique encore vide)
function XamlCanHoldChild(const AXaml: string; AStart: Integer): Boolean;

/// Commande ACommand sur l'élément ASel de AElements (éléments de AXaml, PrepareXaml en
/// mode conception ; -1 : aucun). AClipboard : texte du presse-papiers (Coller). False :
/// commande impossible ici (menu grisé), AResult vide
function XamlElementCommand(const AXaml: string; const AElements: TArray<TXamlSourceElement>; ASel: Integer;
  ACommand: TXamlElementCommand; const AClipboard: string; out AResult: TXamlCommandResult): Boolean;

type
  /// Propriété proposée dans le menu contextuel de l'élément (comme les réglages
  /// rapides du concepteur VCL)
  TXamlQuickProperty = record
    Name: string;            // attribut : Content, HorizontalAlignment, Grid.Row…
    Values: TArray<string>;  // valeurs au choix ; vide : texte libre (Content, Text…)
    Current: string;         // valeur écrite (entités décodées) ; '' : absente (par défaut)
  end;

const
  sQuickDefault: TXamlText = (EN: '(default)'; FR: '(par défaut)'; DE: '(Standard)'; JA: '(既定)');
  sQuickEditTitle: TXamlText = (EN: 'Edit %s'; FR: 'Modifier %s'; DE: '%s bearbeiten'; JA: '%s の編集');
  sQuickEditPrompt: TXamlText = (EN: 'New value of %s:'; FR: 'Nouvelle valeur de %s :';
    DE: 'Neuer Wert von %s:'; JA: '%s の新しい値:');
  sQuickOk: TXamlText = (EN: 'OK'; FR: 'OK'; DE: 'OK'; JA: 'OK');
  sQuickCancel: TXamlText = (EN: 'Cancel'; FR: 'Annuler'; DE: 'Abbrechen'; JA: 'キャンセル');
  sQuickNameHint: TXamlText = (EN: 'empty: no name'; FR: 'vide : sans nom'; DE: 'leer: kein Name'; JA: '空: 名前なし');
  sNameInvalid: TXamlText = (
    EN: '"%s" is not a valid name: a letter or _ followed by letters, digits or _.';
    FR: '« %s » n''est pas un nom valide : une lettre ou _, puis des lettres, chiffres ou _.';
    DE: '„%s“ ist kein gültiger Name: ein Buchstabe oder _, gefolgt von Buchstaben, Ziffern oder _.';
    JA: '"%s" は有効な名前ではありません: 英字または _ で始まり、英数字または _ が続きます。');
  sNameTaken: TXamlText = (
    EN: 'The name "%s" is already used by another element.';
    FR: 'Le nom « %s » est déjà employé par un autre élément.';
    DE: 'Der Name „%s“ wird bereits von einem anderen Element verwendet.';
    JA: '名前 "%s" は別の要素で既に使用されています。');

/// Propriétés importantes de l'élément ASel de AElements (PrepareXaml en mode
/// conception) : son texte (Content, Text, Header…), sa place (alignements, Grid.Row et
/// Grid.Column dans une Grid qui a plusieurs lignes ou colonnes), puis celles propres au
/// contrôle (Orientation, TextWrapping, IsChecked…), avec leur valeur actuelle
function XamlQuickProperties(const AXaml: string; const AElements: TArray<TXamlSourceElement>;
  ASel: Integer): TArray<TXamlQuickProperty>;

/// True si AProperty est le nom de l'élément (x:Name ou Name)
function XamlIsNameProperty(const AProperty: string): Boolean;

/// Nouveau nom ANew pour un élément nommé ACurrent ('' : sans nom) : '' s'il convient
/// (vide = nom retiré), sinon le message (identificateur invalide, nom déjà employé)
function XamlCheckElementName(const AXaml, ANew, ACurrent: string): string;

{ Éléments d'une liste (menu « Éléments… » de la Structure XAML et de l'aperçu) }

const
  sItemsMenu: TXamlText = (EN: 'Items…'; FR: 'Éléments…'; DE: 'Elemente…'; JA: '項目...');
  sItemsTitle: TXamlText = (EN: 'Items of %s'; FR: 'Éléments de %s'; DE: 'Elemente von %s'; JA: '%s の項目');
  sItemsPrompt: TXamlText = (EN: 'One item per line:'; FR: 'Un élément par ligne :'; DE: 'Ein Element pro Zeile:';
    JA: '1 行に 1 項目:');

/// Textes des éléments de la liste qui commence à AStart (ComboBox, ListBox, ListView,
/// GridView, FlipView, RadioButtons, ItemsControl…), dans l'ordre. False : pas une liste,
/// liste remplie par ItemsSource, ou élément qui n'est pas un simple texte (contenu composé,
/// <ComboBox.Items>…), qu'une saisie ligne à ligne perdrait
function XamlItemsOf(const AXaml: string; AStart: Integer; out AItems: TArray<string>): Boolean;

/// AXaml où la liste qui commence à AStart (XamlItemsOf vrai, sinon AXaml inchangé) a pour
/// éléments AItems. Un élément gardé (même texte) garde son écriture et ses attributs
/// (IsSelected, x:Name…) ; un nouveau s'écrit comme les éléments de la liste s'ils ont
/// tous la même balise (<x:String>…</x:String>, <ComboBoxItem Content="…" />…) ; sinon
/// (liste vide ou mélangée), <ComboBoxItem Content="…" /> (ListBoxItem, ListViewItem, GridViewItem) ou
/// <x:String>…</x:String> pour les autres listes
function XamlSetItems(const AXaml: string; AStart: Integer; const AItems: TArray<string>): string;

type
  /// Ressource nommée connue : {StaticResource …} / {ThemeResource …}
  TXamlResourceKey = record
    Key: string;
    ResType: string;   // nom local de l'élément (Style, SolidColorBrush…)
    Target: string;    // TargetType d'un Style, nom local
    Source: string;    // fichier qui la déclare, ou WinUI (thèmes)
  end;

/// Ressources proposées dans {StaticResource …} : celles du fichier (AXaml), celles des
/// dictionnaires du projet (.xaml du dossier de AXamlFile dont la racine est un
/// ResourceDictionary), puis, si AWithTheme, celles des thèmes WinUI
function XamlResourceKeys(const AXaml, AXamlFile: string; AWithTheme: Boolean): TArray<TXamlResourceKey>;

{ Textes partagés par la complétion (aperçu, IDE) et l'inspecteur }

const
  sTxtClosing: TXamlText = (EN: 'closing'; FR: 'fermeture'; DE: 'schließend'; JA: '終了タグ');
  sTxtDesignData: TXamlText = (
    EN: 'sample data (JSON) for the preview';
    FR: 'données d''exemple (JSON) pour l''aperçu';
    DE: 'Beispieldaten (JSON) für die Vorschau';
    JA: 'プレビュー用のサンプル データ (JSON)');
  sTxtDesignValue: TXamlText = (
    EN: '(value in the preview)';
    FR: '(valeur dans l''aperçu)';
    DE: '(Wert in der Vorschau)';
    JA: '(プレビューでの値)');
  sTxtNameHint: TXamlText = (
    EN: 'element name for the code-behind';
    FR: 'nom de l''élément pour le code-behind';
    DE: 'Elementname für den Code-Behind';
    JA: 'コード ビハインド用の要素名');
  sTxtAttached: TXamlText = (EN: '(attached)'; FR: '(attachée)'; DE: '(angefügt)'; JA: '(添付)');
  sTxtNewHandler: TXamlText = (EN: 'new handler'; FR: 'nouveau gestionnaire';
    DE: 'neue Ereignisbehandlung'; JA: '新しいハンドラー');
  sTxtCodeHandler: TXamlText = (EN: 'handler in the code-behind'; FR: 'gestionnaire du code-behind';
    DE: 'Ereignisbehandlung im Code-Behind'; JA: 'コード ビハインドのハンドラー');
  sTxtHandler: TXamlText = (EN: 'handler'; FR: 'gestionnaire'; DE: 'Ereignisbehandlung'; JA: 'ハンドラー');
  sTxtTag: TXamlText = (EN: 'tag'; FR: 'balise'; DE: 'Tag'; JA: 'タグ');
  sTxtDirective: TXamlText = (EN: 'directive'; FR: 'directive'; DE: 'Direktive'; JA: 'ディレクティブ');
  sTxtProperty: TXamlText = (EN: 'property'; FR: 'propriété'; DE: 'Eigenschaft'; JA: 'プロパティ');
  sTxtPropertyElement: TXamlText = (EN: 'property element'; FR: 'élément propriété';
    DE: 'Eigenschaftselement'; JA: 'プロパティ要素');
  sTxtEvent: TXamlText = (EN: 'event'; FR: 'événement'; DE: 'Ereignis'; JA: 'イベント');
  sTxtValue: TXamlText = (EN: 'value'; FR: 'valeur'; DE: 'Wert'; JA: '値');
  sTxtMarkup: TXamlText = (EN: 'markup extension'; FR: 'extension de balisage';
    DE: 'Markuperweiterung'; JA: 'マークアップ拡張');
  sTxtResource: TXamlText = (EN: 'resource'; FR: 'ressource'; DE: 'Ressource'; JA: 'リソース');
  sTxtDesign: TXamlText = (EN: 'design'; FR: 'conception'; DE: 'Entwurf'; JA: 'デザイン');
  sTxtAttribute: TXamlText = (EN: 'attribute'; FR: 'attribut'; DE: 'Attribut'; JA: '属性');
  sTxtAttachedKind: TXamlText = (EN: 'attached'; FR: 'attachée'; DE: 'angefügt'; JA: '添付');
  sTxtConverter: TXamlText = (EN: 'WinUI XAML converter'; FR: 'convertisseur WinUI XAML';
    DE: 'WinUI-XAML-Konverter'; JA: 'WinUI XAML コンバーター');

implementation

uses
  System.StrUtils, System.RegularExpressions, System.Generics.Collections,
  System.Generics.Defaults, System.Character, System.Math, System.IOUtils,
  WinUI.Xaml.Lint, WinUI.Design;

const
  sTplHello: TXamlText = (EN: 'Hello!'; FR: 'Bonjour !'; DE: 'Hallo!'; JA: 'こんにちは!');
  sTplClickMe: TXamlText = (EN: 'Click me'; FR: 'Cliquez-moi'; DE: 'Klick mich'; JA: 'クリックしてください');
  sTplHelloDelphi: TXamlText = (EN: 'Hello from Delphi!'; FR: 'Bonjour depuis Delphi !';
    DE: 'Hallo aus Delphi!'; JA: 'Delphi からこんにちは!');
  sTplParameter: TXamlText = (EN: 'Parameter: '; FR: 'Paramètre : '; DE: 'Parameter: '; JA: 'パラメーター: ');
  sTplUnitComment: TXamlText = (
    EN: '// Code-behind of %0:s.xaml: fields are connected to the elements with the same' + #13#10 +
      '// x:Name, published methods to the handlers of the XAML (Click="btnHello_Click").' + #13#10 +
      '// After naming an element or adding a handler in the XAML:' + #13#10 +
      '// View > Synchronize XAML code.';
    FR: '// Code-behind de %0:s.xaml : les champs sont reliés aux éléments de même' + #13#10 +
      '// x:Name, les méthodes publiées aux gestionnaires du XAML (Click="btnHello_Click").' + #13#10 +
      '// Après avoir nommé un élément ou ajouté un gestionnaire dans le XAML :' + #13#10 +
      '// Voir > Synchroniser le code XAML.';
    DE: '// Code-Behind von %0:s.xaml: Felder werden mit den Elementen gleichen x:Name' + #13#10 +
      '// verbunden, published-Methoden mit den Ereignisbehandlungen des XAML (Click="btnHello_Click").' + #13#10 +
      '// Nach dem Benennen eines Elements oder dem Hinzufügen einer Ereignisbehandlung im XAML:' + #13#10 +
      '// Ansicht > XAML-Code synchronisieren.';
    JA: '// %0:s.xaml のコード ビハインド: フィールドは同じ x:Name の要素に、' + #13#10 +
      '// published メソッドは XAML のハンドラー (Click="btnHello_Click") に接続されます。' + #13#10 +
      '// XAML で要素に名前を付けたりハンドラーを追加したりした後:' + #13#10 +
      '// 表示 > XAML コードの同期。');
  sTplPageComment: TXamlText = (
    EN: '// Page %0:s.xaml and its code-behind. Shown in a Frame:' + #13#10 +
      '// XamlNavigate(AFrame, %1:s, Parameter) or, from another page,' + #13#10 +
      '// Navigate(%1:s, Parameter). The parameter arrives in NavigatedTo.';
    FR: '// Page %0:s.xaml et son code-behind. Affichage dans un Frame :' + #13#10 +
      '// XamlNavigate(UnFrame, %1:s, Parametre) ou, depuis une autre page,' + #13#10 +
      '// Navigate(%1:s, Parametre). Le paramètre arrive dans NavigatedTo.';
    DE: '// Seite %0:s.xaml und ihr Code-Behind. Anzeige in einem Frame:' + #13#10 +
      '// XamlNavigate(AFrame, %1:s, Parameter) oder, von einer anderen Seite aus,' + #13#10 +
      '// Navigate(%1:s, Parameter). Der Parameter kommt in NavigatedTo an.';
    JA: '// ページ %0:s.xaml とそのコード ビハインド。Frame に表示するには:' + #13#10 +
      '// XamlNavigate(AFrame, %1:s, Parameter)、または別のページから' + #13#10 +
      '// Navigate(%1:s, Parameter)。パラメーターは NavigatedTo で受け取ります。');
  sTplProjectComment: TXamlText = (
    EN: '// WinUI XAML application: user interface in XAML, Delphi code-behind.';
    FR: '// Application WinUI XAML : interface en XAML, code-behind Delphi.';
    DE: '// WinUI-XAML-Anwendung: Benutzeroberfläche in XAML, Code-Behind in Delphi.';
    JA: '// WinUI XAML アプリケーション: UI は XAML、コード ビハインドは Delphi。');
  sNoXamlClass: TXamlText = (
    EN: 'No class "= class(TXamlWindow)" or "= class(TXamlPage)" in the code-behind';
    FR: 'Aucune classe « = class(TXamlWindow) » ni « = class(TXamlPage) » dans le code-behind';
    DE: 'Keine Klasse "= class(TXamlWindow)" oder "= class(TXamlPage)" im Code-Behind';
    JA: 'コード ビハインドに "= class(TXamlWindow)" または "= class(TXamlPage)" のクラスがありません');
  sClassEndNotFound: TXamlText = (EN: 'End of class %s not found'; FR: 'Fin de la classe %s introuvable';
    DE: 'Ende der Klasse %s nicht gefunden'; JA: 'クラス %s の終わりが見つかりません');
  sFinalEndNotFound: TXamlText = (EN: 'Final "end." not found'; FR: '« end. » final introuvable';
    DE: 'Abschließendes "end." nicht gefunden'; JA: '最後の "end." が見つかりません');
  sDiagDuplicate: TXamlText = (
    EN: 'x:Name="%s" is already used on line %d: each name must be unique';
    FR: 'x:Name="%s" est déjà employé ligne %d : chaque nom doit être unique';
    DE: 'x:Name="%s" wird bereits in Zeile %d verwendet: jeder Name muss eindeutig sein';
    JA: 'x:Name="%s" は %d 行目で既に使われています: 名前は一意である必要があります');
  sDiagOrphan: TXamlText = (
    EN: 'Code-behind field %0:s has no element x:Name="%0:s": the application will stop at startup. ' +
      'Name an element %0:s, or remove the field (View > Synchronize XAML code).';
    FR: 'Le champ %0:s du code-behind n''a pas d''élément x:Name="%0:s" : l''application s''arrêtera au démarrage. ' +
      'Nommez un élément %0:s, ou retirez le champ (Voir > Synchroniser le code XAML).';
    DE: 'Code-behind-Feld %0:s hat kein Element x:Name="%0:s": die Anwendung bricht beim Start ab. ' +
      'Benennen Sie ein Element %0:s oder entfernen Sie das Feld (Ansicht > XAML-Code synchronisieren).';
    JA: 'コードビハインドのフィールド %0:s に対応する x:Name="%0:s" の要素がありません: アプリケーションは起動時に停止します。' +
      '要素に %0:s と名前を付けるか、フィールドを削除してください (表示 > XAML コードの同期)。');
  sLogField: TXamlText = (EN: 'Field %s: %s (line %d)'; FR: 'Champ %s : %s (ligne %d)';
    DE: 'Feld %s: %s (Zeile %d)'; JA: 'フィールド %s: %s (%d 行目)');
  sLogMethod: TXamlText = (EN: 'Method %s: %s of %s (line %d)'; FR: 'Méthode %s : %s de %s (ligne %d)';
    DE: 'Methode %s: %s von %s (Zeile %d)'; JA: 'メソッド %0:s: %2:s の %1:s (%3:d 行目)');
  sLogUnit: TXamlText = (EN: 'Unit %s'; FR: 'Unité %s'; DE: 'Unit %s'; JA: 'ユニット %s');
  sLogUnitInImpl: TXamlText = (
    EN: 'Unit %s: move it from the implementation uses clause to the interface one';
    FR: 'Unité %s : à déplacer de la clause uses de l''implémentation vers celle de l''interface';
    DE: 'Unit %s: aus der uses-Klausel des implementation-Abschnitts in die des interface-Abschnitts verschieben';
    JA: 'ユニット %s: implementation 部の uses 節から interface 部の uses 節へ移動してください');
  sNotIdentifier: TXamlText = (EN: '"%s" is not a Delphi identifier'; FR: '« %s » n''est pas un identifiant Delphi';
    DE: '"%s" ist kein Delphi-Bezeichner'; JA: '"%s" は Delphi の識別子ではありません');
  sAlreadyInUnit: TXamlText = (EN: '"%s" already exists in the unit'; FR: '« %s » existe déjà dans l''unité';
    DE: '"%s" ist in der Unit bereits vorhanden'; JA: '"%s" はユニットに既に存在します');
  sNoFieldInUnit: TXamlText = (EN: 'no field "%s" in the unit'; FR: 'pas de champ « %s » dans l''unité';
    DE: 'kein Feld "%s" in der Unit'; JA: 'ユニットにフィールド "%s" がありません');

type
  // mêmes champs que WinUI.Xaml.Runtime, IID en texte (pas de WinRT ici)
  TXamlEventInfo = record
    Name: string;
    Iid: string;
    Slot: Integer;
    DelegateIid: string;
    Args: string;
    ArgsUnit: string;
    Owner: string;
  end;

  TXamlTypeInfo = record
    Tag: string;
    Intf: string;
    IntfUnit: string;
    Base: string;
    Element: Boolean;   // instanciable en XAML
  end;

  TXamlPropInfo = record
    Owner: string;
    Name: string;
    PropType: string;
    ReadOnly: Boolean;
  end;

  TXamlAttachedInfo = record
    Owner: string;
    Name: string;
    PropType: string;
  end;

  TXamlEnumInfo = record
    Name: string;
    Values: string;   // séparées par des virgules
  end;

  TXamlResourceInfo = record
    Key: string;
    ResType: string;   // nom local de l'élément : Style, SolidColorBrush, Double…
    Target: string;    // TargetType d'un Style
  end;

{$I WinUI.Xaml.EventTable.inc}
{$I WinUI.Xaml.TypeTable.inc}

const
  /// Types WinUI sans interface dans les en-têtes Delphi de la RTL (absents de la table
  /// générée) : interfaces déclarées à la main dans WinUI.SdkTypes
  XamlExtraTypes: array[0..1] of TXamlTypeInfo = (
    (Tag: 'SplitMenuFlyoutItem'; Intf: 'ISplitMenuFlyoutItem'; IntfUnit: 'WinUI.SdkTypes';
      Base: 'MenuFlyoutItem'; Element: True),
    (Tag: 'SystemBackdropElement'; Intf: 'ISystemBackdropElement'; IntfUnit: 'WinUI.SdkTypes';
      Base: 'FrameworkElement'; Element: True));
{$I WinUI.Xaml.ResourceTable.inc}
{$I WinUI.Xaml.WrapperTable.inc}

const
  CRLF = #13#10;

var
  GTypes: TDictionary<string, Integer>;
  GAllTypes: TArray<TXamlTypeInfo>;

// Table générée et types complémentaires (XamlExtraTypes)
function AllTypes: TArray<TXamlTypeInfo>;
begin
  if GAllTypes = nil then
  begin
    SetLength(GAllTypes, Length(XamlTypeTable) + Length(XamlExtraTypes));
    for var I := 0 to High(XamlTypeTable) do
      GAllTypes[I] := XamlTypeTable[I];
    for var I := 0 to High(XamlExtraTypes) do
      GAllTypes[Length(XamlTypeTable) + I] := XamlExtraTypes[I];
  end;
  Result := GAllTypes;
end;

function TypeIndex(const ATag: string): Integer;
begin
  if GTypes = nil then
  begin
    GTypes := TDictionary<string, Integer>.Create;
    var All := AllTypes;
    for var I := 0 to High(All) do
      GTypes.AddOrSetValue(All[I].Tag, I);
  end;
  if not GTypes.TryGetValue(ATag, Result) then
    Result := -1;
end;

// La balise puis ses classes de base connues, de la plus dérivée à la plus générale
// ('' : aucune)
function TypeChain(const ATag: string): TArray<string>;
begin
  Result := nil;
  var Tag := ATag;
  for var Depth := 1 to 32 do
  begin
    if Tag = '' then
      Break;
    Result := Result + [Tag];
    var I := TypeIndex(Tag);
    if I < 0 then
      Break;
    Tag := AllTypes[I].Base;
  end;
end;

function XamlTypeChain(const ATag: string): TArray<string>;
begin
  Result := TypeChain(ATag);
end;

// Enveloppe TX<Balise> de WinUI.Xaml.Controls pour ATag ?
function IsWrapperTag(const ATag: string): Boolean;
begin
  for var Tag in XamlWrapperTags do
    if Tag = ATag then
      Exit(True);
  Result := False;
end;

function XamlTypeIntf(const ATag: string; out AUnit: string): string;
begin
  var I := TypeIndex(ATag);
  if I < 0 then
  begin
    AUnit := '';
    Exit('IInspectable');
  end;
  Result := AllTypes[I].Intf;
  AUnit := AllTypes[I].IntfUnit;
end;

// Type du champ d'un élément nommé : l'enveloppe TX<Balise> de WinUI.Xaml.Controls
// (propriétés de toute la chaîne d'héritage sans transtypage), sinon l'interface
function XamlFieldType(const ATag: string; out AUnit: string): string;
begin
  // balise du kit : type déclaré par son extension (« Unité.TType »)
  var Kit := XamlKitTagFieldType(ATag);
  if Kit <> '' then
  begin
    var P := Kit.LastIndexOf('.');
    AUnit := Kit.Substring(0, P);
    Exit(Kit.Substring(P + 1));
  end;
  if IsWrapperTag(ATag) then
  begin
    AUnit := 'WinUI.Xaml.Controls';
    Exit('TX' + ATag);
  end;
  Result := XamlTypeIntf(ATag, AUnit);
end;

function XamlHandlerArgs(const ATag, AEvent: string; out AUnit: string): string;
begin
  Result := XamlEventArgs(ATag, AEvent, AUnit);
  for var Pair in XamlArgsWrappers do
    if Pair.StartsWith(Result + '=') then
    begin
      AUnit := 'WinUI.Xaml.Controls';
      Exit(Pair.Substring(Length(Result) + 1));
    end;
end;

function XamlEventArgs(const ATag, AEvent: string; out AUnit: string): string;
begin
  // la balise, puis ses classes de base
  for var Tag in TypeChain(ATag) do
    for var Info in XamlEventTable do
      if (Info.Owner = Tag) and (Info.Name = AEvent) then
      begin
        AUnit := Info.ArgsUnit;
        Exit(Info.Args);
      end;
  // balise inconnue (contrôle tiers) : le type, s'il est le même partout
  Result := '';
  AUnit := '';
  for var Info in XamlEventTable do
    if Info.Name = AEvent then
      if Result = '' then
      begin
        Result := Info.Args;
        AUnit := Info.ArgsUnit;
      end
      else if Result <> Info.Args then
      begin
        // types différents selon le contrôle : le type commun
        Result := '';
        AUnit := '';
        Break;
      end;
  if Result = '' then
    Result := 'IInspectable';
end;

{ Modèles }

const
  // clause uses de l'interface d'un code-behind (fenêtre ou page)
  TplUses =
    'uses' + CRLF +
    '  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes, Winapi.Microsoft.CommonTypes,' + CRLF +
    '  Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.Xaml.Runtime,' + CRLF +
    '  WinUI.Xaml.Controls, WinUI.Dialogs;' + CRLF;

function XamlWindowTemplate(const ABaseName, ATitle: string): string;
begin
  Result :=
    '<Window' + CRLF +
    '    x:Class="' + ABaseName + '"' + CRLF +
    '    xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"' + CRLF +
    '    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"' + CRLF +
    '    Title="' + XamlEncodeValue(ATitle) + '">' + CRLF +
    CRLF +
    '    <Window.SystemBackdrop>' + CRLF +
    '        <MicaBackdrop />' + CRLF +
    '    </Window.SystemBackdrop>' + CRLF +
    CRLF +
    '    <StackPanel Padding="32" Spacing="16">' + CRLF +
    '        <TextBlock x:Name="lblMessage" Text="' + XamlEncodeValue(XT(sTplHello)) +
      '" Style="{StaticResource TitleTextBlockStyle}" />' + CRLF +
    '        <Button x:Name="btnHello" Content="' + XamlEncodeValue(XT(sTplClickMe)) +
      '" Style="{StaticResource AccentButtonStyle}"' + CRLF +
    '                Click="btnHello_Click" />' + CRLF +
    '    </StackPanel>' + CRLF +
    '</Window>' + CRLF;
end;

function XamlUnitTemplate(const ABaseName: string): string;
begin
  var Cls := 'T' + ABaseName;
  Result :=
    'unit ' + ABaseName + ';' + CRLF +
    CRLF +
    Format(XT(sTplUnitComment), [ABaseName]) + CRLF +
    CRLF +
    'interface' + CRLF +
    CRLF +
    TplUses +
    CRLF +
    'type' + CRLF +
    '  ' + Cls + ' = class(TXamlWindow)' + CRLF +
    '  private' + CRLF +
    '    lblMessage: TXTextBlock;' + CRLF +
    '    btnHello: TXButton;' + CRLF +
    '  protected' + CRLF +
    '    procedure Loaded; override;' + CRLF +
    '  published' + CRLF +
    '    procedure btnHello_Click(Sender: IInspectable; E: TXRoutedEventArgs);' + CRLF +
    '  end;' + CRLF +
    CRLF +
    'implementation' + CRLF +
    CRLF +
    XamlResDirective + CRLF +
    CRLF +
    'procedure ' + Cls + '.Loaded;' + CRLF +
    'begin' + CRLF +
    '  SetSize(800, 500);' + CRLF +
    'end;' + CRLF +
    CRLF +
    'procedure ' + Cls + '.btnHello_Click(Sender: IInspectable; E: TXRoutedEventArgs);' + CRLF +
    'begin' + CRLF +
    '  lblMessage.Text := ' + QuotedStr(XT(sTplHelloDelphi)) + ';' + CRLF +
    'end;' + CRLF +
    CRLF +
    'end.' + CRLF;
end;

function XamlResBytes(const AName: string; const AData: TBytes): TBytes;

  procedure Add(var B: TBytes; const AValues: array of Word);
  begin
    var N := Length(B);
    SetLength(B, N + 2 * Length(AValues));
    for var I := 0 to High(AValues) do
    begin
      B[N + 2 * I] := Lo(AValues[I]);
      B[N + 2 * I + 1] := Hi(AValues[I]);
    end;
  end;

  procedure AddDWord(var B: TBytes; AValue: Cardinal);
  begin
    Add(B, [Word(AValue), Word(AValue shr 16)]);
  end;

  procedure Align(var B: TBytes);
  begin
    while Length(B) mod 4 <> 0 do
      B := B + [0];
  end;

begin
  // en-tête vide qui ouvre tout .res Win32 (32 octets)
  Result := nil;
  AddDWord(Result, 0);
  AddDWord(Result, 32);
  Add(Result, [$FFFF, 0, $FFFF, 0]);
  AddDWord(Result, 0);
  Add(Result, [0, 0]);
  AddDWord(Result, 0);
  AddDWord(Result, 0);
  // en-tête de la ressource : type RCDATA (10), nom en UTF-16 terminé par zéro
  var Head: TBytes := nil;
  Add(Head, [$FFFF, 10]);
  for var C in AName.ToUpperInvariant do
    Add(Head, [Ord(C)]);
  Add(Head, [0]);
  Align(Head);
  AddDWord(Head, 0);        // DataVersion
  Add(Head, [$0030, 0]);    // MemoryFlags (MOVEABLE | PURE), LanguageId neutre
  AddDWord(Head, 0);        // Version
  AddDWord(Head, 0);        // Characteristics
  AddDWord(Result, Length(AData));
  AddDWord(Result, 8 + Length(Head));
  Result := Result + Head + AData;
  Align(Result);
end;

function XamlWriteRes(const AXamlFile, AOutDir: string): Boolean;
begin
  var Name := TPath.GetFileNameWithoutExtension(AXamlFile);
  var Res := TPath.Combine(AOutDir, Name + XamlResExt);
  var Bytes := XamlResBytes(Name, TFile.ReadAllBytes(AXamlFile));
  // contenu comparé, pas les dates (un changement de branche peut rendre un .xaml plus ancien)
  var Old: TBytes := nil;
  if TFile.Exists(Res) then
    Old := TFile.ReadAllBytes(Res);
  Result := (Length(Old) <> Length(Bytes)) or not CompareMem(@Old[0], @Bytes[0], Length(Bytes));
  if not Result then
    Exit;
  TDirectory.CreateDirectory(AOutDir);
  TFile.WriteAllBytes(Res, Bytes);
end;

function XamlPageTemplate(const ABaseName, ATitle: string): string;
begin
  Result :=
    '<Page' + CRLF +
    '    x:Class="' + ABaseName + '"' + CRLF +
    '    xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"' + CRLF +
    '    xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">' + CRLF +
    CRLF +
    '    <StackPanel Padding="36,24" Spacing="12">' + CRLF +
    '        <TextBlock Text="' + XamlEncodeValue(ATitle) + '" Style="{StaticResource TitleTextBlockStyle}" />' + CRLF +
    '        <TextBlock x:Name="lblInfo" />' + CRLF +
    '    </StackPanel>' + CRLF +
    '</Page>' + CRLF;
end;

function XamlPageUnitTemplate(const ABaseName: string): string;
begin
  var Cls := 'T' + ABaseName;
  Result :=
    'unit ' + ABaseName + ';' + CRLF +
    CRLF +
    Format(XT(sTplPageComment), [ABaseName, Cls]) + CRLF +
    CRLF +
    'interface' + CRLF +
    CRLF +
    TplUses +
    CRLF +
    'type' + CRLF +
    '  ' + Cls + ' = class(TXamlPage)' + CRLF +
    '  private' + CRLF +
    '    lblInfo: TXTextBlock;' + CRLF +
    '  protected' + CRLF +
    '    procedure NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode); override;' + CRLF +
    '  end;' + CRLF +
    CRLF +
    'implementation' + CRLF +
    CRLF +
    XamlResDirective + CRLF +
    CRLF +
    'procedure ' + Cls + '.NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode);' + CRLF +
    'begin' + CRLF +
    '  if AParameter <> nil then' + CRLF +
    '    lblInfo.Text := ' + QuotedStr(XT(sTplParameter)) + ' + WUIUnboxString(AParameter);' + CRLF +
    'end;' + CRLF +
    CRLF +
    'initialization' + CRLF +
    '  XamlRegisterPage(' + Cls + ');' + CRLF +
    'end.' + CRLF;
end;

function XamlProjectTemplate(const AProgram, ABaseName: string): string;
begin
  Result :=
    'program ' + AProgram + ';' + CRLF +
    CRLF +
    XT(sTplProjectComment) + CRLF +
    CRLF +
    'uses' + CRLF +
    '  WinUI.Xaml.Runtime;' + CRLF +
    CRLF +
    '{$R *.res}' + CRLF +
    CRLF +
    'begin' + CRLF +
    '  TXamlApplication.Run(T' + ABaseName + ');' + CRLF +
    'end.' + CRLF;
end;

{ Synchronisation }

// Position (1-based) du début de la ligne qui suit APos
function NextLine(const S: string; APos: Integer): Integer;
begin
  Result := APos;
  while (Result <= Length(S)) and (S[Result] <> #10) do
    Inc(Result);
  Inc(Result);
end;

// Classe du code-behind (x:Class, Nom ou TNom, sinon la première classe TXamlWindow ou
// TXamlPage) : nom, début (ligne après l'en-tête) et fin (ligne du « end; ») du corps
procedure FindXamlClass(const APas: string; const APrepared: TXamlPrepared; out ACls: string;
  out ABodyStart, ABodyEnd: Integer);

  function FindClass(const AName: string): TMatch;
  begin
    Result := TRegEx.Match(APas, '\b(' + AName + ')\s*=\s*class\s*\(\s*TXaml(?:Window|Page)\s*\)', [roIgnoreCase]);
  end;

var
  ClassMatch, EndMatch: TMatch;
begin
  ClassMatch := Default(TMatch);
  if APrepared.ClassName <> '' then
  begin
    var Short := APrepared.ClassName.Substring(APrepared.ClassName.LastIndexOf('.') + 1);
    ClassMatch := FindClass(TRegEx.Escape(Short));
    if not ClassMatch.Success then
      ClassMatch := FindClass(TRegEx.Escape('T' + Short));
  end;
  if not ClassMatch.Success then
    ClassMatch := FindClass('[A-Za-z_]\w*');
  if not ClassMatch.Success then
    raise EXamlCodeGen.Create(XT(sNoXamlClass));
  ACls := ClassMatch.Groups[1].Value;
  ABodyStart := NextLine(APas, ClassMatch.Index);
  EndMatch := TRegEx.Create('^[ \t]*end[ \t]*;', [roMultiLine, roIgnoreCase]).Match(APas, ABodyStart);
  if not EndMatch.Success then
    raise EXamlCodeGen.CreateFmt(XT(sClassEndNotFound), [ACls]);
  ABodyEnd := XamlLineBegin(APas, EndMatch.Index);
end;

function XamlCodeClass(const APas, AXaml: string; out AName: string;
  out ABodyStart, ABodyEnd: Integer): Boolean;
begin
  try
    FindXamlClass(APas, PrepareXaml(AXaml), AName, ABodyStart, ABodyEnd);
    Result := True;
  except
    Result := False;   // pas de classe TXamlWindow / TXamlPage, ou XAML illisible
  end;
end;

function SyncInserts(
const APas, AXaml: string; ALog: TStrings): TArray<TXamlCodeInsert>;
var
  Prepared: TXamlPrepared;
  Declared, Units: TStringList;
  Fields, Decls, Stubs: string;
  Inserts: TList<TXamlCodeInsert>;

  procedure Log(const AText: string);
  begin
    if ALog <> nil then
      ALog.Add(AText);
  end;

  procedure Insert(APos: Integer; const AText: string);
  var
    I: TXamlCodeInsert;
  begin
    I.Pos := APos;
    I.Text := AText;
    Inserts.Add(I);
  end;

  procedure NeedUnit(const AUnit: string);
  begin
    if (AUnit <> '') and (Units.IndexOf(AUnit) < 0) then
      Units.Add(AUnit);
  end;

begin
  Prepared := PrepareXaml(AXaml);
  var Cls: string;
  var BodyStart, BodyEnd: Integer;
  FindXamlClass(APas, Prepared, Cls, BodyStart, BodyEnd);
  var Body := Copy(APas, BodyStart, BodyEnd - BodyStart);
  // fins de ligne de l'unité (CRLF ou LF) : rien de mélangé
  var CRLF := XamlEolOf(APas);

  Declared := TStringList.Create;
  Units := TStringList.Create;
  Inserts := TList<TXamlCodeInsert>.Create;
  try
    Declared.CaseSensitive := False;
    Declared.Sorted := True;
    Declared.Duplicates := dupIgnore;
    Units.CaseSensitive := False;
    // identifiants déjà déclarés : champs (a, b: T;) et méthodes
    for var M in TRegEx.Matches(Body, '^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:', [roMultiLine]) do
      for var N in M.Groups[1].Value.Split([',']) do
        Declared.Add(N.Trim);
    for var M in TRegEx.Matches(Body, '\b(?:procedure|function)\s+([A-Za-z_]\w*)', [roIgnoreCase]) do
      Declared.Add(M.Groups[1].Value);

    // --- champs des éléments nommés
    Fields := '';
    for var N in Prepared.Names do
    begin
      if (N.IsRoot and (Prepared.RootKind = xrkWindow)) or N.Name.StartsWith('__xk') or
        (Declared.IndexOf(N.Name) >= 0) then
        Continue;
      var U: string;
      var Intf := XamlFieldType(N.ElementType, U);
      NeedUnit(U);
      Declared.Add(N.Name);
      Fields := Fields + '    ' + N.Name + ': ' + Intf + ';' + CRLF;
      Log(Format(XT(sLogField), [N.Name, Intf, N.Line]));
    end;

    // --- méthodes des gestionnaires
    Decls := '';
    Stubs := '';
    for var Ev in Prepared.Events do
    begin
      if Declared.IndexOf(Ev.Handler) >= 0 then
        Continue;
      var U: string;
      Declared.Add(Ev.Handler);
      // corps existant (seule la déclaration manquait) : ses paramètres, tels qu'écrits
      var Existing := TRegEx.Match(APas, '\bprocedure\s+' + Cls + '\s*\.\s*' + Ev.Handler +
        '\b\s*(\([^)]*\))?\s*;', [roIgnoreCase]);
      var Params: string;
      if Existing.Success then
      begin
        Params := '';
        if (Existing.Groups.Count > 1) and Existing.Groups[1].Success then
          Params := Existing.Groups[1].Value;
      end
      else
      begin
        var Args := XamlHandlerArgs(Ev.ElementType, Ev.EventName, U);
        NeedUnit(U);
        Params := '(Sender: IInspectable; E: ' + Args + ')';
      end;
      Decls := Decls + '    procedure ' + Ev.Handler + Params + ';' + CRLF;
      // corps vide, sauf s'il existe déjà
      if not Existing.Success then
        Stubs := Stubs + 'procedure ' + Cls + '.' + Ev.Handler + Params + ';' + CRLF +
          'begin' + CRLF + CRLF + 'end;' + CRLF + CRLF;
      Log(Format(XT(sLogMethod), [Ev.Handler, Ev.EventName, Ev.ElementType, Ev.Line]));
    end;

    // --- unités des éléments du kit employés (balises, nommées ou non, et propriétés
    // attachées) : sans elles, l'application s'arrête au chargement (élément inconnu)
    for var K in Prepared.Kit do
      NeedUnit(XamlKitUnit(K.Kind));

    if (Fields = '') and (Decls = '') and (Units.Count = 0) then
      Exit(nil);

    // --- champs : en tête de la section private (sinon nouvelle section)
    if Fields <> '' then
    begin
      var PM := TRegEx.Match(Body, '^[ \t]*private[ \t]*\r?$', [roMultiLine, roIgnoreCase]);
      if PM.Success then
        Insert(NextLine(APas, BodyStart + PM.Index - 1), Fields)
      else
        Insert(BodyStart, '  private' + CRLF + Fields);
    end;

    // --- déclarations : fin de la classe, dans une section published
    if Decls <> '' then
    begin
      var Last := '';
      for var M in TRegEx.Matches(Body, '^[ \t]*((?:strict[ \t]+)?(?:private|protected|public|published))\b',
        [roMultiLine, roIgnoreCase]) do
        Last := M.Groups[1].Value.ToLower;
      if Last <> 'published' then
        Decls := '  published' + CRLF + Decls;
      Insert(BodyEnd, Decls);
    end;

    // corps vides à la fin de l'implémentation : avant initialization / finalization
    // (une page s'y enregistre), sinon avant le « end. » final
    if Stubs <> '' then
    begin
      var Ends := TRegEx.Matches(APas, '^end\.', [roMultiLine, roIgnoreCase]);
      if Ends.Count = 0 then
        raise EXamlCodeGen.Create(XT(sFinalEndNotFound));
      var At := Ends[Ends.Count - 1].Index;
      var Impl := TRegEx.Match(APas, '^[ \t]*implementation\b', [roMultiLine, roIgnoreCase]);
      if Impl.Success then
      begin
        var Init := TRegEx.Create('^[ \t]*(?:initialization|finalization)\b', [roMultiLine, roIgnoreCase]).Match(APas, Impl.Index);
        if Init.Success and (Init.Index < At) then
          At := Init.Index;
      end;
      Insert(At, Stubs);
    end;

    // --- unités manquantes dans la clause uses de l'interface (avant implementation)
    if Units.Count > 0 then
    begin
      var IM := TRegEx.Match(APas, '^[ \t]*interface\b', [roMultiLine, roIgnoreCase]);
      var ImplM := TRegEx.Match(APas, '^[ \t]*implementation\b', [roMultiLine, roIgnoreCase]);
      var UsesRE := TRegEx.Create('\buses\b([^;]*);', [roIgnoreCase]);
      var UM := UsesRE.Match(APas, IM.Index + Ord(not IM.Success));
      if UM.Success and ImplM.Success and (UM.Index > ImplM.Index) then
        UM := Default(TMatch);
      // unités de la clause uses de l'implémentation : les y ajouter aussi les redéclarerait
      var ImplUnits := TStringList.Create;
      var Existing := TStringList.Create;
      try
        ImplUnits.CaseSensitive := False;
        Existing.CaseSensitive := False;
        if ImplM.Success then
        begin
          var IU := UsesRE.Match(APas, ImplM.Index);
          if IU.Success then
            for var Part in IU.Groups[1].Value.Split([',']) do
              ImplUnits.Add(TRegEx.Replace(Part, '\s+in\s+''[^'']*''|\{[^}]*\}|//[^\n]*', '').Trim);
        end;
        if UM.Success then
          for var Part in UM.Groups[1].Value.Split([',']) do
            Existing.Add(TRegEx.Replace(Part, '\s+in\s+''[^'']*''|\{[^}]*\}|//[^\n]*', '').Trim);
        var Added := '';
        for var U in Units do
          if Existing.IndexOf(U) >= 0 then
            Continue
          else if ImplUnits.IndexOf(U) >= 0 then
            Log(Format(XT(sLogUnitInImpl), [U]))
          else
          begin
            if Added <> '' then
              Added := Added + ', ';
            Added := Added + U;
            Log(Format(XT(sLogUnit), [U]));
          end;
        if Added <> '' then
          if UM.Success then
            Insert(UM.Index + UM.Length - 1, ', ' + Added)
          else if IM.Success then
            // interface sans clause uses : elle est créée
            Insert(NextLine(APas, IM.Index), CRLF + 'uses' + CRLF + '  ' + Added + ';' + CRLF);
      finally
        Existing.Free;
        ImplUnits.Free;
      end;
    end;

    Inserts.Sort(TComparer<TXamlCodeInsert>.Construct(
      function(const A, B: TXamlCodeInsert): Integer
      begin
        Result := A.Pos - B.Pos;
      end));
    Result := Inserts.ToArray;
  finally
    Inserts.Free;
    Units.Free;
    Declared.Free;
  end;
end;

function SyncCode(const APas, AXaml: string; ALog: TStrings): string;
begin
  var Inserts := SyncInserts(APas, AXaml, ALog);
  Result := APas;
  // de la fin vers le début : les positions restent valables
  for var I := High(Inserts) downto 0 do
    System.Insert(Inserts[I].Text, Result, Inserts[I].Pos);
end;

// Convention Delphi : FNom = champ privé du code, pas un élément du XAML
function IsPrivateFieldName(const AName: string): Boolean;
begin
  Result := (Length(AName) > 1) and (AName[1] = 'F') and CharInSet(AName[2], ['A'..'Z']);
end;

function OrphanFields(const APas, AXaml: string): TArray<string>;
var
  Prepared: TXamlPrepared;
  Cls: string;
  BodyStart, BodyEnd: Integer;
begin
  Result := nil;
  Prepared := PrepareXaml(AXaml);
  FindXamlClass(APas, Prepared, Cls, BodyStart, BodyEnd);
  var Body := Copy(APas, BodyStart, BodyEnd - BodyStart);
  // paramètres des méthodes (même sur plusieurs lignes) : pas des champs
  Body := TRegEx.Replace(Body, '\([^()]*\)', '()', [roSingleLine]);
  var Names := TStringList.Create;
  var Intfs := TStringList.Create;
  try
    Names.CaseSensitive := False;
    Names.Sorted := True;
    Names.Duplicates := dupIgnore;
    for var N in Prepared.Names do
      Names.Add(N.Name);
    Intfs.CaseSensitive := False;
    Intfs.Sorted := True;
    Intfs.Duplicates := dupIgnore;
    Intfs.Add('IInspectable');
    for var T in AllTypes do
      Intfs.Add(T.Intf);
    for var Tag in XamlWrapperTags do
      Intfs.Add('TX' + Tag);
    // champs « a, b: T; » (type éventuellement qualifié par son unité)
    for var M in TRegEx.Matches(Body, '^\s*([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)\s*:\s*([A-Za-z_][\w.]*)\s*;',
      [roMultiLine]) do
    begin
      var FieldType := M.Groups[2].Value;
      FieldType := FieldType.Substring(FieldType.LastIndexOf('.') + 1);
      if Intfs.IndexOf(FieldType) < 0 then
        Continue;
      for var Part in M.Groups[1].Value.Split([',']) do
      begin
        var N := Part.Trim;
        if not IsPrivateFieldName(N) and (Names.IndexOf(N) < 0) then
          Result := Result + [N];
      end;
    end;
  finally
    Intfs.Free;
    Names.Free;
  end;
end;

{ Diagnostics et nettoyage }

function XamlDiagnostics(const AXaml, APas: string): TArray<TXamlDiagnostic>;
var
  D: TXamlDiagnostic;
begin
  Result := nil;
  for var C in XamlNameClashes(AXaml) do
  begin
    D.Line := C.Line;
    D.Col := C.Col;
    D.EndCol := C.Col + C.Len;
    D.IsError := True;
    D.Code := 'WUI101';
    D.Message := Format(XT(sDiagDuplicate), [C.Name, C.FirstLine]);
    Result := Result + [D];
  end;
  if APas = '' then
    Exit;
  var Orphans: TArray<string>;
  try
    Orphans := OrphanFields(APas, AXaml);
  except
    on EXamlCodeGen do
      Exit;   // pas de classe reconnaissable : rien à dire
  end;
  if Orphans = nil then
    Exit;
  // sur la balise racine (le champ n'a pas d'endroit à lui dans le XAML) : son nom,
  // ou x:Class s'il est présent
  var Tags := XamlTokenize(AXaml);
  var Root := -1;
  for var I := 0 to High(Tags) do
    if not Tags[I].Closing then
    begin
      Root := I;
      Break;
    end;
  var Start := 1;
  var Len := 0;
  if Root >= 0 then
  begin
    Start := Tags[Root].Start + 1;
    Len := Length(Tags[Root].Name);
    for var A in Tags[Root].Attrs do
      if A.Name = 'x:Class' then
      begin
        Start := A.Pos;
        Len := A.Len;
      end;
  end;
  var LineStart := XamlLineBegin(AXaml, Start);
  var Line := 1;
  for var K := 1 to LineStart - 1 do
    if AXaml[K] = #10 then
      Inc(Line);
  for var N in Orphans do
  begin
    D.Line := Line;
    D.Col := Start - LineStart + 1;
    D.EndCol := D.Col + Len;
    D.IsError := False;
    D.Code := 'WUI201';
    D.Message := Format(XT(sDiagOrphan), [N]);
    Result := Result + [D];
  end;
end;

function XamlDiagnostics(const AXaml, APas, AXamlFile: string;
  const ASources: TArray<string>): TArray<TXamlDiagnostic>;
begin
  Result := XamlDiagnostics(AXaml, APas) + XamlLint(AXaml, APas, AXamlFile, ASources);
end;

function XamlFieldUsed(const APas, AName: string): Boolean;
begin
  // commentaires ({ }, (* *), //) et chaînes retirés : un nom cité n'est pas un emploi
  var Code := TRegEx.Replace(APas, '\{[^}]*\}|\(\*.*?\*\)|//[^\n]*|''[^''\n]*''', ' ', [roSingleLine]);
  Result := TRegEx.Matches(Code, '(?<![\w&])' + TRegEx.Escape(AName) + '\b', [roIgnoreCase]).Count > 1;
end;

function XamlRemoveFields(const APas, AXaml: string; const ANames: TArray<string>): TArray<TXamlTextEdit>;
var
  Cls: string;
  BodyStart, BodyEnd: Integer;
  E: TXamlTextEdit;
begin
  Result := nil;
  if ANames = nil then
    Exit;
  FindXamlClass(APas, PrepareXaml(AXaml), Cls, BodyStart, BodyEnd);
  var Body := Copy(APas, BodyStart, BodyEnd - BodyStart);
  var Gone := TStringList.Create;
  try
    Gone.CaseSensitive := False;
    Gone.AddStrings(ANames);
    // ligne de déclaration de champs : « a, b: T; », commentaire // éventuel
    for var M in TRegEx.Matches(Body,
      '^([ \t]*)([A-Za-z_]\w*(?:\s*,\s*[A-Za-z_]\w*)*)(\s*:\s*[A-Za-z_][\w.]*\s*;)[ \t]*(?://[^\r\n]*)?(\r?\n|$)',
      [roMultiLine]) do
    begin
      var Kept: TArray<string> := nil;
      var Removed := False;
      for var Part in M.Groups[2].Value.Split([',']) do
        if Gone.IndexOf(Part.Trim) >= 0 then
          Removed := True
        else
          Kept := Kept + [Part.Trim];
      if not Removed then
        Continue;
      if Kept = nil then
      begin
        // ligne entière, fin de ligne comprise
        E.Pos := BodyStart + M.Index - 1;
        E.Len := M.Length;
        E.Text := '';
      end
      else
      begin
        // liste réduite aux noms gardés
        E.Pos := BodyStart + M.Groups[2].Index - 1;
        E.Len := M.Groups[2].Length;
        E.Text := string.Join(', ', Kept);
      end;
      Result := Result + [E];
    end;
  finally
    Gone.Free;
  end;
end;

{ Complétion }

// Pile des éléments ouverts dans AText (balises telles qu'écrites). Analyseur commun
// (XamlTokenize) : commentaires, CDATA et instructions de traitement ignorés, « > » permis
// dans une valeur, guillemets simples ou doubles
function OpenElements(const AText: string): TArray<string>;
begin
  Result := nil;
  for var T in XamlTokenize(AText) do
    if T.Closing then
    begin
      // fermeture : dépile jusqu'à l'élément de même nom
      for var I := High(Result) downto 0 do
        if Result[I] = T.Name then
        begin
          SetLength(Result, I);
          Break;
        end;
    end
    else if not T.SelfClosing then
      Result := Result + [T.Name];
end;

function XamlCompletionAt(const ABefore, AAfter: string): TXamlCompletion;
begin
  Result := Default(TXamlCompletion);
  // dans une balise : dernier « < » après le dernier « > »
  var LT := ABefore.LastIndexOf('<');
  if (LT < 0) or (ABefore.LastIndexOf('>') > LT) then
    Exit;
  var T := ABefore.Substring(LT + 1);
  // élément parent : le plus proche des éléments ouverts qui n'est pas un élément propriété
  var Open := OpenElements(ABefore.Substring(0, LT));
  for var I := High(Open) downto 0 do
    if not Open[I].Contains('.') then
    begin
      Result.ParentTag := XamlLocalName(Open[I]);
      Break;
    end;
  // rien de tapé après « < » : TRegEx ne trouve rien dans une chaîne vide
  if T = '' then
  begin
    Result.Kind := xckTag;
    Exit;
  end;
  // nom de balise en cours : « <Gr », « <Grid.Ro », « </Gr »
  var NT := TRegEx.Match(T, '^(/?)([A-Za-z_][\w:.]*)?$');
  if NT.Success then
  begin
    if NT.Groups.Count > 2 then
      Result.Prefix := NT.Groups[2].Value;
    if NT.Groups[1].Value = '/' then
    begin
      Result.Kind := xckCloseTag;
      if Length(Open) > 0 then
        Result.CloseTag := Open[High(Open)];
    end
    else
      Result.Kind := xckTag;
    Exit;
  end;
  // nom de balise complet suivi d'un blanc (pas <!, <?, ni élément propriété Window.X)
  var TM := TRegEx.Match(T, '^([A-Za-z_][\w:]*)\s');
  if not TM.Success then
    Exit;
  Result.Tag := XamlLocalName(TM.Groups[1].Value);
  // texte complet de la balise, pour x:Name et les attributs présents
  var Rest := AAfter;
  var P := Rest.IndexOfAny(['>', '<']);
  if P >= 0 then
    Rest := Rest.Substring(0, P);
  var Whole := T + Rest;
  var NM := TRegEx.Match(Whole, '\s(?:x:)?Name\s*=\s*(["''])(.*?)\1');
  if NM.Success then
    Result.ElementName := NM.Groups[2].Value;
  for var A in TRegEx.Matches(Whole, '\s([\w.:]+)\s*=') do
    Result.Attributes := Result.Attributes + [A.Groups[1].Value];

  if Odd(Length(T) - Length(T.Replace('"', ''))) then
  begin
    // dans une valeur : celle d'un attribut d'événement ?
    var VM := TRegEx.Match(T, '([\w.:]+)\s*=\s*"([^"]*)$');
    if VM.Success then
    begin
      if IsXamlEventName(VM.Groups[1].Value) then
      begin
        Result.Kind := xckHandler;
        Result.EventName := VM.Groups[1].Value;
      end
      else
      begin
        Result.Kind := xckValue;
        Result.PropertyName := VM.Groups[1].Value;
      end;
      Result.Prefix := VM.Groups[2].Value;
      if Result.Kind = xckValue then
      begin
        // extension de balisage ouverte (dernière « { » non refermée) : son nom en
        // cours, ou la clé d'une ressource
        var V := Result.Prefix;
        var Brace := V.LastIndexOf('{');
        if (Brace >= 0) and (V.IndexOf('}', Brace) < 0) then
        begin
          var M := V.Substring(Brace);
          Result.Nested := V.Substring(0, Brace).Trim <> '';
          var EM := TRegEx.Match(M, '^\{\s*([\w:]*)$');
          var RM := TRegEx.Match(M, '^\{\s*(StaticResource|ThemeResource)\s+(?:ResourceKey\s*=\s*)?([\w.]*)$');
          // groupe vide en fin de motif : absent de Groups, d'où les Count
          if EM.Success then
          begin
            Result.Markup := '{';
            Result.Prefix := '';
            if EM.Groups.Count > 1 then
              Result.Prefix := EM.Groups[1].Value;
          end
          else if RM.Success then
          begin
            Result.Markup := RM.Groups[1].Value;
            Result.Prefix := '';
            if RM.Groups.Count > 2 then
              Result.Prefix := RM.Groups[2].Value;
          end;
        end;
      end;
    end;
    Exit;
  end;
  // nom d'attribut en cours (ou rien) après un blanc
  var AM := TRegEx.Match(T, '\s([A-Za-z_][\w.:]*)?$');
  if not AM.Success then
    Exit;
  Result.Kind := xckAttribute;
  if AM.Groups.Count > 1 then
    Result.Prefix := AM.Groups[1].Value;
end;

function XamlEventsOf(const ATag: string): TArray<TXamlEventSummary>;
var
  Seen: TStringList;

  procedure Add(const AInfo: TXamlEventInfo);
  var
    S: TXamlEventSummary;
  begin
    if Seen.IndexOf(AInfo.Name) >= 0 then
      Exit;
    Seen.Add(AInfo.Name);
    S.Name := AInfo.Name;
    S.Args := AInfo.Args;
    S.Owner := AInfo.Owner;
    Result := Result + [S];
  end;

begin
  Result := nil;
  Seen := TStringList.Create;
  try
    Seen.Sorted := True;
    Seen.CaseSensitive := True;
    if TypeIndex(ATag) < 0 then
      // balise inconnue (contrôle tiers) : tous les événements
      for var Info in XamlEventTable do
        Add(Info)
    else
      // la balise puis ses classes de base : l'événement le plus dérivé l'emporte
      for var Tag in TypeChain(ATag) do
        for var Info in XamlEventTable do
          if Info.Owner = Tag then
            Add(Info);
  finally
    Seen.Free;
  end;
  TArray.Sort<TXamlEventSummary>(Result, TComparer<TXamlEventSummary>.Construct(
    function(const A, B: TXamlEventSummary): Integer
    begin
      Result := CompareText(A.Name, B.Name);
    end));
end;

function XamlPropertiesOf(const ATag: string; AIncludeReadOnly: Boolean): TArray<TXamlPropertySummary>;
var
  Seen: TStringList;
  S: TXamlPropertySummary;
begin
  Result := nil;
  if TypeIndex(ATag) < 0 then
    Exit;
  Seen := TStringList.Create;
  try
    Seen.Sorted := True;
    Seen.CaseSensitive := True;
    for var Tag in TypeChain(ATag) do
      for var P in XamlPropTable do
        if (P.Owner = Tag) and (AIncludeReadOnly or not P.ReadOnly) and (Seen.IndexOf(P.Name) < 0) then
        begin
          Seen.Add(P.Name);
          S.Name := P.Name;
          S.PropType := P.PropType;
          S.Owner := P.Owner;
          Result := Result + [S];
        end;
  finally
    Seen.Free;
  end;
  TArray.Sort<TXamlPropertySummary>(Result, TComparer<TXamlPropertySummary>.Construct(
    function(const A, B: TXamlPropertySummary): Integer
    begin
      Result := CompareText(A.Name, B.Name);
    end));
end;

function XamlPropertyValues(const ATag, AProperty: string): TArray<string>;
begin
  Result := nil;
  var PropType := '';
  // d:Visibility (valeur de conception) : mêmes valeurs que Visibility
  if AProperty.StartsWith('d:') then
    Exit(XamlPropertyValues(ATag, AProperty.Substring(2)));
  if AProperty.Contains('.') then
  begin
    // propriété attachée : Propriétaire.Nom
    var Dot := AProperty.IndexOf('.');
    for var A in XamlAttachedTable do
      if (A.Owner = AProperty.Substring(0, Dot)) and (A.Name = AProperty.Substring(Dot + 1)) then
        PropType := A.PropType;
  end
  else
    for var P in XamlPropertiesOf(ATag) do
      if P.Name = AProperty then
        PropType := P.PropType;
  PropType := PropType.TrimRight(['?']);
  if PropType = 'Boolean' then
  begin
    Result := ['True', 'False'];
    Exit;
  end;
  for var E in XamlEnumTable do
    if E.Name = PropType then
      Exit(E.Values.Split([',']));
end;

function XamlAttachedFor(const AParentTag, AOwner: string): TArray<TXamlPropertySummary>;
var
  Owners: TStringList;
  S: TXamlPropertySummary;
begin
  Result := nil;
  Owners := TStringList.Create;
  try
    Owners.CaseSensitive := True;
    // le parent et ses classes de base (Canvas.Left, Grid.Row, RelativePanel.Below…)
    for var Tag in TypeChain(AParentTag) do
      Owners.Add(Tag);
    Owners.Add('ToolTipService');
    Owners.Add('AutomationProperties');
    if (AOwner <> '') and (Owners.IndexOf(AOwner) < 0) then
      Owners.Add(AOwner);
    for var A in XamlAttachedTable do
      if Owners.IndexOf(A.Owner) >= 0 then
      begin
        S.Name := A.Owner + '.' + A.Name;
        S.PropType := A.PropType;
        S.Owner := A.Owner;
        Result := Result + [S];
      end;
  finally
    Owners.Free;
  end;
end;

function XamlElementTags: TArray<string>;
begin
  Result := ['Window'];
  for var T in AllTypes do
    if T.Element then
      Result := Result + [T.Tag];
  TArray.Sort<string>(Result, TStringComparer.Ordinal);
end;

function XamlHandlerName(const AElementName, ATag, AEvent, AUsed: string): string;
begin
  var Base := IfThen(AElementName <> '', AElementName, ATag) + '_' + AEvent;
  Result := Base;
  var N := 0;
  while TRegEx.IsMatch(AUsed, '\b' + Result + '\b', [roIgnoreCase]) do
  begin
    Inc(N);
    Result := Base + '_' + IntToStr(N);
  end;
end;

{ Inspecteur }

function XamlIsUIElement(const ATag: string): Boolean;
begin
  Result := (XamlLocalName(ATag) = 'Window') or XamlIsKindOf(ATag, 'UIElement');
end;

// APos reculée tant que le caractère qui la précède est un blanc (sans passer AMin)
function SkipBlanksBack(const S: string; APos, AMin: Integer): Integer;
begin
  Result := APos;
  while (Result > AMin) and CharInSet(S[Result - 1], [' ', #9, #13, #10]) do
    Dec(Result);
end;

function XamlTagAttributes(const AXaml: string; AStart: Integer): TArray<TXamlAttribute>;
var
  Tag: TXamlTag;
begin
  Result := nil;
  if XamlParseTag(AXaml, AStart, Tag) and not Tag.Closing then
    Result := Tag.Attrs;
end;

function XamlSetAttribute(const AXaml: string; AStart: Integer; const AName, AValue: string;
  out AEdit: TXamlTextEdit): Boolean;
var
  Tag: TXamlTag;
begin
  Result := False;
  AEdit := Default(TXamlTextEdit);
  if not XamlParseTag(AXaml, AStart, Tag) or Tag.Closing then
    Exit;
  var Encoded := XamlEncodeValue(AValue);
  for var A in Tag.Attrs do
    if A.Name = AName then
    begin
      if AValue = '' then
      begin
        // retrait, avec les blancs qui le précèdent
        var P := SkipBlanksBack(AXaml, A.Pos, AStart);
        AEdit.Pos := P;
        AEdit.Len := A.Pos + A.Len - P;
        AEdit.Text := '';
      end
      else
      begin
        if XamlDecodeValue(A.Value) = AValue then
          Exit;
        AEdit.Pos := A.ValuePos;
        AEdit.Len := Length(A.Value);
        // même délimiteur que l'attribut écrit
        if A.Quote = '''' then
          AEdit.Text := AValue.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('''', '&apos;')
        else
          AEdit.Text := Encoded;
      end;
      Exit(True);
    end;
  if AValue = '' then
    Exit;
  // ajout en fin de balise, après le dernier attribut (avant « /> » ou « > »)
  AEdit.Pos := SkipBlanksBack(AXaml, Tag.AttrEnd, AStart);
  AEdit.Len := 0;
  AEdit.Text := ' ' + AName + '="' + Encoded + '"';
  Result := True;
end;

function XamlDecodeValue(const AValue: string): string;
begin
  if not AValue.Contains('&') then
    Exit(AValue);
  Result := '';
  var Last := 1;
  for var M in TRegEx.Matches(AValue, '&(#x[0-9A-Fa-f]+|#\d+|amp|lt|gt|quot|apos);') do
  begin
    Result := Result + Copy(AValue, Last, M.Index - Last);
    var E := M.Groups[1].Value;
    if E = 'amp' then
      Result := Result + '&'
    else if E = 'lt' then
      Result := Result + '<'
    else if E = 'gt' then
      Result := Result + '>'
    else if E = 'quot' then
      Result := Result + '"'
    else if E = 'apos' then
      Result := Result + ''''
    else
    begin
      // référence numérique : hors plan de base (emoji) en paire de substitution,
      // valeur impossible gardée telle quelle
      var Code: Integer;
      var Ok: Boolean;
      if E.StartsWith('#x') then
        Ok := TryStrToInt('$' + E.Substring(2), Code)
      else
        Ok := TryStrToInt(E.Substring(1), Code);
      if Ok and (Code > 0) and (Code <= $10FFFF) and not ((Code >= $D800) and (Code <= $DFFF)) then
        Result := Result + Char.ConvertFromUtf32(Code)
      else
        Result := Result + M.Value;
    end;
    Last := M.Index + M.Length;
  end;
  Result := Result + Copy(AValue, Last, MaxInt);
end;

function XamlEncodeValue(const AValue: string): string;
begin
  Result := AValue.Replace('&', '&amp;').Replace('<', '&lt;').Replace('>', '&gt;').Replace('"', '&quot;');
end;

function XamlDefaultEvent(const ATag: string): string;
const
  // classe (ou ancêtre) -> événement par défaut, du plus précis au plus général
  Defaults: array[0..21] of array[0..1] of string = (
    ('ToggleSwitch', 'Toggled'), ('TextBox', 'TextChanged'), ('PasswordBox', 'PasswordChanged'),
    ('RichEditBox', 'TextChanged'), ('AutoSuggestBox', 'QuerySubmitted'), ('NumberBox', 'ValueChanged'),
    ('CalendarDatePicker', 'DateChanged'), ('DatePicker', 'SelectedDateChanged'),
    ('TimePicker', 'SelectedTimeChanged'), ('RatingControl', 'ValueChanged'), ('ColorPicker', 'ColorChanged'),
    ('TreeView', 'ItemInvoked'), ('NavigationView', 'SelectionChanged'), ('TabView', 'SelectionChanged'),
    ('BreadcrumbBar', 'ItemClicked'), ('MenuFlyoutItem', 'Click'), ('SplitButton', 'Click'),
    ('ButtonBase', 'Click'), ('Selector', 'SelectionChanged'), ('RangeBase', 'ValueChanged'),
    ('InfoBar', 'Closed'), ('FrameworkElement', 'Loaded'));
begin
  Result := '';
  var Tag := XamlLocalName(ATag);
  if Tag = 'Window' then
    Exit('Activated');
  // chaîne des classes de base : la première qui a un événement par défaut
  for var Chain in TypeChain(Tag) do
    for var K := Low(Defaults) to High(Defaults) do
      if Defaults[K, 0] = Chain then
        Exit(Defaults[K, 1]);
end;

function XamlConverterTags(const AXaml: string): TArray<string>;
begin
  Result := nil;
  var M := TRegEx.Match(AXaml, '\bxmlns:([A-Za-z_][\w.-]*)\s*=\s*"using:WinUI.Xaml"');
  if M.Success then
    for var Name in ['Not', 'BoolToVisibility', 'NullToVisibility', 'Format'] do
      Result := Result + [M.Groups[1].Value + ':' + Name];
end;

{ Glisser-déposer }

function XamlIsKindOf(const ATag, ABase: string): Boolean;
begin
  for var Tag in TypeChain(XamlLocalName(ATag)) do
    if Tag = ABase then
      Exit(True);
  Result := False;
end;

function XamlContainerKind(const ATag: string): TXamlContainerKind;
const
  // un seul contenu (Child ou Content) qui sert de mise en page ; les autres
  // ContentControl (Button…) gardent leur contenu
  Singles: array[0..7] of string = ('Window', 'Page', 'UserControl', 'Border', 'Viewbox', 'ScrollViewer',
    'Expander', 'ContentControl');
begin
  var Tag := XamlLocalName(ATag);
  // panneaux des listes (ItemsPanelTemplate) : remplis par leur liste, pas en XAML
  if Tag.StartsWith('Items') or (Tag = 'VirtualizingStackPanel') or (Tag = 'WrapGrid') or
    (Tag = 'SwapChainPanel') then
    Exit(xcNone);
  if XamlIsKindOf(Tag, 'Panel') then
    Exit(xcPanel);
  for var S in Singles do
    if Tag = S then
      Exit(xcSingle);
  Result := xcNone;
end;

// Index des balises ouvrantes enfants directs de ATags[AIndex] (objets et éléments propriétés)
function ChildTags(const ATags: TArray<TXamlTag>; AIndex: Integer): TArray<Integer>;
begin
  Result := nil;
  for var J := AIndex + 1 to High(ATags) do
  begin
    if (ATags[AIndex].Match >= 0) and (J >= ATags[AIndex].Match) then
      Break;
    if not ATags[J].Closing and (ATags[J].Parent = AIndex) then
      Result := Result + [J];
  end;
end;

// Enfants de l'élément qui commence à AStart ; ACloseStart : « </ » de sa balise
// fermante (0 si auto-fermante ou introuvable), ATagEnd : après sa balise ouvrante
function ScanChildren(const AXaml: string; AStart: Integer; out ACloseStart, ATagEnd: Integer): TArray<TXamlSpan>;
begin
  Result := nil;
  ACloseStart := 0;
  ATagEnd := 0;
  var Tags := XamlTokenize(AXaml);
  var I := XamlTagAt(Tags, AStart);
  if (I < 0) or Tags[I].Closing then
    Exit;
  ATagEnd := Tags[I].Finish;
  if not Tags[I].SelfClosing and (Tags[I].Match >= 0) then
    ACloseStart := Tags[Tags[I].Match].Start;
  // enfants directs : objets (pas éléments propriétés)
  for var J in ChildTags(Tags, I) do
    if not XamlIsPropertyElement(Tags[J].Name) then
    begin
      var Span: TXamlSpan;
      Span.Start := Tags[J].Start;
      Span.Finish := XamlElementEnd(Tags, J);
      Result := Result + [Span];
    end;
end;

function XamlContentChildren(const AXaml: string; AStart: Integer): TArray<TXamlSpan>;
var
  CloseStart, TagEnd: Integer;
begin
  Result := ScanChildren(AXaml, AStart, CloseStart, TagEnd);
end;

// Blancs qui précèdent APos sur sa ligne ; AAlone : rien d'autre avant APos
function IndentAt(const S: string; APos: Integer; out AAlone: Boolean): string;
begin
  var B := XamlLineBegin(S, APos);
  var P := B;
  while (P < APos) and CharInSet(S[P], [' ', #9]) do
    Inc(P);
  AAlone := P = APos;
  Result := Copy(S, B, P - B);
end;

// ASnippet (lignes séparées par #10 ou #13#10) : lignes suivantes précédées de AIndent
function Reindent(const ASnippet, AIndent, AEol: string): string;
begin
  var Lines := ASnippet.Replace(#13#10, #10).Split([#10]);
  Result := '';
  for var I := 0 to High(Lines) do
    if I = 0 then
      Result := Lines[0]
    else if Lines[I].Trim = '' then
      Result := Result + AEol
    else
      Result := Result + AEol + AIndent + Lines[I];
end;

function InsertChildCore(const AXaml: string; AParentStart, AIndex: Integer; const ASnippet: string;
  out ANewStart: Integer): string; forward;

// Élément d'extension (palette) : écrit avec le préfixe wui: ; le document doit déclarer
// l'espace de noms du kit. Déclaré sur la racine s'il ne l'est pas, sinon le préfixe du
// document remplace wui:
function XamlInsertChild(const AXaml: string; AParentStart, AIndex: Integer; const ASnippet: string;
  out ANewStart: Integer): string;
begin
  var Xaml := AXaml;
  var ParentStart := AParentStart;
  var Snippet := ASnippet;
  if TRegEx.IsMatch(Snippet, '(<|</|\s)wui:') then
  begin
    var Tags := XamlTokenize(Xaml);
    var Prefix := '';
    var Root := -1;
    for var I := 0 to High(Tags) do
      if not Tags[I].Closing then
      begin
        if Root < 0 then
          Root := I;
        for var A in Tags[I].Attrs do
          if A.Name.StartsWith('xmlns:') and (A.Value = XAML_KIT_NAMESPACE) then
            Prefix := A.Name.Substring(6);
      end;
    if (Prefix = '') and (Root >= 0) then
    begin
      // xmlns:wui="…" ajouté sur la racine, après son nom de balise
      var Ins := ' xmlns:wui="' + XAML_KIT_NAMESPACE + '"';
      var At := Tags[Root].Start + 1 + Length(Tags[Root].Name);
      Insert(Ins, Xaml, At);
      if At <= ParentStart then
        Inc(ParentStart, Length(Ins));
    end
    else if (Prefix <> '') and (Prefix <> 'wui') then
      Snippet := TRegEx.Replace(Snippet, '(<|</|\s)wui:', '$1' + Prefix + ':');
  end;
  Result := InsertChildCore(Xaml, ParentStart, AIndex, Snippet, ANewStart);
end;

function InsertChildCore(const AXaml: string; AParentStart, AIndex: Integer; const ASnippet: string;
  out ANewStart: Integer): string;
var
  CloseStart, TagEnd: Integer;
  Alone: Boolean;
begin
  Result := '';
  ANewStart := 0;
  var Children := ScanChildren(AXaml, AParentStart, CloseStart, TagEnd);
  if TagEnd = 0 then
    Exit;
  var Eol := XamlEolOf(AXaml);
  var ParentIndent := IndentAt(AXaml, AParentStart, Alone);
  var Unit_ := '    ';
  if ParentIndent.Contains(#9) then
    Unit_ := #9;
  var ChildIndent := ParentIndent + Unit_;
  if Length(Children) > 0 then
  begin
    var I := IndentAt(AXaml, Children[0].Start, Alone);
    if Alone then
      ChildIndent := I;
  end;
  var Snippet := Reindent(ASnippet.Trim, ChildIndent, Eol);
  // balise auto-fermante : ouverte, l'enfant entre les deux balises
  if (CloseStart = 0) and (AXaml[TagEnd - 2] = '/') then
  begin
    // nom lu par l'analyseur commun (la balise vient d'être reconnue par ScanChildren)
    var Parent: TXamlTag;
    XamlParseTag(AXaml, AParentStart, Parent);
    var Head := Copy(AXaml, 1, SkipBlanksBack(AXaml, TagEnd - 2, AParentStart) - 1) + '>' + Eol + ChildIndent;
    ANewStart := Length(Head) + 1;
    Result := Head + Snippet + Eol + ParentIndent + '</' + Parent.Name + '>' + Copy(AXaml, TagEnd, MaxInt);
    Exit;
  end;
  if CloseStart = 0 then
    Exit;
  var At: Integer;
  if (AIndex >= 0) and (AIndex < Length(Children)) then
    At := Children[AIndex].Start
  else
    At := CloseStart;
  IndentAt(AXaml, At, Alone);
  if Alone then
  begin
    // sur sa propre ligne, juste avant celle du voisin (ou de la balise fermante)
    var B := XamlLineBegin(AXaml, At);
    ANewStart := B + Length(ChildIndent);
    Result := Copy(AXaml, 1, B - 1) + ChildIndent + Snippet + Eol + Copy(AXaml, B, MaxInt);
  end
  else if At = CloseStart then
  begin
    // <Grid></Grid> ou dernier enfant sur la ligne de la balise fermante
    var Tail := Eol + ParentIndent;
    var Head := Copy(AXaml, 1, At - 1);
    while (Head <> '') and CharInSet(Head[Length(Head)], [' ', #9]) do
      SetLength(Head, Length(Head) - 1);
    Head := Head + Eol + ChildIndent;
    ANewStart := Length(Head) + 1;
    Result := Head + Snippet + Tail + Copy(AXaml, At, MaxInt);
  end
  else
  begin
    ANewStart := At;
    Result := Copy(AXaml, 1, At - 1) + Snippet + Eol + ChildIndent + Copy(AXaml, At, MaxInt);
  end;
end;

function XamlRemoveElement(const AXaml: string; AStart, AFinish: Integer): string;
var
  Alone: Boolean;
begin
  var B := AStart;
  var E := AFinish;
  IndentAt(AXaml, AStart, Alone);
  if Alone then
  begin
    // seul sur ses lignes : les lignes partent avec lui
    var P := AFinish;
    while (P <= Length(AXaml)) and CharInSet(AXaml[P], [' ', #9]) do
      Inc(P);
    if (P > Length(AXaml)) or CharInSet(AXaml[P], [#13, #10]) then
    begin
      B := XamlLineBegin(AXaml, AStart);
      if (P <= Length(AXaml)) and (AXaml[P] = #13) then
        Inc(P);
      if (P <= Length(AXaml)) and (AXaml[P] = #10) then
        Inc(P);
      E := P;
    end;
  end;
  Result := Copy(AXaml, 1, B - 1) + Copy(AXaml, E, MaxInt);
end;

function XamlMoveElement(const AXaml: string; AStart, AFinish, AParentStart, AIndex: Integer;
  out ANewStart: Integer): string;
begin
  Result := '';
  ANewStart := 0;
  if (AParentStart >= AStart) and (AParentStart < AFinish) then
    Exit;
  // rang compté sans l'élément s'il est déjà dans ce parent, avant la place visée
  var Index := AIndex;
  if Index >= 0 then
  begin
    var Children := XamlContentChildren(AXaml, AParentStart);
    for var I := 0 to High(Children) do
      if (Children[I].Start = AStart) and (I < AIndex) then
        Dec(Index);
  end;
  // texte de l'élément sans l'indentation de sa ligne (XamlInsertChild remet la nouvelle)
  var Snippet := XamlElementSnippet(AXaml, AStart, AFinish);
  var Text := XamlRemoveElement(AXaml, AStart, AFinish);
  var ParentStart := AParentStart;
  if ParentStart > AStart then
    Dec(ParentStart, Length(AXaml) - Length(Text));
  Result := XamlInsertChild(Text, ParentStart, Index, Snippet, ANewStart);
end;

function XamlElementSnippet(const AXaml: string; AStart, AFinish: Integer): string;
var
  Alone: Boolean;
begin
  var Indent := IndentAt(AXaml, AStart, Alone);
  var Lines := Copy(AXaml, AStart, AFinish - AStart).Replace(#13#10, #10).Split([#10]);
  for var I := 1 to High(Lines) do
    if Alone and Lines[I].StartsWith(Indent) then
      Lines[I] := Lines[I].Substring(Length(Indent));
  Result := string.Join(#10, Lines);
end;

function XamlIsElementSnippet(const ASnippet: string): Boolean;
begin
  var S := ASnippet.Trim;
  if (Length(S) < 3) or (S[1] <> '<') or not (S[2].IsLetter or (S[2] = '_')) then
    Exit(False);
  var Tags := XamlTokenize(S);
  Result := (Length(Tags) > 0) and not Tags[0].Closing and not XamlIsPropertyElement(Tags[0].Name) and
    (XamlElementEnd(Tags, 0) = Length(S) + 1);
end;

const
  // x:Name="…" ou Name="…" (pas FontName, ni Grid.Name…)
  NameAttrPattern = '(?<![\w.:])((?:x:)?Name\s*=\s*)(["''])([^"'']*)\2';

function XamlUniqueNames(const AXaml, ASnippet: string): string;
begin
  var Used := TDictionary<string, Boolean>.Create;
  try
    for var M in TRegEx.Matches(AXaml, NameAttrPattern) do
      Used.AddOrSetValue(M.Groups[3].Value.ToLower, True);
    Result := '';
    var Last := 1;
    for var M in TRegEx.Matches(ASnippet, NameAttrPattern) do
    begin
      var Name := M.Groups[3].Value;
      if (Name <> '') and Used.ContainsKey(Name.ToLower) then
      begin
        // btnOk2 -> btnOk3… : radical sans les chiffres de fin
        var Base := Name;
        while (Base <> '') and Base[Length(Base)].IsDigit do
          SetLength(Base, Length(Base) - 1);
        if Base = '' then
          Base := Name;
        var N := 2;
        while Used.ContainsKey((Base + IntToStr(N)).ToLower) do
          Inc(N);
        Name := Base + IntToStr(N);
      end;
      Used.AddOrSetValue(Name.ToLower, True);
      Result := Result + Copy(ASnippet, Last, M.Index - Last) + M.Groups[1].Value + M.Groups[2].Value + Name +
        M.Groups[2].Value;
      Last := M.Index + M.Length;
    end;
    Result := Result + Copy(ASnippet, Last, MaxInt);
  finally
    Used.Free;
  end;
end;

function XamlCanHoldChild(const AXaml: string; AStart: Integer): Boolean;
begin
  var Tag: TXamlTag;
  if not XamlParseTag(AXaml, AStart, Tag) or Tag.Closing then
    Exit(False);
  case XamlContainerKind(Tag.Name) of
    xcPanel:
      Result := True;
    xcSingle:
      begin
        // un seul contenu : seulement s'il est vide (ni Content/Child, ni enfant)
        for var A in XamlTagAttributes(AXaml, AStart) do
          if (A.Name = 'Content') or (A.Name = 'Child') then
            Exit(False);
        Result := Length(XamlContentChildren(AXaml, AStart)) = 0;
      end;
  else
    Result := False;
  end;
end;

function XamlElementCommand(const AXaml: string; const AElements: TArray<TXamlSourceElement>; ASel: Integer;
  ACommand: TXamlElementCommand; const AClipboard: string; out AResult: TXamlCommandResult): Boolean;
var
  NewStart: Integer;
begin
  AResult := Default(TXamlCommandResult);
  Result := False;
  var HasSel := (ASel >= 0) and (ASel <= High(AElements));
  var El: TXamlSourceElement := Default(TXamlSourceElement);
  var Par := -1;
  if HasSel then
  begin
    El := AElements[ASel];
    if El.Parent <= High(AElements) then
      Par := El.Parent;
  end;
  // rang de l'élément parmi les enfants de son conteneur, s'il en accepte plusieurs
  var Rank := -1;
  var Count := 0;
  if (Par >= 0) and (XamlContainerKind(AElements[Par].Tag) = xcPanel) then
  begin
    var Kids := XamlContentChildren(AXaml, AElements[Par].Start);
    Count := Length(Kids);
    for var K := 0 to High(Kids) do
      if Kids[K].Start = El.Start then
        Rank := K;
  end;
  case ACommand of
    xecCopy, xecCut, xecDelete:
      begin
        // pas la racine
        if Par < 0 then
          Exit;
        if ACommand <> xecDelete then
          AResult.Copy := XamlElementSnippet(AXaml, El.Start, El.Finish);
        if ACommand <> xecCopy then
        begin
          AResult.Text := XamlRemoveElement(AXaml, El.Start, El.Finish);
          // le conteneur (avant l'élément, sa position ne change pas)
          AResult.Select := AElements[Par].Start;
        end;
      end;
    xecPaste, xecDuplicate:
      begin
        var Snippet: string;
        if ACommand = xecPaste then
        begin
          if not XamlIsElementSnippet(AClipboard) then
            Exit;
          Snippet := AClipboard.Trim.Replace(#13#10, #10);
        end
        else
        begin
          if Rank < 0 then
            Exit;
          Snippet := XamlElementSnippet(AXaml, El.Start, El.Finish);
        end;
        // dans l'élément s'il peut le recevoir (Coller), sinon juste après lui
        var ParentStart: Integer;
        var Index := -1;
        if not HasSel then
        begin
          if (Length(AElements) = 0) or not XamlCanHoldChild(AXaml, AElements[0].Start) then
            Exit;
          ParentStart := AElements[0].Start;
        end
        else if (ACommand = xecPaste) and XamlCanHoldChild(AXaml, El.Start) then
          ParentStart := El.Start
        else if Rank >= 0 then
        begin
          ParentStart := AElements[Par].Start;
          Index := Rank + 1;
        end
        else
          Exit;
        AResult.Text := XamlInsertChild(AXaml, ParentStart, Index, XamlUniqueNames(AXaml, Snippet), NewStart);
        if AResult.Text = '' then
          Exit;
        AResult.Select := NewStart;
      end;
    xecMoveUp, xecMoveDown:
      begin
        if (Rank < 0) or ((ACommand = xecMoveUp) and (Rank = 0)) or
          ((ACommand = xecMoveDown) and (Rank >= Count - 1)) then
          Exit;
        // rang compté avant le retrait de l'élément (XamlMoveElement)
        var Target := Rank - 1;
        if ACommand = xecMoveDown then
          Target := Rank + 2;
        if Target >= Count then
          Target := -1;
        AResult.Text := XamlMoveElement(AXaml, El.Start, El.Finish, AElements[Par].Start, Target, NewStart);
        if AResult.Text = '' then
          Exit;
        AResult.Select := NewStart;
      end;
    xecSelectParent:
      begin
        if Par < 0 then
          Exit;
        AResult.Select := AElements[Par].Start;
      end;
  end;
  Result := True;
end;

// Nombre de RowDefinition (ADefs = 'RowDefinitions') ou ColumnDefinition de la Grid
// qui commence à AGridStart
function GridDefinitionCount(const ATags: TArray<TXamlTag>; AGridStart: Integer; const ADefs: string): Integer;
begin
  Result := 0;
  var G := XamlTagAt(ATags, AGridStart);
  if G < 0 then
    Exit;
  for var J in ChildTags(ATags, G) do
    if XamlLocalName(ATags[J].Name) = 'Grid.' + ADefs then
      Inc(Result, Length(ChildTags(ATags, J)));
end;

function XamlQuickProperties(const AXaml: string; const AElements: TArray<TXamlSourceElement>;
  ASel: Integer): TArray<TXamlQuickProperty>;
const
  // texte affiché : la première que la balise possède
  TextProps: array[0..5] of string = ('Content', 'Text', 'Header', 'PlaceholderText', 'Title', 'Label');
  // place : alignements, ligne et colonne de la Grid parente
  Aligns: array[0..1] of string = ('HorizontalAlignment', 'VerticalAlignment');
  Dims: array[0..1] of string = ('Row', 'Column');
  // réglages propres aux contrôles (ceux dont les valeurs sont connues : énumérations, booléens)
  Specific: array[0..10] of string = ('Orientation', 'TextWrapping', 'TextAlignment', 'Stretch', 'IsChecked',
    'IsOn', 'SelectionMode', 'IsReadOnly', 'IsEnabled', 'Visibility', 'HorizontalContentAlignment');
var
  Props: TArray<TXamlPropertySummary>;
  Attrs: TArray<TXamlAttribute>;

  function Has(const AName: string): Boolean;
  begin
    for var P in Props do
      if P.Name = AName then
        Exit(True);
    Result := False;
  end;

  procedure Add(const AName: string; const AValues: TArray<string>);
  var
    Q: TXamlQuickProperty;
  begin
    Q.Name := AName;
    Q.Values := AValues;
    Q.Current := '';
    for var A in Attrs do
      if A.Name = AName then
        Q.Current := XamlDecodeValue(A.Value);
    Result := Result + [Q];
  end;

begin
  Result := nil;
  if (ASel < 0) or (ASel > High(AElements)) then
    Exit;
  var El := AElements[ASel];
  var Tag := XamlLocalName(El.Tag);
  Props := XamlPropertiesOf(Tag);
  if Length(Props) = 0 then
    Exit;
  Attrs := XamlTagAttributes(AXaml, El.Start);
  // nom (pas la racine, qui a x:Class) : Name s'il est écrit ainsi, sinon x:Name
  if El.Parent >= 0 then
  begin
    var NameAttr := 'x:Name';
    for var A in Attrs do
      if A.Name = 'Name' then
        NameAttr := 'Name';
    Add(NameAttr, nil);
  end;
  // texte : pas le contenu d'un conteneur, ni un contenu déjà donné en éléments enfants
  for var T in TextProps do
    if Has(T) then
    begin
      if (T <> 'Content') or ((XamlContainerKind(Tag) = xcNone) and (Length(XamlContentChildren(AXaml, El.Start)) = 0)) then
        Add(T, nil);
      Break;
    end;
  // place (pas pour une fenêtre ou une page)
  if (Tag <> 'Window') and (Tag <> 'Page') then
    for var P in Aligns do
      if Has(P) then
        Add(P, XamlPropertyValues(Tag, P));
  if (El.Parent >= 0) and (El.Parent <= High(AElements)) and (XamlLocalName(AElements[El.Parent].Tag) = 'Grid') then
  begin
    var Tags := XamlTokenize(AXaml);
    for var D in Dims do
    begin
      var N := GridDefinitionCount(Tags, AElements[El.Parent].Start, D + 'Definitions');
      if N > 1 then
      begin
        var Values: TArray<string> := nil;
        for var I := 0 to N - 1 do
          Values := Values + [IntToStr(I)];
        Add('Grid.' + D, Values);
      end;
    end;
  end;
  for var S in Specific do
    if Has(S) then
    begin
      var Values := XamlPropertyValues(Tag, S);
      if Length(Values) > 0 then
        Add(S, Values);
    end;
end;

function XamlIsNameProperty(const AProperty: string): Boolean;
begin
  Result := (AProperty = 'x:Name') or (AProperty = 'Name');
end;

function XamlCheckElementName(const AXaml, ANew, ACurrent: string): string;
begin
  Result := '';
  if (ANew = '') or (ANew = ACurrent) then
    Exit;
  // un champ du code-behind porte ce nom : identificateur Delphi (et XAML)
  if not TRegEx.IsMatch(ANew, '^[A-Za-z_][A-Za-z0-9_]*$') then
    Exit(Format(XT(sNameInvalid), [ANew]));
  for var M in TRegEx.Matches(AXaml, NameAttrPattern) do
    if SameText(M.Groups[3].Value, ANew) then
      Exit(Format(XT(sNameTaken), [ANew]));
end;

function XamlSetAttributes(const AXaml: string; AStart: Integer; const ANameValues: array of string): string;
var
  Edit: TXamlTextEdit;
begin
  Result := AXaml;
  var I := 0;
  while I < High(ANameValues) do
  begin
    // chaque modification est dans la balise, après AStart : AStart reste valide
    if XamlSetAttribute(Result, AStart, ANameValues[I], ANameValues[I + 1], Edit) then
      Result := Copy(Result, 1, Edit.Pos - 1) + Edit.Text + Copy(Result, Edit.Pos + Edit.Len, MaxInt);
    Inc(I, 2);
  end;
end;

// --- Ressources : {StaticResource …} / {ThemeResource …}

const
  // ressources de valeur : proposées seulement pour une propriété de leur type
  // (les autres, convertisseurs ou objets du projet, le sont partout)
  ValueResourceTypes: array[0..16] of string = ('Style', 'Color', 'Double', 'String', 'Boolean',
    'Int32', 'Thickness', 'CornerRadius', 'FontWeight', 'FontFamily', 'GridLength', 'DataTemplate',
    'ControlTemplate', 'HorizontalAlignment', 'VerticalAlignment', 'Visibility', 'Storyboard');

// Type WinUI de la propriété AProperty de ATag (attachée : Propriétaire.Nom ; d:Nom :
// celui de Nom), sans Nullable<> ; '' si inconnu
function XamlPropTypeOf(const ATag, AProperty: string): string;
begin
  Result := '';
  var Prop := AProperty;
  if Prop.StartsWith('d:') then
    Prop := Prop.Substring(2);
  if Prop.Contains('.') then
  begin
    var Dot := Prop.IndexOf('.');
    for var A in XamlAttachedTable do
      if (A.Owner = Prop.Substring(0, Dot)) and (A.Name = Prop.Substring(Dot + 1)) then
        Result := A.PropType;
  end
  else
    for var P in XamlPropertiesOf(ATag) do
      if P.Name = Prop then
        Result := P.PropType;
  if Result.StartsWith('Nullable<') and Result.EndsWith('>') then
    Result := Result.Substring(9, Length(Result) - 10);
  Result := Result.TrimRight(['?']);
end;

// La ressource (type AResType, TargetType ATarget) convient-elle à une propriété de
// type APropType de la balise ATag ? Type inconnu ou Object : toutes.
function XamlResourceFits(const AResType, ATarget, APropType, ATag: string): Boolean;
begin
  if (APropType = '') or (APropType = 'Object') then
    Exit(True);
  if APropType = 'Style' then
    // style de la balise ou d'une de ses classes de base (balise inconnue : tous)
    Exit((AResType = 'Style') and ((ATarget = '') or (TypeIndex(ATag) < 0) or XamlIsKindOf(ATag, ATarget)));
  if AResType.EndsWith('Brush') then
    Exit((APropType = 'Brush') or (APropType = AResType));
  if AResType = APropType then
    Exit(True);
  Result := IndexStr(AResType, ValueResourceTypes) < 0;
end;

// Ressources nommées (x:Key) du texte AXaml, ajoutées à AList (clés déjà vues ignorées)
procedure XamlScanResourceKeys(const AXaml, ASource: string; AList: TList<TXamlResourceKey>;
  ASeen: TStringList);
begin
  for var M in TRegEx.Matches(AXaml, '<([\w:.]+)\s([^<>]*?\s)?x:Key\s*=\s*"([^"]*)"([^<>]*)>') do
  begin
    if M.Groups.Count < 4 then
      Continue;
    var K: TXamlResourceKey;
    K.Key := M.Groups[3].Value;
    K.ResType := XamlLocalName(M.Groups[1].Value);
    // clés des dictionnaires de thème (Default, Light…) : pas des ressources
    if (K.Key = '') or (K.ResType = 'ResourceDictionary') or (ASeen.IndexOf(K.Key) >= 0) then
      Continue;
    ASeen.Add(K.Key);
    var Attrs := M.Groups[2].Value;
    if M.Groups.Count > 4 then
      Attrs := Attrs + ' ' + M.Groups[4].Value;
    K.Target := '';
    var TT := TRegEx.Match(' ' + Attrs, '\sTargetType\s*=\s*"([^"]*)"');
    if TT.Success and (TT.Groups.Count > 1) then
      K.Target := XamlLocalName(TT.Groups[1].Value);
    K.Source := ASource;
    AList.Add(K);
  end;
end;

// Ressources proposées dans {StaticResource …} : celles du fichier (AXaml), celles des
// dictionnaires du projet (.xaml du dossier de AXamlFile dont la racine est un
// ResourceDictionary, comme Styles.xaml), puis, si AWithTheme, celles des thèmes WinUI
function XamlResourceKeys(const AXaml, AXamlFile: string; AWithTheme: Boolean): TArray<TXamlResourceKey>;
begin
  var List := TList<TXamlResourceKey>.Create;
  var Seen := TStringList.Create;
  try
    Seen.Sorted := True;
    Seen.CaseSensitive := True;
    XamlScanResourceKeys(AXaml, ExtractFileName(AXamlFile), List, Seen);
    var Dir := ExtractFilePath(AXamlFile);
    if (Dir <> '') and TDirectory.Exists(Dir) then
      for var F in TDirectory.GetFiles(Dir, '*.xaml') do
        if not SameText(F, AXamlFile) then
        try
          var S := XamlReadTextFile(F);
          if TRegEx.IsMatch(S, '^\s*(?:<\?.*?\?>\s*|<!--.*?-->\s*)*<ResourceDictionary\b', [roSingleLine]) then
            XamlScanResourceKeys(S, ExtractFileName(F), List, Seen);
        except
          // fichier illisible : ignoré
        end;
    if AWithTheme then
      for var R in XamlResourceTable do
        if Seen.IndexOf(R.Key) < 0 then
        begin
          var K: TXamlResourceKey;
          K.Key := R.Key;
          K.ResType := R.ResType;
          K.Target := R.Target;
          K.Source := 'WinUI';
          List.Add(K);
        end;
    // rôles de design du kit (WinUI.Design : WUISurfaceCard, WUITextTitle…), fusionnés
    // dans les ressources de l'application
    if AWithTheme then
      XamlScanResourceKeys(WUIDesignDefaultsXaml, 'WinUI for Delphi', List, Seen);
    Result := List.ToArray;
  finally
    Seen.Free;
    List.Free;
  end;
end;

// Nombre de « } » à ajouter après une insertion dans la valeur : accolades ouvertes
// avant le curseur (AValue) que la suite de la valeur (dans AAfter) ne referme pas
function XamlMissingBraces(const AValue, AAfter: string): Integer;
begin
  var Rest := AAfter;
  var P := Rest.IndexOfAny(['"', '<', '>']);
  if P >= 0 then
    Rest := Rest.Substring(0, P);
  var Open := (Length(AValue) - Length(AValue.Replace('{', ''))) - (Length(AValue) - Length(AValue.Replace('}', '')));
  var Closed := (Length(Rest) - Length(Rest.Replace('}', ''))) - (Length(Rest) - Length(Rest.Replace('{', '')));
  Result := Max(0, Open - Closed);
end;

function XamlCompletionItems(const ABefore, AAfter, APas, AXamlFile: string;
  out APrefix: string): TArray<TXamlCompletionItem>;
var
  Items: TList<TXamlCompletionItem>;

  procedure Add(AKind: TXamlItemKind; const AText, ADetail, AInsert: string; ACaretBack: Integer = 0);
  var
    I: TXamlCompletionItem;
  begin
    I.Kind := AKind;
    I.Text := AText;
    I.Detail := ADetail;
    I.Insert := AInsert;
    I.CaretBack := ACaretBack;
    Items.Add(I);
  end;

begin
  Result := nil;
  var C := XamlCompletionAt(ABefore, AAfter);
  APrefix := C.Prefix;
  Items := TList<TXamlCompletionItem>.Create;
  try
    case C.Kind of
      xckTag:
        begin
          var Dot := C.Prefix.IndexOf('.');
          if Dot >= 0 then
          begin
            // « Grid. » : éléments propriétés de cette balise
            var Owner := XamlLocalName(C.Prefix.Substring(0, Dot));
            for var P in XamlPropertiesOf(Owner, True) do
              Add(xikProperty, Owner + '.' + P.Name, P.PropType, Owner + '.' + P.Name);
          end
          else
          begin
            var U: string;
            for var Tag in XamlElementTags do
              Add(xikTag, Tag, XamlTypeIntf(Tag, U), Tag);
            for var Tag in XamlConverterTags(ABefore + AAfter) do
              Add(xikTag, Tag, XT(sTxtConverter), Tag);
            if C.ParentTag <> '' then
              for var P in XamlPropertiesOf(C.ParentTag, True) do
                Add(xikProperty, C.ParentTag + '.' + P.Name, P.PropType, C.ParentTag + '.' + P.Name);
          end;
        end;
      xckCloseTag:
        if C.CloseTag <> '' then
          Add(xikTag, C.CloseTag, XT(sTxtClosing), C.CloseTag + '>');
      xckAttribute:
        begin
          var Present := TStringList.Create;
          try
            Present.CaseSensitive := True;
            Present.AddStrings(C.Attributes);
            if C.Prefix.StartsWith('d:') then
            begin
              // attributs de conception (aperçu seulement)
              if Present.IndexOf('d:DataContext') < 0 then
                Add(xikDirective, 'd:DataContext', XT(sTxtDesignData),
                  'd:DataContext="{d:DesignData Source=' + ChangeFileExt(ExtractFileName(AXamlFile), '.design.json') + '}"');
              for var P in XamlPropertiesOf(C.Tag) do
                if Present.IndexOf('d:' + P.Name) < 0 then
                  Add(xikProperty, 'd:' + P.Name, P.PropType + '  ' + XT(sTxtDesignValue), 'd:' + P.Name + '=""', 1);
            end
            else
            begin
              if (Present.IndexOf('x:Name') < 0) and (Present.IndexOf('Name') < 0) then
                Add(xikDirective, 'x:Name', XT(sTxtNameHint), 'x:Name=""', 1);
              for var P in XamlPropertiesOf(C.Tag) do
                if Present.IndexOf(P.Name) < 0 then
                  Add(xikProperty, P.Name, P.PropType + '  (' + P.Owner + ')', P.Name + '=""', 1);
              for var E in XamlEventsOf(C.Tag) do
                if Present.IndexOf(E.Name) < 0 then
                  Add(xikEvent, E.Name, E.Args + IfThen(E.Owner <> '', '  (' + E.Owner + ')', ''),
                    E.Name + '="' + XamlHandlerName(C.ElementName, C.Tag, E.Name, ABefore + AAfter + APas) + '"');
              var Owner := '';
              if C.Prefix.Contains('.') then
                Owner := C.Prefix.Substring(0, C.Prefix.IndexOf('.'));
              for var A in XamlAttachedFor(C.ParentTag, Owner) do
                if Present.IndexOf(A.Name) < 0 then
                  Add(xikAttached, A.Name, A.PropType + '  ' + XT(sTxtAttached), A.Name + '=""', 1);
            end;
          finally
            Present.Free;
          end;
        end;
      xckValue:
        begin
          // valeur tapée jusqu'au curseur (attribut ouvert par le dernier guillemet)
          var Value := ABefore.Substring(ABefore.LastIndexOf('"') + 1);
          var Close := StringOfChar('}', XamlMissingBraces(Value, AAfter));
          var PropType := '';
          if not C.Nested then
            PropType := XamlPropTypeOf(C.Tag, C.PropertyName);
          if C.Markup = '{' then
          begin
            // extensions de balisage lues par XamlReader (pas x:Bind, compilé)
            Add(xikMarkup, 'StaticResource', '{StaticResource key}', 'StaticResource ' + Close, Length(Close));
            Add(xikMarkup, 'ThemeResource', '{ThemeResource key}', 'ThemeResource ' + Close, Length(Close));
            Add(xikMarkup, 'Binding', '{Binding path}', 'Binding ' + Close, Length(Close));
            Add(xikMarkup, 'TemplateBinding', '{TemplateBinding property}', 'TemplateBinding ' + Close, Length(Close));
            if C.Nested then
              Add(xikMarkup, 'RelativeSource', '{RelativeSource Self}', 'RelativeSource ' + Close, Length(Close));
            Add(xikMarkup, 'x:Null', '{x:Null}', 'x:Null' + Close);
          end
          else if C.Markup <> '' then
          begin
            // clé de {StaticResource …} / {ThemeResource …} : celles qui conviennent
            // au type de la propriété ; dans une autre extension (Converter=…), le
            // type est inconnu : celles du projet seulement
            for var K in XamlResourceKeys(ABefore + AAfter, AXamlFile, not C.Nested) do
              if XamlResourceFits(K.ResType, K.Target, PropType, C.Tag) then
                Add(xikResource, K.Key, K.ResType + IfThen(K.Target <> '', ' (' + K.Target + ')', '') +
                  '  ' + K.Source, K.Key + Close);
          end
          else
          begin
            for var V in XamlPropertyValues(C.Tag, C.PropertyName) do
              Add(xikValue, V, C.PropertyName, V);
            // Style : les styles qui conviennent, insérés en entier
            if PropType = 'Style' then
              for var K in XamlResourceKeys(ABefore + AAfter, AXamlFile, True) do
                if XamlResourceFits(K.ResType, K.Target, PropType, C.Tag) then
                  Add(xikResource, K.Key, K.ResType + IfThen(K.Target <> '', ' (' + K.Target + ')', '') +
                    '  ' + K.Source, '{StaticResource ' + K.Key + '}');
          end;
        end;
      xckHandler:
        begin
          // nom nouveau, puis les gestionnaires du code-behind
          var New := XamlHandlerName(C.ElementName, C.Tag, C.EventName, ABefore + AAfter + APas);
          Add(xikHandler, New, XT(sTxtNewHandler), New);
          for var H in XamlCodeHandlers(APas) do
            if not SameText(H, New) then
              Add(xikHandler, H, XT(sTxtCodeHandler), H);
        end;
    end;
    Result := Items.ToArray;
  finally
    Items.Free;
  end;
end;

function XamlCodeHandlers(const APas: string): TArray<string>;
begin
  Result := nil;
  // méthode déclarée dans la classe (indentée), premier paramètre Sender
  for var M in TRegEx.Matches(APas, '^\s+procedure\s+([A-Za-z_]\w*)\s*\(\s*Sender\b',
    [roMultiLine, roIgnoreCase]) do
    Result := Result + [M.Groups[1].Value];
end;

function XamlRenameField(const APas, AOld, ANew: string; out AEdits: TArray<TXamlTextEdit>;
  out AError: string): Boolean;
var
  Found: TArray<Integer>;   // positions des identifiants AOld
  Declared: Boolean;
begin
  AEdits := nil;
  AError := '';
  Result := False;
  if not TRegEx.IsMatch(ANew, '^[A-Za-z_]\w*$') then
  begin
    AError := Format(XT(sNotIdentifier), [ANew]);
    Exit;
  end;
  if SameText(AOld, ANew) then
    Exit;
  Declared := False;
  // corps de la classe du code-behind : seule une déclaration là est celle du champ
  var Cls: string;
  var BodyStart, BodyEnd: Integer;
  try
    FindXamlClass(APas, Default(TXamlPrepared), Cls, BodyStart, BodyEnd);
  except
    BodyStart := 1;
    BodyEnd := Length(APas) + 1;
  end;
  // parcours des jetons : commentaires et chaînes sautés
  var S := APas;
  var N := Length(S);
  var I := 1;
  while I <= N do
  begin
    var C := S[I];
    if (C = '/') and (I < N) and (S[I + 1] = '/') then
    begin
      while (I <= N) and not CharInSet(S[I], [#13, #10]) do
        Inc(I);
    end
    else if C = '{' then
    begin
      while (I <= N) and (S[I] <> '}') do
        Inc(I);
      Inc(I);
    end
    else if (C = '(') and (I < N) and (S[I + 1] = '*') then
    begin
      Inc(I, 2);
      while (I < N) and not ((S[I] = '*') and (S[I + 1] = ')')) do
        Inc(I);
      Inc(I, 2);
    end
    else if C = '''' then
    begin
      Inc(I);
      while (I <= N) and (S[I] <> '''') do
        Inc(I);
      Inc(I);
    end
    else if CharInSet(C, ['A'..'Z', 'a'..'z', '_', '&']) then
    begin
      var Start := I;
      if C = '&' then
        Inc(Start);
      Inc(I);
      while (I <= N) and CharInSet(S[I], ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
        Inc(I);
      var Ident := Copy(S, Start, I - Start);
      // membre d'un autre objet (Autre.btnOk, E.Content) : pas le champ, sauf Self.X
      var B := Start - 1;
      while (B >= 1) and CharInSet(S[B], [' ', #9]) do
        Dec(B);
      if (B >= 1) and (S[B] = '.') then
      begin
        var B2 := B - 1;
        while (B2 >= 1) and CharInSet(S[B2], [' ', #9]) do
          Dec(B2);
        var E2 := B2;
        while (B2 >= 1) and CharInSet(S[B2], ['A'..'Z', 'a'..'z', '0'..'9', '_']) do
          Dec(B2);
        if not SameText(Copy(S, B2 + 1, E2 - B2), 'Self') then
          Continue;
      end;
      if SameText(Ident, ANew) then
      begin
        AError := Format(XT(sAlreadyInUnit), [ANew]);
        Exit;
      end;
      if SameText(Ident, AOld) then
      begin
        Found := Found + [Start];
        // déclaration du champ : « AOld: »
        var J := I;
        while (J <= N) and CharInSet(S[J], [' ', #9]) do
          Inc(J);
        if (J <= N) and (S[J] = ':') and ((J = N) or (S[J + 1] <> '=')) and (Start >= BodyStart) and
          (Start < BodyEnd) then
          Declared := True;
      end;
    end
    else
      Inc(I);
  end;
  if not Declared then
  begin
    AError := Format(XT(sNoFieldInUnit), [AOld]);
    Exit;
  end;
  for var P in Found do
  begin
    var E: TXamlTextEdit;
    E.Pos := P;
    E.Len := Length(AOld);
    E.Text := ANew;
    AEdits := AEdits + [E];
  end;
  Result := True;
end;

function XamlLinkProjectItems(const ADproj: string; const AUnits: array of string): string;
begin
  Result := ADproj;
  for var Pas in AUnits do
    for var Ext in ['.xaml'] do
    begin
      var Item := ChangeFileExt(Pas, Ext);
      // élément <Type Include="Item"/> ou <Type Include="Item">…</Type>, avec son retrait
      var M := TRegEx.Match(Result, '([ \t]*)<(\w+) Include="' + TRegEx.Escape(Item) +
        '"\s*(/>|>(.*?)</\2>)', [roSingleLine, roIgnoreCase]);
      if not M.Success or M.Value.Contains('<DependentUpon>') then
        Continue;
      var Indent := M.Groups[1].Value;
      var Body := '';
      if M.Groups[3].Value <> '/>' then
        Body := M.Groups[4].Value.TrimRight([' ', #9, #13, #10]);
      var Eol := XamlEolOf(ADproj);
      var NewItem := Indent + '<' + M.Groups[2].Value + ' Include="' + Item + '">' + Body + Eol +
        Indent + '    <DependentUpon>' + Pas + '</DependentUpon>' + Eol +
        Indent + '</' + M.Groups[2].Value + '>';
      Result := Copy(Result, 1, M.Index - 1) + NewItem + Copy(Result, M.Index + M.Length, MaxInt);
    end;
end;

{ Éléments d'une liste }

// Liste dont les éléments se saisissent ligne à ligne (nom local)
function IsItemsList(const ATag: string): Boolean;
begin
  Result := (ATag = 'RadioButtons') or (ATag = 'ItemsControl') or XamlIsKindOf(ATag, 'Selector');
end;

// Balise d'un nouvel élément de la liste ATag (nom local)
function NewItemTag(const ATag: string): string;
begin
  if (ATag = 'ComboBox') or (ATag = 'ListBox') or (ATag = 'ListView') or (ATag = 'GridView') then
    Result := ATag + 'Item'
  else
    Result := 'x:String';
end;

// Texte de l'élément simple ATags[J] : <x:String>t</x:String>, <ComboBoxItem Content="t" …/>,
// <ListViewItem …>t</ListViewItem>, <RadioButton Content="t"/>… False : autre chose
function SimpleItemText(const AXaml: string; const ATags: TArray<TXamlTag>; J: Integer; out AText: string): Boolean;
begin
  AText := '';
  var T := ATags[J];
  var Local := XamlLocalName(T.Name);
  var IsString := T.Name.EndsWith(':String');
  if not IsString and not Local.EndsWith('Item') and (Local <> 'RadioButton') then
    Exit(False);
  var HasContent := False;
  for var A in T.Attrs do
    if A.Name = 'Content' then
    begin
      HasContent := True;
      AText := XamlDecodeValue(A.Value);
    end;
  if T.SelfClosing or (T.Match < 0) then
    Exit(True);
  // contenu entre les balises : du texte seul (pas d'élément), et pas en plus de Content
  if T.Match <> J + 1 then
    Exit(False);
  var Inner := Copy(AXaml, T.Finish, ATags[T.Match].Start - T.Finish).Trim;
  if Inner = '' then
    Exit(True);
  if HasContent then
    Exit(False);
  AText := XamlDecodeValue(Inner);
  Result := True;
end;

// Éléments simples de la liste ATags[I] : textes et positions ; False si non éditable
function ListItems(const AXaml: string; const ATags: TArray<TXamlTag>; I: Integer;
  out ATexts: TArray<string>; out ASpans: TArray<TXamlSpan>): Boolean;
begin
  ATexts := nil;
  ASpans := nil;
  if (I < 0) or ATags[I].Closing or not IsItemsList(XamlLocalName(ATags[I].Name)) then
    Exit(False);
  for var A in ATags[I].Attrs do
    if A.Name = 'ItemsSource' then
      Exit(False);
  for var J in ChildTags(ATags, I) do
  begin
    var Text: string;
    if XamlIsPropertyElement(ATags[J].Name) then
    begin
      // <ComboBox.Items> : éléments hors de la saisie ligne à ligne
      if ATags[J].Name.EndsWith('.Items') then
        Exit(False);
      Continue;
    end;
    if not SimpleItemText(AXaml, ATags, J, Text) then
      Exit(False);
    var Span: TXamlSpan;
    Span.Start := ATags[J].Start;
    Span.Finish := XamlElementEnd(ATags, J);
    ATexts := ATexts + [Text];
    ASpans := ASpans + [Span];
  end;
  Result := True;
end;

function XamlItemsOf(const AXaml: string; AStart: Integer; out AItems: TArray<string>): Boolean;
var
  Spans: TArray<TXamlSpan>;
begin
  var Tags := XamlTokenize(AXaml);
  Result := ListItems(AXaml, Tags, XamlTagAt(Tags, AStart), AItems, Spans);
  if not Result then
    AItems := nil;
end;

function XamlSetItems(const AXaml: string; AStart: Integer; const AItems: TArray<string>): string;
var
  Texts: TArray<string>;
  Spans: TArray<TXamlSpan>;
  NewStart: Integer;
begin
  Result := AXaml;
  var Tags := XamlTokenize(AXaml);
  var I := XamlTagAt(Tags, AStart);
  if not ListItems(AXaml, Tags, I, Texts, Spans) then
    Exit;
  // un nouvel élément s'écrit comme ceux de la liste quand ils ont tous la même balise
  // (<x:String>, <ComboBoxItem>…) ; liste vide ou mélangée : l'écriture du type de liste
  var ItemTag := NewItemTag(XamlLocalName(Tags[I].Name));
  var Same := '';
  for var K := 0 to High(Spans) do
  begin
    var Name := Tags[XamlTagAt(Tags, Spans[K].Start)].Name;
    if K = 0 then
      Same := Name
    else if Name <> Same then
    begin
      Same := '';
      Break;
    end;
  end;
  if Same <> '' then
    ItemTag := Same;
  // écriture des éléments existants, par texte (chacune reprise une fois)
  var Kept := TDictionary<string, string>.Create;
  try
    for var K := 0 to High(Spans) do
      Kept.TryAdd(Texts[K], XamlElementSnippet(AXaml, Spans[K].Start, Spans[K].Finish));
    // retrait du dernier au premier : les positions des précédents restent justes
    for var K := High(Spans) downto 0 do
      Result := XamlRemoveElement(Result, Spans[K].Start, Spans[K].Finish);
    for var S in AItems do
    begin
      var Snippet: string;
      if Kept.TryGetValue(S, Snippet) then
        Kept.Remove(S)
      else if ItemTag.EndsWith(':String') then
        Snippet := '<' + ItemTag + '>' + XamlEncodeValue(S) + '</' + ItemTag + '>'
      else
        Snippet := '<' + ItemTag + ' Content="' + XamlEncodeValue(S) + '" />';
      var R := XamlInsertChild(Result, AStart, -1, Snippet, NewStart);
      if R <> '' then
        Result := R;
    end;
  finally
    Kept.Free;
  end;
end;

initialization

finalization
  GTypes.Free;

end.
