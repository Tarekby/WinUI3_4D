{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE;

// Expert RAD Studio de WinUI for Delphi : aperçu XAML et inspecteur de propriétés.
//  - L'aperçu est XamlPreview.exe, un processus séparé incrusté dans l'IDE : un XAML
//    qui fait échouer WinUI ne peut pas faire tomber l'IDE, et WinUI n'est jamais
//    chargé dans bds.exe.
//  - Un seul aperçu, déplacé (SetParent) vers l'hôte visible : l'onglet
//    « Conception » de l'éditeur d'un .xaml s'il est affiché, sinon la fenêtre
//    ancrable « Aperçu XAML » ; sinon il attend dans une fenêtre cachée. L'inspecteur
//    peut s'afficher à part, dans la fenêtre ancrable « Propriétés XAML ».
//  - Le fichier .xaml actif dans l'éditeur est rendu pendant la frappe (texte du
//    tampon, envoyé après une courte pause), sans attendre l'enregistrement.
//  - Menu Voir > Aperçu XAML, Propriétés XAML ; l'extension .xaml est ajoutée à la
//    coloration XML.

interface

uses
  System.Classes;

procedure Register;

/// Affiche la fenêtre « Aperçu XAML » (créée au premier appel)
procedure ShowXamlPreview;

/// Affiche la fenêtre « Propriétés XAML » (inspecteur à part)
procedure ShowXamlInspector;

/// Donne le focus clavier à l'aperçu (affiché au besoin)
procedure FocusXamlPreview;

/// Suit la destruction de AComponent par l'IDE : la variable d'adresse ARef est alors
/// remise à nil (un élément de menu ajouté à un menu de l'IDE est libéré avec lui)
procedure XamlTrackFree(AComponent: TComponent; ARef: Pointer);

/// Fichier .xaml affiché par l'aperçu (le dernier vu dans l'éditeur)
function XamlPreviewFile: string;

var
  /// Appelé quand F12 (AAlt = False) ou Alt+F12 (AAlt = True) est pressée dans l'aperçu
  GOnPreviewKey: procedure(AAlt: Boolean) = nil;
  /// Appelé pour un message de l'aperçu : 10 = sélection (ligne;colonne de la balise),
  /// 11 = attribut modifié dans l'inspecteur (ligne;colonne#0nom#0valeur)
  GOnPreviewCommand: procedure(AKind: Integer; const AData: string) = nil;
  /// Appelé à chaque nouveau texte d'un .xaml (frappe, inspecteur) : suivi des x:Name
  GOnXamlText: procedure(const AFile, AText: string) = nil;

/// Envoie un message à l'aperçu (4 = curseur de l'éditeur : ligne;colonne)
procedure XamlPreviewSend(AKind: Integer; const AData: string);

/// True si un texte modifié attend encore d'être envoyé à l'aperçu (pause de frappe)
function XamlPreviewTextPending: Boolean;

/// Envoie tout de suite un nouveau texte du fichier à l'aperçu
procedure XamlPreviewShowText(const AFile, AText: string);

/// Texte modifié dans l'aperçu (HOST_SETTEXT : version AVersion, fondée sur la version
/// ABase du texte de l'IDE) face au tampon actuel ACurrent : texte à écrire (ACurrent si
/// rien ne change ou si le tampon gagne). Synchronisation versionnée : WinUI.Xaml.Ipc
function XamlPreviewResolveText(AVersion, ABase: Cardinal; const AFile, AText, ACurrent: string): string;

/// True si l'aperçu attend encore la réponse (accusé) à son dernier HOST_SETTEXT
function XamlPreviewAckPending: Boolean;

/// Renvoie à l'aperçu le dernier texte envoyé (accusé seul)
procedure XamlPreviewResendText;

/// Pause de frappe avant d'envoyer le texte à l'aperçu (ms) : courte, allongée si le
/// rendu mesuré par l'aperçu est lent
function XamlTypingPause: Integer;

/// True si l'aperçu est affiché dans l'onglet « Conception » de l'éditeur
function XamlPreviewInDesignTab: Boolean;

/// Onglet « Conception » de l'unité APas (code-behind d'une fenêtre XAML), comme F12 sur une fiche
procedure ShowXamlDesign(const APas: string);

/// Onglet « Code » de l'unité APas
procedure ShowXamlCode(const APas: string);

/// Fichier ouvert dans l'IDE (ofnFileOpened) : une unité code-behind XAML ouverte
/// simplement (double-clic dans le gestionnaire de projets, Fichier > Ouvrir) s'affiche
/// sur l'onglet Conception, comme une fiche VCL
procedure XamlFileOpened(const AFile: string);

/// Le code est demandé (F12 depuis le .xaml, synchronisation…) : l'unité qui s'ouvre
/// dans la foulée reste sur l'onglet Code
procedure XamlCodeRequested;

/// Chargement d'un projet commencé (True) ou fini (False) : les unités rouvertes avec
/// le bureau gardent la vue enregistrée
procedure XamlProjectLoading(ALoading: Boolean);

/// Ligne dans la vue Messages (onglet WinUI for Delphi), sans la montrer : diagnostic
procedure XamlLog(const AText: string);

/// Curseur de l'éditeur XAML (onglet Conception) : nœud sélectionné dans la Structure XAML
procedure XamlOutlineCaret(ALine, ACol: Integer);

implementation

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.IniFiles, System.Generics.Collections, System.TypInfo,
  System.IOUtils, System.Win.Registry, Vcl.Forms, Vcl.Controls, Vcl.ExtCtrls, Vcl.Menus,
  Vcl.ActnList, Vcl.ImgList, Vcl.ComCtrls, System.Math, DesignIntf, DockForm, ToolsAPI, WinUI.Xaml.IDE.Editor, WinUI.Xaml.IDE.Buffer,
  WinUI.Xaml.Lang, WinUI.Xaml.Ipc, WinUI.Xaml.IDE.Outline;

const
  sOpenXamlProps: TXamlText = (
    EN: 'Open a .xaml file: its properties are shown here';
    FR: 'Ouvrez un fichier .xaml : ses propriétés s''affichent ici';
    DE: 'Öffnen Sie eine .xaml-Datei: ihre Eigenschaften werden hier angezeigt';
    JA: '.xaml ファイルを開くと、ここにプロパティが表示されます');
  sOpenXamlEditor: TXamlText = (
    EN: 'Open a .xaml file in the editor';
    FR: 'Ouvrez un fichier .xaml dans l''éditeur';
    DE: 'Öffnen Sie eine .xaml-Datei im Editor';
    JA: 'エディターで .xaml ファイルを開いてください');
  sExeNotFound: TXamlText = (EN: '%s not found (%s)'; FR: '%s introuvable (%s)';
    DE: '%s nicht gefunden (%s)'; JA: '%s が見つかりません (%s)');
  // nom de l'onglet Conception de l'IDE dans chaque langue
  sDesignTab: TXamlText = (EN: 'Design'; FR: 'Conception'; DE: 'Design'; JA: 'デザイン');
  sPreviewMenu: TXamlText = (EN: '&XAML Preview'; FR: 'Aperçu &XAML'; DE: '&XAML-Vorschau'; JA: 'XAML プレビュー(&X)');
  sPropertiesMenu: TXamlText = (EN: 'XAML Properties'; FR: 'Propriétés XAML';
    DE: 'XAML-Eigenschaften'; JA: 'XAML プロパティ');
  sPaletteCaption: TXamlText = (EN: 'XAML Palette'; FR: 'Palette XAML'; DE: 'XAML-Palette'; JA: 'XAML パレット');
  sSwapNotFound: TXamlText = (
    EN: '%s window of RAD Studio not found: the XAML one stays in the Design tab. Open windows: %s';
    FR: 'Fenêtre %s de RAD Studio introuvable : celle du XAML reste dans l''onglet Conception. Fenêtres ouvertes : %s';
    DE: 'RAD Studio-Fenster %s nicht gefunden: das XAML-Fenster bleibt im Design-Register. Offene Fenster: %s';
    JA: 'RAD Studio の %s ウィンドウが見つかりません: XAML 側はデザイン タブに残ります。開いているウィンドウ: %s');
  sObjectInspector: TXamlText = (EN: 'Object Inspector'; FR: 'Inspecteur d''objets'; DE: 'Objektinspektor';
    JA: 'オブジェクト インスペクタ');
  sToolPalette: TXamlText = (EN: 'Palette'; FR: 'Palette'; DE: 'Palette'; JA: 'パレット');
  sStructure: TXamlText = (EN: 'Structure'; FR: 'Structure'; DE: 'Struktur'; JA: '構造');
  sStructureCaption: TXamlText = (EN: 'XAML Structure'; FR: 'Structure XAML'; DE: 'XAML-Struktur';
    JA: 'XAML 構造');
  sPreviewDock: TXamlText =(EN: 'XAML Preview'; FR: 'Aperçu XAML'; DE: 'XAML-Vorschau'; JA: 'XAML プレビュー');

{$R *.dfm}

const
  sPreviewExe = 'XamlPreview.exe';
  sPreviewDockId = 'WinUIForDelphi.XamlPreview';
  sInspectorDockId = 'WinUIForDelphi.XamlInspector';
  sDesignViewId = 'WinUIForDelphi.XamlDesignView';
  sIpcClass = IPC_CLASS;             // fenêtre de communication de l'aperçu (codes : WinUI.Xaml.Ipc)
  MinTypingPause = 60;               // ms sans frappe avant d'envoyer le texte (rendu rapide)
  MaxTypingPause = 300;              // … au plus (rendu lent)
  ArrangeInterval = 300;             // ms entre deux vérifications des hôtes

type
  THostKind = (hkPreview, hkDesign, hkInspector, hkPalette);

  /// Panneau qui accueille une fenêtre de l'aperçu (processus XamlPreview.exe) :
  /// l'aperçu (fenêtre ancrable, onglet Conception) ou l'inspecteur à part
  THostPanel = class(TPanel)
  private
    FKind: THostKind;
    FDestroying: Boolean;   // fenêtre en cours de destruction (WM_DESTROY reçu)
  protected
    procedure CreateWnd; override;
    procedure WndProc(var Message: TMessage); override;
  public
    constructor Create(AOwner: TComponent; AKind: THostKind); reintroduce;
    destructor Destroy; override;
  end;

  /// Cadre des fenêtres ancrables et de l'onglet Conception (le DFM est celui-ci,
  /// partagé par les classes dérivées)
  TXamlPreviewFrame = class(TFrame)
  private
    FHost: THostPanel;
  protected
    class function HostKind: THostKind; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    property Host: THostPanel read FHost;
  end;

  /// Onglet Conception : aperçu et volet XAML (WinUI.Xaml.IDE.Editor), dessous ou à côté
  TXamlDesignFrame = class(TXamlPreviewFrame)
  private
    FCode: TXamlCodePane;
    FSplitter: TSplitter;
    FMode: Integer;        // 0 aperçu seul, 1 partagé, 2 XAML seul
    FSide: Boolean;        // volet XAML à côté (sinon dessous)
  protected
    class function HostKind: THostKind; override;
  public
    constructor Create(AOwner: TComponent); override;
    /// Vue choisie dans la barre de l'aperçu (« mode;côte-à-côte »)
    procedure ApplyView(AMode: Integer; ASide: Boolean);
    property Code: TXamlCodePane read FCode;
  end;

  TXamlInspectorFrame = class(TXamlPreviewFrame)
  protected
    class function HostKind: THostKind; override;
  end;

  /// Le processus de l'aperçu et ses hôtes : un seul aperçu, déplacé vers l'hôte
  /// visible ; une fenêtre cachée le garde quand aucun ne l'est
  TPreviewManager = class
  private
    FPark: HWND;
    FPreviewWnd: HWND;        // fenêtre WinUI de l'aperçu
    FInspectorWnd: HWND;      // fenêtre WinUI de l'inspecteur à part
    FInspectorAsked: HWND;    // hôte demandé à l'aperçu pour l'inspecteur
    FPaletteWnd: HWND;        // fenêtre WinUI de la palette à part
    FPaletteAsked: HWND;      // hôte demandé à l'aperçu pour la palette
    FSwapping: Boolean;       // permutation en cours (pas de réentrée par HostCreated)
    FStartHost: HWND;        // hôte de lancement, en attente de la fenêtre
    FStartTicks: Integer;
    FHosts: TList<THostPanel>;
    FDesign: THostPanel;      // onglet Conception affiché
    FLayout: string;          // disposition envoyée à l'aperçu (design, preview)
    FFile, FText: string;
    FHasText: Boolean;
    // synchronisation versionnée du texte avec l'aperçu (WinUI.Xaml.Ipc) : l'IDE fait foi
    FSync: TXamlSyncAuthority;
    FTimer: TTimer;
    // messages de l'aperçu reçus (WM_COPYDATA), traités hors de SendMessage par une
    // méthode mise en file (pas une closure : retirée de la file par le destructeur)
    FIncoming: TQueue<TPair<Integer, string>>;
    FIncomingQueued: Boolean;
    procedure ProcessIncoming;
    procedure ParkProc(var Message: TMessage);
    procedure Tick(Sender: TObject);
    function Alive: Boolean;
    function BestHost: HWND;
    function InspectorHost: HWND;
    function KindHost(AKind: THostKind): HWND;
    /// Fenêtre à part de l'aperçu (inspecteur, palette) : placée dans l'hôte visible
    /// AHost, ou demandée à l'aperçu (ACode) ; sinon gardée dans la fenêtre d'attente
    procedure ArrangeDetached(var AWnd, AAsked: HWND; AHost: HWND; ACode: Integer);
    procedure UpdateSwap;
    procedure Start(AParent: HWND);
    procedure Place(AWnd, AParent: HWND);
    function IpcWindow: HWND;
  public
    constructor Create;
    destructor Destroy; override;
    /// Place l'aperçu et l'inspecteur selon les hôtes visibles (lance l'aperçu au besoin)
    procedure Arrange;
    procedure Send(AKind: Integer; const AData: string);
    /// Texte du tampon envoyé à l'aperçu, versionné (avec l'accusé de ses envois)
    procedure ShowText(const AFile, AText: string);
    /// Dernier texte renvoyé à l'aperçu (accusé seul)
    procedure SendLastText;
    procedure HostCreated(AHost: THostPanel);
    procedure HostDestroying(AHost: THostPanel);
    procedure HostFreed(AHost: THostPanel);
    procedure ShowDesign(AHost: THostPanel);
    procedure HideDesign(AHost: THostPanel);
    /// Messages de l'aperçu (touches, sélection, inspecteur) reçus par un hôte
    function HandleMessage(var Message: TMessage): Boolean;
    /// Lance l'aperçu en arrière-plan (caché) s'il ne tourne pas : le premier onglet
    /// Conception s'affiche aussitôt
    procedure Prewarm;
  end;

  /// Fenêtre ancrable (aperçu ou inspecteur)
  TXamlDock = class(TInterfacedObject, INTACustomDockableForm)
  private
    FCaption: string;
    FIdentifier: string;
    FFrameClass: TCustomFrameClass;
  public
    constructor Create(const ACaption, AIdentifier: string; AFrameClass: TCustomFrameClass);
    function GetCaption: string;
    function GetIdentifier: string;
    function GetFrameClass: TCustomFrameClass;
    procedure FrameCreated(AFrame: TCustomFrame);
    function GetMenuActionList: TCustomActionList;
    function GetMenuImageList: TCustomImageList;
    procedure CustomizePopupMenu(PopupMenu: TPopupMenu);
    function GetToolBarActionList: TCustomActionList;
    function GetToolBarImageList: TCustomImageList;
    procedure CustomizeToolBar(ToolBar: TToolBar);
    procedure SaveWindowState(Desktop: TCustomIniFile; const Section: string; IsProject: Boolean);
    procedure LoadWindowState(Desktop: TCustomIniFile; const Section: string);
    function GetEditState: TEditState;
    function EditAction(Action: TEditAction): Boolean;
  end;

  /// Onglet « Conception » en bas de l'éditeur d'un .xaml (comme pour une fiche VCL)
  TXamlDesignView = class(TInterfacedObject, INTACustomEditorSubView)
  public
    function GetCanCloneView: Boolean;
    function GetCaption: string;
    function GetPriority: Integer;
    function GetViewIdentifier: string;
    procedure Display(const AContext: IInterface; AViewObject: TObject);
    procedure DoDisplay(const AContext: IInterface; AViewObject: TObject);
    function EditAction(const AContext: IInterface; Action: TEditAction; AViewObject: TObject): Boolean;
    function GetEditState(const AContext: IInterface; AViewObject: TObject): TEditState;
    function Handles(const AContext: IInterface): Boolean;
    procedure Hide(const AContext: IInterface; AViewObject: TObject);
    procedure ViewClosed(const AContext: IInterface; AViewObject: TObject);
    function GetFrameClass: TCustomFrameClass;
    procedure FrameCreated(AFrame: TCustomFrame);
  end;

  /// Suit l'éditeur : vue .xaml activée ou modifiée
  TEditorWatcher = class(TNotifierObject, INTAEditServicesNotifier)
  private
    FTimer: TTimer;
    FFile: string;   // .xaml à envoyer (le nom seul : une vue de l'IDE ne se garde pas)
    procedure TimerTick(Sender: TObject);
    procedure SendView;
  public
    constructor Create;
    destructor Destroy; override;
    procedure WindowShow(const EditWindow: INTAEditWindow; Show, LoadedFromDesktop: Boolean);
    procedure WindowNotification(const EditWindow: INTAEditWindow; Operation: TOperation);
    procedure WindowActivated(const EditWindow: INTAEditWindow);
    procedure WindowCommand(const EditWindow: INTAEditWindow; Command, Param: Integer; var Handled: Boolean);
    procedure EditorViewActivated(const EditWindow: INTAEditWindow; const EditView: IOTAEditView);
    procedure EditorViewModified(const EditWindow: INTAEditWindow; const EditView: IOTAEditView);
    procedure DockFormVisibleChanged(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
    procedure DockFormUpdated(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
    procedure DockFormRefresh(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
  end;

  TMenuHandler = class
    procedure ShowPreview(Sender: TObject);
    procedure ShowInspector(Sender: TObject);
  end;

  TSwapKind = (skInspector, skPalette, skStructure);

  /// Permutation automatique : pendant l'onglet Conception d'un .xaml, un panneau XAML
  /// (inspecteur, palette : hôtes de l'aperçu ; structure : arbre des éléments) recouvre
  /// le contenu de la fenêtre correspondante de Delphi (Inspecteur d'objets, Palette,
  /// Structure), où qu'elle soit (ancrée, flottante, épinglée) ; masqué ensuite, il rend
  /// la fenêtre de Delphi telle quelle
  TToolSwap = class(TComponent)
  private
    FKind: TSwapKind;
    FForm: TCustomForm;      // fenêtre de Delphi recouverte
    FPanel: TWinControl;
    FOldCaption: string;
    FActive: Boolean;
    FSearched: Boolean;      // fenêtre cherchée depuis le dernier passage à l'onglet Conception
    function FindForm: TCustomForm;
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AKind: TSwapKind); reintroduce;
    destructor Destroy; override;
    procedure SetActive(AOn: Boolean);
  end;

var
  GManager: TPreviewManager;
  GRenderMs: Integer = -1;   // durée du dernier rendu de l'aperçu (WM_WINUI_RENDER), -1 : inconnue
  GPreviewDock, GInspectorDock: INTACustomDockableForm;
  GPreviewForm, GInspectorForm: TCustomForm;
  GDesignView: INTACustomEditorSubView;
  GDesignViewHandle: Pointer;
  GWatcher: TEditorWatcher;
  GWatcherIndex: Integer = -1;
  GMenuItem, GInspectorMenuItem: TMenuItem;
  GMenuHandler: TMenuHandler;
  GInspectorSwap, GPaletteSwap, GStructureSwap: TToolSwap;
  GOutline: TXamlOutline;    // arbre de la Structure XAML (panneau de GStructureSwap)
  // dernier fichier .xaml vu dans l'éditeur
  GLastFile, GLastText: string;

function IsXamlFile(const AFile: string): Boolean;
begin
  Result := SameText(ExtractFileExt(AFile), '.xaml');
end;

// XamlPreview.exe à côté du paquet (copié par build-ide.bat), sinon le chemin
// enregistré dans HKCU\Software\WinUIForDelphi\PreviewExe
function PreviewExePath: string;
begin
  Result := TPath.Combine(ExtractFilePath(GetModuleName(HInstance)), sPreviewExe);
  if TFile.Exists(Result) then
    Exit;
  var Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly('Software\WinUIForDelphi') and Reg.ValueExists('PreviewExe') then
      Result := Reg.ReadString('PreviewExe');
  finally
    Reg.Free;
  end;
end;

{ THostPanel }

constructor THostPanel.Create(AOwner: TComponent; AKind: THostKind);
begin
  inherited Create(AOwner);
  FKind := AKind;
  BevelOuter := bvNone;
  FullRepaint := False;
  case AKind of
    hkInspector:
      Caption := XT(sOpenXamlProps);
    hkPalette:
      Caption := '';
  else
    Caption := XT(sOpenXamlEditor);
  end;
  if GManager <> nil then
    GManager.FHosts.Add(Self);
end;

destructor THostPanel.Destroy;
begin
  if GManager <> nil then
    GManager.HostFreed(Self);
  inherited;
end;

procedure THostPanel.CreateWnd;
begin
  inherited;
  FDestroying := False;
  if GManager <> nil then
    GManager.HostCreated(Self);
end;

procedure THostPanel.WndProc(var Message: TMessage);
begin
  // destruction de la fenêtre (ancrage, fermeture) : les fenêtres de l'aperçu,
  // enfants d'un autre processus, seraient détruites avec elle -> mises à l'abri
  if (Message.Msg = WM_DESTROY) and (GManager <> nil) then
  begin
    FDestroying := True;
    GManager.HostDestroying(Self);
  end;
  if (GManager <> nil) and GManager.HandleMessage(Message) then
    Exit;
  inherited;
end;

{ TXamlPreviewFrame }

class function TXamlPreviewFrame.HostKind: THostKind;
begin
  Result := hkPreview;
end;

constructor TXamlPreviewFrame.Create(AOwner: TComponent);
begin
  inherited;
  FHost := THostPanel.Create(Self, HostKind);
  FHost.Parent := Self;
  FHost.Align := alClient;
end;

class function TXamlDesignFrame.HostKind: THostKind;
begin
  Result := hkDesign;
end;

constructor TXamlDesignFrame.Create(AOwner: TComponent);
begin
  inherited;
  FCode := TXamlCodePane.Create(Self);
  FCode.Parent := Self;
  FSplitter := TSplitter.Create(Self);
  FSplitter.Parent := Self;
  FSplitter.ResizeStyle := rsUpdate;
  FSplitter.MinSize := 60;
  ApplyView(1, False);
end;

procedure TXamlDesignFrame.ApplyView(AMode: Integer; ASide: Boolean);
begin
  var Changed := (AMode <> FMode) or (ASide <> FSide) or not FCode.Visible;
  FMode := AMode;
  FSide := ASide;
  FCode.Visible := AMode > 0;
  FSplitter.Visible := AMode = 1;
  if AMode = 0 then
  begin
    Host.Align := alClient;
    Exit;
  end;
  if AMode = 2 then
  begin
    // XAML seul : l'aperçu se réduit à sa barre d'outils (on y rechoisit la vue)
    FCode.Align := alNone;
    Host.Align := alTop;
    Host.Height := MulDiv(38, CurrentPPI, 96);
    FCode.Align := alClient;
    Exit;
  end;
  Host.Align := alNone;
  if ASide then
  begin
    FCode.Align := alRight;
    if Changed then
      FCode.Width := ClientWidth * 45 div 100;
    FSplitter.Align := alRight;
    FSplitter.Left := FCode.Left - FSplitter.Width;
  end
  else
  begin
    FCode.Align := alBottom;
    if Changed then
      FCode.Height := ClientHeight * 45 div 100;
    FSplitter.Align := alBottom;
    FSplitter.Top := FCode.Top - FSplitter.Height;
  end;
  Host.Align := alClient;
end;

class function TXamlInspectorFrame.HostKind: THostKind;
begin
  Result := hkInspector;
end;

{ TPreviewManager }

constructor TPreviewManager.Create;
begin
  inherited Create;
  FHosts := TList<THostPanel>.Create;
  FIncoming := TQueue<TPair<Integer, string>>.Create;
  FSync := TXamlSyncAuthority.Create;
  FPark := AllocateHWnd(ParkProc);
  FTimer := TTimer.Create(nil);
  FTimer.Interval := ArrangeInterval;
  FTimer.OnTimer := Tick;
end;

destructor TPreviewManager.Destroy;
begin
  // message de l'aperçu encore en file : ne doit pas s'exécuter sur l'objet libéré
  // (déchargement du paquet)
  TThread.RemoveQueuedEvents(ProcessIncoming);
  FIncoming.Free;
  FSync.Free;
  FTimer.Free;
  // l'aperçu, enfant de la fenêtre d'attente, se ferme avec elle
  DeallocateHWnd(FPark);
  FHosts.Free;
  inherited;
end;

procedure TPreviewManager.ParkProc(var Message: TMessage);
begin
  if not HandleMessage(Message) then
    Message.Result := DefWindowProc(FPark, Message.Msg, Message.WParam, Message.LParam);
end;

function TPreviewManager.Alive: Boolean;
begin
  Result := (FPreviewWnd <> 0) and IsWindow(FPreviewWnd);
end;

function Usable(AHost: THostPanel): Boolean;
begin
  Result := AHost.HandleAllocated and not AHost.FDestroying and IsWindow(AHost.Handle);
end;

// Onglet Conception affiché, sinon fenêtre ancrable visible, sinon la fenêtre d'attente
function TPreviewManager.BestHost: HWND;
begin
  if (FDesign <> nil) and Usable(FDesign) then
    Exit(FDesign.Handle);
  for var H in FHosts do
    if (H.FKind = hkPreview) and Usable(H) and IsWindowVisible(H.Handle) then
      Exit(H.Handle);
  Result := FPark;
end;

function TPreviewManager.KindHost(AKind: THostKind): HWND;
begin
  for var H in FHosts do
    if (H.FKind = AKind) and Usable(H) and IsWindowVisible(H.Handle) then
      Exit(H.Handle);
  Result := 0;
end;

function TPreviewManager.InspectorHost: HWND;
begin
  Result := KindHost(hkInspector);
end;

procedure TPreviewManager.ArrangeDetached(var AWnd, AAsked: HWND; AHost: HWND; ACode: Integer);
begin
  if (AWnd <> 0) and not IsWindow(AWnd) then
    AWnd := 0;
  // fenêtre demandée : l'aperçu l'a créée dans l'hôte
  if (AWnd = 0) and (AAsked <> 0) then
  begin
    if IsWindow(AAsked) then
      AWnd := GetWindow(AAsked, GW_CHILD);
    if AWnd <> 0 then
      AAsked := 0;
  end;
  if AWnd <> 0 then
  begin
    var Wanted := AHost;
    if Wanted = 0 then
      Wanted := FPark;
    if GetParent(AWnd) <> Wanted then
      Place(AWnd, Wanted);
  end
  else if (AHost <> 0) and (AAsked <> AHost) then
  begin
    AAsked := AHost;
    Send(ACode, IntToStr(AHost));
  end;
end;

procedure TPreviewManager.Start(AParent: HWND);
var
  SI: TStartupInfo;
  PI: TProcessInformation;
begin
  var Exe := PreviewExePath;
  if not TFile.Exists(Exe) then
  begin
    for var H in FHosts do
      H.Caption := Format(XT(sExeNotFound), [sPreviewExe, Exe]);
    Exit;
  end;
  FillChar(SI, SizeOf(SI), 0);
  SI.cb := SizeOf(SI);
  // l'aperçu prend la langue de l'IDE
  var Cmd := Format('"%s" --host %d --lang %s', [Exe, AParent, XamlLanguageCode(XamlLanguage)]);
  UniqueString(Cmd);
  if CreateProcess(nil, PChar(Cmd), nil, nil, False, 0, nil, PChar(ExtractFilePath(Exe)), SI, PI) then
  begin
    CloseHandle(PI.hThread);
    CloseHandle(PI.hProcess);
    // la fenêtre de l'aperçu est attendue sous AParent (Tick)
    FStartHost := AParent;
    FStartTicks := 0;
    FLayout := '';
    FInspectorWnd := 0;
    FInspectorAsked := 0;
    FPaletteWnd := 0;
    FPaletteAsked := 0;
  end;
end;

// Déplace une fenêtre de l'aperçu sous AParent et lui en donne toute la place
procedure TPreviewManager.Place(AWnd, AParent: HWND);
var
  R: TRect;
begin
  Winapi.Windows.SetParent(AWnd, AParent);
  if GetClientRect(AParent, R) then
    SetWindowPos(AWnd, 0, 0, 0, R.Width, R.Height, SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
end;

procedure TPreviewManager.Arrange;
begin
  // onglet Conception affiché ou non : inspecteur, palette et structure XAML à la place
  // de ceux de Delphi
  UpdateSwap;
  // lancement en cours : la fenêtre de l'aperçu est l'enfant de l'hôte de lancement
  // qui contient la fenêtre de communication
  if (FStartHost <> 0) and not Alive then
  begin
    var Child := GetWindow(FStartHost, GW_CHILD);
    while Child <> 0 do
    begin
      if FindWindowEx(Child, 0, sIpcClass, nil) <> 0 then
      begin
        FPreviewWnd := Child;
        FStartHost := 0;
        // nouveau processus de l'aperçu : ses versions repartent de zéro
        FSync.ResetPeer;
        if FHasText then
          ShowText(FFile, FText);
        Break;
      end;
      Child := GetWindow(Child, GW_HWNDNEXT);
    end;
    Inc(FStartTicks);
    if (FStartHost <> 0) and (FStartTicks > 40) then
      FStartHost := 0;   // abandon : nouvel essai au prochain besoin
    if not Alive then
      Exit;
  end;
  var Target := BestHost;
  var Inspector := InspectorHost;
  if not Alive then
  begin
    // lancé seulement si un hôte visible l'attend
    if (FStartHost = 0) and ((Target <> FPark) or (Inspector <> 0)) then
      Start(Target);
    Exit;
  end;
  if GetParent(FPreviewWnd) <> Target then
    Place(FPreviewWnd, Target);
  // disposition selon l'hôte : Conception (aperçu et volet XAML) ou fenêtre Aperçu XAML
  var Layout := 'preview';
  if (FDesign <> nil) and Usable(FDesign) and (Target = FDesign.Handle) then
    Layout := 'design';
  if Layout <> FLayout then
  begin
    FLayout := Layout;
    Send(COPYDATA_LAYOUT, Layout);
  end;
  // inspecteur et palette à part
  ArrangeDetached(FInspectorWnd, FInspectorAsked, Inspector, COPYDATA_INSPECTOR);
  ArrangeDetached(FPaletteWnd, FPaletteAsked, KindHost(hkPalette), COPYDATA_PALETTE);
end;

procedure TPreviewManager.Tick(Sender: TObject);
begin
  try
    Arrange;
  except
    // ne jamais gêner l'IDE
  end;
end;

function TPreviewManager.IpcWindow: HWND;
begin
  if Alive then
    Result := FindWindowEx(FPreviewWnd, 0, sIpcClass, nil)
  else
    Result := 0;
end;

procedure TPreviewManager.Send(AKind: Integer; const AData: string);
begin
  // délai maximal : un aperçu occupé ou figé ne gèle pas l'IDE
  XamlIpcSend(IpcWindow, FPark, AKind, AData, 1000);
end;

procedure TPreviewManager.ShowText(const AFile, AText: string);
var
  Ack: Cardinal;
begin
  FFile := AFile;
  FText := AText;
  FHasText := True;
  // chaque envoi a sa version ; l'accusé dit à l'aperçu quelle est sa dernière
  // modification traitée (il ignore un texte qui ne la contient pas encore)
  var Version := FSync.Outgoing(AFile, AText, Ack);
  Send(COPYDATA_CONTENT, XamlSyncFormat(Version, Ack, AFile, AText));
end;

procedure TPreviewManager.SendLastText;
begin
  if FHasText then
    ShowText(FFile, FText);
end;

procedure TPreviewManager.HostCreated(AHost: THostPanel);
begin
  Arrange;
end;

procedure TPreviewManager.Prewarm;
begin
  if not Alive and (FStartHost = 0) then
    Start(FPark);
end;

// La fenêtre de AHost va être détruite : ce qu'elle contient part dans la fenêtre d'attente
procedure TPreviewManager.HostDestroying(AHost: THostPanel);
begin
  if FDesign = AHost then
    FDesign := nil;
  var H := AHost.Handle;
  if Alive and (GetParent(FPreviewWnd) = H) then
    Place(FPreviewWnd, FPark);
  if (FInspectorWnd <> 0) and IsWindow(FInspectorWnd) and (GetParent(FInspectorWnd) = H) then
    Place(FInspectorWnd, FPark);
  if FInspectorAsked = H then
    FInspectorAsked := 0;
  if (FPaletteWnd <> 0) and IsWindow(FPaletteWnd) and (GetParent(FPaletteWnd) = H) then
    Place(FPaletteWnd, FPark);
  if FPaletteAsked = H then
    FPaletteAsked := 0;
  if FStartHost = H then
    FStartHost := 0;
end;

procedure TPreviewManager.HostFreed(AHost: THostPanel);
begin
  if FDesign = AHost then
    FDesign := nil;
  FHosts.Remove(AHost);
end;

procedure TPreviewManager.ShowDesign(AHost: THostPanel);
begin
  // autre onglet Conception : la disposition lui est renvoyée (l'aperçu répond par la vue
  // choisie, que son cadre applique)
  if FDesign <> AHost then
    FLayout := '';
  FDesign := AHost;
  Arrange;
end;

procedure TPreviewManager.HideDesign(AHost: THostPanel);
begin
  if FDesign = AHost then
  begin
    FDesign := nil;
    Arrange;
  end;
end;

function TPreviewManager.HandleMessage(var Message: TMessage): Boolean;
begin
  Result := True;
  if Message.Msg = WM_WINUI_RENDER then
  begin
    GRenderMs := Integer(Message.WParam);
    Exit;
  end;
  if Message.Msg = WM_WINUI_KEY then
  begin
    if Assigned(GOnPreviewKey) then
      GOnPreviewKey(Message.WParam = 2);
    Exit;
  end;
  if Message.Msg = WM_COPYDATA then
  begin
    // message de l'aperçu (sélection, inspecteur) : traité plus tard, l'aperçu
    // attend la fin de SendMessage ; seul notre aperçu est écouté
    if not Alive or not XamlIpcSameProcess(HWND(Message.WParam), FPreviewWnd) then
    begin
      Message.Result := 0;
      Exit;
    end;
    var Kind: Integer;
    var Data: string;
    XamlIpcRead(Message.LParam, Kind, Data);
    FIncoming.Enqueue(TPair<Integer, string>.Create(Kind, Data));
    if not FIncomingQueued then
    begin
      FIncomingQueued := True;
      TThread.ForceQueue(nil, ProcessIncoming);
    end;
    Message.Result := 1;
    Exit;
  end;
  Result := False;
end;

// Messages de l'aperçu reçus, dans l'ordre (hors de SendMessage)
procedure TPreviewManager.ProcessIncoming;
begin
  FIncomingQueued := False;
  while FIncoming.Count > 0 do
  begin
    var Item := FIncoming.Dequeue;
    var Kind := Item.Key;
    var Data := Item.Value;
    try
      case Kind of
        HOST_VIEWMODE:
          // « mode;côte-à-côte » : vue choisie dans la barre de l'aperçu (onglet Conception)
          if (FDesign <> nil) and (FDesign.Owner is TXamlDesignFrame) then
          begin
            var Parts := Data.Split([';']);
            if Length(Parts) = 2 then
              TXamlDesignFrame(FDesign.Owner).ApplyView(StrToIntDef(Parts[0], 1), Parts[1] = '1');
          end;
        HOST_ERROR:
          // « ligne;colonne#0message » (ou « 0 ») : erreur de chargement, montrée dans le volet XAML
          if GActiveCodePane <> nil then
          begin
            var P := Pos(#0, Data);
            var Head := Data;
            if P > 0 then
              Head := Copy(Data, 1, P - 1);
            var LC := Head.Split([';']);
            if (P > 0) and (Length(LC) = 2) then
              GActiveCodePane.SetError(StrToIntDef(LC[0], 0), StrToIntDef(LC[1], 0), Copy(Data, P + 1, MaxInt))
            else
              GActiveCodePane.SetError(0, 0, '');
          end;
      else
        begin
          if Assigned(GOnPreviewCommand) then
            GOnPreviewCommand(Kind, Data);
          // élément sélectionné dans l'aperçu : aussi dans la Structure XAML, après les
          // éditeurs (un échec de l'arbre ne doit pas les priver de la sélection)
          if (Kind = HOST_SELECT) and (GOutline <> nil) then
            try
              var LC := Data.Split([';']);
              if Length(LC) >= 2 then
                GOutline.SelectAtTag(StrToIntDef(LC[0], 0), StrToIntDef(LC[1], 0));
            except
              on E: Exception do
                XamlLog(E.Message);
            end;
        end;
      end;
    except
      // ne jamais gêner l'IDE
    end;
    // GOnPreviewCommand a pu décharger l'expert (GManager libéré) : arrêt
    if GManager <> Self then
      Exit;
  end;
end;

procedure TPreviewManager.UpdateSwap;
begin
  // la création du panneau rappelle Arrange (HostCreated) : pas de réentrée
  if FSwapping or (GInspectorSwap = nil) or (GPaletteSwap = nil) or (GStructureSwap = nil) then
    Exit;
  FSwapping := True;
  try
    var On := (FDesign <> nil) and Usable(FDesign) and IsWindowVisible(FDesign.Handle);
    GInspectorSwap.SetActive(On);
    GPaletteSwap.SetActive(On);
    GStructureSwap.SetActive(On);
  finally
    FSwapping := False;
  end;
end;

{ TToolSwap }

constructor TToolSwap.Create(AKind: TSwapKind);
begin
  inherited Create(nil);
  FKind := AKind;
end;

destructor TToolSwap.Destroy;
begin
  SetActive(False);
  if FPanel <> nil then
  begin
    FPanel.RemoveFreeNotification(Self);
    FreeAndNil(FPanel);
  end;
  if FForm <> nil then
    FForm.RemoveFreeNotification(Self);
  inherited;
end;

procedure TToolSwap.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if Operation <> opRemove then
    Exit;
  // fenêtre de Delphi détruite : le panneau, son enfant, part avec elle
  if AComponent = FForm then
  begin
    FForm := nil;
    FActive := False;
    FOldCaption := '';
  end;
  if AComponent = FPanel then
  begin
    if FPanel = GOutline then
      GOutline := nil;
    FPanel := nil;
  end;
end;

// Inspecteur d'objets, palette ou structure de RAD Studio : par le nom de la fiche,
// sinon par son titre
function TToolSwap.FindForm: TCustomForm;
var
  Names, Captions: TArray<string>;
begin
  case FKind of
    skInspector:
      begin
        Names := ['PropertyInspector'];
        Captions := ['Object Inspector', 'Inspecteur d''objets', 'Objektinspektor', 'オブジェクト インスペクタ'];
      end;
    skPalette:
      begin
        Names := ['ToolForm', 'PaletteForm', 'ToolPaletteForm', 'ComponentPaletteForm'];
        Captions := ['Tool Palette', 'Palette', 'Tool-Palette', 'ツール パレット'];
      end;
  else
    begin
      Names := ['StructureViewForm', 'StructureView', 'StructureForm', 'ExplorerForm'];
      Captions := ['Structure', 'Struktur', '構造'];
    end;
  end;
  for var N in Names do
    for var I := 0 to Screen.FormCount - 1 do
      if SameText(Screen.Forms[I].Name, N) or SameText(Screen.Forms[I].ClassName, 'T' + N) then
        Exit(Screen.Forms[I]);
  for var C in Captions do
    for var I := 0 to Screen.FormCount - 1 do
      if SameText(Screen.Forms[I].Caption, C) then
        Exit(Screen.Forms[I]);
  Result := nil;
end;

procedure TToolSwap.SetActive(AOn: Boolean);
begin
  if not AOn then
  begin
    // retour à Delphi : panneau masqué, titre rendu ; cherché de nouveau au prochain passage
    FSearched := False;
    if not FActive then
      Exit;
    FActive := False;
    if FPanel <> nil then
      FPanel.Visible := False;
    if (FForm <> nil) and (FOldCaption <> '') then
      FForm.Caption := FOldCaption;
    FOldCaption := '';
    Exit;
  end;
  if FActive then
    Exit;
  if FForm = nil then
  begin
    if FSearched then
      Exit;
    FSearched := True;
    FForm := FindForm;
    if FForm = nil then
    begin
      // diagnostic : fiches visibles de l'IDE (nom et classe)
      var List := '';
      for var I := 0 to Screen.FormCount - 1 do
        if Screen.Forms[I].Visible then
          List := List + Format('%s (%s); ', [Screen.Forms[I].Name, Screen.Forms[I].ClassName]);
      case FKind of
        skInspector: XamlLog(Format(XT(sSwapNotFound), [XT(sObjectInspector), List]));
        skPalette: XamlLog(Format(XT(sSwapNotFound), [XT(sToolPalette), List]));
      else
        XamlLog(Format(XT(sSwapNotFound), [XT(sStructure), List]));
      end;
      Exit;
    end;
    FForm.FreeNotification(Self);
  end;
  if FPanel = nil then
  begin
    case FKind of
      skInspector: FPanel := THostPanel.Create(nil, hkInspector);
      skPalette: FPanel := THostPanel.Create(nil, hkPalette);
    else
      begin
        GOutline := TXamlOutline.Create(nil);
        FPanel := GOutline;
      end;
    end;
    FPanel.FreeNotification(Self);
    FPanel.Visible := False;
    FPanel.Parent := FForm;
    // arbre : texte du .xaml affiché
    if (FPanel = GOutline) and (GLastFile <> '') then
      GOutline.SetText(GLastFile, GLastText);
  end;
  FActive := True;
  // tout le client de la fenêtre, barres d'outils et recherche de Delphi comprises
  FPanel.Anchors := [];
  FPanel.SetBounds(0, 0, FForm.ClientWidth, FForm.ClientHeight);
  FPanel.Anchors := [akLeft, akTop, akRight, akBottom];
  FPanel.Visible := True;
  FPanel.BringToFront;
  FOldCaption := FForm.Caption;
  case FKind of
    skInspector: FForm.Caption := XT(sPropertiesMenu);
    skPalette: FForm.Caption := XT(sPaletteCaption);
  else
    FForm.Caption := XT(sStructureCaption);
  end;
end;

{ TXamlDock }

constructor TXamlDock.Create(const ACaption, AIdentifier: string; AFrameClass: TCustomFrameClass);
begin
  inherited Create;
  FCaption := ACaption;
  FIdentifier := AIdentifier;
  FFrameClass := AFrameClass;
end;

function TXamlDock.GetCaption: string;
begin
  Result := FCaption;
end;

function TXamlDock.GetIdentifier: string;
begin
  Result := FIdentifier;
end;

function TXamlDock.GetFrameClass: TCustomFrameClass;
begin
  Result := FFrameClass;
end;

procedure TXamlDock.FrameCreated(AFrame: TCustomFrame);
begin
end;

function TXamlDock.GetMenuActionList: TCustomActionList;
begin
  Result := nil;
end;

function TXamlDock.GetMenuImageList: TCustomImageList;
begin
  Result := nil;
end;

procedure TXamlDock.CustomizePopupMenu(PopupMenu: TPopupMenu);
begin
end;

function TXamlDock.GetToolBarActionList: TCustomActionList;
begin
  Result := nil;
end;

function TXamlDock.GetToolBarImageList: TCustomImageList;
begin
  Result := nil;
end;

procedure TXamlDock.CustomizeToolBar(ToolBar: TToolBar);
begin
end;

procedure TXamlDock.SaveWindowState(Desktop: TCustomIniFile; const Section: string; IsProject: Boolean);
begin
end;

procedure TXamlDock.LoadWindowState(Desktop: TCustomIniFile; const Section: string);
begin
end;

function TXamlDock.GetEditState: TEditState;
begin
  Result := [];
end;

function TXamlDock.EditAction(Action: TEditAction): Boolean;
begin
  Result := False;
end;

{ TXamlDesignView }

function ContextFile(const AContext: IInterface): string;
begin
  Result := '';
  var Services: IOTAEditorViewServices;
  if (AContext <> nil) and Supports(BorlandIDEServices, IOTAEditorViewServices, Services) then
    Services.ContextToFilename(AContext, Result);
end;

function TXamlDesignView.GetCanCloneView: Boolean;
begin
  Result := False;
end;

function TXamlDesignView.GetCaption: string;
begin
  Result := XT(sDesignTab);
end;

function TXamlDesignView.GetPriority: Integer;
begin
  Result := svpHigh;   // comme le concepteur de fiches : juste après « Code »
end;

function TXamlDesignView.GetViewIdentifier: string;
begin
  Result := sDesignViewId;
end;

// Unité d'une fenêtre XAML : .pas avec un .xaml de même nom et sans fiche VCL (.dfm)
function IsCodeBehindFile(const AFile: string): Boolean;
begin
  Result := SameText(ExtractFileExt(AFile), '.pas') and TFile.Exists(ChangeFileExt(AFile, '.xaml')) and
    not TFile.Exists(ChangeFileExt(AFile, '.dfm'));
end;

function TXamlDesignView.Handles(const AContext: IInterface): Boolean;
begin
  Result := IsCodeBehindFile(ContextFile(AContext));
end;

procedure TXamlDesignView.Display(const AContext: IInterface; AViewObject: TObject);
begin
  // appelé par l'IDE : une erreur (fichier illisible, tampon) est notée, pas levée
  try
    DoDisplay(AContext, AViewObject);
  except
    on E: Exception do
      XamlLog(E.Message);
  end;
end;

procedure TXamlDesignView.DoDisplay(const AContext: IInterface; AViewObject: TObject);
begin
  if not (AViewObject is TXamlPreviewFrame) then
    Exit;
  var Host := TXamlPreviewFrame(AViewObject).Host;
  if AContext = nil then
  begin
    GManager.HideDesign(Host);
    if (AViewObject is TXamlDesignFrame) and (GActiveCodePane = TXamlDesignFrame(AViewObject).Code) then
      GActiveCodePane := nil;
    Exit;
  end;
  // le XAML de cette unité, s'il n'est pas déjà celui de l'aperçu ; ouvert dans l'IDE
  // (sans onglet au premier plan) pour que le volet XAML et la conception écrivent dans son tampon
  var F := ChangeFileExt(ContextFile(AContext), '.xaml');
  if (BorlandIDEServices as IOTAModuleServices).FindModule(F) = nil then
    (BorlandIDEServices as IOTAModuleServices).OpenModule(F);
  if not SameText(F, GLastFile) then
    try
      XamlPreviewShowText(F, XamlBufferText(F));
    except
      // fichier illisible : l'aperçu garde le précédent
    end;
  // volet XAML de l'onglet : le tampon du .xaml
  if AViewObject is TXamlDesignFrame then
    try
      TXamlDesignFrame(AViewObject).Code.Load(F, XamlBufferText(F));
    except
    end;
  GManager.ShowDesign(Host);
end;

// Menu Édition de l'IDE (Annuler, Couper, Copier, Coller…) : au volet XAML s'il a le focus
function TXamlDesignView.EditAction(const AContext: IInterface; Action: TEditAction; AViewObject: TObject): Boolean;
begin
  Result := (AViewObject is TXamlDesignFrame) and TXamlDesignFrame(AViewObject).Code.EditAction(Action);
end;

function TXamlDesignView.GetEditState(const AContext: IInterface; AViewObject: TObject): TEditState;
begin
  if AViewObject is TXamlDesignFrame then
    Result := TXamlDesignFrame(AViewObject).Code.EditState
  else
    Result := [];
end;

procedure TXamlDesignView.Hide(const AContext: IInterface; AViewObject: TObject);
begin
  if (AViewObject is TXamlDesignFrame) and (GActiveCodePane = TXamlDesignFrame(AViewObject).Code) then
    GActiveCodePane := nil;
  if AViewObject is TXamlPreviewFrame then
    GManager.HideDesign(TXamlPreviewFrame(AViewObject).Host);
end;

procedure TXamlDesignView.ViewClosed(const AContext: IInterface; AViewObject: TObject);
begin
  Hide(AContext, AViewObject);
end;

function TXamlDesignView.GetFrameClass: TCustomFrameClass;
begin
  Result := TXamlDesignFrame;
end;

procedure TXamlDesignView.FrameCreated(AFrame: TCustomFrame);
begin
end;

{ TEditorWatcher }

constructor TEditorWatcher.Create;
begin
  inherited Create;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := MaxTypingPause;
  FTimer.OnTimer := TimerTick;
end;

destructor TEditorWatcher.Destroy;
begin
  // détruit par l'IDE (dernière référence) : plus jamais déréférencé
  if GWatcher = Self then
    GWatcher := nil;
  FTimer.Free;
  inherited;
end;

procedure TEditorWatcher.SendView;
begin
  if FFile = '' then
    Exit;
  var Editor := XamlFindSourceEditor(FFile);
  if Editor <> nil then
    XamlPreviewShowText(FFile, XamlReaderText(Editor.CreateReader));
end;

procedure TEditorWatcher.TimerTick(Sender: TObject);
begin
  FTimer.Enabled := False;
  try
    SendView;
  except
    // ne jamais gêner l'éditeur
  end;
end;

procedure TEditorWatcher.EditorViewActivated(const EditWindow: INTAEditWindow; const EditView: IOTAEditView);
begin
  if (EditView = nil) or (EditView.Buffer = nil) then
    Exit;
  // unité XAML ouverte : l'aperçu se lance déjà, caché
  if (GManager <> nil) and (IsXamlFile(EditView.Buffer.FileName) or IsCodeBehindFile(EditView.Buffer.FileName)) then
    GManager.Prewarm;
  if IsXamlFile(EditView.Buffer.FileName) then
  begin
    FFile := EditView.Buffer.FileName;
    FTimer.Enabled := False;
    FTimer.Interval := XamlTypingPause;
    FTimer.Enabled := True;
  end;
end;

procedure TEditorWatcher.EditorViewModified(const EditWindow: INTAEditWindow; const EditView: IOTAEditView);
begin
  if (EditView <> nil) and (EditView.Buffer <> nil) and IsXamlFile(EditView.Buffer.FileName) then
  begin
    FFile := EditView.Buffer.FileName;
    // pause de frappe : le texte part XamlTypingPause ms après la dernière touche
    FTimer.Enabled := False;
    FTimer.Interval := XamlTypingPause;
    FTimer.Enabled := True;
  end;
end;

procedure TEditorWatcher.WindowShow(const EditWindow: INTAEditWindow; Show, LoadedFromDesktop: Boolean);
begin
end;

procedure TEditorWatcher.WindowNotification(const EditWindow: INTAEditWindow; Operation: TOperation);
begin
end;

procedure TEditorWatcher.WindowActivated(const EditWindow: INTAEditWindow);
begin
end;

procedure TEditorWatcher.WindowCommand(const EditWindow: INTAEditWindow; Command, Param: Integer;
  var Handled: Boolean);
begin
end;

procedure TEditorWatcher.DockFormVisibleChanged(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
begin
end;

procedure TEditorWatcher.DockFormUpdated(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
begin
end;

procedure TEditorWatcher.DockFormRefresh(const EditWindow: INTAEditWindow; DockForm: TDockableForm);
begin
end;

{ TMenuHandler }

procedure TMenuHandler.ShowPreview(Sender: TObject);
begin
  ShowXamlPreview;
end;

procedure TMenuHandler.ShowInspector(Sender: TObject);
begin
  ShowXamlInspector;
end;

{ API }

procedure ShowDock(const ADock: INTACustomDockableForm; var AForm: TCustomForm);
var
  Services: INTAServices;
begin
  if not Supports(BorlandIDEServices, INTAServices, Services) then
    Exit;
  if AForm = nil then
  begin
    AForm := Services.CreateDockableForm(ADock);
    XamlTrackFree(AForm, @AForm);
  end;
  AForm.Show;
  AForm.BringToFront;
  GManager.Arrange;
end;

procedure ShowXamlPreview;
begin
  ShowDock(GPreviewDock, GPreviewForm);
end;

procedure ShowXamlInspector;
begin
  ShowDock(GInspectorDock, GInspectorForm);
end;

procedure FocusXamlPreview;
begin
  if not XamlPreviewInDesignTab then
    ShowXamlPreview;
  GManager.Send(COPYDATA_FOCUS, '');
end;

function XamlPreviewFile: string;
begin
  Result := GLastFile;
end;

procedure XamlPreviewSend(AKind: Integer; const AData: string);
begin
  if GManager <> nil then
    GManager.Send(AKind, AData);
end;

function XamlTypingPause: Integer;
begin
  // deux rendus de marge (mise en page comprise), jamais moins que MinTypingPause
  if GRenderMs < 0 then
    Result := MinTypingPause
  else
    Result := EnsureRange(GRenderMs * 2 + 40, MinTypingPause, MaxTypingPause);
end;

function XamlPreviewTextPending: Boolean;
begin
  Result := (GWatcher <> nil) and GWatcher.FTimer.Enabled;
end;

type
  // Application en cours de débogage : le .xaml modifié est enregistré après une courte
  // pause, son rechargement à chaud (WinUI.Xaml.Runtime) suit donc la frappe
  TDebugSaver = class
    procedure Tick(Sender: TObject);
  end;

var
  GDebugSave: TTimer;
  GDebugSaver: TDebugSaver;
  GDebugSaveFile: string;

procedure TDebugSaver.Tick(Sender: TObject);
begin
  GDebugSave.Enabled := False;
  try
    var Module := (BorlandIDEServices as IOTAModuleServices).FindModule(GDebugSaveFile);
    if Module <> nil then
      Module.Save(False, True);
  except
    // ne jamais gêner l'éditeur
  end;
end;

procedure ScheduleDebugSave(const AFile: string);
var
  Debugger: IOTADebuggerServices;
begin
  if not Supports(BorlandIDEServices, IOTADebuggerServices, Debugger) or (Debugger.ProcessCount = 0) or
    not IsXamlFile(AFile) then
    Exit;
  if GDebugSave = nil then
  begin
    GDebugSaver := TDebugSaver.Create;
    GDebugSave := TTimer.Create(nil);
    GDebugSave.Interval := 500;
    GDebugSave.OnTimer := GDebugSaver.Tick;
  end;
  GDebugSaveFile := AFile;
  GDebugSave.Enabled := False;
  GDebugSave.Enabled := True;
end;

procedure XamlOutlineCaret(ALine, ACol: Integer);
begin
  if GOutline <> nil then
    GOutline.SelectAtCaret(ALine, ACol);
end;

procedure XamlPreviewShowText(const AFile, AText: string);
begin
  ScheduleDebugSave(AFile);
  GLastFile := AFile;
  GLastText := AText;
  if GActiveCodePane <> nil then
    GActiveCodePane.ExternalText(AFile, AText);
  if GOutline <> nil then
    GOutline.SetText(AFile, AText);
  if Assigned(GOnXamlText) then
    try
      GOnXamlText(AFile, AText);
    except
      // ne jamais gêner l'éditeur
    end;
  if GManager <> nil then
    GManager.ShowText(AFile, AText);
end;

function XamlPreviewResolveText(AVersion, ABase: Cardinal; const AFile, AText, ACurrent: string): string;
begin
  if GManager = nil then
    Result := AText
  else
    Result := GManager.FSync.Resolve(AVersion, ABase, AFile, AText, ACurrent);
end;

function XamlPreviewAckPending: Boolean;
begin
  Result := (GManager <> nil) and GManager.FSync.AckPending;
end;

procedure XamlPreviewResendText;
begin
  if GManager <> nil then
    GManager.SendLastText;
end;

function XamlPreviewInDesignTab: Boolean;
begin
  // affiché à l'écran : ailleurs (fiche VCL, autre fenêtre d'édition), F12 reste celle de l'IDE
  Result := (GManager <> nil) and (GManager.FDesign <> nil) and GManager.FDesign.HandleAllocated and
    IsWindowVisible(GManager.FDesign.Handle);
end;

// Éditeur de source de l'unité, ouverte et montrée
function ShownSourceEditor(const APas: string): IOTASourceEditor;
begin
  Result := nil;
  (BorlandIDEServices as IOTAActionServices).OpenFile(APas);
  var Module := (BorlandIDEServices as IOTAModuleServices).FindModule(APas);
  if Module = nil then
    Exit;
  for var I := 0 to Module.ModuleFileCount - 1 do
    if Supports(Module.ModuleFileEditors[I], IOTASourceEditor, Result) and SameText(Result.FileName, APas) then
    begin
      Result.Show;
      Exit;
    end;
  Result := nil;
end;

procedure ShowXamlDesign(const APas: string);
begin
  var Editor := ShownSourceEditor(APas);
  if Editor <> nil then
    Editor.SwitchToView(sDesignViewId);
end;

function ClickCodeTab: string; forward;

{ Ouverture sur l'onglet Conception }

type
  TDesignOnOpen = class
  private
    FTimer: TTimer;
    FFile: string;
    FTries: Integer;
    FSelection: Boolean;   // double-clic / Entrée dans le gestionnaire de projets
    procedure Tick(Sender: TObject);
    procedure TickSelection;
    procedure Run;
  public
    destructor Destroy; override;
    procedure Start(const AFile: string);
    procedure StartSelection(const AFile: string);
  end;

var
  GDesignOnOpen: TDesignOnOpen;
  GCodeRequestedAt: UInt64;   // GetTickCount64 de la dernière demande du code
  GProjectLoadAt: UInt64;     // début du chargement d'un projet (0 : aucun)

const
  CodeRequestDelay = 3000;    // ms pendant lesquels une ouverture suit une demande du code
  ProjectLoadMax = 60000;     // ms au plus pour un chargement de projet (bureau compris)
  DesignOpenTries = 20;       // essais (toutes les 150 ms) le temps que la vue existe

procedure XamlCodeRequested;
begin
  GCodeRequestedAt := GetTickCount64;
end;

procedure XamlProjectLoading(ALoading: Boolean);
begin
  if ALoading then
    GProjectLoadAt := GetTickCount64
  else
    GProjectLoadAt := 0;
end;

procedure XamlFileOpened(const AFile: string);
begin
  if not IsCodeBehindFile(AFile) then
    Exit;
  if (GProjectLoadAt <> 0) and (GetTickCount64 - GProjectLoadAt < ProjectLoadMax) then
    Exit;
  if GDesignOnOpen = nil then
    GDesignOnOpen := TDesignOnOpen.Create;
  GDesignOnOpen.Start(AFile);
end;

// Double-clic et Entrée dans l'arbre du gestionnaire de projets : crochets du seul
// thread de l'IDE (l'arbre n'expose pas d'événement par l'API)
var
  GMouseHook: HHOOK;
  GKeyHook: HHOOK;

function IsProjectTree(AWnd: HWND): Boolean;
begin
  var Control := FindControl(AWnd);
  if (Control = nil) or not Control.ClassName.Contains('Tree') then
    Exit(False);
  var Form := GetParentForm(Control, False);
  Result := (Form <> nil) and (Form.ClassName.Contains('ProjectManager') or string(Form.Name).Contains('ProjectManager'));
end;

// Élément choisi (avant que l'IDE ne traite le double-clic) : une unité XAML pas encore
// ouverte s'ouvrira sur l'onglet Conception ; déjà ouverte, elle garde son onglet
procedure ProjectItemChosen;
begin
  var Ident := '';
  var Manager: IOTAProjectManager;
  if Supports(BorlandIDEServices, IOTAProjectManager, Manager) then
    Manager.GetCurrentSelection(Ident);
  if not IsCodeBehindFile(Ident) then
    Exit;
  // déjà ouverte dans un onglet (chargée sans vue, par une synchronisation, elle ne l'est pas)
  var Editor := XamlFindSourceEditor(Ident);
  if (Editor <> nil) and (Editor.EditViewCount > 0) then
    Exit;
  if GDesignOnOpen = nil then
    GDesignOnOpen := TDesignOnOpen.Create;
  GDesignOnOpen.StartSelection(Ident);
end;

function MouseHookProc(Code: Integer; WParam: WPARAM; LParam: LPARAM): LRESULT; stdcall;
begin
  try
    if (Code = HC_ACTION) and (WParam = WM_LBUTTONDBLCLK) and IsProjectTree(PMouseHookStruct(LParam).hwnd) then
      ProjectItemChosen;
  except
    // ne jamais gêner la souris de l'IDE
  end;
  Result := CallNextHookEx(GMouseHook, Code, WParam, LParam);
end;

function KeyHookProc(Code: Integer; WParam: WPARAM; LParam: LPARAM): LRESULT; stdcall;
begin
  try
    // Entrée appuyée (ni relâchée, ni répétée) dans l'arbre
    if (Code = HC_ACTION) and (WParam = VK_RETURN) and (LParam and $C0000000 = 0) and
      IsProjectTree(GetFocus) then
      ProjectItemChosen;
  except
  end;
  Result := CallNextHookEx(GKeyHook, Code, WParam, LParam);
end;

procedure InstallProjectHooks;
begin
  GMouseHook := SetWindowsHookEx(WH_MOUSE, @MouseHookProc, 0, GetCurrentThreadId);
  GKeyHook := SetWindowsHookEx(WH_KEYBOARD, @KeyHookProc, 0, GetCurrentThreadId);
end;

procedure RemoveProjectHooks;
begin
  if GMouseHook <> 0 then
    UnhookWindowsHookEx(GMouseHook);
  if GKeyHook <> 0 then
    UnhookWindowsHookEx(GKeyHook);
  GMouseHook := 0;
  GKeyHook := 0;
end;

destructor TDesignOnOpen.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TDesignOnOpen.Run;
begin
  if FTimer = nil then
  begin
    FTimer := TTimer.Create(nil);
    FTimer.Interval := 150;
    FTimer.OnTimer := Tick;
  end;
  FTries := DesignOpenTries;
  FTimer.Enabled := False;
  FTimer.Enabled := True;
end;

procedure TDesignOnOpen.Start(const AFile: string);
begin
  if FSelection and FTimer.Enabled then
    Exit;   // le double-clic en cours décide
  FSelection := False;
  FFile := AFile;
  Run;
end;

procedure TDesignOnOpen.StartSelection(const AFile: string);
begin
  FSelection := True;
  FFile := AFile;
  Run;
end;

// Double-clic (ou Entrée) dans le gestionnaire de projets sur une unité XAML fermée :
// une fois ouverte et devant, elle passe sur l'onglet Conception (comme une fiche VCL)
procedure TDesignOnOpen.TickSelection;
begin
  var Editor := XamlFindSourceEditor(FFile);
  if (Editor = nil) or (Editor.EditViewCount = 0) then
    Exit;   // pas encore ouverte : essai suivant
  var Top := (BorlandIDEServices as IOTAEditorServices).TopBuffer;
  if (Top = nil) or not SameText(Top.FileName, FFile) then
    Exit;   // pas encore devant (ou double-clic sans ouverture : abandon au bout des essais)
  FTimer.Enabled := False;
  Editor.SwitchToView(sDesignViewId);
end;

// La vue de l'unité existe : onglet Conception si l'ouverture était simple. Pas pour une
// navigation (erreur, débogueur, recherche : curseur plus loin que la ligne 1), une unité
// ouverte en arrière-plan ou juste après une demande du code.
procedure TDesignOnOpen.Tick(Sender: TObject);
begin
  try
    Dec(FTries);
    if FTries <= 0 then
      FTimer.Enabled := False;
    if FSelection then
    begin
      TickSelection;
      Exit;
    end;
    if GetTickCount64 - GCodeRequestedAt < CodeRequestDelay then
    begin
      FTimer.Enabled := False;
      Exit;
    end;
    var Debugger: IOTADebuggerServices;
    if Supports(BorlandIDEServices, IOTADebuggerServices, Debugger) and (Debugger.ProcessCount > 0) then
    begin
      FTimer.Enabled := False;
      Exit;
    end;
    var Editor := XamlFindSourceEditor(FFile);
    if (Editor = nil) or (Editor.EditViewCount = 0) then
      Exit;   // pas encore là : essai suivant
    FTimer.Enabled := False;
    var Top := (BorlandIDEServices as IOTAEditorServices).TopBuffer;
    if (Top = nil) or not SameText(Top.FileName, FFile) then
      Exit;
    if Editor.EditViews[0].CursorPos.Line > 1 then
      Exit;
    Editor.SwitchToView(sDesignViewId);
  except
    // ne jamais gêner l'ouverture
    FTimer.Enabled := False;
  end;
end;

procedure ShowXamlCode(const APas: string);
begin
  XamlCodeRequested;
  var Editor := ShownSourceEditor(APas);
  if Editor = nil then
    Exit;
  // onglet « Code » : sa vue, par son identifiant (ni Conception, ni Historique)
  var Target := '';
  for var I := 0 to Editor.GetSubViewCount - 1 do
  begin
    var Id := Editor.GetSubViewIdentifier(I);
    if (Target = '') and (Id <> sDesignViewId) and not Id.ToLower.Contains('histor') and
      not Id.ToLower.Contains('design') then
      Target := Id;
  end;
  if Target <> '' then
    Editor.SwitchToView(Target)
  else
    Editor.SwitchToView(0);
  // toujours sur la Conception : l'onglet « Code » de la barre d'onglets de la fenêtre
  if GManager.FDesign <> nil then
    ClickCodeTab;
end;

// Copie horodatée des messages dans %TEMP%\WinUIForDelphi\ide.log, à joindre à un
// signalement de bogue. Au-delà de 1 Mo, le journal devient ide.old.log.
procedure XamlLogToFile(const AText: string);
const
  MaxSize = 1024 * 1024;
begin
  try
    var Dir := TPath.Combine(TPath.GetTempPath, 'WinUIForDelphi');
    ForceDirectories(Dir);
    var LogFile := TPath.Combine(Dir, 'ide.log');
    if TFile.Exists(LogFile) and (TFile.GetSize(LogFile) > MaxSize) then
      TFile.Copy(LogFile, TPath.Combine(Dir, 'ide.old.log'), True);
    if TFile.Exists(LogFile) and (TFile.GetSize(LogFile) > MaxSize) then
      TFile.Delete(LogFile);
    TFile.AppendAllText(LogFile, FormatDateTime('yyyy-mm-dd hh:nn:ss', Now) + '  ' + AText + sLineBreak,
      TEncoding.UTF8);
  except
    // journal facultatif : jamais d'erreur dans l'IDE à cause de lui
  end;
end;

procedure XamlLog(const AText: string);
var
  Services: IOTAMessageServices;
begin
  XamlLogToFile(AText);
  if not Supports(BorlandIDEServices, IOTAMessageServices, Services) then
    Exit;
  var Group := Services.GetGroup('WinUI for Delphi');
  if Group = nil then
    Group := Services.AddMessageGroup('WinUI for Delphi');
  Services.AddTitleMessage(XamlLabel('WinUI for Delphi', AText), Group);
end;

// Barre des onglets du bas de la fenêtre d'édition (Code | Conception | Historique) :
// un contrôle avec des propriétés publiées Tabs (TStrings) et TabIndex, dont les
// onglets comprennent « Conception ». L'onglet Code (premier) est sélectionné.
function ClickCodeTab: string;

  function Search(AControl: TWinControl): string;
  begin
    Result := '';
    for var I := 0 to AControl.ControlCount - 1 do
    begin
      var C := AControl.Controls[I];
      if IsPublishedProp(C, 'Tabs') and IsPublishedProp(C, 'TabIndex') and
        (GetObjectProp(C, 'Tabs') is TStrings) then
      begin
        var Tabs := TStrings(GetObjectProp(C, 'Tabs'));
        if Tabs.IndexOf(XT(sDesignTab)) >= 0 then
        begin
          SetOrdProp(C, 'TabIndex', 0);
          Exit(Format('%s (%s) -> %s', [C.Name, C.ClassName, Tabs[0]]));
        end;
      end;
      if C is TWinControl then
      begin
        Result := Search(TWinControl(C));
        if Result <> '' then
          Exit;
      end;
    end;
  end;

begin
  Result := '';
  var Services: INTAEditorServices;
  if not Supports(BorlandIDEServices, INTAEditorServices, Services) or (Services.TopEditWindow = nil) then
    Exit;
  var Form := Services.TopEditWindow.Form;
  if Form <> nil then
  begin
    var Found := Search(Form);
    if Found <> '' then
      Result := Found;
  end;
end;

{ Objets détruits par l'IDE }

type
  /// Reçoit la notification de destruction des objets suivis et remet à nil les
  /// variables qui les désignent : rien n'est libéré deux fois à la fermeture
  TFreeWatch = class(TComponent)
  private
    FRefs: TList;   // adresses des variables
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
  end;

var
  GFreeWatch: TFreeWatch;

constructor TFreeWatch.Create(AOwner: TComponent);
begin
  inherited;
  FRefs := TList.Create;
end;

destructor TFreeWatch.Destroy;
begin
  inherited;
  FRefs.Free;
end;

procedure TFreeWatch.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FRefs <> nil) then
    for var I := FRefs.Count - 1 downto 0 do
      if PPointer(FRefs[I])^ = Pointer(AComponent) then
      begin
        PPointer(FRefs[I])^ := nil;
        FRefs.Delete(I);
      end;
end;

procedure XamlTrackFree(AComponent: TComponent; ARef: Pointer);
begin
  if AComponent = nil then
    Exit;
  if GFreeWatch = nil then
    GFreeWatch := TFreeWatch.Create(nil);
  AComponent.FreeNotification(GFreeWatch);
  GFreeWatch.FRefs.Add(ARef);
end;

{ Enregistrement }

// .xaml colorié comme le XML (Outils > Options > Éditeur > Langage > XML)
procedure AddXamlToXmlHighlighter;
var
  Services: IOTAServices;
  Reg: TRegistry;
  Key, Exts: string;
begin
  if not Supports(BorlandIDEServices, IOTAServices, Services) then
    Exit;
  Key := Services.GetBaseRegistryKey + '\Editor\Source Options\Borland.EditOptions.XML';
  Reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if not Reg.OpenKey(Key, False) or not Reg.ValueExists('File Extensions') then
      Exit;
    Exts := Reg.ReadString('File Extensions');
    if not (';' + LowerCase(Exts) + ';').Contains(';xaml;') then
      Reg.WriteString('File Extensions', Exts + ';xaml');
  finally
    Reg.Free;
  end;
end;

procedure AddViewMenuItems;
var
  Services: INTAServices;
begin
  if not Supports(BorlandIDEServices, INTAServices, Services) then
    Exit;
  var ViewMenu: TMenuItem := nil;
  for var I := 0 to Services.MainMenu.Items.Count - 1 do
    if SameText(Services.MainMenu.Items[I].Name, 'ViewsMenu') then
      ViewMenu := Services.MainMenu.Items[I];
  if ViewMenu = nil then
    Exit;
  GMenuHandler := TMenuHandler.Create;
  GMenuItem := TMenuItem.Create(nil);
  GMenuItem.Name := 'WinUIXamlPreviewItem';
  GMenuItem.Caption := XT(sPreviewMenu);
  GMenuItem.OnClick := GMenuHandler.ShowPreview;
  ViewMenu.Add(GMenuItem);
  XamlTrackFree(GMenuItem, @GMenuItem);
  GInspectorMenuItem := TMenuItem.Create(nil);
  GInspectorMenuItem.Name := 'WinUIXamlInspectorItem';
  GInspectorMenuItem.Caption := XT(sPropertiesMenu);
  GInspectorMenuItem.OnClick := GMenuHandler.ShowInspector;
  ViewMenu.Add(GInspectorMenuItem);
  XamlTrackFree(GInspectorMenuItem, @GInspectorMenuItem);
end;

procedure Register;
var
  Services: INTAServices;
  EditorServices: IOTAEditorServices;
  ViewServices: IOTAEditorViewServices;
begin
  GManager := TPreviewManager.Create;
  GInspectorSwap := TToolSwap.Create(skInspector);
  GPaletteSwap := TToolSwap.Create(skPalette);
  GStructureSwap := TToolSwap.Create(skStructure);
  GPreviewDock := TXamlDock.Create(XT(sPreviewDock), sPreviewDockId, TXamlPreviewFrame);
  GInspectorDock := TXamlDock.Create(XT(sPropertiesMenu), sInspectorDockId, TXamlInspectorFrame);
  if Supports(BorlandIDEServices, INTAServices, Services) then
  begin
    Services.RegisterDockableForm(GPreviewDock);
    Services.RegisterDockableForm(GInspectorDock);
  end;
  GDesignView := TXamlDesignView.Create;
  if Supports(BorlandIDEServices, IOTAEditorViewServices, ViewServices) then
    GDesignViewHandle := ViewServices.RegisterEditorSubView(GDesignView);
  GWatcher := TEditorWatcher.Create;
  if Supports(BorlandIDEServices, IOTAEditorServices, EditorServices) then
    GWatcherIndex := EditorServices.AddNotifier(GWatcher);
  AddViewMenuItems;
  AddXamlToXmlHighlighter;
  InstallProjectHooks;
end;

procedure Unregister;
var
  Services: INTAServices;
  EditorServices: IOTAEditorServices;
  ViewServices: IOTAEditorViewServices;
begin
  RemoveProjectHooks;
  if GDesignOnOpen <> nil then
    FreeAndNil(GDesignOnOpen);
  // la minuterie ne doit plus partir (le notificateur peut survivre un instant à son retrait)
  if GWatcher <> nil then
    GWatcher.FTimer.Enabled := False;
  if (GWatcherIndex >= 0) and Supports(BorlandIDEServices, IOTAEditorServices, EditorServices) then
    EditorServices.RemoveNotifier(GWatcherIndex);
  GWatcherIndex := -1;
  // objet compté par références, libéré par l'IDE après RemoveNotifier : référence oubliée
  GWatcher := nil;
  if (GDesignViewHandle <> nil) and Supports(BorlandIDEServices, IOTAEditorViewServices, ViewServices) then
    ViewServices.UnregisterEditorSubView(GDesignViewHandle);
  GDesignViewHandle := nil;
  GDesignView := nil;
  // inspecteur et palette de Delphi rendus (titre, panneau XAML retiré)
  FreeAndNil(GInspectorSwap);
  FreeAndNil(GPaletteSwap);
  FreeAndNil(GStructureSwap);
  // nil si l'IDE les a déjà détruits (menu, fenêtres ancrables) : voir TFreeWatch
  FreeAndNil(GMenuItem);
  FreeAndNil(GInspectorMenuItem);
  FreeAndNil(GMenuHandler);
  if GPreviewForm <> nil then
    FreeAndNil(GPreviewForm);
  if GInspectorForm <> nil then
    FreeAndNil(GInspectorForm);
  if Supports(BorlandIDEServices, INTAServices, Services) then
  begin
    if GPreviewDock <> nil then
      Services.UnregisterDockableForm(GPreviewDock);
    if GInspectorDock <> nil then
      Services.UnregisterDockableForm(GInspectorDock);
  end;
  GPreviewDock := nil;
  GInspectorDock := nil;
end;

initialization
  XamlLanguage := XamlIdeLanguage;   // langue de RAD Studio (BDSSetLang)

finalization
  Unregister;
  FreeAndNil(GManager);
  FreeAndNil(GDesignOnOpen);
  FreeAndNil(GDebugSave);
  FreeAndNil(GDebugSaver);
  FreeAndNil(GFreeWatch);

end.
