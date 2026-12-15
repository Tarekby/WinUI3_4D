{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles du designer                               }
{                                                       }
{*******************************************************}

unit WinUI.Controls.Text;

{ Texte : TWUILabel, TWUIHyperlink.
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
  TWUILabel = class(TWUIControl)
  private
    FTextStyle: TWUITextStyle;
    FTextColor: TWUITextColor;
    FWordWrap: Boolean;
    FAlignment: TAlignment;
    FFocusControl: TWUIControl;
    procedure SetFocusControl(const Value: TWUIControl);
    function DisplayText: string;
    procedure SetTextStyle(const Value: TWUITextStyle);
    procedure SetTextColor(const Value: TWUITextColor);
    procedure SetWordWrap(const Value: Boolean);
    procedure SetAlignment(const Value: TAlignment);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    function IsXamlControl: Boolean; override;
    function GrowsWithText: Boolean; override;
    procedure CaptionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Couleur du texte (clDefault : celle du thème ; remplace TextColor)
    property Foreground;
    property Alignment: TAlignment read FAlignment write SetAlignment default taLeftJustify;
    property Caption;
    /// Contrôle que le libellé désigne, comme TLabel.FocusControl : il devient son nom
    /// accessible (AutomationProperties.LabeledBy), et « &Nom » donne au contrôle la
    /// touche d'accès N (Alt, N : focus), le & n'étant pas affiché
    property FocusControl: TWUIControl read FFocusControl write SetFocusControl;
    property TextStyle: TWUITextStyle read FTextStyle write SetTextStyle default tsBody;
    /// Couleur du texte (pinceau de thème : secondaire, accent…)
    property TextColor: TWUITextColor read FTextColor write SetTextColor default tcDefault;
    property WordWrap: Boolean read FWordWrap write SetWordWrap default False;
  end;

  // ---------------------------------------------------------------- Hyperlink
  TWUIHyperlink = class(TWUIControl)
  private
    FURL: string;
    procedure SetURL(const Value: string);
  protected
    function XamlTag: string; override;
    function GrowsWithText: Boolean; override;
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
  WinUI.Controls.Buttons, WinUI.Controls.Edits, WinUI.Controls.Lists, WinUI.Controls.Ranges, WinUI.Controls.Containers;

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

// Une ligne de texte grandit avec la taille du texte de Windows (un libellé
// empilé en alTop pousse alors ceux du dessous) ; un texte à la ligne garde
// la hauteur choisie, qu'il remplit
function TWUILabel.GrowsWithText: Boolean;
begin
  Result := not FWordWrap;
end;

procedure TWUILabel.WriteXamlAttributes(SB: TStringBuilder);
const
  // rôles de texte (WinUI.Design) : styles de Fluent par défaut, redéfinis par le style
  // de l'application ; {ThemeResource} : repris quand le style change, fenêtre ouverte
  Styles: array[TWUITextStyle] of string = ('WUITextBody', 'WUITextBodyStrong',
    'WUITextCaption', 'WUITextSubtitle', 'WUITextTitle', 'WUITextTitleLarge', 'WUITextDisplay',
    'WUITextNumber');
  Aligns: array[TAlignment] of string = ('Left', 'Right', 'Center');
begin
  Attr(SB, 'Text', DisplayText);
  Attr(SB, 'Style', '{ThemeResource ' + Styles[FTextStyle] + '}');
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

procedure TWUILabel.CaptionChanged;
begin
  (Peer as ITextBlock).Text := TWindowsString(DisplayText());
end;

// Avec FocusControl, la Caption suit la convention VCL (« &Nom », « && ») ; sans, elle
// est affichée telle quelle
function TWUILabel.DisplayText: string;
begin
  if FFocusControl <> nil then
    Result := WUICaptionText(Caption)
  else
    Result := Caption;
end;

// Fiche affichée : libellé et contrôle recréés (nom accessible, touche d'accès, texte)
procedure TWUILabel.SetFocusControl(const Value: TWUIControl);
begin
  if Value = FFocusControl then
    Exit;
  var Old := FFocusControl;
  if Old <> nil then
    Old.RemoveFreeNotification(Self);
  FFocusControl := Value;
  if Value <> nil then
    Value.FreeNotification(Self);
  if IsLive then
  begin
    RecreatePeer;
    if (Old <> nil) and (Old.Peer <> nil) then
      Old.RecreatePeer;
    if (Value <> nil) and (Value.Peer <> nil) then
      Value.RecreatePeer;
  end
  else
    Invalidate;
end;

procedure TWUILabel.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FFocusControl) then
    FFocusControl := nil;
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
  Sizes: array[TWUITextStyle] of Integer = (14, 14, 12, 20, 28, 40, 68, 40);
  Bolds: array[TWUITextStyle] of Boolean = (False, True, False, True, True, True, True, False);
  Aligns: array[TAlignment] of Cardinal = (DT_LEFT, DT_RIGHT, DT_CENTER);
var
  Flags: Cardinal;
begin
  Flags := Aligns[FAlignment] or DT_TOP;
  if FWordWrap then
    Flags := Flags or DT_WORDBREAK
  else
    Flags := Flags or DT_SINGLELINE;
  PaintText(C, R, DisplayText, DesignColor(Foreground, WUITextColorDesign(FTextColor)),
    Sizes[FTextStyle], Bolds[FTextStyle], Flags);
end;

constructor TWUIHyperlink.Create(AOwner: TComponent);
begin
  inherited;
  ControlStyle := ControlStyle + [csSetCaption];
  SetBounds(0, 0, 120, 32);
end;

function TWUIHyperlink.GrowsWithText: Boolean;
begin
  Result := True;
end;

function TWUIHyperlink.XamlTag: string;
begin
  Result := 'HyperlinkButton';
end;

procedure TWUIHyperlink.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'Content', WUICaptionText(Caption));
  if WUICaptionAccessKey(Caption) <> '' then
    Attr(SB, 'AccessKey', WUICaptionAccessKey(Caption));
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
  (Peer as IContentControl).Content := WUIBoxString(WUICaptionText(Caption));
  (Peer as IUIElement).AccessKey := TWindowsString(WUICaptionAccessKey(Caption));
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
  PaintText(C, R, WUICaptionText(Caption), clFluentAccent);
end;


initialization
  RegisterClasses([TWUILabel]);

end.
