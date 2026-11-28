{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.Pickers;

// Extensions WinUI for Delphi : moteur d'exécution de LookupComboBox et DateRangePicker,
// partagé par le designer (WinUI.Ext.PickerControls) et le XAML (WinUI.Ext.XamlPickers).
// XAML : WinUI.Ext.PickerXaml.
//
// - TWUILookupCore : liste à plusieurs colonnes, valeur clé distincte du texte affiché
//   (comme TDBLookupComboBox) ; recherche dans toutes les colonnes, frappe directe dans
//   la zone fermée (la liste s'ouvre filtrée), flèches haut / bas, effacement.
// - TWUIDateRangeCore : plage de dates choisie dans un CalendarView natif (premier jour
//   puis dernier jour, la plage est cochée) ou parmi des plages prédéfinies.
//
// Comme pour les ComboBox étendus : les gestionnaires ne capturent pas l'élément natif ;
// les objets Delphi sont protégés par un témoin de vie (IWUIAlive).

interface

uses
  System.SysUtils, System.Classes, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop;

type
  /// Ligne : textes des colonnes affichées
  TWUILookupRow = TArray<string>;

  TWUILookupCore = class
  private
    FTitles: TArray<string>;
    FKeys: TArray<string>;
    FRows: TArray<TWUILookupRow>;
    FKeyValue: string;
    FListFieldIndex: Integer;
    FPlaceholder: string;
    FHeader: string;
    FSearchThreshold: Integer;
    FClearButton: Boolean;
    FOnChange: TNotifyEvent;
    FSender: TObject;
    // élément rattaché
    FAlive: IWUIAlive;
    FBox: IButton;
    FHeaderText: ITextBlock;
    FPlaceholderText: ITextBlock;
    FText: ITextBlock;
    FClear: IButton;
    FFlyout: Primitives_IFlyoutBase;
    FPanel: IFrameworkElement;
    FSearch: ITextBox;
    FColumns: IPanel;
    FList: IListViewBase;
    FEmpty: IUIElement;
    FRowEls: TArray<IUIElement>;   // ligne de chaque élément de FRows (ListViewItem)
    FWidths: TArray<Single>;
    FRowsBuilt: Boolean;
    FVisible: TArray<Integer>;
    FFilter: string;
    FTyped: string;                // caractère tapé dans la zone fermée (ouverture filtrée)
    FSync: Boolean;
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    procedure SetKeyValue(const Value: string);
    function GetText: string;
    function GetCount: Integer;
    procedure SetListFieldIndex(const Value: Integer);
    procedure SetPlaceholder(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetClearButton(const Value: Boolean);
    procedure DoChange;
    procedure BuildRows;
    procedure RebuildList;
    procedure Choose(AIndex: Integer; AClose: Boolean);
    procedure FlyoutOpening;
    procedure FlyoutOpened;
    procedure ItemClicked(const AItem: IInspectable);
    procedure BoxKeyDown(const E: Input_IKeyRoutedEventArgs);
    procedure SearchKeyDown(const E: Input_IKeyRoutedEventArgs);
    procedure BoxCharacter(const E: Input_ICharacterReceivedRoutedEventArgs);
  public
    constructor Create(ASender: TObject = nil);
    destructor Destroy; override;
    /// Données : titres des colonnes (vides : pas de ligne de titres), clé et colonnes de
    /// chaque ligne. KeyValue est gardée (ligne retrouvée par sa clé)
    procedure SetData(const ATitles, AKeys: TArray<string>; const ARows: TArray<TWUILookupRow>);
    /// Lignes « Clé=Col1;Col2 » (Items d'un TStrings) ; ADelimiter sépare les colonnes
    procedure SetDataFromStrings(const ATitles: TArray<string>; AItems: TStrings; ADelimiter: Char = ';');
    function IndexOfKey(const AKey: string): Integer;
    function Key(AIndex: Integer): string;
    function Row(AIndex: Integer): TWUILookupRow;
    /// Rattache l'état à l'élément XAML (racine Grid de LookupComboContentXaml) nommé AName
    procedure Attach(const ARoot: IFrameworkElement; const AName: string);
    procedure Detach;
    function IsAttached: Boolean;
    procedure Refresh;
    property Count: Integer read GetCount;
    property Titles: TArray<string> read FTitles;
    /// Clé de la ligne choisie ('' : aucune). Une clé absente de la liste est gardée
    /// (texte vide), comme TDBLookupComboBox ; par code : pas d'OnChange
    property KeyValue: string read FKeyValue write SetKeyValue;
    /// Ligne choisie (-1 : aucune)
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    /// Texte affiché : colonne ListFieldIndex de la ligne choisie
    property Text: string read GetText;
    property ListFieldIndex: Integer read FListFieldIndex write SetListFieldIndex;
    property PlaceholderText: string read FPlaceholder write SetPlaceholder;
    property Header: string read FHeader write SetHeader;
    /// Recherche affichée à partir de ce nombre de lignes (0 : seulement après une frappe)
    property SearchThreshold: Integer read FSearchThreshold write FSearchThreshold;
    property ClearButton: Boolean read FClearButton write SetClearButton;
    /// Choix changé par l'utilisateur (liste, flèches, effacement)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TWUIDateRangeCore = class
  private
    FStart: TDate;
    FEnd: TDate;
    FMinDate: TDate;
    FMaxDate: TDate;
    FPending: TDate;   // premier jour cliqué, en attente du dernier
    FFormat: string;
    FPlaceholder: string;
    FHeader: string;
    FShowPresets: Boolean;
    FOnChange: TNotifyEvent;
    FSender: TObject;
    // élément rattaché
    FAlive: IWUIAlive;
    FBox: IButton;
    FHeaderText: ITextBlock;
    FPlaceholderText: ITextBlock;
    FText: ITextBlock;
    FClear: IButton;
    FFlyout: Primitives_IFlyoutBase;
    FPresets: IUIElement;
    FCalendar: ICalendarView;
    FHint: ITextBlock;
    FSync: Boolean;
    procedure SetFormat(const Value: string);
    procedure SetPlaceholder(const Value: string);
    procedure SetHeader(const Value: string);
    procedure SetShowPresets(const Value: Boolean);
    procedure SetMinDate(const Value: TDate);
    procedure SetMaxDate(const Value: TDate);
    function GetText: string;
    procedure DoChange;
    procedure ApplyLimits;
    procedure SelectDays(AFrom, ATo: TDate);
    procedure DayClicked(ADay: TDate);
    procedure Commit(AFrom, ATo: TDate);
    function Clamp(ADay: TDate): TDate;
    function PresetProc(AIndex: Integer): TProc;
    procedure FlyoutOpening;
    procedure DatesChanged(const E: ICalendarViewSelectedDatesChangedEventArgs);
  public
    constructor Create(ASender: TObject = nil);
    destructor Destroy; override;
    procedure Attach(const ARoot: IFrameworkElement; const AName: string);
    procedure Detach;
    function IsAttached: Boolean;
    procedure Refresh;
    /// Plage par code (pas d'OnChange) ; dates remises dans l'ordre. 0, 0 : aucune
    procedure SetRange(AStart, AEnd: TDate);
    procedure Clear;
    /// Premier et dernier jour (0 : pas de plage)
    property StartDate: TDate read FStart;
    property EndDate: TDate read FEnd;
    property MinDate: TDate read FMinDate write SetMinDate;
    property MaxDate: TDate read FMaxDate write SetMaxDate;
    /// Format des dates (FormatDateTime, '' : date courte de la langue)
    property DateFormat: string read FFormat write SetFormat;
    property Text: string read GetText;
    property PlaceholderText: string read FPlaceholder write SetPlaceholder;
    property Header: string read FHeader write SetHeader;
    property ShowPresets: Boolean read FShowPresets write SetShowPresets;
    /// Plage changée par l'utilisateur (calendrier, plage prédéfinie, effacement)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  System.Math, System.Types, System.DateUtils, Winapi.Foundation, WinUI.Ext.ComboXaml, WinUI.Ext.Combos,
  WinUI.Ext.PickerXaml, WinUI.Xaml.Lang;

type
  TLkItemClickHandler = class(TWUIProcHandler<IInspectable>, ItemClickEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: IItemClickEventArgs); safecall;
  end;

  TLkCharHandler = class(TWUIProcHandler<Input_ICharacterReceivedRoutedEventArgs>,
    TypedEventHandler_2__IUIElement__Input_ICharacterReceivedRoutedEventArgs)
  public
    procedure Invoke(sender: IUIElement; args: Input_ICharacterReceivedRoutedEventArgs); safecall;
  end;

  TDrDatesHandler = class(TWUIProcHandler<ICalendarViewSelectedDatesChangedEventArgs>,
    TypedEventHandler_2__ICalendarView__ICalendarViewSelectedDatesChangedEventArgs)
  public
    procedure Invoke(sender: ICalendarView; args: ICalendarViewSelectedDatesChangedEventArgs); safecall;
  end;

procedure TLkItemClickHandler.Invoke(sender: IInspectable; e: IItemClickEventArgs);
begin
  Fire(e.ClickedItem);
end;

procedure TLkCharHandler.Invoke(sender: IUIElement; args: Input_ICharacterReceivedRoutedEventArgs);
begin
  Fire(args);
end;

procedure TDrDatesHandler.Invoke(sender: ICalendarView; args: ICalendarViewSelectedDatesChangedEventArgs);
begin
  Fire(args);
end;

function FindPart(const ARoot: IFrameworkElement; const AName, ASuffix: string): IInspectable;
begin
  Result := ARoot.FindName(TWindowsString(AName + ASuffix));
  if Result = nil then
    raise Exception.CreateFmt('%s: part %s not found', [AName, ASuffix]);
end;

// Hauteur du bouton ✕ selon la densité (comme le MultiComboBox)
procedure SizeClearButton(const ABox, AClear: IInspectable);
begin
  var H := ExtChipHeight(ExtBoxMinHeight(ABox));
  (AClear as IFrameworkElement).Height := H;
  (AClear as IFrameworkElement).Width := H + 4;
end;

{ TWUILookupCore }

constructor TWUILookupCore.Create(ASender: TObject);
begin
  inherited Create;
  FSender := ASender;
  if FSender = nil then
    FSender := Self;
  FSearchThreshold := MCB_SEARCH_THRESHOLD;
  FClearButton := True;
  FListFieldIndex := 0;
end;

destructor TWUILookupCore.Destroy;
begin
  Detach;
  inherited;
end;

procedure TWUILookupCore.SetData(const ATitles, AKeys: TArray<string>; const ARows: TArray<TWUILookupRow>);
begin
  FTitles := ATitles;
  FKeys := AKeys;
  FRows := ARows;
  SetLength(FRows, Length(FKeys));
  FRowsBuilt := False;
  FRowEls := nil;
  if IsAttached then
  begin
    if FFlyout.IsOpen then
    begin
      BuildRows;
      RebuildList;
    end;
    Refresh;
  end;
end;

procedure TWUILookupCore.SetDataFromStrings(const ATitles: TArray<string>; AItems: TStrings; ADelimiter: Char);
var
  Keys: TArray<string>;
  Rows: TArray<TWUILookupRow>;
begin
  SetLength(Keys, AItems.Count);
  SetLength(Rows, AItems.Count);
  for var I := 0 to AItems.Count - 1 do
  begin
    var S := AItems[I];
    var P := Pos('=', S);
    var Values: string;
    // sans « = » : la ligne est sa propre clé
    if P > 0 then
    begin
      Keys[I] := Copy(S, 1, P - 1).Trim;
      Values := Copy(S, P + 1, MaxInt);
    end
    else
    begin
      Keys[I] := S.Trim;
      Values := S;
    end;
    var Cells := Values.Split([ADelimiter]);
    for var C := 0 to High(Cells) do
      Cells[C] := Cells[C].Trim;
    Rows[I] := Cells;
  end;
  SetData(ATitles, Keys, Rows);
end;

function TWUILookupCore.IndexOfKey(const AKey: string): Integer;
begin
  if AKey = '' then
    Exit(-1);
  for var I := 0 to High(FKeys) do
    if SameText(FKeys[I], AKey) then
      Exit(I);
  Result := -1;
end;

function TWUILookupCore.Key(AIndex: Integer): string;
begin
  if (AIndex >= 0) and (AIndex <= High(FKeys)) then
    Result := FKeys[AIndex]
  else
    Result := '';
end;

function TWUILookupCore.Row(AIndex: Integer): TWUILookupRow;
begin
  if (AIndex >= 0) and (AIndex <= High(FRows)) then
    Result := FRows[AIndex]
  else
    Result := nil;
end;

function TWUILookupCore.GetCount: Integer;
begin
  Result := Length(FKeys);
end;

function TWUILookupCore.GetItemIndex: Integer;
begin
  Result := IndexOfKey(FKeyValue);
end;

procedure TWUILookupCore.SetItemIndex(const Value: Integer);
begin
  SetKeyValue(Key(Value));
end;

procedure TWUILookupCore.SetKeyValue(const Value: string);
begin
  FKeyValue := Value;
  Refresh;
end;

function TWUILookupCore.GetText: string;
begin
  var R := Row(GetItemIndex);
  if (FListFieldIndex >= 0) and (FListFieldIndex <= High(R)) then
    Result := R[FListFieldIndex]
  else if Length(R) > 0 then
    Result := R[0]
  else
    Result := '';
end;

procedure TWUILookupCore.SetListFieldIndex(const Value: Integer);
begin
  FListFieldIndex := Max(0, Value);
  FRowsBuilt := False;   // colonne principale mise en avant dans les lignes
  FRowEls := nil;
  Refresh;
end;

procedure TWUILookupCore.SetPlaceholder(const Value: string);
begin
  FPlaceholder := Value;
  if FPlaceholderText <> nil then
    FPlaceholderText.Text := TWindowsString(Value);
end;

procedure TWUILookupCore.SetHeader(const Value: string);
begin
  FHeader := Value;
  if FHeaderText <> nil then
  begin
    FHeaderText.Text := TWindowsString(Value);
    ExtSetVis(FHeaderText, Value <> '');
  end;
end;

procedure TWUILookupCore.SetClearButton(const Value: Boolean);
begin
  FClearButton := Value;
  Refresh;
end;

procedure TWUILookupCore.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(FSender);
end;

function TWUILookupCore.IsAttached: Boolean;
begin
  Result := FBox <> nil;
end;

procedure TWUILookupCore.Attach(const ARoot: IFrameworkElement; const AName: string);

  function Part(const ASuffix: string): IInspectable;
  begin
    Result := FindPart(ARoot, AName, ASuffix);
  end;

begin
  Detach;
  FAlive := WUINewAlive;
  FBox := Part(PK_BOX) as IButton;
  FHeaderText := Part(PK_HEADER) as ITextBlock;
  FPlaceholderText := Part(PK_PLACEHOLDER) as ITextBlock;
  FText := Part(PK_TEXT) as ITextBlock;
  FClear := Part(PK_CLEAR) as IButton;
  FFlyout := Part(PK_FLYOUT) as Primitives_IFlyoutBase;
  FPanel := Part(PK_PANEL) as IFrameworkElement;
  FSearch := Part(LK_SEARCH) as ITextBox;
  FColumns := Part(LK_COLUMNS) as IPanel;
  FList := Part(LK_LIST) as IListViewBase;
  FEmpty := Part(LK_EMPTY) as IUIElement;
  FRowsBuilt := False;
  FRowEls := nil;
  SetPlaceholder(FPlaceholder);
  SetHeader(FHeader);

  FFlyout.add_Opening(TWUIEventHandler.Create(
    procedure
    begin
      FlyoutOpening;
    end, FAlive));
  FFlyout.add_Opened(TWUIEventHandler.Create(
    procedure
    begin
      FlyoutOpened;
    end, FAlive));
  FFlyout.add_Closed(TWUIEventHandler.Create(
    procedure
    begin
      FTyped := '';
    end, FAlive));
  FList.add_ItemClick(TLkItemClickHandler.Create(
    procedure(AItem: IInspectable)
    begin
      ItemClicked(AItem);
    end, FAlive));
  FSearch.add_TextChanged(TWUITextChangedHandler.Create(
    procedure
    begin
      var S := WUITakeHString(FSearch.Text).Trim.ToLower;
      if S <> FFilter then
      begin
        FFilter := S;
        RebuildList;
      end;
    end, FAlive));
  (FSearch as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      SearchKeyDown(E);
    end, FAlive));
  (FClear as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      if FKeyValue = '' then
        Exit;
      FKeyValue := '';
      Refresh;
      DoChange;
      (FBox as IUIElement).Focus(FocusState.Programmatic);
    end, FAlive));
  (FBox as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      BoxKeyDown(E);
    end, FAlive));
  (FBox as IUIElement).add_CharacterReceived(TLkCharHandler.Create(
    procedure(E: Input_ICharacterReceivedRoutedEventArgs)
    begin
      BoxCharacter(E);
    end, FAlive));
  // densité résolue après le chargement : bouton ✕ ajusté
  (FBox as IFrameworkElement).add_SizeChanged(TWUISizeChangedHandler.Create(
    procedure(W, H: Double)
    begin
      SizeClearButton(FBox, FClear);
    end, FAlive));
  Refresh;
end;

procedure TWUILookupCore.Detach;
begin
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
  FBox := nil;
  FHeaderText := nil;
  FPlaceholderText := nil;
  FText := nil;
  FClear := nil;
  FFlyout := nil;
  FPanel := nil;
  FSearch := nil;
  FColumns := nil;
  FList := nil;
  FEmpty := nil;
  FRowEls := nil;
  FVisible := nil;
  FRowsBuilt := False;
end;

procedure TWUILookupCore.Refresh;
begin
  if FText = nil then
    Exit;
  var S := GetText;
  FText.Text := TWindowsString(S);
  ExtSetVis(FText, S <> '');
  ExtSetVis(FPlaceholderText, S = '');
  ExtSetVis(FClear, FClearButton and (FKeyValue <> ''));
  SizeClearButton(FBox, FClear);
end;

// Lignes de la liste, créées à la première ouverture (et après un changement de données) :
// largeur de chaque colonne mesurée sur ses textes, puis un seul chargement XAML
procedure TWUILookupCore.BuildRows;
const
  MaxColumnWidth = 320;
var
  Cols: Integer;
  Infinite: TSizeF;
begin
  if FRowsBuilt or (FList = nil) then
    Exit;
  FRowsBuilt := True;
  Cols := Length(FTitles);
  for var R in FRows do
    Cols := Max(Cols, Length(R));
  SetLength(FWidths, Cols);
  Infinite.Width := Infinity;
  Infinite.Height := Infinity;
  var TB := WUILoadXaml('<TextBlock xmlns="http://schemas.microsoft.com/winfx/2006/xaml/presentation"/>') as ITextBlock;
  for var C := 0 to Cols - 1 do
  begin
    var W: Single := 0;
    for var R in FRows do
      if (C <= High(R)) and (R[C] <> '') then
      begin
        TB.Text := TWindowsString(R[C]);
        (TB as IUIElement).Measure(Infinite);
        W := Max(W, (TB as IUIElement).DesiredSize.Width);
      end;
    if (C <= High(FTitles)) and (FTitles[C] <> '') then
    begin
      TB.Text := TWindowsString(FTitles[C]);
      (TB as IUIElement).Measure(Infinite);
      W := Max(W, (TB as IUIElement).DesiredSize.Width);
    end;
    FWidths[C] := Min(MaxColumnWidth, W + 2);
  end;
  // lignes : ListViewItem (leur propre conteneur), réutilisées par le filtre
  var Main := FListFieldIndex;
  if Cols <= 1 then
    Main := -1;
  var Panel := WUILoadXaml(LookupRowsXaml(FRows, FWidths, Main)) as IPanel;
  var Children := Panel.Children as IVector_1__IUIElement;
  SetLength(FRowEls, Children.Size);
  for var I := 0 to High(FRowEls) do
    FRowEls[I] := Children.GetAt(I);
  Children.Clear;
  // titres
  var TitleChildren := FColumns.Children as IVector_1__IUIElement;
  TitleChildren.Clear;
  var HasTitles := False;
  for var T in FTitles do
    if T <> '' then
      HasTitles := True;
  if HasTitles then
    TitleChildren.Append(WUILoadXaml(LookupTitlesXaml(FTitles, FWidths)) as IUIElement);
  ExtSetVis(FColumns, HasTitles);
end;

// Lignes affichées : celles dont une colonne contient la recherche ; la ligne choisie
// est sélectionnée et visible
procedure TWUILookupCore.RebuildList;
begin
  if FList = nil then
    Exit;
  BuildRows;
  FSync := True;
  try
    FVisible := nil;
    for var I := 0 to High(FRows) do
    begin
      var Match := FFilter = '';
      if not Match then
        for var S in FRows[I] do
          if S.ToLower.Contains(FFilter) then
          begin
            Match := True;
            Break;
          end;
      if Match then
        FVisible := FVisible + [I];
    end;
    var Vec := (FList as IItemsControl).Items as Winapi.CommonTypes.IVector_1__IInspectable;
    Vec.Clear;
    for var I in FVisible do
      Vec.Append(FRowEls[I]);
    ExtSetVis(FEmpty, (Length(FVisible) = 0) and (Length(FRows) > 0));
    var Cur := GetItemIndex;
    var Sel: IInspectable := nil;
    if Cur >= 0 then
      for var I in FVisible do
        if I = Cur then
          Sel := FRowEls[I];
    // recherche : la première ligne trouvée est proposée (Entrée la choisit)
    if (Sel = nil) and (FFilter <> '') and (Length(FVisible) > 0) then
      Sel := FRowEls[FVisible[0]];
    (FList as Primitives_ISelector).SelectedItem := Sel;
    if Sel <> nil then
      FList.ScrollIntoView(Sel);
  finally
    FSync := False;
  end;
end;

procedure TWUILookupCore.Choose(AIndex: Integer; AClose: Boolean);
begin
  if (AIndex < 0) or (AIndex >= Count) then
    Exit;
  var Changed := not SameText(FKeys[AIndex], FKeyValue);
  FKeyValue := FKeys[AIndex];
  Refresh;
  if AClose and (FFlyout <> nil) then
    FFlyout.Hide;
  if Changed then
    DoChange;
end;

procedure TWUILookupCore.FlyoutOpening;
begin
  BuildRows;
  var ShowSearch := (FTyped <> '') or ((FSearchThreshold > 0) and (Count >= FSearchThreshold));
  ExtSetVis(FSearch, ShowSearch);
  FFilter := FTyped.Trim.ToLower;
  FSearch.Text := TWindowsString(FTyped);   // TextChanged : filtre déjà à jour
  // largeur : celle de la zone, ou celle des colonnes si elles sont plus larges
  var W: Single := 16 + 12 + 24;   // marges d'un ListViewItem, barre de défilement
  for var I := 0 to High(FWidths) do
    W := W + FWidths[I] + IfThen(I > 0, LK_COLUMN_GAP, 0);
  FPanel.Width := Max(Max(160, W), (FBox as IFrameworkElement).ActualWidth - 8);
  RebuildList;
end;

procedure TWUILookupCore.FlyoutOpened;
begin
  if (FSearch as IUIElement).get_Visibility = Winapi.Microsoft.CommonTypes.Visibility.Visible then
  begin
    (FSearch as IUIElement).Focus(FocusState.Programmatic);
    FSearch.SelectionStart := Length(FTyped);
  end
  else
    (FList as IUIElement).Focus(FocusState.Programmatic);
end;

procedure TWUILookupCore.ItemClicked(const AItem: IInspectable);
var
  FE: IFrameworkElement;
begin
  if Supports(AItem, IFrameworkElement, FE) and (FE.Tag <> nil) then
    Choose(StrToIntDef(WUIUnboxString(FE.Tag), -1), True);
end;

// Zone fermée : flèches (ligne précédente / suivante), Suppr / Retour arrière (effacement)
procedure TWUILookupCore.BoxKeyDown(const E: Input_IKeyRoutedEventArgs);
begin
  if FFlyout.IsOpen then
    Exit;
  var Cur := GetItemIndex;
  if E.Key = VirtualKey.Down then
  begin
    Choose(IfThen(Cur < 0, 0, Min(Count - 1, Cur + 1)), False);
    E.Handled := True;
  end
  else if E.Key = VirtualKey.Up then
  begin
    if Cur > 0 then
      Choose(Cur - 1, False);
    E.Handled := True;
  end
  else if ((E.Key = VirtualKey.Delete) or (E.Key = VirtualKey.Back)) and FClearButton and (FKeyValue <> '') then
  begin
    FKeyValue := '';
    Refresh;
    DoChange;
    E.Handled := True;
  end;
end;

// Recherche : Bas passe à la liste, Entrée choisit la ligne proposée
procedure TWUILookupCore.SearchKeyDown(const E: Input_IKeyRoutedEventArgs);
begin
  if E.Key = VirtualKey.Down then
  begin
    if (FList as Primitives_ISelector).SelectedIndex < 0 then
      (FList as Primitives_ISelector).SelectedIndex := 0;
    (FList as IUIElement).Focus(FocusState.Keyboard);
    E.Handled := True;
  end
  else if E.Key = VirtualKey.Enter then
  begin
    var I := (FList as Primitives_ISelector).SelectedIndex;
    if (I < 0) and (Length(FVisible) > 0) then
      I := 0;
    if (I >= 0) and (I <= High(FVisible)) then
      Choose(FVisible[I], True);
    E.Handled := True;
  end;
end;

// Frappe dans la zone fermée : la liste s'ouvre, filtrée par ce caractère
procedure TWUILookupCore.BoxCharacter(const E: Input_ICharacterReceivedRoutedEventArgs);
begin
  var C := E.Character;
  if (C <= ' ') or FFlyout.IsOpen then
    Exit;
  FTyped := C;
  E.Handled := True;
  FFlyout.ShowAt(FBox as IFrameworkElement);
end;

{ TWUIDateRangeCore }

constructor TWUIDateRangeCore.Create(ASender: TObject);
begin
  inherited Create;
  FSender := ASender;
  if FSender = nil then
    FSender := Self;
  FShowPresets := True;
end;

destructor TWUIDateRangeCore.Destroy;
begin
  Detach;
  inherited;
end;

procedure TWUIDateRangeCore.DoChange;
begin
  if Assigned(FOnChange) then
    FOnChange(FSender);
end;

function TWUIDateRangeCore.GetText: string;
begin
  Result := DateRangeText(FStart, FEnd, FFormat);
end;

procedure TWUIDateRangeCore.SetRange(AStart, AEnd: TDate);
begin
  AStart := DateOf(AStart);
  AEnd := DateOf(AEnd);
  if AStart = 0 then
    AStart := AEnd;
  if AEnd = 0 then
    AEnd := AStart;
  if AEnd < AStart then
  begin
    var T := AStart;
    AStart := AEnd;
    AEnd := T;
  end;
  FStart := AStart;
  FEnd := AEnd;
  Refresh;
end;

procedure TWUIDateRangeCore.Clear;
begin
  SetRange(0, 0);
end;

procedure TWUIDateRangeCore.SetFormat(const Value: string);
begin
  FFormat := Value;
  Refresh;
end;

procedure TWUIDateRangeCore.SetPlaceholder(const Value: string);
begin
  FPlaceholder := Value;
  if FPlaceholderText <> nil then
    FPlaceholderText.Text := TWindowsString(Value);
end;

procedure TWUIDateRangeCore.SetHeader(const Value: string);
begin
  FHeader := Value;
  if FHeaderText <> nil then
  begin
    FHeaderText.Text := TWindowsString(Value);
    ExtSetVis(FHeaderText, Value <> '');
  end;
end;

procedure TWUIDateRangeCore.SetShowPresets(const Value: Boolean);
begin
  FShowPresets := Value;
  if FPresets <> nil then
    ExtSetVis(FPresets, Value);
end;

procedure TWUIDateRangeCore.SetMinDate(const Value: TDate);
begin
  FMinDate := DateOf(Value);
  ApplyLimits;
end;

procedure TWUIDateRangeCore.SetMaxDate(const Value: TDate);
begin
  FMaxDate := DateOf(Value);
  ApplyLimits;
end;

procedure TWUIDateRangeCore.ApplyLimits;
begin
  if FCalendar = nil then
    Exit;
  if FMinDate <> 0 then
    FCalendar.MinDate := WUIDateToWinRT(FMinDate);
  if FMaxDate <> 0 then
    FCalendar.MaxDate := WUIDateToWinRT(FMaxDate);
end;

function TWUIDateRangeCore.Clamp(ADay: TDate): TDate;
begin
  Result := ADay;
  if (FMinDate <> 0) and (Result < FMinDate) then
    Result := FMinDate;
  if (FMaxDate <> 0) and (Result > FMaxDate) then
    Result := FMaxDate;
end;

function TWUIDateRangeCore.IsAttached: Boolean;
begin
  Result := FBox <> nil;
end;

function TWUIDateRangeCore.PresetProc(AIndex: Integer): TProc;
begin
  Result :=
    procedure
    var
      S, E: TDateTime;
    begin
      DateRangePreset(AIndex, Date, S, E);
      Commit(Clamp(S), Clamp(E));
    end;
end;

procedure TWUIDateRangeCore.Attach(const ARoot: IFrameworkElement; const AName: string);

  function Part(const ASuffix: string): IInspectable;
  begin
    Result := FindPart(ARoot, AName, ASuffix);
  end;

begin
  Detach;
  FAlive := WUINewAlive;
  FBox := Part(PK_BOX) as IButton;
  FHeaderText := Part(PK_HEADER) as ITextBlock;
  FPlaceholderText := Part(PK_PLACEHOLDER) as ITextBlock;
  FText := Part(PK_TEXT) as ITextBlock;
  FClear := Part(PK_CLEAR) as IButton;
  FFlyout := Part(PK_FLYOUT) as Primitives_IFlyoutBase;
  FPresets := Part(DR_PRESETS) as IUIElement;
  FCalendar := Part(DR_CALENDAR) as ICalendarView;
  FHint := Part(DR_HINT) as ITextBlock;
  SetPlaceholder(FPlaceholder);
  SetHeader(FHeader);
  SetShowPresets(FShowPresets);
  ApplyLimits;

  FFlyout.add_Opening(TWUIEventHandler.Create(
    procedure
    begin
      FlyoutOpening;
    end, FAlive));
  FFlyout.add_Closed(TWUIEventHandler.Create(
    procedure
    begin
      FPending := 0;
    end, FAlive));
  FCalendar.add_SelectedDatesChanged(TDrDatesHandler.Create(
    procedure(E: ICalendarViewSelectedDatesChangedEventArgs)
    begin
      DatesChanged(E);
    end, FAlive));
  for var I := 0 to DR_PRESET_COUNT - 1 do
    (Part(DR_PRESET + IntToStr(I)) as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(PresetProc(I), FAlive));
  (FClear as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      if FStart = 0 then
        Exit;
      Clear;
      DoChange;
      (FBox as IUIElement).Focus(FocusState.Programmatic);
    end, FAlive));
  (FBox as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      if ((E.Key = VirtualKey.Delete) or (E.Key = VirtualKey.Back)) and (FStart <> 0) and not FFlyout.IsOpen then
      begin
        Clear;
        DoChange;
        E.Handled := True;
      end;
    end, FAlive));
  (FBox as IFrameworkElement).add_SizeChanged(TWUISizeChangedHandler.Create(
    procedure(W, H: Double)
    begin
      SizeClearButton(FBox, FClear);
    end, FAlive));
  Refresh;
end;

procedure TWUIDateRangeCore.Detach;
begin
  if FAlive <> nil then
  begin
    FAlive.Kill;
    FAlive := nil;
  end;
  FBox := nil;
  FHeaderText := nil;
  FPlaceholderText := nil;
  FText := nil;
  FClear := nil;
  FFlyout := nil;
  FPresets := nil;
  FCalendar := nil;
  FHint := nil;
end;

procedure TWUIDateRangeCore.Refresh;
begin
  if FText = nil then
    Exit;
  var S := GetText;
  FText.Text := TWindowsString(S);
  ExtSetVis(FText, S <> '');
  ExtSetVis(FPlaceholderText, S = '');
  ExtSetVis(FClear, FStart <> 0);
  SizeClearButton(FBox, FClear);
end;

// Jours cochés dans le calendrier (par code : pas un clic)
procedure TWUIDateRangeCore.SelectDays(AFrom, ATo: TDate);
const
  MaxDays = 1000;   // plage très longue : seuls les premiers jours sont cochés
begin
  FSync := True;
  try
    var V := FCalendar.SelectedDates;
    V.Clear;
    if AFrom = 0 then
      Exit;
    var D := AFrom;
    var N := 0;
    while (D <= ATo) and (N < MaxDays) do
    begin
      V.Append(WUIDateToWinRT(D));
      D := D + 1;
      Inc(N);
    end;
  finally
    FSync := False;
  end;
end;

// Ouverture : la plage en cours est cochée, son mois affiché ; nouveau choix à faire
procedure TWUIDateRangeCore.FlyoutOpening;
begin
  FPending := 0;
  FHint.Text := TWindowsString(XT(sDrFirst));
  SelectDays(FStart, FEnd);
  if FStart <> 0 then
    FCalendar.SetDisplayDate(WUIDateToWinRT(FStart))
  else
    FCalendar.SetDisplayDate(WUIDateToWinRT(Clamp(Date)));
end;

// Clic sur un jour : en mode Multiple, il est coché (ajouté) ou décoché (retiré)
procedure TWUIDateRangeCore.DatesChanged(const E: ICalendarViewSelectedDatesChangedEventArgs);
begin
  if FSync then
    Exit;
  if E.AddedDates.Size > 0 then
    DayClicked(WUIWinRTToDate(E.AddedDates.GetAt(0)))
  else if E.RemovedDates.Size > 0 then
    DayClicked(WUIWinRTToDate(E.RemovedDates.GetAt(0)));
end;

// Premier clic : début de la plage (seul jour coché) ; second clic : fin, la plage est
// choisie et la liste se ferme. Deux clics sur le même jour : une plage d'un jour
procedure TWUIDateRangeCore.DayClicked(ADay: TDate);
begin
  if FPending = 0 then
  begin
    FPending := ADay;
    SelectDays(ADay, ADay);
    FHint.Text := TWindowsString(XT(sDrLast));
  end
  else
  begin
    var First := FPending;
    FPending := 0;
    if ADay < First then
      Commit(ADay, First)
    else
      Commit(First, ADay);
  end;
end;

procedure TWUIDateRangeCore.Commit(AFrom, ATo: TDate);
begin
  var Changed := (DateOf(AFrom) <> FStart) or (DateOf(ATo) <> FEnd);
  SetRange(AFrom, ATo);
  if FCalendar <> nil then
    SelectDays(FStart, FEnd);
  if FFlyout <> nil then
    FFlyout.Hide;
  if Changed then
    DoChange;
end;

end.
