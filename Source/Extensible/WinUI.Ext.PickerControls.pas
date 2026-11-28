{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.PickerControls;

// Extensions WinUI for Delphi : LookupComboBox et DateRangePicker pour le designer
// (fiches TWinUIForm, zones TWUIHost). XAML : WinUI.Ext.PickerXaml ; comportement :
// WinUI.Ext.Pickers.
//
// - TWUILookupComboBox : comme TDBLookupComboBox. La liste vient d'un TDataSource
//   (ListSource, KeyField, ListField « Nom;Capitale » : plusieurs colonnes,
//   ListFieldIndex : colonne affichée) ou de Items (« FR=France;Paris »). KeyValue est la
//   clé choisie, liée par LiveBindings à un champ (WinUI.Ext.ComboBind).
// - TWUIDateRangePicker : plage de dates (StartDate, EndDate) choisie dans un calendrier
//   déroulant ou parmi des plages prédéfinies.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.Types, Vcl.Graphics, Vcl.Controls, Data.DB,
  WinUI.Controls, WinUI.Ext.Pickers;

type
  TWUILookupComboBox = class;

  // Liste : rechargée à l'ouverture du DataSet et après une modification (pas au
  // simple déplacement du curseur)
  TWUILookupListLink = class(TDataLink)
  private
    FCombo: TWUILookupComboBox;
  protected
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
    procedure LayoutChanged; override;
  public
    constructor Create(ACombo: TWUILookupComboBox);
  end;

  TWUILookupComboBox = class(TWUIControl)
  private
    FCore: TWUILookupCore;
    FItems: TStringList;
    FColumnTitles: string;
    FListLink: TWUILookupListLink;
    FKeyField: string;
    FListField: string;
    FHeader: string;
    FTextHint: string;
    FOnChange: TNotifyEvent;
    FReloading: Boolean;
    FReloadPending: Boolean;
    function GetListSource: TDataSource;
    procedure SetListSource(const Value: TDataSource);
    procedure SetKeyField(const Value: string);
    procedure SetListField(const Value: string);
    function GetItems: TStrings;
    procedure SetItems(const Value: TStrings);
    procedure SetColumnTitles(const Value: string);
    function GetListFieldIndex: Integer;
    procedure SetListFieldIndex(const Value: Integer);
    function GetKeyValue: string;
    procedure SetKeyValue(const Value: string);
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    function GetText: string;
    function GetCount: Integer;
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    function GetSearchThreshold: Integer;
    procedure SetSearchThreshold(const Value: Integer);
    function GetClearButton: Boolean;
    procedure SetClearButton(const Value: Boolean);
    procedure ItemsChanged(Sender: TObject);
    procedure CoreChanged(Sender: TObject);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Loaded; override;
    /// LiveBindings : KeyValue est le membre observable (WinUI.Ext.ComboBind)
    function CanObserve(const ID: Integer): Boolean; override;
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Relit la liste (ListSource ou Items)
    procedure ReloadList;
    /// Clé et colonnes d'une ligne
    function Key(AIndex: Integer): string;
    function Row(AIndex: Integer): TWUILookupRow;
    property Count: Integer read GetCount;
    /// Ligne choisie (-1 : aucune) ; par code : pas d'OnChange
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    /// Texte affiché (colonne ListFieldIndex de la ligne choisie)
    property Text: string read GetText;
  published
    property Header: string read FHeader write SetHeader;
    property TextHint: string read FTextHint write SetTextHint;
    /// Liste sans base de données : « Clé=Colonne1;Colonne2 » (sans « = » : la ligne est
    /// sa propre clé). Ignorée si ListSource est renseignée
    property Items: TStrings read GetItems write SetItems;
    /// Titres des colonnes de Items, séparés par « ; » (avec ListSource : DisplayLabel)
    property ColumnTitles: string read FColumnTitles write SetColumnTitles;
    /// Source de la liste (comme TDBLookupComboBox.ListSource)
    property ListSource: TDataSource read GetListSource write SetListSource;
    /// Champ clé de la liste (KeyValue)
    property KeyField: string read FKeyField write SetKeyField;
    /// Champs affichés en colonnes, séparés par « ; » (vide : KeyField)
    property ListField: string read FListField write SetListField;
    /// Colonne affichée dans la zone fermée
    property ListFieldIndex: Integer read GetListFieldIndex write SetListFieldIndex default 0;
    /// Clé choisie ('' : aucune) ; par code : pas d'OnChange. Membre lié par LiveBindings
    property KeyValue: string read GetKeyValue write SetKeyValue;
    /// Recherche affichée à partir de ce nombre de lignes (0 : seulement en tapant)
    property SearchThreshold: Integer read GetSearchThreshold write SetSearchThreshold default 10;
    /// Bouton ✕ (et Suppr) pour effacer le choix
    property ClearButton: Boolean read GetClearButton write SetClearButton default True;
    /// Choix changé par l'utilisateur (liste, flèches, effacement)
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TWUIDateRangePicker = class(TWUIControl)
  private
    FCore: TWUIDateRangeCore;
    FHeader: string;
    FTextHint: string;
    FOnChange: TNotifyEvent;
    function GetStartDate: TDate;
    procedure SetStartDate(const Value: TDate);
    function GetEndDate: TDate;
    procedure SetEndDate(const Value: TDate);
    function GetMinDate: TDate;
    procedure SetMinDate(const Value: TDate);
    function GetMaxDate: TDate;
    procedure SetMaxDate(const Value: TDate);
    function GetDateFormat: string;
    procedure SetDateFormat(const Value: string);
    function GetShowPresets: Boolean;
    procedure SetShowPresets(const Value: Boolean);
    function GetText: string;
    procedure SetHeader(const Value: string);
    procedure SetTextHint(const Value: string);
    function IsStartStored: Boolean;
    function IsEndStored: Boolean;
    function IsMinStored: Boolean;
    function IsMaxStored: Boolean;
    procedure CoreChanged(Sender: TObject);
  protected
    function XamlTag: string; override;
    function IsXamlControl: Boolean; override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    function CompactHeight: Integer; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Plage par code (pas d'OnChange) ; dates remises dans l'ordre
    procedure SetRange(AStart, AEnd: TDate);
    procedure Clear;
    /// Nombre de jours de la plage (0 : aucune)
    function DayCount: Integer;
    /// Texte affiché (« 12/03/2026 – 18/03/2026 »)
    property Text: string read GetText;
  published
    property Header: string read FHeader write SetHeader;
    property TextHint: string read FTextHint write SetTextHint;
    /// Premier jour (0 : pas de plage) ; par code : pas d'OnChange
    property StartDate: TDate read GetStartDate write SetStartDate stored IsStartStored;
    /// Dernier jour
    property EndDate: TDate read GetEndDate write SetEndDate stored IsEndStored;
    /// Bornes du calendrier (0 : aucune)
    property MinDate: TDate read GetMinDate write SetMinDate stored IsMinStored;
    property MaxDate: TDate read GetMaxDate write SetMaxDate stored IsMaxStored;
    /// Format des dates (FormatDateTime ; vide : date courte de la langue)
    property DateFormat: string read GetDateFormat write SetDateFormat;
    /// Plages prédéfinies à gauche du calendrier (aujourd'hui, 7 derniers jours…)
    property ShowPresets: Boolean read GetShowPresets write SetShowPresets default True;
    /// Plage changée par l'utilisateur
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  System.Generics.Collections, System.DateUtils, Winapi.Microsoft.UI.Xaml, WinUI.Ext.PickerXaml;

const
  clFluentText = TColor($1A1A1A);
  clFluentTextSec = TColor($5D5D5D);
  clFluentTextHint = TColor($8B8B8B);
  clFluentFill = TColor($FFFFFF);
  clFluentStroke = TColor($E5E5E5);

{ TWUILookupListLink }

constructor TWUILookupListLink.Create(ACombo: TWUILookupComboBox);
begin
  inherited Create;
  FCombo := ACombo;
end;

procedure TWUILookupListLink.ActiveChanged;
begin
  FCombo.ReloadList;
end;

procedure TWUILookupListLink.DataSetChanged;
begin
  FCombo.ReloadList;
end;

procedure TWUILookupListLink.LayoutChanged;
begin
  FCombo.ReloadList;
end;

{ TWUILookupComboBox }

constructor TWUILookupComboBox.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TWUILookupCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FItems := TStringList.Create;
  FItems.OnChange := ItemsChanged;
  FListLink := TWUILookupListLink.Create(Self);
  SetBounds(0, 0, 260, 32);
end;

destructor TWUILookupComboBox.Destroy;
begin
  FListLink.Free;
  FListLink := nil;
  FItems.Free;
  FCore.Free;
  inherited;
end;

function TWUILookupComboBox.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUILookupComboBox.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUILookupComboBox.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append(LookupComboContentXaml(Name, FTextHint, FHeader));
end;

procedure TWUILookupComboBox.PeerCreated;
begin
  inherited;
  FCore.PlaceholderText := FTextHint;
  FCore.Header := FHeader;
  FCore.Attach(Peer as IFrameworkElement, Name);
end;

procedure TWUILookupComboBox.DetachPeer;
begin
  FCore.Detach;
  inherited;
end;

procedure TWUILookupComboBox.Loaded;
begin
  inherited;
  ReloadList;
end;

procedure TWUILookupComboBox.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FListLink <> nil) and (AComponent = FListLink.DataSource) then
    ListSource := nil;
end;

function TWUILookupComboBox.GetListSource: TDataSource;
begin
  Result := FListLink.DataSource;
end;

procedure TWUILookupComboBox.SetListSource(const Value: TDataSource);
begin
  if Value = FListLink.DataSource then
    Exit;
  FListLink.DataSource := Value;
  if Value <> nil then
    Value.FreeNotification(Self);
  ReloadList;
end;

procedure TWUILookupComboBox.SetKeyField(const Value: string);
begin
  FKeyField := Value;
  ReloadList;
end;

procedure TWUILookupComboBox.SetListField(const Value: string);
begin
  FListField := Value;
  ReloadList;
end;

function TWUILookupComboBox.GetItems: TStrings;
begin
  Result := FItems;
end;

procedure TWUILookupComboBox.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

procedure TWUILookupComboBox.SetColumnTitles(const Value: string);
begin
  FColumnTitles := Value;
  ReloadList;
end;

procedure TWUILookupComboBox.ItemsChanged(Sender: TObject);
begin
  ReloadList;
end;

function SplitTitles(const S: string): TArray<string>;
begin
  Result := nil;
  if S.Trim = '' then
    Exit;
  Result := S.Split([';']);
  for var I := 0 to High(Result) do
    Result[I] := Result[I].Trim;
end;

// Lecture de la liste. Avec ListSource : parcours du DataSet (curseur remis en place,
// contrôles liés gelés), seulement hors saisie (First validerait l'enregistrement en
// cours) ; sinon à la prochaine notification
procedure TWUILookupComboBox.ReloadList;
var
  DS: TDataSet;
  Fields: TList<TField>;
  KeyF: TField;
  Keys, Titles: TArray<string>;
  Rows: TArray<TWUILookupRow>;
  BM: TBookmark;
begin
  if FReloading or (csLoading in ComponentState) or (csDestroying in ComponentState) or (FListLink = nil) then
    Exit;
  if FListLink.DataSource = nil then
  begin
    FCore.SetDataFromStrings(SplitTitles(FColumnTitles), FItems);
    Invalidate;
    Exit;
  end;
  DS := FListLink.DataSet;
  if (DS = nil) or not DS.Active then
  begin
    FCore.SetData(nil, nil, nil);
    Invalidate;
    Exit;
  end;
  if DS.State <> dsBrowse then
  begin
    FReloadPending := True;
    Exit;
  end;
  FReloadPending := False;
  FReloading := True;
  Fields := TList<TField>.Create;
  try
    try
      if FListField <> '' then
        DS.GetFieldList(Fields, FListField);
    except
      Fields.Clear;   // champ inconnu (saisie en cours dans l'inspecteur)
    end;
    KeyF := DS.FindField(FKeyField);
    if (Fields.Count = 0) and (KeyF <> nil) then
      Fields.Add(KeyF);
    if KeyF = nil then
      if Fields.Count > 0 then
        KeyF := Fields[0];
    if KeyF = nil then
    begin
      FCore.SetData(nil, nil, nil);
      Exit;
    end;
    SetLength(Titles, Fields.Count);
    for var I := 0 to Fields.Count - 1 do
      Titles[I] := Fields[I].DisplayLabel;
    // un seul champ affiché : pas de ligne de titres
    if Fields.Count = 1 then
      Titles := nil;
    BM := DS.Bookmark;
    DS.DisableControls;
    try
      DS.First;
      while not DS.Eof do
      begin
        var Cells: TWUILookupRow;
        SetLength(Cells, Fields.Count);
        for var I := 0 to Fields.Count - 1 do
          Cells[I] := Fields[I].DisplayText;
        Keys := Keys + [KeyF.AsString];
        Rows := Rows + [Cells];
        DS.Next;
      end;
    finally
      if (Length(BM) > 0) and DS.BookmarkValid(BM) then
        DS.Bookmark := BM;
      DS.EnableControls;
    end;
    FCore.SetData(Titles, Keys, Rows);
  finally
    Fields.Free;
    FReloading := False;
    Invalidate;
  end;
end;

function TWUILookupComboBox.GetListFieldIndex: Integer;
begin
  Result := FCore.ListFieldIndex;
end;

procedure TWUILookupComboBox.SetListFieldIndex(const Value: Integer);
begin
  FCore.ListFieldIndex := Value;
  Invalidate;
end;

function TWUILookupComboBox.GetKeyValue: string;
begin
  Result := FCore.KeyValue;
end;

procedure TWUILookupComboBox.SetKeyValue(const Value: string);
begin
  FCore.KeyValue := Value;
  Invalidate;
end;

function TWUILookupComboBox.GetItemIndex: Integer;
begin
  Result := FCore.ItemIndex;
end;

procedure TWUILookupComboBox.SetItemIndex(const Value: Integer);
begin
  FCore.ItemIndex := Value;
  Invalidate;
end;

function TWUILookupComboBox.GetText: string;
begin
  Result := FCore.Text;
end;

function TWUILookupComboBox.GetCount: Integer;
begin
  Result := FCore.Count;
end;

function TWUILookupComboBox.Key(AIndex: Integer): string;
begin
  Result := FCore.Key(AIndex);
end;

function TWUILookupComboBox.Row(AIndex: Integer): TWUILookupRow;
begin
  Result := FCore.Row(AIndex);
end;

procedure TWUILookupComboBox.SetHeader(const Value: string);
begin
  HeaderSizeChanged(FHeader, Value);
  FHeader := Value;
  FCore.Header := Value;
  Invalidate;
end;

procedure TWUILookupComboBox.SetTextHint(const Value: string);
begin
  FTextHint := Value;
  FCore.PlaceholderText := Value;
  Invalidate;
end;

function TWUILookupComboBox.GetSearchThreshold: Integer;
begin
  Result := FCore.SearchThreshold;
end;

procedure TWUILookupComboBox.SetSearchThreshold(const Value: Integer);
begin
  FCore.SearchThreshold := Value;
end;

function TWUILookupComboBox.GetClearButton: Boolean;
begin
  Result := FCore.ClearButton;
end;

procedure TWUILookupComboBox.SetClearButton(const Value: Boolean);
begin
  FCore.ClearButton := Value;
end;

// Choix de l'utilisateur : la source liée suit aussitôt, puis OnChange
procedure TWUILookupComboBox.CoreChanged(Sender: TObject);
begin
  ObserverValueChanged(True);
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TWUILookupComboBox.CanObserve(const ID: Integer): Boolean;
begin
  Result := CanObserveValue(ID);
end;

function TWUILookupComboBox.CompactHeight: Integer;
begin
  Result := 24;
end;

procedure TWUILookupComboBox.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  S: string;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  InflateRect(R, -Sc(11), 0);
  S := FCore.Text;
  if S <> '' then
    PaintText(C, R, S, clFluentText)
  else if FTextHint <> '' then
    PaintText(C, R, FTextHint, clFluentTextHint)
  else if FCore.Count = 0 then
    PaintText(C, R, '(ListSource / Items)', clFluentTextHint);
  PaintText(C, R, #$2335, clFluentTextSec, 12, False, DT_RIGHT or DT_VCENTER or DT_SINGLELINE);
end;

{ TWUIDateRangePicker }

constructor TWUIDateRangePicker.Create(AOwner: TComponent);
begin
  inherited;
  FCore := TWUIDateRangeCore.Create(Self);
  FCore.OnChange := CoreChanged;
  SetBounds(0, 0, 260, 32);
end;

destructor TWUIDateRangePicker.Destroy;
begin
  FCore.Free;
  inherited;
end;

function TWUIDateRangePicker.XamlTag: string;
begin
  Result := 'Grid';
end;

function TWUIDateRangePicker.IsXamlControl: Boolean;
begin
  Result := False;
end;

procedure TWUIDateRangePicker.WriteXamlContent(SB: TStringBuilder);
begin
  SB.Append(DateRangeContentXaml(Name, FTextHint, FHeader, FCore.ShowPresets));
end;

procedure TWUIDateRangePicker.PeerCreated;
begin
  inherited;
  FCore.PlaceholderText := FTextHint;
  FCore.Header := FHeader;
  FCore.Attach(Peer as IFrameworkElement, Name);
end;

procedure TWUIDateRangePicker.DetachPeer;
begin
  FCore.Detach;
  inherited;
end;

procedure TWUIDateRangePicker.CoreChanged(Sender: TObject);
begin
  Invalidate;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

function TWUIDateRangePicker.GetStartDate: TDate;
begin
  Result := FCore.StartDate;
end;

procedure TWUIDateRangePicker.SetStartDate(const Value: TDate);
begin
  if Value = 0 then
    FCore.Clear
  else if (FCore.EndDate = 0) or (DateOf(Value) > FCore.EndDate) then
    FCore.SetRange(Value, Value)
  else
    FCore.SetRange(Value, FCore.EndDate);
  Invalidate;
end;

function TWUIDateRangePicker.GetEndDate: TDate;
begin
  Result := FCore.EndDate;
end;

procedure TWUIDateRangePicker.SetEndDate(const Value: TDate);
begin
  if Value = 0 then
    FCore.Clear
  else if (FCore.StartDate = 0) or (DateOf(Value) < FCore.StartDate) then
    FCore.SetRange(Value, Value)
  else
    FCore.SetRange(FCore.StartDate, Value);
  Invalidate;
end;

procedure TWUIDateRangePicker.SetRange(AStart, AEnd: TDate);
begin
  FCore.SetRange(AStart, AEnd);
  Invalidate;
end;

procedure TWUIDateRangePicker.Clear;
begin
  FCore.Clear;
  Invalidate;
end;

function TWUIDateRangePicker.DayCount: Integer;
begin
  if FCore.StartDate = 0 then
    Result := 0
  else
    Result := Trunc(FCore.EndDate) - Trunc(FCore.StartDate) + 1;
end;

function TWUIDateRangePicker.GetMinDate: TDate;
begin
  Result := FCore.MinDate;
end;

procedure TWUIDateRangePicker.SetMinDate(const Value: TDate);
begin
  FCore.MinDate := Value;
end;

function TWUIDateRangePicker.GetMaxDate: TDate;
begin
  Result := FCore.MaxDate;
end;

procedure TWUIDateRangePicker.SetMaxDate(const Value: TDate);
begin
  FCore.MaxDate := Value;
end;

function TWUIDateRangePicker.GetDateFormat: string;
begin
  Result := FCore.DateFormat;
end;

procedure TWUIDateRangePicker.SetDateFormat(const Value: string);
begin
  FCore.DateFormat := Value;
  Invalidate;
end;

function TWUIDateRangePicker.GetShowPresets: Boolean;
begin
  Result := FCore.ShowPresets;
end;

procedure TWUIDateRangePicker.SetShowPresets(const Value: Boolean);
begin
  FCore.ShowPresets := Value;
end;

function TWUIDateRangePicker.GetText: string;
begin
  Result := FCore.Text;
end;

procedure TWUIDateRangePicker.SetHeader(const Value: string);
begin
  HeaderSizeChanged(FHeader, Value);
  FHeader := Value;
  FCore.Header := Value;
  Invalidate;
end;

procedure TWUIDateRangePicker.SetTextHint(const Value: string);
begin
  FTextHint := Value;
  FCore.PlaceholderText := Value;
  Invalidate;
end;

function TWUIDateRangePicker.IsStartStored: Boolean;
begin
  Result := FCore.StartDate <> 0;
end;

function TWUIDateRangePicker.IsEndStored: Boolean;
begin
  Result := FCore.EndDate <> 0;
end;

function TWUIDateRangePicker.IsMinStored: Boolean;
begin
  Result := FCore.MinDate <> 0;
end;

function TWUIDateRangePicker.IsMaxStored: Boolean;
begin
  Result := FCore.MaxDate <> 0;
end;

function TWUIDateRangePicker.CompactHeight: Integer;
begin
  Result := 24;
end;

procedure TWUIDateRangePicker.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  S: string;
begin
  PaintHeader(C, R, FHeader);
  PaintBox(C, R, clFluentFill, clFluentStroke);
  InflateRect(R, -Sc(11), 0);
  S := FCore.Text;
  if S <> '' then
    PaintText(C, R, S, clFluentText)
  else if FTextHint <> '' then
    PaintText(C, R, FTextHint, clFluentTextHint);
  PaintGlyph(C, Rect(R.Right - Sc(20), R.Top, R.Right, R.Bottom), #$E787, clFluentTextSec, 14);
end;

end.
