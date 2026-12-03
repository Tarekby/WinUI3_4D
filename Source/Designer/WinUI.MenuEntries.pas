{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Menus WinUI : éléments (TWUIMenuEntry) et menu      }
{   contextuel (TWUIContextMenu -> MenuFlyout)          }
{                                                       }
{*******************************************************}

unit WinUI.MenuEntries;

{
  Menus propres au kit, sur le modèle natif de WinUI (et non de TMenu VCL) :

  - TWUIMenuEntry : élément (MenuFlyoutItem, ToggleMenuFlyoutItem,
    RadioMenuFlyoutItem, MenuFlyoutSeparator ; MenuFlyoutSubItem s'il a des
    sous-éléments). Liste plate + Level, comme les Items d'un TTreeView :
    Level 0 = élément racine, 1 = sous-élément du précédent de niveau 0…
    Glyph, ShortCut, Action (TActionList), OnClick.
  - TWUIContextMenu : menu contextuel, affecté à TWUIControl.ContextMenu.
  - TWUIMenuBar (unité WinUI.MenuBar) : barre de menus, contrôle visuel.

  À l'exécution, les éléments natifs sont créés par code (XamlReader) dans le
  MenuFlyout / la MenuBar : un changement de propriété met l'élément à jour,
  un changement de structure (ajout, suppression, Level, Kind, ShortCut)
  régénère les éléments du conteneur, qui lui reste en place.
}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Actions,
  System.Generics.Collections,
  Winapi.WinRT,
  Winapi.Microsoft.UI.Xaml,
  WinUI.Interop;

type
  TWUIMenuEntry = class;
  TWUIMenuEntries = class;

  TWUIMenuEntryKind = (mkItem, mkCheck, mkRadio, mkSeparator);

  /// Implémenté par le propriétaire d'une liste d'éléments (barre ou menu
  /// contextuel)
  IWUIMenuEntriesOwner = interface
  ['{4C7B9E2A-1D53-4A8F-9E61-3B2D7C5A8F14}']
    /// Item = nil : changement de structure (régénération)
    procedure EntriesChanged(Item: TWUIMenuEntry);
    procedure EntryClicked(Item: TWUIMenuEntry);
  end;

  /// Propriétaire dont les éléments de niveau 0 sont les titres d'une barre de menus
  /// (MenuBarItem natif : un texte seul, sans icône, coche ni bouton radio)
  IWUIMenuBarOwner = interface
  ['{8E3F1A64-2C7D-4B95-A1E0-5D6C9B2F7A31}']
  end;

  TWUIActionItem = class;

  /// Lien d'action (TActionList) d'un élément de menu ou de barre de commandes
  TWUIItemActionLink = class(TContainedActionLink)
  protected
    FClient: TWUIActionItem;
    procedure AssignClient(AClient: TObject); override;
    function IsOnExecuteLinked: Boolean; override;
    procedure SetCaption(const Value: string); override;
    procedure SetChecked(Value: Boolean); override;
    procedure SetEnabled(Value: Boolean); override;
    procedure SetHint(const Value: string); override;
    procedure SetShortCut(Value: TShortCut); override;
    procedure SetVisible(Value: Boolean); override;
  end;
  TWUIMenuActionLink = TWUIItemActionLink;

  /// Base des éléments de TWUIMenuBar / TWUIContextMenu (TWUIMenuEntry) et de
  /// TWUICommandBar / TWUICommandBarFlyout (TWUICommandItem) : propriétés liées à
  /// une action et Click, comme TMenuItem
  TWUIActionItem = class(TCollectionItem)
  private
    FActionLink: TWUIItemActionLink;
    function GetAction: TBasicAction;
    procedure SetAction(const Value: TBasicAction);
    function GetOwnerComponent: TComponent;
    function IsCaptionStored: Boolean;
    function IsCheckedStored: Boolean;
    function IsEnabledStored: Boolean;
    function IsHintStored: Boolean;
    function IsShortCutStored: Boolean;
    function IsVisibleStored: Boolean;
    function IsOnClickStored: Boolean;
    procedure DoActionChange(Sender: TObject);
  protected
    FCaption: string;
    FChecked: Boolean;
    FEnabled: Boolean;
    FVisible: Boolean;
    FHint: string;
    FShortCut: TShortCut;
    FTag: NativeInt;
    FOnClick: TNotifyEvent;
    // Propriétés de l'élément : mise à jour de l'élément natif (Changed(False)) ;
    // raccourci : élément recréé (Changed(True), l'accélérateur en fait partie)
    procedure SetCaption(const Value: string);
    procedure SetChecked(const Value: Boolean); virtual;
    procedure SetEnabled(const Value: Boolean);
    procedure SetVisible(const Value: Boolean);
    procedure SetHint(const Value: string);
    procedure SetShortCut(const Value: TShortCut);
    procedure ActionChange(Sender: TObject; CheckDefaults: Boolean); virtual;
    function IsSeparator: Boolean; virtual; abstract;
    /// Coche automatique au clic, sans action liée (case, bouton radio, bascule)
    procedure AutoCheck; virtual;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// Comme TMenuItem.Click : coche automatique, puis OnClick ou l'action liée
    procedure Click;
    property ActionLink: TWUIItemActionLink read FActionLink;
    /// Composant propriétaire de la collection (menu, barre…)
    property OwnerComponent: TComponent read GetOwnerComponent;
  published
    property Action: TBasicAction read GetAction write SetAction;
    property Caption: string read FCaption write SetCaption stored IsCaptionStored;
    property Checked: Boolean read FChecked write SetChecked stored IsCheckedStored default False;
    property Enabled: Boolean read FEnabled write SetEnabled stored IsEnabledStored default True;
    property Hint: string read FHint write SetHint stored IsHintStored;
    property ShortCut: TShortCut read FShortCut write SetShortCut stored IsShortCutStored default 0;
    property Tag: NativeInt read FTag write FTag default 0;
    property Visible: Boolean read FVisible write SetVisible stored IsVisibleStored default True;
    property OnClick: TNotifyEvent read FOnClick write FOnClick stored IsOnClickStored;
  end;

  TWUIMenuEntry = class(TWUIActionItem)
  private
    FGlyph: string;
    FKind: TWUIMenuEntryKind;
    FLevel: Integer;
    FGroupIndex: Integer;
    FSplit: Boolean;
    FPeer: IInspectable;
    FShownGlyph: string;
    function GetEntries: TWUIMenuEntries;
    procedure SetSplit(const Value: Boolean);
    procedure SetGlyph(const Value: string);
    procedure SetKind(const Value: TWUIMenuEntryKind);
    procedure SetLevel(const Value: Integer);
    procedure SetGroupIndex(const Value: Integer);
    function GetParentEntry: TWUIMenuEntry;
    function GetHasChildren: Boolean;
    procedure CheckBarTitle;
  protected
    function GetDisplayName: string; override;
    procedure SetChecked(const Value: Boolean); override;
    function IsSeparator: Boolean; override;
    procedure AutoCheck; override;
  public
    procedure Assign(Source: TPersistent); override;
    property Entries: TWUIMenuEntries read GetEntries;
    /// Élément parent d'après les Level (nil pour un élément racine)
    property ParentEntry: TWUIMenuEntry read GetParentEntry;
    property HasChildren: Boolean read GetHasChildren;
    /// Élément WinUI, nil hors exécution
    property Peer: IInspectable read FPeer;
  published
    /// Nom de symbole WinUI (Save, Copy, Delete…) ou code de glyphe hexa (E74E).
    /// WinUI n'affiche pas d'icône sur les titres d'une barre de menus.
    property Glyph: string read FGlyph write SetGlyph;
    /// Boutons radio : un seul élément coché par groupe (même parent, même GroupIndex)
    property GroupIndex: Integer read FGroupIndex write SetGroupIndex default 0;
    property Kind: TWUIMenuEntryKind read FKind write SetKind default mkItem;
    /// Profondeur, comme TTreeNode.Level : 0 = élément racine, 1 = sous-élément
    /// de l'élément précédent de niveau 0, etc.
    property Level: Integer read FLevel write SetLevel default 0;
    /// Élément à sous-éléments : True, bouton partagé (SplitMenuFlyoutItem) : l'action
    /// principale (OnClick, Action, ShortCut) d'un côté, la flèche du sous-menu de l'autre ;
    /// False : sous-menu seul (MenuFlyoutSubItem). Sans effet sur un élément sans enfant
    property Split: Boolean read FSplit write SetSplit default False;
  end;

  TWUIMenuEntries = class(TOwnedCollection)
  private
    FInClick: Integer;          // clic de menu en cours
    FRebuildPending: Boolean;   // régénération demandée pendant le clic
    FAlive: IWUIAlive;          // la collection elle-même (OnClick a pu la libérer)
    function GetItem(Index: Integer): TWUIMenuEntry;
    function OwnerIntf: IWUIMenuEntriesOwner;
    function ClickHandler(Entry: TWUIMenuEntry): RoutedEventHandler;
    procedure EntryClicked(Entry: TWUIMenuEntry);
    procedure BindChildren(AParent: Integer; const AItems: IInspectable);
    function ChildrenXaml(AParent: Integer): string;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    destructor Destroy; override;
    function Add: TWUIMenuEntry; overload;
    /// Ajoute un élément (ALevel : profondeur, voir TWUIMenuEntry.Level)
    function Add(const ACaption: string; const AGlyph: string = ''; ALevel: Integer = 0;
      AKind: TWUIMenuEntryKind = mkItem): TWUIMenuEntry; overload;
    function AddSeparator(ALevel: Integer): TWUIMenuEntry;
    /// Level effectif (borné à Level du précédent + 1)
    function EntryLevel(Index: Integer): Integer;
    /// Indice du parent, -1 pour un élément racine
    function ParentIndex(Index: Integer): Integer;
    function EntryHasChildren(Index: Integer): Boolean;
    /// Enfants directs (AParent = -1 : éléments racines)
    function Children(AParent: Integer): TArray<Integer>;
    /// True si au moins un élément racine visible
    function HasVisibleRoots: Boolean;

    // --- Éléments natifs (à l'exécution) ---
    /// XAML autonome d'un élément de menu déroulant (et de ses sous-éléments)
    function EntryXaml(Index: Integer; Standalone: Boolean): string;
    /// XAML autonome d'un titre de barre de menus (MenuBarItem) et de son menu
    function BarItemXaml(Index: Integer): string;
    /// Remplit un IVector<MenuFlyoutItemBase> avec les éléments natifs des
    /// enfants de AParent (-1 : racines) et les relie aux éléments
    procedure FillFlyoutItems(const AItems: IInspectable; AParent: Integer = -1);
    /// Relie un MenuBarItem chargé par BarItemXaml à l'élément Index
    procedure BindBarItem(Index: Integer; const ABarItem: IInspectable);
    /// Met à jour l'élément natif (texte, icône, état…)
    procedure UpdatePeer(Entry: TWUIMenuEntry);
    procedure UpdateAllPeers;
    /// Oublie les éléments natifs (fenêtre fermée)
    procedure ReleasePeers;
    /// OnUpdate des actions liées
    procedure UpdateActions;
    property Items[Index: Integer]: TWUIMenuEntry read GetItem; default;
  end;

  TWUIMenuEntryEvent = procedure(Sender: TObject; Entry: TWUIMenuEntry) of object;

  /// Base des menus volants affectables à TWUIControl.ContextMenu et aux boutons
  /// à menu (DropDownMenu) : TWUIContextMenu (MenuFlyout) ou TWUICommandBarFlyout
  /// (CommandBarFlyout), comme les propriétés natives ContextFlyout et Flyout
  TWUICustomContextFlyout = class(TComponent)
  private
    FTargets: TList<IInspectable>;         // éléments WinUI qui l'utilisent
    FTargetComponents: TList<TComponent>;  // contrôles correspondants
    FTargetIsButton: TList<Boolean>;       // menu de bouton (Flyout) ou contextuel
    FOnPopup: TNotifyEvent;
  protected
    FFlyout: IInspectable;                 // menu natif partagé (EnsureFlyout)
    FPopupComponent: TComponent;
    FAlive: IWUIAlive;                     // un clic peut libérer le menu
    /// Crée le menu natif (FFlyout) s'il n'existe pas ; son Opening appelle FlyoutOpening
    procedure EnsureFlyout; virtual; abstract;
    /// Plus aucun contrôle affiché : menu natif relâché
    procedure ReleaseFlyout; virtual;
    /// False : pas de menu natif posé (il s'ouvrirait vide)
    function HasContent: Boolean; virtual; abstract;
    procedure ApplyTo(Index: Integer);
    /// Contenu changé : menu natif posé ou retiré sur chaque contrôle
    procedure ApplyToAll;
    /// Opening du menu natif : PopupComponent, actions à jour, OnPopup
    procedure FlyoutOpening;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    property OnPopup: TNotifyEvent read FOnPopup write FOnPopup;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure BeforeDestruction; override;
    /// Utilisés par TWUIControl : contrôle affiché / retiré
    /// AsButtonMenu : menu d'un DropDownButton / SplitButton (propriété Flyout)
    procedure Attach(AComponent: TComponent; const ATarget: IInspectable;
      AsButtonMenu: Boolean = False); virtual;
    procedure Detach(const ATarget: IInspectable); virtual;
    /// OnUpdate des actions liées (appelé par la fiche et à l'ouverture)
    procedure UpdateActions; virtual;
    /// Contrôle sur lequel le menu a été ouvert en dernier (comme
    /// TPopupMenu.PopupComponent)
    property PopupComponent: TComponent read FPopupComponent;
    /// Menu natif, nil tant qu'aucun contrôle ne l'utilise
    property Flyout: IInspectable read FFlyout;
  end;

  /// Menu contextuel WinUI (MenuFlyout), affecté à la propriété ContextMenu des
  /// contrôles WinUI for Delphi. Un même menu peut servir à plusieurs contrôles.
  TWUIContextMenu = class(TWUICustomContextFlyout, IWUIMenuEntriesOwner)
  private
    FItems: TWUIMenuEntries;
    FOnItemClick: TWUIMenuEntryEvent;
    procedure SetItems(const Value: TWUIMenuEntries);
  protected
    { IWUIMenuEntriesOwner }
    procedure EntriesChanged(Item: TWUIMenuEntry);
    procedure EntryClicked(Item: TWUIMenuEntry);
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure EnsureFlyout; override;
    procedure ReleaseFlyout; override;
    function HasContent: Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure UpdateActions; override;
  published
    property Items: TWUIMenuEntries read FItems write SetItems;
    /// Clic sur un élément (après son OnClick / son action)
    property OnItemClick: TWUIMenuEntryEvent read FOnItemClick write FOnItemClick;
    /// Juste avant l'ouverture du menu (comme TPopupMenu.OnPopup) : on peut
    /// encore modifier les éléments
    property OnPopup;
  end;

/// Pose un menu volant natif (FlyoutBase) sur un élément : ContextFlyout, ou Flyout
/// d'un bouton à menu (AsButtonMenu) ; AFlyout = nil le retire
procedure WUISetTargetFlyout(const ATarget, AFlyout: IInspectable; AsButtonMenu: Boolean);

/// Diagnostic (WUI_TRACE) : trace l'entrée, la sortie, l'appui, le relâché (non traités),
/// la perte de capture et l'annulation du pointeur sur un élément WinUI
procedure WUITracePointeur(const AItem: IInspectable; const ANom: string);

/// Raccourcis (ShortCut) des actions des TActionList de AOwner (fiche, page, boîte) qui ne
/// sont portées ni par une commande de barre ni par une entrée de menu (celles-ci posent
/// leur propre raccourci) : posés sur ARoot, racine du contenu. Ex. : action sans bouton,
/// ou liée à un simple bouton. Exécutée si elle est visible et active (après son OnUpdate)
procedure WUIInstallActionAccelerators(AOwner: TComponent; const ARoot: IInspectable;
  const AAlive: IWUIAlive);

type
  /// Réglages d'un élément que WinUI ignore sur un titre de barre de menus
  TWUIBarTitleIgnored = (btGlyph, btCheck, btRadio, btSeparator);
  TWUIBarTitleIgnoredSet = set of TWUIBarTitleIgnored;

var
  /// Au designer : appelé quand un titre de barre de menus (élément de niveau 0 d'un
  /// TWUIMenuBar) reçoit un réglage que WinUI n'affiche pas. Branché par le paquet de
  /// conception, qui écrit un avertissement traduit dans la vue Messages de l'IDE.
  WUIOnBarTitleIgnored: procedure(Entry: TWUIMenuEntry; What: TWUIBarTitleIgnoredSet);

implementation

uses
  Winapi.Windows,
  System.Math,
  Vcl.Menus,
  Vcl.Controls,
  System.Win.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Menus,
  WinUI.Controls,
  WinUI.SdkTypes;

type
  // ClientCount / Clients de TBasicAction (protégés)
  TWUIBasicActionAccess = class(TBasicAction);

// Action portée par une commande de barre ou une entrée de menu (raccourci déjà posé)
function WUIActionHasMenuClient(AAction: TBasicAction): Boolean;
begin
  for var I := 0 to TWUIBasicActionAccess(AAction).ClientCount - 1 do
    if (TWUIBasicActionAccess(AAction).Clients[I] is TWUIItemActionLink) or
      (TWUIBasicActionAccess(AAction).Clients[I] is TMenuActionLink) then
      Exit(True);
  Result := False;
end;

// Fonction séparée : chaque raccourci capture sa propre action
function WUIActionAcceleratorProc(AAction: TContainedAction): TFunc<Boolean>;
begin
  Result :=
    function: Boolean
    begin
      Result := False;
      AAction.Update;   // OnUpdate : état à jour avant l'exécution
      if AAction.Enabled and AAction.Visible then
      begin
        AAction.Execute;
        Result := True;
      end;
    end;
end;

procedure WUIInstallActionAccelerators(AOwner: TComponent; const ARoot: IInspectable;
  const AAlive: IWUIAlive);
var
  Accs: IVector_1__Input_IKeyboardAccelerator;
  List: TContainedActionList;
  A: TContainedAction;
  Acc: IInspectable;
begin
  if (AOwner = nil) or (ARoot = nil) then
    Exit;
  Accs := nil;
  for var I := 0 to AOwner.ComponentCount - 1 do
    if AOwner.Components[I] is TContainedActionList then
    begin
      List := TContainedActionList(AOwner.Components[I]);
      for var J := 0 to List.ActionCount - 1 do
      begin
        A := List.Actions[J];
        if (A.ShortCut = 0) or WUIActionHasMenuClient(A) then
          Continue;
        Acc := WUINewAccelerator(A.ShortCut, WUIActionAcceleratorProc(A), AAlive);
        if Acc = nil then
          Continue;
        if Accs = nil then
          Accs := (ARoot as IUIElement).KeyboardAccelerators;
        Accs.Append(Acc as Input_IKeyboardAccelerator);
      end;
    end;
end;

var
  // Listes vivantes : un OnClick peut libérer la fiche (et le menu) pendant
  // son propre gestionnaire
  GLiveEntries: TList<TWUIMenuEntries>;

{ Trace de diagnostic des menus (variable d'environnement WUI_TRACE_MENUS = fichier) :
  pointeur (même déjà traité) et Click de chaque élément. Inactive sinon. }

function TraceMenusActive: Boolean;
begin
  Result := WUITraceActive;
end;

procedure TraceMenu(const S: string);
begin
  WUITrace('menu ' + S);
end;

type
  TWUITraceMenuHandler = class(TInspectableObject, Winapi.Microsoft.CommonTypes.Input_PointerEventHandler)
  private
    FTexte: string;
  public
    constructor Create(const ATexte: string);
    procedure Invoke(sender: IInspectable; e: Winapi.Microsoft.CommonTypes.Input_IPointerRoutedEventArgs); safecall;
  end;

constructor TWUITraceMenuHandler.Create(const ATexte: string);
begin
  inherited Create;
  FTexte := ATexte;
end;

procedure TWUITraceMenuHandler.Invoke(sender: IInspectable; e: Winapi.Microsoft.CommonTypes.Input_IPointerRoutedEventArgs);
begin
  var Pos := '';
  try
    var Pt := e.GetCurrentPoint(nil);
    Pos := Format(' pos=%.0f,%.0f contact=%s id=%d', [Pt.Position.X, Pt.Position.Y,
      BoolToStr(Pt.IsInContact, True), Pt.PointerId]);
  except
  end;
  WUITrace(FTexte + ' (traite=' + BoolToStr(e.Handled, True) + ' genere=' +
    BoolToStr(e.IsGenerated, True) + Pos + ')');
end;

procedure WUITracePointeur(const AItem: IInspectable; const ANom: string);
var
  U: IUIElement;
  Etape: string;

  function H(const ATexte: string): Winapi.Microsoft.CommonTypes.Input_PointerEventHandler;
  begin
    Etape := ATexte;
    Result := TWUITraceMenuHandler.Create(ANom + ' : ' + ATexte);
  end;

begin
  if not Supports(AItem, IUIElement, U) then
  begin
    TraceMenu('trace : pas IUIElement');
    Exit;
  end;
  try
    // abonnements simples : appui / relâché seulement s'ils ne sont pas déjà traités
    U.add_PointerEntered(H('entree'));
    U.add_PointerPressed(H('APPUI'));
    U.add_PointerReleased(H('RELACHE'));
    U.add_PointerCaptureLost(H('capture perdue'));
    U.add_PointerCanceled(H('annule'));
    U.add_PointerExited(H('sortie'));
  except
    on E: Exception do
      TraceMenu('trace impossible a l''etape ' + Etape + ' : ' + E.ClassName + ' ' + E.Message);
  end;
end;

function EntriesAlive(E: TWUIMenuEntries): Boolean;
begin
  Result := (GLiveEntries <> nil) and GLiveEntries.Contains(E);
end;

{ TWUIItemActionLink }

procedure TWUIItemActionLink.AssignClient(AClient: TObject);
begin
  FClient := AClient as TWUIActionItem;
end;

function TWUIItemActionLink.IsOnExecuteLinked: Boolean;
begin
  Result := inherited IsOnExecuteLinked and
    (TMethod(FClient.OnClick) = TMethod(Action.OnExecute));
end;

procedure TWUIItemActionLink.SetCaption(const Value: string);
begin
  if IsCaptionLinked then
    FClient.Caption := Value;
end;

procedure TWUIItemActionLink.SetChecked(Value: Boolean);
begin
  if IsCheckedLinked then
    FClient.Checked := Value;
end;

procedure TWUIItemActionLink.SetEnabled(Value: Boolean);
begin
  if IsEnabledLinked then
    FClient.Enabled := Value;
end;

procedure TWUIItemActionLink.SetHint(const Value: string);
begin
  if IsHintLinked then
    FClient.Hint := Value;
end;

procedure TWUIItemActionLink.SetShortCut(Value: TShortCut);
begin
  if IsShortCutLinked then
    FClient.ShortCut := Value;
end;

procedure TWUIItemActionLink.SetVisible(Value: Boolean);
begin
  if IsVisibleLinked then
    FClient.Visible := Value;
end;

{ TWUIActionItem }

constructor TWUIActionItem.Create(Collection: TCollection);
begin
  FEnabled := True;
  FVisible := True;
  inherited;
end;

destructor TWUIActionItem.Destroy;
begin
  FreeAndNil(FActionLink);
  inherited;
end;

// Sous-classes : leurs champs copiés, puis inherited (action, propriétés communes,
// régénération)
procedure TWUIActionItem.Assign(Source: TPersistent);
var
  S: TWUIActionItem;
begin
  if Source is TWUIActionItem then
  begin
    S := TWUIActionItem(Source);
    Action := S.Action;
    FCaption := S.FCaption;
    FChecked := S.FChecked;
    FEnabled := S.FEnabled;
    FVisible := S.FVisible;
    FHint := S.FHint;
    FShortCut := S.FShortCut;
    FTag := S.FTag;
    FOnClick := S.FOnClick;
    Changed(True);
  end
  else
    inherited;
end;

function TWUIActionItem.GetOwnerComponent: TComponent;
begin
  if (Collection <> nil) and (Collection.Owner is TComponent) then
    Result := TComponent(Collection.Owner)
  else
    Result := nil;
end;

function TWUIActionItem.GetAction: TBasicAction;
begin
  if FActionLink <> nil then
    Result := FActionLink.Action
  else
    Result := nil;
end;

procedure TWUIActionItem.SetAction(const Value: TBasicAction);
begin
  if Value = nil then
    FreeAndNil(FActionLink)
  else
  begin
    if FActionLink = nil then
      FActionLink := TWUIItemActionLink.Create(Self);
    FActionLink.Action := Value;
    FActionLink.OnChange := DoActionChange;
    ActionChange(Value, csLoading in Value.ComponentState);
    if OwnerComponent <> nil then
      Value.FreeNotification(OwnerComponent);
  end;
end;

procedure TWUIActionItem.DoActionChange(Sender: TObject);
begin
  if Sender = Action then
    ActionChange(Sender, False);
end;

procedure TWUIActionItem.ActionChange(Sender: TObject; CheckDefaults: Boolean);
var
  A: TContainedAction;
begin
  if not (Sender is TContainedAction) then
    Exit;
  A := TContainedAction(Sender);
  if not CheckDefaults or (Caption = '') then
    Caption := A.Caption;
  if not CheckDefaults or not Checked then
    Checked := A.Checked;
  if not CheckDefaults or Enabled then
    Enabled := A.Enabled;
  if not CheckDefaults or (Hint = '') then
    Hint := A.Hint;
  if not CheckDefaults or (ShortCut = 0) then
    ShortCut := A.ShortCut;
  if not CheckDefaults or Visible then
    Visible := A.Visible;
  if not CheckDefaults or not Assigned(FOnClick) then
    FOnClick := A.OnExecute;
end;

function TWUIActionItem.IsCaptionStored: Boolean;
begin
  Result := (FActionLink = nil) or not FActionLink.IsCaptionLinked;
end;

function TWUIActionItem.IsCheckedStored: Boolean;
begin
  Result := (FActionLink = nil) or not FActionLink.IsCheckedLinked;
end;

function TWUIActionItem.IsEnabledStored: Boolean;
begin
  Result := (FActionLink = nil) or not FActionLink.IsEnabledLinked;
end;

function TWUIActionItem.IsHintStored: Boolean;
begin
  Result := (FActionLink = nil) or not FActionLink.IsHintLinked;
end;

function TWUIActionItem.IsShortCutStored: Boolean;
begin
  Result := (FActionLink = nil) or not FActionLink.IsShortCutLinked;
end;

function TWUIActionItem.IsVisibleStored: Boolean;
begin
  Result := (FActionLink = nil) or not FActionLink.IsVisibleLinked;
end;

function TWUIActionItem.IsOnClickStored: Boolean;
begin
  Result := (FActionLink = nil) or not FActionLink.IsOnExecuteLinked;
end;

procedure TWUIActionItem.SetCaption(const Value: string);
begin
  if FCaption <> Value then
  begin
    FCaption := Value;
    Changed(False);
  end;
end;

procedure TWUIActionItem.SetChecked(const Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked := Value;
    Changed(False);
  end;
end;

procedure TWUIActionItem.SetEnabled(const Value: Boolean);
begin
  if FEnabled <> Value then
  begin
    FEnabled := Value;
    Changed(False);
  end;
end;

procedure TWUIActionItem.SetVisible(const Value: Boolean);
begin
  if FVisible <> Value then
  begin
    FVisible := Value;
    Changed(False);
  end;
end;

procedure TWUIActionItem.SetHint(const Value: string);
begin
  if FHint <> Value then
  begin
    FHint := Value;
    Changed(False);
  end;
end;

procedure TWUIActionItem.SetShortCut(const Value: TShortCut);
begin
  if FShortCut <> Value then
  begin
    FShortCut := Value;
    Changed(True);
  end;
end;

procedure TWUIActionItem.AutoCheck;
begin
end;

procedure TWUIActionItem.Click;
var
  Owner: TComponent;
begin
  if not FEnabled or IsSeparator then
    Exit;
  // Coche automatique. Avec une action liée, c'est elle qui décide (son AutoCheck,
  // ou son OnExecute) : sinon l'élément et l'action divergeraient
  if Action = nil then
    AutoCheck;
  Owner := OwnerComponent;
  if Assigned(FOnClick) and (Action <> nil) and
    (TMethod(FOnClick) <> TMethod(Action.OnExecute)) then
    FOnClick(Self)
  else if (FActionLink <> nil) and (Owner <> nil) and not (csDesigning in Owner.ComponentState) then
    FActionLink.Execute(Owner)
  else if Assigned(FOnClick) then
    FOnClick(Self);
end;

{ TWUIMenuEntry }

procedure TWUIMenuEntry.Assign(Source: TPersistent);
begin
  if Source is TWUIMenuEntry then
  begin
    FGlyph := TWUIMenuEntry(Source).FGlyph;
    FKind := TWUIMenuEntry(Source).FKind;
    FLevel := TWUIMenuEntry(Source).FLevel;
    FGroupIndex := TWUIMenuEntry(Source).FGroupIndex;
    FSplit := TWUIMenuEntry(Source).FSplit;
  end;
  inherited;
end;

procedure TWUIMenuEntry.SetSplit(const Value: Boolean);
begin
  if FSplit <> Value then
  begin
    FSplit := Value;
    Changed(True);   // autre élément natif : régénéré
  end;
end;

function TWUIMenuEntry.GetDisplayName: string;
begin
  if FKind = mkSeparator then
    Result := '-'
  else if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
  // indentation dans l'éditeur de collection, comme un arbre
  if (Collection <> nil) and (Index >= 0) then
    Result := StringOfChar(' ', 4 * Entries.EntryLevel(Index)) + Result;
end;

function TWUIMenuEntry.GetEntries: TWUIMenuEntries;
begin
  Result := TWUIMenuEntries(Collection);
end;

function TWUIMenuEntry.GetParentEntry: TWUIMenuEntry;
var
  P: Integer;
begin
  P := Entries.ParentIndex(Index);
  if P >= 0 then
    Result := Entries[P]
  else
    Result := nil;
end;

function TWUIMenuEntry.GetHasChildren: Boolean;
begin
  Result := Entries.EntryHasChildren(Index);
end;

function TWUIMenuEntry.IsSeparator: Boolean;
begin
  Result := FKind = mkSeparator;
end;

procedure TWUIMenuEntry.AutoCheck;
begin
  case FKind of
    mkCheck: Checked := not FChecked;
    mkRadio: Checked := True;
  end;
end;

// Structure (type, niveau, groupe) : régénération (Changed(True))

procedure TWUIMenuEntry.SetGlyph(const Value: string);
begin
  if FGlyph <> Value then
  begin
    FGlyph := Value;
    Changed(False);
    CheckBarTitle;
  end;
end;

// Au designer, titre de barre de menus (MenuBarItem natif, un texte seul) qui reçoit
// une icône, une coche, un bouton radio ou un séparateur : WinUI les ignore, on le dit
procedure TWUIMenuEntry.CheckBarTitle;
var
  Owner: TPersistent;
  What: TWUIBarTitleIgnoredSet;
begin
  if not Assigned(WUIOnBarTitleIgnored) or (Collection = nil) then
    Exit;
  Owner := TWUIMenuEntries(Collection).Owner;
  if not (Owner is TComponent) or not Supports(Owner, IWUIMenuBarOwner) or
    (TComponent(Owner).ComponentState * [csDesigning, csLoading, csDestroying] <> [csDesigning]) or
    (Entries.EntryLevel(Index) <> 0) then
    Exit;
  What := [];
  if FGlyph <> '' then
    Include(What, btGlyph);
  case FKind of
    mkCheck: Include(What, btCheck);
    mkRadio: Include(What, btRadio);
    mkSeparator: Include(What, btSeparator);
  end;
  if What <> [] then
    WUIOnBarTitleIgnored(Self, What);
end;

procedure TWUIMenuEntry.SetChecked(const Value: Boolean);
begin
  if FChecked <> Value then
  begin
    FChecked := Value;
    // bouton radio coché : les autres du groupe sont décochés
    if Value and (FKind = mkRadio) and (Collection <> nil) then
    begin
      var P := Entries.ParentIndex(Index);
      for var I in Entries.Children(P) do
        if (Entries[I] <> Self) and (Entries[I].Kind = mkRadio) and
          (Entries[I].GroupIndex = FGroupIndex) then
          Entries[I].Checked := False;
    end;
    Changed(False);
  end;
end;

procedure TWUIMenuEntry.SetKind(const Value: TWUIMenuEntryKind);
begin
  if FKind <> Value then
  begin
    FKind := Value;
    Changed(True);
    CheckBarTitle;
  end;
end;

procedure TWUIMenuEntry.SetLevel(const Value: Integer);
begin
  if FLevel <> Max(0, Value) then
  begin
    FLevel := Max(0, Value);
    Changed(True);
    CheckBarTitle;
  end;
end;

procedure TWUIMenuEntry.SetGroupIndex(const Value: Integer);
begin
  if FGroupIndex <> Value then
  begin
    FGroupIndex := Value;
    Changed(True);
  end;
end;

{ TWUIMenuEntries }

function TWUIMenuEntries.GetItem(Index: Integer): TWUIMenuEntry;
begin
  Result := TWUIMenuEntry(inherited GetItem(Index));
end;

function TWUIMenuEntries.Add: TWUIMenuEntry;
begin
  Result := TWUIMenuEntry(inherited Add);
end;

function TWUIMenuEntries.Add(const ACaption, AGlyph: string; ALevel: Integer;
  AKind: TWUIMenuEntryKind): TWUIMenuEntry;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Caption := ACaption;
    Result.Glyph := AGlyph;
    Result.Level := ALevel;
    Result.Kind := AKind;
  finally
    EndUpdate;
  end;
end;

function TWUIMenuEntries.AddSeparator(ALevel: Integer): TWUIMenuEntry;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Kind := mkSeparator;
    Result.Level := ALevel;
  finally
    EndUpdate;
  end;
end;

function TWUIMenuEntries.OwnerIntf: IWUIMenuEntriesOwner;
begin
  if not Supports(Owner, IWUIMenuEntriesOwner, Result) then
    Result := nil;
end;

procedure TWUIMenuEntries.Update(Item: TCollectionItem);
var
  O: IWUIMenuEntriesOwner;
begin
  inherited;
  // Structure modifiée pendant un clic de menu : le menu natif est en train de
  // se fermer, le régénérer maintenant dérègle la MenuBar. Reporté (EntryClicked).
  if (Item = nil) and (FInClick > 0) then
  begin
    FRebuildPending := True;
    Exit;
  end;
  O := OwnerIntf;
  if O <> nil then
    O.EntriesChanged(TWUIMenuEntry(Item));
end;

function TWUIMenuEntries.EntryLevel(Index: Integer): Integer;
var
  Prev: Integer;
begin
  Prev := -1;
  Result := 0;
  for var I := 0 to Index do
  begin
    Result := Min(Items[I].Level, Prev + 1);
    Prev := Result;
  end;
end;

function TWUIMenuEntries.ParentIndex(Index: Integer): Integer;
var
  L: Integer;
begin
  L := EntryLevel(Index);
  if L = 0 then
    Exit(-1);
  for var I := Index - 1 downto 0 do
    if EntryLevel(I) < L then
      Exit(I);
  Result := -1;
end;

function TWUIMenuEntries.EntryHasChildren(Index: Integer): Boolean;
begin
  Result := (Index + 1 < Count) and (EntryLevel(Index + 1) > EntryLevel(Index));
end;

function TWUIMenuEntries.Children(AParent: Integer): TArray<Integer>;
var
  L: Integer;
  Levels: TArray<Integer>;
  Prev: Integer;
begin
  // niveaux effectifs calculés une fois (O(n))
  SetLength(Levels, Count);
  Prev := -1;
  for var I := 0 to Count - 1 do
  begin
    Levels[I] := Min(Items[I].Level, Prev + 1);
    Prev := Levels[I];
  end;
  Result := nil;
  if AParent < 0 then
  begin
    for var I := 0 to Count - 1 do
      if Levels[I] = 0 then
        Result := Result + [I];
    Exit;
  end;
  L := Levels[AParent];
  for var I := AParent + 1 to Count - 1 do
  begin
    if Levels[I] <= L then
      Break;
    if Levels[I] = L + 1 then
      Result := Result + [I];
  end;
end;

function TWUIMenuEntries.HasVisibleRoots: Boolean;
begin
  for var I in Children(-1) do
    if Items[I].Visible then
      Exit(True);
  Result := False;
end;

// ------------------------------------------------------------ éléments natifs

function TWUIMenuEntries.ChildrenXaml(AParent: Integer): string;
begin
  Result := '';
  for var I in Children(AParent) do
    Result := Result + EntryXaml(I, False);
end;

function TWUIMenuEntries.EntryXaml(Index: Integer; Standalone: Boolean): string;
var
  E: TWUIMenuEntry;
  SB: TStringBuilder;
  Tag, Icon, HK: string;
begin
  E := Items[Index];
  SB := TStringBuilder.Create;
  try
    if E.Kind = mkSeparator then
    begin
      SB.Append('<MenuFlyoutSeparator');
      if Standalone then
        SB.Append(' ').Append(WUI_XMLNS);
      if not E.Visible then
        WUIAttr(SB, 'Visibility', 'Collapsed');
      SB.Append('/>');
      Exit(SB.ToString);
    end;
    if EntryHasChildren(Index) and E.Split then
      Tag := 'SplitMenuFlyoutItem'
    else if EntryHasChildren(Index) then
      Tag := 'MenuFlyoutSubItem'
    else
      case E.Kind of
        mkCheck: Tag := 'ToggleMenuFlyoutItem';
        mkRadio: Tag := 'RadioMenuFlyoutItem';
      else
        Tag := 'MenuFlyoutItem';
      end;
    SB.Append('<').Append(Tag);
    if Standalone then
      SB.Append(' ').Append(WUI_XMLNS);
    WUIAttr(SB, 'Text', StripHotkey(E.Caption));
    HK := GetHotkey(E.Caption);
    if HK <> '' then
      WUIAttr(SB, 'AccessKey', HK);
    if not E.Visible then
      WUIAttr(SB, 'Visibility', 'Collapsed');
    if not E.Enabled then
      WUIAttr(SB, 'IsEnabled', 'False');
    if E.Hint <> '' then
      WUIAttr(SB, 'ToolTipService.ToolTip', GetShortHint(E.Hint));
    if (Tag = 'ToggleMenuFlyoutItem') or (Tag = 'RadioMenuFlyoutItem') then
      if E.Checked then
        WUIAttr(SB, 'IsChecked', 'True');
    if Tag = 'RadioMenuFlyoutItem' then
      // groupe : même parent et même GroupIndex
      WUIAttr(SB, 'GroupName', Format('g%x_%d_%d', [NativeUInt(Self), ParentIndex(Index), E.GroupIndex]));
    SB.Append('>');
    Icon := WUIGlyphXaml(E.Glyph, 'FontIcon', 0, False);
    if Icon <> '' then
      SB.Append('<').Append(Tag).Append('.Icon>').Append(Icon).Append('</').Append(Tag).Append('.Icon>');
    if Tag = 'MenuFlyoutSubItem' then
      SB.Append(ChildrenXaml(Index))
    else
    begin
      SB.Append(WUIAcceleratorXaml(Tag, E.ShortCut));
      // bouton partagé : action principale (ci-dessus) et sous-menu
      if Tag = 'SplitMenuFlyoutItem' then
        SB.Append('<SplitMenuFlyoutItem.Items>').Append(ChildrenXaml(Index))
          .Append('</SplitMenuFlyoutItem.Items>');
    end;
    SB.Append('</').Append(Tag).Append('>');
    E.FShownGlyph := E.Glyph;
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function TWUIMenuEntries.BarItemXaml(Index: Integer): string;
var
  E: TWUIMenuEntry;
  SB: TStringBuilder;
  HK: string;
begin
  E := Items[Index];
  SB := TStringBuilder.Create;
  try
    SB.Append('<MenuBarItem ').Append(WUI_XMLNS);
    WUIAttr(SB, 'Title', StripHotkey(E.Caption));
    HK := GetHotkey(E.Caption);
    if HK <> '' then
      WUIAttr(SB, 'AccessKey', HK);
    if not E.Visible then
      WUIAttr(SB, 'Visibility', 'Collapsed');
    if not E.Enabled then
      WUIAttr(SB, 'IsEnabled', 'False');
    SB.Append('>').Append(ChildrenXaml(Index)).Append('</MenuBarItem>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

// Fonction séparée : chaque gestionnaire capture son propre élément
// Le témoin est créé ici (Self est vivant) et donné au gestionnaire : un clic
// après libération de la collection n'appelle pas EntryClicked (dont le
// FAlive serait lu dans un objet libéré)
function TWUIMenuEntries.ClickHandler(Entry: TWUIMenuEntry): RoutedEventHandler;
begin
  if FAlive = nil then
    FAlive := WUINewAlive;
  Result := TWUIRoutedHandler.Create(
    procedure
    begin
      EntryClicked(Entry);
    end, FAlive);
end;

destructor TWUIMenuEntries.Destroy;
begin
  if FAlive <> nil then
    FAlive.Kill;
  inherited;
end;

// OnClick peut libérer le menu (la collection), supprimer l'élément ou fermer la
// fenêtre (éléments natifs relâchés : EntriesAlive faux, collection toujours là)
procedure TWUIMenuEntries.EntryClicked(Entry: TWUIMenuEntry);
var
  ID: Integer;
  O: IWUIMenuEntriesOwner;
  A: IWUIAlive;
begin
  if FAlive = nil then
    FAlive := WUINewAlive;
  A := FAlive;
  ID := Entry.ID;
  TraceMenu(Entry.Caption + ' : CLICK');
  // Menu volant fermé avant l'action : WinUI ne le ferme qu'au retour de l'événement
  // Click ; une question ou une boîte (ContentDialog, boucle modale) ouverte par l'action
  // s'affichait sous le menu resté ouvert
  if (Owner is TWUICustomContextFlyout) and (TWUICustomContextFlyout(Owner).FFlyout <> nil) then
  try
    (TWUICustomContextFlyout(Owner).FFlyout as Primitives_IFlyoutBase).Hide;
  except
    // menu déjà relâché : rien à fermer
  end;
  Inc(FInClick);
  try
    Entry.Click;
    if A.IsAlive and (FindItemID(ID) = Entry) then
    begin
      O := OwnerIntf;
      if O <> nil then
        O.EntryClicked(Entry);
    end;
  finally
    if A.IsAlive then
      Dec(FInClick);
  end;
  if not A.IsAlive or not EntriesAlive(Self) then
    Exit;
  // coche / bouton radio : l'élément natif a déjà basculé, on recale
  UpdateAllPeers;
  if FRebuildPending then
  begin
    FRebuildPending := False;
    WUIRunLater(
      procedure
      var
        LO: IWUIMenuEntriesOwner;
      begin
        if EntriesAlive(Self) then
        begin
          LO := OwnerIntf;
          if LO <> nil then
            LO.EntriesChanged(nil);
        end;
      end, A);
  end;
end;

// Éléments natifs créés dans l'ordre des enfants : rattachement par position
procedure TWUIMenuEntries.BindChildren(AParent: Integer; const AItems: IInspectable);
var
  Vec: IVector_1__IMenuFlyoutItemBase;
  Kids: TArray<Integer>;
  El: IInspectable;
  E: TWUIMenuEntry;
  Item: IMenuFlyoutItem;
  Split: ISplitMenuFlyoutItem;
begin
  Vec := AItems as IVector_1__IMenuFlyoutItemBase;
  Kids := Children(AParent);
  for var K := 0 to High(Kids) do
  begin
    if Cardinal(K) >= Vec.Size then
      Break;
    E := Items[Kids[K]];
    El := Vec.GetAt(K);
    E.FPeer := El;
    if Supports(El, IMenuFlyoutItem, Item) then
    begin
      Item.add_Click(ClickHandler(E));
      if TraceMenusActive then
        WUITracePointeur(El, 'menu ' + E.Caption);
    end;
    if EntryHasChildren(Kids[K]) then
      if Supports(El, ISplitMenuFlyoutItem, Split) then
        BindChildren(Kids[K], Split.Items)   // bouton partagé : Click relié ci-dessus
      else
        BindChildren(Kids[K], (El as IMenuFlyoutSubItem).Items);
  end;
  if GLiveEntries = nil then
    GLiveEntries := TList<TWUIMenuEntries>.Create;
  if not GLiveEntries.Contains(Self) then
    GLiveEntries.Add(Self);
end;

procedure TWUIMenuEntries.FillFlyoutItems(const AItems: IInspectable; AParent: Integer);
var
  Vec: IVector_1__IMenuFlyoutItemBase;
begin
  Vec := AItems as IVector_1__IMenuFlyoutItemBase;
  Vec.Clear;
  for var I in Children(AParent) do
    Vec.Append(WUILoadXaml(EntryXaml(I, True)) as IMenuFlyoutItemBase);
  BindChildren(AParent, AItems);
end;

procedure TWUIMenuEntries.BindBarItem(Index: Integer; const ABarItem: IInspectable);
begin
  Items[Index].FPeer := ABarItem;
  BindChildren(Index, (ABarItem as IMenuBarItem).Items);
end;

procedure TWUIMenuEntries.UpdatePeer(Entry: TWUIMenuEntry);
var
  El, IconEl: IInspectable;
  Text: string;
  Item: IMenuFlyoutItem;
  Sub: IMenuFlyoutSubItem;
  Bar: IMenuBarItem;
  Toggle: IToggleMenuFlyoutItem;
  Radio: IRadioMenuFlyoutItem;
begin
  El := Entry.FPeer;
  if El = nil then
    Exit;
  if Entry.Visible then
    (El as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
  else
    (El as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
  if Entry.Kind = mkSeparator then
    Exit;
  (El as IControl).IsEnabled := Entry.Enabled;
  Text := StripHotkey(Entry.Caption);
  if Supports(El, IMenuBarItem, Bar) then
    Bar.Title := TWindowsString(Text)
  else if Supports(El, IMenuFlyoutSubItem, Sub) then
    Sub.Text := TWindowsString(Text)
  else if Supports(El, IMenuFlyoutItem, Item) then
    Item.Text := TWindowsString(Text);
  if Supports(El, IToggleMenuFlyoutItem, Toggle) then
    Toggle.IsChecked := Entry.Checked
  else if Supports(El, IRadioMenuFlyoutItem, Radio) then
    Radio.IsChecked := Entry.Checked;
  if Entry.Hint <> '' then
    TToolTipService.SetToolTip(El as IDependencyObject, WUIBoxString(GetShortHint(Entry.Hint)))
  else
    TToolTipService.SetToolTip(El as IDependencyObject, nil);
  // icône recréée seulement si le glyphe change
  if (Bar = nil) and (Entry.FShownGlyph <> Entry.Glyph) then
  begin
    Entry.FShownGlyph := Entry.Glyph;
    IconEl := nil;
    if WUIGlyphXaml(Entry.Glyph, 'FontIcon', 0, True) <> '' then
      IconEl := WUILoadXaml(WUIGlyphXaml(Entry.Glyph, 'FontIcon', 0, True));
    if Sub <> nil then
      Sub.Icon := IconEl as IIconElement
    else if Item <> nil then
      Item.Icon := IconEl as IIconElement;
  end;
end;

procedure TWUIMenuEntries.UpdateAllPeers;
begin
  for var I := 0 to Count - 1 do
    UpdatePeer(Items[I]);
end;

procedure TWUIMenuEntries.ReleasePeers;
begin
  for var I := 0 to Count - 1 do
    Items[I].FPeer := nil;
  if GLiveEntries <> nil then
    GLiveEntries.Remove(Self);
end;

procedure TWUIMenuEntries.UpdateActions;
begin
  for var I := 0 to Count - 1 do
    if Items[I].ActionLink <> nil then
      Items[I].ActionLink.Update;
end;

{ TWUICustomContextFlyout }

{ TWUICustomContextFlyout }

constructor TWUICustomContextFlyout.Create(AOwner: TComponent);
begin
  inherited;
  FTargets := TList<IInspectable>.Create;
  FTargetComponents := TList<TComponent>.Create;
  FTargetIsButton := TList<Boolean>.Create;
  FAlive := WUINewAlive;
end;

// Menu libéré pendant que des contrôles sont affichés : leur menu natif est retiré
// (ses gestionnaires désignent ce composant). Avant les destructeurs : le contenu
// (éléments) existe encore.
procedure TWUICustomContextFlyout.BeforeDestruction;
begin
  inherited;
  FAlive.Kill;
  for var I := 0 to FTargets.Count - 1 do
    try
      WUISetTargetFlyout(FTargets[I], nil, FTargetIsButton[I]);
    except
    end;
  FTargets.Clear;
  FTargetComponents.Clear;
  FTargetIsButton.Clear;
end;

destructor TWUICustomContextFlyout.Destroy;
begin
  FreeAndNil(FTargets);
  FreeAndNil(FTargetComponents);
  FreeAndNil(FTargetIsButton);
  FFlyout := nil;
  inherited;
end;

procedure TWUICustomContextFlyout.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FPopupComponent) then
    FPopupComponent := nil;
end;

procedure TWUICustomContextFlyout.ReleaseFlyout;
begin
  FFlyout := nil;
end;

// Pas de menu natif sans contenu (sinon un menu vide s'ouvrirait).
// Menu contextuel : ContextFlyout ; menu de bouton : Flyout du bouton.
procedure TWUICustomContextFlyout.ApplyTo(Index: Integer);
begin
  if HasContent then
    WUISetTargetFlyout(FTargets[Index], FFlyout, FTargetIsButton[Index])
  else
    WUISetTargetFlyout(FTargets[Index], nil, FTargetIsButton[Index]);
end;

procedure TWUICustomContextFlyout.ApplyToAll;
begin
  for var I := 0 to FTargets.Count - 1 do
    ApplyTo(I);
end;

procedure TWUICustomContextFlyout.Attach(AComponent: TComponent; const ATarget: IInspectable;
  AsButtonMenu: Boolean);
begin
  if ATarget = nil then
    Exit;
  EnsureFlyout;
  FTargets.Add(ATarget);
  FTargetComponents.Add(AComponent);
  FTargetIsButton.Add(AsButtonMenu);
  ApplyTo(FTargets.Count - 1);
end;

// Contrôle qui ne l'utilise plus (menu retiré, fenêtre fermée) : son ContextFlyout
// ou Flyout natif est vidé, sinon l'ancien menu s'ouvrirait encore
procedure TWUICustomContextFlyout.Detach(const ATarget: IInspectable);
var
  Idx: Integer;
begin
  Idx := FTargets.IndexOf(ATarget);
  if Idx >= 0 then
  begin
    try
      WUISetTargetFlyout(FTargets[Idx], nil, FTargetIsButton[Idx]);
    except
      // élément déjà détruit avec la fenêtre
    end;
    FTargets.Delete(Idx);
    FTargetComponents.Delete(Idx);
    FTargetIsButton.Delete(Idx);
  end;
  if FTargets.Count = 0 then
    ReleaseFlyout;
end;

procedure TWUICustomContextFlyout.FlyoutOpening;
var
  Target: IFrameworkElement;
begin
  // contrôle visé : celui dont l'élément WinUI ouvre le menu (PopupComponent ; un
  // ShowAt l'a déjà posé si le contrôle n'utilise pas le menu)
  TraceMenu('menu : ouverture');
  Target := (FFlyout as Primitives_IFlyoutBase).Target;
  for var I := 0 to FTargets.Count - 1 do
    if WUISameObject(FTargets[I], Target) then
      FPopupComponent := FTargetComponents[I];
  // actions à jour à l'ouverture (comme WM_INITMENUPOPUP en VCL), aussi pour un
  // menu de bouton (DropDownMenu), que la fiche ne met pas à jour
  UpdateActions;
  if Assigned(FOnPopup) then
    FOnPopup(Self);
end;

procedure TWUICustomContextFlyout.UpdateActions;
begin
end;

procedure WUISetTargetFlyout(const ATarget, AFlyout: IInspectable; AsButtonMenu: Boolean);
var
  Fly: Primitives_IFlyoutBase;
  Split: ISplitButton;
begin
  Fly := nil;
  if AFlyout <> nil then
    Fly := AFlyout as Primitives_IFlyoutBase;
  if not AsButtonMenu then
    (ATarget as IUIElement).put_ContextFlyout(Fly)
  else if Supports(ATarget, ISplitButton, Split) then
    Split.Flyout := Fly
  else
    (ATarget as IButton).Flyout := Fly;
end;

{ TWUIContextMenu }

constructor TWUIContextMenu.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUIMenuEntries.Create(Self, TWUIMenuEntry);
end;

destructor TWUIContextMenu.Destroy;
begin
  FItems.ReleasePeers;
  FreeAndNil(FItems);
  inherited;
end;

procedure TWUIContextMenu.SetItems(const Value: TWUIMenuEntries);
begin
  FItems.Assign(Value);
end;

procedure TWUIContextMenu.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent is TBasicAction) and (FItems <> nil) then
    for var I := 0 to FItems.Count - 1 do
      if FItems[I].Action = AComponent then
        FItems[I].Action := nil;
end;

function TWUIContextMenu.HasContent: Boolean;
begin
  Result := FItems.HasVisibleRoots;
end;

procedure TWUIContextMenu.EnsureFlyout;
begin
  if FFlyout <> nil then
    Exit;
  FFlyout := WUILoadXaml('<MenuFlyout ' + WUI_XMLNS + '/>');
  FItems.FillFlyoutItems((FFlyout as IMenuFlyout).Items);
  (FFlyout as Primitives_IFlyoutBase).add_Opening(TWUIEventHandler.Create(
    procedure
    begin
      FlyoutOpening;
    end, FAlive));
  // MenuFlyout natif neuf à chaque fermeture : une fois refermé (par le clic d'un
  // élément notamment), le même MenuFlyout rouvert ignorait le premier clic sur ses
  // éléments (appui jamais reçu, Click au 2e clic). Mesuré au pilote : 1 réussite sur
  // 8 en réutilisant le menu, 8 sur 8 en le recréant.
  (FFlyout as Primitives_IFlyoutBase).add_Closed(TWUIEventHandler.Create(
    procedure
    begin
      // menu fermé : seul lui est remplacé (pas un menu recréé ou rouvert entre-temps)
      var Ferme := FFlyout;
      WUIRunLater(
        procedure
        begin
          if (FFlyout = nil) or not WUISameObject(FFlyout, Ferme) or
            (FFlyout as Primitives_IFlyoutBase).IsOpen then
            Exit;
          TraceMenu('menu : recree');
          ReleaseFlyout;
          if FTargets.Count > 0 then
          begin
            EnsureFlyout;
            ApplyToAll;
          end;
        end, FAlive);
    end, FAlive));
  if TraceMenusActive then
  begin
    (FFlyout as Primitives_IFlyoutBase).add_Opened(TWUIEventHandler.Create(
      procedure
      begin
        TraceMenu('menu : ouvert');
      end, FAlive));
    (FFlyout as Primitives_IFlyoutBase).add_Closed(TWUIEventHandler.Create(
      procedure
      begin
        TraceMenu('menu : ferme');
      end, FAlive));
  end;
end;

procedure TWUIContextMenu.ReleaseFlyout;
begin
  FItems.ReleasePeers;
  inherited;
end;


procedure TWUIContextMenu.EntriesChanged(Item: TWUIMenuEntry);
begin
  if FFlyout = nil then
    Exit;
  if Item <> nil then
    FItems.UpdatePeer(Item)
  else
  begin
    // structure modifiée : éléments régénérés dans le même MenuFlyout
    FItems.FillFlyoutItems((FFlyout as IMenuFlyout).Items);
    ApplyToAll;
  end;
end;

procedure TWUIContextMenu.EntryClicked(Item: TWUIMenuEntry);
begin
  if Assigned(FOnItemClick) then
    FOnItemClick(Self, Item);
end;

procedure TWUIContextMenu.UpdateActions;
begin
  FItems.UpdateActions;
end;

initialization

finalization
  FreeAndNil(GLiveEntries);

end.
