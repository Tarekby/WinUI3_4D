{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Navigation : NavigationView (volet et pages)        }
{                                                       }
{*******************************************************}

unit WinUI.Navigation;

// TWUINavigationView  NavigationView native : volet d'éléments (TWUINavItem :
//                     hiérarchie par Level, pied de volet, en-têtes de section,
//                     pastilles), zone de recherche et bouton Retour natifs.
//                     Chaque élément affiche une page (TWUIPanel enfant), comme
//                     les onglets d'un TPageControl, ou navigue vers une page
//                     cadre (PageClass : TWinUIPage) dans le TWUIFrame lié (Frame).

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Graphics,
  Vcl.Controls,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop,
  WinUI.Controls,
  WinUI.Pages;

type
  // ---------------------------------------------------------------- NavigationView
  TWUINavPaneMode = (pmLeft, pmLeftCompact, pmLeftMinimal, pmTop, pmAuto);

  TWUINavigationView = class;

  TWUINavItem = class(TCollectionItem)
  private
    FCaption: string;
    FIcon: string;
    FFooter: Boolean;
    FPage: TWUIPanel;
    FPageClass: string;
    FPeer: IInspectable;
    FLevel: Integer;
    FExpanded: Boolean;
    FSelectable: Boolean;
    FBadge: Integer;
    FHeader: Boolean;
    procedure SetCaption(const Value: string);
    procedure SetHeader(const Value: Boolean);
    procedure SetBadge(const Value: Integer);
    procedure SetIcon(const Value: string);
    procedure SetFooter(const Value: Boolean);
    procedure SetPage(const Value: TWUIPanel);
    procedure SetLevel(const Value: Integer);
    function GetExpanded: Boolean;
    procedure SetExpanded(const Value: Boolean);
    procedure SetSelectable(const Value: Boolean);
    function GetNavigationView: TWUINavigationView;
    function GetParentItem: TWUINavItem;
    function GetHasChildren: Boolean;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    procedure Assign(Source: TPersistent); override;
    property Peer: IInspectable read FPeer;
    /// Élément parent (nil pour un élément racine), d'après les Level
    property ParentItem: TWUINavItem read GetParentItem;
    property HasChildren: Boolean read GetHasChildren;
    property NavigationView: TWUINavigationView read GetNavigationView;
  published
    property Caption: string read FCaption write SetCaption;
    /// Nom de symbole WinUI (Home, Mail, Setting, Document…) ou code de glyphe hexa (ex. E80F)
    property Icon: string read FIcon write SetIcon;
    /// Profondeur, comme TTreeNode.Level : 0 = élément racine, 1 = sous-élément de
    /// l'élément précédent de niveau 0, etc. (MenuItems imbriqués de WinUI)
    property Level: Integer read FLevel write SetLevel default 0;
    /// Sous-éléments dépliés (IsExpanded)
    property Expanded: Boolean read GetExpanded write SetExpanded default False;
    /// False : un clic déplie / replie seulement, sans sélectionner (SelectsOnInvoked)
    property Selectable: Boolean read FSelectable write SetSelectable default True;
    /// Pastille numérique de l'élément (InfoBadge natif) : -1 = aucune, 0 et plus =
    /// nombre affiché (ex. messages non lus) ; modifiable fenêtre ouverte
    property Badge: Integer read FBadge write SetBadge default -1;
    /// Élément placé en bas du volet (FooterMenuItems) ; pour un sous-élément,
    /// c'est l'élément racine qui compte
    property Footer: Boolean read FFooter write SetFooter default False;
    /// En-tête de section (NavigationViewItemHeader natif) : Caption seul, ni icône,
    /// ni page, ni sélection
    property Header: Boolean read FHeader write SetHeader default False;
    /// Page (TWUIPanel enfant de la NavigationView) affichée quand l'élément est sélectionné
    property Page: TWUIPanel read FPage write SetPage;
    /// Page cadre (classe TWinUIPage, ex. 'TPageClients') affichée par la navigation
    /// native dans le TWUIFrame de NavigationView.Frame quand l'élément est sélectionné
    property PageClass: string read FPageClass write FPageClass;
  end;

  TWUINavItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUINavItem;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TWUINavItem;
    property Items[Index: Integer]: TWUINavItem read GetItem; default;
  end;

  /// Item = nil : élément « Paramètres »
  TWUINavItemEvent = procedure(Sender: TObject; Item: TWUINavItem) of object;
  TWUINavSearchEvent = procedure(Sender: TObject; const AText: string) of object;

  TWUINavigationView = class(TWUICustomContainer, IWUIFrameClient)
  private
    FItems: TWUINavItems;
    FFrame: TWUIFrame;
    FSettingsPageClass: string;
    FItemIndex: Integer;
    FSettingsSelected: Boolean;
    FPaneTitle: string;
    FPaneMode: TWUINavPaneMode;
    FPaneWidth: Integer;
    FPaneToggleVisible: Boolean;
    FSettingsVisible: Boolean;
    FSettingsPage: TWUIPanel;
    FSettingsCaption: string;
    FBackButtonVisible: Boolean;
    FBackEnabled: Boolean;
    FSearchVisible: Boolean;
    FSearchHint: string;
    FSearchText: string;
    FSearchPeer: IInspectable;
    FOnChange: TNotifyEvent;
    FOnItemClick: TWUINavItemEvent;
    FOnBackRequested: TNotifyEvent;
    FOnSearchChange: TNotifyEvent;
    FOnSearchSubmit: TWUINavSearchEvent;
    FSelectingByCode: Integer;
    procedure SetItems(const Value: TWUINavItems);
    procedure SetItemIndex(const Value: Integer);
    procedure SetPaneTitle(const Value: string);
    procedure SetPaneMode(const Value: TWUINavPaneMode);
    procedure SetPaneWidth(const Value: Integer);
    procedure SetSettingsVisible(const Value: Boolean);
    procedure SetPaneToggleVisible(const Value: Boolean);
    function GetPaneOpen: Boolean;
    procedure SetPaneOpen(const Value: Boolean);
    procedure SetSettingsPage(const Value: TWUIPanel);
    procedure SetSettingsCaption(const Value: string);
    procedure ApplySettingsCaption;
    procedure SetBackButtonVisible(const Value: Boolean);
    procedure SetBackEnabled(const Value: Boolean);
    procedure SetSearchVisible(const Value: Boolean);
    procedure SetSearchHint(const Value: string);
    function GetSearchText: string;
    procedure SetSearchText(const Value: string);
    function PaneHeaderHeight: Integer; // DIP : bouton Retour, bouton du volet et recherche
    function GetActivePage: TWUIPanel;
    procedure CMDesignHitTest(var Message: TCMDesignHitTest); message CM_DESIGNHITTEST;
    function EffectivePaneWidth: Integer; // DIP
    function ItemAt(X, Y: Integer): Integer; // -2 = Paramètres, -1 = rien
    function ItemRect(Index: Integer): TRect; // pixels ; Index = -2 pour Paramètres
    procedure ShowActivePage;
    procedure SelectionChangedLive(const Args: IInspectable);
    procedure ItemInvokedLive(const Args: IInspectable);
    function ItemLevel(Index: Integer): Integer;       // Level effectif
    function ParentIndex(Index: Integer): Integer;     // -1 pour un élément racine
    function ItemHasChildren(Index: Integer): Boolean;
    function ItemIsFooter(Index: Integer): Boolean;    // Footer de l'élément racine
    function ItemShown(Index: Integer): Boolean;       // visible dans le volet (aperçu)
    function ChevronRect(Index: Integer): TRect;
    procedure SetFrame(const Value: TWUIFrame);
    /// Navigation du Frame vers la page cadre de l'élément sélectionné
    procedure NavigateSelected;
    /// Bouton Retour actif selon l'historique du Frame lié
    procedure SyncBackWithFrame;
    { IWUIFrameClient : sélection et bouton Retour suivent le Frame (retour arrière…) }
    procedure FrameNavigated(AFrame: TWUIFrame);
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure ChildrenAttached; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure AdjustClientRect(var Rect: TRect); override;
    procedure MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    /// Comme TPageControl : le designer (Structure) affiche la page d'un contrôle sélectionné
    procedure ShowControl(AControl: Vcl.Controls.TControl); override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure DetachPeer; override;
    destructor Destroy; override;
    function DesignContentOffset: TPointF; override;
    function DesignClientSize: TSizeF; override;
    function LiveClientSize(const AOuter: TSizeF): TSizeF; override;
    /// Fond des pages au designer : carte Fluent de la zone de contenu
    function DesignChildBackColor: TColor; override;
    /// Page de l'élément sélectionné (ou SettingsPage si Paramètres est sélectionné)
    property ActivePage: TWUIPanel read GetActivePage;
    /// True si l'élément "Paramètres" est sélectionné
    property SettingsSelected: Boolean read FSettingsSelected;
    /// Volet ouvert (IsPaneOpen) ; ex. bouton du volet d'une TWUITitleBar
    property PaneOpen: Boolean read GetPaneOpen write SetPaneOpen;
    /// Texte de la zone de recherche du volet (SearchVisible)
    property SearchText: string read GetSearchText write SetSearchText;
  published
    /// Occupe la fiche par défaut ; la valeur par défaut déclarée permet de
    /// garder alNone au rechargement du DFM
    property Align default alClient;
    property ItemIndex: Integer read FItemIndex write SetItemIndex default 0;
    property Items: TWUINavItems read FItems write SetItems;
    property PaneMode: TWUINavPaneMode read FPaneMode write SetPaneMode default pmLeft;
    /// Bouton « hamburger » de la NavigationView (False si la TWUITitleBar en affiche un)
    property PaneToggleVisible: Boolean read FPaneToggleVisible write SetPaneToggleVisible default True;
    property PaneTitle: string read FPaneTitle write SetPaneTitle;
    property PaneWidth: Integer read FPaneWidth write SetPaneWidth default 240;
    property SettingsPage: TWUIPanel read FSettingsPage write SetSettingsPage;
    /// Frame (TWUIFrame) où les éléments à PageClass affichent leur page cadre ; lié,
    /// le bouton Retour natif suit son historique (BackEnabled) et y revient, et la
    /// sélection suit la page affichée
    property Frame: TWUIFrame read FFrame write SetFrame;
    /// Page cadre (classe TWinUIPage) de l'élément « Paramètres », affichée dans Frame
    property SettingsPageClass: string read FSettingsPageClass write FSettingsPageClass;
    /// Libellé de l'élément « Paramètres » ; vide : celui de WinUI, dans la langue
    /// de Windows (une application dans une autre langue le remplace ici)
    property SettingsCaption: string read FSettingsCaption write SetSettingsCaption;
    /// Bouton Retour natif en haut du volet (IsBackButtonVisible) ; BackEnabled
    /// l'active (ex. historique non vide), OnBackRequested signale le clic. Frame lié :
    /// le retour dans son historique est fait après OnBackRequested, sauf si celui-ci a
    /// déjà navigué
    property BackButtonVisible: Boolean read FBackButtonVisible write SetBackButtonVisible default False;
    property BackEnabled: Boolean read FBackEnabled write SetBackEnabled default False;
    /// Zone de recherche native du volet (NavigationView.AutoSuggestBox) ;
    /// OnSearchChange à chaque saisie, OnSearchSubmit à la validation (Entrée, loupe)
    property SearchVisible: Boolean read FSearchVisible write SetSearchVisible default False;
    property SearchHint: string read FSearchHint write SetSearchHint;
    property SettingsVisible: Boolean read FSettingsVisible write SetSettingsVisible default True;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Clic sur un élément du volet (ItemInvoked natif), sélectionnable ou non :
    /// un élément Selectable = False (ex. « À propos » en pied de volet) ne change
    /// pas la page mais est signalé ici. Item = nil pour « Paramètres ».
    property OnItemClick: TWUINavItemEvent read FOnItemClick write FOnItemClick;
    property OnBackRequested: TNotifyEvent read FOnBackRequested write FOnBackRequested;
    property OnSearchChange: TNotifyEvent read FOnSearchChange write FOnSearchChange;
    property OnSearchSubmit: TWUINavSearchEvent read FOnSearchSubmit write FOnSearchSubmit;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  System.Character,
  Vcl.Forms,
  System.Win.WinRT,
  WinUI.Xaml.Lang;

const
  // Textes visibles des aperçus : EN / FR / DE / JA
  sSettings: TXamlText = (EN: 'Settings'; FR: 'Paramètres'; DE: 'Einstellungen'; JA: '設定');
  sHintAddPage: TXamlText = (
    EN: 'Right-click > "Add page"';
    FR: 'Clic droit > "Ajouter une page"';
    DE: 'Rechtsklick > "Seite hinzufügen"';
    JA: '右クリック > [ページの追加]');

{ TWUINavItem }

constructor TWUINavItem.Create(Collection: TCollection);
begin
  FSelectable := True;
  FBadge := -1;
  inherited;
end;

procedure TWUINavItem.Assign(Source: TPersistent);
begin
  if Source is TWUINavItem then
  begin
    FCaption := TWUINavItem(Source).Caption;
    FIcon := TWUINavItem(Source).Icon;
    FFooter := TWUINavItem(Source).Footer;

    FLevel := TWUINavItem(Source).Level;
    FExpanded := TWUINavItem(Source).Expanded;
    FSelectable := TWUINavItem(Source).Selectable;
    FBadge := TWUINavItem(Source).Badge;
    FHeader := TWUINavItem(Source).Header;
    Page := TWUINavItem(Source).Page;   // FreeNotification
    FPageClass := TWUINavItem(Source).PageClass;
    Changed(True);
  end
  else
    inherited;
end;

function TWUINavItem.GetNavigationView: TWUINavigationView;
begin
  if (Collection <> nil) and (Collection.Owner is TWUINavigationView) then
    Result := TWUINavigationView(Collection.Owner)
  else
    Result := nil;
end;

function TWUINavItem.GetParentItem: TWUINavItem;
var
  Nav: TWUINavigationView;
  P: Integer;
begin
  Result := nil;
  Nav := NavigationView;
  if Nav <> nil then
  begin
    P := Nav.ParentIndex(Index);
    if P >= 0 then
      Result := Nav.Items[P];
  end;
end;

function TWUINavItem.GetHasChildren: Boolean;
begin
  Result := (NavigationView <> nil) and NavigationView.ItemHasChildren(Index);
end;

// Level, Footer, Icon : structure du volet (NavigationView recréée à l'exécution)
procedure TWUINavItem.SetLevel(const Value: Integer);
begin
  FLevel := Max(0, Value);
  Changed(True);
end;

// À l'exécution, l'état vient du NavigationViewItem (l'utilisateur déplie / replie)
function TWUINavItem.GetExpanded: Boolean;
begin
  Result := FExpanded;
  if FPeer <> nil then
    try
      Result := (FPeer as INavigationViewItem2).IsExpanded;
    except
      // fenêtre fermée : dernière valeur connue
    end;
end;

procedure TWUINavItem.SetExpanded(const Value: Boolean);
begin
  FExpanded := Value;
  var Item: INavigationViewItem2;
  if Supports(FPeer, INavigationViewItem2, Item) then   // pas un en-tête
    Item.IsExpanded := Value;
  Changed(False);
end;

procedure TWUINavItem.SetSelectable(const Value: Boolean);
begin
  FSelectable := Value;
  if FPeer <> nil then
    (FPeer as INavigationViewItem2).SelectsOnInvoked := Value;
  Changed(False);
end;

function TWUINavItem.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

procedure TWUINavItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  if FPeer <> nil then
    (FPeer as IContentControl).Content := WUIBoxString(Value);
  Changed(False);
end;

// Fenêtre ouverte : la pastille de l'élément natif est créée, modifiée ou retirée
// sans recréer la NavigationView
procedure TWUINavItem.SetBadge(const Value: Integer);
var
  Item: INavigationViewItem3;
  B: IInfoBadge;
begin
  FBadge := System.Math.Max(-1, Value);
  if (FPeer <> nil) and Supports(FPeer, INavigationViewItem3, Item) then
  begin
    B := Item.InfoBadge;
    if FBadge < 0 then
      Item.InfoBadge := nil
    else if B <> nil then
      B.Value := FBadge
    else
      Item.InfoBadge := WUILoadXaml('<InfoBadge ' + WUI_XMLNS +
        ' Value="' + IntToStr(FBadge) + '"/>') as IInfoBadge;
  end
  else
    Changed(False);
end;

procedure TWUINavItem.SetHeader(const Value: Boolean);
begin
  FHeader := Value;
  Changed(True);
end;

procedure TWUINavItem.SetFooter(const Value: Boolean);
begin
  FFooter := Value;
  Changed(True);
end;

procedure TWUINavItem.SetIcon(const Value: string);
begin
  FIcon := Value;
  Changed(True);
end;

procedure TWUINavItem.SetPage(const Value: TWUIPanel);
var
  Nav: TWUINavigationView;
begin
  if FPage = Value then
    Exit;
  Nav := TWUINavigationView(Collection.Owner);
  if FPage <> nil then
    FPage.RemoveFreeNotification(Nav);
  FPage := Value;
  if FPage <> nil then
    FPage.FreeNotification(Nav);
  Changed(False);
end;

{ TWUINavItems }

function TWUINavItems.Add: TWUINavItem;
begin
  Result := TWUINavItem(inherited Add);
end;

function TWUINavItems.GetItem(Index: Integer): TWUINavItem;
begin
  Result := TWUINavItem(inherited Items[Index]);
end;

// Item = nil : élément ajouté, supprimé ou déplacé, ou Level / Footer / Icon changé.
// À l'exécution, la NavigationView est alors régénérée : ses éléments (et leur Tag,
// l'index) suivent la collection.
procedure TWUINavItems.Update(Item: TCollectionItem);
var
  Nav: TWUINavigationView;
begin
  inherited;
  Nav := TWUINavigationView(Owner);
  if csLoading in Nav.ComponentState then
    Exit;
  if (Item = nil) and Nav.IsLive then
  begin
    if Nav.FItemIndex >= Count then
      Nav.FItemIndex := Count - 1;
    Nav.RecreatePeer;
  end;
  Nav.ShowActivePage;
  Nav.Invalidate;
end;

{ TWUINavigationView }

type
  TWUINavSelectionHandler = class(TInterfacedObject,
    TypedEventHandler_2__INavigationView__INavigationViewSelectionChangedEventArgs)
  private
    FOwner: TWUINavigationView;
    FAlive: IWUIAlive;
  public
    constructor Create(AOwner: TWUINavigationView);
    procedure Invoke(sender: INavigationView; args: INavigationViewSelectionChangedEventArgs); safecall;
  end;

constructor TWUINavSelectionHandler.Create(AOwner: TWUINavigationView);
begin
  inherited Create;
  FOwner := AOwner;
  FAlive := AOwner.Alive;
end;

procedure TWUINavSelectionHandler.Invoke(sender: INavigationView; args: INavigationViewSelectionChangedEventArgs);
begin
  if not FAlive.IsAlive then
    Exit;
  try
    FOwner.SelectionChangedLive(args);
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

type
  TWUINavBackHandler = class(TWUIProcHandler,
    TypedEventHandler_2__INavigationView__INavigationViewBackRequestedEventArgs)
  public
    procedure Invoke(sender: INavigationView; args: INavigationViewBackRequestedEventArgs); safecall;
  end;

  // Recherche du volet : seules les saisies de l'utilisateur comptent
  TWUINavSearchTextHandler = class(TWUIProcHandler,
    TypedEventHandler_2__IAutoSuggestBox__IAutoSuggestBoxTextChangedEventArgs)
  public
    procedure Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxTextChangedEventArgs); safecall;
  end;

  TWUINavSearchSubmitHandler = class(TWUIProcHandler<string>,
    TypedEventHandler_2__IAutoSuggestBox__IAutoSuggestBoxQuerySubmittedEventArgs)
  public
    procedure Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxQuerySubmittedEventArgs); safecall;
  end;

procedure TWUINavBackHandler.Invoke(sender: INavigationView; args: INavigationViewBackRequestedEventArgs);
begin
  Fire;
end;

procedure TWUINavSearchTextHandler.Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxTextChangedEventArgs);
begin
  if args.Reason = AutoSuggestionBoxTextChangeReason.UserInput then
    Fire;
end;

procedure TWUINavSearchSubmitHandler.Invoke(sender: IAutoSuggestBox; args: IAutoSuggestBoxQuerySubmittedEventArgs);
begin
  Fire(WUIHStr(args.QueryText));
end;

type
  TWUINavInvokedHandler = class(TInterfacedObject,
    TypedEventHandler_2__INavigationView__INavigationViewItemInvokedEventArgs)
  private
    FOwner: TWUINavigationView;
    FAlive: IWUIAlive;
  public
    constructor Create(AOwner: TWUINavigationView);
    procedure Invoke(sender: INavigationView; args: INavigationViewItemInvokedEventArgs); safecall;
  end;

constructor TWUINavInvokedHandler.Create(AOwner: TWUINavigationView);
begin
  inherited Create;
  FOwner := AOwner;
  FAlive := AOwner.Alive;
end;

procedure TWUINavInvokedHandler.Invoke(sender: INavigationView; args: INavigationViewItemInvokedEventArgs);
begin
  if not FAlive.IsAlive then
    Exit;
  try
    FOwner.ItemInvokedLive(args);
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

const
  NAV_ITEM_H = 40;   // hauteur d'un élément du volet (DIP)
  NAV_ITEM_H_COMPACT = 32;   // NavigationViewItemOnLeftMinHeight en densité compacte
  NAV_TOP_H = 48;    // hauteur du volet en mode Top / ligne du bouton hamburger
  NAV_COMPACT_W = 48;

constructor TWUINavigationView.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUINavItems.Create(Self, TWUINavItem);
  FPaneWidth := 240;
  FSettingsVisible := True;
  FPaneToggleVisible := True;
  Align := alClient;
  SetBounds(0, 0, 640, 420);
end;

destructor TWUINavigationView.Destroy;
begin
  SetFrame(nil);
  // nil : Notification est encore appelée pendant inherited (pages enfants libérées)
  FreeAndNil(FItems);
  inherited;
end;

procedure TWUINavigationView.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FFrame) then
    FFrame := nil;
  if (Operation = opRemove) and (FItems <> nil) then
  begin
    for var I := 0 to FItems.Count - 1 do
      if FItems[I].FPage = AComponent then
        FItems[I].FPage := nil;
    if FSettingsPage = AComponent then
      FSettingsPage := nil;
  end;
end;

procedure TWUINavigationView.Loaded;
begin
  inherited;
  ShowActivePage;
end;

// Appelé (via les parents) quand le designer sélectionne un contrôle, ou par
// TControl.Show : affiche la page qui le contient, parents dépliés
procedure TWUINavigationView.ShowControl(AControl: Vcl.Controls.TControl);
var
  P: Integer;
begin
  if (AControl <> nil) and (AControl.Parent = Self) then
  begin
    if (AControl = FSettingsPage) and FSettingsVisible then
    begin
      if not FSettingsSelected then
      begin
        FSettingsSelected := True;
        ShowActivePage;
        Invalidate;
      end;
    end
    else
      for var I := 0 to FItems.Count - 1 do
        if FItems[I].Page = AControl then
        begin
          P := ParentIndex(I);
          while P >= 0 do
          begin
            if not FItems[P].Expanded then
              FItems[P].Expanded := True;
            P := ParentIndex(P);
          end;
          if (I <> FItemIndex) or FSettingsSelected then
            ItemIndex := I;
          Break;
        end;
  end;
  inherited;
end;

procedure TWUINavigationView.SetItems(const Value: TWUINavItems);
begin
  FItems.Assign(Value);
end;

procedure TWUINavigationView.SetItemIndex(const Value: Integer);
begin
  FItemIndex := Value;
  FSettingsSelected := False;
  if IsLive then
  begin
    if (Value >= 0) and (Value < FItems.Count) and (FItems[Value].Peer <> nil) then
    begin
      // un sous-élément n'est sélectionnable que si ses parents sont dépliés
      var P := ParentIndex(Value);
      while P >= 0 do
      begin
        if FItems[P].Peer <> nil then
          (FItems[P].Peer as INavigationViewItem2).IsExpanded := True;
        P := ParentIndex(P);
      end;
      // sélection par code (ou au chargement) : pas d'OnChange, comme TPageControl
      Inc(FSelectingByCode);
      try
        (Peer as INavigationView).SelectedItem := FItems[Value].Peer;
      finally
        Dec(FSelectingByCode);
      end;
    end;
  end
  else
  begin
    ShowActivePage;
    Invalidate;
  end;
end;

procedure TWUINavigationView.SetPaneTitle(const Value: string);
begin
  FPaneTitle := Value;
  if IsLive then
    (Peer as INavigationView2).PaneTitle := TWindowsString(Value);
  Invalidate;
end;

procedure TWUINavigationView.SetPaneMode(const Value: TWUINavPaneMode);
const
  Modes: array[TWUINavPaneMode] of NavigationViewPaneDisplayMode = (
    NavigationViewPaneDisplayMode.Left, NavigationViewPaneDisplayMode.LeftCompact,
    NavigationViewPaneDisplayMode.LeftMinimal, NavigationViewPaneDisplayMode.Top,
    NavigationViewPaneDisplayMode.Auto);
begin
  FPaneMode := Value;
  if IsLive then
    (Peer as INavigationView2).PaneDisplayMode := Modes[Value];
  Realign;
  Invalidate;
end;

procedure TWUINavigationView.SetPaneWidth(const Value: Integer);
begin
  FPaneWidth := Value;
  if IsLive then
    (Peer as INavigationView).OpenPaneLength := Value;
  Realign;
  Invalidate;
end;

procedure TWUINavigationView.SetPaneToggleVisible(const Value: Boolean);
begin
  FPaneToggleVisible := Value;
  if IsLive then
    (Peer as INavigationView).IsPaneToggleButtonVisible := Value
  else
    Invalidate;
end;

function TWUINavigationView.GetPaneOpen: Boolean;
begin
  Result := IsLive and (Peer as INavigationView).IsPaneOpen;
end;

procedure TWUINavigationView.SetPaneOpen(const Value: Boolean);
begin
  if IsLive then
    (Peer as INavigationView).IsPaneOpen := Value;
end;

procedure TWUINavigationView.SetSettingsVisible(const Value: Boolean);
begin
  FSettingsVisible := Value;
  if IsLive then
    (Peer as INavigationView).IsSettingsVisible := Value
  else
    Invalidate;
end;

procedure TWUINavigationView.SetSettingsPage(const Value: TWUIPanel);
begin
  if FSettingsPage <> nil then
    FSettingsPage.RemoveFreeNotification(Self);
  FSettingsPage := Value;
  if FSettingsPage <> nil then
    FSettingsPage.FreeNotification(Self);
  ShowActivePage;
end;

function TWUINavigationView.GetActivePage: TWUIPanel;
begin
  if FSettingsSelected then
    Result := FSettingsPage
  else if (FItemIndex >= 0) and (FItemIndex < FItems.Count) then
    Result := FItems[FItemIndex].Page
  else
    Result := nil;
end;

// Au design : page active au premier plan. À l'exécution : seule la page
// active est visible.
procedure TWUINavigationView.ShowActivePage;
var
  Active: TWUIPanel;

  procedure Apply(P: TWUIPanel);
  begin
    if (P = nil) or (P.Parent <> Self) then
      Exit;
    if IsLive then
      P.Visible := P = Active
    // seulement si elle n'est pas déjà devant : BringToFront (SetWindowPos sans
    // SWP_NOACTIVATE) vole le focus de l'inspecteur d'objets, qui applique Caption
    // à chaque frappe (une seule lettre acceptée sinon)
    else if (P = Active) and (Controls[ControlCount - 1] <> P) then
      P.BringToFront;
  end;

begin
  if csLoading in ComponentState then
    Exit;
  Active := ActivePage;
  for var I := 0 to FItems.Count - 1 do
    Apply(FItems[I].Page);
  Apply(FSettingsPage);
end;

function TWUINavigationView.XamlTag: string;
begin
  Result := 'NavigationView';
end;

procedure TWUINavigationView.WriteXamlAttributes(SB: TStringBuilder);
const
  Modes: array[TWUINavPaneMode] of string = ('Left', 'LeftCompact', 'LeftMinimal', 'Top', 'Auto');
begin
  Attr(SB, 'PaneDisplayMode', Modes[FPaneMode]);
  Attr(SB, 'OpenPaneLength', IntToStr(FPaneWidth));
  if FPaneTitle <> '' then
    Attr(SB, 'PaneTitle', FPaneTitle);
  if FBackButtonVisible then
  begin
    Attr(SB, 'IsBackButtonVisible', 'Visible');
    AttrBool(SB, 'IsBackEnabled', FBackEnabled);
  end
  else
    Attr(SB, 'IsBackButtonVisible', 'Collapsed');
  AttrBool(SB, 'AlwaysShowHeader', False);
  AttrBool(SB, 'IsSettingsVisible', FSettingsVisible);
  if not FPaneToggleVisible then
    AttrBool(SB, 'IsPaneToggleButtonVisible', False);
  // la fiche place elle-même la barre de titre WinUI (TWUITitleBar) au-dessus :
  // pas de marge automatique pour une zone de titre étendue
  AttrBool(SB, 'IsTitleBarAutoPaddingEnabled', False);
end;

{ Hiérarchie : liste plate + Level, comme les Items d'un TTreeView. Le Level
  effectif est borné à (Level du précédent + 1). }

function TWUINavigationView.ItemLevel(Index: Integer): Integer;
var
  Prev: Integer;
begin
  Prev := -1;
  Result := 0;
  for var I := 0 to Index do
  begin
    Result := Min(FItems[I].Level, Prev + 1);
    Prev := Result;
  end;
end;

function TWUINavigationView.ParentIndex(Index: Integer): Integer;
var
  L: Integer;
begin
  L := ItemLevel(Index);
  if L = 0 then
    Exit(-1);
  for var I := Index - 1 downto 0 do
    if ItemLevel(I) < L then
      Exit(I);
  Result := -1;
end;

function TWUINavigationView.ItemHasChildren(Index: Integer): Boolean;
begin
  Result := (Index + 1 < FItems.Count) and (ItemLevel(Index + 1) > ItemLevel(Index));
end;

function TWUINavigationView.ItemIsFooter(Index: Integer): Boolean;
begin
  while ParentIndex(Index) >= 0 do
    Index := ParentIndex(Index);
  Result := FItems[Index].Footer;
end;

// Aperçu : en mode Top ou compact, les sous-éléments sont dans des menus
// déroulants ; sinon ils sont visibles si tous leurs parents sont dépliés
function TWUINavigationView.ItemShown(Index: Integer): Boolean;
var
  P: Integer;
begin
  if FPaneMode in [pmTop, pmLeftCompact] then
    Exit(ItemLevel(Index) = 0);
  P := ParentIndex(Index);
  while P >= 0 do
  begin
    if not FItems[P].Expanded then
      Exit(False);
    P := ParentIndex(P);
  end;
  Result := True;
end;

procedure TWUINavigationView.WriteXamlContent(SB: TStringBuilder);

  procedure WriteChildren(AParent: Integer; AFooter: Boolean); forward;

  procedure WriteItem(I: Integer);
  var
    Sym: string;
    Glyph: Integer;
  begin
    if FItems[I].Header then
    begin
      SB.Append('<NavigationViewItemHeader');
      Attr(SB, 'x:Name', XamlName() + '__item' + IntToStr(I));
      Attr(SB, 'Content', FItems[I].Caption);
      SB.Append('/>');
      Exit;
    end;
    SB.Append('<NavigationViewItem');
    Attr(SB, 'x:Name', XamlName() + '__item' + IntToStr(I));
    Attr(SB, 'Content', FItems[I].Caption);
    Attr(SB, 'Tag', IntToStr(I));
    if not FItems[I].Selectable then
      AttrBool(SB, 'SelectsOnInvoked', False);
    if FItems[I].Expanded and ItemHasChildren(I) then
      AttrBool(SB, 'IsExpanded', True);
    SB.Append('>');
    WUIResolveIcon(FItems[I].Icon, Sym, Glyph);
    if Sym <> '' then
      SB.Append('<NavigationViewItem.Icon><SymbolIcon Symbol="').Append(Sym)
        .Append('"/></NavigationViewItem.Icon>')
    else if Glyph <> 0 then
      SB.Append('<NavigationViewItem.Icon><FontIcon Glyph="&#x').Append(IntToHex(Glyph, 4))
        .Append(';"/></NavigationViewItem.Icon>');
    if FItems[I].Badge >= 0 then
      SB.Append('<NavigationViewItem.InfoBadge><InfoBadge Value="').Append(FItems[I].Badge)
        .Append('"/></NavigationViewItem.InfoBadge>');
    if ItemHasChildren(I) then
    begin
      SB.Append('<NavigationViewItem.MenuItems>');
      WriteChildren(I, False);
      SB.Append('</NavigationViewItem.MenuItems>');
    end;
    SB.Append('</NavigationViewItem>');
  end;

  // Enfants directs de AParent (-1 : éléments racines du haut ou du pied)
  procedure WriteChildren(AParent: Integer; AFooter: Boolean);
  begin
    for var I := 0 to FItems.Count - 1 do
      if ParentIndex(I) = AParent then
        if (AParent >= 0) or (FItems[I].Footer = AFooter) then
          WriteItem(I);
  end;

begin
  if FSearchVisible then
  begin
    SB.Append('<NavigationView.AutoSuggestBox><AutoSuggestBox QueryIcon="Find"');
    Attr(SB, 'x:Name', XamlName() + '__search');
    if FSearchHint <> '' then
      Attr(SB, 'PlaceholderText', FSearchHint);
    if FSearchText <> '' then
      Attr(SB, 'Text', FSearchText);
    SB.Append('/></NavigationView.AutoSuggestBox>');
  end;
  SB.Append('<NavigationView.MenuItems>');
  WriteChildren(-1, False);
  SB.Append('</NavigationView.MenuItems>');
  SB.Append('<NavigationView.FooterMenuItems>');
  WriteChildren(-1, True);
  SB.Append('</NavigationView.FooterMenuItems>');
  WriteChildrenXaml(SB);
end;

procedure TWUINavigationView.PeerCreated;
begin
  (Peer as INavigationView).add_SelectionChanged(TWUINavSelectionHandler.Create(Self));
  (Peer as INavigationView).add_ItemInvoked(TWUINavInvokedHandler.Create(Self));
  (Peer as INavigationView2).add_BackRequested(TWUINavBackHandler.Create(
    procedure
    begin
      // OnBackRequested d'abord ; Frame lié : retour dans son historique (la sélection
      // suit, FrameNavigated), sauf si le gestionnaire a déjà navigué (Frame.GoBack
      // écrit avant le retour automatique) : sinon deux pages en arrière
      var Page: TObject := nil;
      var Depth := 0;
      if FFrame <> nil then
      begin
        Page := FFrame.CurrentPage;
        Depth := FFrame.BackStackDepth;
      end;
      if Assigned(FOnBackRequested) then
        FOnBackRequested(Self);
      if (FFrame <> nil) and (FFrame.CurrentPage = Page) and
         (FFrame.BackStackDepth = Depth) and FFrame.CanGoBack then
        FFrame.GoBack;
    end, Alive));
  SyncBackWithFrame;
end;

procedure TWUINavigationView.SetFrame(const Value: TWUIFrame);
begin
  if FFrame = Value then
    Exit;
  if FFrame <> nil then
  begin
    FFrame.RemoveClient(Self);
    FFrame.RemoveFreeNotification(Self);
  end;
  FFrame := Value;
  if FFrame <> nil then
  begin
    FFrame.FreeNotification(Self);
    FFrame.AddClient(Self);
  end;
end;

procedure TWUINavigationView.NavigateSelected;
var
  Name: string;
  C: TWinUIPageClass;
begin
  if (FFrame = nil) or (csDesigning in ComponentState) then
    Exit;
  if FSettingsSelected then
    Name := FSettingsPageClass
  else if (FItemIndex >= 0) and (FItemIndex < FItems.Count) then
    Name := FItems[FItemIndex].PageClass
  else
    Name := '';
  if Name = '' then
    Exit;
  C := TWUIFrame.FindPageClass(Name);
  if C = nil then
  begin
    FFrame.Navigate(Name);   // exception : page introuvable (message détaillé)
    Exit;
  end;
  // page déjà affichée (sélection qui suit un retour arrière)
  if (FFrame.CurrentPage <> nil) and (FFrame.CurrentPage.ClassType = C) then
    Exit;
  FFrame.Navigate(C);
  // navigation refusée (OnNavigatingFrom, Cancel) : l'ancienne page reste affichée, la
  // sélection revient sur son élément (après l'événement SelectionChanged en cours).
  // Pas d'après le résultat de Navigate : Frame.Navigate natif rend True même annulé.
  WUIRunLater(
    procedure
    begin
      if (FFrame <> nil) and (FFrame.CurrentPage <> nil) and (FFrame.CurrentPage.ClassType <> C) then
        FrameNavigated(FFrame);
    end, Alive);
end;

procedure TWUINavigationView.SyncBackWithFrame;
begin
  if (FFrame <> nil) and IsLive and FBackButtonVisible then
  begin
    FBackEnabled := FFrame.CanGoBack;
    (Peer as INavigationView2).IsBackEnabled := FBackEnabled;
  end;
end;

procedure TWUINavigationView.FrameNavigated(AFrame: TWUIFrame);
begin
  if AFrame <> FFrame then
    Exit;
  SyncBackWithFrame;
  if (AFrame.CurrentPage = nil) or not IsLive then
    Exit;
  // élément de la page affichée (retour arrière, navigation par code) sélectionné
  if FSettingsSelected and (FSettingsPageClass <> '') and
    (TWUIFrame.FindPageClass(FSettingsPageClass) = AFrame.CurrentPage.ClassType) then
    Exit;
  if not FSettingsSelected and (FItemIndex >= 0) and (FItemIndex < FItems.Count) and
    (TWUIFrame.FindPageClass(FItems[FItemIndex].PageClass) = AFrame.CurrentPage.ClassType) then
    Exit;
  for var I := 0 to FItems.Count - 1 do
    if (FItems[I].PageClass <> '') and
      (TWUIFrame.FindPageClass(FItems[I].PageClass) = AFrame.CurrentPage.ClassType) then
    begin
      SetItemIndex(I);
      Exit;
    end;
  if (FSettingsPageClass <> '') and
    (TWUIFrame.FindPageClass(FSettingsPageClass) = AFrame.CurrentPage.ClassType) then
  begin
    var SI := (Peer as INavigationView).SettingsItem;
    if SI <> nil then
    begin
      Inc(FSelectingByCode);
      try
        (Peer as INavigationView).SelectedItem := SI;
      finally
        Dec(FSelectingByCode);
      end;
    end;
  end;
  // page sans élément (détail ouvert depuis une page) : la sélection reste
end;

procedure TWUINavigationView.DetachPeer;
begin
  // éléments WinUI de la fenêtre fermée : plus modifiés (Caption, Expanded…)
  if FItems <> nil then
    for var I := 0 to FItems.Count - 1 do
    begin
      if FItems[I].FPeer <> nil then
        try
          FItems[I].FExpanded := FItems[I].Expanded;
        except
        end;
      FItems[I].FPeer := nil;
    end;
  if FSearchPeer <> nil then
    try
      FSearchText := GetSearchText;
    except
    end;
  FSearchPeer := nil;
  inherited;
end;

procedure TWUINavigationView.SetBackButtonVisible(const Value: Boolean);
begin
  FBackButtonVisible := Value;
  if IsLive then
  begin
    if Value then
      (Peer as INavigationView2).IsBackButtonVisible := NavigationViewBackButtonVisible.Visible
    else
      (Peer as INavigationView2).IsBackButtonVisible := NavigationViewBackButtonVisible.Collapsed;
  end
  else
    Invalidate;
end;

procedure TWUINavigationView.SetBackEnabled(const Value: Boolean);
begin
  FBackEnabled := Value;
  if IsLive then
    (Peer as INavigationView2).IsBackEnabled := Value
  else
    Invalidate;
end;

procedure TWUINavigationView.SetSearchVisible(const Value: Boolean);
begin
  if FSearchVisible = Value then
    Exit;
  FSearchVisible := Value;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUINavigationView.SetSearchHint(const Value: string);
begin
  FSearchHint := Value;
  if FSearchPeer <> nil then
    (FSearchPeer as IAutoSuggestBox).PlaceholderText := TWindowsString(Value)
  else
    Invalidate;
end;

function TWUINavigationView.GetSearchText: string;
begin
  if FSearchPeer <> nil then
    Result := WUIHStr((FSearchPeer as IAutoSuggestBox).Text)
  else
    Result := FSearchText;
end;

procedure TWUINavigationView.SetSearchText(const Value: string);
begin
  FSearchText := Value;
  if FSearchPeer <> nil then
    (FSearchPeer as IAutoSuggestBox).Text := TWindowsString(Value);
end;

// Hauteur des boutons et de la recherche en haut du volet (mode Left), au designer
function TWUINavigationView.PaneHeaderHeight: Integer;
begin
  Result := NAV_TOP_H;
  if FBackButtonVisible then
    Inc(Result, 40);
  if FSearchVisible and (FPaneMode in [pmLeft, pmAuto]) then
    Inc(Result, 44);
end;

procedure TWUINavigationView.SetSettingsCaption(const Value: string);
begin
  FSettingsCaption := Value;
  if IsLive then
    ApplySettingsCaption
  else
    Invalidate;
end;

procedure TWUINavigationView.ApplySettingsCaption;
var
  Item: IContentControl;
begin
  if (FSettingsCaption <> '') and
    Supports((Peer as INavigationView).SettingsItem, IContentControl, Item) then
  begin
    Item.Content := WUIBoxString(FSettingsCaption);
    // nom accessible : WinUI y met son propre libellé traduit
    TAutomation_AutomationProperties.SetName(Item as IDependencyObject,
      TWindowsString(FSettingsCaption));
  end;
end;

procedure TWUINavigationView.ChildrenAttached;
var
  Scope: IFrameworkElement;
begin
  Scope := Element;
  for var I := 0 to FItems.Count - 1 do
    FItems[I].FPeer := Scope.FindName(TWindowsString(XamlName() + '__item' + IntToStr(I)));
  // zone de recherche du volet : saisie de l'utilisateur et validation
  FSearchPeer := nil;
  if FSearchVisible then
  begin
    FSearchPeer := Scope.FindName(TWindowsString(XamlName() + '__search'));
    if FSearchPeer <> nil then
    begin
      (FSearchPeer as IAutoSuggestBox).add_TextChanged(TWUINavSearchTextHandler.Create(
        procedure
        begin
          FSearchText := GetSearchText;
          if Assigned(FOnSearchChange) then
            FOnSearchChange(Self);
        end, Alive));
      (FSearchPeer as IAutoSuggestBox).add_QuerySubmitted(TWUINavSearchSubmitHandler.Create(
        procedure(AText: string)
        begin
          FSearchText := AText;
          if Assigned(FOnSearchSubmit) then
            FOnSearchSubmit(Self, AText);
        end, Alive));
    end;
  end;
  ShowActivePage;
  if not FSettingsSelected then
    SetItemIndex(FItemIndex);
  // Libellé de Paramètres, et Paramètres sélectionné (vue recréée : densité,
  // éléments…) : l'élément natif n'existe qu'une fois le gabarit appliqué
  Scope.add_Loaded(TWUIRoutedHandler.Create(
    procedure
    begin
      if not IsLive then
        Exit;
      ApplySettingsCaption;
      if not FSettingsSelected then
        Exit;
      var SI := (Peer as INavigationView).SettingsItem;
      if SI = nil then
        Exit;
      Inc(FSelectingByCode);
      try
        (Peer as INavigationView).SelectedItem := SI;
      finally
        Dec(FSelectingByCode);
      end;
    end, Alive));
end;

procedure TWUINavigationView.SelectionChangedLive(const Args: IInspectable);
var
  A: INavigationViewSelectionChangedEventArgs;
  FE: IFrameworkElement;
begin
  A := Args as INavigationViewSelectionChangedEventArgs;
  if A.IsSettingsSelected then
    FSettingsSelected := True
  else
  begin
    FSettingsSelected := False;
    if Supports(A.SelectedItem, IFrameworkElement, FE) then
      FItemIndex := StrToIntDef(WUIUnboxString(FE.Tag), -1)
    else
      FItemIndex := -1;
  end;
  ShowActivePage;
  RequestLayout;
  NavigateSelected;
  // OnChange : changement par l'utilisateur seulement (comme TPageControl)
  if (FSelectingByCode = 0) and Assigned(FOnChange) then
    FOnChange(Self);
end;

// ItemInvoked natif : l'élément est retrouvé par son Tag (index dans Items)
procedure TWUINavigationView.ItemInvokedLive(const Args: IInspectable);
var
  A: INavigationViewItemInvokedEventArgs;
  A2: INavigationViewItemInvokedEventArgs2;
  FE: IFrameworkElement;
  Index: Integer;
begin
  if not Assigned(FOnItemClick) then
    Exit;
  A := Args as INavigationViewItemInvokedEventArgs;
  if A.IsSettingsInvoked then
  begin
    FOnItemClick(Self, nil);
    Exit;
  end;
  Index := -1;
  if Supports(Args, INavigationViewItemInvokedEventArgs2, A2) and
    Supports(A2.InvokedItemContainer, IFrameworkElement, FE) then
    Index := StrToIntDef(WUIUnboxString(FE.Tag), -1);
  if (Index >= 0) and (Index < FItems.Count) then
    FOnItemClick(Self, FItems[Index]);
end;

function TWUINavigationView.EffectivePaneWidth: Integer;
begin
  case FPaneMode of
    pmLeftCompact: Result := NAV_COMPACT_W;
    pmLeftMinimal, pmTop: Result := 0;
  else
    Result := FPaneWidth;
  end;
end;

function TWUINavigationView.DesignContentOffset: TPointF;
begin
  if FPaneMode in [pmTop, pmLeftMinimal] then
    Result := PointF(0, NAV_TOP_H)
  else
    Result := PointF(EffectivePaneWidth, 0);
end;

function TWUINavigationView.DesignClientSize: TSizeF;
begin
  Result := inherited DesignClientSize;
end;

function TWUINavigationView.LiveClientSize(const AOuter: TSizeF): TSizeF;
var
  FE: IFrameworkElement;
begin
  if Supports(ChildHost, IFrameworkElement, FE) and (FE.ActualWidth > 0) and (FE.ActualHeight > 0) then
    Result := TSizeF.Create(FE.ActualWidth, FE.ActualHeight)
  else
  begin
    var O := DesignContentOffset;
    Result := TSizeF.Create(Max(0, AOuter.Width - O.X), Max(0, AOuter.Height - O.Y));
  end;
end;

procedure TWUINavigationView.AdjustClientRect(var Rect: TRect);
var
  O: TPointF;
begin
  inherited;
  O := DesignContentOffset;
  Inc(Rect.Left, Sc(Round(O.X)));
  Inc(Rect.Top, Sc(Round(O.Y)));
end;

// Rectangle (pixels) d'un élément du volet ; Index = -2 pour "Paramètres"
function TWUINavigationView.ItemRect(Index: Integer): TRect;
var
  Top, Bottom, N, Pos, W, IH: Integer;
begin
  Result := TRect.Empty;
  if FPaneMode = pmTop then
  begin
    // éléments à l'horizontale, Paramètres à droite
    if Index = -2 then
      Exit(Rect(ClientWidth - Sc(48), Sc(4), ClientWidth - Sc(4), Sc(44)));
    Pos := Sc(16);
    for var I := 0 to FItems.Count - 1 do
    begin
      if not ItemShown(I) then
        Continue;
      W := Sc(32) + Canvas.TextWidth(FItems[I].Caption) + Sc(16);
      if I = Index then
        Exit(Rect(Pos, Sc(4), Pos + W, Sc(44)));
      Inc(Pos, W + Sc(4));
    end;
    Exit;
  end;
  if FPaneMode = pmLeftMinimal then
    Exit;
  W := Sc(EffectivePaneWidth);
  Top := Sc(PaneHeaderHeight);
  IH := Sc(IfThen(IsCompact, NAV_ITEM_H_COMPACT, NAV_ITEM_H));
  Bottom := ClientHeight - Sc(4);
  if FSettingsVisible then
  begin
    if Index = -2 then
      Exit(Rect(Sc(4), Bottom - IH, W - Sc(4), Bottom));
    Dec(Bottom, IH);
  end;
  // éléments du haut (sous-éléments dépliés compris)
  N := 0;
  for var I := 0 to FItems.Count - 1 do
    if not ItemIsFooter(I) and ItemShown(I) then
    begin
      if I = Index then
        Exit(Rect(Sc(4), Top + N * IH, W - Sc(4), Top + (N + 1) * IH));
      Inc(N);
    end;
  // éléments du pied, empilés au-dessus de Paramètres
  N := 0;
  for var I := FItems.Count - 1 downto 0 do
    if ItemIsFooter(I) and ItemShown(I) then
    begin
      Inc(N);
      if I = Index then
        Exit(Rect(Sc(4), Bottom - N * IH, W - Sc(4), Bottom - (N - 1) * IH));
    end;
end;

// Chevron de dépliage d'un élément parent (aperçu), vide sinon
function TWUINavigationView.ChevronRect(Index: Integer): TRect;
var
  IR: TRect;
begin
  Result := TRect.Empty;
  if (Index < 0) or (FPaneMode in [pmTop, pmLeftCompact]) or not ItemHasChildren(Index) then
    Exit;
  IR := ItemRect(Index);
  if not IR.IsEmpty then
    Result := Rect(IR.Right - Sc(36), IR.Top, IR.Right - Sc(4), IR.Bottom);
end;

function TWUINavigationView.ItemAt(X, Y: Integer): Integer;
begin
  if FSettingsVisible and ItemRect(-2).Contains(Point(X, Y)) then
    Exit(-2);
  for var I := 0 to FItems.Count - 1 do
    if ItemRect(I).Contains(Point(X, Y)) then
      Exit(I);
  Result := -1;
end;

procedure TWUINavigationView.CMDesignHitTest(var Message: TCMDesignHitTest);
begin
  // Au designer, un clic sur un élément du volet sélectionne sa page
  if ItemAt(Message.XPos, Message.YPos) <> -1 then
    Message.Result := 1
  else
    inherited;
end;

procedure TWUINavigationView.MouseDown(Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
var
  I: Integer;
  F: TCustomForm;
begin
  inherited;
  if not (csDesigning in ComponentState) or (Button <> mbLeft) then
    Exit;
  I := ItemAt(X, Y);
  if I = -1 then
    Exit;
  if (I >= 0) and ChevronRect(I).Contains(Point(X, Y)) then
    // chevron : déplie / replie au designer, sans changer de page
    FItems[I].Expanded := not FItems[I].Expanded
  else if I = -2 then
  begin
    FSettingsSelected := True;
    ShowActivePage;
    Invalidate;
  end
  else
    ItemIndex := I;
  F := GetParentForm(Self);
  if (F <> nil) and (F.Designer <> nil) then
    F.Designer.Modified;
end;

procedure TWUINavigationView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);

  procedure PaintGlyph(const AIcon: string; GR: TRect; Color: TColor);
  var
    Sym: string;
    Glyph: Integer;
  begin
    WUIResolveIcon(AIcon, Sym, Glyph);
    if Glyph = 0 then
      Exit;
    C.Brush.Style := bsClear;
    C.Font.Name := 'Segoe Fluent Icons';
    C.Font.Height := -Sc(16);
    C.Font.Style := [];
    C.Font.Color := Color;
    var S := Char.ConvertFromUtf32(Glyph);   // paire de substituts au-delà de $FFFF
    DrawText(C.Handle, PChar(S), Length(S), GR, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  end;

  procedure PaintGlyphCode(G: Integer; GR: TRect);
  begin
    C.Brush.Style := bsClear;
    C.Font.Name := 'Segoe Fluent Icons';
    C.Font.Height := -Sc(12);
    C.Font.Style := [];
    C.Font.Color := clFluentTextSec;
    var S := Char(G);
    DrawText(C.Handle, PChar(S), 1, GR, DT_CENTER or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
  end;

  procedure PaintItem(Index: Integer; const ACaption, AIcon: string; Selected: Boolean);
  var
    IR, GR, TR, CR: TRect;
    Indent: Integer;
  begin
    IR := ItemRect(Index);
    if IR.IsEmpty then
      Exit;
    // en-tête de section : libellé seul
    if (Index >= 0) and FItems[Index].Header then
    begin
      if FPaneMode <> pmLeftCompact then
        PaintText(C, Rect(IR.Left + Sc(12), IR.Top, IR.Right, IR.Bottom), ACaption, clFluentText, 14, True);
      Exit;
    end;
    if Selected then
    begin
      PaintBox(C, IR, clFluentChecked, clFluentChecked);
      C.Brush.Color := clFluentAccent;
      C.Pen.Color := clFluentAccent;
      if FPaneMode = pmTop then
        C.RoundRect(IR.Left + IR.Width div 2 - Sc(8), IR.Bottom - Sc(3), IR.Left + IR.Width div 2 + Sc(8), IR.Bottom, Sc(3), Sc(3))
      else
        C.RoundRect(IR.Left, IR.Top + Sc(12), IR.Left + Sc(3), IR.Bottom - Sc(12), Sc(3), Sc(3));
    end;
    // retrait des sous-éléments (volet ouvert)
    Indent := 0;
    if (Index >= 0) and not (FPaneMode in [pmTop, pmLeftCompact]) then
      Indent := Sc(28) * ItemLevel(Index);
    GR := Rect(IR.Left + Sc(8) + Indent, IR.Top, IR.Left + Sc(32) + Indent, IR.Bottom);
    PaintGlyph(AIcon, GR, clFluentText);
    if (FPaneMode <> pmLeftCompact) then
    begin
      TR := Rect(GR.Right + Sc(8), IR.Top, IR.Right - Sc(4), IR.Bottom);
      CR := ChevronRect(Index);
      if not CR.IsEmpty then
      begin
        TR.Right := CR.Left;
        // chevron vers le bas (replié) ou vers le haut (déplié), comme WinUI
        if FItems[Index].Expanded then
          PaintGlyphCode($E70E, CR)
        else
          PaintGlyphCode($E70D, CR);
      end;
      PaintText(C, TR, ACaption, clFluentText);
    end;
  end;

var
  Content: TRect;
  O: TPointF;
begin
  // fond du volet
  C.Brush.Style := bsSolid;
  C.Brush.Color := clFluentSelected;
  C.FillRect(R);
  // zone de contenu
  O := DesignContentOffset;
  Content := Rect(R.Left + Sc(Round(O.X)), R.Top + Sc(Round(O.Y)), R.Right, R.Bottom);
  PaintBox(C, Rect(Content.Left, Content.Top, Content.Right + Sc(8), Content.Bottom + Sc(8)),
    clFluentCard, clFluentStroke, 8);
  // hamburger + titre
  if FPaneMode <> pmTop then
  begin
    // bouton Retour au-dessus du bouton du volet, comme WinUI
    var Y0 := 0;
    if FBackButtonVisible then
    begin
      PaintGlyph('Back', Rect(Sc(4), 0, Sc(44), Sc(40)), IfThen(FBackEnabled, clFluentText, clFluentTextHint));
      Y0 := Sc(40);
    end;
    PaintGlyph('GlobalNavigationButton', Rect(Sc(4), Y0, Sc(44), Y0 + Sc(NAV_TOP_H)), clFluentText);
    if (FPaneTitle <> '') and (FPaneMode in [pmLeft, pmAuto]) then
      PaintText(C, Rect(Sc(52), Y0, Sc(FPaneWidth), Y0 + Sc(NAV_TOP_H)), FPaneTitle, clFluentText, 14, True);
    // zone de recherche du volet
    if FSearchVisible and (FPaneMode in [pmLeft, pmAuto]) then
    begin
      var SR := Rect(Sc(16), Y0 + Sc(NAV_TOP_H) + Sc(4), Sc(FPaneWidth) - Sc(16), Y0 + Sc(NAV_TOP_H) + Sc(36));
      PaintBox(C, SR, clFluentFill, clFluentStroke);
      PaintText(C, Rect(SR.Left + Sc(10), SR.Top, SR.Right - Sc(28), SR.Bottom), FSearchHint, clFluentTextHint);
      PaintGlyph('Find', Rect(SR.Right - Sc(28), SR.Top, SR.Right - Sc(4), SR.Bottom), clFluentTextSec);
    end;
  end;
  for var I := 0 to FItems.Count - 1 do
    PaintItem(I, FItems[I].Caption, FItems[I].Icon, (I = FItemIndex) and not FSettingsSelected);
  if FSettingsVisible then
    PaintItem(-2, IfThen(FSettingsCaption <> '', FSettingsCaption, XT(sSettings)), 'Setting', FSettingsSelected);
  if (FItems.Count = 0) and (csDesigning in ComponentState) then
    PaintPlaceholder(C, Content, XT(sHintAddPage), 14);
end;

{ Hôte de conception : fond des pages }

// Pages posées sur la zone de contenu (carte Fluent)
function TWUINavigationView.DesignChildBackColor: TColor;
begin
  Result := clFluentCard;
end;

initialization
  RegisterClasses([TWUINavigationView]);

end.
