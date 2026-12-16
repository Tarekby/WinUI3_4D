{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.XamlExtras;

// Extensions WinUI for Delphi : ProgressSteps, CodeBox, PasswordStrength et HoldButton
// dans les fenêtres et pages XAML (WinUI.Xaml.Runtime). Ajouter cette unité à la clause
// uses du projet. Balises : voir WinUI.Ext.ExtraTags.
//
//   <wui:ProgressSteps x:Name="psOrder" …/>       champ : psOrder: TXamlProgressSteps
//   <wui:CodeBox x:Name="cbOtp" …/>               champ : cbOtp: TXamlCodeBox
//   <wui:PasswordStrength x:Name="psPass" …/>     champ : psPass: TXamlPasswordStrength
//   <wui:HoldButton x:Name="hbDelete" …/>         champ : hbDelete: TXamlHoldButton
//
// Liaisons : CurrentStep, Value et Password acceptent {Binding …, Mode=TwoWay} ; la
// valeur passe par la propriété native Tag de la racine, suivie dans les deux sens.

interface

uses
  System.SysUtils, System.Classes, Winapi.WinRT, Winapi.Microsoft.UI.Xaml, WinUI.Xaml.Loader, WinUI.Xaml.Runtime,
  WinUI.Ext.ExtraXaml, WinUI.Ext.Extras, WinUI.Ext.XamlPickers;

type
  TXamlProgressSteps = class(TXamlKitObject)
  private
    FCore: TWUIProgressStepsCore;
    FMarkupApplied: Boolean;
    FOnChange: TNotifyEvent;
    FLink: TXamlTagLink;
    procedure CoreChanged(Sender: TObject);
    procedure TagChanged;
    function GetCurrentStep: Integer;
    procedure SetCurrentStep(const Value: Integer);
    function GetCount: Integer;
    function GetCompleted: Boolean;
    function GetHasError: Boolean;
    procedure SetHasError(const Value: Boolean);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    /// Étapes « Titre;Description »
    procedure SetSteps(const ASteps: TArray<string>);
    procedure Next;
    procedure Previous;
    property CurrentStep: Integer read GetCurrentStep write SetCurrentStep;
    property Count: Integer read GetCount;
    property Completed: Boolean read GetCompleted;
    property HasError: Boolean read GetHasError write SetHasError;
    property Core: TWUIProgressStepsCore read FCore;
    /// Étape changée par l'utilisateur (clic sur une étape terminée)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TXamlCodeBox = class(TXamlKitObject)
  private
    FCore: TWUICodeBoxCore;
    FMarkupApplied: Boolean;
    FOnChange: TNotifyEvent;
    FOnComplete: TNotifyEvent;
    FLink: TXamlTagLink;
    procedure CoreChanged(Sender: TObject);
    procedure CoreComplete(Sender: TObject);
    procedure TagChanged;
    function GetValue: string;
    procedure SetValue(const Value: string);
    function GetIsComplete: Boolean;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    procedure Clear;
    procedure SetFocus;
    property Value: string read GetValue write SetValue;
    property IsComplete: Boolean read GetIsComplete;
    property Core: TWUICodeBoxCore read FCore;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnComplete: TNotifyEvent read FOnComplete write FOnComplete;
  end;

  TXamlPasswordStrength = class(TXamlKitObject)
  private
    FCore: TWUIPasswordStrengthCore;
    FMarkupApplied: Boolean;
    FOnChange: TNotifyEvent;
    FLink: TXamlTagLink;
    procedure CoreChanged(Sender: TObject);
    procedure TagChanged;
    function GetPassword: string;
    procedure SetPassword(const Value: string);
    function GetScore: Integer;
    function GetStrengthText: string;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    property Password: string read GetPassword write SetPassword;
    property Score: Integer read GetScore;
    property StrengthText: string read GetStrengthText;
    property Core: TWUIPasswordStrengthCore read FCore;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TXamlHoldButton = class(TXamlKitObject)
  private
    FCore: TWUIHoldButtonCore;
    FMarkupApplied: Boolean;
    FOnConfirm: TNotifyEvent;
    procedure CoreConfirm(Sender: TObject);
    function GetCaption: string;
    procedure SetCaption(const Value: string);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    property Caption: string read GetCaption write SetCaption;
    property Core: TWUIHoldButtonCore read FCore;
    property OnConfirm: TNotifyEvent read FOnConfirm write FOnConfirm;
  end;

implementation

uses
  System.Win.WinRT, Winapi.Foundation, Winapi.Microsoft.CommonTypes, WinUI.Interop, WinUI.Ext.ExtraTags;

function IsMarkup(const S: string): Boolean;
begin
  Result := S.TrimLeft.StartsWith('{');
end;

function IsTrue(const S: string): Boolean;
begin
  Result := SameText(S.Trim, 'True');
end;

// Valeur liée -> entier (Int32, Int64, Double ou texte)
function TagToInt(const V: IInspectable): Integer;
var
  PV: IPropertyValue;
begin
  Result := 0;
  if not Supports(V, IPropertyValue, PV) then
    Exit;
  case PV.&Type of
    PropertyType.Int32:
      Result := PV.GetInt32;
    PropertyType.Int64:
      Result := PV.GetInt64;
    PropertyType.Double:
      Result := Round(PV.GetDouble);
    PropertyType.String:
      Result := StrToIntDef(WUIUnboxString(V).Trim, 0);
  end;
end;

function TagToText(const V: IInspectable): string;
var
  PV: IPropertyValue;
begin
  Result := '';
  if Supports(V, IPropertyValue, PV) and (PV.&Type = PropertyType.String) then
    Result := WUIUnboxString(V);
end;

{ TXamlProgressSteps }

constructor TXamlProgressSteps.Create;
begin
  inherited Create;
  FCore := TWUIProgressStepsCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FLink := TXamlTagLink.Create;
end;

destructor TXamlProgressSteps.Destroy;
begin
  FLink.Free;
  FCore.Free;
  inherited;
end;

procedure TXamlProgressSteps.CoreChanged(Sender: TObject);
begin
  FLink.SetValue(TPropertyValue.CreateInt32(FCore.CurrentStep));
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TXamlProgressSteps.TagChanged;
begin
  FCore.CurrentStep := TagToInt(FLink.Value);
end;

procedure TXamlProgressSteps.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
begin
  if not FMarkupApplied then
  begin
    FMarkupApplied := True;
    FCore.SetSteps(ExtraStepsOf(AKit.Items, XamlKitProp(AKit.Props, 'Items', '')));
    FCore.Vertical := SameText(XamlKitProp(AKit.Props, 'Orientation', '').Trim, 'Vertical');
    FCore.HasError := IsTrue(XamlKitProp(AKit.Props, 'HasError', ''));
    FCore.AllowStepClick := IsTrue(XamlKitProp(AKit.Props, 'AllowStepClick', ''));
    var Current := XamlKitProp(AKit.Props, 'CurrentStep', '0');
    if not IsMarkup(Current) then
      FCore.CurrentStep := StrToIntDef(Current.Trim, 0);
  end;
  FLink.Unhook;
  FCore.Attach(AElement, AKit.Name);
  if IsMarkup(XamlKitProp(AKit.Props, 'CurrentStep', '')) then
  begin
    FLink.Hook(AElement as IDependencyObject, TagChanged);
    TagChanged;
  end;
end;

procedure TXamlProgressSteps.Detach;
begin
  FLink.Unhook;
  FCore.Detach;
end;

procedure TXamlProgressSteps.SetSteps(const ASteps: TArray<string>);
begin
  FCore.SetSteps(ASteps);
end;

procedure TXamlProgressSteps.Next;
begin
  FCore.Next;
  FLink.SetValue(TPropertyValue.CreateInt32(FCore.CurrentStep));
end;

procedure TXamlProgressSteps.Previous;
begin
  FCore.Previous;
  FLink.SetValue(TPropertyValue.CreateInt32(FCore.CurrentStep));
end;

function TXamlProgressSteps.GetCurrentStep: Integer;
begin
  Result := FCore.CurrentStep;
end;

procedure TXamlProgressSteps.SetCurrentStep(const Value: Integer);
begin
  FCore.CurrentStep := Value;
  FLink.SetValue(TPropertyValue.CreateInt32(FCore.CurrentStep));
end;

function TXamlProgressSteps.GetCount: Integer;
begin
  Result := FCore.Count;
end;

function TXamlProgressSteps.GetCompleted: Boolean;
begin
  Result := FCore.Completed;
end;

function TXamlProgressSteps.GetHasError: Boolean;
begin
  Result := FCore.HasError;
end;

procedure TXamlProgressSteps.SetHasError(const Value: Boolean);
begin
  FCore.HasError := Value;
end;

{ TXamlCodeBox }

constructor TXamlCodeBox.Create;
begin
  inherited Create;
  FCore := TWUICodeBoxCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FCore.OnComplete := CoreComplete;
  FLink := TXamlTagLink.Create;
end;

destructor TXamlCodeBox.Destroy;
begin
  FLink.Free;
  FCore.Free;
  inherited;
end;

procedure TXamlCodeBox.CoreChanged(Sender: TObject);
begin
  FLink.SetValue(WUIBoxString(FCore.Value));
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TXamlCodeBox.CoreComplete(Sender: TObject);
begin
  if Assigned(FOnComplete) then
    FOnComplete(Self);
end;

procedure TXamlCodeBox.TagChanged;
begin
  FCore.Value := TagToText(FLink.Value);
end;

procedure TXamlCodeBox.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
begin
  if not FMarkupApplied then
  begin
    FMarkupApplied := True;
    FCore.Header := XamlKitProp(AKit.Props, 'Header', '');
    FCore.CodeLength := StrToIntDef(XamlKitProp(AKit.Props, 'Length', '6'), 6);
    FCore.GroupSize := StrToIntDef(XamlKitProp(AKit.Props, 'GroupSize', '0'), 0);
    FCore.Digits := not SameText(XamlKitProp(AKit.Props, 'Digits', 'True').Trim, 'False');
    var V := XamlKitProp(AKit.Props, 'Value', '');
    if not IsMarkup(V) then
      FCore.Value := V;
  end;
  FLink.Unhook;
  FCore.Attach(AElement, AKit.Name);
  if IsMarkup(XamlKitProp(AKit.Props, 'Value', '')) then
  begin
    FLink.Hook(AElement as IDependencyObject, TagChanged);
    TagChanged;
  end;
end;

procedure TXamlCodeBox.Detach;
begin
  FLink.Unhook;
  FCore.Detach;
end;

procedure TXamlCodeBox.Clear;
begin
  FCore.Clear;
  FLink.SetValue(WUIBoxString(''));
end;

procedure TXamlCodeBox.SetFocus;
begin
  FCore.SetFocus;
end;

function TXamlCodeBox.GetValue: string;
begin
  Result := FCore.Value;
end;

procedure TXamlCodeBox.SetValue(const Value: string);
begin
  FCore.Value := Value;
  FLink.SetValue(WUIBoxString(FCore.Value));
end;

function TXamlCodeBox.GetIsComplete: Boolean;
begin
  Result := FCore.IsComplete;
end;

{ TXamlPasswordStrength }

constructor TXamlPasswordStrength.Create;
begin
  inherited Create;
  FCore := TWUIPasswordStrengthCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FLink := TXamlTagLink.Create;
end;

destructor TXamlPasswordStrength.Destroy;
begin
  FLink.Free;
  FCore.Free;
  inherited;
end;

procedure TXamlPasswordStrength.CoreChanged(Sender: TObject);
begin
  FLink.SetValue(WUIBoxString(FCore.Password));
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TXamlPasswordStrength.TagChanged;
begin
  FCore.Password := TagToText(FLink.Value);
end;

procedure TXamlPasswordStrength.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
begin
  if not FMarkupApplied then
  begin
    FMarkupApplied := True;
    FCore.Header := XamlKitProp(AKit.Props, 'Header', '');
    FCore.PlaceholderText := XamlKitProp(AKit.Props, 'PlaceholderText', '');
  end;
  FLink.Unhook;
  FCore.Attach(AElement, AKit.Name);
  if IsMarkup(XamlKitProp(AKit.Props, 'Password', '')) then
  begin
    FLink.Hook(AElement as IDependencyObject, TagChanged);
    TagChanged;
  end;
end;

procedure TXamlPasswordStrength.Detach;
begin
  FLink.Unhook;
  FCore.Detach;
end;

function TXamlPasswordStrength.GetPassword: string;
begin
  Result := FCore.Password;
end;

procedure TXamlPasswordStrength.SetPassword(const Value: string);
begin
  FCore.Password := Value;
  FLink.SetValue(WUIBoxString(Value));
end;

function TXamlPasswordStrength.GetScore: Integer;
begin
  Result := FCore.Score;
end;

function TXamlPasswordStrength.GetStrengthText: string;
begin
  Result := FCore.StrengthText;
end;

{ TXamlHoldButton }

constructor TXamlHoldButton.Create;
begin
  inherited Create;
  FCore := TWUIHoldButtonCore.Create(Self);
  FCore.OnConfirm := CoreConfirm;
end;

destructor TXamlHoldButton.Destroy;
begin
  FCore.Free;
  inherited;
end;

procedure TXamlHoldButton.CoreConfirm(Sender: TObject);
begin
  if Assigned(FOnConfirm) then
    FOnConfirm(Self);
end;

procedure TXamlHoldButton.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
begin
  if not FMarkupApplied then
  begin
    FMarkupApplied := True;
    FCore.Caption := XamlKitProp(AKit.Props, 'Content', '');
    FCore.Kind := TWUIHoldKind(ExtraHoldKindOf(XamlKitProp(AKit.Props, 'Kind', '')));
    FCore.HoldTime := StrToIntDef(XamlKitProp(AKit.Props, 'HoldTime', '1200'), 1200);
  end;
  FCore.Attach(AElement, AKit.Name);
end;

procedure TXamlHoldButton.Detach;
begin
  FCore.Detach;
end;

function TXamlHoldButton.GetCaption: string;
begin
  Result := FCore.Caption;
end;

procedure TXamlHoldButton.SetCaption(const Value: string);
begin
  FCore.Caption := Value;
end;

initialization
  XamlRegisterKitObject('ProgressSteps', TXamlProgressSteps);
  XamlRegisterKitObject('CodeBox', TXamlCodeBox);
  XamlRegisterKitObject('PasswordStrength', TXamlPasswordStrength);
  XamlRegisterKitObject('HoldButton', TXamlHoldButton);

end.
