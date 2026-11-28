{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.DesignData;

// Données de conception de l'aperçu : un fichier JSON tient lieu de modèle de vue,
// pour que les {Binding} affichent du contenu dans l'IDE sans exécuter le programme.
//
//   <Window ... xmlns:d="http://schemas.microsoft.com/expression/blend/2008"
//       xmlns:mc="http://schemas.openxmlformats.org/markup-compatibility/2006"
//       mc:Ignorable="d"
//       d:DataContext="{d:DesignData Source=ProfilWindow.design.json}">
//
//   { "Prenom": "Chloé", "Age": 34, "Abonne": true,
//     "Contacts": [ { "Nom": "Alice Martin", "Email": "alice@example.com" } ],
//     "Selection": { "Email": "alice@example.com" } }
//
// Objet JSON -> objet liable (ICustomPropertyProvider), tableau -> TXamlList,
// chaîne, nombre, booléen -> valeurs WinRT. Les liaisons TwoWay modifient la valeur
// en mémoire (le fichier n'est pas réécrit) et préviennent les autres liaisons.

interface

uses
  System.SysUtils, System.JSON, Winapi.WinRT;

/// Modèle de vue d'exemple construit d'après un texte JSON
function XamlDesignModel(const AJson: string): IInspectable;

/// Idem, d'après un fichier JSON (UTF-8)
function XamlDesignModelFromFile(const AFile: string): IInspectable;

implementation

uses
  System.IOUtils, System.Generics.Collections, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Foundation, Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml,
  WinUI.Interop, WinUI.Xaml.Binding, WinUI.Xaml.Lang, WinUI.Xaml.Loader;

const
  sJsonObjectExpected: TXamlText = (
    EN: 'The data file must contain a JSON object { ... }';
    FR: 'Le fichier de données doit contenir un objet JSON { ... }';
    DE: 'Die Datendatei muss ein JSON-Objekt { ... } enthalten';
    JA: 'データ ファイルには JSON オブジェクト { ... } が必要です');

type
  /// Objet JSON vu par le moteur de liaison de WinUI
  TXamlDesignObject = class(TInspectableObject, Data_ICustomPropertyProvider, Data_INotifyPropertyChanged,
    IXamlObjectRef, IWUIAgileObject)
  private
    FNames: TList<string>;                          // ordre du fichier
    FValues: TDictionary<string, IInspectable>;
    FHandlers: TDictionary<Int64, Data_PropertyChangedEventHandler>;
    FNextToken: Int64;
  public
    constructor Create(AJson: TJSONObject);
    destructor Destroy; override;
    procedure SetProp(const AName: string; const AValue: IInspectable);
    { IXamlObjectRef }
    function GetObject: TObject;
    { ICustomPropertyProvider }
    function GetCustomProperty(name: HSTRING): Data_ICustomProperty; safecall;
    function GetIndexedProperty(name: HSTRING; &type: Interop_TypeName): Data_ICustomProperty; safecall;
    function GetStringRepresentation: HSTRING; safecall;
    function get_Type: Interop_TypeName; safecall;
    { INotifyPropertyChanged }
    function add_PropertyChanged(handler: Data_PropertyChangedEventHandler): EventRegistrationToken; safecall;
    procedure remove_PropertyChanged(token: EventRegistrationToken); safecall;
  end;

  TXamlDesignProperty = class(TInspectableObject, Data_ICustomProperty)
  private
    FName: string;
    FTypeName: string;
  public
    constructor Create(const AName: string; const AValue: IInspectable);
    function get_Type: Interop_TypeName; safecall;
    function get_Name: HSTRING; safecall;
    function GetValue(target: IInspectable): IInspectable; safecall;
    procedure SetValue(target: IInspectable; value: IInspectable); safecall;
    function GetIndexedValue(target: IInspectable; index: IInspectable): IInspectable; safecall;
    procedure SetIndexedValue(target: IInspectable; value: IInspectable; index: IInspectable); safecall;
    function get_CanWrite: Boolean; safecall;
    function get_CanRead: Boolean; safecall;
  end;

// HSTRING renvoyés à WinRT (propriétaire : l'appelant) : WUINewHString (WinUI.Interop)
function TypeNameOf(const AName: string; AKind: Interop_TypeKind): Interop_TypeName;
begin
  Result.Name := WUINewHString(AName);
  Result.Kind := AKind;
end;

// Valeur JSON -> valeur WinRT
function JsonToWinRT(AValue: TJSONValue): IInspectable;
begin
  Result := nil;
  if (AValue = nil) or (AValue is TJSONNull) then
    Exit;
  if AValue is TJSONBool then
    Exit(TPropertyValue.CreateBoolean(TJSONBool(AValue).AsBoolean));
  if AValue is TJSONNumber then
  begin
    // entier si le texte n'a ni virgule ni exposant (lié à une propriété Int32)
    var Text := TJSONNumber(AValue).Value;
    if (Text.IndexOfAny(['.', 'e', 'E']) < 0) and (Abs(TJSONNumber(AValue).AsInt64) <= MaxInt) then
      Exit(TPropertyValue.CreateInt32(TJSONNumber(AValue).AsInt));
    Exit(TPropertyValue.CreateDouble(TJSONNumber(AValue).AsDouble));
  end;
  if AValue is TJSONString then
    Exit(WUIBoxString(TJSONString(AValue).Value));
  if AValue is TJSONArray then
  begin
    var List := TXamlList.Create;
    for var Item in TJSONArray(AValue) do
      List.Add(JsonToWinRT(Item));
    Exit(List);
  end;
  if AValue is TJSONObject then
    Exit(TXamlDesignObject.Create(TJSONObject(AValue)));
end;

function XamlDesignModel(const AJson: string): IInspectable;
begin
  var Value := TJSONObject.ParseJSONValue(AJson, False, True);   // lève EJSONParseException
  try
    if not (Value is TJSONObject) then
      raise EJSONException.Create(XT(sJsonObjectExpected));
    Result := JsonToWinRT(Value);
  finally
    Value.Free;
  end;
end;

function XamlDesignModelFromFile(const AFile: string): IInspectable;
begin
  // BOM, sinon UTF-8 valide, sinon ANSI (lecteur commun de WinUI.Xaml.Loader)
  Result := XamlDesignModel(XamlReadTextFile(AFile));
end;

{ TXamlDesignObject }

constructor TXamlDesignObject.Create(AJson: TJSONObject);
begin
  inherited Create;
  FNames := TList<string>.Create;
  FValues := TDictionary<string, IInspectable>.Create;
  FHandlers := TDictionary<Int64, Data_PropertyChangedEventHandler>.Create;
  for var Pair in AJson do
  begin
    var N := Pair.JsonString.Value;
    if not FValues.ContainsKey(N) then
      FNames.Add(N);
    FValues.AddOrSetValue(N, JsonToWinRT(Pair.JsonValue));
  end;
end;

destructor TXamlDesignObject.Destroy;
begin
  FHandlers.Free;
  FValues.Free;
  FNames.Free;
  inherited;
end;

procedure TXamlDesignObject.SetProp(const AName: string; const AValue: IInspectable);
begin
  if not FValues.ContainsKey(AName) then
    FNames.Add(AName);
  FValues.AddOrSetValue(AName, AValue);
  if FHandlers.Count = 0 then
    Exit;
  var Inner: IInspectable;
  var Args := TData_PropertyChangedEventArgs.CreateInstance(TWindowsString(AName), nil, Inner);
  for var H in FHandlers.Values.ToArray do
    try
      H.Invoke(Self as IInspectable, Args);
    except
    end;
end;

function TXamlDesignObject.GetObject: TObject;
begin
  Result := Self;
end;

function TXamlDesignObject.GetCustomProperty(name: HSTRING): Data_ICustomProperty;
var
  Value: IInspectable;
begin
  Result := nil;
  var N := TWindowsString.HStringToString(name);
  if FValues.TryGetValue(N, Value) then
    Result := TXamlDesignProperty.Create(N, Value);
end;

function TXamlDesignObject.GetIndexedProperty(name: HSTRING; &type: Interop_TypeName): Data_ICustomProperty;
begin
  Result := nil;
end;

const
  sObject: TXamlText = (EN: 'Object'; FR: 'Objet'; DE: 'Objekt'; JA: 'オブジェクト');

// Texte de l'objet (nom accessible d'un élément de liste) : première chaîne
function TXamlDesignObject.GetStringRepresentation: HSTRING;
var
  PV: IPropertyValue;
begin
  for var N in FNames do
    if Supports(FValues[N], IPropertyValue, PV) and (PV.&Type = PropertyType.String) then
      Exit(WUINewHString(WUITakeHString(PV.GetString)));
  Result := WUINewHString(XT(sObject));
end;

function TXamlDesignObject.get_Type: Interop_TypeName;
begin
  Result := TypeNameOf('WinUI.Xaml.DesignObject', Interop_TypeKind.Custom);
end;

function TXamlDesignObject.add_PropertyChanged(handler: Data_PropertyChangedEventHandler): EventRegistrationToken;
begin
  Inc(FNextToken);
  FHandlers.Add(FNextToken, handler);
  Result.Value := FNextToken;
end;

procedure TXamlDesignObject.remove_PropertyChanged(token: EventRegistrationToken);
begin
  FHandlers.Remove(token.Value);
end;

{ TXamlDesignProperty }

constructor TXamlDesignProperty.Create(const AName: string; const AValue: IInspectable);
var
  PV: IPropertyValue;
begin
  inherited Create;
  FName := AName;
  FTypeName := 'Object';
  if Supports(AValue, IPropertyValue, PV) then
    case PV.&Type of
      PropertyType.String: FTypeName := 'String';
      PropertyType.Int32: FTypeName := 'Int32';
      PropertyType.Double: FTypeName := 'Double';
      PropertyType.Boolean: FTypeName := 'Boolean';
    end;
end;

function TXamlDesignProperty.get_Type: Interop_TypeName;
begin
  if FTypeName = 'Object' then
    Result := TypeNameOf(FTypeName, Interop_TypeKind.Metadata)
  else
    Result := TypeNameOf(FTypeName, Interop_TypeKind.Primitive);
end;

function TXamlDesignProperty.get_Name: HSTRING;
begin
  Result := WUINewHString(FName);
end;

function TXamlDesignProperty.GetValue(target: IInspectable): IInspectable;
begin
  Result := nil;
  var Obj := XamlObjectOf(target);
  if Obj is TXamlDesignObject then
    TXamlDesignObject(Obj).FValues.TryGetValue(FName, Result);
end;

procedure TXamlDesignProperty.SetValue(target: IInspectable; value: IInspectable);
begin
  var Obj := XamlObjectOf(target);
  if Obj is TXamlDesignObject then
    TXamlDesignObject(Obj).SetProp(FName, value);
end;

function TXamlDesignProperty.GetIndexedValue(target: IInspectable; index: IInspectable): IInspectable;
begin
  Result := nil;
end;

procedure TXamlDesignProperty.SetIndexedValue(target: IInspectable; value: IInspectable; index: IInspectable);
begin
end;

function TXamlDesignProperty.get_CanWrite: Boolean;
begin
  Result := True;
end;

function TXamlDesignProperty.get_CanRead: Boolean;
begin
  Result := True;
end;

end.
