<p align="center">
  <img src="docs/images/logo.png" width="96" alt="Logo WinUI for Delphi">
</p>

<h1 align="center">WinUI for Delphi</h1>

<p align="center">
  <b>Des applications WinUI 3 natives, à la manière de Delphi.</b><br>
  Posez vos contrôles sur une fiche, ou écrivez du XAML avec un aperçu en direct, directement dans RAD Studio.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/version-0.9-blue" alt="Version 0.9">
  <img src="https://img.shields.io/badge/licence-MPL%202.0-brightgreen" alt="Licence MPL 2.0">
  <img src="https://img.shields.io/badge/Delphi-13-red" alt="Delphi 13">
  <img src="https://img.shields.io/badge/Windows%20App%20SDK-1.8-0078D4" alt="Windows App SDK 1.8">
  <img src="https://img.shields.io/badge/Win32%20%7C%20Win64-pris%20en%20charge-lightgrey" alt="Win32 et Win64">
</p>

<p align="center"><a href="README.md">English version</a></p>

---

Vos utilisateurs attendent des applications Windows 11 : design Fluent, Mica, mode sombre, animations fluides, tactile et accessibilité.
**WinUI for Delphi vous donne exactement cela : le vrai WinUI 3, pas une imitation.** Chaque bouton, liste, dialogue et
volet de navigation est le contrôle Microsoft d'origine, affiché par le Windows App SDK 1.8. Votre code reste du Delphi :
événements, inspecteur d'objets, fichiers DFM, jeux de données, LiveBindings.

![Galerie WinUI for Delphi](docs/images/gallery.png)

## Deux façons de construire, un seul kit

| | **Au designer, façon VCL** | **En XAML, avec un designer en direct** |
|---|---|---|
| L'interface | Une fiche dans le designer de RAD Studio (DFM), palette et inspecteur d'objets | Un fichier `.xaml` avec un onglet **Conception** : aperçu en direct, palette, inspecteur de propriétés, structure |
| Le code | Gestionnaires d'événements créés par double-clic | Code-behind Delphi, champs et gestionnaires synchronisés automatiquement |
| Pour qui | Les développeurs VCL, la modernisation d'applications existantes | Les adeptes de XAML et MVVM, les interfaces riches et très stylées |

**Au designer de fiches** : une fenêtre WinUI 3 dans le designer de RAD Studio, avec l'inspecteur d'objets et la palette WinUI :

![Designer de fiches](docs/images/designer-forms.png)

**Au designer XAML** : l'onglet Conception d'une page XAML, avec l'aperçu en direct et sa sélection, la structure, les propriétés XAML, la palette et l'éditeur Monaco :

![Designer XAML](docs/images/designer-xaml.png)

Les deux approches partagent le même cœur et peuvent cohabiter dans une même application. Vous pouvez même accueillir
du WinUI 3 dans une fiche VCL existante avec `TWUIHost`, et moderniser un écran à la fois.

## Points forts

- **86 composants natifs** dans la palette, rangés comme la WinUI 3 Gallery de Microsoft : saisie, texte, dates et couleurs, collections, navigation, menus et barres de commandes, disposition, état et notifications, dialogues et flyouts, média, web.
- **Le vrai look Windows 11** : fonds Mica et Acrylic, thèmes clair et sombre, couleur d'accent, barre de titre native, densité compacte.
- **Vos habitudes VCL conservées** : `ShowMessage`, `MessageDlg` et `InputQuery` deviennent des `ContentDialog` ; `TMainMenu` devient une `MenuBar`, `TPopupMenu` un menu contextuel ; `TAction` pilote les barres de commandes ; onglets façon `TPageControl` ; `NavigationView` avec pages et navigation native.
- **Liaison aux données** : LiveBindings pour les contrôles, `TWUIDataBinder` pour les fiches de saisie, et une **grille de données** très complète.
- **Designer XAML dans l'IDE** : aperçu en direct pendant la frappe, glisser-déposer depuis la palette, poignées de redimensionnement, inspecteur de propriétés et d'événements, éditeur Monaco avec complétion, F12 entre XAML et code, rechargement à chaud à l'exécution.
- **MVVM** : `{Binding}` vers de simples objets Delphi, commandes, validation, convertisseurs, données de conception.
- **Des extensions** à étudier et à étendre : ComboBox effaçable, ComboBox à sélection multiple, ComboBox de recherche à plusieurs colonnes, sélecteur de plage de dates, grille de données, utilisables au designer comme en XAML.
- **Un IDE traduit** en anglais, français, allemand et japonais.
- **Applications Win32 et Win64**, pour l'IDE RAD Studio 32 bits comme 64 bits.

![Showcase XAML](docs/images/xaml-showcase.png)

## La grille de données

`TWUIDataGrid` est une grille liée aux données, complète, faite de contrôles WinUI natifs :
tri sur plusieurs colonnes, filtre par colonne, regroupement avec groupes repliables, colonnes figées,
largeur et ordre des colonnes réglables, saisie en place (texte, dates, références, listes de choix, cases à cocher),
colonnes en lecture seule, totaux en pied, chargement par pages pour les gros volumes, disposition mémorisée et copie dans le presse-papiers.
Reliez-la à un `TDataSource`, ou par **LiveBindings** avec `TLinkGridToDataSource`.

![Grille de données](docs/images/datagrid.png)

En XAML, lier une grille à un data module ne demande aucune ligne de code :

```xml
<wui:DataGrid x:Name="dgOrders" BindSource="dmOrders.bsOrders"
              ReadOnly="False" ColumnFilter="True" FrozenColumns="1">
  <x:String>Number;Commande;130;;;;ReadOnly</x:String>
  <x:String>Customer;Client;220</x:String>
  <x:String>Amount;Montant;130;Right;Sum</x:String>
</wui:DataGrid>
```

## LiveBindings et données

Votre couche de données ne change pas : FireDAC, data modules, `TDataSet`, `TBindSourceDB`. Les contrôles WinUI s'y branchent comme des contrôles VCL.

- **Concepteur LiveBindings** : *Lier visuellement* fonctionne avec les contrôles WinUI ; tracez un lien d'un champ vers un contrôle, l'IDE le crée.
- **Contrôles de saisie** (`TLinkControlToField`), dans les deux sens et suivis pendant la frappe : zones de texte, mémos, mots de passe, cases à cocher, boutons radio, interrupteurs, curseurs, zones numériques, sélecteurs de date et d'heure, calendrier, notation, sélecteur de couleur, texte enrichi, zone à suggestions.
- **Listes** (`TLinkListControlToField`, `TLinkFillControlToField`) : listes, listes simples, listes déroulantes et groupes de boutons radio, remplis depuis un jeu de données et synchronisés avec l'enregistrement courant, références (lookup) comprises.
- **Contrôles d'affichage** (`TLinkPropertyToField`) : libellés, boutons, liens, barres de progression, barres d'information, badges, photos de contact, volets dépliables.
- **Grille de données** (`TLinkGridToDataSource`) : la grille garde ses fonctions (tri, filtres, regroupement, saisie) et prend du lien sa source et ses colonnes, colonnes en lecture seule comprises.
- **Extensions** : les ComboBox à sélection multiple et de recherche ont leurs propres membres LiveBindings.
- **Sans LiveBindings** : `TWUIDataBinder` relie toute une fiche de saisie à un `TDataSource`, avec validation des champs, et le côté XAML offre `{Binding}` vers des objets Delphi (MVVM).

## Styles et thèmes

Donnez votre identité à l'application, sans perdre la qualité de Fluent.

![Un style personnalisé en thème sombre](docs/images/styles.png)

- **Thème clair, sombre ou celui du système**, couleur d'accent de Windows ou la vôtre, fonds **Mica** et **Acrylic**.
- **Livre de styles** : posez un `TWUIStyleBook` sur la fiche principale et choisissez le style de l'application dans l'inspecteur d'objets, comme les styles VCL ou le `TStyleBook` de FMX. Les styles sont enregistrés dans le DFM.
- **Éditeur de styles dans l'IDE** (double-clic sur le livre de styles) : créez un style à partir de quelques graines (accent, teinte des neutres, profondeur des fonds, arrondi, police) avec un aperçu immédiat et un **contrôle automatique des contrastes** (WCAG 4,5:1) dans les deux thèmes. Import et export en `.xaml`.
- **Styles prêts à l'emploi** (`Fluent`, `Slate`, `Sand`) et dix autres dans l'exemple StyleDemo.
- **Styles par zone** : `WinUIStyleName` sur une fiche, une page, un panneau ou une zone d'accueil dans la VCL lui donne son propre style, comme le `StyleName` des contrôles VCL. Le changement s'applique aussitôt, fenêtre ouverte.
- **Pont avec les styles VCL** : dans une application VCL habillée d'un style VCL, les zones WinUI suivent le style VCL actif, couleurs et thème compris.
- **En XAML** : un `Styles.xaml` partagé par toutes les pages (comme `App.xaml`), des retouches légères d'un seul contrôle, et l'aperçu de l'IDE affiche vos pages avec les styles du projet.

```pascal
var Seed := TWUIStyleSeed.Create('Ocean');
Seed.Accent := $0F6CBD;            // couleur d'accent
Seed.Tint := $3D6F99;              // teinte des fonds neutres
Seed.CornerRadius := 8;            // contrôles plus arrondis
TWUIStyleManager.Generate(Seed);   // thèmes clair et sombre générés ensemble
TWUIStyleManager.TrySetStyle('Ocean');
```

## Animations et mouvement

Les animations Fluent sont natives : fluides, accélérées par le GPU et cohérentes avec Windows.

- **Animations implicites** déclarées en XAML : transitions d'opacité, de position, d'échelle et de rotation, profondeur par `ThemeShadow`, entrée en cascade des éléments d'une liste, storyboards.
- **Depuis Delphi** (`WinUI.Motion`) : posez une valeur, la transition l'anime : `WUITranslate`, `WUISetZoom`, `WUISetRotation`, `WUISetElevation` ; rejouez une entrée avec `WUIPlayEntrance` ; lancez un storyboard avec `Storyboard('Pulse').&Begin`.
- **Animations connectées** : un élément vole d'une page à la suivante (`WUIConnectedPrepare` / `WUIConnectedStart`).
- **Transitions de pages** : zoom avant, entrée, glissement depuis n'importe quel côté ; le retour arrière les rejoue à l'envers.

## Navigation et structure de l'application

- La structure recommandée par Microsoft, prête à l'emploi : une fenêtre principale avec **Mica**, une **barre de titre**, une **NavigationView** avec ses pages et un **Frame**, une **InfoBar** pour l'état, un **ContentDialog** pour les interactions modales courtes.
- **Pages** à navigation native (`TWinUIPage` et `TWUIFrame` au designer, `TXamlPage` en XAML) : historique, paramètres, pages gardées en cache, `BreadcrumbBar`, `TabView` pour les documents.
- Les assistants créent en un clic une application, une fenêtre, un dialogue ou une page prêts à lancer.

## Productif dans l'IDE

- **Assistants** pour les fiches, dialogues, pages, fenêtres XAML et pages XAML.
- **Onglet Conception XAML** : aperçu en direct pendant la frappe, glisser-déposer depuis la palette, poignées de déplacement et de taille, inspecteur de propriétés et d'événements, structure avec couper, copier, coller et réordonner, modifications annulables.
- **Code-behind synchronisé** : nommez un élément ou ajoutez un gestionnaire dans le XAML, son champ et sa méthode apparaissent dans l'unité Delphi ; les unités des extensions sont ajoutées à la clause `uses`.
- **Éditeur Monaco** avec complétion XAML (éléments, propriétés, propriétés attachées, événements, valeurs d'énumérés), **F12** pour passer du XAML à l'aperçu et au code.
- **Rechargement à chaud** : enregistrez un `.xaml` pendant l'exécution, la fenêtre se met à jour.
- **Données de conception** (`d:DataContext`) pour voir un contenu réaliste dans l'aperçu.

## Un aperçu du code

**Au designer** : une fiche Delphi ordinaire, un gestionnaire d'événement ordinaire :

```pascal
procedure TMainForm.btnSaveClick(Sender: TObject);
begin
  if MessageDlg('Enregistrer les modifications ?', mtConfirmation, [mbYes, mbNo], 0) = mrYes then
    InfoBar.Message := 'Enregistré.';     // un ContentDialog WinUI natif, puis une InfoBar
end;
```

**En XAML** : le balisage pour l'interface, Delphi pour le comportement :

```xml
<Button x:Name="btnHello" Content="Dire bonjour" Style="{StaticResource AccentButtonStyle}"
        Click="btnHello_Click" />
```

```pascal
procedure TMainWindow.btnHello_Click(Sender: IInspectable; E: TXRoutedEventArgs);
begin
  lblMessage.Text := 'Bonjour depuis Delphi !';
end;
```

## Prérequis

- **RAD Studio / Delphi 13** (IDE 32 bits ou 64 bits).
- **Windows 10 version 1809 ou ultérieure, ou Windows 11**.
- Sur la machine qui exécute les applications : le **runtime Windows App SDK 1.8** (gratuit, fourni par Microsoft) et le **runtime WebView2** (inclus dans Windows 11).

## Installation

1. Fermer RAD Studio, puis compiler les paquets depuis ce dossier :
   ```
   build-packages.bat          (IDE 32 bits)
   build-packages.bat Win64    (IDE 64 bits)
   ```
2. Dans RAD Studio : **Composant > Installer des paquets… > Ajouter…** et choisir `WinUIForDelphiD.bpl` dans le dossier BPL de votre IDE
   (`C:\Users\Public\Documents\Embarcadero\Studio\37.0\Bpl`, ou `...\Bpl\Win64`).
3. Créer un projet par **Fichier > Nouveau > Autre… > Projets Delphi > WinUI for Delphi** :
   *Application WinUI 3 Fiches* (designer) ou *Application WinUI 3 XAML* (XAML).

Pour compiler un projet en ligne de commande : `build.bat <dossier> [Win32|Win64]`, par exemple `build.bat Samples\Designer\Gallery Win64`.

## Exemples

| Dossier | Ce qu'il montre |
|---|---|
| `Samples\Designer\Gallery` | Tous les contrôles, page par page, dans une application au designer |
| `Samples\Designer\Showcase` | Une application complète construite au designer |
| `Samples\Designer\DataGridShowcase` | La grille de données : tri, filtres, regroupement, saisie, maître-détail, gros volumes |
| `Samples\Designer\…` | Démos ciblées : dialogues, menus, onglets, listes, disposition, média, LiveBindings, intégration VCL, styles… |
| `Samples\Xaml\Showcase` | Une application XAML complète : navigation, MVVM, dialogues, styles, animations, glisser-déposer |
| `Samples\Xaml\DataModuleGrid` | Un data module et une fenêtre XAML dont la grille est liée par LiveBindings |
| `Samples\Xaml\Contacts`, `Navigation`, `Profil`, `VclPages` | Bases du XAML, navigation par pages, MVVM, pages XAML dans une fiche VCL |
| `Samples\Extensible` | Les composants d'extension, au designer et en XAML |

## Arborescence

```
Source\Core\        amorçage du Windows App SDK, objet Application, événements
Source\Designer\    composants façon VCL
Source\Xaml\        runtime XAML, liaison de données, chargeur, génération de code
Source\Extensible\  composants d'extension (ComboBox, plage de dates, grille de données)
IDE\                expert RAD Studio : palette, assistants, designer XAML
Packages\           WinUIForDelphiR (exécution) et WinUIForDelphiD (conception)
Preview\            aperçu XAML et éditeur Monaco
Samples\            exemples au designer, en XAML et des extensions
Redist\             amorceur du Windows App SDK et chargeur WebView2 (x86, x64)
```

## État du projet

**La version 0.9 est une préversion publique.** Le kit est utilisé et testé tous les jours, avec des tests de non-régression automatisés,
mais certaines API peuvent encore évoluer avant la 1.0. Retours, signalements de bogues et pull requests sont les bienvenus.

## Contact

Pour toute correction ou suggestion, écrivez-moi à **[byterdf@gmail.com](mailto:byterdf@gmail.com)**.

## Licence

WinUI for Delphi est publié sous **[Mozilla Public License 2.0](LICENSE)** :
utilisation libre dans des applications open source comme commerciales ; les modifications des fichiers du kit lui-même sont partagées sous la même licence.
Les composants tiers gardent leur propre licence : voir [THIRD-PARTY-NOTICES.md](THIRD-PARTY-NOTICES.md).

WinUI for Delphi est un projet indépendant, sans lien avec Microsoft ni Embarcadero.

## Captures d'écran

Les écrans ci-dessous viennent de l'exemple XAML Showcase (`Samples\Xaml\Showcase`) et, pour la grille, de `Samples\Designer\DataGridShowcase`, tels qu'ils s'exécutent : contrôles WinUI 3 natifs, Mica, typographie Fluent et couleur d'accentuation du système.

**Contrôles** : boutons, boutons partagés, boutons radio, interrupteur, curseur, zone numérique, notation, zones de texte

![Contrôles](docs/images/shot-controls.png)

**Clients (MVVM)** : liste liée avec filtre, photos de contact et formulaire de saisie

![Clients](docs/images/shot-customers.png)

**Styles et couleurs** : couleur d'accentuation, couleurs par contrôle, styles nommés de Styles.xaml

![Styles et couleurs](docs/images/shot-styles.png)

**Animations** : animations implicites, élévation, storyboard, animation connectée

![Animations](docs/images/shot-motion.png)

**Extensions** : ComboBox avec bouton d'effacement, ComboBox à sélection multiple en pastilles

![Extensions](docs/images/shot-extensions.png)

**Grille de données** : regroupement avec totaux, filtres par colonne, colonnes figées

![Grille de données](docs/images/datagrid.png)
