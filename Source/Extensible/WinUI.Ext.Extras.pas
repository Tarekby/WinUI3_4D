{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.Extras;

// Extensions WinUI for Delphi : moteur d'exécution de ProgressSteps, CodeBox,
// PasswordStrength et HoldButton, partagé par le designer (WinUI.Ext.ExtraControls) et le
// XAML (WinUI.Ext.XamlExtras). XAML : WinUI.Ext.ExtraXaml.
//
// - TWUIProgressStepsCore : étapes numérotées d'un parcours (commande, inscription…) ;
//   étapes terminées cochées, étape en cours, erreur ; traits remplis par une transition
//   d'échelle native ; retour à une étape terminée par un clic (AllowStepClick).
// - TWUICodeBoxCore : code à usage unique (OTP), une case par caractère ; la saisie passe
//   à la case suivante, Retour arrière revient en arrière, un collage remplit les cases.
// - TWUIPasswordStrengthCore : PasswordBox natif et jauge de force en quatre segments.
// - TWUIHoldButtonCore : bouton à maintenir appuyé pour confirmer une action (le fond se
//   remplit par un Storyboard natif ; relâché trop tôt, rien ne se passe).
//
// Comme pour les autres extensions : les gestionnaires ne capturent pas l'élément natif ;
// les objets Delphi sont protégés par un témoin de vie (IWUIAlive).

interface

uses
  System.SysUtils, System.Classes, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, Winapi.Microsoft.UI.Xaml.Media, WinUI.Interop,
  WinUI.Ext.ExtraXaml;

type
  TWUIProgressStepsCore = class
  private
    FSteps: TArray<string>;
    FCurrent: Integer;
    FVertical: Boolean;
    FError: Boolean;
    FClickable: Boolean;
    FOnChange: TNotifyEvent;
    FSender: TObject;
    // élément rattaché
    FAlive: IWUIAlive;
    FRoot: IFrameworkElement;
    FName: string;
    FGrid: IFrameworkElement;   // grille des étapes (PS_STEPS)
    procedure SetCurrent(Value: Integer);
    procedure SetVertical(const Value: Boolean);
    procedure SetError(const Value: Boolean);
    procedure SetClickable(const Value: Boolean);
    function GetCount: Integer;
    function GetCompleted: Boolean;
    function Part(const ASuffix: string; AIndex: Integer): IInspectable;
    function StepProc(AIndex: Integer): TProc;
    procedure HookSteps;
    procedure Rebuild;
    procedure Apply;
  public
    constructor Create(ASender: TObject = nil);
    destructor Destroy; override;
    procedure Attach(const ARoot: IFrameworkElement; const AName: string);
    procedure Detach;
    function IsAttached: Boolean;
    /// Étapes « Titre;Description » (par code : pas d'OnChange)
    procedure SetSteps(const ASteps: TArray<string>);
    function Steps: TArray<string>;
    /// Étape suivante / précédente (par code : pas d'OnChange)
    procedure Next;
    procedure Previous;
    /// Étape en cours (0 à Count ; Count : toutes terminées)
    property CurrentStep: Integer read FCurrent write SetCurrent;
    property Count: Integer read GetCount;
    property Completed: Boolean read GetCompleted;
    property Vertical: Boolean read FVertical write SetVertical;
    /// L'étape en cours est signalée en erreur
    property HasError: Boolean read FError write SetError;
    /// Clic sur une étape terminée : on y revient (OnChange)
    property AllowStepClick: Boolean read FClickable write SetClickable;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TWUICodeBoxCore = class
  private
    FLength: Integer;
    FGroupSize: Integer;
    FDigits: Boolean;
    FHeader: string;
    FChars: TArray<string>;
    FWasComplete: Boolean;
    FOnChange: TNotifyEvent;
    FOnComplete: TNotifyEvent;
    FSender: TObject;
    // élément rattaché
    FAlive: IWUIAlive;
    FRoot: IFrameworkElement;
    FName: string;
    FPanel: IFrameworkElement;   // StackPanel des cases (CB_BOXES)
    FBoxes: TArray<ITextBox>;
    FHeaderText: ITextBlock;
    procedure SetLength_(Value: Integer);
    procedure SetGroupSize(Value: Integer);
    procedure SetDigits(const Value: Boolean);
    procedure SetHeader(const Value: string);
    function GetValue: string;
    procedure SetValue(const Value: string);
    function GetComplete: Boolean;
    procedure HookBoxes;
    procedure Rebuild;
    procedure WriteBoxes;
    procedure FocusBox(AIndex: Integer);
    procedure BoxChanged(AIndex: Integer);
    procedure BoxKey(AIndex: Integer; const E: Input_IKeyRoutedEventArgs);
    function ChangedProc(AIndex: Integer): TProc;
    function KeyProc(AIndex: Integer): TProc<Input_IKeyRoutedEventArgs>;
    function FocusProc(AIndex: Integer): TProc;
    procedure UserChanged;
  public
    constructor Create(ASender: TObject = nil);
    destructor Destroy; override;
    procedure Attach(const ARoot: IFrameworkElement; const AName: string);
    procedure Detach;
    function IsAttached: Boolean;
    procedure Clear;
    /// Focus sur la première case vide (la dernière si toutes sont remplies)
    procedure SetFocus;
    /// Nombre de cases (1 à 12)
    property CodeLength: Integer read FLength write SetLength_;
    /// Un tiret toutes les GroupSize cases (0 : aucun)
    property GroupSize: Integer read FGroupSize write SetGroupSize;
    /// Chiffres seuls (sinon lettres et chiffres, en majuscules)
    property Digits: Boolean read FDigits write SetDigits;
    property Header: string read FHeader write SetHeader;
    /// Code saisi (par code : pas d'OnChange)
    property Value: string read GetValue write SetValue;
    property IsComplete: Boolean read GetComplete;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Toutes les cases viennent d'être remplies par l'utilisateur
    property OnComplete: TNotifyEvent read FOnComplete write FOnComplete;
  end;

  TWUIPasswordStrengthCore = class
  private
    FPassword: string;
    FHeader: string;
    FPlaceholder: string;
    FOnChange: TNotifyEvent;
    FSender: TObject;
    // élément rattaché
    FAlive: IWUIAlive;
    FRoot: IFrameworkElement;
    FName: string;
    FBox: IPasswordBox;
    procedure SetPassword(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetPlaceholder(const Value: string);
    function GetScore: Integer;
    function GetStrengthText: string;
    procedure Apply;
  public
    constructor Create(ASender: TObject = nil);
    destructor Destroy; override;
    procedure Attach(const ARoot: IFrameworkElement; const AName: string);
    procedure Detach;
    function IsAttached: Boolean;
    /// Mot de passe (par code : pas d'OnChange)
    property Password: string read FPassword write SetPassword;
    /// Force : 0 (vide) à 4 (fort), voir PasswordScore
    property Score: Integer read GetScore;
    /// Libellé de la force (« Moyen »), '' si vide
    property StrengthText: string read GetStrengthText;
    property Header: string read FHeader write SetHeader;
    property PlaceholderText: string read FPlaceholder write SetPlaceholder;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TWUIHoldButtonCore = class
  private
    FCaption: string;
    FKind: TWUIHoldKind;
    FHoldMs: Integer;
    FHolding: Boolean;
    FOnConfirm: TNotifyEvent;
    FSender: TObject;
    // élément rattaché
    FAlive: IWUIAlive;
    FRoot: IFrameworkElement;
    FName: string;
    FButton: IButton;
    FText: ITextBlock;
    FStoryboard: Animation_IStoryboard;
    FPressToken: Int64;
    FFlyout: Primitives_IFlyoutBase;   // confirmation sans appui maintenu
    FAsk: ITextBlock;
    FPressSeen: Boolean;               // appui (pointeur, Espace) avant le Click
    FReleaseTick: UInt64;
    procedure SetCaption(const Value: string);
    procedure SetHoldMs(Value: Integer);
    procedure SetKind(const Value: TWUIHoldKind);
    procedure ApplyDuration;
    procedure ApplyKind;
    procedure StartHold;
    procedure CancelHold;
    procedure HoldCompleted;
    procedure ButtonClicked;
  public
    constructor Create(ASender: TObject = nil);
    destructor Destroy; override;
    procedure Attach(const ARoot: IFrameworkElement; const AName: string);
    procedure Detach;
    function IsAttached: Boolean;
    property Caption: string read FCaption write SetCaption;
    /// Durée d'appui (ms) avant confirmation
    property HoldTime: Integer read FHoldMs write SetHoldMs;
    property Kind: TWUIHoldKind read FKind write SetKind;
    /// L'utilisateur a maintenu le bouton jusqu'au bout
    property OnConfirm: TNotifyEvent read FOnConfirm write FOnConfirm;
  end;

implementation

uses
  System.Math, Winapi.Foundation, WinUI.Ext.Combos, WinUI.Xaml.Lang;

function FindPart(const ARoot: IFrameworkElement; const AName, ASuffix: string): IInspectable;
begin
  Result := ARoot.FindName(TWindowsString(AName + ASuffix));
  if Result = nil then
    raise Exception.CreateFmt('%s: part %s not found', [AName, ASuffix]);
end;

// Style local AKey (ressources de AOwner, la racine qui les déclare)
procedure SetLocalStyle(const AOwner: IFrameworkElement; const AElement: IInspectable; const AKey: string);
var
  S: IStyle;
begin
  if (AOwner = nil) or (AElement = nil) then
    Exit;
  var Map := AOwner.Resources as IMap_2__IInspectable__IInspectable;
  var Key := WUIBoxString(AKey);
  if Map.HasKey(Key) and Supports(Map.Lookup(Key), IStyle, S) then
    (AElement as IFrameworkElement).Style := S;
end;

// Panneau parent de AElement : son contenu est remplacé par ANew
procedure ReplaceChild(const AElement: IFrameworkElement; const ANew: IInspectable);
begin
  var Children := (AElement.Parent as IPanel).Children as IVector_1__IUIElement;
  Children.Clear;
  Children.Append(ANew as IUIElement);
end;

procedure SetAutomationName(const AElement: IInspectable; const AName: string);
begin
  TAutomation_AutomationProperties.SetName(AElement as IDependencyObject, TWindowsString(AName));
end;

{ TWUIProgressStepsCore }

constructor TWUIProgressStepsCore.Create(ASender: TObject);
begin
  inherited Create;
  FSender := ASender;
  if FSender = nil then
    FSender := Self;
end;

destructor TWUIProgressStepsCore.Destroy;
begin
  Detach;
  inherited;
end;

function TWUIProgressStepsCore.GetCount: Integer;
begin
  Result := Length(FSteps);
end;

function TWUIProgressStepsCore.GetCompleted: Boolean;
begin
  Result := (Count > 0) and (FCurrent >= Count);
end;

function TWUIProgressStepsCore.Steps: TArray<string>;
begin
  Result := Copy(FSteps);
end;

procedure TWUIProgressStepsCore.SetSteps(const ASteps: TArray<string>);
begin
  FSteps := Copy(ASteps);
  FCurrent := EnsureRange(FCurrent, 0, Count);
  Rebuild;
end;

procedure TWUIProgressStepsCore.SetCurrent(Value: Integer);
begin
  FCurrent := EnsureRange(Value, 0, Count);
  Apply;
end;

procedure TWUIProgressStepsCore.Next;
begin
  SetCurrent(FCurrent + 1);
end;

procedure TWUIProgressStepsCore.Previous;
begin
  SetCurrent(FCurrent - 1);
end;

procedure TWUIProgressStepsCore.SetVertical(const Value: Boolean);
begin
  if FVertical = Value then
    Exit;
  FVertical := Value;
  Rebuild;
end;

procedure TWUIProgressStepsCore.SetError(const Value: Boolean);
begin
  FError := Value;
  Apply;
end;

procedure TWUIProgressStepsCore.SetClickable(const Value: Boolean);
begin
  FClickable := Value;
  Apply;
end;

function TWUIProgressStepsCore.IsAttached: Boolean;
begin
  Result := FGrid <> nil;
end;

function TWUIProgressStepsCore.Part(const ASuffix: string; AIndex: Integer): IInspectable;
begin
  Result := FindPart(FGrid, FName, ASuffix + IntToStr(AIndex));
end;

procedure TWUIProgressStepsCore.Attach(const ARoot: IFrameworkElement; const AName: string);
begin
  Detach;
  FRoot := ARoot;
  FName := AName;
  FGrid := FindPart(ARoot, AName, PS_STEPS) as IFrameworkElement;
  HookSteps;
  Apply;
end;

procedure TWUIProgressStepsCore.Detach;
begin
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
  FGrid := nil;
  FRoot := nil;
end;

function TWUIProgressStepsCore.StepProc(AIndex: Integer): TProc;
begin
  Result :=
    procedure
    begin
      if not FClickable or (AIndex >= FCurrent) then
        Exit;
      SetCurrent(AIndex);
      if Assigned(FOnChange) then
        FOnChange(FSender);
    end;
end;

procedure TWUIProgressStepsCore.HookSteps;
begin
  if FAlive <> nil then
    FAlive.Kill;
  FAlive := WUINewAlive;
  for var I := 0 to Count - 1 do
    (Part(PS_STEP, I) as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(StepProc(I), FAlive));
end;

// Étapes ou orientation changées : nouvelle grille, chargée seule (ses styles locaux
// avec elle), à la place de l'ancienne
procedure TWUIProgressStepsCore.Rebuild;
begin
  if FGrid = nil then
    Exit;
  var NewGrid := WUILoadXaml(ProgressStepsContentXaml(FName, FSteps, FCurrent, FVertical, FError,
    FClickable)) as IFrameworkElement;
  ReplaceChild(FGrid, NewGrid);
  FGrid := NewGrid;
  HookSteps;
  Apply;
end;

// États des étapes : styles locaux (couleurs de thème, transition de couleur native),
// numéro ou glyphe, trait rempli (transition d'échelle native), nom accessible
procedure TWUIProgressStepsCore.Apply;
var
  Title: string;
  Desc: string;
  V: Numerics_Vector3;
begin
  if FGrid = nil then
    Exit;
  for var I := 0 to Count - 1 do
  begin
    var State := StepState(I, FCurrent, FError);
    SetLocalStyle(FGrid, Part(PS_CIRCLE, I), PS_CIRCLE_STYLES[Ord(State)]);
    var Num := Part(PS_NUM, I);
    SetLocalStyle(FGrid, Num, PS_NUM_STYLES[Ord(State)]);
    ExtSetVis(Num, State in [ssTodo, ssCurrent]);
    var Glyph := Part(PS_GLYPH, I) as IFontIcon;
    if State = ssError then
      Glyph.Glyph := TWindowsString(PS_GLYPH_ERROR)
    else
      Glyph.Glyph := TWindowsString(PS_GLYPH_DONE);
    ExtSetVis(Glyph, State in [ssDone, ssError]);
    SetLocalStyle(FGrid, Part(PS_TITLE, I), PS_TITLE_STYLES[Ord(State)]);
    var Step := Part(PS_STEP, I);
    (Step as IControl).IsEnabled := FClickable and (State = ssDone);
    StepSplit(FSteps[I], Title, Desc);
    SetAutomationName(Step, StepAccessibleName(I, Count, Title, State));
    if I < Count - 1 then
    begin
      var Filled: Single := IfThen(I < FCurrent, 1, 0);
      V.X := 1;
      V.Y := 1;
      V.Z := 1;
      if FVertical then
        V.Y := Filled
      else
        V.X := Filled;
      (Part(PS_LINE, I) as IUIElement).Scale := V;
    end;
  end;
end;

{ TWUICodeBoxCore }

constructor TWUICodeBoxCore.Create(ASender: TObject);
begin
  inherited Create;
  FSender := ASender;
  if FSender = nil then
    FSender := Self;
  FLength := 6;
  FDigits := True;
  System.SetLength(FChars, FLength);
end;

destructor TWUICodeBoxCore.Destroy;
begin
  Detach;
  inherited;
end;

function TWUICodeBoxCore.GetValue: string;
begin
  Result := string.Join('', FChars);
end;

function TWUICodeBoxCore.GetComplete: Boolean;
begin
  Result := True;
  for var C in FChars do
    if C = '' then
      Exit(False);
end;

procedure TWUICodeBoxCore.SetValue(const Value: string);
begin
  var S := CodeFilter(Value, FDigits);
  for var I := 0 to FLength - 1 do
    if I < Length(S) then
      FChars[I] := S[I + 1]
    else
      FChars[I] := '';
  FWasComplete := GetComplete;
  WriteBoxes;
end;

procedure TWUICodeBoxCore.Clear;
begin
  SetValue('');
end;

procedure TWUICodeBoxCore.SetLength_(Value: Integer);
begin
  Value := EnsureRange(Value, 1, 12);
  if Value = FLength then
    Exit;
  var Old := GetValue;
  FLength := Value;
  System.SetLength(FChars, FLength);
  SetValue(Old);
  Rebuild;
end;

procedure TWUICodeBoxCore.SetGroupSize(Value: Integer);
begin
  Value := Max(Value, 0);
  if Value = FGroupSize then
    Exit;
  FGroupSize := Value;
  Rebuild;
end;

procedure TWUICodeBoxCore.SetDigits(const Value: Boolean);
begin
  if Value = FDigits then
    Exit;
  FDigits := Value;
  SetValue(GetValue);
  Rebuild;
end;

procedure TWUICodeBoxCore.SetHeader(const Value: string);
begin
  FHeader := Value;
  if FHeaderText <> nil then
  begin
    FHeaderText.Text := TWindowsString(Value);
    ExtSetVis(FHeaderText, Value <> '');
  end;
end;

function TWUICodeBoxCore.IsAttached: Boolean;
begin
  Result := FPanel <> nil;
end;

procedure TWUICodeBoxCore.Attach(const ARoot: IFrameworkElement; const AName: string);
begin
  Detach;
  FRoot := ARoot;
  FName := AName;
  FHeaderText := FindPart(ARoot, AName, EX_HEADER) as ITextBlock;
  FPanel := FindPart(ARoot, AName, CB_BOXES) as IFrameworkElement;
  SetHeader(FHeader);
  HookBoxes;
  WriteBoxes;
end;

procedure TWUICodeBoxCore.Detach;
begin
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
  FBoxes := nil;
  FPanel := nil;
  FHeaderText := nil;
  FRoot := nil;
end;

procedure TWUICodeBoxCore.Rebuild;
begin
  if FPanel = nil then
    Exit;
  var NewPanel := WUILoadXaml(CodeBoxesXaml(FName, FLength, FGroupSize, FDigits)) as IFrameworkElement;
  ReplaceChild(FPanel, NewPanel);
  FPanel := NewPanel;
  HookBoxes;
  WriteBoxes;
end;

function TWUICodeBoxCore.ChangedProc(AIndex: Integer): TProc;
begin
  Result :=
    procedure
    begin
      BoxChanged(AIndex);
    end;
end;

function TWUICodeBoxCore.KeyProc(AIndex: Integer): TProc<Input_IKeyRoutedEventArgs>;
begin
  Result :=
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      BoxKey(AIndex, E);
    end;
end;

function TWUICodeBoxCore.FocusProc(AIndex: Integer): TProc;
begin
  Result :=
    procedure
    begin
      // le caractère tapé remplace celui de la case
      if (AIndex <= High(FBoxes)) and (FBoxes[AIndex] <> nil) then
        FBoxes[AIndex].SelectAll;
    end;
end;

procedure TWUICodeBoxCore.HookBoxes;
begin
  if FAlive <> nil then
    FAlive.Kill;
  FAlive := WUINewAlive;
  System.SetLength(FBoxes, FLength);
  for var I := 0 to FLength - 1 do
  begin
    FBoxes[I] := FindPart(FPanel, FName, CB_BOX + IntToStr(I)) as ITextBox;
    FBoxes[I].add_TextChanged(TWUITextChangedHandler.Create(ChangedProc(I), FAlive));
    (FBoxes[I] as IUIElement).add_GotFocus(TWUIRoutedHandler.Create(FocusProc(I), FAlive));
    // PreviewKeyDown : la TextBox traite elle-même Retour arrière et les flèches
    (FBoxes[I] as IUIElement).add_PreviewKeyDown(TWUIKeyHandler.Create(KeyProc(I), FAlive));
  end;
end;

procedure TWUICodeBoxCore.WriteBoxes;
begin
  for var I := 0 to High(FBoxes) do
    if (FBoxes[I] <> nil) and (WUITakeHString(FBoxes[I].Text) <> FChars[I]) then
      FBoxes[I].Text := TWindowsString(FChars[I]);
end;

procedure TWUICodeBoxCore.FocusBox(AIndex: Integer);
begin
  if (AIndex >= 0) and (AIndex <= High(FBoxes)) then
    (FBoxes[AIndex] as IUIElement).Focus(FocusState.Keyboard);
end;

procedure TWUICodeBoxCore.SetFocus;
begin
  for var I := 0 to FLength - 1 do
    if FChars[I] = '' then
    begin
      FocusBox(I);
      Exit;
    end;
  FocusBox(FLength - 1);
end;

// Texte d'une case changé. TextChanged arrive après coup, y compris pour un texte posé
// par code : une case déjà conforme à FChars est ignorée. Plusieurs caractères (collage,
// frappe derrière le caractère) : répartis sur les cases suivantes
procedure TWUICodeBoxCore.BoxChanged(AIndex: Integer);
begin
  var Raw := WUITakeHString(FBoxes[AIndex].Text);
  if Raw = FChars[AIndex] then
    Exit;
  var S := CodeFilter(Raw, FDigits);
  // frappe derrière le caractère déjà présent : le nouveau caractère compte seul
  if (Length(S) = 2) and (FChars[AIndex] <> '') and (S[1] = FChars[AIndex][1]) then
    S := Copy(S, 2, 1);
  var Last := AIndex;
  if S = '' then
    FChars[AIndex] := ''
  else
    for var K := 0 to Length(S) - 1 do
    begin
      if AIndex + K >= FLength then
        Break;
      FChars[AIndex + K] := S[K + 1];
      Last := AIndex + K;
    end;
  WriteBoxes;
  if S <> '' then
    FocusBox(Min(Last + 1, FLength - 1));
  UserChanged;
end;

procedure TWUICodeBoxCore.BoxKey(AIndex: Integer; const E: Input_IKeyRoutedEventArgs);
begin
  case E.Key of
    VirtualKey.Back:
      if (FChars[AIndex] = '') and (AIndex > 0) then
      begin
        FChars[AIndex - 1] := '';
        WriteBoxes;
        FocusBox(AIndex - 1);
        E.Handled := True;
        UserChanged;
      end;
    VirtualKey.Left:
      if AIndex > 0 then
      begin
        FocusBox(AIndex - 1);
        E.Handled := True;
      end;
    VirtualKey.Right:
      if AIndex < FLength - 1 then
      begin
        FocusBox(AIndex + 1);
        E.Handled := True;
      end;
    VirtualKey.Home:
      begin
        FocusBox(0);
        E.Handled := True;
      end;
    VirtualKey.&End:
      begin
        FocusBox(FLength - 1);
        E.Handled := True;
      end;
  end;
end;

procedure TWUICodeBoxCore.UserChanged;
begin
  if Assigned(FOnChange) then
    FOnChange(FSender);
  var Complete := GetComplete;
  if Complete and not FWasComplete and Assigned(FOnComplete) then
  begin
    FWasComplete := True;
    FOnComplete(FSender);
  end;
  FWasComplete := Complete;
end;

{ TWUIPasswordStrengthCore }

constructor TWUIPasswordStrengthCore.Create(ASender: TObject);
begin
  inherited Create;
  FSender := ASender;
  if FSender = nil then
    FSender := Self;
end;

destructor TWUIPasswordStrengthCore.Destroy;
begin
  Detach;
  inherited;
end;

function TWUIPasswordStrengthCore.GetScore: Integer;
begin
  Result := PasswordScore(FPassword);
end;

function TWUIPasswordStrengthCore.GetStrengthText: string;
begin
  var S := GetScore;
  if S = 0 then
    Result := ''
  else
    Result := XT(sPwLevels[S]);
end;

procedure TWUIPasswordStrengthCore.SetPassword(const Value: string);
begin
  FPassword := Value;
  if (FBox <> nil) and (WUITakeHString(FBox.Password) <> Value) then
    FBox.Password := TWindowsString(Value);
  Apply;
end;

procedure TWUIPasswordStrengthCore.SetHeader(const Value: string);
begin
  FHeader := Value;
  if FBox <> nil then
    FBox.Header := WUIBoxString(Value);
end;

procedure TWUIPasswordStrengthCore.SetPlaceholder(const Value: string);
begin
  FPlaceholder := Value;
  if FBox <> nil then
    FBox.PlaceholderText := TWindowsString(Value);
end;

function TWUIPasswordStrengthCore.IsAttached: Boolean;
begin
  Result := FBox <> nil;
end;

procedure TWUIPasswordStrengthCore.Attach(const ARoot: IFrameworkElement; const AName: string);
begin
  Detach;
  FRoot := ARoot;
  FName := AName;
  FAlive := WUINewAlive;
  FBox := FindPart(ARoot, AName, PW_BOX) as IPasswordBox;
  SetHeader(FHeader);
  SetPlaceholder(FPlaceholder);
  if FPassword <> '' then
    FBox.Password := TWindowsString(FPassword);
  FBox.add_PasswordChanged(TWUIRoutedHandler.Create(
    procedure
    begin
      var P := WUITakeHString(FBox.Password);
      if P = FPassword then
        Exit;
      FPassword := P;
      Apply;
      if Assigned(FOnChange) then
        FOnChange(FSender);
    end, FAlive));
  Apply;
end;

procedure TWUIPasswordStrengthCore.Detach;
begin
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
  FBox := nil;
  FRoot := nil;
end;

// Segments allumés selon la force, couleur de la force (transition de couleur native),
// libellé annoncé par les lecteurs d'écran (LiveSetting)
procedure TWUIPasswordStrengthCore.Apply;
begin
  if FBox = nil then
    Exit;
  var Score := GetScore;
  var Level := Min(Score, 3);   // 1 faible, 2 moyen, 3 et 4 bon
  for var I := 0 to PW_SEG_COUNT - 1 do
  begin
    var Key := PW_SEG_STYLES[0];
    if I < Score then
      Key := PW_SEG_STYLES[Level];
    SetLocalStyle(FRoot, FindPart(FRoot, FName, PW_SEG + IntToStr(I)), Key);
  end;
  var LabelText := FindPart(FRoot, FName, PW_LABEL) as ITextBlock;
  SetLocalStyle(FRoot, LabelText, PW_LABEL_STYLES[Level]);
  LabelText.Text := TWindowsString(GetStrengthText());
  ExtSetVis(LabelText, Score > 0);
  if Score > 0 then
    SetAutomationName(LabelText, Format(XT(sPwStrength), [GetStrengthText()]));
end;

{ TWUIHoldButtonCore }

constructor TWUIHoldButtonCore.Create(ASender: TObject);
begin
  inherited Create;
  FSender := ASender;
  if FSender = nil then
    FSender := Self;
  FHoldMs := 1200;
end;

destructor TWUIHoldButtonCore.Destroy;
begin
  Detach;
  inherited;
end;

procedure TWUIHoldButtonCore.SetCaption(const Value: string);
begin
  FCaption := Value;
  if FText <> nil then
    FText.Text := TWindowsString(Value);
  if FAsk <> nil then
    FAsk.Text := TWindowsString(Value);
  // le contenu est une grille : sans nom posé, le bouton n'a pas de nom accessible
  if FButton <> nil then
    SetAutomationName(FButton, Value);
end;

procedure TWUIHoldButtonCore.SetHoldMs(Value: Integer);
begin
  FHoldMs := EnsureRange(Value, 200, 10000);
  ApplyDuration;
end;

procedure TWUIHoldButtonCore.SetKind(const Value: TWUIHoldKind);
begin
  FKind := Value;
  ApplyKind;
end;

// Aspect : style du bouton (AccentButtonStyle des ressources de l'application, sinon le
// style implicite) et couleur du remplissage (style local)
procedure TWUIHoldButtonCore.ApplyKind;
var
  S: IStyle;
begin
  if FButton = nil then
    Exit;
  SetLocalStyle(FRoot, FindPart(FRoot, FName, HB_FILL), HB_FILL_STYLES[FKind]);
  var Btn := FButton as IFrameworkElement;
  if FKind = hkAccent then
  begin
    var App := WUIAppResources;
    if (App <> nil) and Supports((App as IMap_2__IInspectable__IInspectable).Lookup(WUIBoxString('AccentButtonStyle')),
      IStyle, S) then
      Btn.Style := S;
  end
  else
    (Btn as IDependencyObject).ClearValue(TFrameworkElement.StyleProperty);
end;

function TWUIHoldButtonCore.IsAttached: Boolean;
begin
  Result := FButton <> nil;
end;

procedure TWUIHoldButtonCore.ApplyDuration;
var
  D: Winapi.Microsoft.CommonTypes.Duration;
begin
  if FStoryboard = nil then
    Exit;
  D.TimeSpan.Duration := Int64(FHoldMs) * 10000;
  D.&Type := Winapi.Microsoft.CommonTypes.DurationType.TimeSpan;
  var Anim := (FStoryboard as Animation_IStoryboard).Children.GetAt(0) as Animation_ITimeline;
  Anim.Duration_ := D;
end;

procedure TWUIHoldButtonCore.Attach(const ARoot: IFrameworkElement; const AName: string);
begin
  Detach;
  FRoot := ARoot;
  FName := AName;
  FAlive := WUINewAlive;
  FButton := FindPart(ARoot, AName, HB_BUTTON) as IButton;
  FText := FindPart(ARoot, AName, HB_TEXT) as ITextBlock;
  FStoryboard := (ARoot.Resources as IMap_2__IInspectable__IInspectable).Lookup(WUIBoxString(HB_STORYBOARD)) as
    Animation_IStoryboard;
  FFlyout := TPrimitives_FlyoutBase.GetAttachedFlyout(FButton as IFrameworkElement);
  if FFlyout <> nil then
  begin
    var Children := ((FFlyout as IFlyout).Content as IPanel).Children as IVector_1__IUIElement;
    FAsk := Children.GetAt(0) as ITextBlock;
    (Children.GetAt(1) as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
      procedure
      begin
        if FFlyout <> nil then
          FFlyout.Hide;
        if Assigned(FOnConfirm) then
          FOnConfirm(FSender);
      end, FAlive));
  end;
  SetCaption(FCaption);
  ApplyDuration;
  ApplyKind;
  (FStoryboard as Animation_ITimeline).add_Completed(TWUIEventHandler.Create(
    procedure
    begin
      HoldCompleted;
    end, FAlive));
  // appui (souris, toucher, stylet, Espace maintenu) : IsPressed natif du bouton, qui
  // retombe au relâchement, à la perte de la capture ou quand le pointeur s'éloigne
  var El := FButton as IUIElement;
  FPressToken := (FButton as IDependencyObject).RegisterPropertyChangedCallback(TPrimitives_ButtonBase.IsPressedProperty,
    TWUIDelegate.New<DependencyPropertyChangedCallback>(
    procedure
    begin
      if (FButton as Primitives_IButtonBase).IsPressed then
      begin
        FPressSeen := True;
        StartHold;
      end
      else
      begin
        FReleaseTick := TThread.GetTickCount64;
        CancelHold;
      end;
    end, FAlive));
  // Click sans appui juste avant : Invoke d'UI Automation (Narrateur, Accès vocal),
  // Entrée ; le bouton ne se maintient pas, la confirmation passe par le menu volant
  (FButton as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      ButtonClicked;
    end, FAlive));
  El.add_LostFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      CancelHold;
    end, FAlive));
end;

procedure TWUIHoldButtonCore.Detach;
begin
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
  if FButton <> nil then
  try
    (FButton as IDependencyObject).UnregisterPropertyChangedCallback(TPrimitives_ButtonBase.IsPressedProperty,
      FPressToken);
  except
    // élément déjà détruit (fermeture)
  end;
  if FHolding and (FStoryboard <> nil) then
  try
    FStoryboard.Stop;
  except
  end;
  FHolding := False;
  FStoryboard := nil;
  FFlyout := nil;
  FAsk := nil;
  FButton := nil;
  FText := nil;
  FRoot := nil;
end;

procedure TWUIHoldButtonCore.StartHold;
begin
  if FHolding or (FStoryboard = nil) or not (FButton as IControl).IsEnabled then
    Exit;
  FHolding := True;
  FStoryboard.&Begin;
end;

procedure TWUIHoldButtonCore.ButtonClicked;
begin
  // appui en cours (Espace : Click avant le relâchement) ou relâché à l'instant
  // (pointeur) : le maintien a décidé, rien de plus
  var Pressed := FPressSeen and ((FButton as Primitives_IButtonBase).IsPressed or
    (TThread.GetTickCount64 - FReleaseTick < 500));
  FPressSeen := False;
  if Pressed or (FFlyout = nil) or not (FButton as IControl).IsEnabled then
    Exit;
  TPrimitives_FlyoutBase.ShowAttachedFlyout(FButton as IFrameworkElement);
end;

procedure TWUIHoldButtonCore.CancelHold;
begin
  if not FHolding then
    Exit;
  FHolding := False;
  FStoryboard.Stop;   // remplissage remis à zéro
end;

procedure TWUIHoldButtonCore.HoldCompleted;
begin
  if not FHolding then
    Exit;
  FHolding := False;
  FStoryboard.Stop;
  if Assigned(FOnConfirm) then
    FOnConfirm(FSender);
end;

end.
