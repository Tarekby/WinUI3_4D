{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Types;

// Types XAML écrits en Delphi (pages, convertisseurs…) : WinUI les demande par leur
// nom complet au fournisseur de métadonnées de l'Application (<local:Nom> avec
// xmlns:local="using:Unite" donne « Unite.Nom »), puis appelle ActivateInstance.
//
// WinUI garde ces objets IXamlType en cache et ne les relâche qu'au déchargement de
// Microsoft.UI.Xaml.dll, après la finalisation du gestionnaire de mémoire Delphi :
// objets COM « statiques » (bloc du tas du processus, vtable constante, AddRef/Release
// sans effet), jamais libérés, sans objet Delphi.

interface

uses
  System.SysUtils, System.TypInfo, System.Rtti, Winapi.WinRT;

type
  /// Crée une instance du type (AClass : la classe enregistrée, nil pour le repli)
  TXamlActivator = function(AClass: TClass): IInspectable;

/// Rend le type AFullName constructible depuis le XAML : AActivator(AClass) crée l'instance
procedure XamlRegisterType(const AFullName: string; AClass: TClass; AActivator: TXamlActivator);
/// Type rendu pour tout nom inconnu d'un espace using: (ni Microsoft.*, ni Windows.*) :
/// l'aperçu y remplace les types de l'application qu'il ne connaît pas (nil : aucun)
procedure XamlSetFallbackType(AActivator: TXamlActivator);
/// Supprime les enregistrements (fin de l'application ; les objets restent pour WinUI)
procedure XamlClearTypes;

/// Valeur de type interface ATypeInfo à partir d'un objet WinRT : QueryInterface vers
/// son GUID (un pointeur IInspectable n'a pas la vtable de IButton…) ; nil si l'objet
/// ne la prend pas en charge
function XamlAsInterface(const AValue: IInterface; ATypeInfo: PTypeInfo): TValue;

/// Texte d'un HSTRING reçu (valeur renvoyée par WinRT), libéré ensuite. Alias de
/// WUITakeHString (WinUI.Interop), gardé pour compatibilité
function XamlTakeHString(H: HSTRING): string;

implementation

uses
  Winapi.Windows, System.Generics.Collections, System.Win.WinRT, Winapi.CommonTypes, Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml, WinUI.Interop;

type
  PXamlTypeObj = ^TXamlTypeObj;
  TXamlTypeObj = record
    VTable: Pointer;
    Cls: TClass;
    Activator: TXamlActivator;
    FullName: PChar;      // copie dans le tas du processus
  end;

const
  IID_IInspectableABI: TGUID = '{AF86E2E0-B12D-4C6A-9C5A-D7AA65101E90}';

function XtQueryInterface(This: PXamlTypeObj; const IID: TGUID; out Obj: Pointer): HResult; stdcall;
begin
  if IsEqualGUID(IID, IUnknown) or IsEqualGUID(IID, IID_IInspectableABI) or
    IsEqualGUID(IID, Markup_IXamlType) or IsEqualGUID(IID, IWUIAgileObject) then
  begin
    Obj := This;
    Result := S_OK;
  end
  else
  begin
    Obj := nil;
    Result := E_NOINTERFACE;
  end;
end;

function XtAddRef(This: PXamlTypeObj): Integer; stdcall;
begin
  Result := 1;
end;

function XtRelease(This: PXamlTypeObj): Integer; stdcall;
begin
  Result := 1;
end;

function XtGetIids(This: PXamlTypeObj; Count: PCardinal; Iids: PPointer): HResult; stdcall;
begin
  Count^ := 0;
  Iids^ := nil;
  Result := S_OK;
end;

function XtGetRuntimeClassName(This: PXamlTypeObj; Name: PHSTRING): HResult; stdcall;
begin
  Name^ := 0;
  Result := E_NOTIMPL;
end;

function XtGetTrustLevel(This: PXamlTypeObj; Level: PInteger): HResult; stdcall;
begin
  Level^ := 0;   // BaseTrust
  Result := S_OK;
end;

function XtNil(This: PXamlTypeObj; Obj: PPointer): HResult; stdcall;
begin
  Obj^ := nil;
  Result := S_OK;
end;

function XtFalse(This: PXamlTypeObj; Value: PBoolean): HResult; stdcall;
begin
  Value^ := False;
  Result := S_OK;
end;

function XtTrue(This: PXamlTypeObj; Value: PBoolean): HResult; stdcall;
begin
  Value^ := True;
  Result := S_OK;
end;

function XtFullName(This: PXamlTypeObj; Name: PHSTRING): HResult; stdcall;
begin
  Result := WindowsCreateString(This.FullName, StrLen(This.FullName), Name^);
end;

function XtUnderlyingType(This: PXamlTypeObj; TypeName: PInterop_TypeName): HResult; stdcall;
begin
  TypeName.Kind := Interop_TypeKind.Custom;
  Result := WindowsCreateString(This.FullName, StrLen(This.FullName), TypeName.Name);
end;

function XtActivateInstance(This: PXamlTypeObj; Obj: PPointer): HResult; stdcall;
var
  Insp: IInspectable;
begin
  Obj^ := nil;
  try
    Insp := This.Activator(This.Cls);
    Obj^ := Pointer(Insp);
    Pointer(Insp) := nil;           // la référence passe à l'appelant
    Result := S_OK;
  except
    on E: Exception do
    begin
      WUIShowException(E);
      Result := E_FAIL;
    end;
  end;
end;

function XtCreateFromString(This: PXamlTypeObj; Value: HSTRING; Obj: PPointer): HResult; stdcall;
begin
  Obj^ := nil;
  Result := E_NOTIMPL;
end;

function XtGetMember(This: PXamlTypeObj; Name: HSTRING; Obj: PPointer): HResult; stdcall;
begin
  Obj^ := nil;
  Result := S_OK;
end;

function XtAddToVector(This: PXamlTypeObj; Instance, Value: Pointer): HResult; stdcall;
begin
  Result := E_NOTIMPL;
end;

function XtAddToMap(This: PXamlTypeObj; Instance, Key, Value: Pointer): HResult; stdcall;
begin
  Result := E_NOTIMPL;
end;

function XtRunInitializer(This: PXamlTypeObj): HResult; stdcall;
begin
  Result := S_OK;
end;

const
  // ordre de la vtable : IUnknown, IInspectable, puis Microsoft.UI.Xaml.Markup.IXamlType
  XamlTypeVTable: array[0..24] of Pointer = (
    @XtQueryInterface, @XtAddRef, @XtRelease,
    @XtGetIids, @XtGetRuntimeClassName, @XtGetTrustLevel,
    @XtNil,             // BaseType
    @XtNil,             // ContentProperty
    @XtFullName,
    @XtFalse,           // IsArray
    @XtFalse,           // IsCollection
    @XtTrue,            // IsConstructible
    @XtFalse,           // IsDictionary
    @XtFalse,           // IsMarkupExtension
    @XtFalse,           // IsBindable
    @XtNil,             // ItemType
    @XtNil,             // KeyType
    @XtNil,             // BoxedType
    @XtUnderlyingType,
    @XtActivateInstance,
    @XtCreateFromString,
    @XtGetMember,
    @XtAddToVector,
    @XtAddToMap,
    @XtRunInitializer);

type
  TXamlTypeEntry = record
    Cls: TClass;
    Activator: TXamlActivator;
  end;

var
  GTypes: TDictionary<string, TXamlTypeEntry>;     // enregistrements, par nom complet
  GTypeObjs: TDictionary<string, PXamlTypeObj>;    // objets déjà donnés à WinUI
  GFallback: TXamlActivator;

function NewTypeObj(const AFullName: string; AClass: TClass; AActivator: TXamlActivator): PXamlTypeObj;
begin
  Result := HeapAlloc(GetProcessHeap, HEAP_ZERO_MEMORY, SizeOf(TXamlTypeObj));
  Result.VTable := @XamlTypeVTable;
  Result.Cls := AClass;
  Result.Activator := AActivator;
  Result.FullName := HeapAlloc(GetProcessHeap, HEAP_ZERO_MEMORY, (Length(AFullName) + 1) * SizeOf(Char));
  Move(PChar(AFullName)^, Result.FullName^, Length(AFullName) * SizeOf(Char));
end;

function IsAppTypeName(const AName: string): Boolean;
begin
  Result := AName.Contains('.') and not AName.StartsWith('Microsoft.') and not AName.StartsWith('Windows.') and
    not AName.StartsWith('System.');
end;

function ResolveType(const AFullName: string): IInspectable;
var
  Entry: TXamlTypeEntry;
  Obj: PXamlTypeObj;
begin
  Result := nil;
  if GTypeObjs = nil then
    GTypeObjs := TDictionary<string, PXamlTypeObj>.Create;
  if GTypeObjs.TryGetValue(AFullName, Obj) then
  begin
    // enregistré depuis (ou de nouveau) : l'objet déjà donné à WinUI suit
    if (GTypes <> nil) and GTypes.TryGetValue(AFullName, Entry) then
    begin
      Obj.Cls := Entry.Cls;
      Obj.Activator := Entry.Activator;
    end;
  end
  else
  begin
    if (GTypes <> nil) and GTypes.TryGetValue(AFullName, Entry) then
      Obj := NewTypeObj(AFullName, Entry.Cls, Entry.Activator)
    else if Assigned(GFallback) and IsAppTypeName(AFullName) then
      Obj := NewTypeObj(AFullName, nil, GFallback)
    else
      Exit;
    GTypeObjs.Add(AFullName, Obj);
  end;
  // pointeur IXamlType lui-même : l'appelant s'en sert comme tel
  Pointer(Result) := Obj;
end;

procedure InstallResolver;
begin
  WUICustomTypeResolver := ResolveType;
end;

procedure XamlRegisterType(const AFullName: string; AClass: TClass; AActivator: TXamlActivator);
var
  Entry: TXamlTypeEntry;
begin
  if GTypes = nil then
    GTypes := TDictionary<string, TXamlTypeEntry>.Create;
  Entry.Cls := AClass;
  Entry.Activator := AActivator;
  GTypes.AddOrSetValue(AFullName, Entry);
  // objet déjà donné à WinUI (qui le garde en cache) : il suit le nouvel enregistrement
  var Obj: PXamlTypeObj;
  if (GTypeObjs <> nil) and GTypeObjs.TryGetValue(AFullName, Obj) then
  begin
    Obj.Cls := AClass;
    Obj.Activator := AActivator;
  end;
  InstallResolver;
end;

function XamlAsInterface(const AValue: IInterface; ATypeInfo: PTypeInfo): TValue;
var
  Intf: IInterface;
begin
  Intf := nil;
  var Guid := GetTypeData(ATypeInfo).GUID;
  if AValue <> nil then
    if IsEqualGUID(Guid, TGUID.Empty) then
      Intf := AValue
    else if Failed(AValue.QueryInterface(Guid, Intf)) then
      Intf := nil;
  TValue.Make(@Intf, ATypeInfo, Result);
end;

function XamlTakeHString(H: HSTRING): string;
begin
  Result := WUITakeHString(H);
end;

procedure XamlSetFallbackType(AActivator: TXamlActivator);
begin
  GFallback := AActivator;
  InstallResolver;
end;

procedure XamlClearTypes;
begin
  WUICustomTypeResolver := nil;
  FreeAndNil(GTypes);
  FreeAndNil(GTypeObjs);    // les objets eux-mêmes restent (cache de WinUI)
end;

initialization

finalization
  XamlClearTypes;

end.
