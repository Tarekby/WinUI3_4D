{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Interop bas niveau : bootstrap, application XAML,   }
{   adaptateurs d'événements WinRT                      }
{                                                       }
{*******************************************************}

unit WinUI.Interop;

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Win.WinRT,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  Winapi.Foundation.Collections,
  System.Generics.Collections,
  System.TypInfo;

const
  /// Espaces de noms XAML de WinUI (par défaut) et x: : à placer dans la balise racine
  /// d'un XAML chargé par WUILoadXaml, ex. '<Frame ' + WUI_XMLNS + '/>'
  WUI_XMLNS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" ' +
              'xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"';

type
  // Microsoft.UI.Xaml.Markup.IXamlMetadataProvider – déclaration ABI brute
  // (celle de la RTL déclare GetXmlnsDefinitions sans "out").
  // WinUI interroge l'objet Application pour cette interface : sans elle, aucun
  // type de Microsoft.UI.Xaml.Controls.dll n'est connu du parser XAML.
  IXamlMetadataProviderABI = interface(IInspectable)
  ['{A96251F0-2214-5D53-8746-CE99A2593CD7}']
    function GetXamlType(TypeName: Interop_TypeName; out XamlType: IInspectable): HRESULT; stdcall;
    function GetXamlTypeByFullName(FullName: HSTRING; out XamlType: IInspectable): HRESULT; stdcall;
    function GetXmlnsDefinitions(out Length: Cardinal; out Definitions: Pointer): HRESULT; stdcall;
  end;

  // IWindowNative (microsoft.ui.xaml.window.h) : HWND d'une fenêtre WinUI
  IWindowNative = interface(IUnknown)
  ['{EECDBF0E-BAE9-4CB6-A68E-9598E1CB57BB}']
    function get_WindowHandle(out hwnd: HWND): HRESULT; stdcall;
  end;

  IRestrictedErrorInfo = interface(IUnknown)
  ['{82BA7092-4C88-427D-A7BC-16DD93FEB67E}']
    function GetErrorDetails(out description: WideString; out error: HRESULT;
      out restrictedDescription: WideString; out capabilitySid: WideString): HRESULT; stdcall;
    function GetReference(out reference: WideString): HRESULT; stdcall;
  end;

  TWUILaunchedProc = reference to procedure;

  // Objet "outer" de Microsoft.UI.Xaml.Application.
  // Contient les deux correctifs indispensables en non-packagé :
  //  - IXamlMetadataProvider délégué à XamlControlsXamlMetaDataProvider ;
  //  - QueryInterface qui renvoie vers l'inner (agrégation COM), sinon
  //    Application.Current.as<IApplication>() échoue (E_NOINTERFACE).
  TWUIXamlApp = class(TInspectableObject, IInspectable, IApplicationOverrides, IXamlMetadataProviderABI)
  private
    FInner: IApplicationOverrides;
    FInnerUnknown: IInspectable;
    FControlsProvider: IXamlMetadataProviderABI;
    FOnLaunched: TWUILaunchedProc;
    function ControlsProvider: IXamlMetadataProviderABI;
  public
    constructor Create(const AOnLaunched: TWUILaunchedProc);
    function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
    procedure OnLaunched(args: ILaunchActivatedEventArgs); safecall;
    function GetXamlType(TypeName: Interop_TypeName; out XamlType: IInspectable): HRESULT; stdcall;
    function GetXamlTypeByFullName(FullName: HSTRING; out XamlType: IInspectable): HRESULT; stdcall;
    function GetXmlnsDefinitions(out Length: Cardinal; out Definitions: Pointer): HRESULT; stdcall;
    property Inner: IApplicationOverrides read FInner write FInner;
    property InnerUnknown: IInspectable read FInnerUnknown write FInnerUnknown;
  end;

  /// Témoin de vie d'un composant, capturé par les gestionnaires d'événements
  /// WinUI asynchrones : WinUI peut les livrer après la destruction du composant
  /// (ex. LostFocus quand la fenêtre se ferme). Kill dans le destructeur.
  IWUIAlive = interface
    ['{5B0E1C7A-3D6F-4E21-9A8B-7C4D2E1F0A93}']
    function IsAlive: Boolean;
    procedure Kill;
  end;

  // Adaptateurs délégués WinRT -> closures Delphi. Chaque délégué WinRT est une
  // interface distincte, d'où une classe par délégué ; elles dérivent de ces bases,
  // qui portent la closure et l'appel protégé (une exception est affichée au lieu
  // de remonter dans WinUI). AAlive : la closure n'est plus appelée une fois le
  // composant détruit.
  //
  // Une closure capture souvent l'élément WinUI qui porte le gestionnaire (ComboBox lu
  // dans SelectionChanged…) : élément -> gestionnaire -> closure -> élément, un cycle de
  // références qui n'est jamais libéré. À la mort du témoin (Kill : composant détruit,
  // dialogue fermé, XAML refait), ses gestionnaires lâchent leur closure : le cycle est
  // rompu, l'arbre WinUI et les closures sont libérés.
  TWUIAliveBound = class(TInterfacedObject)
  protected
    FAlive: IWUIAlive;
    /// Témoin mort : closures lâchées (jamais appelées après Kill)
    procedure DropProcs; virtual; abstract;
  public
    constructor Create(const AAlive: IWUIAlive);
    destructor Destroy; override;
  end;

  TWUIProcHandler = class(TWUIAliveBound)
  private
    FProc: TProc;
  protected
    procedure Fire;
    procedure DropProcs; override;
  public
    constructor Create(const AProc: TProc; const AAlive: IWUIAlive = nil);
  end;

  TWUIProcHandler<T> = class(TWUIAliveBound)
  private
    FProc: TProc<T>;
  protected
    procedure Fire(const Arg: T);
    procedure DropProcs; override;
  public
    constructor Create(const AProc: TProc<T>; const AAlive: IWUIAlive = nil);
  end;

  /// Marque un objet utilisable depuis n'importe quel thread (sans marshaling)
  IWUIAgileObject = interface(IUnknown)
  ['{94EA2B94-E9CC-49E0-C0FF-EE64CA8F5B90}']
  end;

  /// Appel d'un délégué WinRT : tous ceux de WinUI reçoivent (sender, args) et ne
  /// rendent rien ; Invoke est la première méthode après IUnknown
  IWUIDelegateInvoke = interface(IUnknown)
  ['{7C1F3A52-4B8E-4D0B-9A51-2E6B8F0D3C71}']
    function Invoke(Sender, Args: Pointer): HResult; stdcall;
  end;

  /// Délégué WinRT générique : remplace une classe par délégué. TDelegate est
  /// l'interface du délégué attendue par add_X (RoutedEventHandler,
  /// TypedEventHandler_2__…) ; seul son GUID compte.
  ///   Btn.add_Click(TWUIDelegate.New<RoutedEventHandler>(procedure begin … end, Alive));
  ///   Elt.add_DragOver(TWUIDelegate.New<DragEventHandler, IDragEventArgs>(
  ///     procedure(E: IDragEventArgs) begin … end, Alive));
  /// Même comportement que TWUIProcHandler : AAlive, appel venu d'UI Automation
  /// différé (variante sans argument), exception affichée au lieu de remonter dans WinUI.
  /// NewAgile : même délégué, agile (IAgileObject), pour la DispatcherQueue
  /// (DispatcherQueueTimer.Tick…), qui refuse un délégué qui ne l'est pas
  /// (« L'objet doit prendre en charge l'interface IAgileObject »).
  TWUIDelegate = class(TWUIProcHandler, IInterface, IWUIDelegateInvoke)
  private
    FIid: TGUID;
    FArgProc: TProc<IInspectable>;   // variante avec argument : reçoit args
    constructor CreateFor(const AIid: TGUID; const AProc: TProc; const AArgProc: TProc<IInspectable>;
      const AAlive: IWUIAlive);
    class function Query<TDelegate: IInterface>(const AObj: IInterface): TDelegate; static;
  protected
    procedure DropProcs; override;
  public
    function QueryInterface(const IID: TGUID; out Obj): HResult; stdcall;
    function Invoke(Sender, Args: Pointer): HResult; stdcall;
    /// Délégué qui appelle AProc (sender et args ignorés)
    class function New<TDelegate: IInterface>(const AProc: TProc;
      const AAlive: IWUIAlive = nil): TDelegate; overload; static;
    /// Délégué qui appelle AProc avec args converti en TArg (nil si args ne le prend pas en charge)
    class function New<TDelegate: IInterface; TArg: IInterface>(const AProc: TProc<TArg>;
      const AAlive: IWUIAlive = nil): TDelegate; overload; static;
    /// Délégué agile qui appelle AProc, réservé à la DispatcherQueue, qui l'appelle
    /// toujours sur son thread :
    ///   Timer.add_Tick(TWUIDelegate.NewAgile<TypedEventHandler_2__IDispatcherQueueTimer__IInspectable>(P, Alive));
    /// Pas pour les autres événements : un délégué agile peut être appelé depuis
    /// n'importe quel thread (fin d'une opération asynchrone…).
    class function NewAgile<TDelegate: IInterface>(const AProc: TProc;
      const AAlive: IWUIAlive = nil): TDelegate; static;
  end;

  /// Délégué agile (TWUIDelegate.NewAgile) : la DispatcherQueue l'exige
  TWUIAgileDelegate = class(TWUIDelegate, IWUIAgileObject);

  /// EventHandler<Object> (Opened, Closed, Opening, LayoutUpdated…)
  TWUIEventHandler = class(TWUIProcHandler, EventHandler_1__IInspectable)
  public
    procedure Invoke(sender: IInspectable; args: IInspectable); safecall;
  end;

  /// Collection WinRT d'objets (IVector<Object>) écrite en Delphi : données
  /// imbriquées (groupes d'un CollectionViewSource…), là où une ItemCollection
  /// XAML refuse un objet qui en contient une autre
  TWUIObjectVector = class(TInspectableObject, Winapi.CommonTypes.IVector_1__IInspectable,
    Winapi.CommonTypes.IVectorView_1__IInspectable, Winapi.Foundation.Collections.IIterable_1__IInspectable,
    IWUIAgileObject)
  private
    FItems: TList<IInspectable>;
  public
    constructor Create;
    destructor Destroy; override;
    { IVector / IVectorView }
    function GetAt(index: Cardinal): IInspectable; safecall;
    function get_Size: Cardinal; safecall;
    function GetView: Winapi.CommonTypes.IVectorView_1__IInspectable; safecall;
    function IndexOf(value: IInspectable; out index: Cardinal): Boolean; safecall;
    procedure SetAt(index: Cardinal; value: IInspectable); safecall;
    procedure InsertAt(index: Cardinal; value: IInspectable); safecall;
    procedure RemoveAt(index: Cardinal); safecall;
    procedure Append(value: IInspectable); safecall;
    procedure RemoveAtEnd; safecall;
    procedure Clear; safecall;
    function GetMany(startIndex: Cardinal; itemsSize: Cardinal; items: PIInspectable): Cardinal; safecall;
    procedure ReplaceAll(itemsSize: Cardinal; items: PIInspectable); safecall;
    { IIterable }
    function First: Winapi.Foundation.Collections.IIterator_1__IInspectable; safecall;
  end;

  TWUIRoutedHandler = class(TWUIProcHandler, RoutedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: IRoutedEventArgs); safecall;
  end;

  TWUITextChangedHandler = class(TWUIProcHandler, TextChangedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: ITextChangedEventArgs); safecall;
  end;

  /// TextBox.TextChanging (synchrone : pendant le changement, saisie comme Text := par
  /// code) ; l'argument est TextBoxTextChangingEventArgs.IsContentChanging
  TWUITextChangingHandler = class(TWUIProcHandler<Boolean>, TypedEventHandler_2__ITextBox__ITextBoxTextChangingEventArgs)
  public
    procedure Invoke(sender: ITextBox; args: ITextBoxTextChangingEventArgs); safecall;
  end;

  TWUISelectionChangedHandler = class(TWUIProcHandler, SelectionChangedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: ISelectionChangedEventArgs); safecall;
  end;

  TWUIRangeChangedHandler = class(TWUIProcHandler, Primitives_RangeBaseValueChangedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Primitives_IRangeBaseValueChangedEventArgs); safecall;
  end;

  /// SizeChanged : AProc reçoit la nouvelle taille (largeur, hauteur)
  TWUISizeChangedHandler = class(TWUIProcHandler<ISizeChangedEventArgs>, SizeChangedEventHandler)
  public
    constructor Create(const AProc: TProc<Double, Double>; const AAlive: IWUIAlive = nil);
    procedure Invoke(sender: IInspectable; e: ISizeChangedEventArgs); safecall;
  end;

  TWUIDateChangedHandler = class(TWUIProcHandler,
    TypedEventHandler_2__ICalendarDatePicker__ICalendarDatePickerDateChangedEventArgs)
  public
    procedure Invoke(sender: ICalendarDatePicker; args: ICalendarDatePickerDateChangedEventArgs); safecall;
  end;

  TWUINumberChangedHandler = class(TWUIProcHandler,
    TypedEventHandler_2__INumberBox__INumberBoxValueChangedEventArgs)
  public
    procedure Invoke(sender: INumberBox; args: INumberBoxValueChangedEventArgs); safecall;
  end;

  TWUIKeyHandler = class(TWUIProcHandler<Input_IKeyRoutedEventArgs>, Input_KeyEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Input_IKeyRoutedEventArgs); safecall;
  end;

  TWUIWindowClosedHandler = class(TInterfacedObject, TypedEventHandler_2__IInspectable__IWindowEventArgs)
  private
    FProc: TFunc<Boolean>; // renvoie True pour annuler la fermeture
    FAlive: IWUIAlive;
  public
    /// AAlive : composant détruit, la closure n'est plus appelée (fermeture non annulée)
    constructor Create(const AProc: TFunc<Boolean>; const AAlive: IWUIAlive = nil);
    procedure Invoke(sender: IInspectable; args: IWindowEventArgs); safecall;
  end;

  /// TypedEventHandler<FrameworkElement, Object> (ActualThemeChanged, Loading)
  TWUIElementHandler = class(TWUIProcHandler<IFrameworkElement>, TypedEventHandler_2__IFrameworkElement__IInspectable)
  public
    procedure Invoke(sender: IFrameworkElement; args: IInspectable); safecall;
  end;

var
  // Appelé quand un gestionnaire d'événement utilisateur lève une exception
  // (équivalent de Application.OnException). Par défaut : boîte de message.
  WUIHandleException: TProc<Exception>;

  // True une fois Microsoft.UI.Xaml.Application démarrée (OnLaunched atteint)
  WUIXamlRunning: Boolean = False;

/// Initialise le thread en STA et charge le runtime Windows App SDK (WinUI.SdkVersion.inc)
/// (DLL Bootstrap à côté de l'exe, sinon extraite des ressources). Application WinUI :
/// le processus passe aussi en DPI Per-Monitor V2 (sauf îlots dans une application VCL).
/// Un échec lève l'exception localisée (installation du runtime) à chaque appel.
procedure WUIBootstrapInitialize;
/// Comme WUIBootstrapInitialize, sans toucher au mode DPI du processus : pour utiliser
/// le runtime (AppLifecycle…) depuis une application qui n'est pas forcément WinUI
procedure WUIBootstrapRuntime;
procedure WUIBootstrapShutdown;
/// Procédure appelée une fois à l'arrêt, runtime encore chargé (fin de Run, ou arrêt
/// des îlots) : désabonnements et libérations d'objets WinUI tenus par une unité
procedure WUIRegisterRuntimeShutdown(const AProc: TProc);
/// Vrai si le processus a une identité de package (application MSIX) : WinUI
/// vient alors de la dépendance du manifeste, sans amorçage
function WUIIsPackaged: Boolean;
/// Vrai dans le processus de RAD Studio (paquets chargés par l'IDE). WinUI n'y démarre
/// jamais : l'aperçu le rend dans son propre processus. WUIBootstrapRuntime lève alors
/// une exception, au lieu de compter sur chaque test csDesigning.
function WUIDesignHost: Boolean;
/// Vrai si le processus tourne élevé (« Exécuter en tant qu'administrateur ») : cité
/// dans le message d'échec de l'amorçage et dans les rapports de plantage
function WUIIsElevated: Boolean;

/// Démarre Microsoft.UI.Xaml.Application ; bloquant jusqu'à la fin de l'app.
procedure WUIRunXamlApplication(const AOnLaunched: TWUILaunchedProc);

/// Garde une référence WinRT jusqu'à la fin de la boucle WinUI (évite de libérer
/// un objet pendant qu'il déclenche un événement, ex. Window.Closed).
procedure WUIDeferRelease(const AIntf: IInterface);
/// Exécute AProc un peu plus tard, depuis la boucle de messages WinUI (après
/// le gestionnaire d'événement en cours). AAlive : abandonnée si le composant est détruit entre-temps
procedure WUIRunLater(const AProc: TProc; const AAlive: IWUIAlive = nil);
/// Trace de diagnostic : ligne horodatée ajoutée au fichier désigné par la variable
/// d'environnement WUI_TRACE (rien si elle est absente)
function WUITraceActive: Boolean;
procedure WUITrace(const S: string);

type
  /// Contenu de la fenêtre WinUI AWnd insensible aux clics (IsHitTestVisible) ou de
  /// nouveau sensible ; False si la fonction ne connaît pas la fenêtre
  TWUIInputBlocker = function(AWnd: HWND; ABlocked: Boolean): Boolean;

/// Inscrit la fonction d'un type de fenêtre (fiches WinUI.Forms, fenêtres XAML)
procedure WUIRegisterInputBlocker(ABlocker: TWUIInputBlocker);
/// Contenu de AWnd sans clic (ou rendu aux clics) : le temps qu'une fenêtre modale ou
/// d'attente la désactive après la sortie de la souris (WinUI.Forms). False si aucun
/// type de fenêtre inscrit ne la connaît.
function WUIBlockWindowInput(AWnd: HWND; ABlocked: Boolean): Boolean;
/// Pour les fonctions inscrites (TWUIInputBlocker) : contenu AContent d'une fenêtre sans
/// clic (ABlocked : IsHitTestVisible à False) ou rendu aux clics (IsHitTestVisible à
/// AVisibleAfter, la valeur d'avant le blocage). Renvoie la valeur d'IsHitTestVisible
/// avant l'appel ; True si le contenu n'est plus accessible (détruit pendant la fermeture).
function WUISetContentInputBlocked(const AContent: IInspectable; ABlocked: Boolean;
  AVisibleAfter: Boolean = True): Boolean;
/// Nouveau témoin de vie (vivant jusqu'à Kill)
function WUINewAlive: IWUIAlive;

type
  /// Types XAML définis par l'application (pages Delphi pour Frame.Navigate…) :
  /// renvoie l'IXamlType du nom complet, ou nil s'il est inconnu
  TWUICustomTypeResolver = reference to function(const AFullName: string): IInspectable;

var
  /// Consulté par le fournisseur de métadonnées de l'Application avant les
  /// contrôles WinUI
  WUICustomTypeResolver: TWUICustomTypeResolver;

var
  /// Ressources fusionnées après XamlControlsResources (elles les remplacent) :
  /// par défaut, sélection des listes, grilles et arbres plus visible (couleur
  /// d'accent de Windows, opaque à 30 %, au lieu du gris clair Fluent). Vide : le
  /// rendu Fluent d'origine. À modifier avant Application.Run.
  WUISelectionResources: string =
    '<ResourceDictionary ' + WUI_XMLNS + '>' +
    '<SolidColorBrush x:Key="ListViewItemBackgroundSelected" Color="{ThemeResource SystemAccentColor}" Opacity="0.30"/>' +
    '<SolidColorBrush x:Key="ListViewItemBackgroundSelectedPointerOver" Color="{ThemeResource SystemAccentColor}" Opacity="0.40"/>' +
    '<SolidColorBrush x:Key="ListViewItemBackgroundSelectedPressed" Color="{ThemeResource SystemAccentColor}" Opacity="0.22"/>' +
    '<SolidColorBrush x:Key="GridViewItemBackgroundSelected" Color="{ThemeResource SystemAccentColor}" Opacity="0.30"/>' +
    '<SolidColorBrush x:Key="GridViewItemBackgroundSelectedPointerOver" Color="{ThemeResource SystemAccentColor}" Opacity="0.40"/>' +
    '<SolidColorBrush x:Key="GridViewItemBackgroundSelectedPressed" Color="{ThemeResource SystemAccentColor}" Opacity="0.22"/>' +
    '<SolidColorBrush x:Key="TreeViewItemBackgroundSelected" Color="{ThemeResource SystemAccentColor}" Opacity="0.30"/>' +
    '<SolidColorBrush x:Key="TreeViewItemBackgroundSelectedPointerOver" Color="{ThemeResource SystemAccentColor}" Opacity="0.40"/>' +
    '<SolidColorBrush x:Key="TreeViewItemBackgroundSelectedPressed" Color="{ThemeResource SystemAccentColor}" Opacity="0.22"/>' +
    '</ResourceDictionary>';

/// Fusionne XamlControlsResources dans Application.Resources
procedure WUIMergeXamlControlsResources;

/// Ajoute un objet (convertisseur…) aux ressources de l'application, pour
/// les modèles XAML qui y font référence par StaticResource
procedure WUIAddAppResource(const Key: string; const Value: IInspectable);
/// Retire les objets posés par WUIAddAppResource. A appeler tant que la boucle WinUI
/// tourne (juste avant PostQuitMessage) : une fois l'application arrêtée, ses ressources
/// ne répondent plus (RPC_E_WRONG_THREAD). Sinon fait par la fin de Run
procedure WUIRemoveAppResources;

const
  /// WUISetAccentColor : couleur d'accent de Windows (aucun remplacement)
  WUI_ACCENT_SYSTEM = Cardinal($FFFFFFFF);

type
  /// Nuances d'une couleur d'accent ($RRGGBB), dans l'ordre des ressources natives :
  /// SystemAccentColor, Light1, Light2, Light3, Dark1, Dark2, Dark3
  TWUIAccentShades = array[0..6] of Cardinal;

  /// XAML de styles refusé par WinUI (WUISetAppResources)
  EWUIStyleError = class(Exception);

/// Couleur d'accent de l'application ($RRGGBB, ou WUI_ACCENT_SYSTEM) : les ressources
/// natives SystemAccentColor et ses six nuances (calculées) sont remplacées dans
/// Application.Resources. Tout ce qui suit l'accent change : boutons Accent,
/// ToggleSwitch, CheckBox, Slider, sélection, liens… À appeler avant ou après
/// l'affichage des fenêtres : les contrôles déjà affichés suivent aussitôt.
procedure WUISetAccentColor(ARgb: Cardinal);
/// Couleur d'accent imposée par WUISetAccentColor (WUI_ACCENT_SYSTEM : aucune)
function WUIAccentColor: Cardinal;
/// Nuances natives d'une couleur d'accent (même écart de luminosité que Windows)
function WUIAccentShades(ARgb: Cardinal): TWUIAccentShades;
/// Suit le thème effectif (ActualTheme) d'une racine de fenêtre ou d'îlot : la couleur
/// d'accent n'est reportée que sur les pinceaux du thème clair ou sombre réellement
/// affiché, et sur l'autre quand il le devient. Appelé par les fenêtres du kit.
procedure WUITrackContentTheme(const AContent: IFrameworkElement; const AAlive: IWUIAlive = nil);

/// Dictionnaire de ressources de l'application nommé AKey (styles, couleurs,
/// ThemeDictionaries…), fusionné dans Application.Resources après les ressources
/// Fluent : il les remplace. AXaml : un <ResourceDictionary> complet ou seulement son
/// contenu (espaces de noms ajoutés) ; '' retire le dictionnaire. Un appel avec la
/// même clé remplace le précédent. Les {StaticResource} sont résolus à la création
/// des contrôles : un style s'applique aux fenêtres et contrôles créés ensuite.
/// EWUIStyleError si WinUI (déjà démarré) refuse le XAML ; avant le démarrage, le
/// dictionnaire refusé est signalé par WUIShowException et ignoré.
procedure WUISetAppResources(const AKey, AXaml: string);
/// Contenu XAML -> <ResourceDictionary> complet (espaces de noms WinUI et x:)
function WUIResourceDictionaryXaml(const AXaml: string): string;

var
  /// Dictionnaire du style de l'application (WinUI.StyleManager) : appelé au démarrage
  /// de WinUI pour (re)construire le dictionnaire, nil sans style. Le dictionnaire est
  /// fusionné juste après les ressources Fluent du kit : l'accent et les dictionnaires
  /// de WUISetAppResources (TWUIStyleBook), fusionnés après, l'emportent sur lui.
  WUIStyleBuilder: TFunc<IResourceDictionary>;

/// Remplace le dictionnaire du style de l'application (nil : retiré), WinUI démarré
procedure WUISetStyleDictionary(const ADict: IResourceDictionary);
/// <ResourceDictionary> d'une couleur d'accent pour une portée (fiche, panneau…) : ses
/// sept nuances, les pinceaux Fluent qui en dérivent par thème et ceux de la sélection
/// du kit (WUISelectionResources). WUI_ACCENT_SYSTEM : l'accent de Windows
/// ASkipKeys : pinceaux que le style de la portée définit lui-même (non générés : le
/// style l'emporte)
function WUIAccentDictionaryXaml(ARgb: Cardinal; const ASkipKeys: TArray<string> = nil): string;
/// Pinceaux que le style de l'application définit lui-même : le dictionnaire d'accent,
/// fusionné après le style, ne les génère pas (sinon il les masquerait). nil : aucun
procedure WUISetAccentSkipKeys(const AKeys: TArray<string>);
/// Aller-retour de thème sur un seul élément : il relit ses {ThemeResource} et ceux de
/// ses descendants (style de portée posé ou retiré)
procedure WUIBounceTheme(const AElement: IFrameworkElement);
/// Ressources de l'application (Application.Resources), nil tant que WinUI n'a pas démarré
function WUIAppResources: IResourceDictionary;
/// Fait relire les {ThemeResource} de toutes les racines suivies (WUITrackContentTheme) :
/// aller-retour de thème (sombre puis clair, ou l'inverse) dans le même tour de boucle,
/// sans rendu intermédiaire. WinUI recrée alors les pinceaux depuis les ressources
/// actuelles de l'application : c'est ainsi qu'un style s'applique fenêtre ouverte.
procedure WUIRefreshThemeResources;

/// Îlots XAML dans une application VCL (TWUIHost) : charge le runtime, crée la
/// DispatcherQueue du thread et l'objet Application XAML (sans Application.Start :
/// la boucle de messages reste celle de la VCL). Sans effet si déjà fait.
procedure WUIInitializeIslands;
/// True si WinUI est initialisé pour des îlots (application VCL)
function WUIIslandsReady: Boolean;
/// Fenêtres WinUI d'une DLL chargée par une application WinUI : l'objet Application,
/// le moteur XAML et la boucle de messages de l'hôte sont réutilisés (WUIXamlRunning
/// passe à True). False si aucune application WinUI ne tourne dans le processus.
function WUIAttachHostXaml: Boolean;
/// Arrête proprement le moteur XAML du thread (fin de l'application VCL), une fois
/// tous les îlots fermés. Sans cela, Microsoft.UI.Xaml.dll plante à son déchargement.
procedure WUIShutdownIslands;
/// AProc est appelée au début de WUIShutdownIslands, moteur XAML encore actif (ex. le
/// runtime XAML y libère ses pages et fenêtres). Dernière inscrite, première appelée.
procedure WUIRegisterIslandsShutdown(const AProc: TProc);
/// Fin de processus dans une DLL : le moteur XAML est abandonné sans être arrêté.
/// La finalisation d'une DLL s'exécute dans DllMain, sous le verrou du chargeur :
/// WUIShutdownIslands y bloque (FreeLibrary : le moteur attend ses threads, qui
/// attendent ce verrou) ou provoque un arrêt brutal de CoreMessagingXP (fin de
/// processus, code E0464645). Les références sont donc perdues volontairement.
procedure WUIAbandonIslands;

/// Boucle de messages imbriquée (comme ShowModal VCL) jusqu'à ce que ADone
/// renvoie True. Renvoie False si l'application se termine (WM_QUIT).
function WUIProcessMessagesUntil(const ADone: TFunc<Boolean>): Boolean;
/// Après la fermeture d'une fenêtre, dans une DLL juste avant de rendre la main à
/// l'hôte : WinUI ne relâche conteneurs, liaisons et pages qu'aux passages suivants de
/// la boucle de messages. Traite les messages jusqu'à ce que la file soit vide et les
/// libérations différées du kit faites (plusieurs passages de suite), au plus AMaxMs
procedure WUIDrainAfterClose(AMaxMs: Cardinal = 500);

/// Référence faible WinRT (IWeakReferenceSource) : ne garde pas AObject vivant. nil si
/// l'objet n'en fournit pas
function WUIWeakRef(const AObject: IInspectable): IInterface;
/// Objet d'une référence faible de WUIWeakRef ; nil s'il a été détruit
function WUIResolveWeak(const ARef: IInterface): IInspectable;

/// Attend la fin d'une opération WinRT asynchrone (IAsyncOperation/IAsyncAction)
/// en pompant les messages. Renvoie True si elle s'est terminée normalement.
/// ATimeoutMs : au-delà, l'opération est annulée (IAsyncInfo.Cancel) et False renvoyé.
/// Bloque l'appelant (les messages continuent d'être traités) : sans attendre, WUIWhenAsync
function WUIAwaitAsync(const AOperation: IInspectable; ATimeoutMs: Cardinal = INFINITE): Boolean;

type
  /// Fin d'une opération suivie par WUIWhenAsync : terminée (résultat à lire par
  /// GetResults), annulée (Cancel), en erreur (IAsyncInfo.ErrorCode), délai dépassé
  /// (opération annulée)
  TWUIAsyncStatus = (asCompleted, asCanceled, asError, asTimeout);

  /// Opération suivie par WUIWhenAsync
  IWUIAsyncWait = interface
    ['{5E0B7C61-2D4A-4F8E-9B3C-7A1D6E2F4C90}']
    /// Annule l'opération (IAsyncInfo.Cancel) : ADone reçoit asCanceled. Sans effet si
    /// elle est finie
    procedure Cancel;
    /// ADone a été appelée
    function Done: Boolean;
  end;

/// Suit une opération WinRT asynchrone sans bloquer : rend la main tout de suite, ADone
/// est appelée plus tard, sur le fil de l'interface, une fois l'opération finie, annulée,
/// en erreur, ou après ATimeoutMs (elle est alors annulée : asTimeout). Le résultat se lit
/// dans ADone (GetResults de l'opération) quand AStatus = asCompleted. À appeler sur le fil
/// de l'interface ; ADone ne doit pas toucher une fiche fermée entre-temps
function WUIWhenAsync(const AOperation: IInspectable; const ADone: TProc<TWUIAsyncStatus>;
  ATimeoutMs: Cardinal = INFINITE): IWUIAsyncWait;

function WUIWindowHandle(const AWindow: IInspectable): HWND;
/// AppWindow d'une Window WinUI (IWindow2, porté par l'objet interne en agrégation)
function WUIAppWindowOf(const AInner, AWindow: IInspectable): Windowing_IAppWindow;
/// Thème de la barre de titre native (fond, boutons système) :
/// AppWindow.TitleBar.PreferredTheme (Windows App SDK 1.7+). Default suit le mode
/// des applications de Windows. Sans effet sur un runtime plus ancien.
procedure WUISetTitleBarTheme(const AInner, AWindow: IInspectable; ATheme: ElementTheme);
/// Barre de titre native au thème effectif (ActualTheme) du contenu, maintenant et
/// à chaque changement : RequestedTheme posé sur la racine, mode de Windows…
procedure WUIFollowContentTheme(const AInner, AWindow: IInspectable;
  const AContent: IFrameworkElement; const AAlive: IWUIAlive = nil);
/// WindowId (Microsoft.UI) d'une fenêtre Win32 : pour AppWindow, les sélecteurs de fichiers…
function WUIWindowIdOf(AWnd: HWND): UInt64;
/// Zones « passthrough » de la fenêtre AWindowId (InputNonClientPointerSource, pixels
/// physiques, repère de la zone client) : le clic y va au contenu au lieu de déplacer la
/// fenêtre. La TitleBar native y déclare ses zones de contenu
function WUIGetPassthroughRects(AWindowId: UInt64): TArray<TRect>;
procedure WUISetPassthroughRects(AWindowId: UInt64; const ARects: TArray<TRect>);
/// Idem pour les zones de déplacement (Caption) : posées par le TitleBar natif sur sa
/// zone de glisser
function WUIGetCaptionRects(AWindowId: UInt64): TArray<TRect>;
procedure WUISetCaptionRects(AWindowId: UInt64; const ARects: TArray<TRect>);
/// Détail de la dernière erreur WinRT du thread (IRestrictedErrorInfo, lue puis effacée) :
/// ADescription, ARestricted (message détaillé, ex. de XamlReader) et son HRESULT.
/// False si aucune information d'erreur n'est disponible
function WUIRestrictedErrorDetails(out ADescription, ARestricted: string;
  out AError: HRESULT): Boolean; overload;
function WUIRestrictedErrorDetails(out ADescription, ARestricted: string): Boolean; overload;
/// Message détaillé de la dernière erreur WinRT et son HRESULT ('' si aucune)
function WUIRestrictedErrorText: string;
/// Ressource RCDATA du module (DLL embarquée) écrite dans APath : fichier temporaire
/// puis renommage (jamais de fichier tronqué), réécrite si sa taille diffère.
/// Plusieurs processus peuvent l'extraire en même temps.
procedure WUIExtractResource(const AResName, APath: string);
function WUIXmlEscape(const S: string): string;
/// Texte saisi placé dans un attribut XAML : WUIXmlEscape, et « {} » devant une valeur
/// qui commence par « { » (sinon lue comme une extension de balisage, {Binding}…)
function WUIXamlText(const S: string): string;
function WUIFloatStr(const V: Double): string;
function WUIBoxString(const S: string): IInspectable;
function WUIUnboxString(const V: IInspectable): string;
/// HSTRING renvoyé par un appel WinRT (getter, GetResults…) -> string, puis libéré.
/// Seulement sur une valeur dont l'appelant est propriétaire.
function WUITakeHString(H: HSTRING): string;
/// string -> nouveau HSTRING, dont l'appelant est propriétaire (à rendre à WinRT ou à
/// libérer par WindowsDeleteString) ; '' donne le HSTRING nul (0), chaîne vide de WinRT
function WUINewHString(const S: string): HSTRING;

/// Objet décrit par un XAML (Microsoft.UI.Xaml.Markup.XamlReader.Load) ; la racine
/// déclare ses espaces de noms (WUI_XMLNS). Exception WinRT si le XAML est refusé
function WUILoadXaml(const AXaml: string): IInspectable;

/// Exécute AProc sur le fil principal (de l'interface) : aussitôt si l'appel en vient,
/// sinon plus tard par TThread.Queue. AAlive : rien n'est exécuté si le composant est
/// détruit entre-temps
procedure WUIQueueToMain(const AProc: TProc; const AAlive: IWUIAlive = nil);

/// Date WinRT (DateTime, UTC) vers date locale (partie date seulement)
function WUIWinRTToDate(const V: Winapi.CommonTypes.DateTime): TDate;
/// Date et heure locales vers DateTime WinRT (UTC)
function WUIDateToWinRT(const D: TDateTime): Winapi.CommonTypes.DateTime;
procedure WUIShowException(E: Exception);

/// Identité COM (pointeur IUnknown canonique) d'un objet WinRT
function WUIIdentityOf(const X: IInterface): Pointer;
/// Deux références au même objet WinRT
function WUISameObject(const A, B: IInterface): Boolean;

/// Instance de la classe WinRT de ce nom (RoActivateInstance). À préférer au Create des
/// classes de la RTL quand plusieurs classes déclarent la même interface instanciable :
/// celui-ci active alors une autre classe (ex. TNumberFormatting_DecimalFormatter.Create
/// active un PermilleFormatter, TPropertySet.Create un PasswordCredentialPropertyStore)
function WUIActivateClass(const AClassName: string): IInspectable;
/// Objet de données lié par {Binding [Clé]} (Windows.Foundation.Collections.PropertySet)
function WUINewPropertySet: IInspectable;
/// Écrit une clé chaîne d'un PropertySet ('' retire la clé)
procedure WUIPropSet(const APropSet: IInspectable; const AKey, AValue: string);
/// Écrit une clé objet d'un PropertySet (nil retire la clé)
procedure WUIPropSetObj(const APropSet: IInspectable; const AKey: string; const AValue: IInspectable);

implementation

{$IFDEF WUI_SDK18}
  {$R WinUI.Bootstrap18.res}   // DLL d'amorçage 1.8 (Redist\1.8)
{$ELSE}
  {$R WinUI.Bootstrap.res}     // DLL d'amorçage 2.x (Redist)
{$ENDIF}

uses
  Winapi.ActiveX,
  Winapi.Messages,
  System.Win.ComObj,
  System.Classes,
  System.IOUtils,
  System.DateUtils,
  Winapi.Foundation,
  Winapi.Microsoft.UI.Xaml.Media,
  WinUI.StyleTokens, // pinceaux Fluent dérivés de l'accent (AccentDictionaryXaml)
  WinUI.Design,      // rôles de design : valeurs par défaut, pinceaux des surfaces
  WinUI.Xaml.Lang;   // textes EN/FR/DE/JA (n'utilise pas cette unité : pas de référence circulaire)

const
  sDictionaryExpected: TXamlText = (
    EN: 'XAML styles: <ResourceDictionary> expected';
    FR: 'Styles XAML : <ResourceDictionary> attendu';
    DE: 'XAML-Stile: <ResourceDictionary> erwartet';
    JA: 'XAML スタイル: <ResourceDictionary> が必要です');
  sNoWinUIInIde: TXamlText = (
    EN: 'WinUI does not start inside RAD Studio: use the XAML preview, or run the application';
    FR: 'WinUI ne démarre pas dans RAD Studio : utilisez l''aperçu XAML ou lancez l''application';
    DE: 'WinUI startet nicht in RAD Studio: XAML-Vorschau verwenden oder die Anwendung ausführen';
    JA: 'WinUI は RAD Studio 内では起動しません。XAML プレビューを使用するか、アプリケーションを実行してください');

const
  {$I WinUI.SdkVersion.inc}
  MWMO_INPUTAVAILABLE = $0004;
  BOOTSTRAP_DLL = 'Microsoft.WindowsAppRuntime.Bootstrap.dll';
{$IFDEF CPUX64}
  BOOTSTRAP_RES = 'WINUI_BOOTSTRAP_X64';
  BOOTSTRAP_ARCH = 'x64';
{$ELSE}
  BOOTSTRAP_RES = 'WINUI_BOOTSTRAP_X86';
  BOOTSTRAP_ARCH = 'x86';
{$ENDIF}

type
  TMddBootstrapInitialize = function(majorMinorVersion: Cardinal; versionTag: PWideChar;
    minVersion: UInt64): HRESULT; stdcall;
  TMddBootstrapShutdown = procedure; stdcall;

const
  APPMODEL_ERROR_NO_PACKAGE = 15700;

function GetCurrentPackageFullName(var packageFullNameLength: Cardinal;
  packageFullName: PWideChar): Longint; stdcall; external kernel32;

var
  GBootstrapLib: HMODULE;
  GIslandsBoot: Boolean;   // démarrage pour des îlots (application VCL), pas Application.Start
  GIslandsReady: Boolean;  // îlots initialisés (WUIInitializeIslands)
  GIslandsShutdownProcs: TArray<TProc>;   // WUIRegisterIslandsShutdown
  GStyleDict: IResourceDictionary;     // dictionnaire du style actif (WUIStyleBuilder)
  GSelectionDict: IResourceDictionary; // remplacements du kit (WUISelectionResources)
  GDesignDict: IResourceDictionary;    // rôles de design par défaut (WinUI.Design)
  GThemeRoots: TList<IInterface>;      // racines suivies : références faibles WinRT
  GDeferred: TArray<IInterface>;
  GAppOuter: IApplicationOverrides;
  GAppInner: IInspectable;
  GAppWrapper: IApplication;

procedure MergeAppStyles; forward;
procedure ReleaseAppStyles(AAbandon: Boolean); forward;

function GetRestrictedErrorInfo(out ppRestrictedErrorInfo: IRestrictedErrorInfo): HRESULT; stdcall;
  external 'combase.dll';

{ Helpers }

// Texte placé dans un attribut ou un nœud XAML. Les fins de ligne sont gardées
// (&#10;, sinon l'analyseur XML les change en espaces) ; les autres caractères de
// contrôle, interdits en XML, sont retirés
function WUIXmlEscape(const S: string): string;
var
  SB: TStringBuilder;
  I: Integer;
begin
  SB := TStringBuilder.Create(Length(S) + 16);
  try
    I := 1;
    while I <= Length(S) do
    begin
      case S[I] of
        '&': SB.Append('&amp;');
        '<': SB.Append('&lt;');
        '>': SB.Append('&gt;');
        '"': SB.Append('&quot;');
        #9: SB.Append('&#9;');
        #10: SB.Append('&#10;');
        #13:
          begin
            SB.Append('&#10;');
            if (I < Length(S)) and (S[I + 1] = #10) then
              Inc(I);
          end;
        #0..#8, #11, #12, #14..#31, #$FFFE, #$FFFF: ;
      else
        SB.Append(S[I]);
      end;
      Inc(I);
    end;
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function WUIXamlText(const S: string): string;
begin
  if S.StartsWith('{') then
    Result := '{}' + WUIXmlEscape(S)
  else
    Result := WUIXmlEscape(S);
end;

function WUIFloatStr(const V: Double): string;
begin
  Result := FloatToStr(V, TFormatSettings.Invariant);
end;

function WUIIdentityOf(const X: IInterface): Pointer;
var
  U: IUnknown;
begin
  Result := nil;
  if (X <> nil) and Succeeded(X.QueryInterface(IUnknown, U)) then
    Result := Pointer(U);
end;

function WUISameObject(const A, B: IInterface): Boolean;
begin
  Result := (A <> nil) and (B <> nil) and (WUIIdentityOf(A) = WUIIdentityOf(B));
end;

function WUIActivateClass(const AClassName: string): IInspectable;
begin
  OleCheck(RoActivateInstance(TWindowsString(AClassName), Result));
end;

// Attention : TPropertySet.Create de la RTL active la première classe qui
// déclare IPropertySet (Windows.Security.Credentials.PasswordCredentialPropertyStore),
// dont Insert renvoie E_INVALIDARG. On active la vraie classe par son nom.
function WUINewPropertySet: IInspectable;
begin
  Result := WUIActivateClass('Windows.Foundation.Collections.PropertySet');
end;

procedure WUIPropSetObj(const APropSet: IInspectable; const AKey: string; const AValue: IInspectable);
var
  Map: IMap_2__HSTRING__IInspectable;
begin
  Map := APropSet as IMap_2__HSTRING__IInspectable;
  if AValue = nil then
  begin
    if Map.HasKey(TWindowsString(AKey)) then
      Map.Remove(TWindowsString(AKey));
  end
  else
    Map.Insert(TWindowsString(AKey), AValue);
end;

// une chaîne vide est « boxée » en nil, refusé par Insert : la clé est retirée
procedure WUIPropSet(const APropSet: IInspectable; const AKey, AValue: string);
begin
  if AValue = '' then
    WUIPropSetObj(APropSet, AKey, nil)
  else
    WUIPropSetObj(APropSet, AKey, WUIBoxString(AValue));
end;

function WUIBoxString(const S: string): IInspectable;
begin
  Result := TPropertyValue.CreateString(TWindowsString(S));
end;

const
  // Secondes entre 1601-01-01 (origine WinRT) et 1970-01-01 (origine Unix)
  WINRT_UNIX_OFFSET = 11644473600;

function WUIWinRTToDate(const V: Winapi.CommonTypes.DateTime): TDate;
begin
  Result := DateOf(TTimeZone.Local.ToLocalTime(
    UnixToDateTime(V.UniversalTime div 10000000 - WINRT_UNIX_OFFSET, True)));
end;

function WUIDateToWinRT(const D: TDateTime): Winapi.CommonTypes.DateTime;
begin
  Result.UniversalTime := (DateTimeToUnix(TTimeZone.Local.ToUniversalTime(D), True) +
    WINRT_UNIX_OFFSET) * 10000000;
end;

function WUITakeHString(H: HSTRING): string;
begin
  if H = 0 then
    Exit('');
  try
    Result := TWindowsString.HStringToString(H);
  finally
    WindowsDeleteString(H);
  end;
end;

function WUINewHString(const S: string): HSTRING;
begin
  Result := 0;
  if S <> '' then
    WindowsCreateString(PChar(S), Length(S), Result);
end;

function WUILoadXaml(const AXaml: string): IInspectable;
begin
  Result := TMarkup_XamlReader.Load(TWindowsString(AXaml));
end;

procedure WUIQueueToMain(const AProc: TProc; const AAlive: IWUIAlive);
var
  Work: TThreadProcedure;
begin
  if not Assigned(AProc) then
    Exit;
  if GetCurrentThreadId = MainThreadID then
  begin
    if (AAlive = nil) or AAlive.IsAlive then
      AProc();
    Exit;
  end;
  // hors du fil de l'interface : un délégué WinUI y échouerait (RPC_E_WRONG_THREAD)
  Work :=
    procedure
    begin
      if (AAlive = nil) or AAlive.IsAlive then
        AProc();
    end;
  TThread.Queue(TThread(nil), Work);
end;

function WUIUnboxString(const V: IInspectable): string;
var
  PV: IPropertyValue;
begin
  Result := '';
  if Supports(V, IPropertyValue, PV) and (PV.&Type = PropertyType.String) then
    Result := WUITakeHString(PV.GetString);   // HSTRING renvoyé : libéré
end;

function WUIRestrictedErrorDetails(out ADescription, ARestricted: string;
  out AError: HRESULT): Boolean;
var
  Info: IRestrictedErrorInfo;
  Desc, RDesc, Sid: WideString;
begin
  ADescription := '';
  ARestricted := '';
  AError := S_OK;
  Result := Succeeded(GetRestrictedErrorInfo(Info)) and (Info <> nil) and
    Succeeded(Info.GetErrorDetails(Desc, AError, RDesc, Sid));
  if Result then
  begin
    ADescription := string(Desc);
    ARestricted := string(RDesc);
  end;
end;

function WUIRestrictedErrorDetails(out ADescription, ARestricted: string): Boolean;
var
  Err: HRESULT;
begin
  Result := WUIRestrictedErrorDetails(ADescription, ARestricted, Err);
end;

function WUIRestrictedErrorText: string;
var
  Desc, RDesc: string;
  Err: HRESULT;
begin
  Result := '';
  if WUIRestrictedErrorDetails(Desc, RDesc, Err) then
    Result := Format('%s (0x%.8x)', [RDesc, Err]);
end;

procedure WUIShowException(E: Exception);
begin
  // Abort : exception silencieuse, comme en VCL
  if E is EAbort then
    Exit;
  if Assigned(WUIHandleException) then
    WUIHandleException(E)
  else
    MessageBox(0, PChar(E.Message), PChar(E.ClassName), MB_OK or MB_ICONERROR);
end;

type
  TGetWindowIdFromWindow = function(hwnd: HWND; out windowId: UInt64): HRESULT; stdcall;

var
  GGetWindowIdFromWindow: TGetWindowIdFromWindow;

// Export de Microsoft.Internal.FrameworkUdk.dll (Windows App SDK)
function WUIWindowIdOf(AWnd: HWND): UInt64;
var
  Lib: HMODULE;
begin
  if not Assigned(GGetWindowIdFromWindow) then
  begin
    Lib := GetModuleHandle('Microsoft.Internal.FrameworkUdk.dll');
    if Lib = 0 then
      Lib := LoadLibrary('Microsoft.Internal.FrameworkUdk.dll');
    if Lib <> 0 then
      @GGetWindowIdFromWindow := GetProcAddress(Lib, 'Windowing_GetWindowIdFromWindow');
    if not Assigned(GGetWindowIdFromWindow) then
      RaiseLastOSError;
  end;
  OleCheck(GGetWindowIdFromWindow(AWnd, Result));
end;

type
  // Windows.Graphics.RectInt32
  TWUIRectInt32 = record
    X, Y, Width, Height: Integer;
  end;
  PWUIRectInt32 = ^TWUIRectInt32;

  // Microsoft.UI.Input.IInputNonClientPointerSource et ses statiques (absentes des
  // unités WinRT de Delphi) : ordre de la table relevé dans Microsoft.UI.winmd (1.8, identique en 2.7)
  IWUINonClientPointerSource = interface(IInspectable)
    ['{471732B4-3D07-5104-B192-EBACF71E86DF}']
    function get_DispatcherQueue(out Value: IInspectable): HRESULT; stdcall;
    function ClearAllRegionRects: HRESULT; stdcall;
    function ClearRegionRects(Region: Integer): HRESULT; stdcall;
    function GetRegionRects(Region: Integer; out Count: Cardinal; out Rects: PWUIRectInt32): HRESULT; stdcall;
    function SetRegionRects(Region: Integer; Count: Cardinal; Rects: PWUIRectInt32): HRESULT; stdcall;
  end;

  IWUINonClientPointerSourceStatics = interface(IInspectable)
    ['{7D0B775C-1903-5DC7-BD2F-7A4B31F0CFF2}']
    function GetForWindowId(WindowId: UInt64; out Value: IWUINonClientPointerSource): HRESULT; stdcall;
  end;

const
  // Microsoft.UI.Input.NonClientRegionKind
  NonClientRegion_Caption = 4;
  NonClientRegion_Passthrough = 9;

function NonClientSource(AWindowId: UInt64): IWUINonClientPointerSource;
var
  Factory: IInspectable;
begin
  OleCheck(RoGetActivationFactory(TWindowsString('Microsoft.UI.Input.InputNonClientPointerSource'),
    IWUINonClientPointerSourceStatics, Factory));
  OleCheck((Factory as IWUINonClientPointerSourceStatics).GetForWindowId(AWindowId, Result));
end;

function GetNonClientRects(AWindowId: UInt64; AKind: Integer): TArray<TRect>;
var
  Count: Cardinal;
  P: PWUIRectInt32;
begin
  Result := nil;
  OleCheck(NonClientSource(AWindowId).GetRegionRects(AKind, Count, P));
  try
    SetLength(Result, Count);
    for var I := 0 to Integer(Count) - 1 do
    begin
      var R := PWUIRectInt32(PByte(P) + I * SizeOf(TWUIRectInt32))^;
      Result[I] := Rect(R.X, R.Y, R.X + R.Width, R.Y + R.Height);
    end;
  finally
    CoTaskMemFree(P);
  end;
end;

procedure SetNonClientRects(AWindowId: UInt64; AKind: Integer; const ARects: TArray<TRect>);
var
  A: TArray<TWUIRectInt32>;
begin
  SetLength(A, Length(ARects));
  for var I := 0 to High(ARects) do
  begin
    A[I].X := ARects[I].Left;
    A[I].Y := ARects[I].Top;
    A[I].Width := ARects[I].Width;
    A[I].Height := ARects[I].Height;
  end;
  if Length(A) = 0 then
    OleCheck(NonClientSource(AWindowId).ClearRegionRects(AKind))
  else
    OleCheck(NonClientSource(AWindowId).SetRegionRects(AKind, Length(A), @A[0]));
end;

function WUIGetPassthroughRects(AWindowId: UInt64): TArray<TRect>;
begin
  Result := GetNonClientRects(AWindowId, NonClientRegion_Passthrough);
end;

procedure WUISetPassthroughRects(AWindowId: UInt64; const ARects: TArray<TRect>);
begin
  SetNonClientRects(AWindowId, NonClientRegion_Passthrough, ARects);
end;

function WUIGetCaptionRects(AWindowId: UInt64): TArray<TRect>;
begin
  Result := GetNonClientRects(AWindowId, NonClientRegion_Caption);
end;

procedure WUISetCaptionRects(AWindowId: UInt64; const ARects: TArray<TRect>);
begin
  SetNonClientRects(AWindowId, NonClientRegion_Caption, ARects);
end;

type
  // Microsoft.UI.Windowing.IAppWindowTitleBar3 (Windows App SDK 1.7+, absente des
  // en-têtes Delphi ; IID relevé dans Microsoft.UI.winmd)
  IWUIAppWindowTitleBar3 = interface(IInspectable)
  ['{07146E74-0410-5597-ABA7-1AF276D2AE07}']
    function get_PreferredTheme: Integer; safecall;
    procedure put_PreferredTheme(value: Integer); safecall;
  end;

function WUIAppWindowOf(const AInner, AWindow: IInspectable): Windowing_IAppWindow;
var
  W2: IWindow2;
begin
  Result := nil;
  if Supports(AInner, IWindow2, W2) or Supports(AWindow, IWindow2, W2) then
    Result := W2.AppWindow;
end;

function TitleBar3Of(const AInner, AWindow: IInspectable): IWUIAppWindowTitleBar3;
var
  AW: Windowing_IAppWindow;
begin
  Result := nil;
  try
    AW := WUIAppWindowOf(AInner, AWindow);
    if (AW = nil) or not Supports(AW.TitleBar, IWUIAppWindowTitleBar3, Result) then
      Result := nil;
  except
    Result := nil; // runtime plus ancien : barre de titre par défaut
  end;
end;

const
  // Microsoft.UI.Windowing.TitleBarTheme : 1 suit le mode des applications, 2 clair, 3 sombre
  TitleBarThemes: array[ElementTheme] of Integer = (1, 2, 3);

procedure WUISetTitleBarTheme(const AInner, AWindow: IInspectable; ATheme: ElementTheme);
var
  TB: IWUIAppWindowTitleBar3;
begin
  TB := TitleBar3Of(AInner, AWindow);
  if TB <> nil then
    try
      TB.put_PreferredTheme(TitleBarThemes[ATheme]);
    except
    end;
end;

procedure WUIFollowContentTheme(const AInner, AWindow: IInspectable;
  const AContent: IFrameworkElement; const AAlive: IWUIAlive);
var
  TB: IWUIAppWindowTitleBar3;
begin
  WUITrackContentTheme(AContent, AAlive);
  TB := TitleBar3Of(AInner, AWindow);
  if (AContent = nil) or (TB = nil) then
    Exit;
  try
    TB.put_PreferredTheme(TitleBarThemes[AContent.ActualTheme]);
  except
  end;
  // le gestionnaire ne garde que la barre de titre (pas la fenêtre ni le contenu,
  // qui le porte) : aucune référence circulaire
  AContent.add_ActualThemeChanged(TWUIElementHandler.Create(
    procedure(Sender: IFrameworkElement)
    begin
      if Sender <> nil then
        TB.put_PreferredTheme(TitleBarThemes[Sender.ActualTheme]);
    end, AAlive));
end;

function WUIWindowHandle(const AWindow: IInspectable): HWND;
var
  Native: IWindowNative;
begin
  Result := 0;
  // Pas de Supports() : Window::QueryInterfaceImpl renvoie AddRefOuter() (le
  // compteur de références, ex. 4) au lieu de S_OK. C'est un code de succès,
  // mais Supports exige exactement S_OK.
  if (AWindow <> nil) and Succeeded(AWindow.QueryInterface(IWindowNative, Native)) and (Native <> nil) then
    Native.get_WindowHandle(Result);
end;

function WUIProcessMessagesUntil(const ADone: TFunc<Boolean>): Boolean;
var
  Msg: TMsg;
begin
  Result := True;
  while not ADone() do
  begin
    if PeekMessage(Msg, 0, 0, 0, PM_REMOVE) then
    begin
      if Msg.message = WM_QUIT then
      begin
        // Laisse la boucle WinUI principale recevoir aussi WM_QUIT
        PostQuitMessage(Msg.wParam);
        Exit(False);
      end;
      TranslateMessage(Msg);
      DispatchMessage(Msg);
    end
    else
      MsgWaitForMultipleObjectsEx(0, PHandle(nil)^, 50, QS_ALLINPUT, MWMO_INPUTAVAILABLE);
  end;
end;

procedure WUIDrainAfterClose(AMaxMs: Cardinal);
const
  PASSES_CALMES = 3;   // file vide à autant de passages de suite (environ 50 ms chacun)
var
  Start: UInt64;
  Calmes: Integer;
begin
  Start := GetTickCount64;
  Calmes := 0;
  WUIProcessMessagesUntil(
    function: Boolean
    begin
      if GetTickCount64 - Start >= AMaxMs then
        Exit(True);
      if (HiWord(GetQueueStatus(QS_ALLINPUT)) = 0) and (GDeferred = nil) then
        Inc(Calmes)
      else
        Calmes := 0;
      Result := Calmes >= PASSES_CALMES;
    end);
end;

type
  IWUIWeakReference = interface(IUnknown)
    ['{00000037-0000-0000-C000-000000000046}']
    function Resolve(const riid: TGUID; out objectReference: IInspectable): HRESULT; stdcall;
  end;

  IWUIWeakReferenceSource = interface(IUnknown)
    ['{00000038-0000-0000-C000-000000000046}']
    function GetWeakReference(out weakReference: IWUIWeakReference): HRESULT; stdcall;
  end;

function WUIWeakRef(const AObject: IInspectable): IInterface;
var
  Source: IWUIWeakReferenceSource;
  Ref: IWUIWeakReference;
begin
  Result := nil;
  // Succeeded et non Supports : certains objets WinUI renvoient un code de succès autre
  // que S_OK à QueryInterface (voir WUIWindowHandle)
  if (AObject <> nil) and Succeeded(AObject.QueryInterface(IWUIWeakReferenceSource, Source)) and
    (Source <> nil) and Succeeded(Source.GetWeakReference(Ref)) then
    Result := Ref;
end;

function WUIResolveWeak(const ARef: IInterface): IInspectable;
var
  Ref: IWUIWeakReference;
begin
  Result := nil;
  if (ARef <> nil) and Supports(ARef, IWUIWeakReference, Ref) then
    if Failed(Ref.Resolve(IInspectable, Result)) then
      Result := nil;
end;

function WUIAwaitAsync(const AOperation: IInspectable; ATimeoutMs: Cardinal): Boolean;
var
  Info: IAsyncInfo;
  Start: UInt64;
begin
  Info := AOperation as IAsyncInfo;
  Start := GetTickCount64;
  WUIProcessMessagesUntil(
    function: Boolean
    begin
      Result := (Info.Status <> AsyncStatus.Started) or
        ((ATimeoutMs <> INFINITE) and (GetTickCount64 - Start >= ATimeoutMs));
    end);
  if Info.Status = AsyncStatus.Started then
    Info.Cancel;   // délai dépassé
  Result := Info.Status = AsyncStatus.Completed;
end;

{ WUIWhenAsync }

type
  // Opération suivie : son état est relu par une minuterie du fil de l'interface (une seule
  // pour toutes les opérations), ce qui vaut pour tous les genres d'opérations
  // (IAsyncAction, IAsyncOperation<T>, avec progression), dont le gestionnaire Completed
  // a une interface propre à chaque type de résultat
  TWUIAsyncWait = class(TInterfacedObject, IWUIAsyncWait)
  private
    FInfo: IAsyncInfo;
    FDone: TProc<TWUIAsyncStatus>;
    FDeadline: UInt64;   // 0 : sans délai
    FFinished: Boolean;
    procedure Finish(AStatus: TWUIAsyncStatus);
    function Check: Boolean;
  public
    procedure Cancel;
    function Done: Boolean;
  end;

const
  ASYNC_POLL_MS = 10;

var
  GAsyncWaits: TList<IWUIAsyncWait>;
  GAsyncTimer: UIntPtr;

procedure AsyncTimerProc(Wnd: HWND; Msg: UINT; Id: UIntPtr; Time: DWORD); stdcall;
begin
  if GAsyncWaits = nil then
    Exit;
  // copie : un ADone peut suivre une nouvelle opération
  var Items := GAsyncWaits.ToArray;
  for var W in Items do
    if TWUIAsyncWait(W).Check then
      GAsyncWaits.Remove(W);
  if GAsyncWaits.Count = 0 then
  begin
    KillTimer(0, GAsyncTimer);
    GAsyncTimer := 0;
  end;
end;

procedure TWUIAsyncWait.Finish(AStatus: TWUIAsyncStatus);
begin
  if FFinished then
    Exit;
  FFinished := True;
  var Proc := FDone;
  FDone := nil;
  if Assigned(Proc) then
    try
      Proc(AStatus);
    except
      on E: Exception do
        WUIShowException(E);
    end;
end;

// True : opération finie, ADone appelée
function TWUIAsyncWait.Check: Boolean;
begin
  if FFinished then
    Exit(True);
  try
    case FInfo.Status of
      AsyncStatus.Started:
        if (FDeadline <> 0) and (GetTickCount64 >= FDeadline) then
        begin
          FInfo.Cancel;
          Finish(asTimeout);
        end;
      AsyncStatus.Completed:
        Finish(asCompleted);
      AsyncStatus.Canceled:
        Finish(asCanceled);
    else
      Finish(asError);
    end;
  except
    Finish(asError);
  end;
  Result := FFinished;
end;

procedure TWUIAsyncWait.Cancel;
begin
  if FFinished then
    Exit;
  try
    FInfo.Cancel;
  except
    // déjà finie
  end;
  // une opération qui ignore l'annulation est tout de même considérée comme annulée
  Finish(asCanceled);
end;

function TWUIAsyncWait.Done: Boolean;
begin
  Result := FFinished;
end;

function WUIWhenAsync(const AOperation: IInspectable; const ADone: TProc<TWUIAsyncStatus>;
  ATimeoutMs: Cardinal): IWUIAsyncWait;
var
  W: TWUIAsyncWait;
begin
  W := TWUIAsyncWait.Create;
  Result := W;
  W.FInfo := AOperation as IAsyncInfo;
  W.FDone := ADone;
  if ATimeoutMs <> INFINITE then
    W.FDeadline := GetTickCount64 + ATimeoutMs;
  // déjà finie (résultat en cache) : ADone tout de suite, comme un await
  if W.Check then
    Exit;
  if GAsyncWaits = nil then
    GAsyncWaits := TList<IWUIAsyncWait>.Create;
  GAsyncWaits.Add(Result);
  if GAsyncTimer = 0 then
    GAsyncTimer := SetTimer(0, 0, ASYNC_POLL_MS, @AsyncTimerProc);
end;

{ Bootstrap }

procedure WUIExtractResource(const AResName, APath: string);
var
  Res: TResourceStream;
  Tmp: string;
begin
  Res := TResourceStream.Create(FindResourceHInstance(HInstance), AResName, RT_RCDATA);
  try
    if TFile.Exists(APath) and (TFile.GetSize(APath) = Res.Size) then
      Exit;
    ForceDirectories(ExtractFileDir(APath));
    Tmp := APath + '.' + IntToStr(GetCurrentProcessId) + '.tmp';
    Res.SaveToFile(Tmp);
    if not MoveFileEx(PChar(Tmp), PChar(APath), MOVEFILE_REPLACE_EXISTING) then
    begin
      // écrit (et chargé) entre-temps par un autre processus : même contenu
      System.SysUtils.DeleteFile(Tmp);
      if not (TFile.Exists(APath) and (TFile.GetSize(APath) = Res.Size)) then
        RaiseLastOSError;
    end;
  finally
    Res.Free;
  end;
end;

function ExtractBootstrap: string;
begin
  Result := TPath.Combine(TPath.GetCachePath, 'WinUIForDelphi\' + BOOTSTRAP_VERSION + '\' + BOOTSTRAP_ARCH +
    '\' + BOOTSTRAP_DLL);
  WUIExtractResource(BOOTSTRAP_RES, Result);
end;

// Message affiché à l'utilisateur final quand le runtime manque : dans la langue de
// Windows (anglais, français, allemand, japonais)
function BootstrapErrorText: string;
const
  Sdk = 'Windows App SDK ' + WINDOWSAPPSDK_RELEASE_NAME;
  Url = WINDOWSAPPSDK_DOWNLOAD_URL;
begin
  // %0 : HRESULT ; %1 : architecture du runtime à installer (x86, x64)
  case GetUserDefaultUILanguage and $3FF of
    LANG_FRENCH:
      Result := 'Impossible d''initialiser ' + Sdk + ' (HRESULT 0x%0:.8x).'#13#10 +
        'Installez le runtime (%1:s) : ' + Url;
    LANG_GERMAN:
      Result := Sdk + ' kann nicht initialisiert werden (HRESULT 0x%0:.8x).'#13#10 +
        'Installieren Sie die Laufzeitumgebung (%1:s): ' + Url;
    LANG_JAPANESE:
      Result := Sdk + ' を初期化できません (HRESULT 0x%0:.8x)。'#13#10 +
        'ランタイム (%1:s) をインストールしてください: ' + Url;
  else
    Result := 'Cannot initialize ' + Sdk + ' (HRESULT 0x%0:.8x).'#13#10 +
      'Install the runtime (%1:s): ' + Url;
  end;
  // processus élevé (application, ou RAD Studio lancé en administrateur) : piste à
  // vérifier en premier si le runtime est pourtant installé
  if WUIIsElevated then
    case GetUserDefaultUILanguage and $3FF of
      LANG_FRENCH:
        Result := Result + #13#10'Le programme tourne en administrateur : si le runtime est bien installé, ' +
          'relancez-le sans élévation.';
      LANG_GERMAN:
        Result := Result + #13#10'Das Programm läuft als Administrator: Ist die Laufzeit installiert, ' +
          'starten Sie es ohne Erhöhung neu.';
      LANG_JAPANESE:
        Result := Result + #13#10'プログラムは管理者として実行されています。ランタイムがインストール済みの場合は、' +
          '昇格せずに再起動してください。';
    else
      Result := Result + #13#10'The program runs as administrator: if the runtime is installed, ' +
        'restart it without elevation.';
    end;
end;

function WUIIsPackaged: Boolean;
var
  Len: Cardinal;
begin
  Len := 0;
  Result := GetCurrentPackageFullName(Len, nil) <> APPMODEL_ERROR_NO_PACKAGE;
end;

function WUIDesignHost: Boolean;
begin
  // designideNNN.bpl (cœur du concepteur de fiches) n'est chargé que par RAD Studio,
  // avant tout paquet de conception ; jamais par une application, même en paquets
  Result := GetModuleHandle(PChar(Format('designide%d.bpl', [Round(RTLVersion * 10)]))) <> 0;
end;

function WUIIsElevated: Boolean;
var
  Token: THandle;
  Elevation: DWORD;   // TOKEN_ELEVATION.TokenIsElevated
  Len: DWORD;
begin
  Result := False;
  if not OpenProcessToken(GetCurrentProcess, TOKEN_QUERY, Token) then
    Exit;
  try
    Result := GetTokenInformation(Token, TokenElevation, @Elevation, SizeOf(Elevation), Len) and
      (Elevation <> 0);
  finally
    CloseHandle(Token);
  end;
end;

var
  GBootstrapDone: Boolean;  // runtime amorcé avec succès (ou application packagée)
  GComReady: Boolean;       // appartement STA du thread préparé (une seule fois)
  GDpiDone: Boolean;

procedure WUIBootstrapRuntime;
var
  LocalDll: string;
  Lib: HMODULE;
  Init: TMddBootstrapInitialize;
  HR: HRESULT;
begin
  // GBootstrapDone n'est posé qu'après un succès : un appel suivant à un échec
  // recommence (et relève le même message localisé), au lieu de croire le runtime chargé
  if GBootstrapDone then
    Exit;
  // garantie centrale : un test csDesigning oublié ne démarre pas WinUI dans l'IDE
  if WUIDesignHost then
    raise EInvalidOperation.Create(XT(sNoWinUIInIde));

  if not GComReady then
  begin
    // WinUI 3 exige un thread STA. RoInitType vaut STA dès l'initialisation de cette
    // unité (System.Win.WinRT initialise sinon en MTA) : l'appartement est déjà le bon,
    // les objets COM créés avant (ADO, TWebBrowser dans FormCreate) restent valides.
    // Seulement s'il a été initialisé en MTA ailleurs : refait en STA.
    HR := CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
    if HR = RPC_E_CHANGED_MODE then
    begin
      CoUninitialize;
      OleCheck(CoInitializeEx(nil, COINIT_APARTMENTTHREADED));
    end;
    // Référence supplémentaire volontairement jamais libérée : comme une app
    // C++/WinUI, l'appartement n'est pas détruit avant la fin du processus. Sinon
    // le CoUninitialize de la finalisation RTL décharge des DLL WinRT et les
    // destructeurs statiques de Microsoft.UI.Xaml.Controls.dll plantent à la sortie.
    CoInitializeEx(nil, COINIT_APARTMENTTHREADED);
    GComReady := True;
  end;

  // Application packagée (MSIX) : le manifeste déclare la dépendance au framework
  // Microsoft.WindowsAppRuntime.<version>, que Windows relie au processus dès le
  // lancement. L'amorçage dynamique est alors inutile.
  if WUIIsPackaged then
  begin
    GBootstrapDone := True;
    Exit;
  end;

  LocalDll := TPath.Combine(ExtractFilePath(ParamStr(0)), BOOTSTRAP_DLL);
  if TFile.Exists(LocalDll) then
    Lib := LoadLibrary(PChar(LocalDll))
  else
    Lib := LoadLibrary(PChar(ExtractBootstrap));
  if Lib = 0 then
    RaiseLastOSError;
  try
    @Init := GetProcAddress(Lib, 'MddBootstrapInitialize');
    if not Assigned(Init) then
      RaiseLastOSError;
    HR := Init(WINDOWSAPPSDK_RELEASE_MAJORMINOR, nil, WINDOWSAPPSDK_MIN_VERSION);
    if Failed(HR) then
      raise EOSError.CreateFmt(BootstrapErrorText, [HR, BOOTSTRAP_ARCH]);
  except
    // échec : la DLL est relâchée, l'appel suivant refait tout
    FreeLibrary(Lib);
    raise;
  end;
  GBootstrapLib := Lib;
  GBootstrapDone := True;
end;

procedure WUIBootstrapInitialize;
begin
  // WinUI gère lui-même le DPI : processus Per-Monitor V2 même sans manifeste. Pas
  // pour des îlots dans une application VCL : son manifeste décide (des fenêtres VCL
  // existent déjà, changer de mode en cours de route les mélangerait). Fait même si
  // le runtime a déjà été amorcé sans (WUIBootstrapRuntime, ex. WUISingleInstance)
  if not GIslandsBoot and not GDpiDone then
  begin
    SetProcessDpiAwarenessContext(DPI_AWARENESS_CONTEXT_PER_MONITOR_AWARE_V2);
    GDpiDone := True;
  end;
  WUIBootstrapRuntime;
end;

var
  GRuntimeShutdownProcs: TArray<TProc>;   // WUIRegisterRuntimeShutdown

procedure WUIRegisterRuntimeShutdown(const AProc: TProc);
begin
  if Assigned(AProc) then
    GRuntimeShutdownProcs := GRuntimeShutdownProcs + [AProc];
end;

// Dernière inscrite, première appelée ; une seule fois
procedure RunRuntimeShutdownProcs;
begin
  var Procs := GRuntimeShutdownProcs;
  GRuntimeShutdownProcs := nil;
  for var I := High(Procs) downto 0 do
    try
      Procs[I]();
    except
      on E: Exception do
        OutputDebugString(PChar('WinUI.Interop: ' + E.ClassName + ': ' + E.Message));
    end;
end;

procedure WUIBootstrapShutdown;
var
  Shutdown: TMddBootstrapShutdown;
begin
  RunRuntimeShutdownProcs;
  if GBootstrapLib = 0 then
    Exit;
  @Shutdown := GetProcAddress(GBootstrapLib, 'MddBootstrapShutdown');
  if Assigned(Shutdown) then
    Shutdown;
end;

{ Application XAML }

type
  TAppInitCallback = class(TInterfacedObject, ApplicationInitializationCallback)
  private
    FOnLaunched: TWUILaunchedProc;
  public
    constructor Create(const AOnLaunched: TWUILaunchedProc);
    procedure Invoke(p: IApplicationInitializationCallbackParams); safecall;
  end;

constructor TAppInitCallback.Create(const AOnLaunched: TWUILaunchedProc);
begin
  inherited Create;
  FOnLaunched := AOnLaunched;
end;

// Objet Application XAML (agrégation : outer Delphi, inner WinUI) ; Application.Start
// (TAppInitCallback) ou îlots d'une application VCL (WUIInitializeIslands)
procedure CreateXamlApp(const AOnLaunched: TWUILaunchedProc);
var
  Outer: TWUIXamlApp;
begin
  Outer := TWUIXamlApp.Create(AOnLaunched);
  GAppOuter := Outer;
  GAppWrapper := TApplication.Factory.CreateInstance(GAppOuter, GAppInner);
  Outer.Inner := GAppInner as IApplicationOverrides;
  Outer.InnerUnknown := GAppInner;
end;

procedure TAppInitCallback.Invoke(p: IApplicationInitializationCallbackParams);
begin
  CreateXamlApp(FOnLaunched);
end;

var
  GDeferredQueued: Boolean;

// Références gardées jusqu'à la fin de l'événement en cours (Window.Closed…), puis
// relâchées au tour de boucle suivant : une fenêtre fermée ne reste pas en mémoire
// jusqu'à la sortie de l'application
procedure WUIDeferRelease(const AIntf: IInterface);
begin
  if AIntf = nil then
    Exit;
  GDeferred := GDeferred + [AIntf];
  // îlots (application VCL) aussi : le minuteur de WUIRunLater est un minuteur de
  // thread, distribué par la boucle de messages de la VCL comme par celle de WinUI
  if not GDeferredQueued and (WUIXamlRunning or GIslandsReady) then
  begin
    GDeferredQueued := True;
    WUIRunLater(
      procedure
      begin
        GDeferredQueued := False;
        GDeferred := nil;
      end);
  end;
end;

// Procédures en attente et références différées abandonnées (fin de la boucle WinUI,
// arrêt des îlots) : plus rien ne doit s'exécuter sur des objets en cours de libération
procedure PurgeLater; forward;

{ WUIRunLater : TThread.Queue / ForceQueue ne fonctionnent pas (la boucle WinUI
  n'appelle jamais CheckSynchronize). Un minuteur Windows ponctuel, distribué
  par la boucle de messages WinUI, exécute les procédures en attente. }

var
  GLater: TArray<TProc>;
  GLaterTimer: UINT_PTR;

procedure LaterTimerProc(Wnd: HWND; Msg: UINT; IdEvent: UINT_PTR; Time: DWORD); stdcall;
var
  Procs: TArray<TProc>;
begin
  KillTimer(0, GLaterTimer);
  GLaterTimer := 0;
  Procs := GLater;
  GLater := nil;
  for var P in Procs do
    try
      P();
    except
      on E: Exception do
        WUIShowException(E);
    end;
end;

var
  GTraceFichier: string;
  GTraceLu: Boolean;

function WUITraceActive: Boolean;
begin
  if not GTraceLu then
  begin
    GTraceLu := True;
    GTraceFichier := GetEnvironmentVariable('WUI_TRACE');
  end;
  Result := GTraceFichier <> '';
end;

var
  GInputBlockers: TArray<TWUIInputBlocker>;

procedure WUIRegisterInputBlocker(ABlocker: TWUIInputBlocker);
begin
  SetLength(GInputBlockers, Length(GInputBlockers) + 1);
  GInputBlockers[High(GInputBlockers)] := ABlocker;
end;

function WUIBlockWindowInput(AWnd: HWND; ABlocked: Boolean): Boolean;
begin
  Result := False;
  if AWnd <> 0 then
    for var B in GInputBlockers do
      if B(AWnd, ABlocked) then
        Exit(True);
end;

function WUISetContentInputBlocked(const AContent: IInspectable; ABlocked: Boolean;
  AVisibleAfter: Boolean): Boolean;
var
  Elem: IUIElement;
begin
  Result := True;
  if not Supports(AContent, IUIElement, Elem) then
    Exit;
  try
    Result := Elem.IsHitTestVisible;
    if ABlocked then
      Elem.IsHitTestVisible := False
    else
      Elem.IsHitTestVisible := AVisibleAfter;
  except
    // contenu détruit pendant la fermeture (RO_E_CLOSED…)
    on EOleSysError do
      ;
    on ESafecallException do
      ;
  end;
end;

procedure WUITrace(const S: string);
var
  F: TextFile;
begin
  if not WUITraceActive then
    Exit;
  try
    AssignFile(F, GTraceFichier);
    if FileExists(GTraceFichier) then
      Append(F)
    else
      Rewrite(F);
    try
      Writeln(F, FormatDateTime('hh:nn:ss.zzz', Now) + ' ' + S);
    finally
      CloseFile(F);
    end;
  except
  end;
end;

procedure WUIRunLater(const AProc: TProc; const AAlive: IWUIAlive);
begin
  if AAlive = nil then
    GLater := GLater + [AProc]
  else
    GLater := GLater + [
      procedure
      begin
        if AAlive.IsAlive then
          AProc();
      end];
  if GLaterTimer = 0 then
    GLaterTimer := SetTimer(0, 0, 10, @LaterTimerProc);
end;

type
  TWUIAlive = class(TInterfacedObject, IWUIAlive)
  private
    FAlive: Boolean;
    FBound: TDictionary<TWUIAliveBound, Boolean>;   // gestionnaires liés (TWUIAliveBound)
  public
    destructor Destroy; override;
    function IsAlive: Boolean;
    procedure Kill;
  end;

destructor TWUIAlive.Destroy;
begin
  FBound.Free;
  inherited;
end;

function TWUIAlive.IsAlive: Boolean;
begin
  Result := FAlive;
end;

// Gestionnaires liés : closures lâchées. Références tenues pendant le parcours (lâcher
// une closure peut libérer d'autres gestionnaires, qui se retirent de la liste).
procedure TWUIAlive.Kill;
var
  Refs: TArray<IInterface>;
  Objs: TArray<TWUIAliveBound>;
begin
  FAlive := False;
  if (FBound = nil) or (FBound.Count = 0) then
    Exit;
  Objs := FBound.Keys.ToArray;
  FBound.Clear;
  SetLength(Refs, Length(Objs));
  for var I := 0 to High(Objs) do
    Refs[I] := Objs[I];
  for var O in Objs do
    O.DropProcs;
end;

{ TWUIAliveBound }

constructor TWUIAliveBound.Create(const AAlive: IWUIAlive);
var
  A: TObject;
begin
  inherited Create;
  FAlive := AAlive;
  if AAlive = nil then
    Exit;
  A := AAlive as TObject;
  if (A is TWUIAlive) and TWUIAlive(A).FAlive then
  begin
    if TWUIAlive(A).FBound = nil then
      TWUIAlive(A).FBound := TDictionary<TWUIAliveBound, Boolean>.Create;
    TWUIAlive(A).FBound.AddOrSetValue(Self, True);
  end;
end;

destructor TWUIAliveBound.Destroy;
var
  A: TObject;
begin
  if FAlive <> nil then
  begin
    A := FAlive as TObject;
    if (A is TWUIAlive) and (TWUIAlive(A).FBound <> nil) then
      TWUIAlive(A).FBound.Remove(Self);
  end;
  inherited;
end;

function WUINewAlive: IWUIAlive;
var
  A: TWUIAlive;
begin
  A := TWUIAlive.Create;
  A.FAlive := True;
  Result := A;
end;

procedure PurgeLater;
begin
  if GLaterTimer <> 0 then
    KillTimer(0, GLaterTimer);
  GLaterTimer := 0;
  GLater := nil;
  GDeferredQueued := False;
end;

{ TThread.Synchronize / Queue / ForceQueue (et donc TTask qui revient à
  l'interface) pendant la boucle WinUI : comme la VCL, WakeMainThread poste un
  message à une fenêtre cachée du thread principal, qui appelle CheckSynchronize.
  Sans cela, Queue ne s'exécute jamais et Synchronize bloque son thread. }

const
  WM_WUI_SYNC = WM_APP + $3A58;

type
  TWUISyncWindow = class
  private
    FWnd: HWND;
    procedure WndProc(var Msg: TMessage);
    procedure Wake(Sender: TObject);
  public
    constructor Create;
    destructor Destroy; override;
  end;

constructor TWUISyncWindow.Create;
begin
  inherited;
  FWnd := AllocateHWnd(WndProc);
end;

destructor TWUISyncWindow.Destroy;
begin
  DeallocateHWnd(FWnd);
  inherited;
end;

procedure TWUISyncWindow.WndProc(var Msg: TMessage);
begin
  if Msg.Msg = WM_WUI_SYNC then
    CheckSynchronize
  else
    Msg.Result := DefWindowProc(FWnd, Msg.Msg, Msg.WParam, Msg.LParam);
end;

procedure TWUISyncWindow.Wake(Sender: TObject);
begin
  PostMessage(FWnd, WM_WUI_SYNC, 0, 0);
end;

// Libère l'objet Application XAML. FInner vient d'un QueryInterface sur l'inner
// agrégé : ses AddRef/Release sont délégués à l'outer, c'est donc une référence de
// l'outer sur lui-même (cycle) qu'il faut rompre, sinon l'outer et la closure
// OnLaunched ne sont jamais libérés. L'ordre compte : le wrapper avant l'inner.
procedure ReleaseXamlApp;
begin
  WUIRemoveAppResources;
  GAppWrapper := nil;
  if GAppOuter <> nil then
  begin
    var Outer := GAppOuter as TObject;
    if Outer is TWUIXamlApp then
    begin
      TWUIXamlApp(Outer).FOnLaunched := nil;
      TWUIXamlApp(Outer).FInner := nil;
    end;
  end;
  GAppOuter := nil;
  GAppInner := nil;
end;

procedure WUIRunXamlApplication(const AOnLaunched: TWUILaunchedProc);
var
  Sync: TWUISyncWindow;
  OldWake: TNotifyEvent;
begin
  Sync := TWUISyncWindow.Create;
  OldWake := WakeMainThread;
  WakeMainThread := Sync.Wake;
  try
    // appels déjà en attente (ex. TThread.ForceQueue dans OnCreate)
    Sync.Wake(nil);
    TApplication.Start(TAppInitCallback.Create(AOnLaunched));
  finally
    WakeMainThread := OldWake;
    // derniers appels en attente, avant la libération des fiches
    CheckSynchronize;
    Sync.Free;
  end;
  WUIXamlRunning := False;
  PurgeLater;
  GDeferred := nil;
  ReleaseAppStyles(False);
  ReleaseXamlApp;
end;

procedure WUIMergeXamlControlsResources;
begin
  if GAppWrapper = nil then
    Exit;
  var Dict := TXamlControlsResources.Create as IResourceDictionary;
  GAppWrapper.Resources.MergedDictionaries.Append(Dict);
  // rôles de design par défaut (surfaces, textes : valeurs de Fluent), que le style de
  // l'application, fusionné après, redéfinit
  GDesignDict := nil;
  try
    GDesignDict := WUILoadXaml(WUIDesignDefaultsXaml) as IResourceDictionary;
    GAppWrapper.Resources.MergedDictionaries.Append(GDesignDict);
  except
    on E: Exception do
    begin
      GDesignDict := nil;
      WUIShowException(E);
    end;
  end;
  // remplacements du kit (WUISelectionResources) : fusionnés après, ils l'emportent
  GSelectionDict := nil;
  if WUISelectionResources <> '' then
    try
      GSelectionDict := WUILoadXaml(WUISelectionResources) as IResourceDictionary;
      GAppWrapper.Resources.MergedDictionaries.Append(GSelectionDict);
    except
      GSelectionDict := nil;
      // XAML refusé : rendu Fluent d'origine
    end;
  // couleur d'accent et styles de l'application (WUISetAccentColor, WUISetAppResources)
  MergeAppStyles;
end;

var
  // clés posées par WUIAddAppResource, retirées par ReleaseXamlApp : sinon les objets
  // Delphi (convertisseurs…) restent tenus par Application.Resources (fuite)
  GAppResourceKeys: TArray<string>;

procedure WUIAddAppResource(const Key: string; const Value: IInspectable);
begin
  if GAppWrapper = nil then
    Exit;
  var Map := GAppWrapper.Resources as IMap_2__IInspectable__IInspectable;
  var K := WUIBoxString(Key);
  if not Map.HasKey(K) then
  begin
    Map.Insert(K, Value);
    GAppResourceKeys := GAppResourceKeys + [Key];
  end;
end;

procedure WUIRemoveAppResources;
begin
  if (GAppWrapper <> nil) and (GAppResourceKeys <> nil) then
    try
      var Map := GAppWrapper.Resources as IMap_2__IInspectable__IInspectable;
      for var Key in GAppResourceKeys do
      begin
        var K := WUIBoxString(Key);
        if Map.HasKey(K) then
          Map.Remove(K);
      end;
    except
      // fin de processus : on libère quand même
    end;
  GAppResourceKeys := nil;
end;

{ Couleur d'accent et styles de l'application }

type
  TWUIAppDict = record
    Key: string;
    Xaml: string;
    Dict: IResourceDictionary;   // nil tant que WinUI n'a pas démarré
  end;

  // Pinceaux Fluent : hors dictionnaires de thème, thème clair, thème sombre
  TWUIAccentPart = (apTop, apLight, apDark);

var
  GAppDicts: TList<TWUIAppDict>;
  GAccent: Cardinal = WUI_ACCENT_SYSTEM;
  GAccentDict: IResourceDictionary;
  GAccentSkip: string;   // '|Clé|Clé|' : pinceaux définis par le style de l'application
  GLiveShades: array[TWUIAccentPart] of TWUIAccentShades;   // nuances que portent les pinceaux créés
  GLiveShadesKnown: Boolean;
  // Thème affiché par au moins une racine (WUITrackContentTheme). Les pinceaux d'un
  // thème jamais affiché ne sont pas touchés : parcourir son dictionnaire les créerait
  // hors de leur thème (ex. pinceaux sombres aux couleurs claires).
  GThemeShown: array[apLight..apDark] of Boolean;

const
  ACCENT_KEYS: array[0..6] of string = ('SystemAccentColor', 'SystemAccentColorLight1',
    'SystemAccentColorLight2', 'SystemAccentColorLight3', 'SystemAccentColorDark1',
    'SystemAccentColorDark2', 'SystemAccentColorDark3');

function WUIResourceDictionaryXaml(const AXaml: string): string;
var
  S: string;
begin
  S := Trim(AXaml);
  // fichier .xaml : déclaration XML et commentaires avant la racine ignorés
  while S.StartsWith('<?') or S.StartsWith('<!--') do
  begin
    var Close := '?>';
    if S.StartsWith('<!--') then
      Close := '-->';
    var P := Pos(Close, S);
    if P = 0 then
      Break;
    S := TrimLeft(Copy(S, P + Length(Close), MaxInt));
  end;
  if S.StartsWith('<ResourceDictionary') and not S.StartsWith('<ResourceDictionary.') then
  begin
    // espaces de noms ajoutés s'ils manquent (racine écrite à la main)
    if Pos('xmlns=', Copy(S, 1, Pos('>', S))) = 0 then
      S := '<ResourceDictionary ' + WUI_XMLNS + Copy(S, Length('<ResourceDictionary') + 1, MaxInt);
    Exit(S);
  end;
  Result := '<ResourceDictionary ' + WUI_XMLNS + '>' + S + '</ResourceDictionary>';
end;

function RgbHex(ARgb: Cardinal): string;
begin
  Result := '#FF' + IntToHex(ARgb and $FFFFFF, 6);
end;

function WUIAccentShades(ARgb: Cardinal): TWUIAccentShades;
const
  // vers le blanc (Light1..3) et vers le noir (Dark1..3) : écarts relevés sur les
  // palettes d'accent de Windows (registre Explorer\Accent\AccentPalette)
  LIGHT: array[0..2] of Double = (0.20, 0.50, 0.70);
  DARK: array[0..2] of Double = (0.77, 0.56, 0.31);
var
  R, G, B: Integer;

  function Mix(T: Double): Cardinal;
  begin
    Result := (Cardinal(Round(R + (255 - R) * T)) shl 16) or
      (Cardinal(Round(G + (255 - G) * T)) shl 8) or Cardinal(Round(B + (255 - B) * T));
  end;

  function Scale(F: Double): Cardinal;
  begin
    Result := (Cardinal(Round(R * F)) shl 16) or (Cardinal(Round(G * F)) shl 8) or
      Cardinal(Round(B * F));
  end;

begin
  R := (ARgb shr 16) and $FF;
  G := (ARgb shr 8) and $FF;
  B := ARgb and $FF;
  Result[0] := ARgb and $FFFFFF;
  for var I := 0 to 2 do
  begin
    Result[1 + I] := Mix(LIGHT[I]);
    Result[4 + I] := Scale(DARK[I]);
  end;
end;

// Nuances d'accent de Windows (palette du registre), celles des pinceaux Fluent tant
// que l'application n'en impose pas d'autres ; bleu par défaut de Windows sinon
function SystemAccentShades: TWUIAccentShades;
const
  // ordre de AccentPalette : Light3, Light2, Light1, Accent, Dark1, Dark2, Dark3
  ORDER: array[0..6] of Integer = (3, 2, 1, 0, 4, 5, 6);
var
  Key: HKEY;
  Data: array[0..31] of Byte;
  Size, Kind: DWORD;
begin
  Result := WUIAccentShades($0078D4);
  if RegOpenKeyEx(HKEY_CURRENT_USER, 'Software\Microsoft\Windows\CurrentVersion\Explorer\Accent',
    0, KEY_READ, Key) <> ERROR_SUCCESS then
    Exit;
  try
    Size := SizeOf(Data);
    if (RegQueryValueEx(Key, 'AccentPalette', nil, @Kind, @Data, @Size) = ERROR_SUCCESS) and
      (Size >= 28) then
      for var I := 0 to 6 do
      begin
        var P := ORDER[I] * 4;
        Result[I] := (Cardinal(Data[P]) shl 16) or (Cardinal(Data[P + 1]) shl 8) or Data[P + 2];
      end;
  finally
    RegCloseKey(Key);
  end;
end;

function AppResources: IResourceDictionary;
begin
  Result := nil;
  if GAppWrapper <> nil then
    Exit(GAppWrapper.Resources);
  // fenêtres d'une DLL dans une application WinUI : ressources de l'hôte
  if WUIXamlRunning then
    try
      Result := Winapi.Microsoft.UI.Xaml.TApplication.Current.Resources;
    except
      Result := nil;
    end;
end;

function LoadDictionary(const AXaml: string): IResourceDictionary;
var
  Obj: IInspectable;
begin
  try
    Obj := WUILoadXaml(WUIResourceDictionaryXaml(AXaml));
  except
    on E: Exception do
      raise EWUIStyleError.Create(E.Message);
  end;
  if not Supports(Obj, IResourceDictionary, Result) then
    raise EWUIStyleError.Create(XT(sDictionaryExpected));
end;

// Remplace AOld par ANew dans les dictionnaires fusionnés de l'application (même
// rang : l'ordre de priorité ne change pas) ; ANew nil : AOld retiré ; AOld nil :
// ANew ajouté à la fin
procedure SwapMerged(const AOld, ANew: IResourceDictionary);
var
  Res: IResourceDictionary;
  Idx: Cardinal;
begin
  Res := AppResources;
  if Res = nil then
    Exit;
  var Merged := Res.MergedDictionaries;
  if (AOld <> nil) and Merged.IndexOf(AOld, Idx) then
  begin
    if ANew <> nil then
      Merged.SetAt(Idx, ANew)
    else
      Merged.RemoveAt(Idx);
  end
  else if ANew <> nil then
    Merged.Append(ANew);
end;

// Pinceaux du premier niveau des dictionnaires (hors dictionnaires de thème) déjà
// créés : une couleur d'accent ajoutée après coup dans les ressources n'y change rien.
// Leur couleur est donc reprise, nuance par nuance.
// Les pinceaux des dictionnaires de thème ne sont jamais touchés ici : lire un
// dictionnaire de thème qui n'est pas affiché y crée ses ressources avec leurs
// références (alias StaticResource) résolues dans le thème affiché, et elles le restent
// (fiche passée ensuite en sombre : pinceaux du thème clair). Le dictionnaire d'accent
// en fournit des remplaçants (AccentDictionaryXaml), que l'aller-retour de thème des
// racines (WUIRefreshThemeResources) fait prendre aux contrôles affichés.
procedure RetintAccentBrushes(const AOld, ANew: TWUIAccentShades; APart: TWUIAccentPart);

  function Mapped(var C: Winapi.CommonTypes.Color): Boolean;
  var
    Rgb: Cardinal;
  begin
    Rgb := (Cardinal(C.R) shl 16) or (Cardinal(C.G) shl 8) or C.B;
    for var I := 0 to 6 do
      if AOld[I] = Rgb then
      begin
        C.R := (ANew[I] shr 16) and $FF;
        C.G := (ANew[I] shr 8) and $FF;
        C.B := ANew[I] and $FF;
        Exit(True);
      end;
    Result := False;
  end;

  procedure Retint(const ADict: IResourceDictionary);
  var
    It: IIterator_1__IKeyValuePair_2__IInspectable__IInspectable;
    SB: Winapi.Microsoft.UI.Xaml.Media.ISolidColorBrush;
    GB: Winapi.Microsoft.UI.Xaml.Media.IGradientBrush;
    C: Winapi.CommonTypes.Color;
  begin
    It := (ADict as IIterable_1__IKeyValuePair_2__IInspectable__IInspectable).First;
    while It.HasCurrent do
    begin
      try
        var V := It.Current.Value;
        if Supports(V, Winapi.Microsoft.UI.Xaml.Media.ISolidColorBrush, SB) then
        begin
          C := SB.get_Color;
          if Mapped(C) then
            SB.put_Color(C);
        end
        else if Supports(V, Winapi.Microsoft.UI.Xaml.Media.IGradientBrush, GB) then
        begin
          var Stops := GB.GradientStops;
          for var I := 0 to Integer(Stops.Size) - 1 do
          begin
            var Stop := Stops.GetAt(I);
            C := Stop.get_Color;
            if Mapped(C) then
              Stop.put_Color(C);
          end;
        end;
      except
        // ressource qui ne se crée pas hors de son contexte : ignorée
      end;
      It.MoveNext;
    end;
  end;

var
  Res: IResourceDictionary;
begin
  Res := AppResources;
  if (Res = nil) or (APart <> apTop) then
    Exit;
  var Merged := Res.MergedDictionaries;
  for var D := 0 to Integer(Merged.Size) - 1 do
  begin
    var Dict := Merged.GetAt(D);
    // dictionnaire du style (WinUI.StyleManager) : ses pinceaux sont générés à jour, et
    // parcourir ses dictionnaires de thème y recrée les ressources hors de leur thème
    // (fiche passée ensuite en sombre : pinceaux clairs et texte sombre mélangés)
    if WUISameObject(Dict, GAccentDict) or ((GStyleDict <> nil) and WUISameObject(Dict, GStyleDict)) then
      Continue;
    Retint(Dict);
  end;
end;

// Nuance d'accent (indice de TWUIAccentShades) du premier jeton d'accent de la chaîne
// 'Jeton|Alias…' de la table des pinceaux ; -1 si le pinceau ne dérive pas de l'accent
function AccentShadeIndex(const AChain: string): Integer;
begin
  for var T in AChain.Split(['|']) do
    for var I := 0 to 6 do
      if T = ACCENT_KEYS[I] then
        Exit(I);
  Result := -1;
end;

// Dictionnaire de la couleur d'accent : ses sept nuances, et les pinceaux Fluent qui en
// dérivent (table WinUI.StyleTokens), par thème. Les pinceaux de Fluent déjà créés ne
// relisent pas l'accent de l'application quand ils sont réévalués : ceux-ci les
// remplacent, et l'aller-retour de thème des racines les fait prendre aux contrôles
// affichés. Les clés que le kit redéfinit pour la sélection (WUISelectionResources)
// restent les siennes.
function AccentDictionaryXaml(const AShades: TWUIAccentShades; AScope: Boolean; const ASkip: string): string;

  function ThemePart(ADark: Boolean; const AShades: TWUIAccentShades): string;
  var
    SB: TStringBuilder;
  begin
    SB := TStringBuilder.Create;
    try
      for var E in WUIDesignTokens do
      begin
        if E.Kind = 'A' then
        begin
          // Teinte;TintOpacity;Repli;TintLuminosityOpacity
          var Parts := E.LightDetail.Split([';']);
          if ADark then
            Parts := E.DarkDetail.Split([';']);
          if Length(Parts) < 4 then
            Continue;
          var TintShade := AccentShadeIndex(Parts[0]);
          var FallShade := AccentShadeIndex(Parts[2]);
          if (TintShade < 0) or (FallShade < 0) or WUISelectionResources.Contains('x:Key="' + E.Key + '"') or
            ASkip.Contains('|' + E.Key + '|') then
            Continue;
          SB.Append('<AcrylicBrush x:Key="').Append(E.Key).Append('" TintColor="')
            .Append(RgbHex(AShades[TintShade])).Append('" FallbackColor="').Append(RgbHex(AShades[FallShade])).Append('"');
          if Parts[1] <> '' then
            SB.Append(' TintOpacity="').Append(Parts[1]).Append('"');
          if Parts[3] <> '' then
            SB.Append(' TintLuminosityOpacity="').Append(Parts[3]).Append('"');
          SB.Append('/>');
          Continue;
        end;
        if E.Kind <> 'S' then
          Continue;
        var Chain := E.Light;
        var Op := E.LightOpacity;
        if ADark then
        begin
          Chain := E.Dark;
          Op := E.DarkOpacity;
        end;
        var Shade := AccentShadeIndex(Chain);
        if (Shade < 0) or WUISelectionResources.Contains('x:Key="' + E.Key + '"') or
          ASkip.Contains('|' + E.Key + '|') then
          Continue;
        SB.Append('<SolidColorBrush x:Key="').Append(E.Key).Append('" Color="')
          .Append(RgbHex(AShades[Shade])).Append('"');
        if Op <> '' then
          SB.Append(' Opacity="').Append(Op).Append('"');
        SB.Append('/>');
      end;
      Result := SB.ToString;
    finally
      SB.Free;
    end;
  end;

begin
  var Shades := AShades;
  Result := '';
  for var I := 0 to 6 do
    Result := Result + '<Color x:Key="' + ACCENT_KEYS[I] + '">' + RgbHex(Shades[I]) + '</Color>';
  // portée : la sélection du kit, aux couleurs de cet accent (celle de l'application
  // lit l'accent de l'application)
  if AScope and (WUISelectionResources <> '') then
  begin
    var Sel := WUISelectionResources;
    var P1 := Pos('>', Sel);
    var P2 := Sel.LastIndexOf('</ResourceDictionary>') + 1;
    if (P1 > 0) and (P2 > P1) then
      Result := Result + Copy(Sel, P1 + 1, P2 - P1 - 1).Replace('{ThemeResource SystemAccentColor}',
        RgbHex(Shades[0]));
  end;
  Result := Result + '<ResourceDictionary.ThemeDictionaries>' +
    '<ResourceDictionary x:Key="Light">' + ThemePart(False, Shades) + '</ResourceDictionary>' +
    '<ResourceDictionary x:Key="Dark">' + ThemePart(True, Shades) + '</ResourceDictionary>' +
    '</ResourceDictionary.ThemeDictionaries>';
end;

// Nuances de GAccent (celles de Windows pour WUI_ACCENT_SYSTEM)
function CurrentAccentShades: TWUIAccentShades;
begin
  if GAccent = WUI_ACCENT_SYSTEM then
    Result := SystemAccentShades
  else
    Result := WUIAccentShades(GAccent);
end;

procedure EnsureLiveShades;
begin
  if GLiveShadesKnown then
    Exit;
  var S := SystemAccentShades;
  for var P := Low(TWUIAccentPart) to High(TWUIAccentPart) do
    GLiveShades[P] := S;
  GLiveShadesKnown := True;
end;

// Pinceaux de APart repris aux nuances ANew
procedure RetintPart(APart: TWUIAccentPart; const ANew: TWUIAccentShades);
begin
  if not CompareMem(@GLiveShades[APart], @ANew, SizeOf(ANew)) then
    RetintAccentBrushes(GLiveShades[APart], ANew, APart);
  GLiveShades[APart] := ANew;
end;

// Applique GAccent aux ressources de l'application (WinUI démarré)
procedure ApplyAccent;
var
  NewDict: IResourceDictionary;
begin
  if AppResources = nil then
    Exit;
  if GAccent = WUI_ACCENT_SYSTEM then
    NewDict := nil
  else
    NewDict := LoadDictionary(AccentDictionaryXaml(WUIAccentShades(GAccent), False, GAccentSkip));
  SwapMerged(GAccentDict, NewDict);
  GAccentDict := NewDict;
  // pinceaux du premier niveau déjà créés : repris aux nouvelles nuances ; ceux des
  // dictionnaires de thème : réévalués par l'aller-retour de thème des racines
  EnsureLiveShades;
  RetintPart(apTop, CurrentAccentShades);
  WUIRefreshThemeResources;
end;

procedure NoteShownTheme(ATheme: ElementTheme);
var
  P: TWUIAccentPart;
begin
  if ATheme = ElementTheme.Dark then
    P := apDark
  else if ATheme = ElementTheme.Light then
    P := apLight
  else
    Exit;
  // thème affiché pour la première fois : ses pinceaux évaluent l'accent à leur création
  // (aucune recoloration : voir RetintAccentBrushes)
  GThemeShown[P] := True;
end;

{ Style de l'application : dictionnaire et relecture des ressources de thème }

// Aller-retour de thème : WinUI relit les {ThemeResource} de toute la racine et recrée
// les pinceaux de thème depuis les ressources actuelles. Même tour de boucle : rien
// n'est rendu entre les deux, la racine ne clignote pas.
procedure BounceTheme(const AContent: IFrameworkElement);
begin
  var Req := AContent.RequestedTheme;
  if AContent.ActualTheme = ElementTheme.Dark then
    AContent.RequestedTheme := ElementTheme.Light
  else
    AContent.RequestedTheme := ElementTheme.Dark;
  AContent.RequestedTheme := Req;
end;

// Racines encore vivantes (les références mortes sont retirées)
function LiveThemeRoots: TArray<IFrameworkElement>;
var
  FE: IFrameworkElement;
begin
  Result := nil;
  if GThemeRoots = nil then
    Exit;
  for var I := GThemeRoots.Count - 1 downto 0 do
    if Supports(WUIResolveWeak(GThemeRoots[I]), IFrameworkElement, FE) then
      Result := Result + [FE]
    else
      GThemeRoots.Delete(I);
end;

procedure WUIBounceTheme(const AElement: IFrameworkElement);
begin
  if AElement <> nil then
    BounceTheme(AElement);
end;

function SkipText(const AKeys: TArray<string>): string;
begin
  Result := '';
  if AKeys <> nil then
    Result := '|' + string.Join('|', AKeys) + '|';
end;

function WUIAccentDictionaryXaml(ARgb: Cardinal; const ASkipKeys: TArray<string>): string;
var
  Shades: TWUIAccentShades;
begin
  if ARgb = WUI_ACCENT_SYSTEM then
    Shades := SystemAccentShades
  else
    Shades := WUIAccentShades(ARgb);
  Result := WUIResourceDictionaryXaml(AccentDictionaryXaml(Shades, True, SkipText(ASkipKeys)));
end;

function WUIAppResources: IResourceDictionary;
begin
  Result := AppResources;
end;

procedure WUIRefreshThemeResources;
begin
  for var FE in LiveThemeRoots do
    try
      BounceTheme(FE);
    except
      // racine en cours de fermeture
    end;
end;

procedure WUISetStyleDictionary(const ADict: IResourceDictionary);
var
  Idx: Cardinal;
begin
  var Res := AppResources;
  if Res = nil then
    Exit;
  var Merged := Res.MergedDictionaries;
  if (GStyleDict <> nil) and Merged.IndexOf(GStyleDict, Idx) then
  begin
    if ADict <> nil then
      Merged.SetAt(Idx, ADict)
    else
      Merged.RemoveAt(Idx);
  end
  else if ADict <> nil then
  begin
    // juste après les ressources Fluent (et les remplacements du kit) : l'accent et
    // les dictionnaires de l'application, plus loin, l'emportent sur le style
    var Pos: Cardinal := 0;
    if (GSelectionDict <> nil) and Merged.IndexOf(GSelectionDict, Idx) then
      Pos := Idx + 1
    else if (GDesignDict <> nil) and Merged.IndexOf(GDesignDict, Idx) then
      Pos := Idx + 1
    else
      for var I := 0 to Integer(Merged.Size) - 1 do
        if Supports(Merged.GetAt(I), IXamlControlsResources) then
          Pos := I + 1;
    Merged.InsertAt(Pos, ADict);
  end;
  GStyleDict := ADict;
end;

procedure WUITrackContentTheme(const AContent: IFrameworkElement; const AAlive: IWUIAlive);
begin
  if AContent = nil then
    Exit;
  // racine suivie (référence faible) : WUIRefreshThemeResources la reprend
  LiveThemeRoots;   // purge
  var Ref := WUIWeakRef(AContent);
  if Ref <> nil then
  begin
    if GThemeRoots = nil then
      GThemeRoots := TList<IInterface>.Create;
    GThemeRoots.Add(Ref);
  end;
  // style actif : la nouvelle racine hérite sinon de pinceaux de la fenêtre (texte)
  // créés avant lui
  if GStyleDict <> nil then
    WUIRunLater(
      procedure
      begin
        var FE: IFrameworkElement;
        if Supports(WUIResolveWeak(Ref), IFrameworkElement, FE) then
          try
            BounceTheme(FE);
          except
          end;
      end, AAlive);
  try
    NoteShownTheme(AContent.ActualTheme);
    AContent.add_ActualThemeChanged(TWUIElementHandler.Create(
      procedure(Sender: IFrameworkElement)
      begin
        if Sender <> nil then
          NoteShownTheme(Sender.ActualTheme);
      end, AAlive));
  except
  end;
end;

procedure WUISetAccentColor(ARgb: Cardinal);
begin
  if ARgb <> WUI_ACCENT_SYSTEM then
    ARgb := ARgb and $FFFFFF;
  if ARgb = GAccent then
    Exit;
  GAccent := ARgb;
  ApplyAccent;
end;

procedure WUISetAccentSkipKeys(const AKeys: TArray<string>);
begin
  var S := SkipText(AKeys);
  if S = GAccentSkip then
    Exit;
  GAccentSkip := S;
  if GAccent <> WUI_ACCENT_SYSTEM then
    ApplyAccent;
end;

function WUIAccentColor: Cardinal;
begin
  Result := GAccent;
end;

procedure WUISetAppResources(const AKey, AXaml: string);
var
  Item: TWUIAppDict;
  Idx: Integer;
begin
  if GAppDicts = nil then
    GAppDicts := TList<TWUIAppDict>.Create;
  Idx := -1;
  for var I := 0 to GAppDicts.Count - 1 do
    if SameText(GAppDicts[I].Key, AKey) then
      Idx := I;
  if Idx >= 0 then
    Item := GAppDicts[Idx]
  else
  begin
    Item := Default(TWUIAppDict);
    Item.Key := AKey;
  end;
  if (Idx >= 0) and (Item.Xaml = AXaml) then
    Exit;
  var NewDict: IResourceDictionary := nil;
  if (Trim(AXaml) <> '') and (AppResources <> nil) then
    NewDict := LoadDictionary(AXaml);   // EWUIStyleError : rien n'est changé
  if AppResources <> nil then
    SwapMerged(Item.Dict, NewDict);
  Item.Dict := NewDict;
  Item.Xaml := AXaml;
  if Trim(AXaml) = '' then
  begin
    if Idx >= 0 then
      GAppDicts.Delete(Idx);
  end
  else if Idx >= 0 then
    GAppDicts[Idx] := Item
  else
    GAppDicts.Add(Item);
end;

// Démarrage de WinUI : accent puis dictionnaires, après les ressources Fluent
procedure MergeAppStyles;
begin
  GLiveShadesKnown := False;
  GThemeShown[apLight] := False;
  GThemeShown[apDark] := False;
  // style de l'application (WinUI.StyleManager), juste après les ressources Fluent
  GStyleDict := nil;
  if Assigned(WUIStyleBuilder) then
    try
      WUISetStyleDictionary(WUIStyleBuilder());
    except
      on E: Exception do
        WUIShowException(E);
    end;
  GAccentDict := nil;
  if GAccent <> WUI_ACCENT_SYSTEM then
    try
      GAccentDict := LoadDictionary(AccentDictionaryXaml(WUIAccentShades(GAccent), False, GAccentSkip));
      SwapMerged(nil, GAccentDict);
      // pinceaux Fluent créés ensuite, aux nuances de GAccent
      for var P := Low(TWUIAccentPart) to High(TWUIAccentPart) do
        GLiveShades[P] := WUIAccentShades(GAccent);
      GLiveShadesKnown := True;
    except
      GAccentDict := nil;
    end;
  if GAppDicts = nil then
    Exit;
  for var I := 0 to GAppDicts.Count - 1 do
  begin
    var Item := GAppDicts[I];
    Item.Dict := nil;
    try
      Item.Dict := LoadDictionary(Item.Xaml);
      SwapMerged(nil, Item.Dict);
    except
      on E: Exception do
        WUIShowException(E);
    end;
    GAppDicts[I] := Item;
  end;
end;

// Fin de WinUI : les dictionnaires seront recréés au prochain démarrage.
// AAbandon (DllMain) : références perdues sans Release
procedure ReleaseAppStyles(AAbandon: Boolean);
begin
  if AAbandon then
  begin
    Pointer(GAccentDict) := nil;
    Pointer(GStyleDict) := nil;
    Pointer(GSelectionDict) := nil;
    Pointer(GDesignDict) := nil;
    if GThemeRoots <> nil then
      for var I := 0 to GThemeRoots.Count - 1 do
        Pointer(GThemeRoots.List[I]) := nil;
  end
  else
  begin
    GAccentDict := nil;
    GStyleDict := nil;
    GSelectionDict := nil;
    GDesignDict := nil;
  end;
  FreeAndNil(GThemeRoots);
  GLiveShadesKnown := False;
  GThemeShown[apLight] := False;
  GThemeShown[apDark] := False;
  if GAppDicts = nil then
    Exit;
  // en place (List) : une copie de l'élément ferait un AddRef
  for var I := 0 to GAppDicts.Count - 1 do
    if AAbandon then
      Pointer(GAppDicts.List[I].Dict) := nil
    else
      GAppDicts.List[I].Dict := nil;
end;


{ Îlots XAML (application VCL) }

type
  // Microsoft.UI.Dispatching.IDispatcherQueueControllerStatics (absente des en-têtes Delphi)
  IWUIDispatcherQueueControllerStatics = interface(IInspectable)
  ['{F18D6145-722B-593D-BCF2-A61E713F0037}']
    function CreateOnDedicatedThread: IInspectable; safecall;
    function CreateOnCurrentThread: IInspectable; safecall;
  end;

  // Microsoft.UI.Dispatching.IDispatcherQueueController
  IWUIDispatcherQueueController = interface(IInspectable)
  ['{BCE8178D-2183-584C-9E5B-F9366F6AE484}']
    function get_DispatcherQueue: IInspectable; safecall;
    function ShutdownQueueAsync: IInspectable; safecall;
  end;

var
  GIslandsShared: Boolean;   // îlots greffés sur l'application XAML d'un autre module
  GDispatcherController: IInspectable;
  GXamlManager: IInspectable;

// Une application WinUI 3 tourne déjà dans le processus (ex. une DLL de WinUI for Delphi
// chargée par une application WinUI for Delphi) : Application.Current existe. Sans Windows
// App SDK amorcé dans le processus, l'activation échoue : application VCL classique.
// Codes de retour lus sans exception : la question se pose à chaque premier TWUIHost
// d'une application VCL, et une exception interceptée arrêtait quand même le
// débogueur de RAD Studio (EWinRTException « Impossible d'obtenir la fabrique… »).
type
  // Microsoft.UI.Xaml.IApplicationStatics, en stdcall (celle des en-têtes Delphi est
  // en safecall : un échec y devient une exception)
  IWUIApplicationStaticsRaw = interface(IInspectable)
  ['{4E0D09F5-4358-512C-A987-503B52848E95}']
    function get_Current(out value: IInspectable): HRESULT; stdcall;
  end;

function XamlAppAlreadyRunning: Boolean;
var
  Factory: IInspectable;
  Current: IInspectable;
begin
  Result := False;
  if Failed(RoGetActivationFactory(TWindowsString('Microsoft.UI.Xaml.Application'),
    IWUIApplicationStaticsRaw, Factory)) or (Factory = nil) then
    Exit;   // Windows App SDK pas encore amorcé dans le processus : application VCL classique
  Result := Succeeded(IWUIApplicationStaticsRaw(Pointer(Factory)).get_Current(Current)) and (Current <> nil);
end;

function WUIIslandsReady: Boolean;
begin
  Result := GIslandsReady;
end;

// Hôte déjà WinUI (ex. une DLL de WinUI for Delphi chargée par une application WinUI for Delphi) :
// les globales de ce module ignorent l'Application démarrée par l'hôte. Elle sert
// telle quelle ; l'hôte l'arrête lui-même.
function WUIAttachHostXaml: Boolean;
begin
  if not WUIXamlRunning and XamlAppAlreadyRunning then
    WUIXamlRunning := True;
  Result := WUIXamlRunning;
end;

procedure WUIInitializeIslands;
var
  Factory: IInspectable;
begin
  if GIslandsReady then
    Exit;
  // Hôte déjà WinUI : un seul objet Application et une seule DispatcherQueue par
  // thread. On s'y greffe : créer les nôtres échouerait (RPC_E_WRONG_THREAD). Le moteur
  // XAML, les ressources Fluent et la boucle de messages sont ceux de l'hôte, qui les
  // libère lui-même.
  if XamlAppAlreadyRunning then
  begin
    GIslandsShared := True;
    GIslandsReady := True;
    Exit;
  end;
  GIslandsBoot := True;
  // sans changer le mode DPI : celui de l'application VCL (son manifeste) reste
  WUIBootstrapRuntime;
  // DispatcherQueue du thread de l'interface (comme Application.Start le ferait)
  OleCheck(RoGetActivationFactory(TWindowsString('Microsoft.UI.Dispatching.DispatcherQueueController'),
    IWUIDispatcherQueueControllerStatics, Factory));
  GDispatcherController := (Factory as IWUIDispatcherQueueControllerStatics).CreateOnCurrentThread;
  // Objet Application XAML (métadonnées des contrôles, ressources Fluent)
  CreateXamlApp(nil);
  // moteur XAML du thread (sans Application.Start)
  GXamlManager := THosting_WindowsXamlManager.InitializeForCurrentThread;
  WUIMergeXamlControlsResources;
  GIslandsReady := True;
end;

procedure WUIRegisterIslandsShutdown(const AProc: TProc);
begin
  if Assigned(AProc) then
    GIslandsShutdownProcs := GIslandsShutdownProcs + [AProc];
end;

procedure WUIShutdownIslands;
var
  C: IClosable;
begin
  if not GIslandsReady then
    Exit;
  // libérations inscrites (pages et fenêtres XAML…), moteur encore actif : un objet
  // WinUI libéré après son arrêt plante. Dernière inscrite, première appelée.
  for var I := High(GIslandsShutdownProcs) downto 0 do
    try
      GIslandsShutdownProcs[I]();
    except
      on E: Exception do
        OutputDebugString(PChar('WinUI.Interop: ' + E.ClassName + ': ' + E.Message));
    end;
  GIslandsReady := False;
  // îlots greffés sur un hôte WinUI : rien à nous à arrêter
  if GIslandsShared then
  begin
    GIslandsShared := False;
    Exit;
  end;
  // l'attente ci-dessous pompe les messages : rien de différé ne doit s'y exécuter
  PurgeLater;
  try
    if Supports(GXamlManager, IClosable, C) then
      C.Close;
    GXamlManager := nil;
    if GDispatcherController <> nil then
      WUIAwaitAsync((GDispatcherController as IWUIDispatcherQueueController).ShutdownQueueAsync);
  except
    // fin de processus : on libère quand même
  end;
  GDeferred := nil;
  ReleaseAppStyles(False);
  ReleaseXamlApp;
  GDispatcherController := nil;
  RunRuntimeShutdownProcs;
end;

procedure WUIAbandonIslands;
begin
  if not GIslandsReady then
    Exit;
  GIslandsReady := False;
  // Mémoire Delphi abandonnée volontairement : déclarée au gestionnaire de mémoire, pour
  // que les rapports de fuites (FastMM…) ne la signalent pas. Le délégué OnLaunched ne
  // sert plus : rendu normalement (objet Delphi seul, aucun appel à WinUI)
  {$WARN SYMBOL_PLATFORM OFF}   // RegisterExpectedMemoryLeak : Windows seulement, comme le kit
  if GAppOuter <> nil then
  begin
    var Outer := GAppOuter as TObject;
    if Outer is TWUIXamlApp then
      TWUIXamlApp(Outer).FOnLaunched := nil;
    RegisterExpectedMemoryLeak(Outer);
  end;
  if GDeferred <> nil then
    RegisterExpectedMemoryLeak(PByte(Pointer(GDeferred)) - 2 * SizeOf(NativeInt));   // en-tête du tableau dynamique
  {$WARN SYMBOL_PLATFORM DEFAULT}
  // Pas de Release : chacun appellerait WinUI depuis DllMain
  Pointer(GXamlManager) := nil;
  Pointer(GDispatcherController) := nil;
  Pointer(GAppWrapper) := nil;
  Pointer(GAppOuter) := nil;
  Pointer(GAppInner) := nil;
  Pointer(GDeferred) := nil;
  ReleaseAppStyles(True);
end;

{ TWUIXamlApp }

constructor TWUIXamlApp.Create(const AOnLaunched: TWUILaunchedProc);
begin
  inherited Create;
  FOnLaunched := AOnLaunched;
end;

function TWUIXamlApp.QueryInterface(const IID: TGUID; out Obj): HResult;
begin
  Result := inherited QueryInterface(IID, Obj);
  if (Result = E_NOINTERFACE) and (FInnerUnknown <> nil) then
    Result := FInnerUnknown.QueryInterface(IID, Obj);
end;

procedure TWUIXamlApp.OnLaunched(args: ILaunchActivatedEventArgs);
begin
  FInner.OnLaunched(args);
  WUIXamlRunning := True;
  try
    if Assigned(FOnLaunched) then
      FOnLaunched();
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

function TWUIXamlApp.ControlsProvider: IXamlMetadataProviderABI;
begin
  if FControlsProvider = nil then
  begin
    var Insp: IInspectable := TXamlTypeInfo_XamlControlsXamlMetaDataProvider.Create;
    Supports(Insp, IXamlMetadataProviderABI, FControlsProvider);
  end;
  Result := FControlsProvider;
end;

// Appelées par WinUI (stdcall) : aucune exception Delphi ne doit remonter dans son code
function TWUIXamlApp.GetXamlType(TypeName: Interop_TypeName; out XamlType: IInspectable): HRESULT;
begin
  try
    if Assigned(WUICustomTypeResolver) and (TypeName.Kind = Interop_TypeKind.Custom) then
    begin
      XamlType := WUICustomTypeResolver(TWindowsString.HStringToString(TypeName.Name));
      if XamlType <> nil then
        Exit(S_OK);
    end;
    var P := ControlsProvider;
    if P = nil then
      Exit(E_NOTIMPL);
    Result := P.GetXamlType(TypeName, XamlType);
  except
    Pointer(XamlType) := nil;
    Result := E_FAIL;
  end;
end;

function TWUIXamlApp.GetXamlTypeByFullName(FullName: HSTRING; out XamlType: IInspectable): HRESULT;
begin
  try
    if Assigned(WUICustomTypeResolver) then
    begin
      XamlType := WUICustomTypeResolver(TWindowsString.HStringToString(FullName));
      if XamlType <> nil then
        Exit(S_OK);
    end;
    var P := ControlsProvider;
    if P = nil then
      Exit(E_NOTIMPL);
    Result := P.GetXamlTypeByFullName(FullName, XamlType);
  except
    Pointer(XamlType) := nil;
    Result := E_FAIL;
  end;
end;

function TWUIXamlApp.GetXmlnsDefinitions(out Length: Cardinal; out Definitions: Pointer): HRESULT;
begin
  var P := ControlsProvider;
  if P = nil then
  begin
    Length := 0;
    Definitions := nil;
    Exit(S_OK);
  end;
  Result := P.GetXmlnsDefinitions(Length, Definitions);
end;

{ Adaptateurs }

{ TWUIObjectVector }

type
  TWUIObjectIterator = class(TInspectableObject, Winapi.Foundation.Collections.IIterator_1__IInspectable,
    IWUIAgileObject)
  private
    FVector: TWUIObjectVector;
    FKeep: IInterface;   // garde la collection vivante pendant le parcours
    FIndex: Integer;
  public
    constructor Create(AVector: TWUIObjectVector);
    function get_Current: IInspectable; safecall;
    function get_HasCurrent: Boolean; safecall;
    function MoveNext: Boolean; safecall;
    function GetMany(itemsSize: Cardinal; items: PIInspectable): Cardinal; safecall;
  end;

constructor TWUIObjectVector.Create;
begin
  inherited Create;
  FItems := TList<IInspectable>.Create;
end;

destructor TWUIObjectVector.Destroy;
begin
  FItems.Free;
  inherited;
end;

function TWUIObjectVector.GetAt(index: Cardinal): IInspectable;
begin
  Result := FItems[index];
end;

function TWUIObjectVector.get_Size: Cardinal;
begin
  Result := FItems.Count;
end;

function TWUIObjectVector.GetView: Winapi.CommonTypes.IVectorView_1__IInspectable;
begin
  Result := Self;
end;

function TWUIObjectVector.IndexOf(value: IInspectable; out index: Cardinal): Boolean;
begin
  for var I := 0 to FItems.Count - 1 do
    if FItems[I] = value then
    begin
      index := I;
      Exit(True);
    end;
  index := 0;
  Result := False;
end;

procedure TWUIObjectVector.SetAt(index: Cardinal; value: IInspectable);
begin
  FItems[index] := value;
end;

procedure TWUIObjectVector.InsertAt(index: Cardinal; value: IInspectable);
begin
  FItems.Insert(index, value);
end;

procedure TWUIObjectVector.RemoveAt(index: Cardinal);
begin
  FItems.Delete(index);
end;

procedure TWUIObjectVector.Append(value: IInspectable);
begin
  FItems.Add(value);
end;

procedure TWUIObjectVector.RemoveAtEnd;
begin
  FItems.Delete(FItems.Count - 1);
end;

procedure TWUIObjectVector.Clear;
begin
  FItems.Clear;
end;

// Tableau fourni par l'appelant : chaque case reçoit une référence (non initialisée)
function TWUIObjectVector.GetMany(startIndex, itemsSize: Cardinal; items: PIInspectable): Cardinal;
var
  P: PIInspectable;
begin
  Result := 0;
  P := items;
  while (Result < itemsSize) and (Integer(startIndex + Result) < FItems.Count) do
  begin
    Pointer(P^) := nil;
    P^ := FItems[startIndex + Result];
    Inc(P);
    Inc(Result);
  end;
end;

procedure TWUIObjectVector.ReplaceAll(itemsSize: Cardinal; items: PIInspectable);
var
  P: PIInspectable;
begin
  FItems.Clear;
  P := items;
  for var I := 1 to itemsSize do
  begin
    FItems.Add(P^);
    Inc(P);
  end;
end;

function TWUIObjectVector.First: Winapi.Foundation.Collections.IIterator_1__IInspectable;
begin
  Result := TWUIObjectIterator.Create(Self);
end;

constructor TWUIObjectIterator.Create(AVector: TWUIObjectVector);
begin
  inherited Create;
  FVector := AVector;
  FKeep := AVector as IInterface;
end;

function TWUIObjectIterator.get_Current: IInspectable;
begin
  Result := FVector.FItems[FIndex];
end;

function TWUIObjectIterator.get_HasCurrent: Boolean;
begin
  Result := FIndex < FVector.FItems.Count;
end;

function TWUIObjectIterator.MoveNext: Boolean;
begin
  if FIndex < FVector.FItems.Count then
    Inc(FIndex);
  Result := FIndex < FVector.FItems.Count;
end;

function TWUIObjectIterator.GetMany(itemsSize: Cardinal; items: PIInspectable): Cardinal;
var
  P: PIInspectable;
begin
  Result := 0;
  P := items;
  while (Result < itemsSize) and (FIndex < FVector.FItems.Count) do
  begin
    Pointer(P^) := nil;
    P^ := FVector.FItems[FIndex];
    Inc(FIndex);
    Inc(P);
    Inc(Result);
  end;
end;

{ TWUIProcHandler }

constructor TWUIProcHandler.Create(const AProc: TProc; const AAlive: IWUIAlive);
begin
  inherited Create(AAlive);
  FProc := AProc;
end;

procedure TWUIProcHandler.DropProcs;
begin
  FProc := nil;
end;

// Dans un appel COM entrant : en pratique, une action de UI Automation (Invoke d'un
// bouton par le Narrateur ou un outil de test), traitée dans l'appel du client
function WUIInIncomingCall: Boolean;
const
  IID_IServerSecurity: TGUID = '{0000013E-0000-0000-C000-000000000046}';
var
  Ctx: IUnknown;
begin
  Result := Succeeded(CoGetCallContext(IID_IServerSecurity, @Ctx));
end;

procedure TWUIProcHandler.Fire;
var
  P: TProc;
begin
  if (FAlive <> nil) and not FAlive.IsAlive then
    Exit;
  // copie locale : la closure reste valide si elle tue le témoin (DropProcs) en cours d'appel
  P := FProc;
  if not Assigned(P) then
    Exit;
  // Événement déclenché par UI Automation : exécuté juste après, hors de l'appel,
  // comme le fait WPF (ButtonAutomationPeer). Sinon un gestionnaire bloquant
  // (ShowModal, MessageDlg) gardait l'appel ouvert, et l'application ne répondait
  // plus à UI Automation (Narrateur compris) tant que la boîte restait ouverte.
  if WUIInIncomingCall then
  begin
    WUIRunLater(P, FAlive);
    Exit;
  end;
  try
    P();
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

{ TWUIProcHandler<T> }

constructor TWUIProcHandler<T>.Create(const AProc: TProc<T>; const AAlive: IWUIAlive);
begin
  inherited Create(AAlive);
  FProc := AProc;
end;

procedure TWUIProcHandler<T>.DropProcs;
begin
  FProc := nil;
end;

// Pas de report hors d'un appel entrant de UI Automation (WUIInIncomingCall), à la
// différence de TWUIProcHandler.Fire : l'argument est l'objet d'arguments de
// l'événement (touche, glisser, élément…), que le gestionnaire lit ou modifie
// (Handled, AcceptedOperation, Cancel, GetDeferral) pendant l'événement. Exécuté plus
// tard, ces écritures ne seraient plus vues par WinUI. Volontairement synchrone.
procedure TWUIProcHandler<T>.Fire(const Arg: T);
var
  P: TProc<T>;
begin
  if (FAlive <> nil) and not FAlive.IsAlive then
    Exit;
  P := FProc;
  if not Assigned(P) then
    Exit;
  try
    P(Arg);
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

{ TWUIDelegate }

constructor TWUIDelegate.CreateFor(const AIid: TGUID; const AProc: TProc;
  const AArgProc: TProc<IInspectable>; const AAlive: IWUIAlive);
begin
  inherited Create(AProc, AAlive);
  FIid := AIid;
  FArgProc := AArgProc;
end;

function TWUIDelegate.QueryInterface(const IID: TGUID; out Obj): HResult;
begin
  // l'interface du délégué demandée par WinRT : la table d'IWUIDelegateInvoke (Invoke en 4e position)
  if IsEqualGUID(IID, FIid) then
    Result := inherited QueryInterface(IWUIDelegateInvoke, Obj)
  else
    Result := inherited QueryInterface(IID, Obj);
end;

procedure TWUIDelegate.DropProcs;
begin
  inherited;
  FArgProc := nil;
end;

function TWUIDelegate.Invoke(Sender, Args: Pointer): HResult;
var
  P: TProc<IInspectable>;
begin
  Result := S_OK;
  if (FAlive <> nil) and not FAlive.IsAlive then
    Exit;
  P := FArgProc;
  if not Assigned(P) then
  begin
    Fire;
    Exit;
  end;
  try
    P(IInspectable(Args));
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

class function TWUIDelegate.Query<TDelegate>(const AObj: IInterface): TDelegate;
begin
  if not Supports(AObj, GetTypeData(TypeInfo(TDelegate))^.Guid, Result) then
    raise EIntfCastError.CreateFmt('TWUIDelegate: %s', [GetTypeName(TypeInfo(TDelegate))]);
end;

class function TWUIDelegate.New<TDelegate>(const AProc: TProc; const AAlive: IWUIAlive): TDelegate;
begin
  Result := Query<TDelegate>(TWUIDelegate.CreateFor(GetTypeData(TypeInfo(TDelegate))^.Guid, AProc, nil, AAlive));
end;

class function TWUIDelegate.NewAgile<TDelegate>(const AProc: TProc; const AAlive: IWUIAlive): TDelegate;
begin
  Result := Query<TDelegate>(TWUIAgileDelegate.CreateFor(GetTypeData(TypeInfo(TDelegate))^.Guid, AProc, nil, AAlive));
end;

class function TWUIDelegate.New<TDelegate, TArg>(const AProc: TProc<TArg>; const AAlive: IWUIAlive): TDelegate;
begin
  var ArgIid := GetTypeData(TypeInfo(TArg))^.Guid;
  Result := Query<TDelegate>(TWUIDelegate.CreateFor(GetTypeData(TypeInfo(TDelegate))^.Guid, nil,
    procedure(A: IInspectable)
    var
      Arg: TArg;
    begin
      if (A = nil) or not Supports(A, ArgIid, Arg) then
        Arg := Default(TArg);
      AProc(Arg);
    end, AAlive));
end;

{ TWUIEventHandler }

procedure TWUIEventHandler.Invoke(sender: IInspectable; args: IInspectable);
begin
  Fire;
end;

procedure TWUIRoutedHandler.Invoke(sender: IInspectable; e: IRoutedEventArgs);
begin
  Fire;
end;

procedure TWUITextChangedHandler.Invoke(sender: IInspectable; e: ITextChangedEventArgs);
begin
  Fire;
end;

procedure TWUITextChangingHandler.Invoke(sender: ITextBox; args: ITextBoxTextChangingEventArgs);
begin
  Fire((args = nil) or args.IsContentChanging);
end;

procedure TWUISelectionChangedHandler.Invoke(sender: IInspectable; e: ISelectionChangedEventArgs);
begin
  Fire;
end;

procedure TWUIRangeChangedHandler.Invoke(sender: IInspectable; e: Primitives_IRangeBaseValueChangedEventArgs);
begin
  Fire;
end;

// La taille est lue dans la closure : appel protégé et témoin de vie de la base
constructor TWUISizeChangedHandler.Create(const AProc: TProc<Double, Double>; const AAlive: IWUIAlive);
begin
  inherited Create(
    procedure(E: ISizeChangedEventArgs)
    begin
      var S := E.NewSize;
      AProc(S.Width, S.Height);
    end, AAlive);
end;

procedure TWUISizeChangedHandler.Invoke(sender: IInspectable; e: ISizeChangedEventArgs);
begin
  Fire(e);
end;

procedure TWUIDateChangedHandler.Invoke(sender: ICalendarDatePicker; args: ICalendarDatePickerDateChangedEventArgs);
begin
  Fire;
end;

procedure TWUINumberChangedHandler.Invoke(sender: INumberBox; args: INumberBoxValueChangedEventArgs);
begin
  Fire;
end;

procedure TWUIKeyHandler.Invoke(sender: IInspectable; e: Input_IKeyRoutedEventArgs);
begin
  Fire(e);
end;

constructor TWUIWindowClosedHandler.Create(const AProc: TFunc<Boolean>; const AAlive: IWUIAlive);
begin
  inherited Create;
  FProc := AProc;
  FAlive := AAlive;
end;

procedure TWUIWindowClosedHandler.Invoke(sender: IInspectable; args: IWindowEventArgs);
begin
  // composant déjà détruit : la fenêtre se ferme normalement
  if (FAlive <> nil) and not FAlive.IsAlive then
    Exit;
  try
    if FProc() then
      args.Handled := True;
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

{ TWUIElementHandler }

procedure TWUIElementHandler.Invoke(sender: IFrameworkElement; args: IInspectable);
begin
  Fire(sender);
end;


initialization
  // WinUI exige un thread STA : la RTL initialise WinRT (InitProc, Application.Initialize)
  // directement en STA, plutôt qu'en MTA puis refait (voir WUIBootstrapInitialize).
  // Pas dans l'IDE : réglage global de la RTL partagée avec les autres paquets.
  if not WUIDesignHost then
    System.Win.WinRT.RoInitType := RO_INIT_SINGLETHREADED;

finalization
  GIslandsShutdownProcs := nil;
  GAppDicts.Free;
  if GAsyncTimer <> 0 then
    KillTimer(0, GAsyncTimer);
  // fin de processus : les opérations encore suivies ne sont pas relâchées (WinRT peut
  // être déchargé)
  if GAsyncWaits <> nil then
    for var I := 0 to GAsyncWaits.Count - 1 do
      Pointer(GAsyncWaits.List[I]) := nil;
  FreeAndNil(GAsyncWaits);

end.
