{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Composition : couche visuelle de WinUI              }
{                                                       }
{*******************************************************}

unit WinUI.Composition;

// Couche de composition (Visual Layer) de WinUI 3 : chaque élément XAML a un Visual
// (ElementCompositionPreview.GetElementVisual) que le moteur de composition anime sur son
// propre fil, à la fréquence de l'écran, sans minuterie ni code Delphi pendant
// l'animation. WinUI.Motion couvre les transitions de XAML ; ici :
//   - animations d'expression : une propriété calculée en continu à partir d'autres
//     (position du pointeur, défilement, jeu de propriétés réglé par le code) ;
//   - animations par images clés, en boucle ou aller-retour ;
//   - ressorts (animation naturelle) : la valeur rejoint sa cible avec rebond ;
//   - projecteur : un dégradé radial de composition dont le centre suit le pointeur ;
//   - effets graphiques (Direct2D) : flou, saturation, décrits en Delphi
//     (IGraphicsEffect), appliqués à ce qui est derrière un élément (verre) ;
//   - ombres portées (DropShadow) qui grandissent quand l'élément se soulève ;
//   - manipulation avec inertie (InteractionTracker) : glisser à la souris ou au
//     doigt, molette, élan et butées calculés par le compositeur.
// Les recettes (WUIAddSpringHover, WUIAddPointerLight, WUIAddPointerFollow,
// WUIAddScrollParallax, WUISpin, WUIPulse) sont faites des briques ci-dessous.
// Animations réduites (WUIAnimationsEnabled de WinUI.Motion, réglage de Windows
// « Effets d'animation ») : images clés et ressorts posent aussitôt leur valeur
// d'arrivée (de repos pour une boucle) ; suivi du pointeur et défilement restent.
//
// Constaté avec le Windows App SDK 2.0 dans une fenêtre du kit :
//   - les lumières de composition (AmbientLight, PointLight) n'éclairent rien, ni le
//     contenu XAML ni un SpriteVisual : WUIAddPointerLight peint donc un dégradé ;
//   - ElementCompositionPreview.GetPointerPositionPropertySet reste à (0, 0) : la
//     position du pointeur vient donc de PointerMoved (WUITrackPointer), écrite dans un
//     jeu de propriétés que les expressions lisent.
//
// Attention : un élément anime soit par ses propriétés XAML (Translation, Scale,
// Rotation : WinUI.Motion, Zoom, Rotation des contrôles), soit par son Visual, pas les
// deux. WinUI refuse le mélange (E_ACCESSDENIED / exception).
//
// Les projections de la RTL (Winapi.Microsoft.UI.Composition) ne contiennent que les
// interfaces dont le XAML a besoin : les autres sont déclarées ici, avec les IID du
// Windows App SDK (Microsoft.UI.winmd).

interface

uses
  System.SysUtils, Winapi.Windows, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Foundation, Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Composition,
  Winapi.Microsoft.UI.Xaml, WinUI.Motion;

const
  // Microsoft.UI.Composition.AnimationIterationBehavior
  WUI_ITERATION_COUNT = 0;
  WUI_ITERATION_FOREVER = 1;
  // Microsoft.UI.Composition.AnimationDirection
  WUI_DIRECTION_NORMAL = 0;
  WUI_DIRECTION_REVERSE = 1;
  WUI_DIRECTION_ALTERNATE = 2;
  WUI_DIRECTION_ALTERNATE_REVERSE = 3;
  // Microsoft.UI.Composition.Interactions.InteractionSourceMode
  WUI_SOURCE_DISABLED = 0;
  WUI_SOURCE_INERTIA = 1;
  WUI_SOURCE_NO_INERTIA = 2;
  // Microsoft.UI.Composition.Interactions.VisualInteractionSourceRedirectionMode
  WUI_REDIRECT_OFF = 0;
  WUI_REDIRECT_TOUCHPAD = 1;
  WUI_REDIRECT_WHEEL = 2;
  WUI_REDIRECT_TOUCHPAD_WHEEL = 3;

type
  // --- Interfaces absentes de la RTL (ordre des méthodes = vtable du winmd) ---
  // Les objets renvoyés que le kit n'utilise pas sont typés IInspectable (même ABI).

  /// Microsoft.UI.Composition.ICompositor2 (lumières, ombres, animations implicites)
  ICompositor2 = interface(IInspectable)
  ['{A9FFEDAD-3982-576D-A38A-C888FF605819}']
    function CreateAmbientLight: IInspectable; safecall;
    function CreateAnimationGroup: IInspectable; safecall;
    function CreateBackdropBrush: IInspectable; safecall;
    function CreateDistantLight: IInspectable; safecall;
    function CreateDropShadow: IInspectable; safecall;
    function CreateImplicitAnimationCollection: IInspectable; safecall;
    function CreateLayerVisual: IInspectable; safecall;
    function CreateMaskBrush: IInspectable; safecall;
    function CreateNineGridBrush: IInspectable; safecall;
    function CreatePointLight: IInspectable; safecall;
    function CreateSpotLight: IInspectable; safecall;
    function CreateStepEasingFunction: IInspectable; overload; safecall;
    function CreateStepEasingFunction(stepCount: Integer): IInspectable; overload; safecall;
  end;

  /// Microsoft.UI.Composition.ICompositor4 (ressorts, dégradés)
  ICompositor4 = interface(IInspectable)
  ['{EE444BCA-735C-5CF2-B79D-A6DD46C16160}']
    function CreateColorGradientStop: IInspectable; overload; safecall;
    function CreateColorGradientStop(offset: Single; color: Color): IInspectable; overload; safecall;
    function CreateLinearGradientBrush: IInspectable; safecall;
    function CreateSpringScalarAnimation: IInspectable; safecall;
    function CreateSpringVector2Animation: IInspectable; safecall;
    function CreateSpringVector3Animation: IInspectable; safecall;
  end;

  /// Microsoft.UI.Composition.IKeyFrameAnimation : durée, répétition
  IKeyFrameAnimation = interface(IInspectable)
  ['{5A8F57F0-F059-5B47-B308-C4C80FC71248}']
    function get_DelayTime: TimeSpan; safecall;
    procedure put_DelayTime(value: TimeSpan); safecall;
    function get_Duration: TimeSpan; safecall;
    procedure put_Duration(value: TimeSpan); safecall;
    function get_IterationBehavior: Integer; safecall;
    procedure put_IterationBehavior(value: Integer); safecall;
    function get_IterationCount: Integer; safecall;
    procedure put_IterationCount(value: Integer); safecall;
    function get_KeyFrameCount: Integer; safecall;
    function get_StopBehavior: Integer; safecall;
    procedure put_StopBehavior(value: Integer); safecall;
    procedure InsertExpressionKeyFrame(normalizedProgressKey: Single; value: HSTRING); overload; safecall;
    procedure InsertExpressionKeyFrame(normalizedProgressKey: Single; value: HSTRING;
      easingFunction: ICompositionEasingFunction); overload; safecall;
  end;

  /// Microsoft.UI.Composition.IKeyFrameAnimation2 : sens (aller-retour)
  IKeyFrameAnimation2 = interface(IInspectable)
  ['{414692E5-8A7E-58EA-83E1-25CE475D9300}']
    function get_Direction: Integer; safecall;
    procedure put_Direction(value: Integer); safecall;
  end;

  /// Microsoft.UI.Composition.ICompositorWithRadialGradient
  ICompositorWithRadialGradient = interface(IInspectable)
  ['{FA4F8F7D-5CC7-5C9C-883B-FE878A2F3E30}']
    function CreateRadialGradientBrush: IInspectable; safecall;
  end;

  /// IVector<CompositionColorGradientStop> (IID calculé de l'interface paramétrée)
  IWUIColorStopVector = interface(IInspectable)
  ['{77FA9267-B867-5F77-8C02-7D85819D563B}']
    function GetAt(index: Cardinal): IInspectable; safecall;
    function get_Size: Cardinal; safecall;
    function GetView: IInspectable; safecall;
    function IndexOf(value: IInspectable; out index: Cardinal): Boolean; safecall;
    procedure SetAt(index: Cardinal; value: IInspectable); safecall;
    procedure InsertAt(index: Cardinal; value: IInspectable); safecall;
    procedure RemoveAt(index: Cardinal); safecall;
    procedure Append(value: IInspectable); safecall;
  end;

  /// Microsoft.UI.Composition.ICompositionGradientBrush (début de la vtable)
  ICompositionGradientBrush = interface(IInspectable)
  ['{9165D1FB-C738-5F44-ADDC-309EE071D588}']
    function get_AnchorPoint: Numerics_Vector2; safecall;
    procedure put_AnchorPoint(value: Numerics_Vector2); safecall;
    function get_CenterPoint: Numerics_Vector2; safecall;
    procedure put_CenterPoint(value: Numerics_Vector2); safecall;
    function get_ColorStops: IInspectable; safecall;   // collection : IWUIColorStopVector
  end;

  /// Microsoft.UI.Composition.ICompositionRadialGradientBrush
  ICompositionRadialGradientBrush = interface(IInspectable)
  ['{17662F3F-D351-5435-B3B4-EC26CEFECCC5}']
    function get_EllipseCenter: Numerics_Vector2; safecall;
    procedure put_EllipseCenter(value: Numerics_Vector2); safecall;
    function get_EllipseRadius: Numerics_Vector2; safecall;
    procedure put_EllipseRadius(value: Numerics_Vector2); safecall;
    function get_GradientOriginOffset: Numerics_Vector2; safecall;
    procedure put_GradientOriginOffset(value: Numerics_Vector2); safecall;
  end;

  /// Microsoft.UI.Composition.IScalarNaturalMotionAnimation
  IScalarNaturalMotionAnimation = interface(IInspectable)
  ['{903224B0-2DBE-56EB-B9EA-33D2E3113181}']
    function get_FinalValue: IReference_1__Single; safecall;
    procedure put_FinalValue(value: IReference_1__Single); safecall;
    function get_InitialValue: IReference_1__Single; safecall;
    procedure put_InitialValue(value: IReference_1__Single); safecall;
    function get_InitialVelocity: Single; safecall;
    procedure put_InitialVelocity(value: Single); safecall;
  end;

  /// Microsoft.UI.Composition.ISpringScalarNaturalMotionAnimation
  ISpringScalarNaturalMotionAnimation = interface(IInspectable)
  ['{6F720AFD-D3D0-5E78-9C2E-83092F6EA45E}']
    function get_DampingRatio: Single; safecall;
    procedure put_DampingRatio(value: Single); safecall;
    function get_Period: TimeSpan; safecall;
    procedure put_Period(value: TimeSpan); safecall;
  end;

  /// Microsoft.UI.Composition.ICompositionEffectSourceParameterFactory
  ICompositionEffectSourceParameterFactory = interface(IInspectable)
  ['{26185954-4489-5D0E-AE4D-7BC4BBBC6161}']
    function Create(name: HSTRING): IInspectable; safecall;
  end;

  /// ABI::Windows::Graphics::Effects::IGraphicsEffectD2D1Interop (COM, pas WinRT) : ce
  /// que le compositeur lit d'un effet (identifiant Direct2D, propriétés, sources).
  /// Les interfaces rendues le sont par pointeur (l'appelant n'initialise pas la sortie)
  IGraphicsEffectD2D1Interop = interface(IUnknown)
  ['{2FC57384-A068-44D7-A331-30982FCF7177}']
    function GetEffectId(out id: TGUID): HResult; stdcall;
    function GetNamedPropertyMapping(name: PWideChar; out index: Cardinal; out mapping: Integer): HResult; stdcall;
    function GetPropertyCount(out count: Cardinal): HResult; stdcall;
    function GetProperty(index: Cardinal; value: PPointer): HResult; stdcall;
    function GetSource(index: Cardinal; source: PPointer): HResult; stdcall;
    function GetSourceCount(out count: Cardinal): HResult; stdcall;
  end;

  /// Microsoft.UI.Composition.ICompositionShadow (marqueur)
  ICompositionShadow = interface(IInspectable)
  ['{176B8BB5-4DAE-59B2-B9A0-2499B243267C}']
  end;

  /// Microsoft.UI.Composition.IDropShadow
  IDropShadow = interface(IInspectable)
  ['{977095D2-265F-5F58-9789-CB7F85E98C9E}']
    function get_BlurRadius: Single; safecall;
    procedure put_BlurRadius(value: Single); safecall;
    function get_Color: Color; safecall;
    procedure put_Color(value: Color); safecall;
    function get_Mask: ICompositionBrush; safecall;
    procedure put_Mask(value: ICompositionBrush); safecall;
    function get_Offset: Numerics_Vector3; safecall;
    procedure put_Offset(value: Numerics_Vector3); safecall;
    function get_Opacity: Single; safecall;
    procedure put_Opacity(value: Single); safecall;
  end;

  /// Microsoft.UI.Composition.ISpriteVisual2 : ombre du Visual
  ISpriteVisual2 = interface(IInspectable)
  ['{3CB43662-9ECF-5128-850D-9EB8437774F0}']
    function get_Shadow: ICompositionShadow; safecall;
    procedure put_Shadow(value: ICompositionShadow); safecall;
  end;

  /// Microsoft.UI.Composition.Interactions.ICompositionInteractionSource (marqueur)
  ICompositionInteractionSource = interface(IInspectable)
  ['{711C72C0-C406-4A12-859B-B44F651AF046}']
  end;

  /// Microsoft.UI.Composition.Interactions.ICompositionInteractionSourceCollection
  ICompositionInteractionSourceCollection = interface(IInspectable)
  ['{9AA1B86B-B002-5E2E-BB2B-0E2C547445E1}']
    function get_Count: Integer; safecall;
    procedure Add(value: ICompositionInteractionSource); safecall;
    procedure Remove(value: ICompositionInteractionSource); safecall;
    procedure RemoveAll; safecall;
  end;

  /// Microsoft.UI.Composition.Interactions.IInteractionTracker : position (et échelle)
  /// d'une manipulation, inertie comprise ; lu par les expressions (« t.Position »)
  IInteractionTracker = interface(IInspectable)
  ['{02D8EC1F-8F04-505E-BD1E-47B2A204DE51}']
    function get_InteractionSources: IInspectable; safecall;
    function get_IsPositionRoundingSuggested: Boolean; safecall;
    function get_MaxPosition: Numerics_Vector3; safecall;
    procedure put_MaxPosition(value: Numerics_Vector3); safecall;
    function get_MaxScale: Single; safecall;
    procedure put_MaxScale(value: Single); safecall;
    function get_MinPosition: Numerics_Vector3; safecall;
    procedure put_MinPosition(value: Numerics_Vector3); safecall;
    function get_MinScale: Single; safecall;
    procedure put_MinScale(value: Single); safecall;
    function get_NaturalRestingPosition: Numerics_Vector3; safecall;
    function get_NaturalRestingScale: Single; safecall;
    function get_Owner: IInspectable; safecall;
    function get_Position: Numerics_Vector3; safecall;
    function get_PositionInertiaDecayRate: IInspectable; safecall;
    procedure put_PositionInertiaDecayRate(value: IInspectable); safecall;
    function get_PositionVelocityInPixelsPerSecond: Numerics_Vector3; safecall;
    function get_Scale: Single; safecall;
    function get_ScaleInertiaDecayRate: IInspectable; safecall;
    procedure put_ScaleInertiaDecayRate(value: IInspectable); safecall;
    function get_ScaleVelocityInPercentPerSecond: Single; safecall;
    procedure AdjustPositionXIfGreaterThanThreshold(adjustment: Single; positionThreshold: Single); safecall;
    procedure AdjustPositionYIfGreaterThanThreshold(adjustment: Single; positionThreshold: Single); safecall;
    procedure ConfigurePositionXInertiaModifiers(modifiers: IInspectable); safecall;
    procedure ConfigurePositionYInertiaModifiers(modifiers: IInspectable); safecall;
    procedure ConfigureScaleInertiaModifiers(modifiers: IInspectable); safecall;
    function TryUpdatePosition(value: Numerics_Vector3): Integer; safecall;
    function TryUpdatePositionBy(amount: Numerics_Vector3): Integer; safecall;
    function TryUpdatePositionWithAnimation(animation: ICompositionAnimation): Integer; safecall;
    function TryUpdatePositionWithAdditionalVelocity(velocityInPixelsPerSecond: Numerics_Vector3): Integer; safecall;
  end;

  /// Microsoft.UI.Composition.Interactions.IInteractionTrackerStatics
  IInteractionTrackerStatics = interface(IInspectable)
  ['{7AC9867A-E16E-56EF-9809-F6E404240F50}']
    function Create(compositor: ICompositor): IInspectable; safecall;
    function CreateWithOwner(compositor: ICompositor; owner: IInspectable): IInspectable; safecall;
  end;

  /// Microsoft.UI.Composition.Interactions.IVisualInteractionSource : entrée (doigt,
  /// pavé tactile, molette) prise par le compositeur sur un Visual
  IVisualInteractionSource = interface(IInspectable)
  ['{EA595C95-B9CB-5CD4-BB9C-4934FF329063}']
    function get_IsPositionXRailsEnabled: Boolean; safecall;
    procedure put_IsPositionXRailsEnabled(value: Boolean); safecall;
    function get_IsPositionYRailsEnabled: Boolean; safecall;
    procedure put_IsPositionYRailsEnabled(value: Boolean); safecall;
    function get_ManipulationRedirectionMode: Integer; safecall;
    procedure put_ManipulationRedirectionMode(value: Integer); safecall;
    function get_PositionXChainingMode: Integer; safecall;
    procedure put_PositionXChainingMode(value: Integer); safecall;
    function get_PositionXSourceMode: Integer; safecall;
    procedure put_PositionXSourceMode(value: Integer); safecall;
    function get_PositionYChainingMode: Integer; safecall;
    procedure put_PositionYChainingMode(value: Integer); safecall;
    function get_PositionYSourceMode: Integer; safecall;
    procedure put_PositionYSourceMode(value: Integer); safecall;
    function get_ScaleChainingMode: Integer; safecall;
    procedure put_ScaleChainingMode(value: Integer); safecall;
    function get_ScaleSourceMode: Integer; safecall;
    procedure put_ScaleSourceMode(value: Integer); safecall;
    function get_Source: IVisual; safecall;
    procedure TryRedirectForManipulation(pointerPoint: IPointerPoint); safecall;
  end;

  /// Microsoft.UI.Composition.Interactions.IVisualInteractionSourceStatics
  IVisualInteractionSourceStatics = interface(IInspectable)
  ['{5FC9C763-E2E5-530E-87CD-B93118ADE8A3}']
    function Create(source: IVisual): IInspectable; safecall;
  end;

  /// Paramètre nommé d'une expression : objet de composition (Visual, jeu de
  /// propriétés, lumière : WUIRef) ou nombre (WUIParam), lu dans l'expression sous ce nom
  TWUIExpressionRef = record
    Name: string;
    Target: IInspectable;   // nil : nombre Value
    Value: Single;
  end;

{ Accès }

/// Visual de l'élément (celui que XAML lui donne) ; nil si AElement est nil
function WUIElementVisual(const AElement: IUIElement): IVisual;
/// Compositeur de l'élément (fabrique des animations, lumières, jeux de propriétés)
function WUICompositor(const AElement: IUIElement): ICompositor;
/// Jeu de propriétés du pointeur sur AElement : « X » et « Y » (DIP, relatifs à
/// ARelativeTo, AElement si nil), écrits à chaque PointerMoved ; « Hover » : 1 quand le
/// pointeur est sur AElement, 0 sinon (une expression s'en sert pour revenir au repos,
/// ex. Lerp(repos, suivi, p.Hover)). ASmooth : les valeurs y vont par un ressort
function WUITrackPointer(const AElement: IUIElement; const ARelativeTo: IUIElement = nil;
  ASmooth: Boolean = False): ICompositionPropertySet;
/// Jeu de propriétés du défilement du ScrollViewer qui contient AElement :
/// « Translation » (Vector3, Y négatif quand on descend) ; nil s'il n'y en a pas
function WUIScrollSet(const AElement: IUIElement): ICompositionPropertySet;
/// Jeu de propriétés vide, à remplir par InsertScalar… puis lu par des expressions
function WUINewPropertySet(const AElement: IUIElement): ICompositionPropertySet;

{ Briques }

/// Paramètre d'expression : objet de composition (voir WUIExpression)
function WUIRef(const AName: string; const ATarget: IInspectable): TWUIExpressionRef;
/// Paramètre d'expression : nombre
function WUIParam(const AName: string; AValue: Single): TWUIExpressionRef;
/// Anime la propriété AProperty de ATarget (Visual, lumière, jeu de propriétés) par
/// l'expression AExpression, évaluée à chaque image. « this.Target » désigne ATarget.
/// Ex. WUIExpression(V, 'Opacity', '1 - p.Y / h', [WUIRef('p', Pointeur), WUIParam('h', 300)])
function WUIExpression(const ATarget: IInspectable; const AProperty, AExpression: string;
  const ARefs: array of TWUIExpressionRef): IExpressionAnimation;
/// Images clés réparties également de 0 à 1 (au moins deux valeurs), courbe linéaire
/// (AEase = False) ou Fluent. AForever : sans fin ; AAlternate : aller-retour
function WUIKeyFrames(const ATarget: IInspectable; const AProperty: string; const AValues: array of Single;
  ADurationMs: Integer; AForever: Boolean = True; AAlternate: Boolean = False;
  AEase: Boolean = False; ADelayMs: Integer = 0): IScalarKeyFrameAnimation;
/// Ressort : la propriété scalaire AProperty rejoint AValue avec un rebond.
/// ADamping : amortissement (0,2 : très élastique, 1 : sans rebond) ; APeriodMs : vitesse
procedure WUISpring(const ATarget: IInspectable; const AProperty: string; AValue: Single;
  ADamping: Single = 0.45; APeriodMs: Integer = 50);
/// Arrête l'animation de AProperty (la valeur reste celle du moment)
procedure WUIStopAnimation(const ATarget: IInspectable; const AProperty: string);
/// Point fixe de l'échelle et de la rotation au centre du Visual, suivi par expression
/// (l'élément peut changer de taille)
procedure WUICenterVisual(const AElement: IUIElement);
/// Translation de composition permise pour AElement (avant d'animer « Translation »)
procedure WUIEnableTranslation(const AElement: IUIElement);

{ Recettes }

/// Survol élastique : l'élément grossit sous le pointeur (AHover), se tasse à l'appui
/// (APressed) et revient en place, chaque fois avec un ressort
procedure WUIAddSpringHover(const AElement: IUIElement; AHover: Single = 1.04; APressed: Single = 0.96);
/// Projecteur : un SpriteVisual remplit ASurface (au-dessus de son contenu XAML :
/// ASurface doit être vide, le texte dans un panneau posé par-dessus), peint d'un
/// dégradé radial de ALightRgb ($RRGGBB, au centre) à ASurfaceRgb (au bord), de rayon
/// ARadius DIP ; le centre suit le pointeur sur ATrackOn (ASurface si nil), adouci par un
/// ressort, et revient au milieu à la sortie. Renvoie le pinceau (couleurs modifiables)
function WUIAddPointerLight(const ASurface: IUIElement; ASurfaceRgb: Cardinal; ALightRgb: Cardinal = $FFFFFF;
  const ATrackOn: IUIElement = nil; ARadius: Single = 140): ICompositionRadialGradientBrush;
/// AElement se déplace avec le pointeur quand il survole ASource : décalage du centre
/// de ASource multiplié par AFactor (0,1 : léger, négatif : à l'opposé), adouci par un
/// ressort, retour au centre à la sortie. Profondeur, effet d'aimant
procedure WUIAddPointerFollow(const AElement, ASource: IUIElement; AFactor: Single = 0.08);
/// Parallaxe : AElement défile à AFactor de la vitesse de son ScrollViewer (0,5 : deux
/// fois moins vite, 0 : fixe). Si l'élément n'est pas encore dans l'arbre visuel (avant
/// son chargement), le ScrollViewer est cherché à l'événement Loaded
procedure WUIAddScrollParallax(const AElement: IUIElement; AFactor: Single = 0.5);
/// Rotation continue d'un tour en ADurationMs (négatif : sens inverse)
procedure WUISpin(const AElement: IUIElement; ADurationMs: Integer = 1200);
/// Pulsation : l'échelle va de 1 à AScale et revient, sans fin
procedure WUIPulse(const AElement: IUIElement; AScale: Single = 1.08; ADurationMs: Integer = 900);
/// Arrête les animations des recettes sur AElement et remet son Visual à l'état normal
procedure WUIResetVisual(const AElement: IUIElement);

{ Effets graphiques (Direct2D, décrits en Delphi) }

/// Entrée d'un effet : paramètre nommé, relié ensuite à un pinceau
/// (ICompositionEffectBrush.SetSourceParameter)
function WUIEffectSource(const AName: string = 'source'): Effects_IGraphicsEffectSource;
/// Flou gaussien de ASource ; AAmount : écart type en DIP (0 : net). Propriété
/// animable « ANom.BlurAmount »
function WUIBlurEffect(const ASource: Effects_IGraphicsEffectSource; AAmount: Single;
  const AName: string = 'Blur'): Effects_IGraphicsEffect;
/// Saturation de ASource (0 : gris, 1 : inchangé, 2 : vif). Propriété animable
/// « ANom.Saturation »
function WUISaturationEffect(const ASource: Effects_IGraphicsEffectSource; AAmount: Single;
  const AName: string = 'Saturation'): Effects_IGraphicsEffect;
/// Pinceau d'un effet (chaîne d'effets) ; AAnimatable : propriétés réglables ensuite
/// par WUISetEffectValue ou une animation, ex. ['Blur.BlurAmount']
function WUIEffectBrush(const ACompositor: ICompositor; const AEffect: Effects_IGraphicsEffect;
  const AAnimatable: array of string): ICompositionEffectBrush;
/// Règle une propriété animable d'un pinceau d'effet (ex. 'Blur.BlurAmount')
procedure WUISetEffectValue(const ABrush: ICompositionEffectBrush; const AProperty: string; AValue: Single);
/// Verre : un SpriteVisual remplit AElement (au-dessus de son contenu XAML : AElement
/// doit être vide), peint de ce qui est derrière lui, flouté (ABlur, DIP) et saturé
/// (ASaturation). Propriétés animables : 'Blur.BlurAmount', 'Saturation.Saturation'
function WUIAddBackdropBlur(const AElement: IUIElement; ABlur: Single = 12;
  ASaturation: Single = 1.3): ICompositionEffectBrush;

{ Ombres }

/// Ombre portée rectangulaire de la taille de AHost : un SpriteVisual sans pinceau, dont
/// seule l'ombre se voit, remplit AHost (élément vide posé sous l'élément à ombrer, aux
/// mêmes dimensions). ARgb : couleur ($RRGGBB). Renvoie l'ombre (animable : BlurRadius,
/// Offset, Opacity)
function WUIAddDropShadow(const AHost: IUIElement; ABlurRadius: Single = 16; AOffsetY: Single = 6;
  AOpacity: Single = 0.35; ARgb: Cardinal = 0): IDropShadow;
/// Carte qui se soulève : au survol de ATarget, il monte de ALift DIP par un ressort et
/// l'ombre de AShadowHost (voir WUIAddDropShadow) grandit et s'adoucit ; il s'enfonce
/// à l'appui
procedure WUIAddShadowLift(const AShadowHost, ATarget: IUIElement; ALift: Single = 8);

{ Manipulations }

/// Défilement avec inertie sur ASurface, dont le contenu mesure AContentWidth ×
/// AContentHeight DIP (0 : pas de défilement sur cet axe) : position de 0 à contenu −
/// taille de la surface (suivie si la surface change de taille), dans un
/// InteractionTracker. Le doigt et le pavé tactile sont pris par le compositeur ; la
/// souris (glisser) et la molette sont relayées par le kit, avec l'élan du geste (la
/// molette seulement hors d'un ScrollViewer : sinon, c'est lui qui défile).
/// ASurface est découpée à ses bords. Les éléments suivent le tracker par expression :
/// WUIExpression(V, 'Translation', 'Vector3(x - t.Position.X, 0, 0)', [WUIRef('t', T), ...])
/// (après WUIEnableTranslation)
function WUIAddInertiaPan(const ASurface: IUIElement; AContentWidth: Single;
  AContentHeight: Single = 0): IInteractionTracker;

implementation

uses
  System.Math, Winapi.Microsoft.UI.Xaml.Media, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop;

// Gestionnaires : l'élément qui lève l'événement leur est passé (sender), ils ne le
// capturent pas. Une méthode anonyme qui capturerait l'élément sur lequel elle est
// abonnée formerait un cycle (élément -> délégué -> élément) : ni l'un ni l'autre ne
// serait jamais libéré. Un autre élément se garde par une référence faible (WUIWeakRef)

type
  TWUIPointerProc = reference to procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs);

  /// Gestionnaire d'événement pointeur qui appelle une procédure Delphi
  TWUIPointerHandler = class(TInspectableObject, Input_PointerEventHandler)
  private
    FProc: TWUIPointerProc;
  public
    constructor Create(const AProc: TWUIPointerProc);
    procedure Invoke(sender: IInspectable; e: Input_IPointerRoutedEventArgs); safecall;
  end;

  TWUIRoutedProc = reference to procedure(const ASender: IUIElement);

  /// Gestionnaire d'un événement routé (Loaded…) qui appelle une procédure Delphi
  TWUIRoutedHandler = class(TInspectableObject, RoutedEventHandler)
  private
    FProc: TWUIRoutedProc;
  public
    constructor Create(const AProc: TWUIRoutedProc);
    procedure Invoke(sender: IInspectable; e: IRoutedEventArgs); safecall;
  end;

constructor TWUIPointerHandler.Create(const AProc: TWUIPointerProc);
begin
  inherited Create;
  FProc := AProc;
end;

constructor TWUIRoutedHandler.Create(const AProc: TWUIRoutedProc);
begin
  inherited Create;
  FProc := AProc;
end;

procedure TWUIRoutedHandler.Invoke(sender: IInspectable; e: IRoutedEventArgs);
var
  El: IUIElement;
begin
  try
    if Supports(sender, IUIElement, El) then
      FProc(El);
  except
  end;
end;

procedure TWUIPointerHandler.Invoke(sender: IInspectable; e: Input_IPointerRoutedEventArgs);
var
  El: IUIElement;
begin
  // pas d'exception vers WinUI (safecall : elle deviendrait un échec de l'événement)
  try
    if Supports(sender, IUIElement, El) then
      FProc(El, e);
  except
  end;
end;

type
  /// Effet Direct2D décrit en Delphi : identifiant (CLSID), propriétés par index (noms
  /// pour les expressions), sources. Le compositeur le lit par IGraphicsEffectD2D1Interop
  TWUIGraphicsEffect = class(TInspectableObject, Effects_IGraphicsEffect, Effects_IGraphicsEffectSource,
    IGraphicsEffectD2D1Interop)
  private
    FName: string;
    FId: TGUID;
    FPropNames: TArray<string>;
    FProps: TArray<IInspectable>;
    FSources: TArray<Effects_IGraphicsEffectSource>;
  public
    constructor Create(const AId: TGUID; const AName: string; const APropNames: array of string;
      const AProps: array of IInspectable; const ASources: array of Effects_IGraphicsEffectSource);
    // IGraphicsEffect
    function get_Name: HSTRING; safecall;
    procedure put_Name(name: HSTRING); safecall;
    // IGraphicsEffectD2D1Interop
    function GetEffectId(out id: TGUID): HResult; stdcall;
    function GetNamedPropertyMapping(name: PWideChar; out index: Cardinal; out mapping: Integer): HResult; stdcall;
    function GetPropertyCount(out count: Cardinal): HResult; stdcall;
    function GetProperty(index: Cardinal; value: PPointer): HResult; stdcall;
    function GetSource(index: Cardinal; source: PPointer): HResult; stdcall;
    function GetSourceCount(out count: Cardinal): HResult; stdcall;
  end;

  /// IIterator<String> sur un tableau Delphi
  TWUIStringIterator = class(TInspectableObject, IIterator_1__HSTRING)
  private
    FItems: TArray<string>;
    FIndex: Integer;
  public
    constructor Create(const AItems: TArray<string>);
    function get_Current: HSTRING; safecall;
    function get_HasCurrent: Boolean; safecall;
    function MoveNext: Boolean; safecall;
    function GetMany(itemsSize: Cardinal; items: PHSTRING): Cardinal; safecall;
  end;

  /// IIterable<String> sur un tableau Delphi (propriétés animables d'un effet)
  TWUIStringIterable = class(TInspectableObject, IIterable_1__HSTRING)
  private
    FItems: TArray<string>;
  public
    constructor Create(const AItems: array of string);
    function First: IIterator_1__HSTRING; safecall;
  end;

const
  // GRAPHICS_EFFECT_PROPERTY_MAPPING_DIRECT : la valeur passe telle quelle
  EFFECT_MAPPING_DIRECT = 1;
  CLSID_D2D1GaussianBlur: TGUID = '{1FEB6D69-2FE6-4AC9-8C58-1D7F93E7A6A5}';
  CLSID_D2D1Saturation: TGUID = '{5CB2D9CF-327D-459F-A0CE-40C0B2086BF7}';

function NewHString(const S: string): HSTRING;
begin
  if Failed(WindowsCreateString(PWideChar(S), Length(S), Result)) then
    Result := 0;
end;

constructor TWUIGraphicsEffect.Create(const AId: TGUID; const AName: string; const APropNames: array of string;
  const AProps: array of IInspectable; const ASources: array of Effects_IGraphicsEffectSource);
begin
  inherited Create;
  FId := AId;
  FName := AName;
  SetLength(FPropNames, Length(APropNames));
  for var I := 0 to High(APropNames) do
    FPropNames[I] := APropNames[I];
  SetLength(FProps, Length(AProps));
  for var I := 0 to High(AProps) do
    FProps[I] := AProps[I];
  SetLength(FSources, Length(ASources));
  for var I := 0 to High(ASources) do
    FSources[I] := ASources[I];
end;

function TWUIGraphicsEffect.get_Name: HSTRING;
begin
  Result := NewHString(FName);
end;

procedure TWUIGraphicsEffect.put_Name(name: HSTRING);
begin
  FName := WindowsGetStringRawBuffer(name, nil);
end;

function TWUIGraphicsEffect.GetEffectId(out id: TGUID): HResult;
begin
  id := FId;
  Result := S_OK;
end;

function TWUIGraphicsEffect.GetNamedPropertyMapping(name: PWideChar; out index: Cardinal;
  out mapping: Integer): HResult;
begin
  for var I := 0 to High(FPropNames) do
    if SameText(FPropNames[I], name) then
    begin
      index := I;
      mapping := EFFECT_MAPPING_DIRECT;
      Exit(S_OK);
    end;
  Result := E_INVALIDARG;
end;

function TWUIGraphicsEffect.GetPropertyCount(out count: Cardinal): HResult;
begin
  count := Length(FProps);
  Result := S_OK;
end;

function TWUIGraphicsEffect.GetProperty(index: Cardinal; value: PPointer): HResult;
begin
  if (value = nil) or (Integer(index) > High(FProps)) then
    Exit(E_INVALIDARG);
  // l'appelant reçoit une référence (il la libérera)
  FProps[index]._AddRef;
  value^ := Pointer(FProps[index]);
  Result := S_OK;
end;

function TWUIGraphicsEffect.GetSource(index: Cardinal; source: PPointer): HResult;
begin
  if (source = nil) or (Integer(index) > High(FSources)) then
    Exit(E_INVALIDARG);
  FSources[index]._AddRef;
  source^ := Pointer(FSources[index]);
  Result := S_OK;
end;

function TWUIGraphicsEffect.GetSourceCount(out count: Cardinal): HResult;
begin
  count := Length(FSources);
  Result := S_OK;
end;

constructor TWUIStringIterator.Create(const AItems: TArray<string>);
begin
  inherited Create;
  FItems := AItems;
end;

function TWUIStringIterator.get_Current: HSTRING;
begin
  if FIndex > High(FItems) then
    Exit(0);
  Result := NewHString(FItems[FIndex]);
end;

function TWUIStringIterator.get_HasCurrent: Boolean;
begin
  Result := FIndex <= High(FItems);
end;

function TWUIStringIterator.MoveNext: Boolean;
begin
  if FIndex <= High(FItems) then
    Inc(FIndex);
  Result := FIndex <= High(FItems);
end;

function TWUIStringIterator.GetMany(itemsSize: Cardinal; items: PHSTRING): Cardinal;
begin
  Result := 0;
  while (Result < itemsSize) and (FIndex <= High(FItems)) do
  begin
    items^ := NewHString(FItems[FIndex]);
    Inc(items);
    Inc(FIndex);
    Inc(Result);
  end;
end;

constructor TWUIStringIterable.Create(const AItems: array of string);
begin
  inherited Create;
  SetLength(FItems, Length(AItems));
  for var I := 0 to High(AItems) do
    FItems[I] := AItems[I];
end;

function TWUIStringIterable.First: IIterator_1__HSTRING;
begin
  Result := TWUIStringIterator.Create(FItems);
end;

function Vector3(X, Y, Z: Single): Numerics_Vector3;
begin
  Result.X := X;
  Result.Y := Y;
  Result.Z := Z;
end;

function Ms(AMs: Integer): TimeSpan;
begin
  Result.Duration := Int64(Max(AMs, 0)) * 10000;   // unités de 100 ns
end;

function AsObject(const ATarget: IInspectable): ICompositionObject;
begin
  if not Supports(ATarget, ICompositionObject, Result) then
    raise EArgumentException.Create('WinUI.Composition : objet de composition attendu');
end;

{ Accès }

function WUIElementVisual(const AElement: IUIElement): IVisual;
begin
  Result := nil;
  if AElement <> nil then
    Result := THosting_ElementCompositionPreview.GetElementVisual(AElement);
end;

function WUICompositor(const AElement: IUIElement): ICompositor;
begin
  Result := (WUIElementVisual(AElement) as ICompositionObject).Compositor;
end;

// Valeur suivie par WUITrackPointer : au ressort (ASpring) ou directement
procedure SetTrackValue(const APs: ICompositionPropertySet; const AName: string; AValue: Single;
  ASmooth, ASpring: Boolean);
begin
  if ASmooth and ASpring then
    WUISpring(APs, AName, AValue, 0.7, 60)
  else
  begin
    WUIStopAnimation(APs, AName);
    APs.InsertScalar(TWindowsString(AName), AValue);
  end;
end;

function WUITrackPointer(const AElement, ARelativeTo: IUIElement; ASmooth: Boolean): ICompositionPropertySet;
var
  RelWeak: IInterface;
begin
  // repère : l'élément lui-même (sender) ou un autre, tenu par une référence faible
  RelWeak := nil;
  if (ARelativeTo <> nil) and (ARelativeTo <> AElement) then
    RelWeak := WUIWeakRef(ARelativeTo);
  var Ps := WUINewPropertySet(AElement);
  Ps.InsertScalar(TWindowsString('X'), 0);
  Ps.InsertScalar(TWindowsString('Y'), 0);
  Ps.InsertScalar(TWindowsString('Hover'), 0);
  var Inside := False;
  AElement.add_PointerMoved(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    var
      Rel: IUIElement;
    begin
      Rel := ASender;
      if RelWeak <> nil then
        if not Supports(WUIResolveWeak(RelWeak), IUIElement, Rel) then
          Exit;   // repère détruit
      var Pt := E.GetCurrentPoint(Rel).Position;
      // à l'entrée, la position saute au pointeur : seul « Hover » glisse de 0 à 1
      SetTrackValue(Ps, 'X', Pt.X, ASmooth, Inside);
      SetTrackValue(Ps, 'Y', Pt.Y, ASmooth, Inside);
      if not Inside then
      begin
        Inside := True;
        SetTrackValue(Ps, 'Hover', 1, ASmooth, True);
      end;
    end));
  AElement.add_PointerExited(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      Inside := False;
      SetTrackValue(Ps, 'Hover', 0, ASmooth, True);
    end));
  Result := Ps;
end;

function WUIScrollSet(const AElement: IUIElement): ICompositionPropertySet;
var
  Cur: IDependencyObject;
  Sv: IScrollViewer;
begin
  Result := nil;
  if AElement = nil then
    Exit;
  Cur := AElement as IDependencyObject;
  while Cur <> nil do
  begin
    Cur := TVisualTreeHelper.GetParent(Cur);
    if Supports(Cur, IScrollViewer, Sv) then
      Exit(THosting_ElementCompositionPreview.GetScrollViewerManipulationPropertySet(Sv));
  end;
end;

function WUINewPropertySet(const AElement: IUIElement): ICompositionPropertySet;
begin
  Result := WUICompositor(AElement).CreatePropertySet;
end;

{ Briques }

function WUIRef(const AName: string; const ATarget: IInspectable): TWUIExpressionRef;
begin
  Result.Name := AName;
  Result.Target := ATarget;
  Result.Value := 0;
end;

function WUIParam(const AName: string; AValue: Single): TWUIExpressionRef;
begin
  Result.Name := AName;
  Result.Target := nil;
  Result.Value := AValue;
end;

function WUIExpression(const ATarget: IInspectable; const AProperty, AExpression: string;
  const ARefs: array of TWUIExpressionRef): IExpressionAnimation;
var
  Obj: ICompositionObject;
  Anim: ICompositionAnimation;
begin
  Obj := AsObject(ATarget);
  Result := Obj.Compositor.CreateExpressionAnimation(TWindowsString(AExpression));
  Anim := Result as ICompositionAnimation;
  // paramètres posés avant le démarrage : une animation démarrée n'en relit pas
  for var R in ARefs do
    if R.Target <> nil then
      Anim.SetReferenceParameter(TWindowsString(R.Name), AsObject(R.Target))
    else
      Anim.SetScalarParameter(TWindowsString(R.Name), R.Value);
  Obj.StartAnimation(TWindowsString(AProperty), Anim);
end;

function WUIKeyFrames(const ATarget: IInspectable; const AProperty: string; const AValues: array of Single;
  ADurationMs: Integer; AForever, AAlternate, AEase: Boolean; ADelayMs: Integer): IScalarKeyFrameAnimation;
var
  Obj: ICompositionObject;
  Ease: ICompositionEasingFunction;
  P1, P2: Numerics_Vector2;
begin
  if Length(AValues) < 2 then
    raise EArgumentException.Create('WUIKeyFrames : deux valeurs au moins');
  Obj := AsObject(ATarget);
  var C := Obj.Compositor;
  if AEase then
  begin
    // courbe d'animation Fluent (FastOutSlowIn)
    P1.X := 0.1; P1.Y := 0.9;
    P2.X := 0.2; P2.Y := 1;
    Ease := C.CreateCubicBezierEasingFunction(P1, P2) as ICompositionEasingFunction;
  end
  else
    Ease := C.CreateLinearEasingFunction as ICompositionEasingFunction;
  Result := C.CreateScalarKeyFrameAnimation;
  if not WUIAnimationsEnabled then
  begin
    // animations réduites : la valeur de repos (boucle) ou d'arrivée, aussitôt
    if AForever then
      Result.InsertKeyFrame(1, AValues[0], Ease)
    else
      Result.InsertKeyFrame(1, AValues[High(AValues)], Ease);
    (Result as IKeyFrameAnimation).put_Duration(Ms(1));
    Obj.StartAnimation(TWindowsString(AProperty), Result as ICompositionAnimation);
    Exit;
  end;
  for var I := 0 to High(AValues) do
    Result.InsertKeyFrame(I / High(AValues), AValues[I], Ease);
  var K := Result as IKeyFrameAnimation;
  K.put_Duration(Ms(ADurationMs));
  K.put_DelayTime(Ms(ADelayMs));
  if AForever then
    K.put_IterationBehavior(WUI_ITERATION_FOREVER);
  if AAlternate then
    (Result as IKeyFrameAnimation2).put_Direction(WUI_DIRECTION_ALTERNATE);
  Obj.StartAnimation(TWindowsString(AProperty), Result as ICompositionAnimation);
end;

procedure WUISpring(const ATarget: IInspectable; const AProperty: string; AValue: Single;
  ADamping: Single; APeriodMs: Integer);
var
  Obj: ICompositionObject;
begin
  Obj := AsObject(ATarget);
  if not WUIAnimationsEnabled then
  begin
    // animations réduites : la valeur d'arrivée, sans rebond
    ADamping := 1;
    APeriodMs := 1;
  end;
  var Spring := (Obj.Compositor as ICompositor4).CreateSpringScalarAnimation;
  var S := Spring as ISpringScalarNaturalMotionAnimation;
  S.put_DampingRatio(EnsureRange(ADamping, 0.05, 1));
  S.put_Period(Ms(Max(APeriodMs, 1)));
  (Spring as IScalarNaturalMotionAnimation).put_FinalValue(TPropertyValue.CreateSingle(AValue) as IReference_1__Single);
  Obj.StartAnimation(TWindowsString(AProperty), Spring as ICompositionAnimation);
end;

procedure WUIStopAnimation(const ATarget: IInspectable; const AProperty: string);
begin
  AsObject(ATarget).StopAnimation(TWindowsString(AProperty));
end;

procedure WUICenterVisual(const AElement: IUIElement);
begin
  WUIExpression(WUIElementVisual(AElement), 'CenterPoint',
    'Vector3(this.Target.Size.X * 0.5, this.Target.Size.Y * 0.5, 0)', []);
end;

procedure WUIEnableTranslation(const AElement: IUIElement);
begin
  THosting_ElementCompositionPreview.SetIsTranslationEnabled(AElement, True);
end;

{ Recettes }

const
  // jeu de propriétés d'un élément (survol élastique, pulsation) : son échelle
  SCALE_PROP = 'Scale';

procedure WUIAddSpringHover(const AElement: IUIElement; AHover, APressed: Single);
begin
  var V := WUIElementVisual(AElement);
  // échelle tenue par un jeu de propriétés : le ressort anime un nombre, l'expression
  // en fait l'échelle du Visual (X et Y)
  var Ps := WUINewPropertySet(AElement);
  Ps.InsertScalar(TWindowsString(SCALE_PROP), 1);
  WUICenterVisual(AElement);
  WUIExpression(V, 'Scale', 'Vector3(s.Scale, s.Scale, 1)', [WUIRef('s', Ps)]);
  var Hovered := False;
  AElement.add_PointerEntered(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      Hovered := True;
      WUISpring(Ps, SCALE_PROP, AHover);
    end));
  AElement.add_PointerExited(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      Hovered := False;
      WUISpring(Ps, SCALE_PROP, 1);
    end));
  AElement.add_PointerPressed(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      WUISpring(Ps, SCALE_PROP, APressed, 0.6, 30);
    end));
  AElement.add_PointerReleased(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      if Hovered then
        WUISpring(Ps, SCALE_PROP, AHover, 0.35)
      else
        WUISpring(Ps, SCALE_PROP, 1);
    end));
  AElement.add_PointerCanceled(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      WUISpring(Ps, SCALE_PROP, 1);
    end));
end;

function RgbColor(ARgb: Cardinal): Color;
begin
  Result.A := 255;
  Result.R := (ARgb shr 16) and $FF;
  Result.G := (ARgb shr 8) and $FF;
  Result.B := ARgb and $FF;
end;

function WUIAddPointerLight(const ASurface: IUIElement; ASurfaceRgb, ALightRgb: Cardinal;
  const ATrackOn: IUIElement; ARadius: Single): ICompositionRadialGradientBrush;
begin
  var Host := WUIElementVisual(ASurface);
  var C := (Host as ICompositionObject).Compositor;
  var Brush := (C as ICompositorWithRadialGradient).CreateRadialGradientBrush;
  var Stops := (Brush as ICompositionGradientBrush).get_ColorStops as IWUIColorStopVector;
  Stops.Append((C as ICompositor4).CreateColorGradientStop(0, RgbColor(ALightRgb)));
  Stops.Append((C as ICompositor4).CreateColorGradientStop(1, RgbColor(ASurfaceRgb)));
  // surface : SpriteVisual enfant de l'élément, de sa taille (suivie par expression)
  var Sprite := C.CreateSpriteVisual;
  Sprite.Brush := Brush as ICompositionBrush;
  var SV := Sprite as IVisual;
  WUIExpression(SV, 'Size', 'host.Size', [WUIRef('host', Host)]);
  THosting_ElementCompositionPreview.SetElementChildVisual(ASurface, SV);
  // coordonnées du pinceau relatives à la surface (0..1) : DIP / taille
  var Track := ATrackOn;
  if Track = nil then
    Track := ASurface;
  // au repos (pointeur ailleurs), le centre revient au milieu
  WUIExpression(Brush, 'EllipseCenter',
    'Lerp(Vector2(0.5, 0.5), Vector2(p.X / Max(host.Size.X, 1), p.Y / Max(host.Size.Y, 1)), p.Hover)',
    [WUIRef('p', WUITrackPointer(Track, ASurface, True)), WUIRef('host', Host)]);
  WUIExpression(Brush, 'EllipseRadius', 'Vector2(r / Max(host.Size.X, 1), r / Max(host.Size.Y, 1))',
    [WUIRef('host', Host), WUIParam('r', ARadius)]);
  Result := Brush as ICompositionRadialGradientBrush;
end;

procedure WUIAddPointerFollow(const AElement, ASource: IUIElement; AFactor: Single);
begin
  WUIEnableTranslation(AElement);
  WUIExpression(WUIElementVisual(AElement), 'Translation',
    'Vector3((p.X - src.Size.X * 0.5) * k * p.Hover, (p.Y - src.Size.Y * 0.5) * k * p.Hover, 0)',
    [WUIRef('p', WUITrackPointer(ASource, nil, True)), WUIRef('src', WUIElementVisual(ASource)),
     WUIParam('k', AFactor)]);
end;

// Parallaxe de AElement dans son ScrollViewer ; False s'il n'est pas (encore) dans un
// ScrollViewer
function ApplyScrollParallax(const AElement: IUIElement; AFactor: Single): Boolean;
begin
  var Scroll := WUIScrollSet(AElement);
  Result := Scroll <> nil;
  if not Result then
    Exit;
  WUIEnableTranslation(AElement);
  // l'élément défile avec son contenu (Translation.Y du ScrollViewer) : on lui rend
  // la part (1 - AFactor) de ce déplacement
  WUIExpression(WUIElementVisual(AElement), 'Translation', 'Vector3(0, -s.Translation.Y * (1 - f), 0)',
    [WUIRef('s', Scroll), WUIParam('f', AFactor)]);
end;

procedure WUIAddScrollParallax(const AElement: IUIElement; AFactor: Single);
var
  Token: EventRegistrationToken;
begin
  if ApplyScrollParallax(AElement, AFactor) then
    Exit;
  // pas encore dans l'arbre : au chargement, puis le gestionnaire se retire
  var Fe := AElement as IFrameworkElement;
  Token := Fe.add_Loaded(TWUIRoutedHandler.Create(
    procedure(const ASender: IUIElement)
    begin
      if ApplyScrollParallax(ASender, AFactor) then
        (ASender as IFrameworkElement).remove_Loaded(Token);
    end));
end;

procedure WUISpin(const AElement: IUIElement; ADurationMs: Integer);
begin
  WUICenterVisual(AElement);
  if ADurationMs < 0 then
    WUIKeyFrames(WUIElementVisual(AElement), 'RotationAngleInDegrees', [0, -360], -ADurationMs)
  else
    WUIKeyFrames(WUIElementVisual(AElement), 'RotationAngleInDegrees', [0, 360], ADurationMs);
end;

procedure WUIPulse(const AElement: IUIElement; AScale: Single; ADurationMs: Integer);
begin
  var V := WUIElementVisual(AElement);
  var Ps := WUINewPropertySet(AElement);
  Ps.InsertScalar(TWindowsString(SCALE_PROP), 1);
  WUICenterVisual(AElement);
  WUIExpression(V, 'Scale', 'Vector3(s.Scale, s.Scale, 1)', [WUIRef('s', Ps)]);
  WUIKeyFrames(Ps, SCALE_PROP, [1, AScale], ADurationMs div 2, True, True, True);
end;

procedure WUIResetVisual(const AElement: IUIElement);
begin
  var V := WUIElementVisual(AElement);
  if V = nil then
    Exit;
  var O := V as ICompositionObject;
  for var P in ['Scale', 'RotationAngleInDegrees', 'CenterPoint', 'Translation', 'Opacity'] do
    O.StopAnimation(TWindowsString(P));
  V.Scale := Vector3(1, 1, 1);
  V.RotationAngleInDegrees := 0;
  V.Opacity := 1;
end;

{ Effets graphiques }

function Factory(const AClass: string): IInspectable;
begin
  var Hr := RoGetActivationFactory(TWindowsString(AClass), IActivationFactory, Result);
  if Failed(Hr) then
    raise EOSError.CreateFmt('WinUI.Composition : %s indisponible (%.8x)', [AClass, Hr]);
end;

function WUIEffectSource(const AName: string): Effects_IGraphicsEffectSource;
begin
  var F := Factory('Microsoft.UI.Composition.CompositionEffectSourceParameter')
    as ICompositionEffectSourceParameterFactory;
  Result := F.Create(TWindowsString(AName)) as Effects_IGraphicsEffectSource;
end;

function WUIBlurEffect(const ASource: Effects_IGraphicsEffectSource; AAmount: Single;
  const AName: string): Effects_IGraphicsEffect;
begin
  // D2D1_GAUSSIANBLUR_PROP : 0 écart type, 1 optimisation (équilibrée), 2 bords (doux)
  Result := TWUIGraphicsEffect.Create(CLSID_D2D1GaussianBlur, AName, ['BlurAmount', 'Optimization', 'BorderMode'],
    [TPropertyValue.CreateSingle(Max(AAmount, 0)), TPropertyValue.CreateUInt32(1), TPropertyValue.CreateUInt32(0)],
    [ASource]);
end;

function WUISaturationEffect(const ASource: Effects_IGraphicsEffectSource; AAmount: Single;
  const AName: string): Effects_IGraphicsEffect;
begin
  // D2D1_SATURATION_PROP_SATURATION (0 à 2 utile)
  Result := TWUIGraphicsEffect.Create(CLSID_D2D1Saturation, AName, ['Saturation'],
    [TPropertyValue.CreateSingle(EnsureRange(AAmount, 0, 2))], [ASource]);
end;

function WUIEffectBrush(const ACompositor: ICompositor; const AEffect: Effects_IGraphicsEffect;
  const AAnimatable: array of string): ICompositionEffectBrush;
var
  F: ICompositionEffectFactory;
begin
  if Length(AAnimatable) = 0 then
    F := ACompositor.CreateEffectFactory(AEffect)
  else
    F := ACompositor.CreateEffectFactory(AEffect, TWUIStringIterable.Create(AAnimatable));
  Result := F.CreateBrush;
end;

procedure WUISetEffectValue(const ABrush: ICompositionEffectBrush; const AProperty: string; AValue: Single);
begin
  (ABrush as ICompositionObject).Properties.InsertScalar(TWindowsString(AProperty), AValue);
end;

function WUIAddBackdropBlur(const AElement: IUIElement; ABlur, ASaturation: Single): ICompositionEffectBrush;
begin
  var Host := WUIElementVisual(AElement);
  var C := (Host as ICompositionObject).Compositor;
  // saturation du flou de « source », source = ce qui est derrière (BackdropBrush)
  var Effect := WUISaturationEffect(
    WUIBlurEffect(WUIEffectSource('source'), ABlur, 'Blur') as Effects_IGraphicsEffectSource,
    ASaturation, 'Saturation');
  Result := WUIEffectBrush(C, Effect, ['Blur.BlurAmount', 'Saturation.Saturation']);
  Result.SetSourceParameter(TWindowsString('source'), (C as ICompositor2).CreateBackdropBrush as ICompositionBrush);
  var Sprite := C.CreateSpriteVisual;
  Sprite.Brush := Result as ICompositionBrush;
  var SV := Sprite as IVisual;
  WUIExpression(SV, 'Size', 'host.Size', [WUIRef('host', Host)]);
  THosting_ElementCompositionPreview.SetElementChildVisual(AElement, SV);
end;

{ Ombres }

function WUIAddDropShadow(const AHost: IUIElement; ABlurRadius, AOffsetY, AOpacity: Single;
  ARgb: Cardinal): IDropShadow;
begin
  var Host := WUIElementVisual(AHost);
  var C := (Host as ICompositionObject).Compositor;
  Result := (C as ICompositor2).CreateDropShadow as IDropShadow;
  Result.put_BlurRadius(Max(ABlurRadius, 0));
  Result.put_Color(RgbColor(ARgb));
  Result.put_Offset(Vector3(0, AOffsetY, 0));
  Result.put_Opacity(EnsureRange(AOpacity, 0, 1));
  // sans pinceau, le Visual est invisible et son ombre rectangulaire, de sa taille
  var Sprite := C.CreateSpriteVisual;
  (Sprite as ISpriteVisual2).put_Shadow(Result as ICompositionShadow);
  var SV := Sprite as IVisual;
  WUIExpression(SV, 'Size', 'host.Size', [WUIRef('host', Host)]);
  THosting_ElementCompositionPreview.SetElementChildVisual(AHost, SV);
end;

const
  // jeu de propriétés d'une carte qui se soulève : 0 posée, 1 soulevée
  LIFT_PROP = 'Lift';

procedure WUIAddShadowLift(const AShadowHost, ATarget: IUIElement; ALift: Single);
begin
  var Shadow := WUIAddDropShadow(AShadowHost, 10, 3, 0.28);
  // « Lift » : 0 posé, 1 soulevé ; l'élément, le flou, le décalage et l'opacité de
  // l'ombre en sont tirés par expression
  var Ps := WUINewPropertySet(ATarget);
  Ps.InsertScalar(TWindowsString(LIFT_PROP), 0);
  WUIEnableTranslation(ATarget);
  WUIExpression(WUIElementVisual(ATarget), 'Translation', 'Vector3(0, -l.Lift * h, 0)',
    [WUIRef('l', Ps), WUIParam('h', ALift)]);
  WUIExpression(Shadow, 'BlurRadius', '10 + 26 * Max(l.Lift, 0)', [WUIRef('l', Ps)]);
  WUIExpression(Shadow, 'Offset', 'Vector3(0, 3 + 9 * Max(l.Lift, 0), 0)', [WUIRef('l', Ps)]);
  WUIExpression(Shadow, 'Opacity', '0.28 - 0.08 * Max(l.Lift, 0)', [WUIRef('l', Ps)]);
  var Hovered := False;
  ATarget.add_PointerEntered(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      Hovered := True;
      WUISpring(Ps, LIFT_PROP, 1, 0.55, 60);
    end));
  ATarget.add_PointerExited(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      Hovered := False;
      WUISpring(Ps, LIFT_PROP, 0, 0.55, 60);
    end));
  ATarget.add_PointerPressed(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      WUISpring(Ps, LIFT_PROP, 0.25, 0.7, 30);
    end));
  ATarget.add_PointerReleased(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      if Hovered then
        WUISpring(Ps, LIFT_PROP, 1, 0.4, 50)
      else
        WUISpring(Ps, LIFT_PROP, 0, 0.55, 60);
    end));
end;

{ Manipulations }

function WUIAddInertiaPan(const ASurface: IUIElement; AContentWidth, AContentHeight: Single): IInteractionTracker;
begin
  var V := WUIElementVisual(ASurface);
  var C := (V as ICompositionObject).Compositor;
  var T := (Factory('Microsoft.UI.Composition.Interactions.InteractionTracker')
    as IInteractionTrackerStatics).Create(C) as IInteractionTracker;
  T.put_MinPosition(Vector3(0, 0, 0));
  // butée : contenu − taille de la surface (en DIP, comme le Visual)
  WUIExpression(T, 'MaxPosition', 'Vector3(Max(w - s.Size.X, 0), Max(h - s.Size.Y, 0), 0)',
    [WUIRef('s', V), WUIParam('w', AContentWidth), WUIParam('h', AContentHeight)]);
  var Src := (Factory('Microsoft.UI.Composition.Interactions.VisualInteractionSource')
    as IVisualInteractionSourceStatics).Create(V) as IVisualInteractionSource;
  var AX: Single := Ord(AContentWidth > 0);
  var AY: Single := Ord(AContentHeight > 0);
  if AX > 0 then
    Src.put_PositionXSourceMode(WUI_SOURCE_INERTIA);
  if AY > 0 then
    Src.put_PositionYSourceMode(WUI_SOURCE_INERTIA);
  // pavé tactile : direct au compositeur ; molette : relayée ci-dessous (elle va aussi
  // sur un défilement horizontal). Dans un ScrollViewer, celui-ci garde la molette
  Src.put_ManipulationRedirectionMode(WUI_REDIRECT_TOUCHPAD);
  (T.get_InteractionSources as ICompositionInteractionSourceCollection).Add(
    Src as ICompositionInteractionSource);
  // le contenu déplacé ne déborde pas de la surface
  V.Clip := C.CreateInsetClip(0, 0, 0, 0) as ICompositionClip;

  // souris : glisser, puis élan (vitesse du geste, lissée)
  var Dragging := False;
  var LastX: Single := 0;
  var LastY: Single := 0;
  var LastT: UInt64 := 0;
  var VelX: Single := 0;
  var VelY: Single := 0;
  // une seule fin de geste (relâché, annulé, capture perdue) : un seul gestionnaire,
  // abonné trois fois
  var EndDrag: Input_PointerEventHandler := TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      if not Dragging then
        Exit;
      Dragging := False;
      ASender.ReleasePointerCaptures;
      // geste arrêté avant de lâcher (plus de 120 ms) : pas d'élan
      if E.GetCurrentPoint(nil).get_Timestamp - LastT > 120000 then
      begin
        VelX := 0;
        VelY := 0;
      end;
      T.TryUpdatePositionWithAdditionalVelocity(Vector3(VelX * AX, VelY * AY, 0));
    end);
  ASurface.add_PointerPressed(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      var Pt := E.GetCurrentPoint(nil);
      // doigt, stylet : le compositeur prend le geste (inertie comprise)
      if Ord(E.get_Pointer.get_PointerDeviceType) in [0, 1] then
      begin
        Src.TryRedirectForManipulation(Pt);
        Exit;
      end;
      Dragging := True;
      LastX := Pt.Position.X;
      LastY := Pt.Position.Y;
      LastT := Pt.get_Timestamp;
      VelX := 0;
      VelY := 0;
      // arrête une inertie en cours
      T.TryUpdatePosition(T.get_Position);
      ASender.CapturePointer(E.get_Pointer);
      E.put_Handled(True);
    end));
  ASurface.add_PointerMoved(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      if not Dragging then
        Exit;
      var Pt := E.GetCurrentPoint(nil);
      var DX := Pt.Position.X - LastX;
      var DY := Pt.Position.Y - LastY;
      var DT := (Pt.get_Timestamp - LastT) / 1E6;   // µs -> s
      // le contenu suit la main : la position va à l'opposé du geste
      T.TryUpdatePositionBy(Vector3(-DX * AX, -DY * AY, 0));
      if DT > 0 then
      begin
        VelX := 0.6 * VelX + 0.4 * (-DX / DT);
        VelY := 0.6 * VelY + 0.4 * (-DY / DT);
      end;
      LastX := Pt.Position.X;
      LastY := Pt.Position.Y;
      LastT := Pt.get_Timestamp;
      E.put_Handled(True);
    end));
  ASurface.add_PointerReleased(EndDrag);
  ASurface.add_PointerCanceled(EndDrag);
  ASurface.add_PointerCaptureLost(EndDrag);
  // molette : une impulsion de vitesse par cran, sur l'axe permis
  ASurface.add_PointerWheelChanged(TWUIPointerHandler.Create(
    procedure(const ASender: IUIElement; const E: Input_IPointerRoutedEventArgs)
    begin
      // traité d'abord : le ScrollViewer parent ne défile pas en même temps
      E.put_Handled(True);
      var Delta := E.GetCurrentPoint(nil).get_Properties.get_MouseWheelDelta;   // 120 par cran
      var Kick: Single := -Delta * 6;
      if AX > 0 then
        T.TryUpdatePositionWithAdditionalVelocity(Vector3(Kick, 0, 0))
      else
        T.TryUpdatePositionWithAdditionalVelocity(Vector3(0, Kick, 0));
    end));
  Result := T;
end;

end.
