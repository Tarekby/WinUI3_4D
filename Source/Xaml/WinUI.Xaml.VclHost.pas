{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.VclHost;

// Pages XAML dans une fiche VCL. Un TWUIHost affiche un Frame WinUI natif, et l'on y
// navigue vers des TXamlPage : même XAML, même code-behind (champs x:Name,
// gestionnaires publiés), mêmes {Binding}, même rechargement à chaud que dans une
// application XAML. La fiche, ses contrôles VCL et TApplication restent ceux de la
// VCL (Tab, raccourcis, TActionList, bulles d'aide).
//
//   uses WinUI.Xaml.VclHost;
//
//   - dans l'inspecteur d'objets : WUIHost1.XamlPage = 'CustomersPage'
//     (page enregistrée par XamlRegisterPage dans la section initialization de son unité) ;
//   - ou par code : WUIHost1.Navigate(TCustomersPage, Parametre);
//     (WUIHost1.CurrentPage as TCustomersPage).Refresh;  WUIHost1.GoBack;
//
// Le XAML de la page est une ressource RCDATA, comme dans une application XAML
// ({$R *.xaml.res} dans l'unité de la page, ressource générée avant la compilation).

interface

uses
  Winapi.WinRT, Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Host, WinUI.Xaml.Runtime;

type
  TWUIHostXamlHelper = class helper for TWUIHost
  public
    /// Frame natif affiché par la zone (créé au premier appel ; la pile arrière, les
    /// transitions et NavigationCacheMode sont ceux de WinUI)
    function XamlFrame: IFrame;
    /// Affiche la page dans la zone (navigation native du Frame)
    function Navigate(APage: TXamlPageClass; const AParameter: IInspectable = nil): Boolean; overload;
    /// Idem par nom court d'une page enregistrée (False si inconnu)
    function Navigate(const APageName: string; const AParameter: IInspectable = nil): Boolean; overload;
    function CanGoBack: Boolean;
    procedure GoBack;
    /// Page affichée (nil si aucune)
    function CurrentPage: TXamlPage;
  end;

implementation

uses
  System.SysUtils, System.Win.WinRT, Winapi.Microsoft.UI.Xaml, WinUI.Interop, WinUI.Xaml.Lang;

const
  sUnknownPage: TXamlText = (
    EN: '%s: the XAML page ''%s'' is unknown. Its unit must be in the project and call XamlRegisterPage in its initialization section.';
    FR: '%s : la page XAML ''%s'' est inconnue. Son unité doit être dans le projet et appeler XamlRegisterPage dans sa section initialization.';
    DE: '%s: Die XAML-Seite ''%s'' ist unbekannt. Ihre Unit muss im Projekt sein und im initialization-Abschnitt XamlRegisterPage aufrufen.';
    JA: '%s: XAML ページ ''%s'' が不明です。そのユニットをプロジェクトに含め、initialization 節で XamlRegisterPage を呼び出してください。');

function TWUIHostXamlHelper.XamlFrame: IFrame;
begin
  if Supports(XamlContent, IFrame, Result) then
    Exit;
  // la zone n'est peut-être pas encore affichée (FormCreate) : moteur XAML prêt,
  // le Frame sera posé à sa création
  WUIInitializeIslands;
  Result := WUILoadXaml('<Frame ' + WUI_XMLNS + '/>') as IFrame;
  XamlContent := Result as IUIElement;
end;

function TWUIHostXamlHelper.Navigate(APage: TXamlPageClass; const AParameter: IInspectable): Boolean;
begin
  Result := XamlNavigate(XamlFrame, APage, AParameter);
end;

function TWUIHostXamlHelper.Navigate(const APageName: string; const AParameter: IInspectable): Boolean;
begin
  Result := XamlNavigate(XamlFrame, APageName, AParameter);
end;

function TWUIHostXamlHelper.CanGoBack: Boolean;
var
  F: IFrame;
begin
  Result := Supports(XamlContent, IFrame, F) and F.CanGoBack;
end;

procedure TWUIHostXamlHelper.GoBack;
var
  F: IFrame;
begin
  if Supports(XamlContent, IFrame, F) and F.CanGoBack then
    F.GoBack;
end;

function TWUIHostXamlHelper.CurrentPage: TXamlPage;
var
  F: IFrame;
begin
  if Supports(XamlContent, IFrame, F) then
    Result := XamlCurrentPage(F)
  else
    Result := nil;
end;

// TWUIHost.XamlPage : la zone navigue vers la page à sa création
function LoadNamedPage(AHost: TWUIHost; const APageName: string): IUIElement;
begin
  if not AHost.Navigate(APageName) then
    raise EXamlError.CreateFmt(XT(sUnknownPage), [AHost.Name, APageName]);
  Result := AHost.XamlFrame as IUIElement;
end;

initialization
  WUIHostPageLoader := LoadNamedPage;

finalization
  WUIHostPageLoader := nil;

end.
