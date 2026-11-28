{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   TWUIWebView : navigateur Edge (WebView2)            }
{                                                       }
{*******************************************************}

unit WinUI.WebView;

{
  Le contrôle WebView2 de WinUI s'appuie sur Microsoft.Web.WebView2.Core.dll et
  WebView2Loader.dll (SDK WebView2, redistribuables). Une application packagée
  les reçoit de son package ; une application non packagée doit les avoir à côté
  de l'exe. Comme la DLL Bootstrap, elles sont donc embarquées en ressource (dans
  cette unité seulement), extraites dans %LOCALAPPDATA%\WinUIForDelphi et préchargées
  avant la création du premier WebView2. Le runtime WebView2 (Edge) doit être
  installé sur le poste (c'est le cas de Windows 11).
}

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Graphics,
  Vcl.Controls,
  Winapi.WinRT,
  WinUI.Controls;

type  // ---------------------------------------------------------------- WebView2
  TWUINavigationCompletedEvent = procedure(Sender: TObject; Success: Boolean) of object;
  TWUINavigationStartingEvent = procedure(Sender: TObject; const URL: string) of object;

  /// Navigateur Edge (WebView2). Nécessite le runtime WebView2 (présent sur Windows 11).
  TWUIWebView = class(TWUIControl)
  private
    FURL: string;
    FPendingHtml: string;    // page à afficher dès que le moteur est prêt
    FEnsuring: Boolean;
    FLoaded: Boolean;        // contrôle chargé dans la fenêtre
    // abonnements du contrôle natif (Loaded, NavigationStarting, NavigationCompleted) :
    // retirés par DetachPeer, sinon WebView2 garde les gestionnaires (fuite)
    FTokens: array[0..2] of Int64;
    FOnNavigationCompleted: TWUINavigationCompletedEvent;
    FOnNavigationStarting: TWUINavigationStartingEvent;
    function GetURL: string;
    procedure SetURL(const Value: string);
    function GetCanGoBack: Boolean;
    function GetCanGoForward: Boolean;
    procedure StartPendingHtml;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure DetachPeer; override;
    procedure Navigate(const AURL: string);
    /// Affiche une page HTML fournie en texte
    procedure NavigateToString(const AHtml: string);
    procedure GoBack;
    procedure GoForward;
    procedure Reload;
    /// Exécute du JavaScript et renvoie son résultat (JSON), en attendant la fin
    function ExecuteScript(const AScript: string): string;
    property CanGoBack: Boolean read GetCanGoBack;
    property CanGoForward: Boolean read GetCanGoForward;
  published
    /// Adresse affichée (http, https, file)
    property URL: string read GetURL write SetURL;
    property OnNavigationCompleted: TWUINavigationCompletedEvent read FOnNavigationCompleted write FOnNavigationCompleted;
    property OnNavigationStarting: TWUINavigationStartingEvent read FOnNavigationStarting write FOnNavigationStarting;
  end;

/// Charge les DLL WebView2 (exe ou ressources) ; appelé à la création d'un TWUIWebView
procedure WUIEnsureWebView2Libraries;

implementation

{$IFDEF WIN64}
  {$R WinUI.WebView2.x64.res}
{$ELSE}
  {$R WinUI.WebView2.x86.res}
{$ENDIF}

uses
  System.IOUtils,
  System.Win.WinRT,
  Winapi.Foundation,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop;

const
  WEBVIEW2_SDK_VERSION = '1.0.3179.45';
  {$IFDEF WIN64}
  WEBVIEW2_ARCH = 'x64';
  {$ELSE}
  WEBVIEW2_ARCH = 'x86';
  {$ENDIF}

var
  GWebView2Ready: Boolean;

procedure WUIEnsureWebView2Libraries;

  procedure LoadFromResource(const ADir, AFile, ARes: string);
  var
    Path: string;
  begin
    Path := TPath.Combine(ADir, AFile);
    WUIExtractResource(ARes, Path);
    // une fois chargée, la DLL est trouvée par son nom par WinUI (activation WinRT)
    if LoadLibrary(PChar(Path)) = 0 then
      RaiseLastOSError;
  end;

var
  ExeDir, Dir: string;
begin
  if GWebView2Ready then
    Exit;
  ExeDir := ExtractFilePath(ParamStr(0));
  // DLL livrées à côté de l'exe : rien à faire
  if not TFile.Exists(TPath.Combine(ExeDir, 'Microsoft.Web.WebView2.Core.dll')) then
  begin
    Dir := TPath.Combine(TPath.GetCachePath, 'WinUIForDelphi\WebView2\' + WEBVIEW2_SDK_VERSION + '\' + WEBVIEW2_ARCH);
    LoadFromResource(Dir, 'WebView2Loader.dll', 'WINUI_WV2LOADER');
    LoadFromResource(Dir, 'Microsoft.Web.WebView2.Core.dll', 'WINUI_WV2CORE');
  end;
  // seulement après le succès : un échec sera retenté au TWUIWebView suivant
  GWebView2Ready := True;
end;

type  // ---- WebView2 : interfaces de Microsoft.Web.WebView2.Core (IID relevés dans
  // Microsoft.Web.WebView2.Core.winmd) et délégués paramétrés recalculés
  // (algorithme WinRT) : ceux de Winapi.Microsoft.CommonTypes sont faux.
  IWUINavCompletedArgs = interface(IInspectable)
  ['{4865E238-036A-5664-95A3-447EC44CF498}']
    function get_IsSuccess: Boolean; safecall;
  end;

  IWUINavStartingArgs = interface(IInspectable)
  ['{548D23D3-FEA3-5616-BD05-AE08066C86D3}']
    function get_Uri: HSTRING; safecall;
  end;

  // TypedEventHandler<WebView2, CoreWebView2NavigationCompletedEventArgs>
  IWUINavCompletedHandler = interface(IUnknown)
  ['{38A53522-01EE-570D-AE07-7603B2C74389}']
    procedure Invoke(sender: IInspectable; args: IInspectable); safecall;
  end;

  // TypedEventHandler<WebView2, CoreWebView2NavigationStartingEventArgs>
  IWUINavStartingHandler = interface(IUnknown)
  ['{5EBE21F4-5D06-5C24-9B34-58EF3C65C62E}']
    procedure Invoke(sender: IInspectable; args: IInspectable); safecall;
  end;

  // Vue d'IWebView2 limitée aux événements : add_* reçoivent nos délégués
  IWUIWebView2Events = interface(IInspectable)
  ['{2B2C76C2-997C-5069-A8F0-9B84CD7E624B}']
    function get_CoreWebView2: IInspectable; safecall;
    function EnsureCoreWebView2Async: IInspectable; safecall;
    function ExecuteScriptAsync(javascriptCode: HSTRING): IInspectable; safecall;
    function get_Source: IInspectable; safecall;
    procedure put_Source(value: IInspectable); safecall;
    function get_CanGoForward: Boolean; safecall;
    procedure put_CanGoForward(value: Boolean); safecall;
    function get_CanGoBack: Boolean; safecall;
    procedure put_CanGoBack(value: Boolean); safecall;
    function get_DefaultBackgroundColor: Winapi.CommonTypes.Color; safecall;
    procedure put_DefaultBackgroundColor(value: Winapi.CommonTypes.Color); safecall;
    procedure Reload; safecall;
    procedure GoForward; safecall;
    procedure GoBack; safecall;
    procedure NavigateToString(htmlContent: HSTRING); safecall;
    procedure Close; safecall;
    function add_NavigationCompleted(handler: IWUINavCompletedHandler): EventRegistrationToken; safecall;
    procedure remove_NavigationCompleted(token: EventRegistrationToken); safecall;
    function add_WebMessageReceived(handler: IUnknown): EventRegistrationToken; safecall;
    procedure remove_WebMessageReceived(token: EventRegistrationToken); safecall;
    function add_NavigationStarting(handler: IWUINavStartingHandler): EventRegistrationToken; safecall;
    procedure remove_NavigationStarting(token: EventRegistrationToken); safecall;
  end;

  TNavCompletedHandler = class(TWUIProcHandler<Boolean>, IWUINavCompletedHandler)
  public
    procedure Invoke(sender: IInspectable; args: IInspectable); safecall;
  end;

  TNavStartingHandler = class(TWUIProcHandler<string>, IWUINavStartingHandler)
  public
    procedure Invoke(sender: IInspectable; args: IInspectable); safecall;
  end;

procedure TNavCompletedHandler.Invoke(sender: IInspectable; args: IInspectable);
var
  A: IWUINavCompletedArgs;
begin
  Fire(Supports(args, IWUINavCompletedArgs, A) and A.get_IsSuccess);
end;

procedure TNavStartingHandler.Invoke(sender: IInspectable; args: IInspectable);
var
  A: IWUINavStartingArgs;
  S: string;
begin
  S := '';
  if Supports(args, IWUINavStartingArgs, A) then
    S := WUIHStr(A.get_Uri);
  Fire(S);
end;

{ TWUIWebView }

constructor TWUIWebView.Create(AOwner: TComponent);
begin
  inherited;
  SetBounds(0, 0, 480, 320);
  if not (csDesigning in ComponentState) then
    WUIEnsureWebView2Libraries;
end;

function TWUIWebView.XamlTag: string;
begin
  Result := 'WebView2';
end;

// Source n'est pas écrit dans le XAML : posé dans PeerCreated, une adresse invalide
// ne fait pas échouer le chargement de toute la fiche
procedure TWUIWebView.WriteXamlAttributes(SB: TStringBuilder);
begin
end;

procedure TWUIWebView.PeerCreated;
var
  W: IWUIWebView2Events;
begin
  FLoaded := False;
  // événements du navigateur livrés après la fermeture de la fiche (page lente) :
  // écartés par le témoin de vie
  var A := Alive;
  FTokens[0] := (Peer as IFrameworkElement).add_Loaded(TWUIRoutedHandler.Create(
    procedure
    begin
      FLoaded := True;
      StartPendingHtml;
    end, A)).Value;
  W := Peer as IWUIWebView2Events;
  FTokens[1] := W.add_NavigationStarting(TNavStartingHandler.Create(
    procedure(AURL: string)
    begin
      if Assigned(FOnNavigationStarting) then
        FOnNavigationStarting(Self, AURL);
    end, A)).Value;
  FTokens[2] := W.add_NavigationCompleted(TNavCompletedHandler.Create(
    procedure(Success: Boolean)
    begin
      FURL := GetURL;
      if Assigned(FOnNavigationCompleted) then
        FOnNavigationCompleted(Self, Success);
    end, A)).Value;
  if FURL <> '' then
    try
      Navigate(FURL);
    except
      on E: Exception do
        WUIShowException(E);
    end;
end;

// Fenêtre fermée (ou contrôle recréé) : le navigateur et ses processus sont libérés
// tout de suite, sans attendre la libération de l'arbre XAML
procedure TWUIWebView.DetachPeer;
var
  Old: IInspectable;
  W: IWUIWebView2Events;
begin
  Old := Peer;
  inherited;   // SavePeerState : URL
  FEnsuring := False;
  FPendingHtml := '';
  FLoaded := False;
  // désabonnement : WebView2 ne relâche pas ses gestionnaires (ni le témoin de vie
  // qu'ils tiennent) à sa destruction
  var T: EventRegistrationToken;
  if (FTokens[0] <> 0) and (Old <> nil) then
    try
      T.Value := FTokens[0];
      (Old as IFrameworkElement).remove_Loaded(T);
    except
      // contrôle natif déjà détruit
    end;
  if Supports(Old, IWUIWebView2Events, W) then
  begin
    try
      T.Value := FTokens[1];
      if T.Value <> 0 then
        W.remove_NavigationStarting(T);
      T.Value := FTokens[2];
      if T.Value <> 0 then
        W.remove_NavigationCompleted(T);
    except
      // contrôle natif déjà détruit
    end;
    try
      W.Close;
    except
      // navigateur jamais démarré ou déjà fermé
    end;
  end;
  FTokens[0] := 0;
  FTokens[1] := 0;
  FTokens[2] := 0;
end;

procedure TWUIWebView.SavePeerState;
begin
  FURL := GetURL;
end;

function TWUIWebView.GetURL: string;
var
  U: IUriRuntimeClass;
begin
  Result := FURL;
  if IsLive then
  begin
    U := (Peer as IWebView2).get_Source;
    if U <> nil then
      Result := WUIHStr(U.get_AbsoluteUri);
  end;
end;

procedure TWUIWebView.SetURL(const Value: string);
begin
  FURL := Value;
  if IsLive then
    Navigate(Value)
  else
    Invalidate;
end;

procedure TWUIWebView.Navigate(const AURL: string);
begin
  FURL := AURL;
  if IsLive and (AURL <> '') then
    (Peer as IWebView2).put_Source(TUri.CreateUri(TWindowsString(AURL)));
end;

type
  TActionDoneHandler = class(TWUIProcHandler, AsyncActionCompletedHandler)
  public
    procedure Invoke(asyncInfo: IAsyncAction; asyncStatus: AsyncStatus); safecall;
  end;

procedure TActionDoneHandler.Invoke(asyncInfo: IAsyncAction; asyncStatus: AsyncStatus);
begin
  Fire;
end;

// Le moteur (CoreWebView2) se crée de façon asynchrone : sans moteur, la page est
// affichée dès qu'il est prêt (aucune attente bloquante)
procedure TWUIWebView.NavigateToString(const AHtml: string);
var
  W: IWebView2;
begin
  if not IsLive then
    Exit;
  W := Peer as IWebView2;
  if W.get_CoreWebView2 <> nil then
  begin
    W.NavigateToString(TWindowsString(AHtml));
    Exit;
  end;
  // EnsureCoreWebView2Async échoue tant que le contrôle n'est pas chargé
  // (E_ILLEGAL_METHOD_CALL) : la page attend l'événement Loaded
  FPendingHtml := AHtml;
  if FLoaded then
    StartPendingHtml;
end;

procedure TWUIWebView.StartPendingHtml;
var
  W: IWebView2;
begin
  if (FPendingHtml = '') or FEnsuring or not IsLive then
    Exit;
  W := Peer as IWebView2;
  if W.get_CoreWebView2 <> nil then
  begin
    W.NavigateToString(TWindowsString(FPendingHtml));
    FPendingHtml := '';
    Exit;
  end;
  FEnsuring := True;
  W.EnsureCoreWebView2Async.put_Completed(TActionDoneHandler.Create(
    procedure
    begin
      FEnsuring := False;
      if IsLive and (FPendingHtml <> '') then
      begin
        var Html := FPendingHtml;
        FPendingHtml := '';
        (Peer as IWebView2).NavigateToString(TWindowsString(Html));
      end;
    end, Alive));
end;

procedure TWUIWebView.GoBack;
begin
  if IsLive then
    (Peer as IWebView2).GoBack;
end;

procedure TWUIWebView.GoForward;
begin
  if IsLive then
    (Peer as IWebView2).GoForward;
end;

procedure TWUIWebView.Reload;
begin
  if IsLive then
    (Peer as IWebView2).Reload;
end;

function TWUIWebView.GetCanGoBack: Boolean;
begin
  Result := IsLive and (Peer as IWebView2).get_CanGoBack;
end;

function TWUIWebView.GetCanGoForward: Boolean;
begin
  Result := IsLive and (Peer as IWebView2).get_CanGoForward;
end;

function TWUIWebView.ExecuteScript(const AScript: string): string;
var
  Op: IAsyncOperation_1__HSTRING;
begin
  Result := '';
  if not IsLive then
    Exit;
  Op := (Peer as IWebView2).ExecuteScriptAsync(TWindowsString(AScript));
  if WUIAwaitAsync(Op) then
    Result := WUIHStr(Op.GetResults);
end;

procedure TWUIWebView.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Bar: TRect;
begin
  PaintBox(C, R, clFluentFill, clFluentStroke);
  Bar := Rect(R.Left + Sc(8), R.Top + Sc(8), R.Right - Sc(8), R.Top + Sc(36));
  PaintBox(C, Bar, clFluentFillAlt, clFluentStroke, 14);
  PaintGlyph(C, Rect(Bar.Left + Sc(4), Bar.Top, Bar.Left + Sc(28), Bar.Bottom), #$E774, clFluentTextSec, 14);
  if FURL <> '' then
    PaintText(C, Rect(Bar.Left + Sc(32), Bar.Top, Bar.Right - Sc(8), Bar.Bottom), FURL, clFluentText, 12)
  else
    PaintText(C, Rect(Bar.Left + Sc(32), Bar.Top, Bar.Right - Sc(8), Bar.Bottom), 'WebView2', clFluentTextSec, 12);
  PaintGlyph(C, Rect(R.Left, Bar.Bottom, R.Right, R.Bottom), #$E774, clFluentStroke, 48);
end;

end.