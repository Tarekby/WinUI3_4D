{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Sélecteurs de fichiers et de dossiers               }
{                                                       }
{*******************************************************}

unit WinUI.Pickers;

// Microsoft.Windows.Storage.Pickers (Windows App SDK 1.8+) : FileOpenPicker,
// FileSavePicker, FolderPicker. Contrairement aux anciens Windows.Storage.Pickers,
// ils reçoivent directement la fenêtre propriétaire (WindowId), fonctionnent dans
// une application non packagée ou lancée en administrateur, et renvoient un
// chemin. Les méthodes Pick… attendent la réponse (comme TOpenDialog.Execute) en
// laissant tourner la boucle de messages.
//
// Interfaces absentes des en-têtes Delphi : IID relevés dans
// Microsoft.Windows.Storage.Pickers.winmd ; seul le début des vtables utile est
// déclaré.

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  Winapi.WinRT,
  WinUI.Controls;

type
  /// Dossier de départ proposé (PickerLocationId)
  TWUIPickerLocationId = (plDocumentsLibrary, plComputerFolder, plDesktop, plDownloads,
    plMusicLibrary, plPicturesLibrary, plVideosLibrary, plObjects3D, plUnspecified);
  /// Affichage des fichiers (PickerViewMode)
  TWUIPickerViewMode = (pvmList, pvmThumbnail);

  /// Base commune : fenêtre propriétaire, dossier de départ, texte du bouton
  TWUICustomPicker = class(TComponent)
  private
    FSuggestedStartLocation: TWUIPickerLocationId;
    FCommitButtonText: string;
  protected
    /// Fenêtre propriétaire : la fiche WinUI active, sinon la fenêtre active
    function OwnerWindowId(AOwnerWnd: HWND): UInt64;
    procedure ApplyCommon(const APicker: IInspectable); virtual; abstract;
  public
    constructor Create(AOwner: TComponent); override;
  published
    /// Texte du bouton de validation (vide : celui de Windows)
    property CommitButtonText: string read FCommitButtonText write FCommitButtonText;
    property SuggestedStartLocation: TWUIPickerLocationId read FSuggestedStartLocation
      write FSuggestedStartLocation default plUnspecified;
  end;

  /// Ouvrir un ou plusieurs fichiers (FileOpenPicker)
  TWUIFileOpenPicker = class(TWUICustomPicker)
  private
    FFileTypeFilter: TStrings;
    FViewMode: TWUIPickerViewMode;
    FPath: string;
    FPaths: TStrings;
    procedure SetFileTypeFilter(const Value: TStrings);
    function NewPicker(AOwnerWnd: HWND): IInspectable;
  protected
    procedure ApplyCommon(const APicker: IInspectable); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Un fichier : True et Path si l'utilisateur a validé
    function PickSingleFile(AOwnerWnd: HWND = 0): Boolean;
    /// Plusieurs fichiers : True et Paths si l'utilisateur a validé
    function PickMultipleFiles(AOwnerWnd: HWND = 0): Boolean;
    /// Chemin choisi (PickSingleFile, ou le premier de PickMultipleFiles)
    property Path: string read FPath;
    property Paths: TStrings read FPaths;
  published
    /// Extensions acceptées, une par ligne (.txt, .png…) ; vide ou * : toutes
    property FileTypeFilter: TStrings read FFileTypeFilter write SetFileTypeFilter;
    property ViewMode: TWUIPickerViewMode read FViewMode write FViewMode default pvmList;
  end;

  /// Enregistrer un fichier (FileSavePicker)
  TWUIFileSavePicker = class(TWUICustomPicker)
  private
    FFileTypeChoices: TStrings;
    FDefaultFileExtension: string;
    FSuggestedFileName: string;
    FSuggestedFolder: string;
    FPath: string;
    procedure SetFileTypeChoices(const Value: TStrings);
  protected
    procedure ApplyCommon(const APicker: IInspectable); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// True et Path si l'utilisateur a validé
    function PickSaveFile(AOwnerWnd: HWND = 0): Boolean;
    property Path: string read FPath;
  published
    /// Extension proposée par défaut (.txt)
    property DefaultFileExtension: string read FDefaultFileExtension write FDefaultFileExtension;
    /// Types proposés, un par ligne : Nom=.ext1;.ext2 (ex. Texte=.txt)
    property FileTypeChoices: TStrings read FFileTypeChoices write SetFileTypeChoices;
    property SuggestedFileName: string read FSuggestedFileName write FSuggestedFileName;
    /// Dossier proposé (chemin) ; prioritaire sur SuggestedStartLocation
    property SuggestedFolder: string read FSuggestedFolder write FSuggestedFolder;
  end;

  /// Choisir un dossier (FolderPicker)
  TWUIFolderPicker = class(TWUICustomPicker)
  private
    FViewMode: TWUIPickerViewMode;
    FPath: string;
  protected
    procedure ApplyCommon(const APicker: IInspectable); override;
  public
    /// True et Path si l'utilisateur a validé
    function PickSingleFolder(AOwnerWnd: HWND = 0): Boolean;
    property Path: string read FPath;
  published
    property ViewMode: TWUIPickerViewMode read FViewMode write FViewMode default pvmList;
  end;

implementation

uses
  System.Win.WinRT,
  System.Win.ComObj,
  Vcl.Forms,
  Winapi.CommonTypes,
  Winapi.Foundation,
  Winapi.Foundation.Collections,
  WinUI.Forms,
  WinUI.Interop;

const
  LocationValues: array[TWUIPickerLocationId] of Integer = (0, 1, 2, 3, 5, 6, 7, 8, 9);

type
  // Résultats : PickFileResult et PickFolderResult (deux interfaces distinctes)
  IWUIPickResult = interface(IInspectable)
  ['{E6F2E3D6-7BB0-5D81-9E7D-6FD35A1F25AB}']
    function get_Path: HSTRING; safecall;
  end;

  IWUIPickFolderResult = interface(IInspectable)
  ['{6F7FD316-FE29-59D1-9343-C49CF5CDE680}']
    function get_Path: HSTRING; safecall;
  end;

  // IAsyncOperation<T> : vtable commune, le type de résultat n'est vu que comme
  // IInspectable (l'interface n'est jamais demandée par QueryInterface)
  IWUIAsyncOperation = interface(IInspectable)
  ['{1C8D3B2E-6F44-4E2C-9A55-0B6D2B5E7C11}']
    procedure put_Completed(handler: IUnknown); safecall;
    function get_Completed: IUnknown; safecall;
    function GetResults: IInspectable; safecall;
  end;

  // IVectorView<PickFileResult>
  IWUIObjectVectorView = interface(IInspectable)
  ['{6B1D0F6E-3B1A-4E7B-8E2C-5D7A9C3E1F20}']
    function GetAt(index: Cardinal): IInspectable; safecall;
    function get_Size: Cardinal; safecall;
  end;

  IWUIFileOpenPicker = interface(IInspectable)
  ['{9D00F175-C783-51BD-8C93-FB63695D3ABC}']
    function get_ViewMode: Integer; safecall;
    procedure put_ViewMode(value: Integer); safecall;
    function get_SuggestedStartLocation: Integer; safecall;
    procedure put_SuggestedStartLocation(value: Integer); safecall;
    function get_CommitButtonText: HSTRING; safecall;
    procedure put_CommitButtonText(value: HSTRING); safecall;
    function get_FileTypeFilter: IVector_1__HSTRING; safecall;
    function PickSingleFileAsync: IWUIAsyncOperation; safecall;
    function PickMultipleFilesAsync: IWUIAsyncOperation; safecall;
  end;

  IWUIFileOpenPickerFactory = interface(IInspectable)
  ['{315E86D7-D7A2-5D81-B379-7AF78207B1AF}']
    function CreateInstance(windowId: UInt64): IWUIFileOpenPicker; safecall;
  end;

  IWUIFileSavePicker = interface(IInspectable)
  ['{79F1F4DF-741B-59B2-AA06-FE9AC817B7DD}']
    function get_SuggestedStartLocation: Integer; safecall;
    procedure put_SuggestedStartLocation(value: Integer); safecall;
    function get_CommitButtonText: HSTRING; safecall;
    procedure put_CommitButtonText(value: HSTRING); safecall;
    function get_FileTypeChoices: IMap_2__HSTRING__IVector_1__HSTRING; safecall;
    function get_DefaultFileExtension: HSTRING; safecall;
    procedure put_DefaultFileExtension(value: HSTRING); safecall;
    function get_SuggestedFileName: HSTRING; safecall;
    procedure put_SuggestedFileName(value: HSTRING); safecall;
    function get_SuggestedFolder: HSTRING; safecall;
    procedure put_SuggestedFolder(value: HSTRING); safecall;
    function PickSaveFileAsync: IWUIAsyncOperation; safecall;
  end;

  IWUIFileSavePickerFactory = interface(IInspectable)
  ['{2E256696-30B6-5A05-A8F5-C752DB6DD268}']
    function CreateInstance(windowId: UInt64): IWUIFileSavePicker; safecall;
  end;

  IWUIFolderPicker = interface(IInspectable)
  ['{3EF0D1CA-97C6-5873-8EA2-02C450174290}']
    function get_ViewMode: Integer; safecall;
    procedure put_ViewMode(value: Integer); safecall;
    function get_SuggestedStartLocation: Integer; safecall;
    procedure put_SuggestedStartLocation(value: Integer); safecall;
    function get_CommitButtonText: HSTRING; safecall;
    procedure put_CommitButtonText(value: HSTRING); safecall;
    function PickSingleFolderAsync: IWUIAsyncOperation; safecall;
  end;

  IWUIFolderPickerFactory = interface(IInspectable)
  ['{E1550D89-B389-5886-8395-022B1588D6A8}']
    function CreateInstance(windowId: UInt64): IWUIFolderPicker; safecall;
  end;

  // Vecteur WinRT de chaînes (IVector<String>) écrit en Delphi : les types
  // proposés par FileSavePicker.FileTypeChoices sont des IVector<String>, que
  // l'application doit fournir
  TStringVector = class(TInspectableObject, IVector_1__HSTRING, IVectorView_1__HSTRING,
    IIterable_1__HSTRING, IWUIAgileObject)
  private
    FItems: TStringList;
  public
    constructor Create(const AItems: array of string);
    destructor Destroy; override;
    { IVector / IVectorView }
    function GetAt(index: Cardinal): HSTRING; safecall;
    function get_Size: Cardinal; safecall;
    function GetView: IVectorView_1__HSTRING; safecall;
    function IndexOf(value: HSTRING; out index: Cardinal): Boolean; safecall;
    procedure SetAt(index: Cardinal; value: HSTRING); safecall;
    procedure InsertAt(index: Cardinal; value: HSTRING); safecall;
    procedure RemoveAt(index: Cardinal); safecall;
    procedure Append(value: HSTRING); safecall;
    procedure RemoveAtEnd; safecall;
    procedure Clear; safecall;
    function GetMany(startIndex: Cardinal; itemsSize: Cardinal; items: PHSTRING): Cardinal; safecall;
    procedure ReplaceAll(itemsSize: Cardinal; items: PHSTRING); safecall;
    { IIterable }
    function First: IIterator_1__HSTRING; safecall;
  end;

  TStringIterator = class(TInspectableObject, IIterator_1__HSTRING, IWUIAgileObject)
  private
    FVector: TStringVector;
    FKeep: IInterface;
    FIndex: Integer;
  public
    constructor Create(AVector: TStringVector);
    function get_Current: HSTRING; safecall;
    function get_HasCurrent: Boolean; safecall;
    function MoveNext: Boolean; safecall;
    function GetMany(itemsSize: Cardinal; items: PHSTRING): Cardinal; safecall;
  end;

function HStr(H: HSTRING): string;
begin
  Result := TWindowsString.HStringToString(H);
end;

{ TStringVector }

constructor TStringVector.Create(const AItems: array of string);
begin
  inherited Create;
  FItems := TStringList.Create;
  for var S in AItems do
    FItems.Add(S);
end;

destructor TStringVector.Destroy;
begin
  FItems.Free;
  inherited;
end;

function TStringVector.GetAt(index: Cardinal): HSTRING;
begin
  if Integer(index) >= FItems.Count then
    raise EArgumentOutOfRangeException.Create('index');
  Result := WUINewHString(FItems[index]);
end;

function TStringVector.get_Size: Cardinal;
begin
  Result := FItems.Count;
end;

function TStringVector.GetView: IVectorView_1__HSTRING;
begin
  Result := Self;
end;

function TStringVector.IndexOf(value: HSTRING; out index: Cardinal): Boolean;
var
  I: Integer;
begin
  I := FItems.IndexOf(HStr(value));
  Result := I >= 0;
  if Result then
    index := I
  else
    index := 0;
end;

procedure TStringVector.SetAt(index: Cardinal; value: HSTRING);
begin
  FItems[index] := HStr(value);
end;

procedure TStringVector.InsertAt(index: Cardinal; value: HSTRING);
begin
  FItems.Insert(index, HStr(value));
end;

procedure TStringVector.RemoveAt(index: Cardinal);
begin
  FItems.Delete(index);
end;

procedure TStringVector.Append(value: HSTRING);
begin
  FItems.Add(HStr(value));
end;

procedure TStringVector.RemoveAtEnd;
begin
  if FItems.Count > 0 then
    FItems.Delete(FItems.Count - 1);
end;

procedure TStringVector.Clear;
begin
  FItems.Clear;
end;

function TStringVector.GetMany(startIndex, itemsSize: Cardinal; items: PHSTRING): Cardinal;
begin
  Result := 0;
  while (Result < itemsSize) and (Integer(startIndex + Result) < FItems.Count) do
  begin
    PHSTRING(PByte(items) + Result * SizeOf(HSTRING))^ := WUINewHString(FItems[startIndex + Result]);
    Inc(Result);
  end;
end;

procedure TStringVector.ReplaceAll(itemsSize: Cardinal; items: PHSTRING);
begin
  FItems.Clear;
  for var I := 0 to Integer(itemsSize) - 1 do
    FItems.Add(HStr(PHSTRING(PByte(items) + I * SizeOf(HSTRING))^));
end;

function TStringVector.First: IIterator_1__HSTRING;
begin
  Result := TStringIterator.Create(Self);
end;

{ TStringIterator }

constructor TStringIterator.Create(AVector: TStringVector);
begin
  inherited Create;
  FVector := AVector;
  FKeep := AVector as IVector_1__HSTRING;
end;

function TStringIterator.get_Current: HSTRING;
begin
  if FIndex >= FVector.FItems.Count then
    raise EArgumentOutOfRangeException.Create('Current');
  Result := WUINewHString(FVector.FItems[FIndex]);
end;

function TStringIterator.get_HasCurrent: Boolean;
begin
  Result := FIndex < FVector.FItems.Count;
end;

function TStringIterator.MoveNext: Boolean;
begin
  if FIndex < FVector.FItems.Count then
    Inc(FIndex);
  Result := FIndex < FVector.FItems.Count;
end;

function TStringIterator.GetMany(itemsSize: Cardinal; items: PHSTRING): Cardinal;
begin
  Result := FVector.GetMany(FIndex, itemsSize, items);
  Inc(FIndex, Result);
end;

// Attend la fin du dialogue (boucle de messages active) ; nil si annulé par
// l'utilisateur. Un échec du sélecteur (filtre refusé…) lève une exception : il
// n'est pas confondu avec une annulation.
function AwaitResult(const AOp: IWUIAsyncOperation): IInspectable;
var
  Info: Winapi.Foundation.IAsyncInfo;
begin
  Result := nil;
  if AOp = nil then
    Exit;
  if WUIAwaitAsync(AOp) then
    Exit(AOp.GetResults);
  if Supports(AOp, Winapi.Foundation.IAsyncInfo, Info) and (Info.Status = AsyncStatus.Error) then
    OleCheck(Info.ErrorCode);
end;

function ResultPath(const AResult: IInspectable): string;
var
  R: IWUIPickResult;
  F: IWUIPickFolderResult;
begin
  Result := '';
  if Supports(AResult, IWUIPickResult, R) then
    Result := WUIHStr(R.get_Path)
  else if Supports(AResult, IWUIPickFolderResult, F) then
    Result := WUIHStr(F.get_Path);
end;

function Factory(const AClass: string; const IID: TGUID): IInspectable;
begin
  OleCheck(RoGetActivationFactory(TWindowsString(AClass), IID, Result));
end;

{ TWUICustomPicker }

constructor TWUICustomPicker.Create(AOwner: TComponent);
begin
  inherited;
  FSuggestedStartLocation := plUnspecified;
end;

function TWUICustomPicker.OwnerWindowId(AOwnerWnd: HWND): UInt64;
var
  F: TWinUIForm;
begin
  if AOwnerWnd = 0 then
  begin
    F := WUIActiveForm;
    if F <> nil then
      AOwnerWnd := F.WindowHandle;
  end;
  if AOwnerWnd = 0 then
    AOwnerWnd := GetActiveWindow;
  if AOwnerWnd = 0 then
    AOwnerWnd := Application.ActiveFormHandle;
  Result := WUIWindowIdOf(AOwnerWnd);
end;

{ TWUIFileOpenPicker }

constructor TWUIFileOpenPicker.Create(AOwner: TComponent);
begin
  inherited;
  FFileTypeFilter := TStringList.Create;
  FPaths := TStringList.Create;
end;

destructor TWUIFileOpenPicker.Destroy;
begin
  FFileTypeFilter.Free;
  FPaths.Free;
  inherited;
end;

procedure TWUIFileOpenPicker.SetFileTypeFilter(const Value: TStrings);
begin
  FFileTypeFilter.Assign(Value);
end;

procedure TWUIFileOpenPicker.ApplyCommon(const APicker: IInspectable);
var
  P: IWUIFileOpenPicker;
  Filter: IVector_1__HSTRING;
  Ext: string;
begin
  P := APicker as IWUIFileOpenPicker;
  P.put_ViewMode(Ord(FViewMode));
  P.put_SuggestedStartLocation(LocationValues[SuggestedStartLocation]);
  if CommitButtonText <> '' then
    P.put_CommitButtonText(TWindowsString(CommitButtonText));
  Filter := P.get_FileTypeFilter;
  for var S in FFileTypeFilter do
  begin
    Ext := Trim(S);
    if Ext <> '' then
      Filter.Append(TWindowsString(Ext));
  end;
  // aucun filtre : tous les fichiers (un filtre est obligatoire)
  if Filter.Size = 0 then
    Filter.Append(TWindowsString('*'));
end;

function TWUIFileOpenPicker.NewPicker(AOwnerWnd: HWND): IInspectable;
begin
  Result := (Factory('Microsoft.Windows.Storage.Pickers.FileOpenPicker', IWUIFileOpenPickerFactory)
    as IWUIFileOpenPickerFactory).CreateInstance(OwnerWindowId(AOwnerWnd));
  ApplyCommon(Result);
end;

function TWUIFileOpenPicker.PickSingleFile(AOwnerWnd: HWND): Boolean;
var
  P: IWUIFileOpenPicker;
begin
  FPath := '';
  FPaths.Clear;
  if csDesigning in ComponentState then
    Exit(False);
  P := NewPicker(AOwnerWnd) as IWUIFileOpenPicker;
  FPath := ResultPath(AwaitResult(P.PickSingleFileAsync));
  Result := FPath <> '';
  if Result then
    FPaths.Add(FPath);
end;

function TWUIFileOpenPicker.PickMultipleFiles(AOwnerWnd: HWND): Boolean;
var
  P: IWUIFileOpenPicker;
  V: IWUIObjectVectorView;
  R: IInspectable;
begin
  FPath := '';
  FPaths.Clear;
  if csDesigning in ComponentState then
    Exit(False);
  P := NewPicker(AOwnerWnd) as IWUIFileOpenPicker;
  R := AwaitResult(P.PickMultipleFilesAsync);
  // IVectorView<PickFileResult> : vtable lue directement (sans QueryInterface)
  if R <> nil then
  begin
    V := IWUIObjectVectorView(Pointer(R));
    for var I := 0 to Integer(V.get_Size) - 1 do
      FPaths.Add(ResultPath(V.GetAt(I)));
  end;
  if FPaths.Count > 0 then
    FPath := FPaths[0];
  Result := FPaths.Count > 0;
end;

{ TWUIFileSavePicker }

constructor TWUIFileSavePicker.Create(AOwner: TComponent);
begin
  inherited;
  FFileTypeChoices := TStringList.Create;
end;

destructor TWUIFileSavePicker.Destroy;
begin
  FFileTypeChoices.Free;
  inherited;
end;

procedure TWUIFileSavePicker.SetFileTypeChoices(const Value: TStrings);
begin
  FFileTypeChoices.Assign(Value);
end;

procedure TWUIFileSavePicker.ApplyCommon(const APicker: IInspectable);
var
  P: IWUIFileSavePicker;
  Map: IMap_2__HSTRING__IVector_1__HSTRING;
  Name, Exts: string;
  Parts: TArray<string>;
begin
  P := APicker as IWUIFileSavePicker;
  P.put_SuggestedStartLocation(LocationValues[SuggestedStartLocation]);
  if CommitButtonText <> '' then
    P.put_CommitButtonText(TWindowsString(CommitButtonText));
  Map := P.get_FileTypeChoices;
  for var I := 0 to FFileTypeChoices.Count - 1 do
  begin
    Name := Trim(FFileTypeChoices.Names[I]);
    Exts := FFileTypeChoices.ValueFromIndex[I];
    if (Name = '') or (Trim(Exts) = '') then
      Continue;
    // « .txt; » : extension vide ignorée (le sélecteur la refuserait)
    Parts := nil;
    for var Ext in Exts.Split([';', ',']) do
      if Trim(Ext) <> '' then
        Parts := Parts + [Trim(Ext)];
    if Parts = nil then
      Continue;
    Map.Insert(TWindowsString(Name), TStringVector.Create(Parts));
  end;
  if FDefaultFileExtension <> '' then
    P.put_DefaultFileExtension(TWindowsString(FDefaultFileExtension));
  if FSuggestedFileName <> '' then
    P.put_SuggestedFileName(TWindowsString(FSuggestedFileName));
  if FSuggestedFolder <> '' then
    P.put_SuggestedFolder(TWindowsString(FSuggestedFolder));
end;

function TWUIFileSavePicker.PickSaveFile(AOwnerWnd: HWND): Boolean;
var
  P: IWUIFileSavePicker;
begin
  FPath := '';
  if csDesigning in ComponentState then
    Exit(False);
  P := (Factory('Microsoft.Windows.Storage.Pickers.FileSavePicker', IWUIFileSavePickerFactory)
    as IWUIFileSavePickerFactory).CreateInstance(OwnerWindowId(AOwnerWnd));
  ApplyCommon(P);
  FPath := ResultPath(AwaitResult(P.PickSaveFileAsync));
  Result := FPath <> '';
end;

{ TWUIFolderPicker }

procedure TWUIFolderPicker.ApplyCommon(const APicker: IInspectable);
var
  P: IWUIFolderPicker;
begin
  P := APicker as IWUIFolderPicker;
  P.put_ViewMode(Ord(FViewMode));
  P.put_SuggestedStartLocation(LocationValues[SuggestedStartLocation]);
  if CommitButtonText <> '' then
    P.put_CommitButtonText(TWindowsString(CommitButtonText));
end;

function TWUIFolderPicker.PickSingleFolder(AOwnerWnd: HWND): Boolean;
var
  P: IWUIFolderPicker;
begin
  FPath := '';
  if csDesigning in ComponentState then
    Exit(False);
  P := (Factory('Microsoft.Windows.Storage.Pickers.FolderPicker', IWUIFolderPickerFactory)
    as IWUIFolderPickerFactory).CreateInstance(OwnerWindowId(AOwnerWnd));
  ApplyCommon(P);
  FPath := ResultPath(AwaitResult(P.PickSingleFolderAsync));
  Result := FPath <> '';
end;

end.
