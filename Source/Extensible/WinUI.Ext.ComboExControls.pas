{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ComboExControls;

// Extensions WinUI for Delphi : TWUIComboBoxEx pour le designer (fiches TWinUIForm,
// zones TWUIHost), comme TComboBoxEx en VCL : un vrai ComboBox natif dont les éléments
// (ItemsEx) ont une icône ou une image, un groupe, et une recherche dans la liste.
//
// - ItemsEx : Caption, Group, Glyph (symbole WinUI ou code hexa), ImageSource (fichier,
//   relatif au dossier de l'exécutable, ou URI http(s) / ms-appx). L'image ou l'icône de
//   l'élément choisi s'affiche aussi dans la zone fermée. Description : deuxième ligne.
// - ImageShape = imCircle : photos rondes (PersonPicture natif ; initiales sans photo),
//   ex. une liste de personnes avec ImageSize = 40 ; la zone fermée reste sur une ligne.
// - Grouped : en-têtes de groupe dans la liste (éléments sans groupe en tête).
// - SearchMode : smStartsWith (recherche native par le début), smContains (texte
//   contenu), smNone. Editable : la liste se réduit pendant la saisie.
// Comportement : WinUI.Ext.ComboEx ; XAML : WinUI.Ext.ComboExXaml.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Types, Vcl.Graphics, Vcl.Controls,
  WinUI.Controls, WinUI.Ext.ComboExXaml, WinUI.Ext.ComboEx;

type
  /// Recherche dans la liste (voir TWUIComboSearchMode)
  TWUIComboExSearchMode = (smNone, smStartsWith, smContains);
  /// Forme des images (voir TWUIComboImageShape)
  TWUIComboExImageShape = (imSquare, imCircle);

  TWUIComboBoxEx = class;

  TWUIComboExItem = class(TCollectionItem)
  private
    FCaption: string;
    FGroup: string;
    FGlyph: string;
    FImageSource: string;
    FDescription: string;
    procedure SetDescription(const Value: string);
    procedure SetCaption(const Value: string);
    procedure SetGroup(const Value: string);
    procedure SetGlyph(const Value: string);
    procedure SetImageSource(const Value: string);
  protected
    function GetDisplayName: string; override;
  public
    procedure Assign(Source: TPersistent); override;
  published
    property Caption: string read FCaption write SetCaption;
    /// Groupe (en-tête dans la liste si Grouped) ; vide : sans groupe
    property Group: string read FGroup write SetGroup;
    /// Icône : symbole WinUI (Globe, Mail…) ou code hexa (E909)
    property Glyph: string read FGlyph write SetGlyph;
    /// Image : fichier (relatif au dossier de l'exécutable) ou URI ; prime sur Glyph
    property ImageSource: string read FImageSource write SetImageSource;
    /// Deuxième ligne, en texte secondaire (fonction, détail…)
    property Description: string read FDescription write SetDescription;
  end;

  TWUIComboExItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUIComboExItem;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TWUIComboExItem;
    function AddItem(const ACaption: string; const AGroup: string = ''; const AGlyph: string = '';
      const AImageSource: string = ''; const ADescription: string = ''): TWUIComboExItem;
    property Items[Index: Integer]: TWUIComboExItem read GetItem; default;
  end;

  TWUIComboBoxEx = class(TWUIControl)
  private
    FCore: TWUIComboExCore;
    FItemsEx: TWUIComboExItems;
    FHeader: string;
    FTextHint: string;
    FEditable: Boolean;
    FText: string;
    FOnChange: TNotifyEvent;
    FOnDropDown: TNotifyEvent;
    FOnCloseUp: TNotifyEvent;
    procedure SetItemsEx(const Value: TWUIComboExItems);
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    function GetSearchMode: TWUIComboExSearchMode;
    procedure SetSearchMode(const Value: TWUIComboExSearchMode);
    function GetGrouped: Boolean;
    procedure SetGrouped(const Value: Boolean);
    function GetImageSize: Integer;
    procedure SetImageSize(const Value: Integer);
    function GetImageShape: TWUIComboExImageShape;
    procedure SetImageShape(const Value: TWUIComboExImageShape);
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    procedure SetEditable(const Value: Boolean);
    function GetText: string;
    procedure SetText(const Value: string);
    function IsTextStored: Boolean;
    function GetSelectedItem: TWUIComboExItem;
    procedure CoreChanged(Sender: TObject);
    function Entries: TArray<TWUIComboExEntry>;
  protected
    /// Collection modifiée (éléments, propriétés d'un élément)
    procedure ItemsExChanged;
    /// LiveBindings : Text est le membre observable (TLinkControlToField)
    function CanObserve(const ID: Integer): Boolean; override;
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Élément choisi (nil : aucun)
    property SelectedItem: TWUIComboExItem read GetSelectedItem;
  published
    property Editable: Boolean read FEditable write SetEditable default False;
    /// En-têtes de groupe dans la liste (si des éléments ont un Group)
    property Grouped: Boolean read GetGrouped write SetGrouped default True;
    property Header: string read FHeader write SetHeader;
    /// Taille des images et des icônes (pixels)
    property ImageSize: Integer read GetImageSize write SetImageSize default CBX_IMAGE_SIZE;
    /// Images carrées, ou rondes (PersonPicture natif : photo, ou initiales sans photo)
    property ImageShape: TWUIComboExImageShape read GetImageShape write SetImageShape default imSquare;
    /// Avant ItemIndex : le .dfm est relu dans l'ordre de déclaration
    property ItemsEx: TWUIComboExItems read FItemsEx write SetItemsEx;
    /// Élément choisi dans ItemsEx (-1 : aucun) ; par code : pas d'OnChange
    property ItemIndex: Integer read GetItemIndex write SetItemIndex default -1;
    /// Recherche : par le début du texte (native), texte contenu, ou aucune. Editable :
    /// la liste ne garde que les éléments qui correspondent au texte saisi
    property SearchMode: TWUIComboExSearchMode read GetSearchMode write SetSearchMode default smStartsWith;
    /// Texte de l'élément choisi, ou texte saisi (Editable). Écrit : le texte de la zone
    /// (Editable), sinon l'élément de ce texte est choisi
    property Text: string read GetText write SetText stored IsTextStored;
    property TextHint: string read FTextHint write SetTextHint;
    /// Choix de l'utilisateur (liste, clavier, saisie validée)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnDropDown: TNotifyEvent read FOnDropDown write FOnDropDown;
    property OnCloseUp: TNotifyEvent read FOnCloseUp write FOnCloseUp;
  end;

implementation

uses
  Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop,
  Winapi.WinRT, WinUI.Controls.Base;   // expansion inline de TWUIControl.IsLive (sinon H2443)

const
  clFluentText = TColor($1A1A1A);
  clFluentTextSec = TColor($5D5D5D);
  clFluentTextHint = TColor($8B8B8B);
  clFluentFill = TColor($FFFFFF);
  clFluentStroke = TColor($E5E5E5);

{ TWUIComboExItem }

procedure TWUIComboExItem.Assign(Source: TPersistent);
begin
  if Source is TWUIComboExItem then
  begin
    FCaption := TWUIComboExItem(Source).FCaption;
    FGroup := TWUIComboExItem(Source).FGroup;
    FGlyph := TWUIComboExItem(Source).FGlyph;
    FImageSource := TWUIComboExItem(Source).FImageSource;
    FDescription := TWUIComboExItem(Source).FDescription;
    Changed(False);
  end
  else
    inherited;
end;

function TWUIComboExItem.GetDisplayName: string;
begin
  Result := FCaption;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

procedure TWUIComboExItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  Changed(False);
end;

procedure TWUIComboExItem.SetGroup(const Value: string);
begin
  FGroup := Value;
  Changed(False);
end;

procedure TWUIComboExItem.SetGlyph(const Value: string);
begin
  FGlyph := Value;
  Changed(False);
end;

procedure TWUIComboExItem.SetDescription(const Value: string);
begin
  FDescription := Value;
  Changed(False);
end;

procedure TWUIComboExItem.SetImageSource(const Value: string);
begin
  FImageSource := Value;
  Changed(False);
end;

{ TWUIComboExItems }

function TWUIComboExItems.Add: TWUIComboExItem;
begin
  Result := TWUIComboExItem(inherited Add);
end;

function TWUIComboExItems.AddItem(const ACaption, AGroup, AGlyph, AImageSource, ADescription: string): TWUIComboExItem;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.FCaption := ACaption;
    Result.FGroup := AGroup;
    Result.FGlyph := AGlyph;
    Result.FImageSource := AImageSource;
    Result.FDescription := ADescription;
  finally
    EndUpdate;
  end;
end;

function TWUIComboExItems.GetItem(Index: Integer): TWUIComboExItem;
begin
  Result := TWUIComboExItem(inherited Items[Index]);
end;

procedure TWUIComboExItems.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TWUIComboBoxEx then
    TWUIComboBoxEx(Owner).ItemsExChanged;
end;

{ TWUIComboBoxEx }

constructor TWUIComboBoxEx.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TWUIComboExCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FItemsEx := TWUIComboExItems.Create(Self, TWUIComboExItem);
  SetBounds(0, 0, 220, 32);
end;

destructor TWUIComboBoxEx.Destroy;
begin
  FCore.Free;
  FItemsEx.Free;
  inherited;
end;

function TWUIComboBoxEx.Entries: TArray<TWUIComboExEntry>;
begin
  SetLength(Result, FItemsEx.Count);
  for var I := 0 to FItemsEx.Count - 1 do
  begin
    var It := FItemsEx[I];
    Result[I].Text := It.Caption;
    Result[I].Group := It.Group;
    Result[I].Glyph := WUIIconGlyph(It.Glyph);
    Result[I].Image := It.ImageSource;
    Result[I].Description := It.Description;
  end;
end;

procedure TWUIComboBoxEx.ItemsExChanged;
begin
  // le moteur garde la sélection d'après le texte
  if FCore = nil then
    Exit;
  FCore.SetEntries(Entries);
  Invalidate;
end;

procedure TWUIComboBoxEx.SetItemsEx(const Value: TWUIComboExItems);
begin
  FItemsEx.Assign(Value);
end;

function TWUIComboBoxEx.XamlTag: string;
begin
  Result := 'ComboBox';
end;

// Éléments posés par le moteur (PeerCreated) : seuls les attributs sont écrits
procedure TWUIComboBoxEx.WriteXamlAttributes(SB: TStringBuilder);
begin
  inherited;
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FTextHint <> '' then
    Attr(SB, 'PlaceholderText', FTextHint);
  if FEditable then
    AttrBool(SB, 'IsEditable', True);
end;

procedure TWUIComboBoxEx.PeerCreated;
begin
  inherited;
  var Box := Peer as IComboBox;
  FCore.SetEntries(Entries);
  FCore.Attach(Box);
  if FEditable and (FText <> '') and (FCore.ItemIndex < 0) then
    FCore.Text := FText;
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

procedure TWUIComboBoxEx.SavePeerState;
begin
  inherited;
  if FEditable and FCore.IsAttached then
    FText := FCore.Text;
end;

procedure TWUIComboBoxEx.DetachPeer;
begin
  if FCore.IsAttached then
  begin
    if FEditable then
      FText := FCore.Text;
    FCore.Detach;
  end;
  inherited;
end;

// Choix de l'utilisateur : la source liée suit aussitôt, puis OnChange
procedure TWUIComboBoxEx.CoreChanged(Sender: TObject);
begin
  ObserverValueChanged(True);
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TWUIComboBoxEx.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUIComboBoxEx.GetItemIndex: Integer;
begin
  Result := FCore.ItemIndex;
end;

procedure TWUIComboBoxEx.SetItemIndex(const Value: Integer);
begin
  FCore.ItemIndex := Value;
  Invalidate;
end;

function TWUIComboBoxEx.GetSelectedItem: TWUIComboExItem;
begin
  var I := FCore.ItemIndex;
  if (I >= 0) and (I < FItemsEx.Count) then
    Result := FItemsEx[I]
  else
    Result := nil;
end;

function TWUIComboBoxEx.GetSearchMode: TWUIComboExSearchMode;
begin
  Result := TWUIComboExSearchMode(Ord(FCore.SearchMode));
end;

procedure TWUIComboBoxEx.SetSearchMode(const Value: TWUIComboExSearchMode);
begin
  FCore.SearchMode := TWUIComboSearchMode(Ord(Value));
end;

function TWUIComboBoxEx.GetGrouped: Boolean;
begin
  Result := FCore.Grouped;
end;

procedure TWUIComboBoxEx.SetGrouped(const Value: Boolean);
begin
  FCore.Grouped := Value;
end;

function TWUIComboBoxEx.GetImageSize: Integer;
begin
  Result := FCore.ImageSize;
end;

procedure TWUIComboBoxEx.SetImageSize(const Value: Integer);
begin
  FCore.ImageSize := Value;
end;

function TWUIComboBoxEx.GetImageShape: TWUIComboExImageShape;
begin
  Result := TWUIComboExImageShape(Ord(FCore.ImageShape));
end;

procedure TWUIComboBoxEx.SetImageShape(const Value: TWUIComboExImageShape);
begin
  FCore.ImageShape := TWUIComboImageShape(Ord(Value));
  Invalidate;
end;

procedure TWUIComboBoxEx.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value);
end;

procedure TWUIComboBoxEx.SetTextHint(const Value: string);
begin
  SetHintText(FTextHint, Value);
end;

procedure TWUIComboBoxEx.SetEditable(const Value: Boolean);
begin
  FEditable := Value;
  if IsLive then
    (Peer as IComboBox).IsEditable := Value
  else
    Invalidate;
end;

function TWUIComboBoxEx.GetText: string;
begin
  if FCore.IsAttached then
    Result := FCore.Text
  else if FEditable and (FCore.ItemIndex < 0) then
    Result := FText
  else
    Result := FCore.Text;
end;

procedure TWUIComboBoxEx.SetText(const Value: string);
begin
  if FEditable then
  begin
    FText := Value;
    if FCore.IsAttached then
      FCore.Text := Value
    else
      Invalidate;
    Exit;
  end;
  if not (csLoading in ComponentState) then
  begin
    FCore.Text := Value;
    Invalidate;
  end;
end;

// texte libre seulement (sinon c'est ItemIndex qui est enregistré)
function TWUIComboBoxEx.IsTextStored: Boolean;
begin
  Result := FEditable and (FCore.ItemIndex < 0) and (GetText <> '');
end;

function TWUIComboBoxEx.CompactHeight: Integer;
begin
  Result := 24;
end;

procedure TWUIComboBoxEx.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  S: string;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  InflateRect(R, -Sc(11), 0);
  var It := GetSelectedItem;
  if It <> nil then
  begin
    // icône de l'élément choisi (une image : un carré à sa place)
    var G := WUIIconGlyph(It.Glyph);
    var IR := Rect(R.Left, R.Top + (R.Height - Sc(16)) div 2, R.Left + Sc(16), R.Top + (R.Height + Sc(16)) div 2);
    var Round := (GetImageShape = imCircle) and (G = 0);
    if Round then
      PaintBox(C, IR, clFluentStroke, clFluentTextHint, Sc(8))
    else if It.ImageSource <> '' then
      PaintBox(C, IR, clFluentStroke, clFluentTextHint, 2)
    else if G <> 0 then
      PaintGlyph(C, IR, Char(G), clFluentText, 12);
    if Round or (It.ImageSource <> '') or (G <> 0) then
      Inc(R.Left, Sc(26));
  end;
  S := GetText;
  if S <> '' then
    PaintText(C, R, S, clFluentText)
  else if FTextHint <> '' then
    PaintText(C, R, FTextHint, clFluentTextHint)
  else if FItemsEx.Count = 0 then
    PaintText(C, R, '(ItemsEx)', clFluentTextHint);
  PaintText(C, R, #$2335, clFluentTextSec, 12, False, DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
end;

end.
