{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Fenêtrage : présentateurs d'AppWindow, instance     }
{   unique et activation (AppLifecycle)                 }
{                                                       }
{*******************************************************}

unit WinUI.Windowing;

// Fenêtrage natif du Windows App SDK :
//   - présentateurs d'AppWindow : fenêtre normale (OverlappedPresenter : toujours au
//     premier plan, redimensionnable, boutons Agrandir / Réduire), plein écran
//     (FullScreenPresenter) et incrustation « image dans l'image » (CompactOverlay) ;
//   - instance unique (Microsoft.Windows.AppLifecycle.AppInstance) : un second
//     lancement transmet son activation à l'instance déjà ouverte, qui revient au
//     premier plan ;
//   - activation (AppInstance.GetActivatedEventArgs) : lancement, ouverture d'un
//     fichier, lien d'un protocole (monappli:…), ouverture de session, clic sur une
//     notification, application fermée ou non ;
//   - enregistrement d'une application non packagée pour ces activations
//     (ActivationRegistrationManager) ; packagée (MSIX), c'est le manifeste qui les
//     déclare (Tools\msix\make-msix.ps1 -Protocols, -FileTypes) ;
//   - position et taille des fenêtres retrouvées d'une session à l'autre (AppWindow,
//     DisplayArea : fenêtre ramenée sur un écran présent).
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

  /// Façon dont l'application a été lancée ou réactivée (ExtendedActivationKind)
  TWUIActivationKind = (
    akLaunch,           // lancement ordinaire (menu Démarrer, raccourci, ligne de commande)
    akFile,             // ouverture d'un fichier d'un type enregistré
    akProtocol,         // lien d'un protocole enregistré (monappli:…)
    akStartup,          // ouverture de la session (démarrage enregistré)
    akNotification,     // clic sur une notification, l'application étant fermée
    akOther);           // autre activation du système (RawKind)

  /// Activation de l'application : WUIGetActivation, WUIOnActivated
  TWUIActivation = record
    Kind: TWUIActivationKind;
    /// akLaunch : arguments de la ligne de commande (sans l'exécutable) ;
    /// akNotification : argument de la notification (ou de son bouton)
    Arguments: string;
    /// akProtocol : adresse complète (monappli:commande?x=1)
    Uri: string;
    /// akFile : chemins complets des fichiers, et le verbe (open…)
    Files: TArray<string>;
    Verb: string;
    /// akStartup : identifiant passé à WUIRegisterStartup
    TaskId: string;
    /// ExtendedActivationKind du Windows App SDK
    RawKind: Integer;
  end;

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

/// Position, taille et état de la fenêtre, en texte à enregistrer : 'X,Y,Largeur,Hauteur'
/// en pixels de l'écran, suivi de ',max' si elle est agrandie. Agrandie, la position et
/// la taille sont celles de la fenêtre normale qu'elle retrouvera, si elle est suivie
/// (WUIRememberWindowPlacement) ; sinon, celles de la fenêtre agrandie
function WUIGetWindowPlacement(const AAppWindow: Windowing_IAppWindow): string;
/// Remet la fenêtre à APlacement (texte de WUIGetWindowPlacement), ramenée dans la zone
/// de travail de l'écran le plus proche (écran débranché, résolution changée) ; jamais
/// réduite. False : texte vide ou illisible, fenêtre inchangée
function WUISetWindowPlacement(const AAppWindow: Windowing_IAppWindow; const APlacement: string): Boolean;
/// Fenêtre retrouvée d'une session à l'autre : la remet à sa place enregistrée sous AKey
/// (True s'il y en avait une), puis la suit et l'enregistre quand elle est détruite. Dans
/// le registre de l'utilisateur, sous WUIPlacementRegistryKey. TWinUIForm.RememberPlacement
/// l'appelle pour une fiche
function WUIRememberWindowPlacement(const AAppWindow: Windowing_IAppWindow; const AKey: string): Boolean;

/// Instance unique, native (Microsoft.Windows.AppLifecycle.AppInstance). À appeler en
/// tout début de programme, avant de créer la moindre fenêtre :
///   if not WUISingleInstance then Exit;
/// True : cette instance est la première, elle continue. False : une instance tourne
/// déjà ; son activation (ligne de commande) lui a été transmise et elle revient au
/// premier plan ; le programme doit se terminer. AKey : '' = chemin de l'exécutable.
/// Sans Windows App Runtime utilisable : True (pas d'instance unique)
function WUISingleInstance(const AKey: string = ''): Boolean;

/// Activation de ce processus (AppInstance.GetActivatedEventArgs), lue une fois puis
/// gardée. À lire au démarrage (OnShow de la fiche principale…) pour ouvrir le fichier,
/// suivre le lien ou traiter la notification qui a lancé l'application. Sans Windows
/// App Runtime : akLaunch, arguments de la ligne de commande
function WUIGetActivation: TWUIActivation;

/// Application non packagée : liens AScheme:… ouverts par l'application (registre de
/// l'utilisateur, sans droits d'administrateur). ALogo : icône (fichier, ou « exe,index ») ;
/// '' : celle de l'exécutable. À appeler à l'installation ou à chaque démarrage (sans effet
/// s'il est déjà fait). Packagée (MSIX) : déclarer le protocole dans le manifeste
procedure WUIRegisterProtocol(const AScheme, ADisplayName: string; const ALogo: string = '');
procedure WUIUnregisterProtocol(const AScheme: string);
/// Application non packagée : fichiers d'extension AExtensions ('.ext') ouverts par
/// l'application (Ouvrir avec, double-clic si l'utilisateur la choisit). AVerbs : verbes
/// du menu contextuel (['open'] par défaut)
procedure WUIRegisterFileTypes(const AExtensions: array of string; const ADisplayName: string;
  const ALogo: string = ''); overload;
procedure WUIRegisterFileTypes(const AExtensions: array of string; const ADisplayName, ALogo: string;
  const AVerbs: array of string); overload;
procedure WUIUnregisterFileTypes(const AExtensions: array of string);
/// Application non packagée : lancée à l'ouverture de la session (Paramètres > Applications
/// > Démarrage), activation akStartup, TaskId = ATaskId
procedure WUIRegisterStartup(const ATaskId: string);
procedure WUIUnregisterStartup(const ATaskId: string);

var
  /// Instance principale : un autre lancement lui a transmis son activation (fichier,
  /// protocole, ligne de commande…). Appelée sur le fil de l'interface, après le retour
  /// de la fenêtre principale au premier plan
  WUIOnActivated: TProc<TWUIActivation>;
  /// Même chose, réduite aux arguments de la ligne de commande ('' pour une activation
  /// qui n'est pas un lancement) ; appelée après WUIOnActivated
  WUIOnSecondInstance: TProc<string>;
  /// Posé par WinUI.Media : enregistre l'application auprès d'AppNotificationManager.
  /// Une activation par notification ne se lit qu'après cet enregistrement
  WUIRegisterNotificationsProc: TProc;
  /// Clé du registre (HKEY_CURRENT_USER) des fenêtres retrouvées
  /// (WUIRememberWindowPlacement) ; '' : Software\WinUIForDelphi\Windows\<exécutable>.
  /// Application packagée : le registre de l'utilisateur est propre au package, effacé
  /// à sa désinstallation
  WUIPlacementRegistryKey: string;

implementation

uses
  System.Math, System.Generics.Collections, System.Win.ComObj, System.Win.Registry,
  Winapi.ApplicationModel, WinUI.Interop;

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

  // Microsoft.Windows.AppLifecycle.IActivationRegistrationManagerStatics : un tableau
  // WinRT est passé en (longueur, pointeur)
  IWUIActivationRegistrationManagerStatics = interface(IInspectable)
  ['{5AC4E92E-017B-5D68-8198-F68636AB99D3}']
    procedure RegisterForFileTypeActivation(supportedFileTypesLength: Cardinal; supportedFileTypes: PHSTRING;
      logo, displayName: HSTRING; supportedVerbsLength: Cardinal; supportedVerbs: PHSTRING; exePath: HSTRING); safecall;
    procedure RegisterForProtocolActivation(scheme, logo, displayName, exePath: HSTRING); safecall;
    procedure RegisterForStartupActivation(taskId, exePath: HSTRING); safecall;
    procedure UnregisterForFileTypeActivation(fileTypesLength: Cardinal; fileTypes: PHSTRING; exePath: HSTRING); safecall;
    procedure UnregisterForProtocolActivation(scheme, exePath: HSTRING); safecall;
    procedure UnregisterForStartupActivation(taskId: HSTRING); safecall;
  end;

  // Windows.ApplicationModel.Activation.IProtocolActivatedEventArgs (absente de la RTL)
  IWUIProtocolActivatedEventArgs = interface(IInspectable)
  ['{6095F4DD-B7C0-46AB-81FE-D90F36D00D24}']
    function get_Uri: IUriRuntimeClass; safecall;
  end;

  // Windows.ApplicationModel.Activation.IStartupTaskActivatedEventArgs
  IWUIStartupTaskActivatedEventArgs = interface(IInspectable)
  ['{03B11A58-5276-4D91-8621-54611864D5FA}']
    function get_TaskId: HSTRING; safecall;
  end;

  // Microsoft.Windows.AppNotifications.IAppNotificationActivatedEventArgs
  IWUIAppNotificationArgs = interface(IInspectable)
  ['{7A8AFAF9-31CB-51D5-82BE-DB6BD5878B77}']
    function get_Argument: HSTRING; safecall;
  end;

  /// Activation transmise par un autre lancement : levée sur un fil du pool, d'où
  /// l'objet agile et le retour au fil de l'interface
  TWUIActivatedHandler = class(TInterfacedObject, IWUIActivatedHandler, IWUIAgileObject)
  public
    procedure Invoke(sender: IInspectable; args: IWUIAppActivationArguments); safecall;
  end;

const
  // ExtendedActivationKind
  ACTIVATION_LAUNCH = 0;
  ACTIVATION_FILE = 3;
  ACTIVATION_PROTOCOL = 4;
  ACTIVATION_STARTUP = 1020;
  ACTIVATION_APPNOTIFICATION = 5001;
  // ligne de commande d'un lancement par clic sur une notification (activateur COM)
  NOTIFICATION_LAUNCH = '----AppNotificationActivated:';

var
  GMainInstance: IWUIAppInstance;
  GActivatedHandler: IWUIActivatedHandler;
  GActivation: TWUIActivation;
  GActivationRead: Boolean;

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

// Activation lue dans les arguments du Windows App SDK
function ActivationOf(const AArgs: IWUIAppActivationArguments): TWUIActivation;
var
  F: Activation_IFileActivatedEventArgs;
  P: IWUIProtocolActivatedEventArgs;
  S: IWUIStartupTaskActivatedEventArgs;
  N: IWUIAppNotificationArgs;
begin
  Result := Default(TWUIActivation);
  if AArgs = nil then
    Exit;   // akLaunch
  Result.RawKind := AArgs.get_Kind;
  var Data := AArgs.get_Data;
  case Result.RawKind of
    ACTIVATION_LAUNCH:
      Result.Arguments := LaunchArguments(AArgs);
    ACTIVATION_FILE:
      begin
        Result.Kind := akFile;
        if Supports(Data, Activation_IFileActivatedEventArgs, F) then
        begin
          Result.Verb := WUITakeHString(F.Verb);
          var Items := F.Files;
          if Items <> nil then
            for var I := 0 to Integer(Items.Size) - 1 do
              Result.Files := Result.Files + [WUITakeHString(Items.GetAt(I).Path)];
        end;
      end;
    ACTIVATION_PROTOCOL:
      begin
        Result.Kind := akProtocol;
        if Supports(Data, IWUIProtocolActivatedEventArgs, P) and (P.get_Uri <> nil) then
          Result.Uri := WUITakeHString(P.get_Uri.RawUri);
      end;
    ACTIVATION_STARTUP:
      begin
        Result.Kind := akStartup;
        if Supports(Data, IWUIStartupTaskActivatedEventArgs, S) then
          Result.TaskId := WUITakeHString(S.get_TaskId);
      end;
    ACTIVATION_APPNOTIFICATION:
      begin
        Result.Kind := akNotification;
        if Supports(Data, IWUIAppNotificationArgs, N) then
          Result.Arguments := WUITakeHString(N.get_Argument);
      end;
  else
    Result.Kind := akOther;
  end;
end;

// Sans Windows App Runtime : la ligne de commande
function CommandLineActivation: TWUIActivation;
begin
  Result := Default(TWUIActivation);
  for var I := 1 to ParamCount do
    if I = 1 then
      Result.Arguments := ParamStr(I)
    else
      Result.Arguments := Result.Arguments + ' ' + ParamStr(I);
end;

function WUIGetActivation: TWUIActivation;
var
  Factory: IInspectable;
begin
  if GActivationRead then
    Exit(GActivation);
  GActivation := CommandLineActivation;
  try
    // lancé par une notification : son argument n'arrive qu'à l'enregistrement auprès
    // d'AppNotificationManager (activateur COM), sinon GetActivatedEventArgs attendrait
    if Pos(NOTIFICATION_LAUNCH, string(GetCommandLine)) > 0 then
    begin
      if not Assigned(WUIRegisterNotificationsProc) then
      begin
        GActivation := Default(TWUIActivation);
        GActivation.Kind := akNotification;
        GActivation.RawKind := ACTIVATION_APPNOTIFICATION;
        GActivationRead := True;
        Exit(GActivation);
      end;
      WUIRegisterNotificationsProc();
    end;
    WUIBootstrapRuntime;
    if Succeeded(RoGetActivationFactory(TWindowsString('Microsoft.Windows.AppLifecycle.AppInstance'),
      IWUIAppInstanceStatics, Factory)) then
      GActivation := ActivationOf((Factory as IWUIAppInstanceStatics).GetCurrent.GetActivatedEventArgs);
  except
    // runtime absent : la ligne de commande
  end;
  GActivationRead := True;
  Result := GActivation;
end;

{ Enregistrement (application non packagée) }

function RegistrationManager: IWUIActivationRegistrationManagerStatics;
var
  Factory: IInspectable;
begin
  if WUIIsPackaged then
    raise Exception.Create('Application packagée (MSIX) : protocoles, types de fichiers et ' +
      'démarrage se déclarent dans le manifeste (Tools\msix\make-msix.ps1 -Protocols, -FileTypes)');
  WUIBootstrapRuntime;
  OleCheck(RoGetActivationFactory(TWindowsString('Microsoft.Windows.AppLifecycle.ActivationRegistrationManager'),
    IWUIActivationRegistrationManagerStatics, Factory));
  Result := Factory as IWUIActivationRegistrationManagerStatics;
end;

function Logo(const ALogo: string): string;
begin
  Result := ALogo;
  if Result = '' then
    Result := ParamStr(0) + ',0';
end;

type
  /// Tableau de HSTRING passé à WinRT, libéré à la destruction
  THStrings = record
    Items: TArray<HSTRING>;
    constructor Create(const AValues: array of string);
    procedure Free;
    function Ptr: PHSTRING;
  end;

constructor THStrings.Create(const AValues: array of string);
begin
  SetLength(Items, Length(AValues));
  for var I := 0 to High(AValues) do
    OleCheck(WindowsCreateString(PChar(AValues[I]), Length(AValues[I]), Items[I]));
end;

procedure THStrings.Free;
begin
  for var H in Items do
    WindowsDeleteString(H);
  Items := nil;
end;

function THStrings.Ptr: PHSTRING;
begin
  if Items = nil then
    Result := nil
  else
    Result := @Items[0];
end;

procedure WUIRegisterProtocol(const AScheme, ADisplayName, ALogo: string);
begin
  RegistrationManager.RegisterForProtocolActivation(TWindowsString(AScheme), TWindowsString(Logo(ALogo)),
    TWindowsString(ADisplayName), TWindowsString(ParamStr(0)));
end;

procedure WUIUnregisterProtocol(const AScheme: string);
begin
  RegistrationManager.UnregisterForProtocolActivation(TWindowsString(AScheme), TWindowsString(ParamStr(0)));
end;

procedure WUIRegisterFileTypes(const AExtensions: array of string; const ADisplayName, ALogo: string);
begin
  WUIRegisterFileTypes(AExtensions, ADisplayName, ALogo, ['open']);
end;

procedure WUIRegisterFileTypes(const AExtensions: array of string; const ADisplayName, ALogo: string;
  const AVerbs: array of string);
begin
  var M := RegistrationManager;
  var Types := THStrings.Create(AExtensions);
  var Verbs := THStrings.Create(AVerbs);
  try
    M.RegisterForFileTypeActivation(Length(Types.Items), Types.Ptr, TWindowsString(Logo(ALogo)),
      TWindowsString(ADisplayName), Length(Verbs.Items), Verbs.Ptr, TWindowsString(ParamStr(0)));
  finally
    Types.Free;
    Verbs.Free;
  end;
end;

procedure WUIUnregisterFileTypes(const AExtensions: array of string);
begin
  var M := RegistrationManager;
  var Types := THStrings.Create(AExtensions);
  try
    M.UnregisterForFileTypeActivation(Length(Types.Items), Types.Ptr, TWindowsString(ParamStr(0)));
  finally
    Types.Free;
  end;
end;

procedure WUIRegisterStartup(const ATaskId: string);
begin
  RegistrationManager.RegisterForStartupActivation(TWindowsString(ATaskId), TWindowsString(ParamStr(0)));
end;

procedure WUIUnregisterStartup(const ATaskId: string);
begin
  RegistrationManager.UnregisterForStartupActivation(TWindowsString(ATaskId));
end;

procedure TWUIActivatedHandler.Invoke(sender: IInspectable; args: IWUIAppActivationArguments);
var
  Act: TWUIActivation;
begin
  try
    Act := ActivationOf(args);
  except
    Act := Default(TWUIActivation);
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
      if Assigned(WUIOnActivated) then
        WUIOnActivated(Act);
      if Assigned(WUIOnSecondInstance) then
        if Act.Kind = akLaunch then
          WUIOnSecondInstance(Act.Arguments)
        else
          WUIOnSecondInstance('');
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

{ Position des fenêtres }

type
  // Microsoft.UI.Windowing.IDisplayAreaStatics
  IWUIDisplayAreaStatics = interface(IInspectable)
  ['{02AB4926-211E-5D49-8E4B-2AF193DAED09}']
    function get_Primary: Windowing_IDisplayArea; safecall;
    function CreateWatcher: IInspectable; safecall;
    function FindAll: IInspectable; safecall;
    function GetFromWindowId(windowId: WindowId; fallback: Integer): Windowing_IDisplayArea; safecall;
    function GetFromPoint(point: PointInt32; fallback: Integer): Windowing_IDisplayArea; safecall;
    function GetFromRect(rect: RectInt32; fallback: Integer): Windowing_IDisplayArea; safecall;
  end;

  /// Fenêtre suivie : dernière position et taille de la fenêtre normale (Changed, sur le
  /// fil de l'interface), enregistrées quand la fenêtre est détruite
  TWUIPlacementTracker = class(TInterfacedObject, TypedEventHandler_2__Windowing_IAppWindow__Windowing_IAppWindowChangedEventArgs,
    IWUIAgileObject)
  private
    FKey: string;
    FId: UInt64;
    FNormal: RectInt32;
    FHasNormal: Boolean;
    FMaximized: Boolean;
    procedure Update(const AAppWindow: Windowing_IAppWindow);
    function Placement: string;
  public
    procedure Invoke(sender: Windowing_IAppWindow; args: Windowing_IAppWindowChangedEventArgs); safecall;
  end;

  TWUIPlacementDestroying = class(TInterfacedObject, TypedEventHandler_2__Windowing_IAppWindow__IInspectable,
    IWUIAgileObject)
  private
    FTracker: TWUIPlacementTracker;
    FTrackerRef: IInterface;
  public
    procedure Invoke(sender: Windowing_IAppWindow; args: IInspectable); safecall;
  end;

const
  DISPLAYAREA_NEAREST = 2;   // DisplayAreaFallback.Nearest
  PLACEMENT_MAX = 'max';

var
  // fenêtres suivies, par WindowId
  GTrackers: TDictionary<UInt64, TWUIPlacementTracker>;

function PlacementKey: string;
begin
  Result := WUIPlacementRegistryKey;
  if Result = '' then
    Result := 'Software\WinUIForDelphi\Windows\' + ChangeFileExt(ExtractFileName(ParamStr(0)), '');
end;

function PlacementText(const R: RectInt32; AMaximized: Boolean): string;
begin
  Result := Format('%d,%d,%d,%d', [R.X, R.Y, R.Width, R.Height]);
  if AMaximized then
    Result := Result + ',' + PLACEMENT_MAX;
end;

function CurrentRect(const AAppWindow: Windowing_IAppWindow): RectInt32;
begin
  var P := AAppWindow.Position;
  var S := AAppWindow.Size;
  Result.X := P.X;
  Result.Y := P.Y;
  Result.Width := S.Width;
  Result.Height := S.Height;
end;

function IsMaximized(const AAppWindow: Windowing_IAppWindow): Boolean;
begin
  var P := WUIOverlapped(AAppWindow);
  Result := (P <> nil) and (P.get_State = Windowing_OverlappedPresenterState.Maximized);
end;

procedure TWUIPlacementTracker.Update(const AAppWindow: Windowing_IAppWindow);
begin
  // plein écran, incrustation, fenêtre réduite : la place de la fenêtre normale reste
  var P := WUIOverlapped(AAppWindow);
  if (P = nil) or not AAppWindow.IsVisible then
    Exit;
  case P.get_State of
    Windowing_OverlappedPresenterState.Restored:
      begin
        FNormal := CurrentRect(AAppWindow);
        FHasNormal := True;
        FMaximized := False;
      end;
    Windowing_OverlappedPresenterState.Maximized:
      FMaximized := True;
  end;
end;

function TWUIPlacementTracker.Placement: string;
begin
  if FHasNormal then
    Result := PlacementText(FNormal, FMaximized)
  else
    Result := '';
end;

procedure TWUIPlacementTracker.Invoke(sender: Windowing_IAppWindow; args: Windowing_IAppWindowChangedEventArgs);
begin
  try
    if args.DidPositionChange or args.DidSizeChange or args.DidPresenterChange or args.DidVisibilityChange then
      Update(sender);
  except
    // fenêtre en cours de destruction
  end;
end;

procedure TWUIPlacementDestroying.Invoke(sender: Windowing_IAppWindow; args: IInspectable);
begin
  try
    var S := FTracker.Placement;
    if (S <> '') and (FTracker.FKey <> '') then
    begin
      var R := TRegistry.Create(KEY_WRITE);
      try
        R.RootKey := HKEY_CURRENT_USER;
        if R.OpenKey(PlacementKey, True) then
          R.WriteString(FTracker.FKey, S);
      finally
        R.Free;
      end;
    end;
    if GTrackers <> nil then
      GTrackers.Remove(FTracker.FId);
  except
    // fermeture : rien ne doit l'interrompre
  end;
end;

function WUIGetWindowPlacement(const AAppWindow: Windowing_IAppWindow): string;
var
  T: TWUIPlacementTracker;
begin
  Result := '';
  if AAppWindow = nil then
    Exit;
  if (GTrackers <> nil) and GTrackers.TryGetValue(AAppWindow.Id.Value, T) then
  begin
    T.Update(AAppWindow);
    Result := T.Placement;
    if Result <> '' then
      Exit;
  end;
  Result := PlacementText(CurrentRect(AAppWindow), IsMaximized(AAppWindow));
end;

function WUISetWindowPlacement(const AAppWindow: Windowing_IAppWindow; const APlacement: string): Boolean;
var
  R: RectInt32;
  Factory: IInspectable;
begin
  Result := False;
  if AAppWindow = nil then
    Exit;
  var Parts := APlacement.Split([',']);
  if (Length(Parts) < 4) or not TryStrToInt(Parts[0].Trim, R.X) or not TryStrToInt(Parts[1].Trim, R.Y)
    or not TryStrToInt(Parts[2].Trim, R.Width) or not TryStrToInt(Parts[3].Trim, R.Height)
    or (R.Width <= 0) or (R.Height <= 0) then
    Exit;
  var Maximized := (Length(Parts) > 4) and SameText(Parts[4].Trim, PLACEMENT_MAX);
  // écran le plus proche de la place enregistrée : la fenêtre y tient entière
  if Succeeded(RoGetActivationFactory(TWindowsString('Microsoft.UI.Windowing.DisplayArea'),
    IWUIDisplayAreaStatics, Factory)) then
  begin
    var Area := (Factory as IWUIDisplayAreaStatics).GetFromRect(R, DISPLAYAREA_NEAREST);
    if Area <> nil then
    begin
      var W := Area.WorkArea;
      R.Width := Min(R.Width, W.Width);
      R.Height := Min(R.Height, W.Height);
      R.X := EnsureRange(R.X, W.X, W.X + W.Width - R.Width);
      R.Y := EnsureRange(R.Y, W.Y, W.Y + W.Height - R.Height);
    end;
  end;
  var P := WUIOverlapped(AAppWindow);
  // agrandie : remise à l'état normal avant de la placer, la place devient celle qu'elle
  // retrouvera
  if (P <> nil) and (P.get_State <> Windowing_OverlappedPresenterState.Restored) then
    P.Restore;
  AAppWindow.MoveAndResize(R);
  if Maximized and (P <> nil) then
    P.Maximize;
  Result := True;
end;

function WUIRememberWindowPlacement(const AAppWindow: Windowing_IAppWindow; const AKey: string): Boolean;
var
  T: TWUIPlacementTracker;
begin
  Result := False;
  if AAppWindow = nil then
    Exit;
  var Saved := '';
  var Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly(PlacementKey) and Reg.ValueExists(AKey) then
      Saved := Reg.ReadString(AKey);
  finally
    Reg.Free;
  end;
  if Saved <> '' then
    Result := WUISetWindowPlacement(AAppWindow, Saved);
  var Id := AAppWindow.Id.Value;
  if GTrackers = nil then
    GTrackers := TDictionary<UInt64, TWUIPlacementTracker>.Create;
  if GTrackers.TryGetValue(Id, T) then
  begin
    T.FKey := AKey;   // déjà suivie : nouvelle clé
    Exit;
  end;
  T := TWUIPlacementTracker.Create;
  T.FKey := AKey;
  T.FId := Id;
  var Destroying := TWUIPlacementDestroying.Create;
  Destroying.FTracker := T;
  Destroying.FTrackerRef := T;   // le suivi vit autant que la fenêtre
  T.Update(AAppWindow);
  GTrackers.Add(Id, T);
  AAppWindow.add_Changed(T);
  AAppWindow.add_Destroying(Destroying);
end;

initialization

finalization
  // fin de processus : WinUI peut déjà être déchargé, rien n'est appelé
  Pointer(GActivatedHandler) := nil;
  Pointer(GMainInstance) := nil;
  // suivis gardés par leurs fenêtres (Destroying) : le dictionnaire seul est libéré
  FreeAndNil(GTrackers);
end.
