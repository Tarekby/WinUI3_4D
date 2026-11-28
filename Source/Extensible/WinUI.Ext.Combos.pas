{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.Combos;

// Extensions WinUI for Delphi : moteur d'exécution des ComboBox étendus, partagé par
// le designer (WinUI.Ext.ComboControls) et le XAML (WinUI.Ext.XamlCombos).
//
// - WUIInstallClearButton : bouton ✕ inséré dans le gabarit natif d'un vrai ComboBox
//   (grille LayoutRoot, à droite du contenu, avant la flèche). Le contrôle reste le
//   ComboBox natif (liste, clavier, thème, accessibilité, liaisons).
// - TWUIMultiComboCore : état (éléments, sélection) et comportement du MultiComboBox
//   dont le XAML vient de WinUI.Ext.ComboXaml : puces, « +N », recherche, effacement.
//
// Les gestionnaires posés sur un élément natif ne capturent pas cet élément (cycle de
// références : élément -> gestionnaire -> élément) : pointeur brut, valable tant que
// l'élément peut appeler son gestionnaire. Les objets Delphi sont protégés par un
// témoin de vie (IWUIAlive).

interface

uses
  System.SysUtils, System.Classes, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop;

type
  /// Réglages du bouton ✕ (WUIInstallClearButton)
  TWUIClearHooks = record
    /// Appelé après l'effacement (sélection déjà remise à l'élément vide)
    OnClear: TProc;
    /// Protège les appels (objet Delphi libéré avant l'élément) ; nil : toujours appelés
    Alive: IWUIAlive;
    /// Élément « vide » (nil ou -1 : aucune sélection). Le ✕ est masqué quand cet élément
    /// est sélectionné, et l'effacement y revient (ex. une ligne « Non défini » en tête)
    EmptyIndex: TFunc<Integer>;
    /// True juste avant la remise à l'élément vide, False juste après : la sélection
    /// changée entre les deux (SelectionChanged, OnChange) vient de l'effacement
    OnClearing: TProc<Boolean>;
  end;

/// Ajoute le bouton ✕ d'effacement à un ComboBox natif (maintenant si son gabarit est
/// appliqué, sinon à son chargement ; sans effet s'il l'a déjà). Le clic désélectionne
/// (et vide le texte d'un ComboBox éditable), puis appelle AOnClear. AAlive protège
/// AOnClear (objet Delphi libéré avant l'élément). Le ✕ n'apparaît que s'il y a une
/// sélection et que la liste est active
procedure WUIInstallClearButton(const ACombo: IComboBox; const AOnClear: TProc = nil;
  const AAlive: IWUIAlive = nil); overload;
/// Idem, avec élément vide (EmptyIndex) et signal d'effacement en cours (OnClearing)
procedure WUIInstallClearButton(const ACombo: IComboBox; const AHooks: TWUIClearHooks); overload;

/// Visible / Collapsed (partagé par les extensions)
procedure ExtSetVis(const AElement: IInspectable; AVisible: Boolean);

/// Hauteur minimale d'une zone à l'aspect d'un ComboBox (ComboBoxMinHeight : 32, 24 en
/// densité compacte), appliquée à ABox (Button) et renvoyée
function ExtBoxMinHeight(const ABox: IInspectable): Double;

type
  TWUIMultiComboCore = class
  private
    FItems: TStringList;
    FSelected: TArray<Boolean>;
    FOldSelection: TArray<string>;  // textes choisis avant la modification de FItems en cours
    FPlaceholder: string;
    FHeader: string;
    FSearchThreshold: Integer;
    FOnChange: TNotifyEvent;
    FOnItemsChanged: TNotifyEvent;
    FSender: TObject;
    // élément rattaché
    FAlive: IWUIAlive;
    FBox: IButton;
    FContent: IFrameworkElement;
    FHeaderText: ITextBlock;
    FPlaceholderText: ITextBlock;
    FChips: IPanel;
    FMore: ITextBlock;
    FClear: IButton;
    FPanel: IFrameworkElement;
    FSearch: ITextBox;
    FList: IListViewBase;
    FBoxes: TArray<IInspectable>;   // élément de liste de chaque texte (FItems)
    FVisible: TArray<Integer>;      // index des éléments affichés dans la liste (filtre)
    FChipIndex: TArray<Integer>;    // index (FItems) de chaque puce
    FSync: Boolean;                 // liste modifiée par code : pas une saisie
    FFilter: string;
    FChipHeight: Integer;           // hauteur des puces affichées (selon la densité)
    function GetSelected(Index: Integer): Boolean;
    procedure SetSelected(Index: Integer; Value: Boolean);
    function GetSelectedCount: Integer;
    function GetSelectedItems: TArray<string>;
    procedure SetSelectedItems(const Value: TArray<string>);
    procedure SetPlaceholder(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetSearchThreshold(const Value: Integer);
    procedure SetItems(const Value: TStrings);
    function GetItems: TStrings;
    procedure ItemsChanging(Sender: TObject);
    procedure ItemsChanged(Sender: TObject);
    procedure DoChange;
    procedure RebuildBoxes;
    procedure RebuildList;
    procedure ListSelectionChanged;
    procedure FlyoutOpening;
    procedure RemoveChip(AItem: Integer);
    function RemoveChipProc(AItem: Integer): TProc;
    procedure KeyDown(const E: Input_IKeyRoutedEventArgs);
  public
    constructor Create(ASender: TObject = nil);
    destructor Destroy; override;
    /// Rattache l'état à l'élément XAML (racine Grid de MultiComboContentXaml) nommé AName
    procedure Attach(const ARoot: IFrameworkElement; const AName: string);
    procedure Detach;
    function IsAttached: Boolean;
    /// Met à jour les puces, le texte indicatif et l'effacement d'après la sélection
    procedure Refresh;
    /// Répartit les puces sur la largeur disponible (les autres : « +N »)
    procedure Relayout;
    procedure ClearSelection;
    procedure SelectAll;
    property Items: TStrings read GetItems write SetItems;
    /// Choix d'un élément (par code : pas d'OnChange, comme en VCL)
    property Selected[Index: Integer]: Boolean read GetSelected write SetSelected;
    property SelectedCount: Integer read GetSelectedCount;
    /// Textes choisis, dans l'ordre de la liste
    property SelectedItems: TArray<string> read GetSelectedItems write SetSelectedItems;
    property PlaceholderText: string read FPlaceholder write SetPlaceholder;
    property Header: string read FHeader write SetHeader;
    /// Recherche affichée à partir de ce nombre d'éléments (0 : jamais)
    property SearchThreshold: Integer read FSearchThreshold write SetSearchThreshold;
    /// Sélection changée par l'utilisateur (liste, puce, effacement, clavier)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    /// Items modifiés (aperçu du designer)
    property OnItemsChanged: TNotifyEvent read FOnItemsChanged write FOnItemsChanged;
  end;

implementation

uses
  System.Math, System.Types, Winapi.Foundation, Winapi.Microsoft.UI.Xaml.Media, WinUI.Xaml.Lang,
  WinUI.Ext.ComboXaml;

type
  // Control.IsEnabledChanged : le bouton d'effacement suit l'état de la liste
  TExtEnabledChangedHandler = class(TWUIProcHandler, DependencyPropertyChangedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: IDependencyPropertyChangedEventArgs); safecall;
  end;

procedure TExtEnabledChangedHandler.Invoke(sender: IInspectable; e: IDependencyPropertyChangedEventArgs);
begin
  Fire;
end;

// ComboBoxMinHeight (32, 24 en densité compacte) vu depuis AElement : ses ancêtres, puis
// l'application ; 0 si introuvable. Lu à chaque fois : un {ThemeResource} posé au
// chargement garde la valeur trouvée alors, même si la densité change ensuite
function ComboMinHeight(const AElement: IFrameworkElement): Double;
var
  Key: IInspectable;
  PV: IPropertyValue;
  D: IDependencyObject;
  FE: IFrameworkElement;
  Map: IMap_2__IInspectable__IInspectable;
begin
  Result := 0;
  Key := WUIBoxString('ComboBoxMinHeight');
  D := AElement as IDependencyObject;
  while D <> nil do
  begin
    if Supports(D, IFrameworkElement, FE) and (FE.Resources <> nil) then
    begin
      Map := FE.Resources as IMap_2__IInspectable__IInspectable;
      if Map.HasKey(Key) then
      begin
        if Supports(Map.Lookup(Key), IPropertyValue, PV) then
          Result := PV.GetDouble;
        Exit;
      end;
    end;
    D := TVisualTreeHelper.GetParent(D);
  end;
  var App := Winapi.Microsoft.UI.Xaml.TApplication.Current;
  if App = nil then
    Exit;
  Map := App.Resources as IMap_2__IInspectable__IInspectable;
  if Map.HasKey(Key) and Supports(Map.Lookup(Key), IPropertyValue, PV) then
    Result := PV.GetDouble;
end;

// Hauteur minimale de la zone : celle du ComboBox natif pour la densité en cours
function BoxMinHeight(const ABox: IInspectable): Double;
begin
  var FE := ABox as IFrameworkElement;
  Result := ComboMinHeight(FE);
  if Result <= 0 then
    Result := FE.MinHeight
  else if Result <> FE.MinHeight then
    FE.MinHeight := Result;
end;

procedure SetVis(const AElement: IInspectable; AVisible: Boolean);
begin
  if AVisible then
    (AElement as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
  else
    (AElement as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
end;

procedure ExtSetVis(const AElement: IInspectable; AVisible: Boolean);
begin
  SetVis(AElement, AVisible);
end;

function ExtBoxMinHeight(const ABox: IInspectable): Double;
begin
  Result := BoxMinHeight(ABox);
end;

// Bouton d'effacement déjà inséré dans la grille du gabarit (marque CLEAR_BUTTON_TAG)
function FindClearButton(const ARoot: IPanel): IButton;
begin
  Result := nil;
  if ARoot = nil then
    Exit;
  var Children := ARoot.Children as IVector_1__IUIElement;
  for var I := 0 to Integer(Children.Size) - 1 do
  begin
    var FE: IFrameworkElement;
    if Supports(Children.GetAt(I), IFrameworkElement, FE) and (FE.Tag <> nil) and
      (WUIUnboxString(FE.Tag) = CLEAR_BUTTON_TAG) then
      Exit(FE as IButton);
  end;
end;

// Grille racine du gabarit du ComboBox (LayoutRoot), nil si le gabarit n'est pas appliqué
function TemplateRoot(const ACombo: IComboBox): IPanel;
begin
  Result := nil;
  var D := ACombo as IDependencyObject;
  if TVisualTreeHelper.GetChildrenCount(D) > 0 then
    Supports(TVisualTreeHelper.GetChild(D, 0), IPanel, Result);
end;

function HooksAlive(const H: TWUIClearHooks): Boolean;
begin
  Result := (H.Alive = nil) or H.Alive.IsAlive;
end;

// Élément vide : -1 (aucune sélection) sauf EmptyIndex
function EmptyIndexOf(const H: TWUIClearHooks): Integer;
begin
  Result := -1;
  if Assigned(H.EmptyIndex) and HooksAlive(H) then
    Result := H.EmptyIndex();
  if Result < -1 then
    Result := -1;
end;

// Sélection effaçable : une sélection autre que l'élément vide
function HasClearableSelection(const ACombo: IComboBox; const H: TWUIClearHooks): Boolean;
begin
  var Sel := (ACombo as Primitives_ISelector).SelectedIndex;
  Result := (Sel >= 0) and (Sel <> EmptyIndexOf(H));
end;

procedure UpdateClearButton(const ACombo: IComboBox; const H: TWUIClearHooks);
begin
  var Btn := FindClearButton(TemplateRoot(ACombo));
  if Btn = nil then
    Exit;
  var Has := HasClearableSelection(ACombo, H);
  if not Has and ACombo.IsEditable and (EmptyIndexOf(H) < 0) then
    Has := WUITakeHString(ACombo.Text) <> '';
  // liste désactivée (lecture seule) : pas de bouton, même grisé
  if Has and not (ACombo as IControl).IsEnabled then
    Has := False;
  if Has then
    SetVis(Btn, True)
  else
    SetVis(Btn, False);
end;

// Effacement (bouton ✕ ou touche Suppr / Retour arrière)
procedure ClearCombo(const ACombo: IComboBox; const H: TWUIClearHooks);
begin
  var Empty := EmptyIndexOf(H);
  if Assigned(H.OnClearing) and HooksAlive(H) then
    H.OnClearing(True);
  try
    try
      (ACombo as Primitives_ISelector).SelectedIndex := Empty;
    except
      // élément vide hors de la liste : aucune sélection
      if Empty >= 0 then
        (ACombo as Primitives_ISelector).SelectedIndex := -1
      else
        raise;
    end;
    if ACombo.IsEditable and (Empty < 0) then
      ACombo.Text := TWindowsString('');
  finally
    if Assigned(H.OnClearing) and HooksAlive(H) then
      H.OnClearing(False);
  end;
  UpdateClearButton(ACombo, H);
  if Assigned(H.OnClear) and HooksAlive(H) then
    H.OnClear();
end;

// Insère le bouton dans le gabarit ; False si le gabarit n'est pas encore appliqué
function InsertClearButton(const ACombo: IComboBox; const H: TWUIClearHooks): Boolean;
begin
  var Root := TemplateRoot(ACombo);
  if Root = nil then
    Exit(False);
  Result := True;
  if FindClearButton(Root) <> nil then
    Exit;
  // hauteur selon la densité : celle de la zone du gabarit (32, 24 en compact)
  var BoxHeight: Double := 0;
  var Bg: IFrameworkElement;
  if Supports((Root as IFrameworkElement).FindName(TWindowsString('Background')), IFrameworkElement, Bg) then
    BoxHeight := Bg.ActualHeight;
  var Btn := WUILoadXaml(ClearButtonXaml(ExtChipHeight(BoxHeight))) as IButton;
  (Root.Children as IVector_1__IUIElement).Append(Btn as IUIElement);
  // le texte ne passe pas sous le bouton
  var CP: IFrameworkElement;
  if Supports((Root as IFrameworkElement).FindName(TWindowsString('ContentPresenter')), IFrameworkElement, CP) then
  begin
    var M := CP.Margin;
    M.Right := M.Right + 28;
    CP.Margin := M;
  end;
  var C: Pointer := Pointer(ACombo);
  var HC := H;
  (Btn as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      ClearCombo(IComboBox(C), HC);
      (IComboBox(C) as IUIElement).Focus(FocusState.Programmatic);
    end));
  UpdateClearButton(ACombo, H);
end;

procedure WUIInstallClearButton(const ACombo: IComboBox; const AOnClear: TProc; const AAlive: IWUIAlive);
var
  H: TWUIClearHooks;
begin
  H := Default(TWUIClearHooks);
  H.OnClear := AOnClear;
  H.Alive := AAlive;
  WUIInstallClearButton(ACombo, H);
end;

procedure WUIInstallClearButton(const ACombo: IComboBox; const AHooks: TWUIClearHooks);
begin
  if ACombo = nil then
    Exit;
  var C: Pointer := Pointer(ACombo);
  var H := AHooks;
  // visibilité : selon la sélection (autre que l'élément vide), et le texte saisi d'un
  // ComboBox éditable
  (ACombo as Primitives_ISelector).add_SelectionChanged(TWUISelectionChangedHandler.Create(
    procedure
    begin
      UpdateClearButton(IComboBox(C), H);
    end));
  // visibilité : masqué quand la liste est désactivée, de retour quand elle est réactivée
  (ACombo as IControl).add_IsEnabledChanged(TExtEnabledChangedHandler.Create(
    procedure
    begin
      UpdateClearButton(IComboBox(C), H);
    end));
  (ACombo as IUIElement).add_KeyUp(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      UpdateClearButton(IComboBox(C), H);
    end));
  // clavier : Suppr ou Retour arrière efface (liste fermée, ComboBox non éditable ; le
  // bouton ✕ n'est pas un arrêt de tabulation)
  (ACombo as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      var Box := IComboBox(C);
      if ((E.Key = VirtualKey.Delete) or (E.Key = VirtualKey.Back)) and not Box.IsEditable and
        not Box.IsDropDownOpen and (Box as IControl).IsEnabled and HasClearableSelection(Box, H) then
      begin
        ClearCombo(Box, H);
        E.Handled := True;
      end;
    end));
  // gabarit appliqué à la première mise en page, qui n'a lieu qu'une fois le contrôle
  // visible (page masquée d'une NavigationView : Loaded arrive avant) : au premier
  // SizeChanged ; ensuite sans effet (bouton déjà inséré)
  if not InsertClearButton(ACombo, H) then
    (ACombo as IFrameworkElement).add_SizeChanged(TWUISizeChangedHandler.Create(
      procedure(W, Ht: Double)
      begin
        InsertClearButton(IComboBox(C), H);
      end));
end;

{ TWUIMultiComboCore }

constructor TWUIMultiComboCore.Create(ASender: TObject);
begin
  inherited Create;
  FSender := ASender;
  if FSender = nil then
    FSender := Self;
  FItems := TStringList.Create;
  FItems.OnChanging := ItemsChanging;
  FItems.OnChange := ItemsChanged;
  FSearchThreshold := MCB_SEARCH_THRESHOLD;
end;

destructor TWUIMultiComboCore.Destroy;
begin
  Detach;
  FItems.Free;
  inherited;
end;

function TWUIMultiComboCore.GetItems: TStrings;
begin
  Result := FItems;
end;

procedure TWUIMultiComboCore.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

// Avant la modification (une seule fois entre BeginUpdate et EndUpdate) : textes
// choisis, lus tant que FSelected correspond encore à FItems
procedure TWUIMultiComboCore.ItemsChanging(Sender: TObject);
begin
  FOldSelection := GetSelectedItems;
end;

// Éléments modifiés : la sélection suit les textes (un texte retiré n'est plus choisi) ;
// une liste vidée puis remplie de nouveau
// (LiveBindings, TLinkFillControlToField) garde les choix encore présents
procedure TWUIMultiComboCore.ItemsChanged(Sender: TObject);
var
  Old: TArray<string>;
begin
  Old := FOldSelection;
  FOldSelection := nil;
  SetLength(FSelected, FItems.Count);
  for var I := 0 to FItems.Count - 1 do
    FSelected[I] := False;
  for var S in Old do
  begin
    var I := FItems.IndexOf(S);
    if I >= 0 then
      FSelected[I] := True;
  end;
  RebuildBoxes;
  if IsAttached then
  begin
    RebuildList;
    Refresh;
  end;
  if Assigned(FOnItemsChanged) then
    FOnItemsChanged(FSender);
end;

function TWUIMultiComboCore.GetSelected(Index: Integer): Boolean;
begin
  Result := (Index >= 0) and (Index < Length(FSelected)) and FSelected[Index];
end;

procedure TWUIMultiComboCore.SetSelected(Index: Integer; Value: Boolean);
begin
  if (Index < 0) or (Index >= Length(FSelected)) or (FSelected[Index] = Value) then
    Exit;
  FSelected[Index] := Value;
  if IsAttached then
  begin
    RebuildList;
    Refresh;
  end;
end;

function TWUIMultiComboCore.GetSelectedCount: Integer;
begin
  Result := 0;
  for var B in FSelected do
    if B then
      Inc(Result);
end;

function TWUIMultiComboCore.GetSelectedItems: TArray<string>;
begin
  Result := nil;
  for var I := 0 to Min(High(FSelected), FItems.Count - 1) do
    if FSelected[I] then
      Result := Result + [FItems[I]];
end;

procedure TWUIMultiComboCore.SetSelectedItems(const Value: TArray<string>);
begin
  for var I := 0 to High(FSelected) do
    FSelected[I] := False;
  for var S in Value do
  begin
    var I := FItems.IndexOf(S);
    if I >= 0 then
      FSelected[I] := True;
  end;
  if IsAttached then
  begin
    RebuildList;
    Refresh;
  end;
end;

procedure TWUIMultiComboCore.ClearSelection;
begin
  SetSelectedItems(nil);
end;

procedure TWUIMultiComboCore.SelectAll;
begin
  SetSelectedItems(FItems.ToStringArray);
end;

procedure TWUIMultiComboCore.SetPlaceholder(const Value: string);
begin
  FPlaceholder := Value;
  if FPlaceholderText <> nil then
    FPlaceholderText.Text := TWindowsString(Value);
end;

procedure TWUIMultiComboCore.SetHeader(const Value: string);
begin
  FHeader := Value;
  if FHeaderText <> nil then
  begin
    FHeaderText.Text := TWindowsString(Value);
    if Value = '' then
      SetVis(FHeaderText, False)
    else
      SetVis(FHeaderText, True);
  end;
end;

procedure TWUIMultiComboCore.SetSearchThreshold(const Value: Integer);
begin
  FSearchThreshold := Max(0, Value);
end;

procedure TWUIMultiComboCore.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(FSender);
end;

procedure TWUIMultiComboCore.RebuildBoxes;
begin
  SetLength(FBoxes, FItems.Count);
  for var I := 0 to FItems.Count - 1 do
    FBoxes[I] := WUIBoxString(FItems[I]);
end;

function TWUIMultiComboCore.IsAttached: Boolean;
begin
  Result := FBox <> nil;
end;

procedure TWUIMultiComboCore.Attach(const ARoot: IFrameworkElement; const AName: string);

  function Part(const ASuffix: string): IInspectable;
  begin
    Result := ARoot.FindName(TWindowsString(AName + ASuffix));
    if Result = nil then
      raise Exception.CreateFmt('MultiComboBox %s: part %s not found', [AName, ASuffix]);
  end;

begin
  Detach;
  FAlive := WUINewAlive;
  FBox := Part(MCB_BOX) as IButton;
  FContent := Part(MCB_CONTENT) as IFrameworkElement;
  FHeaderText := Part(MCB_HEADER) as ITextBlock;
  FPlaceholderText := Part(MCB_PLACEHOLDER) as ITextBlock;
  FChips := Part(MCB_CHIPS) as IPanel;
  FMore := Part(MCB_MORE) as ITextBlock;
  FClear := Part(MCB_CLEAR) as IButton;
  FPanel := Part(MCB_PANEL) as IFrameworkElement;
  FSearch := Part(MCB_SEARCH) as ITextBox;
  FList := Part(MCB_LIST) as IListViewBase;
  // textes de l'objet (le XAML donne leur valeur initiale au designer et à l'aperçu)
  SetPlaceholder(FPlaceholder);
  SetHeader(FHeader);
  if Length(FBoxes) <> FItems.Count then
    RebuildBoxes;

  var Flyout := Part(MCB_FLYOUT) as Primitives_IFlyoutBase;
  Flyout.add_Opening(TWUIEventHandler.Create(
    procedure
    begin
      FlyoutOpening;
    end, FAlive));
  Flyout.add_Opened(TWUIEventHandler.Create(
    procedure
    begin
      if (FSearch as IUIElement).get_Visibility = Winapi.Microsoft.CommonTypes.Visibility.Visible then
        (FSearch as IUIElement).Focus(FocusState.Programmatic)
      else
        (FList as IUIElement).Focus(FocusState.Programmatic);
    end, FAlive));
  (FList as Primitives_ISelector).add_SelectionChanged(TWUISelectionChangedHandler.Create(
    procedure
    begin
      ListSelectionChanged;
    end, FAlive));
  FSearch.add_TextChanged(TWUITextChangedHandler.Create(
    procedure
    begin
      FFilter := WUITakeHString(FSearch.Text).Trim.ToLower;
      RebuildList;
    end, FAlive));
  (FClear as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      if GetSelectedCount = 0 then
        Exit;
      ClearSelection;
      DoChange;
    end, FAlive));
  (FContent as IFrameworkElement).add_SizeChanged(TWUISizeChangedHandler.Create(
    procedure(W, H: Double)
    begin
      // densité résolue (ou changée) depuis la création des puces : recréées
      if ExtChipHeight(BoxMinHeight(FBox)) <> FChipHeight then
        Refresh
      else
        Relayout;
    end, FAlive));
  (FBox as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      KeyDown(E);
    end, FAlive));
  RebuildList;
  Refresh;
end;

procedure TWUIMultiComboCore.Detach;
begin
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
  FBox := nil;
  FContent := nil;
  FHeaderText := nil;
  FPlaceholderText := nil;
  FChips := nil;
  FMore := nil;
  FClear := nil;
  FPanel := nil;
  FSearch := nil;
  FList := nil;
  FChipIndex := nil;
  FVisible := nil;
end;

// Ouverture : recherche (selon le nombre d'éléments) remise à vide, largeur de la zone
procedure TWUIMultiComboCore.FlyoutOpening;
begin
  var ShowSearch := (FSearchThreshold > 0) and (FItems.Count >= FSearchThreshold);
  if ShowSearch then
    SetVis(FSearch, True)
  else
    SetVis(FSearch, False);
  if FFilter <> '' then
  begin
    FFilter := '';
    FSearch.Text := TWindowsString('');   // TextChanged : liste reconstruite
  end;
  FPanel.Width := Max(160, (FBox as IFrameworkElement).ActualWidth - 8);
  RebuildList;
end;

// Liste de la liste déroulante : éléments filtrés, cases cochées d'après la sélection
procedure TWUIMultiComboCore.RebuildList;
begin
  if FList = nil then
    Exit;
  FSync := True;
  try
    FVisible := nil;
    for var I := 0 to FItems.Count - 1 do
      if (FFilter = '') or FItems[I].ToLower.Contains(FFilter) then
        FVisible := FVisible + [I];
    var Vec := (FList as IItemsControl).Items as Winapi.CommonTypes.IVector_1__IInspectable;
    Vec.Clear;
    for var I in FVisible do
      Vec.Append(FBoxes[I]);
    var Sel := FList.SelectedItems;
    for var I in FVisible do
      if FSelected[I] then
        Sel.Append(FBoxes[I]);
  finally
    FSync := False;
  end;
end;

// Cases changées par l'utilisateur : la sélection des éléments affichés suit la liste
procedure TWUIMultiComboCore.ListSelectionChanged;
var
  Shown: TArray<Boolean>;
begin
  if FSync or (FList = nil) then
    Exit;
  SetLength(Shown, Length(FVisible));
  var Ranges := FList.SelectedRanges;
  for var R := 0 to Integer(Ranges.Size) - 1 do
  begin
    var Range := Ranges.GetAt(R);
    for var V := Range.FirstIndex to Range.LastIndex do
      if (V >= 0) and (V < Length(Shown)) then
        Shown[V] := True;
  end;
  var Changed := False;
  for var V := 0 to High(FVisible) do
    if FSelected[FVisible[V]] <> Shown[V] then
    begin
      FSelected[FVisible[V]] := Shown[V];
      Changed := True;
    end;
  if Changed then
  begin
    Refresh;
    DoChange;
  end;
end;

function TWUIMultiComboCore.RemoveChipProc(AItem: Integer): TProc;
begin
  Result :=
    procedure
    begin
      RemoveChip(AItem);
    end;
end;

procedure TWUIMultiComboCore.RemoveChip(AItem: Integer);
begin
  if not GetSelected(AItem) then
    Exit;
  FSelected[AItem] := False;
  RebuildList;
  Refresh;
  DoChange;
end;

// Retour arrière / Suppr : retire la dernière puce
procedure TWUIMultiComboCore.KeyDown(const E: Input_IKeyRoutedEventArgs);
begin
  if (E.Key = VirtualKey.Back) or (E.Key = VirtualKey.Delete) then
  begin
    for var I := High(FSelected) downto 0 do
      if FSelected[I] then
      begin
        RemoveChip(I);
        E.Handled := True;
        Exit;
      end;
  end;
end;

procedure TWUIMultiComboCore.Refresh;
begin
  if FChips = nil then
    Exit;
  // densité : ComboBoxMinHeight de la zone (32, 24 en compact)
  var ChipHeight := ExtChipHeight(BoxMinHeight(FBox));
  FChipHeight := ChipHeight;
  (FClear as IFrameworkElement).Height := ChipHeight;
  (FClear as IFrameworkElement).Width := ChipHeight + 4;
  var Children := FChips.Children as IVector_1__IUIElement;
  Children.Clear;
  FChipIndex := nil;
  for var I := 0 to Min(High(FSelected), FItems.Count - 1) do
    if FSelected[I] then
    begin
      var Chip := WUILoadXaml(MultiComboChipXaml(FItems[I], ChipHeight)) as IUIElement;
      // bouton ✕ de la puce : Border > StackPanel > (TextBlock, Button)
      var Btn :=(((Chip as IBorder).Child as IPanel).Children as IVector_1__IUIElement).GetAt(1) as Primitives_IButtonBase;
      // une closure par puce (fonction) : une variable de boucle capturée serait
      // partagée par toutes les puces
      Btn.add_Click(TWUIRoutedHandler.Create(RemoveChipProc(I), FAlive));
      Children.Append(Chip);
      FChipIndex := FChipIndex + [I];
    end;
  var Any := Length(FChipIndex) > 0;
  if Any then
  begin
    SetVis(FPlaceholderText, False);
    SetVis(FClear, True);
  end
  else
  begin
    SetVis(FPlaceholderText, True);
    SetVis(FClear, False);
  end;
  Relayout;
end;

// Puces qui tiennent dans la largeur ; les autres sont masquées et comptées dans « +N »
procedure TWUIMultiComboCore.Relayout;
const
  Spacing = 4;
  ClearWidth = 30;    // bouton d'effacement + marge
  GlyphWidth = 38;    // colonne de la flèche
var
  Widths: TArray<Single>;
begin
  if (FChips = nil) or (FContent = nil) then
    Exit;
  var Children := FChips.Children as IVector_1__IUIElement;
  var N := Integer(Children.Size);
  if N = 0 then
  begin
    SetVis(FMore, False);
    Exit;
  end;
  var Avail := FContent.ActualWidth - GlyphWidth - ClearWidth;
  if Avail <= 0 then
    Exit;   // pas encore mis en page : SizeChanged rappellera
  var Infinite: TSizeF;
  Infinite.Width := Infinity;
  Infinite.Height := Infinity;
  SetLength(Widths, N);
  var Total: Single := 0;
  for var I := 0 to N - 1 do
  begin
    var El := Children.GetAt(I);
    El.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
    El.Measure(Infinite);
    Widths[I] := El.DesiredSize.Width;
    Total := Total + Widths[I] + IfThen(I > 0, Spacing, 0);
  end;
  if Total <= Avail then
  begin
    SetVis(FMore, False);
    Exit;
  end;
  // place réservée au « +N »
  var MoreWidth: Single := 40;
  var Shown := 0;
  var Used: Single := 0;
  while (Shown < N) and (Used + IfThen(Shown > 0, Spacing, 0) + Widths[Shown] <= Avail - MoreWidth) do
  begin
    Used := Used + IfThen(Shown > 0, Spacing, 0) + Widths[Shown];
    Inc(Shown);
  end;
  Shown := Max(1, Shown);
  var Hidden := '';
  for var I := Shown to N - 1 do
  begin
    Children.GetAt(I).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    if Hidden <> '' then
      Hidden := Hidden + ', ';
    Hidden := Hidden + FItems[FChipIndex[I]];
  end;
  if Shown < N then
  begin
    FMore.Text := TWindowsString('+' + IntToStr(N - Shown));
    TToolTipService.SetToolTip(FMore as IDependencyObject, WUIBoxString(Format(XT(sMcbMore), [N - Shown, Hidden])));
    SetVis(FMore, True);
  end
  else
    SetVis(FMore, False);
end;

end.
