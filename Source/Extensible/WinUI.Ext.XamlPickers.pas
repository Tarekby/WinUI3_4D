{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.XamlPickers;

// Extensions WinUI for Delphi : LookupComboBox et DateRangePicker dans les fenêtres et
// pages XAML (WinUI.Xaml.Runtime). Ajouter cette unité à la clause uses du projet.
// Balises : voir WinUI.Ext.PickerTags.
//
//   <wui:LookupComboBox x:Name="lcbCountry" …/>   champ : lcbCountry: TXamlLookupComboBox
//   <wui:DateRangePicker x:Name="drpStay" …/>     champ : drpStay: TXamlDateRangePicker
//
// Liaisons : KeyValue, StartDate et EndDate acceptent {Binding …, Mode=TwoWay} ; la
// valeur passe par la propriété native Tag d'un élément produit, suivie dans les deux
// sens (RegisterPropertyChangedCallback).

interface

uses
  System.SysUtils, System.Classes, Winapi.WinRT, Winapi.Microsoft.UI.Xaml, WinUI.Xaml.Loader, WinUI.Xaml.Runtime,
  WinUI.Ext.Pickers;

type
  /// Suivi de Tag d'un élément (valeur liée) ; OnChanged : Tag changé par la liaison
  TXamlTagLink = class
  private
    FElement: IDependencyObject;
    FToken: Int64;
    FSync: Boolean;
    FOnChanged: TProc;
    procedure Changed;
  public
    destructor Destroy; override;
    procedure Hook(const AElement: IDependencyObject; const AOnChanged: TProc);
    procedure Unhook;
    function Value: IInspectable;
    /// Écrit Tag (la source d'une liaison TwoWay suit), sans rappeler OnChanged
    procedure SetValue(const AValue: IInspectable);
    function IsHooked: Boolean;
  end;

  TXamlLookupComboBox = class(TXamlKitObject)
  private
    FCore: TWUILookupCore;
    FItems: TStringList;
    FTitles: TArray<string>;
    FMarkupApplied: Boolean;
    FOnChange: TNotifyEvent;
    FKeyLink: TXamlTagLink;
    FKeyIsInt: Boolean;   // valeur liée entière : réécrite en entier
    procedure CoreChanged(Sender: TObject);
    procedure ItemsChanged(Sender: TObject);
    procedure KeyTagChanged;
    function GetKeyValue: string;
    procedure SetKeyValue(const Value: string);
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    function GetText: string;
    function GetCount: Integer;
    function GetItems: TStrings;
    procedure SetItems(const Value: TStrings);
    procedure SetColumnTitles(const Value: string);
    function GetColumnTitles: string;
    function GetListFieldIndex: Integer;
    procedure SetListFieldIndex(const Value: Integer);
    function GetPlaceholderText: string;
    procedure SetPlaceholderText(const Value: string);
    function GetHeader: string;
    procedure SetHeader(const Value: string);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    /// Données par code : titres, clés et colonnes de chaque ligne
    procedure SetData(const ATitles, AKeys: TArray<string>; const ARows: TArray<TWUILookupRow>);
    function Key(AIndex: Integer): string;
    function Row(AIndex: Integer): TWUILookupRow;
    /// Lignes « Clé=Colonne1;Colonne2 »
    property Items: TStrings read GetItems write SetItems;
    property ColumnTitles: string read GetColumnTitles write SetColumnTitles;
    property ListFieldIndex: Integer read GetListFieldIndex write SetListFieldIndex;
    /// Clé choisie (par code : pas d'OnChange)
    property KeyValue: string read GetKeyValue write SetKeyValue;
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    property Text: string read GetText;
    property Count: Integer read GetCount;
    property PlaceholderText: string read GetPlaceholderText write SetPlaceholderText;
    property Header: string read GetHeader write SetHeader;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

  TXamlDateRangePicker = class(TXamlKitObject)
  private
    FCore: TWUIDateRangeCore;
    FMarkupApplied: Boolean;
    FOnChange: TNotifyEvent;
    FStartLink: TXamlTagLink;
    FEndLink: TXamlTagLink;
    FStartAsText: Boolean;   // valeur liée en texte (2026-03-12) : réécrite en texte
    FEndAsText: Boolean;
    procedure CoreChanged(Sender: TObject);
    procedure StartTagChanged;
    procedure EndTagChanged;
    function GetStartDate: TDate;
    procedure SetStartDate(const Value: TDate);
    function GetEndDate: TDate;
    procedure SetEndDate(const Value: TDate);
    function GetText: string;
    function GetPlaceholderText: string;
    procedure SetPlaceholderText(const Value: string);
    function GetHeader: string;
    procedure SetHeader(const Value: string);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    procedure SetRange(AStart, AEnd: TDate);
    procedure Clear;
    property StartDate: TDate read GetStartDate write SetStartDate;
    property EndDate: TDate read GetEndDate write SetEndDate;
    property Text: string read GetText;
    property PlaceholderText: string read GetPlaceholderText write SetPlaceholderText;
    property Header: string read GetHeader write SetHeader;
    property Core: TWUIDateRangeCore read FCore;
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  System.DateUtils, System.Win.WinRT, Winapi.Foundation,
  Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.Ext.PickerXaml, WinUI.Ext.PickerTags;

type
  TXamlTagChangedHandler = class(TWUIProcHandler, DependencyPropertyChangedCallback)
  public
    procedure Invoke(sender: IDependencyObject; dp: IDependencyProperty); safecall;
  end;

procedure TXamlTagChangedHandler.Invoke(sender: IDependencyObject; dp: IDependencyProperty);
begin
  Fire;
end;

function IsMarkup(const S: string): Boolean;
begin
  Result := S.TrimLeft.StartsWith('{');
end;

// Date du XAML : 2026-03-12 (ISO), sinon date courte de la langue ; 0 si vide ou invalide
function ParseXamlDate(const S: string): TDate;
var
  Y, M, D: Integer;
begin
  Result := 0;
  var T := S.Trim;
  if T = '' then
    Exit;
  if (Length(T) >= 10) and (T[5] = '-') and (T[8] = '-') and TryStrToInt(Copy(T, 1, 4), Y) and
    TryStrToInt(Copy(T, 6, 2), M) and TryStrToInt(Copy(T, 9, 2), D) and IsValidDate(Y, M, D) then
    Exit(EncodeDate(Y, M, D));
  Result := DateOf(StrToDateDef(T, 0));
end;

function IsoDate(D: TDate): string;
begin
  if D = 0 then
    Result := ''
  else
    Result := FormatDateTime('yyyy"-"mm"-"dd', D);
end;

// Valeur liée -> date (TDateTime du modèle de vue : DateTime ; texte : ISO)
function TagToDate(const V: IInspectable; out AsText: Boolean): TDate;
var
  PV: IPropertyValue;
begin
  AsText := False;
  Result := 0;
  if not Supports(V, IPropertyValue, PV) then
    Exit;
  case PV.&Type of
    PropertyType.DateTime:
      Result := WUIWinRTToDate(PV.GetDateTime);
    PropertyType.Double:
      Result := DateOf(PV.GetDouble);
    PropertyType.String:
      begin
        AsText := True;
        Result := ParseXamlDate(WUIUnboxString(V));
      end;
  end;
end;

// Date -> valeur renvoyée à la source. Une propriété TDateTime d'un TXamlViewModel est
// annoncée comme Double (WinUI.Xaml.Binding) : la liaison n'y convertit pas un DateTime
// WinRT, mais transmet un Double (la valeur TDateTime), relu en date par le modèle
function DateToTag(D: TDate; AsText: Boolean): IInspectable;
begin
  if AsText then
    Result := WUIBoxString(IsoDate(D))
  else
    Result := TPropertyValue.CreateDouble(D);
end;

// Valeur liée -> clé (texte ou entier)
function TagToKey(const V: IInspectable; out IsInt: Boolean): string;
var
  PV: IPropertyValue;
begin
  IsInt := False;
  Result := '';
  if not Supports(V, IPropertyValue, PV) then
    Exit;
  case PV.&Type of
    PropertyType.String:
      Result := WUIUnboxString(V);
    PropertyType.Int32:
      begin
        IsInt := True;
        Result := IntToStr(PV.GetInt32);
      end;
    PropertyType.Int64:
      begin
        IsInt := True;
        Result := IntToStr(PV.GetInt64);
      end;
  end;
end;

{ TXamlTagLink }

destructor TXamlTagLink.Destroy;
begin
  Unhook;
  inherited;
end;

procedure TXamlTagLink.Hook(const AElement: IDependencyObject; const AOnChanged: TProc);
begin
  Unhook;
  FElement := AElement;
  FOnChanged := AOnChanged;
  // le rappel capture cet objet, pas l'élément : il est retiré par Unhook (Detach)
  FToken := FElement.RegisterPropertyChangedCallback(TFrameworkElement.TagProperty,
    TXamlTagChangedHandler.Create(Changed));
end;

procedure TXamlTagLink.Unhook;
begin
  if FElement = nil then
    Exit;
  try
    FElement.UnregisterPropertyChangedCallback(TFrameworkElement.TagProperty, FToken);
  except
    // élément déjà détruit (fermeture)
  end;
  FElement := nil;
  FOnChanged := nil;
end;

function TXamlTagLink.IsHooked: Boolean;
begin
  Result := FElement <> nil;
end;

procedure TXamlTagLink.Changed;
begin
  if FSync or not Assigned(FOnChanged) then
    Exit;
  FOnChanged();
end;

function TXamlTagLink.Value: IInspectable;
begin
  if FElement = nil then
    Exit(nil);
  Result := (FElement as IFrameworkElement).Tag;
end;

procedure TXamlTagLink.SetValue(const AValue: IInspectable);
begin
  if FElement = nil then
    Exit;
  FSync := True;
  try
    (FElement as IFrameworkElement).Tag := AValue;
  finally
    FSync := False;
  end;
end;

{ TXamlLookupComboBox }

constructor TXamlLookupComboBox.Create;
begin
  inherited Create;
  FCore := TWUILookupCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FItems := TStringList.Create;
  FItems.OnChange := ItemsChanged;
  FKeyLink := TXamlTagLink.Create;
end;

destructor TXamlLookupComboBox.Destroy;
begin
  FKeyLink.Free;
  FItems.Free;
  FCore.Free;
  inherited;
end;

procedure TXamlLookupComboBox.ItemsChanged(Sender: TObject);
begin
  FCore.SetDataFromStrings(FTitles, FItems);
  KeyTagChanged;   // clé liée posée avant les lignes
end;

procedure TXamlLookupComboBox.SetData(const ATitles, AKeys: TArray<string>; const ARows: TArray<TWUILookupRow>);
begin
  FTitles := ATitles;
  FCore.SetData(ATitles, AKeys, ARows);
  KeyTagChanged;
end;

procedure TXamlLookupComboBox.CoreChanged(Sender: TObject);
begin
  if FKeyLink.IsHooked then
    if FKeyIsInt and (FCore.KeyValue <> '') then
      FKeyLink.SetValue(TPropertyValue.CreateInt32(StrToIntDef(FCore.KeyValue, 0)))
    else
      FKeyLink.SetValue(WUIBoxString(FCore.KeyValue));
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TXamlLookupComboBox.KeyTagChanged;
begin
  if FKeyLink.IsHooked then
    FCore.KeyValue := TagToKey(FKeyLink.Value, FKeyIsInt);
end;

procedure TXamlLookupComboBox.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
begin
  if not FMarkupApplied then
  begin
    FMarkupApplied := True;
    FCore.PlaceholderText := XamlKitProp(AKit.Props, 'PlaceholderText', '');
    FCore.Header := XamlKitProp(AKit.Props, 'Header', '');
    FCore.SearchThreshold := StrToIntDef(XamlKitProp(AKit.Props, 'SearchThreshold', ''), FCore.SearchThreshold);
    FCore.ClearButton := not SameText(XamlKitProp(AKit.Props, 'ClearButton', 'True'), 'False');
    FCore.ListFieldIndex := StrToIntDef(XamlKitProp(AKit.Props, 'ListFieldIndex', ''), 0);
    var Titles := XamlKitProp(AKit.Props, 'ColumnTitles', '');
    FTitles := nil;
    if Titles.Trim <> '' then
      for var S in Titles.Split([';']) do
        FTitles := FTitles + [S.Trim];
    FItems.BeginUpdate;
    try
      for var S in XamlKitProp(AKit.Props, 'Items', '').Split(['|']) do
        if S.Trim <> '' then
          FItems.Add(S.Trim);
      for var S in AKit.Items do
        FItems.Add(S);
    finally
      FItems.EndUpdate;
    end;
    var Key := XamlKitProp(AKit.Props, 'KeyValue', '');
    if not IsMarkup(Key) then
      FCore.KeyValue := Key;
  end;
  FKeyLink.Unhook;   // rechargement à chaud : nouvel élément
  FCore.Attach(AElement, AKit.Name);
  if IsMarkup(XamlKitProp(AKit.Props, 'KeyValue', '')) then
  begin
    FKeyLink.Hook(AElement as IDependencyObject, KeyTagChanged);
    KeyTagChanged;   // valeur déjà posée par la liaison
  end;
end;

procedure TXamlLookupComboBox.Detach;
begin
  FKeyLink.Unhook;
  FCore.Detach;
end;

function TXamlLookupComboBox.Key(AIndex: Integer): string;
begin
  Result := FCore.Key(AIndex);
end;

function TXamlLookupComboBox.Row(AIndex: Integer): TWUILookupRow;
begin
  Result := FCore.Row(AIndex);
end;

function TXamlLookupComboBox.GetKeyValue: string;
begin
  Result := FCore.KeyValue;
end;

procedure TXamlLookupComboBox.SetKeyValue(const Value: string);
begin
  FCore.KeyValue := Value;
end;

function TXamlLookupComboBox.GetItemIndex: Integer;
begin
  Result := FCore.ItemIndex;
end;

procedure TXamlLookupComboBox.SetItemIndex(const Value: Integer);
begin
  FCore.ItemIndex := Value;
end;

function TXamlLookupComboBox.GetText: string;
begin
  Result := FCore.Text;
end;

function TXamlLookupComboBox.GetCount: Integer;
begin
  Result := FCore.Count;
end;

function TXamlLookupComboBox.GetItems: TStrings;
begin
  Result := FItems;
end;

procedure TXamlLookupComboBox.SetItems(const Value: TStrings);
begin
  FItems.Assign(Value);
end;

function TXamlLookupComboBox.GetColumnTitles: string;
begin
  Result := string.Join(';', FTitles);
end;

procedure TXamlLookupComboBox.SetColumnTitles(const Value: string);
begin
  FTitles := nil;
  if Value.Trim <> '' then
    for var S in Value.Split([';']) do
      FTitles := FTitles + [S.Trim];
  FCore.SetDataFromStrings(FTitles, FItems);
end;

function TXamlLookupComboBox.GetListFieldIndex: Integer;
begin
  Result := FCore.ListFieldIndex;
end;

procedure TXamlLookupComboBox.SetListFieldIndex(const Value: Integer);
begin
  FCore.ListFieldIndex := Value;
end;

function TXamlLookupComboBox.GetPlaceholderText: string;
begin
  Result := FCore.PlaceholderText;
end;

procedure TXamlLookupComboBox.SetPlaceholderText(const Value: string);
begin
  FCore.PlaceholderText := Value;
end;

function TXamlLookupComboBox.GetHeader: string;
begin
  Result := FCore.Header;
end;

procedure TXamlLookupComboBox.SetHeader(const Value: string);
begin
  FCore.Header := Value;
end;

{ TXamlDateRangePicker }

constructor TXamlDateRangePicker.Create;
begin
  inherited Create;
  FCore := TWUIDateRangeCore.Create(Self);
  FCore.OnChange := CoreChanged;
  FStartLink := TXamlTagLink.Create;
  FEndLink := TXamlTagLink.Create;
end;

destructor TXamlDateRangePicker.Destroy;
begin
  FStartLink.Free;
  FEndLink.Free;
  FCore.Free;
  inherited;
end;

procedure TXamlDateRangePicker.CoreChanged(Sender: TObject);
begin
  FStartLink.SetValue(DateToTag(FCore.StartDate, FStartAsText));
  FEndLink.SetValue(DateToTag(FCore.EndDate, FEndAsText));
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TXamlDateRangePicker.StartTagChanged;
begin
  var D := TagToDate(FStartLink.Value, FStartAsText);
  if D = 0 then
    FCore.Clear
  else if (FCore.EndDate = 0) or (D > FCore.EndDate) then
    FCore.SetRange(D, D)
  else
    FCore.SetRange(D, FCore.EndDate);
end;

procedure TXamlDateRangePicker.EndTagChanged;
begin
  var D := TagToDate(FEndLink.Value, FEndAsText);
  if D = 0 then
    Exit;   // début seul : plage d'un jour
  if (FCore.StartDate = 0) or (D < FCore.StartDate) then
    FCore.SetRange(D, D)
  else
    FCore.SetRange(FCore.StartDate, D);
end;

procedure TXamlDateRangePicker.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
begin
  if not FMarkupApplied then
  begin
    FMarkupApplied := True;
    FCore.PlaceholderText := XamlKitProp(AKit.Props, 'PlaceholderText', '');
    FCore.Header := XamlKitProp(AKit.Props, 'Header', '');
    FCore.DateFormat := XamlKitProp(AKit.Props, 'DateFormat', '');
    FCore.ShowPresets := not SameText(XamlKitProp(AKit.Props, 'ShowPresets', 'True'), 'False');
    FCore.MinDate := ParseXamlDate(XamlKitProp(AKit.Props, 'MinDate', ''));
    FCore.MaxDate := ParseXamlDate(XamlKitProp(AKit.Props, 'MaxDate', ''));
    var S := XamlKitProp(AKit.Props, 'StartDate', '');
    var E := XamlKitProp(AKit.Props, 'EndDate', '');
    if not IsMarkup(S) and not IsMarkup(E) then
      FCore.SetRange(ParseXamlDate(S), ParseXamlDate(E));
  end;
  FStartLink.Unhook;
  FEndLink.Unhook;
  FCore.Attach(AElement, AKit.Name);
  if IsMarkup(XamlKitProp(AKit.Props, 'StartDate', '')) then
  begin
    FStartLink.Hook(AElement as IDependencyObject, StartTagChanged);
    StartTagChanged;
  end;
  if IsMarkup(XamlKitProp(AKit.Props, 'EndDate', '')) then
  begin
    FEndLink.Hook(AElement.FindName(TWindowsString(AKit.Name + PK_BOX)) as IDependencyObject, EndTagChanged);
    EndTagChanged;
  end;
end;

procedure TXamlDateRangePicker.Detach;
begin
  FStartLink.Unhook;
  FEndLink.Unhook;
  FCore.Detach;
end;

procedure TXamlDateRangePicker.SetRange(AStart, AEnd: TDate);
begin
  FCore.SetRange(AStart, AEnd);
end;

procedure TXamlDateRangePicker.Clear;
begin
  FCore.Clear;
end;

function TXamlDateRangePicker.GetStartDate: TDate;
begin
  Result := FCore.StartDate;
end;

procedure TXamlDateRangePicker.SetStartDate(const Value: TDate);
begin
  if Value = 0 then
    FCore.Clear
  else if (FCore.EndDate = 0) or (DateOf(Value) > FCore.EndDate) then
    FCore.SetRange(Value, Value)
  else
    FCore.SetRange(Value, FCore.EndDate);
end;

function TXamlDateRangePicker.GetEndDate: TDate;
begin
  Result := FCore.EndDate;
end;

procedure TXamlDateRangePicker.SetEndDate(const Value: TDate);
begin
  if Value = 0 then
    FCore.Clear
  else if (FCore.StartDate = 0) or (DateOf(Value) < FCore.StartDate) then
    FCore.SetRange(Value, Value)
  else
    FCore.SetRange(FCore.StartDate, Value);
end;

function TXamlDateRangePicker.GetText: string;
begin
  Result := FCore.Text;
end;

function TXamlDateRangePicker.GetPlaceholderText: string;
begin
  Result := FCore.PlaceholderText;
end;

procedure TXamlDateRangePicker.SetPlaceholderText(const Value: string);
begin
  FCore.PlaceholderText := Value;
end;

function TXamlDateRangePicker.GetHeader: string;
begin
  Result := FCore.Header;
end;

procedure TXamlDateRangePicker.SetHeader(const Value: string);
begin
  FCore.Header := Value;
end;

initialization
  XamlRegisterKitObject('LookupComboBox', TXamlLookupComboBox);
  XamlRegisterKitObject('DateRangePicker', TXamlDateRangePicker);

end.
