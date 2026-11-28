{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Binding;

// Liaison de données ({Binding}) entre le XAML et des objets Delphi (MVVM).
//
//   TPersonne = class(TXamlViewModel)
//   private
//     FNom: string;
//     procedure SetNom(const Value: string);
//     function GetSalutation: string;
//   published
//     property Nom: string read FNom write SetNom;           // Text="{Binding Nom, Mode=TwoWay}"
//     property Salutation: string read GetSalutation;        // Text="{Binding Salutation}"
//     procedure Enregistrer;                                  // Command="{Binding Enregistrer}"
//     function PeutEnregistrer: Boolean;                      // (facultatif) état de la commande
//   end;
//
//   procedure TPersonne.SetNom(const Value: string);
//   begin
//     if SetField(FNom, Value, 'Nom') then
//       Changed('Salutation');
//   end;
//
// - Le moteur de liaison de WinUI lit l'objet par ICustomPropertyProvider : chaque
//   propriété publique ou publiée est une propriété liable (chaîne, nombres, booléen,
//   énumération (par son nom), date, autre modèle de vue, liste TXamlList, interface).
// - Changed(Nom) (ou SetField) prévient les liaisons (INotifyPropertyChanged) ;
//   en TwoWay, les valeurs saisies reviennent par le setter, converties au type.
// - Chaque méthode publique sans paramètre (ou avec un paramètre IInspectable) est
//   aussi une commande (ICommand) de même nom ; une fonction booléenne PeutX ou CanX
//   donne son état, réévalué à chaque Changed.
// - TXamlList : liste observable (IObservableVector) pour ItemsSource ; ajouts et
//   retraits apparaissent aussitôt dans la ListView.
// - TXamlConverter : convertisseur (IValueConverter) écrit en Delphi, déclaré dans les
//   ressources du XAML ; WinUI for Delphi en fournit quelques-uns (xmlns:wx="using:WinUI.Xaml") :
//   <wx:Not/>, <wx:BoolToVisibility/>, <wx:NullToVisibility/>, <wx:Format/>.

interface

uses
  System.SysUtils, System.Classes, System.Rtti, System.TypInfo, System.Generics.Collections,
  System.Generics.Defaults, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Foundation, Winapi.Foundation.Collections, Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml,
  WinUI.Interop;

type
  /// Rend l'objet Delphi derrière une interface WinRT écrite en Delphi
  IXamlObjectRef = interface
  ['{6B7A2E5C-3D41-4F0B-9C8E-1A2B3C4D5E6F}']
    function GetObject: TObject;
  end;

  { Validation : attributs posés sur les propriétés d'un TXamlViewModel }

  /// Base des règles de validation ; Message vide : message par défaut de la règle
  XamlValidationAttribute = class(TCustomAttribute)
  private
    FMessage: string;
  protected
    function DefaultMessage: string; virtual; abstract;
  public
    constructor Create(const AMessage: string = '');
    /// True si AValue respecte la règle ; sinon AError reçoit le message
    function Check(const AValue: TValue; out AError: string): Boolean; virtual; abstract;
  end;

  /// Valeur obligatoire (chaîne non vide après Trim, objet non nil)
  RequiredAttribute = class(XamlValidationAttribute)
  protected
    function DefaultMessage: string; override;
  public
    function Check(const AValue: TValue; out AError: string): Boolean; override;
  end;

  /// Longueur minimale d'une chaîne (une chaîne vide est acceptée : voir Required)
  MinLengthAttribute = class(XamlValidationAttribute)
  private
    FLength: Integer;
  protected
    function DefaultMessage: string; override;
  public
    constructor Create(ALength: Integer; const AMessage: string = '');
    function Check(const AValue: TValue; out AError: string): Boolean; override;
  end;

  /// Longueur maximale d'une chaîne
  MaxLengthAttribute = class(XamlValidationAttribute)
  private
    FLength: Integer;
  protected
    function DefaultMessage: string; override;
  public
    constructor Create(ALength: Integer; const AMessage: string = '');
    function Check(const AValue: TValue; out AError: string): Boolean; override;
  end;

  /// Nombre compris entre AMin et AMax (bornes comprises)
  RangeAttribute = class(XamlValidationAttribute)
  private
    FMin, FMax: Double;
  protected
    function DefaultMessage: string; override;
  public
    constructor Create(AMin, AMax: Double; const AMessage: string = '');
    function Check(const AValue: TValue; out AError: string): Boolean; override;
  end;

  /// Chaîne conforme à une expression régulière (vide acceptée)
  PatternAttribute = class(XamlValidationAttribute)
  private
    FPattern: string;
  protected
    function DefaultMessage: string; override;
  public
    constructor Create(const APattern: string; const AMessage: string = '');
    function Check(const AValue: TValue; out AError: string): Boolean; override;
  end;

  /// Adresse e-mail (vide acceptée)
  EmailAttribute = class(PatternAttribute)
  protected
    function DefaultMessage: string; override;
  public
    constructor Create(const AMessage: string = '');
  end;

  // $M+ : RTTI des sections published des descendants (sans avertissement W1055)
  {$M+}
  /// Base des modèles de vue liés au XAML par {Binding}
  TXamlViewModel = class(TInspectableObject, Data_ICustomPropertyProvider, Data_INotifyPropertyChanged,
    Data_INotifyDataErrorInfo, IXamlObjectRef, IWUIAgileObject)
  private
    FHandlers: TDictionary<Int64, Data_PropertyChangedEventHandler>;
    FNextToken: Int64;
    FCommands: TDictionary<string, IInspectable>;
    FKeep: TDictionary<string, IInspectable>;   // objets rendus aux liaisons, gardés vivants
    FErrors: TDictionary<string, TArray<string>>;
    FErrorHandlers: TDictionary<Int64, EventHandler_1__Data_IDataErrorsChangedEventArgs>;
    FAlive: IWUIAlive;   // notifications reportées sur le fil de l'interface
    procedure CommandsChanged;
    procedure SetErrors(const AName: string; const AErrors: TArray<string>);
    procedure NotifyErrors(const AName: string);
    function GetHasErrors: Boolean;
    function GetErrorSummary: string;
    function Data_INotifyDataErrorInfo.get_HasErrors = GetHasErrorsSafe;
    function GetHasErrorsSafe: Boolean; safecall;
  protected
    /// Prévient les liaisons que la propriété AName a changé ('' : toutes)
    procedure Changed(const AName: string = '');
    /// Affecte AValue à AField si elle diffère, puis Changed(AName) et la validation
    /// de AName ; True si changée
    function SetField<T>(var AField: T; const AValue: T; const AName: string): Boolean;
    /// Règles propres au modèle (en plus des attributs) : ajouter les messages à AErrors
    procedure ValidateProperty(const AName: string; const AValue: TValue; AErrors: TStrings); virtual;
  public
    constructor Create;
    destructor Destroy; override;
    /// Valide la propriété AName (attributs, puis ValidateProperty) ; True si valide
    function Validate(const AName: string): Boolean;
    /// Valide toutes les propriétés publiées ; True si aucune erreur (avant d'enregistrer)
    function ValidateAll: Boolean;
    /// Erreurs de la propriété AName (vide si valide)
    function ErrorsOf(const AName: string): TArray<string>;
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
    { INotifyDataErrorInfo }
    function add_ErrorsChanged(handler: EventHandler_1__Data_IDataErrorsChangedEventArgs): EventRegistrationToken; safecall;
    procedure remove_ErrorsChanged(token: EventRegistrationToken); safecall;
    function GetErrors(propertyName: HSTRING): IIterable_1__IInspectable; safecall;
  published
    /// {Binding HasErrors} : au moins une propriété en erreur
    property HasErrors: Boolean read GetHasErrors;
    /// {Binding ErrorSummary} : tous les messages, un par ligne (InfoBar)
    property ErrorSummary: string read GetErrorSummary;
  end;
  {$M-}

  /// Liste observable pour ItemsSource : éléments WinRT (modèles de vue, chaînes…)
  TXamlList = class(TInspectableObject, Winapi.CommonTypes.IVector_1__IInspectable,
    Winapi.CommonTypes.IVectorView_1__IInspectable, Winapi.Foundation.Collections.IIterable_1__IInspectable,
    Winapi.CommonTypes.IObservableVector_1__IInspectable, IXamlObjectRef, IWUIAgileObject)
  private
    FItems: TList<IInspectable>;
    FHandlers: TDictionary<Int64, VectorChangedEventHandler_1__IInspectable>;
    FNextToken: Int64;
    FAlive: IWUIAlive;   // notifications reportées sur le fil de l'interface
    procedure Notify(AChange: CollectionChange; AIndex: Integer);
    function GetCount: Integer;
    function GetItem(AIndex: Integer): IInspectable;
  public
    constructor Create;
    destructor Destroy; override;
    { Delphi }
    function Add(AItem: TXamlViewModel): Integer; overload;
    function Add(const AText: string): Integer; overload;
    function Add(const AItem: IInspectable): Integer; overload;
    procedure Delete(AIndex: Integer);
    procedure Remove(AItem: TXamlViewModel);
    /// Remplace tout le contenu (une seule notification : rapide pour une longue liste)
    procedure SetItems(const AItems: TArray<IInspectable>);
    function IndexOfObject(AItem: TXamlViewModel): Integer;
    function GetObject: TObject;
    property Count: Integer read GetCount;
    property Items[AIndex: Integer]: IInspectable read GetItem; default;
    { IVector / IVectorView }
    function GetAt(index: Cardinal): IInspectable; safecall;
    function get_Size: Cardinal; safecall;
    function GetView: Winapi.CommonTypes.IVectorView_1__IInspectable; safecall;
    function IndexOf(value: IInspectable; out index: Cardinal): Boolean; safecall;
    procedure SetAt(index: Cardinal; value: IInspectable); safecall;
    procedure InsertAt(index: Cardinal; value: IInspectable); safecall;
    procedure RemoveAt(index: Cardinal); safecall;
    procedure Append(value: IInspectable); safecall;
    procedure RemoveAtEnd; safecall;
    procedure Clear; safecall;
    function GetMany(startIndex: Cardinal; itemsSize: Cardinal; items: PIInspectable): Cardinal; safecall;
    procedure ReplaceAll(itemsSize: Cardinal; items: PIInspectable); safecall;
    { IIterable }
    function First: Winapi.Foundation.Collections.IIterator_1__IInspectable; safecall;
    { IObservableVector }
    function add_VectorChanged(vhnd: VectorChangedEventHandler_1__IInspectable): EventRegistrationToken; safecall;
    procedure remove_VectorChanged(token: EventRegistrationToken); safecall;
  end;

  /// Convertisseur de valeur ({Binding Prix, Converter={StaticResource Euros}}) :
  ///   TEuros = class(TXamlConverter)
  ///   public
  ///     function Convert(const AValue: TValue; const AParameter: string): TValue; override;
  ///   end;
  ///   initialization
  ///     XamlRegisterConverter(TEuros);
  /// puis dans le XAML : xmlns:local="using:UniteDuConvertisseur" et, dans les ressources,
  /// <local:Euros x:Key="Euros"/> (nom de la classe, avec ou sans son T)
  TXamlConverter = class(TInspectableObject, Data_IValueConverter, IXamlObjectRef, IWUIAgileObject)
  private
    function ConvertABI(value: IInspectable; targetType: Interop_TypeName; parameter: IInspectable;
      language: HSTRING): IInspectable; safecall;
    function ConvertBackABI(value: IInspectable; targetType: Interop_TypeName; parameter: IInspectable;
      language: HSTRING): IInspectable; safecall;
    function Data_IValueConverter.Convert = ConvertABI;
    function Data_IValueConverter.ConvertBack = ConvertBackABI;
  public
    constructor Create; virtual;
    /// Valeur de la source -> valeur affichée ; AParameter : ConverterParameter (texte)
    function Convert(const AValue: TValue; const AParameter: string): TValue; virtual; abstract;
    /// Valeur saisie -> valeur de la source (Mode=TwoWay) ; par défaut, inchangée
    function ConvertBack(const AValue: TValue; const AParameter: string): TValue; virtual;
    function GetObject: TObject;
  end;
  TXamlConverterClass = class of TXamlConverter;

  /// <wx:Not/> : booléen inversé, dans les deux sens (IsEnabled="{Binding Occupe, Converter=…}")
  TXamlNotConverter = class(TXamlConverter)
  public
    function Convert(const AValue: TValue; const AParameter: string): TValue; override;
    function ConvertBack(const AValue: TValue; const AParameter: string): TValue; override;
  end;

  /// <wx:BoolToVisibility/> : True -> Visible, False -> Collapsed ; ConverterParameter=Invert
  /// pour l'inverse
  TXamlBoolToVisibilityConverter = class(TXamlConverter)
  public
    function Convert(const AValue: TValue; const AParameter: string): TValue; override;
  end;

  /// <wx:NullToVisibility/> : valeur absente (nil, texte vide, zéro, liste vide) -> Collapsed,
  /// sinon Visible ; ConverterParameter=Invert pour l'inverse (message « liste vide »)
  TXamlNullToVisibilityConverter = class(TXamlConverter)
  public
    function Convert(const AValue: TValue; const AParameter: string): TValue; override;
  end;

  /// <wx:Format/> : texte mis en forme par ConverterParameter, format Delphi
  /// ('%.2f €', '%d contact(s)'), ou FormatDateTime pour une date ('dd/mm/yyyy')
  TXamlFormatConverter = class(TXamlConverter)
  public
    function Convert(const AValue: TValue; const AParameter: string): TValue; override;
  end;

/// Rend un convertisseur utilisable dans le XAML sous le nom Unite.Nom (classe avec et
/// sans son T), ou sous AFullName s'il est donné (« Espace.Nom »)
procedure XamlRegisterConverter(AClass: TXamlConverterClass; const AFullName: string = '');

/// Valeur WinRT -> valeur Delphi naturelle : chaîne, booléen, entier, réel, date, objet
/// Delphi (modèle de vue, liste), sinon l'interface ; vide pour nil
function XamlValueOf(const AValue: IInspectable): TValue;

/// Objet Delphi derrière une valeur WinRT (modèle de vue, liste), nil sinon
function XamlObjectOf(const AValue: IInspectable): TObject;

/// Valeur Delphi -> valeur WinRT (chaîne, nombre, booléen, objet…)
function XamlBox(const AValue: TValue): IInspectable;

/// Valeur WinRT -> valeur Delphi du type ATypeInfo (conversions usuelles)
function XamlUnbox(const AValue: IInspectable; ATypeInfo: PTypeInfo): TValue;

implementation

uses
  System.DateUtils, System.Math, System.RegularExpressions, WinUI.Xaml.Lang, WinUI.Xaml.Types;

const
  // messages de validation par défaut : langue de Windows dans les applications
  sRequired: TXamlText = (EN: 'Required field'; FR: 'Champ obligatoire'; DE: 'Pflichtfeld'; JA: '必須項目です');
  sMinLength: TXamlText = (EN: 'At least %d characters'; FR: 'Au moins %d caractères';
    DE: 'Mindestens %d Zeichen'; JA: '%d 文字以上で入力してください');
  sMaxLength: TXamlText = (EN: 'At most %d characters'; FR: 'Au plus %d caractères';
    DE: 'Höchstens %d Zeichen'; JA: '%d 文字以内で入力してください');
  sRange: TXamlText = (EN: 'Value between %s and %s'; FR: 'Valeur entre %s et %s';
    DE: 'Wert zwischen %s und %s'; JA: '%s から %s までの値を入力してください');
  sPattern: TXamlText = (EN: 'Invalid format'; FR: 'Format invalide'; DE: 'Ungültiges Format'; JA: '形式が正しくありません');
  sEmail: TXamlText = (EN: 'Invalid e-mail address'; FR: 'Adresse e-mail invalide';
    DE: 'Ungültige E-Mail-Adresse'; JA: 'メール アドレスが正しくありません');

var
  GRtti: TRttiContext;

procedure XamlDebugOut(AText: PWideChar); stdcall; external 'kernel32.dll' name 'OutputDebugStringW';

// Exception d'un gestionnaire WinUI ignorée (une liaison qui échoue ne doit pas
// interrompre les autres) : tracée dans le journal d'événements du débogueur
procedure LogSwallowed(const AWhere: string; E: Exception);
begin
  XamlDebugOut(PWideChar('WinUI.Xaml.Binding ' + AWhere + ': ' + E.ClassName + ': ' + E.Message));
end;

// Hors du fil de l'interface (TTask, TThread) : un délégué WinUI y échoue
// (RPC_E_WRONG_THREAD) et l'interface ne suit pas. La notification est alors refaite
// sur le fil principal (WUIQueueToMain), si l'objet existe encore (AAlive, toujours
// fourni ici). False sur le fil principal : l'appelant notifie lui-même, aussitôt.
function QueueToMainThread(const AAlive: IWUIAlive; const AProc: TProc): Boolean;
begin
  Result := TThread.CurrentThread.ThreadID <> MainThreadID;
  if Result then
    WUIQueueToMain(AProc, AAlive);
end;

function TypeNameOf(const AName: string; AKind: Interop_TypeKind): Interop_TypeName;
begin
  Result.Name := WUINewHString(AName);
  Result.Kind := AKind;
end;

function XamlObjectOf(const AValue: IInspectable): TObject;
var
  Ref: IXamlObjectRef;
begin
  if Supports(AValue, IXamlObjectRef, Ref) then
    Result := Ref.GetObject
  else
    Result := nil;
end;

{ Conversions }

function XamlBox(const AValue: TValue): IInspectable;
begin
  Result := nil;
  if AValue.IsEmpty then
    Exit;
  case AValue.Kind of
    tkUString, tkString, tkLString, tkWString, tkChar, tkWChar:
      Result := WUIBoxString(AValue.ToString);
    tkInteger:
      Result := TPropertyValue.CreateInt32(AValue.AsInteger);
    tkInt64:
      Result := TPropertyValue.CreateInt64(AValue.AsInt64);
    tkFloat:
      if (AValue.TypeInfo = TypeInfo(TDateTime)) or (AValue.TypeInfo = TypeInfo(TDate)) then
        Result := TPropertyValue.CreateDateTime(WUIDateToWinRT(AValue.AsExtended))
      else
        Result := TPropertyValue.CreateDouble(AValue.AsExtended);
    tkEnumeration:
      if AValue.TypeInfo = TypeInfo(Boolean) then
        Result := TPropertyValue.CreateBoolean(AValue.AsBoolean)
      else
        // énumération Delphi : par son nom (WinUI convertit le texte vers ses énumérations)
        Result := WUIBoxString(GetEnumName(AValue.TypeInfo, AValue.AsOrdinal));
    tkClass:
      if AValue.AsObject <> nil then
        Supports(AValue.AsObject, IInspectable, Result);
    tkInterface:
      Supports(AValue.AsInterface, IInspectable, Result);
  end;
end;

function XamlUnbox(const AValue: IInspectable; ATypeInfo: PTypeInfo): TValue;
var
  PV: IPropertyValue;
  Text: string;
  Num: Double;
  IsNum: Boolean;
begin
  Text := '';
  Num := 0;
  IsNum := False;
  if Supports(AValue, IPropertyValue, PV) then
    case PV.&Type of
      PropertyType.String:
        Text := WUITakeHString(PV.GetString);
      PropertyType.Boolean:
        begin
          Num := Ord(PV.GetBoolean);
          IsNum := True;
          Text := BoolToStr(PV.GetBoolean, True);
        end;
      PropertyType.Int32:
        begin
          Num := PV.GetInt32;
          IsNum := True;
        end;
      PropertyType.Int64:
        begin
          Num := PV.GetInt64;
          IsNum := True;
        end;
      PropertyType.UInt32:
        begin
          Num := PV.GetUInt32;
          IsNum := True;
        end;
      PropertyType.Double:
        begin
          Num := PV.GetDouble;
          IsNum := True;
        end;
      PropertyType.Single:
        begin
          Num := PV.GetSingle;
          IsNum := True;
        end;
      PropertyType.DateTime:
        Exit(TValue.From<TDateTime>(WUIWinRTToDate(PV.GetDateTime)));
    end;
  if IsNum and (Text = '') then
    Text := FloatToStr(Num);

  case ATypeInfo.Kind of
    tkUString, tkString, tkLString, tkWString:
      Result := TValue.From<string>(Text);
    tkInteger:
      if IsNum then
        Result := TValue.FromOrdinal(ATypeInfo, Round(Num))
      else
        Result := TValue.FromOrdinal(ATypeInfo, StrToIntDef(Text.Trim, 0));
    tkInt64:
      if IsNum then
        Result := TValue.From<Int64>(Round(Num))
      else
        Result := TValue.From<Int64>(StrToInt64Def(Text.Trim, 0));
    tkFloat:
      begin
        if not IsNum then
          Num := StrToFloatDef(Text.Trim.Replace('.', FormatSettings.DecimalSeparator), 0);
        TValue.Make(@Num, TypeInfo(Double), Result);
        Result := Result.Cast(ATypeInfo);
      end;
    tkEnumeration:
      if ATypeInfo = TypeInfo(Boolean) then
        Result := TValue.From<Boolean>(IsNum and (Num <> 0) or SameText(Text, 'True'))
      else if IsNum then
        Result := TValue.FromOrdinal(ATypeInfo, Round(Num))
      else
        Result := TValue.FromOrdinal(ATypeInfo, Max(0, GetEnumValue(ATypeInfo, Text)));
    tkClass:
      Result := TValue.From<TObject>(XamlObjectOf(AValue)).Cast(ATypeInfo);
    tkInterface:
      Result := XamlAsInterface(AValue, ATypeInfo);
  else
    Result := TValue.Empty;
  end;
end;

type
  /// Propriété liable : une propriété RTTI, ou une commande (méthode)
  TXamlCustomProperty = class(TInspectableObject, Data_ICustomProperty)
  private
    FName: string;
    FProp: TRttiProperty;   // nil : commande
    FIsError: Boolean;      // NomError : première erreur de validation de la propriété FProp
  public
    constructor Create(const AName: string; AProp: TRttiProperty; AIsError: Boolean = False);
    function get_Type: Interop_TypeName; safecall;
    function get_Name: HSTRING; safecall;
    function GetValue(target: IInspectable): IInspectable; safecall;
    procedure SetValue(target: IInspectable; value: IInspectable); safecall;
    function GetIndexedValue(target: IInspectable; index: IInspectable): IInspectable; safecall;
    procedure SetIndexedValue(target: IInspectable; value: IInspectable; index: IInspectable); safecall;
    function get_CanWrite: Boolean; safecall;
    function get_CanRead: Boolean; safecall;
  end;

  /// Commande (ICommand) appelant une méthode du modèle de vue
  TXamlCommand = class(TInspectableObject, Input_ICommand, IXamlObjectRef, IWUIAgileObject)
  private
    FModel: TXamlViewModel;      // le modèle garde la commande (pas de cycle compté)
    FMethod: TRttiMethod;
    FCanMethod: TRttiMethod;     // PeutX / CanX, facultatif
    FHandlers: TDictionary<Int64, EventHandler_1__IInspectable>;
    FNextToken: Int64;
    FAlive: IWUIAlive;
  public
    constructor Create(AModel: TXamlViewModel; AMethod, ACanMethod: TRttiMethod);
    destructor Destroy; override;
    procedure RaiseCanExecuteChanged;
    function GetObject: TObject;
    function add_CanExecuteChanged(handler: EventHandler_1__IInspectable): EventRegistrationToken; safecall;
    procedure remove_CanExecuteChanged(token: EventRegistrationToken); safecall;
    function CanExecute(parameter: IInspectable): Boolean; safecall;
    procedure Execute(parameter: IInspectable); safecall;
  end;

  TXamlVectorChangedArgs = class(TInspectableObject, IVectorChangedEventArgs)
  private
    FChange: CollectionChange;
    FIndex: Cardinal;
  public
    constructor Create(AChange: CollectionChange; AIndex: Cardinal);
    function get_CollectionChange: CollectionChange; safecall;
    function get_Index: Cardinal; safecall;
  end;

  TXamlListIterator = class(TInspectableObject, Winapi.Foundation.Collections.IIterator_1__IInspectable, IWUIAgileObject)
  private
    FList: TXamlList;
    FKeep: IInterface;
    FIndex: Integer;
  public
    constructor Create(AList: TXamlList);
    function get_Current: IInspectable; safecall;
    function get_HasCurrent: Boolean; safecall;
    function MoveNext: Boolean; safecall;
    function GetMany(itemsSize: Cardinal; items: PIInspectable): Cardinal; safecall;
  end;

// Méthode utilisable comme commande : procédure sans paramètre ou avec un IInspectable
function IsCommandMethod(AMethod: TRttiMethod): Boolean;
begin
  var Params := AMethod.GetParameters;
  Result := (AMethod.MethodKind = mkProcedure) and not AMethod.IsClassMethod and
    (AMethod.Visibility in [mvPublic, mvPublished]) and
    ((Length(Params) = 0) or (Length(Params) = 1) and (Params[0].ParamType.TypeKind = tkInterface));
end;

{ Règles de validation }

function IsText(const AValue: TValue): Boolean;
begin
  Result := AValue.Kind in [tkUString, tkString, tkLString, tkWString, tkChar, tkWChar];
end;

function IsNumber(const AValue: TValue): Boolean;
begin
  Result := (AValue.Kind in [tkInteger, tkInt64, tkFloat]) and (AValue.TypeInfo <> TypeInfo(TDateTime)) and
    (AValue.TypeInfo <> TypeInfo(TDate));
end;

constructor XamlValidationAttribute.Create(const AMessage: string);
begin
  inherited Create;
  FMessage := AMessage;
end;

function Fail(AAttr: XamlValidationAttribute; out AError: string; const ADefault: string): Boolean;
begin
  if AAttr.FMessage <> '' then
    AError := AAttr.FMessage
  else
    AError := ADefault;
  Result := False;
end;

function RequiredAttribute.DefaultMessage: string;
begin
  Result := XT(sRequired);
end;

function RequiredAttribute.Check(const AValue: TValue; out AError: string): Boolean;
begin
  Result := True;
  if IsText(AValue) and (AValue.ToString.Trim = '') or (AValue.Kind = tkClass) and (AValue.AsObject = nil) or
    (AValue.Kind = tkInterface) and (AValue.AsInterface = nil) or AValue.IsEmpty then
    Result := Fail(Self, AError, DefaultMessage);
end;

constructor MinLengthAttribute.Create(ALength: Integer; const AMessage: string);
begin
  inherited Create(AMessage);
  FLength := ALength;
end;

function MinLengthAttribute.DefaultMessage: string;
begin
  Result := Format(XT(sMinLength), [FLength]);
end;

function MinLengthAttribute.Check(const AValue: TValue; out AError: string): Boolean;
begin
  Result := True;
  if IsText(AValue) and (AValue.ToString.Trim <> '') and (AValue.ToString.Trim.Length < FLength) then
    Result := Fail(Self, AError, DefaultMessage);
end;

constructor MaxLengthAttribute.Create(ALength: Integer; const AMessage: string);
begin
  inherited Create(AMessage);
  FLength := ALength;
end;

function MaxLengthAttribute.DefaultMessage: string;
begin
  Result := Format(XT(sMaxLength), [FLength]);
end;

function MaxLengthAttribute.Check(const AValue: TValue; out AError: string): Boolean;
begin
  Result := True;
  if IsText(AValue) and (AValue.ToString.Length > FLength) then
    Result := Fail(Self, AError, DefaultMessage);
end;

constructor RangeAttribute.Create(AMin, AMax: Double; const AMessage: string);
begin
  inherited Create(AMessage);
  FMin := AMin;
  FMax := AMax;
end;

function RangeAttribute.DefaultMessage: string;
begin
  Result := Format(XT(sRange), [FloatToStr(FMin), FloatToStr(FMax)]);
end;

function RangeAttribute.Check(const AValue: TValue; out AError: string): Boolean;
begin
  Result := True;
  if not IsNumber(AValue) then
    Exit;
  var V: Double;
  if AValue.Kind = tkFloat then
    V := AValue.AsExtended
  else
    V := AValue.AsInt64;
  if (V < FMin) or (V > FMax) then
    Result := Fail(Self, AError, DefaultMessage);
end;

constructor PatternAttribute.Create(const APattern, AMessage: string);
begin
  inherited Create(AMessage);
  FPattern := APattern;
end;

function PatternAttribute.DefaultMessage: string;
begin
  Result := XT(sPattern);
end;

function PatternAttribute.Check(const AValue: TValue; out AError: string): Boolean;
begin
  Result := True;
  if IsText(AValue) and (AValue.ToString <> '') and not TRegEx.IsMatch(AValue.ToString, FPattern) then
    Result := Fail(Self, AError, DefaultMessage);
end;

constructor EmailAttribute.Create(const AMessage: string);
begin
  inherited Create('^[^@\s]+@[^@\s]+\.[^@\s]+$', AMessage);
end;

function EmailAttribute.DefaultMessage: string;
begin
  Result := XT(sEmail);
end;

{ TXamlViewModel }

constructor TXamlViewModel.Create;
begin
  inherited Create;
  FHandlers := TDictionary<Int64, Data_PropertyChangedEventHandler>.Create;
  FCommands := TDictionary<string, IInspectable>.Create;
  FKeep := TDictionary<string, IInspectable>.Create;
  FErrors := TDictionary<string, TArray<string>>.Create;
  FErrorHandlers := TDictionary<Int64, EventHandler_1__Data_IDataErrorsChangedEventArgs>.Create;
  FAlive := WUINewAlive;
end;

destructor TXamlViewModel.Destroy;
begin
  if FAlive <> nil then
    FAlive.Kill;
  // une commande peut survivre au modèle (bouton recyclé d'une liste) : elle ne l'appelle plus
  for var C in FCommands.Values do
    (XamlObjectOf(C) as TXamlCommand).FModel := nil;
  FErrorHandlers.Free;
  FErrors.Free;
  FKeep.Free;
  FCommands.Free;
  FHandlers.Free;
  inherited;
end;

{ Validation }

procedure TXamlViewModel.ValidateProperty(const AName: string; const AValue: TValue; AErrors: TStrings);
begin
end;

function TXamlViewModel.Validate(const AName: string): Boolean;
begin
  var P := GRtti.GetType(ClassType).GetProperty(AName);
  if (P = nil) or not P.IsReadable then
    Exit(True);
  var Value := P.GetValue(Self);
  var Errors := TStringList.Create;
  try
    for var A in P.GetAttributes do
    begin
      var Msg: string;
      if (A is XamlValidationAttribute) and not XamlValidationAttribute(A).Check(Value, Msg) then
        Errors.Add(Msg);
    end;
    ValidateProperty(AName, Value, Errors);
    SetErrors(AName, Errors.ToStringArray);
    Result := Errors.Count = 0;
  finally
    Errors.Free;
  end;
end;

function TXamlViewModel.ValidateAll: Boolean;
begin
  Result := True;
  for var P in GRtti.GetType(ClassType).GetProperties do
    if (P.Visibility = mvPublished) and P.IsReadable and (P.Parent.Handle <> TypeInfo(TXamlViewModel)) then
      if not Validate(P.Name) then
        Result := False;
end;

function TXamlViewModel.ErrorsOf(const AName: string): TArray<string>;
begin
  if not FErrors.TryGetValue(AName, Result) then
    Result := nil;
end;

// Nouvelles erreurs de AName : ErrorsChanged, puis NomError, HasErrors, ErrorSummary
// et l'état des commandes
procedure TXamlViewModel.SetErrors(const AName: string; const AErrors: TArray<string>);
begin
  var Old := ErrorsOf(AName);
  if string.Join(#10, Old) = string.Join(#10, AErrors) then
    Exit;
  if Length(AErrors) = 0 then
    FErrors.Remove(AName)
  else
    FErrors.AddOrSetValue(AName, AErrors);
  // notifications sur le fil de l'interface (validation depuis un TTask…)
  if QueueToMainThread(FAlive,
    procedure
    begin
      NotifyErrors(AName);
    end) then
    Exit;
  NotifyErrors(AName);
end;

procedure TXamlViewModel.NotifyErrors(const AName: string);
begin
  if FErrorHandlers.Count > 0 then
  begin
    var Args := TData_DataErrorsChangedEventArgs.CreateInstance(TWindowsString(AName));
    for var H in FErrorHandlers.Values.ToArray do
      try
        H.Invoke(Self as IInspectable, Args);
      except
        on E: Exception do
          LogSwallowed('ErrorsChanged', E);
      end;
  end;
  Changed(AName + 'Error');
  Changed('HasErrors');
  Changed('ErrorSummary');
end;

function TXamlViewModel.GetHasErrors: Boolean;
begin
  Result := FErrors.Count > 0;
end;

function TXamlViewModel.GetHasErrorsSafe: Boolean;
begin
  Result := GetHasErrors;
end;

// Dans l'ordre de déclaration des propriétés (celui du formulaire, en général)
function TXamlViewModel.GetErrorSummary: string;
begin
  Result := '';
  if FErrors.Count = 0 then
    Exit;
  var Props := GRtti.GetType(ClassType).GetProperties;
  var Names: TArray<string>;
  for var I := 0 to High(Props) do   // classe dérivée d'abord, ordre de déclaration
    if FErrors.ContainsKey(Props[I].Name) then
      Names := Names + [Props[I].Name];
  for var Pair in FErrors do   // erreurs posées par ValidateProperty sur un autre nom
    if TArray.IndexOf<string>(Names, Pair.Key) < 0 then
      Names := Names + [Pair.Key];
  for var N in Names do
    for var E in FErrors[N] do
    begin
      if Result <> '' then
        Result := Result + sLineBreak;
      Result := Result + E;
    end;
end;

function TXamlViewModel.add_ErrorsChanged(handler: EventHandler_1__Data_IDataErrorsChangedEventArgs): EventRegistrationToken;
begin
  Inc(FNextToken);
  FErrorHandlers.Add(FNextToken, handler);
  Result.Value := FNextToken;
end;

procedure TXamlViewModel.remove_ErrorsChanged(token: EventRegistrationToken);
begin
  FErrorHandlers.Remove(token.Value);
end;

function TXamlViewModel.GetErrors(propertyName: HSTRING): IIterable_1__IInspectable;
begin
  var List := TXamlList.Create;
  Result := List;
  var N := TWindowsString.HStringToString(propertyName);
  for var Pair in FErrors do
    if (N = '') or (Pair.Key = N) then
      for var E in Pair.Value do
        List.Add(E);
end;

function TXamlViewModel.GetObject: TObject;
begin
  Result := Self;
end;

procedure TXamlViewModel.Changed(const AName: string);
begin
  // appelé hors du fil de l'interface (TTask…) : refait sur le fil principal
  if QueueToMainThread(FAlive,
    procedure
    begin
      Changed(AName);
    end) then
    Exit;
  if FHandlers.Count > 0 then
  begin
    var Inner: IInspectable;
    var Args := TData_PropertyChangedEventArgs.CreateInstance(TWindowsString(AName), nil, Inner);
    // copie : un gestionnaire peut se désabonner pendant l'appel
    for var H in FHandlers.Values.ToArray do
      try
        H.Invoke(Self as IInspectable, Args);
      except
        // une liaison qui échoue ne doit pas interrompre les autres
        on E: Exception do
          LogSwallowed('PropertyChanged ' + AName, E);
      end;
  end;
  CommandsChanged;
end;

procedure TXamlViewModel.CommandsChanged;
begin
  // copie : une liaison peut demander une nouvelle commande pendant l'appel
  for var C in FCommands.Values.ToArray do
    (XamlObjectOf(C) as TXamlCommand).RaiseCanExecuteChanged;
end;

function TXamlViewModel.SetField<T>(var AField: T; const AValue: T; const AName: string): Boolean;
begin
  Result := not TEqualityComparer<T>.Default.Equals(AField, AValue);
  if Result then
  begin
    AField := AValue;
    Changed(AName);
    Validate(AName);
  end;
end;

function TXamlViewModel.GetCustomProperty(name: HSTRING): Data_ICustomProperty;
begin
  Result := nil;
  var N := TWindowsString.HStringToString(name);
  var T := GRtti.GetType(ClassType);
  var P := T.GetProperty(N);
  if (P <> nil) and (P.Visibility in [mvPublic, mvPublished]) then
    Exit(TXamlCustomProperty.Create(N, P));
  var M := T.GetMethod(N);
  if (M <> nil) and IsCommandMethod(M) then
    Exit(TXamlCustomProperty.Create(N, nil));
  // NomError : première erreur de validation de la propriété Nom (Description d'un champ)
  if N.EndsWith('Error') then
  begin
    P := T.GetProperty(N.Substring(0, N.Length - 5));
    if (P <> nil) and (P.Visibility in [mvPublic, mvPublished]) then
      Result := TXamlCustomProperty.Create(N, P, True);
  end;
end;

function TXamlViewModel.GetIndexedProperty(name: HSTRING; &type: Interop_TypeName): Data_ICustomProperty;
begin
  Result := nil;
end;

function TXamlViewModel.GetStringRepresentation: HSTRING;
begin
  // texte de l'objet (nom accessible d'un élément de liste…) : ToString, à redéfinir
  Result := WUINewHString(ToString);
end;

function TXamlViewModel.get_Type: Interop_TypeName;
begin
  Result := TypeNameOf(ClassName, Interop_TypeKind.Custom);
end;

function TXamlViewModel.add_PropertyChanged(handler: Data_PropertyChangedEventHandler): EventRegistrationToken;
begin
  Inc(FNextToken);
  FHandlers.Add(FNextToken, handler);
  Result.Value := FNextToken;
end;

procedure TXamlViewModel.remove_PropertyChanged(token: EventRegistrationToken);
begin
  FHandlers.Remove(token.Value);
end;

{ TXamlCustomProperty }

constructor TXamlCustomProperty.Create(const AName: string; AProp: TRttiProperty; AIsError: Boolean);
begin
  inherited Create;
  FName := AName;
  FProp := AProp;
  FIsError := AIsError;
end;

function TXamlCustomProperty.get_Type: Interop_TypeName;
begin
  var Name := 'Object';
  var Kind := Interop_TypeKind.Metadata;
  if FIsError then
    Exit(TypeNameOf('String', Interop_TypeKind.Primitive));
  if FProp <> nil then
    case FProp.PropertyType.TypeKind of
      tkUString, tkString, tkLString, tkWString:
        begin
          Name := 'String';
          Kind := Interop_TypeKind.Primitive;
        end;
      tkInteger:
        begin
          Name := 'Int32';
          Kind := Interop_TypeKind.Primitive;
        end;
      tkInt64:
        begin
          Name := 'Int64';
          Kind := Interop_TypeKind.Primitive;
        end;
      tkFloat:
        begin
          Name := 'Double';
          Kind := Interop_TypeKind.Primitive;
        end;
      tkEnumeration:
        if FProp.PropertyType.Handle = TypeInfo(Boolean) then
        begin
          Name := 'Boolean';
          Kind := Interop_TypeKind.Primitive;
        end;
    end;
  Result := TypeNameOf(Name, Kind);
end;

function TXamlCustomProperty.get_Name: HSTRING;
begin
  Result := WUINewHString(FName);
end;

function TXamlCustomProperty.GetValue(target: IInspectable): IInspectable;
begin
  Result := nil;
  var Obj := XamlObjectOf(target);
  if not (Obj is TXamlViewModel) then
    Exit;
  var Model := TXamlViewModel(Obj);
  // NomError : première erreur, rien (null) si la propriété est valide
  if FIsError then
  begin
    var Errors := Model.ErrorsOf(FProp.Name);
    if Length(Errors) > 0 then
      Result := WUIBoxString(Errors[0]);
    Exit;
  end;
  if FProp <> nil then
  begin
    var V := FProp.GetValue(Model);
    Result := XamlBox(V);
    // objet Delphi (TXamlList, modèle enfant) : le modèle le garde vivant tant qu'il est
    // sa valeur, même créé sans référence comptée (FListe := TXamlList.Create) et
    // relâché par WinUI
    if V.Kind = tkClass then
      if Result <> nil then
        Model.FKeep.AddOrSetValue(FProp.Name, Result)
      else
        Model.FKeep.Remove(FProp.Name);
    Exit;
  end;
  // commande : créée une fois par modèle et par méthode
  if not Model.FCommands.TryGetValue(FName, Result) then
  begin
    var T := GRtti.GetType(Model.ClassType);
    var Can := T.GetMethod('Peut' + FName);
    if Can = nil then
      Can := T.GetMethod('Can' + FName);
    if (Can <> nil) and ((Can.ReturnType = nil) or (Can.ReturnType.Handle <> TypeInfo(Boolean)) or
      (Length(Can.GetParameters) > 0)) then
      Can := nil;
    Result := TXamlCommand.Create(Model, T.GetMethod(FName), Can);
    Model.FCommands.Add(FName, Result);
  end;
end;

procedure TXamlCustomProperty.SetValue(target: IInspectable; value: IInspectable);
begin
  var Obj := XamlObjectOf(target);
  if (FProp = nil) or FIsError or not FProp.IsWritable or not (Obj is TXamlViewModel) then
    Exit;
  FProp.SetValue(Obj, XamlUnbox(value, FProp.PropertyType.Handle));
  // saisie : validée même si le setter n'utilise pas SetField
  TXamlViewModel(Obj).Validate(FProp.Name);
end;

function TXamlCustomProperty.GetIndexedValue(target: IInspectable; index: IInspectable): IInspectable;
begin
  Result := nil;
end;

procedure TXamlCustomProperty.SetIndexedValue(target: IInspectable; value: IInspectable; index: IInspectable);
begin
end;

function TXamlCustomProperty.get_CanWrite: Boolean;
begin
  Result := (FProp <> nil) and not FIsError and FProp.IsWritable;
end;

function TXamlCustomProperty.get_CanRead: Boolean;
begin
  Result := True;
end;

{ TXamlCommand }

constructor TXamlCommand.Create(AModel: TXamlViewModel; AMethod, ACanMethod: TRttiMethod);
begin
  inherited Create;
  FModel := AModel;
  FMethod := AMethod;
  FCanMethod := ACanMethod;
  FHandlers := TDictionary<Int64, EventHandler_1__IInspectable>.Create;
  FAlive := WUINewAlive;
end;

destructor TXamlCommand.Destroy;
begin
  if FAlive <> nil then
    FAlive.Kill;
  FHandlers.Free;
  inherited;
end;

procedure TXamlCommand.RaiseCanExecuteChanged;
begin
  if FCanMethod = nil then
    Exit;
  if QueueToMainThread(FAlive,
    procedure
    begin
      RaiseCanExecuteChanged;
    end) then
    Exit;
  for var H in FHandlers.Values.ToArray do
    try
      H.Invoke(Self as IInspectable, nil);
    except
      on E: Exception do
        LogSwallowed('CanExecuteChanged', E);
    end;
end;

function TXamlCommand.add_CanExecuteChanged(handler: EventHandler_1__IInspectable): EventRegistrationToken;
begin
  Inc(FNextToken);
  FHandlers.Add(FNextToken, handler);
  Result.Value := FNextToken;
end;

procedure TXamlCommand.remove_CanExecuteChanged(token: EventRegistrationToken);
begin
  FHandlers.Remove(token.Value);
end;

function TXamlCommand.CanExecute(parameter: IInspectable): Boolean;
begin
  if FModel = nil then
    Exit(False);
  // une exception ne doit pas remonter dans WinUI : affichée, commande désactivée
  try
    Result := (FCanMethod = nil) or FCanMethod.Invoke(FModel, []).AsBoolean;
  except
    on E: Exception do
    begin
      WUIShowException(E);
      Result := False;
    end;
  end;
end;

procedure TXamlCommand.Execute(parameter: IInspectable);
begin
  if FModel = nil then
    Exit;
  try
    if Length(FMethod.GetParameters) = 1 then
      // paramètre converti vers son type (QueryInterface pour une interface WinUI)
      FMethod.Invoke(FModel, [XamlUnbox(parameter, FMethod.GetParameters[0].ParamType.Handle)])
    else
      FMethod.Invoke(FModel, []);
  except
    on E: Exception do
      WUIShowException(E);
  end;
end;

function TXamlCommand.GetObject: TObject;
begin
  Result := Self;
end;

{ TXamlVectorChangedArgs }

constructor TXamlVectorChangedArgs.Create(AChange: CollectionChange; AIndex: Cardinal);
begin
  inherited Create;
  FChange := AChange;
  FIndex := AIndex;
end;

function TXamlVectorChangedArgs.get_CollectionChange: CollectionChange;
begin
  Result := FChange;
end;

function TXamlVectorChangedArgs.get_Index: Cardinal;
begin
  Result := FIndex;
end;

{ TXamlList }

constructor TXamlList.Create;
begin
  inherited Create;
  FItems := TList<IInspectable>.Create;
  FHandlers := TDictionary<Int64, VectorChangedEventHandler_1__IInspectable>.Create;
  FAlive := WUINewAlive;
end;

destructor TXamlList.Destroy;
begin
  if FAlive <> nil then
    FAlive.Kill;
  FHandlers.Free;
  FItems.Free;
  inherited;
end;

function TXamlList.GetObject: TObject;
begin
  Result := Self;
end;

procedure TXamlList.Notify(AChange: CollectionChange; AIndex: Integer);
begin
  if FHandlers.Count = 0 then
    Exit;
  // liste modifiée hors du fil de l'interface (TTask…) : notification sur le fil principal
  if QueueToMainThread(FAlive,
    procedure
    begin
      Notify(AChange, AIndex);
    end) then
    Exit;
  var Args: IVectorChangedEventArgs := TXamlVectorChangedArgs.Create(AChange, AIndex);
  for var H in FHandlers.Values.ToArray do
    try
      H.Invoke(Self, Args);
    except
      on E: Exception do
        LogSwallowed('VectorChanged', E);
    end;
end;

function TXamlList.GetCount: Integer;
begin
  Result := FItems.Count;
end;

function TXamlList.GetItem(AIndex: Integer): IInspectable;
begin
  Result := FItems[AIndex];
end;

function TXamlList.Add(AItem: TXamlViewModel): Integer;
begin
  Result := Add(AItem as IInspectable);
end;

function TXamlList.Add(const AText: string): Integer;
begin
  Result := Add(WUIBoxString(AText));
end;

function TXamlList.Add(const AItem: IInspectable): Integer;
begin
  Result := FItems.Add(AItem);
  Notify(CollectionChange.ItemInserted, Result);
end;

procedure TXamlList.Delete(AIndex: Integer);
begin
  FItems.Delete(AIndex);
  Notify(CollectionChange.ItemRemoved, AIndex);
end;

function TXamlList.IndexOfObject(AItem: TXamlViewModel): Integer;
begin
  for var I := 0 to FItems.Count - 1 do
    if XamlObjectOf(FItems[I]) = AItem then
      Exit(I);
  Result := -1;
end;

procedure TXamlList.SetItems(const AItems: TArray<IInspectable>);
begin
  FItems.Clear;
  FItems.AddRange(AItems);
  Notify(CollectionChange.Reset, 0);
end;

procedure TXamlList.Remove(AItem: TXamlViewModel);
begin
  var I := IndexOfObject(AItem);
  if I >= 0 then
    Delete(I);
end;

function TXamlList.GetAt(index: Cardinal): IInspectable;
begin
  Result := FItems[index];
end;

function TXamlList.get_Size: Cardinal;
begin
  Result := FItems.Count;
end;

function TXamlList.GetView: Winapi.CommonTypes.IVectorView_1__IInspectable;
begin
  Result := Self;
end;

function TXamlList.IndexOf(value: IInspectable; out index: Cardinal): Boolean;
begin
  // même objet Delphi, ou même référence
  var Obj := XamlObjectOf(value);
  for var I := 0 to FItems.Count - 1 do
    if (FItems[I] = value) or (Obj <> nil) and (XamlObjectOf(FItems[I]) = Obj) then
    begin
      index := I;
      Exit(True);
    end;
  index := 0;
  Result := False;
end;

procedure TXamlList.SetAt(index: Cardinal; value: IInspectable);
begin
  FItems[index] := value;
  Notify(CollectionChange.ItemChanged, index);
end;

procedure TXamlList.InsertAt(index: Cardinal; value: IInspectable);
begin
  FItems.Insert(index, value);
  Notify(CollectionChange.ItemInserted, index);
end;

procedure TXamlList.RemoveAt(index: Cardinal);
begin
  Delete(index);
end;

procedure TXamlList.Append(value: IInspectable);
begin
  Add(value);
end;

procedure TXamlList.RemoveAtEnd;
begin
  Delete(FItems.Count - 1);
end;

procedure TXamlList.Clear;
begin
  FItems.Clear;
  Notify(CollectionChange.Reset, 0);
end;

function TXamlList.GetMany(startIndex, itemsSize: Cardinal; items: PIInspectable): Cardinal;
var
  P: PIInspectable;
begin
  Result := 0;
  P := items;
  while (Result < itemsSize) and (Integer(startIndex + Result) < FItems.Count) do
  begin
    Pointer(P^) := nil;
    P^ := FItems[startIndex + Result];
    Inc(P);
    Inc(Result);
  end;
end;

procedure TXamlList.ReplaceAll(itemsSize: Cardinal; items: PIInspectable);
var
  P: PIInspectable;
begin
  FItems.Clear;
  P := items;
  for var I := 1 to itemsSize do
  begin
    FItems.Add(P^);
    Inc(P);
  end;
  Notify(CollectionChange.Reset, 0);
end;

function TXamlList.First: Winapi.Foundation.Collections.IIterator_1__IInspectable;
begin
  Result := TXamlListIterator.Create(Self);
end;

function TXamlList.add_VectorChanged(vhnd: VectorChangedEventHandler_1__IInspectable): EventRegistrationToken;
begin
  Inc(FNextToken);
  FHandlers.Add(FNextToken, vhnd);
  Result.Value := FNextToken;
end;

procedure TXamlList.remove_VectorChanged(token: EventRegistrationToken);
begin
  FHandlers.Remove(token.Value);
end;

{ TXamlListIterator }

constructor TXamlListIterator.Create(AList: TXamlList);
begin
  inherited Create;
  FList := AList;
  FKeep := AList as IInterface;
end;

function TXamlListIterator.get_Current: IInspectable;
begin
  Result := FList.FItems[FIndex];
end;

function TXamlListIterator.get_HasCurrent: Boolean;
begin
  Result := FIndex < FList.FItems.Count;
end;

function TXamlListIterator.MoveNext: Boolean;
begin
  if FIndex < FList.FItems.Count then
    Inc(FIndex);
  Result := FIndex < FList.FItems.Count;
end;

function TXamlListIterator.GetMany(itemsSize: Cardinal; items: PIInspectable): Cardinal;
var
  P: PIInspectable;
begin
  Result := 0;
  P := items;
  while (Result < itemsSize) and (FIndex < FList.FItems.Count) do
  begin
    Pointer(P^) := nil;
    P^ := FList.FItems[FIndex];
    Inc(FIndex);
    Inc(P);
    Inc(Result);
  end;
end;

{ Convertisseurs }

function XamlValueOf(const AValue: IInspectable): TValue;
var
  PV: IPropertyValue;
begin
  if AValue = nil then
    Exit(TValue.Empty);
  var Obj := XamlObjectOf(AValue);
  if Obj <> nil then
    Exit(TValue.From<TObject>(Obj));
  if Supports(AValue, IPropertyValue, PV) then
    case PV.&Type of
      PropertyType.String:
        Exit(TValue.From<string>(WUITakeHString(PV.GetString)));   // HSTRING renvoyé : libéré
      PropertyType.Boolean:
        Exit(TValue.From<Boolean>(PV.GetBoolean));
      PropertyType.Int32:
        Exit(TValue.From<Integer>(PV.GetInt32));
      PropertyType.Int64:
        Exit(TValue.From<Int64>(PV.GetInt64));
      PropertyType.UInt32:
        Exit(TValue.From<Int64>(PV.GetUInt32));
      PropertyType.Double:
        Exit(TValue.From<Double>(PV.GetDouble));
      PropertyType.Single:
        Exit(TValue.From<Double>(PV.GetSingle));
      PropertyType.DateTime:
        Exit(TValue.From<TDateTime>(WUIWinRTToDate(PV.GetDateTime)));
    end;
  Result := TValue.From<IInspectable>(AValue);
end;

// Valeur vue comme un booléen : booléen, texte « True », nombre non nul, objet non nil
function AsBool(const AValue: TValue): Boolean;
begin
  if AValue.IsEmpty then
    Exit(False);
  case AValue.Kind of
    tkEnumeration:
      Result := AValue.AsOrdinal <> 0;
    tkUString, tkString, tkLString, tkWString:
      Result := SameText(AValue.AsString.Trim, 'True');
    tkInteger, tkInt64:
      Result := AValue.AsInt64 <> 0;
    tkFloat:
      Result := AValue.AsExtended <> 0;
    tkClass:
      Result := AValue.AsObject <> nil;
    tkInterface:
      Result := AValue.AsInterface <> nil;
  else
    Result := True;
  end;
end;

// Valeur absente : vide, nil, texte vide, zéro, liste vide
function IsNothing(const AValue: TValue): Boolean;
begin
  if AValue.IsEmpty then
    Exit(True);
  case AValue.Kind of
    tkUString, tkString, tkLString, tkWString:
      Result := AValue.AsString.Trim = '';
    tkInteger, tkInt64:
      Result := AValue.AsInt64 = 0;
    tkFloat:
      Result := AValue.AsExtended = 0;
    tkClass:
      Result := (AValue.AsObject = nil) or (AValue.AsObject is TXamlList) and (TXamlList(AValue.AsObject).Count = 0);
    tkInterface:
      Result := AValue.AsInterface = nil;
  else
    Result := False;
  end;
end;

function IsInvert(const AParameter: string): Boolean;
begin
  Result := SameText(AParameter.Trim, 'Invert') or SameText(AParameter.Trim, 'Inverse');
end;

function VisibilityOf(AVisible: Boolean): TValue;
begin
  // texte : WinUI le convertit vers l'énumération Visibility de la cible
  if AVisible then
    Result := TValue.From<string>('Visible')
  else
    Result := TValue.From<string>('Collapsed');
end;

constructor TXamlConverter.Create;
begin
  inherited Create;
end;

function TXamlConverter.GetObject: TObject;
begin
  Result := Self;
end;

function TXamlConverter.ConvertBack(const AValue: TValue; const AParameter: string): TValue;
begin
  Result := AValue;
end;

function ParameterText(const AParameter: IInspectable): string;
begin
  var V := XamlValueOf(AParameter);
  if V.IsEmpty then
    Result := ''
  else
    Result := V.ToString;
end;

function TXamlConverter.ConvertABI(value: IInspectable; targetType: Interop_TypeName; parameter: IInspectable;
  language: HSTRING): IInspectable;
begin
  Result := XamlBox(Convert(XamlValueOf(value), ParameterText(parameter)));
end;

function TXamlConverter.ConvertBackABI(value: IInspectable; targetType: Interop_TypeName; parameter: IInspectable;
  language: HSTRING): IInspectable;
begin
  Result := XamlBox(ConvertBack(XamlValueOf(value), ParameterText(parameter)));
end;

function TXamlNotConverter.Convert(const AValue: TValue; const AParameter: string): TValue;
begin
  Result := TValue.From<Boolean>(not AsBool(AValue));
end;

function TXamlNotConverter.ConvertBack(const AValue: TValue; const AParameter: string): TValue;
begin
  Result := TValue.From<Boolean>(not AsBool(AValue));
end;

function TXamlBoolToVisibilityConverter.Convert(const AValue: TValue; const AParameter: string): TValue;
begin
  Result := VisibilityOf(AsBool(AValue) xor IsInvert(AParameter));
end;

function TXamlNullToVisibilityConverter.Convert(const AValue: TValue; const AParameter: string): TValue;
begin
  Result := VisibilityOf(not IsNothing(AValue) xor IsInvert(AParameter));
end;

function TXamlFormatConverter.Convert(const AValue: TValue; const AParameter: string): TValue;
begin
  if AValue.IsEmpty then
    Exit(TValue.From<string>(''));
  if AParameter = '' then
    Exit(TValue.From<string>(AValue.ToString));
  // date : FormatDateTime, sauf format avec %
  if (AValue.TypeInfo = TypeInfo(TDateTime)) and not AParameter.Contains('%') then
    Exit(TValue.From<string>(FormatDateTime(AParameter, AValue.AsType<TDateTime>)));
  // réel : vtExtended pointe un Extended. En Win32 (10 octets), AsVarRec d'un Double ou
  // d'un Single pointerait sur moins d'octets : valeur lue fausse, Format échoue
  var Ext: Extended;
  var Args: TArray<TVarRec>;
  if AValue.Kind = tkFloat then
  begin
    Ext := AValue.AsExtended;
    SetLength(Args, 1);
    Args[0].VType := vtExtended;
    Args[0].VExtended := @Ext;
  end
  else
    Args := [AValue.AsVarRec];
  try
    Result := TValue.From<string>(Format(AParameter, Args));
  except
    on EConvertError do
      try
        // entier mis en forme comme un réel (%.2f), ou l'inverse
        if AValue.Kind in [tkInteger, tkInt64] then
          Result := TValue.From<string>(Format(AParameter, [AValue.AsInt64 * 1.0]))
        else if AValue.Kind = tkFloat then
          Result := TValue.From<string>(Format(AParameter, [Round(AValue.AsExtended)]))
        else
          Result := TValue.From<string>(Format(AParameter, [AValue.ToString]));
      except
        on EConvertError do
          Result := TValue.From<string>(AValue.ToString);
      end;
  end;
end;

function ActivateConverter(AClass: TClass): IInspectable;
begin
  Result := TXamlConverterClass(AClass).Create;
end;

procedure XamlRegisterConverter(AClass: TXamlConverterClass; const AFullName: string);
begin
  if AFullName <> '' then
  begin
    XamlRegisterType(AFullName, AClass, ActivateConverter);
    Exit;
  end;
  XamlRegisterType(AClass.UnitName + '.' + AClass.ClassName, AClass, ActivateConverter);
  if AClass.ClassName.StartsWith('T') then
    XamlRegisterType(AClass.UnitName + '.' + AClass.ClassName.Substring(1), AClass, ActivateConverter);
end;

initialization
  XamlRegisterConverter(TXamlNotConverter, 'WinUI.Xaml.Not');
  XamlRegisterConverter(TXamlBoolToVisibilityConverter, 'WinUI.Xaml.BoolToVisibility');
  XamlRegisterConverter(TXamlNullToVisibilityConverter, 'WinUI.Xaml.NullToVisibility');
  XamlRegisterConverter(TXamlFormatConverter, 'WinUI.Xaml.Format');

end.
