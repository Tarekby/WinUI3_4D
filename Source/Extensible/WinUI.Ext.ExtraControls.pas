{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ExtraControls;

// Extensions WinUI for Delphi : ProgressSteps, CodeBox, PasswordStrength et HoldButton
// pour le designer (fiches TWinUIForm, zones TWUIHost). XAML : WinUI.Ext.ExtraXaml ;
// comportement : WinUI.Ext.Extras.
//
// - TWUIProgressSteps : étapes d'un parcours (Steps : « Titre;Description » par ligne),
//   CurrentStep, HasError, Orientation, AllowStepClick (retour à une étape terminée).
// - TWUICodeBox : code à usage unique, une case par caractère (CodeLength, GroupSize,
//   Digits) ; Value, IsComplete, OnChange, OnComplete.
// - TWUIPasswordStrength : saisie d'un mot de passe et jauge de force (Score 0 à 4,
//   StrengthText) ; OnChange.
// - TWUIHoldButton : bouton à maintenir appuyé HoldTime ms pour confirmer (OnConfirm).

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Types, Vcl.Graphics, Vcl.Controls,
  WinUI.Controls, WinUI.Ext.ExtraXaml, WinUI.Ext.Extras;

type
  TWUIStepsOrientation = (soHorizontal, soVertical);

  TWUIProgressSteps = class(TWUIControl)
  private
    FCore: TWUIProgressStepsCore;
    FSteps: TStringList;
    FOnChange: TNotifyEvent;
    procedure StepsChanged(Sender: TObject);
    function GetSteps: TStrings;
    procedure SetSteps(const Value: TStrings);
    function GetCurrentStep: Integer;
    procedure SetCurrentStep(const Value: Integer);
    function GetHasError: Boolean;
    procedure SetHasError(const Value: Boolean);
    function GetAllowStepClick: Boolean;
    procedure SetAllowStepClick(const Value: Boolean);
    function GetOrientation: TWUIStepsOrientation;
    procedure SetOrientation(const Value: TWUIStepsOrientation);
    function GetCompleted: Boolean;
    procedure CoreChanged(Sender: TObject);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Étape suivante / précédente (par code : pas d'OnChange)
    procedure Next;
    procedure Previous;
    /// Toutes les étapes sont terminées (CurrentStep = nombre d'étapes)
    property Completed: Boolean read GetCompleted;
  published
    /// Une étape par ligne : « Titre » ou « Titre;Description »
    property Steps: TStrings read GetSteps write SetSteps;
    /// Étape en cours (0 = la première ; le nombre d'étapes : toutes terminées)
    property CurrentStep: Integer read GetCurrentStep write SetCurrentStep default 0;
    /// L'étape en cours est signalée en erreur
    property HasError: Boolean read GetHasError write SetHasError default False;
    /// Un clic sur une étape terminée y revient (OnChange)
    property AllowStepClick: Boolean read GetAllowStepClick write SetAllowStepClick default False;
    property Orientation: TWUIStepsOrientation read GetOrientation write SetOrientation default soHorizontal;
    /// Étape changée par l'utilisateur (clic sur une étape terminée)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TWUICodeBox = class(TWUIControl)
  private
    FCore: TWUICodeBoxCore;
    FHeader: string;
    FOnChange: TNotifyEvent;
    FOnComplete: TNotifyEvent;
    function GetCodeLength: Integer;
    procedure SetCodeLength(const Value: Integer);
    function GetGroupSize: Integer;
    procedure SetGroupSize(const Value: Integer);
    function GetDigits: Boolean;
    procedure SetDigits(const Value: Boolean);
    function GetValue: string;
    procedure SetValue(const Value: string);
    function GetIsComplete: Boolean;
    procedure SetHeader(const Value: string);
    procedure CoreChanged(Sender: TObject);
    procedure CoreComplete(Sender: TObject);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    procedure Clear;
    /// Focus sur la première case vide
    procedure SetFocus; override;
    property IsComplete: Boolean read GetIsComplete;
  published
    property Header: string read FHeader write SetHeader;
    /// Nombre de cases (1 à 12)
    property CodeLength: Integer read GetCodeLength write SetCodeLength default 6;
    /// Un tiret toutes les GroupSize cases (0 : aucun)
    property GroupSize: Integer read GetGroupSize write SetGroupSize default 0;
    /// Chiffres seuls ; sinon lettres et chiffres (en majuscules)
    property Digits: Boolean read GetDigits write SetDigits default True;
    /// Code saisi (par code : pas d'OnChange)
    property Value: string read GetValue write SetValue;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Toutes les cases viennent d'être remplies
    property OnComplete: TNotifyEvent read FOnComplete write FOnComplete;
  end;

  TWUIPasswordStrength = class(TWUIControl)
  private
    FCore: TWUIPasswordStrengthCore;
    FHeader: string;
    FTextHint: string;
    FOnChange: TNotifyEvent;
    function GetPassword: string;
    procedure SetPassword(const Value: string);
    function GetScore: Integer;
    function GetStrengthText: string;
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure CoreChanged(Sender: TObject);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Mot de passe saisi (par code : pas d'OnChange)
    property Password: string read GetPassword write SetPassword;
    /// Force : 0 (vide) à 4 (fort)
    property Score: Integer read GetScore;
    /// Libellé de la force (« Moyen »)
    property StrengthText: string read GetStrengthText;
  published
    property Header: string read FHeader write SetHeader;
    property TextHint: string read FTextHint write SetTextHint;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TWUIHoldButton = class(TWUIControl)
  private
    FCore: TWUIHoldButtonCore;
    FOnConfirm: TNotifyEvent;
    function GetHoldTime: Integer;
    procedure SetHoldTime(const Value: Integer);
    function GetKind: TWUIHoldKind;
    procedure SetKind(const Value: TWUIHoldKind);
    procedure CoreConfirm(Sender: TObject);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure CaptionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
  published
    property Caption;
    /// Durée d'appui avant confirmation (ms, 200 à 10000)
    property HoldTime: Integer read GetHoldTime write SetHoldTime default 1200;
    /// Aspect : bouton normal, d'accent, ou remplissage rouge (action destructrice)
    property Kind: TWUIHoldKind read GetKind write SetKind default hkDefault;
    /// Le bouton a été maintenu jusqu'au bout
    property OnConfirm: TNotifyEvent read FOnConfirm write FOnConfirm;
  end;

implementation

uses
  System.Math, Winapi.Microsoft.UI.Xaml, WinUI.Xaml.Lang;

function Designing(AComponent: TComponent): Boolean;
begin
  // créé dans le concepteur (pas en lecture d'un .dfm)
  Result := (csDesigning in AComponent.ComponentState) and
    ((AComponent.Owner = nil) or not (csLoading in AComponent.Owner.ComponentState));
end;

{ TWUIProgressSteps }

constructor TWUIProgressSteps.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TWUIProgressStepsCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FSteps := TStringList.Create;
  if Designing(Self) then
    for var I := 0 to High(sPsDefaults) do
      FSteps.Add(XT(sPsDefaults[I]));
  FCore.SetSteps(FSteps.ToStringArray);
  FSteps.OnChange := StepsChanged;
  SetBounds(0, 0, 560, 48);
end;

destructor TWUIProgressSteps.Destroy;
begin
  FCore.Free;
  FSteps.Free;
  inherited;
end;

function TWUIProgressSteps.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIProgressSteps.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIProgressSteps.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append(ProgressStepsContentXaml(Name, FCore.Steps, FCore.CurrentStep, FCore.Vertical, FCore.HasError,
    FCore.AllowStepClick));
end;

procedure TWUIProgressSteps.PeerCreated;
begin
  inherited;
  FCore.Attach(Peer as IFrameworkElement, Name);
end;

procedure TWUIProgressSteps.DetachPeer;
begin
  FCore.Detach;
  inherited;
end;

procedure TWUIProgressSteps.CoreChanged(Sender: TObject);
begin
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUIProgressSteps.StepsChanged(Sender: TObject);
begin
  FCore.SetSteps(FSteps.ToStringArray);
  Invalidate;
end;

function TWUIProgressSteps.GetSteps: TStrings;
begin
  Result := FSteps;
end;

procedure TWUIProgressSteps.SetSteps(const Value: TStrings);
begin
  FSteps.Assign(Value);
end;

function TWUIProgressSteps.GetCurrentStep: Integer;
begin
  Result := FCore.CurrentStep;
end;

procedure TWUIProgressSteps.SetCurrentStep(const Value: Integer);
begin
  FCore.CurrentStep := Value;
  Invalidate;
end;

procedure TWUIProgressSteps.Next;
begin
  FCore.Next;
  Invalidate;
end;

procedure TWUIProgressSteps.Previous;
begin
  FCore.Previous;
  Invalidate;
end;

function TWUIProgressSteps.GetCompleted: Boolean;
begin
  Result := FCore.Completed;
end;

function TWUIProgressSteps.GetHasError: Boolean;
begin
  Result := FCore.HasError;
end;

procedure TWUIProgressSteps.SetHasError(const Value: Boolean);
begin
  FCore.HasError := Value;
  Invalidate;
end;

function TWUIProgressSteps.GetAllowStepClick: Boolean;
begin
  Result := FCore.AllowStepClick;
end;

procedure TWUIProgressSteps.SetAllowStepClick(const Value: Boolean);
begin
  FCore.AllowStepClick := Value;
end;

function TWUIProgressSteps.GetOrientation: TWUIStepsOrientation;
begin
  if FCore.Vertical then
    Result := soVertical
  else
    Result := soHorizontal;
end;

procedure TWUIProgressSteps.SetOrientation(const Value: TWUIStepsOrientation);
begin
  FCore.Vertical := Value = soVertical;
  Invalidate;
end;

procedure TWUIProgressSteps.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Title, Desc: string;
  X, Y: Integer;
begin
  var N := FSteps.Count;
  if N = 0 then
  begin
    PaintPlaceholder(C, R, '(Steps)');
    Exit;
  end;
  var D := Sc(32);
  var Vertical := FCore.Vertical;
  // largeur d'une étape à l'horizontale : rond + titre, le reste en traits
  var StepW := 0;
  if not Vertical then
    StepW := Max(D, (R.Width - (N - 1) * Sc(24)) div N);
  X := R.Left + Sc(4);
  Y := R.Top + Sc(4);
  for var I := 0 to N - 1 do
  begin
    var State := StepState(I, FCore.CurrentStep, FCore.HasError);
    StepSplit(FSteps[I], Title, Desc);
    var Circle := Rect(X, Y, X + D, Y + D);
    C.Pen.Width := 1;
    case State of
      ssDone:
        begin
          C.Brush.Color := clFluentAccent;
          C.Pen.Color := clFluentAccent;
        end;
      ssError:
        begin
          C.Brush.Color := clFluentCritical;
          C.Pen.Color := clFluentCritical;
        end;
      ssCurrent:
        begin
          C.Brush.Color := clFluentFill;
          C.Pen.Color := clFluentAccent;
          C.Pen.Width := Sc(2);
        end;
    else
      C.Brush.Color := clFluentFill;
      C.Pen.Color := clFluentStrokeStr;
    end;
    C.Ellipse(Circle);
    case State of
      ssDone:
        PaintGlyph(C, Circle, PS_GLYPH_DONE, clWhite, 14);
      ssError:
        PaintGlyph(C, Circle, PS_GLYPH_ERROR, clWhite, 14);
      ssCurrent:
        PaintText(C, Circle, IntToStr(I + 1), clFluentAccent, 14, True, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    else
      PaintText(C, Circle, IntToStr(I + 1), clFluentTextSec, 14, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    end;
    var TitleColor := clFluentText;
    if State = ssTodo then
      TitleColor := clFluentTextSec
    else if State = ssError then
      TitleColor := clFluentCritical;
    var TitleR := Rect(X + D + Sc(10), Y, IfThen(Vertical, R.Right, X + StepW), Y + D);
    PaintText(C, TitleR, Title, TitleColor, 14, State in [ssCurrent, ssError]);
    if I < N - 1 then
    begin
      C.Pen.Width := Sc(2);
      if I < FCore.CurrentStep then
        C.Pen.Color := clFluentAccent
      else
        C.Pen.Color := clFluentStrokeStr;
      if Vertical then
      begin
        C.MoveTo(X + D div 2, Y + D + Sc(4));
        C.LineTo(X + D div 2, Y + D + Sc(20));
        Inc(Y, D + Sc(24));
      end
      else
      begin
        var TextW := Min(C.TextWidth(Title), StepW - D - Sc(10));
        var LineX := X + D + Sc(10) + TextW + Sc(8);
        Inc(X, StepW + Sc(24));
        C.MoveTo(LineX, Y + D div 2);
        C.LineTo(X - Sc(8), Y + D div 2);
      end;
    end;
  end;
  C.Pen.Width := 1;
end;

{ TWUICodeBox }

constructor TWUICodeBox.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TWUICodeBoxCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FCore.OnComplete := CoreComplete;
  SetBounds(0, 0, 340, 40);
end;

destructor TWUICodeBox.Destroy;
begin
  FCore.Free;
  inherited;
end;

function TWUICodeBox.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUICodeBox.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUICodeBox.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append(CodeBoxContentXaml(Name, FHeader, FCore.CodeLength, FCore.GroupSize, FCore.Digits));
end;

procedure TWUICodeBox.PeerCreated;
begin
  inherited;
  FCore.Header := FHeader;
  FCore.Attach(Peer as IFrameworkElement, Name);
end;

procedure TWUICodeBox.DetachPeer;
begin
  FCore.Detach;
  inherited;
end;

procedure TWUICodeBox.CoreChanged(Sender: TObject);
begin
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUICodeBox.CoreComplete(Sender: TObject);
begin
  if Assigned(FOnComplete) then
    FOnComplete(Self);
end;

procedure TWUICodeBox.Clear;
begin
  FCore.Clear;
  Invalidate;
end;

procedure TWUICodeBox.SetFocus;
begin
  if FCore.IsAttached then
    FCore.SetFocus
  else
    inherited;
end;

function TWUICodeBox.GetCodeLength: Integer;
begin
  Result := FCore.CodeLength;
end;

procedure TWUICodeBox.SetCodeLength(const Value: Integer);
begin
  FCore.CodeLength := Value;
  Invalidate;
end;

function TWUICodeBox.GetGroupSize: Integer;
begin
  Result := FCore.GroupSize;
end;

procedure TWUICodeBox.SetGroupSize(const Value: Integer);
begin
  FCore.GroupSize := Value;
  Invalidate;
end;

function TWUICodeBox.GetDigits: Boolean;
begin
  Result := FCore.Digits;
end;

procedure TWUICodeBox.SetDigits(const Value: Boolean);
begin
  FCore.Digits := Value;
  Invalidate;
end;

function TWUICodeBox.GetValue: string;
begin
  Result := FCore.Value;
end;

procedure TWUICodeBox.SetValue(const Value: string);
begin
  FCore.Value := Value;
  Invalidate;
end;

function TWUICodeBox.GetIsComplete: Boolean;
begin
  Result := FCore.IsComplete;
end;

procedure TWUICodeBox.SetHeader(const Value: string);
begin
  HeaderSizeChanged(FHeader, Value);
  FHeader := Value;
  FCore.Header := Value;
  Invalidate;
end;

procedure TWUICodeBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  PaintHeader(C, R, FHeader);
  var V := FCore.Value;
  var X := R.Left;
  var W := Sc(44);
  for var I := 0 to FCore.CodeLength - 1 do
  begin
    if (FCore.GroupSize > 0) and (I > 0) and (I mod FCore.GroupSize = 0) then
    begin
      PaintText(C, Rect(X, R.Top, X + Sc(10), R.Bottom), '–', clFluentTextSec, 18, False,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE);
      Inc(X, Sc(18));
    end;
    var Box := Rect(X, R.Top, X + W, R.Bottom);
    PaintBox(C, Box, clFluentFill, clFluentStroke);
    if I < Length(V) then
      PaintText(C, Box, V[I + 1], clFluentText, 20, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
    Inc(X, W + Sc(8));
  end;
end;

{ TWUIPasswordStrength }

constructor TWUIPasswordStrength.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TWUIPasswordStrengthCore.Create(Self);
  FCore.OnChange := CoreChanged;
  SetBounds(0, 0, 300, 56);
end;

destructor TWUIPasswordStrength.Destroy;
begin
  FCore.Free;
  inherited;
end;

function TWUIPasswordStrength.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIPasswordStrength.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIPasswordStrength.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append(PasswordStrengthContentXaml(Name, FHeader, FTextHint));
end;

procedure TWUIPasswordStrength.PeerCreated;
begin
  inherited;
  FCore.Header := FHeader;
  FCore.PlaceholderText := FTextHint;
  FCore.Attach(Peer as IFrameworkElement, Name);
end;

procedure TWUIPasswordStrength.DetachPeer;
begin
  FCore.Detach;
  inherited;
end;

procedure TWUIPasswordStrength.CoreChanged(Sender: TObject);
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TWUIPasswordStrength.GetPassword: string;
begin
  Result := FCore.Password;
end;

procedure TWUIPasswordStrength.SetPassword(const Value: string);
begin
  FCore.Password := Value;
  Invalidate;
end;

function TWUIPasswordStrength.GetScore: Integer;
begin
  Result := FCore.Score;
end;

function TWUIPasswordStrength.GetStrengthText: string;
begin
  Result := FCore.StrengthText;
end;

procedure TWUIPasswordStrength.SetHeader(const Value: string);
begin
  HeaderSizeChanged(FHeader, Value);
  FHeader := Value;
  FCore.Header := Value;
  Invalidate;
end;

procedure TWUIPasswordStrength.SetTextHint(const Value: string);
begin
  FTextHint := Value;
  FCore.PlaceholderText := Value;
  Invalidate;
end;

procedure TWUIPasswordStrength.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  PaintHeader(C, R, FHeader);
  var Box := Rect(R.Left, R.Top, R.Right, R.Top + Sc(32));
  PaintBox(C, Box, clFluentFill, clFluentStroke);
  if FTextHint <> '' then
    PaintText(C, Rect(Box.Left + Sc(11), Box.Top, Box.Right, Box.Bottom), FTextHint, clFluentTextHint);
  // jauge : quatre segments éteints
  var SegW := (R.Width - 3 * Sc(4)) div PW_SEG_COUNT;
  var Y := Box.Bottom + Sc(8);
  for var I := 0 to PW_SEG_COUNT - 1 do
  begin
    var X := R.Left + I * (SegW + Sc(4));
    PaintBox(C, Rect(X, Y, X + SegW, Y + Sc(4)), clFluentStroke, clFluentStroke, 2);
  end;
end;

{ TWUIHoldButton }

constructor TWUIHoldButton.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TWUIHoldButtonCore.Create(Self);
  FCore.OnConfirm := CoreConfirm;
  if Designing(Self) then
    Caption := XT(sHbDefault);
  SetBounds(0, 0, 200, 32);
end;

destructor TWUIHoldButton.Destroy;
begin
  FCore.Free;
  inherited;
end;

function TWUIHoldButton.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIHoldButton.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIHoldButton.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append(HoldButtonContentXaml(Name, Caption, FCore.Kind, FCore.HoldTime));
end;

procedure TWUIHoldButton.PeerCreated;
begin
  inherited;
  FCore.Caption := Caption;
  FCore.Attach(Peer as IFrameworkElement, Name);
end;

procedure TWUIHoldButton.DetachPeer;
begin
  FCore.Detach;
  inherited;
end;

procedure TWUIHoldButton.CaptionChanged;
begin
  FCore.Caption := Caption;
end;

procedure TWUIHoldButton.CoreConfirm(Sender: TObject);
begin
  if Assigned(FOnConfirm) then
    FOnConfirm(Self);
end;

function TWUIHoldButton.GetHoldTime: Integer;
begin
  Result := FCore.HoldTime;
end;

procedure TWUIHoldButton.SetHoldTime(const Value: Integer);
begin
  FCore.HoldTime := Value;
end;

function TWUIHoldButton.GetKind: TWUIHoldKind;
begin
  Result := FCore.Kind;
end;

procedure TWUIHoldButton.SetKind(const Value: TWUIHoldKind);
begin
  FCore.Kind := Value;
  Invalidate;
end;

procedure TWUIHoldButton.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  if FCore.Kind = hkAccent then
  begin
    PaintBox(C, R, clFluentAccent, clFluentAccent);
    PaintText(C, R, Caption, clWhite, 14, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end
  else
  begin
    PaintBox(C, R, clFluentFill, clFluentStroke);
    // amorce du remplissage : la couleur de la confirmation
    var Fill := R;
    Fill.Right := Fill.Left + Sc(6);
    InflateRect(Fill, 0, -Sc(1));
    Inc(Fill.Left, Sc(1));
    if FCore.Kind = hkCritical then
      C.Brush.Color := clFluentCritical
    else
      C.Brush.Color := clFluentAccent;
    C.FillRect(Fill);
    PaintText(C, R, Caption, clFluentText, 14, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
end;

end.
