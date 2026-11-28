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

unit WinUI.Controls;

{
  Principe
  --------
  Chaque contrôle est un TCustomControl VCL : le designer RAD Studio le place,
  le dessine (aperçu Fluent), l'enregistre dans le DFM et génère les
  gestionnaires d'événements comme pour la VCL.

  À l'exécution, la fiche VCL n'est jamais affichée (aucun handle Windows n'est
  créé) : TWinUIForm génère le XAML équivalent, le charge dans une fenêtre
  WinUI 3, puis chaque contrôle se lie à son "peer" WinUI (FindName) pour
  router propriétés et événements.
}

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
  WinUI.DataTransfer;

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
    FFocusInside: Boolean;   // focus dans le contrôle (lui ou un descendant) : OnEnter fait
    FGotFocusToken, FLostFocusToken: EventRegistrationToken;   // HookFocus, retirés par DetachPeer
    FStyleKey: string;
    FBackground: TColor;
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
  TWUITextStyle = (tsBody, tsBodyStrong, tsCaption, tsSubtitle, tsTitle, tsTitleLarge, tsDisplay);
  /// Couleur de texte ou d'icône : pinceaux de thème WinUI (suivent le thème clair /
  /// sombre). tcDefault : couleur du texte par défaut
  TWUITextColor = (tcDefault, tcSecondary, tcTertiary, tcAccent, tcCritical, tcCaution, tcSuccess);

  TWUILabel = class(TWUIControl)
  private
    FTextStyle: TWUITextStyle;
    FTextColor: TWUITextColor;
    FWordWrap: Boolean;
    FAlignment: TAlignment;
    procedure SetTextStyle(const Value: TWUITextStyle);
    procedure SetTextColor(const Value: TWUITextColor);
    procedure SetWordWrap(const Value: Boolean);
    procedure SetAlignment(const Value: TAlignment);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    function IsXamlControl: Boolean; override;
    procedure CaptionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Couleur du texte (clDefault : celle du thème ; remplace TextColor)
    property Foreground;
    property Alignment: TAlignment read FAlignment write SetAlignment default taLeftJustify;
    property Caption;
    property TextStyle: TWUITextStyle read FTextStyle write SetTextStyle default tsBody;
    /// Couleur du texte (pinceau de thème : secondaire, accent…)
    property TextColor: TWUITextColor read FTextColor write SetTextColor default tcDefault;
    property WordWrap: Boolean read FWordWrap write SetWordWrap default False;
  end;

  // ---------------------------------------------------------------- Button

  /// Icône animée native d'un bouton (Microsoft.UI.Xaml.Controls.AnimatedVisuals)
  TWUIAnimatedVisual = (avNone, avAccept, avBack, avChevronDownSmall, avChevronRightDownSmall,
    avChevronUpDownSmall, avFind, avGlobalNavigationButton, avSettings);

  TWUIButton = class(TWUIControl)
  private
    FAccent: Boolean;
    FAnimatedIcon: TWUIAnimatedVisual;
    FGlyph: string;
    FModalResult: TModalResult;
    FDefault: Boolean;
    FCancel: Boolean;
    FSubtle: Boolean;
    FGlyphSize: Integer;
    procedure SetAccent(const Value: Boolean);
    procedure SetSubtle(const Value: Boolean);
    procedure SetGlyphSize(const Value: Integer);
  protected
    function XamlTag: string; override;
    function ColorKeysTag: string; override;
    function ExtraResourcesXaml: string; override;
    procedure SetAnimatedIcon(const Value: TWUIAnimatedVisual);
    procedure SetGlyph(const Value: string);
    /// Contenu icône (AnimatedIcon ou Glyph) + texte, plutôt que le seul texte
    function HasIcon: Boolean;
    function ContentXaml(Standalone: Boolean): string;
    /// AutomationProperties.Name du contenu icône (repli si Caption et Hint sont vides)
    function AccessibleName: string;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure CaptionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure Click; override;
    procedure HintChanged; override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs.
    /// Bouton Accent : posés sur les clés AccentButtonBackground… de son style
    property Background;
    property BorderColor;
    property Foreground;
    /// Style "AccentButtonStyle" (bouton principal coloré)
    property Accent: Boolean read FAccent write SetAccent default False;
    /// Bouton discret (comme ceux d'une barre de titre) : fond et bordure transparents,
    /// remplissage léger Fluent (SubtleFillColor…) au survol et à l'appui, selon le
    /// thème. Background / BorderColor restent prioritaires ; sans effet si Accent
    property Subtle: Boolean read FSubtle write SetSubtle default False;
    /// Icône animée à gauche du texte (AnimatedIcon), animée par le bouton au
    /// survol et au clic ; Caption vide : icône seule
    property AnimatedIcon: TWUIAnimatedVisual read FAnimatedIcon write SetAnimatedIcon default avNone;
    /// Icône fixe à gauche du texte (symbole WinUI ou code hexa), si AnimatedIcon
    /// est avNone ; Caption vide : icône seule (nom accessible : Hint, sinon le nom
    /// de l'icône, sinon Name). Modifiable à l'exécution : contenu remplacé sur place
    property Glyph: string read FGlyph write SetGlyph;
    /// Taille de l'icône (FontSize du FontIcon, ou taille de l'AnimatedIcon), en px effectifs.
    /// Icône seule au-delà de 16 : Padding 0 (contenu centré), pour tenir dans 32 de haut
    property GlyphSize: Integer read FGlyphSize write SetGlyphSize default 16;
    /// Comme TButton.ModalResult : ferme la fiche ouverte par ShowModal
    property ModalResult: TModalResult read FModalResult write FModalResult default mrNone;
    /// Comme TButton : Entrée (Default) ou Échap (Cancel) déclenche le bouton
    property Default: Boolean read FDefault write FDefault default False;
    property Cancel: Boolean read FCancel write FCancel default False;
    /// Action liée (TActionList) : Caption, Enabled, Hint, Visible, OnExecute
    property Action;
    property Caption;
    property OnClick;
  end;

  // ---------------------------------------------------------------- Edit
  /// TextBox.TextChanging : IsContentChanging = le texte lui-même change (False : seule
  /// sa présentation change, ex. composition IME)
  TWUITextChangingEvent = procedure(Sender: TObject; IsContentChanging: Boolean) of object;

  TWUIEdit = class(TWUIControl)
  private
    FText: string;
    FTextHint: string;
    FHeader: string;
    FDescription: string;
    FReadOnly: Boolean;
    FMaxLength: Integer;
    FCharCase: TEditCharCase;
    FOnChange: TNotifyEvent;
    FOnTextChanging: TWUITextChangingEvent;
    function GetText: string;
    procedure SetText(const Value: string);
    procedure SetCharCase(const Value: TEditCharCase);
    procedure SetTextHint(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetDescription(const Value: string);
    procedure SetMaxLength(const Value: Integer);
    procedure SetReadOnly(const Value: Boolean);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
    function IsMultiLine: Boolean; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    function LiveAutoHeight: Boolean; override;
    /// Sélectionne tout le texte (TextBox.SelectAll natif) ; sans effet tant que la
    /// fenêtre n'est pas affichée
    procedure SelectAll;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Casse imposée à la frappe (TextBox.CharacterCasing natif)
    property CharCase: TEditCharCase read FCharCase write SetCharCase default ecNormal;
    property Header: string read FHeader write SetHeader;
    /// Texte d'aide sous le champ (TextBox.Description natif) : consigne, ou message
    /// de validation affiché par code
    property Description: string read FDescription write SetDescription;
    property MaxLength: Integer read FMaxLength write SetMaxLength default 0;
    property ReadOnly: Boolean read FReadOnly write SetReadOnly default False;
    property Text: string read GetText write SetText;
    property TextHint: string read FTextHint write SetTextHint;
    /// Texte changé (TextChanged natif) : asynchrone, après le changement
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Texte en train de changer (TextChanging natif) : synchrone, pendant le changement,
    /// pour une saisie comme pour un Text := par code (Text y vaut déjà le nouveau
    /// texte) ; rien si le texte ne change pas, ni tant que la fenêtre n'est pas affichée
    /// (pas encore de TextBox). Pour réagir avant l'affichage : mise en forme,
    /// validation, champ lié tenu à jour
    property OnTextChanging: TWUITextChangingEvent read FOnTextChanging write FOnTextChanging;
    /// Touche enfoncée dans le champ (PreviewKeyDown : Entrée comprise) ; Key := 0 la consomme
    property OnKeyDown;
  end;

  // ---------------------------------------------------------------- Memo
  TWUIMemo = class(TWUIEdit)
  protected
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    function IsMultiLine: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
  end;

  // ---------------------------------------------------------------- PasswordEdit
  TWUIPasswordEdit = class(TWUIControl)
  private
    FPassword: string;
    FTextHint: string;
    FHeader: string;
    FOnChange: TNotifyEvent;
    function GetPassword: string;
    procedure SetPassword(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetHeader(const Value: string);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property Header: string read FHeader write SetHeader;
    property Password: string read GetPassword write SetPassword;
    property TextHint: string read FTextHint write SetTextHint;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- CheckBox / RadioButton
  TWUICustomToggle = class(TWUIControl)
  private
    FChecked: Boolean;
    function GetChecked: Boolean;
    procedure SetChecked(const Value: Boolean);
  protected
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure CaptionChanged; override;
    /// OnClick aussi quand la case se décoche (False pour un bouton radio, comme en VCL)
    function ClickOnUncheck: Boolean; virtual;
  published
    property Caption;
    property Checked: Boolean read GetChecked write SetChecked default False;
    property OnClick;
  end;

  TWUICheckBox = class(TWUICustomToggle)
  private
    FAllowGrayed: Boolean;
    FGrayed: Boolean;
    procedure SetAllowGrayed(const Value: Boolean);
    function GetState: TCheckBoxState;
    procedure SetState(const Value: TCheckBoxState);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Case à trois états, comme TCheckBox.AllowGrayed (IsThreeState natif) : le
    /// clic passe de cochée à indéterminée puis à décochée
    property AllowGrayed: Boolean read FAllowGrayed write SetAllowGrayed default False;
    /// cbUnchecked, cbChecked ou cbGrayed (IsChecked natif nul)
    property State: TCheckBoxState read GetState write SetState default cbUnchecked;
  end;

  TWUIRadioButton = class(TWUICustomToggle)
  private
    FGroupName: string;
    procedure SetGroupName(const Value: string);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function ClickOnUncheck: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property GroupName: string read FGroupName write SetGroupName;
  end;

  // ---------------------------------------------------------------- ToggleSwitch
  TWUIToggleSwitch = class(TWUIControl)
  private
    FChecked: Boolean;
    FHeader: string;
    FOnText: string;
    FOffText: string;
    function GetChecked: Boolean;
    procedure SetChecked(const Value: Boolean);
    procedure SetHeader(const Value: string);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property Checked: Boolean read GetChecked write SetChecked default False;
    property Header: string read FHeader write SetHeader;
    property OffText: string read FOffText write FOffText;
    property OnText: string read FOnText write FOnText;
    property OnClick;
  end;

  // ---------------------------------------------------------------- ComboBox / ListBox
  TWUICustomList = class(TWUIControl)
  private
    FItems: TStrings;
    FItemIndex: Integer;
    FUpdatingPeer: Boolean;
    FPeerStrings: TArray<string>;   // textes présents dans le contrôle WinUI
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    procedure SetItems(const Value: TStrings);
    procedure ItemsChanged(Sender: TObject);
    function GetText: string;
  protected
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure SelectionChanged; virtual; abstract;
    // Accès au contrôle WinUI : Selector (ComboBox, ListView) par défaut
    function PeerItems: IInspectable; virtual;
    function PeerSelectedIndex: Integer; virtual;
    procedure SetPeerSelectedIndex(Value: Integer); virtual;
    procedure HookPeerSelection(const AProc: TProc); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Texte de l'élément sélectionné ('' si aucun)
    property Text: string read GetText;
  published
    property ItemIndex: Integer read GetItemIndex write SetItemIndex default -1;
    property Items: TStrings read FItems write SetItems;
  end;

  TWUIComboBox = class(TWUICustomList)
  private
    FHeader: string;
    FTextHint: string;
    FEditable: Boolean;
    FText: string;
    FOnChange: TNotifyEvent;
    FOnDropDown: TNotifyEvent;
    FOnCloseUp: TNotifyEvent;
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetEditable(const Value: Boolean);
    function GetText: string;
    procedure SetText(const Value: string);
    function IsTextStored: Boolean;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure SelectionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Saisie libre en plus de la liste (ComboBox.IsEditable natif)
    property Editable: Boolean read FEditable write SetEditable default False;
    property Header: string read FHeader write SetHeader;
    /// Texte affiché : saisi (Editable) ou celui de l'élément sélectionné. Écrit : le
    /// texte de la zone (Editable), sinon l'élément de ce texte est sélectionné
    property Text: string read GetText write SetText stored IsTextStored;
    property TextHint: string read FTextHint write SetTextHint;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Liste ouverte (DropDownOpened natif) : on peut encore la remplir
    property OnDropDown: TNotifyEvent read FOnDropDown write FOnDropDown;
    /// Liste refermée (DropDownClosed natif)
    property OnCloseUp: TNotifyEvent read FOnCloseUp write FOnCloseUp;
  end;

  TWUIListBox = class(TWUICustomList)
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure SelectionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property OnClick;
  end;

  // ---------------------------------------------------------------- Slider / ProgressBar
  TWUICustomRange = class(TWUIControl)
  private
    FMin: Integer;
    FMax: Integer;
    FPosition: Integer;
    function GetPosition: Integer;
    procedure SetPosition(const Value: Integer);
    procedure SetMin(const Value: Integer);
    procedure SetMax(const Value: Integer);
  protected
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure SavePeerState; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Max: Integer read FMax write SetMax default 100;
    property Min: Integer read FMin write SetMin default 0;
    property Position: Integer read GetPosition write SetPosition default 0;
  end;

  TWUISlider = class(TWUICustomRange)
  private
    FHeader: string;
    FOnChange: TNotifyEvent;
    procedure SetHeader(const Value: string);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Header: string read FHeader write SetHeader;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TWUIProgressBar = class(TWUICustomRange)
  private
    FIndeterminate: Boolean;
    procedure SetIndeterminate(const Value: Boolean);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Indeterminate: Boolean read FIndeterminate write SetIndeterminate default False;
  end;

  // ---------------------------------------------------------------- ProgressRing
  TWUIProgressRing = class(TWUIControl)
  private
    FActive: Boolean;
    FIndeterminate: Boolean;
    FPosition: Integer;
    procedure SetActive(const Value: Boolean);
    procedure SetIndeterminate(const Value: Boolean);
    procedure SetPosition(const Value: Integer);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    property Active: Boolean read FActive write SetActive default True;
    property Indeterminate: Boolean read FIndeterminate write SetIndeterminate default True;
    /// Avancement de 0 à 100 quand Indeterminate = False
    property Position: Integer read FPosition write SetPosition default 0;
  end;

  // ---------------------------------------------------------------- DatePicker
  /// Vue du calendrier à l'ouverture (mois, année, décennie)
  TWUICalendarDisplayMode = (cdmMonth, cdmYear, cdmDecade);
  /// Premier jour de la semaine (fdwDefault : celui de la langue du système)
  TWUIFirstDayOfWeek = (fdwDefault, fdwSunday, fdwMonday, fdwTuesday, fdwWednesday,
    fdwThursday, fdwFriday, fdwSaturday);

  /// Champ de date à calendrier déroulant (CalendarDatePicker)
  TWUIDatePicker = class(TWUIControl)
  private
    FDate: TDate;
    FHeader: string;
    FTextHint: string;
    FDescription: string;
    FDateFormat: string;
    FDayOfWeekFormat: string;
    FDisplayMode: TWUICalendarDisplayMode;
    FFirstDayOfWeek: TWUIFirstDayOfWeek;
    FIsGroupLabelVisible: Boolean;
    FIsOutOfScopeEnabled: Boolean;
    FIsTodayHighlighted: Boolean;
    FMinDate: TDate;
    FMaxDate: TDate;
    FOnChange: TNotifyEvent;
    FOnOpened: TNotifyEvent;
    FOnClosed: TNotifyEvent;
    function GetDate: TDate;
    procedure SetDate(const Value: TDate);
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetDescription(const Value: string);
    procedure SetDateFormat(const Value: string);
    procedure SetDayOfWeekFormat(const Value: string);
    procedure SetDisplayMode(const Value: TWUICalendarDisplayMode);
    procedure SetFirstDayOfWeek(const Value: TWUIFirstDayOfWeek);
    procedure SetIsGroupLabelVisible(const Value: Boolean);
    procedure SetIsOutOfScopeEnabled(const Value: Boolean);
    procedure SetIsTodayHighlighted(const Value: Boolean);
    procedure SetMinDate(const Value: TDate);
    procedure SetMaxDate(const Value: TDate);
    function GetIsCalendarOpen: Boolean;
    procedure SetIsCalendarOpen(const Value: Boolean);
    procedure ApplyRange;
    function IsDateStored: Boolean;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    /// True si aucune date n'est choisie (Date = 0)
    function IsEmpty: Boolean;
    /// Calendrier déroulé (lecture et écriture)
    property IsCalendarOpen: Boolean read GetIsCalendarOpen write SetIsCalendarOpen;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Date choisie (partie date seulement) ; 0 = aucune
    property Date: TDate read GetDate write SetDate stored IsDateStored;
    /// Format de la date affichée, au format WinRT (ex. « {day.integer}/{month.integer}/{year.full} ») ;
    /// vide = date courte du système
    property DateFormat: string read FDateFormat write SetDateFormat;
    /// Format des noms de jours du calendrier (ex. « {dayofweek.abbreviated(2)} »)
    property DayOfWeekFormat: string read FDayOfWeekFormat write SetDayOfWeekFormat;
    /// Texte d'aide sous le champ
    property Description: string read FDescription write SetDescription;
    property DisplayMode: TWUICalendarDisplayMode read FDisplayMode write SetDisplayMode default cdmMonth;
    property FirstDayOfWeek: TWUIFirstDayOfWeek read FFirstDayOfWeek write SetFirstDayOfWeek default fdwDefault;
    property Header: string read FHeader write SetHeader;
    /// Nom du mois (ou de l'année) en tête de chaque bloc du calendrier
    property IsGroupLabelVisible: Boolean read FIsGroupLabelVisible write SetIsGroupLabelVisible default False;
    /// Jours hors du mois affiché en grisé
    property IsOutOfScopeEnabled: Boolean read FIsOutOfScopeEnabled write SetIsOutOfScopeEnabled default True;
    property IsTodayHighlighted: Boolean read FIsTodayHighlighted write SetIsTodayHighlighted default True;
    /// Bornes du calendrier (0 = celles de Windows, 100 ans autour d'aujourd'hui)
    property MaxDate: TDate read FMaxDate write SetMaxDate;
    property MinDate: TDate read FMinDate write SetMinDate;
    property TextHint: string read FTextHint write SetTextHint;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Calendrier déroulé, puis refermé
    property OnClosed: TNotifyEvent read FOnClosed write FOnClosed;
    property OnOpened: TNotifyEvent read FOnOpened write FOnOpened;
  end;

  // ---------------------------------------------------------------- NumberBox
  TWUISpinButtons = (sbHidden, sbCompact, sbInline);

  TWUINumberBox = class(TWUIControl)
  private
    FValue: Double;
    FMin: Double;
    FMax: Double;
    FIncrement: Double;
    FHeader: string;
    FTextHint: string;
    FSpinButtons: TWUISpinButtons;
    FDecimals: Integer;
    FNativeFormatter: IInspectable;   // formateur d'origine du NumberBox (Decimals = -1)
    FOnChange: TNotifyEvent;
    procedure SetDecimals(const Value: Integer);
    procedure ApplyFormat;
    function GetValue: Double;
    procedure SetValue(const Value: Double);
    procedure SetMin(const Value: Double);
    procedure SetMax(const Value: Double);
    procedure SetIncrement(const Value: Double);
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetSpinButtons(const Value: TWUISpinButtons);
    function IsValueStored: Boolean;
    function IsMinStored: Boolean;
    function IsMaxStored: Boolean;
    function IsIncrementStored: Boolean;
    function HasRange: Boolean;
    procedure ApplyRange;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Valeur saisie (0 si le champ est vide)
    property Value: Double read GetValue write SetValue stored IsValueStored;
    /// Bornes ; Min = Max = 0 : pas de limite
    property Min: Double read FMin write SetMin stored IsMinStored;
    property Max: Double read FMax write SetMax stored IsMaxStored;
    /// Pas des boutons haut/bas et des flèches du clavier
    property Increment: Double read FIncrement write SetIncrement stored IsIncrementStored;
    property Header: string read FHeader write SetHeader;
    property TextHint: string read FTextHint write SetTextHint;
    property SpinButtons: TWUISpinButtons read FSpinButtons write SetSpinButtons default sbInline;
    /// Nombre de décimales affichées et saisies, valeur arrondie (NumberFormatter
    /// natif : DecimalFormatter + arrondi) ; 0 : entiers ; -1 : format par défaut de WinUI
    property Decimals: Integer read FDecimals write SetDecimals default -1;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  // ---------------------------------------------------------------- Hyperlink
  TWUIHyperlink = class(TWUIControl)
  private
    FURL: string;
    procedure SetURL(const Value: string);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure CaptionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    property Caption;
    /// Adresse ouverte dans le navigateur au clic (vide : seul OnClick est appelé)
    property URL: string read FURL write SetURL;
    property OnClick;
  end;

  // ---------------------------------------------------------------- Conteneurs
  // Contrôle qui héberge des contrôles enfants dans une Grid XAML "<Nom>__host"
  TWUICustomContainer = class(TWUIControl)
  private
    FChildHost: IPanel;
  protected
    /// Nom XAML du panneau qui reçoit les enfants (le contrôle lui-même s'il est un Panel)
    function HostName: string; virtual;
    /// XAML des enfants directs TWUIControl (BuildXaml de chacun), dans l'ordre de
    /// Controls, visibles ou non (un enfant caché s'écrit Visibility="Collapsed")
    procedure WriteChildControlsXaml(SB: TStringBuilder);
    /// <Grid x:Name="HostName"> contenant les enfants (WriteChildControlsXaml)
    procedure WriteChildrenXaml(SB: TStringBuilder);
    /// Appelé quand le contrôle et tous ses enfants sont liés à WinUI
    procedure ChildrenAttached; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    procedure CaptureDesign; override;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); override;
    procedure DetachPeer; override;
    /// Décalage (DIP) de la zone de contenu par rapport au coin du contrôle
    function DesignContentOffset: TPointF; virtual;
    /// Taille (DIP) de la zone de contenu au design
    function DesignClientSize: TSizeF; virtual;
    /// Taille réelle de la zone de contenu, pour une taille extérieure donnée
    function LiveClientSize(const AOuter: TSizeF): TSizeF; virtual;
    /// Fond de la zone de contenu au design (clNone : selon le parent)
    function DesignChildBackColor: TColor; virtual;
    /// Mise en page propre au conteneur (pile, cellules de grille…) : True si
    /// les enfants sont placés ici, False pour la mise en page Align / Anchors
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; virtual;
    property ChildHost: IPanel read FChildHost;
  end;

  // ---------------------------------------------------------------- Panel
  TWUIPanelStyle = (psCard, psLayer, psNone);

  TWUIPanel = class(TWUICustomContainer, IWUIStyleScope)
  private
    FPanelStyle: TWUIPanelStyle;
    FDensity: TWUIDensity;
    FAutoScroll: Boolean;
    FStyleName: string;
    procedure SetWinUIStyleName(const Value: string);
    function WUIStyleName: string;
    procedure SetPanelStyle(const Value: TWUIPanelStyle);
    procedure SetBackground(const Value: TColor);
    function GetBackground: TColor;
    procedure SetDensity(const Value: TWUIDensity);
    procedure SetAutoScroll(const Value: Boolean);
    function ContentHeight: Single;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    function IsXamlControl: Boolean; override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    function DesignClientSize: TSizeF; override;
    function LiveClientSize(const AOuter: TSizeF): TSizeF; override;
  published
    /// True : barre de défilement verticale native (ScrollViewer) quand la fenêtre est
    /// moins haute que le contenu (la zone de conception, ou plus bas que les enfants
    /// qui la dépassent). Ex. une page de TWUINavigationView
    property AutoScroll: Boolean read FAutoScroll write SetAutoScroll default False;
    /// Couleur de fond ; clDefault : celle du style (suit le thème clair / sombre) ;
    /// clNone : transparent. Champ de TWUIControl, mais setter propre : le fond est
    /// changé sur le Border affiché (sans recréer le panneau et ses enfants)
    property Background: TColor read GetBackground write SetBackground default clDefault;
    /// wdCompact : contrôles du panneau en densité compacte (wdDefault : celle de la fiche)
    property Density: TWUIDensity read FDensity write SetDensity default wdDefault;
    property PanelStyle: TWUIPanelStyle read FPanelStyle write SetPanelStyle default psCard;
    property Padding;
    /// Style du panneau et de ses contrôles (TWUIStyleManager.StyleNames), autre que celui
    /// de la fiche ou de l'application ; '' : celui du conteneur. Les aperçus du designer
    /// le prennent
    property WinUIStyleName: string read FStyleName write SetWinUIStyleName;
  end;

  // ---------------------------------------------------------------- InfoBar
  TWUIInfoSeverity = (isInformational, isSuccess, isWarning, isError);

  TWUIInfoBar = class(TWUIControl)
  private
    FTitle: string;
    FMessage: string;
    FSeverity: TWUIInfoSeverity;
    FClosable: Boolean;
    procedure SetTitle(const Value: string);
    procedure SetMessage(const Value: string);
    procedure SetSeverity(const Value: TWUIInfoSeverity);
    procedure SetClosable(const Value: Boolean);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    function UsesVisibility: Boolean; override;
    procedure VisibleChangedLive; override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Bouton de fermeture : l'InfoBar fermée par l'utilisateur passe à Visible = False
    /// (Visible := True la rouvre)
    property Closable: Boolean read FClosable write SetClosable default True;
    property Message: string read FMessage write SetMessage;
    property Severity: TWUIInfoSeverity read FSeverity write SetSeverity default isInformational;
    property Title: string read FTitle write SetTitle;
  end;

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
  WinUI.Xaml.Lang,
  WinUI.StyleManager;

var
  // contrôles dont le focus est parti dans une fenêtre surgissante : OnExit en attente
  GPendingExits: TList<TWUIControl>;

procedure FlushPendingExits; forward;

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

function BoxedBool(V: Boolean): IReference_1__Boolean;
begin
  Result := TPropertyValue.CreateBoolean(V) as IReference_1__Boolean;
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
  WriteStyleAttributes(SB, AAttrStart);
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
  // ou dans un TWUIHost ; posé ailleurs (fiche VCL), il serait invisible
  if (AParent <> nil) and (csDesigning in ComponentState) and not (csLoading in ComponentState) then
  begin
    P := AParent;
    while (P <> nil) and not Supports(P, IWUIHost, H) do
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

constructor TWUILabel.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csSetCaption];
  SetBounds(0, 0, 120, 20);
end;

function TWUILabel.XamlTag: string;
begin
  Result := 'TextBlock';
end;

function TWUILabel.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUILabel.WriteXamlAttributes(SB: TStringBuilder);
const
  Styles: array[TWUITextStyle] of string = ('BodyTextBlockStyle', 'BodyStrongTextBlockStyle',
    'CaptionTextBlockStyle', 'SubtitleTextBlockStyle', 'TitleTextBlockStyle',
    'TitleLargeTextBlockStyle', 'DisplayTextBlockStyle');
  Aligns: array[TAlignment] of string = ('Left', 'Right', 'Center');
begin
  Attr(SB, 'Text', Caption);
  Attr(SB, 'Style', '{StaticResource ' + Styles[FTextStyle] + '}');
  if FWordWrap then
    Attr(SB, 'TextWrapping', 'Wrap')
  else
    Attr(SB, 'TextWrapping', 'NoWrap');
  Attr(SB, 'TextAlignment', Aligns[FAlignment]);
  if FTextColor <> tcDefault then
    Attr(SB, 'Foreground', '{ThemeResource ' + WUITextColorResource(FTextColor) + '}');
end;

procedure TWUILabel.SetTextColor(const Value: TWUITextColor);
begin
  FTextColor := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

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

procedure TWUILabel.CaptionChanged;
begin
  (Peer as ITextBlock).Text := TWindowsString(Caption);
end;

// Libellé sans état : recréé avec son nouveau style
procedure TWUILabel.SetAlignment(const Value: TAlignment);
begin
  FAlignment := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUILabel.SetTextStyle(const Value: TWUITextStyle);
begin
  FTextStyle := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUILabel.SetWordWrap(const Value: Boolean);
begin
  FWordWrap := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUILabel.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
const
  Sizes: array[TWUITextStyle] of Integer = (14, 14, 12, 20, 28, 40, 68);
  Bolds: array[TWUITextStyle] of Boolean = (False, True, False, True, True, True, True);
  Aligns: array[TAlignment] of Cardinal = (DT_LEFT, DT_RIGHT, DT_CENTER);
var
  Flags: Cardinal;
begin
  Flags := Aligns[FAlignment] or DT_TOP;
  if FWordWrap then
    Flags := Flags or DT_WORDBREAK
  else
    Flags := Flags or DT_SINGLELINE;
  PaintText(C, R, Caption, DesignColor(Foreground, WUITextColorDesign(FTextColor)),
    Sizes[FTextStyle], Bolds[FTextStyle], Flags);
end;

{ TWUIButton }

constructor TWUIButton.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csSetCaption];
  FGlyphSize := 16;
  SetBounds(0, 0, 100, 32);
end;

function TWUIButton.XamlTag: string;
begin
  Result := 'Button';
end;

// AccentButtonStyle lit AccentButtonBackground… et non ButtonBackground… : couleurs
// posées sur les clés de l'accent (Accent sans StyleKey, ou StyleKey = AccentButtonStyle)
function TWUIButton.ColorKeysTag: string;
begin
  Result := inherited ColorKeysTag;
  if (Result = 'Button') and ((FAccent and (StyleKey = '')) or SameText(StyleKey, 'AccentButtonStyle')) then
    Result := 'AccentButton';
end;

// Subtle : ressources légères ButtonBackground… / ButtonBorderBrush… (sauf celles
// déjà posées par Background / BorderColor) ; ThemeResource : suivent le thème
function TWUIButton.ExtraResourcesXaml: string;

  function Brush(const AKey, AColor: string): string;
  begin
    Result := '<SolidColorBrush x:Key="' + AKey + '" Color="' + AColor + '"/>';
  end;

begin
  Result := '';
  if not FSubtle or (ColorKeysTag <> 'Button') then
    Exit;
  if (Background = clDefault) or (Background = clNone) then
    Result := Result +
      Brush('ButtonBackground', 'Transparent') +
      Brush('ButtonBackgroundPointerOver', '{ThemeResource SubtleFillColorSecondary}') +
      Brush('ButtonBackgroundPressed', '{ThemeResource SubtleFillColorTertiary}');
  Result := Result + Brush('ButtonBackgroundDisabled', 'Transparent');
  if (BorderColor = clDefault) or (BorderColor = clNone) then
    Result := Result +
      Brush('ButtonBorderBrush', 'Transparent') +
      Brush('ButtonBorderBrushPointerOver', 'Transparent') +
      Brush('ButtonBorderBrushPressed', 'Transparent');
  Result := Result + Brush('ButtonBorderBrushDisabled', 'Transparent');
end;

procedure TWUIButton.SetSubtle(const Value: Boolean);
begin
  if Value = FSubtle then
    Exit;
  FSubtle := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIButton.WriteXamlAttributes(SB: TStringBuilder);
begin
  if not HasIcon then
    Attr(SB, 'Content', Caption)
  else
    // Caption ; icône seule : l'infobulle, sinon le nom de l'icône ou du composant
    Attr(SB, 'AutomationProperties.Name', AccessibleName);
  Attr(SB, 'HorizontalContentAlignment', 'Center');
  // icône seule agrandie : sans la marge native (11,5,11,6) elle ne tiendrait pas dans
  // un bouton de barre de titre (32 de haut) ; le contenu reste centré
  if HasIcon and (Caption = '') and (FGlyphSize > 16) then
    Attr(SB, 'Padding', '0');
  if FAccent then
    Attr(SB, 'Style', '{StaticResource AccentButtonStyle}');
  if FCancel then
    Attr(SB, 'KeyboardAcceleratorPlacementMode', 'Hidden');
end;

procedure TWUIButton.WriteXamlContent(SB: TStringBuilder);
begin
  if HasIcon then
    SB.Append('<Button.Content>').Append(ContentXaml(False)).Append('</Button.Content>');
  // Échap : accélérateur clavier. Entrée (Default) est géré par la fiche en
  // PreviewKeyDown, car le TextBox consomme Entrée avant les accélérateurs.
  if FCancel then
    SB.Append('<Button.KeyboardAccelerators><KeyboardAccelerator Key="Escape"/></Button.KeyboardAccelerators>');
end;

procedure TWUIButton.PeerCreated;
begin
  (Peer as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      Click;
    end, Alive));
end;

procedure TWUIButton.Click;
var
  Form: TCustomForm;
begin
  inherited;
  // comme un TButton dans un TFrame : le résultat va à la fiche, même depuis une page
  if FModalResult <> mrNone then
  begin
    Form := GetParentForm(Self);
    if Form <> nil then
      Form.ModalResult := FModalResult;
  end;
end;

// définies avec la table des symboles (plus bas)
procedure ResolveIcon(const AIcon: string; out SymbolName: string; out Glyph: Integer); forward;
function WUIIconName(const AIcon: string): string; forward;

const
  AnimatedVisualNames: array[TWUIAnimatedVisual] of string = ('', 'Accept', 'Back',
    'ChevronDownSmall', 'ChevronRightDownSmall', 'ChevronUpDownSmall', 'Find',
    'GlobalNavigationButton', 'Settings');
  // icônes de secours (affichées si l'animation n'est pas disponible) et aperçu designer
  AnimatedVisualGlyphs: array[TWUIAnimatedVisual] of Char = (#0, #$E8FB, #$E72B, #$E70D, #$E76C,
    #$E70E, #$E721, #$E700, #$E713);

// AnimatedIcon (16 px) et texte ; Standalone : avec les espaces de noms, pour XamlReader
function TWUIButton.ContentXaml(Standalone: Boolean): string;
var
  NS: string;
begin
  NS := '';
  if Standalone then
    NS := ' ' + WUI_XMLNS;
  Result := '<StackPanel' + NS + ' Orientation="Horizontal" Spacing="8">';
  if FAnimatedIcon = avNone then
    Result := Result + '<FontIcon Glyph="&#x' + IntToHex(WUIIconGlyph(FGlyph), 4) + ';" FontSize="' +
      IntToStr(FGlyphSize) + '"/>'
  else
    Result := Result + '<AnimatedIcon Width="' + IntToStr(FGlyphSize) + '" Height="' +
    IntToStr(FGlyphSize) + '"><AnimatedIcon.Source>' +
    '<av:Animated' + AnimatedVisualNames[FAnimatedIcon] + 'VisualSource' +
    ' xmlns:av="using:Microsoft.UI.Xaml.Controls.AnimatedVisuals"/>' +
    '</AnimatedIcon.Source><AnimatedIcon.FallbackIconSource><FontIconSource Glyph="&#x' +
    IntToHex(Ord(AnimatedVisualGlyphs[FAnimatedIcon]), 4) + ';"/></AnimatedIcon.FallbackIconSource>' +
    '</AnimatedIcon>';
  if Caption <> '' then
    Result := Result + '<TextBlock VerticalAlignment="Center" Text="' + WUIXamlText(Caption) + '"/>';
  Result := Result + '</StackPanel>';
end;

function TWUIButton.HasIcon: Boolean;
begin
  Result := (FAnimatedIcon <> avNone) or (WUIIconGlyph(FGlyph) <> 0);
end;

// Nom accessible du contenu icône : Caption, sinon l'infobulle, sinon le nom de
// l'icône (animée, ou symbole / glyphe nommé), sinon le nom du composant
function TWUIButton.AccessibleName: string;
begin
  Result := Caption;
  if Result = '' then
    Result := GetShortHint(Hint);
  if Result = '' then
  begin
    if FAnimatedIcon <> avNone then
      Result := AnimatedVisualNames[FAnimatedIcon]
    else
      Result := WUIIconName(FGlyph);
  end;
  if Result = '' then
    Result := Name;
end;

procedure TWUIButton.CaptionChanged;
var
  Zero: Thickness;
begin
  if not HasIcon then
  begin
    (Peer as IContentControl).Content := WUIBoxString(Caption);
    // plus d'icône : nom accessible natif (le texte du contenu)
    (Peer as IDependencyObject).ClearValue(TAutomation_AutomationProperties.NameProperty);
  end
  else
  begin
    (Peer as IContentControl).Content := WUILoadXaml(ContentXaml(True));
    TAutomation_AutomationProperties.SetName(Peer as IDependencyObject,
      TWindowsString(AccessibleName()));
  end;
  // icône seule agrandie : sans marge (voir WriteXamlAttributes) ; sinon marge native
  if HasIcon and (Caption = '') and (FGlyphSize > 16) then
  begin
    Zero.Left := 0; Zero.Top := 0; Zero.Right := 0; Zero.Bottom := 0;
    (Peer as IControl).Padding := Zero;
  end
  else
    (Peer as IDependencyObject).ClearValue(
      Winapi.Microsoft.UI.Xaml.ControlsRT.TControl.PaddingProperty);
end;

// Icône seule : l'infobulle sert de nom accessible, à suivre elle aussi
procedure TWUIButton.HintChanged;
begin
  inherited;
  if IsLive and HasIcon and (Caption = '') then
    TAutomation_AutomationProperties.SetName(Peer as IDependencyObject,
      TWindowsString(AccessibleName()));
end;

procedure TWUIButton.SetAnimatedIcon(const Value: TWUIAnimatedVisual);
begin
  FAnimatedIcon := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIButton.SetGlyph(const Value: string);
begin
  if Value = FGlyph then
    Exit;
  FGlyph := Value;
  // contenu remplacé sur place (pas de RecreatePeer : un bouton placé dans une zone de
  // TWUITitleBar ne serait pas remis dans la barre) ; AnimatedIcon prioritaire : Glyph
  // n'est alors pas affiché
  if IsLive then
  begin
    if FAnimatedIcon = avNone then
      CaptionChanged;
  end
  else
    Invalidate;
end;

procedure TWUIButton.SetGlyphSize(const Value: Integer);
begin
  if (Value = FGlyphSize) or (Value <= 0) then
    Exit;
  FGlyphSize := Value;
  // contenu et Padding remis sur place (pas de RecreatePeer, voir SetGlyph)
  if IsLive and HasIcon then
    CaptionChanged
  else
    Invalidate;
end;

procedure TWUIButton.SetAccent(const Value: Boolean);
begin
  FAccent := Value;
  if IsLive then
    RecreatePeer   // style AccentButtonStyle
  else
    Invalidate;
end;

procedure TWUIButton.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Color: TColor;
  G: string;
  TR: TRect;
  W: Integer;
begin
  if FAccent then
  begin
    PaintBox(C, R, DesignColor(Background, clFluentAccent), DesignColor(BorderColor,
      DesignColor(Background, clFluentAccent)));
    Color := DesignColor(Foreground, clWhite);
  end
  else if FSubtle and (Background = clDefault) and (BorderColor = clDefault) then
    Color := DesignColor(Foreground, clFluentText)   // discret : ni fond ni bordure
  else
  begin
    PaintBox(C, R, DesignColor(Background, clFluentFill), DesignColor(BorderColor, clFluentStroke));
    Color := DesignColor(Foreground, clFluentText);
  end;
  if not HasIcon then
  begin
    PaintText(C, R, Caption, Color, 14, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    Exit;
  end;
  if FAnimatedIcon <> avNone then
    G := AnimatedVisualGlyphs[FAnimatedIcon]
  else
    G := Char.ConvertFromUtf32(WUIIconGlyph(FGlyph));   // paire de substituts au-delà de $FFFF
  // icône (aperçu fixe de l'animation) puis texte, centrés
  C.Font.Name := 'Segoe UI';
  C.Font.Height := -Sc(14);
  W := Sc(FGlyphSize);
  if Caption <> '' then
    Inc(W, Sc(8) + C.TextWidth(Caption));
  TR := Rect((R.Left + R.Right - W) div 2, R.Top, (R.Left + R.Right + W) div 2, R.Bottom);
  PaintGlyph(C, Rect(TR.Left, TR.Top, TR.Left + Sc(FGlyphSize), TR.Bottom), G, Color, FGlyphSize);
  if Caption <> '' then
    PaintText(C, Rect(TR.Left + Sc(FGlyphSize + 8), TR.Top, TR.Right + Sc(4), TR.Bottom), Caption, Color, 14);
end;

{ TWUIEdit }

constructor TWUIEdit.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 32);
end;

function TWUIEdit.XamlTag: string;
begin
  Result := 'TextBox';
end;

function TWUIEdit.IsMultiLine: Boolean;
begin
  Result := False;
end;

procedure TWUIEdit.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Text', FText);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FDescription <> '' then
    Attr(SB, 'Description', FDescription);
  if FReadOnly then
    AttrBool(SB, 'IsReadOnly', True);
  if FMaxLength > 0 then
    Attr(SB, 'MaxLength', IntToStr(FMaxLength));
  case FCharCase of
    ecUpperCase: Attr(SB, 'CharacterCasing', 'Upper');
    ecLowerCase: Attr(SB, 'CharacterCasing', 'Lower');
  end;
end;

procedure TWUIEdit.SetCharCase(const Value: TEditCharCase);
const
  Native: array[TEditCharCase] of CharacterCasing = (CharacterCasing.Normal, CharacterCasing.Upper,
    CharacterCasing.Lower);
begin
  FCharCase := Value;
  if IsLive then
    (Peer as ITextBox).CharacterCasing_ := Native[Value];
end;

procedure TWUIEdit.SelectAll;
begin
  if IsLive then
    (Peer as ITextBox).SelectAll;
end;

procedure TWUIEdit.PeerCreated;
begin
  var A := Alive;
  (Peer as ITextBox).add_TextChanged(TWUITextChangedHandler.Create(
    procedure
    begin
      if not A.IsAlive then
        Exit;
      // TextChanged est asynchrone : un texte différent du dernier connu
      // vient de l'utilisateur (Text := … met FText à jour avant)
      var S := GetText;
      if S <> FText then
      begin
        FText := S;
        ObserverValueChanged(False);
      end;
      if Assigned(FOnChange) then
        FOnChange(Self);
    end));
  (Peer as ITextBox).add_TextChanging(TWUITextChangingHandler.Create(
    procedure(IsContentChanging: Boolean)
    begin
      if A.IsAlive and Assigned(FOnTextChanging) then
        FOnTextChanging(Self, IsContentChanging);
    end, A));
  // Aussi livré quand la fenêtre se ferme, contrôle déjà détruit
  (Peer as IUIElement).add_LostFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      if A.IsAlive then
        ObserverValueCommit;   // OnExit : TWUIControl.HookFocus, ajouté après
    end));
end;

function TWUIEdit.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUIEdit.SavePeerState;
begin
  FText := GetText;
end;

function TWUIEdit.GetText: string;
begin
  if IsLive then
    Result := WUIHStr((Peer as ITextBox).Text)
  else
    Result := FText;
end;

procedure TWUIEdit.SetText(const Value: string);
begin
  FText := Value;
  if IsLive then
    (Peer as ITextBox).Text := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIEdit.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

// Champ d'une ligne dont la hauteur laisse la place d'une Description : hauteur
// naturelle (la zone de saisie n'est pas étirée ; le texte d'aide, affiché ou
// retiré par code, prend la place réservée en dessous)
function TWUIEdit.LiveAutoHeight: Boolean;
begin
  Result := not IsMultiLine and
    (Height >= Sc(LineHeight + 20) + IfThen(FHeader <> '', Sc(28), 0));
end;

procedure TWUIEdit.SetDescription(const Value: string);
begin
  // conception : la hauteur suit l'ajout ou le retrait du texte d'aide
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    not IsMultiLine and ((FDescription = '') <> (Value = '')) then
    if Value <> '' then
      Height := Height + Sc(24)
    else
      Height := Height - Sc(24);
  FDescription := Value;
  if IsLive then
    (Peer as ITextBox).Description := WUIBoxString(Value)
  else
    Invalidate;
end;

procedure TWUIEdit.SetMaxLength(const Value: Integer);
begin
  FMaxLength := Value;
  if IsLive then
    (Peer as ITextBox).MaxLength := Value;
end;

procedure TWUIEdit.SetReadOnly(const Value: Boolean);
begin
  FReadOnly := Value;
  if IsLive then
    (Peer as ITextBox).IsReadOnly := Value;
end;

procedure TWUIEdit.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIEdit.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Flags: Cardinal;
begin
  PaintHeader(C, R, FHeader);
  // texte d'aide sous le champ (Description)
  if (FDescription <> '') and (R.Height >= Sc(LineHeight + 20)) then
  begin
    PaintText(C, Rect(R.Left, R.Bottom - Sc(20), R.Right, R.Bottom), FDescription,
      clFluentTextSec, 12, False, DT_LEFT or DT_TOP or DT_SINGLELINE);
    R.Bottom := R.Bottom - Sc(24);
  end;
  PaintBox(C, R, clFluentFill, clFluentStroke);
  C.Pen.Color := clFluentStrokeStr;
  C.MoveTo(R.Left + Sc(2), R.Bottom - 1);
  C.LineTo(R.Right - Sc(2), R.Bottom - 1);
  InflateRect(R, -Sc(11), -Sc(5));
  if IsMultiLine then
    Flags := DT_LEFT or DT_TOP or DT_WORDBREAK
  else
    Flags := DT_LEFT or DT_VCENTER or DT_SINGLELINE;
  if FText <> '' then
    PaintText(C, R, FText, clFluentText, 14, False, Flags)
  else
    PaintText(C, R, FTextHint, clFluentTextHint, 14, False, Flags);
end;

{ TWUIMemo }

constructor TWUIMemo.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 250, 120);
end;

function TWUIMemo.IsMultiLine: Boolean;
begin
  Result := True;
end;

procedure TWUIMemo.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  AttrBool(SB, 'AcceptsReturn', True);
  Attr(SB, 'TextWrapping', 'Wrap');
  Attr(SB, 'ScrollViewer.VerticalScrollBarVisibility', 'Auto');
end;

{ TWUIPasswordEdit }

constructor TWUIPasswordEdit.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 32);
end;

function TWUIPasswordEdit.XamlTag: string;
begin
  Result := 'PasswordBox';
end;

procedure TWUIPasswordEdit.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Password', FPassword);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
end;

procedure TWUIPasswordEdit.PeerCreated;
begin
  var A := Alive;
  (Peer as IPasswordBox).add_PasswordChanged(TWUIRoutedHandler.Create(
    procedure
    begin
      if not A.IsAlive then
        Exit;
      var S := GetPassword;
      if S <> FPassword then
      begin
        FPassword := S;
        ObserverValueChanged(False);
      end;
      if Assigned(FOnChange) then
        FOnChange(Self);
    end));
  (Peer as IUIElement).add_LostFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      if A.IsAlive then
        ObserverValueCommit;
    end));
end;

function TWUIPasswordEdit.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUIPasswordEdit.SavePeerState;
begin
  FPassword := GetPassword;
end;

function TWUIPasswordEdit.GetPassword: string;
begin
  if IsLive then
    Result := WUIHStr((Peer as IPasswordBox).Password)
  else
    Result := FPassword;
end;

procedure TWUIPasswordEdit.SetPassword(const Value: string);
begin
  FPassword := Value;
  if IsLive then
    (Peer as IPasswordBox).Password := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIPasswordEdit.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIPasswordEdit.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIPasswordEdit.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  C.Pen.Color := clFluentStrokeStr;
  C.MoveTo(R.Left + Sc(2), R.Bottom - 1);
  C.LineTo(R.Right - Sc(2), R.Bottom - 1);
  InflateRect(R, -Sc(11), -Sc(5));
  if FPassword <> '' then
    PaintText(C, R, StringOfChar(#$25CF, Length(FPassword)), clFluentText)
  else
    PaintText(C, R, FTextHint, clFluentTextHint);
end;

{ TWUICustomToggle }

procedure TWUICustomToggle.PeerCreated;
var
  Toggle: Primitives_IToggleButton;
begin
  Toggle := Peer as Primitives_IToggleButton;
  var Handler: Winapi.Microsoft.CommonTypes.RoutedEventHandler := TWUIRoutedHandler.Create(
    procedure
    begin
      var B := GetChecked;
      var User := B <> FChecked; // Checked := … met FChecked à jour avant
      FChecked := B;
      if B or ClickOnUncheck then
        Click;
      if User then
        ObserverValueChanged(True);
    end, Alive);
  Toggle.add_Checked(Handler);
  Toggle.add_Unchecked(Handler);
end;

function TWUICustomToggle.ClickOnUncheck: Boolean;
begin
  Result := True;
end;

function TWUICustomToggle.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUICustomToggle.SavePeerState;
begin
  FChecked := GetChecked;
end;

function TWUICustomToggle.GetChecked: Boolean;
var
  V: IReference_1__Boolean;
begin
  if IsLive then
  begin
    V := (Peer as Primitives_IToggleButton).IsChecked;
    Result := (V <> nil) and V.Value;
  end
  else
    Result := FChecked;
end;

procedure TWUICustomToggle.SetChecked(const Value: Boolean);
begin
  FChecked := Value;
  if IsLive then
    (Peer as Primitives_IToggleButton).IsChecked := BoxedBool(Value)
  else
    Invalidate;
end;

procedure TWUICustomToggle.CaptionChanged;
begin
  (Peer as IContentControl).Content := WUIBoxString(Caption);
end;

{ TWUICheckBox }

constructor TWUICheckBox.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csSetCaption];
  SetBounds(0, 0, 150, 32);
end;

function TWUICheckBox.XamlTag: string;
begin
  Result := 'CheckBox';
end;

procedure TWUICheckBox.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Content', Caption);
  AttrBool(SB, 'IsChecked', FChecked);
  if FAllowGrayed then
    AttrBool(SB, 'IsThreeState', True);
end;

procedure TWUICheckBox.PeerCreated;
begin
  inherited;
  var Toggle := Peer as Primitives_IToggleButton;
  if FGrayed then
    Toggle.IsChecked := nil;
  // état indéterminé atteint par le clic : signalé comme les deux autres
  var A := Alive;
  Toggle.add_Indeterminate(TWUIRoutedHandler.Create(
    procedure
    begin
      if not A.IsAlive then
        Exit;
      var User := not FGrayed;   // State := cbGrayed met FGrayed à jour avant
      FGrayed := True;
      FChecked := False;
      Click;
      if User then
        ObserverValueChanged(True);
    end));
end;

procedure TWUICheckBox.SavePeerState;
begin
  inherited;
  FGrayed := GetState = cbGrayed;
end;

procedure TWUICheckBox.SetAllowGrayed(const Value: Boolean);
begin
  FAllowGrayed := Value;
  if not Value and FGrayed then
    State := cbUnchecked;
  if IsLive then
    (Peer as Primitives_IToggleButton).IsThreeState := Value;
end;

function TWUICheckBox.GetState: TCheckBoxState;
begin
  if IsLive then
  begin
    var V := (Peer as Primitives_IToggleButton).IsChecked;
    if V = nil then
      Result := cbGrayed
    else if V.Value then
      Result := cbChecked
    else
      Result := cbUnchecked;
  end
  else if FGrayed then
    Result := cbGrayed
  else if FChecked then
    Result := cbChecked
  else
    Result := cbUnchecked;
end;

procedure TWUICheckBox.SetState(const Value: TCheckBoxState);
begin
  if Value <> cbGrayed then
  begin
    FGrayed := False;
    Checked := Value = cbChecked;
    Exit;
  end;
  FGrayed := True;
  FChecked := False;
  if IsLive then
    (Peer as Primitives_IToggleButton).IsChecked := nil
  else
    Invalidate;
end;

procedure TWUICheckBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  B: TRect;
begin
  B := Rect(R.Left, R.Top + (R.Height - Sc(20)) div 2, R.Left + Sc(20), R.Top + (R.Height + Sc(20)) div 2);
  if FChecked or FGrayed then
  begin
    PaintBox(C, B, clFluentAccent, clFluentAccent);
    if FGrayed then
      PaintText(C, B, #$2014, clWhite, 12, True, DT_CENTER or DT_VCENTER or DT_SINGLELINE)
    else
      PaintText(C, B, #$2713, clWhite, 14, True, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end
  else
    PaintBox(C, B, clFluentFillAlt, clFluentStrokeStr);
  R.Left := B.Right + Sc(8);
  PaintText(C, R, Caption, clFluentText);
end;

{ TWUIRadioButton }

constructor TWUIRadioButton.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csSetCaption];
  SetBounds(0, 0, 150, 32);
end;

function TWUIRadioButton.XamlTag: string;
begin
  Result := 'RadioButton';
end;

function TWUIRadioButton.ClickOnUncheck: Boolean;
begin
  Result := False;
end;

procedure TWUIRadioButton.SetGroupName(const Value: string);
begin
  FGroupName := Value;
  if IsLive then
    (Peer as IRadioButton).GroupName := TWindowsString(Value);
end;

procedure TWUIRadioButton.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Content', Caption);
  AttrBool(SB, 'IsChecked', FChecked);
  if FGroupName <> '' then
    Attr(SB, 'GroupName', FGroupName);
end;

procedure TWUIRadioButton.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  B: TRect;
begin
  B := Rect(R.Left, R.Top + (R.Height - Sc(20)) div 2, R.Left + Sc(20), R.Top + (R.Height + Sc(20)) div 2);
  C.Pen.Color := IfThen(FChecked, clFluentAccent, clFluentStrokeStr);
  C.Brush.Color := IfThen(FChecked, clFluentAccent, clFluentFillAlt);
  C.Ellipse(B);
  if FChecked then
  begin
    InflateRect(B, -Sc(6), -Sc(6));
    C.Brush.Color := clWhite;
    C.Pen.Color := clWhite;
    C.Ellipse(B);
  end;
  R.Left := R.Left + Sc(28);
  PaintText(C, R, Caption, clFluentText);
end;

{ TWUIToggleSwitch }

constructor TWUIToggleSwitch.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 160, 32);
end;

function TWUIToggleSwitch.XamlTag: string;
begin
  Result := 'ToggleSwitch';
end;

procedure TWUIToggleSwitch.WriteXamlAttributes(SB: TStringBuilder);
begin
  AttrBool(SB, 'IsOn', FChecked);
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FOnText <> '' then
    Attr(SB, 'OnContent', FOnText);
  if FOffText <> '' then
    Attr(SB, 'OffContent', FOffText);
  Attr(SB, 'MinWidth', '0');
end;

procedure TWUIToggleSwitch.PeerCreated;
begin
  (Peer as IToggleSwitch).add_Toggled(TWUIRoutedHandler.Create(
    procedure
    begin
      var B := GetChecked;
      var User := B <> FChecked;
      FChecked := B;
      Click;
      if User then
        ObserverValueChanged(True);
    end, Alive));
end;

function TWUIToggleSwitch.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUIToggleSwitch.SavePeerState;
begin
  FChecked := GetChecked;
end;

function TWUIToggleSwitch.GetChecked: Boolean;
begin
  if IsLive then
    Result := (Peer as IToggleSwitch).IsOn
  else
    Result := FChecked;
end;

procedure TWUIToggleSwitch.SetChecked(const Value: Boolean);
begin
  FChecked := Value;
  if IsLive then
    (Peer as IToggleSwitch).IsOn := Value
  else
    Invalidate;
end;

procedure TWUIToggleSwitch.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIToggleSwitch.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  B, K: TRect;
  S: string;
begin
  PaintHeader(C, R, FHeader);
  B := Rect(R.Left, R.Top + (R.Height - Sc(20)) div 2, R.Left + Sc(40), R.Top + (R.Height + Sc(20)) div 2);
  C.Pen.Color := IfThen(FChecked, clFluentAccent, clFluentStrokeStr);
  C.Brush.Color := IfThen(FChecked, clFluentAccent, clFluentFillAlt);
  C.RoundRect(B.Left, B.Top, B.Right, B.Bottom, B.Height, B.Height);
  if FChecked then
    K := Rect(B.Right - Sc(16), B.Top + Sc(4), B.Right - Sc(4), B.Bottom - Sc(4))
  else
    K := Rect(B.Left + Sc(4), B.Top + Sc(4), B.Left + Sc(16), B.Bottom - Sc(4));
  C.Brush.Color := IfThen(FChecked, clWhite, clFluentTextSec);
  C.Pen.Color := C.Brush.Color;
  C.Ellipse(K);
  if FChecked then
    S := IfThen(FOnText <> '', FOnText, XT(sToggleOn))
  else
    S := IfThen(FOffText <> '', FOffText, XT(sToggleOff));
  R.Left := B.Right + Sc(12);
  PaintText(C, R, S, clFluentText);
end;

{ TWUICustomList }

constructor TWUICustomList.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TStringList.Create;
  TStringList(FItems).OnChange := ItemsChanged;
  FItemIndex := -1;
end;

destructor TWUICustomList.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TWUICustomList.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

// Seule la partie modifiée est remplacée dans le contrôle WinUI (début et fin
// communs gardés) : Items.Add, Insert ou Delete gardent la sélection, comme en VCL
procedure TWUICustomList.ItemsChanged(Sender: TObject);
var
  New, Old: TArray<string>;
  P, EndOld, EndNew, Common: Integer;
begin
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  New := FItems.ToStringArray;
  Old := FPeerStrings;
  FUpdatingPeer := True;
  try
    var Vec := PeerItems as Winapi.CommonTypes.IVector_1__IInspectable;
    if Vec.Size <> Cardinal(Length(Old)) then
    begin
      // contrôle modifié ailleurs : tout est remplacé
      Vec.Clear;
      for var S in New do
        Vec.Append(WUIBoxString(S));
    end
    else
    begin
      P := 0;
      while (P < Length(Old)) and (P < Length(New)) and (Old[P] = New[P]) do
        Inc(P);
      EndOld := Length(Old);
      EndNew := Length(New);
      while (EndOld > P) and (EndNew > P) and (Old[EndOld - 1] = New[EndNew - 1]) do
      begin
        Dec(EndOld);
        Dec(EndNew);
      end;
      // grande zone changée (filtrage, rechargement) : tout remplacer est plus rapide
      // que des retraits et remplacements un à un au milieu de la collection
      if (EndOld - P) + (EndNew - P) > 64 then
      begin
        Vec.Clear;
        for var S in New do
          Vec.Append(WUIBoxString(S));
      end
      else
      begin
        Common := Min(EndOld, EndNew) - P;
        for var I := P to P + Common - 1 do
          Vec.SetAt(I, WUIBoxString(New[I]));
        for var I := EndOld - 1 downto P + Common do
          Vec.RemoveAt(I);
        for var I := P + Common to EndNew - 1 do
          Vec.InsertAt(I, WUIBoxString(New[I]));
      end;
    end;
    FPeerStrings := New;
    FItemIndex := PeerSelectedIndex;
  finally
    FUpdatingPeer := False;
  end;
end;

procedure TWUICustomList.WriteXamlAttributes(SB: TStringBuilder);
begin
  // ListView : l'attribut, lu avant les éléments, donne l'index sans afficher
  // l'élément sélectionné (posé dans PeerCreated)
  if (FItemIndex >= 0) and (FItemIndex < FItems.Count) and not (Self is TWUIListBox) then
    Attr(SB, 'SelectedIndex', IntToStr(FItemIndex));
end;

procedure TWUICustomList.WriteXamlContent(SB: TStringBuilder);
begin
  for var S in FItems do
    SB.Append('<x:String>').Append(WUIXmlEscape(S)).Append('</x:String>');
end;

function TWUICustomList.PeerItems: IInspectable;
begin
  Result := (Peer as IItemsControl).Items;
end;

function TWUICustomList.PeerSelectedIndex: Integer;
begin
  Result := (Peer as Primitives_ISelector).SelectedIndex;
end;

procedure TWUICustomList.SetPeerSelectedIndex(Value: Integer);
begin
  (Peer as Primitives_ISelector).SelectedIndex := Value;
end;

procedure TWUICustomList.HookPeerSelection(const AProc: TProc);
begin
  (Peer as Primitives_ISelector).add_SelectionChanged(TWUISelectionChangedHandler.Create(AProc, Alive));
end;

procedure TWUICustomList.PeerCreated;
begin
  FPeerStrings := FItems.ToStringArray;   // éléments écrits dans le XAML
  // ListView (TWUIListBox) : sélection initiale posée ici, une fois les éléments
  // créés (voir WriteXamlAttributes), avant le hook : pas d'OnClick
  if (Self is TWUIListBox) and (FItemIndex >= 0) and (FItemIndex < FItems.Count) then
    SetPeerSelectedIndex(FItemIndex);
  HookPeerSelection(
    procedure
    begin
      FItemIndex := GetItemIndex;
      if not FUpdatingPeer then
      begin
        // sélection par l'utilisateur : LiveBindings (valeur, positionnement).
        // Comme TComboBox.Change en VCL : passer d'abord la source en
        // modification, sinon ListSelectionChanged rétablit l'ancienne valeur
        if Observers.IsObserving(TObserverMapping.EditLinkID) then
          TLinkObservers.EditLinkEdit(Observers);
        SelectionChanged;
        TLinkObservers.ListSelectionChanged(Observers);
      end;
    end);
end;

// Comme TListBox / TComboBox VCL
function TWUICustomList.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID) or (ID = TObserverMapping.PositionLinkID);
end;

procedure TWUICustomList.SavePeerState;
begin
  FItemIndex := GetItemIndex;
end;

function TWUICustomList.GetItemIndex: Integer;
begin
  if IsLive then
    Result := PeerSelectedIndex
  else
    Result := FItemIndex;
end;

procedure TWUICustomList.SetItemIndex(const Value: Integer);
begin
  FItemIndex := Value;
  if IsLive then
  begin
    // comme en VCL, ItemIndex := … ne déclenche pas OnChange / OnClick
    FUpdatingPeer := True;
    try
      SetPeerSelectedIndex(Value);
    finally
      FUpdatingPeer := False;
    end;
  end
  else
    Invalidate;
end;

function TWUICustomList.GetText: string;
var
  I: Integer;
begin
  I := ItemIndex;
  if (I >= 0) and (I < FItems.Count) then
    Result := FItems[I]
  else
    Result := '';
end;

{ TWUIComboBox }

constructor TWUIComboBox.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 32);
end;

function TWUIComboBox.XamlTag: string;
begin
  Result := 'ComboBox';
end;

procedure TWUIComboBox.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FEditable then
  begin
    AttrBool(SB, 'IsEditable', True);
    if IsTextStored then
      Attr(SB, 'Text', FText);
  end;
end;

procedure TWUIComboBox.PeerCreated;
begin
  inherited;
  var Box := Peer as IComboBox;
  Box.add_DropDownOpened(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnDropDown) then
        FOnDropDown(Self);
    end, Alive));
  Box.add_DropDownClosed(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnCloseUp) then
        FOnCloseUp(Self);
    end, Alive));
end;

procedure TWUIComboBox.SavePeerState;
begin
  inherited;
  if FEditable then
    FText := WUIHStr((Peer as IComboBox).Text);
end;

procedure TWUIComboBox.SelectionChanged;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUIComboBox.SetEditable(const Value: Boolean);
begin
  FEditable := Value;
  if IsLive then
    (Peer as IComboBox).IsEditable := Value
  else
    Invalidate;
end;

function TWUIComboBox.GetText: string;
begin
  if not FEditable then
    Result := inherited Text
  else if IsLive then
    Result := WUIHStr((Peer as IComboBox).Text)
  else
    Result := FText;
end;

procedure TWUIComboBox.SetText(const Value: string);
begin
  if not FEditable then
  begin
    // liste fermée : l'élément de ce texte (aucun s'il n'y est pas)
    if not (csLoading in ComponentState) then
      ItemIndex := Items.IndexOf(Value);
    Exit;
  end;
  FText := Value;
  if IsLive then
    (Peer as IComboBox).Text := TWindowsString(Value)
  else
    Invalidate;
end;

// texte libre seulement (sinon c'est ItemIndex qui est enregistré)
function TWUIComboBox.IsTextStored: Boolean;
begin
  Result := FEditable and (FText <> '');
end;

procedure TWUIComboBox.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIComboBox.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIComboBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  S: string;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  S := Text;
  InflateRect(R, -Sc(11), 0);
  if S <> '' then
    PaintText(C, R, S, clFluentText)
  else
    PaintText(C, R, FTextHint, clFluentTextHint);
  PaintText(C, R, #$2335, clFluentTextSec, 12, False, DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
end;

{ TWUIListBox }

constructor TWUIListBox.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 160);
end;

function TWUIListBox.XamlTag: string;
begin
  Result := 'ListView';
end;

procedure TWUIListBox.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  Attr(SB, 'SelectionMode', 'Single');
  Attr(SB, 'BorderThickness', '1');
  Attr(SB, 'BorderBrush', '{ThemeResource ControlStrokeColorDefaultBrush}');
  Attr(SB, 'CornerRadius', '4');
end;

procedure TWUIListBox.SelectionChanged;
begin
  Click;
end;

procedure TWUIListBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  I, Y: Integer;
  IR: TRect;
begin
  PaintBox(C, R, clFluentFill, clFluentStroke);
  Y := R.Top + Sc(4);
  for I := 0 to FItems.Count - 1 do
  begin
    IR := Rect(R.Left + Sc(4), Y, R.Right - Sc(4), Y + Sc(36));
    if IR.Bottom > R.Bottom then
      Break;
    if I = FItemIndex then
    begin
      PaintBox(C, IR, clFluentSelected, clFluentSelected);
      C.Brush.Color := clFluentAccent;
      C.Pen.Color := clFluentAccent;
      C.RoundRect(IR.Left, IR.Top + Sc(10), IR.Left + Sc(3), IR.Bottom - Sc(10), Sc(3), Sc(3));
    end;
    Inc(IR.Left, Sc(12));
    PaintText(C, IR, FItems[I], clFluentText);
    Inc(Y, Sc(40));
  end;
end;

{ TWUICustomRange }

constructor TWUICustomRange.Create(AOwner: TComponent);
begin
  inherited;
  FMax := 100;
end;

procedure TWUICustomRange.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Minimum', IntToStr(FMin));
  Attr(SB, 'Maximum', IntToStr(FMax));
  Attr(SB, 'Value', IntToStr(FPosition));
end;

procedure TWUICustomRange.SavePeerState;
begin
  FPosition := GetPosition;
end;

function TWUICustomRange.GetPosition: Integer;
begin
  if IsLive then
    Result := Round((Peer as Primitives_IRangeBase).Value)
  else
    Result := FPosition;
end;

procedure TWUICustomRange.SetPosition(const Value: Integer);
begin
  FPosition := Value;
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as Primitives_IRangeBase).Value := Value;
      end)
  else
    Invalidate;
end;

procedure TWUICustomRange.SetMin(const Value: Integer);
begin
  FMin := Value;
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as Primitives_IRangeBase).Minimum := Value;
      end)
  else
    Invalidate;
end;

procedure TWUICustomRange.SetMax(const Value: Integer);
begin
  FMax := Value;
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as Primitives_IRangeBase).Maximum := Value;
      end)
  else
    Invalidate;
end;

{ TWUISlider }

constructor TWUISlider.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 32);
end;

function TWUISlider.XamlTag: string;
begin
  Result := 'Slider';
end;

procedure TWUISlider.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
end;

procedure TWUISlider.PeerCreated;
begin
  (Peer as Primitives_IRangeBase).add_ValueChanged(TWUIRangeChangedHandler.Create(
    procedure
    begin
      var P := GetPosition;
      var User := IsUserChange and (P <> FPosition);
      FPosition := P;
      if Assigned(FOnChange) then
        FOnChange(Self);
      if User then
        ObserverValueChanged(True);
    end, Alive));
end;

function TWUISlider.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUISlider.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUISlider.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Y, X: Integer;
begin
  PaintHeader(C, R, FHeader);
  Y := (R.Top + R.Bottom) div 2;
  if FMax > FMin then
    X := R.Left + Sc(10) + MulDiv(R.Width - Sc(20), EnsureRange(FPosition, FMin, FMax) - FMin, FMax - FMin)
  else
    X := R.Left + Sc(10);
  C.Pen.Color := clFluentStrokeStr;
  C.Brush.Color := clFluentStrokeStr;
  C.RoundRect(R.Left, Y - Sc(2), R.Right, Y + Sc(2), Sc(4), Sc(4));
  C.Pen.Color := clFluentAccent;
  C.Brush.Color := clFluentAccent;
  C.RoundRect(R.Left, Y - Sc(2), X, Y + Sc(2), Sc(4), Sc(4));
  C.Pen.Color := clFluentStroke;
  C.Brush.Color := clWhite;
  C.Ellipse(X - Sc(10), Y - Sc(10), X + Sc(10), Y + Sc(10));
  C.Pen.Color := clFluentAccent;
  C.Brush.Color := clFluentAccent;
  C.Ellipse(X - Sc(6), Y - Sc(6), X + Sc(6), Y + Sc(6));
end;

{ TWUIProgressBar }

constructor TWUIProgressBar.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 8);
end;

function TWUIProgressBar.XamlTag: string;
begin
  Result := 'ProgressBar';
end;

procedure TWUIProgressBar.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FIndeterminate then
    AttrBool(SB, 'IsIndeterminate', True);
end;

procedure TWUIProgressBar.SetIndeterminate(const Value: Boolean);
begin
  FIndeterminate := Value;
  if IsLive then
    (Peer as IProgressBar).IsIndeterminate := Value
  else
    Invalidate;
end;

procedure TWUIProgressBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Y, X: Integer;
begin
  Y := (R.Top + R.Bottom) div 2;
  C.Pen.Color := clFluentStrokeStr;
  C.Brush.Color := clFluentStrokeStr;
  C.Rectangle(R.Left, Y, R.Right, Y + 1);
  if FIndeterminate then
    X := R.Left + R.Width div 3
  else if FMax > FMin then
    X := R.Left + MulDiv(R.Width, EnsureRange(FPosition, FMin, FMax) - FMin, FMax - FMin)
  else
    X := R.Left;
  C.Pen.Color := clFluentAccent;
  C.Brush.Color := clFluentAccent;
  C.RoundRect(R.Left, Y - Sc(2), X, Y + Sc(2), Sc(3), Sc(3));
end;

{ TWUIProgressRing }

constructor TWUIProgressRing.Create(AOwner: TComponent);
begin
  inherited;
  FActive := True;
  FIndeterminate := True;
  SetBounds(0, 0, 32, 32);
end;

function TWUIProgressRing.XamlTag: string;
begin
  Result := 'ProgressRing';
end;

procedure TWUIProgressRing.WriteXamlAttributes(SB: TStringBuilder);
begin
  AttrBool(SB, 'IsActive', FActive);
  AttrBool(SB, 'IsIndeterminate', FIndeterminate);
  Attr(SB, 'Maximum', '100');
  Attr(SB, 'Value', IntToStr(FPosition));
end;

procedure TWUIProgressRing.SetActive(const Value: Boolean);
begin
  FActive := Value;
  if IsLive then
    (Peer as IProgressRing).IsActive := Value
  else
    Invalidate;
end;

procedure TWUIProgressRing.SetIndeterminate(const Value: Boolean);
begin
  FIndeterminate := Value;
  if IsLive then
    (Peer as IProgressRing).IsIndeterminate := Value
  else
    Invalidate;
end;

procedure TWUIProgressRing.SetPosition(const Value: Integer);
begin
  FPosition := EnsureRange(Value, 0, 100);
  if IsLive then
    (Peer as IProgressRing).Value := FPosition
  else
    Invalidate;
end;

procedure TWUIProgressRing.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  S, Th: Integer;
  Box: TRect;
  Angle: Double;
begin
  if not FActive then
    Exit;
  S := System.Math.Min(R.Width, R.Height);
  Th := System.Math.Max(2, S div 10);
  Box := Rect(R.Left + (R.Width - S) div 2, R.Top + (R.Height - S) div 2, 0, 0);
  Box.Right := Box.Left + S;
  Box.Bottom := Box.Top + S;
  InflateRect(Box, -Th div 2 - 1, -Th div 2 - 1);
  C.Brush.Style := bsClear;
  C.Pen.Width := Th;
  if not FIndeterminate then
  begin
    C.Pen.Color := clFluentStroke;
    C.Ellipse(Box);
  end;
  // Arc dans le sens horaire depuis midi
  if FIndeterminate then
    Angle := 0.75 * 2 * Pi
  else
    Angle := FPosition / 100 * 2 * Pi;
  if Angle > 0 then
  begin
    C.Pen.Color := clFluentAccent;
    var CX := (Box.Left + Box.Right) div 2;
    var CY := (Box.Top + Box.Bottom) div 2;
    var Rad := Box.Width / 2;
    if Angle >= 2 * Pi - 0.001 then
      C.Ellipse(Box)
    else
      C.Arc(Box.Left, Box.Top, Box.Right, Box.Bottom,
        CX + Round(Rad * Sin(Angle)), CY - Round(Rad * Cos(Angle)), CX, Box.Top);
  end;
  C.Pen.Width := 1;
end;

{ TWUIDatePicker }

const
  CalendarDisplayModes: array[TWUICalendarDisplayMode] of string = ('Month', 'Year', 'Decade');
  FirstDaysOfWeek: array[TWUIFirstDayOfWeek] of string = ('', 'Sunday', 'Monday', 'Tuesday',
    'Wednesday', 'Thursday', 'Friday', 'Saturday');

constructor TWUIDatePicker.Create(AOwner: TComponent);
begin
  inherited;
  FIsOutOfScopeEnabled := True;
  FIsTodayHighlighted := True;
  SetBounds(0, 0, 200, 32);
end;

function TWUIDatePicker.XamlTag: string;
begin
  Result := 'CalendarDatePicker';
end;

procedure TWUIDatePicker.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FDescription <> '' then
    Attr(SB, 'Description', FDescription);
  if FDateFormat <> '' then
    Attr(SB, 'DateFormat', FDateFormat);
  if FDayOfWeekFormat <> '' then
    Attr(SB, 'DayOfWeekFormat', FDayOfWeekFormat);
  if FDisplayMode <> cdmMonth then
    Attr(SB, 'DisplayMode', CalendarDisplayModes[FDisplayMode]);
  if FFirstDayOfWeek <> fdwDefault then
    Attr(SB, 'FirstDayOfWeek', FirstDaysOfWeek[FFirstDayOfWeek]);
  if FIsGroupLabelVisible then
    AttrBool(SB, 'IsGroupLabelVisible', True);
  if not FIsOutOfScopeEnabled then
    AttrBool(SB, 'IsOutOfScopeEnabled', False);
  if not FIsTodayHighlighted then
    AttrBool(SB, 'IsTodayHighlighted', False);
end;

procedure TWUIDatePicker.ApplyRange;
begin
  if not IsLive then
    Exit;
  if FMinDate <> 0 then
    (Peer as ICalendarDatePicker).MinDate := WUIDateToWinRT(FMinDate);
  if FMaxDate <> 0 then
    (Peer as ICalendarDatePicker).MaxDate := WUIDateToWinRT(FMaxDate);
end;

procedure TWUIDatePicker.PeerCreated;
begin
  ApplyRange;
  if FDate <> 0 then
    SetDate(FDate);
  (Peer as ICalendarDatePicker).add_DateChanged(TWUIDateChangedHandler.Create(
    procedure
    begin
      // OnChange : changement par l'utilisateur seulement, comme TDateTimePicker
      // (et TWUIDateSpinner, TWUITimePicker)
      var D := GetDate;
      if D <> FDate then
      begin
        FDate := D;
        if Assigned(FOnChange) then
          FOnChange(Self);
        ObserverValueChanged(True);
      end;
    end, Alive));
  (Peer as ICalendarDatePicker).add_Opened(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnOpened) then
        FOnOpened(Self);
    end, Alive));
  (Peer as ICalendarDatePicker).add_Closed(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnClosed) then
        FOnClosed(Self);
    end, Alive));
end;

function TWUIDatePicker.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUIDatePicker.SavePeerState;
begin
  FDate := GetDate;
end;

function TWUIDatePicker.GetDate: TDate;
var
  R: IReference_1__DateTime;
begin
  if not IsLive then
    Exit(FDate);
  R := (Peer as ICalendarDatePicker).Date;
  if R = nil then
    Result := 0
  else
    Result := WUIWinRTToDate(R.Value);
end;

procedure TWUIDatePicker.SetDate(const Value: TDate);
begin
  FDate := DateOf(Value);
  if IsLive then
  begin
    if FDate = 0 then
      (Peer as ICalendarDatePicker).Date := nil
    else
      (Peer as ICalendarDatePicker).Date :=
        TPropertyValue.CreateDateTime(WUIDateToWinRT(FDate)) as IReference_1__DateTime;
  end
  else
    Invalidate;
end;

function TWUIDatePicker.IsDateStored: Boolean;
begin
  Result := FDate <> 0;
end;

function TWUIDatePicker.IsEmpty: Boolean;
begin
  Result := Date = 0;
end;

procedure TWUIDatePicker.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIDatePicker.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIDatePicker.SetDescription(const Value: string);
begin
  // conception : la hauteur suit l'ajout ou le retrait du texte d'aide
  if (csDesigning in ComponentState) and not (csLoading in ComponentState) and
    ((FDescription = '') <> (Value = '')) then
    if Value <> '' then
      Height := Height + Sc(24)
    else
      Height := Height - Sc(24);
  FDescription := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).Description := WUIBoxString(Value)
  else
    Invalidate;
end;

procedure TWUIDatePicker.SetDateFormat(const Value: string);
begin
  FDateFormat := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).DateFormat := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIDatePicker.SetDayOfWeekFormat(const Value: string);
begin
  FDayOfWeekFormat := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).DayOfWeekFormat := TWindowsString(Value);
end;

procedure TWUIDatePicker.SetDisplayMode(const Value: TWUICalendarDisplayMode);
begin
  FDisplayMode := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).DisplayMode := CalendarViewDisplayMode(Ord(Value));
end;

procedure TWUIDatePicker.SetFirstDayOfWeek(const Value: TWUIFirstDayOfWeek);
begin
  FFirstDayOfWeek := Value;
  // fdwDefault : la valeur de la langue n'est connue qu'à la création du contrôle
  if IsLive and (Value <> fdwDefault) then
    (Peer as ICalendarDatePicker).FirstDayOfWeek := Winapi.Globalization.DayOfWeek(Ord(Value) - 1);
end;

procedure TWUIDatePicker.SetIsGroupLabelVisible(const Value: Boolean);
begin
  FIsGroupLabelVisible := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).IsGroupLabelVisible := Value;
end;

procedure TWUIDatePicker.SetIsOutOfScopeEnabled(const Value: Boolean);
begin
  FIsOutOfScopeEnabled := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).IsOutOfScopeEnabled := Value;
end;

procedure TWUIDatePicker.SetIsTodayHighlighted(const Value: Boolean);
begin
  FIsTodayHighlighted := Value;
  if IsLive then
    (Peer as ICalendarDatePicker).IsTodayHighlighted := Value;
end;

procedure TWUIDatePicker.SetMinDate(const Value: TDate);
begin
  FMinDate := DateOf(Value);
  ApplyRange;
end;

procedure TWUIDatePicker.SetMaxDate(const Value: TDate);
begin
  FMaxDate := DateOf(Value);
  ApplyRange;
end;

function TWUIDatePicker.GetIsCalendarOpen: Boolean;
begin
  Result := IsLive and (Peer as ICalendarDatePicker).IsCalendarOpen;
end;

procedure TWUIDatePicker.SetIsCalendarOpen(const Value: Boolean);
begin
  if IsLive then
    (Peer as ICalendarDatePicker).IsCalendarOpen := Value;
end;

procedure TWUIDatePicker.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  TR: TRect;
begin
  PaintHeader(C, R, FHeader);
  R.Width := System.Math.Min(R.Width, Sc(200));
  // texte d'aide sous le champ (Description)
  if (FDescription <> '') and (R.Height >= Sc(32 + 20)) then
  begin
    PaintText(C, Rect(R.Left, R.Top + Sc(36), ClientWidth, R.Bottom), FDescription,
      clFluentTextSec, 12, False, DT_LEFT or DT_TOP or DT_SINGLELINE);
    R.Bottom := R.Top + Sc(32);
  end;
  PaintBox(C, R, clFluentFill, clFluentStroke);
  TR := R;
  InflateRect(TR, -Sc(11), 0);
  if FDate <> 0 then
    PaintText(C, TR, FormatDateTime(FormatSettings.ShortDateFormat, FDate), clFluentText)
  else
    PaintText(C, TR, IfThen(FTextHint <> '', FTextHint, XT(sPickDate)), clFluentTextSec);
  PaintGlyph(C, Rect(R.Right - Sc(36), R.Top, R.Right - Sc(4), R.Bottom), #$E787, clFluentTextSec, 14);
end;

{ TWUINumberBox }

constructor TWUINumberBox.Create(AOwner: TComponent);
begin
  inherited;
  FIncrement := 1;
  FSpinButtons := sbInline;
  FDecimals := -1;
  SetBounds(0, 0, 160, 32);
end;

procedure TWUINumberBox.SetDecimals(const Value: Integer);
begin
  // borné à 10 : au-delà, 1/10^-n n'est plus un entier exact en double et
  // IncrementNumberRounder refuse le pas (E_INVALIDARG)
  FDecimals := System.Math.Max(-1, System.Math.Min(Value, 10));
  if IsLive then
    ApplyFormat
  else
    Invalidate;
end;

// Format natif : DecimalFormatter (FractionDigits décimales, sans séparateur de
// milliers) arrondi au pas 10^-Decimals ; Decimals = -1 : formateur par défaut
procedure TWUINumberBox.ApplyFormat;
begin
  var NB := Peer as INumberBox;
  if FNativeFormatter = nil then
    FNativeFormatter := NB.NumberFormatter;
  if FDecimals < 0 then
  begin
    NB.NumberFormatter := FNativeFormatter as NumberFormatting_INumberFormatter2;
    Exit;
  end;
  // classe activée par son nom : TNumberFormatting_DecimalFormatter.Create de la RTL
  // active un PermilleFormatter (même interface instanciable : 1 affiché « 1000 ‰ »)
  var Options := WUIActivateClass('Windows.Globalization.NumberFormatting.DecimalFormatter')
    as NumberFormatting_INumberFormatterOptions;
  Options.IntegerDigits := 1;
  Options.FractionDigits := FDecimals;
  Options.IsGrouped := False;
  try
    var Rounder := TNumberFormatting_IncrementNumberRounder.Create;
    Rounder.Increment := Power(10, -FDecimals);
    Rounder.RoundingAlgorithm := NumberFormatting_RoundingAlgorithm.RoundHalfAwayFromZero;
    (Options as NumberFormatting_INumberRounderOption).NumberRounder := Rounder as NumberFormatting_INumberRounder;
  except
    // pas refusé : formateur sans arrondi au pas (FractionDigits reste appliqué)
  end;
  NB.NumberFormatter := Options as NumberFormatting_INumberFormatter2;
end;

function TWUINumberBox.XamlTag: string;
begin
  Result := 'NumberBox';
end;

function TWUINumberBox.HasRange: Boolean;
begin
  Result := FMax > FMin;
end;

procedure TWUINumberBox.WriteXamlAttributes(SB: TStringBuilder);
const
  Modes: array[TWUISpinButtons] of string = ('Hidden', 'Compact', 'Inline');
begin
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if HasRange then
  begin
    AttrFloat(SB, 'Minimum', FMin);
    AttrFloat(SB, 'Maximum', FMax);
  end;
  AttrFloat(SB, 'SmallChange', FIncrement);
  AttrFloat(SB, 'LargeChange', FIncrement * 10);
  AttrFloat(SB, 'Value', FValue);
  Attr(SB, 'SpinButtonPlacementMode', Modes[FSpinButtons]);
  Attr(SB, 'ValidationMode', 'InvalidInputOverwritten');
end;

// Bornes posées ensemble (Min et Max réglés l'un après l'autre, dans n'importe quel
// ordre) ; sans plage (Max <= Min) : celles de WinUI, sans limite
procedure TWUINumberBox.ApplyRange;
begin
  var NB := Peer as INumberBox;
  CodeChange(
    procedure
    begin
      NB.Minimum := -MaxDouble;
      if HasRange then
      begin
        NB.Maximum := FMax;
        NB.Minimum := FMin;
      end
      else
        NB.Maximum := MaxDouble;
    end);
end;

procedure TWUINumberBox.PeerCreated;
begin
  // Le parseur XAML lit les nombres en simple précision (19.9 -> 19.89999962) :
  // bornes, valeur et pas réappliqués en double précision.
  var NB := Peer as INumberBox;
  NB.SmallChange := FIncrement;
  NB.LargeChange := FIncrement * 10;
  if FDecimals >= 0 then
    ApplyFormat;
  ApplyRange;
  // Pas de NB dans les méthodes anonymes : capturé, il serait gardé par le cadre
  // commun à celle de ValueChanged, que l'élément natif garde (cycle : le contrôle
  // natif et ses gestionnaires n'étaient jamais libérés)
  CodeChange(
    procedure
    begin
      (Peer as INumberBox).Value := FValue;
    end);
  NB.add_ValueChanged(TWUINumberChangedHandler.Create(
    procedure
    begin
      var V := GetValue;
      var User := IsUserChange and not SameValue(V, FValue);
      FValue := V;
      if Assigned(FOnChange) then
        FOnChange(Self);
      if User then
        ObserverValueChanged(True);
    end, Alive));
end;

function TWUINumberBox.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

procedure TWUINumberBox.SavePeerState;
begin
  FValue := GetValue;
  FNativeFormatter := nil;   // celui du prochain contrôle WinUI
end;

function TWUINumberBox.GetValue: Double;
begin
  if not IsLive then
    Exit(FValue);
  Result := (Peer as INumberBox).Value;
  if IsNan(Result) then // champ vide
    Result := 0;
end;

procedure TWUINumberBox.SetValue(const Value: Double);
begin
  FValue := Value;
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as INumberBox).Value := Value;
      end)
  else
    Invalidate;
end;

procedure TWUINumberBox.SetMin(const Value: Double);
begin
  FMin := Value;
  if IsLive then
    ApplyRange;
  Invalidate;
end;

procedure TWUINumberBox.SetMax(const Value: Double);
begin
  FMax := Value;
  if IsLive then
    ApplyRange;
  Invalidate;
end;

procedure TWUINumberBox.SetIncrement(const Value: Double);
begin
  FIncrement := Value;
  if IsLive then
  begin
    (Peer as INumberBox).SmallChange := Value;
    (Peer as INumberBox).LargeChange := Value * 10;
  end;
end;

procedure TWUINumberBox.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUINumberBox.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUINumberBox.SetSpinButtons(const Value: TWUISpinButtons);
begin
  FSpinButtons := Value;
  if IsLive then
    (Peer as INumberBox).SpinButtonPlacementMode := NumberBoxSpinButtonPlacementMode(Ord(Value))
  else
    Invalidate;
end;

function TWUINumberBox.IsValueStored: Boolean;
begin
  Result := FValue <> 0;
end;

function TWUINumberBox.IsMinStored: Boolean;
begin
  Result := FMin <> 0;
end;

function TWUINumberBox.IsMaxStored: Boolean;
begin
  Result := FMax <> 0;
end;

function TWUINumberBox.IsIncrementStored: Boolean;
begin
  Result := FIncrement <> 1;
end;

procedure TWUINumberBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  TR: TRect;
  X: Integer;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  C.Pen.Color := clFluentStrokeStr;
  C.MoveTo(R.Left + Sc(2), R.Bottom - 1);
  C.LineTo(R.Right - Sc(2), R.Bottom - 1);
  X := R.Right;
  case FSpinButtons of
    sbInline:
      begin
        PaintGlyph(C, Rect(X - Sc(36), R.Top, X - Sc(4), R.Bottom), #$E70D, clFluentTextSec, 12);
        PaintGlyph(C, Rect(X - Sc(68), R.Top, X - Sc(36), R.Bottom), #$E70E, clFluentTextSec, 12);
        X := X - Sc(68);
      end;
    sbCompact:
      begin
        PaintGlyph(C, Rect(X - Sc(32), R.Top, X - Sc(4), R.Bottom), #$EC8F, clFluentTextSec, 12);
        X := X - Sc(32);
      end;
  end;
  TR := Rect(R.Left + Sc(11), R.Top, X, R.Bottom);
  if FDecimals >= 0 then
    PaintText(C, TR, FloatToStrF(FValue, ffFixed, 15, FDecimals), clFluentText)
  else
    PaintText(C, TR, FloatToStr(FValue), clFluentText);
end;

{ TWUIHyperlink }

constructor TWUIHyperlink.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csSetCaption];
  SetBounds(0, 0, 120, 32);
end;

function TWUIHyperlink.XamlTag: string;
begin
  Result := 'HyperlinkButton';
end;

procedure TWUIHyperlink.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Content', Caption);
  Attr(SB, 'HorizontalContentAlignment', 'Left');
  if FURL <> '' then
    Attr(SB, 'NavigateUri', FURL);
end;

procedure TWUIHyperlink.PeerCreated;
begin
  (Peer as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      Click;
    end, Alive));
end;

procedure TWUIHyperlink.CaptionChanged;
begin
  (Peer as IContentControl).Content := WUIBoxString(Caption);
end;

procedure TWUIHyperlink.SetURL(const Value: string);
begin
  FURL := Value;
  if IsLive then
  begin
    if Value = '' then
      (Peer as IHyperlinkButton).NavigateUri := nil
    else
      (Peer as IHyperlinkButton).NavigateUri := TUri.CreateUri(TWindowsString(Value));
  end;
end;

procedure TWUIHyperlink.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  InflateRect(R, -Sc(11), 0);
  PaintText(C, R, Caption, clFluentAccent);
end;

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

constructor TWUICustomContainer.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csAcceptsControls];
end;

function TWUICustomContainer.HostName: string;
begin
  Result := XamlName() + '__host';
end;

procedure TWUICustomContainer.WriteChildControlsXaml(SB: TStringBuilder);
begin
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIControl then
      TWUIControl(Controls[I]).BuildXaml(SB);
end;

procedure TWUICustomContainer.WriteChildrenXaml(SB: TStringBuilder);
begin
  SB.Append('<Grid');
  Attr(SB, 'x:Name', HostName);
  SB.Append('>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
end;

procedure TWUICustomContainer.CaptureDesign;
begin
  inherited;
  WUICaptureChildren(Self);
end;

procedure TWUICustomContainer.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
begin
  inherited;
  if Peer = nil then
    Exit;
  var HostInsp := Scope.FindName(TWindowsString(HostName()));
  if HostInsp = nil then
    Exit;
  FChildHost := HostInsp as IPanel;
  (HostInsp as IFrameworkElement).add_SizeChanged(TWUISizeChangedHandler.Create(
    procedure(W, H: Double)
    begin
      RequestLayout;
    end, Alive));
  WUIAttachChildren(Self, Scope);
  ChildrenAttached;
end;

procedure TWUICustomContainer.ChildrenAttached;
begin
end;

procedure TWUICustomContainer.DetachPeer;
begin
  WUIDetachChildren(Self);
  FChildHost := nil;
  inherited;
end;

function TWUICustomContainer.DesignContentOffset: TPointF;
begin
  Result := PointF(0, 0);
end;

function TWUICustomContainer.DesignClientSize: TSizeF;
var
  O: TPointF;
begin
  O := DesignContentOffset;
  Result := TSizeF.Create(Max(0, DesignRect.Width - O.X), Max(0, DesignRect.Height - O.Y));
end;

function TWUICustomContainer.LiveClientSize(const AOuter: TSizeF): TSizeF;
begin
  Result := AOuter;
end;

function TWUICustomContainer.DesignChildBackColor: TColor;
begin
  Result := clNone;
end;

function TWUICustomContainer.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
begin
  Result := False;
end;

{ TWUIPanel }

constructor TWUIPanel.Create(AOwner: TComponent);
begin
  inherited;   // Background : clDefault (TWUIControl)
  SetBounds(0, 0, 300, 200);
end;

function TWUIPanel.XamlTag: string;
begin
  Result := 'Border';
end;

function TWUIPanel.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIPanel.WriteXamlAttributes(SB: TStringBuilder);
begin
  // Background choisi : remplace le fond du style (un attribut XAML ne peut figurer
  // qu'une fois). clNone : Transparent (WUIColorXaml) ; une autre couleur est
  // réécrite à l'identique par WriteCommonAttributes (couleurs de TWUIControl)
  if FBackground <> clDefault then
    Attr(SB, 'Background', WUIColorXaml(FBackground));
  case FPanelStyle of
    psCard:
      begin
        if FBackground = clDefault then
          Attr(SB, 'Background', '{ThemeResource CardBackgroundFillColorDefaultBrush}');
        Attr(SB, 'CornerRadius', '8');
      end;
    psLayer:
      begin
        if FBackground = clDefault then
          Attr(SB, 'Background', '{ThemeResource LayerFillColorDefaultBrush}');
        Attr(SB, 'CornerRadius', '8');
      end;
  end;
end;

procedure TWUIPanel.WriteXamlContent(SB: TStringBuilder);
begin
  // Carte / calque : le trait (1 DIP) est une Border superposée, hors de la mise en
  // page : la zone des enfants est toute la zone client VCL. Un BorderThickness sur la
  // racine la réduirait d'un trait arrondi au pixel (1,333 DIP à 150 %), qu'aucune
  // marge fixe ne compense : un enfant alClient ou ancré en bas serait rogné
  if FPanelStyle in [psCard, psLayer] then
    SB.Append('<Grid><Border BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}"' +
      ' BorderThickness="1" CornerRadius="8" IsHitTestVisible="False"/>');
  // AutoScroll : défilement vertical natif ; la zone des enfants ne descend pas sous la
  // hauteur du contenu (LiveClientSize)
  if FAutoScroll then
    SB.Append('<ScrollViewer HorizontalScrollMode="Disabled" HorizontalScrollBarVisibility="Disabled"' +
      ' VerticalScrollMode="Enabled" VerticalScrollBarVisibility="Auto" ZoomMode="Disabled">');
  SB.Append('<Grid');
  Attr(SB, 'x:Name', HostName);
  if FAutoScroll then
    AttrFloat(SB, 'MinHeight', ContentHeight);
  SB.Append('>');
  WriteChildControlsXaml(SB);
  SB.Append('</Grid>');
  if FAutoScroll then
    SB.Append('</ScrollViewer>');
  if FPanelStyle in [psCard, psLayer] then
    SB.Append('</Grid>');
end;

// Hauteur du contenu (DIP) : ce que les enfants occupent réellement, pas la hauteur de
// conception du panneau (une page dessinée haute défilerait sans rien à montrer)
function TWUIPanel.ContentHeight: Single;
var
  PPI: Integer;
  PanelH, Pad, Need: Single;
  R: TRectF;
  C: Vcl.Controls.TControl;
begin
  PPI := CurrentPPI;
  if PPI <= 0 then
    PPI := 96;
  // rectangles de conception (DesignRect) : à l'exécution, les bornes VCL suivent la
  // taille de la fenêtre
  PanelH := DesignRect.Height;
  Pad := Padding.Bottom * 96 / PPI;
  Result := 0;
  for var I := 0 to ControlCount - 1 do
  begin
    C := Controls[I];
    if not ((C is TWUIControl) and C.Visible) then
      Continue;
    R := TWUIControl(C).DesignRect;
    case C.Align of
      // étirés sur la hauteur : n'imposent que leur haut et la marge du bas
      alClient, alLeft, alRight:
        Need := R.Top + (PanelH - R.Bottom);
      // collés en bas : leur hauteur et la marge du bas
      alBottom:
        Need := R.Height + (PanelH - R.Bottom);
    else
      if akBottom in C.Anchors then
        if akTop in C.Anchors then
          Need := R.Top + (PanelH - R.Bottom)
        else
          Need := R.Height + (PanelH - R.Bottom)
      else
        Need := R.Bottom + Pad;
    end;
    Result := Max(Result, Need);
  end;
end;

function TWUIPanel.DesignClientSize: TSizeF;
begin
  Result := inherited DesignClientSize;
  if FAutoScroll then
    Result.Height := Max(Result.Height, ContentHeight);
end;

// Défilement : le contenu garde au moins sa hauteur de conception, la fenêtre peut
// être moins haute
function TWUIPanel.LiveClientSize(const AOuter: TSizeF): TSizeF;
begin
  Result := AOuter;
  if FAutoScroll then
    Result.Height := Max(AOuter.Height, ContentHeight);
end;

procedure TWUIPanel.SetAutoScroll(const Value: Boolean);
begin
  if FAutoScroll = Value then
    Exit;
  FAutoScroll := Value;
  if IsLive then
    RecreatePeer;
end;

procedure TWUIPanel.PeerCreated;
begin
  inherited;
  // avant l'application des gabarits des contrôles du panneau (première mise en page)
  if FDensity = wdCompact then
    WUISetCompactResources(Element, True);
  if FStyleName <> '' then
    WUIApplyScopeStyle(Element, FStyleName);
end;

function TWUIPanel.WUIStyleName: string;
begin
  Result := FStyleName;
end;

procedure TWUIPanel.SetWinUIStyleName(const Value: string);
begin
  if FStyleName = Value then
    Exit;
  FStyleName := Value;
  if IsLive then
    WUIApplyScopeStyle(Element, Value)
  else if csDesigning in ComponentState then
    WUIRefreshDesignPreviews;
end;

procedure TWUIPanel.SetDensity(const Value: TWUIDensity);
begin
  if FDensity = Value then
    Exit;
  FDensity := Value;
  if IsLive then
  begin
    WUIDensityChanged(Self);   // hauteurs d'une ligne (32 ou 24), comme au designer
    RecreatePeer;   // contrôles recréés avec le gabarit de la nouvelle densité
  end
  else if (csDesigning in ComponentState) and not (csLoading in ComponentState) then
    WUIDensityChanged(Self);
end;

procedure TWUIPanel.SetPanelStyle(const Value: TWUIPanelStyle);
begin
  if FPanelStyle = Value then
    Exit;
  FPanelStyle := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

// Fenêtre affichée : pinceau posé sur le Border (clNone : transparent), sans recréer
// le panneau ; clDefault : panneau recréé avec le fond de son style
function TWUIPanel.GetBackground: TColor;
begin
  Result := FBackground;   // champ de TWUIControl (même unité)
end;

procedure TWUIPanel.SetBackground(const Value: TColor);
begin
  FBackground := Value;
  if IsLive and (Value <> clDefault) then
    (Peer as IBorder).Background := WUISolidBrush(Value) as IBrush
  else if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIPanel.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Fill: TColor;
begin
  case FPanelStyle of
    psCard:  Fill := clFluentCard;
    psLayer: Fill := clFluentFillAlt;
  else
    Fill := clNone;
  end;
  if FBackground <> clDefault then
    Fill := FBackground;
  if Fill = clNone then
  begin
    if FPanelStyle <> psNone then
    begin
      C.Brush.Style := bsClear;
      C.Pen.Color := clFluentStroke;
      C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, Sc(16), Sc(16));
    end;
  end
  else if FPanelStyle = psNone then
    PaintBox(C, R, Fill, Fill, 0)
  else
    PaintBox(C, R, Fill, clFluentStroke, 8);
end;

{ TWUIInfoBar }

constructor TWUIInfoBar.Create(AOwner: TComponent);
begin
  inherited;
  FClosable := True;
  SetBounds(0, 0, 400, 52);
end;

function TWUIInfoBar.XamlTag: string;
begin
  Result := 'InfoBar';
end;

function TWUIInfoBar.UsesVisibility: Boolean;
begin
  Result := False;
end;

procedure TWUIInfoBar.WriteXamlAttributes(SB: TStringBuilder);
const
  Sev: array[TWUIInfoSeverity] of string = ('Informational', 'Success', 'Warning', 'Error');
begin
  AttrBool(SB, 'IsOpen', Visible);
  Attr(SB, 'Title', FTitle);
  Attr(SB, 'Message', FMessage);
  Attr(SB, 'Severity', Sev[FSeverity]);
  AttrBool(SB, 'IsClosable', FClosable);
end;

procedure TWUIInfoBar.VisibleChangedLive;
begin
  (Peer as IInfoBar).IsOpen := Visible;
end;

type
  TInfoBarClosedHandler = class(TWUIProcHandler, TypedEventHandler_2__IInfoBar__IInfoBarClosedEventArgs)
  public
    procedure Invoke(sender: IInfoBar; args: IInfoBarClosedEventArgs); safecall;
  end;

procedure TInfoBarClosedHandler.Invoke(sender: IInfoBar; args: IInfoBarClosedEventArgs);
begin
  Fire;
end;

procedure TWUIInfoBar.PeerCreated;
begin
  (Peer as IInfoBar).add_Closed(TInfoBarClosedHandler.Create(
    procedure
    begin
      // fermée par l'utilisateur (ou IsOpen := False) : Visible suit
      if Visible and IsLive and not (Peer as IInfoBar).IsOpen then
        Visible := False;
    end, Alive));
end;

procedure TWUIInfoBar.SetClosable(const Value: Boolean);
begin
  FClosable := Value;
  if IsLive then
    (Peer as IInfoBar).IsClosable := Value;
end;

procedure TWUIInfoBar.SetMessage(const Value: string);
begin
  FMessage := Value;
  if IsLive then
    (Peer as IInfoBar).Message := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIInfoBar.SetSeverity(const Value: TWUIInfoSeverity);
begin
  FSeverity := Value;
  if IsLive then
    (Peer as IInfoBar).Severity := InfoBarSeverity(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIInfoBar.SetTitle(const Value: string);
begin
  FTitle := Value;
  if IsLive then
    (Peer as IInfoBar).Title := TWindowsString(Value)
  else
    Invalidate;
end;

procedure TWUIInfoBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
const
  Fills: array[TWUIInfoSeverity] of TColor = (TColor($F6F6F6), TColor($D2F2DF), TColor($CEF4FF), TColor($E9E7FD));
  // succès : #0F7C10, légèrement différent de clFluentSuccess (gardé tel quel)
  Icons: array[TWUIInfoSeverity] of TColor = (clFluentAccentDefault, TColor($107C0F), clFluentCaution, clFluentCritical);
  Glyphs: array[TWUIInfoSeverity] of string = ('i', #$2713, '!', #$2715);
var
  IR: TRect;
begin
  PaintBox(C, R, Fills[FSeverity], clFluentStroke);
  IR := Rect(R.Left + Sc(16), R.Top + (R.Height - Sc(16)) div 2, R.Left + Sc(32), R.Top + (R.Height + Sc(16)) div 2);
  C.Brush.Color := Icons[FSeverity];
  C.Pen.Color := Icons[FSeverity];
  C.Ellipse(IR);
  PaintText(C, IR, Glyphs[FSeverity], clWhite, 10, True, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  R.Left := IR.Right + Sc(12);
  PaintText(C, R, FTitle, clFluentText, 14, True);
  R.Left := R.Left + C.TextWidth(FTitle) + Sc(12);
  PaintText(C, R, FMessage, clFluentText);
end;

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

function TWUIEdit.CompactHeight: Integer;
begin
  if IsMultiLine then
    Result := 0
  else
    Result := 24;
end;

function TWUIPasswordEdit.CompactHeight: Integer;
begin
  Result := 24;
end;

function TWUIComboBox.CompactHeight: Integer;
begin
  Result := 24;
end;

function TWUINumberBox.CompactHeight: Integer;
begin
  Result := 24;
end;

initialization
  // TWUINavigationView (WinUI.Navigation), TWUIPageControl et TWUITabSheet
  // (WinUI.Tabs) sont enregistrés par leur unité
  RegisterClasses([TWUILabel, TWUIButton, TWUIEdit, TWUIMemo, TWUIPasswordEdit,
    TWUICheckBox, TWUIRadioButton, TWUIToggleSwitch, TWUIComboBox, TWUIListBox,
    TWUISlider, TWUIProgressBar, TWUIPanel, TWUIInfoBar]);

finalization
  FreeAndNil(GSymbols);
  FreeAndNil(GGlyphOnly);
  FreeAndNil(GPendingExits);
  FreeAndNil(GPaletteCache);

end.
