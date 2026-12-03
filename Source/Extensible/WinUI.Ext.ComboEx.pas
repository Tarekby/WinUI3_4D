{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ComboEx;

// Extensions WinUI for Delphi : moteur d'exécution du ComboBoxEx, partagé par le
// designer (WinUI.Ext.ComboExControls) et le XAML (WinUI.Ext.XamlComboEx).
//
// TWUIComboExCore garde les éléments (texte, groupe, icône, image) et les place dans un
// vrai ComboBox natif (XAML : WinUI.Ext.ComboExXaml) :
// - images et icônes : ContentTemplate de chaque ComboBoxItem, affiché aussi dans la zone
//   fermée ; le contenu reste le texte (recherche native, texte du mode éditable) ;
// - groupes : en-têtes (ComboBoxItem désactivés) ; ItemIndex désigne toujours l'élément,
//   pas la ligne native ;
// - recherche (SearchMode) : dans un ComboBox éditable, la liste ne garde que les
//   éléments qui correspondent au texte saisi (début ou texte contenu), en-têtes compris ;
//   non éditable, la frappe choisit l'élément (début : recherche native ; texte contenu :
//   recherche du kit).
// - liste riche (description, grandes images, photos rondes PersonPicture) : la zone
//   fermée garde une ligne (petite image et texte), par le modèle de son ContentPresenter.

interface

uses
  System.SysUtils, System.Classes, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop,
  WinUI.Ext.ComboExXaml;

type
  TWUIComboExCore = class
  private
    FEntries: TArray<TWUIComboExEntry>;
    FSearchMode: TWUIComboSearchMode;
    FGrouped: Boolean;
    FImageSize: Integer;
    FImageShape: TWUIComboImageShape;
    FBoxEntry: Integer;              // élément affiché par la zone fermée (liste riche)
    FItemIndex: Integer;             // élément choisi (gardé hors rattachement)
    FSender: TObject;
    FOnChange: TNotifyEvent;
    // ComboBox rattaché
    FCombo: IComboBox;
    FAlive: IWUIAlive;
    FEdit: ITextBox;                 // zone de saisie du gabarit (EditableText)
    FSlots: TArray<TWUIComboExSlot>; // lignes natives
    FElements: TArray<IUIElement>;   // ComboBoxItem de chaque ligne
    FNativeOf: TArray<Integer>;      // élément -> ligne native
    FSync: Boolean;                  // sélection changée par code : pas d'OnChange
    FFilter: string;                 // filtre en cours (minuscules)
    FTyped: string;                  // frappe en cours (non éditable, texte contenu)
    FTypedAt: Cardinal;
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    procedure SetSearchMode(const Value: TWUIComboSearchMode);
    procedure SetGrouped(const Value: Boolean);
    procedure SetImageSize(const Value: Integer);
    procedure SetImageShape(const Value: TWUIComboImageShape);
    procedure UpdateSelectionBox;
    function GetText: string;
    procedure SetText(const Value: string);
    function EntryAt(ANative: Integer): Integer;
    procedure Rebuild;
    procedure ApplySearchMode;
    procedure HookEdit;
    procedure SelectionChanged;
    procedure EditTextChanged;
    procedure TextSubmitted(const E: IComboBoxTextSubmittedEventArgs);
    procedure CharacterReceived(const E: Input_ICharacterReceivedRoutedEventArgs);
    procedure PreviewKeyDown(const E: Input_IKeyRoutedEventArgs);
    procedure SelectByUser(AEntry: Integer);
    procedure DoChange;
  public
    constructor Create(ASender: TObject = nil);
    destructor Destroy; override;
    /// Rattache les éléments au ComboBox natif (ses éléments actuels sont remplacés)
    procedure Attach(const ACombo: IComboBox);
    procedure Detach;
    function IsAttached: Boolean;
    /// Remplace les éléments (sélection gardée si son texte est encore présent)
    procedure SetEntries(const AEntries: TArray<TWUIComboExEntry>);
    /// Affiche la liste filtrée par AText (éditable) ; '' : tous les éléments
    procedure ApplyFilter(const AText: string);
    /// Nombre d'éléments affichés par le filtre en cours
    function VisibleCount: Integer;
    property Entries: TArray<TWUIComboExEntry> read FEntries;
    /// Élément choisi (-1 : aucun). Par code : pas d'OnChange, comme en VCL
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    property SearchMode: TWUIComboSearchMode read FSearchMode write SetSearchMode;
    /// En-têtes de groupe (si des éléments ont un groupe)
    property Grouped: Boolean read FGrouped write SetGrouped;
    property ImageSize: Integer read FImageSize write SetImageSize;
    /// Images carrées, ou rondes (PersonPicture : photo, ou initiales sans photo)
    property ImageShape: TWUIComboImageShape read FImageShape write SetImageShape;
    /// Texte de l'élément choisi, ou texte saisi (ComboBox éditable)
    property Text: string read GetText write SetText;
    /// Choix de l'utilisateur (liste, clavier, saisie validée)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  Winapi.Windows, Winapi.Microsoft.UI.Xaml.Media, WinUI.Ext.Combos;

const
  XMLNS = 'xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation" ' +
    'xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml"';
  TYPE_AHEAD_MS = 1000;   // délai entre deux frappes d'une même recherche

{ TWUIComboExCore }

constructor TWUIComboExCore.Create(ASender: TObject);
begin
  inherited Create;
  FSender := ASender;
  if FSender = nil then
    FSender := Self;
  FSearchMode := csmStartsWith;
  FGrouped := True;
  FImageSize := CBX_IMAGE_SIZE;
  FItemIndex := -1;
  FBoxEntry := -2;
end;

destructor TWUIComboExCore.Destroy;
begin
  Detach;
  inherited;
end;

function TWUIComboExCore.IsAttached: Boolean;
begin
  Result := FCombo <> nil;
end;

procedure TWUIComboExCore.Attach(const ACombo: IComboBox);
begin
  Detach;
  if ACombo = nil then
    Exit;
  FCombo := ACombo;
  FAlive := WUINewAlive;
  Rebuild;
  ApplySearchMode;
  (FCombo as Primitives_ISelector).add_SelectionChanged(TWUISelectionChangedHandler.Create(
    procedure
    begin
      SelectionChanged;
    end, FAlive));
  // liste refermée : le filtre est levé pour la prochaine ouverture
  FCombo.add_DropDownClosed(TWUIEventHandler.Create(
    procedure
    begin
      if FFilter <> '' then
        ApplyFilter('');
      // la zone fermée reprend le modèle de l'élément à la fermeture : une ligne
      FBoxEntry := -2;
      UpdateSelectionBox;
    end, FAlive));
  FCombo.add_TextSubmitted(TWUIDelegate.New<TypedEventHandler_2__IComboBox__IComboBoxTextSubmittedEventArgs,
    IComboBoxTextSubmittedEventArgs>(
    procedure(E: IComboBoxTextSubmittedEventArgs)
    begin
      TextSubmitted(E);
    end, FAlive));
  (FCombo as IUIElement).add_CharacterReceived(TWUIDelegate.New<TypedEventHandler_2__IUIElement__Input_ICharacterReceivedRoutedEventArgs,
    Input_ICharacterReceivedRoutedEventArgs>(
    procedure(E: Input_ICharacterReceivedRoutedEventArgs)
    begin
      CharacterReceived(E);
    end, FAlive));
  // flèches dans une liste filtrée : seulement les éléments affichés
  (FCombo as IUIElement).add_PreviewKeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      PreviewKeyDown(E);
    end, FAlive));
  // zone de saisie du gabarit : appliqué à la première mise en page
  HookEdit;
  if FEdit = nil then
    (FCombo as IFrameworkElement).add_SizeChanged(TWUISizeChangedHandler.Create(
      procedure(W, H: Double)
      begin
        if FEdit = nil then
          HookEdit;
        UpdateSelectionBox;
      end, FAlive));
  UpdateSelectionBox;
end;

procedure TWUIComboExCore.Detach;
begin
  if FCombo <> nil then
    FItemIndex := GetItemIndex;
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
  FCombo := nil;
  FEdit := nil;
  FBoxEntry := -2;
  FElements := nil;
  FSlots := nil;
  FNativeOf := nil;
  FFilter := '';
end;

procedure TWUIComboExCore.HookEdit;
var
  Root: IFrameworkElement;
begin
  if (FCombo = nil) or (TVisualTreeHelper.GetChildrenCount(FCombo as IDependencyObject) = 0) then
    Exit;
  if not Supports(TVisualTreeHelper.GetChild(FCombo as IDependencyObject, 0), IFrameworkElement, Root) then
    Exit;
  if not Supports(Root.FindName(TWindowsString('EditableText')), ITextBox, FEdit) then
    Exit;
  FEdit.add_TextChanged(TWUITextChangedHandler.Create(
    procedure
    begin
      EditTextChanged;
    end, FAlive));
end;

// Recherche native (début du texte) seulement en mode csmStartsWith ; le kit fait la
// recherche par texte contenu
procedure TWUIComboExCore.ApplySearchMode;
begin
  if FCombo <> nil then
    FCombo.IsTextSearchEnabled := FSearchMode = csmStartsWith;
end;

procedure TWUIComboExCore.Rebuild;
var
  Source: IItemsControl;
begin
  if FCombo = nil then
    Exit;
  FSlots := ComboExLayout(FEntries, FGrouped);
  SetLength(FElements, Length(FSlots));
  SetLength(FNativeOf, Length(FEntries));
  // un seul chargement XAML pour toute la liste, puis les éléments sont déplacés
  Source := WUILoadXaml(ComboExXaml('x:Name', 'cbxSource', ' ' + XMLNS, FEntries, FGrouped, FImageSize,
    FImageShape)) as IItemsControl;
  var Src := Source.Items as IVector_1__IInspectable;
  var Dst := (FCombo as IItemsControl).Items as IVector_1__IInspectable;
  FSync := True;
  try
    Dst.Clear;
    for var I := 0 to High(FSlots) do
    begin
      var El := Src.GetAt(0);
      Src.RemoveAt(0);
      Dst.Append(El);
      FElements[I] := El as IUIElement;
      if FSlots[I].Entry >= 0 then
        FNativeOf[FSlots[I].Entry] := I;
    end;
    if (FItemIndex >= 0) and (FItemIndex < Length(FEntries)) then
      (FCombo as Primitives_ISelector).SelectedIndex := FNativeOf[FItemIndex]
    else
      FItemIndex := -1;
  finally
    FSync := False;
  end;
  FFilter := '';
  FBoxEntry := -2;
  UpdateSelectionBox;
end;

procedure TWUIComboExCore.SetEntries(const AEntries: TArray<TWUIComboExEntry>);
var
  OldText: string;
begin
  OldText := '';
  var Old := GetItemIndex;
  if (Old >= 0) and (Old < Length(FEntries)) then
    OldText := FEntries[Old].Text;
  FEntries := Copy(AEntries);
  FItemIndex := -1;
  if OldText <> '' then
    for var I := 0 to High(FEntries) do
      if FEntries[I].Text = OldText then
      begin
        FItemIndex := I;
        Break;
      end;
  Rebuild;
end;

function TWUIComboExCore.EntryAt(ANative: Integer): Integer;
begin
  if (ANative >= 0) and (ANative < Length(FSlots)) then
    Result := FSlots[ANative].Entry
  else
    Result := -1;
end;

function TWUIComboExCore.GetItemIndex: Integer;
begin
  if FCombo <> nil then
    Result := EntryAt((FCombo as Primitives_ISelector).SelectedIndex)
  else
    Result := FItemIndex;
end;

procedure TWUIComboExCore.SetItemIndex(const Value: Integer);
begin
  if (Value < 0) or (Value >= Length(FEntries)) then
    FItemIndex := -1
  else
    FItemIndex := Value;
  if FCombo = nil then
    Exit;
  FSync := True;
  try
    if FItemIndex < 0 then
      (FCombo as Primitives_ISelector).SelectedIndex := -1
    else
      (FCombo as Primitives_ISelector).SelectedIndex := FNativeOf[FItemIndex];
  finally
    FSync := False;
  end;
  UpdateSelectionBox;
end;

function TWUIComboExCore.GetText: string;
begin
  if (FCombo <> nil) and FCombo.IsEditable then
    Exit(WUITakeHString(FCombo.Text));
  var I := GetItemIndex;
  if (I >= 0) and (I < Length(FEntries)) then
    Result := FEntries[I].Text
  else
    Result := '';
end;

// Éditable : texte de la zone ; sinon l'élément de ce texte (aucun s'il n'y est pas)
procedure TWUIComboExCore.SetText(const Value: string);
begin
  if (FCombo <> nil) and FCombo.IsEditable then
  begin
    FCombo.Text := TWindowsString(Value);
    Exit;
  end;
  var Found := -1;
  for var I := 0 to High(FEntries) do
    if SameText(FEntries[I].Text, Value) then
    begin
      Found := I;
      Break;
    end;
  SetItemIndex(Found);
end;

procedure TWUIComboExCore.SetSearchMode(const Value: TWUIComboSearchMode);
begin
  FSearchMode := Value;
  ApplySearchMode;
  if FFilter <> '' then
    ApplyFilter('');
end;

procedure TWUIComboExCore.SetGrouped(const Value: Boolean);
begin
  if FGrouped = Value then
    Exit;
  FItemIndex := GetItemIndex;
  FGrouped := Value;
  Rebuild;
end;

procedure TWUIComboExCore.SetImageSize(const Value: Integer);
begin
  if Value <= 0 then
    FImageSize := CBX_IMAGE_SIZE
  else
    FImageSize := Value;
  FItemIndex := GetItemIndex;
  Rebuild;
end;

procedure TWUIComboExCore.SetImageShape(const Value: TWUIComboImageShape);
begin
  if FImageShape = Value then
    Exit;
  FItemIndex := GetItemIndex;
  FImageShape := Value;
  Rebuild;
end;

// Liste riche : la zone fermée affiche l'élément choisi sur une ligne (petite image et
// texte) au lieu de son modèle de liste. Le modèle du ContentPresenter du gabarit
// (lié à SelectionBoxItemTemplate) est remplacé ; liste simple : rien n'est changé
procedure TWUIComboExCore.UpdateSelectionBox;
var
  Root: IFrameworkElement;
  CP: IContentPresenter;
begin
  if (FCombo = nil) or not ComboExIsRich(FEntries, FImageSize) then
    Exit;
  var I := GetItemIndex;
  if (I < 0) or (I = FBoxEntry) then
    Exit;
  if TVisualTreeHelper.GetChildrenCount(FCombo as IDependencyObject) = 0 then
    Exit;   // gabarit pas encore appliqué : SizeChanged rappellera
  if not Supports(TVisualTreeHelper.GetChild(FCombo as IDependencyObject, 0), IFrameworkElement, Root) or
    not Supports(Root.FindName(TWindowsString('ContentPresenter')), IContentPresenter, CP) then
    Exit;
  CP.ContentTemplate := WUILoadXaml(ComboExSelectionXaml(FEntries[I], FImageShape)) as IDataTemplate;
  FBoxEntry := I;
end;

procedure TWUIComboExCore.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(FSender);
end;

procedure TWUIComboExCore.SelectionChanged;
begin
  UpdateSelectionBox;
  if FSync then
    Exit;
  FItemIndex := GetItemIndex;
  DoChange;
end;

procedure TWUIComboExCore.SelectByUser(AEntry: Integer);
begin
  if (FCombo = nil) or (AEntry < 0) or (AEntry >= Length(FEntries)) then
    Exit;
  // SelectionChanged natif : OnChange
  (FCombo as Primitives_ISelector).SelectedIndex := FNativeOf[AEntry];
end;

procedure TWUIComboExCore.ApplyFilter(const AText: string);
begin
  FFilter := AText.Trim.ToLower;
  for var I := 0 to High(FSlots) do
  begin
    var Show := True;
    if FFilter <> '' then
      if FSlots[I].Entry >= 0 then
        Show := ComboExMatches(FEntries[FSlots[I].Entry].Text, FFilter, FSearchMode)
      else
      begin
        // en-tête : affiché si un élément de son groupe l'est
        Show := False;
        var J := I + 1;
        while (J <= High(FSlots)) and (FSlots[J].Entry >= 0) do
        begin
          if ComboExMatches(FEntries[FSlots[J].Entry].Text, FFilter, FSearchMode) then
          begin
            Show := True;
            Break;
          end;
          Inc(J);
        end;
      end;
    ExtSetVis(FElements[I], Show);
  end;
end;


function TWUIComboExCore.VisibleCount: Integer;
begin
  Result := 0;
  for var I := 0 to High(FSlots) do
    if (FSlots[I].Entry >= 0) and (FElements[I].get_Visibility = Winapi.Microsoft.CommonTypes.Visibility.Visible) then
      Inc(Result);
end;

// Saisie dans un ComboBox éditable : la liste ne garde que les éléments correspondants.
// Le texte posé par le choix d'un élément (liste, flèches) ne change pas le filtre
procedure TWUIComboExCore.EditTextChanged;
begin
  if (FCombo = nil) or not FCombo.IsEditable or (FSearchMode = csmNone) then
    Exit;
  var T := WUITakeHString(FEdit.Text);
  var Sel := GetItemIndex;
  if (Sel >= 0) and (T = FEntries[Sel].Text) then
    Exit;
  ApplyFilter(T);
  if FFilter = '' then
    Exit;
  var Count := VisibleCount;
  if Count = 0 then
    FCombo.IsDropDownOpen := False
  else if not FCombo.IsDropDownOpen then
    FCombo.IsDropDownOpen := True;
end;

// Saisie validée (Entrée, sortie de la zone) : l'élément de ce texte, sans tenir compte
// de la casse ; sinon le texte libre reste (comportement natif)
procedure TWUIComboExCore.TextSubmitted(const E: IComboBoxTextSubmittedEventArgs);
begin
  var T := WUITakeHString(E.Text).Trim;
  for var I := 0 to High(FEntries) do
    if SameText(FEntries[I].Text, T) then
    begin
      E.Handled := True;
      if GetItemIndex <> I then
        SelectByUser(I);
      FCombo.Text := TWindowsString(FEntries[I].Text);
      Exit;
    end;
end;

// Liste filtrée ouverte (éditable) : les flèches passent d'un élément affiché au
// suivant (la navigation native passerait par les éléments masqués). Le choix met le
// texte de l'élément dans la zone, sans changer le filtre (EditTextChanged)
procedure TWUIComboExCore.PreviewKeyDown(const E: Input_IKeyRoutedEventArgs);
begin
  if (FCombo = nil) or (FFilter = '') or not FCombo.IsDropDownOpen then
    Exit;
  var Step := 0;
  if E.Key = VirtualKey.Down then
    Step := 1
  else if E.Key = VirtualKey.Up then
    Step := -1;
  if Step = 0 then
    Exit;
  E.Handled := True;
  // élément choisi masqué par le filtre (ou aucun) : depuis le haut (bas pour Haut)
  var I := (FCombo as Primitives_ISelector).SelectedIndex;
  if (I < 0) or (I > High(FSlots)) or (FElements[I].get_Visibility <> Winapi.Microsoft.CommonTypes.Visibility.Visible) then
    if Step > 0 then
      I := -1
    else
      I := Length(FSlots);
  repeat
    Inc(I, Step);
  until (I < 0) or (I > High(FSlots)) or ((FSlots[I].Entry >= 0) and
    (FElements[I].get_Visibility = Winapi.Microsoft.CommonTypes.Visibility.Visible));
  if (I >= 0) and (I <= High(FSlots)) then
    SelectByUser(FSlots[I].Entry);
end;

// Non éditable, texte contenu : les frappes rapprochées forment la recherche ; un
// élément qui commence par elle est préféré, puis un élément qui la contient
procedure TWUIComboExCore.CharacterReceived(const E: Input_ICharacterReceivedRoutedEventArgs);
begin
  if (FCombo = nil) or FCombo.IsEditable or (FSearchMode <> csmContains) then
    Exit;
  var Ch := E.Character;
  if Ord(Ch) < 32 then
    Exit;
  var Now := GetTickCount;
  if Now - FTypedAt > TYPE_AHEAD_MS then
    FTyped := '';
  FTypedAt := Now;
  FTyped := FTyped + string(Ch).ToLower;
  var Found := -1;
  for var Mode in [csmStartsWith, csmContains] do
  begin
    for var Slot in FSlots do
      if (Slot.Entry >= 0) and ComboExMatches(FEntries[Slot.Entry].Text, FTyped, Mode) then
      begin
        Found := Slot.Entry;
        Break;
      end;
    if Found >= 0 then
      Break;
  end;
  E.Handled := True;
  if (Found >= 0) and (Found <> GetItemIndex) then
    SelectByUser(Found);
end;

end.
