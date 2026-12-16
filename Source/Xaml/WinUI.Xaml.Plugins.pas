{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Plugins;

// Greffons de l'aperçu XAML : balises du kit déclarées hors du kit (composants d'un
// autre dépôt, <wui:MaGrille>…), développées par l'aperçu (XamlPreview.exe) sans qu'il
// soit recompilé. Unité texte, sans WinRT.
//
// Un greffon est une DLL Win32 (l'aperçu tourne à côté de l'IDE, en 32 bits) qui
// contient les unités « Tags » de ses balises (XamlRegisterKitTag, XamlRegisterKitUnit,
// XamlRegisterKitSnippet dans leur section initialization) et exporte WUIXamlPluginInit :
//
//   library MonKitXamlPlugin;
//   uses WinUI.Xaml.Plugins, MonKit.Tags;
//   exports WUIXamlPluginInit;
//   end.
//
// L'aperçu charge les DLL « *XamlPlugin.dll » placées à côté de lui (build-packages.bat
// d'un dépôt d'extension les y copie) et celles données par --plugin <fichier>. À
// l'appel, le greffon passe à l'aperçu les balises de son registre local qu'il ne connaît
// pas encore ; le développement d'une balise est un appel dans la DLL. Les chaînes
// traversent la frontière en WideString (BSTR), les erreurs en HRESULT (safecall).

interface

uses
  System.SysUtils;

const
  /// Version du contrat entre l'aperçu et ses greffons
  WUI_XAML_PLUGIN_VERSION = 1;
  /// Nom de l'export d'un greffon
  WUI_XAML_PLUGIN_ENTRY = 'WUIXamlPluginInit';
  /// Fichiers chargés d'office à côté de l'aperçu
  WUI_XAML_PLUGIN_MASK = '*XamlPlugin.dll';

type
  /// Développement d'une balise, dans le greffon. AProps : « nom #31 valeur » séparés
  /// par #30 ; AItems : textes séparés par #30
  IWUIXamlPluginExpander = interface
    ['{6E0C2B47-3B8C-4D7E-9A51-2F7D0A9C4E11}']
    function Expand(const ATag, ANameAttr, AName, ANativeAttrs, AProps, AItems: WideString): WideString; safecall;
  end;

  /// Registre de l'aperçu, appelé par le greffon. AKnownProps : noms séparés par #30
  IWUIXamlPluginHost = interface
    ['{0B9F6D58-61A2-4F0E-8C3B-5E4A7D2C9B30}']
    procedure RegisterTag(const ATag, AKnownProps, AFieldType: WideString;
      const AExpander: IWUIXamlPluginExpander); safecall;
    procedure RegisterUnit(const AKind, AUnit: WideString); safecall;
    procedure RegisterSnippet(const ACaption, ASnippet: WideString); safecall;
  end;

  /// Export d'un greffon : renvoie le nombre de balises passées, -1 si la version ne
  /// convient pas. ALanguage : code de la langue de l'aperçu (EN, FR, DE, JA)
  TWUIXamlPluginInit = function(AVersion: Integer; const ALanguage: WideString;
    const AHost: IWUIXamlPluginHost): Integer; stdcall;

/// Côté greffon : à exporter par la DLL (exports WUIXamlPluginInit)
function WUIXamlPluginInit(AVersion: Integer; const ALanguage: WideString;
  const AHost: IWUIXamlPluginHost): Integer; stdcall;

/// Côté aperçu : charge un greffon et déclare ses balises (False et AError en cas
/// d'échec). La DLL reste chargée jusqu'à la fin du processus
function XamlLoadPlugin(const ADll: string; out AError: string): Boolean;
/// Côté aperçu : charge les greffons « *XamlPlugin.dll » du dossier ADir ; renvoie les
/// erreurs (une par greffon refusé)
function XamlLoadPluginsIn(const ADir: string): TArray<string>;
/// Greffons chargés (chemins complets)
function XamlLoadedPlugins: TArray<string>;

implementation

uses
  Winapi.Windows, System.Classes, System.IOUtils, WinUI.Xaml.Loader, WinUI.Xaml.Lang;

const
  sEntry = #30;
  sPair = #31;

  sNoEntry: TXamlText = (
    EN: '%s: not an XAML preview plug-in (no %s export)';
    FR: '%s : pas un greffon de l''aperçu XAML (pas d''export %s)';
    DE: '%s: kein Plug-in der XAML-Vorschau (kein Export %s)';
    JA: '%s: XAML プレビューのプラグインではありません (%s のエクスポートがありません)');
  sBadVersion: TXamlText = (
    EN: '%s: plug-in built for another version of the XAML preview';
    FR: '%s : greffon prévu pour une autre version de l''aperçu XAML';
    DE: '%s: Plug-in für eine andere Version der XAML-Vorschau';
    JA: '%s: 別のバージョンの XAML プレビュー用のプラグインです');

{ --- côté greffon --- }

type
  TPluginExpander = class(TInterfacedObject, IWUIXamlPluginExpander)
  private
    FExpander: TXamlKitTagExpander;
  public
    constructor Create(const AExpander: TXamlKitTagExpander);
    function Expand(const ATag, ANameAttr, AName, ANativeAttrs, AProps, AItems: WideString): WideString; safecall;
  end;

constructor TPluginExpander.Create(const AExpander: TXamlKitTagExpander);
begin
  inherited Create;
  FExpander := AExpander;
end;

function TPluginExpander.Expand(const ATag, ANameAttr, AName, ANativeAttrs, AProps, AItems: WideString): WideString;
var
  Props: TArray<TXamlKitProp>;
  Items: TArray<string>;
begin
  Props := nil;
  if AProps <> '' then
    for var E in string(AProps).Split([sEntry]) do
    begin
      var P := E.IndexOf(sPair);
      if P >= 0 then
        Props := Props + [TXamlKitProp.Create(E.Substring(0, P), E.Substring(P + 1))];
    end;
  Items := nil;
  if AItems <> '' then
    Items := string(AItems).Split([sEntry]);
  Result := FExpander(ANameAttr, AName, ANativeAttrs, Props, Items);
end;

function WUIXamlPluginInit(AVersion: Integer; const ALanguage: WideString;
  const AHost: IWUIXamlPluginHost): Integer;
var
  Known: TArray<string>;
  Expander: TXamlKitTagExpander;
  FieldType: string;
  Lang: TXamlLanguage;
begin
  if (AVersion <> WUI_XAML_PLUGIN_VERSION) or (AHost = nil) then
    Exit(-1);
  if XamlLanguageFromCode(ALanguage, Lang) then
    XamlLanguage := Lang;
  Result := 0;
  try
    for var Tag in XamlKitTagNames do
      if XamlKitTagInfo(Tag, Known, Expander, FieldType) then
      begin
        AHost.RegisterTag(Tag, string.Join(sEntry, Known), FieldType, TPluginExpander.Create(Expander));
        Inc(Result);
      end;
    for var U in XamlKitUnits do
      AHost.RegisterUnit(U.Key, U.Value);
    for var S in XamlKitSnippets do
      AHost.RegisterSnippet(S.Key, S.Value);
  except
    Result := -1;
  end;
end;

{ --- côté aperçu --- }

type
  TPluginHost = class(TInterfacedObject, IWUIXamlPluginHost)
  public
    procedure RegisterTag(const ATag, AKnownProps, AFieldType: WideString;
      const AExpander: IWUIXamlPluginExpander); safecall;
    procedure RegisterUnit(const AKind, AUnit: WideString); safecall;
    procedure RegisterSnippet(const ACaption, ASnippet: WideString); safecall;
  end;

// Développement délégué au greffon : attributs et éléments mis à plat
function PluginExpander(const ATag: string; const AExpander: IWUIXamlPluginExpander): TXamlKitTagExpander;
begin
  Result :=
    function(const ANameAttr, AName, ANativeAttrs: string; const AProps: TArray<TXamlKitProp>;
      const AItems: TArray<string>): string
    var
      Props: TArray<string>;
    begin
      SetLength(Props, Length(AProps));
      for var I := 0 to High(AProps) do
        Props[I] := AProps[I].Key + sPair + AProps[I].Value;
      Result := AExpander.Expand(ATag, ANameAttr, AName, ANativeAttrs, string.Join(sEntry, Props),
        string.Join(sEntry, AItems));
    end;
end;

// Une balise déjà connue de l'aperçu (balises du kit compilées dedans) garde la sienne
procedure TPluginHost.RegisterTag(const ATag, AKnownProps, AFieldType: WideString;
  const AExpander: IWUIXamlPluginExpander);
begin
  if (ATag = '') or (AExpander = nil) or (XamlKitTagFieldType(ATag) <> '') then
    Exit;
  var Known: TArray<string> := nil;
  if AKnownProps <> '' then
    Known := string(AKnownProps).Split([sEntry]);
  XamlRegisterKitTag(ATag, Known, PluginExpander(ATag, AExpander), AFieldType);
end;

procedure TPluginHost.RegisterUnit(const AKind, AUnit: WideString);
begin
  if XamlKitUnit(AKind) = '' then
    XamlRegisterKitUnit(AKind, AUnit);
end;

procedure TPluginHost.RegisterSnippet(const ACaption, ASnippet: WideString);
begin
  for var S in XamlKitSnippets do
    if S.Key = ACaption then
      Exit;
  XamlRegisterKitSnippet(ACaption, ASnippet);
end;

var
  GLoaded: TArray<string>;

function XamlLoadPlugin(const ADll: string; out AError: string): Boolean;
begin
  AError := '';
  var Full := TPath.GetFullPath(ADll);
  for var F in GLoaded do
    if SameText(F, Full) then
      Exit(True);
  var Lib := LoadLibrary(PChar(Full));
  if Lib = 0 then
  begin
    AError := Full + ' : ' + SysErrorMessage(GetLastError);
    Exit(False);
  end;
  var Init: TWUIXamlPluginInit := GetProcAddress(Lib, WUI_XAML_PLUGIN_ENTRY);
  if not Assigned(Init) then
  begin
    FreeLibrary(Lib);
    AError := Format(XT(sNoEntry), [Full, WUI_XAML_PLUGIN_ENTRY]);
    Exit(False);
  end;
  var Host: IWUIXamlPluginHost := TPluginHost.Create;
  if Init(WUI_XAML_PLUGIN_VERSION, XamlLanguageCode(XamlLanguage), Host) < 0 then
  begin
    // la DLL reste chargée : elle a pu garder des références à l'hôte
    AError := Format(XT(sBadVersion), [Full]);
    Exit(False);
  end;
  GLoaded := GLoaded + [Full];
  Result := True;
end;

function XamlLoadPluginsIn(const ADir: string): TArray<string>;
var
  Err: string;
begin
  Result := nil;
  if (ADir = '') or not TDirectory.Exists(ADir) then
    Exit;
  for var F in TDirectory.GetFiles(ADir, WUI_XAML_PLUGIN_MASK) do
    if not XamlLoadPlugin(F, Err) then
      Result := Result + [Err];
end;

function XamlLoadedPlugins: TArray<string>;
begin
  Result := GLoaded;
end;

end.
