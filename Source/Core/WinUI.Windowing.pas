{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Fenêtrage : présentateurs d'AppWindow, instance     }
{   unique (AppLifecycle)                               }
{                                                       }
{*******************************************************}

unit WinUI.Windowing;

// Fenêtrage natif du Windows App SDK :
//   - présentateurs d'AppWindow : fenêtre normale (OverlappedPresenter : toujours au
//     premier plan, redimensionnable, boutons Agrandir / Réduire), plein écran
//     (FullScreenPresenter) et incrustation « image dans l'image » (CompactOverlay) ;
//   - instance unique (Microsoft.Windows.AppLifecycle.AppInstance) : un second
//     lancement transmet sa ligne de commande à l'instance déjà ouverte, qui revient
//     au premier plan.
// La RTL ne projette ni OverlappedPresenter ni AppLifecycle : les interfaces sont
// déclarées ici d'après les métadonnées du Windows App SDK (Microsoft.UI.winmd,
// Microsoft.Windows.AppLifecycle.winmd), dans l'ordre de leurs méthodes.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, Winapi.WinRT, System.Win.WinRT,
  Winapi.CommonTypes, Winapi.Microsoft.UI, Winapi.Microsoft.UI.Xaml;

type
  /// Présentation d'une fenêtre
  TWUIWindowMode = (
    wmNormal,           // fenêtre ordinaire (OverlappedPresenter)
    wmFullScreen,       // plein écran, sans barre de titre ni bordure
    wmCompactOverlay);  // petite fenêtre toujours au premier plan (image dans l'image)

  /// Taille de la fenêtre incrustée (CompactOverlaySize)
  TWUICompactSize = (csSmall, csMedium, csLarge);

  // Microsoft.UI.Windowing.IOverlappedPresenter
  IWUIOverlappedPresenter = interface(IInspectable)
  ['{21693970-4F4C-5172-9E9D-682A2D174884}']
    function get_HasBorder: Boolean; safecall;
    function get_HasTitleBar: Boolean; safecall;
    function get_IsAlwaysOnTop: Boolean; safecall;
    procedure put_IsAlwaysOnTop(value: Boolean); safecall;
    function get_IsMaximizable: Boolean; safecall;
    procedure put_IsMaximizable(value: Boolean); safecall;
    function get_IsMinimizable: Boolean; safecall;
    procedure put_IsMinimizable(value: Boolean); safecall;
    function get_IsModal: Boolean; safecall;
    procedure put_IsModal(value: Boolean); safecall;
    function get_IsResizable: Boolean; safecall;
    procedure put_IsResizable(value: Boolean); safecall;
    function get_State: Windowing_OverlappedPresenterState; safecall;
    procedure Maximize; safecall;
    procedure Minimize; safecall;
    procedure Restore; safecall;
    procedure SetBorderAndTitleBar(hasBorder: Boolean; hasTitleBar: Boolean); safecall;
  end;

  // Microsoft.UI.Windowing.ICompactOverlayPresenter
  IWUICompactOverlayPresenter = interface(IInspectable)
  ['{EFEB0812-6FC7-5B7D-BD92-CC8F9A6454C9}']
    function get_InitialSize: Integer; safecall;
    procedure put_InitialSize(value: Integer); safecall;
  end;

  // Microsoft.UI.Windowing.ICompactOverlayPresenterStatics
  IWUICompactOverlayPresenterStatics = interface(IInspectable)
  ['{EAB93186-4F6A-52F9-8C03-DA57A1522F6E}']
    function Create: IWUICompactOverlayPresenter; safecall;
  end;

/// Présentation de la fenêtre : normale, plein écran ou incrustée
procedure WUISetWindowMode(const AAppWindow: Windowing_IAppWindow; AMode: TWUIWindowMode;
  ACompactSize: TWUICompactSize = csMedium);
function WUIGetWindowMode(const AAppWindow: Windowing_IAppWindow): TWUIWindowMode;
/// Présentateur normal de la fenêtre, nil si elle est en plein écran ou incrustée
function WUIOverlapped(const AAppWindow: Windowing_IAppWindow): IWUIOverlappedPresenter;
/// Toujours au premier plan (fenêtre normale)
procedure WUISetAlwaysOnTop(const AAppWindow: Windowing_IAppWindow; AValue: Boolean);

/// Instance unique, native (Microsoft.Windows.AppLifecycle.AppInstance). À appeler en
/// tout début de programme, avant de créer la moindre fenêtre :
///   if not WUISingleInstance then Exit;
/// True : cette instance est la première, elle continue. False : une instance tourne
/// déjà ; son activation (ligne de commande) lui a été transmise et elle revient au
/// premier plan ; le programme doit se terminer. AKey : '' = chemin de l'exécutable.
/// Sans Windows App Runtime utilisable : True (pas d'instance unique)
function WUISingleInstance(const AKey: string = ''): Boolean;

var
  /// Instance principale : un autre lancement lui a transmis sa ligne de commande
  /// (arguments, sans le nom de l'exécutable). Appelée sur le fil de l'interface, après
  /// le retour de la fenêtre principale au premier plan
  WUIOnSecondInstance: TProc<string>;

implementation

uses
  System.Generics.Collections, Winapi.ApplicationModel, WinUI.Interop;

type
  // Microsoft.Windows.AppLifecycle.IAppActivationArguments
  IWUIAppActivationArguments = interface(IInspectable)
  ['{14F99EAF-1580-5062-BDC8-D5D1C31138FB}']
    function get_Kind: Integer; safecall;
    function get_Data: IInspectable; safecall;
  end;

  // System.EventHandler<AppActivationArguments> : IID calculé (interface paramétrée,
  // SHA-1 de pinterface({9de1c535-…};rc(Microsoft.Windows.AppLifecycle.AppActivationArguments;{14f99eaf-…})))
  IWUIActivatedHandler = interface(IUnknown)
  ['{37D74B33-9510-5748-B33D-4676EE2B48A7}']
    procedure Invoke(sender: IInspectable; args: IWUIAppActivationArguments); safecall;
  end;

  // Microsoft.Windows.AppLifecycle.IAppInstance. UnregisterKey et get_Key ne sont pas
  // appelées : déclarées seulement pour garder l'ordre de la vtable (de même pour
  // GetInstances dans IWUIAppInstanceStatics)
  IWUIAppInstance = interface(IInspectable)
  ['{75766AE4-0239-5A26-B9DA-D5BFC75A4866}']
    procedure UnregisterKey; safecall;
    function RedirectActivationToAsync(args: IWUIAppActivationArguments): IInspectable; safecall;
    function GetActivatedEventArgs: IWUIAppActivationArguments; safecall;
    function add_Activated(handler: IWUIActivatedHandler): EventRegistrationToken; safecall;
    procedure remove_Activated(token: EventRegistrationToken); safecall;
    function get_Key: HSTRING; safecall;
    function get_IsCurrent: Boolean; safecall;
    function get_ProcessId: Cardinal; safecall;
  end;

  // Microsoft.Windows.AppLifecycle.IAppInstanceStatics
  IWUIAppInstanceStatics = interface(IInspectable)
  ['{4F414B25-8330-5A9B-BBC1-8229D479649D}']
    function GetCurrent: IWUIAppInstance; safecall;
    function GetInstances: IInspectable; safecall;   // ordre de la vtable seulement
    function FindOrRegisterForKey(key: HSTRING): IWUIAppInstance; safecall;
  end;

  /// Activation transmise par un autre lancement : levée sur un fil du pool, d'où
  /// l'objet agile et le retour au fil de l'interface
  TWUIActivatedHandler = class(TInterfacedObject, IWUIActivatedHandler, IWUIAgileObject)
  public
    procedure Invoke(sender: IInspectable; args: IWUIAppActivationArguments); safecall;
  end;

const
  ACTIVATION_LAUNCH = 0;   // ExtendedActivationKind.Launch

var
  GMainInstance: IWUIAppInstance;
  GActivatedHandler: IWUIActivatedHandler;

function WUIOverlapped(const AAppWindow: Windowing_IAppWindow): IWUIOverlappedPresenter;
begin
  Result := nil;
  if AAppWindow <> nil then
    Supports(AAppWindow.Presenter, IWUIOverlappedPresenter, Result);
end;

procedure WUISetWindowMode(const AAppWindow: Windowing_IAppWindow; AMode: TWUIWindowMode;
  ACompactSize: TWUICompactSize);
var
  Factory: IInspectable;
begin
  if AAppWindow = nil then
    Exit;
  case AMode of
    wmNormal:
      AAppWindow.SetPresenter(Windowing_AppWindowPresenterKind.Overlapped);
    wmFullScreen:
      AAppWindow.SetPresenter(Windowing_AppWindowPresenterKind.FullScreen);
    wmCompactOverlay:
      begin
        // présentateur créé pour en choisir la taille (le genre seul donne la plus petite)
        if Succeeded(RoGetActivationFactory(TWindowsString('Microsoft.UI.Windowing.CompactOverlayPresenter'),
          IWUICompactOverlayPresenterStatics, Factory)) then
        begin
          var P := (Factory as IWUICompactOverlayPresenterStatics).Create;
          P.put_InitialSize(Ord(ACompactSize));
          AAppWindow.SetPresenter(P as Windowing_IAppWindowPresenter);
        end
        else
          AAppWindow.SetPresenter(Windowing_AppWindowPresenterKind.CompactOverlay);
      end;
  end;
end;

function WUIGetWindowMode(const AAppWindow: Windowing_IAppWindow): TWUIWindowMode;
begin
  Result := wmNormal;
  if (AAppWindow = nil) or (AAppWindow.Presenter = nil) then
    Exit;
  case AAppWindow.Presenter.Kind of
    Windowing_AppWindowPresenterKind.FullScreen: Result := wmFullScreen;
    Windowing_AppWindowPresenterKind.CompactOverlay: Result := wmCompactOverlay;
  end;
end;

procedure WUISetAlwaysOnTop(const AAppWindow: Windowing_IAppWindow; AValue: Boolean);
begin
  var P := WUIOverlapped(AAppWindow);
  if P <> nil then
    P.put_IsAlwaysOnTop(AValue);
end;

{ Instance unique }

// Arguments d'une activation par lancement (ligne de commande, sans l'exécutable)
function LaunchArguments(const AArgs: IWUIAppActivationArguments): string;
var
  L: Activation_ILaunchActivatedEventArgs;
begin
  Result := '';
  if (AArgs <> nil) and (AArgs.get_Kind = ACTIVATION_LAUNCH) and
    Supports(AArgs.get_Data, Activation_ILaunchActivatedEventArgs, L) then
    Result := Trim(WUITakeHString(L.Arguments));   // HSTRING renvoyé : libéré
  // application non packagée : ligne de commande complète, exécutable compris
  var First, Rest: string;
  if Result.StartsWith('"') then
  begin
    var Q := Pos('"', Result, 2);
    if Q = 0 then
      Exit;
    First := Copy(Result, 2, Q - 2);
    Rest := Copy(Result, Q + 1, MaxInt);
  end
  else
  begin
    var S := Pos(' ', Result);
    if S = 0 then
      S := Length(Result) + 1;
    First := Copy(Result, 1, S - 1);
    Rest := Copy(Result, S + 1, MaxInt);
  end;
  if SameText(ExpandFileName(First), ParamStr(0)) or SameText(ExtractFileName(First), ExtractFileName(ParamStr(0))) then
    Result := Trim(Rest);
end;

type
  /// Recherche de la fenêtre principale (EnumWindows)
  TWUIMainWindowSearch = record
    WinUI: HWND;   // première fenêtre WinUI visible de haut niveau
    Other: HWND;   // à défaut, première autre fenêtre visible de haut niveau
  end;
  PWUIMainWindowSearch = ^TWUIMainWindowSearch;

function FindMainWindowProc(Wnd: HWND; Param: LPARAM): BOOL; stdcall;
var
  Pid: DWORD;
  Cls: array[0..63] of Char;
  Search: PWUIMainWindowSearch;
begin
  Result := True;
  Search := PWUIMainWindowSearch(Param);
  GetWindowThreadProcessId(Wnd, Pid);
  if (Pid <> GetCurrentProcessId) or not IsWindowVisible(Wnd) or (GetWindow(Wnd, GW_OWNER) <> 0) then
    Exit;
  GetClassName(Wnd, Cls, Length(Cls));
  if string(Cls) = 'WinUIDesktopWin32WindowClass' then
  begin
    Search.WinUI := Wnd;
    Exit(False);
  end;
  if Search.Other = 0 then
    Search.Other := Wnd;
end;

// Fenêtre principale du processus : la première fenêtre WinUI visible de haut niveau ;
// sans fenêtre WinUI (application VCL avec des TWUIHost), la première fenêtre visible
// de haut niveau du processus (la fiche principale)
function MainWinUIWindow: HWND;
var
  Search: TWUIMainWindowSearch;
begin
  Search := Default(TWUIMainWindowSearch);
  EnumWindows(@FindMainWindowProc, LPARAM(@Search));
  if Search.WinUI <> 0 then
    Result := Search.WinUI
  else
    Result := Search.Other;
end;

procedure TWUIActivatedHandler.Invoke(sender: IInspectable; args: IWUIAppActivationArguments);
var
  Text: string;
begin
  try
    Text := LaunchArguments(args);
  except
    Text := '';
  end;
  // levé sur un fil du pool : retour au fil de l'interface
  WUIQueueToMain(
    procedure
    begin
      var W := MainWinUIWindow;
      if W <> 0 then
      begin
        if IsIconic(W) then
          ShowWindow(W, SW_RESTORE);
        SetForegroundWindow(W);
      end;
      if Assigned(WUIOnSecondInstance) then
        WUIOnSecondInstance(Text);
    end);
end;

function WUISingleInstance(const AKey: string): Boolean;
var
  Factory: IInspectable;
  Key: string;
begin
  // déjà appelée : cette instance est la principale (un seul gestionnaire Activated)
  if GMainInstance <> nil then
    Exit(True);
  Result := True;
  Key := AKey;
  if Key = '' then
    Key := LowerCase(ParamStr(0));
  try
    // runtime seulement : le mode DPI du processus n'est pas modifié (application VCL
    // possible) ; une application WinUI le règle à son démarrage
    WUIBootstrapRuntime;
    if Failed(RoGetActivationFactory(TWindowsString('Microsoft.Windows.AppLifecycle.AppInstance'),
      IWUIAppInstanceStatics, Factory)) then
      Exit;
    var Statics := Factory as IWUIAppInstanceStatics;
    var Inst := Statics.FindOrRegisterForKey(TWindowsString(Key));
    if Inst.get_IsCurrent then
    begin
      // première instance : elle écoute les lancements suivants
      GMainInstance := Inst;
      GActivatedHandler := TWUIActivatedHandler.Create;
      var Token := Inst.add_Activated(GActivatedHandler);
      // désabonnement à l'arrêt, runtime encore chargé : sinon AppInstance garde le
      // gestionnaire (fuite en fin de processus)
      WUIRegisterRuntimeShutdown(
        procedure
        begin
          try
            if GMainInstance <> nil then
              GMainInstance.remove_Activated(Token);
          except
            // runtime déjà arrêté : la référence est relâchée quand même
          end;
          GActivatedHandler := nil;
          GMainInstance := nil;
        end);
      Exit(True);
    end;
    // une instance tourne déjà : elle reçoit cette activation et peut passer au
    // premier plan (Windows n'y autorise que le processus qui a la main)
    AllowSetForegroundWindow(Inst.get_ProcessId);
    var Args := Statics.GetCurrent.GetActivatedEventArgs;
    WUIAwaitAsync(Inst.RedirectActivationToAsync(Args));
    Result := False;
  except
    Result := True;   // runtime absent ou refus : pas d'instance unique
  end;
end;

initialization

finalization
  // fin de processus : WinUI peut déjà être déchargé, rien n'est appelé
  Pointer(GActivatedHandler) := nil;
  Pointer(GMainInstance) := nil;
end.
