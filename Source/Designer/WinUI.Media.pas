{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Média : lecteur vidéo / audio,                      }
{   notifications Windows                               }
{                                                       }
{*******************************************************}

unit WinUI.Media;

// TWUIMediaPlayer   MediaPlayerElement : vidéo ou son, avec la barre de lecture native
// TWUINotification  notification Windows (AppNotification du Windows App SDK),
//                   affichée dans le centre de notifications

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Graphics,
  Vcl.Controls,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  WinUI.Controls,
  WinUI.Extras;

type
  // ---------------------------------------------------------------- MediaPlayer
  TWUIMediaErrorEvent = procedure(Sender: TObject; const ErrorMessage: string) of object;

  /// Lecteur vidéo / audio (MediaPlayerElement). Source : adresse http(s), ms-appx
  /// ou chemin de fichier (relatif : dossier de l'exe). Les événements du lecteur
  /// arrivent sur un autre thread : ils sont relayés sur le thread principal.
  TWUIMediaPlayer = class(TWUIControl)
  private
    FSource: string;
    FAutoPlay: Boolean;
    FTransportEnabled: Boolean;
    FStretch: TWUIImageStretch;
    FIsLoopingEnabled: Boolean;
    FIsMuted: Boolean;
    FVolume: Double;
    FPlayer: IInspectable;     // MediaPlayer dont les événements sont suivis
    // abonnements à FPlayer (MediaOpened, MediaEnded, MediaFailed), retirés par UnhookPlayer
    FPlayerTokens: array[0..2] of EventRegistrationToken;
    FOnMediaOpened: TNotifyEvent;
    FOnMediaEnded: TNotifyEvent;
    FOnMediaFailed: TWUIMediaErrorEvent;
    procedure SetSource(const Value: string);
    procedure SetAutoPlay(const Value: Boolean);
    procedure SetTransportEnabled(const Value: Boolean);
    procedure SetStretch(const Value: TWUIImageStretch);
    procedure SetIsLoopingEnabled(const Value: Boolean);
    procedure SetIsMuted(const Value: Boolean);
    procedure SetVolume(const Value: Double);
    function IsVolumeStored: Boolean;
    function GetPosition: Double;
    procedure SetPosition(const Value: Double);
    function GetNaturalDuration: Double;
    function GetMediaPlayer: Playback_IMediaPlayer;
    function GetTransportControls: IFrameworkElement;
    procedure ApplySource;
    procedure ApplyPlayerSettings;
    procedure HookPlayer;
    procedure UnhookPlayer;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure SavePeerState; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
  public
    constructor Create(AOwner: TComponent); override;
    procedure DetachPeer; override;
    procedure Play;
    procedure Pause;
    /// Arrête la lecture et revient au début
    procedure Stop;
    /// Lecteur natif (MediaPlayer) : CurrentState, PlaybackRate, PlaybackSession…
    /// nil tant que la fenêtre n'est pas affichée ou sans Source
    property MediaPlayer: Playback_IMediaPlayer read GetMediaPlayer;
    /// Durée du média, en secondes (0 tant qu'il n'est pas ouvert)
    property NaturalDuration: Double read GetNaturalDuration;
    /// Barre de lecture native (MediaTransportControls), nil tant que la fenêtre
    /// n'est pas affichée (OnShow). Ex. : TransportControls.MaxWidth := Infinity
    /// (la barre est limitée à 720 px par le style WinUI)
    property TransportControls: IFrameworkElement read GetTransportControls;
    /// Position de lecture, en secondes
    property Position: Double read GetPosition write SetPosition;
  published
    /// Lecture dès l'ouverture du média
    property AutoPlay: Boolean read FAutoPlay write SetAutoPlay default False;
    property IsLoopingEnabled: Boolean read FIsLoopingEnabled write SetIsLoopingEnabled default False;
    property IsMuted: Boolean read FIsMuted write SetIsMuted default False;
    property Stretch: TWUIImageStretch read FStretch write SetStretch default isUniform;
    /// Barre de lecture native affichée
    property AreTransportControlsEnabled: Boolean read FTransportEnabled write SetTransportEnabled default True;
    /// Adresse http(s) ou ms-appx, ou chemin de fichier (relatif : dossier de l'exe)
    property Source: string read FSource write SetSource;
    /// Volume, de 0 à 1
    property Volume: Double read FVolume write SetVolume stored IsVolumeStored;
    property OnMediaEnded: TNotifyEvent read FOnMediaEnded write FOnMediaEnded;
    property OnMediaFailed: TWUIMediaErrorEvent read FOnMediaFailed write FOnMediaFailed;
    property OnMediaOpened: TNotifyEvent read FOnMediaOpened write FOnMediaOpened;
  end;

  // ---------------------------------------------------------------- Notification
  /// ButtonIndex : -1 pour un clic sur la notification, sinon le bouton (Buttons)
  TWUINotificationEvent = procedure(Sender: TObject; ButtonIndex: Integer;
    const Argument: string) of object;

  /// Notification Windows (toast) du Windows App SDK. À l'exécution, l'application
  /// s'enregistre auprès du système à la création du composant et se désenregistre
  /// à sa destruction. OnActivated : clic sur la notification ou sur un bouton,
  /// l'application ouverte ou fermée (Windows la lance alors : OnActivated suit le
  /// chargement de la fiche).
  TWUINotification = class(TComponent)
  private
    FTitle: string;
    FMessage: string;
    FArgument: string;
    FButtons: TStrings;
    FOnActivated: TWUINotificationEvent;
    FId: Integer;            // reconnaît ses notifications (argument « c=<FId>; »)
    procedure SetButtons(const Value: TStrings);
    procedure EnsureRegistered;
    procedure Activated(AButton: Integer; const AArgument: string);
    function PayloadXml(const ATitle, AMessage: string): string;
  protected
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Affiche la notification (Title, Message, Buttons)
    procedure Show; overload;
    procedure Show(const ATitle, AMessage: string); overload;
    /// Retire du centre de notifications celles de l'application
    procedure RemoveAll;
  published
    /// Texte rendu par OnActivated (paramètre de lancement de la notification)
    property Argument: string read FArgument write FArgument;
    /// Boutons de la notification (5 au plus)
    property Buttons: TStrings read FButtons write SetButtons;
    property Message: string read FMessage write FMessage;
    property Title: string read FTitle write FTitle;
    property OnActivated: TWUINotificationEvent read FOnActivated write FOnActivated;
  end;

  // ---------------------------------------------------------------- Badge
  /// Symboles de pastille (BadgeNotificationGlyph)
  TWUIBadgeNotificationGlyph = (bgNone, bgActivity, bgAlarm, bgAlert, bgAttention, bgAvailable,
    bgAway, bgBusy, bgError, bgNewMessage, bgPaused, bgPlaying, bgUnavailable);

  /// Pastille sur l'icône de l'application dans la barre des tâches
  /// (BadgeNotificationManager du Windows App SDK) : un nombre ou un symbole.
  /// Application packagée (MSIX) seulement : sans identité de package, les
  /// méthodes lèvent E_ILLEGAL_METHOD_CALL (voir IsSupported).
  TWUIBadgeNotification = class(TComponent)
  public
    /// True si le processus a une identité de package (pastille possible)
    class function IsSupported: Boolean;
    /// Nombre affiché sur l'icône (0 : retire la pastille)
    procedure SetBadgeAsCount(ACount: Cardinal);
    procedure SetBadgeAsGlyph(AGlyph: TWUIBadgeNotificationGlyph);
    procedure ClearBadge;
  end;

implementation

uses
  WinUI.Controls.Base,   // expansion inline de TWUIControl.IsLive (sinon H2443)
  WinUI.Windowing,
  System.Math,
  System.StrUtils,
  System.IOUtils,
  System.Generics.Collections,
  System.Win.WinRT,
  System.Win.ComObj,
  Winapi.ShLwApi,
  Winapi.Foundation,
  Winapi.Media,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.Media,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop;

const
  clMediaBack       = TColor($202020);
  clMediaBar        = TColor($2C2C2C);
  clMediaText       = TColor($C8C8C8);

  TICKS_PER_SECOND = 10000000;   // TimeSpan : unités de 100 ns

type
  TPlayerEventHandler = class(TInterfacedObject, TypedEventHandler_2__Playback_IMediaPlayer__IInspectable)
  private
    FProc: TProc;
  public
    constructor Create(const AProc: TProc);
    procedure Invoke(sender: Playback_IMediaPlayer; args: IInspectable); safecall;
  end;

  TPlayerFailedHandler = class(TInterfacedObject,
    TypedEventHandler_2__Playback_IMediaPlayer__Playback_IMediaPlayerFailedEventArgs)
  private
    FProc: TProc<string>;
  public
    constructor Create(const AProc: TProc<string>);
    procedure Invoke(sender: Playback_IMediaPlayer; args: Playback_IMediaPlayerFailedEventArgs); safecall;
  end;

// Les événements du MediaPlayer arrivent sur un thread du système
constructor TPlayerEventHandler.Create(const AProc: TProc);
begin
  inherited Create;
  FProc := AProc;
end;

procedure TPlayerEventHandler.Invoke(sender: Playback_IMediaPlayer; args: IInspectable);
var
  P: TProc;
begin
  P := FProc;
  WUIQueueToMain(
    procedure
    begin
      try P; except on E: Exception do WUIShowException(E); end;
    end);
end;

constructor TPlayerFailedHandler.Create(const AProc: TProc<string>);
begin
  inherited Create;
  FProc := AProc;
end;

procedure TPlayerFailedHandler.Invoke(sender: Playback_IMediaPlayer; args: Playback_IMediaPlayerFailedEventArgs);
var
  P: TProc<string>;
  Msg: string;
begin
  P := FProc;
  Msg := '';
  if args <> nil then
    Msg := WUIHStr(args.get_ErrorMessage);
  WUIQueueToMain(
    procedure
    begin
      try P(Msg); except on E: Exception do WUIShowException(E); end;
    end);
end;

// Chemin de fichier → URI file: (relatif : à côté de l'exe) ; une adresse (http:,
// ms-appx:…) est gardée. UrlCreateFromPath échappe #, %, espaces… et traite les
// chemins réseau (\\serveur\partage → file://serveur/partage).
function MediaUri(const AURL: string): string;
var
  Path: string;
  Buf: array[0..2083] of Char;   // INTERNET_MAX_URL_LENGTH
  Len: DWORD;
begin
  if (Pos('://', AURL) > 0) or StartsText('ms-', AURL) then
    Exit(AURL);
  Path := AURL;
  if TPath.IsRelativePath(Path) then
    Path := TPath.Combine(ExtractFilePath(ParamStr(0)), Path);
  Path := ExpandFileName(Path);
  Len := Length(Buf);
  if Succeeded(UrlCreateFromPath(PChar(Path), Buf, @Len, 0)) then
    Result := Buf
  else
    Result := 'file:///' + ReplaceStr(Path, '\', '/');
end;

{ TWUIMediaPlayer }

constructor TWUIMediaPlayer.Create(AOwner: TComponent);
begin
  inherited;
  FTransportEnabled := True;
  FStretch := isUniform;
  FVolume := 1;
  SetBounds(0, 0, 480, 270);
end;

function TWUIMediaPlayer.XamlTag: string;
begin
  Result := 'MediaPlayerElement';
end;

procedure TWUIMediaPlayer.WriteXamlAttributes(SB: TStringBuilder);
begin
  AttrBool(SB, 'AreTransportControlsEnabled', FTransportEnabled);
  if FAutoPlay then
    AttrBool(SB, 'AutoPlay', True);
  if FStretch <> isUniform then
    Attr(SB, 'Stretch', WUIStretchNames[FStretch]);
end;

procedure TWUIMediaPlayer.PeerCreated;
begin
  FPlayer := nil;
  ApplySource;
end;

// Le son s'arrête avec la fenêtre, et le lecteur libère tout de suite le fichier ou
// le flux réseau (sans attendre la libération de l'arbre XAML)
procedure TWUIMediaPlayer.DetachPeer;
var
  E: IMediaPlayerElement;
  P: Playback_IMediaPlayer;
begin
  if IsLive and Supports(Peer, IMediaPlayerElement, E) then
    try
      P := E.MediaPlayer;
      if P <> nil then
        P.Pause;
      E.Source := nil;
    except
      // élément déjà détruit avec la fenêtre
    end;
  UnhookPlayer;
  inherited;
end;

// Le MediaPlayer natif peut survivre au composant (pipeline média, ou abandonné à la
// fin de l'application) : il ne doit plus garder nos gestionnaires
procedure TWUIMediaPlayer.UnhookPlayer;
var
  P: Playback_IMediaPlayer;
begin
  if Supports(FPlayer, Playback_IMediaPlayer, P) then
    try
      if FPlayerTokens[0].Value <> 0 then
        P.remove_MediaOpened(FPlayerTokens[0]);
      if FPlayerTokens[1].Value <> 0 then
        P.remove_MediaEnded(FPlayerTokens[1]);
      if FPlayerTokens[2].Value <> 0 then
        P.remove_MediaFailed(FPlayerTokens[2]);
    except
      // lecteur déjà détruit : le témoin de vie suffit
    end;
  for var I := Low(FPlayerTokens) to High(FPlayerTokens) do
    FPlayerTokens[I].Value := 0;
  FPlayer := nil;
end;

procedure TWUIMediaPlayer.SavePeerState;
begin
end;

procedure TWUIMediaPlayer.ApplySource;
var
  E: IMediaPlayerElement;
begin
  E := Peer as IMediaPlayerElement;
  if FSource = '' then
  begin
    E.Source := nil;
    Exit;
  end;
  E.Source := TCore_MediaSource.CreateFromUri(TUri.CreateUri(TWindowsString(MediaUri(FSource))))
    as Playback_IMediaPlaybackSource;
  // le MediaPlayer est créé par l'élément au premier Source
  HookPlayer;
  ApplyPlayerSettings;
end;

procedure TWUIMediaPlayer.HookPlayer;
var
  P: Playback_IMediaPlayer;
  A: IWUIAlive;
begin
  P := (Peer as IMediaPlayerElement).MediaPlayer;
  if (P = nil) or (IInspectable(P) = FPlayer) then
    Exit;
  UnhookPlayer;   // lecteur précédent
  FPlayer := P;
  A := Alive;
  FPlayerTokens[0] := P.add_MediaOpened(TPlayerEventHandler.Create(
    procedure
    begin
      if A.IsAlive and Assigned(FOnMediaOpened) then
        FOnMediaOpened(Self);
    end));
  FPlayerTokens[1] := P.add_MediaEnded(TPlayerEventHandler.Create(
    procedure
    begin
      if A.IsAlive and Assigned(FOnMediaEnded) then
        FOnMediaEnded(Self);
    end));
  FPlayerTokens[2] := P.add_MediaFailed(TPlayerFailedHandler.Create(
    procedure(Msg: string)
    begin
      if A.IsAlive and Assigned(FOnMediaFailed) then
        FOnMediaFailed(Self, Msg);
    end));
end;

procedure TWUIMediaPlayer.ApplyPlayerSettings;
var
  P: Playback_IMediaPlayer;
begin
  P := (Peer as IMediaPlayerElement).MediaPlayer;
  if P = nil then
    Exit;
  P.IsLoopingEnabled := FIsLoopingEnabled;
  P.IsMuted := FIsMuted;
  P.Volume := FVolume;
end;

procedure TWUIMediaPlayer.SetSource(const Value: string);
begin
  FSource := Value;
  if IsLive then
    ApplySource
  else
    Invalidate;
end;

procedure TWUIMediaPlayer.SetAutoPlay(const Value: Boolean);
begin
  FAutoPlay := Value;
  if IsLive then
    (Peer as IMediaPlayerElement).AutoPlay := Value;
end;

procedure TWUIMediaPlayer.SetTransportEnabled(const Value: Boolean);
begin
  FTransportEnabled := Value;
  if IsLive then
    (Peer as IMediaPlayerElement).AreTransportControlsEnabled := Value
  else
    Invalidate;
end;

procedure TWUIMediaPlayer.SetStretch(const Value: TWUIImageStretch);
begin
  FStretch := Value;
  if IsLive then
    (Peer as IMediaPlayerElement).Stretch_ := Winapi.Microsoft.UI.Xaml.Media.Stretch(Ord(Value));
end;

procedure TWUIMediaPlayer.SetIsLoopingEnabled(const Value: Boolean);
begin
  FIsLoopingEnabled := Value;
  if IsLive then
    ApplyPlayerSettings;
end;

procedure TWUIMediaPlayer.SetIsMuted(const Value: Boolean);
begin
  FIsMuted := Value;
  if IsLive then
    ApplyPlayerSettings;
end;

function TWUIMediaPlayer.IsVolumeStored: Boolean;
begin
  Result := FVolume <> 1;
end;

procedure TWUIMediaPlayer.SetVolume(const Value: Double);
begin
  FVolume := EnsureRange(Value, 0.0, 1.0);
  if IsLive then
    ApplyPlayerSettings;
end;

procedure TWUIMediaPlayer.Play;
var
  P: Playback_IMediaPlayer;
begin
  if not IsLive then
    Exit;
  P := (Peer as IMediaPlayerElement).MediaPlayer;
  if P <> nil then
    P.Play;
end;

procedure TWUIMediaPlayer.Pause;
var
  P: Playback_IMediaPlayer;
begin
  if not IsLive then
    Exit;
  P := (Peer as IMediaPlayerElement).MediaPlayer;
  if P <> nil then
    P.Pause;
end;

procedure TWUIMediaPlayer.Stop;
begin
  Pause;
  Position := 0;
end;

function TWUIMediaPlayer.GetPosition: Double;
var
  P: Playback_IMediaPlayer;
begin
  Result := 0;
  if not IsLive then
    Exit;
  P := (Peer as IMediaPlayerElement).MediaPlayer;
  if P <> nil then
    Result := P.Position.Duration / TICKS_PER_SECOND;
end;

procedure TWUIMediaPlayer.SetPosition(const Value: Double);
var
  P: Playback_IMediaPlayer;
  T: TimeSpan;
begin
  if not IsLive then
    Exit;
  P := (Peer as IMediaPlayerElement).MediaPlayer;
  if P <> nil then
  begin
    T.Duration := Round(Max(Value, 0) * TICKS_PER_SECOND);
    P.Position := T;
  end;
end;

function TWUIMediaPlayer.GetNaturalDuration: Double;
var
  P: Playback_IMediaPlayer;
  S: Playback_IMediaPlayer3;
begin
  Result := 0;
  if not IsLive then
    Exit;
  P := (Peer as IMediaPlayerElement).MediaPlayer;
  if Supports(P, Playback_IMediaPlayer3, S) and (S.PlaybackSession <> nil) then
    Result := S.PlaybackSession.NaturalDuration.Duration / TICKS_PER_SECOND;
end;

function TWUIMediaPlayer.GetTransportControls: Winapi.Microsoft.CommonTypes.IFrameworkElement;
begin
  Result := nil;
  if IsLive then
    Supports((Peer as IMediaPlayerElement).TransportControls, Winapi.Microsoft.CommonTypes.IFrameworkElement, Result);
end;

function TWUIMediaPlayer.GetMediaPlayer: Playback_IMediaPlayer;
begin
  Result := nil;
  if IsLive then
    Result := (Peer as IMediaPlayerElement).MediaPlayer;
end;

procedure TWUIMediaPlayer.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Bar, Body: TRect;
  S: string;
begin
  PaintBox(C, R, clMediaBack, clMediaBack, 4);
  Body := R;
  if FTransportEnabled then
  begin
    Bar := Rect(R.Left + Sc(8), R.Bottom - Sc(56), R.Right - Sc(8), R.Bottom - Sc(8));
    Body.Bottom := Bar.Top;
    PaintBox(C, Bar, clMediaBar, clMediaBar, 4);
    // barre de progression et bouton lecture
    C.Pen.Color := clMediaText;
    C.MoveTo(Bar.Left + Sc(12), Bar.Top + Sc(12));
    C.LineTo(Bar.Right - Sc(12), Bar.Top + Sc(12));
    PaintGlyph(C, Rect(Bar.Left, Bar.Top + Sc(18), Bar.Right, Bar.Bottom), #$F5B0, clMediaText, 16);
  end;
  PaintGlyph(C, Body, #$E714, clFluentTextSec, 40);
  if FSource <> '' then
    S := ExtractFileName(ReplaceStr(FSource, '/', '\'))
  else
    S := 'MediaPlayerElement';
  PaintText(C, Rect(Body.Left + Sc(8), Body.Bottom - Sc(28), Body.Right - Sc(8), Body.Bottom - Sc(4)),
    S, clMediaText, 12, False, DT_CENTER or DT_VCENTER or DT_SINGLELINE);
end;

// ---------------------------------------------------------------- Notifications
// Microsoft.Windows.AppNotifications (Windows App SDK) : absent des en-têtes
// Delphi. IID relevés dans Microsoft.Windows.AppNotifications.winmd ; délégué
// paramétré calculé (algorithme WinRT). Seul le début des vtables est déclaré.
type
  IWUIAppNotification = interface(IInspectable)
  ['{373A6917-4116-5657-936A-15F99AFDD667}']
  end;

  IWUIAppNotificationFactory = interface(IInspectable)
  ['{9FFEE485-184A-5C65-87A9-C1D94469DBE7}']
    function CreateInstance(payload: HSTRING): IWUIAppNotification; safecall;
  end;

  IWUIAppNotificationActivatedEventArgs = interface(IInspectable)
  ['{7A8AFAF9-31CB-51D5-82BE-DB6BD5878B77}']
    function get_Argument: HSTRING; safecall;
  end;

  // TypedEventHandler<AppNotificationManager, AppNotificationActivatedEventArgs>
  IWUIAppNotificationInvokedHandler = interface(IUnknown)
  ['{9909B0B0-EF99-5BCE-97C8-78190D411B61}']
    procedure Invoke(sender: IInspectable; args: IInspectable); safecall;
  end;

  IWUIAppNotificationManager = interface(IInspectable)
  ['{55129688-B4BD-550B-AE6B-C24061954D91}']
    procedure Register_; safecall;
    procedure Unregister; safecall;
    procedure UnregisterAll; safecall;
    function add_NotificationInvoked(handler: IWUIAppNotificationInvokedHandler): EventRegistrationToken; safecall;
    procedure remove_NotificationInvoked(token: EventRegistrationToken); safecall;
    procedure Show(notification: IWUIAppNotification); safecall;
    function UpdateAsync(data: IInspectable; tag, group: HSTRING): IInspectable; safecall;
    function UpdateAsync2(data: IInspectable; tag: HSTRING): IInspectable; safecall;
    function get_Setting: Integer; safecall;
    function RemoveByIdAsync(notificationId: Cardinal): IInspectable; safecall;
    function RemoveByTagAsync(tag: HSTRING): IInspectable; safecall;
    function RemoveByTagAndGroupAsync(tag, group: HSTRING): IInspectable; safecall;
    function RemoveByGroupAsync(group: HSTRING): IInspectable; safecall;
    function RemoveAllAsync: IInspectable; safecall;
  end;

  IWUIAppNotificationManagerStatics = interface(IInspectable)
  ['{6CFC0D8D-84A3-5592-B4C6-E3E7E7C680E4}']
    function get_Default: IWUIAppNotificationManager; safecall;
  end;


  TNotifInvokedHandler = class(TInterfacedObject, IWUIAppNotificationInvokedHandler, IWUIAgileObject)
  private
    FProc: TProc<string>;
  public
    constructor Create(const AProc: TProc<string>);
    procedure Invoke(sender: IInspectable; args: IInspectable); safecall;
  end;

constructor TNotifInvokedHandler.Create(const AProc: TProc<string>);
begin
  inherited Create;
  FProc := AProc;
end;

// Appelé sur un thread du système : relayé sur le thread principal. Le
// gestionnaire se déclare agile : sinon C++/WinRT le range dans une référence
// agile (marshaling impossible pour ce délégué) et l'appel échoue (pointeur nul)
procedure TNotifInvokedHandler.Invoke(sender: IInspectable; args: IInspectable);
var
  A: IWUIAppNotificationActivatedEventArgs;
  Arg: string;
  P: TProc<string>;
begin
  Arg := '';
  if Supports(args, IWUIAppNotificationActivatedEventArgs, A) then
    Arg := WUIHStr(A.get_Argument);
  P := FProc;
  WUIQueueToMain(
    procedure
    begin
      try P(Arg); except on E: Exception do WUIShowException(E); end;
    end);
end;

const
  SAppNotificationManager = 'Microsoft.Windows.AppNotifications.AppNotificationManager';
  SAppNotification = 'Microsoft.Windows.AppNotifications.AppNotification';

// Le gestionnaire de notifications est unique pour le processus : un seul
// enregistrement (gestionnaire posé avant Register, ordre exigé par le Windows App
// SDK), partagé par les composants inscrits ; désenregistré avec le dernier
var
  GNotifs: TList<TWUINotification>;   // composants inscrits (thread principal)
  GNotifManager: IWUIAppNotificationManager;
  // gestionnaire NotificationInvoked : le Windows App SDK n'en garde pas de
  // référence forte
  GNotifHandler: IWUIAppNotificationInvokedHandler;
  GNotifToken: EventRegistrationToken;
  GNotifNextId: Integer;
  GNotifLaunchDone: Boolean;   // activation par notification du lancement traitée

// Clic sur une notification (thread principal) : « c=<composant>;b=<bouton>;<Argument> »
procedure NotificationClicked(Arg: string);
var
  Id, Button, Sep: Integer;
  Target: TWUINotification;

  function Field(const APrefix: string; out AValue: Integer): Boolean;
  begin
    Result := StartsStr(APrefix, Arg);
    if not Result then
      Exit;
    Sep := Pos(';', Arg);
    if Sep = 0 then
      Sep := Length(Arg) + 1;
    AValue := StrToIntDef(Copy(Arg, Length(APrefix) + 1, Sep - Length(APrefix) - 1), -1);
    Arg := Copy(Arg, Sep + 1, MaxInt);
  end;

begin
  if (GNotifs = nil) or (GNotifs.Count = 0) then
    Exit;
  if not Field('c=', Id) then
    Id := -1;
  if not Field('b=', Button) then
    Button := -1;
  Target := GNotifs[0];
  for var N in GNotifs do
    if N.FId = Id then
      Target := N;
  Target.Activated(Button, Arg);
end;

// Enregistrement du processus auprès d'AppNotificationManager (une seule fois) :
// gestionnaire posé avant Register, ordre exigé par le Windows App SDK
procedure RegisterNotificationProcess;
var
  Statics: IWUIAppNotificationManagerStatics;
  Fac: IInspectable;
  M: IWUIAppNotificationManager;
  H: IWUIAppNotificationInvokedHandler;
  T: EventRegistrationToken;
begin
  if GNotifManager <> nil then
    Exit;
  WUIBootstrapRuntime;
  OleCheck(RoGetActivationFactory(TWindowsString(SAppNotificationManager),
    IWUIAppNotificationManagerStatics, Fac));
  Statics := Fac as IWUIAppNotificationManagerStatics;
  M := Statics.get_Default;
  H := TNotifInvokedHandler.Create(NotificationClicked) as IWUIAppNotificationInvokedHandler;
  T := M.add_NotificationInvoked(H);
  try
    M.Register_;
  except
    // pas de gestionnaire orphelin (sinon dupliqué à l'essai suivant)
    M.remove_NotificationInvoked(T);
    raise;
  end;
  GNotifManager := M;
  GNotifHandler := H;
  GNotifToken := T;
end;

procedure UnregisterNotifications;
begin
  if GNotifManager = nil then
    Exit;
  try
    GNotifManager.remove_NotificationInvoked(GNotifToken);
    GNotifManager.Unregister;
  except
    // fermeture : le Windows App SDK peut déjà être déchargé
  end;
  GNotifManager := nil;
  GNotifHandler := nil;
end;

{ TWUINotification }

constructor TWUINotification.Create(AOwner: TComponent);
begin
  inherited;
  FButtons := TStringList.Create;
  Inc(GNotifNextId);
  FId := GNotifNextId;
end;

destructor TWUINotification.Destroy;
begin
  if (GNotifs <> nil) and GNotifs.Contains(Self) then
  begin
    GNotifs.Remove(Self);
    if GNotifs.Count = 0 then
      UnregisterNotifications;
  end;
  FButtons.Free;
  inherited;
end;

procedure TWUINotification.Activated(AButton: Integer; const AArgument: string);
begin
  if Assigned(FOnActivated) then
    FOnActivated(Self, AButton, AArgument);
end;

procedure TWUINotification.Loaded;
begin
  inherited;
  // enregistré dès le démarrage : OnActivated reçoit les clics
  if not (csDesigning in ComponentState) and Assigned(FOnActivated) then
  try
    EnsureRegistered;
  except
    on E: Exception do WUIShowException(E);
  end;
end;

procedure TWUINotification.SetButtons(const Value: TStrings);
begin
  FButtons.Assign(Value);
end;

// Composant inscrit (OnActivated) ; enregistrement du processus au premier. Lancé par
// un clic sur une notification (application fermée) : ce clic est rendu au premier
// composant inscrit, après le chargement de la fiche
procedure TWUINotification.EnsureRegistered;
begin
  RegisterNotificationProcess;
  if GNotifs = nil then
    GNotifs := TList<TWUINotification>.Create;
  if not GNotifs.Contains(Self) then
    GNotifs.Add(Self);
  if not GNotifLaunchDone then
  begin
    GNotifLaunchDone := True;
    var A := WUIGetActivation;
    if (A.Kind = akNotification) and (A.Arguments <> '') then
    begin
      var Arg := A.Arguments;
      WUIQueueToMain(
        procedure
        begin
          NotificationClicked(Arg);
        end);
    end;
  end;
end;

function TWUINotification.PayloadXml(const ATitle, AMessage: string): string;
var
  SB: TStringBuilder;
begin
  SB := TStringBuilder.Create;
  try
    SB.Append('<toast launch="').Append(WUIXmlEscape(Format('c=%d;b=-1;', [FId]) + FArgument)).Append('">')
      .Append('<visual><binding template="ToastGeneric">')
      .Append('<text>').Append(WUIXmlEscape(ATitle)).Append('</text>');
    if AMessage <> '' then
      SB.Append('<text>').Append(WUIXmlEscape(AMessage)).Append('</text>');
    SB.Append('</binding></visual>');
    if FButtons.Count > 0 then
    begin
      SB.Append('<actions>');
      for var I := 0 to Min(FButtons.Count, 5) - 1 do
        SB.Append('<action content="').Append(WUIXmlEscape(FButtons[I]))
          .Append('" arguments="').Append(WUIXmlEscape(Format('c=%d;b=%d;', [FId, I]) + FArgument))
          .Append('"/>');
      SB.Append('</actions>');
    end;
    SB.Append('</toast>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

procedure TWUINotification.Show;
begin
  Show(FTitle, FMessage);
end;

procedure TWUINotification.Show(const ATitle, AMessage: string);
var
  F: IWUIAppNotificationFactory;
  Fac: IInspectable;
begin
  if csDesigning in ComponentState then
    Exit;
  EnsureRegistered;
  OleCheck(RoGetActivationFactory(TWindowsString(SAppNotification),
    IWUIAppNotificationFactory, Fac));
  F := Fac as IWUIAppNotificationFactory;
  GNotifManager.Show(F.CreateInstance(TWindowsString(PayloadXml(ATitle, AMessage))));
end;

procedure TWUINotification.RemoveAll;
begin
  if GNotifManager <> nil then
    GNotifManager.RemoveAllAsync;
end;

{ TWUIBadgeNotification }

type
  IWUIBadgeNotificationManager = interface(IInspectable)
  ['{11CB6E8F-11CA-53F8-80F6-5330D44BA908}']
    procedure SetBadgeAsCount(notificationCount: Cardinal); safecall;
    procedure SetBadgeAsGlyph(glyphValue: Integer); safecall;
    procedure ClearBadge; safecall;
  end;

  IWUIBadgeNotificationManagerStatics = interface(IInspectable)
  ['{A6E71616-7C9F-5D22-AD1C-F4AB874087B5}']
    function get_Current: IWUIBadgeNotificationManager; safecall;
  end;

class function TWUIBadgeNotification.IsSupported: Boolean;
begin
  Result := WUIIsPackaged;
end;

function BadgeManager: IWUIBadgeNotificationManager;
var
  Fac: IInspectable;
begin
  OleCheck(RoGetActivationFactory(
    TWindowsString('Microsoft.Windows.BadgeNotifications.BadgeNotificationManager'),
    IWUIBadgeNotificationManagerStatics, Fac));
  Result := (Fac as IWUIBadgeNotificationManagerStatics).get_Current;
end;

procedure TWUIBadgeNotification.SetBadgeAsCount(ACount: Cardinal);
begin
  if not (csDesigning in ComponentState) then
    BadgeManager.SetBadgeAsCount(ACount);
end;

procedure TWUIBadgeNotification.SetBadgeAsGlyph(AGlyph: TWUIBadgeNotificationGlyph);
begin
  if not (csDesigning in ComponentState) then
    BadgeManager.SetBadgeAsGlyph(Ord(AGlyph));
end;

procedure TWUIBadgeNotification.ClearBadge;
begin
  if not (csDesigning in ComponentState) then
    BadgeManager.ClearBadge;
end;

initialization
  // lancement par une notification : WUIGetActivation enregistre d'abord le processus
  WUIRegisterNotificationsProc := RegisterNotificationProcess;

finalization
  WUIRegisterNotificationsProc := nil;
  FreeAndNil(GNotifs);

end.
