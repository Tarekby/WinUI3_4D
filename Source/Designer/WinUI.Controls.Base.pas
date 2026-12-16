{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles : modèle VCL (designer / DFM / RTTI)      }
{   + liaison aux contrôles WinUI 3 réels à l'exécution }
{                                                       }
{*******************************************************}

unit WinUI.Controls.Base;

{ Base des contrôles du designer : TWUIControl, ses services et les outils partagés.
  Les contrôles sont dans les unités WinUI.Controls.* ; WinUI.Controls les réexporte tous. }

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.StdCtrls,     // TCheckBoxState (TWUICheckBox.State), placée avant WinRT
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Menus,
  WinUI.MenuEntries,
  WinUI.Interop,
  WinUI.Motion,
  WinUI.DataTransfer,
  WinUI.Xaml.Lang;     // TXamlText des textes partagés (usage interne)

const
  /// Espaces de noms XAML (WinUI.Interop), redéclarés pour les unités existantes
  WUI_XMLNS = WinUI.Interop.WUI_XMLNS;
  /// Mise en page différée (TWinUIForm, TWUIHost) : postée par WUIRequestLayout
  WM_WUI_LAYOUT = WM_APP + $3A57;

type
  TWUIControl = class;

  // Implémenté par TWinUIForm : services de l'hôte pour les contrôles
  /// Densité des contrôles (styles natifs DensityStyles de WinUI) : wdDefault, taille
  /// standard (ou celle du conteneur pour un TWUIPanel) ; wdCompact, contrôles de
  /// saisie et listes resserrés (Compact.xaml)
  TWUIDensity = (wdDefault, wdCompact);

  IWUIHost = interface
  ['{6E1B2A43-6F3F-4C1E-9C55-1F2D7A0B8E11}']
    function WUIIsLive: Boolean;
    procedure WUIRequestLayout;
    function WUIChildHost(AContainer: TWinControl): IPanel;
    /// Décalage (DIP) de la zone des contrôles par rapport au coin client de
    /// conception (ex. barre de titre WinUI posée en haut de la fiche)
    function WUIDesignOffset: TPointF;
    /// Densité de la fiche ou de la zone
    function WUIDensity: TWUIDensity;
  end;

  /// Portée d'un style (TWUIStyleManager) : fiche, page, zone TWUIHost ou panneau dont
  /// la propriété StyleName donne un autre style que celui de l'application
  IWUIStyleScope = interface
  ['{3D0F7E52-91B4-4C6A-8E2F-5A1C9B7D4E63}']
    /// Style de la portée ('' : celui du conteneur, puis de l'application)
    function WUIStyleName: string;
  end;

  /// Témoin de vie (WinUI.Interop), redéclaré pour les unités existantes
  IWUIAlive = WinUI.Interop.IWUIAlive;

  /// Fichiers déposés sur un contrôle (chemins complets)
  TWUIDropFilesEvent = procedure(Sender: TObject; Files: TStrings) of object;
  /// Texte déposé sur un contrôle
  TWUIDropTextEvent = procedure(Sender: TObject; const Text: string) of object;

  /// Propriétés animées d'elles-mêmes (WinUI.Motion), redéclarées pour l'inspecteur
  TWUIImplicitAnimation = WinUI.Motion.TWUIImplicitAnimation;
  TWUIImplicitAnimations = WinUI.Motion.TWUIImplicitAnimations;

  /// Ce qui a déjà été posé sur le contrôle WinUI courant (TWUIControl) : tout est
  /// remis à False d'un coup au détachement (DetachPeer), un nouveau contrôle WinUI
  /// n'ayant encore rien reçu
  TWUIPeerApplied = record
    Implicit: Boolean;    // transitions implicites posées
    Elevation: Boolean;   // ombre et profondeur posées
    Drop: Boolean;        // cible de dépôt posée (gestionnaires natifs)
    Drag: Boolean;        // source de glisser posée
  end;

  /// Mouvement natif d'un contrôle (TWUIControl.Motion) : rien n'est animé par le kit,
  /// c'est le moteur de composition de WinUI qui anime
  TWUIMotion = class(TPersistent)
  private
    FOwner: TWUIControl;
    FImplicit: TWUIImplicitAnimations;
    FDuration: Integer;
    FEntrance: Boolean;
    FElevation: Integer;
    procedure SetImplicit(const Value: TWUIImplicitAnimations);
    procedure SetDuration(const Value: Integer);
    procedure SetEntrance(const Value: Boolean);
    procedure SetElevation(const Value: Integer);
  public
    constructor Create(AOwner: TWUIControl);
    procedure Assign(Source: TPersistent); override;
  published
    /// Propriétés animées quand elles changent : Opacity, Translate, Zoom, Rotation
    /// du contrôle, et Elevation ; [] : changement immédiat
    property Implicit: TWUIImplicitAnimations read FImplicit write SetImplicit default [];
    /// Durée de ces animations, en millisecondes
    property Duration: Integer read FDuration write SetDuration default 300;
    /// Animation d'entrée native (EntranceThemeTransition) quand le contrôle apparaît
    property Entrance: Boolean read FEntrance write SetEntrance default False;
    /// Élévation en DIP : ombre native (ThemeShadow) et profondeur ; 0 : à plat.
    /// Cartes Fluent : 8 à 32
    property Elevation: Integer read FElevation write SetElevation default 0;
  end;

  TWUIControl = class(TCustomControl)
  private
    FPeer: IInspectable;
    FAlive: IWUIAlive;
    FDesignRect: TRectF;
    FXamlName: string;
    FMenuBinding: TWUIMenuBinding;
    FContextMenu: TWUICustomContextFlyout;
    FCodeChange: Integer;
    FHasHeader: Boolean;   // Header natif non vide (SetHeaderText)
    FTextMinHeight: Boolean;   // MinHeight local posé par ApplyLiveHeight (texte agrandi)
    FFocusInside: Boolean;   // focus dans le contrôle (lui ou un descendant) : OnEnter fait
    FGotFocusToken, FLostFocusToken: EventRegistrationToken;   // HookFocus, retirés par DetachPeer
    FStyleKey: string;
    FForeground: TColor;
    FBorderColor: TColor;
    FMotion: TWUIMotion;
    FOpacity: Double;
    FZoom: Single;
    FRotation: Single;
    FTranslateX: Single;
    FTranslateY: Single;
    FEntranceAnim: IInspectable;   // Storyboard d'entrée, gardé tant qu'il joue
    FOnDropFiles: TWUIDropFilesEvent;
    FOnDropText: TWUIDropTextEvent;
    FDropCaption: string;
    FDragText: string;
    FApplied: TWUIPeerApplied;   // posé sur le contrôle WinUI courant
    FNoHitTest: Boolean;         // HitTest à False (IsHitTestVisible)
    FAccessibleName: string;
    FAccessibleDescription: string;
    FNoTabStop: Boolean;         // TabStop à False (IsTabStop)
    procedure SetAccessibleName(const Value: string);
    procedure SetAccessibleDescription(const Value: string);
    function GetTabStop: Boolean;
    procedure SetTabStop(const Value: Boolean);
    procedure WriteAccessibilityAttributes(SB: TStringBuilder; AAttrStart: Integer);
    function GetHitTest: Boolean;
    procedure SetHitTest(const Value: Boolean);
    procedure SetOnDropFiles(const Value: TWUIDropFilesEvent);
    procedure SetOnDropText(const Value: TWUIDropTextEvent);
    procedure SetDragText(const Value: string);
    procedure ApplyDataTransfer;
    procedure SetMotion(const Value: TWUIMotion);
    procedure SetOpacity(const Value: Double);
    procedure SetZoom(const Value: Single);
    procedure SetRotation(const Value: Single);
    procedure ApplyMotionState;
    procedure WriteMotionXaml(SB: TStringBuilder);
    procedure PlayEntrances;
    procedure SetContextMenu(const Value: TWUICustomContextFlyout);
    procedure SetStyleKey(const Value: string);
    procedure SetBackground(const Value: TColor);
    procedure SetForeground(const Value: TColor);
    procedure SetBorderColor(const Value: TColor);
    /// Setter commun des couleurs (Background, Foreground, BorderColor) : aperçu
    /// redessiné, contrôle WinUI recréé s'il est affiché
    procedure SetColorField(var AField: TColor; const Value: TColor);
    procedure WriteStyleAttributes(SB: TStringBuilder; AStart: Integer);
    procedure WriteColorResources(SB: TStringBuilder);
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    procedure CMVisibleChanged(var Message: TMessage); message CM_VISIBLECHANGED;
    procedure CMTextChanged(var Message: TMessage); message CM_TEXTCHANGED;
    function GetElement: IFrameworkElement;
    procedure CreateLivePeer(AIndex: Integer = -1);
    function RemoveLivePeer: Integer;
    procedure HookKeyDown;
    procedure HookFocus;
    function HasFocusWithin: Boolean;
    function FocusInPopup: Boolean;
    procedure FocusExited;
  protected
    // employés par les contrôles des unités WinUI.Controls.*
    FBackground: TColor;
    // --- Génération XAML ---
    function XamlTag: string; virtual; abstract;
    procedure WriteXamlAttributes(SB: TStringBuilder); virtual;
    procedure WriteXamlContent(SB: TStringBuilder); virtual;
    function IsXamlControl: Boolean; virtual;
    function UsesVisibility: Boolean; virtual;
    /// Famille de ressources légères de couleur (Background / Foreground /
    /// BorderColor) : XamlTag par défaut ; 'AccentButton' pour un bouton Accent
    function ColorKeysTag: string; virtual;
    /// Ressources propres au contrôle, ajoutées dans le même <Tag.Resources> que les
    /// ressources de couleur (aucune clé en double avec elles) ; '' par défaut
    function ExtraResourcesXaml: string; virtual;
    /// Attributs communs, à écrire APRÈS ceux du contrôle (WriteXamlAttributes) :
    /// Visibility="Collapsed", IsEnabled (contrôles XAML), infobulle (Hint), puis
    /// StyleKey et couleurs, qui remplacent un attribut de même nom déjà écrit.
    /// x:Name n'en fait pas partie. AAttrStart : position dans SB juste après
    /// « <Balise ». Pour les BuildXaml redéfinis (autres unités)
    procedure WriteCommonAttributes(SB: TStringBuilder; AAttrStart: Integer);
    /// Éléments de propriété communs, juste après le « > » de la balise ouvrante :
    /// ressources de couleur, mouvement (Motion), menu contextuel initial (PopupMenu)
    procedure WriteCommonContent(SB: TStringBuilder);
    /// AccessibleName posé sur le contrôle WinUI affiché (s'il n'est pas vide) : à
    /// appeler après avoir remplacé le nom accessible natif
    procedure ApplyAccessibleName;
    class procedure Attr(SB: TStringBuilder; const AName, AValue: string);
    class procedure AttrBool(SB: TStringBuilder; const AName: string; AValue: Boolean);
    class procedure AttrFloat(SB: TStringBuilder; const AName: string; AValue: Double);
    // --- Liaison au peer WinUI ---
    /// Modifie le contrôle WinUI par code (setters) : les événements de changement
    /// qu'il déclenche pendant AProc (valeur ramenée dans les bornes…) ne sont pas
    /// des saisies de l'utilisateur (IsUserChange = False, LiveBindings non prévenu)
    procedure CodeChange(const AProc: TProc);
    function IsUserChange: Boolean;
    procedure PeerCreated; virtual;
    /// Recopie l'état du contrôle WinUI dans les champs Delphi avant détachement
    /// (la fiche reste lisible après sa fermeture, ex. après ShowModal)
    procedure SavePeerState; virtual;
    procedure CaptionChanged; virtual;
    procedure VisibleChangedLive; virtual;
    function Host: IWUIHost;
    procedure RequestLayout;
    function IsLive: Boolean; inline;
    /// Témoin à capturer dans un gestionnaire asynchrone : if A.IsAlive then …
    function Alive: IWUIAlive;
    // --- LiveBindings ---
    /// Valeur modifiée par l'utilisateur : prévient les liens (Commit : valide aussitôt)
    procedure ObserverValueChanged(Commit: Boolean);
    /// Fin de saisie (perte du focus) : valide la valeur dans la source liée
    procedure ObserverValueCommit;
    /// Lien de saisie + valeur de contrôle (TLinkControlToField)
    function CanObserveValue(const ID: Integer): Boolean;
    // --- Aperçu designer ---
    procedure Paint; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); virtual;
    function Sc(V: Integer): Integer;
    /// Au designer : un contrôle d'une ligne s'agrandit de la hauteur de
    /// l'en-tête natif quand on lui donne un Header (et la reprend sans)
    procedure HeaderSizeChanged(const AOld, ANew: string);
    /// Hauteur native d'une ligne en densité compacte (champs de saisie,
    /// listes déroulantes : 24) ; 0 si la densité ne la change pas
    function CompactHeight: Integer; virtual;
    /// Contrôle d'une ligne de texte (bouton, champ, liste déroulante) : avec un texte
    /// agrandi dans Windows (Accessibilité > Taille du texte), il grandit au lieu de
    /// couper son texte, sa hauteur de conception devenant un minimum
    function GrowsWithText: Boolean; virtual;
    /// Hauteur d'une ligne selon la densité en vigueur (32 ou CompactHeight)
    function LineHeight: Integer;
    /// Setter de Header : champ, taille au designer (AdjustSize, contrôle d'une
    /// ligne), en-tête du contrôle WinUI affiché, aperçu
    procedure SetHeaderText(var AField: string; const Value: string; AdjustSize: Boolean = True);
    /// Setter de TextHint : champ, PlaceholderText du contrôle WinUI affiché, aperçu
    procedure SetHintText(var AField: string; const Value: string);
    procedure PaintBackground(C: Vcl.Graphics.TCanvas);
    procedure PaintBox(C: Vcl.Graphics.TCanvas; R: TRect; Fill, Stroke: TColor; Radius: Integer = 4);
    procedure PaintText(C: Vcl.Graphics.TCanvas; R: TRect; const S: string; Color: TColor;
      Size: Integer = 14; Bold: Boolean = False; Flags: Cardinal = DT_LEFT or DT_VCENTER or DT_SINGLELINE);
    /// Texte indicatif d'un aperçu vide (« (Items) », « Clic droit > … ») : centré
    /// sur une ligne, couleur clFluentTextHint, ASize (12 par défaut)
    procedure PaintPlaceholder(C: Vcl.Graphics.TCanvas; R: TRect; const AText: string; ASize: Integer = 12);
    function PaintHeader(C: Vcl.Graphics.TCanvas; var R: TRect; const AHeader: string): Boolean;
    /// Glyph : un caractère, ou une paire de substituts (code au-delà de $FFFF)
    procedure PaintGlyph(C: Vcl.Graphics.TCanvas; R: TRect; const Glyph: string; Color: TColor; Size: Integer = 16);
    procedure SetParent(AParent: TWinControl); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure CreateParams(var Params: TCreateParams); override;
    // --- Couleurs (publiées par les contrôles qui les prennent) ---
    /// Fond, texte et bordure du contrôle (clDefault : ceux du thème). Posés comme
    /// ressources légères natives (ButtonBackground, ButtonBackgroundPointerOver…) :
    /// survol, appui et focus restent ceux de WinUI, en nuances de la couleur ; ou
    /// comme propriétés Background / Foreground / BorderBrush pour les autres contrôles
    property Background: TColor read FBackground write SetBackground default clDefault;
    property Foreground: TColor read FForeground write SetForeground default clDefault;
    property BorderColor: TColor read FBorderColor write SetBorderColor default clDefault;
    /// Couleur d'aperçu au designer : AColor si elle est posée, sinon ADefault
    function DesignColor(AColor, ADefault: TColor): TColor;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure SetBounds(ALeft, ATop, AWidth, AHeight: Integer); override;
    /// Focus clavier sur le contrôle WinUI (la fenêtre VCL support reste cachée :
    /// le SetFocus VCL échouerait) ; sans effet tant que la fenêtre n'est pas affichée
    procedure SetFocus; override;

    // Utilisés par TWinUIForm
    procedure CaptureDesign; virtual;
    procedure BuildXaml(SB: TStringBuilder; Standalone: Boolean = False); virtual;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); virtual;
    procedure DetachPeer; virtual;
    /// Menu contextuel natif (PopupMenu) mis à jour s'il a changé (appelé par la fiche)
    procedure CheckMenuChanges;
    /// Recrée le contrôle WinUI (propriété qui ne se change que par le XAML, densité)
    procedure RecreatePeer;
    /// Densité compacte en vigueur (TWUIPanel ou fiche / zone TWUIHost parente)
    function IsCompact: Boolean;
    function XamlName: string;
    /// Hauteur décidée par WinUI (ex. Expander replié) : la mise en page ne
    /// l'impose pas, et les contrôles alTop/alBottom suivants se décalent
    function LiveAutoHeight: Boolean; virtual;
    /// Hauteur laissée à WinUI à l'exécution : LiveAutoHeight, ou texte agrandi
    function LiveGrows: Boolean;
    /// Hauteur de l'élément natif à l'exécution (AHeight : celle de conception, en DIP)
    procedure ApplyLiveHeight(const FE: IFrameworkElement; AHeight: Single);
    /// Taille du texte de Windows changée (fenêtre affichée), avant la nouvelle mise en
    /// page : pour un contrôle qui place lui-même ses enfants (barre de titre)
    procedure TextScaleChanged; virtual;
    /// Barre de titre de la fenêtre (TWUITitleBar posée sur une fiche WinUI) :
    /// placée par la fiche au-dessus du menu, hors de la mise en page
    function IsWindowTitleBar: Boolean; virtual;
    /// Titre de la fiche modifié (fenêtre affichée)
    procedure WindowCaptionChanged; virtual;
    /// Hint modifié fenêtre affichée : la VCL ne le signale pas (Hint est un simple
    /// champ) et le XAML ne le reprend qu'à sa création ; à appeler après Hint := ...
    procedure HintChanged; virtual;
    /// HitTest d'un enfant modifié fenêtre affichée (TWUITitleBar : zones de déplacement)
    procedure ChildHitTestChanged; virtual;

    // --- Mouvement (animé si Motion.Implicit le demande, sinon immédiat) ---
    /// Déplace le contrôle de AX, AY DIP par rapport à sa place (sans changer sa mise
    /// en page) ; Translate(0, 0) le ramène
    procedure Translate(AX, AY: Single);
    /// Opacité (0 à 1)
    property Opacity: Double read FOpacity write SetOpacity;
    /// Échelle autour du centre (1 : taille normale)
    property Zoom: Single read FZoom write SetZoom;
    /// Rotation en degrés autour du centre
    property Rotation: Single read FRotation write SetRotation;
    property TranslateX: Single read FTranslateX;
    property TranslateY: Single read FTranslateY;

    /// Élément WinUI 3 réel (nil tant que la fenêtre n'est pas affichée)
    property Peer: IInspectable read FPeer;
    property Element: IFrameworkElement read GetElement;
    property DesignRect: TRectF read FDesignRect write FDesignRect;
  published
    property Align;
    property AlignWithMargins;
    property Anchors;
    property Enabled;
    /// False : le contrôle ignore souris, stylet et toucher (IsHitTestVisible), le clic
    /// va à ce qui est dessous. Dans une TWUITitleBar, il déplace alors la fenêtre
    property HitTest: Boolean read GetHitTest write SetHitTest default True;
    property Hint;
    /// Nom lu par le Narrateur et les outils d'accessibilité (AutomationProperties.Name).
    /// '' : celui que WinUI déduit (texte du contrôle, libellé lié par FocusControl,
    /// infobulle d'un bouton à icône seule). Indispensable pour un contrôle sans texte
    property AccessibleName: string read FAccessibleName write SetAccessibleName;
    /// Description lue après le nom (AutomationProperties.HelpText). '' : la partie
    /// longue du Hint (« court|long »), s'il en a une
    property AccessibleDescription: string read FAccessibleDescription write SetAccessibleDescription;
    /// Ordre de tabulation parmi les contrôles du même parent, comme en VCL : écrit en
    /// TabIndex quand il diffère de l'ordre des contrôles. Lu à la création du contrôle WinUI
    property TabOrder;
    /// False : Tab saute le contrôle (IsTabStop), qui reste focalisable au clic.
    /// Remplace TWinControl.TabStop (fenêtre VCL support, jamais focalisée)
    property TabStop: Boolean read GetTabStop write SetTabStop default True;
    property Margins;
    /// Menu contextuel WinUI (clic droit) : TWUIContextMenu (MenuFlyout) ou
    /// TWUICommandBarFlyout (CommandBarFlyout) ; prioritaire sur PopupMenu
    property ContextMenu: TWUICustomContextFlyout read FContextMenu write SetContextMenu;
    /// TPopupMenu VCL affiché comme menu contextuel WinUI (clic droit)
    property PopupMenu;
    /// Style WinUI nommé (x:Key d'un <Style> d'un TWUIStyleBook, ou style natif :
    /// AccentButtonStyle…) : Style="{StaticResource StyleKey}". Remplace le style
    /// que le contrôle pose lui-même (bouton Accent, TextStyle d'un libellé).
    /// Changé fenêtre affichée : FrameworkElement.Style posé directement si le style
    /// est dans les ressources de l'application, sinon contrôle recréé
    property StyleKey: string read FStyleKey write SetStyleKey;
    /// Mouvement natif : transitions implicites, entrée animée, élévation (ombre)
    property Motion: TWUIMotion read FMotion write SetMotion;
    /// Glisser natif : texte transporté quand on glisse le contrôle (vers une autre
    /// application ou un contrôle qui accepte le texte) ; '' : pas de glisser
    property DragText: string read FDragText write SetDragText;
    /// Légende sous le curseur quand on glisse quelque chose sur le contrôle ('' :
    /// celle de Windows)
    property DropCaption: string read FDropCaption write FDropCaption;
    /// Dépôt natif de fichiers (Explorateur…) : chemins complets. Affecté, le contrôle
    /// accepte le dépôt (curseur de copie)
    property OnDropFiles: TWUIDropFilesEvent read FOnDropFiles write SetOnDropFiles;
    /// Dépôt natif de texte (autre application, DragText d'un contrôle)
    property OnDropText: TWUIDropTextEvent read FOnDropText write SetOnDropText;
    property Visible;
    /// Focus clavier entré dans le contrôle (GotFocus natif, lui ou un élément qu'il
    /// contient)
    property OnEnter;
    /// Focus clavier sorti du contrôle (LostFocus natif). Focus passé dans une fenêtre
    /// surgissante native (liste déroulante, calendrier, menu volant, boîte de
    /// dialogue) : OnExit attend, et n'a pas lieu si le focus revient au contrôle
    property OnExit;
  end;

  // ---------------------------------------------------------------- Label
  /// Rôle du texte : styles de texte de Fluent, que le style de l'application peut
  /// redéfinir (WUIText<Rôle>, WinUI.Design). tsNumber : grand chiffre (indicateurs)
  TWUITextStyle = (tsBody, tsBodyStrong, tsCaption, tsSubtitle, tsTitle, tsTitleLarge, tsDisplay,
    tsNumber);
  /// Couleur de texte ou d'icône : pinceaux de thème WinUI (suivent le thème clair /
  /// sombre). tcDefault : couleur du texte par défaut
  TWUITextColor = (tcDefault, tcSecondary, tcTertiary, tcAccent, tcCritical, tcCaution, tcSuccess);


  // ---------------------------------------------------------------- Button

  /// Icône animée native d'un bouton (Microsoft.UI.Xaml.Controls.AnimatedVisuals)
  TWUIAnimatedVisual = (avNone, avAccept, avBack, avChevronDownSmall, avChevronRightDownSmall,
    avChevronUpDownSmall, avFind, avGlobalNavigationButton, avSettings);


  // ---------------------------------------------------------------- Edit
  /// TextBox.TextChanging : IsContentChanging = le texte lui-même change (False : seule
  /// sa présentation change, ex. composition IME)
  TWUITextChangingEvent = procedure(Sender: TObject; IsContentChanging: Boolean) of object;















  // ---------------------------------------------------------------- DatePicker
  /// Vue du calendrier à l'ouverture (mois, année, décennie)
  TWUICalendarDisplayMode = (cdmMonth, cdmYear, cdmDecade);
  /// Premier jour de la semaine (fdwDefault : celui de la langue du système)
  TWUIFirstDayOfWeek = (fdwDefault, fdwSunday, fdwMonday, fdwTuesday, fdwWednesday,
    fdwThursday, fdwFriday, fdwSaturday);


  // ---------------------------------------------------------------- NumberBox
  TWUISpinButtons = (sbHidden, sbCompact, sbInline);




  // ---------------------------------------------------------------- Panel
  TWUIPanelStyle = (psCard, psLayer, psNone);


  // ---------------------------------------------------------------- InfoBar
  TWUIInfoSeverity = (isInformational, isSuccess, isWarning, isError);


/// Noms des symboles WinUI utilisables comme icône (TWUINavItem.Icon de WinUI.Navigation…)
function WUISymbolNames: TArray<string>;

/// Code du glyphe Segoe d'une icône (nom de symbole WinUI ou code hexa), 0 si aucune
function WUIIconGlyph(const AIcon: string): Integer;
/// Icône (Icon d'un élément) : symbole WinUI connu -> (nom, code) ; glyphe nommé hors
/// de l'énumération Symbol ou code hexa valide -> ('', code), à rendre en FontIcon ;
/// rien -> ('', 0). Pour les unités qui écrivent elles-mêmes le XAML de l'icône
/// (WinUI.Navigation, WinUI.Tabs)
procedure WUIResolveIcon(const AIcon: string; out SymbolName: string; out Glyph: Integer);
/// Ressource de thème WinUI de la couleur ('' pour tcDefault)
function WUITextColorResource(AColor: TWUITextColor): string;
/// Couleur d'aperçu au designer (thème clair)
function WUITextColorDesign(AColor: TWUITextColor): TColor;
/// Densité compacte native (Microsoft.UI.Xaml/DensityStyles/Compact.xaml) ajoutée
/// aux ressources d'un élément, ou retirée : vaut pour les contrôles créés ensuite
/// (les contrôles déjà affichés gardent leur gabarit)
procedure WUISetCompactResources(const AElement: IFrameworkElement; ACompact: Boolean);
/// Roulettes de date et d'heure (DatePicker / TimePicker) compactes
/// (DensityStyles/CompactDatePickerTimePickerFlyout.xaml). Leur fenêtre surgissante
/// ne lit que les ressources de l'application : réglage pour toute l'application,
/// compté (AAdd True / False appariés), actif tant qu'une fiche compacte est ouverte
procedure WUICompactPickerFlyouts(AAdd: Boolean);
/// Densité changée au designer : les contrôles d'une ligne restés à la hauteur
/// standard (ou compacte) prennent l'autre, l'aperçu est redessiné
procedure WUIDensityChanged(AContainer: TWinControl);
/// Taille du texte choisie dans Windows (Accessibilité > Taille du texte : 1 à 2,25,
/// UISettings.TextScaleFactor) ; WinUI l'applique aux textes, et les fenêtres WinUI
/// for Delphi refont leur mise en page quand elle change
function WUITextScaleFactor: Double;
/// <FontIcon Glyph="&#x…;"/> (ou AElement : FontIconSource…) d'une icône, '' si
/// aucune ; Standalone : avec les espaces de noms, pour XamlReader
function WUIGlyphXaml(const AIcon: string; const AElement: string = 'FontIcon'; ASize: Integer = 0;
  Standalone: Boolean = False): string;
/// Attribut XAML : texte saisi gardé littéral (WUIXamlText), sauf les ressources
/// posées par le kit ({ThemeResource …}, {StaticResource …})
procedure WUIAttr(SB: TStringBuilder; const AName, AValue: string);

/// Convertit un HSTRING renvoyé par WinRT en string et le libère
function WUIHStr(H: HSTRING): string;

/// Couleur VCL en couleur XAML (#FFRRGGBB) ; clNone : Transparent
function WUIColorXaml(AColor: TColor): string;

/// Texte affiché d'une Caption VCL : « &x » donne x (touche d'accès), « && » donne &.
/// Un & suivi d'une espace ou d'un signe reste tel quel (« Prix & taxes »)
function WUICaptionText(const ACaption: string): string;
/// Touche d'accès d'une Caption VCL (lettre ou chiffre après le premier & seul, en
/// majuscule) ; '' sans touche d'accès
function WUICaptionAccessKey(const ACaption: string): string;

/// Pinceau uni WinUI d'une couleur VCL (clNone : transparent)
function WUISolidBrush(AColor: TColor): IInspectable;

var
  /// Mise en page Align / Anchors des enfants d'un conteneur (WinUI.Forms) :
  /// pour qu'un conteneur à mise en page propre place ses sous-conteneurs
  WUILayoutChildrenProc: procedure(AContainer: TWinControl; const AClient, ADesignClient: TSizeF;
    APPI: Integer);

const
  clFluentAccentDefault = TColor($B85F00); // #005FB8 (BGR)
  clFluentCritical  = TColor($1C2BC4);     // #C42B1C (BGR)
  clFluentCaution   = TColor($005D9D);     // #9D5D00 (BGR)
  clFluentSuccess   = TColor($0F7B0F);     // #0F7B0F

var
  // Palette Fluent (thème clair) des aperçus du designer, partagée par toutes les
  // unités du kit. Ce sont des variables : chaque contrôle se dessine avec celle du
  // style de sa portée (StyleName de son panneau, de sa fiche, ou de l'application :
  // WUISelectDesignStyle)
  clFluentText: TColor      = TColor($1A1A1A);
  clFluentTextSec: TColor   = TColor($5D5D5D);
  clFluentTextHint: TColor  = TColor($8B8B8B);
  clFluentFill: TColor      = TColor($FFFFFF);
  clFluentFillAlt: TColor   = TColor($F9F9F9);
  clFluentCard: TColor      = TColor($FBFBFB);
  clFluentSelected: TColor  = TColor($F3F3F3);
  clFluentChecked: TColor   = TColor($EAEAEA);
  clFluentStroke: TColor    = TColor($E5E5E5);
  clFluentStrokeStr: TColor = TColor($868686);
  /// Fond de la fenêtre (Mica, thème clair)
  clFluentBackground: TColor = TColor($F3F3F3);
  /// Accent des aperçus du designer : bleu Fluent, AccentColor du TWUIStyleBook de la
  /// fiche (WUISetDesignAccent), ou celui du style de la portée
  clFluentAccent: TColor = clFluentAccentDefault;
  /// Couleur des liens des aperçus : toujours l'accent (même emplacement mémoire)
  clFluentLink: TColor absolute clFluentAccent;

/// Accent des aperçus du designer (clDefault : bleu Fluent) ; les fiches ouvertes
/// sont redessinées
procedure WUISetDesignAccent(AColor: TColor);
/// Style de l'application dans les aperçus du designer (StyleName du TWUIStyleBook) ;
/// les fiches ouvertes sont redessinées
procedure WUISetDesignAppStyle(const AName: string);
/// Fiches ouvertes au designer redessinées (style enregistré ou modifié)
procedure WUIRefreshDesignPreviews;
/// Au designer : AControl au premier plan de son parent (page active d'un conteneur à
/// pages), seulement s'il n'y est pas déjà. BringToFront fait un SetWindowPos qui active
/// la fiche du concepteur : appelé à chaque modification d'un élément, il retirait le
/// focus à l'inspecteur d'objets dès la première lettre tapée (Caption d'une seule lettre)
procedure WUIDesignBringToFront(AControl: Vcl.Controls.TControl);
/// Palette des aperçus (clFluent…) prise au style AName ('' : celui de l'application
/// au designer)
procedure WUISelectDesignStyle(const AName: string);
/// Style des aperçus d'un contrôle : StyleName de la portée la plus proche (lui-même
/// compris), sinon '' (celui de l'application)
function WUIDesignStyleOf(AControl: Vcl.Controls.TControl): string;
/// Pose le style AName sur AElement (TWUIStyleManager.ApplyToElement) ; une erreur est
/// affichée (WUIShowException) sans interrompre l'affichage
procedure WUIApplyScopeStyle(const AElement: IFrameworkElement; const AName: string);
/// Couleur VCL -> $RRGGBB (WUISetAccentColor)
function WUIColorRgb(AColor: TColor): Cardinal;

/// Animation connectée native (ConnectedAnimationService) : ADest paraît naître de
/// ASource, qui s'y transforme. AShow montre ADest (et cache ASource si voulu) ; nil :
/// ADest.Visible := True. Sans effet visible si la fenêtre n'est pas affichée
procedure WUIConnectedAnimation(ASource, ADest: TWUIControl; const AShow: TProc = nil);

// --- Cycle de vie des enfants directs d'un hôte (TWinUIForm, TWinUIDialog, TWUIHost) ---
/// CaptureDesign de chaque enfant direct TWUIControl (géométrie de conception)
procedure WUICaptureChildren(AParent: TWinControl);
/// AttachPeer(AScope) de chaque enfant direct TWUIControl, dans l'ordre de Controls
procedure WUIAttachChildren(AParent: TWinControl; const AScope: IFrameworkElement);
/// DetachPeer de chaque enfant direct TWUIControl ; AIgnoreErrors : une erreur
/// (contrôle WinUI déjà détruit) n'interrompt pas les suivants
procedure WUIDetachChildren(AParent: TWinControl; AIgnoreErrors: Boolean = False);
/// Roulettes date / heure compactes (WUICompactPickerFlyouts) demandées ou rendues
/// par un hôte : AActive retient sa demande, l'appel n'est fait qu'au changement
procedure WUISetHostCompactFlyouts(var AActive: Boolean; AOn: Boolean);


type
  TBaseVar_WUILayoutChildrenProc = procedure(AContainer: TWinControl; const AClient, ADesignClient: TSizeF; APPI: Integer);

var
  // alias des variables ci-dessus pour la façade WinUI.Controls (usage interne)
  BaseVar_WUILayoutChildrenProc: TBaseVar_WUILayoutChildrenProc absolute WUILayoutChildrenProc;
  BaseVar_clFluentText: TColor absolute clFluentText;
  BaseVar_clFluentTextSec: TColor absolute clFluentTextSec;
  BaseVar_clFluentTextHint: TColor absolute clFluentTextHint;
  BaseVar_clFluentFill: TColor absolute clFluentFill;
  BaseVar_clFluentFillAlt: TColor absolute clFluentFillAlt;
  BaseVar_clFluentCard: TColor absolute clFluentCard;
  BaseVar_clFluentSelected: TColor absolute clFluentSelected;
  BaseVar_clFluentChecked: TColor absolute clFluentChecked;
  BaseVar_clFluentStroke: TColor absolute clFluentStroke;
  BaseVar_clFluentStrokeStr: TColor absolute clFluentStrokeStr;
  BaseVar_clFluentBackground: TColor absolute clFluentBackground;
  BaseVar_clFluentAccent: TColor absolute clFluentAccent;
  BaseVar_clFluentLink: TColor absolute clFluentLink;

{ Usage interne du kit (unités WinUI.Controls.*) }

const
  // Textes visibles du kit (designer et aperçus) : EN / FR / DE / JA
  sNeedWinUIParent: TXamlText = (
    EN: '%s is a WinUI control: place it on a WinUI form or in a TWUIHost area (WinUI 3 palette) of the VCL form.';
    FR: '%s est un contrôle WinUI : posez-le dans une fiche WinUI ou dans une zone TWUIHost (palette WinUI 3) de la fiche VCL.';
    DE: '%s ist ein WinUI-Steuerelement: platzieren Sie es auf einem WinUI-Formular oder in einem TWUIHost-Bereich (Palette WinUI 3) des VCL-Formulars.';
    JA: '%s は WinUI コントロールです。WinUI フォーム、または VCL フォームの TWUIHost 領域 (WinUI 3 パレット) に配置してください。');
  // aperçus : textes par défaut des contrôles natifs (traduits par WinUI à l'exécution)
  sToggleOn: TXamlText = (EN: 'On'; FR: 'Activé'; DE: 'Ein'; JA: 'オン');
  sToggleOff: TXamlText = (EN: 'Off'; FR: 'Désactivé'; DE: 'Aus'; JA: 'オフ');
  sPickDate: TXamlText = (EN: 'Pick a date'; FR: 'Choisir une date'; DE: 'Datum auswählen'; JA: '日付の選択');
function WUIIconName(const AIcon: string): string;

implementation

uses
  System.Math,
  System.DateUtils,
  System.StrUtils,
  System.Character,
  Vcl.Forms,
  System.Win.WinRT,
  Winapi.Foundation,
  Winapi.Globalization,
  Winapi.Microsoft.UI.Xaml.Media,
  WinUI.StyleManager,
  WinUI.Controls.Text, WinUI.Controls.Buttons, WinUI.Controls.Edits, WinUI.Controls.Lists, WinUI.Controls.Ranges, WinUI.Controls.Containers;


var
  // contrôles dont le focus est parti dans une fenêtre surgissante : OnExit en attente
  GPendingExits: TList<TWUIControl>;

procedure FlushPendingExits; forward;


type
  TWinControlAccess = class(TWinControl);

function WUIHStr(H: HSTRING): string;
begin
  Result := WUITakeHString(H);
end;

function WUIColorXaml(AColor: TColor): string;
var
  C: Cardinal;
begin
  if AColor = clNone then
    Exit('Transparent');
  C := ColorToRGB(AColor);
  Result := Format('#FF%.2X%.2X%.2X', [GetRValue(C), GetGValue(C), GetBValue(C)]);
end;

function WUISolidBrush(AColor: TColor): IInspectable;
begin
  Result := WUILoadXaml('<SolidColorBrush ' + WUI_XMLNS +
    ' Color="' + WUIColorXaml(AColor) + '"/>');
end;


// Couleur de fond vue par un contrôle dans le designer (carte Fluent si panneau)
function DesignBackColor(P: TWinControl): TColor;
begin
  while P is TWUICustomContainer do
  begin
    if TWUICustomContainer(P).DesignChildBackColor <> clNone then
      Exit(TWUICustomContainer(P).DesignChildBackColor);
    if (P is TWUIPanel) and (TWUIPanel(P).Background <> clDefault) and (TWUIPanel(P).Background <> clNone) then
      Exit(TWUIPanel(P).Background);
    if P is TWUIPanel then
      case TWUIPanel(P).PanelStyle of
        psCard:  Exit(clFluentCard);
        psLayer: Exit(clFluentFillAlt);
      end;
    P := P.Parent;
  end;
  if P <> nil then
  begin
    Result := TWinControlAccess(P).Color;
    // fond par défaut (Mica clair) : celui du style
    if Result = TColor($F3F3F3) then
      Result := clFluentBackground;
  end
  else
    Result := clWhite;
end;

{ TWUIControl }

constructor TWUIControl.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csOpaque] - [csSetCaption];
  DoubleBuffered := True;
  FBackground := clDefault;
  FForeground := clDefault;
  FBorderColor := clDefault;
  FMotion := TWUIMotion.Create(Self);
  FOpacity := 1;
  FZoom := 1;
end;

{ TWUIMotion }

constructor TWUIMotion.Create(AOwner: TWUIControl);
begin
  inherited Create;
  FOwner := AOwner;
  FDuration := 300;
end;

procedure TWUIMotion.Assign(Source: TPersistent);
begin
  if Source is TWUIMotion then
  begin
    FImplicit := TWUIMotion(Source).FImplicit;
    FDuration := TWUIMotion(Source).FDuration;
    FEntrance := TWUIMotion(Source).FEntrance;
    FElevation := TWUIMotion(Source).FElevation;
    FOwner.ApplyMotionState;
  end
  else
    inherited;
end;

procedure TWUIMotion.SetImplicit(const Value: TWUIImplicitAnimations);
begin
  if FImplicit = Value then
    Exit;
  FImplicit := Value;
  FOwner.ApplyMotionState;
end;

procedure TWUIMotion.SetDuration(const Value: Integer);
begin
  if (FDuration = Value) or (Value < 0) then
    Exit;
  FDuration := Value;
  FOwner.ApplyMotionState;
end;

procedure TWUIMotion.SetEntrance(const Value: Boolean);
begin
  // ne joue qu'à l'apparition : rien à faire fenêtre ouverte
  FEntrance := Value;
end;

procedure TWUIMotion.SetElevation(const Value: Integer);
begin
  if (FElevation = Value) or (Value < 0) then
    Exit;
  FElevation := Value;
  FOwner.ApplyMotionState;   // l'aperçu du designer ne dessine pas l'ombre
end;

{ Mouvement }

procedure TWUIControl.SetMotion(const Value: TWUIMotion);
begin
  FMotion.Assign(Value);
end;

// État de mouvement porté par le contrôle WinUI : transitions implicites d'abord (les
// changements suivants s'animent), élévation, puis valeurs posées par code. Seul
// chemin qui pose les transitions implicites (le XAML ne les écrit pas) : appelé à
// chaque liaison (AttachPeer), il vaut aussi pour les BuildXaml redéfinis
procedure TWUIControl.ApplyMotionState;
var
  El: IUIElement;
begin
  if not Supports(FPeer, IUIElement, El) then
    Exit;
  // Rien n'est touché sans mouvement demandé : une fois Translation, Scale ou les
  // transitions posées, WinUI refuse (E_ACCESSDENIED) que le contrôle anime lui-même
  // son Visual de composition (indicateur de sélection d'une NavigationView…)
  if (FMotion.Implicit <> []) or FApplied.Implicit then
  begin
    WUISetImplicitAnimations(El, FMotion.Implicit, FMotion.Duration);
    FApplied.Implicit := FMotion.Implicit <> [];
  end;
  if (FMotion.Elevation > 0) or FApplied.Elevation then
  begin
    WUISetElevation(El, FMotion.Elevation);
    FApplied.Elevation := FMotion.Elevation > 0;
  end;
  if FOpacity <> 1 then
    El.Opacity := FOpacity;
  if (FTranslateX <> 0) or (FTranslateY <> 0) then
    WUITranslate(El, FTranslateX, FTranslateY);
  if FZoom <> 1 then
    WUISetZoom(El, FZoom);
  if FRotation <> 0 then
    WUISetRotation(El, FRotation);
end;

// Valeur inchangée : le contrôle WinUI n'est pas touché (poser Scale ou Translation,
// même à leur valeur neutre, retire au contrôle la main sur son Visual de composition :
// E_ACCESSDENIED pour l'indicateur d'une NavigationView…). Pair qui n'est pas un
// UIElement (Flyout…) : valeur seulement retenue
function TWUIControl.GetHitTest: Boolean;
begin
  Result := not FNoHitTest;
end;

procedure TWUIControl.SetHitTest(const Value: Boolean);
var
  El: IUIElement;
begin
  if Value = not FNoHitTest then
    Exit;
  FNoHitTest := not Value;
  if Supports(FPeer, IUIElement, El) then
  begin
    El.IsHitTestVisible := Value;
    if Parent is TWUIControl then
      TWUIControl(Parent).ChildHitTestChanged;
  end;
end;

procedure TWUIControl.ChildHitTestChanged;
begin
end;

procedure TWUIControl.SetOpacity(const Value: Double);
var
  El: IUIElement;
begin
  var V := EnsureRange(Value, 0, 1);
  if V = FOpacity then
    Exit;
  FOpacity := V;
  if Supports(FPeer, IUIElement, El) then
    El.Opacity := FOpacity;
end;

procedure TWUIControl.SetZoom(const Value: Single);
var
  El: IUIElement;
begin
  if Value = FZoom then
    Exit;
  FZoom := Value;
  if Supports(FPeer, IUIElement, El) then
    WUISetZoom(El, FZoom);
end;

procedure TWUIControl.SetRotation(const Value: Single);
var
  El: IUIElement;
begin
  if Value = FRotation then
    Exit;
  FRotation := Value;
  if Supports(FPeer, IUIElement, El) then
    WUISetRotation(El, FRotation);
end;

procedure TWUIControl.Translate(AX, AY: Single);
var
  El: IUIElement;
begin
  if (AX = FTranslateX) and (AY = FTranslateY) then
    Exit;
  FTranslateX := AX;
  FTranslateY := AY;
  if Supports(FPeer, IUIElement, El) then
    WUITranslate(El, AX, AY);
end;

// Élément de propriété XAML du mouvement : seulement l'entrée (EntranceThemeTransition).
// Transitions implicites et élévation sont posées par code (ApplyMotionState, à la
// liaison) : les écrire aussi ici les poserait deux fois
procedure TWUIControl.WriteMotionXaml(SB: TStringBuilder);
begin
  if FMotion.Entrance then
    SB.Append('<').Append(XamlTag).Append('.Transitions><TransitionCollection>' +
      '<EntranceThemeTransition/></TransitionCollection></').Append(XamlTag).Append('.Transitions>');
end;

// Le contrôle apparaît : lui et ses descendants visibles qui demandent l'entrée
// (Motion.Entrance) la jouent, en cascade (70 ms d'écart, ordre de la fiche).
// EntranceThemeTransition ne jouerait qu'au chargement, pas à l'affichage d'une page
procedure TWUIControl.PlayEntrances;
var
  List: TList<TWUIControl>;

  procedure Collect(AParent: TWinControl);
  begin
    for var I := 0 to AParent.ControlCount - 1 do
      if (AParent.Controls[I] is TWUIControl) and AParent.Controls[I].Visible then
      begin
        var C := TWUIControl(AParent.Controls[I]);
        if C.FMotion.Entrance and (C.FPeer <> nil) then
          List.Add(C);
        Collect(C);
      end;
  end;

begin
  List := TList<TWUIControl>.Create;
  try
    if FMotion.Entrance and (FPeer <> nil) then
      List.Add(Self);
    Collect(Self);
    for var I := 0 to List.Count - 1 do
      try
        List[I].FEntranceAnim := WUIPlayEntrance(List[I].FPeer as IUIElement, 40,
          Max(List[I].FMotion.Duration, 300), I * 70);
      except
        List[I].FEntranceAnim := nil;   // animation refusée : apparition immédiate
      end;
  finally
    List.Free;
  end;
end;

{ Glisser-déposer }

// Gestionnaires natifs posés une seule fois sur le contrôle WinUI. Ils relisent à
// chaque glisser OnDropFiles / OnDropText (seul le format qui a un événement est
// accepté), DropCaption et DragText. Plus aucun événement de dépôt : AllowDrop
// repasse à False (True de nouveau si l'un est affecté) ; DragText vide : CanDrag
// à False
procedure TWUIControl.ApplyDataTransfer;
var
  El: IUIElement;
  WantDrop, WantDrag: Boolean;
begin
  if not Supports(FPeer, IUIElement, El) then
    Exit;
  WantDrop := Assigned(FOnDropFiles) or Assigned(FOnDropText);
  if FApplied.Drop then
    El.AllowDrop := WantDrop
  else if WantDrop then
  begin
    FApplied.Drop := True;
    WUIEnableDrop(El,
      function(AHasFiles, AHasText: Boolean): Boolean
      begin
        Result := (AHasFiles and Assigned(FOnDropFiles)) or (AHasText and Assigned(FOnDropText));
      end,
      procedure(C: TWUIDataContent)
      begin
        if C.HasFiles and Assigned(FOnDropFiles) then
        begin
          var List := TStringList.Create;
          try
            List.AddStrings(C.Files);
            FOnDropFiles(Self, List);
          finally
            List.Free;
          end;
        end
        else if C.HasText and Assigned(FOnDropText) then
          FOnDropText(Self, C.Text);
      end,
      function: string
      begin
        Result := FDropCaption;
      end, Alive);
  end;
  WantDrag := FDragText <> '';
  if FApplied.Drag then
    El.CanDrag := WantDrag
  else if WantDrag then
  begin
    FApplied.Drag := True;
    WUIEnableDrag(El,
      function: string
      begin
        Result := FDragText;
      end, Alive);
  end;
end;

procedure TWUIControl.SetOnDropFiles(const Value: TWUIDropFilesEvent);
begin
  FOnDropFiles := Value;
  if IsLive then
    ApplyDataTransfer;
end;

procedure TWUIControl.SetOnDropText(const Value: TWUIDropTextEvent);
begin
  FOnDropText := Value;
  if IsLive then
    ApplyDataTransfer;
end;

procedure TWUIControl.SetDragText(const Value: string);
begin
  FDragText := Value;
  if IsLive then
    ApplyDataTransfer;
end;

procedure WUIConnectedAnimation(ASource, ADest: TWUIControl; const AShow: TProc);
const
  KEY = 'wui__connected';
begin
  if (ASource <> nil) and (ASource.Peer <> nil) then
    WUIConnectedPrepare(KEY, ASource.Peer as IUIElement);
  if Assigned(AShow) then
    AShow()
  else if ADest <> nil then
    ADest.Visible := True;
  if (ADest <> nil) and (ADest.Peer <> nil) then
    WUIConnectedStart(KEY, ADest.Peer as IUIElement);
end;

{ Styles et couleurs }

var
  GDesignAccent: TColor = clFluentAccentDefault;   // accent du TWUIStyleBook (designer)
  GDesignAppStyle: string;                         // StyleName du TWUIStyleBook (designer)
  GPaletteName: string = #0;                       // style de la palette en place
  GPaletteVersion: Integer = -1;
  GPaletteCache: TDictionary<string, TWUIStyleDesignColors>;

procedure WUISetDesignAccent(AColor: TColor);

  // contrôles enfants, à toute profondeur : ceux d'un cadre (TFrame) posé sur la
  // fiche appartiennent au cadre, pas à la fiche
  procedure InvalidateTree(AParent: TWinControl);
  begin
    for var I := 0 to AParent.ControlCount - 1 do
    begin
      var C := AParent.Controls[I];
      if C is TWUIControl then
        C.Invalidate;
      if C is TWinControl then
        InvalidateTree(TWinControl(C));
    end;
  end;

begin
  if (AColor = clDefault) or (AColor = clNone) then
    AColor := clFluentAccentDefault;
  if AColor = GDesignAccent then
    Exit;
  GDesignAccent := AColor;
  clFluentAccent := AColor;   // clFluentLink suit (même emplacement)
  GPaletteName := #0;         // palette à reprendre
  // fiches ouvertes au designer : aperçus redessinés
  for var I := 0 to Screen.CustomFormCount - 1 do
    InvalidateTree(Screen.CustomForms[I]);
end;

procedure WUIDesignBringToFront(AControl: Vcl.Controls.TControl);
begin
  if (AControl = nil) or (AControl.Parent = nil) then
    Exit;
  // dernier de la liste des contrôles du parent : déjà au premier plan
  var P := AControl.Parent;
  if (P.ControlCount > 0) and (P.Controls[P.ControlCount - 1] = AControl) then
    Exit;
  AControl.BringToFront;
end;

procedure WUIRefreshDesignPreviews;

  procedure InvalidateAll(AParent: TWinControl);
  begin
    AParent.Invalidate;
    for var I := 0 to AParent.ControlCount - 1 do
    begin
      var C := AParent.Controls[I];
      if C is TWinControl then
        InvalidateAll(TWinControl(C))
      else
        C.Invalidate;
    end;
  end;

begin
  GPaletteName := #0;
  FreeAndNil(GPaletteCache);
  for var I := 0 to Screen.CustomFormCount - 1 do
    InvalidateAll(Screen.CustomForms[I]);
end;

procedure WUISetDesignAppStyle(const AName: string);
begin
  if AName = GDesignAppStyle then
    Exit;
  GDesignAppStyle := AName;
  WUIRefreshDesignPreviews;
end;

function WUIDesignStyleOf(AControl: Vcl.Controls.TControl): string;
var
  S: IWUIStyleScope;
begin
  var C := AControl;
  while C <> nil do
  begin
    if Supports(C, IWUIStyleScope, S) and (S.WUIStyleName <> '') then
      Exit(S.WUIStyleName);
    C := C.Parent;
  end;
  Result := '';
end;

procedure WUISelectDesignStyle(const AName: string);
type
  TPalette = record
    Version: Integer;
    Colors: TWUIStyleDesignColors;
  end;
var
  Pal: TPalette;

  function Pick(AStyle: Cardinal; ADefault: TColor): TColor;
  begin
    if AStyle = WUI_ACCENT_SYSTEM then
      Result := ADefault
    else
      Result := RGB((AStyle shr 16) and $FF, (AStyle shr 8) and $FF, AStyle and $FF);
  end;

begin
  var Name := AName;
  if Name = '' then
    Name := GDesignAppStyle;
  if (Name = GPaletteName) and (GPaletteVersion = TWUIStyleManager.Version) then
    Exit;
  if GPaletteCache = nil then
    GPaletteCache := TDictionary<string, TWUIStyleDesignColors>.Create;
  if GPaletteVersion <> TWUIStyleManager.Version then
    GPaletteCache.Clear;
  if not GPaletteCache.TryGetValue(AnsiUpperCase(Name), Pal.Colors) then
  begin
    Pal.Colors := TWUIStyleManager.DesignColors(Name);
    GPaletteCache.Add(AnsiUpperCase(Name), Pal.Colors);
  end;
  GPaletteName := Name;
  GPaletteVersion := TWUIStyleManager.Version;
  var D := Pal.Colors;
  clFluentText := Pick(D.Text, TColor($1A1A1A));
  clFluentTextSec := Pick(D.TextSecondary, TColor($5D5D5D));
  clFluentTextHint := Pick(D.TextHint, TColor($8B8B8B));
  clFluentFill := Pick(D.Fill, TColor($FFFFFF));
  clFluentFillAlt := Pick(D.FillAlt, TColor($F9F9F9));
  clFluentCard := Pick(D.Card, TColor($FBFBFB));
  clFluentSelected := Pick(D.Selected, TColor($F3F3F3));
  clFluentChecked := Pick(D.Checked, TColor($EAEAEA));
  clFluentStroke := Pick(D.Stroke, TColor($E5E5E5));
  clFluentStrokeStr := Pick(D.StrokeStrong, TColor($868686));
  clFluentBackground := Pick(D.Background, TColor($F3F3F3));
  clFluentAccent := Pick(D.Accent, GDesignAccent);
end;

procedure WUIApplyScopeStyle(const AElement: IFrameworkElement; const AName: string);
begin
  try
    TWUIStyleManager.ApplyToElement(AElement, AName);
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

function WUIColorRgb(AColor: TColor): Cardinal;
begin
  var C := Cardinal(ColorToRGB(AColor));
  Result := (Cardinal(GetRValue(C)) shl 16) or (Cardinal(GetGValue(C)) shl 8) or GetBValue(C);
end;

// Couleur XAML #AARRGGBB d'une couleur VCL, d'opacité AAlpha
function ColorXamlAlpha(AColor: TColor; AAlpha: Byte): string;
begin
  Result := '#' + IntToHex(AAlpha, 2) + IntToHex(WUIColorRgb(AColor), 6);
end;

type
  /// Ressources légères natives d'une famille de contrôles : clés de fond, de texte
  /// et de bordure par état ('Clé' ou 'Clé:AA', AA : opacité hexadécimale de l'état)
  TWUIColorKeys = record
    Tags: string;          // balises XAML concernées, séparées par des virgules
    Background: string;    // clés séparées par des points-virgules
    Foreground: string;
    Border: string;
  end;

const
  // Survol à 90 %, appui à 80 % de la couleur : l'écart des pinceaux Fluent de l'accent
  COLOR_KEYS: array[0..10] of TWUIColorKeys = (
    (Tags: 'Button,DropDownButton';
     Background: 'ButtonBackground;ButtonBackgroundPointerOver:E6;ButtonBackgroundPressed:CC';
     Foreground: 'ButtonForeground;ButtonForegroundPointerOver;ButtonForegroundPressed:CC';
     Border: 'ButtonBorderBrush;ButtonBorderBrushPointerOver;ButtonBorderBrushPressed'),
    (Tags: 'RepeatButton';
     Background: 'RepeatButtonBackground;RepeatButtonBackgroundPointerOver:E6;RepeatButtonBackgroundPressed:CC';
     Foreground: 'RepeatButtonForeground;RepeatButtonForegroundPointerOver;RepeatButtonForegroundPressed:CC';
     Border: 'RepeatButtonBorderBrush;RepeatButtonBorderBrushPointerOver;RepeatButtonBorderBrushPressed'),
    (Tags: 'ToggleButton';
     Background: 'ToggleButtonBackground;ToggleButtonBackgroundPointerOver:E6;ToggleButtonBackgroundPressed:CC';
     Foreground: 'ToggleButtonForeground;ToggleButtonForegroundPointerOver;ToggleButtonForegroundPressed:CC';
     Border: 'ToggleButtonBorderBrush;ToggleButtonBorderBrushPointerOver;ToggleButtonBorderBrushPressed'),
    (Tags: 'SplitButton,ToggleSplitButton';
     Background: 'SplitButtonBackground;SplitButtonBackgroundPointerOver:E6;SplitButtonBackgroundPressed:CC';
     Foreground: 'SplitButtonForeground;SplitButtonForegroundPointerOver;SplitButtonForegroundPressed:CC';
     Border: 'SplitButtonBorderBrush;SplitButtonBorderBrushPointerOver;SplitButtonBorderBrushPressed'),
    (Tags: 'HyperlinkButton';
     Background: 'HyperlinkButtonBackground;HyperlinkButtonBackgroundPointerOver:E6;HyperlinkButtonBackgroundPressed:CC';
     Foreground: 'HyperlinkButtonForeground;HyperlinkButtonForegroundPointerOver;HyperlinkButtonForegroundPressed:CC';
     Border: 'HyperlinkButtonBorderBrush;HyperlinkButtonBorderBrushPointerOver;HyperlinkButtonBorderBrushPressed'),
    (Tags: 'TextBox,PasswordBox,NumberBox,AutoSuggestBox,RichEditBox';
     Background: 'TextControlBackground;TextControlBackgroundPointerOver;TextControlBackgroundFocused';
     Foreground: 'TextControlForeground;TextControlForegroundPointerOver;TextControlForegroundFocused';
     Border: 'TextControlBorderBrush;TextControlBorderBrushPointerOver;TextControlBorderBrushFocused'),
    (Tags: 'ComboBox';
     Background: 'ComboBoxBackground;ComboBoxBackgroundPointerOver:E6;ComboBoxBackgroundPressed:CC;ComboBoxBackgroundFocused';
     Foreground: 'ComboBoxForeground;ComboBoxForegroundPointerOver;ComboBoxForegroundPressed;ComboBoxForegroundFocused';
     Border: 'ComboBoxBorderBrush;ComboBoxBorderBrushPointerOver;ComboBoxBorderBrushPressed'),
    (Tags: 'CheckBox';
     Background: 'CheckBoxBackgroundUnchecked;CheckBoxBackgroundUncheckedPointerOver;CheckBoxBackgroundUncheckedPressed;' +
       'CheckBoxBackgroundChecked;CheckBoxBackgroundCheckedPointerOver;CheckBoxBackgroundCheckedPressed;' +
       'CheckBoxBackgroundIndeterminate;CheckBoxBackgroundIndeterminatePointerOver;CheckBoxBackgroundIndeterminatePressed';
     Foreground: 'CheckBoxForegroundUnchecked;CheckBoxForegroundUncheckedPointerOver;CheckBoxForegroundUncheckedPressed;' +
       'CheckBoxForegroundChecked;CheckBoxForegroundCheckedPointerOver;CheckBoxForegroundCheckedPressed;' +
       'CheckBoxForegroundIndeterminate;CheckBoxForegroundIndeterminatePointerOver;CheckBoxForegroundIndeterminatePressed';
     Border: 'CheckBoxBorderBrushUnchecked;CheckBoxBorderBrushUncheckedPointerOver;CheckBoxBorderBrushUncheckedPressed;' +
       'CheckBoxBorderBrushChecked;CheckBoxBorderBrushCheckedPointerOver;CheckBoxBorderBrushCheckedPressed;' +
       'CheckBoxBorderBrushIndeterminate;CheckBoxBorderBrushIndeterminatePointerOver;CheckBoxBorderBrushIndeterminatePressed'),
    (Tags: 'RadioButton';
     Background: 'RadioButtonBackground;RadioButtonBackgroundPointerOver;RadioButtonBackgroundPressed';
     Foreground: 'RadioButtonForeground;RadioButtonForegroundPointerOver;RadioButtonForegroundPressed';
     Border: 'RadioButtonBorderBrush;RadioButtonBorderBrushPointerOver;RadioButtonBorderBrushPressed'),
    (Tags: 'ToggleSwitch';
     Background: '';
     Foreground: 'ToggleSwitchContentForeground;ToggleSwitchHeaderForeground';
     Border: ''),
    // Bouton Accent (AccentButtonStyle) : ses propres clés, pas celles de Button.
    // Pseudo-balise donnée par TWUIButton.ColorKeysTag
    (Tags: 'AccentButton';
     Background: 'AccentButtonBackground;AccentButtonBackgroundPointerOver:E6;AccentButtonBackgroundPressed:CC';
     Foreground: 'AccentButtonForeground;AccentButtonForegroundPointerOver;AccentButtonForegroundPressed:CC';
     Border: 'AccentButtonBorderBrush;AccentButtonBorderBrushPointerOver;AccentButtonBorderBrushPressed'));

  /// Éléments qui ne sont pas des Control : seul le texte (Foreground) se colore
  TEXT_ONLY_TAGS = ',TextBlock,RichTextBlock,FontIcon,';

function FindColorKeys(const ATag: string; out AKeys: TWUIColorKeys): Boolean;
begin
  for var K in COLOR_KEYS do
    if Pos(',' + ATag + ',', ',' + K.Tags + ',') > 0 then
    begin
      AKeys := K;
      Exit(True);
    end;
  Result := False;
end;

function TWUIControl.DesignColor(AColor, ADefault: TColor): TColor;
begin
  if (AColor = clDefault) or (AColor = clNone) then
    Result := ADefault
  else
    Result := AColor;
end;

// Style des ressources de l'application (styles natifs de XamlControlsResources, livres
// TWUIStyleBook fusionnés) ; nil s'il n'y est pas. Lookup cherche aussi dans les
// dictionnaires fusionnés (HasKey non)
function FindAppStyle(const AKey: string): Winapi.Microsoft.CommonTypes.IStyle;
begin
  Result := nil;
  try
    var Res := Winapi.Microsoft.UI.Xaml.TApplication.Current.Resources;
    if Res <> nil then
      Supports((Res as IMap_2__IInspectable__IInspectable).Lookup(WUIBoxString(AKey)),
        Winapi.Microsoft.CommonTypes.IStyle, Result);
  except
    Result := nil;   // clé absente (Lookup échoue) ou application XAML indisponible
  end;
end;

// Fenêtre affichée : style natif posé directement (FrameworkElement.Style) quand il
// est trouvé dans les ressources de l'application. Sinon, ou StyleKey vidé (le
// contrôle reprend son propre style : Accent, TextStyle…), ou famille de couleurs
// changée (bouton qui devient / cesse d'être AccentButtonStyle) : contrôle recréé
procedure TWUIControl.SetStyleKey(const Value: string);
var
  Key, OldColorTag: string;
  El: IFrameworkElement;
  Style: Winapi.Microsoft.CommonTypes.IStyle;
begin
  Key := Trim(Value);
  if FStyleKey = Key then
    Exit;
  OldColorTag := ColorKeysTag;
  FStyleKey := Key;
  if not IsLive then
    Exit;
  El := Element;
  if (Key <> '') and (El <> nil) and (ColorKeysTag = OldColorTag) then
  begin
    Style := FindAppStyle(Key);
    if Style <> nil then
    begin
      El.Style := Style;
      Exit;
    end;
  end;
  RecreatePeer;
end;

// Couleurs posées comme ressources légères ou attributs, lus à la création du
// contrôle WinUI : affiché, il est recréé
procedure TWUIControl.SetColorField(var AField: TColor; const Value: TColor);
begin
  if AField = Value then
    Exit;
  AField := Value;
  Invalidate;
  if IsLive then
    RecreatePeer;
end;

procedure TWUIControl.SetBackground(const Value: TColor);
begin
  SetColorField(FBackground, Value);
end;

procedure TWUIControl.SetForeground(const Value: TColor);
begin
  SetColorField(FForeground, Value);
end;

procedure TWUIControl.SetBorderColor(const Value: TColor);
begin
  SetColorField(FBorderColor, Value);
end;

// Style nommé et couleurs posées en attributs : ils remplacent un attribut de même nom
// déjà écrit par le contrôle (Style d'un bouton Accent, Foreground d'un TextColor).
// AStart : début des attributs de l'élément dans SB
procedure TWUIControl.WriteStyleAttributes(SB: TStringBuilder; AStart: Integer);

  procedure SetAttr(const AName, AValue: string);
  begin
    var S := SB.ToString(AStart, SB.Length - AStart);
    var P := Pos(' ' + AName + '="', S);
    if P > 0 then
    begin
      var Q := PosEx('"', S, P + Length(AName) + 3);
      if Q > 0 then
        SB.Remove(AStart + P - 1, Q - P + 1);
    end;
    Attr(SB, AName, AValue);
  end;

  function IsSet(C: TColor): Boolean;
  begin
    Result := (C <> clDefault) and (C <> clNone);
  end;

var
  Keys: TWUIColorKeys;
begin
  if FStyleKey <> '' then
    SetAttr('Style', '{StaticResource ' + FStyleKey + '}');
  // ressources légères (WriteColorResources) pour les familles connues
  if FindColorKeys(ColorKeysTag, Keys) then
  begin
    // ToggleSwitch : fond et bordure de l'élément lui-même
    if IsSet(FBackground) and (Keys.Background = '') then
      SetAttr('Background', WUIColorXaml(FBackground));
    if IsSet(FBorderColor) and (Keys.Border = '') then
      SetAttr('BorderBrush', WUIColorXaml(FBorderColor));
    // texte d'invite : propriété native (le gabarit ne lit pas sa clé dans les
    // ressources du contrôle), à 60 % comme celui de Fluent
    if IsSet(FForeground) and (Pos(',' + XamlTag + ',', ',TextBox,PasswordBox,RichEditBox,') > 0) then
      SetAttr('PlaceholderForeground', ColorXamlAlpha(FForeground, $99));
    Exit;
  end;
  if IsSet(FForeground) then
    SetAttr('Foreground', WUIColorXaml(FForeground));
  if Pos(',' + XamlTag + ',', TEXT_ONLY_TAGS) > 0 then
    Exit;
  if IsSet(FBackground) then
    SetAttr('Background', WUIColorXaml(FBackground));
  if IsSet(FBorderColor) then
  begin
    SetAttr('BorderBrush', WUIColorXaml(FBorderColor));
    if Pos(' BorderThickness="', SB.ToString(AStart, SB.Length - AStart)) = 0 then
      Attr(SB, 'BorderThickness', '1');
  end;
end;

// <Tag.Resources> : pinceaux des clés de la famille du contrôle, état par état
procedure TWUIControl.WriteColorResources(SB: TStringBuilder);
var
  Keys: TWUIColorKeys;
  Started: Boolean;

  procedure Brushes(const AKeys: string; AColor: TColor);
  begin
    if (AKeys = '') or (AColor = clDefault) or (AColor = clNone) then
      Exit;
    for var K in AKeys.Split([';']) do
    begin
      var Name := K;
      var Alpha: Byte := $FF;
      var P := Pos(':', K);
      if P > 0 then
      begin
        Name := Copy(K, 1, P - 1);
        Alpha := StrToInt('$' + Copy(K, P + 1, 2));
      end;
      if not Started then
      begin
        SB.Append('<').Append(XamlTag).Append('.Resources>');
        Started := True;
      end;
      SB.Append('<SolidColorBrush x:Key="').Append(Name).Append('" Color="')
        .Append(ColorXamlAlpha(AColor, Alpha)).Append('"/>');
    end;
  end;

begin
  Started := False;
  if FindColorKeys(ColorKeysTag, Keys) then
  begin
    Brushes(Keys.Background, FBackground);
    Brushes(Keys.Foreground, FForeground);
    Brushes(Keys.Border, FBorderColor);
  end;
  var Extra := ExtraResourcesXaml;
  if Extra <> '' then
  begin
    if not Started then
    begin
      SB.Append('<').Append(XamlTag).Append('.Resources>');
      Started := True;
    end;
    SB.Append(Extra);
  end;
  if Started then
    SB.Append('</').Append(XamlTag).Append('.Resources>');
end;

function TWUIControl.ExtraResourcesXaml: string;
begin
  Result := '';
end;

procedure TWUIControl.CheckMenuChanges;
begin
  if FMenuBinding <> nil then
    FMenuBinding.CheckChanges;
end;

procedure TWUIControl.CodeChange(const AProc: TProc);
begin
  Inc(FCodeChange);
  try
    AProc();
  finally
    Dec(FCodeChange);
  end;
end;

function TWUIControl.IsUserChange: Boolean;
begin
  Result := FCodeChange = 0;
end;

function TWUIControl.Alive: IWUIAlive;
begin
  if FAlive = nil then
    FAlive := WUINewAlive;
  Result := FAlive;
end;

destructor TWUIControl.Destroy;
begin
  if FAlive <> nil then
    FAlive.Kill;
  if GPendingExits <> nil then
    GPendingExits.Remove(Self);
  RemoveLivePeer;
  FreeAndNil(FMenuBinding);
  inherited;
  FMotion.Free;   // après inherited : la VCL peut encore lire le contrôle
end;

function TWUIControl.XamlName: string;
begin
  if Name <> '' then
    Result := Name
  else
  begin
    if FXamlName = '' then
      FXamlName := 'wui_' + IntToHex(NativeUInt(Self));
    Result := FXamlName;
  end;
end;

function TWUIControl.IsLive: Boolean;
begin
  Result := FPeer <> nil;
end;

function TWUIControl.GetElement: IFrameworkElement;
begin
  // nil aussi pour un pair qui n'est pas un élément visuel (Flyout…)
  if (FPeer = nil) or not Supports(FPeer, IFrameworkElement, Result) then
    Result := nil;
end;

function TWUIControl.Host: IWUIHost;
var
  P: TWinControl;
begin
  Result := nil;
  P := Parent;
  while P <> nil do
  begin
    if Supports(P, IWUIHost, Result) then
      Exit;
    P := P.Parent;
  end;
end;

procedure TWUIControl.RequestLayout;
var
  H: IWUIHost;
begin
  H := Host;
  if (H <> nil) and H.WUIIsLive then
    H.WUIRequestLayout;
end;

function TWUIControl.IsXamlControl: Boolean;
begin
  Result := True;
end;

function TWUIControl.UsesVisibility: Boolean;
begin
  Result := True;
end;

procedure WUIAttr(SB: TStringBuilder; const AName, AValue: string);
begin
  SB.Append(' ').Append(AName).Append('="');
  if AValue.StartsWith('{ThemeResource ') or AValue.StartsWith('{StaticResource ') then
    SB.Append(WUIXmlEscape(AValue))
  else
    SB.Append(WUIXamlText(AValue));
  SB.Append('"');
end;

function WUIGlyphXaml(const AIcon, AElement: string; ASize: Integer; Standalone: Boolean): string;
var
  G: Integer;
begin
  G := WUIIconGlyph(AIcon);
  if G = 0 then
    Exit('');
  Result := '<' + AElement + ' ';
  if Standalone then
    Result := Result + WUI_XMLNS + ' ';
  Result := Result + 'Glyph="&#x' + IntToHex(G, 4) + ';"';
  if ASize > 0 then
    Result := Result + ' FontSize="' + IntToStr(ASize) + '"';
  Result := Result + '/>';
end;

class procedure TWUIControl.Attr(SB: TStringBuilder; const AName, AValue: string);
begin
  WUIAttr(SB, AName, AValue);
end;

class procedure TWUIControl.AttrBool(SB: TStringBuilder; const AName: string; AValue: Boolean);
begin
  if AValue then
    Attr(SB, AName, 'True')
  else
    Attr(SB, AName, 'False');
end;

class procedure TWUIControl.AttrFloat(SB: TStringBuilder; const AName: string; AValue: Double);
begin
  Attr(SB, AName, WUIFloatStr(AValue));
end;

procedure TWUIControl.CaptureDesign;
var
  PPI: Integer;
begin
  PPI := CurrentPPI;
  if PPI <= 0 then
    PPI := 96;
  FDesignRect := RectF(Left * 96 / PPI, Top * 96 / PPI,
    (Left + Width) * 96 / PPI, (Top + Height) * 96 / PPI);
  // Coordonnées relatives à la zone de contenu du conteneur (ex. à droite du
  // volet d'une NavigationView)
  if Parent is TWUICustomContainer then
  begin
    var O := TWUICustomContainer(Parent).DesignContentOffset;
    FDesignRect.Offset(-O.X, -O.Y);
  end
  else if not IsWindowTitleBar then
  begin
    var H: IWUIHost;
    if Supports(Parent, IWUIHost, H) then
    begin
      var O := H.WUIDesignOffset;
      FDesignRect.Offset(-O.X, -O.Y);
    end;
  end;
end;

procedure TWUIControl.BuildXaml(SB: TStringBuilder; Standalone: Boolean);
begin
  SB.Append('<').Append(XamlTag);
  var AttrStart := SB.Length;
  if Standalone then
    SB.Append(' ').Append(WUI_XMLNS);
  Attr(SB, 'x:Name', XamlName);
  SB.Append(' HorizontalAlignment="Left" VerticalAlignment="Top"');
  Attr(SB, 'Margin', WUIFloatStr(FDesignRect.Left) + ',' + WUIFloatStr(FDesignRect.Top) + ',0,0');
  AttrFloat(SB, 'Width', FDesignRect.Width);
  if not LiveAutoHeight then
    AttrFloat(SB, 'Height', FDesignRect.Height);
  WriteXamlAttributes(SB);
  WriteCommonAttributes(SB, AttrStart);
  SB.Append('>');
  WriteCommonContent(SB);
  WriteXamlContent(SB);
  SB.Append('</').Append(XamlTag).Append('>');
end;

procedure TWUIControl.WriteCommonAttributes(SB: TStringBuilder; AAttrStart: Integer);
begin
  if UsesVisibility and not Visible then
    Attr(SB, 'Visibility', 'Collapsed');
  if IsXamlControl and not Enabled then
    AttrBool(SB, 'IsEnabled', False);
  if FNoHitTest then
    AttrBool(SB, 'IsHitTestVisible', False);
  if Hint <> '' then
    Attr(SB, 'ToolTipService.ToolTip', GetShortHint(Hint));   // « court|long » : court
  WriteAccessibilityAttributes(SB, AAttrStart);
  WriteStyleAttributes(SB, AAttrStart);
end;

// Attribut AName remplacé s'il est déjà écrit depuis AStart (le contrôle a pu poser le
// sien), sinon ajouté
procedure ReplaceAttr(SB: TStringBuilder; AStart: Integer; const AName, AValue: string);
begin
  var S := SB.ToString(AStart, SB.Length - AStart);
  var P := Pos(' ' + AName + '="', S);
  if P > 0 then
  begin
    var Q := PosEx('"', S, P + Length(AName) + 3);
    if Q > 0 then
      SB.Remove(AStart + P - 1, Q - P + 1);
  end;
  WUIAttr(SB, AName, AValue);
end;

function HasAttr(SB: TStringBuilder; AStart: Integer; const AName: string): Boolean;
begin
  Result := Pos(' ' + AName + '="', SB.ToString(AStart, SB.Length - AStart)) > 0;
end;

// Ordre de tabulation des enfants de AParent différent de leur ordre (celui du XAML)
function CustomTabOrder(AParent: TWinControl): Boolean;
begin
  var Last := -1;
  for var I := 0 to AParent.ControlCount - 1 do
    if AParent.Controls[I] is TWUIControl then
    begin
      var T := TWUIControl(AParent.Controls[I]).TabOrder;
      if T < Last then
        Exit(True);
      Last := T;
    end;
  Result := False;
end;

// Libellé (TWUILabel.FocusControl) qui désigne AControl, cherché parmi les composants
// de la fiche ; nil sans libellé
function LabelOf(AControl: TWUIControl): TWUILabel;
begin
  Result := nil;
  if AControl.Owner <> nil then
    for var I := 0 to AControl.Owner.ComponentCount - 1 do
      if (AControl.Owner.Components[I] is TWUILabel) and
        (TWUILabel(AControl.Owner.Components[I]).FocusControl = AControl) then
        Exit(TWUILabel(AControl.Owner.Components[I]));
end;

procedure TWUIControl.WriteAccessibilityAttributes(SB: TStringBuilder; AAttrStart: Integer);
begin
  if FAccessibleName <> '' then
    ReplaceAttr(SB, AAttrStart, 'AutomationProperties.Name', FAccessibleName);
  var Desc := FAccessibleDescription;
  if (Desc = '') and (Pos('|', Hint) > 0) then
    Desc := GetLongHint(Hint);
  if Desc <> '' then
    ReplaceAttr(SB, AAttrStart, 'AutomationProperties.HelpText', Desc);
  if (Parent <> nil) and CustomTabOrder(Parent) then
    Attr(SB, 'TabIndex', IntToStr(TabOrder));
  if FNoTabStop then
    AttrBool(SB, 'IsTabStop', False);
  // libellé lié (FocusControl) : nom accessible du contrôle, et sa touche d'accès
  // (« &Nom » : Alt, N donne le focus au contrôle)
  var L := LabelOf(Self);
  if L <> nil then
  begin
    if not HasAttr(SB, AAttrStart, 'AutomationProperties.LabeledBy') then
      SB.Append(' AutomationProperties.LabeledBy="{Binding ElementName=').Append(L.XamlName).Append('}"');
    var Key := WUICaptionAccessKey(L.Caption);
    if (Key <> '') and not HasAttr(SB, AAttrStart, 'AccessKey') then
      Attr(SB, 'AccessKey', Key);
  end;
end;

procedure TWUIControl.ApplyAccessibleName;
begin
  if IsLive and (FAccessibleName <> '') then
    TAutomation_AutomationProperties.SetName(Peer as IDependencyObject, TWindowsString(FAccessibleName));
end;

// Nom ou description retirés : le contrôle WinUI est recréé, pour retrouver ce que le
// contrôle pose lui-même (nom d'un bouton à icône, partie longue du Hint)
procedure TWUIControl.SetAccessibleName(const Value: string);
begin
  if Value = FAccessibleName then
    Exit;
  FAccessibleName := Value;
  if not IsLive then
    Exit;
  if Value <> '' then
    ApplyAccessibleName
  else
    RecreatePeer;
end;

procedure TWUIControl.SetAccessibleDescription(const Value: string);
begin
  if Value = FAccessibleDescription then
    Exit;
  FAccessibleDescription := Value;
  if not IsLive then
    Exit;
  if Value <> '' then
    TAutomation_AutomationProperties.SetHelpText(Peer as IDependencyObject, TWindowsString(Value))
  else
    RecreatePeer;
end;

function TWUIControl.GetTabStop: Boolean;
begin
  Result := not FNoTabStop;
end;

procedure TWUIControl.SetTabStop(const Value: Boolean);
begin
  FNoTabStop := not Value;
  if IsLive then
    (Peer as IDependencyObject).SetValue(TUIElement.IsTabStopProperty, TPropertyValue.CreateBoolean(Value));
end;

function WUICaptionText(const ACaption: string): string;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I <= Length(ACaption) do
  begin
    // & retiré devant & (littéral) ou devant une lettre ou un chiffre (touche d'accès)
    if (ACaption[I] = '&') and (I < Length(ACaption)) and
      ((ACaption[I + 1] = '&') or ACaption[I + 1].IsLetterOrDigit) then
      Inc(I);
    Result := Result + ACaption[I];
    Inc(I);
  end;
end;

function WUICaptionAccessKey(const ACaption: string): string;
var
  I: Integer;
begin
  Result := '';
  I := 1;
  while I < Length(ACaption) do
  begin
    if ACaption[I] = '&' then
    begin
      if ACaption[I + 1] = '&' then
        Inc(I)                                 // && : & littéral
      else if ACaption[I + 1].IsLetterOrDigit then
        Exit(AnsiUpperCase(ACaption[I + 1]));
    end;
    Inc(I);
  end;
end;

procedure TWUIControl.WriteCommonContent(SB: TStringBuilder);
begin
  WriteColorResources(SB);
  WriteMotionXaml(SB);
  if (PopupMenu <> nil) and WUIMenuHasItems(PopupMenu) then
    SB.Append('<').Append(XamlTag).Append('.ContextFlyout>')
      .Append(WUIMenuFlyoutXaml(PopupMenu, XamlName))
      .Append('</').Append(XamlTag).Append('.ContextFlyout>');
end;

function TWUIControl.ColorKeysTag: string;
begin
  Result := XamlTag;
end;

function TWUIControl.LiveAutoHeight: Boolean;
begin
  Result := False;
end;

procedure TWUIControl.TextScaleChanged;
begin
end;

function TWUIControl.GrowsWithText: Boolean;
begin
  Result := CompactHeight > 0;
end;

function TWUIControl.LiveGrows: Boolean;
begin
  Result := LiveAutoHeight or (GrowsWithText and (WUITextScaleFactor > 1));
end;

procedure TWUIControl.ApplyLiveHeight(const FE: IFrameworkElement; AHeight: Single);
begin
  // Hauteur de conception gardée en minimum (bouton plus haut que la ligne native),
  // sauf avec un en-tête : le modèle du TextBox reporte MinHeight sur la seule bordure
  // du champ (TemplateBinding), l'en-tête serait compté deux fois
  // (valeur locale retirée ensuite, pas mise à 0 : elle masquerait le MinHeight des styles,
  // ex. densité compacte)
  if GrowsWithText and (WUITextScaleFactor > 1) and not FHasHeader then
  begin
    FE.put_MinHeight(Max(0, AHeight));
    FTextMinHeight := True;
  end
  else if FTextMinHeight then
  begin
    (FE as IDependencyObject).ClearValue(TFrameworkElement.MinHeightProperty);
    FTextMinHeight := False;
  end;
  if LiveGrows then
    FE.Height := NaN
  else
    FE.Height := Max(0, AHeight);
end;

function TWUIControl.IsWindowTitleBar: Boolean;
begin
  Result := False;
end;

procedure TWUIControl.WindowCaptionChanged;
begin
end;

procedure TWUIControl.HintChanged;
var
  El: IFrameworkElement;
begin
  El := Element;
  if El = nil then
    Exit;
  if Hint <> '' then
    TToolTipService.SetToolTip(El as IDependencyObject, WUIBoxString(GetShortHint(Hint)))
  else
    TToolTipService.SetToolTip(El as IDependencyObject, nil);
end;

procedure TWUIControl.WriteXamlAttributes(SB: TStringBuilder);
begin
end;

procedure TWUIControl.WriteXamlContent(SB: TStringBuilder);
begin
end;

procedure TWUIControl.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
begin
  if Self_ <> nil then
    FPeer := Self_
  else
    FPeer := Scope.FindName(TWindowsString(XamlName()));
  if FPeer = nil then
    Exit;   // élément absent du XAML : rien à lier
  PeerCreated;
  // mouvement : transitions, élévation, valeurs posées avant l'affichage
  ApplyMotionState;
  // glisser-déposer natif (OnDropFiles / OnDropText, DragText)
  ApplyDataTransfer;
  // OnKeyDown affecté avant l'affichage (contrôles qui le publient)
  if Assigned(OnKeyDown) then
    HookKeyDown;
  // OnEnter / OnExit (affectés même après l'affichage)
  HookFocus;
  // liaison même si le menu est encore vide : des éléments ajoutés par code
  // feront apparaître le menu contextuel
  if PopupMenu <> nil then
  begin
    FMenuBinding := TWUIMenuBinding.Create(PopupMenu, Scope, XamlName);
    // éléments ajoutés / supprimés par code : nouveau menu contextuel natif
    // (aucun si le menu n'a plus d'élément visible)
    FMenuBinding.OnReplace :=
      procedure(const ANewRoot: IInspectable)
      begin
        if FPeer = nil then
          Exit;
        if WUIMenuHasItems(PopupMenu) then
          (FPeer as Winapi.Microsoft.CommonTypes.IUIElement).put_ContextFlyout(
            ANewRoot as Primitives_IFlyoutBase)
        else
          (FPeer as Winapi.Microsoft.CommonTypes.IUIElement).put_ContextFlyout(nil);
      end;
  end;
  // TWUIContextMenu : prioritaire sur PopupMenu (posé en dernier)
  if FContextMenu <> nil then
    FContextMenu.Attach(Self, FPeer);
end;

procedure TWUIControl.SavePeerState;
begin
end;

// PreviewKeyDown (tunnel) : vu avant que le contrôle ne consomme la touche (Entrée
// dans un TextBox, Suppr dans une ListView)
procedure TWUIControl.HookKeyDown;
var
  A: IWUIAlive;
begin
  A := Alive;
  (FPeer as IUIElement).add_PreviewKeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    var
      Key: Word;
      Shift: TShiftState;
    begin
      if not A.IsAlive or not Assigned(OnKeyDown) then
        Exit;
      Key := Ord(E.Key);
      Shift := [];
      if GetKeyState(VK_SHIFT) < 0 then
        Include(Shift, ssShift);
      if GetKeyState(VK_CONTROL) < 0 then
        Include(Shift, ssCtrl);
      if GetKeyState(VK_MENU) < 0 then
        Include(Shift, ssAlt);
      OnKeyDown(Self, Key, Shift);
      if Key = 0 then
        E.Handled := True;
    end));
end;

// GotFocus / LostFocus natifs (routés : ceux des éléments contenus remontent) ramenés
// à une entrée et une sortie du contrôle, comme les OnEnter / OnExit de la VCL
procedure TWUIControl.HookFocus;
begin
  if not Supports(FPeer, IUIElement) then
    Exit;
  FFocusInside := False;
  FGotFocusToken := (FPeer as IUIElement).add_GotFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      FlushPendingExits;
      if FFocusInside then
        Exit;
      FFocusInside := True;
      if Assigned(OnEnter) then
        OnEnter(Self);
    end, Alive));
  FLostFocusToken := (FPeer as IUIElement).add_LostFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      // focus passé à un élément contenu
      if not FFocusInside or HasFocusWithin then
        Exit;
      // passé dans une fenêtre surgissante (liste, calendrier, dialogue) : la sortie
      // attend, réglée au prochain GotFocus (retour au contrôle : pas d'OnExit)
      if FocusInPopup then
      begin
        if GPendingExits = nil then
          GPendingExits := TList<TWUIControl>.Create;
        if not GPendingExits.Contains(Self) then
          GPendingExits.Add(Self);
      end
      else
        FocusExited;
    end, Alive));
end;

procedure TWUIControl.FocusExited;
begin
  if GPendingExits <> nil then
    GPendingExits.Remove(Self);
  if not FFocusInside then
    Exit;
  FFocusInside := False;
  if Assigned(OnExit) then
    OnExit(Self);
end;

// Sorties en attente (focus parti dans une fenêtre surgissante) réglées quand le
// focus arrive quelque part : revenu dans le contrôle, rien ; ailleurs, OnExit
procedure FlushPendingExits;
begin
  if GPendingExits = nil then
    Exit;
  for var I := GPendingExits.Count - 1 downto 0 do
    if I < GPendingExits.Count then
    begin
      var C := GPendingExits[I];
      if C.HasFocusWithin then
        GPendingExits.Delete(I)
      else if not C.FocusInPopup then
        C.FocusExited;
    end;
end;

// Focus dans une fenêtre surgissante ouverte (Popup : liste déroulante, menu volant,
// calendrier, ContentDialog…)
function TWUIControl.FocusInPopup: Boolean;
var
  El: IUIElement;
  D: IDependencyObject;
begin
  Result := False;
  if not Supports(FPeer, IUIElement, El) or (El.XamlRoot = nil) then
    Exit;
  try
    var Popups := TVisualTreeHelper.GetOpenPopupsForXamlRoot(El.XamlRoot);
    if (Popups = nil) or (Popups.Size = 0) then
      Exit;
    // popups qui contiennent le contrôle lui-même (ContentDialog, Flyout) : le focus
    // passé à un autre contrôle de la même popup est une sortie ordinaire
    var Propres: TArray<Boolean>;
    SetLength(Propres, Popups.Size);
    D := El as IDependencyObject;
    while D <> nil do
    begin
      for var I := 0 to Integer(Popups.Size) - 1 do
        if WUISameObject(D, Popups.GetAt(I).Child) then
          Propres[I] := True;
      D := TVisualTreeHelper.GetParent(D);
    end;
    D := TInput_FocusManager.GetFocusedElement(El.XamlRoot) as IDependencyObject;
    while D <> nil do
    begin
      for var I := 0 to Integer(Popups.Size) - 1 do
        if not Propres[I] and WUISameObject(D, Popups.GetAt(I).Child) then
          Exit(True);
      D := TVisualTreeHelper.GetParent(D);
    end;
  except
    // élément détruit pendant la fermeture
  end;
end;

// Élément qui a le focus : le contrôle WinUI ou l'un de ses descendants
function TWUIControl.HasFocusWithin: Boolean;
var
  El: IUIElement;
  D: IDependencyObject;
begin
  Result := False;
  if not Supports(FPeer, IUIElement, El) or (El.XamlRoot = nil) then
    Exit;
  try
    D := TInput_FocusManager.GetFocusedElement(El.XamlRoot) as IDependencyObject;
    while D <> nil do
    begin
      if WUISameObject(D, FPeer) then
        Exit(True);
      D := TVisualTreeHelper.GetParent(D);
    end;
  except
    // élément détruit pendant la fermeture
  end;
end;

procedure TWUIControl.SetFocus;
var
  El: IUIElement;
begin
  if Supports(FPeer, IUIElement, El) then
    El.Focus(FocusState.Programmatic);
end;

procedure TWUIControl.SetContextMenu(const Value: TWUICustomContextFlyout);
begin
  if FContextMenu = Value then
    Exit;
  if FContextMenu <> nil then
  begin
    if IsLive then
    begin
      FContextMenu.Detach(FPeer);
      (FPeer as Winapi.Microsoft.CommonTypes.IUIElement).put_ContextFlyout(nil);
    end;
    FContextMenu.RemoveFreeNotification(Self);
  end;
  FContextMenu := Value;
  if FContextMenu <> nil then
  begin
    FContextMenu.FreeNotification(Self);
    if IsLive then
      FContextMenu.Attach(Self, FPeer);
  end;
end;

procedure TWUIControl.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FContextMenu) then
    FContextMenu := nil;
end;

procedure TWUIControl.DetachPeer;
begin
  if GPendingExits <> nil then
    GPendingExits.Remove(Self);
  FFocusInside := False;
  // Gestionnaires de focus retirés : un contrôle natif gardé en vie après le composant
  // (contenu d'un ScrollView, voir KeepScrollViewAlive) ou abandonné à la fin de
  // l'application les garderait, avec leur méthode anonyme
  if FPeer <> nil then
    try
      if FGotFocusToken.Value <> 0 then
        (FPeer as IUIElement).remove_GotFocus(FGotFocusToken);
      if FLostFocusToken.Value <> 0 then
        (FPeer as IUIElement).remove_LostFocus(FLostFocusToken);
    except
      // contrôle natif déjà détruit : le témoin de vie suffit
    end;
  FGotFocusToken.Value := 0;
  FLostFocusToken.Value := 0;
  FreeAndNil(FMenuBinding);
  if (FContextMenu <> nil) and (FPeer <> nil) then
    FContextMenu.Detach(FPeer);
  if FPeer <> nil then
    try
      SavePeerState;
    except
      // peer déjà détruit : on garde les dernières valeurs connues
    end;
  FPeer := nil;
  // Storyboard d'entrée : il retient l'ancien contrôle WinUI
  FEntranceAnim := nil;
  // nouveau contrôle WinUI à venir : rien n'y est encore posé
  FApplied := Default(TWUIPeerApplied);
end;

procedure TWUIControl.PeerCreated;
begin
end;

{ LiveBindings : mêmes notifications que les contrôles VCL (TEdit, TCheckBox…) }

function TWUIControl.CanObserveValue(const ID: Integer): Boolean;
begin
  Result := (ID = TObserverMapping.EditLinkID) or (ID = TObserverMapping.ControlValueID);
end;

procedure TWUIControl.ObserverValueChanged(Commit: Boolean);
begin
  if Observers.IsObserving(TObserverMapping.EditLinkID) then
  begin
    if TLinkObservers.EditLinkEdit(Observers) then
    begin
      TLinkObservers.EditLinkModified(Observers);
      if Commit then
        TLinkObservers.EditLinkUpdate(Observers);
    end
    else
      // source en lecture seule : la valeur liée est rétablie
      TLinkObservers.EditLinkReset(Observers);
  end;
  if Observers.IsObserving(TObserverMapping.ControlValueID) then
  begin
    TLinkObservers.ControlValueModified(Observers);
    if Commit then
      TLinkObservers.ControlValueUpdate(Observers);
  end;
end;

procedure TWUIControl.ObserverValueCommit;
begin
  if Observers.IsObserving(TObserverMapping.EditLinkID) then
    TLinkObservers.EditLinkUpdate(Observers);
  if Observers.IsObserving(TObserverMapping.ControlValueID) then
    TLinkObservers.ControlValueUpdate(Observers);
end;

procedure TWUIControl.CaptionChanged;
begin
end;

procedure TWUIControl.VisibleChangedLive;
begin
  if UsesVisibility then
    if Visible then
      (FPeer as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
    else
      (FPeer as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
end;

procedure TWUIControl.CMEnabledChanged(var Message: TMessage);
begin
  if IsLive then
  begin
    if IsXamlControl then
      (FPeer as IControl).IsEnabled := Enabled;
  end
  else
    inherited;
end;

procedure TWUIControl.CMVisibleChanged(var Message: TMessage);
begin
  if IsLive then
  begin
    VisibleChangedLive;
    RequestLayout;
    // entrée animée : rejouée chaque fois que le contrôle apparaît (page affichée…)
    if Visible then
      PlayEntrances;
  end
  else
    inherited;
end;

procedure TWUIControl.CMTextChanged(var Message: TMessage);
begin
  if IsLive then
    CaptionChanged
  else
  begin
    inherited;
    Invalidate;
  end;
end;

procedure TWUIControl.SetBounds(ALeft, ATop, AWidth, AHeight: Integer);
begin
  inherited;
  if IsLive then
  begin
    CaptureDesign;
    RequestLayout;
  end;
end;

procedure TWUIControl.SetParent(AParent: TWinControl);
var
  P: TWinControl;
  H: IWUIHost;
begin
  // Au designer : un contrôle WinUI for Delphi n'est affiché que dans une fiche WinUI
  // ou dans un TWUIHost ; posé ailleurs (fiche VCL), il serait invisible. Une chaîne qui
  // s'arrête sur un contrôle WinUI pas encore placé (sous-contrôle créé dans le constructeur
  // d'un composé, ex. une grille interne) : c'est le SetParent de celui-ci qui vérifie.
  if (AParent <> nil) and (csDesigning in ComponentState) and not (csLoading in ComponentState) then
  begin
    P := AParent;
    while (P <> nil) and not Supports(P, IWUIHost, H) do
      if (P.Parent = nil) and (P is TWUIControl) then
        Break
      else
        P := P.Parent;
    if P = nil then
      raise Exception.CreateFmt(XT(sNeedWinUIParent), [ClassName]);
  end;
  if (AParent <> Parent) and IsLive then
    RemoveLivePeer;
  var Dropped := (Parent = nil) and (AParent <> nil) and (csDesigning in ComponentState) and
    not (csLoading in ComponentState);
  inherited;
  // déposé au designer dans une zone compacte : hauteur native d'une ligne compacte
  if Dropped and (CompactHeight > 0) and (Height = Sc(32)) and IsCompact then
    Height := Sc(CompactHeight);
  if (AParent <> nil) and not (csLoading in ComponentState) and
    not (csDesigning in ComponentState) then
    CreateLivePeer;
end;

// Contrôle créé (ou reparenté) par code alors que la fenêtre est affichée ; AIndex :
// place dans les enfants du parent (RecreatePeer), sinon ajouté à la fin
procedure TWUIControl.CreateLivePeer(AIndex: Integer);
var
  H: IWUIHost;
  ParentPanel: IPanel;
  SB: TStringBuilder;
begin
  if IsLive then
    Exit;
  H := Host;
  if (H = nil) or not H.WUIIsLive then
    Exit;
  ParentPanel := H.WUIChildHost(Parent);
  if ParentPanel = nil then
    Exit;
  CaptureDesign;
  SB := TStringBuilder.Create;
  try
    BuildXaml(SB, True);
    var Loaded := WUILoadXaml(SB.ToString());
    var Children := ParentPanel.Children as IVector_1__IUIElement;
    if (AIndex >= 0) and (Cardinal(AIndex) <= Children.Size) then
      Children.InsertAt(AIndex, Loaded as IUIElement)
    else
      Children.Append(Loaded as IUIElement);
    AttachPeer(Loaded as IFrameworkElement, Loaded);
  finally
    SB.Free;
  end;
  H.WUIRequestLayout;
end;

// À l'exécution, l'affichage est celui de WinUI : dans une fiche VCL (TWUIHost),
// la fenêtre VCL du contrôle est une fenêtre « message-only », jamais visible.
procedure TWUIControl.CreateParams(var Params: TCreateParams);
begin
  inherited;
  if not (csDesigning in ComponentState) then
    Params.WndParent := HWND_MESSAGE;
end;

// Le nouvel élément reprend la place de l'ancien (ordre d'affichage, Z-order)
procedure TWUIControl.RecreatePeer;
begin
  if not IsLive then
    Exit;
  CreateLivePeer(RemoveLivePeer);   // DetachPeer recopie l'état (SavePeerState)
end;

// Renvoie la place qu'occupait l'élément dans son parent (-1 : introuvable)
function TWUIControl.RemoveLivePeer: Integer;
var
  H: IWUIHost;
  ParentPanel: IPanel;
  Idx: Cardinal;
begin
  Result := -1;
  if not IsLive then
    Exit;
  H := Host;
  if (H <> nil) and H.WUIIsLive and (Parent <> nil) then
  begin
    ParentPanel := H.WUIChildHost(Parent);
    if ParentPanel <> nil then
    begin
      var Children := ParentPanel.Children as IVector_1__IUIElement;
      if Children.IndexOf(FPeer as IUIElement, Idx) then
      begin
        Children.RemoveAt(Idx);
        Result := Idx;
      end;
    end;
  end;
  DetachPeer;
end;

{ Aperçu designer }

function TWUIControl.Sc(V: Integer): Integer;
begin
  Result := MulDiv(V, CurrentPPI, 96);
end;

// Header et PlaceholderText des contrôles natifs qui en ont un (pas d'interface
// commune : un Supports par contrôle)
procedure PeerSetHeader(const APeer: IInspectable; const S: string);
var
  B: IInspectable;
  TB: ITextBox; PB: IPasswordBox; TS: IToggleSwitch; CB: IComboBox; SL: ISlider;
  CDP: ICalendarDatePicker; NB: INumberBox; RB: IRadioButtons; DP: IDatePicker;
  TP: ITimePicker; ASB: IAutoSuggestBox; LV: IListViewBase; RE: IRichEditBox;
begin
  B := WUIBoxString(S);
  if Supports(APeer, ITextBox, TB) then TB.Header := B
  else if Supports(APeer, IPasswordBox, PB) then PB.Header := B
  else if Supports(APeer, IToggleSwitch, TS) then TS.Header := B
  else if Supports(APeer, IComboBox, CB) then CB.Header := B
  else if Supports(APeer, ISlider, SL) then SL.Header := B
  else if Supports(APeer, ICalendarDatePicker, CDP) then CDP.Header := B
  else if Supports(APeer, INumberBox, NB) then NB.Header := B
  else if Supports(APeer, IRadioButtons, RB) then RB.Header := B
  else if Supports(APeer, IDatePicker, DP) then DP.Header := B
  else if Supports(APeer, ITimePicker, TP) then TP.Header := B
  else if Supports(APeer, IAutoSuggestBox, ASB) then ASB.Header := B
  else if Supports(APeer, IListViewBase, LV) then LV.Header := B
  else if Supports(APeer, IRichEditBox, RE) then RE.put_Header(B);
end;

procedure PeerSetPlaceholder(const APeer: IInspectable; const S: string);
var
  TB: ITextBox; PB: IPasswordBox; CB: IComboBox; CDP: ICalendarDatePicker;
  NB: INumberBox; ASB: IAutoSuggestBox; RE: IRichEditBox;
begin
  if Supports(APeer, ITextBox, TB) then TB.PlaceholderText := TWindowsString(S)
  else if Supports(APeer, IPasswordBox, PB) then PB.PlaceholderText := TWindowsString(S)
  else if Supports(APeer, IComboBox, CB) then CB.PlaceholderText := TWindowsString(S)
  else if Supports(APeer, ICalendarDatePicker, CDP) then CDP.PlaceholderText := TWindowsString(S)
  else if Supports(APeer, INumberBox, NB) then NB.PlaceholderText := TWindowsString(S)
  else if Supports(APeer, IAutoSuggestBox, ASB) then ASB.PlaceholderText := TWindowsString(S)
  else if Supports(APeer, IRichEditBox, RE) then RE.put_PlaceholderText(TWindowsString(S));
end;

procedure TWUIControl.SetHeaderText(var AField: string; const Value: string; AdjustSize: Boolean);
begin
  FHasHeader := Value <> '';
  if AdjustSize then
    HeaderSizeChanged(AField, Value);
  AField := Value;
  if IsLive then
    PeerSetHeader(FPeer, Value)
  else
    Invalidate;
end;

procedure TWUIControl.SetHintText(var AField: string; const Value: string);
begin
  AField := Value;
  if IsLive then
    PeerSetPlaceholder(FPeer, Value)
  else
    Invalidate;
end;

procedure TWUIControl.HeaderSizeChanged(const AOld, ANew: string);
const
  HeaderHeight = 28;   // en-tête WinUI : texte + marge, au-dessus de la zone
begin
  if not (csDesigning in ComponentState) or (csLoading in ComponentState) or
    ((AOld = '') = (ANew = '')) then
    Exit;
  if (ANew <> '') and (Height < Sc(LineHeight + HeaderHeight div 2)) then
    Height := Height + Sc(HeaderHeight)
  else if (ANew = '') and (Abs(Height - Sc(LineHeight + HeaderHeight)) <= Sc(4)) then
    Height := Height - Sc(HeaderHeight);
end;

function TWUIControl.CompactHeight: Integer;
begin
  Result := 0;
end;

function TWUIControl.LineHeight: Integer;
begin
  if (CompactHeight > 0) and IsCompact then
    Result := CompactHeight
  else
    Result := 32;
end;

function TWUIControl.IsCompact: Boolean;
var
  P: TWinControl;
  H: IWUIHost;
begin
  P := Parent;
  while P <> nil do
  begin
    if (P is TWUIPanel) and (TWUIPanel(P).Density = wdCompact) then
      Exit(True);
    if Supports(P, IWUIHost, H) then
      Exit(H.WUIDensity = wdCompact);
    P := P.Parent;
  end;
  Result := False;
end;

const
  COMPACT_XAML = 'ms-appx:///Microsoft.UI.Xaml/DensityStyles/Compact.xaml';

procedure WUISetCompactResources(const AElement: IFrameworkElement; ACompact: Boolean);
var
  Merged: IVector_1__IResourceDictionary;
  U: IUriRuntimeClass;
begin
  if AElement = nil then
    Exit;
  Merged := AElement.Resources.MergedDictionaries;
  for var I := Integer(Merged.Size) - 1 downto 0 do
  begin
    U := Merged.GetAt(I).Source;
    if (U <> nil) and EndsText('/DensityStyles/Compact.xaml', WUIHStr(U.AbsoluteUri)) then
    begin
      if ACompact then
        Exit;   // déjà là
      Merged.RemoveAt(I);
    end;
  end;
  if ACompact then
    Merged.Append(WUILoadXaml('<ResourceDictionary ' + WUI_XMLNS +
      ' Source="' + COMPACT_XAML + '"/>') as IResourceDictionary);
end;

const
  COMPACT_FLYOUT_XAML = 'ms-appx:///Microsoft.UI.Xaml/DensityStyles/CompactDatePickerTimePickerFlyout.xaml';

var
  GCompactFlyoutRefs: Integer;

procedure WUICompactPickerFlyouts(AAdd: Boolean);
var
  Merged: IVector_1__IResourceDictionary;
  U: IUriRuntimeClass;
begin
  if AAdd then
    Inc(GCompactFlyoutRefs)
  else if GCompactFlyoutRefs > 0 then
    Dec(GCompactFlyoutRefs)
  else
    Exit;
  // seulement au premier ajout et au dernier retrait
  if (AAdd and (GCompactFlyoutRefs <> 1)) or (not AAdd and (GCompactFlyoutRefs <> 0)) then
    Exit;
  try
    // Application XAML déjà arrêtée (îlot d'une DLL détruit après la fermeture de l'hôte) :
    // Current vaut nil, l'appel suivant était une violation d'accès
    var App := Winapi.Microsoft.UI.Xaml.TApplication.Current;
    if App = nil then
      Exit;
    Merged := App.Resources.MergedDictionaries;
    if AAdd then
      Merged.Append(WUILoadXaml('<ResourceDictionary ' + WUI_XMLNS +
        ' Source="' + COMPACT_FLYOUT_XAML + '"/>') as IResourceDictionary)
    else
      for var I := Integer(Merged.Size) - 1 downto 0 do
      begin
        U := Merged.GetAt(I).Source;
        if (U <> nil) and EndsText('/CompactDatePickerTimePickerFlyout.xaml', WUIHStr(U.AbsoluteUri)) then
          Merged.RemoveAt(I);
      end;
  except
    // application WinUI arrêtée (fermeture)
  end;
end;

{ Taille du texte de Windows }

const
  SUISettings = 'Windows.UI.ViewManagement.UISettings';

type
  IWUIUISettings2 = interface(IInspectable)
    ['{BAD82401-2721-44F9-BB91-2BB228BE442F}']
    function get_TextScaleFactor: Double; safecall;
    function add_TextScaleFactorChanged(const AHandler: IUnknown): EventRegistrationToken; safecall;
    procedure remove_TextScaleFactorChanged(AToken: EventRegistrationToken); safecall;
  end;

  // TypedEventHandler<UISettings, Object>
  IWUITextScaleHandler = interface(IUnknown)
    ['{2DBDBA9D-20DA-519D-9078-09F835BC5BC7}']
    procedure Invoke(const ASender: IInspectable; const AArgs: IInspectable); safecall;
  end;

  // Appelé sur un fil quelconque : relit la taille, puis refait la mise en page des
  // fenêtres sur le fil principal
  TWUITextScaleHandler = class(TInterfacedObject, IWUITextScaleHandler, IWUIAgileObject)
    procedure Invoke(const ASender: IInspectable; const AArgs: IInspectable); safecall;
  end;

var
  GUISettings: IWUIUISettings2;
  GTextScale: Double;
  GTextScaleToken: EventRegistrationToken;

procedure RelayoutHosts(AControl: TWinControl);
var
  H: IWUIHost;
begin
  if (AControl is TWUIControl) and TWUIControl(AControl).IsLive then
    TWUIControl(AControl).TextScaleChanged;
  if Supports(AControl, IWUIHost, H) and H.WUIIsLive then
    H.WUIRequestLayout;
  for var I := 0 to AControl.ControlCount - 1 do
    if AControl.Controls[I] is TWinControl then
      RelayoutHosts(TWinControl(AControl.Controls[I]));
end;

procedure TWUITextScaleHandler.Invoke(const ASender: IInspectable; const AArgs: IInspectable);
var
  S: IWUIUISettings2;
begin
  try
    if Supports(ASender, IWUIUISettings2, S) then
      GTextScale := S.get_TextScaleFactor;
  except
    Exit;
  end;
  TThread.Queue(nil,
    procedure
    begin
      for var I := 0 to Screen.FormCount - 1 do
        RelayoutHosts(Screen.Forms[I]);
    end);
end;

function WUITextScaleFactor: Double;
var
  Insp: IInspectable;
begin
  if GTextScale = 0 then
  begin
    GTextScale := 1;
    try
      if Succeeded(RoActivateInstance(TWindowsString.Create(SUISettings), Insp)) and
        Supports(Insp, IWUIUISettings2, GUISettings) then
      begin
        GTextScale := GUISettings.get_TextScaleFactor;
        GTextScaleToken := GUISettings.add_TextScaleFactorChanged(
          TWUITextScaleHandler.Create as IWUITextScaleHandler);
      end;
    except
      // UISettings absent : texte à sa taille
    end;
  end;
  Result := GTextScale;
end;

procedure WUIDensityChanged(AContainer: TWinControl);
const
  HeaderHeight = 28;
begin
  for var I := 0 to AContainer.ControlCount - 1 do
  begin
    var C := AContainer.Controls[I];
    if (C is TWUIControl) and (TWUIControl(C).CompactHeight > 0) then
    begin
      var W := TWUIControl(C);
      var NewH := W.LineHeight;
      var OldH := IfThen(NewH = 32, W.CompactHeight, 32);
      // hauteur d'une ligne, avec ou sans en-tête : celle de l'autre densité
      if W.Height = W.Sc(OldH) then
        W.Height := W.Sc(NewH)
      else if W.Height = W.Sc(OldH + HeaderHeight) then
        W.Height := W.Sc(NewH + HeaderHeight);
    end;
    if C is TWinControl then
      WUIDensityChanged(TWinControl(C));
    C.Invalidate;
  end;
end;

procedure TWUIControl.Paint;
begin
  // palette du style de la portée (les contrôles se dessinent un par un)
  WUISelectDesignStyle(WUIDesignStyleOf(Self));
  PaintBackground(Canvas);
  DesignPaint(Canvas, ClientRect);
  if csDesigning in ComponentState then
  begin
    Canvas.Pen.Style := psDot;
    Canvas.Pen.Color := clSilver;
    Canvas.Brush.Style := bsClear;
    Canvas.Rectangle(ClientRect);
    Canvas.Pen.Style := psSolid;
  end;
end;

procedure TWUIControl.PaintBackground(C: Vcl.Graphics.TCanvas);
begin
  C.Brush.Style := bsSolid;
  C.Brush.Color := DesignBackColor(Parent);
  C.FillRect(ClientRect);
end;

procedure TWUIControl.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
end;

procedure TWUIControl.PaintBox(C: Vcl.Graphics.TCanvas; R: TRect; Fill, Stroke: TColor; Radius: Integer);
begin
  C.Brush.Style := bsSolid;
  C.Brush.Color := Fill;
  C.Pen.Color := Stroke;
  C.Pen.Width := 1;
  C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, Sc(Radius * 2), Sc(Radius * 2));
end;

procedure TWUIControl.PaintText(C: Vcl.Graphics.TCanvas; R: TRect; const S: string; Color: TColor;
  Size: Integer; Bold: Boolean; Flags: Cardinal);
begin
  C.Brush.Style := bsClear;
  C.Font.Name := 'Segoe UI';
  C.Font.Height := -Sc(Size);
  C.Font.Color := Color;
  if Bold then
    C.Font.Style := [fsBold]
  else
    C.Font.Style := [];
  DrawText(C.Handle, PChar(S), Length(S), R, Flags or DT_NOPREFIX or DT_END_ELLIPSIS);
end;

procedure TWUIControl.PaintPlaceholder(C: Vcl.Graphics.TCanvas; R: TRect; const AText: string; ASize: Integer);
begin
  PaintText(C, R, AText, clFluentTextHint, ASize, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
end;

function TWUIControl.PaintHeader(C: Vcl.Graphics.TCanvas; var R: TRect; const AHeader: string): Boolean;
var
  HR: TRect;
begin
  Result := AHeader <> '';
  if not Result then
    Exit;
  HR := Rect(R.Left, R.Top, R.Right, R.Top + Sc(20));
  PaintText(C, HR, AHeader, clFluentText, 14, False, DT_LEFT or DT_TOP or DT_SINGLELINE);
  R.Top := R.Top + Sc(28);
end;

procedure TWUIControl.PaintGlyph(C: Vcl.Graphics.TCanvas; R: TRect; const Glyph: string; Color: TColor; Size: Integer);
begin
  if Glyph = '' then
    Exit;
  C.Brush.Style := bsClear;
  C.Font.Name := 'Segoe Fluent Icons';
  C.Font.Height := -Sc(Size);
  C.Font.Style := [];
  C.Font.Color := Color;
  DrawText(C.Handle, PChar(Glyph), Length(Glyph), R, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
end;

{ TWUILabel }






function WUITextColorResource(AColor: TWUITextColor): string;
const
  Names: array[TWUITextColor] of string = ('', 'TextFillColorSecondaryBrush',
    'TextFillColorTertiaryBrush', 'AccentTextFillColorPrimaryBrush', 'SystemFillColorCriticalBrush',
    'SystemFillColorCautionBrush', 'SystemFillColorSuccessBrush');
begin
  Result := Names[AColor];
end;

function WUITextColorDesign(AColor: TWUITextColor): TColor;
begin
  // palette du style des aperçus (variables)
  case AColor of
    tcDefault: Result := clFluentText;
    tcSecondary: Result := clFluentTextSec;
    tcTertiary: Result := clFluentTextHint;
    tcAccent: Result := clFluentAccentDefault;
    tcCritical: Result := clFluentCritical;
    tcCaution: Result := clFluentCaution;
  else
    Result := clFluentSuccess;
  end;
  if AColor = tcAccent then
    Result := clFluentAccent;   // accent du TWUIStyleBook de la fiche
end;






{ TWUIButton }










// définies avec la table des symboles (plus bas)
procedure ResolveIcon(const AIcon: string; out SymbolName: string; out Glyph: Integer); forward;












{ TWUIEdit }



















{ TWUIMemo }




{ TWUIPasswordEdit }












{ TWUICustomToggle }








{ TWUICheckBox }










{ TWUIRadioButton }







{ TWUIToggleSwitch }











{ TWUICustomList }

















{ TWUIComboBox }














{ TWUIListBox }






{ TWUICustomRange }








{ TWUISlider }








{ TWUIProgressBar }






{ TWUIProgressRing }








{ TWUIDatePicker }




























{ TWUINumberBox }
























{ TWUIHyperlink }








{ Cycle de vie des enfants directs d'un hôte }

procedure WUICaptureChildren(AParent: TWinControl);
begin
  for var I := 0 to AParent.ControlCount - 1 do
    if AParent.Controls[I] is TWUIControl then
      TWUIControl(AParent.Controls[I]).CaptureDesign;
end;

procedure WUIAttachChildren(AParent: TWinControl; const AScope: IFrameworkElement);
begin
  for var I := 0 to AParent.ControlCount - 1 do
    if AParent.Controls[I] is TWUIControl then
      TWUIControl(AParent.Controls[I]).AttachPeer(AScope);
end;

procedure WUIDetachChildren(AParent: TWinControl; AIgnoreErrors: Boolean);
begin
  for var I := 0 to AParent.ControlCount - 1 do
  begin
    if not (AParent.Controls[I] is TWUIControl) then
      Continue;
    if not AIgnoreErrors then
      TWUIControl(AParent.Controls[I]).DetachPeer
    else
      try
        TWUIControl(AParent.Controls[I]).DetachPeer;
      except
        // contrôle WinUI déjà détruit : les suivants sont détachés quand même
      end;
  end;
end;

procedure WUISetHostCompactFlyouts(var AActive: Boolean; AOn: Boolean);
begin
  if AOn <> AActive then
  begin
    AActive := AOn;
    WUICompactPickerFlyouts(AOn);
  end;
end;

{ TWUICustomContainer }














{ TWUIPanel }


















{ TWUIInfoBar }












{ Symboles WinUI (enum Microsoft.UI.Xaml.Controls.Symbol = code de glyphe Segoe) }

const
  WUISymbolTable =
    'Previous=E100 Next=E101 Play=E102 Pause=E103 Edit=E104 Save=E105 Clear=E106 Delete=E107 ' +
    'Remove=E108 Add=E109 Cancel=E10A Accept=E10B More=E10C Redo=E10D Undo=E10E Home=E10F Up=E110 ' +
    'Forward=E111 Back=E112 Favorite=E113 Camera=E114 Setting=E115 Video=E116 Sync=E117 Download=E118 ' +
    'Mail=E119 Find=E11A Help=E11B Upload=E11C Emoji=E11D TwoPage=E11E LeaveChat=E11F MailForward=E120 ' +
    'Clock=E121 Send=E122 Crop=E123 RotateCamera=E124 People=E125 OpenPane=E126 ClosePane=E127 ' +
    'World=E128 Flag=E129 PreviewLink=E12A Globe=E12B Trim=E12C AttachCamera=E12D ZoomIn=E12E ' +
    'Bookmarks=E12F Document=E130 ProtectedDocument=E131 Page=E132 Bullets=E133 Comment=E134 ' +
    'MailFilled=E135 ContactInfo=E136 HangUp=E137 ViewAll=E138 MapPin=E139 Phone=E13A VideoChat=E13B ' +
    'Switch=E13C Contact=E13D Rename=E13E Pin=E141 MusicInfo=E142 Go=E143 Keyboard=E144 DockLeft=E145 ' +
    'DockRight=E146 DockBottom=E147 Remote=E148 Refresh=E149 Rotate=E14A Shuffle=E14B List=E14C ' +
    'Shop=E14D SelectAll=E14E Orientation=E14F Import=E150 ImportAll=E151 BrowsePhotos=E155 WebCam=E156 ' +
    'Pictures=E158 SaveLocal=E159 Caption=E15A Stop=E15B ShowResults=E15C Volume=E15D Repair=E15E ' +
    'Page2=E160 CalendarDay=E161 CalendarWeek=E162 Calendar=E163 Character=E164 MailReplyAll=E165 ' +
    'Read=E166 Link=E167 Account=E168 ShowBcc=E169 HideBcc=E16A Cut=E16B Attach=E16C Paste=E16D ' +
    'Filter=E16E Copy=E16F Emoji2=E170 Important=E171 MailReply=E172 SlideShow=E173 Sort=E174 ' +
    'Manage=E178 AllApps=E179 DisconnectDrive=E17A MapDrive=E17B NewWindow=E17C OpenWith=E17D ' +
    'ContactPresence=E181 Priority=E182 GoToToday=E184 Font=E185 FontColor=E186 Contact2=E187 ' +
    'Folder=E188 Audio=E189 Placeholder=E18A View=E18B SetLockScreen=E18C SetTile=E18D ' +
    'ClosedCaption=E190 StopSlideShow=E191 Permissions=E192 Highlight=E193 DisableUpdates=E194 ' +
    'UnFavorite=E195 UnPin=E196 OpenLocal=E197 Mute=E198 Italic=E199 Underline=E19A Bold=E19B ' +
    'MoveToFolder=E19C LikeDislike=E19D Dislike=E19E Like=E19F AlignRight=E1A0 AlignCenter=E1A1 ' +
    'AlignLeft=E1A2 Zoom=E1A3 ZoomOut=E1A4 OpenFile=E1A5 OtherUser=E1A6 Admin=E1A7 Street=E1C3 ' +
    'Map=E1C4 ClearSelection=E1C5 FontDecrease=E1C6 FontIncrease=E1C7 FontSize=E1C8 CellPhone=E1C9 ' +
    'ReShare=E1CA Tag=E1CB RepeatOne=E1CC RepeatAll=E1CD OutlineStar=E1CE SolidStar=E1CF ' +
    'Calculator=E1D0 Directions=E1D1 Target=E1D2 PhoneBook=E1D4 Memo=E1D5 Microphone=E1D6 ' +
    'PostUpdate=E1D7 BackToWindow=E1D8 FullScreen=E1D9 NewFolder=E1DA CalendarReply=E1DB ' +
    'UnSyncFolder=E1DD ReportHacked=E1DE SyncFolder=E1DF BlockContact=E1E0 SwitchApps=E1E1 ' +
    'AddFriend=E1E2 TouchPointer=E1E3 GoToStart=E1E4 ZeroBars=E1E5 OneBar=E1E6 TwoBars=E1E7 ' +
    'ThreeBars=E1E8 FourBars=E1E9 Scan=E294 Preview=E295 GlobalNavigationButton=E700 Share=E72D ' +
    'Print=E749 XboxOneConsole=E990 ' +
    // mots réservés en Delphi (&Library, &Message dans l'énumération Symbol)
    'Library=E1D3 Message=E15F';
  // Glyphes Segoe Fluent nommés qui ne sont PAS dans l'énumération Symbol : résolus
  // en glyphe seul (FontIcon / FontIconSource), car <SymbolIcon Symbol="Lock"/>
  // lèverait une XamlParseException
  WUIGlyphOnlyTable =
    'Lock=E72E Unlock=E785 ChevronLeft=E76B ChevronRight=E76C Info=E946 Warning=E7BA ' +
    'Error=E783 Completed=E930';

var
  GSymbols: TStringList;
  GGlyphOnly: TStringList;

function LoadIconTable(const ATable: string): TStringList;
begin
  Result := TStringList.Create;
  Result.Delimiter := ' ';
  Result.StrictDelimiter := True;
  Result.DelimitedText := ATable;
  Result.CaseSensitive := False;
end;

function Symbols: TStringList;
begin
  if GSymbols = nil then
    GSymbols := LoadIconTable(WUISymbolTable);
  Result := GSymbols;
end;

function GlyphOnlySymbols: TStringList;
begin
  if GGlyphOnly = nil then
    GGlyphOnly := LoadIconTable(WUIGlyphOnlyTable);
  Result := GGlyphOnly;
end;

// Symboles WinUI puis glyphes nommés (tous utilisables comme icône)
function WUISymbolNames: TArray<string>;
var
  N: Integer;
begin
  N := Symbols.Count;
  SetLength(Result, N + GlyphOnlySymbols.Count);
  for var I := 0 to N - 1 do
    Result[I] := Symbols.Names[I];
  for var I := 0 to GlyphOnlySymbols.Count - 1 do
    Result[N + I] := GlyphOnlySymbols.Names[I];
end;

function WUIIconGlyph(const AIcon: string): Integer;
var
  Sym: string;
begin
  ResolveIcon(AIcon, Sym, Result);
end;

// Nom canonique d'une icône nommée (symbole WinUI ou glyphe seul), '' pour un code hexa
function WUIIconName(const AIcon: string): string;
var
  I: Integer;
begin
  Result := '';
  if AIcon = '' then
    Exit;
  I := Symbols.IndexOfName(AIcon);
  if I >= 0 then
    Exit(Symbols.Names[I]);
  I := GlyphOnlySymbols.IndexOfName(AIcon);
  if I >= 0 then
    Result := GlyphOnlySymbols.Names[I];
end;

// Point de code utilisable dans un attribut XAML (&#x…;) : caractère XML autorisé,
// hors caractères de contrôle, substituts (D800-DFFF) et non-caractères FFFE/FFFF
function IsValidGlyphCode(Code: Integer): Boolean;
begin
  Result := ((Code >= $20) and (Code <= $D7FF)) or ((Code >= $E000) and (Code <= $FFFD)) or
    ((Code >= $10000) and (Code <= $10FFFF));
end;

// Code hexa d'une icône, 0 si ce n'en est pas un : « &#xE713; » (1 à 6 chiffres),
// ou nu sur 4 ou 5 chiffres (« E713 »). Nu et sans chiffre décimal, il doit être
// d'une seule casse : « Fade », « Bead » (noms inconnus) ne sont pas des codes
function ParseGlyphCode(const AIcon: string): Integer;
var
  S: string;
  HasDigit: Boolean;
begin
  Result := 0;
  S := AIcon;
  if S.StartsWith('&#x', True) then
  begin
    S := S.Substring(3);
    if S.EndsWith(';') then
      S := S.Substring(0, S.Length - 1);
    if (S.Length < 1) or (S.Length > 6) then
      Exit;
  end
  else if (S.Length < 4) or (S.Length > 5) then
    Exit;
  HasDigit := False;
  for var Ch in S do
    if CharInSet(Ch, ['0'..'9']) then
      HasDigit := True
    else if not CharInSet(Ch, ['A'..'F', 'a'..'f']) then
      Exit;
  if not HasDigit and not AIcon.StartsWith('&#x', True) and
    (S <> S.ToUpper) and (S <> S.ToLower) then
    Exit;
  Result := StrToInt('$' + S);
  if not IsValidGlyphCode(Result) then
    Result := 0;
end;

// Icon = symbole WinUI connu -> (Nom, code) ; glyphe nommé hors énumération Symbol
// ou code hexa valide -> ('', code) : les appelants produisent alors un FontIcon
procedure ResolveIcon(const AIcon: string; out SymbolName: string; out Glyph: Integer);
var
  I: Integer;
begin
  SymbolName := '';
  Glyph := 0;
  if AIcon = '' then
    Exit;
  I := Symbols.IndexOfName(AIcon);
  if I >= 0 then
  begin
    SymbolName := Symbols.Names[I];
    Glyph := StrToInt('$' + Symbols.ValueFromIndex[I]);
    Exit;
  end;
  I := GlyphOnlySymbols.IndexOfName(AIcon);
  if I >= 0 then
    Glyph := StrToInt('$' + GlyphOnlySymbols.ValueFromIndex[I])
  else
    Glyph := ParseGlyphCode(AIcon);
end;

procedure WUIResolveIcon(const AIcon: string; out SymbolName: string; out Glyph: Integer);
begin
  ResolveIcon(AIcon, SymbolName, Glyph);
end;

{ Densité compacte : hauteur native d'une ligne (TextControlThemeMinHeight,
  ComboBoxMinHeight de DensityStyles/Compact.xaml) }






initialization
  // TWUINavigationView (WinUI.Navigation), TWUIPageControl et TWUITabSheet
  // (WinUI.Tabs) sont enregistrés par leur unité

finalization
  if GUISettings <> nil then
    try
      if GTextScaleToken.Value <> 0 then
        GUISettings.remove_TextScaleFactorChanged(GTextScaleToken);
    except
    end;
  Pointer(GUISettings) := nil; // abandonné : l'apartement WinRT est peut-être déjà fermé
  FreeAndNil(GSymbols);
  FreeAndNil(GGlyphOnly);
  FreeAndNil(GPendingExits);
  FreeAndNil(GPaletteCache);

end.
