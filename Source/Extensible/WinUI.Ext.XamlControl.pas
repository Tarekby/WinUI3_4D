{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.XamlControl;

// Extensions WinUI for Delphi : base des balises XAML qui hébergent un contrôle du
// designer (TWUIControl, conteneurs compris) dans les fenêtres et pages XAML
// (WinUI.Xaml.Runtime). C'est le contrôle de la fiche lui-même (même code, même
// comportement), placé dans la Grid produite par la balise : un conteneur VCL invisible
// (fenêtre « message-only ») lui sert de parent et lui donne cette Grid comme zone
// d'affichage (IWUIHost).
//
//   TXamlMaGrille = class(TXamlKitControl)
//   protected
//     function CreateControl(AOwner: TComponent): TWUIControl; override;
//   end;
//   ...
//   XamlRegisterKitObject('MaGrille', TXamlMaGrille);
//
// Les attributs déclarés de la balise sont appliqués par RTTI aux propriétés publiées de
// même nom (PropTarget choisit l'objet qui les reçoit : le contrôle, ou un de ses
// sous-composants ; énumérations avec ou sans préfixe : "Always" pour fpAlways) ;
// IsSpecialProp écarte ceux que la sous-classe traite elle-même
// (ApplyMarkup surchargée). Utilisé par <wui:DataGrid> (WinUI.Ext.XamlDataGrid) et par
// les balises des dépôts d'extension (<wui:MaGrille>).

interface

uses
  System.SysUtils, System.Classes, Vcl.Controls, Winapi.Microsoft.UI.Xaml, WinUI.Xaml.Loader,
  WinUI.Xaml.Runtime, WinUI.Controls;

type
  /// Balise XAML hébergeant un contrôle du designer
  TXamlKitControl = class(TXamlKitObject)
  private
    FHost: TWinControl;
    FControl: TWUIControl;
    FKind: string;
  protected
    /// Crée le contrôle hébergé ; AOwner (le conteneur invisible) en est propriétaire
    function CreateControl(AOwner: TComponent): TWUIControl; virtual; abstract;
    /// Attribut traité par la sous-classe (pas d'affectation par RTTI) ; par défaut, les
    /// valeurs liées ({Binding…}, {StaticResource…})
    function IsSpecialProp(const AName, AValue: string): Boolean; virtual;
    /// Objet dont la propriété publiée AName reçoit l'attribut (défaut : le contrôle) ;
    /// nil : attribut ignoré
    function PropTarget(const AName: string): TObject; virtual;
    /// Attributs de la balise (appelé à chaque chargement : rechargement à chaud)
    procedure ApplyMarkup(const AKit: TXamlKitElement); virtual;
    /// Balise en cours (nom local, pour les messages)
    property Kind: string read FKind;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    /// Contrôle hébergé
    property Control: TWUIControl read FControl;
  end;

/// Composant « Module.Composant » (data module ou fiche ouverts), ou « Composant » cherché
/// dans les data modules ouverts ; nil s'il n'existe pas
function XamlFindAppComponent(const ARef: string): TComponent;
/// Idem, EXamlError (message traduit) s'il n'existe pas ou n'est pas de la classe
/// AClass ; ATag, AAttr : balise et attribut, pour le message
function XamlRequireComponent(const ATag, AAttr, ARef: string; AClass: TClass): TComponent;

implementation

uses
  Winapi.Windows, System.Types, System.TypInfo, Winapi.WinRT, Vcl.Forms,
  Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.Forms, WinUI.Controls.Containers, WinUI.Xaml.Lang;

const
  sComponentNotFound: TXamlText = (
    EN: '<wui:%0:s> %1:s="%2:s": component not found (create the data module before the view)';
    FR: '<wui:%0:s> %1:s="%2:s" : composant introuvable (créer le data module avant la vue)';
    DE: '<wui:%0:s> %1:s="%2:s": Komponente nicht gefunden (Datenmodul vor der Ansicht erstellen)';
    JA: '<wui:%0:s> %1:s="%2:s": コンポーネントが見つかりません (ビューより前にデータ モジュールを作成してください)');
  sWrongComponent: TXamlText = (
    EN: '<wui:%0:s> %1:s="%2:s": %3:s expected, not %4:s';
    FR: '<wui:%0:s> %1:s="%2:s" : %3:s attendu, pas %4:s';
    DE: '<wui:%0:s> %1:s="%2:s": %3:s erwartet, nicht %4:s';
    JA: '<wui:%0:s> %1:s="%2:s": %4:s ではなく %3:s が必要です');

type
  /// Parent VCL du contrôle : sa zone d'affichage est la Grid de la balise
  TXamlControlHost = class(TWinControl, IWUIHost)
  private
    FRoot: IPanel;
    FInLayout: Boolean;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
  public
    function WUIIsLive: Boolean;
    procedure WUIRequestLayout;
    function WUIChildHost(AContainer: TWinControl): IPanel;
    function WUIDesignOffset: TPointF;
    function WUIDensity: TWUIDensity;
    property Root: IPanel read FRoot write FRoot;
  end;

{ TXamlControlHost }

// Jamais affichée : fenêtre « message-only », comme celles des contrôles du kit
procedure TXamlControlHost.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.Style := Params.Style and not WS_VISIBLE;
  Params.WndParent := HWND_MESSAGE;
end;

function TXamlControlHost.WUIIsLive: Boolean;
begin
  Result := FRoot <> nil;
end;

// Mise en page tout de suite (un seul contrôle) : le contrôle recréé (colonnes
// changées…) s'étire dans la Grid de la balise sans passer par une taille provisoire
procedure TXamlControlHost.WUIRequestLayout;
var
  FE: IFrameworkElement;
begin
  if (FRoot = nil) or FInLayout then
    Exit;
  FInLayout := True;
  try
    FE := FRoot as IFrameworkElement;
    var Client := TSizeF.Create(FE.ActualWidth, FE.ActualHeight);
    WUILayoutChildren(Self, Client, Client, 96);
  finally
    FInLayout := False;
  end;
end;

// Conteneur imbriqué (contrôle hébergé qui en contient d'autres, ex. une grille composée) : son
// panneau, comme dans une fiche (recréation d'un enfant, mise en page)
function TXamlControlHost.WUIChildHost(AContainer: TWinControl): IPanel;
begin
  if FRoot = nil then
    Exit(nil);
  if AContainer = Self then
    Result := FRoot
  else if AContainer is TWUICustomContainer then
    Result := TWUICustomContainer(AContainer).ChildHost
  else
    Result := nil;
end;

function TXamlControlHost.WUIDesignOffset: TPointF;
begin
  Result := PointF(0, 0);
end;

// Densité de l'application XAML (TXamlApplication.SetCompact recharge les pages)
function TXamlControlHost.WUIDensity: TWUIDensity;
begin
  if TXamlApplication.IsCompact then
    Result := wdCompact
  else
    Result := wdDefault;
end;

{ TXamlKitControl }

constructor TXamlKitControl.Create;
begin
  inherited;
  FHost := TXamlControlHost.Create(nil);
  FControl := CreateControl(FHost);
  FControl.Align := alClient;
  FControl.Parent := FHost;
end;

destructor TXamlKitControl.Destroy;
begin
  Detach;
  FHost.Free;   // libère le contrôle (propriétaire)
  inherited;
end;

function TXamlKitControl.IsSpecialProp(const AName, AValue: string): Boolean;
begin
  Result := AValue.TrimLeft.StartsWith('{');
end;

function TXamlKitControl.PropTarget(const AName: string): TObject;
begin
  Result := FControl;
end;

// Valeur d'énumération écrite avec ou sans son préfixe en minuscules (« Always » pour
// fpAlways) ; inchangée si elle ne correspond à aucune
function EnumText(AInfo: PTypeInfo; const AValue: string): string;
begin
  Result := AValue.Trim;
  if GetEnumValue(AInfo, Result) >= 0 then
    Exit;
  var D := GetTypeData(AInfo);
  for var I := D.MinValue to D.MaxValue do
  begin
    var N := GetEnumName(AInfo, I);
    var K := 1;
    while (K <= Length(N)) and CharInSet(N[K], ['a'..'z']) do
      Inc(K);
    if (K > 1) and SameText(Copy(N, K, MaxInt), Result) then
      Exit(N);
  end;
end;

// Attributs de la balise : propriétés de même nom (RTTI, texte converti)
procedure TXamlKitControl.ApplyMarkup(const AKit: TXamlKitElement);
begin
  for var P in AKit.Props do
  begin
    if IsSpecialProp(P.Key, P.Value) then
      Continue;
    var Target := PropTarget(P.Key);
    if (Target = nil) or not IsPublishedProp(Target, P.Key) then
      Continue;
    var Info := GetPropInfo(Target, P.Key);
    var Value := P.Value;
    if Info.PropType^.Kind = tkEnumeration then
      Value := EnumText(Info.PropType^, Value);
    SetPropValue(Target, Info, Value);
  end;
end;

// La Grid de la balise (aperçu dedans) devient la zone du contrôle : vidée, puis le
// contrôle y est créé par son XAML et relié, comme sur une fiche
procedure TXamlKitControl.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
var
  SB: TStringBuilder;
begin
  Detach;
  FKind := AKit.Kind;
  ApplyMarkup(AKit);
  var Root := AElement as IPanel;
  (Root.Children as IVector_1__IUIElement).Clear;
  // rangées et colonnes de l'aperçu retirées : le contrôle occupe toute la Grid (dans
  // une rangée Auto, il serait mesuré sans limite de hauteur et sa ListView réaliserait
  // toutes ses lignes)
  var G: IGrid;
  if Supports(Root, IGrid, G) then
  begin
    G.RowDefinitions.Clear;
    G.ColumnDefinitions.Clear;
  end;
  TXamlControlHost(FHost).Root := Root;
  FControl.CaptureDesign;
  SB := TStringBuilder.Create;
  try
    FControl.BuildXaml(SB, True);
    var Loaded := WUILoadXaml(SB.ToString) as IFrameworkElement;
    (Root.Children as IVector_1__IUIElement).Append(Loaded as IUIElement);
    FControl.AttachPeer(Loaded, Loaded);
  finally
    SB.Free;
  end;
  TXamlControlHost(FHost).WUIRequestLayout;
end;

procedure TXamlKitControl.Detach;
var
  Idx: Cardinal;
begin
  if FHost = nil then
    Exit;
  var Root := TXamlControlHost(FHost).Root;
  if Root = nil then
    Exit;
  var Peer := FControl.Element;
  FControl.DetachPeer;
  if Peer <> nil then
    try
      var Kids := Root.Children as IVector_1__IUIElement;
      if Kids.IndexOf(Peer as IUIElement, Idx) then
        Kids.RemoveAt(Idx);
    except
      // vue déjà détruite
    end;
  TXamlControlHost(FHost).Root := nil;
end;

function XamlFindAppComponent(const ARef: string): TComponent;
begin
  Result := nil;
  var Dot := ARef.IndexOf('.');
  if Dot < 0 then
  begin
    for var I := 0 to Screen.DataModuleCount - 1 do
    begin
      Result := Screen.DataModules[I].FindComponent(ARef);
      if Result <> nil then
        Exit;
    end;
    Exit;
  end;
  var Owner_ := ARef.Substring(0, Dot);
  var Name_ := ARef.Substring(Dot + 1);
  for var I := 0 to Screen.DataModuleCount - 1 do
    if SameText(Screen.DataModules[I].Name, Owner_) then
      Exit(Screen.DataModules[I].FindComponent(Name_));
  for var I := 0 to Screen.FormCount - 1 do
    if SameText(Screen.Forms[I].Name, Owner_) then
      Exit(Screen.Forms[I].FindComponent(Name_));
end;

function XamlRequireComponent(const ATag, AAttr, ARef: string; AClass: TClass): TComponent;
begin
  Result := XamlFindAppComponent(ARef.Trim);
  if Result = nil then
    raise EXamlError.CreateFmt(XT(sComponentNotFound), [ATag, AAttr, ARef]);
  if not Result.InheritsFrom(AClass) then
    raise EXamlError.CreateFmt(XT(sWrongComponent), [ATag, AAttr, ARef, AClass.ClassName, Result.ClassName]);
end;

end.
