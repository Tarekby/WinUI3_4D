unit CompositionMain;

// Démo de la couche de composition (WinUI.Composition) : six cartes, chacune une
// technique du moteur de composition de WinUI, qui anime sur son propre fil :
//   - Ressort : les tuiles grossissent au survol et se tassent à l'appui (WUIAddSpringHover) ;
//   - Lumière : projecteur, dégradé radial de composition dont le centre suit le
//     pointeur (WUIAddPointerLight). Le SpriteVisual couvre le contenu XAML de son
//     élément : la scène est une surface vide, le texte est dans un panneau posé
//     par-dessus ;
//   - Expression : le curseur écrit un seul nombre dans un jeu de propriétés ; trois
//     expressions en tirent rotation, opacité et échelle à chaque image (WUIExpression) ;
//   - Images clés : rotation, pulsation et clignotement sans fin (WUISpin, WUIPulse,
//     WUIKeyFrames) ;
//   - Profondeur : le premier plan suit le pointeur, le fond part à l'opposé
//     (WUIAddPointerFollow) ;
//   - Parallaxe : dans un panneau qui défile, le fond va moins vite que les cartes
//     (WUIAddScrollParallax) ;
//   - Effets : verre posé sur des tuiles, qui floute et sature ce qui est derrière lui
//     (WUIAddBackdropBlur : effets Direct2D décrits en Delphi), réglé par deux curseurs ;
//   - Ombre portée : la carte se soulève au survol, son ombre grandit (WUIAddShadowLift) ;
//   - Inertie : six tuiles glissées à la souris ou au doigt, avec élan et butées
//     (WUIAddInertiaPan : InteractionTracker) ; chaque tuile suit la position par
//     expression et rapetisse loin du bord gauche. La page défile : la molette lui
//     revient (WUIAddInertiaPan ne la relaie que hors d'un ScrollViewer).
// La page (pnlPage) défile : trois rangées de cartes.
// Les effets sont posés dans OnShow : les éléments WinUI des contrôles existent alors.
// Ces panneaux n'ont pas de Motion (Translation et Scale XAML) : un élément anime soit
// par ses propriétés XAML, soit par son Visual.

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Vcl.Graphics, WinUI.Forms, WinUI.Controls,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, WinUI.Composition;

type
  TfrmComposition = class(TWinUIForm)
    pnlSpring: TWUIPanel;
    lblTSpring: TWUILabel;
    lblHSpring: TWUILabel;
    pnlTileA: TWUIPanel;
    lblTileA: TWUILabel;
    pnlTileB: TWUIPanel;
    lblTileB: TWUILabel;
    pnlTileC: TWUIPanel;
    lblTileC: TWUILabel;
    lblSpringCode: TWUILabel;
    pnlLight: TWUIPanel;
    lblTLight: TWUILabel;
    lblHLight: TWUILabel;
    pnlStage: TWUIPanel;
    pnlStageText: TWUIPanel;
    lblStageTitle: TWUILabel;
    lblStageBody: TWUILabel;
    pnlExpr: TWUIPanel;
    lblTExpr: TWUILabel;
    lblHExpr: TWUILabel;
    sldAngle: TWUISlider;
    pnlDial: TWUIPanel;
    lblDial: TWUILabel;
    pnlFade: TWUIPanel;
    lblFade: TWUILabel;
    pnlGrow: TWUIPanel;
    lblGrow: TWUILabel;
    lblExprCode: TWUILabel;
    pnlKeys: TWUIPanel;
    lblTKeys: TWUILabel;
    lblHKeys: TWUILabel;
    pnlSpinner: TWUIPanel;
    pnlPulse: TWUIPanel;
    pnlBlink: TWUIPanel;
    lblKeysA: TWUILabel;
    lblKeysB: TWUILabel;
    lblKeysC: TWUILabel;
    lblKeysCode: TWUILabel;
    pnlFollow: TWUIPanel;
    lblTFollow: TWUILabel;
    lblHFollow: TWUILabel;
    pnlFollowStage: TWUIPanel;
    pnlFollowBack: TWUIPanel;
    pnlFollowCard: TWUIPanel;
    lblFollowCard: TWUILabel;
    lblFollowCard2: TWUILabel;
    pnlParallax: TWUIPanel;
    lblTParallax: TWUILabel;
    lblHParallax: TWUILabel;
    pnlScroll: TWUIPanel;
    pnlBand: TWUIPanel;
    pnlStripe0: TWUIPanel;
    pnlStripe1: TWUIPanel;
    pnlStripe2: TWUIPanel;
    pnlStripe3: TWUIPanel;
    pnlStripe4: TWUIPanel;
    pnlStripe5: TWUIPanel;
    pnlStripe6: TWUIPanel;
    pnlStripe7: TWUIPanel;
    pnlStripe8: TWUIPanel;
    pnlStripe9: TWUIPanel;
    pnlStripe10: TWUIPanel;
    pnlStripe11: TWUIPanel;
    pnlStripe12: TWUIPanel;
    pnlStripe13: TWUIPanel;
    pnlStripe14: TWUIPanel;
    pnlStripe15: TWUIPanel;
    lblMark0: TWUILabel;
    lblMark1: TWUILabel;
    lblMark2: TWUILabel;
    lblMark3: TWUILabel;
    lblMark4: TWUILabel;
    lblMark5: TWUILabel;
    lblMark6: TWUILabel;
    lblBand: TWUILabel;
    pnlScrollCard0: TWUIPanel;
    lblScrollCard0: TWUILabel;
    pnlScrollCard1: TWUIPanel;
    lblScrollCard1: TWUILabel;
    pnlScrollCard2: TWUIPanel;
    lblScrollCard2: TWUILabel;
    pnlScrollCard3: TWUIPanel;
    lblScrollCard3: TWUILabel;
    pnlScrollCard4: TWUIPanel;
    lblScrollCard4: TWUILabel;
    pnlPage: TWUIPanel;
    pnlFx: TWUIPanel;
    lblTFx: TWUILabel;
    sldBlur: TWUISlider;
    sldSat: TWUISlider;
    pnlFxStage: TWUIPanel;
    pnlFx0: TWUIPanel;
    pnlFx1: TWUIPanel;
    pnlFx2: TWUIPanel;
    pnlFx3: TWUIPanel;
    pnlFx4: TWUIPanel;
    pnlFx5: TWUIPanel;
    lblFxBig: TWUILabel;
    pnlGlass: TWUIPanel;
    pnlShadow: TWUIPanel;
    lblTShadow: TWUILabel;
    lblHShadow: TWUILabel;
    pnlShadowStage: TWUIPanel;
    pnlShadowHost: TWUIPanel;
    pnlShadowCard: TWUIPanel;
    lblShadowCard: TWUILabel;
    lblShadowCard2: TWUILabel;
    pnlPan: TWUIPanel;
    lblTPan: TWUILabel;
    lblHPan: TWUILabel;
    pnlPanStage: TWUIPanel;
    pnlPan0: TWUIPanel;
    lblPan0: TWUILabel;
    pnlPan1: TWUIPanel;
    lblPan1: TWUILabel;
    pnlPan2: TWUIPanel;
    lblPan2: TWUILabel;
    pnlPan3: TWUIPanel;
    lblPan3: TWUILabel;
    pnlPan4: TWUIPanel;
    lblPan4: TWUILabel;
    pnlPan5: TWUIPanel;
    lblPan5: TWUILabel;
    pnlEndSpace: TWUIPanel;
    procedure FormShow(Sender: TObject);
    procedure sldAngleChange(Sender: TObject);
    procedure sldEffectChange(Sender: TObject);
  private
    FApplied: Boolean;
    FAngle: ICompositionPropertySet;   // « Angle » : lu par les trois expressions
    FGlass: ICompositionEffectBrush;   // verre : « Blur.BlurAmount », « Saturation.Saturation »
    procedure ApplyEffects;
  end;

var
  frmComposition: TfrmComposition;

implementation

uses
  Winapi.WinRT, System.Win.WinRT;

{$R *.dfm}

// Élément WinUI d'un contrôle du kit
function El(AControl: TWUIControl): IUIElement;
begin
  Result := AControl.Peer as IUIElement;
end;

procedure TfrmComposition.FormShow(Sender: TObject);
begin
  if FApplied then
    Exit;
  FApplied := True;
  ApplyEffects;
end;

procedure TfrmComposition.ApplyEffects;
begin
  // Ressort
  for var Tile in [pnlTileA, pnlTileB, pnlTileC] do
    WUIAddSpringHover(El(Tile));

  // Lumière : scène bleu nuit, projecteur chaud de 150 DIP, suivi sur toute la carte
  // (le texte posé sur la scène reçoit aussi le pointeur)
  WUIAddPointerLight(El(pnlStage), $23265E, $F2B36B, El(pnlLight), 150);

  // Expression : un jeu de propriétés, trois expressions
  FAngle := WUINewPropertySet(El(pnlDial));
  FAngle.InsertScalar(TWindowsString('Angle'), 0);
  WUICenterVisual(El(pnlDial));
  WUIExpression(WUIElementVisual(El(pnlDial)), 'RotationAngleInDegrees', 'a.Angle', [WUIRef('a', FAngle)]);
  WUIExpression(WUIElementVisual(El(pnlFade)), 'Opacity', '1 - a.Angle / 400', [WUIRef('a', FAngle)]);
  WUICenterVisual(El(pnlGrow));
  WUIExpression(WUIElementVisual(El(pnlGrow)), 'Scale', 'Vector3(1 + a.Angle / 600, 1 + a.Angle / 600, 1)',
    [WUIRef('a', FAngle)]);

  // Images clés
  WUISpin(El(pnlSpinner), 1600);
  WUIPulse(El(pnlPulse), 1.12, 1000);
  WUIKeyFrames(WUIElementVisual(El(pnlBlink)), 'Opacity', [1, 0.15], 700, True, True, True);

  // Profondeur : deux plans, deux facteurs
  WUIAddPointerFollow(El(pnlFollowCard), El(pnlFollowStage), 0.14);
  WUIAddPointerFollow(El(pnlFollowBack), El(pnlFollowStage), -0.06);

  // Parallaxe : le fond rayé et gradué (Fond 1…7) monte deux fois moins vite que les
  // cartes, posées à droite
  WUIAddScrollParallax(El(pnlBand), 0.5);

  // Effets : flou et saturation de ce qui est derrière le verre
  FGlass := WUIAddBackdropBlur(El(pnlGlass), sldBlur.Position, sldSat.Position / 100);

  // Ombre portée
  WUIAddShadowLift(El(pnlShadowHost), El(pnlShadowCard), 10);

  // Inertie : six tuiles de 120 DIP espacées de STEP, marges de 20 : le contenu mesure
  // 20 + 5 × 136 + 120 + 20 DIP (en DIP : Width d'un contrôle est en pixels mis à l'échelle)
  const STEP = 136;
  const COUNT = 6;
  var Tracker := WUIAddInertiaPan(El(pnlPanStage), 20 + (COUNT - 1) * STEP + 120 + 20);
  var Tiles: TArray<TWUIPanel> := [pnlPan0, pnlPan1, pnlPan2, pnlPan3, pnlPan4, pnlPan5];
  for var I := 0 to High(Tiles) do
  begin
    var E := El(Tiles[I]);
    WUIEnableTranslation(E);
    WUICenterVisual(E);
    WUIExpression(WUIElementVisual(E), 'Translation', 'Vector3(x - t.Position.X, 0, 0)',
      [WUIRef('t', Tracker), WUIParam('x', I * STEP)]);
    // un peu plus petite loin du bord gauche (jusqu'à 85 %)
    WUIExpression(WUIElementVisual(E), 'Scale',
      'Vector3(1 - Min(Abs(x - t.Position.X) / 1200, 0.15), 1 - Min(Abs(x - t.Position.X) / 1200, 0.15), 1)',
      [WUIRef('t', Tracker), WUIParam('x', I * STEP)]);
  end;
end;

procedure TfrmComposition.sldAngleChange(Sender: TObject);
begin
  // un seul nombre écrit : les expressions qui le lisent suivent d'elles-mêmes
  if FAngle <> nil then
    FAngle.InsertScalar(TWindowsString('Angle'), sldAngle.Position);
end;

procedure TfrmComposition.sldEffectChange(Sender: TObject);
begin
  if FGlass = nil then
    Exit;
  WUISetEffectValue(FGlass, 'Blur.BlurAmount', sldBlur.Position);
  WUISetEffectValue(FGlass, 'Saturation.Saturation', sldSat.Position / 100);
end;

end.
