{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit PreviewInspector;

// Inspecteur de propriétés de l'aperçu : modèle de vue (WinUI.Xaml.Binding) du panneau
// « Propriétés ». Les valeurs sont le texte des attributs du XAML ; une valeur
// modifiée part par OnCommit (l'aperçu la fait écrire dans le source), une valeur
// vide retire l'attribut.

interface

uses
  System.SysUtils, System.Math, System.Generics.Collections, Winapi.WinRT, WinUI.Interop,
  WinUI.Xaml.Binding, WinUI.Xaml.CodeGen, WinUI.Xaml.Loader, WinUI.Xaml.Lang, System.StrUtils;

type
  TInspector = class;

  /// Ligne de l'inspecteur : un attribut (propriété, attachée, événement, x:Name)
  TPropRow = class(TXamlViewModel)
  private
    FOwner: TInspector;
    FName: string;
    FInfo: string;
    FValue: string;
    FIsSet: Boolean;
    FBaseValues: TArray<string>;    // énumération ou booléen ; vide : zone de texte
    FChoiceValues: TArray<string>;  // '' (par défaut), valeurs, valeur actuelle hors liste
    FChoices: TXamlList;
    FChoicesRef: IInspectable;
    FIsEvent: Boolean;
    FTargetStart: Integer;   // élément de la ligne (position de sa balise)
    function GetEventVisibility: string;
    procedure SetValue(const AValue: string);
    function GetChoiceIndex: Integer;
    procedure SetChoiceIndex(AIndex: Integer);
    function GetMark: string;
    function GetTextVisibility: string;
    function GetChoiceVisibility: string;
    procedure BuildChoices;
  public
    constructor Create(AOwner: TInspector; const AName, AInfo: string; const AValues: TArray<string>);
    /// Valeur lue dans le source (sans renvoi vers le source)
    procedure Assign(const AValue: string; AIsSet: Boolean);
    function ToString: string; override;
    /// Commande du bouton d'une ligne d'événement : créer ou ouvrir le gestionnaire
    procedure AllerAuCode;
  published
    property Name: string read FName;
    property Info: string read FInfo;
    property Value: string read FValue write SetValue;
    property Mark: string read GetMark;
    property Choices: TXamlList read FChoices;
    property ChoiceIndex: Integer read GetChoiceIndex write SetChoiceIndex;
    property TextVisibility: string read GetTextVisibility;
    property ChoiceVisibility: string read GetChoiceVisibility;
    property EventVisibility: string read GetEventVisibility;
  end;

  TInspector = class(TXamlViewModel)
  private
    FTitle: string;
    FSubtitle: string;
    FFilter: string;
    FRows: TXamlList;
    FRowsRef: IInspectable;
    FAll: TList<TPropRow>;
    FAllRefs: TList<IInspectable>;
    FOnCommit: TProc<string, string, Integer>;
    FTargetStart: Integer;
    FOnGoToEvent: TProc<string>;
    FEventsTab: Boolean;
    function GetPropertiesTab: Boolean;
    procedure SetPropertiesTab(AValue: Boolean);
    procedure SetEventsTab(AValue: Boolean);
    procedure SetFilter(const AValue: string);
    procedure ApplyFilter;
    function AddRow(const AName, AInfo: string; const AValues: TArray<string>; AIsEvent: Boolean = False): TPropRow;
    function FindRow(const AName: string): TPropRow;
  public
    constructor Create;
    destructor Destroy; override;
    /// Aucune sélection
    procedure Clear(const AHint: string);
    /// Nouvel élément : ATag (nom local), AParentTag pour les propriétés attachées
    procedure Load(const ATitle, ASubtitle, ATag, AParentTag: string; const AAttrs: TArray<TXamlAttribute>);
    /// Même élément après un nouveau rendu : valeurs mises à jour sur place (la
    /// ligne en cours de saisie garde son focus)
    procedure Refresh(const ASubtitle: string; const AAttrs: TArray<TXamlAttribute>);
    /// Valeur saisie : attribut, valeur, élément de la ligne (TargetStart lors du Load)
    property OnCommit: TProc<string, string, Integer> read FOnCommit write FOnCommit;
    /// Position (« < ») de l'élément affiché, à donner avant Load et Refresh
    property TargetStart: Integer read FTargetStart write FTargetStart;
    /// Bouton d'un événement (ou double-clic dans l'aperçu) : gestionnaire à créer ou ouvrir
    property OnGoToEvent: TProc<string> read FOnGoToEvent write FOnGoToEvent;
  published
    property Title: string read FTitle;
    property Subtitle: string read FSubtitle;
    property Filter: string read FFilter write SetFilter;
    property Rows: TXamlList read FRows;
    /// Onglets « Propriétés » et « Événements » (boutons à bascule liés)
    property PropertiesTab: Boolean read GetPropertiesTab write SetPropertiesTab;
    property EventsTab: Boolean read FEventsTab write SetEventsTab;
  end;

implementation

const
  sDefault: TXamlText = (EN: '(default)'; FR: '(par défaut)'; DE: '(Standard)'; JA: '(既定)');
  sNoSelection: TXamlText = (EN: 'No selection'; FR: 'Aucune sélection'; DE: 'Keine Auswahl'; JA: '選択なし');
  sNameRow: TXamlText = (
    EN: 'element name (field of the code-behind)';
    FR: 'nom de l''élément (champ du code-behind)';
    DE: 'Elementname (Feld im Code-Behind)';
    JA: '要素名 (コード ビハインドのフィールド)');
  sEventInfo: TXamlText = (EN: 'event: %s'; FR: 'événement : %s'; DE: 'Ereignis: %s'; JA: 'イベント: %s');

{ TPropRow }

constructor TPropRow.Create(AOwner: TInspector; const AName, AInfo: string; const AValues: TArray<string>);
begin
  inherited Create;
  FOwner := AOwner;
  FName := AName;
  FInfo := AInfo;
  FBaseValues := AValues;
  FChoices := TXamlList.Create;
  FChoicesRef := FChoices;
  BuildChoices;
end;

function TPropRow.ToString: string;
begin
  Result := FName;
end;

procedure TPropRow.BuildChoices;
begin
  if Length(FBaseValues) = 0 then
    Exit;
  FChoiceValues := [''] + FBaseValues;
  // valeur hors liste ({Binding …}, {ThemeResource …}) : proposée telle quelle
  if (FValue <> '') and (TArray.IndexOf<string>(FBaseValues, FValue) < 0) then
    FChoiceValues := FChoiceValues + [FValue];
  var Items: TArray<IInspectable>;
  SetLength(Items, Length(FChoiceValues));
  Items[0] := WUIBoxString(XT(sDefault));
  for var I := 1 to High(FChoiceValues) do
    Items[I] := WUIBoxString(FChoiceValues[I]);
  FChoices.SetItems(Items);
end;

procedure TPropRow.Assign(const AValue: string; AIsSet: Boolean);
begin
  var MarkChanged := FIsSet <> AIsSet;
  FIsSet := AIsSet;
  if AValue <> FValue then
  begin
    FValue := AValue;
    BuildChoices;
    Changed('Value');
    Changed('ChoiceIndex');
  end;
  if MarkChanged then
    Changed('Mark');
end;

procedure TPropRow.SetValue(const AValue: string);
begin
  if AValue = FValue then
    Exit;
  FValue := AValue;
  FIsSet := AValue <> '';
  Changed('Mark');
  if Assigned(FOwner.FOnCommit) then
    FOwner.FOnCommit(FName, AValue, FTargetStart);
end;

function TPropRow.GetChoiceIndex: Integer;
begin
  Result := Max(0, TArray.IndexOf<string>(FChoiceValues, FValue));
end;

procedure TPropRow.SetChoiceIndex(AIndex: Integer);
begin
  // -1 : conteneur recyclé par la liste, pas un choix
  if (AIndex < 0) or (AIndex > High(FChoiceValues)) then
    Exit;
  SetValue(FChoiceValues[AIndex]);
end;

function TPropRow.GetMark: string;
begin
  if FIsSet then
    Result := '●'
  else
    Result := '';
end;

function TPropRow.GetTextVisibility: string;
begin
  if Length(FBaseValues) = 0 then
    Result := 'Visible'
  else
    Result := 'Collapsed';
end;

function TPropRow.GetEventVisibility: string;
begin
  if FIsEvent then
    Result := 'Visible'
  else
    Result := 'Collapsed';
end;

procedure TPropRow.AllerAuCode;
begin
  if Assigned(FOwner.FOnGoToEvent) then
    FOwner.FOnGoToEvent(FName);
end;

function TPropRow.GetChoiceVisibility: string;
begin
  if Length(FBaseValues) > 0 then
    Result := 'Visible'
  else
    Result := 'Collapsed';
end;

{ TInspector }

constructor TInspector.Create;
begin
  inherited Create;
  FRows := TXamlList.Create;
  FRowsRef := FRows;
  FAll := TList<TPropRow>.Create;
  FAllRefs := TList<IInspectable>.Create;
end;

destructor TInspector.Destroy;
begin
  FAll.Free;
  FAllRefs.Free;
  inherited;
end;

function TInspector.AddRow(const AName, AInfo: string; const AValues: TArray<string>; AIsEvent: Boolean): TPropRow;
begin
  Result := TPropRow.Create(Self, AName, AInfo, AValues);
  Result.FIsEvent := AIsEvent;
  Result.FTargetStart := FTargetStart;
  FAll.Add(Result);
  FAllRefs.Add(Result);
end;

function TInspector.FindRow(const AName: string): TPropRow;
begin
  for var R in FAll do
    if R.FName = AName then
      Exit(R);
  Result := nil;
end;

procedure TInspector.Clear(const AHint: string);
begin
  FAll.Clear;
  FAllRefs.Clear;
  FTitle := XT(sNoSelection);
  FSubtitle := AHint;
  Changed('Title');
  Changed('Subtitle');
  ApplyFilter;
end;

procedure TInspector.Load(const ATitle, ASubtitle, ATag, AParentTag: string; const AAttrs: TArray<TXamlAttribute>);
begin
  FAll.Clear;
  FAllRefs.Clear;
  FTitle := ATitle;
  FSubtitle := ASubtitle;
  var Props := XamlPropertiesOf(ATag);
  var Attached := XamlAttachedFor(AParentTag, '');
  var Events := XamlEventsOf(ATag);

  // x:Name, puis les attributs écrits (ordre du source), puis le reste par nom
  AddRow('x:Name', XT(sNameRow), nil);
  for var A in AAttrs do
    if (A.Name <> 'x:Name') and (A.Name <> 'Name') and not A.Name.StartsWith('xmlns') and (FindRow(A.Name) = nil) then
    begin
      var Info := XT(sTxtAttribute);
      for var P in Props do
        if P.Name = A.Name then
          Info := P.PropType + '  (' + P.Owner + ')';
      for var P in Attached do
        if P.Name = A.Name then
          Info := P.PropType + '  ' + XT(sTxtAttached);
      for var E in Events do
        if E.Name = A.Name then
          Info := Format(XT(sEventInfo), [E.Args]);
      // valeurs proposées : énumération ou booléen (d:X comme X)
      AddRow(A.Name, Info, XamlPropertyValues(ATag, A.Name), IsXamlEventName(A.Name));
    end;
  for var P in Props do
    if FindRow(P.Name) = nil then
      AddRow(P.Name, P.PropType + '  (' + P.Owner + ')', XamlPropertyValues(ATag, P.Name));
  for var P in Attached do
    if FindRow(P.Name) = nil then
      AddRow(P.Name, P.PropType + '  ' + XT(sTxtAttached), XamlPropertyValues(ATag, P.Name));
  // onglet Événements : tous les événements de l'élément (ceux du XAML en tête)
  for var E in Events do
    if FindRow(E.Name) = nil then
      AddRow(E.Name, Format(XT(sEventInfo), [E.Args]) + IfThen(E.Owner <> '', '  (' + E.Owner + ')', ''), nil, True);

  Changed('Title');
  Changed('Subtitle');
  Refresh(ASubtitle, AAttrs);
  ApplyFilter;
end;

procedure TInspector.Refresh(const ASubtitle: string; const AAttrs: TArray<TXamlAttribute>);
begin
  if ASubtitle <> FSubtitle then
  begin
    FSubtitle := ASubtitle;
    Changed('Subtitle');
  end;
  var Added := False;
  for var R in FAll do
  begin
    // même élément, peut-être déplacé dans le texte
    R.FTargetStart := FTargetStart;
    var Value := '';
    var IsSet := False;
    for var A in AAttrs do
      if (A.Name = R.FName) or (R.FName = 'x:Name') and (A.Name = 'Name') then
      begin
        Value := XamlDecodeValue(A.Value);
        IsSet := True;
      end;
    R.Assign(Value, IsSet);
  end;
  // attribut écrit entre-temps dans l'éditeur, sans ligne : ajouté à la fin
  for var A in AAttrs do
    if (A.Name <> 'Name') and not A.Name.StartsWith('xmlns') and (FindRow(A.Name) = nil) then
    begin
      AddRow(A.Name, XT(sTxtAttribute), nil, IsXamlEventName(A.Name)).Assign(XamlDecodeValue(A.Value), True);
      Added := True;
    end;
  if Added then
    ApplyFilter;
end;

procedure TInspector.SetFilter(const AValue: string);
begin
  if AValue = FFilter then
    Exit;
  FFilter := AValue;
  ApplyFilter;
end;

function TInspector.GetPropertiesTab: Boolean;
begin
  Result := not FEventsTab;
end;

procedure TInspector.SetPropertiesTab(AValue: Boolean);
begin
  SetEventsTab(not AValue);
end;

// Un seul onglet enfoncé ; un clic sur l'onglet déjà actif le laisse enfoncé
procedure TInspector.SetEventsTab(AValue: Boolean);
begin
  FEventsTab := AValue;
  Changed('EventsTab');
  Changed('PropertiesTab');
  ApplyFilter;
end;

procedure TInspector.ApplyFilter;
var
  Items: TArray<IInspectable>;
begin
  var F := FFilter.Trim.ToLower;
  for var I := 0 to FAll.Count - 1 do
    if (FAll[I].FIsEvent = FEventsTab) and ((F = '') or FAll[I].FName.ToLower.Contains(F)) then
      Items := Items + [FAllRefs[I]];
  FRows.SetItems(Items);
end;

end.
