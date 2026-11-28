{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Menus : TMainMenu -> MenuBar, TPopupMenu ->         }
{   MenuFlyout (ContextFlyout)                          }
{                                                       }
{*******************************************************}

unit WinUI.Menus;

{
  Les menus restent des composants VCL standard (TMainMenu, TPopupMenu) édités
  avec le concepteur de menus de l'IDE. À l'exécution on génère le XAML
  équivalent, puis TWUIMenuBinding relie chaque TMenuItem à son élément WinUI :
  Click -> TMenuItem.Click, et les changements faits par code (Caption,
  Enabled, Visible, Checked) sont répercutés via TMenu.OnChange.
}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  Vcl.Menus,
  Winapi.WinRT,
  Winapi.Microsoft.UI.Xaml,
  WinUI.Interop;

type
  /// Glyphe des éléments de menu
  /// --------------------------------
  /// Le concepteur de menus de l'IDE crée toujours des TMenuItem : le glyphe
  /// d'un élément d'un TWUIMainMenu / TWUIPopupMenu est donc stocké dans
  /// TMenuItem.ImageName (enregistré dans le DFM). L'inspecteur l'affiche sous
  /// le nom « Glyph », avec la liste des symboles WinUI (filtre de propriétés
  /// de WinUI.Reg). Par code : MonElement.ImageName := 'Save'.

  /// Élément de menu créé par code, avec la propriété Glyph (= ImageName)
  TWUIMenuItem = class(TMenuItem)
  private
    function GetGlyph: string;
    procedure SetGlyph(const Value: string);
  published
    /// Nom de symbole WinUI (Save, Copy, Delete…) ou code de glyphe hexa (E74E).
    /// Affiché dans les menus déroulants et contextuels ; WinUI n'affiche pas
    /// d'icône sur les titres de la barre de menus.
    property Glyph: string read GetGlyph write SetGlyph stored False;
  end;

  /// TMainMenu dont les éléments (TWUIMenuItem) ont une propriété Glyph
  TWUIMainMenu = class(TMainMenu)
  public
    function CreateMenuItem: TMenuItem; override;
  end;

  /// TPopupMenu dont les éléments (TWUIMenuItem) ont une propriété Glyph
  TWUIPopupMenu = class(TPopupMenu)
  public
    function CreateMenuItem: TMenuItem; override;
  end;

  /// Installe le nouvel élément racine (MenuBar ou MenuFlyout) après une
  /// reconstruction du menu
  TWUIMenuReplaceProc = reference to procedure(const ANewRoot: IInspectable);

  TWUIMenuBinding = class
  private
    FMenu: TMenu;
    FPrefix: string;
    FPeers: TDictionary<TMenuItem, IInspectable>;
    FGlyphs: TDictionary<TMenuItem, string>;   // glyphe affiché par élément
    FSignature: string;
    FOnReplace: TWUIMenuReplaceProc;
    FInClick: Integer;
    FRebuildPending: Boolean;
    FAlive: IWUIAlive;       // un clic peut fermer la fenêtre et libérer la liaison
    FMenuGone: Boolean;      // menu VCL libéré : ses éléments ne sont plus touchés
    FState: string;          // état des éléments au dernier Sync (StateSignature)
    function StateSignature: string;
    procedure Bind(const Scope: IFrameworkElement; AParent: TMenuItem);
    procedure BindTree(const AItems: IInspectable; AParent: TMenuItem);
    procedure ItemClicked(MI: TMenuItem);
    function ClickHandler(MI: TMenuItem): RoutedEventHandler;
    function Signature: string;
    procedure MenuChanged;
    procedure MenuDestroyed;
  public
    constructor Create(AMenu: TMenu; const Scope: IFrameworkElement; const APrefix: string);
    destructor Destroy; override;
    /// Recopie Caption / Enabled / Visible / Checked de tous les éléments
    procedure Sync;
    /// Changements que TMenuItem ne signale pas (Checked, Visible par code) : menu
    /// natif régénéré ou mis à jour s'il y a lieu. Appelé périodiquement par la
    /// fiche (UpdateActions), comme WM_INITMENUPOPUP en VCL.
    procedure CheckChanges;
    /// Régénère le menu natif (éléments ajoutés, supprimés ou déplacés) et
    /// l'installe via OnReplace
    procedure Rebuild;
    property Menu: TMenu read FMenu;
    property OnReplace: TWUIMenuReplaceProc read FOnReplace write FOnReplace;
  end;

/// True si le menu contient au moins un élément visible
function WUIMenuHasItems(AMenu: TMenu): Boolean;
/// <MenuBar>…</MenuBar> pour un TMainMenu
function WUIMenuBarXaml(AMenu: TMenu; const APrefix: string): string;
/// <MenuFlyout>…</MenuFlyout> pour un TPopupMenu
function WUIMenuFlyoutXaml(AMenu: TMenu; const APrefix: string): string;
/// <Tag.KeyboardAccelerators>…</Tag.KeyboardAccelerators> pour un raccourci VCL
/// ('' si AShortCut = 0)
function WUIAcceleratorXaml(const ATag: string; AShortCut: TShortCut): string;
/// True si ImageName de l'élément est un glyphe WinUI (élément d'un
/// TWUIMainMenu / TWUIPopupMenu, ou TWUIMenuItem)
function WUIIsGlyphMenuItem(MI: TMenuItem): Boolean;
/// KeyboardAccelerator natif (Microsoft.UI.Xaml.Input.KeyboardAccelerator) pour un
/// raccourci VCL, à ajouter aux KeyboardAccelerators d'un élément. AOnInvoked renvoie True
/// si le raccourci a été traité (Handled) ; non appelé si AAlive n'est plus vivant.
/// nil si AShortCut = 0
function WUINewAccelerator(AShortCut: TShortCut; const AOnInvoked: TFunc<Boolean>;
  const AAlive: IWUIAlive): IInspectable;

implementation

uses
  Winapi.Windows,
  Vcl.Controls,
  System.Win.WinRT,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Controls;

type
  // KeyboardAccelerator.Invoked : Handled := résultat de la fonction
  TWUIAcceleratorHandler = class(TInterfacedObject,
    TypedEventHandler_2__Input_IKeyboardAccelerator__Input_IKeyboardAcceleratorInvokedEventArgs)
  private
    FProc: TFunc<Boolean>;
    FAlive: IWUIAlive;
  public
    constructor Create(const AProc: TFunc<Boolean>; const AAlive: IWUIAlive);
    procedure Invoke(sender: Input_IKeyboardAccelerator; args: Input_IKeyboardAcceleratorInvokedEventArgs); safecall;
  end;

constructor TWUIAcceleratorHandler.Create(const AProc: TFunc<Boolean>; const AAlive: IWUIAlive);
begin
  inherited Create;
  FProc := AProc;
  FAlive := AAlive;
end;

procedure TWUIAcceleratorHandler.Invoke(sender: Input_IKeyboardAccelerator;
  args: Input_IKeyboardAcceleratorInvokedEventArgs);
begin
  if (FAlive <> nil) and not FAlive.IsAlive then
    Exit;
  // Exception de l'action : boîte d'erreur du kit, jamais un HRESULT d'échec
  // renvoyé à WinUI (safecall), qui ferait planter l'application
  try
    if Assigned(FProc) and FProc() then
      args.Handled := True;
  except
    on E: Exception do
    begin
      args.Handled := True;
      WUIShowException(E);
    end;
  end;
end;

function WUINewAccelerator(AShortCut: TShortCut; const AOnInvoked: TFunc<Boolean>;
  const AAlive: IWUIAlive): IInspectable;
var
  Key: Word;
  Shift: TShiftState;
  Mods, Xaml: string;
begin
  Result := nil;
  if AShortCut = 0 then
    Exit;
  ShortCutToKey(AShortCut, Key, Shift);
  if ssCtrl in Shift then
    Mods := Mods + ',Control';
  if ssAlt in Shift then
    Mods := Mods + ',Menu';
  if ssShift in Shift then
    Mods := Mods + ',Shift';
  Xaml := '<KeyboardAccelerator ' + WUI_XMLNS + ' Key="' + IntToStr(Key) + '"';
  if Mods <> '' then
    Xaml := Xaml + ' Modifiers="' + Mods.Substring(1) + '"';
  Xaml := Xaml + '/>';
  Result := WUILoadXaml(Xaml);
  (Result as Input_IKeyboardAccelerator).add_Invoked(TWUIAcceleratorHandler.Create(AOnInvoked, AAlive));
end;

{ TWUIMenuItem, TWUIMainMenu, TWUIPopupMenu }

function TWUIMenuItem.GetGlyph: string;
begin
  Result := ImageName;
end;

procedure TWUIMenuItem.SetGlyph(const Value: string);
begin
  // SetImageName appelle MenuChanged : les liaisons WinUI mettent l'icône à jour
  ImageName := Value;
end;

function WUIIsGlyphMenuItem(MI: TMenuItem): Boolean;
var
  M: TMenu;
begin
  if MI is TWUIMenuItem then
    Exit(True);
  M := MI.GetParentMenu;
  Result := (M is TWUIMainMenu) or (M is TWUIPopupMenu);
end;

function TWUIMainMenu.CreateMenuItem: TMenuItem;
begin
  Result := TWUIMenuItem.Create(Self);
end;

function TWUIPopupMenu.CreateMenuItem: TMenuItem;
begin
  Result := TWUIMenuItem.Create(Self);
end;

function GlyphOf(MI: TMenuItem): string;
begin
  if WUIIsGlyphMenuItem(MI) then
    Result := MI.ImageName
  else
    Result := '';
end;

procedure WriteIcon(SB: TStringBuilder; const ATag: string; MI: TMenuItem);
var
  X: string;
begin
  X := WUIGlyphXaml(GlyphOf(MI), 'FontIcon', 0, False);
  if X <> '' then
    SB.Append('<').Append(ATag).Append('.Icon>').Append(X).Append('</').Append(ATag).Append('.Icon>');
end;

function ItemName(const APrefix: string; MI: TMenuItem): string;
begin
  Result := 'wui__mi_' + APrefix + '_' + IntToHex(NativeUInt(MI), SizeOf(Pointer) * 2);
end;

function IsToggle(MI: TMenuItem): Boolean;
begin
  Result := (MI.Checked or MI.AutoCheck) and not MI.RadioItem;
end;

function WUIMenuHasItems(AMenu: TMenu): Boolean;
begin
  Result := False;
  if AMenu <> nil then
    for var I := 0 to AMenu.Items.Count - 1 do
      if AMenu.Items[I].Visible then
        Exit(True);
end;

// Raccourci VCL (TShortCut) -> KeyboardAccelerator (codes VK = VirtualKey)
function WUIAcceleratorXaml(const ATag: string; AShortCut: TShortCut): string;
var
  Key: Word;
  Shift: TShiftState;
  Mods: string;
begin
  if AShortCut = 0 then
    Exit('');
  ShortCutToKey(AShortCut, Key, Shift);
  if ssCtrl in Shift then
    Mods := Mods + ',Control';
  if ssAlt in Shift then
    Mods := Mods + ',Menu';
  if ssShift in Shift then
    Mods := Mods + ',Shift';
  Result := '<' + ATag + '.KeyboardAccelerators><KeyboardAccelerator Key="' + IntToStr(Key) + '"';
  if Mods <> '' then
    Result := Result + ' Modifiers="' + Mods.Substring(1) + '"';
  Result := Result + '/></' + ATag + '.KeyboardAccelerators>';
end;

procedure WriteCommon(SB: TStringBuilder; const APrefix: string; MI: TMenuItem);
var
  HK: string;
begin
  WUIAttr(SB, 'x:Name', ItemName(APrefix, MI));
  if not MI.Visible then
    WUIAttr(SB, 'Visibility', 'Collapsed');
  if not MI.Enabled then
    WUIAttr(SB, 'IsEnabled', 'False');
  HK := GetHotkey(MI.Caption);
  if HK <> '' then
    WUIAttr(SB, 'AccessKey', HK);
  if MI.Hint <> '' then
    WUIAttr(SB, 'ToolTipService.ToolTip', GetShortHint(MI.Hint));
end;

procedure WriteFlyoutItems(SB: TStringBuilder; const APrefix: string; AParent: TMenuItem);
var
  MI: TMenuItem;
  Tag: string;
begin
  for var I := 0 to AParent.Count - 1 do
  begin
    MI := AParent[I];
    if MI.IsLine then
    begin
      SB.Append('<MenuFlyoutSeparator/>');
      Continue;
    end;
    if MI.Count > 0 then
    begin
      SB.Append('<MenuFlyoutSubItem');
      WUIAttr(SB, 'Text', StripHotkey(MI.Caption));
      WriteCommon(SB, APrefix, MI);
      SB.Append('>');
      WriteIcon(SB, 'MenuFlyoutSubItem', MI);
      WriteFlyoutItems(SB, APrefix, MI);
      SB.Append('</MenuFlyoutSubItem>');
      Continue;
    end;
    if MI.RadioItem then
      Tag := 'RadioMenuFlyoutItem'
    else if IsToggle(MI) then
      Tag := 'ToggleMenuFlyoutItem'
    else
      Tag := 'MenuFlyoutItem';
    SB.Append('<').Append(Tag);
    WUIAttr(SB, 'Text', StripHotkey(MI.Caption));
    WriteCommon(SB, APrefix, MI);
    if MI.RadioItem then
    begin
      WUIAttr(SB, 'GroupName', APrefix + '_' + IntToStr(MI.GroupIndex));
      if MI.Checked then
        WUIAttr(SB, 'IsChecked', 'True');
    end
    else if IsToggle(MI) and MI.Checked then
      WUIAttr(SB, 'IsChecked', 'True');
    SB.Append('>');
    WriteIcon(SB, Tag, MI);
    SB.Append(WUIAcceleratorXaml(Tag, MI.ShortCut));
    SB.Append('</').Append(Tag).Append('>');
  end;
end;

function WUIMenuBarXaml(AMenu: TMenu; const APrefix: string): string;
var
  SB: TStringBuilder;
  MI: TMenuItem;
begin
  SB := TStringBuilder.Create;
  try
    SB.Append('<MenuBar x:Name="wui__menubar">');
    for var I := 0 to AMenu.Items.Count - 1 do
    begin
      MI := AMenu.Items[I];
      SB.Append('<MenuBarItem');
      WUIAttr(SB, 'Title', StripHotkey(MI.Caption));
      WriteCommon(SB, APrefix, MI);
      SB.Append('>');
      WriteFlyoutItems(SB, APrefix, MI);
      SB.Append('</MenuBarItem>');
    end;
    SB.Append('</MenuBar>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

function WUIMenuFlyoutXaml(AMenu: TMenu; const APrefix: string): string;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    SB.Append('<MenuFlyout>');
    WriteFlyoutItems(SB, APrefix, AMenu.Items);
    SB.Append('</MenuFlyout>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

{ Notification des changements : un seul gestionnaire TMenu.OnChange par menu,
  partagé par toutes ses liaisons (un TPopupMenu peut servir à plusieurs
  contrôles). Le gestionnaire d'origine est appelé puis restauré. }

type
  TMenuAccess = class(TMenu);

  // Branché sur TMenu.OnChange ; prévenu de la libération du menu (FreeNotification)
  TMenuHook = class(TComponent)
  private
    FMenu: TMenu;
    FOriginal: TMenuChangeEvent;
    FBindings: TList<TWUIMenuBinding>;
    procedure Changed(Sender: TObject; Source: TMenuItem; Rebuild: Boolean);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor CreateFor(AMenu: TMenu);
    destructor Destroy; override;
  end;

var
  GHooks: TObjectDictionary<TMenu, TMenuHook>;
  // crochets des menus libérés, gardés jusqu'à la fin de leurs liaisons (la clé de
  // GHooks, l'adresse du menu, peut resservir pour un nouveau menu)
  GDeadHooks: TObjectList<TMenuHook>;

constructor TMenuHook.CreateFor(AMenu: TMenu);
begin
  inherited Create(nil);
  FMenu := AMenu;
  FBindings := TList<TWUIMenuBinding>.Create;
  FOriginal := TMenuAccess(AMenu).OnChange;
  TMenuAccess(AMenu).OnChange := Changed;
  FMenu.FreeNotification(Self);
end;

destructor TMenuHook.Destroy;
begin
  if FMenu <> nil then
  begin
    FMenu.RemoveFreeNotification(Self);
    TMenuAccess(FMenu).OnChange := FOriginal;
  end;
  FBindings.Free;
  inherited;
end;

// Menu libéré pendant que des fenêtres l'affichent : les liaisons cessent de
// l'utiliser (clics natifs ignorés), le crochet quitte GHooks
procedure TMenuHook.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent = FMenu) then
  begin
    for var B in FBindings do
      B.MenuDestroyed;
    if GHooks <> nil then
      GHooks.ExtractPair(FMenu);
    FMenu := nil;
    if GDeadHooks = nil then
      GDeadHooks := TObjectList<TMenuHook>.Create(True);
    GDeadHooks.Add(Self);
  end;
end;

procedure TMenuHook.Changed(Sender: TObject; Source: TMenuItem; Rebuild: Boolean);
begin
  if Assigned(FOriginal) then
    FOriginal(Sender, Source, Rebuild);
  // copie : une reconstruction peut modifier la liste des liaisons
  for var B in FBindings.ToArray do
    B.MenuChanged;
end;

procedure AddHook(B: TWUIMenuBinding);
var
  H: TMenuHook;
begin
  if GHooks = nil then
    GHooks := TObjectDictionary<TMenu, TMenuHook>.Create([doOwnsValues]);
  if not GHooks.TryGetValue(B.Menu, H) then
  begin
    H := TMenuHook.CreateFor(B.Menu);
    GHooks.Add(B.Menu, H);
  end;
  H.FBindings.Add(B);
end;

procedure RemoveHook(B: TWUIMenuBinding);
var
  H: TMenuHook;
begin
  if B.FMenuGone then
  begin
    if GDeadHooks <> nil then
      for var I := GDeadHooks.Count - 1 downto 0 do
        if GDeadHooks[I].FBindings.Remove(B) >= 0 then
        begin
          if GDeadHooks[I].FBindings.Count = 0 then
            GDeadHooks.Delete(I);
          Break;
        end;
    Exit;
  end;
  if (GHooks = nil) or not GHooks.TryGetValue(B.Menu, H) then
    Exit;
  H.FBindings.Remove(B);
  if H.FBindings.Count = 0 then
    GHooks.Remove(B.Menu);
end;

{ TWUIMenuBinding }

constructor TWUIMenuBinding.Create(AMenu: TMenu; const Scope: IFrameworkElement; const APrefix: string);
begin
  inherited Create;
  FMenu := AMenu;
  FPrefix := APrefix;
  FPeers := TDictionary<TMenuItem, IInspectable>.Create;
  FGlyphs := TDictionary<TMenuItem, string>.Create;
  FAlive := WUINewAlive;
  Bind(Scope, AMenu.Items);
  FSignature := Signature;
  AddHook(Self);
end;

// Structure du menu : éléments, et genre de l'élément natif de chacun (séparateur,
// bouton radio et son groupe, case à cocher). Un TMenuItem coché après coup devient
// un ToggleMenuFlyoutItem : le menu natif est alors régénéré.
function TWUIMenuBinding.Signature: string;

  function Kind(MI: TMenuItem): string;
  begin
    if MI.IsLine then
      Result := 's'
    else if MI.RadioItem then
      Result := 'r' + IntToStr(MI.GroupIndex)
    else if IsToggle(MI) then
      Result := 't'
    else
      Result := '';
  end;

  function Walk(AParent: TMenuItem): string;
  begin
    Result := '';
    for var I := 0 to AParent.Count - 1 do
      Result := Result + IntToHex(NativeUInt(AParent[I])) + Kind(AParent[I]) + '(' + Walk(AParent[I]) + ')';
  end;

begin
  Result := Walk(FMenu.Items);
end;

// TMenu.OnChange : nouvelle structure => menu natif régénéré ; sinon simple
// mise à jour des propriétés. Pendant un clic de menu, la reconstruction est
// reportée à la fin du gestionnaire (l'élément cliqué est encore en cours).
procedure TWUIMenuBinding.MenuDestroyed;
begin
  FMenuGone := True;
  FPeers.Clear;
  FGlyphs.Clear;
end;

procedure TWUIMenuBinding.MenuChanged;
begin
  if FMenuGone then
    Exit;
  if Signature = FSignature then
    Sync
  else if FInClick > 0 then
    FRebuildPending := True
  else
    Rebuild;
end;

procedure TWUIMenuBinding.Rebuild;
var
  Xaml: string;
  Root: IInspectable;
  Bar: IMenuBar;
begin
  FRebuildPending := False;
  if FMenuGone then
    Exit;
  if not Assigned(FOnReplace) then
  begin
    Sync;
    Exit;
  end;
  if FMenu is TMainMenu then
    Xaml := WUIMenuBarXaml(FMenu, FPrefix).Replace('<MenuBar ', '<MenuBar ' + WUI_XMLNS + ' ', [])
  else
    Xaml := WUIMenuFlyoutXaml(FMenu, FPrefix).Replace('<MenuFlyout>', '<MenuFlyout ' + WUI_XMLNS + '>', []);
  Root := WUILoadXaml(Xaml);
  FPeers.Clear;
  FGlyphs.Clear;
  // éléments natifs créés dans le même ordre que les TMenuItem : rattachement
  // par position (un MenuFlyout chargé seul n'offre pas FindName)
  if Supports(Root, IMenuBar, Bar) then
    for var I := 0 to FMenu.Items.Count - 1 do
    begin
      var BarItem := Bar.Items.GetAt(I);
      FPeers.AddOrSetValue(FMenu.Items[I], BarItem);
      BindTree(BarItem.Items, FMenu.Items[I]);
    end
  else
    BindTree((Root as IMenuFlyout).Items, FMenu.Items);
  FSignature := Signature;
  FOnReplace(Root);
  Sync;
end;

procedure TWUIMenuBinding.BindTree(const AItems: IInspectable; AParent: TMenuItem);
var
  Items: IVector_1__IMenuFlyoutItemBase;
  El: IInspectable;
  MI: TMenuItem;
  Item: IMenuFlyoutItem;
begin
  Items := AItems as IVector_1__IMenuFlyoutItemBase;
  for var I := 0 to AParent.Count - 1 do
  begin
    MI := AParent[I];
    if Cardinal(I) >= Items.Size then
      Break;
    El := Items.GetAt(I);
    if MI.IsLine then
      Continue;
    FPeers.AddOrSetValue(MI, El);
    FGlyphs.AddOrSetValue(MI, GlyphOf(MI));
    if Supports(El, IMenuFlyoutItem, Item) then
      Item.add_Click(ClickHandler(MI));
    if MI.Count > 0 then
      BindTree((El as IMenuFlyoutSubItem).Items, MI);
  end;
end;

destructor TWUIMenuBinding.Destroy;
begin
  FAlive.Kill;
  RemoveHook(Self);
  FPeers.Free;
  FGlyphs.Free;
  inherited;
end;

procedure TWUIMenuBinding.Bind(const Scope: IFrameworkElement; AParent: TMenuItem);
var
  MI: TMenuItem;
  Peer: IInspectable;
  Item: IMenuFlyoutItem;
begin
  for var I := 0 to AParent.Count - 1 do
  begin
    MI := AParent[I];
    if MI.IsLine then
      Continue;
    Peer := Scope.FindName(TWindowsString(ItemName(FPrefix, MI)));
    if Peer <> nil then
    begin
      FPeers.AddOrSetValue(MI, Peer);
      FGlyphs.AddOrSetValue(MI, GlyphOf(MI));
      if Supports(Peer, IMenuFlyoutItem, Item) then
        Item.add_Click(ClickHandler(MI));
    end;
    if MI.Count > 0 then
      Bind(Scope, MI);
  end;
end;

// Fonction séparée : une variable de boucle capturée par une méthode anonyme
// est partagée par toutes les itérations (toutes les closures verraient le
// dernier élément). Ici chaque appel a son propre MI.
function TWUIMenuBinding.ClickHandler(MI: TMenuItem): RoutedEventHandler;
begin
  // FAlive : un clic arrivé après la libération de la liaison est ignoré
  Result := TWUIRoutedHandler.Create(
    procedure
    begin
      ItemClicked(MI);
    end, FAlive);
end;

procedure TWUIMenuBinding.ItemClicked(MI: TMenuItem);
var
  A: IWUIAlive;
begin
  if FMenuGone then
    Exit;   // TMenuItem libéré avec son menu
  A := FAlive;
  Inc(FInClick);
  try
    // TMenuItem.Click gère AutoCheck / RadioItem puis appelle OnClick
    MI.Click;
  finally
    // OnClick a pu fermer la fenêtre et donc libérer cette liaison
    if A.IsAlive then
      Dec(FInClick);
  end;
  if not A.IsAlive or FMenuGone then
    Exit;
  // OnClick a pu changer la structure ou le genre d'un élément (Checked := …)
  if FRebuildPending or (Signature <> FSignature) then
    Rebuild
  else
    Sync;
end;

// Texte, état et glyphe de chaque élément, dans l'ordre du menu
function TWUIMenuBinding.StateSignature: string;
var
  SB: TStringBuilder;

  procedure Walk(AParent: TMenuItem);
  begin
    for var I := 0 to AParent.Count - 1 do
    begin
      var MI := AParent[I];
      SB.Append(MI.Caption).Append(#1).Append(Ord(MI.Enabled)).Append(Ord(MI.Visible))
        .Append(Ord(MI.Checked)).Append(MI.ImageName).Append(#2);
      Walk(MI);
    end;
  end;

begin
  SB := TStringBuilder.Create;
  try
    Walk(FMenu.Items);
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

procedure TWUIMenuBinding.CheckChanges;
begin
  if FMenuGone or (FInClick > 0) then
    Exit;
  if Signature <> FSignature then
    Rebuild
  else if StateSignature <> FState then
    Sync;
end;

procedure TWUIMenuBinding.Sync;
var
  Pair: TPair<TMenuItem, IInspectable>;
  MI: TMenuItem;
  Toggle: IToggleMenuFlyoutItem;
  Radio: IRadioMenuFlyoutItem;
  Item: IMenuFlyoutItem;
  Sub: IMenuFlyoutSubItem;
  BarItem: IMenuBarItem;
  Text, Glyph, Shown: string;
  Icon: IIconElement;
begin
  for Pair in FPeers do
  begin
    MI := Pair.Key;
    Sub := nil;    // la chaîne de Supports ci-dessous peut s'arrêter avant
    Item := nil;
    Text := StripHotkey(MI.Caption);
    (Pair.Value as IControl).IsEnabled := MI.Enabled;
    if MI.Visible then
      (Pair.Value as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
    else
      (Pair.Value as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    if Supports(Pair.Value, IMenuBarItem, BarItem) then
      BarItem.Title := TWindowsString(Text)
    else if Supports(Pair.Value, IMenuFlyoutSubItem, Sub) then
      Sub.Text := TWindowsString(Text)
    else if Supports(Pair.Value, IMenuFlyoutItem, Item) then
      Item.Text := TWindowsString(Text);
    if Supports(Pair.Value, IToggleMenuFlyoutItem, Toggle) then
      Toggle.IsChecked := MI.Checked
    else if Supports(Pair.Value, IRadioMenuFlyoutItem, Radio) then
      Radio.IsChecked := MI.Checked;
    // Glyph modifié par code : nouvelle icône native (seulement si elle change)
    Glyph := GlyphOf(MI);
    if FGlyphs.TryGetValue(MI, Shown) and (Shown <> Glyph) then
    begin
      FGlyphs[MI] := Glyph;
      Icon := nil;
      if WUIGlyphXaml(Glyph, 'FontIcon', 0, True) <> '' then
        Icon := WUILoadXaml(WUIGlyphXaml(Glyph, 'FontIcon', 0, True)) as IIconElement;
      if Sub <> nil then
        Sub.Icon := Icon
      else if Item <> nil then
        Item.Icon := Icon;
    end;
  end;
  if not FMenuGone then
    FState := StateSignature;
end;

initialization
  // éléments TWUIMenuItem lus dans les DFM
  System.Classes.RegisterClass(TWUIMenuItem);

finalization
  FreeAndNil(GHooks);
  FreeAndNil(GDeadHooks);

end.
