{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Collection moderne : TWUIItemsView                  }
{                                                       }
{*******************************************************}

unit WinUI.ItemsView;

{
  TWUIItemsView est l'ItemsView du Windows App SDK : une collection affichée
  avec une disposition native (StackLayout, UniformGridLayout, LinedFlowLayout)
  et un modèle d'élément (DataTemplate dont la racine est un ItemContainer).

  Comme pour TWUIListView, les éléments (TWUIViewItem) sont des TCollectionItem
  édités dans l'inspecteur. À l'exécution, chacun est un PropertySet (Caption,
  Description, Glyph, Image) lié au modèle par « Binding [Caption] ». Les
  PropertySet sont rangés dans la collection Items d'un ItemsControl caché, qui
  sert d'ItemsSource observable : ajouts et suppressions sont vus par l'ItemsView.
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
  WinUI.Controls,
  WinUI.Extras;

type
  TWUIItemsView = class;

  /// Élément d'un TWUIItemsView
  TWUIViewItem = class(TCollectionItem)
  private
    FCaption: string;
    FDescription: string;
    FIcon: string;
    FImageSource: string;
    FPicture: TPicture;
    FTag: NativeInt;
    FData: Pointer;
    FPeer: IInspectable;
    FImageDirty: Boolean;   // image ou icône à recalculer (UpdatePeer)
    // sélection hors affichage (SavePeerState l'enregistre, PeerCreated la repose)
    FSelected: Boolean;
    procedure SetCaption(const Value: string);
    procedure SetDescription(const Value: string);
    procedure SetIcon(const Value: string);
    procedure SetImageSource(const Value: string);
    procedure SetPicture(const Value: TPicture);
    procedure PictureChanged(Sender: TObject);
    function GetSelected: Boolean;
    procedure SetSelected(const Value: Boolean);
    procedure UpdatePeer;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    function ItemsView: TWUIItemsView;
    property Data: Pointer read FData write FData;
    /// Objet de données WinUI (PropertySet), nil hors exécution
    property Peer: IInspectable read FPeer;
    property Selected: Boolean read GetSelected write SetSelected;
  published
    property Caption: string read FCaption write SetCaption;
    property Description: string read FDescription write SetDescription;
    /// Nom de symbole WinUI (Mail, Document…) ou code de glyphe hexa
    property Icon: string read FIcon write SetIcon;
    /// Image : fichier (relatif au dossier de l'exe) ou adresse http(s) ;
    /// Picture est prioritaire
    property ImageSource: string read FImageSource write SetImageSource;
    property Picture: TPicture read FPicture write SetPicture;
    property Tag: NativeInt read FTag write FTag default 0;
  end;

  TWUIViewItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUIViewItem;
  protected
    procedure Update(Item: TCollectionItem); override;
    procedure Notify(Item: TCollectionItem; Action: TCollectionNotification); override;
  public
    function Add: TWUIViewItem; overload;
    function Add(const ACaption: string; const ADescription: string = '';
      const AImageSource: string = ''; const AIcon: string = ''): TWUIViewItem; overload;
    property Items[Index: Integer]: TWUIViewItem read GetItem; default;
  end;

  /// Disposition native : pile, grille uniforme, lignes de hauteur fixe (photos)
  TWUIItemsLayout = (ilStack, ilUniformGrid, ilLinedFlow);
  /// Modèle prêt à l'emploi : ligne (icône + textes), carte (image + textes),
  /// tuile (icône ou image centrée + titre), photo (image + titre en surimpression)
  TWUIItemTemplateKind = (itRow, itCard, itTile, itPhoto);
  TWUIItemsViewSelectionMode = (smNone, smSingle, smMultiple, smExtended);
  TWUIViewItemEvent = procedure(Sender: TObject; Item: TWUIViewItem) of object;

  /// Collection moderne (ItemsView) : disposition et modèle d'élément natifs
  TWUIItemsView = class(TWUIControl)
  private
    FItems: TWUIViewItems;
    FLayout: TWUIItemsLayout;
    FItemTemplate: TWUIItemTemplateKind;
    FItemTemplateXaml: TStrings;
    FItemWidth: Integer;
    FItemHeight: Integer;
    FSpacing: Integer;
    FSelectionMode: TWUIItemsViewSelectionMode;
    FIsItemInvokedEnabled: Boolean;
    FSourceOwner: IInspectable;   // ItemsControl caché dont Items sert d'ItemsSource
    FLookup: TDictionary<Pointer, TWUIViewItem>;
    // comme TWUIListView : ajouts / suppressions différés (BeginUpdate) ou déjà
    // reportés un à un dans la collection WinUI
    FSyncPending: Boolean;
    FIncremental: Boolean;
    FOnItemInvoked: TWUIViewItemEvent;
    FOnChange: TNotifyEvent;
    // abonnements de PeerCreated, retirés par DetachPeer
    FInvokedToken, FSelectionToken: Winapi.CommonTypes.EventRegistrationToken;
    procedure SetItems(const Value: TWUIViewItems);
    procedure SetLayout(const Value: TWUIItemsLayout);
    procedure SetItemTemplate(const Value: TWUIItemTemplateKind);
    procedure SetItemTemplateXaml(const Value: TStrings);
    procedure SetItemWidth(const Value: Integer);
    procedure SetItemHeight(const Value: Integer);
    procedure SetSpacing(const Value: Integer);
    procedure SetSelectionMode(const Value: TWUIItemsViewSelectionMode);
    procedure SetIsItemInvokedEnabled(const Value: Boolean);
    procedure TemplateXamlChanged(Sender: TObject);
    procedure LayoutChanged;
    function LayoutXaml: string;
    function TemplateXaml: string;
    function Source: IInspectable;
    procedure Rebuild;
    procedure ItemChanged(Item: TWUIViewItem);
    procedure ItemAdded(Item: TWUIViewItem);
    procedure ItemRemoved(Item: TWUIViewItem);
    procedure CreateItemPeer(Item: TWUIViewItem);
    function ItemFromPeer(const APeer: IInspectable): TWUIViewItem;
    function GetSelectedItem: TWUIViewItem;
    function GetCurrentItemIndex: Integer;
    procedure ApplySelectionToPeer;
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
    procedure Select(AIndex: Integer);
    procedure Deselect(AIndex: Integer);
    function IsSelected(AIndex: Integer): Boolean;
    procedure SelectAll;
    procedure DeselectAll;
    /// Fait défiler jusqu'à l'élément
    procedure BringIntoView(AIndex: Integer);
    /// Élément ayant le focus (-1 : aucun)
    property CurrentItemIndex: Integer read GetCurrentItemIndex;
    /// Premier élément sélectionné (nil : aucun)
    property SelectedItem: TWUIViewItem read GetSelectedItem;
  published
    property Items: TWUIViewItems read FItems write SetItems;
    /// Clic ou Entrée sur un élément → OnItemInvoked (natif : False)
    property IsItemInvokedEnabled: Boolean read FIsItemInvokedEnabled
      write SetIsItemInvokedEnabled default False;
    /// Hauteur des éléments (grille : MinItemHeight ; lignes : LineHeight ;
    /// 0 : selon le contenu)
    property ItemHeight: Integer read FItemHeight write SetItemHeight default 0;
    property ItemTemplate: TWUIItemTemplateKind read FItemTemplate write SetItemTemplate default itRow;
    /// Modèle personnalisé : contenu XAML de l'ItemContainer, lié au PropertySet
    /// de l'élément ({Binding [Caption]}, [Description], [Glyph], [Image]) ;
    /// remplace ItemTemplate s'il est renseigné
    property ItemTemplateXaml: TStrings read FItemTemplateXaml write SetItemTemplateXaml;
    /// Largeur des éléments des modèles carte, tuile et photo (grille : MinItemWidth)
    property ItemWidth: Integer read FItemWidth write SetItemWidth default 160;
    property Layout: TWUIItemsLayout read FLayout write SetLayout default ilStack;
    property SelectionMode: TWUIItemsViewSelectionMode read FSelectionMode
      write SetSelectionMode default smSingle;
    /// Espace entre les éléments
    property Spacing: Integer read FSpacing write SetSpacing default 8;
    /// Sélection changée
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnItemInvoked: TWUIViewItemEvent read FOnItemInvoked write FOnItemInvoked;
  end;

implementation

uses
  System.Math,
  System.StrUtils,
  System.Win.WinRT,
  System.Win.ComObj,
  Winapi.Foundation.Collections,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop,
  WinUI.Layout,
  WinUI.Xaml.Lang;

const
  // texte de l'aperçu de conception (EN/FR/DE/JA)
  sItemsViewEmpty: TXamlText = (EN: 'ItemsView: Items'; FR: 'ItemsView : Items';
    DE: 'ItemsView: Items'; JA: 'ItemsView: Items');

type
  TItemInvokedHandler = class(TWUIProcHandler<IInspectable>, TypedEventHandler_2__IItemsView__IItemsViewItemInvokedEventArgs)
  public
    procedure Invoke(sender: IItemsView; args: IItemsViewItemInvokedEventArgs); safecall;
  end;

  TItemsSelectionHandler = class(TWUIProcHandler, TypedEventHandler_2__IItemsView__IItemsViewSelectionChangedEventArgs)
  public
    procedure Invoke(sender: IItemsView; args: IItemsViewSelectionChangedEventArgs); safecall;
  end;

procedure TItemInvokedHandler.Invoke(sender: IItemsView; args: IItemsViewItemInvokedEventArgs);
begin
  Fire(args.InvokedItem);
end;

procedure TItemsSelectionHandler.Invoke(sender: IItemsView; args: IItemsViewSelectionChangedEventArgs);
begin
  Fire;
end;

{ TWUIViewItem }

constructor TWUIViewItem.Create(Collection: TCollection);
begin
  FPicture := TPicture.Create;
  FPicture.OnChange := PictureChanged;
  FImageDirty := True;
  inherited;
end;

destructor TWUIViewItem.Destroy;
begin
  FreeAndNil(FPicture);
  inherited;
end;

procedure TWUIViewItem.Assign(Source: TPersistent);
begin
  if Source is TWUIViewItem then
  begin
    FCaption := TWUIViewItem(Source).FCaption;
    FDescription := TWUIViewItem(Source).FDescription;
    FIcon := TWUIViewItem(Source).FIcon;
    FImageSource := TWUIViewItem(Source).FImageSource;
    FTag := TWUIViewItem(Source).FTag;
    FPicture.Assign(TWUIViewItem(Source).FPicture);
    FImageDirty := True;
    Changed(False);
  end
  else
    inherited;
end;

function TWUIViewItem.GetDisplayName: string;
begin
  if FCaption <> '' then
    Result := FCaption
  else
    Result := inherited GetDisplayName;
end;

function TWUIViewItem.ItemsView: TWUIItemsView;
begin
  if (Collection <> nil) and (Collection.Owner is TWUIItemsView) then
    Result := TWUIItemsView(Collection.Owner)
  else
    Result := nil;
end;

procedure TWUIViewItem.SetCaption(const Value: string);
begin
  FCaption := Value;
  Changed(False);
end;

procedure TWUIViewItem.SetDescription(const Value: string);
begin
  FDescription := Value;
  Changed(False);
end;

procedure TWUIViewItem.SetIcon(const Value: string);
begin
  FIcon := Value;
  FImageDirty := True;
  Changed(False);
end;

procedure TWUIViewItem.SetImageSource(const Value: string);
begin
  FImageSource := Value;
  FImageDirty := True;
  Changed(False);
end;

procedure TWUIViewItem.SetPicture(const Value: TPicture);
begin
  FPicture.Assign(Value);
end;

procedure TWUIViewItem.PictureChanged(Sender: TObject);
begin
  FImageDirty := True;
  Changed(False);
end;

// Valeurs liées au modèle : Caption, Description, Glyph (caractère), Image. L'image
// n'est décodée de nouveau que si elle (ou l'icône) a changé.
procedure TWUIViewItem.UpdatePeer;
var
  G: Integer;
  Img: IInspectable;
begin
  if FPeer = nil then
    Exit;
  WUIPropSet(FPeer, 'Caption', FCaption);
  WUIPropSet(FPeer, 'Description', FDescription);
  if not FImageDirty then
    Exit;
  FImageDirty := False;
  G := WUIIconGlyph(FIcon);
  if G <> 0 then
    WUIPropSet(FPeer, 'Glyph', Char(G))
  else
    WUIPropSetObj(FPeer, 'Glyph', nil);
  Img := WUIImageSourceFromPicture(FPicture);
  if Img = nil then
    Img := WUIImageSourceFromSource(Trim(FImageSource));
  WUIPropSetObj(FPeer, 'Image', Img);
  // modèles intégrés : l'icône ne s'affiche qu'à défaut d'image
  if (G <> 0) and (Img = nil) then
    WUIPropSet(FPeer, 'IconGlyph', Char(G))
  else
    WUIPropSetObj(FPeer, 'IconGlyph', nil);
end;

function TWUIViewItem.GetSelected: Boolean;
begin
  Result := (ItemsView <> nil) and ItemsView.IsSelected(Index);
end;

procedure TWUIViewItem.SetSelected(const Value: Boolean);
begin
  if ItemsView = nil then
    Exit;
  if Value then
    ItemsView.Select(Index)
  else
    ItemsView.Deselect(Index);
end;

{ TWUIViewItems }

function TWUIViewItems.GetItem(Index: Integer): TWUIViewItem;
begin
  Result := TWUIViewItem(inherited GetItem(Index));
end;

function TWUIViewItems.Add: TWUIViewItem;
begin
  Result := TWUIViewItem(inherited Add);
end;

// Sans BeginUpdate : l'élément est ajouté seul à la vue, puis ses valeurs posées
function TWUIViewItems.Add(const ACaption, ADescription, AImageSource, AIcon: string): TWUIViewItem;
begin
  Result := Add;
  Result.FCaption := ACaption;
  Result.FDescription := ADescription;
  Result.FImageSource := AImageSource;
  Result.FIcon := AIcon;
  Result.FImageDirty := True;
  Result.Changed(False);
end;

procedure TWUIViewItems.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TWUIItemsView then
    TWUIItemsView(Owner).ItemChanged(TWUIViewItem(Item));
end;

procedure TWUIViewItems.Notify(Item: TCollectionItem; Action: TCollectionNotification);
begin
  inherited;
  if not (Owner is TWUIItemsView) then
    Exit;
  if Action = cnAdded then
    TWUIItemsView(Owner).ItemAdded(TWUIViewItem(Item))
  else
    TWUIItemsView(Owner).ItemRemoved(TWUIViewItem(Item));
end;

{ TWUIItemsView }

constructor TWUIItemsView.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUIViewItems.Create(Self, TWUIViewItem);
  FItemTemplateXaml := TStringList.Create;
  TStringList(FItemTemplateXaml).OnChange := TemplateXamlChanged;
  FLookup := TDictionary<Pointer, TWUIViewItem>.Create;
  FItemWidth := 160;
  FSpacing := 8;
  FSelectionMode := smSingle;
  SetBounds(0, 0, 400, 300);
end;

destructor TWUIItemsView.Destroy;
begin
  FreeAndNil(FItems);
  FreeAndNil(FLookup);
  FreeAndNil(FItemTemplateXaml);
  FSourceOwner := nil;
  inherited;
end;

function TWUIItemsView.XamlTag: string;
begin
  Result := 'ItemsView';
end;

const
  SelModes: array[TWUIItemsViewSelectionMode] of string = ('None', 'Single', 'Multiple', 'Extended');

procedure TWUIItemsView.WriteXamlAttributes(SB: TStringBuilder);
begin
  if FSelectionMode <> smSingle then
    Attr(SB, 'SelectionMode', SelModes[FSelectionMode]);
  if FIsItemInvokedEnabled then
    AttrBool(SB, 'IsItemInvokedEnabled', True);
end;

function TWUIItemsView.LayoutXaml: string;
begin
  case FLayout of
    ilUniformGrid:
      begin
        Result := Format('<UniformGridLayout MinItemWidth="%d" MinRowSpacing="%d" MinColumnSpacing="%d"',
          [FItemWidth, FSpacing, FSpacing]);
        if FItemHeight > 0 then
          Result := Result + Format(' MinItemHeight="%d"', [FItemHeight]);
        Result := Result + '/>';
      end;
    ilLinedFlow:
      Result := Format('<LinedFlowLayout LineHeight="%d" LineSpacing="%d" MinItemSpacing="%d"/>',
        [IfThen(FItemHeight > 0, FItemHeight, 160), FSpacing, FSpacing]);
  else
    Result := Format('<StackLayout Spacing="%d"/>', [FSpacing]);
  end;
end;

// Contenu de l'ItemContainer (racine imposée par l'ItemsView)
function TWUIItemsView.TemplateXaml: string;
const
  Caption = '<TextBlock Text="{Binding [Caption]}" TextTrimming="CharacterEllipsis"';
  Desc = '<TextBlock Text="{Binding [Description]}" TextTrimming="CharacterEllipsis"' +
    ' Style="{ThemeResource CaptionTextBlockStyle}" Foreground="{ThemeResource TextFillColorSecondaryBrush}"';
var
  H: Integer;
begin
  if Trim(FItemTemplateXaml.Text) <> '' then
    Exit(FItemTemplateXaml.Text);
  case FItemTemplate of
    itCard:
      begin
        H := IfThen(FItemHeight > 0, FItemHeight, 200);
        Result := Format('<Grid Width="%d" Height="%d" Background="{ThemeResource CardBackgroundFillColorDefaultBrush}"' +
          ' BorderBrush="{ThemeResource CardStrokeColorDefaultBrush}" BorderThickness="1" CornerRadius="8">' +
          '<Grid.RowDefinitions><RowDefinition Height="*"/><RowDefinition Height="Auto"/></Grid.RowDefinitions>' +
          '<Image Source="{Binding [Image]}" Stretch="UniformToFill"/>' +
          '<StackPanel Grid.Row="1" Padding="12,8">', [FItemWidth, H]) +
          Caption + ' Style="{ThemeResource BodyStrongTextBlockStyle}"/>' + Desc + '/></StackPanel></Grid>';
      end;
    itTile:
      Result := Format('<StackPanel Width="%d" Padding="8,12" Spacing="8">', [FItemWidth]) +
        '<Grid Height="64"><Image Source="{Binding [Image]}" Stretch="Uniform"/>' +
        '<FontIcon Glyph="{Binding [IconGlyph]}" FontSize="32"/></Grid>' +
        Caption + ' HorizontalAlignment="Center" TextAlignment="Center"/>' +
        Desc + ' HorizontalAlignment="Center" TextAlignment="Center"/></StackPanel>';
    itPhoto:
      begin
        H := IfThen(FItemHeight > 0, FItemHeight, 160);
        // en lignes (LinedFlowLayout) la largeur suit l'image ; sinon ItemWidth
        if FLayout = ilLinedFlow then
          Result := Format('<Grid Height="%d">', [H])
        else
          Result := Format('<Grid Width="%d" Height="%d">', [FItemWidth, H]);
        Result := Result + '<Image Source="{Binding [Image]}" Stretch="UniformToFill"/>' +
          '<Border VerticalAlignment="Bottom" Padding="8,4" Background="#80000000">' +
          '<TextBlock Text="{Binding [Caption]}" Foreground="White" TextTrimming="CharacterEllipsis"/>' +
          '</Border></Grid>';
      end;
  else
    // ligne : image ou icône, puis titre et description
    Result := '<Grid Padding="12,8" ColumnSpacing="12"><Grid.ColumnDefinitions>' +
      '<ColumnDefinition Width="Auto"/><ColumnDefinition Width="*"/></Grid.ColumnDefinitions>' +
      '<Image Source="{Binding [Image]}" Width="40" Height="40" Stretch="UniformToFill"/>' +
      '<FontIcon Glyph="{Binding [IconGlyph]}" FontSize="20"/>' +
      '<StackPanel Grid.Column="1" VerticalAlignment="Center">' + Caption + '/>' + Desc + '/>' +
      '</StackPanel></Grid>';
  end;
end;

procedure TWUIItemsView.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append('<ItemsView.Layout>').Append(LayoutXaml).Append('</ItemsView.Layout>');
  SB.Append('<ItemsView.ItemTemplate><DataTemplate>' +
    '<ItemContainer AutomationProperties.Name="{Binding [Caption]}">')
    .Append(TemplateXaml)
    .Append('</ItemContainer></DataTemplate></ItemsView.ItemTemplate>');
end;

// ItemsSource observable : collection Items d'un ItemsControl caché
function TWUIItemsView.Source: IInspectable;
begin
  if FSourceOwner = nil then
    FSourceOwner := WUILoadXaml('<ItemsControl ' + WUI_XMLNS + '/>');
  Result := (FSourceOwner as IItemsControl).Items;
end;

procedure TWUIItemsView.CreateItemPeer(Item: TWUIViewItem);
begin
  if Item.FPeer = nil then
  begin
    Item.FPeer := WUINewPropertySet;
    Item.FImageDirty := True;
  end;
  Item.UpdatePeer;
  FLookup.AddOrSetValue(WUIIdentityOf(Item.FPeer), Item);
end;

// Collection WinUI alignée sur Items (fin de BeginUpdate, déplacement, ouverture) ;
// rien n'est changé si l'ordre est déjà le bon. Les PropertySet existants sont
// gardés : seules les valeurs modifiées sont reposées, les images ne sont pas
// décodées de nouveau.
procedure TWUIItemsView.Rebuild;
var
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
begin
  if not IsLive then
    Exit;
  Vec := Source as Winapi.CommonTypes.IVector_1__IInspectable;
  CodeChange(
    procedure
    var
      Same: Boolean;
    begin
      for var I := 0 to FItems.Count - 1 do
        CreateItemPeer(FItems[I]);
      Same := Vec.Size = Cardinal(FItems.Count);
      if Same then
        for var I := 0 to FItems.Count - 1 do
          if WUIIdentityOf(Vec.GetAt(I)) <> WUIIdentityOf(FItems[I].FPeer) then
          begin
            Same := False;
            Break;
          end;
      if not Same then
      begin
        Vec.Clear;
        for var I := 0 to FItems.Count - 1 do
          Vec.Append(FItems[I].FPeer);
      end;
    end);
end;

procedure TWUIItemsView.ItemAdded(Item: TWUIViewItem);
begin
  if not IsLive then
    Exit;
  if FItems.UpdateCount > 0 then
  begin
    FSyncPending := True;
    Exit;
  end;
  FIncremental := True;
  CodeChange(
    procedure
    begin
      CreateItemPeer(Item);
      var Vec := Source as Winapi.CommonTypes.IVector_1__IInspectable;
      if Cardinal(Item.Index) >= Vec.Size then
        Vec.Append(Item.FPeer)
      else
        Vec.InsertAt(Item.Index, Item.FPeer);
    end);
end;

procedure TWUIItemsView.ItemRemoved(Item: TWUIViewItem);
begin
  if Item.FPeer = nil then
    Exit;
  if FLookup <> nil then
    FLookup.Remove(WUIIdentityOf(Item.FPeer));
  if IsLive and (FItems.UpdateCount > 0) then
    FSyncPending := True
  else if IsLive and not (csDestroying in ComponentState) then
  begin
    FIncremental := True;
    CodeChange(
      procedure
      var
        Idx: Cardinal;
      begin
        var Vec := Source as Winapi.CommonTypes.IVector_1__IInspectable;
        if Vec.IndexOf(Item.FPeer, Idx) then
          Vec.RemoveAt(Idx);
      end);
  end;
  Item.FPeer := nil;
end;

procedure TWUIItemsView.PeerCreated;
begin
  Rebuild;
  (Peer as IItemsView).ItemsSource := Source;
  // sélection posée avant l'affichage ou gardée par SavePeerState (recréation)
  ApplySelectionToPeer;
  // Alive : l'ItemsView natif peut survivre au composant (KeepScrollViewAlive)
  FInvokedToken := (Peer as IItemsView).add_ItemInvoked(TItemInvokedHandler.Create(
    procedure(AItem: IInspectable)
    var
      Item: TWUIViewItem;
    begin
      Item := ItemFromPeer(AItem);
      if (Item <> nil) and Assigned(FOnItemInvoked) then
        FOnItemInvoked(Self, Item);
    end, Alive));
  FSelectionToken := (Peer as IItemsView).add_SelectionChanged(TItemsSelectionHandler.Create(
    procedure
    begin
      if IsUserChange and Assigned(FOnChange) then
        FOnChange(Self);
    end, Alive));
end;

procedure TWUIItemsView.DetachPeer;
begin
  // l'ItemsView natif contient un ScrollView : même défaut de WinUI 1.8 que
  // TWUIScrollView (Tick de masquage des barres après libération). Aussi appelé à la
  // destruction (Destroy -> RemoveLivePeer -> DetachPeer).
  // Gardé en vie (et abandonné s'il l'est encore à la fin de l'application) : il ne
  // doit plus garder nos gestionnaires
  var IV: IItemsView;
  if Supports(Peer, IItemsView, IV) then
    try
      if FInvokedToken.Value <> 0 then
        IV.remove_ItemInvoked(FInvokedToken);
      if FSelectionToken.Value <> 0 then
        IV.remove_SelectionChanged(FSelectionToken);
    except
      // contrôle natif déjà détruit : le témoin de vie suffit
    end;
  FInvokedToken.Value := 0;
  FSelectionToken.Value := 0;
  KeepScrollViewAlive(Peer);   // sans effet si le contrôle natif n'existe pas
  inherited;
  // les PropertySet sont conservés : réutilisés si la fiche est réaffichée
end;

// Élément modifié : valeurs du PropertySet ; structure modifiée (Item = nil) :
// collection réalignée, sauf ajout ou suppression déjà reportés
procedure TWUIItemsView.ItemChanged(Item: TWUIViewItem);
begin
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  if Item <> nil then
  begin
    if Item.FPeer <> nil then
      Item.UpdatePeer;
  end
  else
  begin
    if FSyncPending or not FIncremental then
      Rebuild;
    FSyncPending := False;
    FIncremental := False;
  end;
end;

function TWUIItemsView.ItemFromPeer(const APeer: IInspectable): TWUIViewItem;
begin
  if not FLookup.TryGetValue(WUIIdentityOf(APeer), Result) then
    Result := nil;
end;

procedure TWUIItemsView.SetItems(const Value: TWUIViewItems);
begin
  FItems.Assign(Value);
end;

procedure TWUIItemsView.LayoutChanged;
begin
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

procedure TWUIItemsView.SetLayout(const Value: TWUIItemsLayout);
begin
  FLayout := Value;
  LayoutChanged;
end;

procedure TWUIItemsView.SetItemTemplate(const Value: TWUIItemTemplateKind);
begin
  FItemTemplate := Value;
  LayoutChanged;
end;

procedure TWUIItemsView.SetItemTemplateXaml(const Value: TStrings);
begin
  FItemTemplateXaml.Assign(Value);
end;

procedure TWUIItemsView.TemplateXamlChanged(Sender: TObject);
begin
  LayoutChanged;
end;

procedure TWUIItemsView.SetItemWidth(const Value: Integer);
begin
  FItemWidth := Max(Value, 16);
  LayoutChanged;
end;

procedure TWUIItemsView.SetItemHeight(const Value: Integer);
begin
  FItemHeight := Max(Value, 0);
  LayoutChanged;
end;

procedure TWUIItemsView.SetSpacing(const Value: Integer);
begin
  FSpacing := Max(Value, 0);
  LayoutChanged;
end;

procedure TWUIItemsView.SetSelectionMode(const Value: TWUIItemsViewSelectionMode);
begin
  FSelectionMode := Value;
  if IsLive then
    (Peer as IItemsView).SelectionMode := ItemsViewSelectionMode(Ord(Value))
  else
    Invalidate;
end;

procedure TWUIItemsView.SetIsItemInvokedEnabled(const Value: Boolean);
begin
  FIsItemInvokedEnabled := Value;
  if IsLive then
    (Peer as IItemsView).IsItemInvokedEnabled := Value;
end;

// Sélection gardée dans les éléments tant que le contrôle natif n'existe pas
// (avant ShowModal, après fermeture, pendant une recréation)
procedure TWUIItemsView.SavePeerState;
begin
  if not IsLive then
    Exit;
  for var I := 0 to FItems.Count - 1 do
    FItems[I].FSelected := (Peer as IItemsView).IsSelected(I);
end;

procedure TWUIItemsView.ApplySelectionToPeer;
begin
  if not IsLive or (FSelectionMode = smNone) then
    Exit;
  CodeChange(
    procedure
    begin
      for var I := 0 to FItems.Count - 1 do
        if FItems[I].FSelected then
          (Peer as IItemsView).Select(I);
    end);
end;

// Sélection changée par code : pas d'OnChange (réservé à l'utilisateur)
procedure TWUIItemsView.Select(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= FItems.Count) then
    Exit;
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as IItemsView).Select(AIndex);
      end)
  else if FSelectionMode <> smNone then
  begin
    // sélection simple : un seul élément, comme le contrôle natif
    if FSelectionMode = smSingle then
      for var I := 0 to FItems.Count - 1 do
        FItems[I].FSelected := False;
    FItems[AIndex].FSelected := True;
  end;
end;

procedure TWUIItemsView.Deselect(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex >= FItems.Count) then
    Exit;
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as IItemsView).Deselect(AIndex);
      end)
  else
    FItems[AIndex].FSelected := False;
end;

function TWUIItemsView.IsSelected(AIndex: Integer): Boolean;
begin
  if (AIndex < 0) or (AIndex >= FItems.Count) then
    Exit(False);
  if IsLive then
    Result := (Peer as IItemsView).IsSelected(AIndex)
  else
    Result := FItems[AIndex].FSelected;
end;

// Sélection changée en bloc par code : pas d'OnChange (comme TWUIListView.SelectAll)
procedure TWUIItemsView.SelectAll;
begin
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as IItemsView).SelectAll;
      end)
  else if FSelectionMode in [smMultiple, smExtended] then
    for var I := 0 to FItems.Count - 1 do
      FItems[I].FSelected := True;
end;

procedure TWUIItemsView.DeselectAll;
begin
  if IsLive then
    CodeChange(
      procedure
      begin
        (Peer as IItemsView).DeselectAll;
      end)
  else
    for var I := 0 to FItems.Count - 1 do
      FItems[I].FSelected := False;
end;

procedure TWUIItemsView.BringIntoView(AIndex: Integer);
begin
  if IsLive and (AIndex >= 0) and (AIndex < FItems.Count) then
    (Peer as IItemsView).StartBringItemIntoView(AIndex, nil);
end;

function TWUIItemsView.GetCurrentItemIndex: Integer;
begin
  if IsLive then
    Result := (Peer as IItemsView).CurrentItemIndex
  else
    Result := -1;
end;

function TWUIItemsView.GetSelectedItem: TWUIViewItem;
begin
  Result := nil;
  if IsLive then
    Result := ItemFromPeer((Peer as IItemsView).SelectedItem)
  else
    for var I := 0 to FItems.Count - 1 do
      if FItems[I].FSelected then
        Exit(FItems[I]);
end;

// Aperçu : quelques éléments selon la disposition et le modèle
procedure TWUIItemsView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  X, Y, W, H, Sp: Integer;
  IR, TR: TRect;
  Item: TWUIViewItem;
  Pic: TPicture;
  OwnPic: Boolean;
begin
  PaintBox(C, R, clFluentFill, clFluentStroke, 4);
  if FItems.Count = 0 then
  begin
    PaintPlaceholder(C, R, XT(sItemsViewEmpty), 14);
    Exit;
  end;
  SaveDC(C.Handle);
  try
    IntersectClipRect(C.Handle, R.Left + 1, R.Top + 1, R.Right - 1, R.Bottom - 1);
    Sp := Sc(FSpacing);
    if FItemTemplate = itRow then
    begin
      W := R.Width - Sc(8);
      H := Sc(56);
    end
    else
    begin
      W := Sc(FItemWidth);
      H := Sc(IfThen(FItemHeight > 0, FItemHeight, IfThen(FItemTemplate = itCard, 200, 120)));
    end;
    if FLayout = ilStack then
      W := Min(W, R.Width - Sc(8));
    X := R.Left + Sc(4);
    Y := R.Top + Sc(4);
    for var I := 0 to FItems.Count - 1 do
    begin
      if Y > R.Bottom then
        Break;
      Item := FItems[I];
      IR := Rect(X, Y, X + W, Y + H);
      // image : Picture, sinon fichier de ImageSource
      Pic := nil;
      OwnPic := False;
      if (Item.Picture.Graphic <> nil) and not Item.Picture.Graphic.Empty then
        Pic := Item.Picture
      else if Item.ImageSource <> '' then
        OwnPic := WUILoadDesignSource(Pic, Trim(Item.ImageSource));
      try
        case FItemTemplate of
          itRow:
            begin
              TR := Rect(IR.Left + Sc(12), IR.Top + Sc(8), IR.Left + Sc(52), IR.Top + Sc(48));
              if Pic <> nil then
                C.StretchDraw(WUIStretchRect(TR, Pic.Width, Pic.Height, isUniformToFill), Pic.Graphic)
              else if WUIIconGlyph(Item.Icon) <> 0 then
                PaintGlyph(C, TR, Char(WUIIconGlyph(Item.Icon)), clFluentText, 20);
              PaintText(C, Rect(TR.Right + Sc(12), IR.Top + Sc(8), IR.Right, IR.Top + Sc(28)), Item.Caption, clFluentText, 14);
              PaintText(C, Rect(TR.Right + Sc(12), IR.Top + Sc(28), IR.Right, IR.Top + Sc(48)), Item.Description,
                clFluentTextSec, 12);
            end;
          itCard:
            begin
              PaintBox(C, IR, clFluentFillAlt, clFluentStroke, 8);
              TR := Rect(IR.Left + 1, IR.Top + 1, IR.Right - 1, IR.Bottom - Sc(56));
              if Pic <> nil then
              begin
                SaveDC(C.Handle);
                IntersectClipRect(C.Handle, TR.Left, TR.Top, TR.Right, TR.Bottom);
                C.StretchDraw(WUIStretchRect(TR, Pic.Width, Pic.Height, isUniformToFill), Pic.Graphic);
                RestoreDC(C.Handle, -1);
              end;
              PaintText(C, Rect(IR.Left + Sc(12), TR.Bottom + Sc(8), IR.Right - Sc(8), TR.Bottom + Sc(28)),
                Item.Caption, clFluentText, 14, True);
              PaintText(C, Rect(IR.Left + Sc(12), TR.Bottom + Sc(28), IR.Right - Sc(8), TR.Bottom + Sc(48)),
                Item.Description, clFluentTextSec, 12);
            end;
          itTile:
            begin
              TR := Rect(IR.Left, IR.Top + Sc(12), IR.Right, IR.Top + Sc(76));
              if Pic <> nil then
                C.StretchDraw(WUIStretchRect(TR, Pic.Width, Pic.Height, isUniform), Pic.Graphic)
              else if WUIIconGlyph(Item.Icon) <> 0 then
                PaintGlyph(C, TR, Char(WUIIconGlyph(Item.Icon)), clFluentText, 32);
              PaintText(C, Rect(IR.Left, TR.Bottom + Sc(8), IR.Right, TR.Bottom + Sc(28)), Item.Caption,
                clFluentText, 14, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
            end;
        else
          begin
            if Pic <> nil then
            begin
              SaveDC(C.Handle);
              IntersectClipRect(C.Handle, IR.Left, IR.Top, IR.Right, IR.Bottom);
              C.StretchDraw(WUIStretchRect(IR, Pic.Width, Pic.Height, isUniformToFill), Pic.Graphic);
              RestoreDC(C.Handle, -1);
            end
            else
              PaintBox(C, IR, clFluentFillAlt, clFluentStroke, 0);
            C.Brush.Color := clGray;
            C.FillRect(Rect(IR.Left, IR.Bottom - Sc(26), IR.Right, IR.Bottom));
            PaintText(C, Rect(IR.Left + Sc(8), IR.Bottom - Sc(26), IR.Right - Sc(4), IR.Bottom), Item.Caption,
              clWhite, 12);
          end;
        end;
      finally
        if OwnPic then
          Pic.Free;
      end;
      // élément suivant
      if (FLayout = ilStack) then
        Inc(Y, H + Sp)
      else
      begin
        Inc(X, W + Sp);
        if X + W > R.Right then
        begin
          X := R.Left + Sc(4);
          Inc(Y, H + Sp);
        end;
      end;
    end;
  finally
    RestoreDC(C.Handle, -1);
  end;
end;

end.
