{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Runtime;

// Runtime WinUI for Delphi : fenêtres WinUI décrites par un fichier XAML, code-behind Delphi.
//
//   TMainWindow = class(TXamlWindow)          // MainWindow.xaml, lié par {$R *.xaml.res}
//   private
//     btnAdd: IButton;                         // x:Name="btnAdd"
//   published
//     procedure btnAdd_Click(Sender: IInspectable; E: IRoutedEventArgs);   // Click="btnAdd_Click"
//   end;
//
// - Chaque champ de type interface est relié à l'élément de même x:Name (RTTI),
//   converti vers l'interface déclarée.
// - Chaque gestionnaire du XAML est relié à la méthode publiée de même nom : la
//   table des événements (WinUI.Xaml.EventTable.inc, tirée des métadonnées WinUI)
//   donne l'interface, la position de add_X et le délégué. Les paramètres de la
//   méthode (aucun, Sender, ou Sender et E), de type interface, sont convertis vers
//   leurs types.
// - Une vue libérée (page sortie du Frame, fenêtre fermée) désarme ses délégués : un
//   événement qui arrive encore ne l'appelle plus.
// - Rechargement à chaud (XamlHotReload, actif en configuration Debug) : le .xaml du
//   projet est retrouvé près de l'exécutable et surveillé ; enregistré, il remplace le
//   contenu de la fenêtre ou de la page, sans relancer l'application. L'objet Delphi et
//   son DataContext restent, les champs x:Name et les gestionnaires sont reliés de nouveau.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Rtti, System.TypInfo,
  System.Generics.Collections, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  Winapi.Microsoft.UI.Xaml.Media, WinUI.Interop, WinUI.Motion, WinUI.Windowing, WinUI.Xaml.Loader,
  WinUI.Xaml.Native;

type
  /// Transition de navigation (WinUI.Motion), redéclarée pour les unités des pages
  TWUINavTransition = WinUI.Motion.TWUINavTransition;
  /// Présentation d'une fenêtre (WinUI.Windowing), redéclarée pour les fenêtres
  TWUIWindowMode = WinUI.Windowing.TWUIWindowMode;
  TWUICompactSize = WinUI.Windowing.TWUICompactSize;

type
  /// Événement WinUI : interface qui le déclare, position de add_X, délégué
  TXamlEventInfo = record
    Name: string;
    Iid: TGUID;
    Slot: Integer;
    DelegateIid: TGUID;
    Args: string;       // type Delphi de l'argument E (IInspectable si inconnu)
    ArgsUnit: string;
    Owner: string;      // classe WinUI dont l'interface déclare l'événement
  end;

  EXamlError = class(Exception);

  /// Objet Delphi d'une balise du kit (WinUI.Xaml.Loader, XamlRegisterKitTag), créé par la
  /// vue et rattaché à l'élément natif après chaque chargement (aussi au rechargement à
  /// chaud), détaché puis libéré avec la vue. Un champ de la vue du même nom que
  /// l'élément, d'un type compatible, le reçoit
  TXamlKitObject = class
  public
    /// Virtuel : la vue crée l'objet par sa classe enregistrée (XamlRegisterKitObject)
    constructor Create; virtual;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); virtual; abstract;
    procedure Detach; virtual;
  end;
  TXamlKitObjectClass = class of TXamlKitObject;

  /// Propriété attachée du kit (wui:ComboBox.ClearButton="True"), appliquée à l'élément
  /// natif après chaque chargement
  TXamlKitBehavior = procedure(const AElement: IFrameworkElement; const AKit: TXamlKitElement);

  // $M+ : RTTI des sections published des descendants (sans avertissement W1055)
  {$M+}
  /// Base des fenêtres et des pages : XAML chargé, champs x:Name et gestionnaires
  /// reliés, DataContext ; ses délégués sont désarmés quand elle est libérée
  TXamlView = class
  private
    FContent: IFrameworkElement;
    FNameRoot: IFrameworkElement; // racine des x:Name (le contenu, ou la page rechargée)
    FDataContext: IInspectable;
    FPrepared: TXamlPrepared;
    FDelegates: TList<TObject>;   // délégués de ses gestionnaires (TXamlDelegate)
    FSourceFile: string;          // .xaml surveillé (rechargement à chaud), vide sinon
    FSourceStamp: TDateTime;
    FSourceSize: Int64;
    FReloadPending: Boolean;      // page hors de l'écran : rechargée à son prochain affichage
    FAlive: IWUIAlive;            // témoin de vie (gestionnaires et appels différés)
    FKitObjects: TObjectDictionary<string, TXamlKitObject>;   // objets des balises du kit, par nom
    function GetAlive: IWUIAlive;
    procedure DetachKitObjects;
    procedure SetDataContext(const Value: IInspectable);
    procedure DisarmDelegates;
    procedure ReleaseItemsSources;
    procedure WatchSource;
  protected
    /// Champs x:Name et gestionnaires reliés ; ALenient (rechargement) : un champ ou
    /// un gestionnaire qui manque est noté, pas une erreur
    procedure BindAll(ALenient: Boolean); virtual;
    /// Éléments du kit du XAML (FPrepared.Kit) : propriétés attachées appliquées, objets
    /// des balises créés (une fois) et rattachés, champs de même nom remplis
    procedure ApplyKit(ALenient: Boolean);
    /// Rechargement : le nouvel objet racine du XAML prend la place de l'ancien ; False
    /// si ce n'est pas possible maintenant (page hors de l'écran)
    function SwapRoot(const ARoot: IInspectable; const APrepared: TXamlPrepared): Boolean; virtual;
    /// Après un rechargement à chaud. Par défaut : Loaded de nouveau si la vue n'a pas de
    /// DataContext (contenu rempli par le code), rien sinon (les liaisons suffisent)
    procedure Reloaded; virtual;
    /// Prépare et charge XamlSource : objet racine du XAML
    function LoadView: IInspectable;
    /// Nom de la ressource RCDATA du XAML (défaut : nom de la classe sans le T)
    function XamlResourceName: string; virtual;
    /// Texte XAML (défaut : la ressource XamlResourceName)
    function XamlSource: string; virtual;
    /// Après le chargement et les liaisons, avant l'affichage
    procedure Loaded; virtual;
  public
    /// Avant tout destructeur (champs des descendants encore intacts) : gestionnaires
    /// désarmés, puis listes Delphi posées en ItemsSource rendues. Vider une liste
    /// déclenche des événements (SelectionChanged…) : ils ne doivent plus atteindre une
    /// vue dont le destructeur a déjà libéré ses données
    procedure BeforeDestruction; override;
    destructor Destroy; override;
    /// Élément nommé (x:Name) du contenu
    function FindName(const AName: string): IInspectable;
    /// Storyboard x:Key=AName des ressources du contenu (ou de l'application) ;
    /// EXamlError s'il n'existe pas. Ex. Storyboard('Pulse').&Begin
    function Storyboard(const AName: string): Animation_IStoryboard;
    /// Recharge le XAML depuis SourceFile (appelé quand le fichier change), ou depuis
    /// XamlSource si la vue n'a pas de .xaml surveillé (changement de densité)
    procedure HotReload;
    /// .xaml surveillé pour le rechargement à chaud (vide : aucun)
    property SourceFile: string read FSourceFile;
    property Content: IFrameworkElement read FContent;
    /// Objet source des {Binding} du XAML (un TXamlViewModel de WinUI.Xaml.Binding) ;
    /// la vue le garde vivant
    property DataContext: IInspectable read FDataContext write SetDataContext;
  end;

  /// Fenêtre WinUI décrite par un fichier XAML. Une fenêtre secondaire est libérée
  /// après sa fermeture (une fenêtre WinUI fermée ne se rouvre pas) ; la fenêtre
  /// principale termine l'application.
  TXamlWindow = class(TXamlView)
  private
    FWindowOuter: IInspectable;
    FWindowInner: IInspectable;
    FWindow: IWindow;
    FHandle: HWND;
    FInputBlocked: Boolean;    // contenu sans clic (XamlInputBlocker), réappliqué au rechargement
    FHitTestBefore: Boolean;   // IsHitTestVisible du contenu avant le blocage
    procedure SetInputBlocked(ABlocked: Boolean);
    function GetTitle: string;
    procedure SetTitle(const Value: string);
    procedure BuildWindow;
    procedure ApplyBackdrop(const ABackdrop: string);
    procedure WindowClosed;
  protected
    procedure BindAll(ALenient: Boolean); override;
    function SwapRoot(const ARoot: IInspectable; const APrepared: TXamlPrepared): Boolean; override;
    /// Fenêtre fermée
    procedure Closed; virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    procedure Activate;
    procedure Close;
    /// Taille de la fenêtre en DIP (indépendante de l'échelle d'affichage)
    procedure SetSize(AWidth, AHeight: Integer);
    /// Présentation native (WinUI.Windowing) : wmNormal, wmFullScreen,
    /// wmCompactOverlay (image dans l'image, ACompactSize)
    procedure SetWindowMode(AMode: TWUIWindowMode; ACompactSize: TWUICompactSize = csMedium);
    function GetWindowMode: TWUIWindowMode;
    /// Toujours au premier plan (OverlappedPresenter.IsAlwaysOnTop)
    procedure SetAlwaysOnTop(AValue: Boolean);
    /// AppWindow native : TitleBar, Move, Resize, présentateurs
    function AppWindow: Winapi.Microsoft.UI.Xaml.Windowing_IAppWindow;
    property Window: IWindow read FWindow;
    property Handle: HWND read FHandle;
    property Title: string read GetTitle write SetTitle;
  end;
  {$M-}

  TXamlWindowClass = class of TXamlWindow;

  {$M+}
  TXamlPage = class;
  {$M-}
  TXamlPageClass = class of TXamlPage;

  /// Page WinUI décrite par un fichier XAML (racine <Page>), code-behind Delphi.
  /// Mêmes règles que TXamlWindow (champs x:Name, gestionnaires publiés). Une
  /// page s'affiche dans un Frame par la navigation native (XamlNavigate) :
  /// pile arrière, transitions et NavigationCacheMode sont ceux de WinUI.
  {$M+}
  TXamlPage = class(TXamlView)
  private
    FPage: IPage;
    FIdentity: Pointer;
    FRootId: Pointer;    // identité du XamlRoot de sa fenêtre (retenue au chargement)
    FFrame: IFrame;      // Frame de la page rechargée (posée dans le Frame sans navigation)
    function GetFrame: IFrame;
    procedure HookUnloaded;
  protected
    procedure BindAll(ALenient: Boolean); override;
    function SwapRoot(const ARoot: IInspectable; const APrepared: TXamlPrepared): Boolean; override;
    /// La page devient le contenu du Frame ; AParameter est celui de Navigate
    procedure NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode); virtual;
    /// La page quitte le Frame
    procedure NavigatedFrom(AMode: Navigation_NavigationMode); virtual;
  public
    constructor Create; virtual;
    destructor Destroy; override;
    /// Navigue le Frame de la page vers une autre page
    function Navigate(APage: TXamlPageClass; const AParameter: IInspectable = nil): Boolean;
    /// Revient à la page précédente du Frame
    procedure GoBack;
    property Page: IPage read FPage;
    /// Frame qui affiche la page (nil hors navigation)
    property Frame: IFrame read GetFrame;
  end;
  {$M-}

  TXamlApplication = class
  public
    /// Démarre WinUI, crée et affiche la fenêtre principale ; rend la main quand
    /// elle est fermée
    class procedure Run(AMainWindow: TXamlWindowClass);
    /// Dictionnaire de ressources partagé par toutes les vues : AName.xaml, de racine
    /// <ResourceDictionary> (styles, couleurs, ThemeDictionaries…), en ressource
    /// RCDATA comme les pages ({$R 'Styles.xaml.res'} dans le .dpr). Fusionné après les
    /// ressources Fluent : ses clés les remplacent. À appeler avant Run (sinon : vues
    /// créées ensuite). L'aperçu de l'IDE fusionne aussi les dictionnaires du dossier
    /// du projet. Rechargement à chaud : le .xaml enregistré, les pages sont rechargées.
    class procedure AddResources(const AName: string);
    /// Couleur d'accent de l'application ($RRGGBB, ex. $8E44AD) : SystemAccentColor et
    /// ses nuances, partout où WinUI suit l'accent. WUI_ACCENT_SYSTEM : celle de
    /// Windows. Avant Run ou pendant : les contrôles affichés suivent aussitôt.
    class procedure SetAccentColor(ARgb: Cardinal);
    /// Densité compacte native (DensityStyles/Compact.xaml et roulettes de date et
    /// d'heure compactes) dans les ressources de l'application : contrôles de saisie et
    /// listes resserrés (hauteur 24 au lieu de 32). Avant Run : toutes les vues. Pendant :
    /// les pages sont rechargées (un gabarit déjà appliqué ne change pas), celle qui est
    /// affichée aussitôt, les autres à leur prochain affichage ; le contenu propre des
    /// fenêtres (NavigationView…) garde sa densité jusqu'à sa recréation
    class procedure SetCompact(ACompact: Boolean);
    class function IsCompact: Boolean;
  end;

/// Abonne la méthode publiée AMethodName de ATarget à l'événement AEventName de
/// AElement (n'importe quel élément ou objet WinUI)
procedure XamlAddHandler(const AElement: IInspectable; const AEventName: string;
  ATarget: TObject; const AMethodName: string);

/// Rend une page connue de la navigation (nom court = nom de la classe sans son T,
/// sans tenir compte de la casse ; c'est aussi le XamlResourceName par défaut, mais une
/// page qui redéfinit XamlResourceName garde ce nom court), pour XamlNavigate par nom,
/// ex. Tag d'un NavigationViewItem. Navigate l'appelle.
procedure XamlRegisterPage(APage: TXamlPageClass);
/// Balise du kit AKind (nom local) : objet Delphi créé pour chaque élément
procedure XamlRegisterKitObject(const AKind: string; AClass: TXamlKitObjectClass);
/// Retire une balise déclarée par XamlRegisterKitObject (finalization du paquet ou de la
/// DLL qui l'a déclarée : la classe n'existe plus après son déchargement)
procedure XamlUnregisterKitObject(const AKind: string);
/// Propriété attachée du kit AKind (« Type.Propriété ») : appliquée après le chargement
procedure XamlRegisterKitBehavior(const AKind: string; ABehavior: TXamlKitBehavior);
/// Navigation native du Frame vers une page WinUI for Delphi
function XamlNavigate(const AFrame: IFrame; APage: TXamlPageClass;
  const AParameter: IInspectable = nil): Boolean; overload;
/// Idem par nom court de page enregistrée (False si inconnu)
function XamlNavigate(const AFrame: IFrame; const APageName: string;
  const AParameter: IInspectable = nil): Boolean; overload;
/// Navigation avec une transition native choisie (glissement, zoom avant, aucune…,
/// WinUI.Motion) ; le retour arrière rejoue la même transition à l'envers
function XamlNavigate(const AFrame: IFrame; APage: TXamlPageClass; const AParameter: IInspectable;
  ATransition: TWUINavTransition): Boolean; overload;
function XamlNavigate(const AFrame: IFrame; const APageName: string; const AParameter: IInspectable;
  ATransition: TWUINavTransition): Boolean; overload;
/// Page WinUI for Delphi affichée par le Frame (nil si aucune)
function XamlCurrentPage(const AFrame: IFrame): TXamlPage;
/// Diagnostic : nombre de Frames suivis par la navigation (un abonnement chacun), et
/// nombre d'objets TXamlPage vivants. Ils redescendent à la fermeture d'une fenêtre
function XamlFrameHookCount: Integer;
function XamlPageCount: Integer;

var
  /// Rechargement à chaud des .xaml : actif en configuration Debug (DEBUG défini) ;
  /// la variable d'environnement WINUI_HOTRELOAD=1 ou 0 l'impose. Le .xaml est cherché
  /// dans WINUI_SOURCE_DIR, sinon à côté de l'exécutable et jusqu'à trois dossiers
  /// au-dessus (Win32\Debug\..\..). À régler avant la création des fenêtres.
  XamlHotReload: Boolean;

/// string -> HSTRING pour une propriété WinRT, ex. TextBlock1.Text := XS('Bonjour').
/// Le HSTRING est libéré à la fin de l'instruction.
function XS(const S: string): TWindowsString; inline;
/// HSTRING renvoyé par une propriété WinRT -> string, ex. S := XStr(TextBox1.Text).
/// Libère le HSTRING (à n'utiliser que sur une valeur renvoyée par un getter).
/// Alias de WUITakeHString (WinUI.Interop)
function XStr(H: HSTRING): string;

implementation

uses
  System.Win.ComObj, System.IOUtils, WinUI.Xaml.Lang, WinUI.Xaml.Types, WinUI.Dialogs;

{$I WinUI.Xaml.EventTable.inc}

const
  sHandlerNotFound: TXamlText = (
    EN: 'Handler %s.%s not found (published method expected)';
    FR: 'Gestionnaire %s.%s introuvable (méthode publiée attendue)';
    DE: 'Ereignisbehandlung %s.%s nicht gefunden (published-Methode erwartet)';
    JA: 'ハンドラー %s.%s が見つかりません (published メソッドが必要です)');
  sTooManyParams: TXamlText = (
    EN: '%s.%s: at most two parameters (Sender, E)';
    FR: '%s.%s : au plus deux paramètres (Sender, E)';
    DE: '%s.%s: höchstens zwei Parameter (Sender, E)';
    JA: '%s.%s: パラメーターは 2 つまでです (Sender, E)');
  sKitUnknown: TXamlText = (
    EN: '%s, line %d: unknown kit element "%s" (add the unit of its extension to the uses clause)';
    FR: '%s, ligne %d : élément du kit « %s » inconnu (ajouter l''unité de son extension à la clause uses)';
    DE: '%s, Zeile %d: unbekanntes Kit-Element „%s“ (die Unit seiner Erweiterung in die uses-Klausel aufnehmen)';
    JA: '%s、%d 行目: 不明なキット要素「%s」です (拡張機能のユニットを uses 句に追加してください)');
  sUnknownEvent: TXamlText = (
    EN: 'Unknown event %s for this element (handler %s)';
    FR: 'Événement %s inconnu pour cet élément (gestionnaire %s)';
    DE: 'Unbekanntes Ereignis %s für dieses Element (Ereignisbehandlung %s)';
    JA: 'この要素に不明なイベント %s があります (ハンドラー %s)');
  sSenderType: TXamlText = (
    EN: '%0:s.%1:s: Sender is declared %2:s, but the element is a %3:s. For a handler shared by ' +
      'several kinds of elements, declare Sender: IInspectable (like TObject in the VCL).';
    FR: '%0:s.%1:s : Sender est déclaré %2:s, mais l''élément est un %3:s. Pour un gestionnaire partagé ' +
      'par plusieurs types d''éléments, déclarez Sender: IInspectable (comme TObject en VCL).';
    DE: '%0:s.%1:s: Sender ist als %2:s deklariert, aber das Element ist ein %3:s. Für eine Ereignisbehandlung, ' +
      'die mehrere Elementtypen teilen, Sender: IInspectable deklarieren (wie TObject in der VCL).';
    JA: '%0:s.%1:s: Sender は %2:s として宣言されていますが、要素は %3:s です。複数の種類の要素で共有する' +
      'ハンドラーでは Sender: IInspectable を宣言してください (VCL の TObject と同様)。');
  sBadParamType: TXamlText = (
    EN: '%s.%s: parameter %s must be an interface (IInspectable, IButton, IRoutedEventArgs…) or a TX… wrapper (TXButton, TXRoutedEventArgs…)';
    FR: '%s.%s : le paramètre %s doit être une interface (IInspectable, IButton, IRoutedEventArgs…) ou une enveloppe TX… (TXButton, TXRoutedEventArgs…)';
    DE: '%s.%s: Parameter %s muss ein Interface (IInspectable, IButton, IRoutedEventArgs…) oder ein TX…-Wrapper (TXButton, TXRoutedEventArgs…) sein';
    JA: '%s.%s: パラメーター %s はインターフェイス (IInspectable、IButton、IRoutedEventArgs など) または TX… ラッパー (TXButton、TXRoutedEventArgs など) である必要があります');
  sResourceNotFound: TXamlText = (
    EN: 'XAML resource "%0:s" not found: add {$R *.xaml.res} to the implementation of the unit of %0:s.xaml ' +
      '(the IDE package and build.bat generate %0:s.xaml.res in the .dcu folder before compiling)';
    FR: 'Ressource XAML « %0:s » introuvable : ajoutez {$R *.xaml.res} à l''implémentation de l''unité de %0:s.xaml ' +
      '(le paquet de l''IDE et build.bat génèrent %0:s.xaml.res dans le dossier des .dcu avant la compilation)';
    DE: 'XAML-Ressource "%0:s" nicht gefunden: fügen Sie {$R *.xaml.res} dem Implementierungsteil der Unit von %0:s.xaml hinzu ' +
      '(das IDE-Package und build.bat erzeugen %0:s.xaml.res vor dem Kompilieren im .dcu-Ordner)';
    JA: 'XAML リソース "%0:s" が見つかりません: %0:s.xaml のユニットの implementation に {$R *.xaml.res} を追加してください ' +
      '(IDE パッケージと build.bat がコンパイル前に .dcu フォルダーに %0:s.xaml.res を生成します)');
  sOrphanField: TXamlText = (
    EN: '%s.%s: no element x:Name="%s" in the XAML. Save the .xaml file before compiling ' +
      '(the resource is read from disk), or remove this field.';
    FR: '%s.%s : aucun élément x:Name="%s" dans le XAML. Enregistrez le fichier .xaml avant de compiler ' +
      '(la ressource est lue sur le disque), ou retirez ce champ.';
    DE: '%s.%s: kein Element x:Name="%s" im XAML. Speichern Sie die .xaml-Datei vor dem Compilieren ' +
      '(die Ressource wird von der Festplatte gelesen) oder entfernen Sie dieses Feld.';
    JA: '%s.%s: XAML に x:Name="%s" の要素がありません。コンパイル前に .xaml ファイルを保存するか ' +
      '(リソースはディスクから読み込まれます)、このフィールドを削除してください。');
  sNoInterface: TXamlText = (
    EN: '%s.%s: element x:Name="%s" does not support %s';
    FR: '%s.%s : l''élément x:Name="%s" ne prend pas en charge %s';
    DE: '%s.%s: Element x:Name="%s" unterstützt %s nicht';
    JA: '%s.%s: 要素 x:Name="%s" は %s をサポートしていません');
  sNeedName: TXamlText = (
    EN: '%s line %d: give <%s> an x:Name to connect %s';
    FR: '%s ligne %d : donnez un x:Name à <%s> pour relier %s';
    DE: '%s Zeile %d: geben Sie <%s> einen x:Name, um %s zu verbinden';
    JA: '%0:s %1:d 行目: %3:s を接続するには <%2:s> に x:Name を付けてください');
  sElementNotFound: TXamlText = (
    EN: '%s line %d: element %s not found';
    FR: '%s ligne %d : élément %s introuvable';
    DE: '%s Zeile %d: Element %s nicht gefunden';
    JA: '%s %d 行目: 要素 %s が見つかりません');
  sDuplicateName: TXamlText = (
    EN: '%s line %d: x:Name="%s" is already used on line %d (each name must be unique)';
    FR: '%s ligne %d : x:Name="%s" est déjà employé ligne %d (chaque nom doit être unique)';
    DE: '%s Zeile %d: x:Name="%s" wird bereits in Zeile %d verwendet (jeder Name muss eindeutig sein)';
    JA: '%s %d 行目: x:Name="%s" は %d 行目で既に使われています (名前は一意である必要があります)');
  sAtLine: TXamlText = (
    EN: '%s line %d: %s';
    FR: '%s ligne %d : %s';
    DE: '%s Zeile %d: %s';
    JA: '%s %d 行目: %s');
  sNotVisual: TXamlText = (
    EN: '%s: the root <%s> is not a visual element';
    FR: '%s : la racine <%s> n''est pas un élément visuel';
    DE: '%s: das Stammelement <%s> ist kein visuelles Element';
    JA: '%s: ルート <%s> はビジュアル要素ではありません');
  sNoFrame: TXamlText = (
    EN: 'Navigation to %s: no Frame';
    FR: 'Navigation vers %s : aucun Frame';
    DE: 'Navigation zu %s: kein Frame';
    JA: '%s へのナビゲーション: Frame がありません');
  sHotReloaded: TXamlText = (EN: 'XAML reloaded: %s'; FR: 'XAML rechargé : %s'; DE: 'XAML neu geladen: %s';
    JA: 'XAML を再読み込みしました: %s');
  sHotError: TXamlText = (EN: '%0:s not reloaded: %1:s'; FR: '%0:s non rechargé : %1:s';
    DE: '%0:s nicht neu geladen: %1:s'; JA: '%0:s は再読み込みされませんでした: %1:s');
  sStoryboardNotFound: TXamlText = (
    EN: 'No Storyboard x:Key="%s" in the resources';
    FR: 'Aucun Storyboard x:Key="%s" dans les ressources';
    DE: 'Kein Storyboard x:Key="%s" in den Ressourcen';
    JA: 'リソースに Storyboard x:Key="%s" がありません');
  sNotResourceDictionary: TXamlText = (
    EN: '%0:s: the root <%1:s> is not a <ResourceDictionary>';
    FR: '%0:s : la racine <%1:s> n''est pas un <ResourceDictionary>';
    DE: '%0:s: das Stammelement <%1:s> ist kein <ResourceDictionary>';
    JA: '%0:s: ルート <%1:s> は <ResourceDictionary> ではありません');
  sHotRootChanged: TXamlText = (
    EN: '%0:s: the root changed (<%1:s> to <%2:s>), restart the application';
    FR: '%0:s : la racine a changé (<%1:s> en <%2:s>), relancez l''application';
    DE: '%0:s: das Stammelement hat sich geändert (<%1:s> zu <%2:s>), starten Sie die Anwendung neu';
    JA: '%0:s: ルートが変更されました (<%1:s> から <%2:s>)。アプリケーションを再起動してください');
  sHotNoField: TXamlText = (
    EN: '%0:s.%1:s: no element x:Name="%1:s" any more, the field keeps the previous one';
    FR: '%0:s.%1:s : plus d''élément x:Name="%1:s", le champ garde l''ancien';
    DE: '%0:s.%1:s: kein Element x:Name="%1:s" mehr, das Feld behält das vorherige';
    JA: '%0:s.%1:s: x:Name="%1:s" の要素がなくなりました。フィールドは以前の要素のままです');
  sHotWatching: TXamlText = (EN: 'hot reload: %s'; FR: 'rechargement à chaud : %s';
    DE: 'Hot Reload: %s'; JA: 'ホット リロード: %s');
  // XAML refusé par XamlReader : vue (classe) : message de WinUI
  sLoadError: TXamlText = (
    EN: '%0:s (%1:s): %2:s';
    FR: '%0:s (%1:s) : %2:s';
    DE: '%0:s (%1:s): %2:s';
    JA: '%0:s (%1:s): %2:s');
  sPageExpected: TXamlText = (
    EN: '%s: root <Page> expected (found <%s>)';
    FR: '%s : racine <Page> attendue (trouvé <%s>)';
    DE: '%s: Stammelement <Page> erwartet (gefunden: <%s>)';
    JA: '%s: ルート <Page> が必要です (<%s> が見つかりました)');

var
  GMainWindow: TXamlWindow;
  GPageNames: TDictionary<string, TXamlPageClass>;    // nom court -> classe
  GPages: TList<TXamlPage>;
  // TXamlFrameHook, une référence comptée chacun (_AddRef / _Release) : quand il ne
  // reste qu'elle, le Frame a été détruit (il ne garde plus ses gestionnaires)
  GFrameHooks: TList<TObject>;
  GWindows: TObjectList<TXamlWindow>;
  GRtti: TRttiContext;

type
  // Vtable d'un délégué WinRT : IUnknown puis Invoke(sender, args)
  IXamlInvoke = interface(IUnknown)
  ['{0E7C2F35-6B3A-4E61-9C5D-2B7E9A4F1C80}']
    function Invoke(Sender, Args: Pointer): HResult; stdcall;
  end;

  // Délégué générique : répond à l'IID du délégué attendu par l'événement et
  // appelle une méthode Delphi par RTTI
  TXamlDelegate = class(TObject, IXamlInvoke)
  private
    FRefCount: Integer;
    FIid: TGUID;
    FTarget: TObject;      // nil : vue libérée, l'événement est ignoré
    FMethod: TRttiMethod;
  public
    constructor Create(const AIid: TGUID; ATarget: TObject; AMethod: TRttiMethod);
    function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
    function _AddRef: Integer; stdcall;
    function _Release: Integer; stdcall;
    function Invoke(Sender, Args: Pointer): HResult; stdcall;
  end;

  TAddEventFunc = function(This: Pointer; Handler: Pointer; out Token: Int64): HResult; stdcall;

{ TXamlDelegate }

constructor TXamlDelegate.Create(const AIid: TGUID; ATarget: TObject; AMethod: TRttiMethod);
begin
  inherited Create;
  FIid := AIid;
  FTarget := ATarget;
  FMethod := AMethod;
end;

function TXamlDelegate.QueryInterface(const IID: TGUID; out Obj): HResult;
begin
  if IsEqualGUID(IID, FIid) or IsEqualGUID(IID, IUnknown) or IsEqualGUID(IID, IXamlInvoke) or
    IsEqualGUID(IID, IWUIAgileObject) then
  begin
    // Obj peut contenir n'importe quoi (appelant natif) : écrit sans relâcher l'ancien contenu
    Pointer(Obj) := Pointer(IXamlInvoke(Self));
    _AddRef;
    Result := S_OK;
  end
  else
  begin
    Pointer(Obj) := nil;
    Result := E_NOINTERFACE;
  end;
end;

function TXamlDelegate._AddRef: Integer;
begin
  Result := AtomicIncrement(FRefCount);
end;

function TXamlDelegate._Release: Integer;
begin
  Result := AtomicDecrement(FRefCount);
  if Result = 0 then
    Destroy;
end;

// Enveloppe TX… de WinUI.Xaml.Controls (TXComboBox, TXRoutedEventArgs…) : record dont le
// premier champ FObj est l'interface par défaut. Rend ce champ, nil pour un autre type
function WrapperObjField(AType: TRttiType): TRttiField;
begin
  Result := nil;
  if (AType is TRttiRecordType) and AType.Name.StartsWith('TX') then
  begin
    var Fields := TRttiRecordType(AType).GetFields;
    if (Length(Fields) > 0) and (Fields[0].Name = 'FObj') and (Fields[0].FieldType is TRttiInterfaceType) then
      Result := Fields[0];
  end;
end;

// Enveloppe neuve (interfaces en cache vides) de type AType autour de AIntf
function WrapperValue(AType: TRttiType; AObjField: TRttiField; const AIntf: TValue): TValue;
begin
  TValue.Make(nil, AType.Handle, Result);
  AObjField.SetValue(Result.GetReferenceToRawData, AIntf);
end;

// Valeur d'un paramètre de la méthode : le pointeur reçu, converti vers le type
// d'interface déclaré, ou dans son enveloppe TX… (E: TXRoutedEventArgs)
function ParamValue(AParam: TRttiParameter; ARaw: Pointer): TValue;
begin
  var ObjField := WrapperObjField(AParam.ParamType);
  if ObjField = nil then
    Result := XamlAsInterface(IInspectable(ARaw), AParam.ParamType.Handle)
  else
    Result := WrapperValue(AParam.ParamType, ObjField,
      XamlAsInterface(IInspectable(ARaw), ObjField.FieldType.Handle));
end;

function TXamlDelegate.Invoke(Sender, Args: Pointer): HResult;
var
  Params: TArray<TRttiParameter>;
  Values: TArray<TValue>;
begin
  Result := S_OK;
  if FTarget = nil then
    Exit;
  try
    Params := FMethod.GetParameters;
    SetLength(Values, Length(Params));
    if Length(Params) > 0 then
      Values[0] := ParamValue(Params[0], Sender);
    if Length(Params) > 1 then
      Values[1] := ParamValue(Params[1], Args);
    FMethod.Invoke(FTarget, Values);
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

// Nom court de la classe WinRT d'un objet (MenuFlyoutItem…), '?' si inconnu
function RuntimeClassShortName(const AObj: IInspectable): string;
var
  H: HSTRING;
begin
  Result := '?';
  if (AObj <> nil) and Succeeded(AObj.GetRuntimeClassName(H)) then
  begin
    Result := WUITakeHString(H);
    Result := Result.Substring(Result.LastIndexOf('.') + 1);
  end;
end;

// Sender déclaré d'un type précis (TXButton, IButton) : l'élément doit l'être, sinon
// erreur claire au chargement (comme l'inspecteur de la VCL refuse un gestionnaire
// incompatible). IInspectable (l'équivalent du TObject de la VCL) accepte tout élément
procedure CheckSenderType(const AElement: IInspectable; AType: TRttiType; const AClass, AMethod: string);
var
  Intf: IInterface;
begin
  var ObjField := WrapperObjField(AType);
  var IntfType: TRttiInterfaceType;
  if ObjField <> nil then
    IntfType := TRttiInterfaceType(ObjField.FieldType)
  else if AType is TRttiInterfaceType then
    IntfType := TRttiInterfaceType(AType)
  else
    Exit;
  var Guid := IntfType.GUID;
  if IsEqualGUID(Guid, TGUID.Empty) or IsEqualGUID(Guid, IInspectable) or IsEqualGUID(Guid, IInterface) or
    Succeeded(AElement.QueryInterface(Guid, Intf)) then
    Exit;
  raise EXamlError.CreateFmt(XT(sSenderType), [AClass, AMethod, AType.Name, RuntimeClassShortName(AElement)]);
end;

procedure XamlAddHandler(const AElement: IInspectable; const AEventName: string;
  ATarget: TObject; const AMethodName: string);
var
  Method: TRttiMethod;
  Iface: Pointer;
  Handler: IXamlInvoke;
  Token: Int64;
  Add: TAddEventFunc;
begin
  Method := GRtti.GetType(ATarget.ClassType).GetMethod(AMethodName);
  if Method = nil then
    raise EXamlError.CreateFmt(XT(sHandlerNotFound), [ATarget.ClassName, AMethodName]);
  if Length(Method.GetParameters) > 2 then
    raise EXamlError.CreateFmt(XT(sTooManyParams), [ATarget.ClassName, AMethodName]);
  // le pointeur reçu est un objet WinRT : seul un paramètre interface peut le recevoir
  for var P in Method.GetParameters do
    if not (P.ParamType is TRttiInterfaceType) and (WrapperObjField(P.ParamType) = nil) then
      raise EXamlError.CreateFmt(XT(sBadParamType), [ATarget.ClassName, AMethodName, P.Name]);
  // Sender typé (TXButton, IButton) : vérifié dès le branchement, pas au premier événement
  if Length(Method.GetParameters) > 0 then
    CheckSenderType(AElement, Method.GetParameters[0].ParamType, ATarget.ClassName, AMethodName);
  for var Info in XamlEventTable do
    if (Info.Name = AEventName) and Succeeded(AElement.QueryInterface(Info.Iid, Iface)) then
    begin
      try
        var D := TXamlDelegate.Create(Info.DelegateIid, ATarget, Method);
        Handler := D;
        @Add := PPointerArray(PPointer(Iface)^)^[Info.Slot];
        OleCheck(Add(Iface, Pointer(Handler), Token));
        // la vue garde ses délégués pour les désarmer à sa libération
        if ATarget is TXamlView then
        begin
          var View := TXamlView(ATarget);
          if View.FDelegates = nil then
            View.FDelegates := TList<TObject>.Create;
          D._AddRef;
          View.FDelegates.Add(D);
        end;
      finally
        IUnknown(Iface)._Release;
      end;
      Exit;
    end;
  raise EXamlError.CreateFmt(XT(sUnknownEvent), [AEventName, AMethodName]);
end;

function XS(const S: string): TWindowsString;
begin
  Result := TWindowsString(S);
end;

function XStr(H: HSTRING): string;
begin
  Result := WUITakeHString(H);
end;

// Texte UTF-8 d'une ressource RCDATA
function XamlResourceText(const AName: string): string;
var
  RS: TResourceStream;
  Bytes: TBytes;
begin
  if FindResource(HInstance, PChar(AName), RT_RCDATA) = 0 then
    raise EXamlError.CreateFmt(XT(sResourceNotFound), [AName]);
  RS := TResourceStream.Create(HInstance, AName, RT_RCDATA);
  try
    SetLength(Bytes, RS.Size);
    RS.ReadBuffer(Bytes, RS.Size);
  finally
    RS.Free;
  end;
  Result := TEncoding.UTF8.GetString(Bytes);
end;

// Journal du rechargement à chaud : sortie de débogage (journal d'événements de l'IDE)
procedure XamlHotLog(const AText: string);
begin
  OutputDebugString(PChar(XamlLabel('WinUI for Delphi', AText)));
end;

// Champ lié à un élément : interface (IComboBox…), AWrapObj nil, ou enveloppe TX… de
// WinUI.Xaml.Controls (TXComboBox…) : record dont le premier champ FObj (AWrapObj) est
// l'interface par défaut. AIntf : l'interface demandée à l'élément. False : autre champ.
function ElementField(AField: TRttiField; out AIntf: TRttiInterfaceType; out AWrapObj: TRttiField): Boolean;
begin
  AIntf := nil;
  AWrapObj := nil;
  if AField.FieldType is TRttiInterfaceType then
    AIntf := TRttiInterfaceType(AField.FieldType)
  else
  begin
    AWrapObj := WrapperObjField(AField.FieldType);
    if AWrapObj <> nil then
      AIntf := TRttiInterfaceType(AWrapObj.FieldType);
  end;
  Result := AIntf <> nil;
end;

// Champs interface ou enveloppe TX… (voir ElementField) des classes dérivées de ABase
// <- éléments de même x:Name.
// ALenient (rechargement à chaud) : un champ sans élément garde l'ancien, noté au journal
procedure XamlBindNames(ATarget: TObject; ABase: TClass; const ARoot: IFrameworkElement;
  ALenient: Boolean = False);
var
  Obj: IInspectable;
  Intf: IInterface;
  V: TValue;
  IntfType: TRttiInterfaceType;
  WrapObj: TRttiField;
begin
  for var F in GRtti.GetType(ATarget.ClassType).GetFields do
  begin
    // champs du kit (TXamlView, TXamlWindow…) : pas des éléments
    if ABase.InheritsFrom(F.Parent.AsInstance.MetaclassType) or not ElementField(F, IntfType, WrapObj) then
      Continue;
    Obj := ARoot.FindName(TWindowsString(F.Name));
    if Obj = nil then
    begin
      // champ de contrôle sans élément : erreur claire plutôt qu'un nil plus tard
      // (FNom = champ privé du code, laissé tel quel)
      var Name := F.Name;
      var IsPrivate := (Length(Name) > 1) and (Name[1] = 'F') and CharInSet(Name[2], ['A'..'Z']);
      if not IsPrivate and ((WrapObj <> nil) or SameText(IntfType.Name, 'IInspectable') or
        IntfType.DeclaringUnitName.StartsWith('Winapi.Microsoft.UI.', True)) then
        if ALenient then
          XamlHotLog(Format(XT(sHotNoField), [ATarget.ClassName, Name]))
        else
          raise EXamlError.CreateFmt(XT(sOrphanField), [ATarget.ClassName, Name, Name]);
      Continue;
    end;
    var Guid := IntfType.GUID;
    if IsEqualGUID(Guid, TGUID.Empty) then
      Intf := Obj
    else if Failed(Obj.QueryInterface(Guid, Intf)) then
    begin
      var Msg := Format(XT(sNoInterface), [ATarget.ClassName, F.Name, F.Name, F.FieldType.Name]);
      if not ALenient then
        raise EXamlError.Create(Msg);
      XamlHotLog(Msg);
      Continue;
    end;
    if WrapObj = nil then
      TValue.Make(@Intf, F.FieldType.Handle, V)
    else
    begin
      var IV: TValue;
      TValue.Make(@Intf, IntfType.Handle, IV);
      V := WrapperValue(F.FieldType, WrapObj, IV);
    end;
    F.SetValue(ATarget, V);
  end;
end;

// Gestionnaires du XAML <- méthodes publiées de même nom ; AWindow reçoit les
// événements de la racine <Window>, ARoot ceux d'une autre racine, ANames donne les
// éléments nommés. ALenient (rechargement à chaud) : une erreur est notée, les autres
// gestionnaires sont reliés
procedure XamlBindEvents(ATarget: TObject; const APrepared: TXamlPrepared;
  const ARoot, ANames: IFrameworkElement; const AWindow: IInspectable; const AResName: string;
  ALenient: Boolean = False);
var
  Target: IInspectable;
begin
  for var Ev in APrepared.Events do
    try
      if Ev.IsRoot and (APrepared.RootKind = xrkWindow) then
        Target := AWindow                       // événement de la fenêtre (Closed, Activated…)
      else if Ev.IsRoot then
        Target := ARoot
      else if Ev.ElementName <> '' then
        Target := ANames.FindName(TWindowsString(Ev.ElementName))
      else
        raise EXamlError.CreateFmt(XT(sNeedName), [AResName, Ev.Line, Ev.ElementType, Ev.Handler]);
      if Target = nil then
        raise EXamlError.CreateFmt(XT(sElementNotFound), [AResName, Ev.Line, Ev.ElementName]);
      try
        XamlAddHandler(Target, Ev.EventName, ATarget, Ev.Handler);
      except
        on E: Exception do
          raise EXamlError.CreateFmt(XT(sAtLine), [AResName, Ev.Line, E.Message]);
      end;
    except
      on E: Exception do
        if ALenient then
          XamlHotLog(E.Message)
        else
          raise;
    end;
end;

{ Rechargement à chaud }

type
  /// Dictionnaire partagé (TXamlApplication.AddResources) dont le .xaml est surveillé
  TXamlHotStyles = record
    Name: string;
    FileName: string;
    Stamp: TDateTime;
    Size: Int64;
  end;

var
  GHotViews: TList<TXamlView>;   // vues dont le .xaml est surveillé
  GHotStyles: TList<TXamlHotStyles>;
  GHotTimer: UINT_PTR;

procedure ReloadStyles(const AName, AFileName: string); forward;

// Rechargement après l'appel en cours (paramètres capturés, pas la variable de boucle)
procedure QueueStylesReload(const AName, AFileName: string);
begin
  WUIRunLater(
    procedure
    begin
      ReloadStyles(AName, AFileName);
    end);
end;

// .xaml du projet : WINUI_SOURCE_DIR, sinon à côté de l'exécutable ou jusqu'à trois
// dossiers au-dessus (Projet\Win32\Debug\Projet.exe)
function FindXamlSourceFile(const AName: string): string;
begin
  var Dir := GetEnvironmentVariable('WINUI_SOURCE_DIR');
  if (Dir <> '') and FileExists(TPath.Combine(Dir, AName + '.xaml')) then
    Exit(TPath.Combine(Dir, AName + '.xaml'));
  Dir := ExtractFileDir(ParamStr(0));
  for var Level := 0 to 3 do
  begin
    var F := TPath.Combine(Dir, AName + '.xaml');
    if FileExists(F) then
      Exit(F);
    var Up := ExtractFileDir(Dir);
    if (Up = '') or SameText(Up, Dir) then
      Break;
    Dir := Up;
  end;
  Result := '';
end;

// Rechargement après l'appel en cours (la vue a pu être libérée entre-temps : son
// témoin de vie, pas une recherche de l'adresse, qui peut être réutilisée)
procedure QueueHotReload(AView: TXamlView);
begin
  WUIRunLater(
    procedure
    begin
      AView.HotReload;
    end, AView.GetAlive);
end;

// Toutes les 300 ms : .xaml enregistrés depuis (date et taille)
procedure HotTimerProc(Wnd: HWND; Msg: UINT; Id: UINT_PTR; Time: DWORD); stdcall;
begin
  // dictionnaires partagés d'abord : les vues rechargées ensuite en profitent
  if GHotStyles <> nil then
    for var I := 0 to GHotStyles.Count - 1 do
      try
        var S := GHotStyles[I];
        if not TFile.Exists(S.FileName) then
          Continue;
        var Stamp := TFile.GetLastWriteTime(S.FileName);
        var Size := TFile.GetSize(S.FileName);
        if (Stamp = S.Stamp) and (Size = S.Size) then
          Continue;
        S.Stamp := Stamp;
        S.Size := Size;
        GHotStyles[I] := S;
        QueueStylesReload(S.Name, S.FileName);
      except
        // fichier verrouillé un instant : nouvel essai au tour suivant
      end;
  if GHotViews = nil then
    Exit;
  for var V in GHotViews.ToArray do
    try
      if not TFile.Exists(V.FSourceFile) then
        Continue;
      var Stamp := TFile.GetLastWriteTime(V.FSourceFile);
      var Size := TFile.GetSize(V.FSourceFile);
      if (Stamp = V.FSourceStamp) and (Size = V.FSourceSize) then
        Continue;
      V.FSourceStamp := Stamp;
      V.FSourceSize := Size;
      QueueHotReload(V);
    except
      // fichier verrouillé un instant : nouvel essai au tour suivant
    end;
end;

procedure StopHotReload;
begin
  if GHotTimer <> 0 then
    KillTimer(0, GHotTimer);
  GHotTimer := 0;
  FreeAndNil(GHotViews);
  FreeAndNil(GHotStyles);
end;

// Dictionnaire partagé enregistré : remplacé dans les ressources de l'application, puis
// les vues surveillées sont rechargées (les {StaticResource} se résolvent au chargement)
procedure ReloadStyles(const AName, AFileName: string);
var
  Text: string;
begin
  try
    Text := XamlReadTextFile(AFileName);
  except
    Exit;   // en cours d'écriture : le tour suivant le verra (date changée)
  end;
  try
    var P := PrepareXaml(Text);
    if P.RootKind <> xrkResourceDictionary then
      raise EXamlError.CreateFmt(XT(sNotResourceDictionary), [ExtractFileName(AFileName), P.RootTag]);
    WUISetAppResources('xaml:' + AName, P.Xaml);
    XamlHotLog(Format(XT(sHotReloaded), [ExtractFileName(AFileName)]));
  except
    on E: Exception do
    begin
      // XAML en erreur : l'ancien dictionnaire reste
      XamlHotLog(Format(XT(sHotError), [ExtractFileName(AFileName), E.Message]));
      Exit;
    end;
  end;
  // pages seulement : recharger une fenêtre recréerait sa NavigationView et son Frame,
  // et la page affichée serait perdue (une fenêtre se recharge quand son .xaml change)
  if GHotViews <> nil then
    for var V in GHotViews.ToArray do
      if V is TXamlPage then
        QueueHotReload(V);
end;

// Nom (x:Name) en double : WinUI le charge sans rien dire, et l'un des deux éléments
// échappe au code-behind ; erreur claire, avec les deux lignes
procedure CheckNameClashes(const AXaml, AResName: string);
begin
  var Clashes := XamlNameClashes(AXaml);
  if Clashes <> nil then
    raise EXamlError.CreateFmt(XT(sDuplicateName), [AResName, Clashes[0].Line, Clashes[0].Name,
      Clashes[0].FirstLine]);
end;

{ TXamlView }

// Créé au premier besoin (pendant la construction) ; tué dans Destroy : les
// gestionnaires WinUI et les appels différés qui le portent n'appellent plus la vue
function TXamlView.GetAlive: IWUIAlive;
begin
  if FAlive = nil then
    FAlive := WUINewAlive;
  Result := FAlive;
end;

procedure TXamlView.BeforeDestruction;
begin
  if FAlive <> nil then
    FAlive.Kill;
  DetachKitObjects;
  DisarmDelegates;
  ReleaseItemsSources;
  inherited;
end;

destructor TXamlView.Destroy;
begin
  // déjà fait par BeforeDestruction, sauf constructeur en échec (Destroy appelé seul)
  if FAlive <> nil then
    FAlive.Kill;
  if GHotViews <> nil then
    GHotViews.Remove(Self);
  DisarmDelegates;
  ReleaseItemsSources;
  FreeAndNil(FKitObjects);   // détachés par BeforeDestruction
  inherited;
end;

// Listes et modèles de vue Delphi (TXamlList, TXamlViewModel : IXamlObjectRef) posés en
// ItemsSource dans la vue : WinUI les garde (conteneurs d'éléments, abonnements des
// liaisons) bien après la libération de l'objet Delphi de la vue. Rendus ici ; les
// ItemsSource posés par WinUI lui-même (gabarits) ne sont pas touchés. La vue est
// libérée moteur XAML actif (ReleaseAll, fermeture d'une fenêtre, page sortie du Frame)
procedure TXamlView.ReleaseItemsSources;
const
  IID_XamlObjectRef: TGUID = '{6B7A2E5C-3D41-4F0B-9C8E-1A2B3C4D5E6F}';   // WinUI.Xaml.Binding

  procedure Visit(const D: IDependencyObject; ADepth: Integer);
  var
    IC: IItemsControl;
    Ref: IInterface;
  begin
    if (D = nil) or (ADepth > 96) then
      Exit;
    if Supports(D, IItemsControl, IC) and (IC.ItemsSource <> nil) and
      Supports(IC.ItemsSource, IID_XamlObjectRef, Ref) then
      IC.ItemsSource := nil;
    for var I := 0 to TVisualTreeHelper.GetChildrenCount(D) - 1 do
      Visit(TVisualTreeHelper.GetChild(D, I), ADepth + 1);
  end;

begin
  if FContent = nil then
    Exit;
  try
    Visit(FContent as IDependencyObject, 0);
  except
    // moteur XAML arrêté ou arbre en cours de destruction : rien à rendre
  end;
end;

// Événements encore abonnés dans WinUI : ils n'appellent plus cet objet
procedure TXamlView.DisarmDelegates;
begin
  if FDelegates = nil then
    Exit;
  for var D in FDelegates do
  begin
    TXamlDelegate(D).FTarget := nil;
    TXamlDelegate(D)._Release;
  end;
  FreeAndNil(FDelegates);
end;

procedure TXamlView.BindAll(ALenient: Boolean);
begin
end;

{ Éléments du kit }

var
  GKitObjectClasses: TDictionary<string, TXamlKitObjectClass>;
  GKitBehaviors: TDictionary<string, TXamlKitBehavior>;

procedure XamlRegisterKitObject(const AKind: string; AClass: TXamlKitObjectClass);
begin
  if GKitObjectClasses = nil then
    GKitObjectClasses := TDictionary<string, TXamlKitObjectClass>.Create;
  GKitObjectClasses.AddOrSetValue(AKind, AClass);
end;

procedure XamlUnregisterKitObject(const AKind: string);
begin
  if GKitObjectClasses <> nil then
    GKitObjectClasses.Remove(AKind);
end;

procedure XamlRegisterKitBehavior(const AKind: string; ABehavior: TXamlKitBehavior);
begin
  if GKitBehaviors = nil then
    GKitBehaviors := TDictionary<string, TXamlKitBehavior>.Create;
  GKitBehaviors.AddOrSetValue(AKind, ABehavior);
end;

constructor TXamlKitObject.Create;
begin
  inherited Create;
end;

procedure TXamlKitObject.Detach;
begin
end;

procedure TXamlView.ApplyKit(ALenient: Boolean);
var
  El: IFrameworkElement;
  Behavior: TXamlKitBehavior;
  Cls: TXamlKitObjectClass;
  Obj: TXamlKitObject;
begin
  for var K in FPrepared.Kit do
    try
      if not Supports(FNameRoot.FindName(TWindowsString(K.Name)), IFrameworkElement, El) then
        Continue;
      if (GKitBehaviors <> nil) and GKitBehaviors.TryGetValue(K.Kind, Behavior) then
        Behavior(El, K)
      else if (GKitObjectClasses <> nil) and GKitObjectClasses.TryGetValue(K.Kind, Cls) then
      begin
        if FKitObjects = nil then
          FKitObjects := TObjectDictionary<string, TXamlKitObject>.Create([doOwnsValues]);
        if not FKitObjects.TryGetValue(K.Name, Obj) then
        begin
          Obj := Cls.Create;
          FKitObjects.Add(K.Name, Obj);
          // champ de la vue du même nom, d'un type compatible
          var F := GRtti.GetType(ClassType).GetField(K.Name);
          if (F <> nil) and (F.FieldType is TRttiInstanceType) and
            Obj.InheritsFrom(TRttiInstanceType(F.FieldType).MetaclassType) then
            F.SetValue(Self, Obj);
        end;
        Obj.Attach(El, K);
      end
      else
        raise EXamlError.CreateFmt(XT(sKitUnknown), [XamlResourceName, K.Line, K.Kind]);
    except
      on E: Exception do
        if ALenient then
          XamlHotLog(E.Message)
        else
          raise;
    end;
end;

procedure TXamlView.DetachKitObjects;
begin
  if FKitObjects = nil then
    Exit;
  for var Obj in FKitObjects.Values do
    try
      Obj.Detach;
    except
      // libération : la suite se fait quand même
    end;
end;

function TXamlView.SwapRoot(const ARoot: IInspectable; const APrepared: TXamlPrepared): Boolean;
begin
  Result := False;
end;

procedure TXamlView.Reloaded;
begin
  if FDataContext = nil then
    Loaded;
end;

// Rechargement à chaud : le .xaml retenu par LoadView est surveillé
procedure TXamlView.WatchSource;
begin
  if FSourceFile = '' then
    Exit;
  if GHotViews = nil then
    GHotViews := TList<TXamlView>.Create;
  GHotViews.Add(Self);
  if GHotTimer = 0 then
    GHotTimer := SetTimer(0, 0, 300, @HotTimerProc);
  XamlHotLog(Format(XT(sHotWatching), [FSourceFile]));
end;

procedure TXamlView.HotReload;
var
  Obj: IInspectable;
  Err: string;
  Line, Col: Integer;
begin
  var Name: string;
  var Text: string;
  if FSourceFile = '' then
  begin
    // pas de .xaml surveillé : le XAML d'origine (rechargement demandé par le code)
    Name := XamlResourceName;
    Text := XamlSource;
  end
  else
  begin
    Name := ExtractFileName(FSourceFile);
    try
      Text := XamlReadTextFile(FSourceFile);
    except
      FSourceStamp := 0;   // en cours d'écriture : nouvel essai au tour suivant
      Exit;
    end;
  end;
  try
    var Prepared := PrepareXaml(Text);
    if XamlLocalName(Prepared.RootTag) <> XamlLocalName(FPrepared.RootTag) then
    begin
      XamlHotLog(Format(XT(sHotRootChanged), [Name, FPrepared.RootTag, Prepared.RootTag]));
      Exit;
    end;
    CheckNameClashes(Text, Name);   // noté au journal, l'ancien contenu reste
    // XAML en erreur : l'ancien contenu reste
    if not LoadXaml(Prepared.Xaml, Obj, Err, Line, Col) then
    begin
      XamlHotLog(Format(XT(sHotError), [Name, Err]));
      Exit;
    end;
    if not SwapRoot(Obj, Prepared) then
    begin
      // page hors de l'écran (dans le cache du Frame) : à son prochain affichage
      FReloadPending := True;
      Exit;
    end;
    FReloadPending := False;
    DisarmDelegates;
    FPrepared := Prepared;
    if FDataContext <> nil then
      FContent.DataContext := FDataContext;
    BindAll(True);
    Reloaded;
    XamlHotLog(Format(XT(sHotReloaded), [Name]));
  except
    on E: Exception do
      XamlHotLog(Format(XT(sHotError), [Name, E.Message]));
  end;
end;

function TXamlView.LoadView: IInspectable;
var
  Err: string;
  Line, Col: Integer;
begin
  var Source := XamlSource;
  // rechargement à chaud : le .xaml du projet (plus récent que la ressource s'il a été
  // enregistré depuis la compilation), si XamlSource est la ressource et qu'il décrit
  // la même vue (même racine, même x:Class)
  if XamlHotReload then
    try
      var F := FindXamlSourceFile(XamlResourceName);
      if (F <> '') and (Source = XamlResourceText(XamlResourceName)) then
      begin
        var Text := XamlReadTextFile(F);
        var P := PrepareXaml(Text);
        var R := PrepareXaml(Source);
        if (P.ClassName = R.ClassName) and (XamlLocalName(P.RootTag) = XamlLocalName(R.RootTag)) then
        begin
          Source := Text;
          FSourceFile := F;
          FSourceStamp := TFile.GetLastWriteTime(F);
          FSourceSize := TFile.GetSize(F);
        end;
      end;
    except
      // fichier illisible : la ressource
    end;
  FPrepared := PrepareXaml(Source);
  CheckNameClashes(Source, XamlResourceName);
  if not LoadXaml(FPrepared.Xaml, Result, Err, Line, Col) then
    raise EXamlError.CreateFmt(XT(sLoadError), [XamlResourceName, ClassName, Err]);
end;

// Nom de la classe sans son T : ressource XAML par défaut et nom court des pages
function ClassShortName(AClass: TClass): string;
begin
  Result := AClass.ClassName;
  if Result.StartsWith('T') then
    Delete(Result, 1, 1);
end;

function TXamlView.XamlResourceName: string;
begin
  Result := ClassShortName(ClassType);
end;

function TXamlView.XamlSource: string;
begin
  Result := XamlResourceText(XamlResourceName);
end;

procedure TXamlView.Loaded;
begin
end;

function TXamlView.FindName(const AName: string): IInspectable;
begin
  Result := FNameRoot.FindName(TWindowsString(AName));
end;

function TXamlView.Storyboard(const AName: string): Animation_IStoryboard;
begin
  // page : ses ressources (Page.Resources) sont sur la racine, au-dessus du contenu
  Result := WUIFindStoryboard(FNameRoot, AName);
  if (Result = nil) and (FContent <> nil) then
    Result := WUIFindStoryboard(FContent, AName);
  if Result = nil then
    raise EXamlError.CreateFmt(XT(sStoryboardNotFound), [AName]);
end;

procedure TXamlView.SetDataContext(const Value: IInspectable);
begin
  FDataContext := Value;
  if FContent <> nil then
    FContent.DataContext := Value;
end;

{ TXamlWindow }

constructor TXamlWindow.Create;
begin
  inherited Create;
  BuildWindow;
  BindAll(False);
  Loaded;
  WatchSource;
  // dans la liste seulement une fois construite : une erreur du constructeur libère
  // l'objet une seule fois (par Delphi)
  if GWindows = nil then
    GWindows := TObjectList<TXamlWindow>.Create(True);
  GWindows.Add(Self);
end;

destructor TXamlWindow.Destroy;
begin
  if GWindows <> nil then
    GWindows.Extract(Self);
  if GMainWindow = Self then
    GMainWindow := nil;
  inherited;
end;

procedure TXamlWindow.BuildWindow;
var
  Obj: IInspectable;
begin
  Obj := LoadView;
  if not Supports(Obj, IFrameworkElement, FContent) then
    raise EXamlError.CreateFmt(XT(sNotVisual), [XamlResourceName, FPrepared.RootTag]);
  FNameRoot := FContent;
  FWindowOuter := TInspectableObject.Create;
  FWindow := TWindow.Factory.CreateInstance(FWindowOuter, FWindowInner);
  FWindow.Content := FContent as IUIElement;
  FHandle := WUIWindowHandle(FWindowInner);
  if FHandle = 0 then
    FHandle := WUIWindowHandle(FWindow);
  // barre de titre native au thème effectif du contenu (RequestedTheme de la racine)
  WUIFollowContentTheme(FWindowInner, FWindow, FContent);
  if FPrepared.Title <> '' then
    FWindow.Title := TWindowsString(FPrepared.Title);
  if FPrepared.Backdrop <> '' then
    ApplyBackdrop(FPrepared.Backdrop);
  FWindow.add_Closed(TWUIWindowClosedHandler.Create(
    function: Boolean
    begin
      Result := False;
      try
        Closed;
      finally
        WindowClosed;
      end;
    end, GetAlive));   // objet Delphi déjà libéré : plus rien n'est appelé
end;

// Fond de la fenêtre (Window.SystemBackdrop : Mica…) ; vide : aucun
procedure TXamlWindow.ApplyBackdrop(const ABackdrop: string);
var
  W2: IWindow2;
begin
  if not Supports(FWindowInner, IWindow2, W2) and not Supports(FWindow, IWindow2, W2) then
    Exit;
  try
    if ABackdrop = '' then
      W2.SystemBackdrop := nil
    else
      W2.SystemBackdrop := WUILoadXaml(ABackdrop) as ISystemBackdrop;
  except
    // Mica indisponible (Windows 10) : fond uni
  end;
end;

procedure TXamlWindow.BindAll(ALenient: Boolean);
begin
  XamlBindNames(Self, TXamlWindow, FNameRoot, ALenient);
  ApplyKit(ALenient);
  XamlBindEvents(Self, FPrepared, FContent, FNameRoot, FWindow, XamlResourceName, ALenient);
end;

// Rechargement : nouveau contenu de la fenêtre ; titre et fond suivent le XAML
function TXamlWindow.SwapRoot(const ARoot: IInspectable; const APrepared: TXamlPrepared): Boolean;
var
  NewContent: IFrameworkElement;
begin
  Result := True;
  if not Supports(ARoot, IFrameworkElement, NewContent) then
    raise EXamlError.CreateFmt(XT(sNotVisual), [XamlResourceName, APrepared.RootTag]);
  FWindow.Content := NewContent as IUIElement;
  FContent := NewContent;
  FNameRoot := NewContent;
  // rechargé pendant un blocage (fenêtre modale ou d'attente) : le nouveau contenu
  // reste sans clic jusqu'au déblocage
  if FInputBlocked then
    FHitTestBefore := WUISetContentInputBlocked(FContent, True);
  WUIFollowContentTheme(FWindowInner, FWindow, FContent);
  if (APrepared.Title <> FPrepared.Title) and (APrepared.Title <> '') then
    FWindow.Title := TWindowsString(APrepared.Title);
  if APrepared.Backdrop <> FPrepared.Backdrop then
    ApplyBackdrop(APrepared.Backdrop);
end;

// Contenu sans clic ou rendu aux clics, avec sa valeur d'IsHitTestVisible d'origine
// (le XAML peut l'avoir mise à False)
procedure TXamlWindow.SetInputBlocked(ABlocked: Boolean);
begin
  if ABlocked = FInputBlocked then
    Exit;
  if FContent <> nil then
    if ABlocked then
      FHitTestBefore := WUISetContentInputBlocked(FContent, True)
    else
      WUISetContentInputBlocked(FContent, False, FHitTestBefore);
  FInputBlocked := ABlocked;
end;

// Fenêtre XAML désactivée par une fenêtre modale ou d'attente (WinUI.Forms) : contenu
// sans clic jusqu'à sa désactivation, après la sortie de la souris
function XamlInputBlocker(AWnd: HWND; ABlocked: Boolean): Boolean;
begin
  Result := False;
  if GWindows <> nil then
    for var W in GWindows do
      if (W.FHandle = AWnd) and (W.FContent <> nil) then
      begin
        W.SetInputBlocked(ABlocked);
        Exit(True);
      end;
end;

// Hôte des dialogues de WinUI.Dialogs : la fenêtre XAML au premier plan ; AAny : à
// défaut, la plus récente encore affichée
function XamlDialogHost(AForeground: HWND; AAny: Boolean; out AHost: TWUIDialogHost): Boolean;
var
  Win: TXamlWindow;
begin
  AHost := Default(TWUIDialogHost);
  Win := nil;
  if GWindows <> nil then
    for var W in GWindows do
      if (W.FHandle <> 0) and (W.FContent <> nil) then
        if AAny then
        begin
          if IsWindowVisible(W.FHandle) then
            Win := W;   // la plus récente : la dernière de la liste
        end
        else if W.FHandle = AForeground then
          Win := W;
  Result := Win <> nil;
  if not Result then
    Exit;
  AHost.Wnd := Win.FHandle;
  AHost.Root := Win.FContent as IUIElement;
  // un popup ne suit pas le RequestedTheme de la racine : celui-ci lui est donné
  AHost.Theme := Win.FContent.RequestedTheme;
end;

procedure ReleaseFrameHooks; forward;
procedure UnhookFrames(ARootId: Pointer); forward;
procedure FreeWindowPages(ARootId: Pointer); forward;

// Pages, fenêtres et leurs objets WinUI libérés tant que le moteur XAML tourne :
// une Page détruite après son arrêt plante (DirectUI::Page::~Page). Appelée à la
// fermeture de la fenêtre principale, à la fin de TXamlApplication.Run et à l'arrêt
// des îlots d'une application VCL (WUIShutdownIslands)
procedure ReleaseAll;
begin
  StopHotReload;
  ReleaseFrameHooks;
  while (GPages <> nil) and (GPages.Count > 0) do
    GPages.Last.Free;
  GMainWindow := nil;
  FreeAndNil(GWindows);
end;

procedure TXamlWindow.Closed;
begin
end;

// Après Closed : la fenêtre principale termine l'application, une fenêtre secondaire
// est libérée (après le gestionnaire en cours)
procedure TXamlWindow.WindowClosed;
begin
  if Self = GMainWindow then
    WUIRunLater(
      procedure
      begin
        try
          ReleaseAll;
        finally
          WUIRemoveAppResources;   // tant que WinUI tourne
          PostQuitMessage(0);
        end;
      end)
  else
  begin
    var W := Self;
    // fenêtre encore entière ici : son XamlRoot identifie ses Frames et ses pages
    var RootId: Pointer := nil;
    try
      var Root := (FContent as IUIElement).XamlRoot;
      if Root <> nil then
        RootId := WUIIdentityOf(Root);
    except
      RootId := nil;
    end;
    UnhookFrames(RootId);
    // témoin de vie : la fenêtre a pu être libérée entre-temps (ReleaseAll), et son
    // adresse réutilisée par une autre
    WUIRunLater(
      procedure
      begin
        FreeWindowPages(RootId);
        if GWindows <> nil then
          GWindows.Remove(W);   // la liste possède ses fenêtres : W est libérée
      end, GetAlive);
  end;
end;

procedure TXamlWindow.Activate;
begin
  FWindow.Activate;
end;

procedure TXamlWindow.Close;
begin
  FWindow.Close;
end;

function TXamlWindow.AppWindow: Winapi.Microsoft.UI.Xaml.Windowing_IAppWindow;
begin
  Result := WUIAppWindowOf(FWindowInner, FWindow);
end;

procedure TXamlWindow.SetWindowMode(AMode: TWUIWindowMode; ACompactSize: TWUICompactSize);
begin
  WUISetWindowMode(AppWindow, AMode, ACompactSize);
end;

function TXamlWindow.GetWindowMode: TWUIWindowMode;
begin
  Result := WUIGetWindowMode(AppWindow);
end;

procedure TXamlWindow.SetAlwaysOnTop(AValue: Boolean);
begin
  WUISetAlwaysOnTop(AppWindow, AValue);
end;

procedure TXamlWindow.SetSize(AWidth, AHeight: Integer);
begin
  if FHandle = 0 then
    Exit;
  var Dpi := GetDpiForWindow(FHandle);
  SetWindowPos(FHandle, 0, 0, 0, MulDiv(AWidth, Dpi, 96), MulDiv(AHeight, Dpi, 96), SWP_NOMOVE or SWP_NOZORDER);
end;

function TXamlWindow.GetTitle: string;
begin
  Result := XStr(FWindow.Title);
end;

procedure TXamlWindow.SetTitle(const Value: string);
begin
  FWindow.Title := TWindowsString(Value);
end;

{ Navigation }

type
  // Abonnement à Navigating/Navigated d'un Frame : NavigatedFrom / NavigatedTo. Le
  // Frame garde le hook (ses gestionnaires), le hook ne garde pas le Frame (l'émetteur
  // des événements) : pas de cycle, le Frame d'une fenêtre fermée est libéré
  TXamlFrameHook = class(TInterfacedObject, Navigation_NavigatedEventHandler,
    Navigation_NavigatingCancelEventHandler)
  private
    FIdentity: Pointer;         // identité COM du Frame (comparaison seulement)
    FFrameRef: IInterface;      // référence faible au Frame (WUIWeakRef) : décrochage
    FTokNavigating: EventRegistrationToken;
    FTokNavigated: EventRegistrationToken;
    FLeaving: TXamlPage;
    FLeavingAlive: IWUIAlive;   // FLeaving encore vivante à Navigated ?
    procedure Navigated(sender: IInspectable; e: Navigation_INavigationEventArgs); safecall;
    procedure Navigating(sender: IInspectable; e: Navigation_INavigatingCancelEventArgs); safecall;
    procedure Navigation_NavigatedEventHandler.Invoke = Navigated;
    procedure Navigation_NavigatingCancelEventHandler.Invoke = Navigating;
  public
    constructor Create(const AFrame: IFrame);
  end;

// AIdentity : identité COM (WUIIdentityOf) de la Page WinUI
function FindPage(AIdentity: Pointer): TXamlPage;
begin
  Result := nil;
  if (AIdentity <> nil) and (GPages <> nil) then
    for var P in GPages do
      if P.FIdentity = AIdentity then
        Exit(P);
end;

// Type XAML d'une page (Frame.Navigate le demande par son nom complet) : instance Delphi
function ActivatePage(AClass: TClass): IInspectable;
begin
  Result := TXamlPageClass(AClass).Create.FPage;
end;

procedure XamlRegisterPage(APage: TXamlPageClass);
begin
  if GPageNames = nil then
    GPageNames := TDictionary<string, TXamlPageClass>.Create;
  XamlRegisterType(APage.QualifiedClassName, APage, ActivatePage);
  GPageNames.AddOrSetValue(ClassShortName(APage).ToLower, APage);
end;

// Page enregistrée sous ce nom court (sans tenir compte de la casse)
function TryFindPage(const APageName: string; out APage: TXamlPageClass): Boolean;
begin
  Result := (GPageNames <> nil) and GPageNames.TryGetValue(APageName.ToLower, APage);
end;

procedure HookFrame(const AFrame: IFrame);
var
  Hook: TXamlFrameHook;
  Navigating: Navigation_NavigatingCancelEventHandler;
  Navigated: Navigation_NavigatedEventHandler;
begin
  var Id := WUIIdentityOf(AFrame);
  if GFrameHooks = nil then
    GFrameHooks := TList<TObject>.Create;
  // hooks des Frames détruits (seule la référence de la liste reste) : retirés, sans
  // quoi un nouveau Frame à la même adresse passerait pour déjà abonné
  for var I := GFrameHooks.Count - 1 downto 0 do
  begin
    Hook := TXamlFrameHook(GFrameHooks[I]);
    if Hook.RefCount <= 1 then
    begin
      GFrameHooks.Delete(I);
      Hook._Release;
    end;
  end;
  for var I := 0 to GFrameHooks.Count - 1 do
    if TXamlFrameHook(GFrameHooks[I]).FIdentity = Id then
      Exit;
  Hook := TXamlFrameHook.Create(AFrame);
  Hook._AddRef;   // référence de la liste
  GFrameHooks.Add(Hook);
  Navigating := Hook;
  Navigated := Hook;
  Hook.FFrameRef := WUIWeakRef(AFrame);
  Hook.FTokNavigating := AFrame.add_Navigating(Navigating);
  Hook.FTokNavigated := AFrame.add_Navigated(Navigated);
end;

// Fenêtre fermée, moteur XAML actif : les hooks des Frames de la fenêtre (même XamlRoot)
// sont décrochés et libérés, ainsi que ceux des Frames déjà détruits. Sans cela, en
// îlots (DLL), rien ne les libère : ReleaseAll n'y est jamais appelée
procedure UnhookFrames(ARootId: Pointer);
var
  F: IFrame;
begin
  if (GFrameHooks = nil) or (ARootId = nil) then
    Exit;
  for var I := GFrameHooks.Count - 1 downto 0 do
  begin
    var Hook := TXamlFrameHook(GFrameHooks[I]);
    F := nil;
    var Obj := WUIResolveWeak(Hook.FFrameRef);
    if Obj <> nil then
      Supports(Obj, IFrame, F);
    if F = nil then
    begin
      // Frame détruit (il a rendu ses gestionnaires) : seule la référence de la liste reste
      if Hook.RefCount <= 1 then
      begin
        GFrameHooks.Delete(I);
        Hook._Release;
      end;
      Continue;
    end;
    var Root := (F as IUIElement).XamlRoot;
    if (Root = nil) or (WUIIdentityOf(Root) <> ARootId) then
      Continue;
    try
      F.remove_Navigating(Hook.FTokNavigating);
      F.remove_Navigated(Hook.FTokNavigated);
    except
      // Frame en cours de destruction : ses gestionnaires partent avec lui
    end;
    GFrameHooks.Delete(I);
    Hook._Release;
  end;
end;

// Fenêtre fermée : pages créées dans cette fenêtre (XamlRoot retenu à leur chargement),
// libérées, y compris celles du cache de navigation (NavigationCacheMode), que rien
// d'autre ne libère en îlots
procedure FreeWindowPages(ARootId: Pointer);
begin
  if (GPages = nil) or (ARootId = nil) then
    Exit;
  for var P in GPages.ToArray do
    if (P.FRootId = ARootId) and GPages.Contains(P) then
      P.Free;
end;

procedure ReleaseFrameHooks;
begin
  if GFrameHooks = nil then
    Exit;
  for var I := 0 to GFrameHooks.Count - 1 do
    TXamlFrameHook(GFrameHooks[I])._Release;
  FreeAndNil(GFrameHooks);
end;

// Navigation native du Frame vers la page (type XAML de son nom complet). AInfo nil :
// transition du Frame (Navigate sans informations de transition)
function NavigateCore(const AFrame: IFrame; APage: TXamlPageClass; const AParameter: IInspectable;
  const AInfo: Animation_INavigationTransitionInfo): Boolean;
var
  TN: Interop_TypeName;
begin
  if AFrame = nil then
    raise EXamlError.CreateFmt(XT(sNoFrame), [APage.ClassName]);
  XamlRegisterPage(APage);
  HookFrame(AFrame);
  var FullName: string := APage.QualifiedClassName;
  var Name := TWindowsString(FullName);   // HSTRING gardé jusqu'à la fin de l'appel
  TN.Name := Name;
  TN.Kind := Interop_TypeKind.Custom;
  if AInfo = nil then
    Result := AFrame.Navigate(TN, AParameter)
  else
    Result := AFrame.Navigate(TN, AParameter, AInfo);
end;

function XamlNavigate(const AFrame: IFrame; APage: TXamlPageClass;
  const AParameter: IInspectable): Boolean;
begin
  Result := NavigateCore(AFrame, APage, AParameter, nil);
end;

function XamlNavigate(const AFrame: IFrame; const APageName: string;
  const AParameter: IInspectable): Boolean;
var
  C: TXamlPageClass;
begin
  Result := TryFindPage(APageName, C) and NavigateCore(AFrame, C, AParameter, nil);
end;

function XamlNavigate(const AFrame: IFrame; APage: TXamlPageClass; const AParameter: IInspectable;
  ATransition: TWUINavTransition): Boolean;
begin
  // ntDefault : WUINavigationTransition renvoie nil, transition du Frame
  Result := NavigateCore(AFrame, APage, AParameter, WUINavigationTransition(ATransition));
end;

function XamlNavigate(const AFrame: IFrame; const APageName: string; const AParameter: IInspectable;
  ATransition: TWUINavTransition): Boolean;
var
  C: TXamlPageClass;
begin
  Result := TryFindPage(APageName, C) and
    NavigateCore(AFrame, C, AParameter, WUINavigationTransition(ATransition));
end;

function XamlFrameHookCount: Integer;
begin
  Result := 0;
  if GFrameHooks <> nil then
    Result := GFrameHooks.Count;
end;

function XamlPageCount: Integer;
begin
  Result := 0;
  if GPages <> nil then
    Result := GPages.Count;
end;

function XamlCurrentPage(const AFrame: IFrame): TXamlPage;
begin
  Result := nil;
  if AFrame <> nil then
    Result := FindPage(WUIIdentityOf((AFrame as IContentControl).Content));
end;

{ TXamlFrameHook }

constructor TXamlFrameHook.Create(const AFrame: IFrame);
begin
  inherited Create;
  FIdentity := WUIIdentityOf(AFrame);
end;

procedure TXamlFrameHook.Navigating(sender: IInspectable; e: Navigation_INavigatingCancelEventArgs);
var
  F: IFrame;
begin
  // l'émetteur est le Frame
  FLeaving := nil;
  FLeavingAlive := nil;
  if Supports(sender, IFrame, F) then
    FLeaving := XamlCurrentPage(F);
  if FLeaving <> nil then
    FLeavingAlive := FLeaving.GetAlive;
end;

procedure TXamlFrameHook.Navigated(sender: IInspectable; e: Navigation_INavigationEventArgs);
begin
  try
    var Mode := e.NavigationMode;
    var Arrived := FindPage(WUIIdentityOf(e.Content));
    var Left := FLeaving;
    var LeftAlive := FLeavingAlive;
    FLeaving := nil;
    FLeavingAlive := nil;
    // page encore vivante (témoin), pas seulement une adresse présente dans GPages
    if (Left <> nil) and (Left <> Arrived) and (LeftAlive <> nil) and LeftAlive.IsAlive then
      Left.NavigatedFrom(Mode);
    if Arrived <> nil then
    begin
      Arrived.NavigatedTo(e.Parameter, Mode);
      // .xaml enregistré pendant que la page était dans le cache
      if Arrived.FReloadPending then
        QueueHotReload(Arrived);
    end;
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

{ TXamlPage }

constructor TXamlPage.Create;
var
  Obj: IInspectable;
begin
  inherited Create;
  Obj := LoadView;
  if not Supports(Obj, IPage, FPage) then
    raise EXamlError.CreateFmt(XT(sPageExpected), [XamlResourceName, FPrepared.RootTag]);
  FContent := Obj as IFrameworkElement;
  FNameRoot := FContent;
  FIdentity := WUIIdentityOf(Obj);
  if GPages = nil then
    GPages := TList<TXamlPage>.Create;
  GPages.Add(Self);
  HookUnloaded;
  BindAll(False);
  Loaded;
  WatchSource;
end;

// Page sortie de l'arbre sans cache : le Frame la recréera au besoin, l'objet Delphi
// est libéré (après les gestionnaires en cours)
procedure TXamlPage.HookUnloaded;
begin
  var Page := Self;
  var Alive := GetAlive;
  // fenêtre de la page (FreeWindowPages) : hors de l'écran, une page en cache n'a plus
  // de XamlRoot, il est donc retenu quand elle est chargée
  FContent.add_Loaded(TWUIRoutedHandler.Create(
    procedure
    begin
      var Root := (Page.FContent as IUIElement).XamlRoot;
      if Root <> nil then
        Page.FRootId := WUIIdentityOf(Root);
    end, Alive));
  // objet Delphi déjà libéré (fin de l'application) : l'élément WinUI survit, le
  // témoin de vie arrête le gestionnaire
  FContent.add_Unloaded(TWUIRoutedHandler.Create(
    procedure
    begin
      if Page.FPage.NavigationCacheMode <> Navigation_NavigationCacheMode.Disabled then
        Exit;
      var F := Page.Frame;
      if (F <> nil) and (WUIIdentityOf((F as IContentControl).Content) = Page.FIdentity) then
        Exit;
      // déjà libérée si l'application s'est terminée entre-temps : abandonné
      WUIRunLater(
        procedure
        begin
          Page.Free;
        end, Alive);
    end, Alive));
end;

procedure TXamlPage.BindAll(ALenient: Boolean);
begin
  XamlBindNames(Self, TXamlPage, FNameRoot, ALenient);
  ApplyKit(ALenient);
  XamlBindEvents(Self, FPrepared, FContent, FNameRoot, nil, XamlResourceName, ALenient);
end;

// Rechargement : le contenu (et les ressources, le fond) de la nouvelle page passe dans
// la page affichée, qui reste le même objet WinUI : la pile arrière et le cache de
// navigation du Frame (NavigationCacheMode) la retrouvent telle quelle. Remplacer la
// page elle-même laissait l'ancienne dans ce cache, sans code-behind (ses gestionnaires
// désarmés) au retour suivant. Les x:Name sont cherchés dans la nouvelle page (leur
// portée de noms). Page hors de l'écran : False, rechargée à son prochain affichage
function TXamlPage.SwapRoot(const ARoot: IInspectable; const APrepared: TXamlPrepared): Boolean;
var
  NewPage: IPage;
begin
  Result := False;
  var F := Frame;
  if (F = nil) or (WUIIdentityOf((F as IContentControl).Content) <> FIdentity) then
    Exit;
  if not Supports(ARoot, IPage, NewPage) then
    raise EXamlError.CreateFmt(XT(sPageExpected), [XamlResourceName, APrepared.RootTag]);
  var NewUC := NewPage as IUserControl;
  var Body := NewUC.Content;
  NewUC.Content := nil;
  // un dictionnaire n'a qu'un propriétaire : WinUI refuse celui de la nouvelle page tant
  // qu'elle le garde (E_INVALIDARG, même vide) ; elle reçoit un dictionnaire vide d'abord
  var NewFE := NewPage as IFrameworkElement;
  var Dict := NewFE.Resources;
  NewFE.Resources := WUILoadXaml('<ResourceDictionary ' + WUI_XMLNS + ' />') as IResourceDictionary;
  (FPage as IFrameworkElement).Resources := Dict;
  (FPage as IControl).Background := (NewPage as IControl).Background;
  (FPage as IUserControl).Content := Body;
  if not Supports(Body, IFrameworkElement, FNameRoot) then
    FNameRoot := ARoot as IFrameworkElement;
  Result := True;
end;

destructor TXamlPage.Destroy;
begin
  if GPages <> nil then
    GPages.Remove(Self);
  inherited;
end;


procedure TXamlPage.NavigatedTo(const AParameter: IInspectable; AMode: Navigation_NavigationMode);
begin
end;

procedure TXamlPage.NavigatedFrom(AMode: Navigation_NavigationMode);
begin
end;


function TXamlPage.GetFrame: IFrame;
begin
  Result := FPage.Frame;
  // page rechargée : posée dans le Frame directement, sans navigation
  if Result = nil then
    Result := FFrame;
end;


function TXamlPage.Navigate(APage: TXamlPageClass; const AParameter: IInspectable): Boolean;
begin
  Result := XamlNavigate(Frame, APage, AParameter);
end;

procedure TXamlPage.GoBack;
begin
  var F := Frame;
  if (F <> nil) and F.CanGoBack then
    F.GoBack;
end;

{ TXamlApplication }

class procedure TXamlApplication.AddResources(const AName: string);
var
  FileName: string;
begin
  var Source := XamlResourceText(AName);
  // rechargement à chaud : le .xaml du projet, surveillé
  FileName := '';
  if XamlHotReload then
    try
      FileName := FindXamlSourceFile(AName);
      if FileName <> '' then
        Source := XamlReadTextFile(FileName);
    except
      FileName := '';   // fichier illisible : la ressource
    end;
  var P := PrepareXaml(Source);
  if P.RootKind <> xrkResourceDictionary then
    raise EXamlError.CreateFmt(XT(sNotResourceDictionary), [AName, P.RootTag]);
  WUISetAppResources('xaml:' + AName, P.Xaml);
  if FileName = '' then
    Exit;
  if GHotStyles = nil then
    GHotStyles := TList<TXamlHotStyles>.Create;
  var S := Default(TXamlHotStyles);
  S.Name := AName;
  S.FileName := FileName;
  S.Stamp := TFile.GetLastWriteTime(FileName);
  S.Size := TFile.GetSize(FileName);
  GHotStyles.Add(S);
  if GHotTimer = 0 then
    GHotTimer := SetTimer(0, 0, 300, @HotTimerProc);
  XamlHotLog(Format(XT(sHotWatching), [FileName]));
end;

class procedure TXamlApplication.SetAccentColor(ARgb: Cardinal);
begin
  WUISetAccentColor(ARgb);
end;

var
  GCompact: Boolean;

const
  COMPACT_RESOURCES =
    '<ResourceDictionary xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation">' +
    '<ResourceDictionary.MergedDictionaries>' +
    '<ResourceDictionary Source="ms-appx:///Microsoft.UI.Xaml/DensityStyles/Compact.xaml"/>' +
    '<ResourceDictionary Source="ms-appx:///Microsoft.UI.Xaml/DensityStyles/CompactDatePickerTimePickerFlyout.xaml"/>' +
    '</ResourceDictionary.MergedDictionaries></ResourceDictionary>';

class procedure TXamlApplication.SetCompact(ACompact: Boolean);
begin
  if ACompact = GCompact then
    Exit;
  GCompact := ACompact;
  if ACompact then
    WUISetAppResources('xaml:density', COMPACT_RESOURCES)
  else
    WUISetAppResources('xaml:density', '');
  // {ThemeResource ComboBoxMinHeight}… se résolvent à l'application du gabarit : pages
  // vivantes rechargées (hors de l'écran : à leur prochain affichage)
  if GPages <> nil then
    for var P in GPages.ToArray do
      QueueHotReload(P);
end;

class function TXamlApplication.IsCompact: Boolean;
begin
  Result := GCompact;
end;

class procedure TXamlApplication.Run(AMainWindow: TXamlWindowClass);
begin
  WUIBootstrapInitialize;
  try
    WUIRunXamlApplication(
      procedure
      begin
        WUIMergeXamlControlsResources;
        try
          GMainWindow := AMainWindow.Create;
          GMainWindow.Activate;
        except
          on E: Exception do
          begin
            // WUIHandleException de l'application si elle est posée, sinon boîte de
            // message (WUIShowException n'a pas besoin de la boucle de messages)
            WUIShowException(E);
            PostQuitMessage(1);
          end;
        end;
      end);
  finally
    ReleaseAll;              // sans effet après une fermeture normale
    WUIBootstrapShutdown;
  end;
end;

initialization
  {$IFDEF DEBUG}
  XamlHotReload := True;
  {$ENDIF}
  if GetEnvironmentVariable('WINUI_HOTRELOAD') = '1' then
    XamlHotReload := True
  else if GetEnvironmentVariable('WINUI_HOTRELOAD') = '0' then
    XamlHotReload := False;
  // îlots d'une application VCL (TWUIHost) : pages, fenêtres et hooks de Frame libérés
  // à l'arrêt du moteur XAML, tant qu'il tourne encore
  WUIRegisterIslandsShutdown(ReleaseAll);
  // ShowMessage, MessageDlg, InputQuery (WinUI.Dialogs) : aussi sur les fenêtres XAML
  WUIRegisterDialogHostProvider(XamlDialogHost);
  // fenêtre XAML sous la souris au ShowModal d'une fiche ou à la fenêtre d'attente
  WUIRegisterInputBlocker(XamlInputBlocker);

finalization
  // Îlots d'une application VCL : cette unité est finalisée avant WinUI.Host, dont la
  // finalisation appelle WUIShutdownIslands (et donc ReleaseAll) ; les listes seraient
  // déjà vidées et les pages encore affichées jamais libérées. Moteur XAML encore actif
  // ici : pages et fenêtres libérées maintenant (le second ReleaseAll n'a plus rien à
  // faire). Pas dans une DLL : finalisation dans DllMain, sans appel à WinUI.
  if not IsLibrary and WUIIslandsReady then
    ReleaseAll;
  StopHotReload;
  // objets WinUI abandonnés (moteur peut-être arrêté) : seules les listes sont libérées
  if GFrameHooks <> nil then
    GFrameHooks.Clear;
  FreeAndNil(GFrameHooks);
  FreeAndNil(GKitObjectClasses);
  FreeAndNil(GKitBehaviors);
  if GWindows <> nil then
    GWindows.OwnsObjects := False;
  FreeAndNil(GWindows);
  FreeAndNil(GPages);
  FreeAndNil(GPageNames);
end.
