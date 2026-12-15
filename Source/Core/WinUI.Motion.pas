{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Mouvement : animations natives de WinUI             }
{                                                       }
{*******************************************************}

unit WinUI.Motion;

// Animations natives de WinUI 3, sans minuterie ni dessin du kit : c'est le moteur de
// composition de WinUI qui anime, sur son propre fil.
//   - transitions implicites : Opacity, Translation, Scale et Rotation d'un élément
//     s'animent d'eux-mêmes quand on les change (OpacityTransition, TranslationTransition,
//     ScaleTransition, RotationTransition) ;
//   - élévation : ombre native (ThemeShadow) et profondeur (Translation.Z) ;
//   - animation connectée : un élément paraît se transformer en un autre
//     (ConnectedAnimationService), entre deux vues ou deux pages ;
//   - Storyboard nommé dans les ressources XAML ;
//   - transitions de navigation d'un Frame (glissement, zoom avant, entrée).
// Réglage de Windows « Effets d'animation » désactivé (accessibilité) : transitions
// implicites retirées et entrées non jouées, les valeurs changent d'un coup
// (WUIAnimationsEnabled, WUIMotionPolicy).
// Partagée par le designer (WinUI.Controls) et le runtime XAML (WinUI.Xaml.Runtime).

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.Media;

type
  /// Propriétés animées d'elles-mêmes quand elles changent
  TWUIImplicitAnimation = (iaOpacity, iaTranslation, iaScale, iaRotation);
  TWUIImplicitAnimations = set of TWUIImplicitAnimation;

  /// Transition native d'une navigation de Frame
  TWUINavTransition = (
    ntDefault,          // celle du Frame (entrée de page)
    ntEntrance,         // EntranceNavigationTransitionInfo
    ntDrillIn,          // zoom avant : vers un détail
    ntSlideFromRight,   // glissement depuis la droite
    ntSlideFromLeft,
    ntSlideFromBottom,
    ntSuppress);        // aucune animation

  /// Animations jouées ou non
  TWUIMotionPolicy = (
    mpSystem,           // selon le réglage de Windows « Effets d'animation »
    mpReduced,          // jamais (valeurs posées d'un coup)
    mpFull);            // toujours

var
  /// Animations du kit (WinUI.Motion, WinUI.Composition) : mpSystem par défaut
  WUIMotionPolicy: TWUIMotionPolicy = mpSystem;

/// Animations à jouer : WUIMotionPolicy, et pour mpSystem le réglage de Windows
/// (Accessibilité > Effets visuels > Effets d'animation), relu à chaque appel
function WUIAnimationsEnabled: Boolean;

/// Transitions implicites d'un élément (Opacity, Translation, Scale, Rotation) :
/// AKinds vide les retire. ADurationMs : durée de chaque animation
procedure WUISetImplicitAnimations(const AElement: IUIElement; AKinds: TWUIImplicitAnimations;
  ADurationMs: Integer = 300);
/// Mêmes transitions en éléments de propriété XAML (<Tag.OpacityTransition>…), pour un
/// élément de balise ATag
function WUIImplicitAnimationsXaml(const ATag: string; AKinds: TWUIImplicitAnimations;
  ADurationMs: Integer = 300): string;

/// Élévation : ombre native (ThemeShadow) et profondeur ADepth (Translation.Z, en DIP,
/// 0 : à plat, sans ombre). Les cartes Fluent utilisent 8 à 32
procedure WUISetElevation(const AElement: IUIElement; ADepth: Single);
/// Déplacement (Translation X, Y, en DIP) ; la profondeur (Z) est gardée
procedure WUITranslate(const AElement: IUIElement; AX, AY: Single);
/// Échelle autour du centre de l'élément (1 : taille normale)
procedure WUISetZoom(const AElement: IUIElement; AZoom: Single);
/// Rotation en degrés autour du centre de l'élément
procedure WUISetRotation(const AElement: IUIElement; ADegrees: Single);

/// Animation connectée, 1re moitié : mémorise l'aspect de ASource sous la clé AKey
/// (avant de la cacher ou de quitter la page)
procedure WUIConnectedPrepare(const AKey: string; const ASource: IUIElement);
/// 2e moitié : ADest, désormais visible, part de l'aspect mémorisé. False si aucune
/// animation n'attend sous AKey (ou trop ancienne : WinUI l'abandonne après ~1 s)
function WUIConnectedStart(const AKey: string; const ADest: IUIElement): Boolean;

/// Entrée animée native, rejouable (un élément qui devient visible) : Storyboard de
/// fondu et de montée de AOffset DIP, courbe d'entrée Fluent. Renvoie le Storyboard :
/// à garder tant qu'il joue. EntranceThemeTransition, elle, ne joue qu'au chargement
function WUIPlayEntrance(const AElement: IUIElement; AOffset: Single = 40;
  ADurationMs: Integer = 500; ADelayMs: Integer = 0): Animation_IStoryboard;

/// Storyboard x:Key=AName des ressources de AElement ou de ses parents, puis de
/// l'application ; nil s'il n'existe pas
function WUIFindStoryboard(const AElement: IFrameworkElement; const AName: string): Animation_IStoryboard;

/// Informations de transition d'une navigation de Frame (nil pour ntDefault)
function WUINavigationTransition(AKind: TWUINavTransition): Animation_INavigationTransitionInfo;

implementation

uses
  System.Math, Winapi.Windows, WinUI.Interop;

function WUIAnimationsEnabled: Boolean;
var
  On: BOOL;
begin
  case WUIMotionPolicy of
    mpReduced: Result := False;
    mpFull: Result := True;
  else
    // SPI_GETCLIENTAREAANIMATION : le réglage que lit aussi UISettings.AnimationsEnabled
    On := True;
    Result := not SystemParametersInfo(SPI_GETCLIENTAREAANIMATION, 0, @On, 0) or On;
  end;
end;

type
  /// Transition implicite : propriété de l'élément et type de la transition XAML
  TWUIImplicitInfo = record
    Prop: string;
    Kind: string;
  end;

const
  // une seule table pour WUISetImplicitAnimations et WUIImplicitAnimationsXaml
  IMPLICIT_ANIMATIONS: array[TWUIImplicitAnimation] of TWUIImplicitInfo = (
    (Prop: 'OpacityTransition'; Kind: 'ScalarTransition'),
    (Prop: 'TranslationTransition'; Kind: 'Vector3Transition'),
    (Prop: 'ScaleTransition'; Kind: 'Vector3Transition'),
    (Prop: 'RotationTransition'; Kind: 'ScalarTransition'));

function Duration(AMs: Integer): string;
begin
  if AMs <= 0 then
    AMs := 300;
  // TimeSpan XAML h:m:s.fff (secondes < 60, minutes < 60)
  var Sec := AMs div 1000;
  Result := Format('%d:%d:%d.%.3d', [Sec div 3600, (Sec div 60) mod 60, Sec mod 60, AMs mod 1000]);
end;

procedure WUISetImplicitAnimations(const AElement: IUIElement; AKinds: TWUIImplicitAnimations;
  ADurationMs: Integer);
var
  A: TWUIImplicitAnimation;
  T: IInspectable;
begin
  if AElement = nil then
    Exit;
  if not WUIAnimationsEnabled then
    AKinds := [];
  var D := Duration(ADurationMs);
  for A := Low(TWUIImplicitAnimation) to High(TWUIImplicitAnimation) do
  begin
    // absente de AKinds : transition retirée (nil)
    T := nil;
    if A in AKinds then
      T := WUILoadXaml('<' + IMPLICIT_ANIMATIONS[A].Kind + ' ' + WUI_XMLNS + ' Duration="' + D + '"/>');
    case A of
      iaOpacity: AElement.OpacityTransition := T as IScalarTransition;
      iaTranslation: AElement.TranslationTransition := T as IVector3Transition;
      iaScale: AElement.ScaleTransition := T as IVector3Transition;
      iaRotation: AElement.RotationTransition := T as IScalarTransition;
    end;
  end;
end;

function WUIImplicitAnimationsXaml(const ATag: string; AKinds: TWUIImplicitAnimations;
  ADurationMs: Integer): string;
begin
  Result := '';
  if not WUIAnimationsEnabled then
    Exit;
  for var A := Low(TWUIImplicitAnimation) to High(TWUIImplicitAnimation) do
    if A in AKinds then
      Result := Result + '<' + ATag + '.' + IMPLICIT_ANIMATIONS[A].Prop + '><' + IMPLICIT_ANIMATIONS[A].Kind +
        ' Duration="' + Duration(ADurationMs) + '"/></' + ATag + '.' + IMPLICIT_ANIMATIONS[A].Prop + '>';
end;

procedure WUISetElevation(const AElement: IUIElement; ADepth: Single);
var
  V: Numerics_Vector3;
begin
  if AElement = nil then
    Exit;
  if ADepth > 0 then
  begin
    if AElement.Shadow = nil then
      AElement.Shadow := WUILoadXaml('<ThemeShadow ' + WUI_XMLNS + '/>') as IShadow;
  end
  else
    AElement.Shadow := nil;
  V := AElement.Translation;
  V.Z := ADepth;
  AElement.Translation := V;
end;

procedure WUITranslate(const AElement: IUIElement; AX, AY: Single);
var
  V: Numerics_Vector3;
begin
  if AElement = nil then
    Exit;
  V := AElement.Translation;
  V.X := AX;
  V.Y := AY;
  AElement.Translation := V;
end;

// Centre de l'élément, point fixe de l'échelle et de la rotation
procedure CenterOn(const AElement: IUIElement);
var
  S: Numerics_Vector2;
  C: Numerics_Vector3;
begin
  S := AElement.ActualSize;
  C.X := S.X / 2;
  C.Y := S.Y / 2;
  C.Z := 0;
  AElement.CenterPoint := C;
end;

procedure WUISetZoom(const AElement: IUIElement; AZoom: Single);
var
  V: Numerics_Vector3;
begin
  if AElement = nil then
    Exit;
  CenterOn(AElement);
  V.X := AZoom;
  V.Y := AZoom;
  V.Z := 1;
  AElement.Scale := V;
end;

procedure WUISetRotation(const AElement: IUIElement; ADegrees: Single);
begin
  if AElement = nil then
    Exit;
  CenterOn(AElement);
  AElement.Rotation := ADegrees;
end;

function ConnectedService: Animation_IConnectedAnimationService;
begin
  Result := TAnimation_ConnectedAnimationService.GetForCurrentView;
end;

procedure WUIConnectedPrepare(const AKey: string; const ASource: IUIElement);
begin
  if ASource <> nil then
    ConnectedService.PrepareToAnimate(TWindowsString(AKey), ASource);
end;

function WUIConnectedStart(const AKey: string; const ADest: IUIElement): Boolean;
begin
  Result := False;
  if ADest = nil then
    Exit;
  var Anim := ConnectedService.GetAnimation(TWindowsString(AKey));
  if Anim <> nil then
    Result := Anim.TryStart(ADest);
end;

function WUIPlayEntrance(const AElement: IUIElement; AOffset: Single; ADurationMs,
  ADelayMs: Integer): Animation_IStoryboard;
var
  Shift: ITranslateTransform;

  function Num(V: Double): string;
  begin
    Result := WUIFloatStr(V);
  end;

  // images clés : la valeur de départ tient pendant le délai (pas d'éclair à
  // l'opacité normale avant le début), puis la valeur d'arrivée
  function Keys(AFrom, ATo: Double; AMs: Integer; AEase: Boolean): string;
  begin
    Result := '<DoubleAnimationUsingKeyFrames>' +
      '<DiscreteDoubleKeyFrame KeyTime="0:0:0" Value="' + Num(AFrom) + '"/>' +
      '<DiscreteDoubleKeyFrame KeyTime="' + Duration(Max(ADelayMs, 1)) + '" Value="' + Num(AFrom) + '"/>';
    if AEase then
      Result := Result + '<EasingDoubleKeyFrame KeyTime="' + Duration(ADelayMs + AMs) + '" Value="' +
        Num(ATo) + '"><EasingDoubleKeyFrame.EasingFunction><ExponentialEase EasingMode="EaseOut"' +
        ' Exponent="6"/></EasingDoubleKeyFrame.EasingFunction></EasingDoubleKeyFrame>'
    else
      Result := Result + '<LinearDoubleKeyFrame KeyTime="' + Duration(ADelayMs + AMs) + '" Value="' +
        Num(ATo) + '"/>';
    Result := Result + '</DoubleAnimationUsingKeyFrames>';
  end;

begin
  Result := nil;
  if (AElement = nil) or not WUIAnimationsEnabled then
    Exit;
  // montée : TranslateTransform (RenderTransform), pas Translation, pour ne pas toucher
  // aux propriétés de composition du contrôle
  if AElement.RenderTransform = nil then
    AElement.RenderTransform := WUILoadXaml('<TranslateTransform ' + WUI_XMLNS + '/>') as ITransform;
  Supports(AElement.RenderTransform, ITranslateTransform, Shift);
  // FillBehavior Stop : à la fin, les valeurs de base reprennent (identiques)
  var Xaml := '<Storyboard ' + WUI_XMLNS + ' FillBehavior="Stop">' +
    Keys(0, AElement.Opacity, ADurationMs * 3 div 5, False);
  if Shift <> nil then
    Xaml := Xaml + Keys(AOffset, 0, ADurationMs, True);
  Xaml := Xaml + '</Storyboard>';
  Result := WUILoadXaml(Xaml) as Animation_IStoryboard;
  var Children := Result.Children;
  TAnimation_Storyboard.SetTarget(Children.GetAt(0), AElement as IDependencyObject);
  TAnimation_Storyboard.SetTargetProperty(Children.GetAt(0), TWindowsString('Opacity'));
  if Shift <> nil then
  begin
    TAnimation_Storyboard.SetTarget(Children.GetAt(1), Shift as IDependencyObject);
    TAnimation_Storyboard.SetTargetProperty(Children.GetAt(1), TWindowsString('Y'));
  end;
  Result.&Begin;
end;

function LookupStoryboard(const ADict: IResourceDictionary; const AName: string): Animation_IStoryboard;
var
  Obj: IInspectable;
begin
  Result := nil;
  if ADict = nil then
    Exit;
  var Map := ADict as IMap_2__IInspectable__IInspectable;
  var K := WUIBoxString(AName);
  if Map.HasKey(K) then
  begin
    Obj := Map.Lookup(K);
    Supports(Obj, Animation_IStoryboard, Result);
  end;
end;

function WUIFindStoryboard(const AElement: IFrameworkElement; const AName: string): Animation_IStoryboard;
var
  Cur: IFrameworkElement;
  Parent: IDependencyObject;
begin
  Result := nil;
  Cur := AElement;
  while Cur <> nil do
  begin
    Result := LookupStoryboard(Cur.Resources, AName);
    if Result <> nil then
      Exit;
    // parent logique, sinon visuel (contenu d'un modèle)
    Parent := Cur.Parent;
    if Parent = nil then
      Parent := TVisualTreeHelper.GetParent(Cur as IDependencyObject);
    if not Supports(Parent, IFrameworkElement, Cur) then
      Cur := nil;
  end;
  try
    Result := LookupStoryboard(Winapi.Microsoft.UI.Xaml.TApplication.Current.Resources, AName);
  except
    Result := nil;
  end;
end;

function WUINavigationTransition(AKind: TWUINavTransition): Animation_INavigationTransitionInfo;
const
  Xaml: array[TWUINavTransition] of string = ('',
    '<EntranceNavigationTransitionInfo %s/>',
    '<DrillInNavigationTransitionInfo %s/>',
    '<SlideNavigationTransitionInfo %s Effect="FromRight"/>',
    '<SlideNavigationTransitionInfo %s Effect="FromLeft"/>',
    '<SlideNavigationTransitionInfo %s Effect="FromBottom"/>',
    '<SuppressNavigationTransitionInfo %s/>');
begin
  if AKind = ntDefault then
    Exit(nil);
  Result := WUILoadXaml(Format(Xaml[AKind], [WUI_XMLNS])) as Animation_INavigationTransitionInfo;
end;

end.
