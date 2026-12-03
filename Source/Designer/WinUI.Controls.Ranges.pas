{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles du designer                               }
{                                                       }
{*******************************************************}

unit WinUI.Controls.Ranges;

{ Plages : TWUISlider, TWUIProgressBar, TWUIProgressRing.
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
  WinUI.Controls.Text, WinUI.Controls.Buttons, WinUI.Controls.Edits, WinUI.Controls.Lists, WinUI.Controls.Containers;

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


initialization
  RegisterClasses([TWUISlider, TWUIProgressBar]);

end.
