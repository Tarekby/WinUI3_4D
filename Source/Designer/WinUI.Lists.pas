{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Listes : TWUIListView (ListView / GridView)         }
{            TWUITreeView (TreeView)                    }
{                                                       }
{*******************************************************}

unit WinUI.Lists;

{
  Les éléments (TWUIListItem, TWUITreeNode) sont des TCollectionItem : ils
  s'éditent dans l'inspecteur et s'enregistrent dans le DFM.

  À l'exécution, chaque élément est représenté côté WinUI par un PropertySet
  (Caption, Description, Glyph) affiché par un DataTemplate lié
  (liaison "Binding [Caption]") : le ListView / TreeView natif garde sa virtualisation,
  et toute modification d'un élément par code est répercutée par la liaison.
}

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Controls;

type
  // ---------------------------------------------------------------- ListView
  TWUIListView = class;

  TWUIListItem = class(TCollectionItem)
  private
    FCaption: string;
    FDescription: string;
    FIcon: string;
    FColor: TColor;
    FGroup: string;
    FData: Pointer;
    FBindKey: NativeInt;
    FPeer: IInspectable;
    procedure SetCaption(const Value: string);
    procedure SetDescription(const Value: string);
    procedure SetIcon(const Value: string);
    procedure SetColor(const Value: TColor);
    procedure SetGroup(const Value: string);
    function GetSelected: Boolean;
    procedure SetSelected(const Value: Boolean);
    function GetListView: TWUIListView;
    procedure UpdatePeer;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    property Data: Pointer read FData write FData;
    property ListView: TWUIListView read GetListView;
    /// Objet de données WinUI (PropertySet) de l'élément, nil hors exécution
    property Peer: IInspectable read FPeer;
    property Selected: Boolean read GetSelected write SetSelected;
    /// Clé interne utilisée par les LiveBindings
    property BindKey: NativeInt read FBindKey write FBindKey;
  published
    property Caption: string read FCaption write SetCaption;
    /// Seconde ligne, en plus petit
    property Description: string read FDescription write SetDescription;
    /// Nom de symbole WinUI (Mail, Document…) ou code de glyphe hexa
    property Icon: string read FIcon write SetIcon;
    /// Pastille de couleur à la place de l'icône (ou derrière elle) : nuancier,
    /// étiquette, statut ; clNone : aucune
    property Color: TColor read FColor write SetColor default clNone;
    /// Groupe (en-tête de section) : les éléments de même Group sont réunis sous un
    /// en-tête, groupes dans l'ordre de leur première apparition. Vide : pas de groupe
    property Group: string read FGroup write SetGroup;
  end;

  TWUIListItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUIListItem;
    function GetListView: TWUIListView;
  protected
    procedure Update(Item: TCollectionItem); override;
    procedure Notify(Item: TCollectionItem; Action: TCollectionNotification); override;
  public
    function Add: TWUIListItem; overload;
    function Add(const ACaption: string; const ADescription: string = '';
      const AIcon: string = ''): TWUIListItem; overload;
    function Insert(Index: Integer): TWUIListItem;
    property Items[Index: Integer]: TWUIListItem read GetItem; default;
  end;

  TWUIListViewStyle = (lvsList, lvsTiles);
  TWUIListItemEvent = procedure(Sender: TObject; Item: TWUIListItem) of object;

  /// Liste d'éléments (équivalent de TListView), rendue par un ListView ou un
  /// GridView WinUI
  TWUIListView = class(TWUIControl)
  private
    FItems: TWUIListItems;
    FItemIndex: Integer;
    FViewStyle: TWUIListViewStyle;
    FMultiSelect: Boolean;
    FCheckboxes: Boolean;
    FHeader: string;
    FOnChange: TNotifyEvent;
    FOnItemClick: TWUIListItemEvent;
    FLookup: TDictionary<Pointer, TWUIListItem>;
    FTplIcons: Boolean;   // le modèle affiché a une colonne d'icône
    FTplDescs: Boolean;   // … et une ligne de description
    FGroupSource: Data_ICollectionViewSource;  // source groupée (mode groupé) ou nil
    FOnGroupsChanged: TProc;  // vue des groupes remplacée (TWUISemanticZoom)
    // Synchronisation complète (SyncOrder) à la notification de fin de changement :
    // FSyncPending, ajout / suppression différés (BeginUpdate) ; FIncremental, déjà
    // reportés un à un dans la liste WinUI (rien à refaire)
    FSyncPending: Boolean;
    FIncremental: Boolean;
    function Vector: Winapi.CommonTypes.IVector_1__IInspectable;
    function HasIcons: Boolean;
    function HasDescriptions: Boolean;
    function ItemTemplateXaml(Icons, Descs, Standalone: Boolean): string;
    procedure EnsureTemplate(NeedIcons, NeedDescs: Boolean);
    procedure CreateItemPeer(Item: TWUIListItem);
    procedure ItemAdded(Item: TWUIListItem);
    procedure ItemRemoved(Item: TWUIListItem);
    procedure SyncOrder;
    function MoveSingle(const Vec: Winapi.CommonTypes.IVector_1__IInspectable): Boolean;
    procedure ApplySelectionMode;
    procedure GroupsChanged;
    procedure SetItemIndexLive(AIndex: Integer);
    procedure ApplyGroups(AExclude: TWUIListItem = nil);
    function GroupedOrder(AExclude: TWUIListItem = nil): TArray<TWUIListItem>;
    procedure SelectionChangedLive;
    function ItemFromPeer(const APeer: IInspectable): TWUIListItem;
    procedure SetItems(const Value: TWUIListItems);
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    function GetSelected: TWUIListItem;
    procedure SetSelected(const Value: TWUIListItem);
    function GetSelCount: Integer;
    procedure SetViewStyle(const Value: TWUIListViewStyle);
    procedure SetHeader(const Value: string);
    procedure SetMultiSelect(const Value: Boolean);
    procedure SetCheckboxes(const Value: Boolean);
    function SelectionModeName: string;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CanObserve(const ID: Integer): Boolean; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    procedure Clear;
    procedure SelectAll;
    procedure ClearSelection;
    procedure ScrollIntoView(Item: TWUIListItem);
    /// True si au moins un élément a un Group : liste affichée par groupes
    function IsGrouped: Boolean;
    /// Élément sélectionné (le premier si MultiSelect), nil si aucun
    property Selected: TWUIListItem read GetSelected write SetSelected;
    property SelCount: Integer read GetSelCount;
  published
    property Items: TWUIListItems read FItems write SetItems;
    property Checkboxes: Boolean read FCheckboxes write SetCheckboxes default False;
    property Header: string read FHeader write SetHeader;
    property ItemIndex: Integer read GetItemIndex write SetItemIndex default -1;
    property MultiSelect: Boolean read FMultiSelect write SetMultiSelect default False;
    property ViewStyle: TWUIListViewStyle read FViewStyle write SetViewStyle default lvsList;
    /// Sélection modifiée (par l'utilisateur ou par code)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnDblClick;
    /// Clic sur un élément
    property OnItemClick: TWUIListItemEvent read FOnItemClick write FOnItemClick;
    /// Touche enfoncée dans la liste (Suppr…) ; Key := 0 la consomme
    property OnKeyDown;
  end;

  // ---------------------------------------------------------------- SemanticZoom
  /// Zoom sémantique (SemanticZoom) : une TWUIListView groupée (vue détaillée,
  /// déposée dans le composant) et la grille de ses groupes (vue d'ensemble,
  /// générée). Un en-tête de groupe ou Ctrl+molette passe à la grille ; choisir un
  /// groupe revient à la liste, positionnée sur ce groupe.
  TWUISemanticZoom = class(TWUICustomContainer)
  private
    FIsZoomedInViewActive: Boolean;
    FCanChangeViews: Boolean;
    FIsZoomOutButtonEnabled: Boolean;
    FOnViewChangeCompleted: TNotifyEvent;
    FListView: TWUIListView;   // vue détaillée rattachée (exécution)
    function ZoomedInList: TWUIListView;
    function ZoomedOutName: string;
    procedure LinkZoomedOutView;
    function GetIsZoomedInViewActive: Boolean;
    procedure SetIsZoomedInViewActive(const Value: Boolean);
    procedure SetCanChangeViews(const Value: Boolean);
    procedure SetIsZoomOutButtonEnabled(const Value: Boolean);
    procedure CMControlListChange(var Message: TCMControlListChange); message CM_CONTROLLISTCHANGE;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable = nil); override;
    procedure DetachPeer; override;
    /// La vue détaillée remplit le composant : pas de mise en page Align / Anchors
    function ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean; override;
    /// Passe d'une vue à l'autre
    procedure ToggleActiveView;
  published
    /// Changement de vue permis (Ctrl+molette, pincement, en-tête de groupe)
    property CanChangeViews: Boolean read FCanChangeViews write SetCanChangeViews default True;
    /// Vue détaillée affichée (False : grille des groupes)
    property IsZoomedInViewActive: Boolean read GetIsZoomedInViewActive write SetIsZoomedInViewActive default True;
    /// Bouton de zoom arrière affiché au survol (coin inférieur droit)
    property IsZoomOutButtonEnabled: Boolean read FIsZoomOutButtonEnabled write SetIsZoomOutButtonEnabled default True;
    /// Changement de vue terminé (IsZoomedInViewActive donne la vue affichée)
    property OnViewChangeCompleted: TNotifyEvent read FOnViewChangeCompleted write FOnViewChangeCompleted;
  end;

  // ---------------------------------------------------------------- TreeView
  TWUITreeView = class;
  TWUITreeNodes = class;

  TWUITreeNode = class(TCollectionItem)
  private
    FCaption: string;
    FIcon: string;
    FExpanded: Boolean;
    FNodes: TWUITreeNodes;
    FData: Pointer;
    FPeer: ITreeViewNode;
    FContent: IInspectable;
    procedure SetCaption(const Value: string);
    procedure SetIcon(const Value: string);
    procedure SetExpanded(const Value: Boolean);
    procedure SetNodes(const Value: TWUITreeNodes);
    function GetParent: TWUITreeNode;
    function GetLevel: Integer;
    function GetTreeView: TWUITreeView;
    function GetSelected: Boolean;
    procedure SetSelected(const Value: Boolean);
    function GetHasChildren: Boolean;
    procedure UpdateContent;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    function AddChild(const ACaption: string; const AIcon: string = ''): TWUITreeNode;
    procedure Expand(Recurse: Boolean = False);
    procedure Collapse(Recurse: Boolean = False);
    property Data: Pointer read FData write FData;
    property HasChildren: Boolean read GetHasChildren;
    /// Profondeur : 0 pour un nœud racine
    property Level: Integer read GetLevel;
    /// Nœud parent (nil pour un nœud racine)
    property Parent: TWUITreeNode read GetParent;
    /// TreeViewNode WinUI, nil hors exécution
    property Peer: ITreeViewNode read FPeer;
    /// Nœud sélectionné ; avec ShowCheckBoxes : nœud coché
    property Selected: Boolean read GetSelected write SetSelected;
    property TreeView: TWUITreeView read GetTreeView;
  published
    property Caption: string read FCaption write SetCaption;
    property Expanded: Boolean read FExpanded write SetExpanded default False;
    /// Nom de symbole WinUI (Folder, Document…) ou code de glyphe hexa
    property Icon: string read FIcon write SetIcon;
    property Nodes: TWUITreeNodes read FNodes write SetNodes;
  end;

  TWUITreeNodes = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUITreeNode;
  protected
    procedure Update(Item: TCollectionItem); override;
    procedure Notify(Item: TCollectionItem; Action: TCollectionNotification); override;
  public
    function Add: TWUITreeNode; overload;
    function Add(const ACaption: string; const AIcon: string = ''): TWUITreeNode; overload;
    /// Vide la collection ; fenêtre ouverte, les nœuds natifs sont retirés d'un coup
    /// (un retrait par nœud coûte une réorganisation de l'arbre WinUI)
    procedure Clear; reintroduce;
    /// Nœud propriétaire (nil pour les nœuds racines)
    function ParentNode: TWUITreeNode;
    function TreeView: TWUITreeView;
    property Items[Index: Integer]: TWUITreeNode read GetItem; default;
  end;

  TWUITreeNodeEvent = procedure(Sender: TObject; Node: TWUITreeNode) of object;

  /// Arborescence (équivalent de TTreeView), rendue par un TreeView WinUI
  TWUITreeView = class(TWUIControl)
  private
    FItems: TWUITreeNodes;
    FShowCheckBoxes: Boolean;
    FOnChange: TWUITreeNodeEvent;
    FOnItemClick: TWUITreeNodeEvent;
    FOnExpanded: TWUITreeNodeEvent;
    FOnCollapsed: TWUITreeNodeEvent;
    FLookup: TDictionary<Pointer, TWUITreeNode>;
    FSelectedNode: TWUITreeNode;
    FHasIcons: Boolean;
    function ParentVector(Nodes: TWUITreeNodes): IVector_1__ITreeViewNode;
    procedure BuildNode(Node: TWUITreeNode; const AVector: IVector_1__ITreeViewNode);
    procedure ReleaseNode(Node: TWUITreeNode);
    procedure NodeAdded(Node: TWUITreeNode);
    procedure NodeRemoved(Node: TWUITreeNode);
    procedure SyncOrder(Nodes: TWUITreeNodes);
    function NodeFromPeer(const APeer: IInspectable): TWUITreeNode;
    procedure SetItems(const Value: TWUITreeNodes);
    procedure SetShowCheckBoxes(const Value: Boolean);
    function GetSelected: TWUITreeNode;
    procedure SetSelected(const Value: TWUITreeNode);
    function AnyIcon(Nodes: TWUITreeNodes): Boolean;
    function ItemTemplateXaml(Icons, Standalone: Boolean): string;
    procedure EnsureIcons;
    procedure ExpandAll(Nodes: TWUITreeNodes; AExpand: Boolean);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    procedure FullExpand;
    procedure FullCollapse;
    /// Nœud sélectionné, nil si aucun
    property Selected: TWUITreeNode read GetSelected write SetSelected;
  published
    property Items: TWUITreeNodes read FItems write SetItems;
    /// Cases à cocher devant les nœuds (sélection multiple WinUI)
    property ShowCheckBoxes: Boolean read FShowCheckBoxes write SetShowCheckBoxes default False;
    /// Sélection modifiée
    property OnChange: TWUITreeNodeEvent read FOnChange write FOnChange;
    property OnCollapsed: TWUITreeNodeEvent read FOnCollapsed write FOnCollapsed;
    property OnDblClick;
    property OnExpanded: TWUITreeNodeEvent read FOnExpanded write FOnExpanded;
    /// Clic (ou Entrée) sur un nœud
    property OnItemClick: TWUITreeNodeEvent read FOnItemClick write FOnItemClick;
  end;

/// Gestionnaire DoubleTapped appelant AProc (rien si AAlive est mort)
function WUIDoubleTappedHandler(const AProc: TProc; const AAlive: IWUIAlive = nil): Input_DoubleTappedEventHandler;

implementation

uses
  System.Math,
  System.Win.WinRT,
  System.Win.ComObj,
  Winapi.Foundation.Collections,
  WinUI.Interop,
  WinUI.Xaml.Lang;

const
  // textes de l'aperçu de conception (EN/FR/DE/JA)
  sSemanticZoomEmpty: TXamlText = (
    EN: 'Drop a grouped TWUIListView (Items[].Group)';
    FR: 'Déposer une TWUIListView groupée (Items[].Group)';
    DE: 'Eine gruppierte TWUIListView ablegen (Items[].Group)';
    JA: 'グループ化された TWUIListView をドロップ (Items[].Group)');

{ Utilitaires }

function GlyphText(const AIcon: string): string;
var
  G: Integer;
begin
  G := WUIIconGlyph(AIcon);
  if G = 0 then
    Result := ''
  else
    Result := Char(G);
end;

type
  TWUIItemClickHandler = class(TWUIProcHandler<IInspectable>, ItemClickEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: IItemClickEventArgs); safecall;
  end;

  TWUIDoubleTappedHandler = class(TWUIProcHandler, Input_DoubleTappedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Input_IDoubleTappedRoutedEventArgs); safecall;
  end;

  TWUITreeInvokedHandler = class(TWUIProcHandler<IInspectable>,
    TypedEventHandler_2__ITreeView__ITreeViewItemInvokedEventArgs)
  public
    procedure Invoke(sender: ITreeView; args: ITreeViewItemInvokedEventArgs); safecall;
  end;

  TWUITreeExpandingHandler = class(TWUIProcHandler<IInspectable>,
    TypedEventHandler_2__ITreeView__ITreeViewExpandingEventArgs)
  public
    procedure Invoke(sender: ITreeView; args: ITreeViewExpandingEventArgs); safecall;
  end;

  TWUITreeCollapsedHandler = class(TWUIProcHandler<IInspectable>,
    TypedEventHandler_2__ITreeView__ITreeViewCollapsedEventArgs)
  public
    procedure Invoke(sender: ITreeView; args: ITreeViewCollapsedEventArgs); safecall;
  end;

  TWUITreeSelectionHandler = class(TWUIProcHandler,
    TypedEventHandler_2__ITreeView__ITreeViewSelectionChangedEventArgs)
  public
    procedure Invoke(sender: ITreeView; args: ITreeViewSelectionChangedEventArgs); safecall;
  end;

procedure TWUIItemClickHandler.Invoke(sender: IInspectable; e: IItemClickEventArgs);
begin
  Fire(e.ClickedItem);
end;

function WUIDoubleTappedHandler(const AProc: TProc; const AAlive: IWUIAlive): Input_DoubleTappedEventHandler;
begin
  Result := TWUIDoubleTappedHandler.Create(AProc, AAlive);
end;

procedure TWUIDoubleTappedHandler.Invoke(sender: IInspectable; e: Input_IDoubleTappedRoutedEventArgs);
begin
  Fire;
end;

procedure TWUITreeInvokedHandler.Invoke(sender: ITreeView; args: ITreeViewItemInvokedEventArgs);
begin
  Fire(args.InvokedItem);
end;

procedure TWUITreeExpandingHandler.Invoke(sender: ITreeView; args: ITreeViewExpandingEventArgs);
begin
  Fire(args.Node);
end;

procedure TWUITreeCollapsedHandler.Invoke(sender: ITreeView; args: ITreeViewCollapsedEventArgs);
begin
  Fire(args.Node);
end;

procedure TWUITreeSelectionHandler.Invoke(sender: ITreeView; args: ITreeViewSelectionChangedEventArgs);
begin
  Fire;
end;

{ TWUIListItem }

procedure TWUIListItem.Assign(Source: TPersistent);
begin
  if Source is TWUIListItem then
  begin
    FCaption := TWUIListItem(Source).Caption;
    FDescription := TWUIListItem(Source).Description;
    FIcon := TWUIListItem(Source).Icon;
    FColor := TWUIListItem(Source).Color;
    FGroup := TWUIListItem(Source).Group;
    FData := TWUIListItem(Source).Data;
    UpdatePeer;
    if FPeer <> nil then
    begin
      ListView.GroupsChanged;
      ListView.EnsureTemplate((FIcon <> '') or (FColor <> clNone), FDescription <> '');
    end;
    Changed(False);
  end
  else
    inherited;
end;

function TWUIListItem.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

function TWUIListItem.GetListView: TWUIListView;
begin
  Result := TWUIListItems(Collection).GetListView;
end;

procedure TWUIListItem.UpdatePeer;
begin
  if FPeer = nil then
    Exit;
  WUIPropSet(FPeer, 'Caption', FCaption);
  WUIPropSet(FPeer, 'Description', FDescription);
  WUIPropSet(FPeer, 'Glyph', GlyphText(FIcon));
  if FColor <> clNone then
    WUIPropSetObj(FPeer, 'Swatch', WUISolidBrush(FColor));
end;

constructor TWUIListItem.Create(Collection: TCollection);
begin
  FColor := clNone;
  inherited;
end;

procedure TWUIListItem.SetColor(const Value: TColor);
begin
  FColor := Value;
  if FPeer <> nil then
  begin
    if Value = clNone then
      WUIPropSetObj(FPeer, 'Swatch', nil)
    else
    begin
      WUIPropSetObj(FPeer, 'Swatch', WUISolidBrush(Value));
      ListView.EnsureTemplate(True, False);
    end;
  end;
  Changed(False);
end;

procedure TWUIListItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  if FPeer <> nil then
    WUIPropSet(FPeer, 'Caption', Value);
  Changed(False);
end;

procedure TWUIListItem.SetDescription(const Value: string);
begin
  FDescription := Value;
  if FPeer <> nil then
  begin
    WUIPropSet(FPeer, 'Description', Value);
    if Value <> '' then
      ListView.EnsureTemplate(False, True);
  end;
  Changed(False);
end;

procedure TWUIListItem.SetIcon(const Value: string);
begin
  FIcon := Value;
  if FPeer <> nil then
  begin
    WUIPropSet(FPeer, 'Glyph', GlyphText(Value));
    if Value <> '' then
      ListView.EnsureTemplate(True, False);
  end;
  Changed(False);
end;

procedure TWUIListItem.SetGroup(const Value: string);
begin
  if FGroup = Value then
    Exit;
  FGroup := Value;
  if (FPeer <> nil) and (ListView <> nil) then
    ListView.GroupsChanged;
  Changed(False);
end;

function TWUIListItem.GetSelected: Boolean;
var
  LV: TWUIListView;
  Idx: Cardinal;
begin
  LV := ListView;
  if (LV <> nil) and LV.IsLive and (FPeer <> nil) then
    Result := (LV.Peer as IListViewBase).SelectedItems.IndexOf(FPeer, Idx)
  else
    Result := (LV <> nil) and (LV.FItemIndex = Index);
end;

procedure TWUIListItem.SetSelected(const Value: Boolean);
var
  LV: TWUIListView;
begin
  LV := ListView;
  if LV = nil then
    Exit;
  if not (LV.IsLive and (FPeer <> nil)) or not (LV.FMultiSelect or LV.FCheckboxes) then
  begin
    if Value then
      LV.ItemIndex := Index
    else if LV.ItemIndex = Index then
      LV.ItemIndex := -1;
    Exit;
  end;
  LV.CodeChange(
    procedure
    var
      Idx: Cardinal;
    begin
      var Sel := (LV.Peer as IListViewBase).SelectedItems;
      if Sel.IndexOf(FPeer, Idx) then
      begin
        if not Value then
          Sel.RemoveAt(Idx);
      end
      else if Value then
        Sel.Append(FPeer);
    end);
end;

{ TWUIListItems }

function TWUIListItems.Add: TWUIListItem;
begin
  Result := TWUIListItem(inherited Add);
end;

// Sans BeginUpdate : l'élément est ajouté seul à la liste WinUI, puis ses valeurs
// posées (une liste ouverte n'est pas resynchronisée en entier à chaque ajout)
function TWUIListItems.Add(const ACaption, ADescription, AIcon: string): TWUIListItem;
begin
  Result := Add;
  Result.Caption := ACaption;
  Result.Description := ADescription;
  Result.Icon := AIcon;
end;

function TWUIListItems.Insert(Index: Integer): TWUIListItem;
begin
  Result := TWUIListItem(inherited Insert(Index));
end;

function TWUIListItems.GetItem(Index: Integer): TWUIListItem;
begin
  Result := TWUIListItem(inherited Items[Index]);
end;

function TWUIListItems.GetListView: TWUIListView;
begin
  Result := TWUIListView(Owner);
end;

procedure TWUIListItems.Notify(Item: TCollectionItem; Action: TCollectionNotification);
begin
  inherited;
  case Action of
    cnAdded:
      GetListView.ItemAdded(TWUIListItem(Item));
    cnExtracting, cnDeleting:
      GetListView.ItemRemoved(TWUIListItem(Item));
  end;
end;

// Item = nil : fin de BeginUpdate/EndUpdate, élément ajouté, supprimé ou déplacé.
// Un ajout ou une suppression déjà reportés (FIncremental) ne demandent rien de plus.
procedure TWUIListItems.Update(Item: TCollectionItem);
var
  LV: TWUIListView;
begin
  inherited;
  LV := GetListView;
  if Item = nil then
  begin
    if LV.FSyncPending or not LV.FIncremental then
      LV.SyncOrder;
    LV.FSyncPending := False;
    LV.FIncremental := False;
  end;
  if not LV.IsLive then
    LV.Invalidate;
end;

{ TWUIListView }

constructor TWUIListView.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUIListItems.Create(Self, TWUIListItem);
  FLookup := TDictionary<Pointer, TWUIListItem>.Create;
  FItemIndex := -1;
  SetBounds(0, 0, 260, 220);
end;

destructor TWUIListView.Destroy;
begin
  FreeAndNil(FItems);
  FreeAndNil(FLookup);
  inherited;
end;

function TWUIListView.XamlTag: string;
begin
  if FViewStyle = lvsTiles then
    Result := 'GridView'
  else
    Result := 'ListView';
end;

function TWUIListView.SelectionModeName: string;
begin
  if FCheckboxes then
    Result := 'Multiple'
  else if FMultiSelect then
    Result := 'Extended'
  else
    Result := 'Single';
end;

function TWUIListView.HasIcons: Boolean;
begin
  for var I := 0 to FItems.Count - 1 do
    if (FItems[I].Icon <> '') or (FItems[I].Color <> clNone) then
      Exit(True);
  Result := False;
end;

function TWUIListView.HasDescriptions: Boolean;
begin
  for var I := 0 to FItems.Count - 1 do
    if FItems[I].Description <> '' then
      Exit(True);
  Result := False;
end;

procedure TWUIListView.WriteXamlAttributes(SB: TStringBuilder);
begin
  Attr(SB, 'SelectionMode', SelectionModeName);
  // source groupée (CollectionViewSource) : sans cela, le premier élément serait
  // sélectionné d'office (élément courant de la vue)
  AttrBool(SB, 'IsSynchronizedWithCurrentItem', False);
  AttrBool(SB, 'IsItemClickEnabled', Assigned(FOnItemClick));
  if FHeader <> '' then
    Attr(SB, 'Header', FHeader);
  if FViewStyle = lvsList then
  begin
    Attr(SB, 'BorderThickness', '1');
    Attr(SB, 'BorderBrush', '{ThemeResource ControlStrokeColorDefaultBrush}');
    Attr(SB, 'CornerRadius', '4');
  end;
end;

// Modèle d'élément lié au PropertySet de chaque élément : colonne d'icône et
// ligne de description seulement si des éléments en ont (Standalone : avec
// les espaces de noms, pour XamlReader)
function TWUIListView.ItemTemplateXaml(Icons, Descs, Standalone: Boolean): string;
const
  CaptionTB = '<TextBlock Text="{Binding [Caption]}" TextTrimming="CharacterEllipsis"';
  DescTB = '<TextBlock Text="{Binding [Description]}" TextTrimming="CharacterEllipsis" TextWrapping="NoWrap"' +
    ' Style="{ThemeResource CaptionTextBlockStyle}" Foreground="{ThemeResource TextFillColorSecondaryBrush}"';
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
  if Standalone then
    SB.Append('<DataTemplate ').Append(WUI_XMLNS).Append('>')
  else
    SB.Append('<DataTemplate>');
  if FViewStyle = lvsTiles then
  begin
    SB.Append('<StackPanel Width="120" Padding="8,12" Spacing="6"' +
      ' AutomationProperties.Name="{Binding [Caption]}">');
    // pastille (Color) sous l'icône : fond nul, rien n'est dessiné
    if Icons then
      SB.Append('<Grid HorizontalAlignment="Center"><Border Width="72" Height="40" CornerRadius="6"' +
        ' Background="{Binding [Swatch]}"/><FontIcon Glyph="{Binding [Glyph]}" FontSize="32"/></Grid>');
    SB.Append(CaptionTB).Append(' HorizontalAlignment="Center" TextAlignment="Center"/>');
    if Descs then
      SB.Append(DescTB).Append(' HorizontalAlignment="Center" TextAlignment="Center"/>');
    SB.Append('</StackPanel>');
  end
  else
  begin
    SB.Append('<StackPanel Orientation="Horizontal" Spacing="12" Padding="0,6"' +
      ' AutomationProperties.Name="{Binding [Caption]}">');
    if Icons then
      SB.Append('<Grid VerticalAlignment="Center"><Border Width="20" Height="20" CornerRadius="10"' +
        ' Background="{Binding [Swatch]}"/><FontIcon Glyph="{Binding [Glyph]}" FontSize="16"/></Grid>');
    SB.Append('<StackPanel VerticalAlignment="Center">');
    SB.Append(CaptionTB).Append('/>');
    if Descs then
      SB.Append(DescTB).Append('/>');
    SB.Append('</StackPanel></StackPanel>');
  end;
  SB.Append('</DataTemplate>');
  Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

procedure TWUIListView.WriteXamlContent(SB: TStringBuilder);
begin
  FTplIcons := HasIcons;
  FTplDescs := HasDescriptions;
  if FHeader <> '' then
    SB.Append('<').Append(XamlTag).Append('.HeaderTemplate><DataTemplate>' +
      '<TextBlock Text="{Binding}" Margin="12,8,12,4" Style="{ThemeResource BodyStrongTextBlockStyle}"/>' +
      '</DataTemplate></').Append(XamlTag).Append('.HeaderTemplate>');
  SB.Append('<').Append(XamlTag).Append('.ItemTemplate>')
    .Append(ItemTemplateXaml(FTplIcons, FTplDescs, False))
    .Append('</').Append(XamlTag).Append('.ItemTemplate>');
  // en-têtes de groupe (mode groupé, voir ApplyGroups) : sans effet sinon
  SB.Append('<').Append(XamlTag).Append('.GroupStyle><GroupStyle><GroupStyle.HeaderTemplate><DataTemplate>' +
    '<TextBlock Text="{Binding [Key]}" AutomationProperties.Name="{Binding [Key]}"' +
    ' Style="{ThemeResource SubtitleTextBlockStyle}"/>' +
    '</DataTemplate></GroupStyle.HeaderTemplate></GroupStyle></').Append(XamlTag).Append('.GroupStyle>');
end;


// Une icône ou une description apparaît alors que le modèle affiché n'en
// prévoit pas (liste remplie après l'ouverture de la fenêtre, LiveBindings…) :
// nouveau modèle natif. Le modèle ne fait que s'enrichir.
procedure TWUIListView.EnsureTemplate(NeedIcons, NeedDescs: Boolean);
begin
  if not IsLive or (FItems.UpdateCount > 0) then
    Exit;
  NeedIcons := NeedIcons and not FTplIcons;
  NeedDescs := NeedDescs and not FTplDescs;
  if not (NeedIcons or NeedDescs) then
    Exit;
  FTplIcons := FTplIcons or NeedIcons;
  FTplDescs := FTplDescs or NeedDescs;
  (Peer as IItemsControl).ItemTemplate :=
    WUILoadXaml(ItemTemplateXaml(FTplIcons, FTplDescs, True)) as IDataTemplate;
end;

function TWUIListView.Vector: Winapi.CommonTypes.IVector_1__IInspectable;
begin
  Result := (Peer as IItemsControl).Items as Winapi.CommonTypes.IVector_1__IInspectable;
end;

procedure TWUIListView.CreateItemPeer(Item: TWUIListItem);
begin
  if Item.FPeer = nil then
  begin
    Item.FPeer := WUINewPropertySet;
    Item.UpdatePeer;
  end;
  FLookup.AddOrSetValue(WUIIdentityOf(Item.FPeer), Item);
end;

function TWUIListView.ItemFromPeer(const APeer: IInspectable): TWUIListItem;
begin
  if not FLookup.TryGetValue(WUIIdentityOf(APeer), Result) then
    Result := nil;
end;

procedure TWUIListView.PeerCreated;
var
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
begin
  FGroupSource := nil;
  Vec := Vector;
  CodeChange(
    procedure
    begin
      if IsGrouped then
        ApplyGroups
      else
        for var I := 0 to FItems.Count - 1 do
        begin
          CreateItemPeer(FItems[I]);
          Vec.Append(FItems[I].FPeer);
        end;
      if (FItemIndex >= 0) and (FItemIndex < FItems.Count) then
        SetItemIndexLive(FItemIndex);
    end);

  (Peer as Primitives_ISelector).add_SelectionChanged(TWUISelectionChangedHandler.Create(
    procedure
    begin
      SelectionChangedLive;
    end, Alive));
  (Peer as IListViewBase).add_ItemClick(TWUIItemClickHandler.Create(
    procedure(AItem: IInspectable)
    begin
      var Item := ItemFromPeer(AItem);
      if (Item <> nil) and Assigned(FOnItemClick) then
        FOnItemClick(Self, Item);
    end, Alive));
  (Peer as IUIElement).add_DoubleTapped(TWUIDoubleTappedHandler.Create(
    procedure
    begin
      DblClick;
    end, Alive));
end;

procedure TWUIListView.SelectionChangedLive;
begin
  FItemIndex := GetItemIndex;
  if not IsUserChange then
    Exit;
  // sélection par l'utilisateur : LiveBindings (positionnement, valeur).
  // Comme TComboBox.Change en VCL : passer d'abord la source en modification,
  // sinon ListSelectionChanged rétablit l'ancienne valeur (lien de saisie)
  if Observers.IsObserving(TObserverMapping.EditLinkID) then
    TLinkObservers.EditLinkEdit(Observers);
  TLinkObservers.ListSelectionChanged(Observers);
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUIListView.SavePeerState;
begin
  FItemIndex := GetItemIndex;
end;

procedure TWUIListView.DetachPeer;
begin
  inherited;
  // les PropertySet sont conservés : réutilisés si la fiche est réaffichée
end;

procedure TWUIListView.ItemAdded(Item: TWUIListItem);
begin
  if not IsLive then
    Exit;
  // pendant BeginUpdate/EndUpdate, la liste WinUI n'est mise à jour qu'à la fin
  if FItems.UpdateCount > 0 then
  begin
    FSyncPending := True;
    Exit;
  end;
  FIncremental := True;
  if (FGroupSource <> nil) or (Item.Group <> '') then
  begin
    CreateItemPeer(Item);
    ApplyGroups;
    EnsureTemplate(Item.Icon <> '', Item.Description <> '');
    Exit;
  end;
  CodeChange(
    procedure
    begin
      CreateItemPeer(Item);

      var Vec := Vector;
      if Cardinal(Item.Index) >= Vec.Size then
        Vec.Append(Item.FPeer)
      else
        Vec.InsertAt(Item.Index, Item.FPeer);
    end);
  EnsureTemplate(Item.Icon <> '', Item.Description <> '');
end;

procedure TWUIListView.ItemRemoved(Item: TWUIListItem);
begin
  if Item.FPeer = nil then
    Exit;
  if FLookup <> nil then
    FLookup.Remove(WUIIdentityOf(Item.FPeer));
  // pendant BeginUpdate/EndUpdate, l'objet reste affiché : il pourra être
  // réutilisé par un nouvel élément à la même position (voir SyncOrder)
  if IsLive and (FItems.UpdateCount > 0) then
    FSyncPending := True
  else if IsLive and not (csDestroying in ComponentState) then
    FIncremental := True;
  if IsLive and not (csDestroying in ComponentState) and (FItems.UpdateCount = 0) and
    (FGroupSource <> nil) then
    ApplyGroups(Item)
  else if IsLive and not (csDestroying in ComponentState) and (FItems.UpdateCount = 0) then
  begin
    CodeChange(
      procedure
      var
        Idx: Cardinal;
      begin
        var Vec := Vector;
        if Vec.IndexOf(Item.FPeer, Idx) then
          Vec.RemoveAt(Idx);
      end);
  end;
  Item.FPeer := nil;
end;

// Fin de BeginUpdate/EndUpdate, ou déplacement d'élément : aligne la liste
// WinUI sur Items. Les objets déjà affichés sont réutilisés position par
// position (seules leurs valeurs changent) : un rechargement complet, comme
// celui des LiveBindings après Post, ne provoque ni animation de suppression /
// d'ajout ni clignotement, et la sélection est conservée.
procedure TWUIListView.SyncOrder;
var
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
begin
  if not IsLive then
    Exit;
  if (FGroupSource <> nil) or IsGrouped then
  begin
    ApplyGroups;
    FItemIndex := GetItemIndex;
    EnsureTemplate(HasIcons, HasDescriptions);
    Exit;
  end;
  Vec := Vector;
  if MoveSingle(Vec) then
  begin
    EnsureTemplate(HasIcons, HasDescriptions);
    Exit;
  end;
  CodeChange(
    procedure
    var
      Item: TWUIListItem;
      Old: IInspectable;
    begin
      for var I := 0 to FItems.Count - 1 do
      begin
        Item := FItems[I];

        if (Item.FPeer = nil) and (Cardinal(I) < Vec.Size) then
        begin
          Old := Vec.GetAt(I);
          if not FLookup.ContainsKey(WUIIdentityOf(Old)) then
          begin
            // objet orphelin (élément supprimé) : repris par le nouvel élément
            Item.FPeer := Old;
            Item.UpdatePeer;
          end;
        end;
        CreateItemPeer(Item);
        if Cardinal(I) >= Vec.Size then
          Vec.Append(Item.FPeer)
        else if WUIIdentityOf(Vec.GetAt(I)) <> WUIIdentityOf(Item.FPeer) then
          Vec.SetAt(I, Item.FPeer);
      end;
      while Vec.Size > Cardinal(FItems.Count) do
        Vec.RemoveAt(Vec.Size - 1);
      FItemIndex := (Peer as Primitives_ISelector).SelectedIndex;
    end);
  EnsureTemplate(HasIcons, HasDescriptions);
end;

// Un seul élément déplacé (Item.Index := …, Items.Insert) : retiré puis réinséré
// dans la liste WinUI, au lieu de remplacer tous les éléments entre les deux places ;
// la sélection est gardée. False : autre changement (SyncOrder complet).
function TWUIListView.MoveSingle(const Vec: Winapi.CommonTypes.IVector_1__IInspectable): Boolean;
var
  Shown: TArray<Pointer>;
  A, B, N: Integer;
begin
  Result := False;
  N := FItems.Count;
  if Vec.Size <> Cardinal(N) then
    Exit;
  SetLength(Shown, N);
  for var I := 0 to N - 1 do
  begin
    if FItems[I].FPeer = nil then
      Exit;
    Shown[I] := WUIIdentityOf(Vec.GetAt(I));
  end;
  A := 0;
  while (A < N) and (Shown[A] = WUIIdentityOf(FItems[A].FPeer)) do
    Inc(A);
  if A = N then
    Exit(True);   // déjà dans l'ordre
  B := N - 1;
  while Shown[B] = WUIIdentityOf(FItems[B].FPeer) do
    Dec(B);
  // élément passé de B à A (les autres reculent d'une place), ou de A à B
  var Back := Shown[B] = WUIIdentityOf(FItems[A].FPeer);
  var Fwd := Shown[A] = WUIIdentityOf(FItems[B].FPeer);
  for var I := A to B - 1 do
  begin
    if Back and (Shown[I] <> WUIIdentityOf(FItems[I + 1].FPeer)) then
      Back := False;
    if Fwd and (Shown[I + 1] <> WUIIdentityOf(FItems[I].FPeer)) then
      Fwd := False;
  end;
  if not (Back or Fwd) then
    Exit;
  CodeChange(
    procedure
    begin
      var Sel := (Peer as Primitives_ISelector).SelectedItem;
      if Back then
      begin
        Vec.RemoveAt(B);
        Vec.InsertAt(A, FItems[A].FPeer);
      end
      else
      begin
        Vec.RemoveAt(A);
        Vec.InsertAt(B, FItems[B].FPeer);
      end;
      if (Sel <> nil) and ((Peer as Primitives_ISelector).SelectedItem = nil) then
        (Peer as Primitives_ISelector).SelectedItem := Sel;
      FItemIndex := (Peer as Primitives_ISelector).SelectedIndex;
    end);
  Result := True;
end;

function TWUIListView.IsGrouped: Boolean;
begin
  for var I := 0 to FItems.Count - 1 do
    if FItems[I].Group <> '' then
      Exit(True);
  Result := False;
end;

// Ordre d'affichage en mode groupé : groupes dans l'ordre de leur première
// apparition, éléments dans l'ordre de Items à l'intérieur de chaque groupe
function TWUIListView.GroupedOrder(AExclude: TWUIListItem): TArray<TWUIListItem>;
var
  Keys: TList<string>;
  Members: TObjectDictionary<string, TList<TWUIListItem>>;
  List: TList<TWUIListItem>;
  N: Integer;
begin
  Keys := TList<string>.Create;
  Members := TObjectDictionary<string, TList<TWUIListItem>>.Create([doOwnsValues]);
  try
    N := 0;
    for var I := 0 to FItems.Count - 1 do
      if FItems[I] <> AExclude then
      begin
        if not Members.TryGetValue(FItems[I].Group, List) then
        begin
          List := TList<TWUIListItem>.Create;
          Members.Add(FItems[I].Group, List);
          Keys.Add(FItems[I].Group);
        end;
        List.Add(FItems[I]);
        Inc(N);
      end;
    SetLength(Result, N);
    N := 0;
    for var K in Keys do
      for var Item in Members[K] do
      begin
        Result[N] := Item;
        Inc(N);
      end;
  finally
    Members.Free;
    Keys.Free;
  end;
end;

procedure TWUIListView.GroupsChanged;
begin
  if IsLive and (FItems.UpdateCount = 0) then
    ApplyGroups;
end;

// Mode groupé natif : la liste affiche un CollectionViewSource groupé (ItemsSource)
// au lieu de sa collection Items. Chaque groupe est un PropertySet {Key, Items},
// Items étant une collection Delphi (une ItemCollection XAML refuse un objet qui
// en contient une autre). Reconstruit à chaque changement de structure ; les
// PropertySet des éléments sont conservés, la sélection aussi.
procedure TWUIListView.ApplyGroups(AExclude: TWUIListItem);
begin
  if not IsLive then
    Exit;
  CodeChange(
    procedure
    var
      Groups, Members: TWUIObjectVector;
      Group: IInspectable;
      Key: string;
      First: Boolean;
      Sel: IInspectable;
    begin
      Sel := (Peer as Primitives_ISelector).SelectedItem;
      if IsGrouped then
      begin
        Groups := TWUIObjectVector.Create;
        Members := nil;
        First := True;
        for var Item in GroupedOrder(AExclude) do
        begin
          CreateItemPeer(Item);
          if First or (Item.Group <> Key) then
          begin
            First := False;
            Key := Item.Group;
            Group := WUINewPropertySet;
            WUIPropSet(Group, 'Key', Key);
            Members := TWUIObjectVector.Create;
            (Group as IMap_2__HSTRING__IInspectable).Insert(TWindowsString('Items'), Members);
            Groups.Append(Group);
          end;
          Members.Append(Item.FPeer);
        end;
        if FGroupSource = nil then
        begin
          // Items et ItemsSource sont exclusifs
          Vector.Clear;
          FGroupSource := TData_CollectionViewSource.Create;
          FGroupSource.IsSourceGrouped := True;
          FGroupSource.ItemsPath := TPropertyPath.CreateInstance(TWindowsString('[Items]'));
        end;
        // changer Source crée une nouvelle vue : la liste doit la reprendre,
        // sinon elle continue d'afficher l'ancienne
        FGroupSource.Source := Groups;
        (Peer as IItemsControl).ItemsSource := FGroupSource.View;
      end
      else if FGroupSource <> nil then
      begin
        // plus aucun groupe : retour à la collection Items
        (Peer as IItemsControl).ItemsSource := nil;
        FGroupSource := nil;
        SyncOrder;
      end;
      if (Sel <> nil) and (ItemFromPeer(Sel) <> nil) and (ItemFromPeer(Sel) <> AExclude) then
        (Peer as Primitives_ISelector).SelectedItem := Sel;
    end);
  if Assigned(FOnGroupsChanged) then
    FOnGroupsChanged();
end;

procedure TWUIListView.SetItems(const Value: TWUIListItems);
begin
  FItems.Assign(Value);
end;

function TWUIListView.GetItemIndex: Integer;
begin
  // mode groupé : SelectedIndex suit l'ordre groupé, pas celui de Items ; pendant
  // BeginUpdate/EndUpdate, la liste WinUI n'est pas encore à jour : dans les deux
  // cas, la place de l'élément sélectionné dans Items
  if IsLive and ((FGroupSource <> nil) or (FItems.UpdateCount > 0)) then
  begin
    var Item := ItemFromPeer((Peer as Primitives_ISelector).SelectedItem);
    if Item <> nil then
      Result := Item.Index
    else
      Result := -1;
  end
  else if IsLive then
    Result := (Peer as Primitives_ISelector).SelectedIndex
  else
    Result := FItemIndex;
end;

procedure TWUIListView.SetItemIndexLive(AIndex: Integer);
begin
  if FGroupSource <> nil then
  begin
    if (AIndex >= 0) and (AIndex < FItems.Count) and (FItems[AIndex].FPeer <> nil) then
      (Peer as Primitives_ISelector).SelectedItem := FItems[AIndex].FPeer
    else
      (Peer as Primitives_ISelector).SelectedItem := nil;
  end
  else
    (Peer as Primitives_ISelector).SelectedIndex := AIndex;
end;

procedure TWUIListView.SetItemIndex(const Value: Integer);
begin
  FItemIndex := Value;
  if IsLive then
  begin
    CodeChange(
      procedure
      begin
        SetItemIndexLive(Value);
      end);
    if Assigned(FOnChange) then
      FOnChange(Self);
  end
  else
    Invalidate;
end;

function TWUIListView.GetSelected: TWUIListItem;
var
  I: Integer;
begin
  I := ItemIndex;
  if (I >= 0) and (I < FItems.Count) then
    Result := FItems[I]
  else
    Result := nil;
end;

procedure TWUIListView.SetSelected(const Value: TWUIListItem);
begin
  if Value = nil then
    ItemIndex := -1
  else
    ItemIndex := Value.Index;
end;

function TWUIListView.GetSelCount: Integer;
begin
  if IsLive then
    Result := (Peer as IListViewBase).SelectedItems.Size
  else if FItemIndex >= 0 then
    Result := 1
  else
    Result := 0;
end;

// Sélection changée par code : ni OnChange ni LiveBindings (comme ClearSelection)
procedure TWUIListView.SelectAll;
begin
  if IsLive and (FMultiSelect or FCheckboxes) then
    CodeChange(
      procedure
      begin
        (Peer as IListViewBase).SelectAll;
      end);
end;

procedure TWUIListView.ClearSelection;
begin
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as IListViewBase).SelectedItems.Clear;
      end);
  FItemIndex := -1;
  Invalidate;
end;

procedure TWUIListView.Clear;
begin
  FItems.Clear;
end;

procedure TWUIListView.ScrollIntoView(Item: TWUIListItem);
begin
  if IsLive and (Item <> nil) and (Item.FPeer <> nil) then
    (Peer as IListViewBase).ScrollIntoView(Item.FPeer);
end;

procedure TWUIListView.SetViewStyle(const Value: TWUIListViewStyle);
begin
  FViewStyle := Value;
  // ListView ou GridView : autre contrôle natif, recréé (éléments et sélection gardés)
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIListView.SetHeader(const Value: string);
begin
  SetHeaderText(FHeader, Value, False);
end;

procedure TWUIListView.SetMultiSelect(const Value: Boolean);
begin
  FMultiSelect := Value;
  if IsLive then
    ApplySelectionMode
  else
    Invalidate;
end;

procedure TWUIListView.SetCheckboxes(const Value: Boolean);
begin
  FCheckboxes := Value;
  if IsLive then
    ApplySelectionMode
  else
    Invalidate;
end;

// Le changement de mode peut réduire la sélection : pas une action de l'utilisateur
procedure TWUIListView.ApplySelectionMode;
begin
  CodeChange(
    procedure
    begin
      (Peer as IListViewBase).SelectionMode := ListViewSelectionMode(IfThen(FCheckboxes, 2, IfThen(FMultiSelect, 3, 1)));
      FItemIndex := GetItemIndex;
    end);
end;

// Comme TListBox : valeur de contrôle, lien de saisie et position (LiveBindings)
function TWUIListView.CanObserve(const ID: Integer): Boolean;
begin
  Result := (ID = TObserverMapping.EditLinkID) or (ID = TObserverMapping.PositionLinkID) or
    (ID = TObserverMapping.ControlValueID);
end;

procedure TWUIListView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Icons, Descs: Boolean;
  Y, H, X, W: Integer;
  IR, TR: TRect;
  Item: TWUIListItem;
  Order: TArray<TWUIListItem>;
  PrevGroup: string;
begin
  Icons := HasIcons;
  Descs := HasDescriptions;
  if IsGrouped then
    Order := GroupedOrder
  else
  begin
    Order := nil;
    for var I := 0 to FItems.Count - 1 do
      Order := Order + [FItems[I]];
  end;
  PrevGroup := #0;
  if FViewStyle = lvsList then
    PaintBox(C, R, clFluentFill, clFluentStroke);

  Y := R.Top + Sc(4);
  if FHeader <> '' then
  begin
    PaintText(C, Rect(R.Left + Sc(12), Y, R.Right, Y + Sc(28)), FHeader, clFluentText, 14, True);
    Inc(Y, Sc(32));
  end;
  if FViewStyle = lvsTiles then
  begin
    X := R.Left + Sc(4);
    W := Sc(124);
    H := Sc(24 + IfThen(Icons, 38, 0) + IfThen(Descs, 18, 0));
    for Item in Order do
    begin
      if (Item.Group <> PrevGroup) and IsGrouped then
      begin
        // en-tête de groupe : nouvelle ligne
        if X > R.Left + Sc(4) then
          Inc(Y, H + Sc(4));
        X := R.Left + Sc(4);
        if Y + Sc(32) > R.Bottom then
          Break;
        PaintText(C, Rect(R.Left + Sc(12), Y, R.Right, Y + Sc(32)), Item.Group, clFluentText, 16, True);
        Inc(Y, Sc(36));
        PrevGroup := Item.Group;
      end;
      if X + W > R.Right then

      begin
        X := R.Left + Sc(4);
        Inc(Y, H + Sc(4));
      end;
      if Y + H > R.Bottom then
        Break;
      IR := Rect(X, Y, X + W - Sc(4), Y + H);
      if Item.Index = FItemIndex then
        PaintBox(C, IR, clFluentSelected, clFluentAccent);
      TR := Rect(IR.Left, IR.Top + Sc(8), IR.Right, IR.Top + Sc(44));
      if Icons then
      begin
        if Item.Color <> clNone then
        begin
          // pastille 72 x 40, centrée comme à l'exécution
          var SR := Rect(0, 0, Sc(72), Sc(40));
          SR.Offset((TR.Left + TR.Right - SR.Width) div 2, (TR.Top + TR.Bottom - SR.Height) div 2);
          PaintBox(C, SR, Item.Color, Item.Color);
        end;
        var G := WUIIconGlyph(Item.Icon);
        if G <> 0 then
          PaintGlyph(C, TR, Char(G), clFluentText, 32);
        TR := Rect(IR.Left, TR.Bottom, IR.Right, TR.Bottom + Sc(20));
      end
      else
        TR := Rect(IR.Left, IR.Top + Sc(10), IR.Right, IR.Top + Sc(30));
      PaintText(C, TR, Item.Caption, clFluentText, 14, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
      if Descs then
        PaintText(C, Rect(TR.Left, TR.Bottom, TR.Right, TR.Bottom + Sc(18)), Item.Description,
          clFluentTextSec, 12, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
      Inc(X, W);
    end;
  end
  else
  begin
    // ListViewItemMinHeight : 40, 32 en densité compacte
    H := Sc(IfThen(Descs, 52, IfThen(IsCompact, 32, 40)));
    for Item in Order do
    begin
      if (Item.Group <> PrevGroup) and IsGrouped then
      begin
        // en-tête de groupe (SubtitleTextBlockStyle)
        if Y + Sc(40) > R.Bottom then
          Break;
        PaintText(C, Rect(R.Left + Sc(16), Y + Sc(4), R.Right, Y + Sc(36)), Item.Group, clFluentText, 16, True);
        C.Pen.Color := clFluentStroke;
        C.MoveTo(R.Left + Sc(16), Y + Sc(38));
        C.LineTo(R.Right - Sc(12), Y + Sc(38));
        Inc(Y, Sc(42));
        PrevGroup := Item.Group;
      end;
      IR := Rect(R.Left + Sc(4), Y, R.Right - Sc(4), Y + H);

      if IR.Bottom > R.Bottom then
        Break;
      if Item.Index = FItemIndex then
      begin
        PaintBox(C, IR, clFluentSelected, clFluentSelected);
        C.Brush.Color := clFluentAccent;
        C.Pen.Color := clFluentAccent;
        C.RoundRect(IR.Left, IR.Top + H div 2 - Sc(8), IR.Left + Sc(3), IR.Top + H div 2 + Sc(8), Sc(3), Sc(3));
      end;
      if FCheckboxes then
      begin
        PaintBox(C, Rect(IR.Left + Sc(12), IR.Top + H div 2 - Sc(10), IR.Left + Sc(32), IR.Top + H div 2 + Sc(10)),
          clFluentFill, clFluentStrokeStr);
        Inc(IR.Left, Sc(32));
      end;
      Inc(IR.Left, Sc(16));
      if Icons then
      begin
        var G := WUIIconGlyph(Item.Icon);
        if G <> 0 then
          PaintGlyph(C, Rect(IR.Left, IR.Top, IR.Left + Sc(16), IR.Bottom), Char(G), clFluentText);
        Inc(IR.Left, Sc(28));
      end;
      if Descs then
      begin
        PaintText(C, Rect(IR.Left, IR.Top + Sc(6), IR.Right, IR.Top + Sc(26)), Item.Caption, clFluentText);
        PaintText(C, Rect(IR.Left, IR.Top + Sc(26), IR.Right, IR.Top + Sc(44)), Item.Description,
          clFluentTextSec, 12);
      end
      else
        PaintText(C, IR, Item.Caption, clFluentText);
      Inc(Y, H);
    end;
  end;
  if (FItems.Count = 0) and (csDesigning in ComponentState) then
    PaintPlaceholder(C, R, '(Items)', 14);
end;

{ TWUISemanticZoom }

type
  TSemanticZoomHandler = class(TWUIProcHandler, SemanticZoomViewChangedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: ISemanticZoomViewChangedEventArgs); safecall;
  end;

procedure TSemanticZoomHandler.Invoke(sender: IInspectable; e: ISemanticZoomViewChangedEventArgs);
begin
  Fire;
end;

constructor TWUISemanticZoom.Create(AOwner: TComponent);
begin
  inherited;
  FIsZoomedInViewActive := True;
  FCanChangeViews := True;
  FIsZoomOutButtonEnabled := True;
  SetBounds(0, 0, 320, 400);
end;

function TWUISemanticZoom.XamlTag: string;
begin
  Result := 'SemanticZoom';
end;

function TWUISemanticZoom.ZoomedOutName: string;
begin
  Result := XamlName() + '__out';
end;

// Vue détaillée : la première TWUIListView déposée dans le composant
function TWUISemanticZoom.ZoomedInList: TWUIListView;
begin
  for var I := 0 to ControlCount - 1 do
    if Controls[I] is TWUIListView then
      Exit(TWUIListView(Controls[I]));
  Result := nil;
end;

procedure TWUISemanticZoom.WriteXamlAttributes(SB: TStringBuilder);
begin
  if not FCanChangeViews then
    AttrBool(SB, 'CanChangeViews', False);
  if not FIsZoomOutButtonEnabled then
    AttrBool(SB, 'IsZoomOutButtonEnabled', False);
end;

procedure TWUISemanticZoom.WriteXamlContent(SB: TStringBuilder);
var
  LV: TWUIListView;
begin
  SB.Append('<SemanticZoom.ZoomedInView>');
  LV := ZoomedInList;
  if LV <> nil then
    LV.BuildXaml(SB)
  else
    SB.Append('<ListView/>');
  SB.Append('</SemanticZoom.ZoomedInView>');
  // vue d'ensemble : une case par groupe (CollectionGroups de la liste groupée)
  SB.Append('<SemanticZoom.ZoomedOutView><GridView');
  Attr(SB, 'x:Name', ZoomedOutName);
  SB.Append(' IsSynchronizedWithCurrentItem="False"');
  SB.Append(' HorizontalAlignment="Center" VerticalAlignment="Center" Padding="12">' +
    '<GridView.ItemTemplate><DataTemplate>' +
    '<Grid MinWidth="72" Height="72" Padding="12,0" AutomationProperties.Name="{Binding Group[Key]}">' +
    '<TextBlock Text="{Binding Group[Key]}" Style="{ThemeResource SubtitleTextBlockStyle}"' +
    ' HorizontalAlignment="Center" VerticalAlignment="Center"/></Grid>' +
    '</DataTemplate></GridView.ItemTemplate></GridView></SemanticZoom.ZoomedOutView>');
end;

procedure TWUISemanticZoom.PeerCreated;
begin
  if not FIsZoomedInViewActive then
    (Peer as ISemanticZoom).IsZoomedInViewActive := False;
  (Peer as ISemanticZoom).add_ViewChangeCompleted(TSemanticZoomHandler.Create(
    procedure
    begin
      if Assigned(FOnViewChangeCompleted) then
        FOnViewChangeCompleted(Self);
    end, Alive));
end;

// Vue choisie par l'utilisateur gardée après fermeture ou recréation
procedure TWUISemanticZoom.SavePeerState;
begin
  if IsLive then
    FIsZoomedInViewActive := (Peer as ISemanticZoom).IsZoomedInViewActive;
end;

// Pas de panneau hôte : la vue détaillée est rattachée ici, puis étirée sur
// toute la zone (son XAML porte la position et la taille de conception)
procedure TWUISemanticZoom.AttachPeer(const Scope: IFrameworkElement; const Self_: IInspectable);
var
  FE: IFrameworkElement;
begin
  inherited;
  if Peer = nil then
    Exit;
  FListView := ZoomedInList;
  if FListView = nil then
    Exit;
  FListView.AttachPeer(Scope);
  if Supports(FListView.Peer, IFrameworkElement, FE) then
  begin
    FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Stretch);
    FE.put_VerticalAlignment(Winapi.Microsoft.CommonTypes.VerticalAlignment.Stretch);
    FE.put_Margin(Default(Thickness));
    FE.put_Width(NaN);
    FE.put_Height(NaN);
  end;
  FListView.FOnGroupsChanged := LinkZoomedOutView;
  LinkZoomedOutView;
end;

procedure TWUISemanticZoom.DetachPeer;
begin
  if FListView <> nil then
  begin
    FListView.FOnGroupsChanged := nil;
    FListView.DetachPeer;
    FListView := nil;
  end;
  inherited;
end;

// La grille suit les groupes de la liste (nouvelle vue à chaque regroupement)
procedure TWUISemanticZoom.LinkZoomedOutView;
var
  Grid: IInspectable;
begin
  if not IsLive or (FListView = nil) then
    Exit;
  Grid := (Peer as ISemanticZoom).ZoomedOutView;
  if Grid = nil then
    Exit;
  if FListView.FGroupSource <> nil then
    (Grid as IItemsControl).ItemsSource := FListView.FGroupSource.View.CollectionGroups
  else
    (Grid as IItemsControl).ItemsSource := nil;
end;

function TWUISemanticZoom.ArrangeChildren(const AClient: TSizeF; APPI: Integer): Boolean;
begin
  Result := True;
end;

procedure TWUISemanticZoom.ToggleActiveView;
begin
  if IsLive then
    (Peer as ISemanticZoom).ToggleActiveView
  else
    IsZoomedInViewActive := not FIsZoomedInViewActive;
end;

function TWUISemanticZoom.GetIsZoomedInViewActive: Boolean;
begin
  if IsLive then
    Result := (Peer as ISemanticZoom).IsZoomedInViewActive
  else
    Result := FIsZoomedInViewActive;
end;

procedure TWUISemanticZoom.SetIsZoomedInViewActive(const Value: Boolean);
begin
  FIsZoomedInViewActive := Value;
  if IsLive then
    (Peer as ISemanticZoom).IsZoomedInViewActive := Value
  else
    Invalidate;
end;

procedure TWUISemanticZoom.SetCanChangeViews(const Value: Boolean);
begin
  FCanChangeViews := Value;
  if IsLive then
    (Peer as ISemanticZoom).CanChangeViews := Value;
end;

procedure TWUISemanticZoom.SetIsZoomOutButtonEnabled(const Value: Boolean);
begin
  FIsZoomOutButtonEnabled := Value;
  if IsLive then
    (Peer as ISemanticZoom).IsZoomOutButtonEnabled := Value;
end;

// Conception : la liste déposée occupe tout le composant
procedure TWUISemanticZoom.CMControlListChange(var Message: TCMControlListChange);
begin
  inherited;
  if Message.Inserting and (Message.Control is TWUIListView) and
    not (csLoading in ComponentState) then
    Message.Control.Align := alClient;
end;

// Aperçu : la liste déposée se dessine elle-même ; sinon, la grille des groupes
// (IsZoomedInViewActive = False) ou une invite
procedure TWUISemanticZoom.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  LV: TWUIListView;
  Keys: TList<string>;
  X, Y: Integer;
begin
  LV := ZoomedInList;
  if LV = nil then
  begin
    PaintBox(C, R, clFluentFill, clFluentStroke);
    PaintPlaceholder(C, R, XT(sSemanticZoomEmpty));
    Exit;
  end;
  if FIsZoomedInViewActive then
    Exit;
  // vue d'ensemble : les groupes en grille, par-dessus la liste
  PaintBox(C, R, clFluentFill, clFluentStroke);
  Keys := TList<string>.Create;
  try
    for var I := 0 to LV.Items.Count - 1 do
      if (LV.Items[I].Group <> '') and not Keys.Contains(LV.Items[I].Group) then
        Keys.Add(LV.Items[I].Group);
    X := R.Left + Sc(16);
    Y := R.Top + Sc(16);
    for var K in Keys do
    begin
      if X + Sc(72) > R.Right then
      begin
        X := R.Left + Sc(16);
        Inc(Y, Sc(80));
      end;
      if Y + Sc(72) > R.Bottom then
        Break;
      PaintText(C, Rect(X, Y, X + Sc(72), Y + Sc(72)), K, clFluentText, 20, True,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE);
      Inc(X, Sc(80));
    end;
  finally
    Keys.Free;
  end;
end;

{ TWUITreeNode }

constructor TWUITreeNode.Create(Collection: TCollection);
begin
  FNodes := TWUITreeNodes.Create(Self, TWUITreeNode);
  inherited;
end;

destructor TWUITreeNode.Destroy;
begin
  inherited; // retire le nœud de sa collection (et de l'arbre WinUI)
  FreeAndNil(FNodes);
end;

procedure TWUITreeNode.Assign(Source: TPersistent);
begin
  if Source is TWUITreeNode then
  begin
    FCaption := TWUITreeNode(Source).Caption;
    FIcon := TWUITreeNode(Source).Icon;
    FExpanded := TWUITreeNode(Source).Expanded;
    FData := TWUITreeNode(Source).Data;
    FNodes.Assign(TWUITreeNode(Source).Nodes);
    UpdateContent;
    Changed(False);
  end
  else
    inherited;
end;

function TWUITreeNode.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

function TWUITreeNode.AddChild(const ACaption, AIcon: string): TWUITreeNode;
begin
  Result := FNodes.Add(ACaption, AIcon);
end;

function TWUITreeNode.GetParent: TWUITreeNode;
begin
  Result := TWUITreeNodes(Collection).ParentNode;
end;

function TWUITreeNode.GetLevel: Integer;
var
  P: TWUITreeNode;
begin
  Result := 0;
  P := Parent;
  while P <> nil do
  begin
    Inc(Result);
    P := P.Parent;
  end;
end;

function TWUITreeNode.GetTreeView: TWUITreeView;
begin
  if Collection = nil then
    Result := nil
  else
    Result := TWUITreeNodes(Collection).TreeView;
end;

function TWUITreeNode.GetHasChildren: Boolean;
begin
  Result := FNodes.Count > 0;
end;

procedure TWUITreeNode.UpdateContent;
begin
  if FContent = nil then
    Exit;
  WUIPropSet(FContent, 'Caption', FCaption);
  WUIPropSet(FContent, 'Glyph', GlyphText(FIcon));
end;

procedure TWUITreeNode.SetCaption(const Value: string);
begin
  FCaption := Value;
  if FContent <> nil then
    WUIPropSet(FContent, 'Caption', Value);
  Changed(False);
end;

procedure TWUITreeNode.SetIcon(const Value: string);
begin
  FIcon := Value;
  if FContent <> nil then
  begin
    WUIPropSet(FContent, 'Glyph', GlyphText(Value));
    if (Value <> '') and (TreeView <> nil) then
      TreeView.EnsureIcons;
  end;
  Changed(False);
end;

procedure TWUITreeNode.SetExpanded(const Value: Boolean);
begin
  FExpanded := Value;
  if FPeer <> nil then
    FPeer.IsExpanded := Value
  else
    Changed(False);
end;

procedure TWUITreeNode.SetNodes(const Value: TWUITreeNodes);
begin
  FNodes.Assign(Value);
end;

procedure TWUITreeNode.Expand(Recurse: Boolean);
begin
  Expanded := True;
  if Recurse then
    for var I := 0 to FNodes.Count - 1 do
      FNodes[I].Expand(True);
end;

procedure TWUITreeNode.Collapse(Recurse: Boolean);
begin
  if Recurse then
    for var I := 0 to FNodes.Count - 1 do
      FNodes[I].Collapse(True);
  Expanded := False;
end;

function TWUITreeNode.GetSelected: Boolean;
var
  TV: TWUITreeView;
  Idx: Cardinal;
begin
  TV := TreeView;
  if (TV = nil) or not TV.IsLive or (FPeer = nil) then
    Exit((TV <> nil) and (TV.FSelectedNode = Self));
  if TV.FShowCheckBoxes then
    Result := (TV.Peer as ITreeView).SelectedNodes.IndexOf(FPeer, Idx)
  else
    Result := TV.Selected = Self;
end;

procedure TWUITreeNode.SetSelected(const Value: Boolean);
var
  TV: TWUITreeView;
  Idx: Cardinal;
begin
  TV := TreeView;
  if TV = nil then
    Exit;
  if TV.FShowCheckBoxes and TV.IsLive and (FPeer <> nil) then
  begin
    var Sel := (TV.Peer as ITreeView).SelectedNodes;
    if Sel.IndexOf(FPeer, Idx) then
    begin
      if not Value then
        Sel.RemoveAt(Idx);
    end
    else if Value then
      Sel.Append(FPeer);
  end
  else if Value then
    TV.Selected := Self
  else if TV.Selected = Self then
    TV.Selected := nil;
end;

{ TWUITreeNodes }

function TWUITreeNodes.Add: TWUITreeNode;
begin
  Result := TWUITreeNode(inherited Add);
end;

function TWUITreeNodes.Add(const ACaption, AIcon: string): TWUITreeNode;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.Caption := ACaption;
    Result.Icon := AIcon;
  finally
    EndUpdate;
  end;
end;

function TWUITreeNodes.GetItem(Index: Integer): TWUITreeNode;
begin
  Result := TWUITreeNode(inherited Items[Index]);
end;

function TWUITreeNodes.ParentNode: TWUITreeNode;
begin
  if Owner is TWUITreeNode then
    Result := TWUITreeNode(Owner)
  else
    Result := nil;
end;

function TWUITreeNodes.TreeView: TWUITreeView;
var
  O: TPersistent;
begin
  O := Owner;
  while O is TWUITreeNode do
  begin
    if TWUITreeNode(O).Collection = nil then
      Exit(nil);
    O := TWUITreeNode(O).Collection.Owner;
  end;
  if O is TWUITreeView then
    Result := TWUITreeView(O)
  else
    Result := nil;
end;

procedure TWUITreeNodes.Notify(Item: TCollectionItem; Action: TCollectionNotification);
var
  TV: TWUITreeView;
begin
  inherited;
  TV := TreeView;
  if TV = nil then
    Exit;
  case Action of
    cnAdded:
      TV.NodeAdded(TWUITreeNode(Item));
    cnExtracting, cnDeleting:
      TV.NodeRemoved(TWUITreeNode(Item));
  end;
end;

procedure TWUITreeNodes.Clear;
var
  TV: TWUITreeView;
begin
  TV := TreeView;
  if (TV <> nil) and TV.IsLive and (Count > 0) then
  begin
    var Vec := TV.ParentVector(Self);
    if Vec <> nil then
    begin
      // sélection vidée par code : pas d'OnChange
      TV.CodeChange(
        procedure
        begin
          Vec.Clear;
        end);
    end;
  end;
  inherited Clear;
end;

procedure TWUITreeNodes.Update(Item: TCollectionItem);
var
  TV: TWUITreeView;
begin
  inherited;
  TV := TreeView;
  if TV = nil then
    Exit;
  if Item = nil then
    TV.SyncOrder(Self);
  if not TV.IsLive then
    TV.Invalidate;
end;

{ TWUITreeView }

constructor TWUITreeView.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUITreeNodes.Create(Self, TWUITreeNode);
  FLookup := TDictionary<Pointer, TWUITreeNode>.Create;
  SetBounds(0, 0, 260, 280);
end;

destructor TWUITreeView.Destroy;
begin
  FreeAndNil(FItems);
  FreeAndNil(FLookup);
  inherited;
end;

function TWUITreeView.XamlTag: string;
begin
  Result := 'TreeView';
end;

function TWUITreeView.AnyIcon(Nodes: TWUITreeNodes): Boolean;
begin
  for var I := 0 to Nodes.Count - 1 do
    if (Nodes[I].Icon <> '') or AnyIcon(Nodes[I].Nodes) then
      Exit(True);
  Result := False;
end;

procedure TWUITreeView.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FShowCheckBoxes then
    Attr(SB, 'SelectionMode', 'Multiple');
end;

// Modèle de nœud : en mode nœuds, le DataContext est le TreeViewNode, dont
// Content est le PropertySet (Caption, Glyph)
function TWUITreeView.ItemTemplateXaml(Icons, Standalone: Boolean): string;
begin
  if Standalone then
    Result := '<DataTemplate ' + WUI_XMLNS + '>'
  else
    Result := '<DataTemplate>';
  Result := Result +
    '<StackPanel Orientation="Horizontal" Spacing="8" AutomationProperties.Name="{Binding Content[Caption]}">';
  if Icons then
    Result := Result + '<FontIcon Glyph="{Binding Content[Glyph]}" FontSize="16" VerticalAlignment="Center"/>';
  Result := Result + '<TextBlock Text="{Binding Content[Caption]}" VerticalAlignment="Center"/>' +
    '</StackPanel></DataTemplate>';
end;

procedure TWUITreeView.WriteXamlContent(SB: TStringBuilder);
begin
  FHasIcons := AnyIcon(FItems);
  SB.Append('<TreeView.ItemTemplate>').Append(ItemTemplateXaml(FHasIcons, False))
    .Append('</TreeView.ItemTemplate>');
end;

// Une icône apparaît alors que le modèle affiché n'a pas de colonne d'icône :
// nouveau modèle natif (comme TWUIListView.EnsureTemplate)
procedure TWUITreeView.EnsureIcons;
begin
  if not IsLive or FHasIcons then
    Exit;
  FHasIcons := True;
  (Peer as ITreeView2).ItemTemplate :=
    WUILoadXaml(ItemTemplateXaml(True, True)) as IDataTemplate;
end;

function TWUITreeView.ParentVector(Nodes: TWUITreeNodes): IVector_1__ITreeViewNode;
var
  P: TWUITreeNode;
begin
  P := Nodes.ParentNode;
  if P = nil then
    Result := (Peer as ITreeView).RootNodes
  else if P.FPeer <> nil then
    Result := P.FPeer.Children
  else
    Result := nil;
end;

procedure TWUITreeView.BuildNode(Node: TWUITreeNode; const AVector: IVector_1__ITreeViewNode);
var
  Inner: IInspectable;
begin
  // TreeViewNode n'a pas de constructeur par défaut : fabrique composable,
  // sans objet externe
  Node.FPeer := TTreeViewNode.CreateInstance(nil, Inner);
  if Node.FContent = nil then
    Node.FContent := WUINewPropertySet;
  Node.UpdateContent;
  Node.FPeer.Content := Node.FContent;
  FLookup.AddOrSetValue(WUIIdentityOf(Node.FPeer), Node);
  for var I := 0 to Node.Nodes.Count - 1 do
    BuildNode(Node.Nodes[I], Node.FPeer.Children);
  if AVector <> nil then
    if Cardinal(Node.Index) >= AVector.Size then
      AVector.Append(Node.FPeer)
    else
      AVector.InsertAt(Node.Index, Node.FPeer);
  // après l'ajout des enfants : IsExpanded n'a d'effet que sur un nœud qui en a
  Node.FPeer.IsExpanded := Node.FExpanded;
end;

procedure TWUITreeView.ReleaseNode(Node: TWUITreeNode);
begin
  if Node.FPeer = nil then
    Exit;
  for var I := 0 to Node.Nodes.Count - 1 do
    ReleaseNode(Node.Nodes[I]);
  if FLookup <> nil then
    FLookup.Remove(WUIIdentityOf(Node.FPeer));
  if FSelectedNode = Node then
    FSelectedNode := nil;
  Node.FPeer := nil;
end;

function TWUITreeView.NodeFromPeer(const APeer: IInspectable): TWUITreeNode;
begin
  if (APeer = nil) or not FLookup.TryGetValue(WUIIdentityOf(APeer), Result) then
    Result := nil;
end;

procedure TWUITreeView.PeerCreated;
var
  TV: ITreeView;
begin
  TV := Peer as ITreeView;
  for var I := 0 to FItems.Count - 1 do
    BuildNode(FItems[I], TV.RootNodes);
  if (FSelectedNode <> nil) and (FSelectedNode.FPeer <> nil) then
    (Peer as ITreeView2).SelectedNode := FSelectedNode.FPeer;
  TV.add_ItemInvoked(TWUITreeInvokedHandler.Create(
    procedure(AItem: IInspectable)
    begin
      var Node := NodeFromPeer(AItem);
      if (Node <> nil) and Assigned(FOnItemClick) then
        FOnItemClick(Self, Node);
    end, Alive));
  TV.add_Expanding(TWUITreeExpandingHandler.Create(
    procedure(ANode: IInspectable)
    begin
      var Node := NodeFromPeer(ANode);
      if Node = nil then
        Exit;
      Node.FExpanded := True;
      if Assigned(FOnExpanded) then
        FOnExpanded(Self, Node);
    end, Alive));
  TV.add_Collapsed(TWUITreeCollapsedHandler.Create(
    procedure(ANode: IInspectable)
    begin
      var Node := NodeFromPeer(ANode);
      if Node = nil then
        Exit;
      Node.FExpanded := False;
      if Assigned(FOnCollapsed) then
        FOnCollapsed(Self, Node);
    end, Alive));
  (Peer as ITreeView3).add_SelectionChanged(TWUITreeSelectionHandler.Create(
    procedure
    begin
      FSelectedNode := GetSelected;
      if IsUserChange and Assigned(FOnChange) then
        FOnChange(Self, FSelectedNode);
    end, Alive));
  (Peer as IUIElement).add_DoubleTapped(TWUIDoubleTappedHandler.Create(
    procedure
    begin
      DblClick;
    end, Alive));
end;

procedure TWUITreeView.SavePeerState;
begin
  FSelectedNode := GetSelected;
end;

procedure TWUITreeView.DetachPeer;

  procedure Clear(Nodes: TWUITreeNodes);
  begin
    for var I := 0 to Nodes.Count - 1 do
    begin
      Nodes[I].FPeer := nil;
      Clear(Nodes[I].Nodes);
    end;
  end;

begin
  // la sélection est gardée par SavePeerState (appelé par inherited)
  inherited;
  Clear(FItems);
  FLookup.Clear;
end;

procedure TWUITreeView.NodeAdded(Node: TWUITreeNode);
begin
  if not IsLive then
    Exit;
  var Vec := ParentVector(TWUITreeNodes(Node.Collection));
  if Vec <> nil then
    BuildNode(Node, Vec);
  if (Node.Icon <> '') or AnyIcon(Node.Nodes) then
    EnsureIcons;
end;

procedure TWUITreeView.NodeRemoved(Node: TWUITreeNode);
var
  Idx: Cardinal;
begin
  // nœud sélectionné supprimé (lui ou un de ses parents), aussi avant l'ouverture
  // de la fenêtre : ses enfants sont libérés sans passer par ici
  var P := FSelectedNode;
  while P <> nil do
  begin
    if P = Node then
    begin
      FSelectedNode := nil;
      Break;
    end;
    P := P.Parent;
  end;
  if Node.FPeer = nil then
    Exit;
  if IsLive and not (csDestroying in ComponentState) then
  begin
    // le nœud natif est en général à la même place (Clear, Delete) : pas de
    // recherche dans tout le vecteur
    var Vec := ParentVector(TWUITreeNodes(Node.Collection));
    if Vec <> nil then
    begin
      Idx := Node.Index;
      if (Idx < Vec.Size) and WUISameObject(Vec.GetAt(Idx), Node.FPeer) then
        Vec.RemoveAt(Idx)
      else if Vec.IndexOf(Node.FPeer, Idx) then
        Vec.RemoveAt(Idx);
    end;
  end;
  ReleaseNode(Node);
end;

procedure TWUITreeView.SyncOrder(Nodes: TWUITreeNodes);
var
  Vec: IVector_1__ITreeViewNode;
  Same: Boolean;
begin
  if not IsLive then
    Exit;
  Vec := ParentVector(Nodes);
  if Vec = nil then
    Exit;
  Same := Vec.Size = Cardinal(Nodes.Count);
  if Same then
    for var I := 0 to Nodes.Count - 1 do
      if WUIIdentityOf(Vec.GetAt(I)) <> WUIIdentityOf(Nodes[I].FPeer) then
      begin
        Same := False;
        Break;
      end;
  if Same then
    Exit;
  // nœuds réordonnés : la sélection est gardée, sans OnChange
  CodeChange(
    procedure
    begin
      var Sel := (Peer as ITreeView2).SelectedNode;
      Vec.Clear;
      for var I := 0 to Nodes.Count - 1 do
        if Nodes[I].FPeer <> nil then
          Vec.Append(Nodes[I].FPeer)
        else
          BuildNode(Nodes[I], Vec);
      if (Sel <> nil) and (NodeFromPeer(Sel) <> nil) then
        (Peer as ITreeView2).SelectedNode := Sel;
    end);
end;

procedure TWUITreeView.SetItems(const Value: TWUITreeNodes);
begin
  FItems.Assign(Value);
end;

procedure TWUITreeView.SetShowCheckBoxes(const Value: Boolean);
begin
  FShowCheckBoxes := Value;
  if IsLive then
    (Peer as ITreeView).SelectionMode := TreeViewSelectionMode(IfThen(Value, 2, 1))
  else
    Invalidate;
end;

function TWUITreeView.GetSelected: TWUITreeNode;
begin
  if IsLive then
    Result := NodeFromPeer((Peer as ITreeView2).SelectedNode)
  else
    Result := FSelectedNode;
end;

procedure TWUITreeView.SetSelected(const Value: TWUITreeNode);
begin
  FSelectedNode := Value;
  if IsLive then
  begin
    if (Value <> nil) and (Value.FPeer <> nil) then
    begin
      // le nœud doit être visible : on déplie ses parents
      var P := Value.Parent;
      while P <> nil do
      begin
        P.Expanded := True;
        P := P.Parent;
      end;
      (Peer as ITreeView2).SelectedNode := Value.FPeer;
    end
    else
      (Peer as ITreeView2).SelectedNode := nil;
  end
  else
    Invalidate;
end;

procedure TWUITreeView.ExpandAll(Nodes: TWUITreeNodes; AExpand: Boolean);
begin
  for var I := 0 to Nodes.Count - 1 do
    if AExpand then
      Nodes[I].Expand(True)
    else
      Nodes[I].Collapse(True);
end;

procedure TWUITreeView.FullExpand;
begin
  ExpandAll(FItems, True);
end;

procedure TWUITreeView.FullCollapse;
begin
  ExpandAll(FItems, False);
end;

procedure TWUITreeView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Y: Integer;
  RowH: Integer;   // TreeViewItemMinHeight : 32, 24 en densité compacte
  Icons: Boolean;

  procedure PaintNodes(Nodes: TWUITreeNodes; Level: Integer);
  var
    Node: TWUITreeNode;
    IR: TRect;
    X: Integer;
  begin
    for var I := 0 to Nodes.Count - 1 do
    begin
      if Y + RowH > R.Bottom then
        Exit;
      Node := Nodes[I];
      IR := Rect(R.Left + Sc(4), Y, R.Right - Sc(4), Y + RowH);
      if Node = FSelectedNode then
      begin
        PaintBox(C, IR, clFluentSelected, clFluentSelected);
        C.Brush.Color := clFluentAccent;
        C.Pen.Color := clFluentAccent;
        C.RoundRect(IR.Left, IR.Top + Sc(8), IR.Left + Sc(3), IR.Bottom - Sc(8), Sc(3), Sc(3));
      end;
      X := IR.Left + Sc(8) + Level * Sc(16);
      if FShowCheckBoxes then
      begin
        PaintBox(C, Rect(X, IR.Top + (RowH - Sc(20)) div 2, X + Sc(20), IR.Top + (RowH + Sc(20)) div 2), clFluentFill, clFluentStrokeStr);
        Inc(X, Sc(28));
      end;
      if Node.HasChildren then
        if Node.Expanded then
          PaintGlyph(C, Rect(X, IR.Top, X + Sc(16), IR.Bottom), #$E70D, clFluentTextSec, 10)
        else
          PaintGlyph(C, Rect(X, IR.Top, X + Sc(16), IR.Bottom), #$E76C, clFluentTextSec, 10);
      Inc(X, Sc(24));
      if Icons then
      begin
        var G := WUIIconGlyph(Node.Icon);
        if G <> 0 then
          PaintGlyph(C, Rect(X, IR.Top, X + Sc(16), IR.Bottom), Char(G), clFluentText);
        Inc(X, Sc(24));
      end;
      PaintText(C, Rect(X, IR.Top, IR.Right, IR.Bottom), Node.Caption, clFluentText);
      Inc(Y, RowH);
      if Node.Expanded then
        PaintNodes(Node.Nodes, Level + 1);
    end;
  end;

begin
  Icons := AnyIcon(FItems);
  RowH := Sc(IfThen(IsCompact, 24, 32));
  Y := R.Top + Sc(4);
  PaintNodes(FItems, 0);
  if (FItems.Count = 0) and (csDesigning in ComponentState) then
    PaintPlaceholder(C, R, '(Items)', 14);
end;

initialization
  RegisterClasses([TWUIListView, TWUITreeView]);

end.
