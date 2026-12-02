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


initialization
  RegisterClasses([TWUILabel]);

end.
