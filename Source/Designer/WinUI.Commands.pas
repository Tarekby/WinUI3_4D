{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Barre de commandes : TWUICommandBar (CommandBar)    }
{                                                       }
{*******************************************************}

unit WinUI.Commands;

{
  Équivalent d'un TToolBar : les commandes (TWUICommandItem) sont des
  TCollectionItem édités dans l'inspecteur, avec prise en charge des actions
  (TActionList) comme un TMenuItem : Caption, Enabled, Checked, Hint, Visible,
  ShortCut et OnExecute viennent de l'action liée.

  À l'exécution, chaque commande est un AppBarButton / AppBarToggleButton /
  AppBarSeparator natif, créé par code dans PrimaryCommands (barre) ou
  SecondaryCommands (menu « … ») : on peut ajouter ou supprimer des commandes
  pendant que la fenêtre est affichée.
}

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Actions,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Winapi.WinRT,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Controls,
  WinUI.MenuEntries;

type
  TWUICommandBar = class;
  TWUICommandBarFlyout = class;
  TWUICommandItem = class;

  TWUICommandKind = (ckButton, ckToggle, ckSeparator);
  /// cpPrimary : dans la barre ; cpSecondary : dans le menu « … »
  TWUICommandPlacement = (cpPrimary, cpSecondary);
  TWUICommandLabelPosition = (lpRight, lpBottom, lpCollapsed);
  TWUICommandsAlign = (caLeft, caRight);

  TWUICommandActionLink = TWUIItemActionLink;

  TWUICommandItem = class(TWUIActionItem)
  private
    FIcon: string;
    FKind: TWUICommandKind;
    FPlacement: TWUICommandPlacement;
    FPeer: IInspectable;
    FShownGlyph: string;   // icône posée sur l'élément natif (rechargée si elle change)
    function GetCommandBar: TWUICommandBar;
    procedure SetIcon(const Value: string);
    procedure SetKind(const Value: TWUICommandKind);
    procedure SetPlacement(const Value: TWUICommandPlacement);
  protected
    function GetDisplayName: string; override;
    function IsSeparator: Boolean; override;
    procedure AutoCheck; override;
  public
    procedure Assign(Source: TPersistent); override;
    property CommandBar: TWUICommandBar read GetCommandBar;
    /// AppBarButton / AppBarToggleButton WinUI, nil hors exécution
    property Peer: IInspectable read FPeer;
  published
    /// Nom de symbole WinUI (Add, Save…) ou code de glyphe hexa
    property Icon: string read FIcon write SetIcon;
    property Kind: TWUICommandKind read FKind write SetKind default ckButton;
    property Placement: TWUICommandPlacement read FPlacement write SetPlacement default cpPrimary;
  end;

  TWUICommandItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUICommandItem;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TWUICommandItem; overload;
    function Add(const ACaption: string; const AIcon: string = '';
      AKind: TWUICommandKind = ckButton): TWUICommandItem; overload;
    function AddSeparator(APlacement: TWUICommandPlacement = cpPrimary): TWUICommandItem;
    property Items[Index: Integer]: TWUICommandItem read GetItem; default;
  end;

  TWUICommandEvent = procedure(Sender: TObject; Item: TWUICommandItem) of object;

  /// Barre d'outils (équivalent de TToolBar), rendue par une CommandBar WinUI
  TWUICommandBar = class(TWUIControl)
  private
    FItems: TWUICommandItems;
    FLabelPosition: TWUICommandLabelPosition;
    FCommandsAlign: TWUICommandsAlign;
    FDynamicOverflow: Boolean;
    FOnItemClick: TWUICommandEvent;
    FBar: ICommandBar;
    FRebuilding: Boolean;   // RebuildCommands en cours (UpdateItemPeer ne relance pas)
    FRebuildPending: Boolean;   // RebuildCommands différé déjà demandé
    procedure SetItems(const Value: TWUICommandItems);
    procedure SetLabelPosition(const Value: TWUICommandLabelPosition);
    procedure SetCommandsAlign(const Value: TWUICommandsAlign);
    procedure SetDynamicOverflow(const Value: Boolean);
    procedure CMEnabledChanged(var Message: TMessage); message CM_ENABLEDCHANGED;
    function ItemXaml(Item: TWUICommandItem): string;
    function ClickHandler(Item: TWUICommandItem): RoutedEventHandler;
    function AcceleratorProc(AID: Integer): TFunc<Boolean>;
    procedure ItemClicked(Item: TWUICommandItem);
    procedure RebuildCommands;
    procedure RebuildAccelerators;
    procedure UpdateItemPeer(Item: TWUICommandItem);
    function ItemWidth(C: Vcl.Graphics.TCanvas; Item: TWUICommandItem): Integer;
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Met à jour les commandes liées à une action (OnUpdate), comme la VCL
    procedure InitiateAction; override;
    /// CommandBar WinUI, nil hors exécution
    property CommandBar: ICommandBar read FBar;
  published
    property Items: TWUICommandItems read FItems write SetItems;
    /// Commandes à droite de la barre (natif, par défaut) ou à gauche (comme un TToolBar)
    property CommandsAlign: TWUICommandsAlign read FCommandsAlign write SetCommandsAlign default caRight;
    /// Commandes qui ne tiennent pas déplacées automatiquement dans le menu « … »
    property DynamicOverflow: Boolean read FDynamicOverflow write SetDynamicOverflow default True;
    /// lpRight : libellé à droite de l'icône ; lpCollapsed : icônes seules (libellé
    /// en infobulle) ; lpBottom : comportement natif, libellés affichés sous les
    /// icônes seulement quand la barre est ouverte (bouton « … »)
    property LabelPosition: TWUICommandLabelPosition read FLabelPosition write SetLabelPosition default lpRight;
    /// Clic sur une commande (après son OnClick / son action)
    property OnItemClick: TWUICommandEvent read FOnItemClick write FOnItemClick;
  end;

  /// Menu contextuel moderne (CommandBarFlyout) : une rangée d'icônes (commandes
  /// cpPrimary : Couper, Copier, Coller…) et un menu (cpSecondary), comme dans
  /// l'Explorateur de Windows 11. À affecter à ContextMenu d'un contrôle ou à
  /// DropDownMenu d'un bouton à menu, ou à ouvrir par ShowAt.
  TWUICommandBarFlyout = class(TWUICustomContextFlyout)
  private
    FItems: TWUICommandItems;
    FAlwaysExpanded: Boolean;
    FOnItemClick: TWUICommandEvent;
    procedure SetItems(const Value: TWUICommandItems);
    procedure SetAlwaysExpanded(const Value: Boolean);
    procedure RebuildCommands;
    procedure ItemsChanged(Item: TWUICommandItem);
    procedure ItemClicked(Item: TWUICommandItem);
    function ClickHandler(Item: TWUICommandItem): RoutedEventHandler;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure EnsureFlyout; override;
    procedure ReleaseFlyout; override;
    function HasContent: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure UpdateActions; override;
    /// Ouvre le menu près d'un contrôle affiché (comme TPopupMenu.Popup)
    procedure ShowAt(AControl: TWUIControl);
    procedure Hide;
  published
    /// Menu (commandes cpSecondary) toujours déplié sous la rangée d'icônes
    property AlwaysExpanded: Boolean read FAlwaysExpanded write SetAlwaysExpanded default False;
    property Items: TWUICommandItems read FItems write SetItems;
    /// Clic sur une commande (après son OnClick / son action)
    property OnItemClick: TWUICommandEvent read FOnItemClick write FOnItemClick;
    /// Juste avant l'ouverture (comme TPopupMenu.OnPopup)
    property OnPopup;
  end;

/// XAML d'une commande (AppBarButton, AppBarToggleButton ou AppBarSeparator) ;
/// TipFromCaption : le libellé sert d'infobulle (commande affichée en icône seule).
/// AAccelerator : raccourci posé sur la commande ; False : seulement affiché
/// (KeyboardAcceleratorTextOverride), le raccourci étant posé ailleurs (TWUICommandBar : sur
/// la barre, pour qu'il marche aussi quand la commande est repliée dans « … »)
function WUICommandItemXaml(Item: TWUICommandItem; TipFromCaption: Boolean;
  AAccelerator: Boolean = True): string;

/// Met à jour l'élément natif d'une commande (libellé, icône, état, infobulle)
procedure WUIUpdateCommandPeer(Item: TWUICommandItem; TipFromCaption: Boolean);

implementation

uses
  WinUI.Controls.Base,   // expansion inline de TWUIControl.IsLive (sinon H2443)
  System.Math,
  System.Win.WinRT,
  Vcl.Menus,
  Winapi.Foundation,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  WinUI.Menus,
  WinUI.Interop,
  WinUI.Xaml.Lang;

const
  GLYPH_MORE = #$E712;

  // texte de l'aperçu de conception (EN/FR/DE/JA)
  sCommandBarEmpty: TXamlText = (EN: 'CommandBar: Items (commands)';
    FR: 'CommandBar : Items (commandes)'; DE: 'CommandBar: Items (Befehle)';
    JA: 'CommandBar: Items (コマンド)');

{ TWUICommandItem }

procedure TWUICommandItem.Assign(Source: TPersistent);
begin
  if Source is TWUICommandItem then
  begin
    FIcon := TWUICommandItem(Source).FIcon;
    FKind := TWUICommandItem(Source).FKind;
    FPlacement := TWUICommandItem(Source).FPlacement;
  end;
  inherited;
end;

function TWUICommandItem.GetDisplayName: string;
begin
  if FKind = ckSeparator then
    Result := '-'
  else if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

function TWUICommandItem.GetCommandBar: TWUICommandBar;
begin
  if (Collection <> nil) and (Collection.Owner is TWUICommandBar) then
    Result := TWUICommandBar(Collection.Owner)
  else
    Result := nil;
end;

function TWUICommandItem.IsSeparator: Boolean;
begin
  Result := FKind = ckSeparator;
end;

// comme TMenuItem.AutoCheck
procedure TWUICommandItem.AutoCheck;
begin
  if FKind = ckToggle then
    Checked := not FChecked;
end;

procedure TWUICommandItem.SetIcon(const Value: string);
begin
  if FIcon <> Value then
  begin
    FIcon := Value;
    Changed(False);
  end;
end;

procedure TWUICommandItem.SetKind(const Value: TWUICommandKind);
begin
  if FKind <> Value then
  begin
    FKind := Value;
    Changed(True);
  end;
end;

procedure TWUICommandItem.SetPlacement(const Value: TWUICommandPlacement);
begin
  if FPlacement <> Value then
  begin
    FPlacement := Value;
    Changed(True);
  end;
end;

{ TWUICommandItems }

function TWUICommandItems.GetItem(Index: Integer): TWUICommandItem;
begin
  Result := TWUICommandItem(inherited GetItem(Index));
end;

function TWUICommandItems.Add: TWUICommandItem;
begin
  Result := TWUICommandItem(inherited Add);
end;

function TWUICommandItems.Add(const ACaption, AIcon: string; AKind: TWUICommandKind): TWUICommandItem;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Caption := ACaption;
    Result.Icon := AIcon;
    Result.Kind := AKind;
  finally
    EndUpdate;
  end;
end;

function TWUICommandItems.AddSeparator(APlacement: TWUICommandPlacement): TWUICommandItem;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Kind := ckSeparator;
    Result.Placement := APlacement;
  finally
    EndUpdate;
  end;
end;

procedure TWUICommandItems.Update(Item: TCollectionItem);
var
  Bar: TWUICommandBar;
begin
  inherited;
  if Owner is TWUICommandBarFlyout then
  begin
    TWUICommandBarFlyout(Owner).ItemsChanged(TWUICommandItem(Item));
    Exit;
  end;
  Bar := Owner as TWUICommandBar;
  if Bar.IsLive then
  begin
    if Item = nil then
      Bar.RebuildCommands
    else
      Bar.UpdateItemPeer(TWUICommandItem(Item));
  end
  else
    Bar.Invalidate;
end;

{ TWUICommandBar }

constructor TWUICommandBar.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUICommandItems.Create(Self, TWUICommandItem);
  // InitiateAction appelé par la fiche (mise à jour des actions liées)
  ControlStyle := ControlStyle + [csActionClient];
  FDynamicOverflow := True;
  FCommandsAlign := caRight;   // comme la CommandBar native
  SetBounds(0, 0, 400, 48);
end;

destructor TWUICommandBar.Destroy;
begin
  FreeAndNil(FItems);
  inherited;
end;

procedure TWUICommandBar.SetItems(const Value: TWUICommandItems);
begin
  FItems.Assign(Value);
end;

procedure TWUICommandBar.SetLabelPosition(const Value: TWUICommandLabelPosition);
const
  Map: array[TWUICommandLabelPosition] of CommandBarDefaultLabelPosition = (
    CommandBarDefaultLabelPosition.Right, CommandBarDefaultLabelPosition.Bottom,
    CommandBarDefaultLabelPosition.Collapsed);
begin
  FLabelPosition := Value;
  if FBar <> nil then
  begin
    FBar.DefaultLabelPosition := Map[Value];
    // infobulles : le libellé en tient lieu quand il est masqué
    for var I := 0 to FItems.Count - 1 do
      UpdateItemPeer(FItems[I]);
  end
  else
    Invalidate;
end;

procedure TWUICommandBar.SetDynamicOverflow(const Value: Boolean);
begin
  FDynamicOverflow := Value;
  if FBar <> nil then
    FBar.IsDynamicOverflowEnabled := Value;
end;

procedure TWUICommandBar.SetCommandsAlign(const Value: TWUICommandsAlign);
begin
  FCommandsAlign := Value;
  if FBar <> nil then
    if Value = caLeft then
      (FBar as IFrameworkElement).put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Left)
    else
      (FBar as IFrameworkElement).put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Right)
  else
    Invalidate;
end;

procedure TWUICommandBar.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent is TBasicAction) and (FItems <> nil) then
    for var I := 0 to FItems.Count - 1 do
      if FItems[I].Action = AComponent then
        FItems[I].Action := nil;
end;

procedure TWUICommandBar.InitiateAction;
begin
  inherited;
  for var I := 0 to FItems.Count - 1 do
    if FItems[I].ActionLink <> nil then
      FItems[I].ActionLink.Update;
end;

procedure TWUICommandBar.CMEnabledChanged(var Message: TMessage);
begin
  if FBar <> nil then
    (FBar as IControl).IsEnabled := Enabled;
  inherited;
end;

// La CommandBar est placée dans une Grid à la taille du contrôle : elle se
// cale à droite (natif) ou à gauche, et garde son débordement dynamique natif
// (DynamicOverflow ; avec libellés, ceux-ci peuvent scintiller pendant un
// agrandissement de la fenêtre : comportement natif de WinUI).
function TWUICommandBar.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUICommandBar.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUICommandBar.WriteXamlContent(SB: TStringBuilder);
const
  Pos: array[TWUICommandLabelPosition] of string = ('Right', 'Bottom', 'Collapsed');
  Align: array[TWUICommandsAlign] of string = ('Left', 'Right');
begin
  SB.Append('<CommandBar');
  Attr(SB, 'x:Name', XamlName + '__bar');
  Attr(SB, 'DefaultLabelPosition', Pos[FLabelPosition]);
  Attr(SB, 'HorizontalAlignment', Align[FCommandsAlign]);
  Attr(SB, 'VerticalAlignment', 'Center');
  Attr(SB, 'Background', 'Transparent');
  if not FDynamicOverflow then
    AttrBool(SB, 'IsDynamicOverflowEnabled', False);
  if not Enabled then
    AttrBool(SB, 'IsEnabled', False);
  SB.Append('/>');
end;

type
  TWUIControlAccess = class(TWUIControl);

function WUICommandItemXaml(Item: TWUICommandItem; TipFromCaption: Boolean;
  AAccelerator: Boolean): string;
var
  SB: TStringBuilder;
  Tag, Glyph: string;
begin
  SB := TStringBuilder.Create;
  try
    case Item.Kind of
      ckToggle: Tag := 'AppBarToggleButton';
      ckSeparator: Tag := 'AppBarSeparator';
    else
      Tag := 'AppBarButton';
    end;
    SB.Append('<').Append(Tag).Append(' ').Append(WUI_XMLNS);
    if Item.Kind <> ckSeparator then
    begin
      TWUIControlAccess.Attr(SB, 'Label', StripHotkey(Item.Caption));
      if Item.Hint <> '' then
        TWUIControlAccess.Attr(SB, 'ToolTipService.ToolTip', GetShortHint(Item.Hint))
      else if TipFromCaption and (Item.Caption <> '') then
        TWUIControlAccess.Attr(SB, 'ToolTipService.ToolTip', StripHotkey(Item.Caption));
      // raccourci posé ailleurs (barre) : seulement affiché, dans le menu « … » notamment
      if (not AAccelerator) and (Item.ShortCut <> 0) then
        TWUIControlAccess.Attr(SB, 'KeyboardAcceleratorTextOverride', ShortCutToText(Item.ShortCut));
    end;
    SB.Append('>');
    Glyph := WUIGlyphXaml(Item.Icon);
    if (Item.Kind <> ckSeparator) and (Glyph <> '') then
      SB.Append('<').Append(Tag).Append('.Icon>').Append(Glyph).Append('</').Append(Tag).Append('.Icon>');
    if AAccelerator and (Item.Kind <> ckSeparator) then
      SB.Append(WUIAcceleratorXaml(Tag, Item.ShortCut));
    SB.Append('</').Append(Tag).Append('>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

// Raccourci d'une commande, posé sur la barre (RebuildAccelerators) : la commande est
// retrouvée par son ID (supprimée entre-temps : sans effet) ; exécutée si elle est visible et
// active, comme un clic
function TWUICommandBar.AcceleratorProc(AID: Integer): TFunc<Boolean>;
begin
  Result :=
    function: Boolean
    var
      Item: TWUICommandItem;
    begin
      Result := False;
      if not IsLive or not Enabled then
        Exit;
      Item := TWUICommandItem(FItems.FindItemID(AID));
      if (Item = nil) or (Item.Kind = ckSeparator) then
        Exit;
      if Item.ActionLink <> nil then
        Item.ActionLink.Update;   // OnUpdate de l'action : état à jour avant l'exécution
      if not (Item.Visible and Item.Enabled) then
        Exit;
      ItemClicked(Item);
      Result := True;
    end;
end;

// Raccourcis des commandes posés sur la CommandBar et non sur chaque bouton : une commande
// repliée dans le menu « … » (DynamicOverflow) n'est plus dans l'arbre, ses raccourcis ne
// marcheraient plus. La barre, elle, y reste.
procedure TWUICommandBar.RebuildAccelerators;
var
  Accs: IVector_1__Input_IKeyboardAccelerator;
  Acc: IInspectable;
begin
  if FBar = nil then
    Exit;
  Accs := (FBar as IUIElement).KeyboardAccelerators;
  Accs.Clear;
  for var I := 0 to FItems.Count - 1 do
    if (FItems[I].Kind <> ckSeparator) and (FItems[I].ShortCut <> 0) then
    begin
      Acc := WUINewAccelerator(FItems[I].ShortCut, AcceleratorProc(FItems[I].ID), Alive);
      if Acc <> nil then
        Accs.Append(Acc as Input_IKeyboardAccelerator);
    end;
end;

// Fonction séparée : chaque gestionnaire capture son propre Item
function TWUICommandBar.ClickHandler(Item: TWUICommandItem): RoutedEventHandler;
begin
  // témoin : un clic arrivé après la libération de la barre est ignoré
  Result := TWUIRoutedHandler.Create(
    procedure
    begin
      ItemClicked(Item);
    end, Alive);
end;

procedure TWUICommandBar.ItemClicked(Item: TWUICommandItem);
var
  ID: Integer;
  A: IWUIAlive;
begin
  A := Alive;
  if not IsLive then
    Exit;
  ID := Item.ID;
  // WinUI a déjà basculé le bouton : Click rebascule Checked depuis notre valeur
  Item.Click;
  // OnClick a pu fermer la fenêtre (barre détachée ou libérée : le témoin ne
  // lit rien dans un objet libéré) ou supprimer la commande
  if not A.IsAlive or not IsLive or (FItems.FindItemID(ID) <> Item) then
    Exit;
  if Assigned(FOnItemClick) then
    FOnItemClick(Self, Item);
  if A.IsAlive and IsLive and (FItems.FindItemID(ID) = Item) then
    UpdateItemPeer(Item);
end;

procedure TWUICommandBar.PeerCreated;
begin
  FBar := (Peer as IFrameworkElement).FindName(TWindowsString(XamlName + '__bar')) as ICommandBar;
  RebuildCommands;
end;

procedure TWUICommandBar.DetachPeer;
begin
  for var I := 0 to FItems.Count - 1 do
    FItems[I].FPeer := nil;
  FBar := nil;
  inherited;
end;

procedure TWUICommandBar.RebuildCommands;
var
  Primary, Secondary: IVector_1__ICommandBarElement;
  Item: TWUICommandItem;
  El: IInspectable;
begin
  if FBar = nil then
    Exit;
  Primary := FBar.PrimaryCommands as IVector_1__ICommandBarElement;
  Secondary := FBar.SecondaryCommands as IVector_1__ICommandBarElement;
  Primary.Clear;
  Secondary.Clear;
  FRebuilding := True;
  try
    for var I := 0 to FItems.Count - 1 do
    begin
      Item := FItems[I];
      El := WUILoadXaml(ItemXaml(Item));
      Item.FPeer := El;
      Item.FShownGlyph := WUIGlyphXaml(Item.Icon);   // icône déjà dans le XAML
      if Item.Kind <> ckSeparator then
        (El as Primitives_IButtonBase).add_Click(ClickHandler(Item));
      UpdateItemPeer(Item);
      if Item.Placement = cpSecondary then
      begin
        // commande secondaire invisible : hors de SecondaryCommands. Repliée mais
        // présente, WinUI la compterait et garderait le bouton « … » d'un menu vide
        if Item.Visible then
          Secondary.Append(El as ICommandBarElement);
      end
      else
        Primary.Append(El as ICommandBarElement);
    end;
  finally
    FRebuilding := False;
  end;
  RebuildAccelerators;
end;

procedure WUIUpdateCommandPeer(Item: TWUICommandItem; TipFromCaption: Boolean);
var
  El: IInspectable;
  Icon: IIconElement;
  Glyph, Text, Tip: string;
begin
  El := Item.FPeer;
  if El = nil then
    Exit;
  if Item.Visible then
    (El as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
  else
    (El as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
  if Item.Kind = ckSeparator then
    Exit;
  (El as IControl).IsEnabled := Item.Enabled;
  Text := StripHotkey(Item.Caption);
  // icône rechargée seulement si elle a changé (OnUpdate des actions : toutes les
  // 200 ms, le plus souvent pour Enabled)
  Glyph := WUIGlyphXaml(Item.Icon);
  var NewIcon := Glyph <> Item.FShownGlyph;
  if NewIcon then
  begin
    if Glyph <> '' then
      Icon := WUILoadXaml(
        Glyph.Replace('<FontIcon ', '<FontIcon ' + WUI_XMLNS + ' ')) as IIconElement
    else
      Icon := nil;
    Item.FShownGlyph := Glyph;
  end;
  if Item.Kind = ckToggle then
  begin
    (El as IAppBarToggleButton).&Label := TWindowsString(Text);
    if NewIcon then
      (El as IAppBarToggleButton).Icon := Icon;
    (El as Primitives_IToggleButton).IsChecked :=
      TPropertyValue.CreateBoolean(Item.Checked) as IReference_1__Boolean;
  end
  else
  begin
    (El as IAppBarButton).&Label := TWindowsString(Text);
    if NewIcon then
      (El as IAppBarButton).Icon := Icon;
  end;
  Tip := GetShortHint(Item.Hint);
  if (Tip = '') and TipFromCaption then
    Tip := Text;
  if Tip <> '' then
    TToolTipService.SetToolTip(El as IDependencyObject, WUIBoxString(Tip))
  else
    TToolTipService.SetToolTip(El as IDependencyObject, nil);
end;

function TWUICommandBar.ItemXaml(Item: TWUICommandItem): string;
begin
  // raccourci : sur la barre (RebuildAccelerators), seulement affiché sur la commande
  Result := WUICommandItemXaml(Item, (FLabelPosition = lpCollapsed) and (Item.Placement = cpPrimary), False);
end;

procedure TWUICommandBar.UpdateItemPeer(Item: TWUICommandItem);
var
  WasVisible: Boolean;
begin
  WasVisible := (Item.FPeer <> nil) and
    ((Item.FPeer as IUIElement).get_Visibility = Winapi.Microsoft.CommonTypes.Visibility.Visible);
  WUIUpdateCommandPeer(Item, (FLabelPosition = lpCollapsed) and (Item.Placement = cpPrimary));
  // commande secondaire montrée ou masquée : SecondaryCommands refaite (voir RebuildCommands),
  // en différé (pas pendant le Click de la commande) et une seule fois pour plusieurs changements
  if not FRebuilding and not FRebuildPending and (Item.Placement = cpSecondary) and
     (Item.FPeer <> nil) and (WasVisible <> Item.Visible) then
  begin
    FRebuildPending := True;
    WUIRunLater(
      procedure
      begin
        FRebuildPending := False;
        RebuildCommands;
      end, Alive);
  end;
end;

{ Aperçu designer }

function TWUICommandBar.ItemWidth(C: Vcl.Graphics.TCanvas; Item: TWUICommandItem): Integer;
var
  TW: Integer;
begin
  if Item.Kind = ckSeparator then
    Exit(Sc(17));
  C.Font.Name := 'Segoe UI';
  C.Font.Height := -Sc(12);
  TW := C.TextWidth(StripHotkey(Item.Caption));
  case FLabelPosition of
    lpRight:
      if WUIIconGlyph(Item.Icon) <> 0 then
        Result := Sc(12 + 16 + 8 + 12) + TW
      else
        Result := Sc(24) + TW;
    lpBottom:
      Result := Sc(68);
  else
    Result := Sc(48);
  end;
end;

procedure TWUICommandBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Item: TWUICommandItem;
  Widths: TArray<Integer>;
  Total, X, W, G, MoreW: Integer;
  HasMore: Boolean;
  IR, GR, TR: TRect;
begin
  // Commandes visibles de la barre, puis bouton « … » s'il y a un menu
  HasMore := False;
  SetLength(Widths, FItems.Count);
  Total := 0;
  for var I := 0 to FItems.Count - 1 do
  begin
    Item := FItems[I];
    if not Item.Visible then
      Continue;
    if Item.Placement = cpSecondary then
    begin
      HasMore := True;
      Continue;
    end;
    Widths[I] := ItemWidth(C, Item);
    Inc(Total, Widths[I]);
  end;
  MoreW := Sc(48);
  if HasMore then
    Inc(Total, MoreW);
  if FCommandsAlign = caRight then
    X := R.Right - Total
  else
    X := R.Left;

  if FItems.Count = 0 then
  begin
    C.Pen.Color := clFluentStroke;
    C.Pen.Style := psDot;
    C.Brush.Style := bsClear;
    C.Rectangle(R);
    C.Pen.Style := psSolid;
    PaintPlaceholder(C, R, XT(sCommandBarEmpty));
    Exit;
  end;

  for var I := 0 to FItems.Count - 1 do
  begin
    Item := FItems[I];
    if not Item.Visible or (Item.Placement = cpSecondary) then
      Continue;
    W := Widths[I];
    IR := Rect(X, R.Top + (R.Height - Sc(40)) div 2, X + W, R.Top + (R.Height + Sc(40)) div 2);
    if Item.Kind = ckSeparator then
    begin
      C.Pen.Color := clFluentStroke;
      C.MoveTo(X + W div 2, IR.Top + Sc(8));
      C.LineTo(X + W div 2, IR.Bottom - Sc(8));
    end
    else
    begin
      InflateRect(IR, -Sc(2), -Sc(2));
      if Item.Checked and (Item.Kind = ckToggle) then
        PaintBox(C, IR, clFluentChecked, clFluentChecked);
      G := WUIIconGlyph(Item.Icon);
      var Color := clFluentText;
      if not Item.Enabled or not Enabled then
        Color := clFluentTextHint;
      case FLabelPosition of
        lpRight:
          begin
            TR := IR;
            if G <> 0 then
            begin
              GR := Rect(IR.Left + Sc(10), IR.Top, IR.Left + Sc(10 + 16), IR.Bottom);
              PaintGlyph(C, GR, Char(G), Color, 16);
              TR.Left := GR.Right + Sc(8);
            end
            else
              TR.Left := IR.Left + Sc(10);
            PaintText(C, TR, StripHotkey(Item.Caption), Color, 12);
          end;
      else
        // lpBottom : barre fermée, les libellés n'apparaissent qu'à l'ouverture (« … »)
        if G <> 0 then
          PaintGlyph(C, IR, Char(G), Color, 16);
      end;
    end;
    Inc(X, W);
  end;
  if HasMore then
    PaintGlyph(C, Rect(X, R.Top, X + MoreW, R.Bottom), GLYPH_MORE, clFluentText, 16);
end;

{ TWUICommandBarFlyout }

constructor TWUICommandBarFlyout.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUICommandItems.Create(Self, TWUICommandItem);
end;

destructor TWUICommandBarFlyout.Destroy;
begin
  ReleaseFlyout;
  FreeAndNil(FItems);
  inherited;
end;

procedure TWUICommandBarFlyout.SetItems(const Value: TWUICommandItems);
begin
  FItems.Assign(Value);
end;

procedure TWUICommandBarFlyout.SetAlwaysExpanded(const Value: Boolean);
begin
  FAlwaysExpanded := Value;
  if FFlyout <> nil then
    (FFlyout as ICommandBarFlyout2).AlwaysExpanded := Value;
end;

procedure TWUICommandBarFlyout.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent is TBasicAction) and (FItems <> nil) then
    for var I := 0 to FItems.Count - 1 do
      if FItems[I].Action = AComponent then
        FItems[I].Action := nil;
end;

function TWUICommandBarFlyout.HasContent: Boolean;
begin
  Result := FItems.Count > 0;
end;

procedure TWUICommandBarFlyout.ReleaseFlyout;
begin
  if FItems <> nil then
    for var I := 0 to FItems.Count - 1 do
      FItems[I].FPeer := nil;
  inherited;
end;

// Le CommandBarFlyout natif est créé au premier usage et partagé par les contrôles
procedure TWUICommandBarFlyout.EnsureFlyout;
begin
  if FFlyout <> nil then
    Exit;
  FFlyout := WUILoadXaml('<CommandBarFlyout ' + WUI_XMLNS + '/>');
  if FAlwaysExpanded then
    (FFlyout as ICommandBarFlyout2).AlwaysExpanded := True;
  (FFlyout as Primitives_IFlyoutBase).add_Opening(TWUIEventHandler.Create(
    procedure
    begin
      FlyoutOpening;
    end, FAlive));
  RebuildCommands;
end;

// Commandes en icône seule dans la rangée : le libellé sert d'infobulle
procedure TWUICommandBarFlyout.RebuildCommands;
var
  Primary, Secondary: IVector_1__ICommandBarElement;
  Item: TWUICommandItem;
  El: IInspectable;
begin
  if FFlyout = nil then
    Exit;
  Primary := (FFlyout as ICommandBarFlyout).PrimaryCommands as IVector_1__ICommandBarElement;
  Secondary := (FFlyout as ICommandBarFlyout).SecondaryCommands as IVector_1__ICommandBarElement;
  Primary.Clear;
  Secondary.Clear;
  for var I := 0 to FItems.Count - 1 do
  begin
    Item := FItems[I];
    El := WUILoadXaml(WUICommandItemXaml(Item, Item.Placement = cpPrimary));
    Item.FPeer := El;
    Item.FShownGlyph := WUIGlyphXaml(Item.Icon);   // icône déjà dans le XAML
    if Item.Kind <> ckSeparator then
      (El as Primitives_IButtonBase).add_Click(ClickHandler(Item));
    WUIUpdateCommandPeer(Item, Item.Placement = cpPrimary);
    if Item.Placement = cpSecondary then
      Secondary.Append(El as ICommandBarElement)
    else
      Primary.Append(El as ICommandBarElement);
  end;
end;


procedure TWUICommandBarFlyout.ItemsChanged(Item: TWUICommandItem);
begin
  if FFlyout = nil then
    Exit;
  if Item <> nil then
    WUIUpdateCommandPeer(Item, Item.Placement = cpPrimary)
  else
  begin
    RebuildCommands;
    ApplyToAll;
  end;
end;

// Fonction séparée : chaque gestionnaire capture son propre Item
function TWUICommandBarFlyout.ClickHandler(Item: TWUICommandItem): RoutedEventHandler;
begin
  Result := TWUIRoutedHandler.Create(
    procedure
    begin
      ItemClicked(Item);
    end, FAlive);
end;

procedure TWUICommandBarFlyout.ItemClicked(Item: TWUICommandItem);
var
  ID: Integer;
  A: IWUIAlive;
begin
  A := FAlive;
  ID := Item.ID;
  // WinUI a déjà basculé le bouton : Click rebascule Checked depuis notre valeur
  Item.Click;
  // OnClick a pu supprimer la commande ou libérer le menu (témoin : ne lit rien
  // dans un objet libéré)
  if not A.IsAlive or (FItems.FindItemID(ID) <> Item) then
    Exit;
  if Assigned(FOnItemClick) then
    FOnItemClick(Self, Item);
  if A.IsAlive and (FItems.FindItemID(ID) = Item) then
    WUIUpdateCommandPeer(Item, Item.Placement = cpPrimary);
end;


procedure TWUICommandBarFlyout.UpdateActions;
begin
  for var I := 0 to FItems.Count - 1 do
    if FItems[I].ActionLink <> nil then
      FItems[I].ActionLink.Update;
end;

procedure TWUICommandBarFlyout.ShowAt(AControl: TWUIControl);
begin
  if (AControl = nil) or (AControl.Element = nil) then
    Exit;
  EnsureFlyout;
  FPopupComponent := AControl;
  (FFlyout as Primitives_IFlyoutBase).ShowAt(AControl.Element);
end;

procedure TWUICommandBarFlyout.Hide;
begin
  if FFlyout <> nil then
    (FFlyout as Primitives_IFlyoutBase).Hide;
end;

end.
