{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ComboControls;

// Extensions WinUI for Delphi : ComboBox étendus pour le designer (fiches TWinUIForm,
// zones TWUIHost). Exemple d'extension du kit sans toucher à ses unités de base.
//
// - TWUIClearComboBox : TWUIComboBox (vrai ComboBox natif) avec un bouton ✕ qui efface
//   la sélection ; OnChange suit comme pour une sélection de l'utilisateur, puis OnClear.
//   EmptyIndex : élément « vide » (ex. « Non défini » en tête) ; le ✕ y ramène et est
//   masqué quand il est sélectionné. Clearing : vrai pendant la remise à vide.
// - TWUIMultiComboBox : sélection multiple, éléments choisis en puces (✕ sur chacune),
//   « +N » quand elles ne tiennent pas, recherche dans la liste à partir de
//   SearchThreshold éléments. XAML : WinUI.Ext.ComboXaml ; comportement : WinUI.Ext.Combos.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Types, Vcl.Graphics, Vcl.Controls,
  WinUI.Controls, WinUI.Ext.Combos;

type
  TWUIClearComboBox = class(TWUIComboBox)
  private
    FOnClear: TNotifyEvent;
    FEmptyIndex: Integer;
    FClearing: Boolean;
    procedure SetEmptyIndex(const Value: Integer);
  protected
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    /// Vrai pendant la remise à l'élément vide (✕, Suppr) : OnChange déclenché alors
    /// vient de l'effacement, pas d'un choix dans la liste
    property Clearing: Boolean read FClearing;
  published
    /// Élément « vide » (-1 : aucune sélection) : le ✕ y ramène, et il est masqué quand
    /// cet élément est sélectionné
    property EmptyIndex: Integer read FEmptyIndex write SetEmptyIndex default -1;
    /// Bouton ✕ cliqué (la sélection est déjà effacée et OnChange déclenché)
    property OnClear: TNotifyEvent read FOnClear write FOnClear;
  end;

  TWUIMultiComboBox = class(TWUIControl)
  private
    FCore: TWUIMultiComboCore;
    FHeader: string;
    FTextHint: string;
    FDelimiter: Char;
    FOnChange: TNotifyEvent;
    function GetItems: TStrings;
    procedure SetItems(const Value: TStrings);
    function GetSelected(Index: Integer): Boolean;
    procedure SetSelected(Index: Integer; Value: Boolean);
    function GetSelectedCount: Integer;
    function GetSelectedItems: TArray<string>;
    procedure SetSelectedItems(const Value: TArray<string>);
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    function GetSearchThreshold: Integer;
    procedure SetSearchThreshold(const Value: Integer);
    function GetText: string;
    procedure SetText(const Value: string);
    procedure ItemsChanged(Sender: TObject);
    procedure CoreChanged(Sender: TObject);
  protected
    /// LiveBindings : Text est le membre observable (TLinkControlToField,
    /// TLinkFillControlToField de WinUI.Ext.ComboBind)
    function CanObserve(const ID: Integer): Boolean; override;
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    procedure ClearSelection;
    procedure SelectAll;
    /// Choix d'un élément (par code : pas d'OnChange, comme en VCL)
    property Selected[Index: Integer]: Boolean read GetSelected write SetSelected;
    property SelectedCount: Integer read GetSelectedCount;
    /// Textes choisis, dans l'ordre de Items
    property SelectedItems: TArray<string> read GetSelectedItems write SetSelectedItems;
  published
    property Header: string read FHeader write SetHeader;
    property Items: TStrings read GetItems write SetItems;
    /// Recherche affichée dans la liste à partir de ce nombre d'éléments (0 : jamais)
    property SearchThreshold: Integer read GetSearchThreshold write SetSearchThreshold default 10;
    property TextHint: string read FTextHint write SetTextHint;
    /// Séparateur des choix dans Text
    property Delimiter: Char read FDelimiter write FDelimiter default ';';
    /// Textes choisis, séparés par Delimiter (« Lisbon;Paris »), dans l'ordre de Items.
    /// En écriture, les textes absents de Items sont ignorés (par code : pas d'OnChange).
    /// Membre lié par LiveBindings à un champ texte
    property Text: string read GetText write SetText;
    /// Sélection changée par l'utilisateur (liste, ✕ d'une puce, effacement, clavier)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Ext.ComboXaml;

const
  clFluentText = TColor($1A1A1A);
  clFluentTextSec = TColor($5D5D5D);
  clFluentTextHint = TColor($8B8B8B);
  clFluentFill = TColor($FFFFFF);
  clFluentStroke = TColor($E5E5E5);

{ TWUIClearComboBox }

constructor TWUIClearComboBox.Create(AOwner: TComponent);
begin
  inherited;
  FEmptyIndex := -1;
end;

procedure TWUIClearComboBox.SetEmptyIndex(const Value: Integer);
begin
  if Value < -1 then
    FEmptyIndex := -1
  else
    FEmptyIndex := Value;
  Invalidate;
end;

procedure TWUIClearComboBox.PeerCreated;
var
  H: TWUIClearHooks;
begin
  inherited;
  H := Default(TWUIClearHooks);
  H.Alive := Alive;
  H.OnClear :=
    procedure
    begin
      if Assigned(FOnClear) then
        FOnClear(Self);
    end;
  H.EmptyIndex :=
    function: Integer
    begin
      Result := FEmptyIndex;
    end;
  H.OnClearing :=
    procedure(AValue: Boolean)
    begin
      FClearing := AValue;
    end;
  WUIInstallClearButton(Peer as IComboBox, H);
end;

procedure TWUIClearComboBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
begin
  inherited;
  // liste désactivée ou élément vide : pas de ✕ (comme à l'exécution)
  if (Text = '') or not Enabled or ((FEmptyIndex >= 0) and (ItemIndex = FEmptyIndex)) then
    Exit;
  // ✕ à gauche de la flèche, sous l'en-tête éventuel
  if Header <> '' then
    PaintHeader(C, R, Header);
  R.Right := R.Right - Sc(38);
  PaintText(C, R, #$2715, clFluentTextSec, 10, False, DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
end;

{ TWUIMultiComboBox }

constructor TWUIMultiComboBox.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TWUIMultiComboCore.Create(Self);
  FCore.OnItemsChanged := ItemsChanged;
  FCore.OnChange := CoreChanged;
  FDelimiter := ';';
  SetBounds(0, 0, 260, 32);
end;

destructor TWUIMultiComboBox.Destroy;
begin
  FCore.Free;
  inherited;
end;

function TWUIMultiComboBox.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIMultiComboBox.IsXamlControl: Boolean;
begin
  Result := False;   // Grid : pas d'IsEnabled ni de couleurs de Control
end;

procedure TWUIMultiComboBox.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append(MultiComboContentXaml(Name, FTextHint, FHeader, nil));
end;

procedure TWUIMultiComboBox.PeerCreated;
begin
  inherited;
  FCore.PlaceholderText := FTextHint;
  FCore.Header := FHeader;
  FCore.Attach(Peer as IFrameworkElement, Name);
end;

procedure TWUIMultiComboBox.DetachPeer;
begin
  FCore.Detach;
  inherited;
end;

// Le moteur garde la sélection d'après les textes ; l'aperçu du designer suit
procedure TWUIMultiComboBox.ItemsChanged(Sender: TObject);
begin
  Invalidate;
end;

function TWUIMultiComboBox.GetItems: TStrings;
begin
  Result := FCore.Items;
end;

procedure TWUIMultiComboBox.SetItems(const Value: TStrings);
begin
  FCore.Items := Value;
end;

function TWUIMultiComboBox.GetSelected(Index: Integer): Boolean;
begin
  Result := FCore.Selected[Index];
end;

procedure TWUIMultiComboBox.SetSelected(Index: Integer; Value: Boolean);
begin
  FCore.Selected[Index] := Value;
end;

function TWUIMultiComboBox.GetSelectedCount: Integer;
begin
  Result := FCore.SelectedCount;
end;

function TWUIMultiComboBox.GetSelectedItems: TArray<string>;
begin
  Result := FCore.SelectedItems;
end;

procedure TWUIMultiComboBox.SetSelectedItems(const Value: TArray<string>);
begin
  FCore.SelectedItems := Value;
end;

procedure TWUIMultiComboBox.ClearSelection;
begin
  FCore.ClearSelection;
end;

procedure TWUIMultiComboBox.SelectAll;
begin
  FCore.SelectAll;
end;

procedure TWUIMultiComboBox.SetHeader(const Value: string);
begin
  HeaderSizeChanged(FHeader, Value);   // hauteur au designer, comme un ComboBox
  FHeader := Value;
  FCore.Header := Value;
  Invalidate;
end;

procedure TWUIMultiComboBox.SetTextHint(const Value: string);
begin
  FTextHint := Value;
  FCore.PlaceholderText := Value;
  Invalidate;
end;

function TWUIMultiComboBox.GetSearchThreshold: Integer;
begin
  Result := FCore.SearchThreshold;
end;

procedure TWUIMultiComboBox.SetSearchThreshold(const Value: Integer);
begin
  FCore.SearchThreshold := Value;
end;

// Choix de l'utilisateur : la source liée suit aussitôt (comme la sélection d'un
// ComboBox), puis OnChange
procedure TWUIMultiComboBox.CoreChanged(Sender: TObject);
begin
  ObserverValueChanged(True);
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TWUIMultiComboBox.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUIMultiComboBox.GetText: string;
begin
  Result := string.Join(FDelimiter, FCore.SelectedItems);
end;

procedure TWUIMultiComboBox.SetText(const Value: string);
var
  Texts: TArray<string>;
begin
  Texts := nil;
  for var S in Value.Split([FDelimiter]) do
    if S.Trim <> '' then
      Texts := Texts + [S.Trim];
  FCore.SelectedItems := Texts;
  Invalidate;
end;

// densité compacte : une ligne de 24, comme le ComboBox natif (ComboBoxMinHeight)
function TWUIMultiComboBox.CompactHeight: Integer;
begin
  Result := 24;
end;

procedure TWUIMultiComboBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  S: string;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  InflateRect(R, -Sc(11), 0);
  // puces des éléments choisis par code, sinon le texte indicatif
  S := string.Join(', ', FCore.SelectedItems);
  if S <> '' then
    PaintText(C, R, S, clFluentText)
  else if FTextHint <> '' then
    PaintText(C, R, FTextHint, clFluentTextHint)
  else if FCore.Items.Count = 0 then
    PaintText(C, R, '(Items)', clFluentTextHint);
  PaintText(C, R, #$2335, clFluentTextSec, 12, False, DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
end;

end.
