{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles du designer                               }
{                                                       }
{*******************************************************}

unit WinUI.Controls.Lists;

{ Listes : TWUIComboBox, TWUIListBox.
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
  // ---------------------------------------------------------------- ComboBox / ListBox
  TWUICustomList = class(TWUIControl)
  private
    FItems: TStrings;
    FItemIndex: Integer;
    FUpdatingPeer: Boolean;
    FPeerStrings: TArray<string>;   // textes présents dans le contrôle WinUI
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    procedure SetItems(const Value: TStrings);
    procedure ItemsChanged(Sender: TObject);
    function GetText: string;
  protected
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    function CanObserve(const ID: Integer): Boolean; override;
    procedure SavePeerState; override;
    procedure SelectionChanged; virtual; abstract;
    // Accès au contrôle WinUI : Selector (ComboBox, ListView) par défaut
    function PeerItems: IInspectable; virtual;
    function PeerSelectedIndex: Integer; virtual;
    procedure SetPeerSelectedIndex(Value: Integer); virtual;
    procedure HookPeerSelection(const AProc: TProc); virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Texte de l'élément sélectionné ('' si aucun)
    property Text: string read GetText;
  published
    property ItemIndex: Integer read GetItemIndex write SetItemIndex default -1;
    property Items: TStrings read FItems write SetItems;
  end;

  TWUIComboBox = class(TWUICustomList)
  private
    FHeader: string;
    FTextHint: string;
    FEditable: Boolean;
    FText: string;
    FOnChange: TNotifyEvent;
    FOnDropDown: TNotifyEvent;
    FOnCloseUp: TNotifyEvent;
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetEditable(const Value: Boolean);
    function GetText: string;
    procedure SetText(const Value: string);
    function IsTextStored: Boolean;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure SelectionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
    /// Saisie libre en plus de la liste (ComboBox.IsEditable natif)
    property Editable: Boolean read FEditable write SetEditable default False;
    property Header: string read FHeader write SetHeader;
    /// Texte affiché : saisi (Editable) ou celui de l'élément sélectionné. Écrit : le
    /// texte de la zone (Editable), sinon l'élément de ce texte est sélectionné
    property Text: string read GetText write SetText stored IsTextStored;
    property TextHint: string read FTextHint write SetTextHint;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Liste ouverte (DropDownOpened natif) : on peut encore la remplir
    property OnDropDown: TNotifyEvent read FOnDropDown write FOnDropDown;
    /// Liste refermée (DropDownClosed natif)
    property OnCloseUp: TNotifyEvent read FOnCloseUp write FOnCloseUp;
  end;

  TWUIListBox = class(TWUICustomList)
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure SelectionChanged; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Fond, texte et bordure (clDefault : ceux du thème) ; survol et appui natifs
    property Background;
    property BorderColor;
    property Foreground;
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
  WinUI.Controls.Text, WinUI.Controls.Buttons, WinUI.Controls.Edits, WinUI.Controls.Ranges, WinUI.Controls.Containers;

constructor TWUICustomList.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TStringList.Create;
  TStringList(FItems).OnChange := ItemsChanged;
  FItemIndex := -1;
end;

destructor TWUICustomList.Destroy;
begin
  FItems.Free;
  inherited;
end;

procedure TWUICustomList.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

// Seule la partie modifiée est remplacée dans le contrôle WinUI (début et fin
// communs gardés) : Items.Add, Insert ou Delete gardent la sélection, comme en VCL
procedure TWUICustomList.ItemsChanged(Sender: TObject);
var
  New, Old: TArray<string>;
  P, EndOld, EndNew, Common: Integer;
begin
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  New := FItems.ToStringArray;
  Old := FPeerStrings;
  FUpdatingPeer := True;
  try
    var Vec := PeerItems as Winapi.CommonTypes.IVector_1__IInspectable;
    if Vec.Size <> Cardinal(Length(Old)) then
    begin
      // contrôle modifié ailleurs : tout est remplacé
      Vec.Clear;
      for var S in New do
        Vec.Append(WUIBoxString(S));
    end
    else
    begin
      P := 0;
      while (P < Length(Old)) and (P < Length(New)) and (Old[P] = New[P]) do
        Inc(P);
      EndOld := Length(Old);
      EndNew := Length(New);
      while (EndOld > P) and (EndNew > P) and (Old[EndOld - 1] = New[EndNew - 1]) do
      begin
        Dec(EndOld);
        Dec(EndNew);
      end;
      // grande zone changée (filtrage, rechargement) : tout remplacer est plus rapide
      // que des retraits et remplacements un à un au milieu de la collection
      if (EndOld - P) + (EndNew - P) > 64 then
      begin
        Vec.Clear;
        for var S in New do
          Vec.Append(WUIBoxString(S));
      end
      else
      begin
        Common := Min(EndOld, EndNew) - P;
        for var I := P to P + Common - 1 do
          Vec.SetAt(I, WUIBoxString(New[I]));
        for var I := EndOld - 1 downto P + Common do
          Vec.RemoveAt(I);
        for var I := P + Common to EndNew - 1 do
          Vec.InsertAt(I, WUIBoxString(New[I]));
      end;
    end;
    FPeerStrings := New;
    FItemIndex := PeerSelectedIndex;
  finally
    FUpdatingPeer := False;
  end;
end;

procedure TWUICustomList.WriteXamlAttributes(SB: TStringBuilder);
begin
  // ListView : l'attribut, lu avant les éléments, donne l'index sans afficher
  // l'élément sélectionné (posé dans PeerCreated)
  if (FItemIndex >= 0) and (FItemIndex < FItems.Count) and not (Self is TWUIListBox) then
    Attr(SB, 'SelectedIndex', IntToStr(FItemIndex));
end;

procedure TWUICustomList.WriteXamlContent(SB: TStringBuilder);
begin
  for var S in FItems do
    SB.Append('<x:String>').Append(WUIXmlEscape(S)).Append('</x:String>');
end;

function TWUICustomList.PeerItems: IInspectable;
begin
  Result := (Peer as IItemsControl).Items;
end;

function TWUICustomList.PeerSelectedIndex: Integer;
begin
  Result := (Peer as Primitives_ISelector).SelectedIndex;
end;

procedure TWUICustomList.SetPeerSelectedIndex(Value: Integer);
begin
  (Peer as Primitives_ISelector).SelectedIndex := Value;
end;

procedure TWUICustomList.HookPeerSelection(const AProc: TProc);
begin
  (Peer as Primitives_ISelector).add_SelectionChanged(TWUISelectionChangedHandler.Create(AProc, Alive));
end;

procedure TWUICustomList.PeerCreated;
begin
  FPeerStrings := FItems.ToStringArray;   // éléments écrits dans le XAML
  // ListView (TWUIListBox) : sélection initiale posée ici, une fois les éléments
  // créés (voir WriteXamlAttributes), avant le hook : pas d'OnClick
  if (Self is TWUIListBox) and (FItemIndex >= 0) and (FItemIndex < FItems.Count) then
    SetPeerSelectedIndex(FItemIndex);
  HookPeerSelection(
    procedure
    begin
      FItemIndex := GetItemIndex;
      if not FUpdatingPeer then
      begin
        // sélection par l'utilisateur : LiveBindings (valeur, positionnement).
        // Comme TComboBox.Change en VCL : passer d'abord la source en
        // modification, sinon ListSelectionChanged rétablit l'ancienne valeur
        if Observers.IsObserving(TObserverMapping.EditLinkID) then
          TLinkObservers.EditLinkEdit(Observers);
        SelectionChanged;
        TLinkObservers.ListSelectionChanged(Observers);
      end;
    end);
end;

// Comme TListBox / TComboBox VCL
function TWUICustomList.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID) or (ID = TObserverMapping.PositionLinkID);
end;

procedure TWUICustomList.SavePeerState;
begin
  FItemIndex := GetItemIndex;
end;

function TWUICustomList.GetItemIndex: Integer;
begin
  if IsLive then
    Result := PeerSelectedIndex
  else
    Result := FItemIndex;
end;

procedure TWUICustomList.SetItemIndex(const Value: Integer);
begin
  FItemIndex := Value;
  if IsLive then
  begin
    // comme en VCL, ItemIndex := … ne déclenche pas OnChange / OnClick
    FUpdatingPeer := True;
    try
      SetPeerSelectedIndex(Value);
    finally
      FUpdatingPeer := False;
    end;
  end
  else
    Invalidate;
end;

function TWUICustomList.GetText: string;
var
  I: Integer;
begin
  I := ItemIndex;
  if (I >= 0) and (I < FItems.Count) then
    Result := FItems[I]
  else
    Result := '';
end;

constructor TWUIComboBox.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 32);
end;

function TWUIComboBox.XamlTag: string;
begin
  Result := 'ComboBox';
end;

procedure TWUIComboBox.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FEditable then
  begin
    AttrBool(SB, 'IsEditable', True);
    if IsTextStored then
      Attr(SB, 'Text', FText);
  end;
end;

procedure TWUIComboBox.PeerCreated;
begin
  inherited;
  var Box := Peer as IComboBox;
  Box.add_DropDownOpened(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnDropDown) then
        FOnDropDown(Self);
    end, Alive));
  Box.add_DropDownClosed(TWUIEventHandler.Create(
    procedure
    begin
      if Assigned(FOnCloseUp) then
        FOnCloseUp(Self);
    end, Alive));
end;

procedure TWUIComboBox.SavePeerState;
begin
  inherited;
  if FEditable then
    FText := WUIHStr((Peer as IComboBox).Text);
end;

procedure TWUIComboBox.SelectionChanged;
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUIComboBox.SetEditable(const Value: Boolean);
begin
  FEditable := Value;
  if IsLive then
    (Peer as IComboBox).IsEditable := Value
  else
    Invalidate;
end;

function TWUIComboBox.GetText: string;
begin
  if not FEditable then
    Result := inherited Text
  else if IsLive then
    Result := WUIHStr((Peer as IComboBox).Text)
  else
    Result := FText;
end;

procedure TWUIComboBox.SetText(const Value: string);
begin
  if not FEditable then
  begin
    // liste fermée : l'élément de ce texte (aucun s'il n'y est pas)
    if not (csLoading in ComponentState) then
      ItemIndex := Items.IndexOf(Value);
    Exit;
  end;
  FText := Value;
  if IsLive then
    (Peer as IComboBox).Text := TWindowsString(Value)
  else
    Invalidate;
end;

// texte libre seulement (sinon c'est ItemIndex qui est enregistré)
function TWUIComboBox.IsTextStored: Boolean;
begin
  Result := FEditable and (FText <> '');
end;

procedure TWUIComboBox.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIComboBox.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIComboBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  S: string;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  S := Text;
  InflateRect(R, -Sc(11), 0);
  if S <> '' then
    PaintText(C, R, S, clFluentText)
  else
    PaintText(C, R, FTextHint, clFluentTextHint);
  PaintText(C, R, #$2335, clFluentTextSec, 12, False, DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
end;

constructor TWUIListBox.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 200, 160);
end;

function TWUIListBox.XamlTag: string;
begin
  Result := 'ListView';
end;

procedure TWUIListBox.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  Attr(SB, 'SelectionMode', 'Single');
  Attr(SB, 'BorderThickness', '1');
  Attr(SB, 'BorderBrush', '{ThemeResource ControlStrokeColorDefaultBrush}');
  Attr(SB, 'CornerRadius', '4');
end;

procedure TWUIListBox.SelectionChanged;
begin
  Click;
end;

procedure TWUIListBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  I, Y: Integer;
  IR: TRect;
begin
  PaintBox(C, R, clFluentFill, clFluentStroke);
  Y := R.Top + Sc(4);
  for I := 0 to FItems.Count - 1 do
  begin
    IR := Rect(R.Left + Sc(4), Y, R.Right - Sc(4), Y + Sc(36));
    if IR.Bottom > R.Bottom then
      Break;
    if I = FItemIndex then
    begin
      PaintBox(C, IR, clFluentSelected, clFluentSelected);
      C.Brush.Color := clFluentAccent;
      C.Pen.Color := clFluentAccent;
      C.RoundRect(IR.Left, IR.Top + Sc(10), IR.Left + Sc(3), IR.Bottom - Sc(10), Sc(3), Sc(3));
    end;
    Inc(IR.Left, Sc(12));
    PaintText(C, IR, FItems[I], clFluentText);
    Inc(Y, Sc(40));
  end;
end;

function TWUIComboBox.CompactHeight: Integer;
begin
  Result := 24;
end;


initialization
  RegisterClasses([TWUIComboBox, TWUIListBox]);

end.
