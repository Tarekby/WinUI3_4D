{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles du designer                               }
{                                                       }
{*******************************************************}

unit WinUI.Controls.Buttons;

{ Boutons et bascules : TWUIButton, TWUICheckBox, TWUIRadioButton, TWUIToggleSwitch.
  Base commune : WinUI.Controls.Base ; WinUI.Controls réexporte tous les contrôles. }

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
  WinUI.Controls.Base;

type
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
    function GrowsWithText: Boolean; override;
    procedure SetAnimatedIcon(const Value: TWUIAnimatedVisual);
    procedure SetGlyph(const Value: string);
    /// Contenu icône (AnimatedIcon ou Glyph) + texte, plutôt que le seul texte
    function HasIcon: Boolean;
    function ContentXaml(Standalone: Boolean): string;
    /// AutomationProperties.Name du contenu icône (repli si Caption et Hint sont vides)
    function IconAccessibleName: string;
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
  WinUI.StyleManager,
  WinUI.Controls.Text, WinUI.Controls.Edits, WinUI.Controls.Lists, WinUI.Controls.Ranges, WinUI.Controls.Containers;

function BoxedBool(V: Boolean): IReference_1__Boolean;
begin
  Result := TPropertyValue.CreateBoolean(V) as IReference_1__Boolean;
end;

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
function TWUIButton.GrowsWithText: Boolean;
begin
  Result := True;
end;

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
    Attr(SB, 'Content', WUICaptionText(Caption))
  else
    // Caption ; icône seule : l'infobulle, sinon le nom de l'icône ou du composant
    Attr(SB, 'AutomationProperties.Name', IconAccessibleName);
  if WUICaptionAccessKey(Caption) <> '' then
    Attr(SB, 'AccessKey', WUICaptionAccessKey(Caption));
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
    Result := Result + '<TextBlock VerticalAlignment="Center" Text="' + WUIXamlText(WUICaptionText(Caption)) + '"/>';
  Result := Result + '</StackPanel>';
end;

function TWUIButton.HasIcon: Boolean;
begin
  Result := (FAnimatedIcon <> avNone) or (WUIIconGlyph(FGlyph) <> 0);
end;

// Nom accessible du contenu icône : Caption, sinon l'infobulle, sinon le nom de
// l'icône (animée, ou symbole / glyphe nommé), sinon le nom du composant
function TWUIButton.IconAccessibleName: string;
begin
  Result := AccessibleName;
  if Result = '' then
    Result := WUICaptionText(Caption);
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
    (Peer as IContentControl).Content := WUIBoxString(WUICaptionText(Caption));
    // plus d'icône : nom accessible natif (le texte du contenu), sauf AccessibleName
    (Peer as IDependencyObject).ClearValue(TAutomation_AutomationProperties.NameProperty);
    ApplyAccessibleName;
  end
  else
  begin
    (Peer as IContentControl).Content := WUILoadXaml(ContentXaml(True));
    TAutomation_AutomationProperties.SetName(Peer as IDependencyObject,
      TWindowsString(IconAccessibleName()));
  end;
  (Peer as IUIElement).AccessKey := TWindowsString(WUICaptionAccessKey(Caption));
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
      TWindowsString(IconAccessibleName()));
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
    PaintText(C, R, WUICaptionText(Caption), Color, 14, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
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
    Inc(W, Sc(8) + C.TextWidth(WUICaptionText(Caption)));
  TR := Rect((R.Left + R.Right - W) div 2, R.Top, (R.Left + R.Right + W) div 2, R.Bottom);
  PaintGlyph(C, Rect(TR.Left, TR.Top, TR.Left + Sc(FGlyphSize), TR.Bottom), G, Color, FGlyphSize);
  if Caption <> '' then
    PaintText(C, Rect(TR.Left + Sc(FGlyphSize + 8), TR.Top, TR.Right + Sc(4), TR.Bottom), WUICaptionText(Caption), Color, 14);
end;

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
  (Peer as IContentControl).Content := WUIBoxString(WUICaptionText(Caption));
  (Peer as IUIElement).AccessKey := TWindowsString(WUICaptionAccessKey(Caption));
end;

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
  Attr(SB, 'Content', WUICaptionText(Caption));
  if WUICaptionAccessKey(Caption) <> '' then
    Attr(SB, 'AccessKey', WUICaptionAccessKey(Caption));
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
  PaintText(C, R, WUICaptionText(Caption), clFluentText);
end;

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
  Attr(SB, 'Content', WUICaptionText(Caption));
  if WUICaptionAccessKey(Caption) <> '' then
    Attr(SB, 'AccessKey', WUICaptionAccessKey(Caption));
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
  PaintText(C, R, WUICaptionText(Caption), clFluentText);
end;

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


initialization
  RegisterClasses([TWUIButton, TWUICheckBox, TWUIRadioButton, TWUIToggleSwitch]);

end.
