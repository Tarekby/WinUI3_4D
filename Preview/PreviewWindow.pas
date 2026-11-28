{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit PreviewWindow;

// Fenêtre de l'aperçu XAML : WinUI pur (pas de VCL). Charge un fichier .xaml avec
// XamlReader, le recharge à chaque enregistrement, affiche les erreurs avec leur
// ligne. Le dernier rendu valide reste affiché tant que le fichier est en erreur.
// Mode « Sélection » : un clic sur un élément le sélectionne (cadre, inspecteur de
// propriétés) et, dans l'IDE, place le curseur sur sa balise ; le curseur de
// l'éditeur sélectionne en retour l'élément sous lui. Les valeurs modifiées dans
// l'inspecteur sont écrites dans le XAML (par l'IDE, ou dans le fichier seul).
// Glisser-déposer et poignées de taille : PreviewDesign (TDesignSurface). Toute
// modification est un texte XAML, rendu puis envoyé à l'IDE.
// Autres unités : PreviewIpc (communication avec l'IDE, minuteurs), PreviewDictionaries
// (dictionnaires de ressources du dossier), PreviewEditor (éditeur XAML Monaco).
// Texte partagé avec l'IDE et avec l'éditeur XAML : synchronisation versionnée
// (WinUI.Xaml.Ipc) ; l'IDE fait foi face à l'aperçu, l'aperçu face à son éditeur.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.IOUtils, System.Diagnostics, System.Types,
  System.Generics.Collections, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Interop, WinUI.Xaml.Loader, WinUI.Xaml.Native, WinUI.Xaml.DesignData, WinUI.Xaml.CodeGen,
  WinUI.Xaml.Lang, WinUI.Xaml.Ipc, PreviewInspector, PreviewEditor, PreviewPalette, PreviewDesign;

const
  sPreviewTitle: TXamlText = (EN: 'XAML Preview'; FR: 'Aperçu XAML'; DE: 'XAML-Vorschau'; JA: 'XAML プレビュー');
  sDictionaryTitle: TXamlText = (EN: 'Resource dictionary'; FR: 'Dictionnaire de ressources';
    DE: 'Ressourcenwörterbuch'; JA: 'リソース ディクショナリ');
  sDictionaryInfo: TXamlText = (
    EN: 'Its styles and colors are merged into the preview of the other pages of this folder ' +
      '(TXamlApplication.AddResources does the same at run time).';
    FR: 'Ses styles et couleurs sont fusionnés dans l''aperçu des autres pages de ce dossier ' +
      '(TXamlApplication.AddResources fait de même à l''exécution).';
    DE: 'Seine Stile und Farben werden in die Vorschau der anderen Seiten dieses Ordners übernommen ' +
      '(TXamlApplication.AddResources tut dasselbe zur Laufzeit).';
    JA: 'このスタイルと色は、このフォルダーの他のページのプレビューに統合されます ' +
      '(実行時は TXamlApplication.AddResources が同じことを行います)。');

type
  /// Fenêtre de l'aperçu ; TDesignHost (PreviewDesign) porte l'état partagé avec la
  /// surface de conception (fenêtre, sélection, dernier rendu)
  TPreviewWindow = class(TDesignHost)
  private
    FWindowOuter: IInspectable;
    FWindowInner: IInspectable;
    FWindow: IWindow;
    FRoot: IFrameworkElement;
    FHost: IBorder;
    FInfo: IInfoBar;
    FFileText: ITextBlock;
    FFile: string;
    FStamp: TDateTime;
    FSize: Int64;
    FTimer: UINT_PTR;
    FEmbedHost: HWND;      // fenêtre hôte (mode incrusté dans l'IDE), 0 sinon
    FHostSize: TSize;
    FDesignFile: string;      // données de conception (d:DataContext), vide sinon
    FCmdItems: array[TXamlElementCommand] of IControl;  // menu contextuel du calque
    FQuick: TArray<TXamlQuickProperty>;  // propriétés rapides de la sélection (menu ouvert)
    FQuickSel: Integer;                  // élément auquel elles s'appliquent
    FQuickCount: Cardinal;               // entrées ajoutées en tête du menu
    FQuickLeaves: TArray<IInspectable>;  // entrées cliquables…
    FQuickCodes: TArray<Integer>;        // …et leur code : rang * 1000 + valeur + 1 (0 : par défaut, 999 : texte)
    FQuickFlyout: Primitives_IFlyoutBase; // saisie d'un texte (Flyout)
    FQuickBox: ITextBox;                 // sa zone de saisie
    FQuickError: IUIElement;             // raison d'un refus
    FQuickName: string;                  // propriété saisie
    FQuickCurrent: string;               // sa valeur avant la saisie
    FQuickStart: Integer;                // « < » de l'élément saisi
    FItemsLeaf: IInspectable;            // entrée « Éléments… » du menu (liste sélectionnée)
    FItemsFlyout: Primitives_IFlyoutBase; // saisie des éléments, un par ligne
    FItemsBox: ITextBox;
    FItemsStart: Integer;                // « < » de la liste saisie
    FFileEncoding: TEncoding; // encodage lu (aperçu seul : réécrit de même)
    FFileBom: Boolean;
    FLastRenderMs: Integer;   // durée du dernier rendu (pause de frappe de l'éditeur)
    FDesignStamp: TDateTime;
    // synchronisation versionnée avec l'IDE (WinUI.Xaml.Ipc) : l'IDE fait foi
    FHostSync: TXamlSyncFollower;
    // sélection (mode conception)
    FNameIndex: TDictionary<string, Integer>;   // nom dans l'arbre -> index de FPrepared.Elements
    FHoverRect: IFrameworkElement;
    FSelLabel: IFrameworkElement;
    FSelLabelText: ITextBlock;
    FHoverObj: IFrameworkElement;
    FInspector: TInspector;
    FInspectorRef: IInspectable;
    FInspectorPanel: IUIElement;
    FPropsChecked: Boolean;           // bouton « Propriétés »
    FInlineShown: Boolean;            // inspecteur affiché dans l'aperçu
    // inspecteur seul dans une fenêtre incrustée dans l'IDE (« Propriétés XAML »)
    FInspOuter: IInspectable;
    FInspInner: IInspectable;
    FInspWindow: IWindow;
    FInspWnd: HWND;
    FInspSize: TSize;
    procedure UpdateInspectorPlacement;
  private
    // palette et surface de conception (glisser-déposer, poignées)
    FPalette: TPalette;
    FPaletteRef: IInspectable;
    FPalettePanel: IUIElement;
    FPaletteChecked: Boolean;    // bouton « Palette »
    FPaletteInline: Boolean;     // palette affichée dans l'aperçu
    // palette seule dans une fenêtre incrustée dans l'IDE (à la place de la palette Delphi)
    FPalOuter: IInspectable;
    FPalInner: IInspectable;
    FPalWindow: IWindow;
    FPalWnd: HWND;
    FPalSize: TSize;
    FDesign: TDesignSurface;
    FPendingSelect: Integer;     // après le rendu : élément à sélectionner (« < »), 0 : aucun
    // modification faite dans l'aperçu (dépôt, déplacement…) : la sélection n'est annoncée
    // aux éditeurs qu'après leur avoir donné le nouveau texte (ses positions)
    FHoldSelect: Boolean;
    FHeldSelect: string;         // HOST_SELECT retenu
    FHeldReveal: Boolean;        // sélection à montrer dans l'éditeur de l'aperçu
    procedure UpdatePalettePlacement;
    /// Texte local (éditeur, conception) envoyé à l'IDE, versionné
    procedure SendTextToHost(const AText: string);
  protected
    // TDesignHost
    function ObjectOf(var AIndex: Integer): IFrameworkElement; override;
    function SourceElementOf(const AElem: IUIElement; out AObj: IFrameworkElement): Integer; override;
    function ElementAt(const APoint: TPointF; out AObj: IFrameworkElement): Integer; override;
    function CanDesign: Boolean; override;
    procedure ApplyDesignText(const AText: string; ASelectStart: Integer); override;
    procedure Render(const Source: string); override;
    procedure SetSelectMode(AOn: Boolean); override;
    procedure UpdateHighlights; override;
  private
    // éditeur XAML (Monaco) et disposition de la zone de travail
    FEditor: TXamlEditor;
    FWork: IGrid;
    FEditorHost: IBorder;
    FSplitter: IFrameworkElement;
    FPreviewArea: IUIElement;
    FViewButtons: array[0..2] of IInspectable;
    FSideButton: IInspectable;
    FViewMode: Integer;          // 0 aperçu seul, 1 partagé, 2 XAML seul
    FSideBySide: Boolean;        // éditeur à côté de l'aperçu (sinon dessous)
    FRatio: Double;              // part de l'éditeur en mode partagé
    FSplitDrag: Boolean;
    FLayoutFromHost: string;     // dernière disposition demandée par l'IDE
    FLastText: string;           // dernier texte reçu (valide ou non)
    FEditPending: Boolean;       // texte de l'éditeur pas encore rendu ni envoyé
    FFromEditor: Boolean;        // sélection venue du curseur de l'éditeur
    FExternalEditor: Boolean;    // onglet Conception : éditeur XAML dans l'IDE
    procedure SetViewMode(AMode: Integer);
    procedure ApplyLayout;
    procedure EnsureEditor;
    procedure EditorText(const AText: string);
    procedure EditorCaret(ALine, ACol: Integer);
    procedure SaveFromEditor;
    function CompletionJson(const ABefore, AAfter: string): string;
    procedure RevealSelection;
    function LineColOf(AOffset: Integer; out ALine, ACol: Integer): Boolean;
    procedure SplitterPointer(const E: Input_IPointerRoutedEventArgs; AKind: Integer);
    function WriteSource(const AText: string): Boolean;
    procedure ExternalText(const AText: string);
    function ApplyDesignData(const ARoot: IInspectable): string;
    function IsSourceDescendant(AIndex, AAncestor: Integer): Boolean;
    procedure Select(AIndex: Integer; const AObj: IFrameworkElement; ANotify: Boolean);
    procedure ShowInspector(AReload: Boolean);
    procedure PlaceRect(const ARect: IFrameworkElement; const AObj: IFrameworkElement; AInflate: Double = 0);
    procedure RestoreSelection(AOldStart: Integer; const AOldTag: string; AOldIndex: Integer);
    procedure Commit(const AName, AValue: string; ATargetStart: Integer = 0);
    function SendToHost(AKind: Integer; const AData: string): Boolean;
    procedure OverlayMoved(const E: Input_IPointerRoutedEventArgs);
    procedure OverlayPressed(const E: Input_IPointerRoutedEventArgs);
    procedure KeyDown(const E: Input_IKeyRoutedEventArgs);
    procedure BuildQuickItems;
    procedure DecodeQuick(AItem: Integer; out AProperty, ACode: Integer);
    procedure ShowQuickTextFlyout(const AQuick: TXamlQuickProperty; AStart: Integer);
    procedure ShowItemsFlyout(AStart: Integer);
    procedure ApplyItems(AStart: Integer; const AItems: TArray<string>);
    /// Commande lancée après l'événement en cours (clavier, fermeture du menu)
    procedure RunCommandLater(ACommand: TXamlElementCommand);
    /// Rang de l'élément rendu dont la balise commence en AStart, -1 : aucun
    function IndexOfStart(AStart: Integer): Integer;
    procedure SyncHost;
    function Find(const AName: string): IInspectable;
    procedure BuildUI;
    procedure ShowError(const ATitle, AMessage: string);
    procedure HideError;
    procedure ApplyTheme(AIndex: Integer);
    procedure ApplyWidth(AIndex: Integer);
    procedure OpenDialog;
    procedure CheckFile;
  public
    constructor Create(const AFile: string; AEmbedHost: HWND = 0);
    /// Toutes les 300 ms (PreviewIpc) : fichier modifié, fenêtre hôte, dictionnaires
    procedure Tick;
    /// Mode incrusté : texte du tampon de l'IDE, rendu sans attendre l'enregistrement.
    /// AVersion, AAck : synchronisation versionnée (WinUI.Xaml.Ipc), 0 : ancien format
    procedure RenderText(const AFile, ASource: string; AVersion: Cardinal = 0; AAck: Cardinal = 0);
    /// Tests (COPYDATA_STATE) : état de la synchronisation envoyé à l'hôte (HOST_STATE)
    procedure ReportState;
    /// Fenêtre hôte (mode incrusté dans l'IDE), 0 sinon
    property EmbedHost: HWND read FEmbedHost;
    procedure OpenFile(const AFile: string);
    procedure Reload;
    /// Focus clavier à l'aperçu (mode incrusté)
    procedure FocusPreview;
    /// Curseur de l'éditeur (ligne, colonne 1-based) : sélectionne l'élément qui le contient
    procedure SelectAtCaret(ALine, ACol: Integer);
    /// Disposition demandée par l'IDE : 'design' (onglet Conception : aperçu et XAML),
    /// 'preview' (fenêtre Aperçu XAML : aperçu seul)
    procedure SetLayout(const AMode: string);
    /// Texte de l'éditeur rendu et envoyé à l'IDE (après une pause de frappe)
    procedure FlushEdit;
    /// Tests : script exécuté dans l'éditeur XAML (créé au besoin)
    procedure EditorScript(const AJs: string);
    /// Gestionnaire de l'événement AEvent (vide : par défaut) de l'élément sélectionné : l'IDE
    /// l'écrit dans le XAML, le crée dans le .pas et l'ouvre (comme un double-clic en VCL)
    procedure GoToEvent(const AEvent: string);
    /// Double-clic dans l'aperçu (mode Sélection) : événement par défaut
    procedure OverlayDoubleTapped(Sender: IInspectable; E: IInspectable);
    /// Menu contextuel du calque (MenuFlyout natif) : commande choisie, commandes grisées
    procedure DesignMenuClick(Sender: IInspectable; E: IInspectable);
    procedure DesignMenuOpening(Sender: IInspectable; E: IInspectable);
    /// Propriétés rapides du menu (en tête) : valeur choisie, saisie d'un texte
    procedure QuickClick(Sender: IInspectable; E: IInspectable);
    procedure QuickFlyoutOpened(Sender: IInspectable; E: IInspectable);
    procedure QuickOkClick(Sender: IInspectable; E: IInspectable);
    procedure QuickCancelClick(Sender: IInspectable; E: IInspectable);
    procedure QuickKeyDown(Sender: IInspectable; E: IInspectable);
    function ApplyQuickText(const AName, ACurrent, AText: string; AStart: Integer): string;
    /// « Éléments… » (listes) : saisie des éléments, un par ligne
    procedure ItemsClick(Sender: IInspectable; E: IInspectable);
    procedure ItemsFlyoutOpened(Sender: IInspectable; E: IInspectable);
    procedure ItemsOkClick(Sender: IInspectable; E: IInspectable);
    procedure ItemsCancelClick(Sender: IInspectable; E: IInspectable);
    /// Tests (COPYDATA_COMMAND « items:A|B|C », « items:? » : la saisie) : éléments de la
    /// liste sélectionnée
    procedure TestItems(const AValue: string);
    /// Test (COPYDATA_COMMAND « pick:… ») : ACommand = « Nom » : clic de sélection simulé
    /// au centre de l'élément nommé ; « Nom|<balise/> » : dépôt de la balise à cet endroit
    procedure TestPick(const ACommand: string);
    /// Tests (COPYDATA_COMMAND « quick:Nom=Valeur ») : entrées rapides construites comme à
    /// l'ouverture du menu, puis celle de la valeur cliquée
    procedure TestQuick(const AName, AValue: string);
    /// Commande sur l'élément sélectionné (menu, raccourcis ; tests : COPYDATA_COMMAND)
    procedure RunCommand(ACommand: TXamlElementCommand);
    /// Clic de sélection au point (coordonnées de la fenêtre, en DIP) ; aussi pour les tests
    procedure SelectAtPoint(const APoint: TPointF);
    /// Valeur d'attribut de l'élément sélectionné, comme saisie dans l'inspecteur
    procedure SetAttribute(const AName, AValue: string);
    /// Inspecteur dans une fenêtre à part, incrustée dans AHost (fenêtre de l'IDE)
    procedure AttachInspector(AHost: HWND);
    /// Palette dans une fenêtre à part, incrustée dans AHost (fenêtre de l'IDE)
    procedure AttachPalette(AHost: HWND);
    /// XAML ajouté comme un double-clic dans la palette : dans l'élément sélectionné s'il
    /// est un conteneur, sinon après lui ; à défaut dans la racine
    procedure InsertSnippet(const ASnippet: string);
    /// Dépôt au point (coordonnées de la fenêtre) de ASnippet, ou de l'élément sélectionné
    /// si ASnippet est vide (tests automatisés : même calcul qu'un glisser-déposer)
    procedure DropSnippetAt(const APoint: TPointF; const ASnippet: string);
    /// Largeur et hauteur de l'élément sélectionné (valeur <= 0 : inchangée)
    procedure ResizeSelection(AWidth, AHeight: Double);
    /// Suppr : l'élément sélectionné est retiré du XAML
    procedure DeleteSelection;
  end;

var
  Preview: TPreviewWindow;
  /// Aperçu lancé avec --test : commandes de test acceptées (sans IDE)
  GTestMode: Boolean;

implementation

uses
  Winapi.Messages, Winapi.CommDlg, System.Math, System.StrUtils, System.JSON, System.Rtti, Winapi.Foundation,
  Winapi.Microsoft.UI.Xaml.Media, WinUI.Xaml.Runtime, WinUI.Xaml.Binding, WinUI.Xaml.Types, PreviewUi,
  PreviewIpc, PreviewDictionaries;

type
  /// Type de l'application inconnu de l'aperçu (son code n'y tourne pas), en général
  /// un convertisseur <local:…> : remplacé par un convertisseur qui rend la valeur telle quelle
  TPreviewPassThrough = class(TXamlConverter)
  public
    function Convert(const AValue: TValue; const AParameter: string): TValue; override;
  end;

function TPreviewPassThrough.Convert(const AValue: TValue; const AParameter: string): TValue;
begin
  Result := AValue;
end;

function ActivatePassThrough(AClass: TClass): IInspectable;
begin
  Result := TPreviewPassThrough.Create;
end;

type
  /// PointerPressed, PointerMoved… -> closure
  TPointerHandler = class(TWUIProcHandler<Input_IPointerRoutedEventArgs>, Input_PointerEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Input_IPointerRoutedEventArgs); safecall;
  end;

procedure TPointerHandler.Invoke(sender: IInspectable; e: Input_IPointerRoutedEventArgs);
begin
  Fire(e);
end;

function IsChecked(const AToggle: IInspectable): Boolean;
begin
  var V := (AToggle as Primitives_IToggleButton).IsChecked;
  Result := (V <> nil) and V.Value;
end;

// Clic d'un bouton de vue (fonction à part : chaque gestionnaire garde son mode)
function ViewHandler(APreview: TPreviewWindow; AMode: Integer): RoutedEventHandler;
begin
  Result := TWUIRoutedHandler.Create(
    procedure
    begin
      APreview.SetViewMode(AMode);
    end);
end;

{ TPreviewWindow }

constructor TPreviewWindow.Create(const AFile: string; AEmbedHost: HWND);
begin
  inherited Create;
  FSel := -1;
  FNameIndex := TDictionary<string, Integer>.Create;
  FInspector := TInspector.Create;
  FInspectorRef := FInspector;
  FInspector.OnGoToEvent :=
    procedure(AEvent: string)
    begin
      WUIRunLater(
        procedure
        begin
          GoToEvent(AEvent);
        end);
    end;
  FInspector.OnCommit :=
    procedure(AName, AValue: string; ATargetStart: Integer)
    begin
      // différé : l'appel vient d'une liaison en cours de mise à jour ; l'élément est
      // celui de la ligne saisie, même si la sélection a changé entre-temps
      WUIRunLater(
        procedure
        begin
          Commit(AName, AValue, ATargetStart);
        end);
    end;
  FWindowOuter := TInspectableObject.Create;
  FWindow := TWindow.Factory.CreateInstance(FWindowOuter, FWindowInner);
  BuildUI;
  FWindow.Title := TWindowsString(XT(sPreviewTitle));
  FWindow.add_Closed(TWUIWindowClosedHandler.Create(
    function: Boolean
    begin
      KillTimer(0, FTimer);
      ShutdownIpc;
      PostQuitMessage(0);
      Result := False;
    end));
  FWnd := WUIWindowHandle(FWindowInner);
  if FWnd = 0 then
    FWnd := WUIWindowHandle(FWindow);
  FEmbedHost := AEmbedHost;
  if FEmbedHost <> 0 then
  begin
    // incrusté dans la fenêtre de l'IDE : fenêtre enfant sans cadre, l'IDE
    // choisit le fichier (pas de bouton Ouvrir)
    (Find('btnOpen') as IUIElement).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    SetWindowLong(FWnd, GWL_STYLE, (GetWindowLong(FWnd, GWL_STYLE) and not (WS_POPUP or WS_CAPTION or
      WS_THICKFRAME or WS_SYSMENU or WS_MINIMIZEBOX or WS_MAXIMIZEBOX)) or WS_CHILD);
    SetWindowLong(FWnd, GWL_EXSTYLE, GetWindowLong(FWnd, GWL_EXSTYLE) and not (WS_EX_APPWINDOW or
      WS_EX_WINDOWEDGE or WS_EX_DLGMODALFRAME));
    SetParent(FWnd, FEmbedHost);
    SyncHost;
    InstallKeyHook(FEmbedHost);
  end;
  FWindow.Activate;
  if FEmbedHost <> 0 then
    SyncHost
  else if FWnd <> 0 then
  begin
    // taille de départ confortable (le premier Activate impose la taille par défaut)
    var Dpi := GetDpiForWindow(FWnd);
    SetWindowPos(FWnd, 0, 0, 0, MulDiv(1200, Dpi, 96), MulDiv(820, Dpi, 96), SWP_NOMOVE or SWP_NOZORDER);
  end;
  // communication : avec l'IDE (incrusté) ou les tests automatisés seulement
  if (FWnd <> 0) and ((FEmbedHost <> 0) or GTestMode) then
    CreateIpcWindow(FWnd);

  FTimer := StartTickTimer;
  if AFile <> '' then
    OpenFile(AFile);
end;

procedure TPreviewWindow.FocusPreview;
begin
  if FWnd <> 0 then
    Winapi.Windows.SetFocus(FWnd);
end;

// Toutes les 300 ms : fichier modifié sur disque ; en mode incrusté, taille et
// existence de la fenêtre hôte (l'aperçu se ferme avec l'IDE)
procedure TPreviewWindow.Tick;
begin
  if FEmbedHost <> 0 then
  begin
    // l'IDE déplace l'aperçu d'un hôte à l'autre (fenêtre ancrable, onglet
    // Conception, fenêtre d'attente cachée) : l'aperçu suit son parent
    var Parent := GetParent(FWnd);
    if (Parent <> 0) and (Parent <> FEmbedHost) and IsWindow(Parent) then
    begin
      FEmbedHost := Parent;
      SetKeyTarget(Parent);
      FHostSize := TSize.Create(0, 0);
    end;
    if not IsWindow(FEmbedHost) then
    begin
      KillTimer(0, FTimer);
      PostQuitMessage(0);
      Exit;
    end;
    SyncHost;
  end;
  UpdateInspectorPlacement;
  UpdatePalettePlacement;
  // dictionnaires du dossier : la page affichée est rendue de nouveau si l'un d'eux change
  // (enregistré, ajouté, retiré) ; pas pendant une frappe dans l'éditeur de l'aperçu
  if FFile <> '' then
    try
      var Before := ProjectDictionaries(FFile);
      ScanProjectDictionaries(FFile);
      if (ProjectDictionaries(FFile) <> Before) and (FLastText <> '') and not FEditPending then
        Render(FLastText);
    except
      // dossier inaccessible un instant : nouvel essai au tour suivant
    end;
  CheckFile;
end;

// Mode incrusté : occupe toute la zone cliente de l'hôte
procedure TPreviewWindow.SyncHost;
var
  R: TRect;
begin
  if (FEmbedHost = 0) or (FWnd = 0) or not GetClientRect(FEmbedHost, R) then
    Exit;
  if (R.Width = FHostSize.cx) and (R.Height = FHostSize.cy) then
    Exit;
  FHostSize := TSize.Create(R.Width, R.Height);
  SetWindowPos(FWnd, 0, 0, 0, R.Width, R.Height, SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
end;

function TPreviewWindow.Find(const AName: string): IInspectable;
begin
  Result := FRoot.FindName(TWindowsString(AName));
end;

procedure TPreviewWindow.BuildUI;
begin
  FRoot := WUILoadXaml(Format(LocalizeXaml(UIXaml), [WUI_XMLNS])) as IFrameworkElement;
  FWindow.Content := FRoot as IUIElement;
  FHost := Find('host') as IBorder;
  FInfo := Find('info') as IInfoBar;
  FFileText := Find('txtFile') as ITextBlock;
  FStatus := Find('txtStatus') as ITextBlock;
  (Find('btnOpen') as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      OpenDialog;
    end));
  var Theme := Find('cbTheme') as Primitives_ISelector;
  Theme.add_SelectionChanged(TWUISelectionChangedHandler.Create(
    procedure
    begin
      ApplyTheme(Theme.SelectedIndex);
    end));
  var Width := Find('cbWidth') as Primitives_ISelector;
  Width.add_SelectionChanged(TWUISelectionChangedHandler.Create(
    procedure
    begin
      ApplyWidth(Width.SelectedIndex);
    end));

  // sélection et inspecteur
  FOverlay := Find('overlay') as IFrameworkElement;
  FHoverRect := Find('hoverRect') as IFrameworkElement;
  FSelRect := Find('selRect') as IFrameworkElement;
  FSelLabel := Find('selLabel') as IFrameworkElement;
  FSelLabelText := Find('selLabelText') as ITextBlock;
  FInspectorPanel := Find('inspector') as IUIElement;
  (FInspectorPanel as IFrameworkElement).DataContext := FInspectorRef;
  FInspector.Clear(XT(sNoSelection));
  var Overlay := FOverlay as IUIElement;
  Overlay.add_PointerMoved(TPointerHandler.Create(
    procedure(E: Input_IPointerRoutedEventArgs)
    begin
      OverlayMoved(E);
    end));
  Overlay.add_PointerPressed(TPointerHandler.Create(
    procedure(E: Input_IPointerRoutedEventArgs)
    begin
      OverlayPressed(E);
    end));
  Overlay.add_PointerExited(TPointerHandler.Create(
    procedure(E: Input_IPointerRoutedEventArgs)
    begin
      FHoverObj := nil;
      UpdateHighlights;
    end));
  XamlAddHandler(FOverlay, 'DoubleTapped', Self, 'OverlayDoubleTapped');
  // menu contextuel (ContextFlyout du calque : clic droit, touche Menu)
  XamlAddHandler(Find('designMenu'), 'Opening', Self, 'DesignMenuOpening');
  for var C := Low(TXamlElementCommand) to High(TXamlElementCommand) do
  begin
    FCmdItems[C] := Find('designCmd' + IntToStr(Ord(C))) as IControl;
    XamlAddHandler(FCmdItems[C], 'Click', Self, 'DesignMenuClick');
  end;
  // glisser-déposer natif (palette -> aperçu, élément sélectionné -> autre place) et
  // poignées de taille : surface de conception
  FPalette := TPalette.Create;
  FPaletteRef := FPalette;
  FPalettePanel := Find('palette') as IUIElement;
  (FPalettePanel as IFrameworkElement).DataContext := FPaletteRef;
  FDesign := TDesignSurface.Create(Self,
    function(AName: string): IInspectable
    begin
      Result := Find(AName);
    end);
  var BtnPalette := Find('btnPalette');
  (BtnPalette as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      FPaletteChecked := IsChecked(BtnPalette);
      UpdatePalettePlacement;
    end));
  FPaletteChecked := True;
  FPaletteInline := True;
  // cadres recalés après chaque mise en page (redimensionnement, défilement, rendu)
  (Find('stage') as IFrameworkElement).add_LayoutUpdated(TWUIEventHandler.Create(
    procedure
    begin
      UpdateHighlights;
    end));
  (FRoot as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      KeyDown(E);
    end));
  var BtnSelect := Find('btnSelect');
  (BtnSelect as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      SetSelectMode(IsChecked(BtnSelect));
    end));
  var BtnProps := Find('btnProps');
  (BtnProps as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      FPropsChecked := IsChecked(BtnProps);
      UpdateInspectorPlacement;
    end));
  FPropsChecked := True;
  FInlineShown := True;
  SetSelectMode(True);

  // zone de travail : vues (aperçu, partagé, XAML), séparateur déplaçable
  FWork := Find('work') as IGrid;
  FEditorHost := Find('editorHost') as IBorder;
  FSplitter := Find('splitter') as IFrameworkElement;
  FPreviewArea := Find('previewArea') as IUIElement;
  FRatio := 0.45;
  FViewButtons[0] := Find('btnViewPreview');
  FViewButtons[1] := Find('btnViewSplit');
  FViewButtons[2] := Find('btnViewXaml');
  for var I := 0 to 2 do
    (FViewButtons[I] as Primitives_IButtonBase).add_Click(ViewHandler(Self, I));
  FSideButton := Find('btnSideBySide');
  (FSideButton as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      FSideBySide := IsChecked(FSideButton);
      if FExternalEditor then
        SendToHost(HOST_VIEWMODE, Format('%d;%d', [FViewMode, Ord(FSideBySide)]))
      else
        ApplyLayout;
    end));
  var Split := FSplitter as IUIElement;
  Split.add_PointerPressed(TPointerHandler.Create(
    procedure(E: Input_IPointerRoutedEventArgs)
    begin
      SplitterPointer(E, 0);
    end));
  Split.add_PointerMoved(TPointerHandler.Create(
    procedure(E: Input_IPointerRoutedEventArgs)
    begin
      SplitterPointer(E, 1);
    end));
  Split.add_PointerReleased(TPointerHandler.Create(
    procedure(E: Input_IPointerRoutedEventArgs)
    begin
      SplitterPointer(E, 2);
    end));
  ApplyLayout;
end;

procedure TPreviewWindow.AttachInspector(AHost: HWND);
begin
  if (AHost = 0) or not IsWindow(AHost) then
    Exit;
  if (FInspWnd <> 0) and IsWindow(FInspWnd) then
  begin
    SetParent(FInspWnd, AHost);
    FInspSize := TSize.Create(0, 0);
    UpdateInspectorPlacement;
    Exit;
  end;
  // seconde fenêtre WinUI du même processus, liée au même modèle que le panneau intégré
  FInspOuter := TInspectableObject.Create;
  FInspWindow := TWindow.Factory.CreateInstance(FInspOuter, FInspInner);
  var Root := WUILoadXaml(Format(LocalizeXaml(InspectorXaml), [WUI_XMLNS])) as IFrameworkElement;
  Root.DataContext := FInspectorRef;
  (Root as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      KeyDown(E);
    end));
  FInspWindow.Content := Root as IUIElement;
  FInspWnd := WUIWindowHandle(FInspInner);
  if FInspWnd = 0 then
    FInspWnd := WUIWindowHandle(FInspWindow);
  SetWindowLong(FInspWnd, GWL_STYLE, (GetWindowLong(FInspWnd, GWL_STYLE) and not (WS_POPUP or WS_CAPTION or
    WS_THICKFRAME or WS_SYSMENU or WS_MINIMIZEBOX or WS_MAXIMIZEBOX)) or WS_CHILD);
  SetWindowLong(FInspWnd, GWL_EXSTYLE, GetWindowLong(FInspWnd, GWL_EXSTYLE) and not (WS_EX_APPWINDOW or
    WS_EX_WINDOWEDGE or WS_EX_DLGMODALFRAME));
  SetParent(FInspWnd, AHost);
  FInspWindow.Activate;
  FInspSize := TSize.Create(0, 0);
  UpdateInspectorPlacement;
end;

// Inspecteur à part s'il est incrusté dans une fenêtre visible de l'IDE, sinon
// dans l'aperçu (si le bouton « Propriétés » est enfoncé) ; taille suivie
procedure TPreviewWindow.UpdateInspectorPlacement;
var
  R: TRect;
begin
  if (FInspWnd <> 0) and not IsWindow(FInspWnd) then
  begin
    // détruite avec son hôte
    FInspWnd := 0;
    FInspWindow := nil;
    FInspInner := nil;
    FInspOuter := nil;
  end;
  var External := (FInspWnd <> 0) and IsWindowVisible(GetParent(FInspWnd));
  if External and GetClientRect(GetParent(FInspWnd), R) and
    ((R.Width <> FInspSize.cx) or (R.Height <> FInspSize.cy)) then
  begin
    FInspSize := TSize.Create(R.Width, R.Height);
    SetWindowPos(FInspWnd, 0, 0, 0, R.Width, R.Height, SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
  end;
  var ShowInline := FPropsChecked and not External;
  if ShowInline <> FInlineShown then
  begin
    FInlineShown := ShowInline;
    if ShowInline then
      FInspectorPanel.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
    else
      FInspectorPanel.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
  end;
end;

procedure TPreviewWindow.AttachPalette(AHost: HWND);
begin
  if (AHost = 0) or not IsWindow(AHost) then
    Exit;
  if (FPalWnd <> 0) and IsWindow(FPalWnd) then
  begin
    SetParent(FPalWnd, AHost);
    FPalSize := TSize.Create(0, 0);
    UpdatePalettePlacement;
    Exit;
  end;
  // seconde fenêtre WinUI du même processus, liée au même modèle que le panneau intégré ;
  // sa liste est reliée à la même surface de conception (glisser-déposer, double-clic)
  FPalOuter := TInspectableObject.Create;
  FPalWindow := TWindow.Factory.CreateInstance(FPalOuter, FPalInner);
  var Root := WUILoadXaml(Format(LocalizeXaml(PaletteWindowXaml), [WUI_XMLNS])) as IFrameworkElement;
  Root.DataContext := FPaletteRef;
  FDesign.AttachPaletteList(Root.FindName(TWindowsString('paletteList')));
  FPalWindow.Content := Root as IUIElement;
  FPalWnd := WUIWindowHandle(FPalInner);
  if FPalWnd = 0 then
    FPalWnd := WUIWindowHandle(FPalWindow);
  SetWindowLong(FPalWnd, GWL_STYLE, (GetWindowLong(FPalWnd, GWL_STYLE) and not (WS_POPUP or WS_CAPTION or
    WS_THICKFRAME or WS_SYSMENU or WS_MINIMIZEBOX or WS_MAXIMIZEBOX)) or WS_CHILD);
  SetWindowLong(FPalWnd, GWL_EXSTYLE, GetWindowLong(FPalWnd, GWL_EXSTYLE) and not (WS_EX_APPWINDOW or
    WS_EX_WINDOWEDGE or WS_EX_DLGMODALFRAME));
  SetParent(FPalWnd, AHost);
  FPalWindow.Activate;
  FPalSize := TSize.Create(0, 0);
  UpdatePalettePlacement;
end;

// Palette à part si elle est incrustée dans une fenêtre visible de l'IDE, sinon dans
// l'aperçu (si le bouton « Palette » est enfoncé) ; taille suivie
procedure TPreviewWindow.UpdatePalettePlacement;
var
  R: TRect;
begin
  if (FPalWnd <> 0) and not IsWindow(FPalWnd) then
  begin
    FPalWnd := 0;
    FPalWindow := nil;
    FPalInner := nil;
    FPalOuter := nil;
  end;
  var External := (FPalWnd <> 0) and IsWindowVisible(GetParent(FPalWnd));
  if External and GetClientRect(GetParent(FPalWnd), R) and
    ((R.Width <> FPalSize.cx) or (R.Height <> FPalSize.cy)) then
  begin
    FPalSize := TSize.Create(R.Width, R.Height);
    SetWindowPos(FPalWnd, 0, 0, 0, R.Width, R.Height, SWP_NOZORDER or SWP_NOACTIVATE or SWP_FRAMECHANGED);
  end;
  var ShowInline := FPaletteChecked and not External;
  if ShowInline <> FPaletteInline then
  begin
    FPaletteInline := ShowInline;
    if ShowInline then
      FPalettePanel.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
    else
      FPalettePanel.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
  end;
end;

procedure TPreviewWindow.ShowError(const ATitle, AMessage: string);
begin
  FInfo.Title := TWindowsString(ATitle);
  FInfo.Message := TWindowsString(AMessage);
  FInfo.IsOpen := True;
end;

procedure TPreviewWindow.HideError;
begin
  FInfo.IsOpen := False;
end;

// Thème du rendu seulement (l'outil suit le système)
procedure TPreviewWindow.ApplyTheme(AIndex: Integer);
begin
  (FHost as IFrameworkElement).RequestedTheme := ElementTheme(Max(0, AIndex));
end;

// Largeur fixe pour tester les dispositions adaptatives ; 0 : celle de la fenêtre
procedure TPreviewWindow.ApplyWidth(AIndex: Integer);
var
  FE: IFrameworkElement;
begin
  FE := FHost as IFrameworkElement;
  if (AIndex <= 0) or (AIndex > High(WidthPresets)) then
  begin
    FE.Width := NaN;
    FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Stretch);
  end
  else
  begin
    FE.Width := WidthPresets[AIndex];
    FE.put_HorizontalAlignment(Winapi.Microsoft.CommonTypes.HorizontalAlignment.Left);
  end;
end;

procedure TPreviewWindow.OpenDialog;
var
  OFN: TOpenFileName;
  Buf: array[0..MAX_PATH * 2] of Char;
begin
  FillChar(OFN, SizeOf(OFN), 0);
  FillChar(Buf, SizeOf(Buf), 0);
  OFN.lStructSize := SizeOf(OFN);
  OFN.hWndOwner := WUIWindowHandle(FWindowInner);
  var Filter := XT(sXamlFilter) + #0'*.xaml'#0 + XT(sAllFiles) + #0'*.*'#0#0;
  OFN.lpstrFilter := PChar(Filter);
  OFN.lpstrFile := Buf;
  OFN.nMaxFile := Length(Buf);
  OFN.Flags := OFN_FILEMUSTEXIST or OFN_PATHMUSTEXIST or OFN_EXPLORER;
  if GetOpenFileName(OFN) then
    OpenFile(Buf);
end;

procedure TPreviewWindow.OpenFile(const AFile: string);
begin
  FFile := TPath.GetFullPath(AFile);
  FStamp := 0;
  FSize := -1;
  FSel := -1;   // autre fichier : la sélection ne vaut plus
  // nom seul (barre d'outils sur une ligne), chemin complet en info-bulle
  FFileText.Text := TWindowsString(TPath.GetFileName(FFile));
  TToolTipService.SetToolTip(FFileText as IDependencyObject, WUIBoxString(FFile));
  FWindow.Title := TWindowsString(XT(sPreviewTitle) + ' - ' + TPath.GetFileName(FFile));
  CheckFile;
end;

// Surveillance par scrutation (date et taille) : robuste aux éditeurs qui
// enregistrent par renommage d'un fichier temporaire
procedure TPreviewWindow.CheckFile;
begin
  // données de conception modifiées : nouveau rendu du dernier texte
  if (FDesignFile <> '') and (FSource <> '') and TFile.Exists(FDesignFile) and
    (TFile.GetLastWriteTime(FDesignFile) <> FDesignStamp) then
    Render(FSource);
  // incrusté : une fois que l'IDE a envoyé le texte de son éditeur (même non enregistré),
  // le disque n'est plus relu (il écraserait ce texte)
  if ((FEmbedHost <> 0) and (FLastText <> '')) or (FFile = '') or not TFile.Exists(FFile) then
    Exit;
  var Stamp := TFile.GetLastWriteTime(FFile);
  var Size := TFile.GetSize(FFile);
  if (Stamp = FStamp) and (Size = FSize) then
    Exit;
  FStamp := Stamp;
  FSize := Size;
  Reload;
end;

procedure TPreviewWindow.Reload;
var
  Source: string;
begin
  try
    // encodage de son BOM, sinon UTF-8 s'il est valide, sinon ANSI (réécrit de même)
    Source := XamlReadTextFile(FFile, FFileEncoding, FFileBom);
  except
    on E: Exception do
    begin
      ShowError(XT(sReadFailed), E.Message);
      Exit;
    end;
  end;
  ExternalText(Source);
  Render(Source);
end;

// Texte du tampon de l'IDE (mode incrusté) : rendu sans attendre l'enregistrement.
// Synchronisation versionnée (WinUI.Xaml.Ipc) : un texte fondé sur une version locale
// que l'IDE n'a pas encore traitée (modification de conception ou frappe envoyée,
// croisée avec ce texte) est dépassé et ignoré, l'IDE répondra après l'avoir traitée
procedure TPreviewWindow.RenderText(const AFile, ASource: string; AVersion, AAck: Cardinal);
begin
  var OtherFile := not SameText(AFile, FFile);
  if not FHostSync.Accept(AVersion, AAck) then
  begin
    if not OtherFile then
      Exit;
    // autre fichier : toujours affiché (rien de local ne s'y rapporte)
    FHostSync.HostVersion := AVersion;
  end;
  if OtherFile then
  begin
    FFile := AFile;
    // autre fichier : rien de l'ancien ne vaut plus (sélection, positions, rendu)
    FSel := -1;
    FSelObj := nil;
    FHoverObj := nil;
    FSource := '';
    FPrepared := Default(TXamlPrepared);
    FNameIndex.Clear;
    FContent := nil;
    FHost.Child := nil;
    FInspector.Clear(XT(sNoSelection));
    // nom seul (barre d'outils sur une ligne), chemin complet en info-bulle
    FFileText.Text := TWindowsString(TPath.GetFileName(FFile));
    TToolTipService.SetToolTip(FFileText as IDependencyObject, WUIBoxString(FFile));
  end;
  // l'éditeur XAML le reçoit (il le refuse s'il a une frappe plus récente, voir FlushEdit)
  ExternalText(ASource);
  // texte déjà rendu (modification de l'aperçu reprise telle quelle par l'IDE, aux fins
  // de ligne près) : rien à refaire
  if (FSource = FLastText) and (XamlNormEol(ASource) = XamlNormEol(FLastText)) then
    Exit;
  Render(ASource);
end;

procedure TPreviewWindow.ReportState;
begin
  var Editor := '';
  if FEditor <> nil then
    Editor := FEditor.Text;
  SendToHost(HOST_STATE, Format('%u;%u;%d', [FHostSync.HostVersion, FHostSync.LocalVersion, Ord(FEditPending)]) +
    #0 + FLastText + #0 + Editor);
end;

procedure TPreviewWindow.SendTextToHost(const AText: string);
begin
  var Version := FHostSync.Next;
  // envoi refusé ou sans réponse : l'IDE n'attend pas cette version
  if not SendToHost(HOST_SETTEXT, XamlSyncFormat(Version, FHostSync.HostVersion, FFile, AText)) then
    FHostSync.Undo;
end;

procedure TPreviewWindow.Render(const Source: string);
var
  Prepared: TXamlPrepared;
  Obj: IInspectable;
  SW: TStopwatch;
begin
  SW := TStopwatch.StartNew;
  FLastText := Source;
  // éditeur de l'aperçu : x:Name en double, champs du code-behind (.pas voisin, sur le
  // disque) sans élément ; soulignés même si le chargement échoue
  if FEditor <> nil then
    try
      var Pas := '';
      var PasFile := ChangeFileExt(FFile, '.pas');
      if (FFile <> '') and TFile.Exists(PasFile) then
        Pas := XamlReadTextFile(PasFile);
      FEditor.SetDiagnostics(XamlDiagnosticsJson(XamlDiagnostics(Source, Pas)));
    except
      // code-behind illisible : pas de diagnostics
    end;
  try
    // éléments visuels repérés (x:Name) pour la sélection
    Prepared := PrepareXaml(Source, True,
      function(ATag: string): Boolean
      begin
        Result := XamlIsUIElement(ATag);
      end);
  except
    on E: Exception do
    begin
      ShowError(XT(sPrepareFailed), E.ClassName + ': ' + E.Message);
      Exit;
    end;
  end;
  // styles et couleurs du projet (dictionnaires du dossier, scrutés par Tick ; ici
  // seulement au premier rendu d'un dossier) : fusionnés dans les ressources de la racine
  // rendue, pas dans celles de l'application (l'interface de l'aperçu n'en change pas).
  // Un dictionnaire affiché est seulement chargé seul, pour signaler ses erreurs.
  var IsDictionary := Prepared.RootKind = xrkResourceDictionary;
  var ToLoad := Prepared.Xaml;
  if not IsDictionary and ((Prepared.RootKind <> xrkElement) or
    XamlIsUIElement(XamlLocalName(Prepared.RootTag))) then
    try
      if not ProjectDictionariesScanned(FFile) then
        ScanProjectDictionaries(FFile);
      // même nombre de lignes : les positions des erreurs restent celles du source
      ToLoad := XamlInjectRootResources(Prepared.Xaml, ProjectDictionaries(FFile));
    except
      ToLoad := Prepared.Xaml;   // dossier illisible : rendu sans les dictionnaires
    end;
  var ErrText: string;
  var ErrLine, ErrCol: Integer;
  if not LoadXaml(ToLoad, Obj, ErrText, ErrLine, ErrCol) then
  begin
    var Msg := ErrText;
    // ligne fautive du fichier d'origine (PrepareXaml conserve les positions)
    if ErrLine > 0 then
    begin
      var Lines := Source.Split([#10]);
      if ErrLine <= Length(Lines) then
        Msg := Msg + sLineBreak + Format(XT(sLineText), [ErrLine, Lines[ErrLine - 1].Trim]);
    end;
    ShowError(XT(sInvalidXaml), Msg);
    if FEditor <> nil then
      FEditor.SetError(ErrLine, ErrCol, ErrText);
    if FExternalEditor then
      SendToHost(HOST_ERROR, Format('%d;%d', [ErrLine, ErrCol]) + #0 + ErrText);
    FStatus.Text := TWindowsString(FormatDateTime('hh:nn:ss', Now) + '  ' + XT(sLoadError));
    Exit;
  end;
  if IsDictionary then
  begin
    // dictionnaire valide : rien à afficher, il sert aux autres pages du dossier
    if FEditor <> nil then
      FEditor.SetError(0, 0, '');
    if FExternalEditor then
      SendToHost(HOST_ERROR, '0');
    ShowError(XT(sDictionaryTitle), XT(sDictionaryInfo));
    Exit;
  end;
  if not Supports(Obj, IUIElement) then
  begin
    ShowError(XT(sNoPreview), Format(XT(sNotVisualRoot), [Prepared.RootTag]));
    Exit;
  end;
  // sélection à retrouver dans le nouveau rendu
  var OldStart := -1;
  var OldTag := '';
  var OldIndex := FSel;
  if (FSel >= 0) and (FSel < Length(FPrepared.Elements)) then
  begin
    OldStart := FPrepared.Elements[FSel].Start;
    OldTag := FPrepared.Elements[FSel].Tag;
  end;
  FSource := Source;
  FPrepared := Prepared;
  FNameIndex.Clear;
  for var I := 0 to High(Prepared.Elements) do
    if Prepared.Elements[I].Name <> '' then
      FNameIndex.AddOrSetValue(Prepared.Elements[I].Name, I);
  FContent := Obj as IFrameworkElement;
  FHoverObj := nil;
  // Incrusté dans l'IDE (fenêtre enfant) : TitleBar.OnApplyTemplate s'abonne sans test à
  // InputActivationListener.GetForWindowId, nul pour une fenêtre enfant (plantage). Son
  // gabarit est appliqué avant l'entrée dans l'arbre : sans XamlRoot, WinUI saute cet
  // abonnement, qui ne sert qu'à griser la barre de titre d'une fenêtre inactive
  if FEmbedHost <> 0 then
    for var El in Prepared.Elements do
      if (El.Name <> '') and (XamlLocalName(El.Tag) = 'TitleBar') then
      begin
        var TB: IControl;
        if Supports(FContent.FindName(TWindowsString(El.Name)), IControl, TB) then
          TB.ApplyTemplate;
      end;
  FHost.Child := Obj as IUIElement;
  HideError;
  if FEditor <> nil then
    FEditor.SetError(0, 0, '');
  if FExternalEditor then
    SendToHost(HOST_ERROR, '0');
  RestoreSelection(OldStart, OldTag, OldIndex);
  // élément déposé, déplacé ou redimensionné : sélectionné (et montré dans l'éditeur de l'IDE)
  if FPendingSelect > 0 then
  begin
    var Pending := FPendingSelect;
    FPendingSelect := 0;
    for var I := 0 to High(Prepared.Elements) do
      if Prepared.Elements[I].Start = Pending then
      begin
        var Visual: Integer := I;
        Select(I, ObjectOf(Visual), True);
        Break;
      end;
  end;
  // données de conception, relatives au fichier .xaml
  FDesignFile := '';
  var DesignInfo := '';
  if Prepared.DesignData <> '' then
  begin
    FDesignFile := TPath.Combine(TPath.GetDirectoryName(FFile), Prepared.DesignData);
    DesignInfo := ApplyDesignData(Obj);
  end;
  // durée du rendu : l'IDE (et l'éditeur de l'aperçu) y règlent leur pause de frappe
  FLastRenderMs := SW.ElapsedMilliseconds;
  if FEmbedHost <> 0 then
    PostMessage(FEmbedHost, WM_WINUI_RENDER, WPARAM(FLastRenderMs), 0);
  var Info := FormatDateTime('hh:nn:ss', Now) + '  ' + Format(XT(sReloaded), [SW.ElapsedMilliseconds]);
  Info := Info + '  -  ' + Format(XT(sRoot), [Prepared.RootTag]);
  if DesignInfo <> '' then
    Info := Info + '  -  ' + DesignInfo;
  if Prepared.ClassName <> '' then
    Info := Info + '  -  x:Class ' + Prepared.ClassName;
  if Length(Prepared.Events) > 0 then
    Info := Info + '  -  ' + Format(XT(sEventsIgnored), [Length(Prepared.Events)]);
  FStatus.Text := TWindowsString(Info);
end;

// d:DataContext : le JSON devient le DataContext de la racine ; rend le texte d'état
function TPreviewWindow.ApplyDesignData(const ARoot: IInspectable): string;
begin
  Result := Format(XT(sDesignDataInfo), [TPath.GetFileName(FDesignFile)]);
  FDesignStamp := 0;
  if not TFile.Exists(FDesignFile) then
  begin
    ShowError(XT(sDesignDataNotFound), FDesignFile);
    Exit;
  end;
  FDesignStamp := TFile.GetLastWriteTime(FDesignFile);
  try
    (ARoot as IFrameworkElement).DataContext := XamlDesignModelFromFile(FDesignFile);
  except
    on E: Exception do
      ShowError(Format(XT(sDesignDataInvalid), [TPath.GetFileName(FDesignFile)]), E.Message);
  end;
end;

{ Sélection }

procedure TPreviewWindow.SetSelectMode(AOn: Boolean);
begin
  FSelectMode := AOn;
  // calque transparent aux clics hors du mode Sélection : l'aperçu est interactif
  (FOverlay as IUIElement).IsHitTestVisible := AOn;
  (Find('btnSelect') as Primitives_IToggleButton).IsChecked :=
    TPropertyValue.CreateBoolean(AOn) as IReference_1__Boolean;
  FHoverObj := nil;
  UpdateHighlights;
end;

// Élément du source derrière un élément de l'arbre : lui-même ou son premier parent
// repéré par son nom (marque __xk…, ou x:Name de la portée de la racine)
function TPreviewWindow.SourceElementOf(const AElem: IUIElement; out AObj: IFrameworkElement): Integer;
var
  D: IDependencyObject;
  FE: IFrameworkElement;
  Index: Integer;
begin
  AObj := nil;
  D := AElem as IDependencyObject;
  while D <> nil do
  begin
    if Supports(D, IFrameworkElement, FE) then
    begin
      var N := TWindowsString.HStringToString(FE.Name);
      if (N <> '') and FNameIndex.TryGetValue(N, Index) and
        (N.StartsWith('__xk') or SameObj(FContent.FindName(TWindowsString(N)), FE)) then
      begin
        AObj := FE;
        Exit(Index);
      end;
    end;
    if SameObj(D, FContent) then
      Break;
    D := TVisualTreeHelper.GetParent(D);
  end;
  Result := -1;
end;

// Élément du source sous un point (coordonnées de la fenêtre) : le plus profond dans le
// source parmi ceux qui se recouvrent, sinon le plus haut à l'écran
function TPreviewWindow.ElementAt(const APoint: TPointF; out AObj: IFrameworkElement): Integer;
begin
  Result := -1;
  AObj := nil;
  if FContent = nil then
    Exit;
  // tous les éléments sous le point (du plus haut au plus bas), même sans fond : un panneau
  // vide se sélectionne aussi. Le premier élément du source trouvé est retenu, puis remplacé
  // par un suivant qui en est un descendant dans le source : les parties du modèle d'un
  // ScrollViewer (barres, fond) passent avant son contenu, qui doit pourtant être
  // sélectionnable. Une fois atteint l'objet retenu lui-même, tous ses descendants visuels
  // sous le point sont déjà passés (un enfant est toujours avant son parent) : arrêt
  var It := TVisualTreeHelper.FindElementsInHostCoordinates(APoint, FContent as IUIElement, True).First;
  while It.HasCurrent do
  begin
    if (AObj <> nil) and SameObj(It.Current, AObj) then
      Break;
    var Obj: IFrameworkElement;
    var Index := SourceElementOf(It.Current, Obj);
    if (Index >= 0) and ((Result < 0) or IsSourceDescendant(Index, Result)) then
    begin
      Result := Index;
      AObj := Obj;
    end;
    It.MoveNext;
  end;
end;

// AIndex est-il un descendant (strict) de AAncestor dans le source ?
function TPreviewWindow.IsSourceDescendant(AIndex, AAncestor: Integer): Boolean;
begin
  if AIndex = AAncestor then
    Exit(False);
  while AIndex >= 0 do
  begin
    AIndex := FPrepared.Elements[AIndex].Parent;
    if AIndex = AAncestor then
      Exit(True);
  end;
  Result := False;
end;

// Objet affiché d'un élément du source ; un élément non visuel ou dans un modèle
// (DataTemplate) remonte à son premier parent trouvé (AIndex devient le sien)
function TPreviewWindow.ObjectOf(var AIndex: Integer): IFrameworkElement;
begin
  Result := nil;
  if FContent = nil then
    Exit;
  while AIndex >= 0 do
  begin
    var N := FPrepared.Elements[AIndex].Name;
    if (N <> '') and Supports(FContent.FindName(TWindowsString(N)), IFrameworkElement, Result) then
      Exit;
    AIndex := FPrepared.Elements[AIndex].Parent;
  end;
end;

procedure TPreviewWindow.Select(AIndex: Integer; const AObj: IFrameworkElement; ANotify: Boolean);
begin
  FSel := AIndex;
  FSelObj := AObj;
  if AIndex >= 0 then
  begin
    var El := FPrepared.Elements[AIndex];
    var Text := XamlLocalName(El.Tag);
    if (El.Name <> '') and not El.Name.StartsWith('__xk') then
      Text := Text + '  ' + El.Name;
    // élément non affiché seul (modèle, définition de ligne) : le cadre est sur son conteneur
    var Visual := AIndex;
    ObjectOf(Visual);
    if (Visual >= 0) and (Visual <> AIndex) then
      Text := Text + '  ' + Format(XT(sIn), [XamlLocalName(FPrepared.Elements[Visual].Tag)]);
    FSelLabelText.Text := TWindowsString(Text);
    if ANotify then
    begin
      // « < » de la balise, puis fin de la balise ouvrante (sélection dans l'éditeur XAML)
      var L2, C2: Integer;
      LineColOf(El.StartTagEnd, L2, C2);
      var Data := Format('%d;%d;%d;%d', [El.Line, El.Col, L2, C2]);
      if FHoldSelect then
        FHeldSelect := Data
      else
        SendToHost(HOST_SELECT, Data);
    end;
    // balise montrée dans l'éditeur XAML, sauf si la sélection vient de son curseur
    if FHoldSelect then
      FHeldReveal := not FFromEditor
    else if not FFromEditor then
      RevealSelection;
  end;
  UpdateHighlights;
  ShowInspector(True);
end;

procedure TPreviewWindow.ShowInspector(AReload: Boolean);
begin
  if (FSel < 0) or (FSel > High(FPrepared.Elements)) then
  begin
    FInspector.Clear(XT(sNoSelection));
    Exit;
  end;
  var El := FPrepared.Elements[FSel];
  var Attrs := XamlTagAttributes(FSource, El.Start);
  var Subtitle := Format(XT(sLineFile), [El.Line, TPath.GetFileName(FFile)]);
  FInspector.TargetStart := El.Start;
  if not AReload then
  begin
    FInspector.Refresh(Subtitle, Attrs);
    Exit;
  end;
  var Title := '<' + El.Tag + '>';
  if (El.Name <> '') and not El.Name.StartsWith('__xk') then
    Title := Title + '  ' + El.Name;
  var ParentTag := '';
  if El.Parent >= 0 then
    ParentTag := XamlLocalName(FPrepared.Elements[El.Parent].Tag);
  FInspector.Load(Title, Subtitle, XamlLocalName(El.Tag), ParentTag, Attrs);
end;

// Après un rendu : même élément (même position et balise, sinon même rang)
procedure TPreviewWindow.RestoreSelection(AOldStart: Integer; const AOldTag: string; AOldIndex: Integer);
begin
  var Index := -1;
  if AOldStart > 0 then
  begin
    for var I := 0 to High(FPrepared.Elements) do
      if (FPrepared.Elements[I].Start = AOldStart) and (FPrepared.Elements[I].Tag = AOldTag) then
        Index := I;
    if (Index < 0) and (AOldIndex <= High(FPrepared.Elements)) and
      (FPrepared.Elements[AOldIndex].Tag = AOldTag) then
      Index := AOldIndex;
  end;
  if Index < 0 then
  begin
    FSel := -1;
    FSelObj := nil;
    UpdateHighlights;
    ShowInspector(True);
    Exit;
  end;
  var Visual := Index;
  FSel := Index;
  FSelObj := ObjectOf(Visual);
  UpdateHighlights;
  ShowInspector(False);
end;

procedure TPreviewWindow.SelectAtCaret(ALine, ACol: Integer);
begin
  if (FContent = nil) or (ALine < 1) then
    Exit;
  // position dans le texte rendu
  var Offset := 1;
  for var L := 2 to ALine do
  begin
    var P := FSource.IndexOf(#10, Offset - 1);
    if P < 0 then
      Exit;
    Offset := P + 2;
  end;
  Inc(Offset, Max(ACol, 1) - 1);
  // élément le plus intérieur qui contient le curseur
  var Best := -1;
  for var I := 0 to High(FPrepared.Elements) do
    with FPrepared.Elements[I] do
      if (Start <= Offset) and (Offset < Finish) and ((Best < 0) or (Start > FPrepared.Elements[Best].Start)) then
        Best := I;
  if (Best < 0) or (Best = FSel) then
    Exit;
  var Visual := Best;
  Select(Best, ObjectOf(Visual), False);
end;

// Cadre ARect sur AObj (masqué si nil) ; ne touche à rien si rien ne change (le
// calcul est appelé à chaque mise en page)
procedure TPreviewWindow.PlaceRect(const ARect: IFrameworkElement; const AObj: IFrameworkElement;
  AInflate: Double);
var
  R: TRectF;
  M: Thickness;
begin
  var Visible := AObj <> nil;
  if Visible then
    try
      // Rect WinRT dans un TRectF : Left = X, Top = Y, Right = largeur, Bottom = hauteur
      R := (AObj as IUIElement).TransformToVisual(FOverlay as IUIElement).TransformBounds(
        TRectF.Create(0, 0, AObj.ActualWidth, AObj.ActualHeight));
      // cadre élargi vers l'extérieur : visible sur un élément de même couleur
      R := TRectF.Create(R.Left - AInflate, R.Top - AInflate, R.Right + 2 * AInflate, R.Bottom + 2 * AInflate);
    except
      Visible := False;   // élément sorti de l'arbre
    end;
  var UI := ARect as IUIElement;
  if not Visible then
  begin
    if UI.get_Visibility <> Winapi.Microsoft.CommonTypes.Visibility.Collapsed then
      UI.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    Exit;
  end;
  M := ARect.Margin;
  if (Abs(M.Left - R.Left) > 0.5) or (Abs(M.Top - R.Top) > 0.5) then
  begin
    M.Left := R.Left;
    M.Top := R.Top;
    M.Right := 0;
    M.Bottom := 0;
    ARect.Margin := M;
  end;
  // Width et Height valent NaN au départ (taille automatique)
  if IsNan(ARect.Width) or (Abs(ARect.Width - Max(R.Right, 1)) > 0.5) then
    ARect.Width := Max(R.Right, 1);
  if IsNan(ARect.Height) or (Abs(ARect.Height - Max(R.Bottom, 1)) > 0.5) then
    ARect.Height := Max(R.Bottom, 1);
  if UI.get_Visibility <> Winapi.Microsoft.CommonTypes.Visibility.Visible then
    UI.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
end;

procedure TPreviewWindow.UpdateHighlights;
begin
  if FOverlay = nil then
    Exit;
  if FSelectMode and not SameObj(FHoverObj, FSelObj) then
    PlaceRect(FHoverRect, FHoverObj, 1)
  else
    PlaceRect(FHoverRect, nil);
  PlaceRect(FSelRect, FSelObj, 3);
  if FDesign <> nil then
    FDesign.PlaceThumbs;
  // étiquette (balise, nom) au-dessus du cadre, dedans s'il touche le haut
  if FSelObj = nil then
    PlaceRect(FSelLabel, nil)
  else
  begin
    var M := FSelRect.Margin;
    var Top := M.Top - 20;
    if Top < 0 then
      Top := M.Top + 2;
    var L := FSelLabel.Margin;
    if (Abs(L.Left - M.Left) > 0.5) or (Abs(L.Top - Top) > 0.5) then
    begin
      L.Left := M.Left;
      L.Top := Top;
      L.Right := 0;
      L.Bottom := 0;
      FSelLabel.Margin := L;
    end;
    var UI := FSelLabel as IUIElement;
    if UI.get_Visibility <> Winapi.Microsoft.CommonTypes.Visibility.Visible then
      UI.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
  end;
end;

procedure TPreviewWindow.OverlayMoved(const E: Input_IPointerRoutedEventArgs);
var
  Obj: IFrameworkElement;
begin
  if not FSelectMode then
    Exit;
  ElementAt(E.GetCurrentPoint(nil).Position, Obj);
  if not SameObj(Obj, FHoverObj) then
  begin
    FHoverObj := Obj;
    UpdateHighlights;
  end;
end;

procedure TPreviewWindow.OverlayPressed(const E: Input_IPointerRoutedEventArgs);
var
  Obj: IFrameworkElement;
begin
  if not FSelectMode then
    Exit;
  var P := E.GetCurrentPoint(nil).Position;
  var Index := ElementAt(P, Obj);
  // appui sur un élément : il est sélectionné, et peut être glissé ensuite (CanDrag du
  // calque, l'appui n'est donc pas marqué traité)
  if Index < 0 then
  begin
    FDesign.Pressed(False, P);
    E.Handled := True;
    Exit;
  end;
  // annoncé même s'il est déjà sélectionné ici : l'IDE (Structure, éditeurs) a pu
  // sélectionner autre chose entre-temps
  Select(Index, Obj, True);
  FDesign.Pressed(True, P);
end;

procedure TPreviewWindow.SelectAtPoint(const APoint: TPointF);
var
  Obj: IFrameworkElement;
begin
  var Index := ElementAt(APoint, Obj);
  if Index >= 0 then
    Select(Index, Obj, True);
end;

procedure TPreviewWindow.KeyDown(const E: Input_IKeyRoutedEventArgs);
var
  TB: ITextBox;
begin
  var Source := (E as IRoutedEventArgs).OriginalSource;
  if Supports(Source, ITextBox, TB) then
  begin
    // Entrée dans une zone de l'inspecteur : la valeur part tout de suite
    if E.Key = VirtualKey.Enter then
    begin
      var Binding := (TB as IFrameworkElement).GetBindingExpression(TTextBox.TextProperty);
      if Binding <> nil then
        Binding.UpdateSource;
      E.Handled := True;
    end;
    Exit;
  end;
  if not FSelectMode then
    Exit;
  // Suppr, Échap (élément parent), Ctrl+X/C/V/D, Ctrl+Haut/Bas : commandes du menu
  var Ctrl := GetKeyState(VK_CONTROL) < 0;
  var Cmd: TXamlElementCommand;
  case Ord(E.Key) of
    VK_DELETE: Cmd := xecDelete;
    VK_ESCAPE: Cmd := xecSelectParent;
    Ord('X'): Cmd := xecCut;
    Ord('C'): Cmd := xecCopy;
    Ord('V'): Cmd := xecPaste;
    Ord('D'): Cmd := xecDuplicate;
    VK_UP: Cmd := xecMoveUp;
    VK_DOWN: Cmd := xecMoveDown;
  else
    Exit;
  end;
  // Suppr et Échap seuls, les autres avec Ctrl
  if Ctrl = (Cmd in [xecDelete, xecSelectParent]) then
    Exit;
  if (FSel < 0) and (Cmd <> xecPaste) then
    Exit;
  E.Handled := True;
  // après l'événement clavier (le rendu remplace l'arbre)
  RunCommandLater(Cmd);
end;

{ Commandes sur l'élément sélectionné }

procedure TPreviewWindow.RunCommand(ACommand: TXamlElementCommand);
const
  // commandes qui modifient le XAML (pas Copier ni Sélectionner le conteneur)
  Modifying = [xecCut, xecPaste, xecDuplicate, xecDelete, xecMoveUp, xecMoveDown];
var
  R: TXamlCommandResult;
begin
  if (FContent = nil) or not FSelectMode then
    Exit;
  // une modification part du texte rendu : refusée s'il y a plus récent (message)
  if (ACommand in Modifying) and not CanDesign then
    Exit;
  var Clip := '';
  if ACommand = xecPaste then
    Clip := XamlClipboardText(FWnd);
  if not XamlElementCommand(FSource, FPrepared.Elements, FSel, ACommand, Clip, R) then
    Exit;
  if R.Copy <> '' then
    XamlSetClipboardText(FWnd, R.Copy);
  if R.Text <> '' then
  begin
    ApplyDesignText(R.Text, R.Select);
    Exit;
  end;
  // sans modification (sélectionner le conteneur)
  var I := IndexOfStart(R.Select);
  if I >= 0 then
  begin
    var Visual := I;
    Select(I, ObjectOf(Visual), True);
  end;
end;

// Commande lancée après l'événement en cours (clavier, fermeture du menu)
procedure TPreviewWindow.RunCommandLater(ACommand: TXamlElementCommand);
begin
  WUIRunLater(
    procedure
    begin
      RunCommand(ACommand);
    end);
end;

// Rang de l'élément rendu dont la balise commence en AStart, -1 : aucun
function TPreviewWindow.IndexOfStart(AStart: Integer): Integer;
begin
  for var I := 0 to High(FPrepared.Elements) do
    if FPrepared.Elements[I].Start = AStart then
      Exit(I);
  Result := -1;
end;

procedure TPreviewWindow.DesignMenuClick(Sender: IInspectable; E: IInspectable);
begin
  for var C := Low(TXamlElementCommand) to High(TXamlElementCommand) do
    if SameObj(Sender, FCmdItems[C]) then
    begin
      // après la fermeture du menu
      RunCommandLater(C);
      Exit;
    end;
end;

// Ouverture du menu : commandes impossibles sur la sélection grisées
procedure TPreviewWindow.DesignMenuOpening(Sender: IInspectable; E: IInspectable);
var
  R: TXamlCommandResult;
begin
  var Clip := XamlClipboardText(FWnd);
  for var C := Low(TXamlElementCommand) to High(TXamlElementCommand) do
    if FCmdItems[C] <> nil then
    try
      FCmdItems[C].IsEnabled := (FContent <> nil) and XamlElementCommand(FSource, FPrepared.Elements, FSel, C, Clip, R);
    except
      FCmdItems[C].IsEnabled := False;
    end;
  BuildQuickItems;
end;

{ Propriétés rapides (en tête du menu, comme les réglages du concepteur VCL) }

const
  // code d'une entrée : rang de la propriété * QuickBase + code (0 : par défaut, J + 1 :
  // valeur J, QuickText : saisie d'un texte)
  QuickBase = 1000;
  QuickText = QuickBase - 1;

// Entrées des propriétés de la sélection : « Content… » (saisie), puis un sous-menu par
// propriété à choix (valeur actuelle cochée, « (par défaut) » retire l'attribut)
procedure TPreviewWindow.BuildQuickItems;

  // entrée cliquable : retenue avec son code, son clic branché
  procedure AddLeaf(const ALeaf: IInspectable; ACode: Integer);
  begin
    FQuickLeaves := FQuickLeaves + [ALeaf];
    FQuickCodes := FQuickCodes + [ACode];
    XamlAddHandler(ALeaf, 'Click', Self, 'QuickClick');
  end;

begin
  var Items := (Find('designMenu') as IMenuFlyout).Items;
  while (FQuickCount > 0) and (Items.Size > 0) do
  begin
    Items.RemoveAt(0);
    Dec(FQuickCount);
  end;
  FQuickCount := 0;
  FQuickLeaves := nil;
  FQuickCodes := nil;
  FQuick := nil;
  FQuickSel := FSel;
  FItemsLeaf := nil;
  if (FContent = nil) or (FSel < 0) or (FSel > High(FPrepared.Elements)) then
    Exit;
  try
    // liste (ComboBox, ListView…) : « Éléments… » d'abord
    var Texts: TArray<string>;
    if XamlItemsOf(FSource, FPrepared.Elements[FSel].Start, Texts) then
    begin
      FItemsLeaf := WUILoadXaml('<MenuFlyoutItem ' + WUI_XMLNS + ' Text="' + WUIXmlEscape(XT(sItemsMenu)) + '">' +
        '<MenuFlyoutItem.Icon><FontIcon Glyph="&#xEA37;"/></MenuFlyoutItem.Icon></MenuFlyoutItem>');
      XamlAddHandler(FItemsLeaf, 'Click', Self, 'ItemsClick');
      Items.InsertAt(FQuickCount, FItemsLeaf as IMenuFlyoutItemBase);
      Inc(FQuickCount);
    end;
    FQuick := XamlQuickProperties(FSource, FPrepared.Elements, FSel);
    for var I := 0 to High(FQuick) do
    begin
      var Q := FQuick[I];
      var Item: IFrameworkElement;
      if Length(Q.Values) = 0 then
      begin
        // texte libre : une entrée « Nom… » qui ouvre la saisie
        Item := WUILoadXaml('<MenuFlyoutItem ' + WUI_XMLNS + ' Text="' + WUIXmlEscape(Q.Name) + '…">' +
          '<MenuFlyoutItem.Icon><FontIcon Glyph="&#xE70F;"/></MenuFlyoutItem.Icon></MenuFlyoutItem>') as IFrameworkElement;
        AddLeaf(Item, I * QuickBase + QuickText);
      end
      else
      begin
        // valeurs à choix : sous-menu de boutons radio q0 (par défaut), q1…
        var Xaml := '<MenuFlyoutSubItem ' + WUI_XMLNS + ' Text="' + WUIXmlEscape(Q.Name) + '">';
        for var J := -1 to High(Q.Values) do
        begin
          var Caption := XT(sQuickDefault);
          var Checked := Q.Current = '';
          if J >= 0 then
          begin
            Caption := Q.Values[J];
            Checked := SameText(Q.Values[J], Q.Current);
          end;
          Xaml := Xaml + Format('<RadioMenuFlyoutItem x:Name="q%d" GroupName="quick%d" Text="%s" IsChecked="%s"/>',
            [J + 1, I, WUIXmlEscape(Caption), BoolToStr(Checked, True)]);
        end;
        Item := WUILoadXaml(Xaml + '</MenuFlyoutSubItem>') as IFrameworkElement;
        for var J := 0 to Length(Q.Values) do
        begin
          var Leaf := Item.FindName(TWindowsString('q' + IntToStr(J)));
          if Leaf <> nil then
            AddLeaf(Leaf, I * QuickBase + J);
        end;
      end;
      Items.InsertAt(FQuickCount, Item as IMenuFlyoutItemBase);
      Inc(FQuickCount);
    end;
    if FQuickCount > 0 then
    begin
      Items.InsertAt(FQuickCount, WUILoadXaml('<MenuFlyoutSeparator ' + WUI_XMLNS + '/>') as IMenuFlyoutItemBase);
      Inc(FQuickCount);
    end;
  except
    // menu sans propriétés rapides plutôt que pas de menu
  end;
end;

// Entrée AItem du menu : rang de sa propriété (FQuick) et code (0 : par défaut, J + 1 :
// valeur J, QuickText : saisie d'un texte)
procedure TPreviewWindow.DecodeQuick(AItem: Integer; out AProperty, ACode: Integer);
begin
  AProperty := FQuickCodes[AItem] div QuickBase;
  ACode := FQuickCodes[AItem] mod QuickBase;
end;

procedure TPreviewWindow.QuickClick(Sender: IInspectable; E: IInspectable);
var
  I, J: Integer;
begin
  for var K := 0 to High(FQuickLeaves) do
    if SameObj(Sender, FQuickLeaves[K]) then
    begin
      DecodeQuick(K, I, J);
      if (I > High(FQuick)) or (FQuickSel < 0) or (FQuickSel > High(FPrepared.Elements)) then
        Exit;
      var Q := FQuick[I];
      var Start := FPrepared.Elements[FQuickSel].Start;
      if J = QuickText then
      begin
        // après la fermeture du menu : saisie du texte
        WUIRunLater(
          procedure
          begin
            ShowQuickTextFlyout(Q, Start);
          end);
        Exit;
      end;
      var Value := '';
      if J > 0 then
        Value := Q.Values[J - 1];
      // valeur choisie (vide : attribut retiré), comme une saisie dans l'inspecteur
      Commit(Q.Name, Value, Start);
      Exit;
    end;
end;

// Saisie du texte de la propriété AQuick de l'élément AStart : Flyout natif près de
// l'élément, dans sa propre fenêtre (ShouldConstrainToRootBounds à False) : dans l'onglet
// Conception, la fenêtre de l'aperçu est basse (Monaco est dessous, dans l'IDE) et un
// ContentDialog, borné à elle, y perdait sa zone de saisie
procedure TPreviewWindow.ShowQuickTextFlyout(const AQuick: TXamlQuickProperty; AStart: Integer);
begin
  FQuickName := AQuick.Name;
  FQuickCurrent := AQuick.Current;
  FQuickStart := AStart;
  var Prompt := AQuick.Name;
  if XamlIsNameProperty(AQuick.Name) then
    Prompt := Prompt + ' (' + XT(sQuickNameHint) + ')';
  var Flyout := WUILoadXaml(Format('<Flyout %s ShouldConstrainToRootBounds="False" Placement="Bottom">' +
    '<StackPanel Spacing="8" MinWidth="300">' +
    '<TextBlock Text="%s" Style="{StaticResource BodyStrongTextBlockStyle}"/>' +
    '<TextBox Header="%s" Text="%s"/>' +
    '<TextBlock TextWrapping="Wrap" Visibility="Collapsed"' +
    ' Foreground="{ThemeResource SystemFillColorCriticalBrush}"/>' +
    '<StackPanel Orientation="Horizontal" Spacing="8" HorizontalAlignment="Right">' +
    '<Button Content="%s" MinWidth="80" Style="{StaticResource AccentButtonStyle}"/>' +
    '<Button Content="%s" MinWidth="80"/></StackPanel>' +
    '</StackPanel></Flyout>',
    [WUI_XMLNS, WUIXmlEscape(Format(XT(sQuickEditTitle), [AQuick.Name])),
    WUIXmlEscape(Format(XT(sQuickEditPrompt), [Prompt])), WUIXmlEscape(AQuick.Current),
    WUIXmlEscape(XT(sQuickOk)), WUIXmlEscape(XT(sQuickCancel))]));
  FQuickFlyout := Flyout as Primitives_IFlyoutBase;
  // FindName ne voit pas les noms d'un Flyout chargé seul : enfants pris par rang
  // (titre, saisie, erreur, boutons)
  var Kids := ((Flyout as IFlyout).Content as IPanel).Children as IVector_1__IUIElement;
  FQuickBox := Kids.GetAt(1) as ITextBox;
  FQuickError := Kids.GetAt(2);
  var Buttons := (Kids.GetAt(3) as IPanel).Children as IVector_1__IUIElement;
  XamlAddHandler(Flyout, 'Opened', Self, 'QuickFlyoutOpened');
  XamlAddHandler(Buttons.GetAt(0), 'Click', Self, 'QuickOkClick');
  XamlAddHandler(Buttons.GetAt(1), 'Click', Self, 'QuickCancelClick');
  XamlAddHandler(FQuickBox, 'KeyDown', Self, 'QuickKeyDown');
  // près de l'élément (cadre de sélection), sinon sur l'aperçu
  var Target := FSelRect;
  if (Target = nil) or ((Target as IUIElement).get_Visibility <> Winapi.Microsoft.CommonTypes.Visibility.Visible) then
    Target := FOverlay;
  FQuickFlyout.ShowAt(Target);
end;

procedure TPreviewWindow.TestQuick(const AName, AValue: string);
var
  I, J: Integer;
begin
  BuildQuickItems;
  for var K := 0 to High(FQuickLeaves) do
  begin
    DecodeQuick(K, I, J);
    if FQuick[I].Name <> AName then
      Continue;
    // texte (Content, x:Name…) : comme le bouton OK du dialogue ; refus : sur la ligne d'état
    if J = QuickText then
    begin
      // « ? » : le dialogue de saisie, comme un clic dans le menu
      if AValue = '?' then
      begin
        QuickClick(FQuickLeaves[K], nil);
        Exit;
      end;
      var Err := ApplyQuickText(AName, FQuick[I].Current, AValue, FPrepared.Elements[FQuickSel].Start);
      if Err <> '' then
        FStatus.Text := TWindowsString(Err);
      Exit;
    end;
    if (J > 0) and (FQuick[I].Values[J - 1] = AValue) then
    begin
      QuickClick(FQuickLeaves[K], nil);
      Exit;
    end;
  end;
end;

// Ouverture : la saisie a le focus, son texte sélectionné
procedure TPreviewWindow.QuickFlyoutOpened(Sender: IInspectable; E: IInspectable);
begin
  if FQuickBox = nil then
    Exit;
  (FQuickBox as IUIElement).Focus(FocusState.Programmatic);
  FQuickBox.SelectAll;
end;

// OK (ou Entrée) : valeur écrite et Flyout fermé ; refusée : il reste ouvert, avec la raison
procedure TPreviewWindow.QuickOkClick(Sender: IInspectable; E: IInspectable);
begin
  if (FQuickBox = nil) or (FQuickFlyout = nil) then
    Exit;
  var Err := ApplyQuickText(FQuickName, FQuickCurrent, TWindowsString.HStringToString(FQuickBox.Text), FQuickStart);
  if Err <> '' then
  begin
    (FQuickError as ITextBlock).Text := TWindowsString(Err);
    FQuickError.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
    Exit;
  end;
  FQuickFlyout.Hide;
end;

procedure TPreviewWindow.QuickCancelClick(Sender: IInspectable; E: IInspectable);
begin
  if FQuickFlyout <> nil then
    FQuickFlyout.Hide;
end;

// Entrée dans la saisie : comme OK (Échap ferme le Flyout de lui-même)
procedure TPreviewWindow.QuickKeyDown(Sender: IInspectable; E: IInspectable);
begin
  var Args := E as Input_IKeyRoutedEventArgs;
  if Args.Key = VirtualKey.Enter then
  begin
    Args.Handled := True;
    QuickOkClick(Sender, nil);
  end;
end;

// Texte saisi pour la propriété AName (valeur avant : ACurrent) de l'élément AStart.
// Nom : vide le retire ; refusé s'il n'est pas un identificateur ou s'il est déjà pris
// (résultat : la raison). Écrit après le retour (le rendu remplace l'arbre)
function TPreviewWindow.ApplyQuickText(const AName, ACurrent, AText: string; AStart: Integer): string;
begin
  var Text := AText;
  if XamlIsNameProperty(AName) then
  begin
    Text := Text.Trim;
    Result := XamlCheckElementName(FSource, Text, ACurrent);
    if Result <> '' then
      Exit;
  end;
  Result := '';
  var Name := AName;
  WUIRunLater(
    procedure
    begin
      Commit(Name, Text, AStart);
    end);
end;

{ Éléments d'une liste (« Éléments… ») }

procedure TPreviewWindow.ItemsClick(Sender: IInspectable; E: IInspectable);
begin
  if (FQuickSel < 0) or (FQuickSel > High(FPrepared.Elements)) then
    Exit;
  var Start := FPrepared.Elements[FQuickSel].Start;
  // après la fermeture du menu
  WUIRunLater(
    procedure
    begin
      ShowItemsFlyout(Start);
    end);
end;

// Saisie des éléments de la liste AStart, un par ligne : Flyout natif près de l'élément,
// dans sa propre fenêtre (comme la saisie d'un texte, ShowQuickTextFlyout)
procedure TPreviewWindow.ShowItemsFlyout(AStart: Integer);
var
  Texts: TArray<string>;
begin
  if not XamlItemsOf(FSource, AStart, Texts) then
    Exit;
  FItemsStart := AStart;
  var I := IndexOfStart(AStart);
  var Title := '';
  if I >= 0 then
  begin
    Title := XamlLocalName(FPrepared.Elements[I].Tag);
    if (FPrepared.Elements[I].Name <> '') and not FPrepared.Elements[I].Name.StartsWith('__xk') then
      Title := Title + ' ' + FPrepared.Elements[I].Name;
  end;
  var Flyout := WUILoadXaml(Format('<Flyout %s ShouldConstrainToRootBounds="False" Placement="Bottom">' +
    '<StackPanel Spacing="8" MinWidth="300">' +
    '<TextBlock Text="%s" Style="{StaticResource BodyStrongTextBlockStyle}"/>' +
    '<TextBox Header="%s" AcceptsReturn="True" TextWrapping="NoWrap" Height="200"' +
    ' ScrollViewer.VerticalScrollBarVisibility="Auto"/>' +
    '<StackPanel Orientation="Horizontal" Spacing="8" HorizontalAlignment="Right">' +
    '<Button Content="%s" MinWidth="80" Style="{StaticResource AccentButtonStyle}"/>' +
    '<Button Content="%s" MinWidth="80"/></StackPanel>' +
    '</StackPanel></Flyout>',
    [WUI_XMLNS, WUIXmlEscape(Format(XT(sItemsTitle), [Title])), WUIXmlEscape(XT(sItemsPrompt)),
    WUIXmlEscape(XT(sQuickOk)), WUIXmlEscape(XT(sQuickCancel))]));
  FItemsFlyout := Flyout as Primitives_IFlyoutBase;
  // FindName ne voit pas les noms d'un Flyout chargé seul : enfants pris par rang
  // (titre, saisie, boutons)
  var Kids := ((Flyout as IFlyout).Content as IPanel).Children as IVector_1__IUIElement;
  FItemsBox := Kids.GetAt(1) as ITextBox;
  // texte posé par code : un saut de ligne dans un attribut XAML se perd ; CR, comme la saisie
  FItemsBox.Text := TWindowsString(string.Join(#13, Texts));
  var Buttons := (Kids.GetAt(2) as IPanel).Children as IVector_1__IUIElement;
  XamlAddHandler(Flyout, 'Opened', Self, 'ItemsFlyoutOpened');
  XamlAddHandler(Buttons.GetAt(0), 'Click', Self, 'ItemsOkClick');
  XamlAddHandler(Buttons.GetAt(1), 'Click', Self, 'ItemsCancelClick');
  var Target := FSelRect;
  if (Target = nil) or ((Target as IUIElement).get_Visibility <> Winapi.Microsoft.CommonTypes.Visibility.Visible) then
    Target := FOverlay;
  FItemsFlyout.ShowAt(Target);
end;

procedure TPreviewWindow.ItemsFlyoutOpened(Sender: IInspectable; E: IInspectable);
begin
  if FItemsBox <> nil then
    (FItemsBox as IUIElement).Focus(FocusState.Programmatic);
end;

// OK : lignes non vides de la saisie, écrites après la fermeture du Flyout
procedure TPreviewWindow.ItemsOkClick(Sender: IInspectable; E: IInspectable);
var
  Texts: TArray<string>;
begin
  if (FItemsBox = nil) or (FItemsFlyout = nil) then
    Exit;
  for var Line in TWindowsString.HStringToString(FItemsBox.Text).Replace(#13#10, #13).Replace(#10, #13).Split([#13]) do
    if Line.Trim <> '' then
      Texts := Texts + [Line.Trim];
  FItemsFlyout.Hide;
  var Start := FItemsStart;
  WUIRunLater(
    procedure
    begin
      ApplyItems(Start, Texts);
    end);
end;

procedure TPreviewWindow.ItemsCancelClick(Sender: IInspectable; E: IInspectable);
begin
  if FItemsFlyout <> nil then
    FItemsFlyout.Hide;
end;

// Liste AStart réécrite avec AItems ; dans l'IDE, l'éditeur fait la modification (annulable)
procedure TPreviewWindow.ApplyItems(AStart: Integer; const AItems: TArray<string>);
begin
  if not CanDesign then
    Exit;
  var Text := XamlSetItems(FSource, AStart, AItems);
  if Text <> FSource then
    ApplyDesignText(Text, AStart);
end;

procedure TPreviewWindow.TestPick(const ACommand: string);
var
  FE: IFrameworkElement;
begin
  // « Nom » : clic de sélection ; « Nom|<balise/> » : dépôt de la balise
  var Parts := ACommand.Split(['|'], 2);
  if Length(Parts) = 0 then
    Exit;
  if (FContent = nil) or not Supports(FContent.FindName(TWindowsString(Parts[0])), IFrameworkElement, FE) then
  begin
    WUITrace('TestPick : élément introuvable « ' + Parts[0] + ' »');
    Exit;
  end;
  if (FE.ActualWidth = 0) or (FE.ActualHeight = 0) then
    Exit;
  // centre de l'élément dans la fenêtre
  var P := (FE as IUIElement).TransformToVisual(nil).TransformPoint(
    TPointF.Create(FE.ActualWidth / 2, FE.ActualHeight / 2));
  if Length(Parts) = 2 then
    DropSnippetAt(P, Parts[1])
  else
    SelectAtPoint(P);
end;

procedure TPreviewWindow.TestItems(const AValue: string);
begin
  BuildQuickItems;
  if (FItemsLeaf = nil) or (FQuickSel < 0) then
    Exit;
  var Start := FPrepared.Elements[FQuickSel].Start;
  if AValue = '?' then
    ShowItemsFlyout(Start)
  else if AValue = '' then
    ApplyItems(Start, nil)
  else
    ApplyItems(Start, AValue.Split(['|']));
end;

{ Écriture des propriétés }

procedure TPreviewWindow.SetAttribute(const AName, AValue: string);
begin
  Commit(AName, AValue);
end;

function TPreviewWindow.SendToHost(AKind: Integer; const AData: string): Boolean;
begin
  Result := (FEmbedHost <> 0) and XamlIpcSend(FEmbedHost, FWnd, AKind, AData, 2000);
end;

// Une modification de conception part du texte rendu : refusée si le texte actuel est
// plus récent (XAML en erreur, frappe pas encore rendue), elle l'écraserait
function TPreviewWindow.CanDesign: Boolean;
begin
  if FEditPending then
    FlushEdit;
  Result := (FSource <> '') and (FLastText = FSource);
  if not Result then
    ShowError(XT(sDesignBlocked), XT(sDesignBlockedInfo));
end;

// Valeur d'attribut modifiée dans l'inspecteur : dans l'IDE, l'éditeur fait la
// modification (annulable, et l'aperçu suit) ; seul, le fichier est réécrit.
// ATargetStart : élément de la ligne saisie (0 : la sélection)
procedure TPreviewWindow.Commit(const AName, AValue: string; ATargetStart: Integer);
var
  Edit: TXamlTextEdit;
begin
  var Index := FSel;
  if ATargetStart > 0 then
    Index := IndexOfStart(ATargetStart);
  if (Index < 0) or (Index > High(FPrepared.Elements)) or not CanDesign then
    Exit;
  var El := FPrepared.Elements[Index];
  if FEmbedHost <> 0 then
  begin
    // la balise accompagne la position : l'IDE vérifie qu'elle est toujours là
    SendToHost(HOST_SETATTR, Format('%d;%d;%s', [El.Line, El.Col, El.Tag]) + #0 + AName + #0 + AValue);
    Exit;
  end;
  if (FFile = '') or not XamlSetAttribute(FSource, El.Start, AName, AValue, Edit) then
    Exit;
  var Text := Copy(FSource, 1, Edit.Pos - 1) + Edit.Text + Copy(FSource, Edit.Pos + Edit.Len, MaxInt);
  if not WriteSource(Text) then
    Exit;
  ExternalText(Text);
  Render(Text);
end;

// Aperçu seul (sans IDE) : le fichier est réécrit dans son encodage (BOM d'origine),
// par un fichier temporaire qui le remplace ; refusé s'il a changé sur le disque
// depuis la lecture
function TPreviewWindow.WriteSource(const AText: string): Boolean;
begin
  Result := False;
  try
    if TFile.Exists(FFile) and ((TFile.GetLastWriteTime(FFile) <> FStamp) or (TFile.GetSize(FFile) <> FSize)) then
    begin
      ShowError(XT(sFileChanged), XT(sFileChangedInfo));
      Exit;
    end;
    var Enc := FFileEncoding;
    if Enc = nil then
      Enc := TEncoding.UTF8;
    var Text := AText;
    if (Text <> '') and (Text[1] = #$FEFF) then
      Delete(Text, 1, 1);
    var Bytes := Enc.GetBytes(Text);
    if Enc.GetString(Bytes) <> Text then
    begin
      ShowError(XT(sWriteFailed), Format(XT(sEncodingLoss), [Enc.EncodingName]));
      Exit;
    end;
    if FFileBom then
      Bytes := Enc.GetPreamble + Bytes;
    var Temp := FFile + '.xktmp';
    TFile.WriteAllBytes(Temp, Bytes);
    if not MoveFileEx(PChar(Temp), PChar(FFile), MOVEFILE_REPLACE_EXISTING or MOVEFILE_WRITE_THROUGH) then
      RaiseLastOSError;
    FStamp := TFile.GetLastWriteTime(FFile);
    FSize := TFile.GetSize(FFile);
    Result := True;
  except
    on E: Exception do
      ShowError(XT(sWriteFailed), E.Message);
  end;
end;

{ Éditeur XAML }

// Texte venu de l'extérieur (IDE, fichier, inspecteur, conception) : envoyé à l'éditeur
// avec sa version ; l'éditeur le refuse s'il a une frappe que l'aperçu n'a pas encore
// traitée (FlushEdit la fusionne ensuite avec ce texte)
procedure TPreviewWindow.ExternalText(const AText: string);
begin
  if FEditor <> nil then
    FEditor.SetText(AText);
end;

procedure TPreviewWindow.GoToEvent(const AEvent: string);
begin
  if (FSel < 0) or (FSel > High(FPrepared.Elements)) then
    Exit;
  var El := FPrepared.Elements[FSel];
  var Event := AEvent;
  if Event = '' then
    Event := XamlDefaultEvent(El.Tag);
  if (Event = '') or not CanDesign then
    Exit;
  if FEmbedHost <> 0 then
  begin
    SendToHost(HOST_EVENT, Format('%d;%d;%s', [El.Line, El.Col, El.Tag]) + #0 + Event);
    Exit;
  end;
  // aperçu seul : le gestionnaire est seulement nommé dans le XAML
  for var A in XamlTagAttributes(FSource, El.Start) do
    if A.Name = Event then
      Exit;
  var Name := El.Name;
  if Name.StartsWith('__xk') then
    Name := '';
  Commit(Event, XamlHandlerName(Name, XamlLocalName(El.Tag), Event, FSource));
end;

procedure TPreviewWindow.OverlayDoubleTapped(Sender: IInspectable; E: IInspectable);
begin
  if FSelectMode then
    GoToEvent('');
end;

procedure TPreviewWindow.EditorScript(const AJs: string);
begin
  EnsureEditor;
  FEditor.RunScript(AJs);
end;

procedure TPreviewWindow.EnsureEditor;
begin
  if FEditor <> nil then
    Exit;
  FEditor := TXamlEditor.Create(FEditorHost);
  FEditor.OnText :=
    procedure(AText: string)
    begin
      EditorText(AText);
    end;
  FEditor.OnCaret :=
    procedure(ALine, ACol: Integer)
    begin
      EditorCaret(ALine, ACol);
    end;
  FEditor.OnSave :=
    procedure
    begin
      SaveFromEditor;
    end;
  FEditor.OnKey :=
    procedure(AAlt: Boolean)
    begin
      // comme la touche tapée dans l'aperçu (crochet clavier) : relayée à l'IDE
      RelayKey(AAlt);
    end;
  FEditor.OnComplete :=
    function(ABefore, AAfter: string): string
    begin
      Result := CompletionJson(ABefore, AAfter);
    end;
  FEditor.SetTheme((FRoot as IFrameworkElement).ActualTheme = ElementTheme.Dark);
  FEditor.SetText(FLastText);
end;

// Frappe : rendu et envoi à l'IDE après une courte pause (PreviewIpc -> FlushEdit). La
// pause limite le nombre de rendus ; elle ne sert pas à filtrer les échos (versions)
procedure TPreviewWindow.EditorText(const AText: string);
begin
  FEditPending := True;
  // pause courte, allongée si le rendu est lent
  ScheduleEditFlush(EnsureRange(FLastRenderMs * 2 + 40, 60, 300));
end;

procedure TPreviewWindow.FlushEdit;
begin
  CancelEditFlush;
  if not FEditPending or (FEditor = nil) then
    Exit;
  FEditPending := False;
  // frappe confrontée au texte actuel, qui a pu changer depuis (IDE, inspecteur,
  // conception) : reprise, fusionnée, ou refusée si elles se chevauchent
  var Text := FEditor.ResolveTyping(FLastText);
  if Text <> FLastText then
  begin
    Render(Text);
    // dans l'IDE : le tampon du .xaml suit (modification annulable, enregistrement par l'IDE)
    if (FEmbedHost <> 0) and (FFile <> '') then
      SendTextToHost(Text);
  end;
  // accusé à l'éditeur (avec le texte retenu, s'il diffère du sien)
  FEditor.SetText(Text);
end;

// Curseur de l'éditeur : l'élément qui le contient est sélectionné dans l'aperçu
procedure TPreviewWindow.EditorCaret(ALine, ACol: Integer);
begin
  if FEditPending then
    FlushEdit;
  FFromEditor := True;
  try
    SelectAtCaret(ALine, ACol);
  finally
    FFromEditor := False;
  end;
end;

// Ctrl+S dans l'éditeur : l'IDE enregistre le .xaml ; seul, le fichier est écrit
procedure TPreviewWindow.SaveFromEditor;
begin
  FlushEdit;
  if FFile = '' then
    Exit;
  if FEmbedHost <> 0 then
    SendToHost(HOST_SAVE, FFile)
  else if FEditor <> nil then
    WriteSource(FEditor.Text);
end;

// Complétion de l'éditeur : mêmes listes que dans l'éditeur Delphi (WinUI.Xaml.CodeGen)
function TPreviewWindow.CompletionJson(const ABefore, AAfter: string): string;
const
  Kinds: array[TXamlItemKind] of string = ('tag', 'property', 'event', 'attached', 'value', 'directive', 'handler',
    'markup', 'resource');
begin
  var Pas := '';
  var PasFile := ChangeFileExt(FFile, '.pas');
  if (FFile <> '') and TFile.Exists(PasFile) then
    try
      Pas := XamlReadTextFile(PasFile);   // BOM, sinon UTF-8 valide, sinon ANSI
    except
    end;
  var Prefix: string;
  var Items := XamlCompletionItems(ABefore, AAfter, Pas, FFile, Prefix);
  var List := TJSONArray.Create;
  try
    for var I in Items do
      List.AddElement(TJSONObject.Create.AddPair('t', I.Text).AddPair('d', I.Detail).AddPair('i', I.Insert)
        .AddPair('c', TJSONNumber.Create(I.CaretBack)).AddPair('k', Kinds[I.Kind]));
    var P := TJSONString.Create(Prefix);
    try
      Result := P.ToJSON + ',' + List.ToJSON;
    finally
      P.Free;
    end;
  finally
    List.Free;
  end;
end;

// Ligne et colonne (1-based) d'une position du texte rendu
function TPreviewWindow.LineColOf(AOffset: Integer; out ALine, ACol: Integer): Boolean;
begin
  ALine := 1;
  var LineStart := 1;
  for var I := 1 to Min(AOffset - 1, Length(FSource)) do
    if FSource[I] = #10 then
    begin
      Inc(ALine);
      LineStart := I + 1;
    end;
  ACol := AOffset - LineStart + 1;
  Result := AOffset >= 1;
end;

// Balise ouvrante de l'élément sélectionné, sélectionnée dans l'éditeur
procedure TPreviewWindow.RevealSelection;
var
  L1, C1, L2, C2: Integer;
begin
  if (FEditor = nil) or (FSel < 0) or (FSel > High(FPrepared.Elements)) or (FEditor.Text <> FSource) then
    Exit;
  var El := FPrepared.Elements[FSel];
  if LineColOf(El.Start, L1, C1) and LineColOf(El.StartTagEnd, L2, C2) then
    FEditor.Reveal(L1, C1, L2, C2);
end;

procedure TPreviewWindow.SetViewMode(AMode: Integer);
begin
  FViewMode := EnsureRange(AMode, 0, 2);
  for var I := 0 to 2 do
    (FViewButtons[I] as Primitives_IToggleButton).IsChecked :=
      TPropertyValue.CreateBoolean(I = FViewMode) as IReference_1__Boolean;
  if FExternalEditor then
  begin
    // onglet Conception : l'éditeur XAML est celui de l'IDE, qui dispose les volets
    SendToHost(HOST_VIEWMODE, Format('%d;%d', [FViewMode, Ord(FSideBySide)]));
    ApplyLayout;
    Exit;
  end;
  if FViewMode > 0 then
    EnsureEditor;
  ApplyLayout;
  if FViewMode > 0 then
    RevealSelection;
end;

procedure TPreviewWindow.SetLayout(const AMode: string);
begin
  // demande de l'IDE à chaque changement d'hôte ; entre deux, le choix de l'utilisateur reste
  if AMode = FLayoutFromHost then
    Exit;
  FLayoutFromHost := AMode;
  // dans l'IDE, le WebView2 de WinUI échoue dans l'aperçu incrusté (fenêtre enfant d'un
  // autre processus) : l'onglet Conception a son propre éditeur (Monaco dans l'IDE)
  FExternalEditor := AMode = 'design';
  if FExternalEditor then
    SetViewMode(1)
  else
    SetViewMode(0);
end;

function Star(AValue: Double): GridLength;
begin
  Result.Value := AValue;
  Result.GridUnitType := GridUnitType.Star;
end;

function Pixels(AValue: Double): GridLength;
begin
  Result.Value := AValue;
  Result.GridUnitType := GridUnitType.Pixel;
end;

function AutoSize: GridLength;
begin
  Result.Value := 1;
  Result.GridUnitType := GridUnitType.Auto;
end;

// Aperçu (case 0,0), séparateur et éditeur dessous (lignes 1, 2) ou à côté (colonnes 1, 2)
procedure TPreviewWindow.ApplyLayout;
const
  Shown: array[Boolean] of Visibility = (Visibility.Collapsed, Visibility.Visible);
begin
  if FWork = nil then
    Exit;
  // éditeur de l'IDE (onglet Conception) : ici, l'aperçu seul
  var Mode := FViewMode;
  if FExternalEditor then
    Mode := 0;
  var ShowPreview := Mode < 2;
  var ShowEditor := Mode > 0;
  var Split := Mode = 1;
  FPreviewArea.put_Visibility(Shown[ShowPreview]);
  (FEditorHost as IUIElement).put_Visibility(Shown[ShowEditor]);
  (FSplitter as IUIElement).put_Visibility(Shown[Split]);
  var PreviewPart: GridLength;
  var EditorPart: GridLength;
  if Split then
  begin
    PreviewPart := Star(1 - FRatio);
    EditorPart := Star(FRatio);
  end
  else
  begin
    if ShowPreview then
      PreviewPart := Star(1)
    else
      PreviewPart := Pixels(0);
    if ShowEditor then
      EditorPart := Star(1)
    else
      EditorPart := Pixels(0);
  end;
  var Rows := FWork.RowDefinitions;
  var Cols := FWork.ColumnDefinitions;
  if FSideBySide then
  begin
    TGrid.SetRow(FEditorHost as IFrameworkElement, 0);
    TGrid.SetColumn(FEditorHost as IFrameworkElement, 2);
    TGrid.SetRow(FSplitter, 0);
    TGrid.SetColumn(FSplitter, 1);
    FSplitter.Width := 6;
    FSplitter.Height := NaN;
    Rows.GetAt(0).Height := Star(1);
    Rows.GetAt(1).Height := Pixels(0);
    Rows.GetAt(2).Height := Pixels(0);
    Cols.GetAt(0).Width := PreviewPart;
    Cols.GetAt(1).Width := AutoSize;
    Cols.GetAt(2).Width := EditorPart;
  end
  else
  begin
    TGrid.SetRow(FEditorHost as IFrameworkElement, 2);
    TGrid.SetColumn(FEditorHost as IFrameworkElement, 0);
    TGrid.SetRow(FSplitter, 1);
    TGrid.SetColumn(FSplitter, 0);
    FSplitter.Height := 6;
    FSplitter.Width := NaN;
    Cols.GetAt(0).Width := Star(1);
    Cols.GetAt(1).Width := Pixels(0);
    Cols.GetAt(2).Width := Pixels(0);
    Rows.GetAt(0).Height := PreviewPart;
    Rows.GetAt(1).Height := AutoSize;
    Rows.GetAt(2).Height := EditorPart;
  end;
end;

// Séparateur : AKind 0 = appui, 1 = déplacement, 2 = relâchement
procedure TPreviewWindow.SplitterPointer(const E: Input_IPointerRoutedEventArgs; AKind: Integer);
begin
  var Split := FSplitter as IUIElement;
  case AKind of
    0:
      begin
        FSplitDrag := Split.CapturePointer(E.Pointer);
        E.Handled := True;
      end;
    1:
      if FSplitDrag then
      begin
        var P := E.GetCurrentPoint(FWork as IUIElement).Position;
        var W := FWork as IFrameworkElement;
        if FSideBySide and (W.ActualWidth > 0) then
          FRatio := 1 - P.X / W.ActualWidth
        else if W.ActualHeight > 0 then
          FRatio := 1 - P.Y / W.ActualHeight;
        FRatio := EnsureRange(FRatio, 0.15, 0.85);
        ApplyLayout;
        E.Handled := True;
      end;
    2:
      begin
        FSplitDrag := False;
        Split.ReleasePointerCapture(E.Pointer);
        E.Handled := True;
      end;
  end;
end;

{ Glisser-déposer et poignées }

// Le XAML a changé (dépôt, déplacement, taille, retrait) : rendu ici, puis dans l'IDE
// le tampon du .xaml suit (modification annulable) ; seul, le fichier est réécrit
procedure TPreviewWindow.ApplyDesignText(const AText: string; ASelectStart: Integer);
begin
  if (AText = '') or (AText = FSource) then
  begin
    // rien ne change (taille identique…) : le rendu efface les essais en direct
    Render(FSource);
    Exit;
  end;
  // seul : le fichier d'abord (refusé s'il a changé sur le disque)
  if (FEmbedHost = 0) and (FFile <> '') and not WriteSource(AText) then
  begin
    Render(FSource);
    Exit;
  end;
  FPendingSelect := ASelectStart;
  FHoldSelect := True;
  FHeldSelect := '';
  FHeldReveal := False;
  try
    Render(AText);
  finally
    FHoldSelect := False;
    FPendingSelect := 0;
  end;
  ExternalText(AText);
  if (FEmbedHost <> 0) and (FFile <> '') then
    SendTextToHost(AText);
  // la sélection ensuite : les éditeurs ont le texte dont elle donne les positions
  if FHeldSelect <> '' then
    SendToHost(HOST_SELECT, FHeldSelect);
  if FHeldReveal then
    RevealSelection;
  FHeldSelect := '';
  FHeldReveal := False;
end;

{ Surface de conception (PreviewDesign) }

procedure TPreviewWindow.DropSnippetAt(const APoint: TPointF; const ASnippet: string);
begin
  FDesign.DropSnippetAt(APoint, ASnippet);
end;

procedure TPreviewWindow.InsertSnippet(const ASnippet: string);
begin
  FDesign.InsertSnippet(ASnippet);
end;

procedure TPreviewWindow.DeleteSelection;
begin
  FDesign.DeleteSelection;
end;

procedure TPreviewWindow.ResizeSelection(AWidth, AHeight: Double);
begin
  FDesign.ResizeSelection(AWidth, AHeight);
end;

initialization
  XamlSetFallbackType(ActivatePassThrough);

end.
