{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Extension : grille de données TWUIDataGrid          }
{   (comme TDBGrid)                                     }
{                                                       }
{*******************************************************}

unit WinUI.Ext.DataGrid;

// Extension du kit (Source\Extensible) : composant du designer, dans la palette
// « WinUI 3 Extensions » (WinUI.Ext.Reg). Dans une fenêtre ou une page XAML : balise
// <wui:DataGrid> (WinUI.Ext.DataGridTags) et champ TXamlDataGrid (WinUI.Ext.XamlDataGrid),
// qui héberge cette même grille.

{
  TWUIDataGrid affiche un TDataSet en lignes et colonnes, comme un TDBGrid ; en
  lecture seule par défaut (ReadOnly = False : édition en place, voir EditCell). WinUI 3 n'a pas de DataGrid natif : la grille est composée de
  contrôles natifs.

    ScrollViewer          défilement horizontal commun aux en-têtes et aux lignes
      Grid                cadre ; ligne 0 : en-têtes, ligne 1 : liste
        Grid              en-têtes : un Button par colonne (clic : tri)
        ListView          lignes : DataTemplate (Grid aux mêmes colonnes, un TextBlock
                          ou une Image par colonne), sans liaison

  Données : Reload lit le DataSet une fois et range les textes (DisplayText) et
  images dans des tableaux Delphi. ItemsSource est une collection Delphi
  (TWUIGridRows), mise à jour d'un bloc (une notification Reset par
  rechargement) ; un petit objet par ligne, créé à la demande. Les cellules sont
  remplies dans ContainerContentChanging, à la réalisation de chaque ligne : ni
  PropertySet, ni liaison réflexive.

  La ListView garde sa virtualisation ; les en-têtes restent visibles pendant le
  défilement vertical. Les colonnes sont en pixels (Width) ou se partagent la
  place restante (Width = 0). Si toutes sont en pixels, la grille défile
  horizontalement.

  Édition en place (ReadOnly = False) : double-clic sur une cellule ou F2 pose un
  contrôle natif sur la cellule (dans la ligne : il défile avec elle) : TextBox,
  CalendarDatePicker (champ date) ou ComboBox (champ lookup, PickList de la colonne).
  Entrée ou sortie du champ : Field.Text puis Post ; Échap : abandon ; Tab / Maj+Tab :
  cellule modifiable suivante / précédente ; Haut / Bas : ligne voisine.
  AllowInsert : Inser (ou Bas après la dernière ligne) ajoute une ligne, enregistrée
  en la quittant (Entrée, autre ligne), annulée par Échap. AllowDelete : Ctrl+Suppr
  supprime la ligne (confirmation : ConfirmDelete). Erreur (OnValidateCell,
  champ obligatoire, conversion, contrainte) : affichée dans la page, bordure rouge
  et texte d'aide (Description) du TextBox, résumé dans ErrorInfoBar ; la saisie
  reste ouverte pour correction.

  Cases à cocher : colonne ckCheck (automatique pour un champ booléen) : CheckBox
  natif par cellule ; grille modifiable : un clic inverse la valeur (Post).

  Colonnes réglées par l'utilisateur : poignée de largeur (Thumb natif, double-clic :
  largeur ajustée au contenu), menu de l'en-tête (ColumnMenu : MenuFlyout natif),
  déplacement en glissant l'en-tête (ColumnMove : glisser-déposer natif). Layout
  (JSON : ordre, largeurs, colonnes masquées, tri) se garde et se réaffecte ;
  OnLayoutChanged signale chaque réglage, ResetLayout revient à l'origine.
  Colonnes figées (FrozenColumns, menu de l'en-tête) : les premières colonnes restent à
  gauche pendant le défilement horizontal. Leurs éléments (en-tête, cellules, pied,
  éditeur) sont décalés du défilement (TranslateTransform : le clic suit) ; ceux des
  autres colonnes sont rognés (Clip) là où ils passent dessous. La sélection et le
  survol natifs des lignes restent visibles (pas de fond opaque) ; les en-têtes de
  groupe restent à gauche. Seulement si toutes les colonnes ont une largeur fixe.
  Mise en forme conditionnelle (OnGetCellStyle) : tons du thème Fluent (styles posés
  par code sur les cellules) ou couleurs fixes ; EmptyText : message de grille vide ;
  Ctrl+C : lignes sélectionnées en texte tabulé.

  Tri : clic sur un en-tête (second clic : ordre inverse), Maj+clic : colonne ajoutée
  au tri (tri sur plusieurs colonnes, rang affiché en exposant), Ctrl+clic : colonne
  retirée du tri. SortKeys, SortOrder (texte 'Champ1;Champ2:D').
  Regroupement (GroupField, menu de l'en-tête) : groupes natifs de la ListView
  (CollectionViewSource groupée, en-têtes de groupe collants), DataSet trié d'abord
  sur le champ de regroupement ; en-tête : valeur, nombre de lignes, totaux des
  colonnes (Aggregate). Groupée, la grille lit tout le DataSet (pas de PageSize) et se
  recharge après chaque enregistrement ; pas d'ajout de ligne (AllowInsert).
  Groupes repliables : clic sur l'en-tête (chevron), GroupCollapsed, Collapse/
  ExpandAllGroups. Un groupe replié est une collection vide (observable : la vue
  n'est pas refaite, le défilement reste) ; les lignes de la grille gardent leurs
  index, traduits en places de la liste affichée (ViewIndex, RowOfView).

  Pied de grille : Column.Aggregate (somme, moyenne, nombre, min, max) et FooterText,
  calculés sur tout le DataSet (parcours, curseur rétabli, jamais pendant une saisie).
  Filtre par colonne (ColumnFilter) : entonnoir dans l'en-tête, Flyout natif à cases ;
  appliqué par le DataSet (OnFilterRecord de la grille, celui de l'application
  appelé d'abord ; Filtered), le DataSet est rendu tel qu'il était sans filtre.

  Chargement par pages (PageSize > 0) : Reload ne lit que PageSize lignes (au moins
  celles déjà chargées et jusqu'à l'enregistrement courant) ; la suite est lue quand
  les dernières lignes chargées apparaissent (défilement), comme le chargement
  incrémental natif d'une ListView. Un déplacement du curseur par code au-delà
  (Last, Locate) charge jusqu'à lui. RowCount, SelectAll : lignes chargées.

  Liaison : un TDataLink sur DataSource. Ouverture, Refresh, Requery (détail d'un
  maître / détail), filtre, tri : la liste est rechargée. Post, Insert, Append,
  Delete, Cancel : mise à jour ciblée de la ligne (remplie sur place, insérée,
  retirée, ou déplacée si le tri change). Déplacement du curseur par code : la
  ligne suit. Sélection d'une ligne : le curseur s'y place (GotoBookmark), ce qui
  rafraîchit les détails.
}

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.Generics.Collections,
  System.IniFiles,
  Vcl.Graphics,
  Vcl.Controls,
  Data.DB,
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Controls;

type
  TWUIDataGrid = class;

  /// ckText : texte du champ ; ckImage : image fournie par OnGetCellImage ; ckBar :
  /// barre verticale colorée, pinceau (WUISolidBrush) fourni par OnGetCellImage ;
  /// ckCheck : case à cocher (champ booléen ; colonnes automatiques : par défaut)
  TWUIDataGridColumnKind = (ckText, ckImage, ckBar, ckCheck);

  /// Total d'une colonne, affiché en pied de grille : somme, moyenne, nombre de
  /// valeurs non vides, plus petite, plus grande valeur
  TWUIGridAggregate = (gaNone, gaSum, gaAverage, gaCount, gaMin, gaMax);

  /// Clé de tri (SortKeys) : champ et sens
  TWUIGridSortKey = record
    FieldName: string;
    Descending: Boolean;
  end;

  /// Éditeur d'une cellule : texte, date (calendrier), liste (lookup, PickList)
  TWUIGridEditorKind = (gekText, gekDate, gekList);

  TWUIDataGridColumn = class(TCollectionItem)
  private
    FPickList: TStrings;
    FFieldName: string;
    FTitle: string;
    FWidth: Integer;
    FAlignment: TAlignment;
    FVisible: Boolean;
    FKind: TWUIDataGridColumnKind;
    FAggregate: TWUIGridAggregate;
    FFooterText: string;
    FReadOnly: Boolean;
    procedure SetAggregate(const Value: TWUIGridAggregate);
    procedure SetFooterText(const Value: string);
    procedure SetFieldName(const Value: string);
    procedure SetTitle(const Value: string);
    procedure SetWidth(const Value: Integer);
    procedure SetAlignment(const Value: TAlignment);
    procedure SetVisible(const Value: Boolean);
    procedure SetKind(const Value: TWUIDataGridColumnKind);
    procedure SetPickList(const Value: TStrings);
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    /// Titre affiché : Title, sinon DisplayLabel du champ, sinon FieldName
    function DisplayTitle: string;
  published
    property FieldName: string read FFieldName write SetFieldName;
    /// Vide : DisplayLabel du champ
    property Title: string read FTitle write SetTitle;
    /// Largeur en pixels ; 0 : partage la place restante avec les autres colonnes à 0
    property Width: Integer read FWidth write SetWidth default 120;
    property Alignment: TAlignment read FAlignment write SetAlignment default taLeftJustify;
    property Visible: Boolean read FVisible write SetVisible default True;
    /// ckImage : icône (20 x 20) donnée par l'événement OnGetCellImage de la grille
    property Kind: TWUIDataGridColumnKind read FKind write SetKind default ckText;
    /// Valeurs proposées à la saisie (liste déroulante), comme TColumn.PickList
    property PickList: TStrings read FPickList write SetPickList;
    /// Total de la colonne en pied de grille (tout le DataSet, filtre compris)
    property Aggregate: TWUIGridAggregate read FAggregate write SetAggregate default gaNone;
    /// Texte du pied de colonne, avant le total s'il y en a un (ex. 'Total', 'Moyenne : ')
    property FooterText: string read FFooterText write SetFooterText;
    /// Colonne non modifiable, même si la grille l'est (ReadOnly = False) ; un champ
    /// ReadOnly ou un jeu de données non modifiable rendent aussi la colonne non modifiable
    property ReadOnly: Boolean read FReadOnly write FReadOnly default False;
  end;

  TWUIDataGridColumns = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUIDataGridColumn;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TWUIDataGridColumn; overload;
    function Add(const AFieldName: string; const ATitle: string = ''; AWidth: Integer = 120): TWUIDataGridColumn; overload;
    property Items[Index: Integer]: TWUIDataGridColumn read GetItem; default;
  end;

  TWUIDataGridLink = class(TDataLink)
  private
    FGrid: TWUIDataGrid;
  protected
    procedure DataEvent(Event: TDataEvent; Info: NativeInt); override;
    procedure ActiveChanged; override;
    procedure DataSetChanged; override;
    procedure DataSetScrolled(Distance: Integer); override;
    procedure LayoutChanged; override;
    procedure RecordChanged(Field: TField); override;
  public
    constructor Create(AGrid: TWUIDataGrid);
  end;

  TWUIDataGridColumnEvent = procedure(Sender: TObject; Column: TWUIDataGridColumn) of object;
  /// Clic (Tapped) sur une cellule : ligne (index dans la grille) et colonne touchées
  TWUIDataGridCellEvent = procedure(Sender: TObject; ARow: Integer; Column: TWUIDataGridColumn) of object;
  /// Image d'une cellule ckImage pour l'enregistrement courant : AImage, source
  /// d'image WinUI (WUIImageSourceFromPicture…, à mettre en cache : une même source
  /// peut servir à plusieurs lignes) ; nil : cellule vide. AHint : infobulle.
  TWUIDataGridImageEvent = procedure(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
    var AImage: IInspectable; var AHint: string) of object;

  /// Ton d'une cellule (OnGetCellStyle) : couleurs du thème Fluent, qui suivent le
  /// mode clair / sombre et le contraste élevé. ctNormal : couleur par défaut
  TWUIGridCellTone = (ctNormal, ctAccent, ctSuccess, ctCaution, ctCritical, ctSubtle);

  /// Mise en forme d'une cellule : texte (Tone ou TextColor), fond (BackTone ou
  /// Background), gras, italique. Les couleurs TColor (clNone : non utilisées) ne
  /// suivent pas le thème : préférer les tons
  TWUIGridCellStyle = record
    Tone: TWUIGridCellTone;
    BackTone: TWUIGridCellTone;
    TextColor: TColor;
    Background: TColor;
    Bold: Boolean;
    Italic: Boolean;
  end;

  /// Texte du pied d'une colonne : AValue, son total (Null : aucune valeur) ; AText
  /// arrive formaté (FooterText puis total) et peut être remplacé
  TWUIDataGridFooterEvent = procedure(Sender: TObject; Column: TWUIDataGridColumn; const AValue: Variant;
    var AText: string) of object;

  /// Texte de l'en-tête d'un groupe (GroupField) : AValue, texte affiché du champ de
  /// regroupement, ACount, nombre de lignes ; AText arrive formaté et peut être remplacé
  TWUIDataGridGroupEvent = procedure(Sender: TObject; const AValue: string; ACount: Integer;
    var AText: string) of object;

  /// Mise en forme d'une cellule pour l'enregistrement courant (AStyle arrive vide)
  TWUIDataGridStyleEvent = procedure(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
    var AStyle: TWUIGridCellStyle) of object;

  /// Début d'un glisser de lignes (DragRows) : ARows, lignes glissées par ordre
  /// d'affichage ; AAllow := False l'annule
  TWUIDataGridDragEvent = procedure(Sender: TObject; const ARows: TArray<Integer>;
    var AAllow: Boolean) of object;
  /// Lignes glissées depuis ASource (lignes : ASource.DraggedRows) déposées sur la grille
  TWUIDataGridDropEvent = procedure(Sender: TObject; ASource: TWUIDataGrid) of object;
  /// Texte sous la souris pendant le glisser au-dessus de la grille, selon la position
  /// d'insertion ARow (0..RowCount, comme DropRow)
  TWUIDataGridDropCaptionEvent = procedure(Sender: TObject; ARow: Integer; var ACaption: string) of object;
  /// Validation d'une cellule éditée, avant l'écriture dans le champ : AText peut être
  /// corrigé ; AError <> '' refuse la saisie (message affiché sous la cellule)
  TWUIDataGridValidateEvent = procedure(Sender: TObject; Column: TWUIDataGridColumn; Field: TField;
    var AText: string; var AError: string) of object;

  /// Grille de données (équivalent de TDBGrid), liée à un TDataSource ; lecture seule
  /// par défaut, édition en place si ReadOnly = False
  TWUIDataGrid = class(TWUIControl)
  public
    /// Mesures (toutes grilles) : rechargements complets, temps cumulé (ticks de
    /// TStopwatch), créations de la liste WinUI
    class var ReloadCount: Integer;
    class var ReloadTicks: Int64;
    class var PeerCount: Integer;
  private
    FColumns: TWUIDataGridColumns;
    FAutoColumns: TWUIDataGridColumns;   // colonnes déduites des champs (Columns vide)
    FAutoWidths: TDictionary<string, Integer>;  // largeurs glissées des colonnes automatiques, par champ
    FShown: TArray<TWUIDataGridColumn>;  // colonnes du XAML affiché, dans l'ordre
    FLink: TWUIDataGridLink;
    FBookmarks: TList<TBookmark>;        // une entrée par ligne affichée
    FRows: TObject;                      // TWUIGridRows : ItemsSource de la ListView
    FRowsIntf: IInterface;               // garde FRows vivant
    FTitleSort: Boolean;
    FSortKeys: TArray<TWUIGridSortKey>;  // tri choisi (sans le champ de regroupement)
    // regroupement (GroupField) : groupes natifs de la ListView (CollectionViewSource)
    FGroupField: string;
    FGroupDesc: Boolean;
    FGroupSource: Data_ICollectionViewSource;   // nil : liste non groupée
    FGroupCount: Integer;
    FGroupStarts: TArray<Integer>;       // première ligne de chaque groupe
    FGroupKeys, FGroupHeads, FGroupInfos: TArray<string>;   // valeur, en-tête, totaux
    FGroupViews: TArray<Integer>;        // première place de chaque groupe dans la liste affichée
    FGroupFolded: TArray<Boolean>;
    FGroupItems: TArray<IInspectable>;   // lignes de chaque groupe (TWUIGridGroupItems)
    FGroupSets: TArray<IInspectable>;    // PropertySet de chaque groupe (en-tête)
    FFolded: TStringList;                // valeurs des groupes repliés (gardées d'un rechargement à l'autre)
    FAnyFolded: Boolean;
    FOnGetGroupText: TWUIDataGridGroupEvent;
    FLoading: Integer;                   // rechargement en cours
    FSyncing: Integer;                   // sélection ou curseur déplacé par la grille
    // suivi des opérations du DataSet (mises à jour ciblées au lieu de Reload)
    FCurIdx: Integer;                    // ligne du curseur du DataSet (-1 : inconnue)
    FEditIdx: Integer;                   // ligne de l'enregistrement en modification
    FLastState: TDataSetState;           // état vu au dernier deUpdateState
    FFromState: TDataSetState;           // état avant la dernière transition non traitée
    FStale: Boolean;                     // changement non appliqué (DataSet en saisie)
    FFilterSig: string;                  // filtre du DataSet au dernier rechargement
    FMultiSelect: Boolean;               // sélection étendue (Ctrl / Maj + clic)
    FSelMarks: TArray<TBookmark>;        // lignes sélectionnées à resélectionner (Reload)
    // densité des lignes
    FCellFontSize: Integer;              // 0 : taille du thème
    FCellHeight: Integer;                // 0 : 36 (28 en mode compact)
    FCellPadding: Integer;               // marge gauche et droite des cellules
    FImageSize: Integer;                 // côté des images ckImage
    FTextLines: Integer;                 // > 1 : texte sur plusieurs lignes
    FGridLines: Boolean;                 // traits entre les colonnes et sous les lignes
    FTextHints: Boolean;                 // infobulle : texte complet de la cellule
    FShowHeader: Boolean;                // ligne des titres de colonnes affichée
    FSelectable: Boolean;                // lignes sélectionnables (False : simple liste affichée)
    // glisser-déposer de lignes entre grilles de l'application
    FDragRows: Boolean;                  // lignes glissables
    FAcceptRows: Boolean;                // dépôt de lignes accepté
    FDraggedRows: TArray<Integer>;       // lignes du glisser en cours (ou du dernier)
    FDropRow: Integer;                   // position d'insertion au dernier dépôt
    FDropMark: IUIElement;               // trait d'insertion affiché pendant le glisser
    FOnDropCaption: TWUIDataGridDropCaptionEvent;
    FDropCaption: string;
    FOnRowsDrag: TWUIDataGridDragEvent;
    FOnRowsDrop: TWUIDataGridDropEvent;
    // IsTextTrimmedChanged des cellules de texte (TextHints), un seul pour toutes
    FTrimHandler: TypedEventHandler_2__ITextBlock__IIsTextTrimmedChangedEventArgs;
    // redimensionnement des colonnes à la souris (poignées des en-têtes)
    FColumnResize: Boolean;
    FGripCols: TArray<Integer>;          // colonne de chaque poignée, dans l'ordre du XAML
    FDragCol: Integer;                   // colonne en cours de redimensionnement (-1 : aucune)
    FDragStartW, FDragW: Integer;
    FDragX: Double;
    FOnColumnResized: TWUIDataGridColumnEvent;
    FOnCellClick: TWUIDataGridCellEvent;
    FOnChange: TNotifyEvent;
    FOnTitleClick: TWUIDataGridColumnEvent;
    // colonnes figées (FrozenColumns) : premières colonnes gardées à gauche pendant le
    // défilement horizontal (décalées du défilement), les autres rognées sous elles
    FFrozenColumns: Integer;
    FFrozen: Integer;                    // colonnes figées affichées (grille défilant en largeur)
    FColLeft: TArray<Double>;            // bord gauche de chaque colonne, puis bord droit de la dernière
    FScrollX: Double;                    // défilement horizontal appliqué aux colonnes figées
    FRowChildCol: TArray<Integer>;       // colonne de chaque enfant d'une ligne (-1 : plusieurs)
    FRowChildLeft: TArray<Double>;       // position de chaque enfant dans sa ligne (-1 : inconnue)
    FClipState: TArray<Integer>;         // par colonne : 0 visible, 1 en partie sous les figées, 2 dessous
    FClipDirty: TArray<Boolean>;         // par colonne : rognage à refaire (en partie dessous ou état changé)
    FOnGetCellImage: TWUIDataGridImageEvent;
    // mise en forme conditionnelle (OnGetCellStyle)
    FOnGetCellStyle: TWUIDataGridStyleEvent;
    FStyled: Boolean;                    // XAML affiché avec les fonds de cellule
    FStyleColors: TList<TColor>;         // couleurs TColor utilisées (index rangé par cellule)
    FStyleBrushes: TArray<IInspectable>; // pinceau de chaque couleur, créé à la demande
    FToneStyles: array[Boolean, TWUIGridCellTone] of IInspectable;  // styles du thème (texte, fond)
    // grille vide
    FEmptyText: string;
    FEmptyPanel: IUIElement;
    // pied de grille (totaux)
    FFooter: IUIElement;
    FFooterQueued: Boolean;
    FFooterValues: TArray<Variant>;      // total de chaque colonne affichée
    FOnGetFooterText: TWUIDataGridFooterEvent;
    // filtre par colonne (ColumnFilter) : valeurs retenues par champ, appliquées par
    // l'OnFilterRecord du DataSet (celui de l'application est appelé d'abord)
    FColumnFilter: Boolean;
    FFilters: TObjectDictionary<string, TObject>;   // champ -> TWUIGridFilter
    FHookedDS: TDataSet;                 // DataSet dont OnFilterRecord est celui de la grille
    FPrevFilter: TFilterRecordEvent;     // OnFilterRecord de l'application
    FOwnFiltered: Boolean;               // Filtered mis à True par la grille
    FFilterBase: Integer;                // premier bouton de filtre dans les en-têtes
    FOnFilterChanged: TNotifyEvent;
    // menu de filtre ouvert (Flyout)
    FFlyout: IInspectable;
    FFlyList: IInspectable;              // ListView (sélection multiple : cases natives)
    FFlySearch: IInspectable;            // TextBox de recherche
    FFlyAll: IInspectable;               // case « tout sélectionner »
    FFlyField: string;
    FFlyValues: TArray<string>;          // valeurs (DisplayText) proposées
    FFlyChecked: TArray<Boolean>;
    FFlyItems: TArray<IInspectable>;     // élément de liste de chaque valeur
    FFlyShown: TArray<Integer>;          // valeurs affichées (recherche), dans l'ordre
    // colonnes réglées par l'utilisateur : menu de l'en-tête, déplacement, disposition
    FColumnMenu: Boolean;
    FColumnMove: Boolean;
    FMoveCol: Integer;                   // colonne glissée (en-tête) ; -1 : aucune
    FHeaderDown: Integer;                // en-tête sous le bouton gauche (début possible d'un glisser)
    FHeaderDownX: Double;
    FMoveMark: IUIElement;               // trait d'insertion dans les en-têtes
    FAutoOrder: TStringList;             // colonnes automatiques : ordre choisi (champs)
    FAutoHidden: TStringList;            // colonnes automatiques masquées (champs)
    FDefaultLayout: string;              // disposition d'origine (ResetLayout)
    FPendingSort: string;                // tri d'une disposition (SortOrder), appliqué à l'ouverture
    FOrigOrder: string;                  // ordre du DataSet avant le premier tri par la grille
    FOrigOrderSaved: Boolean;
    FOnColumnMoved: TWUIDataGridColumnEvent;
    FOnLayoutChanged: TNotifyEvent;
    // édition en place (ReadOnly = False)
    FReadOnly: Boolean;
    FEditor: IUIElement;                 // contrôle posé sur la cellule éditée
    FEditKind: TWUIGridEditorKind;
    FEditItems: TArray<string>;          // éléments de la liste (gekList)
    FEditRow: Integer;                   // ligne éditée
    FNewRow: Integer;                    // ligne provisoire de l'ajout en cours (-1 : aucune)
    FAllowInsert, FAllowDelete, FConfirmDelete: Boolean;
    FEditCells: IVector_1__IUIElement;   // enfants de la ligne éditée (le TextBox y est ajouté)
    FEditCell: IUIElement;               // cellule masquée sous le TextBox
    FEditContainer: IInterface;          // conteneur de la ligne (recyclage : saisie validée)
    FEditMark: TBookmark;                // enregistrement édité
    FEditCol: Integer;                   // colonne éditée (index dans FShown)
    FEditOld: string;                    // texte d'origine (inchangé : pas de Post)
    FCommitting: Boolean;
    FErrorShown: Boolean;                // ErrorInfoBar montrée par la grille
    FTapRow, FTapCol: Integer;           // dernière cellule touchée (double-clic : édition)
    FCheckCell: IUIElement;              // case à cocher au focus (Tab depuis une saisie)
    FCheckRow, FCheckCol: Integer;
    FErrorInfoBar: TWUIInfoBar;
    FOnValidateCell: TWUIDataGridValidateEvent;
    // chargement par pages (PageSize > 0)
    FPageSize: Integer;
    FMoreRows: Boolean;                  // enregistrements après la dernière ligne chargée
    FTotal: Integer;                     // RecordCount au dernier chargement / synchro
    FLoadQueued: Boolean;                // page suivante demandée (défilement)
    function LoadRows(AUntil: Integer; AUntilCurrent: Boolean): Integer;
    procedure SetPageSize(const Value: Integer);
    function ToggleCell(ARow, ACol: Integer): Boolean;
    function CellAt(const P: TPointF; out ARow, ACol: Integer): Boolean;
    function CommitValue(const AMark: TBookmark; ACol: Integer; AText: string; out AError: string): Boolean;
    procedure EditorKey(const E: Input_IKeyRoutedEventArgs);
    procedure GridKeyDown(const E: Input_IKeyRoutedEventArgs);
    procedure RemoveEditor;
    procedure ShowCellError(const AMsg: string);
    procedure HideCellError;
    procedure SetErrorInfoBar(const Value: TWUIInfoBar);
    function GetEditText: string;
    procedure SetEditText(const Value: string);
    function EditorText: string;
    function EditorOpen: Boolean;
    function EditorKindOf(AColumn: TWUIDataGridColumn; F: TField; out AItems: TArray<string>): TWUIGridEditorKind;
    function FirstEditable(ADir: Integer): Integer;
    function HasImageCols: Boolean;
    procedure DeferEdit(ARow, ACol: Integer; const AError: string);
    procedure DeferCheck(ARow, ACol: Integer);
    procedure FocusCheck(ARow, ACol: Integer);
    procedure CheckKey(const E: Input_IKeyRoutedEventArgs);
    procedure MoveEdit(ADRow, ADCol: Integer);
    procedure AddPlaceholder;
    procedure RemovePlaceholder;
    function GetDataSource: TDataSource;
    procedure SetDataSource(const Value: TDataSource);
    procedure SetColumns(const Value: TWUIDataGridColumns);
    function GetDataSet: TDataSet;
    function ShownColumns: TArray<TWUIDataGridColumn>;
    procedure BuildAutoColumns;
    function ColumnsXaml(Standalone: Boolean): string;
    function FontXaml: string;
    function ListView: IInspectable;
    function HeaderPanel: IPanel;
    function RowVector: Winapi.CommonTypes.IVector_1__IInspectable;
    function ShownFields(const DS: TDataSet): TArray<TField>;
    procedure FillRow(ARows: TObject; AIndex: Integer; const DS: TDataSet; const Fields: TArray<TField>);
    procedure FillContainer(const Container: IInspectable; AIndex: Integer);
    procedure ContainerChanging(const Args: IContainerContentChangingEventArgs);
    function IndexOfCurrent: Integer;
    function SameRecord(const DS: TDataSet; const A, B: TBookmark): Boolean;
    function SyncChange(const DS: TDataSet; AFrom: TDataSetState): Boolean;
    procedure InsertRowLive(AIndex: Integer; const DS: TDataSet);
    procedure RemoveRowLive(AIndex: Integer);
    procedure RefreshRowLive(AIndex: Integer; const DS: TDataSet);
    procedure StateChanging;
    procedure SelectRowLive(AIndex: Integer; AKeepSel: Boolean = False);
    procedure SelectionChangedLive(const Args: ISelectionChangedEventArgs);
    function ActiveRowOf(const Args: ISelectionChangedEventArgs): Integer;
    procedure SaveSelection;
    procedure SelectRows(const ARows: array of Integer);
    procedure TextTrimmedChanged(const Block: ITextBlock);
    procedure TitleClick(AIndex: Integer);
    function TitleClickProc(AIndex: Integer): TProc;
    procedure UpdateTitles;
    procedure ClearBookmarks;
    procedure ReloadAll;
    function GetRowCount: Integer;
    function GetRowIndex: Integer;
    procedure SetRowIndex(const Value: Integer);
    function RowHeight: Integer;
    procedure SetMultiSelect(const Value: Boolean);
    procedure SetCellFontSize(const Value: Integer);
    procedure SetCellHeight(const Value: Integer);
    procedure SetCellPadding(const Value: Integer);
    procedure SetImageSize(const Value: Integer);
    procedure SetTextLines(const Value: Integer);
    procedure SetGridLines(const Value: Boolean);
    procedure SetFrozenColumns(const Value: Integer);
    procedure ScrollChanged(AOffset: Double);
    procedure ApplyFreeze;
    procedure FreezePanel(const APanel: IPanel);
    procedure FreezeRow(const ARoot: IUIElement; AForce: Boolean);
    procedure EnsureColumnVisible(ACol: Integer);
    procedure SetTextHints(const Value: Boolean);
    procedure SetShowHeader(const Value: Boolean);
    procedure SetSelectable(const Value: Boolean);
    procedure SetDragRows(const Value: Boolean);
    procedure SetAcceptRows(const Value: Boolean);
    procedure RowsDragStarting(const E: IDragItemsStartingEventArgs);
    procedure RowsDragOver(const E: IDragEventArgs);
    procedure RowsDropped(const E: IDragEventArgs);
    function InsertIndexAt(const E: IDragEventArgs; out AY: Double): Integer;
    function RowAtY(Y: Double): Integer;
    procedure CellTapped(const E: Input_ITappedRoutedEventArgs);
    procedure RowsContextRequested(const E: Input_IContextRequestedEventArgs);
    procedure ShowDropMark(AY: Double);
    procedure SetColumnResize(const Value: Boolean);
    procedure AttachGrip(const AGrip: IUIElement; ACol: Integer);
    procedure GripStarted(ACol: Integer);
    procedure GripDelta(ACol: Integer; AChange: Double);
    procedure GripDone(ACol: Integer);
    procedure ApplyColumnWidth(ACol, AWidth: Integer);
    function FitWidth(ACol: Integer): Integer;
    function MeasureText(const AText: string; ABold: Boolean): Double;
    function PackStyle(const AStyle: TWUIGridCellStyle): Cardinal;
    function StyleBrush(AIndex: Integer): IInspectable;
    function ToneStyle(ABack: Boolean; ATone: TWUIGridCellTone): IInspectable;
    procedure ApplyCellStyle(const ACell, ABack: IUIElement; AText: Boolean; AStyle: Cardinal);
    procedure SetOnGetCellStyle(const Value: TWUIDataGridStyleEvent);
    procedure SetEmptyText(const Value: string);
    procedure UpdateEmpty;
    function CellCopyText(ARow, ACol: Integer): string;
    procedure SetColumnFilter(const Value: Boolean);
    procedure GridFilterRecord(DataSet: TDataSet; var Accept: Boolean);
    procedure ApplyFilters;
    procedure Unhook(ARefilter: Boolean);
    procedure UpdateFilterIcons;
    function FilterOf(const AFieldName: string): TObject;
    function DistinctValues(const AFieldName: string): TArray<string>;
    procedure ShowFilterMenu(ACol: Integer);
    function FilterButtonProc(ACol: Integer): TProc;
    procedure CaptureFlySelection;
    procedure FillFlyList(const ASearch: string);
    procedure ApplyFlyFilter(AClear: Boolean);
    function HasFooter: Boolean;
    procedure QueueFooter;
    procedure SetColumnMenu(const Value: Boolean);
    procedure SetColumnMove(const Value: Boolean);
    procedure ShowColumnMenu(ACol: Integer);
    function HeaderMenuProc(ACol: Integer): TProc<Input_IContextRequestedEventArgs>;
    function HeaderDragProc(ACol: Integer): TProc<IDragStartingEventArgs>;
    function HeaderMoveProc(ACol: Integer): TProc<Input_IPointerRoutedEventArgs>;
    procedure ToggleColumn(AIndex: Integer);
    function SourceColumns: TWUIDataGridColumns;
    function MoveSlotAt(X: Double; out AMarkX: Double): Integer;
    procedure HeaderDragOver(const E: IDragEventArgs);
    procedure HeaderDrop(const E: IDragEventArgs);
    procedure ShowMoveMark(AX: Double);
    procedure MoveShown(AFrom, ASlot: Integer);
    procedure LayoutChanged;
    procedure SaveDefaultLayout;
    function GetLayout: string;
    procedure SetLayout(const Value: string);
    function ApplySort(const AKeys: TArray<TWUIGridSortKey>): Boolean;
    function ApplyPendingSort: Boolean;
    function SortKeyIndex(const AFieldName: string): Integer;
    function GetSortField: string;
    function GetSortDesc: Boolean;
    function GetSortOrder: string;
    procedure SetSortOrder(const Value: string);
    procedure SetGroupField(const Value: string);
    function GroupHeadText(F: TField; const AKey: string; ACount: Integer): string;
    procedure ShowGroups(AGrouped: Boolean);
    procedure UpdateGroupViews;
    function GroupEnd(AGroup: Integer): Integer;
    function ViewIndex(ARow: Integer): Integer;
    function RowOfView(AView: Integer): Integer;
    function RowContainer(ARow: Integer): IDependencyObject;
    function GroupOfElement(const AElement: IInspectable): Integer;
    function GetGroupCollapsed(AIndex: Integer): Boolean;
    procedure SetGroupCollapsed(AIndex: Integer; const Value: Boolean);
    function IsRowSelected(AIndex: Integer): Boolean;
    function GetSelCount: Integer;
  protected
    function XamlTag: string; override;
    procedure WriteXamlAttributes(SB: TStringBuilder); override;
    procedure WriteXamlContent(SB: TStringBuilder); override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    // appelés par le lien de données
    procedure DataActiveChanged;
    procedure DataChanged;
    procedure DataScrolled;
    procedure DataLayoutChanged;
    procedure DataRecordChanged;
    procedure ColumnsChanged;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// Focus sur la liste des lignes (ligne sélectionnée) et non sur le conteneur, dont le
    /// premier élément focalisable est un en-tête de colonne
    procedure SetFocus; override;
    /// Recharge toutes les lignes depuis le DataSet
    procedure Reload;
    /// Trie le DataSet sur ce seul champ (propriété Sort d'un DataSet ADO,
    /// IndexFieldNames d'un DataSet FireDAC) ; '' : ordre d'origine du DataSet
    procedure SortBy(const AFieldName: string; ADescending: Boolean);
    /// Ajoute ce champ au tri (dernière clé), ou change son sens s'il y est déjà
    procedure AddSortKey(const AFieldName: string; ADescending: Boolean);
    /// Retire ce champ du tri
    procedure RemoveSortKey(const AFieldName: string);
    /// Clés de tri, dans l'ordre (sans le champ de regroupement)
    property SortKeys: TArray<TWUIGridSortKey> read FSortKeys;
    /// Tri en texte, comme IndexFieldNames : 'Champ1;Champ2:D' (:D : décroissant) ;
    /// affecté avant l'ouverture du DataSet : appliqué à son ouverture
    property SortOrder: string read GetSortOrder write SetSortOrder;
    /// Regroupe les lignes sur ce champ ('' : plus de groupes) ; ADescending : ordre
    /// des groupes
    procedure GroupBy(const AFieldName: string; ADescending: Boolean = False);
    /// Groupes dans l'ordre décroissant
    property GroupDescending: Boolean read FGroupDesc;
    /// Nombre de groupes affichés (0 : liste non groupée)
    property GroupCount: Integer read FGroupCount;
    /// Groupe de la ligne ARow (-1 : liste non groupée)
    function GroupOfRow(ARow: Integer): Integer;
    /// Groupe replié (lignes masquées, en-tête gardé) ; aussi par un clic sur son
    /// en-tête. Gardé d'un rechargement à l'autre (par valeur du groupe)
    property GroupCollapsed[AIndex: Integer]: Boolean read GetGroupCollapsed write SetGroupCollapsed;
    procedure CollapseAllGroups;
    procedure ExpandAllGroups;
    /// Colonne modifiable : texte (ckText), champ modifiable, ni calculé ni de référence
    function CanEditColumn(AColumn: TWUIDataGridColumn): Boolean;
    /// Ouvre la saisie de la cellule (ligne ARow, colonne AColumn) ; False si la grille
    /// est en lecture seule, la colonne non modifiable ou la ligne non affichée
    function EditCell(ARow: Integer; AColumn: TWUIDataGridColumn): Boolean;
    /// Ferme la saisie en cours : ACommit, écrit et enregistre (False si refusé : la
    /// saisie reste ouverte, erreur affichée) ; sinon abandonne
    function EndEdit(ACommit: Boolean = True): Boolean;
    /// Saisie d'une cellule en cours
    function Editing: Boolean;
    /// Ajoute une ligne (DataSet.Append) et ouvre sa première cellule modifiable ;
    /// enregistrée en la quittant (PostNewRow), annulée par Échap (CancelNewRow)
    function AppendRow: Boolean;
    /// Enregistre la ligne en cours d'ajout ; False si refusée (erreur affichée)
    function PostNewRow: Boolean;
    /// Abandonne la ligne en cours d'ajout
    procedure CancelNewRow;
    /// Ajout d'une ligne en cours
    function Inserting: Boolean;
    /// Supprime l'enregistrement de la ligne ARow (confirmation : ConfirmDelete)
    function DeleteRow(ARow: Integer): Boolean;
    /// Texte de la saisie en cours ('' sans saisie)
    property EditText: string read GetEditText write SetEditText;
    /// Largeur de la colonne ajustée à son titre et à son contenu (lignes chargées),
    /// comme le double-clic sur la poignée de son en-tête
    procedure AutoFitColumn(AColumn: TWUIDataGridColumn);
    /// Toutes les colonnes à largeur fixe ajustées à leur contenu
    procedure AutoFitColumns;
    /// Déplace la colonne affichée en position AFrom à la position ATo (ordre affiché)
    procedure MoveColumn(AFrom, ATo: Integer);
    /// Disposition des colonnes (ordre, largeurs, colonnes masquées) et tri, en texte
    /// (JSON) : à enregistrer (base, registre…) et à réaffecter au prochain lancement
    property Layout: string read GetLayout write SetLayout;
    /// Disposition enregistrée dans un fichier INI (section ASection, clé AIdent)
    procedure SaveLayout(AIni: TCustomIniFile; const ASection: string; const AIdent: string = 'Layout');
    /// Disposition relue d'un fichier INI ; rien si elle n'y est pas
    procedure LoadLayout(AIni: TCustomIniFile; const ASection: string; const AIdent: string = 'Layout');
    /// Disposition d'origine (colonnes et tri d'avant les réglages de l'utilisateur)
    procedure ResetLayout;
    /// Texte tabulé de lignes (titres en première ligne), à coller dans un tableur ;
    /// ARows vide : lignes sélectionnées (ligne courante sans MultiSelect)
    function RowsAsText(const ARows: TArray<Integer> = nil; AHeaders: Boolean = True): string;
    /// Copie les lignes sélectionnées dans le presse-papiers (Ctrl+C)
    procedure CopyToClipboard;
    /// Filtre de colonne : seules les lignes dont le texte affiché du champ est dans
    /// AValues restent ('' : valeur vide) ; aucune valeur : plus aucune ligne
    procedure SetFilter(AColumn: TWUIDataGridColumn; const AValues: array of string);
    /// Retire le filtre de la colonne
    procedure ClearFilter(AColumn: TWUIDataGridColumn);
    /// Retire tous les filtres de colonne
    procedure ClearFilters;
    /// La colonne a un filtre
    function Filtered(AColumn: TWUIDataGridColumn): Boolean;
    /// Valeurs retenues par le filtre de la colonne (vide : pas de filtre)
    function FilterValues(AColumn: TWUIDataGridColumn): TArray<string>;
    /// Recalcule les totaux du pied de grille (fait seul après chaque changement)
    procedure RefreshFooter;
    /// Total de la colonne (Aggregate) au dernier calcul ; Null : aucun
    function FooterValue(AColumn: TWUIDataGridColumn): Variant;
    /// Chargement par pages : lit la page suivante (rien si tout est chargé)
    procedure LoadMore;
    /// Chargement par pages : lit tous les enregistrements restants
    procedure LoadAll;
    /// Chargement par pages : des enregistrements restent à lire
    property HasMoreRows: Boolean read FMoreRows;
    property DataSet: TDataSet read GetDataSet;
    /// Nombre de lignes affichées
    property RowCount: Integer read GetRowCount;
    /// Ligne sélectionnée (-1 : aucune) ; MultiSelect : ligne active, celle du curseur
    /// du DataSet. L'affecter place le curseur du DataSet
    property RowIndex: Integer read GetRowIndex write SetRowIndex;
    /// Première clé de tri ('' : pas de tri)
    property SortField: string read GetSortField;
    property SortDescending: Boolean read GetSortDesc;
    /// Lignes sélectionnées (MultiSelect), par ordre d'affichage ; avec un DataSet
    /// non trié ni filtré, la ligne I est l'enregistrement RecNo = I + 1. Le curseur du
    /// DataSet reste sur la ligne active (RowIndex).
    function SelectedRows: TArray<Integer>;
    /// Sélectionne toutes les lignes (MultiSelect)
    procedure SelectAll;
    /// Nombre de lignes sélectionnées
    property SelCount: Integer read GetSelCount;
    /// Lignes du glisser en cours (DragRows), par ordre d'affichage : à lire dans
    /// OnRowsDrop de la grille de dépôt
    property DraggedRows: TArray<Integer> read FDraggedRows;
    /// Position d'insertion du dépôt (OnRowsDrop) : avant la ligne DropRow (la
    /// souris sur la moitié haute d'une ligne : avant elle ; sur la moitié basse :
    /// après) ; RowCount : après la dernière ligne (ou grille vide)
    property DropRow: Integer read FDropRow;
  published
    /// Colonnes affichées ; vide : tous les champs visibles du DataSet
    property Columns: TWUIDataGridColumns read FColumns write SetColumns;
    /// Sélection de plusieurs lignes (Ctrl / Maj + clic), comme TListView.MultiSelect
    property MultiSelect: Boolean read FMultiSelect write SetMultiSelect default False;
    /// Taille de police des en-têtes et des cellules ; 0 : taille du thème
    property CellFontSize: Integer read FCellFontSize write SetCellFontSize default 0;
    /// Hauteur minimale des lignes ; 0 : 36 (28 en mode compact)
    property CellHeight: Integer read FCellHeight write SetCellHeight default 0;
    /// Marge gauche et droite du contenu des cellules
    property CellPadding: Integer read FCellPadding write SetCellPadding default 8;
    /// Côté des images des colonnes ckImage
    property ImageSize: Integer read FImageSize write SetImageSize default 20;
    /// Nombre maximal de lignes de texte par cellule (retour à la ligne automatique et
    /// sauts de ligne du texte) ; 1 : une ligne, tronquée par « … »
    property TextLines: Integer read FTextLines write SetTextLines default 1;
    /// Traits fins entre les colonnes et sous chaque ligne (TListView.GridLines)
    property GridLines: Boolean read FGridLines write SetGridLines default False;
    /// Infobulle des cellules de texte tronqué (« … ») : leur texte complet
    property TextHints: Boolean read FTextHints write SetTextHints default False;
    /// False : pas de ligne de titres (légende, liste simple)
    property ShowHeader: Boolean read FShowHeader write SetShowHeader default True;
    /// False : aucune ligne sélectionnée ni sélectionnable (légende, liste affichée)
    property Selectable: Boolean read FSelectable write SetSelectable default True;
    /// Lignes glissables à la souris vers une grille AcceptRows de l'application
    /// (lignes sélectionnées, ou celle sous la souris si elle ne l'est pas)
    property DragRows: Boolean read FDragRows write SetDragRows default False;
    /// Dépôt des lignes glissées d'une grille DragRows (OnRowsDrop)
    property AcceptRows: Boolean read FAcceptRows write SetAcceptRows default False;
    /// Texte affiché sous la souris au-dessus de la grille pendant le glisser
    property DropCaption: string read FDropCaption write FDropCaption;
    property OnRowsDrag: TWUIDataGridDragEvent read FOnRowsDrag write FOnRowsDrag;
    property OnRowsDrop: TWUIDataGridDropEvent read FOnRowsDrop write FOnRowsDrop;
    property OnDropCaption: TWUIDataGridDropCaptionEvent read FOnDropCaption write FOnDropCaption;
    /// Largeur des colonnes (sauf celles à 0) modifiable en glissant le bord droit de
    /// leur en-tête ; OnColumnResized permet de mémoriser la nouvelle largeur
    property ColumnResize: Boolean read FColumnResize write SetColumnResize default False;
    /// Largeur d'une colonne modifiée à la souris (Column.Width : nouvelle largeur)
    property OnColumnResized: TWUIDataGridColumnEvent read FOnColumnResized write FOnColumnResized;
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    /// Clic sur un en-tête : tri du DataSet (sauf si OnTitleClick est affecté) ;
    /// Maj+clic : colonne ajoutée au tri, Ctrl+clic : colonne retirée du tri
    property TitleSort: Boolean read FTitleSort write FTitleSort default True;
    /// Champ de regroupement : lignes en groupes natifs (en-tête par valeur, nombre de
    /// lignes et totaux des colonnes Aggregate) ; '' : pas de groupes
    property GroupField: string read FGroupField write SetGroupField;
    /// Texte de l'en-tête d'un groupe
    property OnGetGroupText: TWUIDataGridGroupEvent read FOnGetGroupText write FOnGetGroupText;
    /// Ligne sélectionnée par l'utilisateur
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
    property OnDblClick;
    /// Clic sur un en-tête de colonne (remplace le tri automatique)
    property OnTitleClick: TWUIDataGridColumnEvent read FOnTitleClick write FOnTitleClick;
    /// Clic sur une cellule (ligne, colonne), après la sélection de la ligne
    property OnCellClick: TWUIDataGridCellEvent read FOnCellClick write FOnCellClick;
    /// Image des cellules des colonnes ckImage
    property OnGetCellImage: TWUIDataGridImageEvent read FOnGetCellImage write FOnGetCellImage;
    /// Mise en forme conditionnelle : ton ou couleur du texte et du fond, gras,
    /// italique, par cellule (comme OnDrawColumnCell d'un TDBGrid, sans dessin)
    property OnGetCellStyle: TWUIDataGridStyleEvent read FOnGetCellStyle write SetOnGetCellStyle;
    /// Message affiché quand la grille n'a aucune ligne ; vide : texte par défaut
    /// (« Aucune donnée », selon la langue)
    property EmptyText: string read FEmptyText write SetEmptyText;
    /// Bouton de filtre dans chaque en-tête : liste des valeurs à cocher, recherche,
    /// comme un tableur. Passe par le DataSet : son OnFilterRecord (celui de
    /// l'application reste appelé d'abord) et Filtered, mis à True tant qu'un filtre
    /// de colonne est actif (Filtered := False par l'application les suspend)
    property ColumnFilter: Boolean read FColumnFilter write SetColumnFilter default False;
    /// Nombre de premières colonnes affichées figées à gauche : elles restent visibles
    /// pendant le défilement horizontal (grille dont toutes les colonnes ont une
    /// largeur fixe, seule à défiler en largeur). Réglable aussi par le menu des
    /// colonnes (ColumnMenu), gardé dans Layout
    property FrozenColumns: Integer read FFrozenColumns write SetFrozenColumns default 0;
    /// Filtre de colonne changé par l'utilisateur ou par code
    property OnFilterChanged: TNotifyEvent read FOnFilterChanged write FOnFilterChanged;
    /// Texte du pied d'une colonne (totaux : Column.Aggregate, Column.FooterText)
    property OnGetFooterText: TWUIDataGridFooterEvent read FOnGetFooterText write FOnGetFooterText;
    /// Clic droit sur un en-tête : menu natif (colonnes affichées ou masquées, largeur
    /// ajustée, déplacement, disposition d'origine)
    property ColumnMenu: Boolean read FColumnMenu write SetColumnMenu default False;
    /// Colonnes déplaçables en glissant leur en-tête
    property ColumnMove: Boolean read FColumnMove write SetColumnMove default False;
    /// Colonne déplacée par l'utilisateur (Column.Index : nouvelle position)
    property OnColumnMoved: TWUIDataGridColumnEvent read FOnColumnMoved write FOnColumnMoved;
    /// Disposition changée par l'utilisateur (largeur, ordre, colonne masquée, tri) :
    /// moment d'enregistrer Layout
    property OnLayoutChanged: TNotifyEvent read FOnLayoutChanged write FOnLayoutChanged;
    /// False : édition en place (double-clic sur une cellule ou F2, Entrée valide,
    /// Échap abandonne)
    property ReadOnly: Boolean read FReadOnly write FReadOnly default True;
    /// Barre d'information de la page : résumé de l'erreur de saisie d'une cellule
    property ErrorInfoBar: TWUIInfoBar read FErrorInfoBar write SetErrorInfoBar;
    /// Validation d'une cellule éditée (avant l'écriture dans le champ)
    property OnValidateCell: TWUIDataGridValidateEvent read FOnValidateCell write FOnValidateCell;
    /// 0 : tout le DataSet est lu au chargement ; > 0 : lecture par pages de PageSize
    /// lignes, la suite au défilement (gros volumes, jeux lus à la demande)
    property PageSize: Integer read FPageSize write SetPageSize default 0;
    /// Grille modifiable : Inser (ou Bas après la dernière ligne) ajoute une ligne
    property AllowInsert: Boolean read FAllowInsert write FAllowInsert default False;
    /// Grille modifiable : Ctrl+Suppr supprime la ligne
    property AllowDelete: Boolean read FAllowDelete write FAllowDelete default False;
    /// Suppression confirmée par un dialogue
    property ConfirmDelete: Boolean read FConfirmDelete write FConfirmDelete default True;
  end;

implementation

uses
  System.Math,
  System.Diagnostics,
  System.Generics.Defaults,
  System.Rtti,
  System.TypInfo,
  System.Win.WinRT,
  System.Win.ComObj,
  Winapi.Microsoft.UI.Xaml.Media,
  Winapi.Foundation,
  Winapi.Foundation.Collections,
  System.UITypes,
  System.Variants,
  System.JSON,
  Winapi.UI.Text,
  Vcl.Clipbrd,
  WinUI.Interop,
  WinUI.Dialogs,
  WinUI.Lists,
  WinUI.Xaml.Lang;

const
  SortUp = ' '#$25B4;    // ▴
  SortDown = ' '#$25BE;  // ▾

  // textes visibles (EN/FR/DE/JA)
  SRequired: TXamlText = (
    EN: '%s is required';
    FR: '%s est obligatoire';
    DE: '%s ist erforderlich';
    JA: '%s は必須です');
  SDeleteConfirm: TXamlText = (
    EN: 'Delete this row?';
    FR: 'Supprimer cette ligne ?';
    DE: 'Diese Zeile löschen?';
    JA: 'この行を削除しますか?');
  SCellError: TXamlText = (
    EN: 'Entry refused';
    FR: 'Saisie refusée';
    DE: 'Eingabe abgelehnt';
    JA: '入力が拒否されました');
  SGripHint: TXamlText = (
    EN: 'Drag to change the width';
    FR: 'Glisser pour changer la largeur';
    DE: 'Ziehen, um die Breite zu ändern';
    JA: 'ドラッグして幅を変更');
  SFitColumn: TXamlText = (
    EN: 'Size column to fit';
    FR: 'Ajuster la largeur';
    DE: 'Spaltenbreite anpassen';
    JA: '列の幅を自動調整');
  SFitAll: TXamlText = (
    EN: 'Size all columns to fit';
    FR: 'Ajuster toutes les colonnes';
    DE: 'Alle Spalten anpassen';
    JA: 'すべての列の幅を自動調整');
  SMoveLeft: TXamlText = (
    EN: 'Move left';
    FR: 'Déplacer à gauche';
    DE: 'Nach links verschieben';
    JA: '左へ移動');
  SMoveRight: TXamlText = (
    EN: 'Move right';
    FR: 'Déplacer à droite';
    DE: 'Nach rechts verschieben';
    JA: '右へ移動');
  SColumns: TXamlText = (
    EN: 'Columns';
    FR: 'Colonnes';
    DE: 'Spalten';
    JA: '列');
  SResetLayout: TXamlText = (
    EN: 'Reset layout';
    FR: 'Disposition d''origine';
    DE: 'Layout zurücksetzen';
    JA: 'レイアウトを元に戻す');
  SFilter: TXamlText = (
    EN: 'Filter';
    FR: 'Filtrer';
    DE: 'Filtern';
    JA: 'フィルター');
  SSearch: TXamlText = (
    EN: 'Search';
    FR: 'Rechercher';
    DE: 'Suchen';
    JA: '検索');
  SSelectAll: TXamlText = (
    EN: '(Select all)';
    FR: '(Tout sélectionner)';
    DE: '(Alle auswählen)';
    JA: '(すべて選択)');
  SBlanks: TXamlText = (
    EN: '(Blanks)';
    FR: '(Vides)';
    DE: '(Leer)';
    JA: '(空白)');
  SClearFilter: TXamlText = (
    EN: 'Clear filter';
    FR: 'Effacer le filtre';
    DE: 'Filter löschen';
    JA: 'フィルターをクリア');
  SClearFilters: TXamlText = (
    EN: 'Clear all filters';
    FR: 'Effacer tous les filtres';
    DE: 'Alle Filter löschen';
    JA: 'すべてのフィルターをクリア');
  SListCapped: TXamlText = (
    EN: 'First %d values only';
    FR: 'Seulement les %d premières valeurs';
    DE: 'Nur die ersten %d Werte';
    JA: '最初の %d 個の値のみ');
  SAggName: array[TWUIGridAggregate] of TXamlText = (
    (EN: ''; FR: ''; DE: ''; JA: ''),
    (EN: 'Sum'; FR: 'Somme'; DE: 'Summe'; JA: '合計'),
    (EN: 'Average'; FR: 'Moyenne'; DE: 'Mittelwert'; JA: '平均'),
    (EN: 'Count'; FR: 'Nombre'; DE: 'Anzahl'; JA: '個数'),
    (EN: 'Minimum'; FR: 'Minimum'; DE: 'Minimum'; JA: '最小'),
    (EN: 'Maximum'; FR: 'Maximum'; DE: 'Maximum'; JA: '最大'));
  SSortAsc: TXamlText = (
    EN: 'Sort ascending';
    FR: 'Tri croissant';
    DE: 'Aufsteigend sortieren';
    JA: '昇順で並べ替え');
  SSortDesc: TXamlText = (
    EN: 'Sort descending';
    FR: 'Tri décroissant';
    DE: 'Absteigend sortieren';
    JA: '降順で並べ替え');
  SClearSort: TXamlText = (
    EN: 'Clear sort';
    FR: 'Retirer le tri';
    DE: 'Sortierung entfernen';
    JA: '並べ替えを解除');
  SGroupBy: TXamlText = (
    EN: 'Group by this column';
    FR: 'Grouper par cette colonne';
    DE: 'Nach dieser Spalte gruppieren';
    JA: 'この列でグループ化');
  SUngroup: TXamlText = (
    EN: 'Ungroup';
    FR: 'Ne plus grouper';
    DE: 'Gruppierung aufheben';
    JA: 'グループ化を解除');
  SCollapseAll: TXamlText = (
    EN: 'Collapse all groups';
    FR: 'Replier tous les groupes';
    DE: 'Alle Gruppen zuklappen';
    JA: 'すべてのグループを折りたたむ');
  SExpandAll: TXamlText = (
    EN: 'Expand all groups';
    FR: 'Déplier tous les groupes';
    DE: 'Alle Gruppen aufklappen';
    JA: 'すべてのグループを展開');
  SFreezeTo: TXamlText = (
    EN: 'Freeze up to this column';
    FR: 'Figer jusqu''à cette colonne';
    DE: 'Bis zu dieser Spalte fixieren';
    JA: 'この列まで固定');
  SUnfreeze: TXamlText = (
    EN: 'Unfreeze columns';
    FR: 'Libérer les colonnes';
    DE: 'Fixierung aufheben';
    JA: '列の固定を解除');
  // titre et valeur (en-tête de groupe, total d'une colonne)
  SGroupHead: TXamlText = (
    EN: '%s: %s';
    FR: '%s : %s';
    DE: '%s: %s';
    JA: '%s: %s');
  SNoData: TXamlText = (
    EN: 'No data';
    FR: 'Aucune donnée';
    DE: 'Keine Daten';
    JA: 'データがありません');
  SDesignEmpty: TXamlText = (
    EN: 'TWUIDataGrid: DataSource / Columns';
    FR: 'TWUIDataGrid : DataSource / Columns';
    DE: 'TWUIDataGrid: DataSource / Columns';
    JA: 'TWUIDataGrid: DataSource / Columns');

function BoolXaml(AValue: Boolean): string;
begin
  if AValue then
    Result := 'True'
  else
    Result := 'False';
end;

const
  // Mise en forme conditionnelle : pinceaux du thème par ton (texte, fond)
  ToneTextBrush: array[TWUIGridCellTone] of string = ('',
    'AccentTextFillColorPrimaryBrush', 'SystemFillColorSuccessBrush', 'SystemFillColorCautionBrush',
    'SystemFillColorCriticalBrush', 'TextFillColorSecondaryBrush');
  ToneBackBrush: array[TWUIGridCellTone] of string = ('',
    'SystemFillColorAttentionBackgroundBrush', 'SystemFillColorSuccessBackgroundBrush',
    'SystemFillColorCautionBackgroundBrush', 'SystemFillColorCriticalBackgroundBrush',
    'SubtleFillColorSecondaryBrush');

  // Poignée de largeur : trait de 1 px au repos ; à l'accent (3 px) au survol et
  // pendant le glissé, par les états visuels natifs du Thumb
  GripTemplateXaml =
    '<Thumb.Template><ControlTemplate TargetType="Thumb"' +
    ' xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml">' +
    '<Grid Background="Transparent">' +
    '<VisualStateManager.VisualStateGroups><VisualStateGroup x:Name="CommonStates">' +
    '<VisualState x:Name="Normal"/>' +
    '<VisualState x:Name="PointerOver"><VisualState.Setters>' +
    '<Setter Target="Line.Fill" Value="{ThemeResource AccentFillColorDefaultBrush}"/>' +
    '<Setter Target="Line.Width" Value="3"/></VisualState.Setters></VisualState>' +
    '<VisualState x:Name="Pressed"><VisualState.Setters>' +
    '<Setter Target="Line.Fill" Value="{ThemeResource AccentFillColorTertiaryBrush}"/>' +
    '<Setter Target="Line.Width" Value="3"/></VisualState.Setters></VisualState>' +
    '<VisualState x:Name="Disabled"/>' +
    '</VisualStateGroup></VisualStateManager.VisualStateGroups>' +
    '<Rectangle x:Name="Line" Width="1" RadiusX="1" RadiusY="1" HorizontalAlignment="Center"' +
    ' Fill="{ThemeResource ControlStrokeColorDefaultBrush}"/>' +
    '</Grid></ControlTemplate></Thumb.Template>';

type
  /// Glissé d'une poignée de largeur (Thumb) : DragStarted, DragDelta (décalage
  /// horizontal), DragCompleted. Les closures ne capturent pas le Thumb
  TWUIGridThumbStartedHandler = class(TWUIProcHandler, Primitives_DragStartedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Primitives_IDragStartedEventArgs); safecall;
  end;

  TWUIGridThumbDeltaHandler = class(TWUIProcHandler<Double>, Primitives_DragDeltaEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Primitives_IDragDeltaEventArgs); safecall;
  end;

  TWUIGridThumbCompletedHandler = class(TWUIProcHandler, Primitives_DragCompletedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Primitives_IDragCompletedEventArgs); safecall;
  end;

  /// SelectionChanged avec ses arguments (AddedItems : ligne active en MultiSelect)
  TWUIGridSelectionHandler = class(TWUIProcHandler<ISelectionChangedEventArgs>, SelectionChangedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: ISelectionChangedEventArgs); safecall;
  end;

  /// Défilement de la grille (ScrollViewer) : colonnes figées suivies à chaque image
  TWUIGridViewChangingHandler = class(TWUIProcHandler<IScrollViewerViewChangingEventArgs>,
    EventHandler_1__IScrollViewerViewChangingEventArgs)
  public
    procedure Invoke(sender: IInspectable; args: IScrollViewerViewChangingEventArgs); safecall;
  end;

  TWUIGridViewChangedHandler = class(TWUIProcHandler, EventHandler_1__IScrollViewerViewChangedEventArgs)
  public
    procedure Invoke(sender: IInspectable; args: IScrollViewerViewChangedEventArgs); safecall;
  end;

  /// IsTextTrimmedChanged d'une cellule de texte (TextHints) ; l'élément vient du sender
  TWUIGridTrimHandler = class(TWUIProcHandler<ITextBlock>,
    TypedEventHandler_2__ITextBlock__IIsTextTrimmedChangedEventArgs)
  public
    procedure Invoke(sender: ITextBlock; args: IIsTextTrimmedChangedEventArgs); safecall;
  end;

  TWUIGridDragStartHandler = class(TWUIProcHandler<IDragItemsStartingEventArgs>, DragItemsStartingEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: IDragItemsStartingEventArgs); safecall;
  end;

  TWUIGridDragHandler = class(TWUIProcHandler<IDragEventArgs>, DragEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: IDragEventArgs); safecall;
  end;

  TWUIGridContextHandler = class(TWUIProcHandler<Input_IContextRequestedEventArgs>,
    TypedEventHandler_2__IUIElement__Input_IContextRequestedEventArgs)
  public
    procedure Invoke(sender: IUIElement; args: Input_IContextRequestedEventArgs); safecall;
  end;

  /// Pointeur sur un en-tête (ColumnMove : le glisser commence après quelques pixels)
  TWUIGridHeaderPointerHandler = class(TWUIProcHandler<Input_IPointerRoutedEventArgs>, Input_PointerEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Input_IPointerRoutedEventArgs); safecall;
  end;

  /// Début du glisser d'un en-tête (ColumnMove)
  TWUIGridHeaderDragHandler = class(TWUIProcHandler<IDragStartingEventArgs>,
    TypedEventHandler_2__IUIElement__IDragStartingEventArgs)
  public
    procedure Invoke(sender: IUIElement; args: IDragStartingEventArgs); safecall;
  end;

  /// Fin du glisser d'un en-tête (déposé ou abandonné)
  TWUIGridHeaderDropDoneHandler = class(TWUIProcHandler,
    TypedEventHandler_2__IUIElement__IDropCompletedEventArgs)
  public
    procedure Invoke(sender: IUIElement; args: IDropCompletedEventArgs); safecall;
  end;

  TWUIGridTappedHandler = class(TWUIProcHandler<Input_ITappedRoutedEventArgs>, Input_TappedEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: Input_ITappedRoutedEventArgs); safecall;
  end;

  TWUIGridDragDoneHandler = class(TWUIProcHandler,
    TypedEventHandler_2__IListViewBase__IDragItemsCompletedEventArgs)
  public
    procedure Invoke(sender: IListViewBase; args: IDragItemsCompletedEventArgs); safecall;
  end;

  TWUIGridContainerHandler = class(TWUIProcHandler<IContainerContentChangingEventArgs>,
    TypedEventHandler_2__IListViewBase__IContainerContentChangingEventArgs)
  public
    procedure Invoke(sender: IListViewBase; args: IContainerContentChangingEventArgs); safecall;
  end;

  /// Ligne de la grille vue par WinUI : un objet léger (identité stable pour la
  /// sélection, ToString pour l'accessibilité)
  IWUIGridRow = interface
    ['{4C3B7E21-8D5A-4F6B-9E2C-1A7D3F5B8C60}']
    function RowIndex: Integer;
  end;

  /// Lignes affichées (ItemsSource) : textes et images rangés à plat, ligne par
  /// ligne ; objets de ligne créés à la première demande de WinUI. Lecture seule
  /// pour WinUI. Une seule collection par ListView : un rechargement y transfère
  /// les tableaux d'une collection remplie à part (TakeFrom) et signale Reset ;
  /// la ListView garde ses conteneurs (recyclés) au lieu d'en refaire.
  TWUIGridRows = class(TInspectableObject, Winapi.CommonTypes.IVector_1__IInspectable,
    Winapi.CommonTypes.IVectorView_1__IInspectable, IIterable_1__IInspectable,
    IObservableVector_1__IInspectable, IWUIAgileObject)
  private
    FCount: Integer;
    FCols: Integer;
    FTexts: TArray<string>;           // [ligne * FCols + colonne]
    FStyles: TArray<Cardinal>;        // idem : mise en forme rangée (OnGetCellStyle), 0 : aucune
    FImages: TArray<IInspectable>;    // idem, colonnes ckImage seulement (sinon vide)
    FHints: TArray<string>;
    FItems: TArray<IInspectable>;     // objets de ligne, créés à la demande
    FHandlers: TArray<VectorChangedEventHandler_1__IInspectable>;
    FTokens: TArray<Int64>;
    FNextToken: Int64;
    procedure Grow(ARow: Integer; AImages: Boolean);
    procedure DetachItems;
    procedure TakeFrom(Source: TWUIGridRows);
    procedure Renumber(AFrom: Integer);
    procedure InsertRow(AIndex: Integer; AImages: Boolean);
    procedure RemoveRow(AIndex: Integer);
    procedure Notify(AChange: CollectionChange; AIndex: Integer);
  public
    constructor Create(ACols: Integer);
    destructor Destroy; override;
    { IObservableVector }
    function add_VectorChanged(vhnd: VectorChangedEventHandler_1__IInspectable): EventRegistrationToken; safecall;
    procedure remove_VectorChanged(token: EventRegistrationToken); safecall;
    { IVector / IVectorView }
    function GetAt(index: Cardinal): IInspectable; safecall;
    function get_Size: Cardinal; safecall;
    function GetView: Winapi.CommonTypes.IVectorView_1__IInspectable; safecall;
    function IndexOf(value: IInspectable; out index: Cardinal): Boolean; safecall;
    procedure SetAt(index: Cardinal; value: IInspectable); safecall;
    procedure InsertAt(index: Cardinal; value: IInspectable); safecall;
    procedure RemoveAt(index: Cardinal); safecall;
    procedure Append(value: IInspectable); safecall;
    procedure RemoveAtEnd; safecall;
    procedure Clear; safecall;
    function GetMany(startIndex: Cardinal; itemsSize: Cardinal; items: PIInspectable): Cardinal; safecall;
    procedure ReplaceAll(itemsSize: Cardinal; items: PIInspectable); safecall;
    { IIterable }
    function First: IIterator_1__IInspectable; safecall;
  end;

  TWUIGridRow = class(TInspectableObject, IWUIGridRow, IStringable, IWUIAgileObject)
  private
    FIndex: Integer;
    // référence faible (remise à nil par la collection détruite) : un objet de ligne
    // gardé par WinUI ne retient pas les tableaux d'un chargement passé
    FRows: TWUIGridRows;
  public
    function RowIndex: Integer;
    function IStringable.ToString = RowText;
    function RowText: HSTRING; safecall;
  end;

  TWUIGridResetArgs = class(TInspectableObject, IVectorChangedEventArgs)
  public
    function get_CollectionChange: CollectionChange; safecall;
    function get_Index: Cardinal; safecall;
  end;

  /// Ligne insérée ou retirée (mises à jour ciblées)
  TWUIGridChangeArgs = class(TInspectableObject, IVectorChangedEventArgs)
  private
    FChange: CollectionChange;
    FIndex: Cardinal;
  public
    function get_CollectionChange: CollectionChange; safecall;
    function get_Index: Cardinal; safecall;
  end;

  /// Lignes d'un groupe (liste groupée) : plage de la collection des lignes, vide si le
  /// groupe est replié. Observable : replier ou déplier le signale (Reset) à la vue
  /// groupée, qui garde ses autres groupes et sa position de défilement
  TWUIGridGroupItems = class(TInspectableObject, Winapi.CommonTypes.IVector_1__IInspectable,
    Winapi.CommonTypes.IVectorView_1__IInspectable, IIterable_1__IInspectable,
    IObservableVector_1__IInspectable, IWUIAgileObject)
  private
    FRows: TWUIGridRows;
    FKeep: IInterface;
    FStart, FCount: Integer;
    FFolded: Boolean;
    FHandlers: TArray<VectorChangedEventHandler_1__IInspectable>;
    FTokens: TArray<Int64>;
    FNextToken: Int64;
    procedure SetFolded(AValue: Boolean);
  public
    function add_VectorChanged(vhnd: VectorChangedEventHandler_1__IInspectable): EventRegistrationToken; safecall;
    procedure remove_VectorChanged(token: EventRegistrationToken); safecall;
    function GetAt(index: Cardinal): IInspectable; safecall;
    function get_Size: Cardinal; safecall;
    function GetView: Winapi.CommonTypes.IVectorView_1__IInspectable; safecall;
    function IndexOf(value: IInspectable; out index: Cardinal): Boolean; safecall;
    procedure SetAt(index: Cardinal; value: IInspectable); safecall;
    procedure InsertAt(index: Cardinal; value: IInspectable); safecall;
    procedure RemoveAt(index: Cardinal); safecall;
    procedure Append(value: IInspectable); safecall;
    procedure RemoveAtEnd; safecall;
    procedure Clear; safecall;
    function GetMany(startIndex: Cardinal; itemsSize: Cardinal; items: PIInspectable): Cardinal; safecall;
    procedure ReplaceAll(itemsSize: Cardinal; items: PIInspectable); safecall;
    function First: IIterator_1__IInspectable; safecall;
  end;

  /// Parcours d'une collection de lignes (IVectorView)
  TWUIGridViewIterator = class(TInspectableObject, IIterator_1__IInspectable, IWUIAgileObject)
  private
    FView: Winapi.CommonTypes.IVectorView_1__IInspectable;
    FIndex: Cardinal;
  public
    function get_Current: IInspectable; safecall;
    function get_HasCurrent: Boolean; safecall;
    function MoveNext: Boolean; safecall;
    function GetMany(itemsSize: Cardinal; items: PIInspectable): Cardinal; safecall;
  end;

  /// Totaux de colonnes (Aggregate) accumulés ligne à ligne : pied de grille, groupes
  TWUIGridAcc = record
    Sum, Mn, Mx: TArray<Double>;
    Cnt: TArray<Integer>;
    procedure Reset(ACount: Integer);
    procedure Add(const ACols: TArray<TWUIDataGridColumn>; const AFields: TArray<TField>);
    function Value(I: Integer; AKind: TWUIGridAggregate): Variant;
  end;

  TWUIGridRowsIterator = class(TInspectableObject, IIterator_1__IInspectable, IWUIAgileObject)
  private
    FRows: TWUIGridRows;
    FKeep: IInterface;
    FIndex: Integer;
  public
    function get_Current: IInspectable; safecall;
    function get_HasCurrent: Boolean; safecall;
    function MoveNext: Boolean; safecall;
    function GetMany(itemsSize: Cardinal; items: PIInspectable): Cardinal; safecall;
  end;

function AggregateText(F: TField; AKind: TWUIGridAggregate; const AValue: Variant): string; forward;

procedure TWUIGridThumbStartedHandler.Invoke(sender: IInspectable; e: Primitives_IDragStartedEventArgs);
begin
  Fire;
end;

procedure TWUIGridThumbDeltaHandler.Invoke(sender: IInspectable; e: Primitives_IDragDeltaEventArgs);
begin
  Fire(e.HorizontalChange);
end;

procedure TWUIGridThumbCompletedHandler.Invoke(sender: IInspectable; e: Primitives_IDragCompletedEventArgs);
begin
  Fire;
end;

procedure TWUIGridHeaderPointerHandler.Invoke(sender: IInspectable; e: Input_IPointerRoutedEventArgs);
begin
  Fire(e);
end;

procedure TWUIGridHeaderDragHandler.Invoke(sender: IUIElement; args: IDragStartingEventArgs);
begin
  Fire(args);
end;

procedure TWUIGridHeaderDropDoneHandler.Invoke(sender: IUIElement; args: IDropCompletedEventArgs);
begin
  Fire;
end;

procedure TWUIGridSelectionHandler.Invoke(sender: IInspectable; e: ISelectionChangedEventArgs);
begin
  Fire(e);
end;

procedure TWUIGridViewChangingHandler.Invoke(sender: IInspectable; args: IScrollViewerViewChangingEventArgs);
begin
  Fire(args);
end;

procedure TWUIGridViewChangedHandler.Invoke(sender: IInspectable; args: IScrollViewerViewChangedEventArgs);
begin
  Fire;
end;

procedure TWUIGridTrimHandler.Invoke(sender: ITextBlock; args: IIsTextTrimmedChangedEventArgs);
begin
  Fire(sender);
end;

procedure TWUIGridContainerHandler.Invoke(sender: IListViewBase; args: IContainerContentChangingEventArgs);
begin
  Fire(args);
end;

procedure TWUIGridDragStartHandler.Invoke(sender: IInspectable; e: IDragItemsStartingEventArgs);
begin
  Fire(e);
end;

procedure TWUIGridDragHandler.Invoke(sender: IInspectable; e: IDragEventArgs);
begin
  Fire(e);
end;

procedure TWUIGridDragDoneHandler.Invoke(sender: IListViewBase; args: IDragItemsCompletedEventArgs);
begin
  Fire;
end;

procedure TWUIGridContextHandler.Invoke(sender: IUIElement; args: Input_IContextRequestedEventArgs);
begin
  Fire(args);
end;

procedure TWUIGridTappedHandler.Invoke(sender: IInspectable; e: Input_ITappedRoutedEventArgs);
begin
  Fire(e);
end;

var
  // grille dont des lignes sont en cours de glisser (dépôt accepté seulement d'elle)
  GGridDragSource: TWUIDataGrid;

// Opération « suivie » : le DataSet a appelé CheckBrowseMode (navigation, Post,
// Delete, Insert…) et aucun DisableControls n'a eu lieu depuis. TDataSet ne
// l'expose pas : une valeur témoin est placée dans son champ privé FEnableEvent,
// inutilisé hors d'un DisableControls (qui le réécrit toujours). Témoin effacé :
// lot sous DisableControls au contenu inconnu, la grille recharge tout.
const
  OpMark = deRecordChange;   // sans danger si jamais envoyé : « enregistrement modifié »

type
  PDataEvent = ^TDataEvent;

var
  GEnableEventOfs: Integer = -2;  // -2 : pas encore cherché ; -1 : introuvable

function EnableEventOf(DS: TDataSet): PDataEvent;
var
  Ctx: TRttiContext;
  F: TRttiField;
begin
  if GEnableEventOfs = -2 then
  begin
    GEnableEventOfs := -1;
    F := Ctx.GetType(TDataSet).GetField('FEnableEvent');
    if (F <> nil) and (F.FieldType <> nil) and (F.FieldType.Handle = TypeInfo(TDataEvent)) then
      GEnableEventOfs := F.Offset;
  end;
  if (DS = nil) or (GEnableEventOfs < 0) then
    Result := nil
  else
    Result := PDataEvent(PByte(DS) + GEnableEventOfs);
end;

procedure MarkOp(DS: TDataSet);
var
  P: PDataEvent;
begin
  P := EnableEventOf(DS);
  if (P <> nil) and not DS.ControlsDisabled then
    P^ := OpMark;
end;

function OpMarked(DS: TDataSet): Boolean;
var
  P: PDataEvent;
begin
  P := EnableEventOf(DS);
  Result := (P <> nil) and (P^ = OpMark);
end;

// Filtre du DataSet : un changement de filtre impose un rechargement
function FilterSig(DS: TDataSet): string;
begin
  if DS = nil then
    Exit('');
  Result := BoolToStr(DS.Filtered, True) + #1 + DS.Filter + #1 +
    IntToHex(NativeUInt(TMethod(DS.OnFilterRecord).Code)) + #1 + IntToStr(Byte(DS.FilterOptions));
end;

// Clé de dictionnaire d'un signet : sa longueur puis ses octets (lignes sélectionnées
// retrouvées au rechargement sans recherche linéaire par signet)
function BookmarkKey(const BM: TBookmark): string;
begin
  SetLength(Result, 1 + (Length(BM) + 1) div 2);
  Result[Length(Result)] := #0;
  Result[1] := Char(Length(BM));
  if Length(BM) > 0 then
    Move(BM[0], (PChar(Result) + 1)^, Length(BM));
end;

{ TWUIGridRows }

constructor TWUIGridRows.Create(ACols: Integer);
begin
  inherited Create;
  FCols := ACols;
end;

destructor TWUIGridRows.Destroy;
begin
  DetachItems;
  inherited;
end;

// Objets de ligne d'un chargement passé : plus reliés aux tableaux
procedure TWUIGridRows.DetachItems;
begin
  for var Item in FItems do
    if Item <> nil then
      TWUIGridRow(Item as TObject).FRows := nil;
  FItems := nil;
end;

// Nouveau contenu (tableaux de Source, remplie hors de WinUI), puis Reset
procedure TWUIGridRows.TakeFrom(Source: TWUIGridRows);
var
  Args: IVectorChangedEventArgs;
begin
  DetachItems;
  FCols := Source.FCols;
  FCount := Source.FCount;
  FTexts := Source.FTexts;
  FStyles := Source.FStyles;
  FImages := Source.FImages;
  FHints := Source.FHints;
  SetLength(FItems, FCount);
  Args := TWUIGridResetArgs.Create;
  for var H in Copy(FHandlers) do
    H.Invoke(Self, Args);
end;

function TWUIGridRows.add_VectorChanged(vhnd: VectorChangedEventHandler_1__IInspectable): EventRegistrationToken;
begin
  Inc(FNextToken);
  FHandlers := FHandlers + [vhnd];
  FTokens := FTokens + [FNextToken];
  Result.Value := FNextToken;
end;

procedure TWUIGridRows.remove_VectorChanged(token: EventRegistrationToken);
begin
  for var I := 0 to High(FTokens) do
    if FTokens[I] = token.Value then
    begin
      Delete(FHandlers, I, 1);
      Delete(FTokens, I, 1);
      Exit;
    end;
end;

{ TWUIGridResetArgs }

function TWUIGridResetArgs.get_CollectionChange: CollectionChange;
begin
  Result := CollectionChange.Reset;
end;

function TWUIGridResetArgs.get_Index: Cardinal;
begin
  Result := 0;
end;

{ TWUIGridChangeArgs }

function TWUIGridChangeArgs.get_CollectionChange: CollectionChange;
begin
  Result := FChange;
end;

function TWUIGridChangeArgs.get_Index: Cardinal;
begin
  Result := FIndex;
end;

// Objets de ligne déjà créés à partir de AFrom : position à jour (IndexOf, RowText)
procedure TWUIGridRows.Renumber(AFrom: Integer);
begin
  for var I := AFrom to FCount - 1 do
    if FItems[I] <> nil then
      TWUIGridRow(FItems[I] as TObject).FIndex := I;
end;

// Ligne vide insérée en AIndex (à remplir avant Notify(ItemInserted)) ;
// AImages : la grille a des colonnes ckImage. Boucles plutôt que System.Insert :
// erreur interne de dcc32 sur Insert / Delete de tableaux dynamiques ici.
procedure TWUIGridRows.InsertRow(AIndex: Integer; AImages: Boolean);
var
  N, P: Integer;
begin
  N := FCount * FCols;
  P := AIndex * FCols;
  SetLength(FTexts, N + FCols);
  SetLength(FStyles, N + FCols);
  for var I := N + FCols - 1 downto P + FCols do
  begin
    FTexts[I] := FTexts[I - FCols];
    FStyles[I] := FStyles[I - FCols];
  end;
  for var I := P to P + FCols - 1 do
  begin
    FTexts[I] := '';
    FStyles[I] := 0;
  end;
  if AImages then
  begin
    SetLength(FImages, N + FCols);
    SetLength(FHints, N + FCols);
    for var I := N + FCols - 1 downto P + FCols do
    begin
      FImages[I] := FImages[I - FCols];
      FHints[I] := FHints[I - FCols];
    end;
    for var I := P to P + FCols - 1 do
    begin
      FImages[I] := nil;
      FHints[I] := '';
    end;
  end;
  SetLength(FItems, FCount + 1);
  for var I := FCount downto AIndex + 1 do
    FItems[I] := FItems[I - 1];
  FItems[AIndex] := nil;
  Inc(FCount);
  Renumber(AIndex + 1);
end;

// Ligne AIndex retirée, ListView prévenue
procedure TWUIGridRows.RemoveRow(AIndex: Integer);
var
  N, P: Integer;
begin
  if FItems[AIndex] <> nil then
    TWUIGridRow(FItems[AIndex] as TObject).FRows := nil;
  N := FCount * FCols;
  P := AIndex * FCols;
  for var I := P to N - FCols - 1 do
  begin
    FTexts[I] := FTexts[I + FCols];
    FStyles[I] := FStyles[I + FCols];
  end;
  SetLength(FTexts, N - FCols);
  SetLength(FStyles, N - FCols);
  if Length(FImages) > 0 then
  begin
    for var I := P to N - FCols - 1 do
    begin
      FImages[I] := FImages[I + FCols];
      FHints[I] := FHints[I + FCols];
    end;
    SetLength(FImages, N - FCols);
    SetLength(FHints, N - FCols);
  end;
  for var I := AIndex to FCount - 2 do
    FItems[I] := FItems[I + 1];
  SetLength(FItems, FCount - 1);
  Dec(FCount);
  Renumber(AIndex);
  Notify(CollectionChange.ItemRemoved, AIndex);
end;
procedure TWUIGridRows.Notify(AChange: CollectionChange; AIndex: Integer);
var
  Args: TWUIGridChangeArgs;
  Intf: IVectorChangedEventArgs;
begin
  Args := TWUIGridChangeArgs.Create;
  Args.FChange := AChange;
  Args.FIndex := AIndex;
  Intf := Args;
  for var H in Copy(FHandlers) do
    H.Invoke(Self, Intf);
end;

// Place pour la ligne ARow (croissance par doublement)
procedure TWUIGridRows.Grow(ARow: Integer; AImages: Boolean);
var
  N: Integer;
begin
  if (ARow + 1) * FCols <= Length(FTexts) then
    Exit;
  N := Max(64, (ARow + 1) * 2) * FCols;
  SetLength(FTexts, N);
  SetLength(FStyles, N);
  if AImages then
  begin
    SetLength(FImages, N);
    SetLength(FHints, N);
  end;
end;

function TWUIGridRows.GetAt(index: Cardinal): IInspectable;
var
  Row: TWUIGridRow;
begin
  if index >= Cardinal(FCount) then
    raise EArgumentOutOfRangeException.Create('index');
  Result := FItems[index];
  if Result = nil then
  begin
    Row := TWUIGridRow.Create;
    Row.FIndex := index;
    Row.FRows := Self;
    Result := Row;
    FItems[index] := Result;
  end;
end;

function TWUIGridRows.get_Size: Cardinal;
begin
  Result := FCount;
end;

function TWUIGridRows.GetView: Winapi.CommonTypes.IVectorView_1__IInspectable;
begin
  Result := Self;
end;

// Sans parcours : l'objet de ligne connaît sa position
function TWUIGridRows.IndexOf(value: IInspectable; out index: Cardinal): Boolean;
var
  Row: IWUIGridRow;
  I: Integer;
begin
  index := 0;
  Result := False;
  if not Supports(value, IWUIGridRow, Row) then
    Exit;
  I := Row.RowIndex;
  if (I >= 0) and (I < FCount) and (FItems[I] <> nil) and WUISameObject(FItems[I], value) then
  begin
    index := I;
    Result := True;
  end;
end;

procedure TWUIGridRows.SetAt(index: Cardinal; value: IInspectable);
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridRows.InsertAt(index: Cardinal; value: IInspectable);
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridRows.RemoveAt(index: Cardinal);
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridRows.Append(value: IInspectable);
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridRows.RemoveAtEnd;
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridRows.Clear;
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridRows.ReplaceAll(itemsSize: Cardinal; items: PIInspectable);
begin
  OleCheck(E_NOTIMPL);
end;

// Tableau fourni par l'appelant : chaque case reçoit une référence (non initialisée)
function TWUIGridRows.GetMany(startIndex, itemsSize: Cardinal; items: PIInspectable): Cardinal;
var
  P: PIInspectable;
begin
  Result := 0;
  P := items;
  while (Result < itemsSize) and (startIndex + Result < Cardinal(FCount)) do
  begin
    Pointer(P^) := nil;
    P^ := GetAt(startIndex + Result);
    Inc(P);
    Inc(Result);
  end;
end;

function TWUIGridRows.First: IIterator_1__IInspectable;
var
  It: TWUIGridRowsIterator;
begin
  It := TWUIGridRowsIterator.Create;
  It.FRows := Self;
  It.FKeep := Self as IInterface;
  Result := It;
end;

{ TWUIGridGroupItems }

function TWUIGridGroupItems.add_VectorChanged(vhnd: VectorChangedEventHandler_1__IInspectable): EventRegistrationToken;
begin
  Inc(FNextToken);
  FHandlers := FHandlers + [vhnd];
  FTokens := FTokens + [FNextToken];
  Result.Value := FNextToken;
end;

procedure TWUIGridGroupItems.remove_VectorChanged(token: EventRegistrationToken);
begin
  for var I := 0 to High(FTokens) do
    if FTokens[I] = token.Value then
    begin
      Delete(FHandlers, I, 1);
      Delete(FTokens, I, 1);
      Exit;
    end;
end;

// Replié : aucune ligne ; la vue groupée en est prévenue (Reset)
procedure TWUIGridGroupItems.SetFolded(AValue: Boolean);
var
  Args: IVectorChangedEventArgs;
begin
  if FFolded = AValue then
    Exit;
  FFolded := AValue;
  Args := TWUIGridResetArgs.Create;
  for var H in Copy(FHandlers) do
    H.Invoke(Self, Args);
end;

function TWUIGridGroupItems.GetAt(index: Cardinal): IInspectable;
begin
  if (index >= get_Size) or (FStart + Integer(index) >= FRows.FCount) then
    raise EArgumentOutOfRangeException.Create('index');
  Result := FRows.GetAt(FStart + Integer(index));
end;

function TWUIGridGroupItems.get_Size: Cardinal;
begin
  if FFolded then
    Result := 0
  else
    Result := FCount;
end;

function TWUIGridGroupItems.GetView: Winapi.CommonTypes.IVectorView_1__IInspectable;
begin
  Result := Self;
end;

function TWUIGridGroupItems.IndexOf(value: IInspectable; out index: Cardinal): Boolean;
var
  Row: IWUIGridRow;
  I: Integer;
begin
  index := 0;
  Result := False;
  if FFolded or not Supports(value, IWUIGridRow, Row) then
    Exit;
  I := Row.RowIndex - FStart;
  if (I >= 0) and (I < FCount) then
  begin
    index := I;
    Result := True;
  end;
end;

procedure TWUIGridGroupItems.SetAt(index: Cardinal; value: IInspectable);
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridGroupItems.InsertAt(index: Cardinal; value: IInspectable);
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridGroupItems.RemoveAt(index: Cardinal);
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridGroupItems.Append(value: IInspectable);
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridGroupItems.RemoveAtEnd;
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridGroupItems.Clear;
begin
  OleCheck(E_NOTIMPL);
end;

procedure TWUIGridGroupItems.ReplaceAll(itemsSize: Cardinal; items: PIInspectable);
begin
  OleCheck(E_NOTIMPL);
end;

function TWUIGridGroupItems.GetMany(startIndex, itemsSize: Cardinal; items: PIInspectable): Cardinal;
var
  P: PIInspectable;
begin
  Result := 0;
  P := items;
  while (Result < itemsSize) and (startIndex + Result < get_Size) do
  begin
    Pointer(P^) := nil;
    P^ := GetAt(startIndex + Result);
    Inc(P);
    Inc(Result);
  end;
end;

function TWUIGridGroupItems.First: IIterator_1__IInspectable;
var
  It: TWUIGridViewIterator;
begin
  It := TWUIGridViewIterator.Create;
  It.FView := Self;
  Result := It;
end;

{ TWUIGridViewIterator }

function TWUIGridViewIterator.get_Current: IInspectable;
begin
  Result := FView.GetAt(FIndex);
end;

function TWUIGridViewIterator.get_HasCurrent: Boolean;
begin
  Result := FIndex < FView.Size;
end;

function TWUIGridViewIterator.MoveNext: Boolean;
begin
  if FIndex < FView.Size then
    Inc(FIndex);
  Result := FIndex < FView.Size;
end;

function TWUIGridViewIterator.GetMany(itemsSize: Cardinal; items: PIInspectable): Cardinal;
begin
  Result := FView.GetMany(FIndex, itemsSize, items);
  Inc(FIndex, Result);
end;

{ TWUIGridRow }

function TWUIGridRow.RowIndex: Integer;
begin
  Result := FIndex;
end;

// Nom accessible de la ligne : ses cellules, séparées par des virgules
function TWUIGridRow.RowText: HSTRING;
var
  S: string;
begin
  S := '';
  if FRows <> nil then
    for var C := FIndex * FRows.FCols to (FIndex + 1) * FRows.FCols - 1 do
    begin
      var T := FRows.FTexts[C];
      // case à cocher : premier caractère = état (#1 coché, #2 non coché, #3 vide)
      if (T <> '') and (T[1] < #32) then
        Delete(T, 1, 1);
      if T <> '' then
      begin
        if S <> '' then
          S := S + ', ';
        S := S + T;
      end;
    end;
  OleCheck(WindowsCreateString(PChar(S), Length(S), Result));
end;

{ TWUIGridRowsIterator }

function TWUIGridRowsIterator.get_Current: IInspectable;
begin
  Result := FRows.GetAt(FIndex);
end;

function TWUIGridRowsIterator.get_HasCurrent: Boolean;
begin
  Result := FIndex < FRows.FCount;
end;

function TWUIGridRowsIterator.MoveNext: Boolean;
begin
  if FIndex < FRows.FCount then
    Inc(FIndex);
  Result := FIndex < FRows.FCount;
end;

function TWUIGridRowsIterator.GetMany(itemsSize: Cardinal; items: PIInspectable): Cardinal;
begin
  Result := FRows.GetMany(FIndex, itemsSize, items);
  Inc(FIndex, Result);
end;

// Texte d'un TextBlock sans copie : référence de chaîne WinRT (« fast pass »)
procedure SetBlockText(const Block: ITextBlock; const S: string);
var
  Header: HSTRING_HEADER;
  H: HSTRING;
begin
  if S = '' then
    Block.Text := HSTRING(0)
  else
  begin
    OleCheck(WindowsCreateStringReference(PChar(S), Length(S), Header, H));
    Block.Text := H;
  end;
end;

function AlignmentXaml(A: TAlignment): string;
begin
  case A of
    taRightJustify: Result := 'Right';
    taCenter: Result := 'Center';
  else
    Result := 'Left';
  end;
end;

{ TWUIDataGridColumn }

constructor TWUIDataGridColumn.Create(Collection: TCollection);
begin
  inherited;
  FWidth := 120;
  FVisible := True;
  FPickList := TStringList.Create;
end;

destructor TWUIDataGridColumn.Destroy;
begin
  FPickList.Free;
  inherited;
end;

procedure TWUIDataGridColumn.SetAggregate(const Value: TWUIGridAggregate);
begin
  if FAggregate = Value then
    Exit;
  FAggregate := Value;
  Changed(False);
end;

procedure TWUIDataGridColumn.SetFooterText(const Value: string);
begin
  if FFooterText = Value then
    Exit;
  FFooterText := Value;
  Changed(False);
end;

procedure TWUIDataGridColumn.SetPickList(const Value: TStrings);
begin
  FPickList.Assign(Value);
end;

procedure TWUIDataGridColumn.Assign(Source: TPersistent);
begin
  if Source is TWUIDataGridColumn then
  begin
    FFieldName := TWUIDataGridColumn(Source).FFieldName;
    FTitle := TWUIDataGridColumn(Source).FTitle;
    FWidth := TWUIDataGridColumn(Source).FWidth;
    FAlignment := TWUIDataGridColumn(Source).FAlignment;
    FVisible := TWUIDataGridColumn(Source).FVisible;
    FKind := TWUIDataGridColumn(Source).FKind;
    FAggregate := TWUIDataGridColumn(Source).FAggregate;
    FFooterText := TWUIDataGridColumn(Source).FFooterText;
    FReadOnly := TWUIDataGridColumn(Source).FReadOnly;
    FPickList.Assign(TWUIDataGridColumn(Source).FPickList);
    Changed(False);
  end
  else
    inherited;
end;

function TWUIDataGridColumn.GetDisplayName: string;
begin
  Result := DisplayTitle;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

function TWUIDataGridColumn.DisplayTitle: string;
var
  Grid: TPersistent;
  F: TField;
begin
  Result := FTitle;
  if Result <> '' then
    Exit;
  Grid := TWUIDataGridColumns(Collection).Owner;
  if (Grid is TWUIDataGrid) and (TWUIDataGrid(Grid).DataSet <> nil) then
  begin
    F := TWUIDataGrid(Grid).DataSet.FindField(FFieldName);
    if F <> nil then
      Exit(F.DisplayLabel);
  end;
  Result := FFieldName;
end;

procedure TWUIDataGridColumn.SetFieldName(const Value: string);
begin
  FFieldName := Value;
  Changed(False);
end;

procedure TWUIDataGridColumn.SetTitle(const Value: string);
begin
  FTitle := Value;
  Changed(False);
end;

procedure TWUIDataGridColumn.SetWidth(const Value: Integer);
begin
  FWidth := Max(0, Value);
  Changed(False);
end;

procedure TWUIDataGridColumn.SetAlignment(const Value: TAlignment);
begin
  FAlignment := Value;
  Changed(False);
end;

procedure TWUIDataGridColumn.SetVisible(const Value: Boolean);
begin
  FVisible := Value;
  Changed(False);
end;

procedure TWUIDataGridColumn.SetKind(const Value: TWUIDataGridColumnKind);
begin
  FKind := Value;
  Changed(False);
end;

{ TWUIDataGridColumns }

function TWUIDataGridColumns.Add: TWUIDataGridColumn;
begin
  Result := TWUIDataGridColumn(inherited Add);
end;

function TWUIDataGridColumns.Add(const AFieldName, ATitle: string; AWidth: Integer): TWUIDataGridColumn;
begin
  BeginUpdate;
  try
    Result := Add;
    Result.FFieldName := AFieldName;
    Result.FTitle := ATitle;
    Result.FWidth := Max(0, AWidth);
  finally
    EndUpdate;
  end;
end;

function TWUIDataGridColumns.GetItem(Index: Integer): TWUIDataGridColumn;
begin
  Result := TWUIDataGridColumn(inherited Items[Index]);
end;

procedure TWUIDataGridColumns.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TWUIDataGrid then
    TWUIDataGrid(Owner).ColumnsChanged;
end;

{ TWUIDataGridLink }

constructor TWUIDataGridLink.Create(AGrid: TWUIDataGrid);
begin
  inherited Create;
  FGrid := AGrid;
  VisualControl := True;
end;

procedure TWUIDataGridLink.DataEvent(Event: TDataEvent; Info: NativeInt);
begin
  if FGrid <> nil then
    case Event of
      deCheckBrowseMode:
        MarkOp(DataSet);
      deUpdateState:
        FGrid.StateChanging;
    end;
  inherited;
end;

procedure TWUIDataGridLink.ActiveChanged;
begin
  FGrid.DataActiveChanged;
end;

procedure TWUIDataGridLink.DataSetChanged;
begin
  FGrid.DataChanged;
end;

procedure TWUIDataGridLink.DataSetScrolled(Distance: Integer);
begin
  FGrid.DataScrolled;
end;

procedure TWUIDataGridLink.LayoutChanged;
begin
  FGrid.DataLayoutChanged;
end;

procedure TWUIDataGridLink.RecordChanged(Field: TField);
begin
  FGrid.DataRecordChanged;
end;

{ TWUIDataGrid }

constructor TWUIDataGrid.Create(AOwner: TComponent);
begin
  inherited;
  FColumns := TWUIDataGridColumns.Create(Self, TWUIDataGridColumn);
  FAutoColumns := TWUIDataGridColumns.Create(nil, TWUIDataGridColumn);
  FAutoWidths := TDictionary<string, Integer>.Create(TIStringComparer.Ordinal);
  FStyleColors := TList<TColor>.Create;
  FAutoOrder := TStringList.Create;
  FAutoHidden := TStringList.Create;
  FAutoHidden.CaseSensitive := False;
  FFolded := TStringList.Create;
  FFolded.Sorted := True;
  FFolded.CaseSensitive := True;
  FFolded.Duplicates := dupIgnore;
  FFilters := TObjectDictionary<string, TObject>.Create([doOwnsValues], TIStringComparer.Ordinal);
  FMoveCol := -1;
  FHeaderDown := -1;
  FLink := TWUIDataGridLink.Create(Self);
  FBookmarks := TList<TBookmark>.Create;
  FCurIdx := -1;
  FEditIdx := -1;
  FTitleSort := True;
  FCellPadding := 8;
  FImageSize := 20;
  FShowHeader := True;
  FSelectable := True;
  FTextLines := 1;
  FDragCol := -1;
  FReadOnly := True;
  FNewRow := -1;
  FEditRow := -1;
  FConfirmDelete := True;
  FTapRow := -1;
  FTapCol := -1;
  SetBounds(0, 0, 480, 240);
end;

destructor TWUIDataGrid.Destroy;
begin
  // le DataSet ne doit pas garder un OnFilterRecord vers une grille libérée
  if FHookedDS <> nil then
    try
      Unhook(False);
    except
    end;
  if GGridDragSource = Self then
    GGridDragSource := nil;
  FLink.FGrid := nil;
  FreeAndNil(FLink);
  FreeAndNil(FBookmarks);
  FreeAndNil(FAutoColumns);
  FreeAndNil(FAutoWidths);
  FreeAndNil(FStyleColors);
  FreeAndNil(FFilters);
  FreeAndNil(FAutoOrder);
  FreeAndNil(FAutoHidden);
  FreeAndNil(FFolded);
  FreeAndNil(FColumns);
  inherited;
end;

function TWUIDataGrid.GetDataSource: TDataSource;
begin
  Result := FLink.DataSource;
end;

procedure TWUIDataGrid.SetDataSource(const Value: TDataSource);
begin
  if Value = FLink.DataSource then
    Exit;
  FLink.DataSource := Value;
  if Value <> nil then
    Value.FreeNotification(Self);
  // autre source : filtres de colonne retirés de l'ancien DataSet, réglages des
  // colonnes automatiques oubliés
  if FHookedDS <> nil then
    Unhook(False);
  FFilters.Clear;
  FAutoWidths.Clear;
  FAutoOrder.Clear;
  FAutoHidden.Clear;
  DataActiveChanged;
end;

function TWUIDataGrid.GetDataSet: TDataSet;
begin
  if (FLink <> nil) and (FLink.DataSource <> nil) then
    Result := FLink.DataSource.DataSet
  else
    Result := nil;
end;

procedure TWUIDataGrid.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (FLink <> nil) and (AComponent = FLink.DataSource) then
    DataSource := nil;
  if (Operation = opRemove) and (AComponent = FErrorInfoBar) then
    FErrorInfoBar := nil;
  if (Operation = opRemove) and (AComponent = FHookedDS) then
  begin
    FHookedDS := nil;
    FPrevFilter := nil;
    FOwnFiltered := False;
  end;
end;

procedure TWUIDataGrid.SetErrorInfoBar(const Value: TWUIInfoBar);
begin
  FErrorInfoBar := Value;
  if Value <> nil then
    Value.FreeNotification(Self);
end;

procedure TWUIDataGrid.SetColumns(const Value: TWUIDataGridColumns);
begin
  FColumns.Assign(Value);
end;

// Colonnes déduites des champs visibles, comme un TDBGrid sans colonnes persistantes ;
// largeur glissée à la souris (FAutoWidths) gardée d'un rechargement à l'autre
procedure TWUIDataGrid.BuildAutoColumns;
var
  DS: TDataSet;
  W: Integer;
  List: TList<TField>;
begin
  FAutoColumns.BeginUpdate;
  List := TList<TField>.Create;
  try
    FAutoColumns.Clear;
    DS := DataSet;
    if (DS = nil) or not DS.Active then
      Exit;
    // ordre choisi par l'utilisateur (FAutoOrder), puis les autres champs dans leur ordre
    for var Name in FAutoOrder do
    begin
      var F := DS.FindField(Name);
      if (F <> nil) and F.Visible and not List.Contains(F) then
        List.Add(F);
    end;
    for var F in DS.Fields do
      if F.Visible and not List.Contains(F) then
        List.Add(F);
    for var F in List do
      begin
        if not FAutoWidths.TryGetValue(F.FieldName, W) then
          // assez large pour les données et pour le titre (en gras)
          W := EnsureRange(Max(F.DisplayWidth * 7 + 16, Length(F.DisplayLabel) * 8 + 2 * FCellPadding + 12), 60, 320);
        with FAutoColumns.Add do
        begin
          FFieldName := F.FieldName;
          FTitle := F.DisplayLabel;
          FWidth := W;
          FAlignment := F.Alignment;
          FVisible := FAutoHidden.IndexOf(F.FieldName) < 0;
          if F.DataType = ftBoolean then
            FKind := ckCheck;
        end;
      end;
  finally
    List.Free;
    FAutoColumns.EndUpdate;
  end;
end;

function TWUIDataGrid.ShownColumns: TArray<TWUIDataGridColumn>;
var
  Source: TWUIDataGridColumns;
begin
  Result := nil;
  if FColumns.Count > 0 then
    Source := FColumns
  else
  begin
    BuildAutoColumns;
    Source := FAutoColumns;
  end;
  for var I := 0 to Source.Count - 1 do
    if Source[I].Visible then
      Result := Result + [Source[I]];
end;

function TWUIDataGrid.RowHeight: Integer;
begin
  if FCellHeight > 0 then
    Result := FCellHeight
  else if IsCompact then
    Result := 28
  else
    Result := 36;
end;

function TWUIDataGrid.XamlTag: string;
begin
  Result := 'ScrollViewer';
end;

procedure TWUIDataGrid.WriteXamlAttributes(SB: TStringBuilder);
var
  AllFixed: Boolean;
begin
  FShown := ShownColumns;
  AllFixed := Length(FShown) > 0;
  for var Col in FShown do
    AllFixed := AllFixed and (Col.Width > 0);
  // colonnes toutes en pixels : défilement horizontal ; sinon la largeur est imposée
  // (les colonnes à 0 se partagent la place)
  if AllFixed then
  begin
    Attr(SB, 'HorizontalScrollMode', 'Enabled');
    Attr(SB, 'HorizontalScrollBarVisibility', 'Auto');
  end
  else
  begin
    Attr(SB, 'HorizontalScrollMode', 'Disabled');
    Attr(SB, 'HorizontalScrollBarVisibility', 'Disabled');
  end;
  Attr(SB, 'VerticalScrollMode', 'Disabled');
  Attr(SB, 'VerticalScrollBarVisibility', 'Disabled');
  // colonnes figées : seulement si la grille défile en largeur (colonnes en pixels) ;
  // la dernière colonne ne l'est jamais (il resterait rien à faire défiler)
  FFrozen := 0;
  if AllFixed then
    FFrozen := EnsureRange(FFrozenColumns, 0, Length(FShown) - 1);
  SetLength(FColLeft, Length(FShown) + 1);
  var X: Double := 0;
  for var I := 0 to High(FShown) do
  begin
    FColLeft[I] := X;
    X := X + Max(0, FShown[I].Width);
  end;
  FColLeft[Length(FShown)] := X;
  FScrollX := 0;
  FRowChildCol := nil;
  FRowChildLeft := nil;
  FClipState := nil;
  SetLength(FClipState, Length(FShown));
  SetLength(FClipDirty, Length(FShown));
end;

// Définitions de colonnes communes aux en-têtes et aux lignes. Si toutes les colonnes
// sont en pixels, une dernière colonne vide absorbe la place restante.
// Attribut FontSize des en-têtes et des cellules (CellFontSize)
function TWUIDataGrid.FontXaml: string;
begin
  if FCellFontSize > 0 then
    Result := ' FontSize="' + IntToStr(FCellFontSize) + '"'
  else
    Result := '';
end;

function TWUIDataGrid.ColumnsXaml(Standalone: Boolean): string;
var
  SB: TStringBuilder;
  HasStar: Boolean;
begin
  SB := TStringBuilder.Create;
  try
    HasStar := False;
    SB.Append('<Grid.ColumnDefinitions>');
    for var Col in FShown do
      if Col.Width > 0 then
        SB.Append('<ColumnDefinition Width="').Append(Col.Width).Append('"/>')
      else
      begin
        SB.Append('<ColumnDefinition Width="*" MinWidth="60"/>');
        HasStar := True;
      end;
    if not HasStar then
      SB.Append('<ColumnDefinition Width="*"/>');
    SB.Append('</Grid.ColumnDefinitions>');
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

procedure TWUIDataGrid.WriteXamlContent(SB: TStringBuilder);
const
  // marge des lignes (ItemContainerStyle) reprise par les en-têtes : colonnes alignées
  RowMargin = '4,1,4,1';
  // lignes sélectionnables : place du trait de sélection (indicateur Fluent) à gauche
  IndicatorPad = 8;
var
  H: Integer;
  VAlign, HeaderMargin, RowPadding: string;
begin
  H := RowHeight;
  if FSelectable then
  begin
    HeaderMargin := Format('%d,0,4,0', [4 + IndicatorPad]);
    RowPadding := Format('%d,0,0,0', [IndicatorPad]);
  end
  else
  begin
    HeaderMargin := '4,0,4,0';
    RowPadding := '0';
  end;
  SB.Append('<Grid BorderThickness="1" CornerRadius="4"' +
    ' BorderBrush="{ThemeResource ControlStrokeColorDefaultBrush}"' +
    ' Background="{ThemeResource CardBackgroundFillColorDefaultBrush}">');
  SB.Append('<Grid.RowDefinitions><RowDefinition Height="Auto"/><RowDefinition Height="*"/>' +
    '<RowDefinition Height="Auto"/></Grid.RowDefinitions>');

  // en-têtes
  SB.Append('<Grid Grid.Row="0" Padding="').Append(HeaderMargin).Append('"');
  if not FShowHeader then
    SB.Append(' Visibility="Collapsed"');
  SB.Append(
    ' Background="{ThemeResource LayerFillColorDefaultBrush}" BorderThickness="0,0,0,1"' +
    ' BorderBrush="{ThemeResource ControlStrokeColorDefaultBrush}">');
  SB.Append(ColumnsXaml(False));
  // titre tronqué (« … ») et flèche de tri à part (UpdateTitles) : toujours visible
  for var I := 0 to High(FShown) do
    SB.Append('<Button Grid.Column="').Append(I).Append('"' +
      ' HorizontalAlignment="Stretch" HorizontalContentAlignment="Stretch" MinHeight="').Append(H).Append('"')
      .Append(FontXaml).Append(' Padding="').Append(FCellPadding).Append(',0,')
      .Append(FCellPadding + 26 * Ord(FColumnFilter)).Append(',0"' +
      ' Background="Transparent" BorderThickness="0" FontWeight="SemiBold"' +
      ' AutomationProperties.Name="').Append(WUIXamlText(FShown[I].DisplayTitle)).Append('">' +
      '<Grid><Grid.ColumnDefinitions><ColumnDefinition Width="*"/><ColumnDefinition Width="Auto"/>' +
      '</Grid.ColumnDefinitions><TextBlock VerticalAlignment="Center" TextTrimming="CharacterEllipsis" TextAlignment="')
      .Append(AlignmentXaml(FShown[I].Alignment)).Append('" Text="').Append(WUIXamlText(FShown[I].DisplayTitle))
      .Append('"/><TextBlock Grid.Column="1" VerticalAlignment="Center" Margin="4,0,0,0"' +
      ' AutomationProperties.AccessibilityView="Raw"/></Grid></Button>');
  FGripCols := nil;
  if FColumnResize then
    for var I := 0 to High(FShown) do
      if FShown[I].Width > 0 then
      begin
        FGripCols := FGripCols + [I];
        // Thumb : ses états visuels natifs (PointerOver, Pressed) colorent le trait
        // à l'accent au survol et pendant le glissé, comme les séparateurs Fluent
        SB.Append('<Thumb Grid.Column="').Append(I).Append('" Width="13" Margin="0,4,-7,4"' +
          ' HorizontalAlignment="Right" VerticalAlignment="Stretch" IsTabStop="False" ToolTipService.ToolTip="')
          .Append(WUIXmlEscape(XT(SGripHint))).Append('">' + GripTemplateXaml + '</Thumb>');
      end;
  // trait d'insertion du déplacement de colonne (après les poignées)
  if FColumnMove then
    SB.Append('<Rectangle Grid.ColumnSpan="').Append(Length(FShown) + 1).Append('" Width="2"' +
      ' HorizontalAlignment="Left" IsHitTestVisible="False" Visibility="Collapsed"' +
      ' Fill="{ThemeResource AccentFillColorDefaultBrush}"/>');
  // bouton de filtre de chaque colonne : entonnoir discret, à l'accent si filtrée
  FFilterBase := Length(FShown) + Length(FGripCols) + Ord(FColumnMove);
  if FColumnFilter then
    for var I := 0 to High(FShown) do
      SB.Append('<Button Grid.Column="').Append(I).Append('" Width="26" Height="26" Padding="0"' +
        ' Margin="0,0,8,0" HorizontalAlignment="Right" VerticalAlignment="Center"' +
        ' Background="Transparent" BorderThickness="0" ToolTipService.ToolTip="')
        .Append(WUIXmlEscape(XT(SFilter))).Append('" AutomationProperties.Name="')
        .Append(WUIXmlEscape(XT(SFilter) + ' ' + FShown[I].DisplayTitle)).Append('"><Grid>' +
        '<FontIcon Glyph="&#xE71C;" FontSize="12" Foreground="{ThemeResource TextFillColorTertiaryBrush}"/>' +
        '<FontIcon Glyph="&#xE71C;" FontSize="12" Visibility="Collapsed"' +
        ' Foreground="{ThemeResource AccentTextFillColorPrimaryBrush}"/></Grid></Button>');
  SB.Append('</Grid>');

  // lignes
  // IsSynchronizedWithCurrentItem : liste groupée (CollectionViewSource), sinon la
  // première ligne serait sélectionnée d'office
  if not FSelectable then
    SB.Append('<ListView Grid.Row="1" SelectionMode="None"')
  else if FMultiSelect then
    SB.Append('<ListView Grid.Row="1" SelectionMode="Extended"')
  else
    SB.Append('<ListView Grid.Row="1" SelectionMode="Single"');
  SB.Append(' IsItemClickEnabled="False" IsSynchronizedWithCurrentItem="False">');
  // mise en forme conditionnelle : un style par ton, ressources du thème (ThemeResource :
  // suivent le mode clair / sombre), posés par code sur les cellules
  FStyled := Assigned(FOnGetCellStyle);
  if FStyled then
  begin
    SB.Append('<ListView.Resources>');
    for var T := Succ(ctNormal) to High(TWUIGridCellTone) do
    begin
      SB.Append('<Style xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" x:Key="WUIGridT')
        .Append(Ord(T)).Append('" TargetType="TextBlock"><Setter Property="Foreground" Value="{ThemeResource ')
        .Append(ToneTextBrush[T]).Append('}"/></Style>');
      SB.Append('<Style xmlns:x="http://schemas.microsoft.com/winfx/2006/xaml" x:Key="WUIGridB')
        .Append(Ord(T)).Append('" TargetType="Border"><Setter Property="Background" Value="{ThemeResource ')
        .Append(ToneBackBrush[T]).Append('}"/></Style>');
    end;
    SB.Append('</ListView.Resources>');
  end;
  SB.Append('<ListView.ItemContainerStyle><Style TargetType="ListViewItem" BasedOn="{StaticResource DefaultListViewItemStyle}">' +
    '<Setter Property="HorizontalContentAlignment" Value="Stretch"/>' +
    '<Setter Property="Padding" Value="').Append(RowPadding).Append('"/>');
  if FGridLines then
    SB.Append('<Setter Property="VerticalContentAlignment" Value="Stretch"/>' +
      '<Setter Property="Margin" Value="4,0,4,0"/>')
  else
    SB.Append('<Setter Property="Margin" Value="').Append(RowMargin).Append('"/>');
  SB.Append(
    '<Setter Property="MinHeight" Value="').Append(H).Append('"/>' +
    '</Style></ListView.ItemContainerStyle>');
  SB.Append('<ListView.ItemTemplate><DataTemplate><Grid>');
  SB.Append(ColumnsXaml(False));
  // sans liaison : FillContainer remplit l'enfant n° I (source, infobulle, texte)
  // plusieurs lignes de texte : images en haut, alignées sur la première ligne
  if FTextLines > 1 then
    VAlign := '" VerticalAlignment="Top'
  else
    VAlign := '" VerticalAlignment="Center';
  for var I := 0 to High(FShown) do
    case FShown[I].Kind of
      ckImage:
        SB.Append('<Image Grid.Column="').Append(I).Append('" Width="').Append(FImageSize)
          .Append('" Height="').Append(FImageSize).Append('" Stretch="Uniform" Margin="')
          .Append(FCellPadding).Append(',').Append(4 * Ord(FTextLines > 1)).Append(',')
          .Append(FCellPadding).Append(',0').Append(VAlign).Append('" HorizontalAlignment="')
          .Append(AlignmentXaml(FShown[I].Alignment)).Append('"/>');
      ckBar:
        SB.Append('<Border Grid.Column="').Append(I).Append('" Width="4" CornerRadius="2"' +
          ' Margin="').Append(FCellPadding).Append(',3" HorizontalAlignment="')
          .Append(AlignmentXaml(FShown[I].Alignment)).Append('"/>');
      // case native, affichage seul : le clic passe à la ligne (CellTapped l'inverse) ;
      // focalisable seulement depuis une saisie (Tab : FocusCheck, Espace l'inverse)
      ckCheck:
        SB.Append('<CheckBox Grid.Column="').Append(I).Append('" MinWidth="0" MinHeight="0"' +
          ' Padding="0" IsHitTestVisible="False" IsTabStop="False" AutomationProperties.Name="')
          .Append(WUIXamlText(FShown[I].DisplayTitle)).Append('" Margin="').Append(FCellPadding)
          .Append(',0').Append(VAlign).Append('" HorizontalAlignment="')
          .Append(AlignmentXaml(FShown[I].Alignment)).Append('"/>');
    else
      SB.Append('<TextBlock Grid.Column="').Append(I).Append('" Margin="').Append(FCellPadding)
        .Append(',').Append(3 * Ord(FTextLines > 1)).Append(VAlign).Append('"').Append(FontXaml)
        .Append(' TextTrimming="CharacterEllipsis"');
      if FTextLines > 1 then
        SB.Append(' TextWrapping="Wrap" MaxLines="').Append(FTextLines).Append('"');
      SB.Append(' TextAlignment="').Append(AlignmentXaml(FShown[I].Alignment)).Append('"/>');
    end;
  // traits (apres les cellules : les enfants 0..High(FShown) restent les cellules)
  if FGridLines then
  begin
    for var I := 0 to High(FShown) do
      SB.Append('<Rectangle Grid.Column="').Append(I).Append('" Width="1" HorizontalAlignment="Right"' +
        ' IsHitTestVisible="False" Fill="{ThemeResource ControlStrokeColorDefaultBrush}"/>');
    SB.Append('<Rectangle Grid.ColumnSpan="').Append(Length(FShown) + 1).Append('" Height="1"' +
      ' VerticalAlignment="Bottom" IsHitTestVisible="False"' +
      ' Fill="{ThemeResource ControlStrokeColorDefaultBrush}"/>');
  end;
  // fonds de cellule (OnGetCellStyle), derrière les cellules (ZIndex) ; après elles
  // dans les enfants : les cellules restent les enfants 0..High(FShown)
  if FStyled then
    for var I := 0 to High(FShown) do
      SB.Append('<Border Grid.Column="').Append(I).Append('" Canvas.ZIndex="-1" Margin="1"' +
        ' CornerRadius="3" IsHitTestVisible="False"/>');
  SB.Append('</Grid></DataTemplate></ListView.ItemTemplate>');
  // en-têtes de groupe (GroupField, voir ShowGroups) : sans effet sans groupes
  // en-tête sur toute la largeur (fond transparent : cliquable partout) ; chevron :
  // groupe déplié ou replié (clic sur l'en-tête, CellTapped)
  SB.Append('<ListView.GroupStyle><GroupStyle><GroupStyle.HeaderContainerStyle><Style TargetType="ListViewHeaderItem">' +
    '<Setter Property="HorizontalContentAlignment" Value="Stretch"/></Style></GroupStyle.HeaderContainerStyle>' +
    '<GroupStyle.HeaderTemplate><DataTemplate>' +
    '<StackPanel Orientation="Horizontal" Spacing="12" Background="Transparent" AutomationProperties.Name="{Binding [Key]}">' +
    '<FontIcon Glyph="{Binding [Glyph]}" FontSize="12" VerticalAlignment="Center"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"/>' +
    '<TextBlock Text="{Binding [Key]}" VerticalAlignment="Center" Style="{ThemeResource BodyStrongTextBlockStyle}"/>' +
    '<TextBlock Text="{Binding [Info]}" VerticalAlignment="Center" Style="{ThemeResource BodyTextBlockStyle}"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}"/>' +
    '</StackPanel></DataTemplate></GroupStyle.HeaderTemplate></GroupStyle></ListView.GroupStyle>');
  SB.Append('</ListView>');
  // grille vide : icône et message centrés, sous les en-têtes (enfant n° 2)
  SB.Append('<StackPanel Grid.Row="1" HorizontalAlignment="Center" VerticalAlignment="Center"' +
    ' Spacing="8" Margin="16" IsHitTestVisible="False" Visibility="Collapsed">' +
    '<FontIcon Glyph="&#xE8FD;" FontSize="32" Foreground="{ThemeResource TextFillColorTertiaryBrush}"/>' +
    '<TextBlock HorizontalAlignment="Center" TextAlignment="Center" TextWrapping="Wrap"' +
    ' Foreground="{ThemeResource TextFillColorSecondaryBrush}" Text="');
  if FEmptyText <> '' then
    SB.Append(WUIXmlEscape(FEmptyText))
  else
    SB.Append(WUIXmlEscape(XT(SNoData)));
  SB.Append('"/></StackPanel>');
  // pied de grille : un texte par colonne, aligné comme les en-têtes (enfant n° 3)
  if HasFooter then
  begin
    SB.Append('<Grid Grid.Row="2" Padding="').Append(HeaderMargin).Append('" MinHeight="').Append(H)
      .Append('" Background="{ThemeResource LayerFillColorDefaultBrush}" BorderThickness="0,1,0,0"' +
      ' BorderBrush="{ThemeResource ControlStrokeColorDefaultBrush}">');
    SB.Append(ColumnsXaml(False));
    for var I := 0 to High(FShown) do
      SB.Append('<TextBlock Grid.Column="').Append(I).Append('" Margin="').Append(FCellPadding)
        .Append(',0" VerticalAlignment="Center" FontWeight="SemiBold" TextTrimming="CharacterEllipsis"')
        .Append(FontXaml).Append(' TextAlignment="').Append(AlignmentXaml(FShown[I].Alignment)).Append('"/>');
    SB.Append('</Grid>');
  end;
  SB.Append('</Grid>');
end;

procedure TWUIDataGrid.SetFocus;
var
  LV: IUIElement;
begin
  if Supports(ListView, IUIElement, LV) then
    LV.Focus(FocusState.Programmatic)
  else
    inherited;
end;

function TWUIDataGrid.ListView: IInspectable;
var
  Root: IPanel;
begin
  Result := nil;
  if not IsLive then
    Exit;
  Root := (Peer as IContentControl).Content as IPanel;
  Result := (Root.Children as IVector_1__IUIElement).GetAt(1);
end;

function TWUIDataGrid.HeaderPanel: IPanel;
var
  Root: IPanel;
begin
  Root := (Peer as IContentControl).Content as IPanel;
  Result := (Root.Children as IVector_1__IUIElement).GetAt(0) as IPanel;
end;

// Collection affichée (ItemsSource) ; nil avant le premier chargement
function TWUIDataGrid.RowVector: Winapi.CommonTypes.IVector_1__IInspectable;
begin
  Result := FRowsIntf as Winapi.CommonTypes.IVector_1__IInspectable;
end;

procedure TWUIDataGrid.PeerCreated;
var
  Buttons: IVector_1__IUIElement;
begin
  Inc(PeerCount);
  FEmptyPanel := (((Peer as IContentControl).Content as IPanel).Children as IVector_1__IUIElement).GetAt(2);
  FFooter := nil;
  FFooterValues := nil;
  if HasFooter then
    FFooter := (((Peer as IContentControl).Content as IPanel).Children as IVector_1__IUIElement).GetAt(3);
  for var B := False to True do
    for var T := Low(TWUIGridCellTone) to High(TWUIGridCellTone) do
      FToneStyles[B, T] := nil;
  Buttons := HeaderPanel.Children as IVector_1__IUIElement;
  for var I := 0 to Min(High(FShown), Integer(Buttons.Size) - 1) do
  begin
    (Buttons.GetAt(I) as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(TitleClickProc(I), Alive));
    // clic droit (ou touche Menu) sur un en-tête : menu des colonnes
    if FColumnMenu then
      Buttons.GetAt(I).add_ContextRequested(TWUIGridContextHandler.Create(HeaderMenuProc(I), Alive));
    // glisser d'un en-tête : déplacement de la colonne (glisser-déposer natif)
    if FColumnMove then
    begin
      // un Button capture le pointeur (CanDrag sans effet) : le glisser natif est lancé
      // par StartDragAsync quand le pointeur s'éloigne, bouton gauche enfoncé
      Buttons.GetAt(I).add_PointerMoved(TWUIGridHeaderPointerHandler.Create(HeaderMoveProc(I), Alive));
      Buttons.GetAt(I).add_DragStarting(TWUIGridHeaderDragHandler.Create(HeaderDragProc(I), Alive));
      Buttons.GetAt(I).add_DropCompleted(TWUIGridHeaderDropDoneHandler.Create(
        procedure
        begin
          FMoveCol := -1;
          ShowMoveMark(-1);
        end, Alive));
    end;
  end;
  if FColumnFilter then
    for var I := 0 to High(FShown) do
      if FFilterBase + I < Integer(Buttons.Size) then
        (Buttons.GetAt(FFilterBase + I) as Primitives_IButtonBase).add_Click(
          TWUIRoutedHandler.Create(FilterButtonProc(I), Alive));
  UpdateFilterIcons;
  FMoveMark := nil;
  if FColumnMove then
  begin
    FMoveMark := Buttons.GetAt(Length(FShown) + Length(FGripCols));
    (HeaderPanel as IUIElement).AllowDrop := True;
    (HeaderPanel as IUIElement).add_DragOver(TWUIGridDragHandler.Create(
      procedure(E: IDragEventArgs)
      begin
        HeaderDragOver(E);
      end, Alive));
    (HeaderPanel as IUIElement).add_Drop(TWUIGridDragHandler.Create(
      procedure(E: IDragEventArgs)
      begin
        HeaderDrop(E);
      end, Alive));
    (HeaderPanel as IUIElement).add_DragLeave(TWUIGridDragHandler.Create(
      procedure(E: IDragEventArgs)
      begin
        ShowMoveMark(-1);
      end, Alive));
  end;
  for var I := 0 to High(FGripCols) do
    if Length(FShown) + I < Integer(Buttons.Size) then
      AttachGrip(Buttons.GetAt(Length(FShown) + I), FGripCols[I]);
  (ListView as Primitives_ISelector).add_SelectionChanged(TWUIGridSelectionHandler.Create(
    procedure(Args: ISelectionChangedEventArgs)
    begin
      SelectionChangedLive(Args);
    end, Alive));
  // gestionnaire partagé avec TWUIListView (WinUI.Lists)
  (ListView as IUIElement).add_DoubleTapped(WUIDoubleTappedHandler(
    procedure
    begin
      // édition en place : cellule du premier clic
      if not FReadOnly and (FTapRow >= 0) and (FTapCol >= 0) and (FTapCol <= High(FShown)) and
        (FShown[FTapCol].Kind <> ckCheck) then
        EditCell(FTapRow, FShown[FTapCol]);
      DblClick;
    end, Alive));
  // F2 : édition de la cellule courante
  (ListView as IUIElement).add_KeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      GridKeyDown(E);
    end, Alive));
  (ListView as IUIElement).add_Tapped(TWUIGridTappedHandler.Create(
    procedure(E: Input_ITappedRoutedEventArgs)
    begin
      CellTapped(E);
    end, Alive));
  (ListView as IListViewBase).add_ContainerContentChanging(TWUIGridContainerHandler.Create(
    procedure(Args: IContainerContentChangingEventArgs)
    begin
      ContainerChanging(Args);
    end, Alive));
  // glisser-déposer de lignes
  (ListView as IListViewBase).CanDragItems := FDragRows;
  (ListView as IUIElement).AllowDrop := FAcceptRows;
  (ListView as IListViewBase).add_DragItemsStarting(TWUIGridDragStartHandler.Create(
    procedure(E: IDragItemsStartingEventArgs)
    begin
      RowsDragStarting(E);
    end, Alive));
  (ListView as IListViewBase).add_DragItemsCompleted(TWUIGridDragDoneHandler.Create(
    procedure
    begin
      if GGridDragSource = Self then
        GGridDragSource := nil;
    end, Alive));
  (ListView as IUIElement).add_DragOver(TWUIGridDragHandler.Create(
    procedure(E: IDragEventArgs)
    begin
      RowsDragOver(E);
    end, Alive));
  (ListView as IUIElement).add_Drop(TWUIGridDragHandler.Create(
    procedure(E: IDragEventArgs)
    begin
      RowsDropped(E);
    end, Alive));
  // clic droit : la ligne sous la souris est sélectionnée avant le menu contextuel
  (ListView as IUIElement).add_ContextRequested(TWUIGridContextHandler.Create(
    procedure(E: Input_IContextRequestedEventArgs)
    begin
      RowsContextRequested(E);
    end, Alive));
  (ListView as IUIElement).add_DragLeave(TWUIGridDragHandler.Create(
    procedure(E: IDragEventArgs)
    begin
      ShowDropMark(-1);
    end, Alive));
  // trait d'insertion (dans la ligne de la ListView, au-dessus d'elle)
  FDropMark := nil;
  if FAcceptRows then
  begin
    FDropMark := WUILoadXaml('<Rectangle ' + WUI_XMLNS +
      ' Grid.Row="1" Height="2" VerticalAlignment="Top" HorizontalAlignment="Stretch"' +
      ' IsHitTestVisible="False" Visibility="Collapsed" Fill="{ThemeResource TextFillColorPrimaryBrush}"/>')
      as IUIElement;
    (((Peer as IContentControl).Content as IPanel).Children as IVector_1__IUIElement).Append(FDropMark);
  end;
  // colonnes figées : suivent le défilement horizontal, image par image (ViewChanging)
  // et à la fin (ViewChanged)
  if FFrozen > 0 then
  begin
    (Peer as IScrollViewer).add_ViewChanging(TWUIGridViewChangingHandler.Create(
      procedure(Args: IScrollViewerViewChangingEventArgs)
      begin
        ScrollChanged(Args.NextView.HorizontalOffset);
      end, Alive));
    (Peer as IScrollViewer).add_ViewChanged(TWUIGridViewChangedHandler.Create(
      procedure
      begin
        ScrollChanged((Peer as IScrollViewer).HorizontalOffset);
      end, Alive));
  end;
  // TextHints : un gestionnaire IsTextTrimmedChanged partagé par les cellules de texte
  // (posé à leur première réalisation, FillContainer)
  if FTextHints then
    FTrimHandler := TWUIGridTrimHandler.Create(
      procedure(Block: ITextBlock)
      begin
        TextTrimmedChanged(Block);
      end, Alive)
  else
    FTrimHandler := nil;
  // tri d'une disposition en attente, regroupement : DataSet trié puis lignes lues
  if not ApplyPendingSort then
  begin
    UpdateTitles;
    ReloadAll;
  end;
end;

procedure TWUIDataGrid.DetachPeer;
begin
  // saisie en cours : la liste disparaît, le TextBox avec elle
  FEditor := nil;
  FEditCells := nil;
  FEditCell := nil;
  FEditContainer := nil;
  FEditMark := nil;
  FCheckCell := nil;
  // sélection multiple gardée pour la liste recréée (RecreatePeer : largeur de
  // colonne, densité…) : resélectionnée par Reload
  FSelMarks := nil;
  if FMultiSelect and (FRows <> nil) and (FBookmarks <> nil) then
    try
      SaveSelection;
    except
      FSelMarks := nil;   // liste déjà détruite
    end;
  FDragCol := -1;
  FTrimHandler := nil;
  FDropMark := nil;
  FEmptyPanel := nil;
  FFooter := nil;
  FGroupSource := nil;
  FMoveMark := nil;
  FFlyout := nil;
  FFlyList := nil;
  FFlySearch := nil;
  FFlyAll := nil;
  FMoveCol := -1;
  FHeaderDown := -1;
  for var B := False to True do
    for var T := Low(TWUIGridCellTone) to High(TWUIGridCellTone) do
      FToneStyles[B, T] := nil;
  // liste recréée pendant un glisser : la source est oubliée (DragItemsCompleted ne
  // viendra plus)
  if GGridDragSource = Self then
    GGridDragSource := nil;
  ClearBookmarks;
  // la collection garde les gestionnaires VectorChanged de la ListView : cycle à
  // couper pour que la ListView et ses conteneurs soient libérés
  if FRows <> nil then
  begin
    TWUIGridRows(FRows).FHandlers := nil;
    TWUIGridRows(FRows).FTokens := nil;
  end;
  FRows := nil;
  FRowsIntf := nil;
  inherited;
end;

procedure TWUIDataGrid.ClearBookmarks;
begin
  if FBookmarks <> nil then
    FBookmarks.Clear;
end;

// Champs des colonnes affichées, cherchés une fois par chargement (nil : absent)
function TWUIDataGrid.ShownFields(const DS: TDataSet): TArray<TField>;
begin
  SetLength(Result, Length(FShown));
  for var I := 0 to High(FShown) do
    Result[I] := DS.FindField(FShown[I].FieldName);
end;

// Textes et images de l'enregistrement courant, rangés dans la ligne AIndex de ARows
// Cellule ckCheck : état (#1 coché, #2 non coché, #3 vide) suivi du texte du champ
// (nom accessible de la ligne)
function CheckText(F: TField): string;
begin
  if (F = nil) or F.IsNull then
    Exit(#3);
  try
    if F.AsBoolean then
      Result := #1 + F.DisplayText
    else
      Result := #2 + F.DisplayText;
  except
    Result := #3 + F.DisplayText;   // champ non booléen
  end;
end;

procedure TWUIDataGrid.FillRow(ARows: TObject; AIndex: Integer; const DS: TDataSet; const Fields: TArray<TField>);
var
  Rows: TWUIGridRows;
  Img: IInspectable;
  Hint: string;
  P: Integer;
begin
  Rows := TWUIGridRows(ARows);
  P := AIndex * Rows.FCols;
  for var I := 0 to High(FShown) do
  begin
    if P + I < Length(Rows.FStyles) then
      if Assigned(FOnGetCellStyle) then
      begin
        var St := Default(TWUIGridCellStyle);
        St.TextColor := clNone;
        St.Background := clNone;
        FOnGetCellStyle(Self, FShown[I], Fields[I], St);
        Rows.FStyles[P + I] := PackStyle(St);
      end
      else
        Rows.FStyles[P + I] := 0;
    if FShown[I].Kind = ckCheck then
      Rows.FTexts[P + I] := CheckText(Fields[I])
    else if FShown[I].Kind <> ckText then
    begin
      Img := nil;
      Hint := '';
      if Assigned(FOnGetCellImage) then
        FOnGetCellImage(Self, FShown[I], Fields[I], Img, Hint);
      Rows.FImages[P + I] := Img;
      Rows.FHints[P + I] := Hint;
    end
    else if Fields[I] <> nil then
      Rows.FTexts[P + I] := Fields[I].DisplayText
    else
      Rows.FTexts[P + I] := '';
  end;
end;

// Réalisation d'une ligne : ses cellules sont remplies depuis les tableaux Delphi.
// Handled : WinUI n'a pas de liaison à faire.
procedure TWUIDataGrid.ContainerChanging(const Args: IContainerContentChangingEventArgs);
begin
  // ligne éditée recyclée (défilement) : le TextBox quitte le conteneur, qui va
  // servir à une autre ligne ; la saisie est enregistrée ensuite
  if (FEditor <> nil) and not FCommitting and (FEditContainer <> nil) and
    ((Args.ItemContainer as IInterface) = FEditContainer) then
  begin
    var Mark := FEditMark;
    var Col := FEditCol;
    var Old := FEditOld;
    var Txt := EditorText;
    RemoveEditor;
    if Txt <> Old then
      WUIRunLater(
        procedure
        var
          Err: string;
        begin
          if not CommitValue(Mark, Col, Txt, Err) then
            ShowCellError(Err);
        end, Alive);
  end;
  if Args.InRecycleQueue then
    Exit;
  // ligne : son objet connaît sa place (liste groupée comprise)
  var Idx := Args.ItemIndex;
  var Row: IWUIGridRow;
  if Supports(Args.Item, IWUIGridRow, Row) then
    Idx := Row.RowIndex;
  FillContainer(Args.ItemContainer, Idx);
  Args.Handled := True;
  // par pages : dernières lignes chargées réalisées, la page suivante est lue ensuite
  if FMoreRows and not FLoadQueued and
    (Idx >= FBookmarks.Count - Max(10, FPageSize div 4)) then
  begin
    FLoadQueued := True;
    WUIRunLater(
      procedure
      begin
        FLoadQueued := False;
        LoadMore;
      end, Alive);
  end;
end;

procedure TWUIDataGrid.FillContainer(const Container: IInspectable; AIndex: Integer);
var
  Rows: TWUIGridRows;
  Root: IUIElement;
  Cells: IVector_1__IUIElement;
  Cell: IUIElement;
  P: Integer;
  Hint: string;
  Brush: IBrush;
  Src: Winapi.Microsoft.UI.Xaml.Media.IImageSource;
  Block: ITextBlock;
  FE: IFrameworkElement;
  BackBase: Integer;
begin
  Rows := TWUIGridRows(FRows);
  if (Rows = nil) or (Container = nil) or (AIndex < 0) or (AIndex >= Rows.FCount) then
    Exit;
  Root := (Container as IContentControl).ContentTemplateRoot;
  if Root = nil then
    Exit;
  Cells := (Root as IPanel).Children as IVector_1__IUIElement;
  P := AIndex * Rows.FCols;
  // fonds de cellule (OnGetCellStyle) : après les cellules et les traits
  BackBase := -1;
  if FStyled then
  begin
    BackBase := Length(FShown);
    if FGridLines then
      Inc(BackBase, Length(FShown) + 1);
    if BackBase + Length(FShown) > Integer(Cells.Size) then
      BackBase := -1;
  end;
  for var I := 0 to Min(High(FShown), Integer(Cells.Size) - 1) do
  begin
    Cell := Cells.GetAt(I);
    if BackBase >= 0 then
    begin
      var St: Cardinal := 0;
      if P + I < Length(Rows.FStyles) then
        St := Rows.FStyles[P + I];
      ApplyCellStyle(Cell, Cells.GetAt(BackBase + I), FShown[I].Kind = ckText, St);
    end;
    if FShown[I].Kind = ckCheck then
    begin
      var T := Rows.FTexts[P + I];
      if (T <> '') and (T[1] = #1) then
        (Cell as Primitives_IToggleButton).IsChecked := TPropertyValue.CreateBoolean(True) as IReference_1__Boolean
      else if (T <> '') and (T[1] = #2) then
        (Cell as Primitives_IToggleButton).IsChecked := TPropertyValue.CreateBoolean(False) as IReference_1__Boolean
      else
        (Cell as Primitives_IToggleButton).IsChecked := nil;
    end
    else if FShown[I].Kind <> ckText then
    begin
      // image (ou pinceau) absente ou d'un autre type : rien (pas d'exception par
      // ligne réalisée) ; infobulle et nom accessible : Hint
      if FShown[I].Kind = ckBar then
      begin
        if not Supports(Rows.FImages[P + I], IBrush, Brush) then
          Brush := nil;
        (Cell as IBorder).Background := Brush;
      end
      else
      begin
        if not Supports(Rows.FImages[P + I], Winapi.Microsoft.UI.Xaml.Media.IImageSource, Src) then
          Src := nil;
        (Cell as IImage).Source := Src;
      end;
      Hint := Rows.FHints[P + I];
      if Hint <> '' then
        TToolTipService.SetToolTip(Cell as IDependencyObject, WUIBoxString(Hint))
      else
        TToolTipService.SetToolTip(Cell as IDependencyObject, nil);
      TAutomation_AutomationProperties.SetName(Cell as IDependencyObject, TWindowsString(Hint));
    end
    else
    begin
      Block := Cell as ITextBlock;
      SetBlockText(Block, Rows.FTexts[P + I]);
      // TextHints : infobulle seulement si le texte est tronqué, posée ou retirée par
      // IsTextTrimmedChanged (natif) après la mise en page. Gestionnaire posé une fois
      // par cellule (Tag : déjà fait) ; cellule recyclée déjà tronquée : l'infobulle
      // prend tout de suite le texte de sa nouvelle ligne.
      if FTrimHandler <> nil then
      begin
        FE := Cell as IFrameworkElement;
        if FE.Tag = nil then
        begin
          Block.add_IsTextTrimmedChanged(FTrimHandler);
          FE.Tag := WUIBoxString('WUIGridTrim');
        end
        else if Block.IsTextTrimmed then
        begin
          if Rows.FTexts[P + I] <> '' then
            TToolTipService.SetToolTip(Cell as IDependencyObject, WUIBoxString(Rows.FTexts[P + I]))
          else
            TToolTipService.SetToolTip(Cell as IDependencyObject, nil);
        end;
      end;
    end;
  end;
  // colonnes figées : ligne (nouvelle ou recyclée) au défilement en cours
  if FFrozen > 0 then
    FreezeRow(Root, True);
end;

// Texte d'une cellule tronqué ou non (IsTextTrimmedChanged, TextHints) : infobulle
// avec son texte complet, ou aucune
procedure TWUIDataGrid.TextTrimmedChanged(const Block: ITextBlock);
var
  H: HSTRING;
  S: string;
begin
  if Block = nil then
    Exit;
  S := '';
  if Block.IsTextTrimmed then
  begin
    // HSTRING renvoyé : à libérer
    H := Block.Text;
    S := TWindowsString.HStringToString(H);
    WindowsDeleteString(H);
  end;
  if S <> '' then
    TToolTipService.SetToolTip(Block as IDependencyObject, WUIBoxString(S))
  else
    TToolTipService.SetToolTip(Block as IDependencyObject, nil);
end;

procedure TWUIDataGrid.Reload;
var
  DS: TDataSet;
  Rows: TWUIGridRows;
  RowsIntf: IInterface;
  Fields: TArray<TField>;
  Current, BM: TBookmark;
  Selected, N, Prev, Target: Integer;
  HasImages: Boolean;
  Marks: TDictionary<string, Integer>;  // lignes à resélectionner (MultiSelect)
  SelIdx: TList<Integer>;
  // regroupement : première ligne, en-tête et totaux de chaque groupe
  GF: TField;
  Grouped: Boolean;
  GKey: string;
  GStart: Integer;
  GStarts: TArray<Integer>;
  GKeys, GHeads, GInfos: TArray<string>;
  Acc: TWUIGridAcc;

  procedure GroupDone(ACount: Integer);
  var
    Info, T: string;
  begin
    GStarts := GStarts + [GStart];
    GKeys := GKeys + [GKey];
    GHeads := GHeads + [GroupHeadText(GF, GKey, ACount)];
    Info := '';
    for var I := 0 to High(FShown) do
      if FShown[I].Aggregate <> gaNone then
      begin
        T := AggregateText(Fields[I], FShown[I].Aggregate, Acc.Value(I, FShown[I].Aggregate));
        if T = '' then
          Continue;
        if FShown[I].FooterText <> '' then
          T := FShown[I].FooterText + T
        else
          T := Format(XT(SGroupHead), [FShown[I].DisplayTitle, T]);
        if Info <> '' then
          Info := Info + '   ·   ';
        Info := Info + T;
      end;
    GInfos := GInfos + [Info];
  end;

begin
  if not IsLive or (FLoading > 0) then
    Exit;
  // rechargement complet (hors enregistrement de la saisie) : saisie abandonnée,
  // les conteneurs des lignes sont recréés
  if (FEditor <> nil) and not FCommitting then
    RemoveEditor;
  FNewRow := -1;
  Inc(FLoading);
  Inc(FSyncing);
  Marks := nil;
  SelIdx := nil;
  Prev := FBookmarks.Count;
  FMoreRows := False;
  Inc(ReloadCount);
  var T0 := TStopwatch.GetTimeStamp;
  try
    // sélection multiple : signets des lignes sélectionnées (pris ici, ou par
    // DetachPeer si la liste vient d'être recréée), resélectionnées après lecture,
    // comme TDBGrid.SelectedRows ; rien de tout cela sans MultiSelect
    if FMultiSelect and (FRows <> nil) then
      SaveSelection;
    if FMultiSelect and (Length(FSelMarks) > 0) then
    begin
      Marks := TDictionary<string, Integer>.Create(Length(FSelMarks));
      for var M in FSelMarks do
        Marks.AddOrSetValue(BookmarkKey(M), 0);
      SelIdx := TList<Integer>.Create;
    end;
    FSelMarks := nil;
    ClearBookmarks;
    // collection de la ListView : créée une fois par fiche WinUI
    if FRows = nil then
    begin
      FRows := TWUIGridRows.Create(Length(FShown));
      FRowsIntf := TWUIGridRows(FRows) as IInterface;
      (ListView as IItemsControl).ItemsSource := TWUIGridRows(FRows);
    end;
    // lignes lues dans une collection à part, transférées d'un bloc à la fin :
    // ni Clear d'une liste pleine, ni notification par ligne
    Rows := TWUIGridRows.Create(Length(FShown));
    RowsIntf := Rows as IInterface;
    Selected := -1;
    DS := DataSet;
    Grouped := False;
    GF := nil;
    if (DS <> nil) and DS.Active then
    begin
      Fields := ShownFields(DS);
      if FGroupField <> '' then
        GF := DS.FindField(FGroupField);
      Grouped := GF <> nil;
      GStart := 0;
      HasImages := False;
      for var Col in FShown do
        HasImages := HasImages or (Col.Kind in [ckImage, ckBar]);
      N := 0;
      DS.DisableControls;
      try
        Current := DS.GetBookmark;
        // par pages : au moins une page et les lignes déjà chargées, jusqu'au courant ;
        // groupée : tout (nombre de lignes et totaux des groupes)
        if (FPageSize > 0) and not Grouped then
          Target := Max(FPageSize, Prev)
        else
          Target := MaxInt;
        DS.First;
        while not DS.Eof do
        begin
          if (N >= Target) and ((Current = nil) or (Selected >= 0)) then
          begin
            FMoreRows := True;
            Break;
          end;
          BM := DS.GetBookmark;
          FBookmarks.Add(BM);
          if (Current <> nil) and (DS.CompareBookmarks(BM, Current) = 0) then
            Selected := N;
          if (Marks <> nil) and Marks.ContainsKey(BookmarkKey(BM)) then
            SelIdx.Add(N);
          if Grouped then
          begin
            var K := GF.DisplayText;
            if (N = 0) or (K <> GKey) then
            begin
              if N > 0 then
                GroupDone(N - GStart);
              GKey := K;
              GStart := N;
              Acc.Reset(Length(FShown));
            end;
            Acc.Add(FShown, Fields);
          end;
          Rows.Grow(N, HasImages);
          FillRow(Rows, N, DS, Fields);
          Inc(N);
          Rows.FCount := N;
          DS.Next;
        end;
        if Grouped and (N > 0) then
          GroupDone(N - GStart);
        if (Current <> nil) and DS.BookmarkValid(Current) then
          DS.GotoBookmark(Current)
        else
          DS.First;
        if FMoreRows then
          FTotal := DS.RecordCount
        else
          FTotal := N;
      finally
        DS.EnableControls;
      end;
      SetLength(Rows.FTexts, N * Rows.FCols);
      SetLength(Rows.FStyles, N * Rows.FCols);
      if HasImages then
      begin
        SetLength(Rows.FImages, N * Rows.FCols);
        SetLength(Rows.FHints, N * Rows.FCols);
      end;
    end;
    TWUIGridRows(FRows).TakeFrom(Rows);
    FGroupStarts := GStarts;
    FGroupKeys := GKeys;
    FGroupHeads := GHeads;
    FGroupInfos := GInfos;
    ShowGroups(Grouped);
    UpdateEmpty;
    QueueFooter;
    if (Selected < 0) and (FBookmarks.Count > 0) then
      Selected := 0;
    if (SelIdx <> nil) and (SelIdx.Count > 0) then
    begin
      SelectRows(SelIdx.ToArray);
      SelectRowLive(Selected, True);
    end
    else
      SelectRowLive(Selected);
  finally
    SelIdx.Free;
    Marks.Free;
    Dec(FSyncing);
    Dec(FLoading);
    Inc(ReloadTicks, TStopwatch.GetTimeStamp - T0);
  end;
end;

// Liste groupée (AGrouped) : CollectionViewSource dont chaque groupe est un PropertySet
// {Key, Info, Items} (comme le mode groupé de TWUIListView), Items : objets des lignes
// du groupe ; l'ordre à plat des groupes est celui des lignes (index inchangés pour la
// sélection et les conteneurs). Sinon : la collection des lignes, directement.
const
  GroupGlyph: array[Boolean] of string = (#$E70D, #$E76C);   // déplié, replié

procedure TWUIDataGrid.ShowGroups(AGrouped: Boolean);
var
  Rows: TWUIGridRows;
  Groups: TWUIObjectVector;
  Members: TWUIGridGroupItems;
  G: IInspectable;
  N: Integer;
begin
  Rows := TWUIGridRows(FRows);
  if not AGrouped then
  begin
    FGroupCount := 0;
    FGroupStarts := nil;
    FGroupItems := nil;
    FGroupSets := nil;
    UpdateGroupViews;
    if FGroupSource <> nil then
    begin
      FGroupSource := nil;
      (ListView as IItemsControl).ItemsSource := Rows;
    end;
    Exit;
  end;
  N := Length(FGroupStarts);
  FGroupCount := N;
  SetLength(FGroupFolded, N);
  SetLength(FGroupItems, N);
  SetLength(FGroupSets, N);
  Groups := TWUIObjectVector.Create;
  for var I := 0 to N - 1 do
  begin
    FGroupFolded[I] := FFolded.IndexOf(FGroupKeys[I]) >= 0;
    Members := TWUIGridGroupItems.Create;
    Members.FRows := Rows;
    Members.FKeep := Rows as IInterface;
    Members.FStart := FGroupStarts[I];
    Members.FCount := GroupEnd(I) - FGroupStarts[I];
    Members.FFolded := FGroupFolded[I];
    FGroupItems[I] := Members;
    G := WUINewPropertySet;
    WUIPropSet(G, 'Key', FGroupHeads[I]);
    WUIPropSetObj(G, 'Info', WUIBoxString(FGroupInfos[I]));   // même vide : clé liée
    WUIPropSet(G, 'Glyph', GroupGlyph[FGroupFolded[I]]);
    WUIPropSet(G, 'GroupIndex', IntToStr(I));
    WUIPropSetObj(G, 'Items', FGroupItems[I]);
    FGroupSets[I] := G;
    Groups.Append(G);
  end;
  UpdateGroupViews;
  if FGroupSource = nil then
  begin
    FGroupSource := TData_CollectionViewSource.Create;
    FGroupSource.IsSourceGrouped := True;
    FGroupSource.ItemsPath := TPropertyPath.CreateInstance(TWindowsString('[Items]'));
  end;
  // une nouvelle Source donne une nouvelle vue : la ListView garderait l'ancienne
  // (lignes affichées d'avant le tri)
  FGroupSource.Source := Groups;
  (ListView as IItemsControl).ItemsSource := FGroupSource.View;
end;

// Place de chaque groupe dans la liste affichée (groupes repliés : sans lignes)
procedure TWUIDataGrid.UpdateGroupViews;
var
  V: Integer;
begin
  SetLength(FGroupViews, Length(FGroupStarts));
  SetLength(FGroupFolded, Length(FGroupStarts));
  FAnyFolded := False;
  V := 0;
  for var I := 0 to High(FGroupStarts) do
  begin
    FGroupViews[I] := V;
    if FGroupFolded[I] then
      FAnyFolded := True
    else
      Inc(V, GroupEnd(I) - FGroupStarts[I]);
  end;
end;

// Ligne qui suit la dernière du groupe
function TWUIDataGrid.GroupEnd(AGroup: Integer): Integer;
begin
  if AGroup < High(FGroupStarts) then
    Result := FGroupStarts[AGroup + 1]
  else if FRows <> nil then
    Result := TWUIGridRows(FRows).FCount
  else
    Result := FBookmarks.Count;
end;

function TWUIDataGrid.GroupOfRow(ARow: Integer): Integer;
var
  Lo, Hi, M: Integer;
begin
  Result := -1;
  if (ARow < 0) or (FGroupSource = nil) then
    Exit;
  Lo := 0;
  Hi := High(FGroupStarts);
  while Lo <= Hi do
  begin
    M := (Lo + Hi) div 2;
    if FGroupStarts[M] <= ARow then
    begin
      Result := M;
      Lo := M + 1;
    end
    else
      Hi := M - 1;
  end;
end;

// Place de la ligne ARow dans la liste affichée ; -1 : ligne d'un groupe replié.
// Sans groupe replié : la même
function TWUIDataGrid.ViewIndex(ARow: Integer): Integer;
var
  G: Integer;
begin
  Result := ARow;
  if not FAnyFolded or (ARow < 0) then
    Exit;
  G := GroupOfRow(ARow);
  if G < 0 then
    Exit;
  if FGroupFolded[G] then
    Exit(-1);
  Result := FGroupViews[G] + ARow - FGroupStarts[G];
end;

// Ligne de la grille à la place AView de la liste affichée
function TWUIDataGrid.RowOfView(AView: Integer): Integer;
begin
  Result := AView;
  if not FAnyFolded or (AView < 0) then
    Exit;
  for var G := 0 to High(FGroupStarts) do
    if not FGroupFolded[G] and (AView >= FGroupViews[G]) and
      (AView < FGroupViews[G] + GroupEnd(G) - FGroupStarts[G]) then
      Exit(FGroupStarts[G] + AView - FGroupViews[G]);
  Result := -1;
end;

// Conteneur (ListViewItem) de la ligne ARow ; nil : non réalisée ou groupe replié
function TWUIDataGrid.RowContainer(ARow: Integer): IDependencyObject;
var
  V: Integer;
begin
  V := ViewIndex(ARow);
  if (V < 0) or not IsLive then
    Exit(nil);
  Result := (ListView as IItemContainerMapping).ContainerFromIndex(V);
end;

// Groupe dont l'en-tête contient AElement (contexte de données : PropertySet du
// groupe) ; -1 : ailleurs
function TWUIDataGrid.GroupOfElement(const AElement: IInspectable): Integer;
var
  FE: IFrameworkElement;
  Map: IMap_2__HSTRING__IInspectable;
begin
  Result := -1;
  if not Supports(AElement, IFrameworkElement, FE) or not Supports(FE.DataContext, IMap_2__HSTRING__IInspectable, Map) then
    Exit;
  if Map.HasKey(TWindowsString('GroupIndex')) then
    Result := StrToIntDef(WUIUnboxString(Map.Lookup(TWindowsString('GroupIndex'))), -1);
  if Result > High(FGroupStarts) then
    Result := -1;
end;

function TWUIDataGrid.GetGroupCollapsed(AIndex: Integer): Boolean;
begin
  Result := (AIndex >= 0) and (AIndex <= High(FGroupFolded)) and FGroupFolded[AIndex];
end;

// Groupe replié ou déplié : seules ses lignes quittent ou rejoignent la vue (Reset de
// sa collection) ; la ligne courante est resélectionnée quand elle réapparaît.
// Groupe replié depuis son en-tête collant (liste défilée dans le groupe) : la
// position de défilement tomberait dans le groupe suivant, le début du groupe est
// d'abord ramené en haut
procedure TWUIDataGrid.SetGroupCollapsed(AIndex: Integer; const Value: Boolean);
var
  I: Integer;
  Sticky: Boolean;
  Panel: IItemsStackPanel;
begin
  if (AIndex < 0) or (AIndex > High(FGroupFolded)) or (AIndex > High(FGroupItems)) or
    (FGroupFolded[AIndex] = Value) then
    Exit;
  if (FEditor <> nil) and (GroupOfRow(FEditRow) = AIndex) then
    EndEdit(True);
  Sticky := False;
  if Value and IsLive then
    try
      if Supports((ListView as IItemsControl).ItemsPanelRoot, IItemsStackPanel, Panel) then
      begin
        I := RowOfView(Panel.FirstVisibleIndex);
        Sticky := (GroupOfRow(I) = AIndex) and (I > FGroupStarts[AIndex]);
      end;
    except
      Sticky := False;
    end;
  FGroupFolded[AIndex] := Value;
  I := FFolded.IndexOf(FGroupKeys[AIndex]);
  if Value and (I < 0) then
    FFolded.Add(FGroupKeys[AIndex])
  else if not Value and (I >= 0) then
    FFolded.Delete(I);
  UpdateGroupViews;
  Inc(FSyncing);
  try
    // en-tête collant : première ligne du groupe amenée en haut (l'en-tête juste
    // au-dessus), le repli laisse alors l'en-tête à sa place
    if Sticky then
    begin
      (ListView as IListViewBase).ScrollIntoView(TWUIGridRows(FRows).GetAt(FGroupStarts[AIndex]),
        ScrollIntoViewAlignment.Leading);
      (ListView as IUIElement).UpdateLayout;
    end;
    TWUIGridGroupItems(FGroupItems[AIndex] as TObject).SetFolded(Value);
    WUIPropSet(FGroupSets[AIndex], 'Glyph', GroupGlyph[Value]);
    I := IndexOfCurrent;
    if not Value and (GroupOfRow(I) = AIndex) then
      SelectRowLive(I, True);
  finally
    Dec(FSyncing);
  end;
end;

procedure TWUIDataGrid.CollapseAllGroups;
begin
  for var I := 0 to High(FGroupFolded) do
    SetGroupCollapsed(I, True);
end;

procedure TWUIDataGrid.ExpandAllGroups;
begin
  for var I := 0 to High(FGroupFolded) do
    SetGroupCollapsed(I, False);
end;

// En-tête d'un groupe : titre de la colonne, valeur, nombre de lignes
function TWUIDataGrid.GroupHeadText(F: TField; const AKey: string; ACount: Integer): string;
var
  Title, V: string;
begin
  Title := F.DisplayLabel;
  for var Col in FShown do
    if SameText(Col.FieldName, F.FieldName) then
      Title := Col.DisplayTitle;
  V := AKey;
  if V = '' then
    V := XT(SBlanks);
  Result := Format(XT(SGroupHead), [Title, V]) + Format(' (%d)', [ACount]);
  if Assigned(FOnGetGroupText) then
    FOnGetGroupText(Self, AKey, ACount, Result);
end;

// Rechargement complet ; le suivi des opérations repart de zéro
procedure TWUIDataGrid.ReloadAll;
begin
  if not IsLive or (FLoading > 0) then
    Exit;
  Reload;
  FStale := False;
  FFilterSig := FilterSig(DataSet);
end;

function TWUIDataGrid.SameRecord(const DS: TDataSet; const A, B: TBookmark): Boolean;
begin
  Result := (A <> nil) and (B <> nil) and (DS.CompareBookmarks(A, B) = 0);
end;

// Ligne du curseur du DataSet : RecNo (vérifié par le signet) si le DataSet est
// séquencé, puis la dernière ligne connue et ses voisines (Next, Prior), enfin
// une recherche linéaire
function TWUIDataGrid.IndexOfCurrent: Integer;
var
  DS: TDataSet;
  BM: TBookmark;
  I: Integer;
begin
  Result := -1;
  DS := DataSet;
  if (DS = nil) or not DS.Active or DS.IsEmpty then
    Exit;
  BM := DS.GetBookmark;
  if BM = nil then
    Exit;
  if DS.IsSequenced then
  begin
    I := DS.RecNo - 1;
    if (I >= 0) and (I < FBookmarks.Count) and SameRecord(DS, FBookmarks[I], BM) then
      Exit(I);
  end;
  if FCurIdx >= 0 then
    for I := Max(0, FCurIdx - 1) to Min(FBookmarks.Count - 1, FCurIdx + 1) do
      if SameRecord(DS, FBookmarks[I], BM) then
        Exit(I);
  for I := 0 to FBookmarks.Count - 1 do
    if SameRecord(DS, FBookmarks[I], BM) then
      Exit(I);
end;

// Ligne AIndex relue depuis l'enregistrement courant ; réalisée : cellules à jour
procedure TWUIDataGrid.RefreshRowLive(AIndex: Integer; const DS: TDataSet);
begin
  FillRow(FRows, AIndex, DS, ShownFields(DS));
  FillContainer(RowContainer(AIndex), AIndex);
end;

// Enregistrement courant inséré en ligne AIndex (ItemInserted)
procedure TWUIDataGrid.InsertRowLive(AIndex: Integer; const DS: TDataSet);
var
  HasImages: Boolean;
begin
  HasImages := False;
  for var Col in FShown do
    HasImages := HasImages or (Col.Kind in [ckImage, ckBar]);
  TWUIGridRows(FRows).InsertRow(AIndex, HasImages);
  FillRow(FRows, AIndex, DS, ShownFields(DS));
  FBookmarks.Insert(AIndex, DS.GetBookmark);
  Inc(FSyncing);
  try
    TWUIGridRows(FRows).Notify(CollectionChange.ItemInserted, AIndex);
  finally
    Dec(FSyncing);
  end;
  UpdateEmpty;
end;

// Ligne AIndex retirée (ItemRemoved)
procedure TWUIDataGrid.RemoveRowLive(AIndex: Integer);
begin
  FBookmarks.Delete(AIndex);
  Inc(FSyncing);
  try
    TWUIGridRows(FRows).RemoveRow(AIndex);
  finally
    Dec(FSyncing);
  end;
  UpdateEmpty;
end;

// Mise à jour ciblée après une opération suivie (DataSet en consultation) ;
// False : cas non reconnu, à recharger. AFrom : état avant l'opération.
//  dsEdit   : Post ou Cancel d'une modification -> ligne remplie sur place,
//             déplacée (tri) ou retirée (sortie du filtre)
//  dsInsert : Post d'un ajout -> ligne insérée ; Cancel ou ajout hors filtre : rien
//  dsBrowse : Delete -> ligne retirée ; sinon simple déplacement du curseur (RecNo,
//             GotoBookmark, Locate, First, Last…), reconnu si le nombre de lignes
//             est inchangé et que l'enregistrement courant est à sa nouvelle place
//             dans la liste alors qu'il n'était pas déjà le courant : un tri, un
//             Refresh ou un Requery le font échouer
// Toujours vérifié à la fin : la ligne RecNo de la liste est l'enregistrement courant.
function TWUIDataGrid.SyncChange(const DS: TDataSet; AFrom: TDataSetState): Boolean;
var
  Cur: TBookmark;
  Count, Old, I, J: Integer;
  Keep, WasSel: Boolean;
begin
  Result := False;
  // Post, Cancel, Delete : sélection multiple gardée ; simple déplacement du curseur :
  // la ligne du curseur devient la sélection, comme DataScrolled
  Keep := True;
  // liste groupée : groupes (lignes, totaux) refaits par un rechargement
  if (FRows = nil) or (FGroupSource <> nil) or not DS.IsSequenced or (FilterSig(DS) <> FFilterSig) then
    Exit;
  Count := DS.RecordCount;
  // Old : total connu du DataSet ; lignes chargées : FBookmarks (début du DataSet,
  // tout sans PageSize)
  if FMoreRows then
    Old := FTotal
  else
    Old := FBookmarks.Count;
  if (Count <= 0) or DS.IsEmpty or (FBookmarks.Count <> TWUIGridRows(FRows).FCount) then
    Exit;
  Cur := DS.GetBookmark;
  J := DS.RecNo - 1;
  if (Cur = nil) or (J < 0) or (J >= Count) then
    Exit;
  case AFrom of
    dsEdit:
      begin
        I := FEditIdx;
        if (I < 0) or (I >= FBookmarks.Count) then
          Exit;
        if Count = Old then
        begin
          if not SameRecord(DS, FBookmarks[I], Cur) then
            Exit;
          if J = I then
            RefreshRowLive(J, DS)
          else
          begin
            // ligne déplacée (tri) : nouvel objet de ligne, resélectionné s'il l'était
            WasSel := FMultiSelect and IsRowSelected(I);
            RemoveRowLive(I);
            // déplacée au-delà des lignes chargées : lue avec la suite
            if J <= FBookmarks.Count then
            begin
              InsertRowLive(J, DS);
              if WasSel then
                SelectRows([J]);
            end;
          end;
        end
        else if (Count = Old - 1) and not SameRecord(DS, FBookmarks[I], Cur) and
          not DS.BookmarkValid(FBookmarks[I]) then
          RemoveRowLive(I)
        else
          Exit;
      end;
    dsInsert:
      if Count = Old + 1 then
      begin
        if J <= FBookmarks.Count then
          InsertRowLive(J, DS);
      end
      else if Count <> Old then
        Exit;
    dsBrowse:
      if Count = Old - 1 then
      begin
        // Delete : l'enregistrement supprimé était le courant
        I := FCurIdx;
        if (I < 0) or (I >= FBookmarks.Count) or DS.BookmarkValid(FBookmarks[I]) then
          Exit;
        RemoveRowLive(I);
      end
      else if (Count <> Old) or (J = FCurIdx) then
        Exit
      else
        Keep := False;
  else
    Exit;
  end;
  FTotal := Count;
  // curseur au-delà des lignes chargées : lecture jusqu'à lui
  if (J >= FBookmarks.Count) and FMoreRows then
    LoadRows(J, False);
  if (J >= FBookmarks.Count) or not SameRecord(DS, FBookmarks[J], Cur) then
    Exit;
  SelectRowLive(J, Keep);
  Result := True;
end;

// Transition d'état du DataSet (avant la notification) : retenue pour DataChanged
procedure TWUIDataGrid.StateChanging;
var
  DS: TDataSet;
begin
  DS := DataSet;
  if (DS = nil) or (DS.State = FLastState) then
    Exit;
  FFromState := FLastState;
  FLastState := DS.State;
  if DS.State = dsEdit then
    FEditIdx := IndexOfCurrent;
end;

// Sélection de la ligne du curseur, amenée à l'écran (ScrollIntoView : la
// collection connaît la position de chaque objet de ligne, IndexOf en O(1))
// AKeepSel : une sélection multiple (plus d'une ligne) est gardée telle quelle même
// si la ligne n'en fait pas partie (rechargement, Post, Delete)
procedure TWUIDataGrid.SelectRowLive(AIndex: Integer; AKeepSel: Boolean);
var
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
  Sel: Primitives_ISelector;
begin
  FCurIdx := AIndex;
  Inc(FSyncing);
  try
    Sel := ListView as Primitives_ISelector;
    // sélection multiple : la ligne active fait déjà partie de la sélection,
    // SelectedIndex la remplacerait par cette seule ligne. Ligne d'un groupe replié
    // (ViewIndex = -1) : aucune ligne sélectionnée
    if FSelectable and (RowOfView(Sel.SelectedIndex) <> AIndex) and not (FMultiSelect and
      (IsRowSelected(AIndex) or (AKeepSel and (GetSelCount > 1)))) then
      Sel.SelectedIndex := ViewIndex(AIndex);
    Vec := RowVector;
    if (Vec <> nil) and (AIndex >= 0) and (Cardinal(AIndex) < Vec.Size) then
      (ListView as IListViewBase).ScrollIntoView(Vec.GetAt(AIndex));
  finally
    Dec(FSyncing);
  end;
end;

// Ligne active d'une sélection étendue (MultiSelect) : SelectedIndex n'est que la
// première ligne sélectionnée, pas celle cliquée
//  1. ligne ayant le focus (clic, Ctrl / Maj + clic, clavier), si sélectionnée
//  2. une seule ligne ajoutée : celle cliquée
//  3. ligne active toujours sélectionnée (Ctrl + A, Ctrl + clic qui retire une autre
//     ligne) : curseur inchangé
//  4. dernière ligne ajoutée, sinon première ligne sélectionnée (-1 : aucune)
function TWUIDataGrid.ActiveRowOf(const Args: ISelectionChangedEventArgs): Integer;
var
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
  Added: Winapi.CommonTypes.IVector_1__IInspectable;
  Focused: IInspectable;
  D: IDependencyObject;
  Idx: Cardinal;
begin
  Vec := RowVector;
  if Vec = nil then
    Exit(-1);
  try
    Focused := TInput_FocusManager.GetFocusedElement((ListView as IUIElement).XamlRoot);
  except
    Focused := nil;   // pas encore de XamlRoot
  end;
  if Supports(Focused, IDependencyObject, D) then
  begin
    Result := RowOfView((ListView as IItemContainerMapping).IndexFromContainer(D));
    if (Result >= 0) and IsRowSelected(Result) then
      Exit;
  end;
  Added := nil;
  if Args <> nil then
    Added := Args.AddedItems;
  if (Added <> nil) and (Added.Size = 1) and Vec.IndexOf(Added.GetAt(0), Idx) then
    Exit(Integer(Idx));
  if (FCurIdx >= 0) and IsRowSelected(FCurIdx) then
    Exit(FCurIdx);
  if (Added <> nil) and (Added.Size > 0) and Vec.IndexOf(Added.GetAt(Added.Size - 1), Idx) then
    Exit(Integer(Idx));
  Result := RowOfView((ListView as Primitives_ISelector).SelectedIndex);
end;

procedure TWUIDataGrid.SelectionChangedLive(const Args: ISelectionChangedEventArgs);
var
  I: Integer;
  DS: TDataSet;
  Row: IInspectable;
  Idx: Cardinal;
  Same: Boolean;
begin
  if FSyncing > 0 then
    Exit;
  if FMultiSelect then
    I := ActiveRowOf(Args)
  else
    I := RowOfView((ListView as Primitives_ISelector).SelectedIndex);
  // ligne provisoire de l'ajout : pas d'enregistrement où aller
  if (FNewRow >= 0) and (I = FNewRow) then
    Exit;
  DS := DataSet;
  if (DS <> nil) and DS.Active and (I >= 0) and (I < FBookmarks.Count) then
  begin
    // MultiSelect, ligne active inchangée (Ctrl + clic sur une autre ligne, Ctrl + A) :
    // curseur laissé en place (ni GotoBookmark, ni détails rafraîchis)
    Same := FMultiSelect and (I = FCurIdx) and not (DS.State in dsEditModes);
    // saisie en cours : validée d'abord par le chemin normal (la ligne modifiée
    // peut changer de place), puis la ligne cliquée est retrouvée
    if DS.State in dsEditModes then
    begin
      Row := RowVector.GetAt(I);
      DS.CheckBrowseMode;
      if RowVector.IndexOf(Row, Idx) then
      begin
        I := Idx;
        SelectRowLive(I, True);
      end
      else
        I := -1;
    end;
    if (I >= 0) and (I < FBookmarks.Count) and not Same then
    begin
      Inc(FSyncing);
      try
        if DS.BookmarkValid(FBookmarks[I]) then
        begin
          DS.GotoBookmark(FBookmarks[I]);
          FCurIdx := I;
        end;
      finally
        Dec(FSyncing);
      end;
    end;
  end;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;
function TWUIDataGrid.GetRowCount: Integer;
begin
  Result := FBookmarks.Count;
end;

// Le mode de sélection est écrit dans le XAML : la liste est recréée
procedure TWUIDataGrid.SetCellFontSize(const Value: Integer);
begin
  if FCellFontSize = Value then
    Exit;
  FCellFontSize := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetCellHeight(const Value: Integer);
begin
  if FCellHeight = Value then
    Exit;
  FCellHeight := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetCellPadding(const Value: Integer);
begin
  if FCellPadding = Value then
    Exit;
  FCellPadding := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetImageSize(const Value: Integer);
begin
  if FImageSize = Value then
    Exit;
  FImageSize := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetTextLines(const Value: Integer);
begin
  if FTextLines = Max(1, Value) then
    Exit;
  FTextLines := Max(1, Value);
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetGridLines(const Value: Boolean);
begin
  if FGridLines = Value then
    Exit;
  FGridLines := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetFrozenColumns(const Value: Integer);
begin
  if (FFrozenColumns = Value) or (Value < 0) then
    Exit;
  FFrozenColumns := Value;
  ColumnsChanged;
end;

// Défilement horizontal de la grille (ScrollViewer racine) : AOffset, pendant le
// défilement (ViewChanging, image par image) et à la fin (ViewChanged)
procedure TWUIDataGrid.ScrollChanged(AOffset: Double);
begin
  if (FFrozen = 0) or (AOffset = FScrollX) then
    Exit;
  FScrollX := AOffset;
  ApplyFreeze;
end;

// Élément figé : décalé du défilement (TranslateTransform : le clic suit l'affichage)
procedure ShiftElement(const E: IUIElement; AX: Double);
var
  TT: ITranslateTransform;
begin
  if not Supports(E.RenderTransform, ITranslateTransform, TT) then
  begin
    if AX = 0 then
      Exit;
    TT := TTranslateTransform.Create;
    E.RenderTransform := TT as ITransform;
  end;
  if TT.X <> AX then
    TT.X := AX;
end;

// Élément d'une colonne qui défile : rogné à gauche de AFrom (ses coordonnées), la
// partie passée sous les colonnes figées ; AFrom <= 0 : entier
procedure ClipElement(const E: IUIElement; AFrom: Double);
var
  G: IRectangleGeometry;
  R: TRectF;
begin
  G := E.Clip;
  if AFrom <= 0 then
  begin
    if G <> nil then
      E.Clip := nil;
    Exit;
  end;
  if G = nil then
  begin
    G := TRectangleGeometry.Create;
    E.Clip := G;
  end;
  // Rect WinRT (X, Y, Width, Height) dans les champs de TRectF
  R.Left := AFrom;
  R.Top := -10000;
  R.Right := 100000;
  R.Bottom := 100000;
  G.Rect := R;
end;

// Panneau en colonnes (en-têtes, pied) : enfants d'une colonne figée décalés, ceux
// des autres rognés ; positions lues sur le panneau (Padding compris)
procedure TWUIDataGrid.FreezePanel(const APanel: IPanel);
var
  Kids: IVector_1__IUIElement;
  E: IUIElement;
  Col: Integer;
  Edge: Double;
begin
  if APanel = nil then
    Exit;
  Edge := (APanel as IGrid).Padding.Left + FColLeft[FFrozen] + FScrollX;
  Kids := APanel.Children as IVector_1__IUIElement;
  for var I := 0 to Integer(Kids.Size) - 1 do
  begin
    E := Kids.GetAt(I);
    if TGrid.GetColumnSpan(E as IFrameworkElement) > 1 then
      Continue;
    Col := TGrid.GetColumn(E as IFrameworkElement);
    if Col < FFrozen then
      ShiftElement(E, FScrollX)
    else
      ClipElement(E, Edge - E.ActualOffset.X);
  end;
end;

// Ligne (racine de son modèle) : mêmes règles que FreezePanel. Colonne et position de
// chaque enfant lues une fois (même modèle pour toutes les lignes) ; seuls les enfants
// des colonnes figées et de celles qui passent sous elles changent (AForce : tous,
// ligne réalisée à l'instant). Éditeur ajouté à la ligne : décalé s'il est figé.
procedure TWUIDataGrid.FreezeRow(const ARoot: IUIElement; AForce: Boolean);
var
  Kids: IVector_1__IUIElement;
  E: IUIElement;
  N, Col: Integer;
  Edge, ColEdge: Double;
begin
  if ARoot = nil then
    Exit;
  Kids := (ARoot as IPanel).Children as IVector_1__IUIElement;
  N := Integer(Kids.Size);
  if FRowChildCol = nil then
  begin
    SetLength(FRowChildCol, N);
    SetLength(FRowChildLeft, N);
    for var I := 0 to N - 1 do
    begin
      E := Kids.GetAt(I);
      if TGrid.GetColumnSpan(E as IFrameworkElement) > 1 then
        FRowChildCol[I] := -1
      else
        FRowChildCol[I] := TGrid.GetColumn(E as IFrameworkElement);
      FRowChildLeft[I] := -1;
    end;
  end;
  Edge := FColLeft[FFrozen] + FScrollX;
  for var I := 0 to N - 1 do
  begin
    E := Kids.GetAt(I);
    if I > High(FRowChildCol) then
    begin
      // éditeur de la saisie en cours
      if (E = FEditor) and (FEditCol >= 0) and (FEditCol < FFrozen) then
        ShiftElement(E, FScrollX);
      Continue;
    end;
    Col := FRowChildCol[I];
    if Col < 0 then
      Continue;
    if Col < FFrozen then
    begin
      ShiftElement(E, FScrollX);
      Continue;
    end;
    if (Col > High(FClipDirty)) or not (AForce or FClipDirty[Col]) then
      Continue;
    // position de l'enfant dans la ligne : la même pour toutes les lignes, lue sur la
    // première mise en page ; inconnue (ligne pas encore mise en page) : sa colonne
    if FRowChildLeft[I] < 0 then
      if (ARoot as IFrameworkElement).ActualWidth > 0 then
        FRowChildLeft[I] := E.ActualOffset.X;
    ColEdge := FRowChildLeft[I];
    if ColEdge < 0 then
      ColEdge := FColLeft[Col];
    ClipElement(E, Edge - ColEdge);
  end;
end;

// Toutes les parties de la grille suivent le défilement : en-têtes, pied, lignes
// réalisées, en-têtes de groupe (gardés visibles à gauche)
procedure TWUIDataGrid.ApplyFreeze;
var
  Panel: IPanel;
  Kids: IVector_1__IUIElement;
  C: IUIElement;
  Root: IUIElement;
  Edge: Double;
  Old: TArray<Integer>;
begin
  if (FFrozen = 0) or not IsLive then
    Exit;
  // état de chaque colonne qui défile : visible, en partie ou tout entière sous les
  // colonnes figées ; une colonne qui change d'état est refaite partout
  Old := Copy(FClipState);
  Edge := FColLeft[FFrozen] + FScrollX;
  for var I := FFrozen to High(FClipState) do
  begin
    if Edge <= FColLeft[I] then
      FClipState[I] := 0
    else if Edge >= FColLeft[I + 1] then
      FClipState[I] := 2
    else
      FClipState[I] := 1;
    FClipDirty[I] := (FClipState[I] = 1) or (FClipState[I] <> Old[I]);
  end;
  FreezePanel(HeaderPanel);
  if FFooter <> nil then
    FreezePanel(FFooter as IPanel);
  Panel := (ListView as IItemsControl).ItemsPanelRoot;
  if Panel <> nil then
  begin
    Kids := Panel.Children as IVector_1__IUIElement;
    for var I := 0 to Integer(Kids.Size) - 1 do
    begin
      C := Kids.GetAt(I);
      if not Supports(C, IContentControl) then
        Continue;
      Root := (C as IContentControl).ContentTemplateRoot;
      if Root = nil then
        Continue;
      if Supports(C, IListViewHeaderItem) then
        ShiftElement(Root, FScrollX)
      else
        FreezeRow(Root, False);
    end;
  end;
end;

// Colonne ACol amenée à droite des colonnes figées (saisie dans une cellule passée
// dessous) ; une colonne figée est toujours visible
procedure TWUIDataGrid.EnsureColumnVisible(ACol: Integer);
var
  SV: IScrollViewer;
  Target: Double;
begin
  if (FFrozen = 0) or (ACol < FFrozen) or (ACol > High(FShown)) or not IsLive then
    Exit;
  Target := FColLeft[ACol] - FColLeft[FFrozen];
  if Target >= FScrollX then
    Exit;
  SV := Peer as IScrollViewer;
  SV.ChangeView(TPropertyValue.CreateDouble(Target) as IReference_1__Double, nil, nil, True);
  ScrollChanged(Target);
end;

procedure TWUIDataGrid.SetDragRows(const Value: Boolean);
begin
  FDragRows := Value;
  if IsLive then
    (ListView as IListViewBase).CanDragItems := Value;
end;

procedure TWUIDataGrid.SetAcceptRows(const Value: Boolean);
begin
  FAcceptRows := Value;
  if IsLive then
    (ListView as IUIElement).AllowDrop := Value;
end;

// Début du glisser : lignes glissées (index dans la collection affichée), puis
// OnRowsDrag peut l'annuler. Le paquet ne sert qu'aux grilles de l'application.
procedure TWUIDataGrid.RowsDragStarting(const E: IDragItemsStartingEventArgs);
var
  Rows: TArray<Integer>;
  Idx: Cardinal;
  Allow: Boolean;
begin
  Rows := nil;
  if FRowsIntf <> nil then
    for var I := 0 to Integer(E.Items.Size) - 1 do
      if RowVector.IndexOf(E.Items.GetAt(I), Idx) then
        Rows := Rows + [Integer(Idx)];
  TArray.Sort<Integer>(Rows);
  Allow := FDragRows and (Rows <> nil);
  if Allow and Assigned(FOnRowsDrag) then
    FOnRowsDrag(Self, Rows, Allow);
  if not Allow then
  begin
    E.Cancel := True;
    Exit;
  end;
  FDraggedRows := Rows;
  GGridDragSource := Self;
  E.Data.RequestedOperation := DataPackageOperation.Copy;
  E.Data.SetText(TWindowsString(Name));
end;

procedure TWUIDataGrid.RowsDragOver(const E: IDragEventArgs);
var
  Row: Integer;
  Y: Double;
  Caption: string;
begin
  if not FAcceptRows or (GGridDragSource = nil) or not Assigned(FOnRowsDrop) then
  begin
    E.AcceptedOperation := DataPackageOperation.None;
    ShowDropMark(-1);
    Exit;
  end;
  E.AcceptedOperation := DataPackageOperation.Copy;
  Row := RowCount;
  Y := -1;
  try
    Row := InsertIndexAt(E, Y);
  except
  end;
  ShowDropMark(Y);
  Caption := FDropCaption;
  if Assigned(FOnDropCaption) then
    FOnDropCaption(Self, Row, Caption);
  if Caption <> '' then
    try
      E.DragUIOverride.Caption := TWindowsString(Caption);
    except
    end;
  E.Handled := True;
end;

// Position d'insertion sous la souris : avant la ligne dont la moitié haute est
// sous la souris, après si c'est la moitié basse. AY : ordonnée du trait dans la
// ListView (-1 : aucun). Seules les lignes réalisées (affichées) sont parcourues.
function TWUIDataGrid.InsertIndexAt(const E: IDragEventArgs; out AY: Double): Integer;
var
  LV: IUIElement;
  P, Top: TPointF;
  C: IInspectable;
  H, Bas: Double;
  Dernier: Integer;
begin
  AY := -1;
  Result := RowCount;
  if not IsLive then
    Exit;
  LV := ListView as IUIElement;
  P := E.GetPosition(LV);
  Dernier := -1;
  Bas := -1;
  for var I := 0 to RowCount - 1 do
  begin
    C := RowContainer(I);
    if C = nil then
      Continue;
    Top := (C as IUIElement).TransformToVisual(LV).TransformPoint(TPointF.Create(0, 0));
    H := (C as IFrameworkElement).ActualHeight;
    if P.Y < Top.Y + H / 2 then
    begin
      AY := Top.Y;
      Exit(I);
    end;
    Dernier := I;
    Bas := Top.Y + H;
  end;
  // sous la dernière ligne affichée
  if Dernier >= 0 then
  begin
    AY := Bas;
    Result := Dernier + 1;
  end;
end;

// Ligne réalisée qui contient l'ordonnée Y (repère de la ListView) ; -1 : aucune
function TWUIDataGrid.RowAtY(Y: Double): Integer;
var
  LV: IUIElement;
  C: IInspectable;
  Top: TPointF;
  H: Double;
begin
  Result := -1;
  if not IsLive then
    Exit;
  LV := ListView as IUIElement;
  for var I := 0 to RowCount - 1 do
  begin
    C := RowContainer(I);
    if C = nil then
      Continue;
    Top := (C as IUIElement).TransformToVisual(LV).TransformPoint(TPointF.Create(0, 0));
    H := (C as IFrameworkElement).ActualHeight;
    if (Y >= Top.Y) and (Y < Top.Y + H) then
      Exit(I);
  end;
end;

// Clic sur une cellule : ligne sous le point (RowAtY), puis colonne par les bornes des
// cellules de cette ligne (mêmes enfants que FShown, dans l'ordre). Signalé après la
// sélection native de la ligne (file du kit).
// Cellule sous le point P (coordonnées de la ListView) : ligne (RowAtY), puis colonne
// par les bornes des cellules de cette ligne (mêmes enfants que FShown, dans l'ordre)
function TWUIDataGrid.CellAt(const P: TPointF; out ARow, ACol: Integer): Boolean;
var
  LV: IUIElement;
  C: IInspectable;
  Root: IUIElement;
  Defs: IVector_1__IColumnDefinition;
  X, W: Double;
begin
  Result := False;
  ACol := -1;
  LV := ListView as IUIElement;
  ARow := RowAtY(P.Y);
  if ARow < 0 then
    Exit;
  C := RowContainer(ARow);
  if C = nil then
    Exit;
  Root := (C as IContentControl).ContentTemplateRoot;
  if Root = nil then
    Exit;
  // colonnes de la Grid de la ligne : toute la largeur de chaque cellule (le contenu,
  // texte court aligné à droite par exemple, n'en couvre qu'une partie)
  Defs := (Root as IGrid).ColumnDefinitions;
  X := Root.TransformToVisual(LV).TransformPoint(TPointF.Create(0, 0)).X;
  // colonnes figées : affichées décalées du défilement, au-dessus des autres
  if FFrozen > 0 then
  begin
    if P.X < X + FScrollX + FColLeft[FFrozen] then
    begin
      for var I := 0 to FFrozen - 1 do
        if (P.X >= X + FScrollX + FColLeft[I]) and (P.X < X + FScrollX + FColLeft[I + 1]) then
        begin
          ACol := I;
          Exit(True);
        end;
      Exit;
    end;
  end;
  for var I := 0 to Min(High(FShown), Integer(Defs.Size) - 1) do
  begin
    W := Defs.GetAt(I).ActualWidth;
    if (P.X >= X) and (P.X < X + W) then
    begin
      ACol := I;
      Exit(True);
    end;
    X := X + W;
  end;
end;

// Clic sur une cellule : signalé après la sélection native de la ligne (file du kit) ;
// cellule retenue pour le double-clic (édition en place)
procedure TWUIDataGrid.CellTapped(const E: Input_ITappedRoutedEventArgs);
var
  Row, ColIdx: Integer;
  Col: TWUIDataGridColumn;
begin
  FTapRow := -1;
  FTapCol := -1;
  // en-tête de groupe : replié ou déplié
  if (FGroupSource <> nil) and (E <> nil) then
  begin
    var G := GroupOfElement((E as IRoutedEventArgs).OriginalSource);
    if G >= 0 then
    begin
      E.Handled := True;
      SetGroupCollapsed(G, not FGroupFolded[G]);
      Exit;
    end;
  end;
  if (not Assigned(FOnCellClick) and FReadOnly) or not IsLive or (E = nil) then
    Exit;
  try
    if not CellAt(E.GetPosition(ListView as IUIElement), Row, ColIdx) then
      Exit;
  except
    Exit;
  end;
  FTapRow := Row;
  FTapCol := ColIdx;
  // case à cocher d'une grille modifiable : inversée après la sélection de la ligne
  if not FReadOnly and (FShown[ColIdx].Kind = ckCheck) and CanEditColumn(FShown[ColIdx]) then
  begin
    var Champ := FShown[ColIdx].FieldName;
    WUIRunLater(
      procedure
      begin
        if (ColIdx <= High(FShown)) and (FShown[ColIdx].FieldName = Champ) then
          ToggleCell(Row, ColIdx);
      end, Alive);
  end;
  if not Assigned(FOnCellClick) then
    Exit;
  Col := FShown[ColIdx];
  // colonne repérée par sa place et son champ : une colonne automatique peut être
  // régénérée (donc libérée) avant l'appel différé
  var Ligne := Row;
  var Auto := Col.Collection = FAutoColumns;
  var IdxCol := Col.Index;
  var Champ := Col.FieldName;
  WUIRunLater(
    procedure
    var
      Source: TWUIDataGridColumns;
    begin
      if not Assigned(FOnCellClick) then
        Exit;
      if Auto then
        Source := FAutoColumns
      else
        Source := FColumns;
      if (IdxCol >= Source.Count) or (Source[IdxCol].FieldName <> Champ) then
        Exit;
      FOnCellClick(Self, Ligne, Source[IdxCol]);
    end, Alive);
end;

// Clic droit : comme une liste Windows, la ligne sous la souris devient la ligne
// sélectionnée avant l'ouverture du menu contextuel (une ligne déjà sélectionnée
// garde la sélection multiple). Touche Menu (sans position) : sélection inchangée.
procedure TWUIDataGrid.RowsContextRequested(const E: Input_IContextRequestedEventArgs);
var
  P: TPointF;
  Row: Integer;
begin
  if not FSelectable or not IsLive then
    Exit;
  try
    if not E.TryGetPosition(ListView as IUIElement, P) then
      Exit;
    Row := RowAtY(P.Y);
  except
    Exit;
  end;
  if (Row < 0) or IsRowSelected(Row) then
    Exit;
  RowIndex := Row;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TWUIDataGrid.ShowDropMark(AY: Double);
var
  M: Thickness;
begin
  if FDropMark = nil then
    Exit;
  try
    if AY < 0 then
      FDropMark.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed)
    else
    begin
      M.Left := 0;
      M.Top := Max(0, AY - 1);
      M.Right := 0;
      M.Bottom := 0;
      (FDropMark as IFrameworkElement).Margin := M;
      FDropMark.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
    end;
  except
  end;
end;

// Dépôt : signalé après l'événement WinUI en cours (l'application peut ouvrir une
// boîte ou interroger la base)
procedure TWUIDataGrid.RowsDropped(const E: IDragEventArgs);
var
  Src: TWUIDataGrid;
  Y: Double;
begin
  Src := GGridDragSource;
  if not FAcceptRows or (Src = nil) or not Assigned(FOnRowsDrop) then
    Exit;
  ShowDropMark(-1);
  try
    FDropRow := InsertIndexAt(E, Y);
  except
    FDropRow := RowCount;
  end;
  E.AcceptedOperation := DataPackageOperation.Copy;
  E.Handled := True;
  GGridDragSource := nil;
  // file du kit (aussi traitée quand le kit est dans une DLL, contrairement à
  // TThread.ForceQueue) ; grille cible (Alive) et grille source encore vivantes
  var SrcAlive := Src.Alive;
  WUIRunLater(
    procedure
    begin
      // grille libérée entre-temps (fenêtre fermée) : rien
      if SrcAlive.IsAlive and Assigned(FOnRowsDrop) then
        FOnRowsDrop(Self, Src);
    end, Alive);
end;

procedure TWUIDataGrid.SetShowHeader(const Value: Boolean);
begin
  if FShowHeader = Value then
    Exit;
  FShowHeader := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetSelectable(const Value: Boolean);
begin
  if FSelectable = Value then
    Exit;
  FSelectable := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetTextHints(const Value: Boolean);
begin
  if FTextHints = Value then
    Exit;
  FTextHints := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetColumnResize(const Value: Boolean);
begin
  if FColumnResize = Value then
    Exit;
  FColumnResize := Value;
  ColumnsChanged;
end;

{ Redimensionnement des colonnes : la poignée capture le pointeur ; pendant le glissé,
  seule la colonne de l'en-tête suit ; au relâché, Column.Width (lignes refaites) }

// Poignée = Thumb natif : il capture le pointeur et donne le décalage (DragDelta) ;
// ses états visuels colorent le trait. Les closures ne capturent que ACol et la
// grille (capturer le Thumb ferait un cycle Thumb -> gestionnaire -> Thumb).
procedure TWUIDataGrid.AttachGrip(const AGrip: IUIElement; ACol: Integer);
var
  Thumb: Primitives_IThumb;
begin
  if not Supports(AGrip, Primitives_IThumb, Thumb) then
    Exit;
  Thumb.add_DragStarted(TWUIGridThumbStartedHandler.Create(
    procedure
    begin
      GripStarted(ACol);
    end, Alive));
  Thumb.add_DragDelta(TWUIGridThumbDeltaHandler.Create(
    procedure(AChange: Double)
    begin
      GripDelta(ACol, AChange);
    end, Alive));
  Thumb.add_DragCompleted(TWUIGridThumbCompletedHandler.Create(
    procedure
    begin
      GripDone(ACol);
    end, Alive));
  // double-clic : largeur ajustée au contenu, comme l'Explorateur
  AGrip.add_DoubleTapped(WUIDoubleTappedHandler(
    procedure
    begin
      if (ACol >= 0) and (ACol <= High(FShown)) then
        ApplyColumnWidth(ACol, FitWidth(ACol));
    end, Alive));
end;

procedure TWUIDataGrid.GripStarted(ACol: Integer);
begin
  if (ACol < 0) or (ACol > High(FShown)) then
    Exit;
  FDragCol := ACol;
  FDragX := 0;
  FDragStartW := FShown[ACol].Width;
  FDragW := FDragStartW;
end;

// AChange : déplacement du pointeur depuis le DragDelta précédent (cumulé dans
// FDragX), que le Thumb ait suivi le bord ou non (colonne élastique à gauche)
procedure TWUIDataGrid.GripDelta(ACol: Integer; AChange: Double);
var
  L: GridLength;
begin
  if FDragCol <> ACol then
    Exit;
  FDragX := FDragX + AChange;
  FDragW := Max(16, Round(FDragStartW + FDragX));
  L.Value := FDragW;
  L.GridUnitType := GridUnitType.Pixel;
  ((HeaderPanel as IGrid).ColumnDefinitions.GetAt(ACol) as IColumnDefinition).Width := L;
end;

// Fin du glissé : la nouvelle largeur refait la grille, hors du gestionnaire WinUI.
// La colonne est retrouvée par index et nom de champ, pas gardée : elle peut être
// libérée d'ici là (colonnes automatiques refaites par BuildAutoColumns).
procedure TWUIDataGrid.GripDone(ACol: Integer);
begin
  if (FDragCol <> ACol) or (ACol < 0) or (ACol > High(FShown)) then
    Exit;
  FDragCol := -1;
  ApplyColumnWidth(ACol, FDragW);
end;

// Nouvelle largeur de la colonne affichée ACol : la grille est refaite hors du
// gestionnaire WinUI. La colonne est retrouvée par index et nom de champ, pas gardée :
// elle peut être libérée d'ici là (colonnes automatiques refaites par BuildAutoColumns).
procedure TWUIDataGrid.ApplyColumnWidth(ACol, AWidth: Integer);
var
  Idx, W: Integer;
  ColName: string;
  Auto: Boolean;
  A: IWUIAlive;
begin
  if (ACol < 0) or (ACol > High(FShown)) or (FShown[ACol].Width <= 0) or
    (AWidth = FShown[ACol].Width) then
    Exit;
  SaveDefaultLayout;
  Idx := FShown[ACol].Index;
  ColName := FShown[ACol].FieldName;
  Auto := FShown[ACol].Collection = FAutoColumns;
  W := AWidth;
  A := Alive;
  // file du kit : aussi traitée quand le kit est dans une DLL (TThread.ForceQueue ne
  // l'est pas : la largeur n'était jamais appliquée dans une DLL, ex. DLL_FICHEMAT)
  WUIRunLater(
    procedure
    var
      Col: TWUIDataGridColumn;
    begin
      if not A.IsAlive then
        Exit;
      Col := nil;
      if Auto then
      begin
        // colonnes automatiques (collection sans propriétaire : pas de ColumnsChanged) :
        // largeur retenue par champ, relue par BuildAutoColumns ; grille refaite ici
        FAutoWidths.AddOrSetValue(ColName, W);
        ColumnsChanged;
        for var I := 0 to FAutoColumns.Count - 1 do
          if SameText(FAutoColumns[I].FieldName, ColName) then
          begin
            Col := FAutoColumns[I];
            Break;
          end;
        if (Col <> nil) and (Col.Width <> W) then
          Col.Width := W;   // grille non affichée : colonnes pas encore refaites
      end
      else if (Idx < FColumns.Count) and SameText(FColumns[Idx].FieldName, ColName) then
      begin
        Col := FColumns[Idx];
        Col.Width := W;   // Columns.Update -> ColumnsChanged
      end;
      if (Col <> nil) and Assigned(FOnColumnResized) then
        FOnColumnResized(Self, Col);
      LayoutChanged;
    end, A);
end;

// Largeur d'un texte à la police des cellules (ABold : en-tête, demi-gras) : un
// TextBlock hors de l'arbre, mesuré par WinUI
function TWUIDataGrid.MeasureText(const AText: string; ABold: Boolean): Double;
var
  Block: ITextBlock;
  W: Winapi.UI.Text.FontWeight;
  Sz: TSizeF;
begin
  Result := 0;
  if AText = '' then
    Exit;
  Block := Winapi.Microsoft.UI.Xaml.ControlsRT.TTextBlock.Create;
  if FCellFontSize > 0 then
    Block.FontSize := FCellFontSize;
  if ABold then
  begin
    W.Weight := 600;
    Block.put_FontWeight(W);
  end;
  SetBlockText(Block, AText);
  Sz.Width := Infinity;
  Sz.Height := Infinity;
  (Block as IUIElement).Measure(Sz);
  Result := (Block as IUIElement).DesiredSize.Width;
end;

// Largeur ajustée de la colonne affichée ACol : titre (avec la place de la flèche de
// tri) et textes des lignes chargées. Police proportionnelle : seuls les textes les
// plus longs (en caractères) sont mesurés.
function TWUIDataGrid.FitWidth(ACol: Integer): Integer;
const
  MaxMeasured = 40;
var
  Rows: TWUIGridRows;
  Col: TWUIDataGridColumn;
  MaxLen, Count: Integer;
  W: Double;
  T: string;
begin
  Col := FShown[ACol];
  W := MeasureText(Col.DisplayTitle + SortUp, True) + 2 * FCellPadding + 8;
  Rows := TWUIGridRows(FRows);
  if Rows <> nil then
    case Col.Kind of
      ckText:
        begin
          MaxLen := 0;
          for var R := 0 to Rows.FCount - 1 do
            MaxLen := Max(MaxLen, Length(Rows.FTexts[R * Rows.FCols + ACol]));
          Count := 0;
          for var R := 0 to Rows.FCount - 1 do
          begin
            T := Rows.FTexts[R * Rows.FCols + ACol];
            if (T <> '') and (Length(T) * 10 >= MaxLen * 7) then
            begin
              W := Max(W, MeasureText(T, False) + 2 * FCellPadding + 6);
              Inc(Count);
              if Count >= MaxMeasured then
                Break;
            end;
          end;
        end;
      ckCheck:
        W := Max(W, 20 + 2 * FCellPadding);
      ckImage:
        W := Max(W, FImageSize + 2 * FCellPadding);
      ckBar:
        W := Max(W, 4 + 2 * FCellPadding);
    end;
  Result := EnsureRange(Ceil(W), 40, 800);
end;

{ Colonnes réglées par l'utilisateur }

procedure TWUIDataGrid.SetColumnMenu(const Value: Boolean);
begin
  if FColumnMenu = Value then
    Exit;
  FColumnMenu := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.SetColumnMove(const Value: Boolean);
begin
  if FColumnMove = Value then
    Exit;
  FColumnMove := Value;
  ColumnsChanged;
end;

// Collection des colonnes : déclarées, sinon automatiques (masquées comprises)
function TWUIDataGrid.SourceColumns: TWUIDataGridColumns;
begin
  if FColumns.Count > 0 then
    Result := FColumns
  else
    Result := FAutoColumns;
end;

// Disposition d'origine, prise avant le premier réglage de l'utilisateur
procedure TWUIDataGrid.SaveDefaultLayout;
begin
  if FDefaultLayout = '' then
    FDefaultLayout := GetLayout;
end;

procedure TWUIDataGrid.LayoutChanged;
begin
  if Assigned(FOnLayoutChanged) then
    FOnLayoutChanged(Self);
end;

// Menu natif de l'en-tête ACol (MenuFlyout) : largeur, déplacement, colonnes affichées
procedure TWUIDataGrid.ShowColumnMenu(ACol: Integer);
var
  SB: TStringBuilder;
  Src: TWUIDataGridColumns;
  Flyout: IInspectable;
  Items: IVector_1__IMenuFlyoutItemBase;
  Shown, N: Integer;
  Actions: TArray<TProc>;
  A: IWUIAlive;

  procedure AddItem(const AText, AGlyph: string; AEnabled: Boolean; const AProc: TProc);
  begin
    SB.Append('<MenuFlyoutItem Text="').Append(WUIXmlEscape(AText)).Append('" IsEnabled="')
      .Append(BoolXaml(AEnabled)).Append('">');
    if AGlyph <> '' then
      SB.Append('<MenuFlyoutItem.Icon><FontIcon Glyph="').Append(AGlyph).Append('"/></MenuFlyoutItem.Icon>');
    SB.Append('</MenuFlyoutItem>');
    Actions := Actions + [AProc];
  end;

  // action du menu lancée après sa fermeture : la grille peut être refaite. Une
  // fonction par closure : les variables d'une boucle seraient partagées
  function Later(const AProc: TProc; const AAlive: IWUIAlive): TProc;
  begin
    Result :=
      procedure
      begin
        WUIRunLater(AProc, AAlive);
      end;
  end;

  function ToggleLater(AIndex: Integer; const AAlive: IWUIAlive): TProc;
  begin
    Result :=
      procedure
      begin
        WUIRunLater(
          procedure
          begin
            ToggleColumn(AIndex);
          end, AAlive);
      end;
  end;

begin
  if (ACol < 0) or (ACol > High(FShown)) or not IsLive then
    Exit;
  SaveDefaultLayout;
  Src := SourceColumns;
  Shown := Length(FShown);
  A := Alive;
  Actions := nil;
  SB := TStringBuilder.Create;
  try
    SB.Append('<MenuFlyout ' + WUI_XMLNS + '>');
    var C := FShown[ACol];
    AddItem(XT(SFitColumn), '&#xE9A6;', C.Width > 0,
      procedure
      begin
        AutoFitColumn(C);
      end);
    AddItem(XT(SFitAll), '', True,
      procedure
      begin
        AutoFitColumns;
      end);
    // tri et regroupement sur le champ de la colonne
    if FTitleSort and not Assigned(FOnTitleClick) and (C.FieldName <> '') then
    begin
      var F := C.FieldName;
      SB.Append('<MenuFlyoutSeparator/>');
      Actions := Actions + [nil];
      AddItem(XT(SSortAsc), '&#xE74A;', True,
        procedure
        begin
          SortBy(F, False);
          LayoutChanged;
        end);
      AddItem(XT(SSortDesc), '&#xE74B;', True,
        procedure
        begin
          SortBy(F, True);
          LayoutChanged;
        end);
      AddItem(XT(SClearSort), '', Length(FSortKeys) > 0,
        procedure
        begin
          SortBy('', False);
          LayoutChanged;
        end);
      AddItem(XT(SGroupBy), '&#xE8A9;', (C.Kind in [ckText, ckCheck]) and not SameText(F, FGroupField),
        procedure
        begin
          GroupBy(F, False);
          LayoutChanged;
        end);
      if FGroupField <> '' then
      begin
        AddItem(XT(SUngroup), '', True,
          procedure
          begin
            GroupBy('', False);
            LayoutChanged;
          end);
        AddItem(XT(SCollapseAll), '&#xE76C;', FGroupCount > 0,
          procedure
          begin
            CollapseAllGroups;
          end);
        AddItem(XT(SExpandAll), '&#xE70D;', FAnyFolded,
          procedure
          begin
            ExpandAllGroups;
          end);
      end;
    end;
    if FColumnMove then
    begin
      SB.Append('<MenuFlyoutSeparator/>');
      Actions := Actions + [nil];
      AddItem(XT(SMoveLeft), '&#xE72B;', ACol > 0,
        procedure
        begin
          MoveColumn(ACol, ACol - 1);
        end);
      AddItem(XT(SMoveRight), '&#xE72A;', ACol < Shown - 1,
        procedure
        begin
          MoveColumn(ACol, ACol + 1);
        end);
    end;
    // colonnes figées : grille qui défile en largeur (toutes les colonnes en pixels)
    var AllFixed := Shown > 1;
    for var K := 0 to Shown - 1 do
      AllFixed := AllFixed and (FShown[K].Width > 0);
    if AllFixed then
    begin
      SB.Append('<MenuFlyoutSeparator/>');
      Actions := Actions + [nil];
      AddItem(XT(SFreezeTo), '&#xE718;', (ACol < Shown - 1) and (FFrozenColumns <> ACol + 1),
        procedure
        begin
          FrozenColumns := ACol + 1;
          LayoutChanged;
        end);
      if FFrozenColumns > 0 then
        AddItem(XT(SUnfreeze), '&#xE77A;', True,
          procedure
          begin
            FrozenColumns := 0;
            LayoutChanged;
          end);
    end;
    // une case par colonne ; la dernière colonne affichée ne peut pas être masquée
    SB.Append('<MenuFlyoutSeparator/>');
    Actions := Actions + [nil];
    SB.Append('<MenuFlyoutSubItem Text="').Append(WUIXmlEscape(XT(SColumns))).Append('">');
    for var I := 0 to Src.Count - 1 do
      SB.Append('<ToggleMenuFlyoutItem Text="').Append(WUIXmlEscape(Src[I].DisplayTitle))
        .Append('" IsChecked="').Append(BoolXaml(Src[I].Visible)).Append('" IsEnabled="')
        .Append(BoolXaml(not Src[I].Visible or (Shown > 1))).Append('"/>');
    SB.Append('</MenuFlyoutSubItem>');
    Actions := Actions + [nil];
    AddItem(XT(SResetLayout), '&#xE777;', FDefaultLayout <> GetLayout,
      procedure
      begin
        ResetLayout;
      end);
    if FFilters.Count > 0 then
      AddItem(XT(SClearFilters), '&#xE894;', True,
        procedure
        begin
          ClearFilters;
        end);
    SB.Append('</MenuFlyout>');
    Flyout := WUILoadXaml(SB.ToString);
  finally
    SB.Free;
  end;
  // éléments natifs dans l'ordre du XAML : actions par position ; cases du sous-menu
  Items := (Flyout as IMenuFlyout).Items;
  N := Min(Length(Actions), Integer(Items.Size));
  for var I := 0 to N - 1 do
  begin
    var Item: IMenuFlyoutItem;
    if Assigned(Actions[I]) and Supports(Items.GetAt(I), IMenuFlyoutItem, Item) then
      Item.add_Click(TWUIRoutedHandler.Create(Later(Actions[I], A), A));
    var Sub: IMenuFlyoutSubItem;
    if Supports(Items.GetAt(I), IMenuFlyoutSubItem, Sub) then
      for var K := 0 to Integer(Sub.Items.Size) - 1 do
        (Sub.Items.GetAt(K) as IMenuFlyoutItem).add_Click(TWUIRoutedHandler.Create(ToggleLater(K, A), A));
  end;
  var Buttons := HeaderPanel.Children as IVector_1__IUIElement;
  (Flyout as Primitives_IFlyoutBase).ShowAt(Buttons.GetAt(ACol) as IFrameworkElement);
end;

function TWUIDataGrid.HeaderMenuProc(ACol: Integer): TProc<Input_IContextRequestedEventArgs>;
begin
  Result :=
    procedure(E: Input_IContextRequestedEventArgs)
    begin
      E.Handled := True;
      ShowColumnMenu(ACol);
    end;
end;

function TWUIDataGrid.HeaderDragProc(ACol: Integer): TProc<IDragStartingEventArgs>;
begin
  Result :=
    procedure(E: IDragStartingEventArgs)
    begin
      FMoveCol := ACol;
      E.Data.RequestedOperation := DataPackageOperation.Move;
      E.Data.SetText(TWindowsString(FShown[ACol].DisplayTitle()));
    end;
end;

function TWUIDataGrid.HeaderMoveProc(ACol: Integer): TProc<Input_IPointerRoutedEventArgs>;
begin
  Result :=
    procedure(E: Input_IPointerRoutedEventArgs)
    var
      Pt: IPointerPoint;
      Btn: IUIElement;
    begin
      if (ACol < 0) or (ACol > High(FShown)) then
        Exit;
      Pt := E.GetCurrentPoint(HeaderPanel as IUIElement);
      if not Pt.Properties.IsLeftButtonPressed then
      begin
        FHeaderDown := -1;
        Exit;
      end;
      if FHeaderDown <> ACol then
      begin
        FHeaderDown := ACol;
        FHeaderDownX := Pt.Position.X;
        Exit;
      end;
      if (FMoveCol < 0) and (Abs(Pt.Position.X - FHeaderDownX) > 8) then
      begin
        FHeaderDown := -1;
        Btn := (HeaderPanel.Children as IVector_1__IUIElement).GetAt(ACol);
        Btn.StartDragAsync(E.GetCurrentPoint(Btn));
      end;
    end;
end;

// Colonne AIndex de la collection affichée ou masquée
procedure TWUIDataGrid.ToggleColumn(AIndex: Integer);
var
  Src: TWUIDataGridColumns;
  Col: TWUIDataGridColumn;
begin
  Src := SourceColumns;
  if (AIndex < 0) or (AIndex >= Src.Count) then
    Exit;
  SaveDefaultLayout;
  Col := Src[AIndex];
  if Col.Visible and (Length(ShownColumns) <= 1) then
    Exit;
  if Src = FAutoColumns then
  begin
    var I := FAutoHidden.IndexOf(Col.FieldName);
    if I >= 0 then
      FAutoHidden.Delete(I)
    else
      FAutoHidden.Add(Col.FieldName);
    ColumnsChanged;
  end
  else
    Col.Visible := not Col.Visible;   // Columns.Update -> ColumnsChanged
  LayoutChanged;
end;

// Position d'insertion sous X (en-têtes) : avant la colonne dont la moitié gauche est
// sous X, après si c'est la moitié droite. AMarkX : abscisse du trait dans les en-têtes
function TWUIDataGrid.MoveSlotAt(X: Double; out AMarkX: Double): Integer;
var
  Buttons: IVector_1__IUIElement;
  Header: IUIElement;
  L, W: Double;
begin
  Result := Length(FShown);
  AMarkX := -1;
  Buttons := HeaderPanel.Children as IVector_1__IUIElement;
  Header := HeaderPanel as IUIElement;
  for var I := 0 to High(FShown) do
  begin
    var B := Buttons.GetAt(I);
    L := B.TransformToVisual(Header).TransformPoint(TPointF.Create(0, 0)).X;
    W := (B as IFrameworkElement).ActualWidth;
    if X < L + W / 2 then
    begin
      AMarkX := L;
      Exit(I);
    end;
    AMarkX := L + W;
  end;
end;

procedure TWUIDataGrid.ShowMoveMark(AX: Double);
var
  M: Thickness;
  Left0: Double;
begin
  if FMoveMark = nil then
    Exit;
  if AX < 0 then
  begin
    FMoveMark.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    Exit;
  end;
  // marge comptée depuis la première colonne (padding des en-têtes)
  Left0 := (HeaderPanel.Children as IVector_1__IUIElement).GetAt(0)
    .TransformToVisual(HeaderPanel as IUIElement).TransformPoint(TPointF.Create(0, 0)).X;
  M.Left := Max(0, AX - Left0 - 1);
  M.Top := 4;
  M.Right := 0;
  M.Bottom := 4;
  (FMoveMark as IFrameworkElement).Margin := M;
  FMoveMark.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
end;

procedure TWUIDataGrid.HeaderDragOver(const E: IDragEventArgs);
var
  Slot: Integer;
  X: Double;
begin
  if FMoveCol < 0 then
  begin
    E.AcceptedOperation := DataPackageOperation.None;
    Exit;
  end;
  Slot := MoveSlotAt(E.GetPosition(HeaderPanel as IUIElement).X, X);
  if (Slot = FMoveCol) or (Slot = FMoveCol + 1) then
  begin
    E.AcceptedOperation := DataPackageOperation.None;
    ShowMoveMark(-1);
  end
  else
  begin
    E.AcceptedOperation := DataPackageOperation.Move;
    ShowMoveMark(X);
  end;
  try
    E.DragUIOverride.IsGlyphVisible := False;
    E.DragUIOverride.IsCaptionVisible := False;
  except
  end;
  E.Handled := True;
end;

procedure TWUIDataGrid.HeaderDrop(const E: IDragEventArgs);
var
  Slot, From: Integer;
  X: Double;
begin
  ShowMoveMark(-1);
  From := FMoveCol;
  FMoveCol := -1;
  if From < 0 then
    Exit;
  Slot := MoveSlotAt(E.GetPosition(HeaderPanel as IUIElement).X, X);
  E.Handled := True;
  // grille refaite après la fin du glisser-déposer
  WUIRunLater(
    procedure
    begin
      MoveShown(From, Slot);
    end, Alive);
end;

procedure TWUIDataGrid.MoveColumn(AFrom, ATo: Integer);
begin
  if (AFrom < 0) or (AFrom > High(FShown)) or (ATo < 0) or (ATo > High(FShown)) or (AFrom = ATo) then
    Exit;
  if ATo > AFrom then
    MoveShown(AFrom, ATo + 1)
  else
    MoveShown(AFrom, ATo);
end;

// Colonne affichée AFrom insérée avant la colonne affichée ASlot (Length(FShown) :
// à la fin)
procedure TWUIDataGrid.MoveShown(AFrom, ASlot: Integer);
var
  Col: TWUIDataGridColumn;
  Target: Integer;
begin
  if (AFrom < 0) or (AFrom > High(FShown)) or (ASlot < 0) or (ASlot > Length(FShown)) or
    (ASlot = AFrom) or (ASlot = AFrom + 1) then
    Exit;
  SaveDefaultLayout;
  Col := FShown[AFrom];
  if ASlot <= High(FShown) then
    Target := FShown[ASlot].Index
  else
    Target := FShown[High(FShown)].Index + 1;
  if Col.Index < Target then
    Dec(Target);
  if Col.Collection = FAutoColumns then
  begin
    // colonnes automatiques : ordre retenu par champ, relu par BuildAutoColumns
    FAutoOrder.Clear;
    for var I := 0 to FAutoColumns.Count - 1 do
      FAutoOrder.Add(FAutoColumns[I].FieldName);
    var Name := Col.FieldName;
    FAutoOrder.Delete(Col.Index);
    FAutoOrder.Insert(Target, Name);
    ColumnsChanged;
    Col := nil;
    for var C in ShownColumns do
      if SameText(C.FieldName, Name) then
        Col := C;
  end
  else
    Col.Index := Target;   // Columns.Update -> ColumnsChanged
  if (Col <> nil) and Assigned(FOnColumnMoved) then
    FOnColumnMoved(Self, Col);
  LayoutChanged;
end;

{ Disposition (Layout) }

function TWUIDataGrid.GetLayout: string;
var
  Root: TJSONObject;
  Arr: TJSONArray;
  Src: TWUIDataGridColumns;
begin
  Src := FColumns;
  if Src.Count = 0 then
  begin
    BuildAutoColumns;
    Src := FAutoColumns;
  end;
  Root := TJSONObject.Create;
  try
    // sort / desc : première clé (dispositions d'avant le tri multiple) ; order : toutes
    Root.AddPair('sort', GetSortField);
    Root.AddPair('desc', TJSONBool.Create(GetSortDesc));
    Root.AddPair('order', GetSortOrder);
    Root.AddPair('group', FGroupField);
    Root.AddPair('groupDesc', TJSONBool.Create(FGroupDesc));
    Root.AddPair('frozen', TJSONNumber.Create(FFrozenColumns));
    Arr := TJSONArray.Create;
    for var I := 0 to Src.Count - 1 do
    begin
      var O := TJSONObject.Create;
      O.AddPair('field', Src[I].FieldName);
      O.AddPair('width', TJSONNumber.Create(Src[I].Width));
      O.AddPair('visible', TJSONBool.Create(Src[I].Visible));
      Arr.AddElement(O);
    end;
    Root.AddPair('columns', Arr);
    Result := Root.ToJSON;
  finally
    Root.Free;
  end;
end;

// Disposition appliquée : colonnes retrouvées par champ (celles qui n'y sont pas
// gardent leur place, après), largeur fixe seulement pour une colonne à largeur fixe
procedure TWUIDataGrid.SetLayout(const Value: string);
var
  Root: TJSONValue;
  Arr: TJSONArray;
  Pos: Integer;
begin
  if Value = '' then
    Exit;
  Root := TJSONObject.ParseJSONValue(Value);
  if not (Root is TJSONObject) then
  begin
    Root.Free;
    Exit;
  end;
  try
    if FDefaultLayout = '' then
      FDefaultLayout := GetLayout;
    Arr := TJSONObject(Root).GetValue('columns') as TJSONArray;
    if Arr <> nil then
      if FColumns.Count > 0 then
      begin
        FColumns.BeginUpdate;
        try
          Pos := 0;
          for var El in Arr do
          begin
            var Name := (El as TJSONObject).GetValue<string>('field', '');
            for var I := Pos to FColumns.Count - 1 do
              if SameText(FColumns[I].FieldName, Name) then
              begin
                var C := FColumns[I];
                C.Index := Pos;
                var W := (El as TJSONObject).GetValue<Integer>('width', C.Width);
                if (C.Width > 0) and (W > 0) then
                  C.FWidth := W;
                C.FVisible := (El as TJSONObject).GetValue<Boolean>('visible', True);
                Inc(Pos);
                Break;
              end;
          end;
        finally
          FColumns.EndUpdate;   // Update -> ColumnsChanged
        end;
      end
      else
      begin
        FAutoOrder.Clear;
        FAutoHidden.Clear;
        for var El in Arr do
        begin
          var Name := (El as TJSONObject).GetValue<string>('field', '');
          if Name = '' then
            Continue;
          FAutoOrder.Add(Name);
          var W := (El as TJSONObject).GetValue<Integer>('width', 0);
          if W > 0 then
            FAutoWidths.AddOrSetValue(Name, W);
          if not (El as TJSONObject).GetValue<Boolean>('visible', True) then
            FAutoHidden.Add(Name);
        end;
        ColumnsChanged;
      end;
    // colonnes figées (dispositions d'avant : réglage gardé)
    SetFrozenColumns(TJSONObject(Root).GetValue<Integer>('frozen', FFrozenColumns));
    FGroupField := TJSONObject(Root).GetValue<string>('group', '');
    FGroupDesc := TJSONObject(Root).GetValue<Boolean>('groupDesc', False);
    var Order := TJSONObject(Root).GetValue<string>('order', #1);
    if Order = #1 then
    begin
      Order := TJSONObject(Root).GetValue<string>('sort', '');
      if (Order <> '') and TJSONObject(Root).GetValue<Boolean>('desc', False) then
        Order := Order + ':D';
    end;
    // tri et groupes : appliqués tout de suite si le DataSet est ouvert
    SetSortOrder(Order);
    UpdateTitles;
  finally
    Root.Free;
  end;
end;

// Texte de tri 'A;B:D' en clés (champs vides ignorés)
function ParseSortOrder(const S: string): TArray<TWUIGridSortKey>;
var
  K: TWUIGridSortKey;
begin
  Result := nil;
  for var Part in S.Split([';', ',']) do
  begin
    var P := Part.Trim;
    K.Descending := False;
    if P.EndsWith(':D', True) then
    begin
      K.Descending := True;
      P := P.Substring(0, P.Length - 2).Trim;
    end
    else if P.EndsWith(':A', True) then
      P := P.Substring(0, P.Length - 2).Trim;
    K.FieldName := P;
    if P <> '' then
      Result := Result + [K];
  end;
end;

function SortKey(const AFieldName: string; ADescending: Boolean): TWUIGridSortKey;
begin
  Result.FieldName := AFieldName;
  Result.Descending := ADescending;
end;

function TWUIDataGrid.GetSortOrder: string;
begin
  Result := '';
  for var K in FSortKeys do
  begin
    if Result <> '' then
      Result := Result + ';';
    Result := Result + K.FieldName;
    if K.Descending then
      Result := Result + ':D';
  end;
end;

// Tri en texte : appliqué tout de suite si le DataSet est ouvert, sinon à son
// ouverture ; '' : ordre du DataSet d'avant le premier tri par la grille
procedure TWUIDataGrid.SetSortOrder(const Value: string);
var
  DS: TDataSet;
begin
  DS := DataSet;
  if (DS = nil) or not DS.Active then
  begin
    FPendingSort := Value;
    Exit;
  end;
  FPendingSort := '';
  ApplySort(ParseSortOrder(Value));
end;

// Tri en attente (disposition affectée DataSet fermé) ou regroupement : appliqué au
// DataSet ouvert ; False : rien de fait (ni tri ni rechargement)
function TWUIDataGrid.ApplyPendingSort: Boolean;
var
  DS: TDataSet;
  Keys: TArray<TWUIGridSortKey>;
begin
  Result := False;
  DS := DataSet;
  if (DS = nil) or not DS.Active or ((FPendingSort = '') and (FGroupField = '')) then
    Exit;
  Keys := FSortKeys;
  if FPendingSort <> '' then
    Keys := ParseSortOrder(FPendingSort);
  FPendingSort := '';
  Result := ApplySort(Keys);
end;

function TWUIDataGrid.GetSortField: string;
begin
  if Length(FSortKeys) > 0 then
    Result := FSortKeys[0].FieldName
  else
    Result := '';
end;

function TWUIDataGrid.GetSortDesc: Boolean;
begin
  Result := (Length(FSortKeys) > 0) and FSortKeys[0].Descending;
end;

function TWUIDataGrid.SortKeyIndex(const AFieldName: string): Integer;
begin
  for var I := 0 to High(FSortKeys) do
    if SameText(FSortKeys[I].FieldName, AFieldName) then
      Exit(I);
  Result := -1;
end;



procedure TWUIDataGrid.AddSortKey(const AFieldName: string; ADescending: Boolean);
var
  Keys: TArray<TWUIGridSortKey>;
  I: Integer;
begin
  if AFieldName = '' then
    Exit;
  if SameText(AFieldName, FGroupField) then
  begin
    GroupBy(FGroupField, ADescending);
    Exit;
  end;
  Keys := Copy(FSortKeys);
  I := SortKeyIndex(AFieldName);
  if I >= 0 then
    Keys[I].Descending := ADescending
  else
    Keys := Keys + [SortKey(AFieldName, ADescending)];
  ApplySort(Keys);
end;

procedure TWUIDataGrid.RemoveSortKey(const AFieldName: string);
var
  Keys: TArray<TWUIGridSortKey>;
  I: Integer;
begin
  I := SortKeyIndex(AFieldName);
  if I < 0 then
    Exit;
  Keys := Copy(FSortKeys);
  Delete(Keys, I, 1);
  ApplySort(Keys);
end;

procedure TWUIDataGrid.GroupBy(const AFieldName: string; ADescending: Boolean);
begin
  // autre champ : les groupes repliés n'ont plus de sens
  if not SameText(AFieldName, FGroupField) then
    FFolded.Clear;
  FGroupField := AFieldName;
  FGroupDesc := ADescending and (AFieldName <> '');
  if csLoading in ComponentState then
    Exit;
  // DataSet fermé : groupes faits à son ouverture
  if not ApplySort(FSortKeys) then
  begin
    UpdateTitles;
    ReloadAll;
  end;
end;

procedure TWUIDataGrid.SetGroupField(const Value: string);
begin
  if Value <> FGroupField then
    GroupBy(Value, False);
end;

procedure TWUIDataGrid.SaveLayout(AIni: TCustomIniFile; const ASection, AIdent: string);
begin
  AIni.WriteString(ASection, AIdent, GetLayout);
end;

procedure TWUIDataGrid.LoadLayout(AIni: TCustomIniFile; const ASection, AIdent: string);
begin
  SetLayout(AIni.ReadString(ASection, AIdent, ''));
end;

procedure TWUIDataGrid.ResetLayout;
begin
  if FDefaultLayout = '' then
    Exit;
  // colonnes automatiques : retour à l'ordre et aux largeurs des champs
  if FColumns.Count = 0 then
  begin
    FAutoWidths.Clear;
    FAutoOrder.Clear;
    FAutoHidden.Clear;
  end;
  SetLayout(FDefaultLayout);
  LayoutChanged;
end;

procedure TWUIDataGrid.AutoFitColumn(AColumn: TWUIDataGridColumn);
begin
  for var I := 0 to High(FShown) do
    if FShown[I] = AColumn then
    begin
      ApplyColumnWidth(I, FitWidth(I));
      Exit;
    end;
end;

// Une seule reconstruction : les largeurs sont posées sans notification, puis la
// grille est refaite
procedure TWUIDataGrid.AutoFitColumns;
var
  Widths: TArray<Integer>;
  Cols: TArray<TWUIDataGridColumn>;
begin
  if not IsLive then
    Exit;
  SaveDefaultLayout;
  Cols := FShown;
  SetLength(Widths, Length(Cols));
  for var I := 0 to High(Cols) do
    if Cols[I].Width > 0 then
      Widths[I] := FitWidth(I);
  for var I := 0 to High(Cols) do
    if Cols[I].Width > 0 then
      if Cols[I].Collection = FAutoColumns then
        FAutoWidths.AddOrSetValue(Cols[I].FieldName, Widths[I])
      else
        Cols[I].FWidth := Widths[I];
  SaveDefaultLayout;
  ColumnsChanged;
  if Assigned(FOnColumnResized) then
    for var Col in ShownColumns do
      FOnColumnResized(Self, Col);
  LayoutChanged;
end;

{ Mise en forme conditionnelle (OnGetCellStyle) }

procedure TWUIDataGrid.SetOnGetCellStyle(const Value: TWUIDataGridStyleEvent);
var
  Had: Boolean;
begin
  Had := Assigned(FOnGetCellStyle);
  FOnGetCellStyle := Value;
  // fonds de cellule ajoutés au modèle de ligne ou retirés
  if Had <> Assigned(Value) then
    ColumnsChanged
  else if IsLive then
    ReloadAll;
end;

// Rangement : bits 0-2 ton du texte, 3-5 ton du fond, 6 gras, 7 italique, 8-19 et
// 20-31 couleur du texte et du fond (index + 1 dans FStyleColors, 0 : aucune)
function TWUIDataGrid.PackStyle(const AStyle: TWUIGridCellStyle): Cardinal;

  function ColorIndex(AColor: TColor): Cardinal;
  var
    I: Integer;
  begin
    if AColor = clNone then
      Exit(0);
    I := FStyleColors.IndexOf(AColor);
    if I < 0 then
    begin
      if FStyleColors.Count >= $FFF then
        Exit(0);
      I := FStyleColors.Add(AColor);
    end;
    Result := I + 1;
  end;

begin
  Result := Cardinal(Ord(AStyle.Tone)) or (Cardinal(Ord(AStyle.BackTone)) shl 3) or
    (Cardinal(Ord(AStyle.Bold)) shl 6) or (Cardinal(Ord(AStyle.Italic)) shl 7) or
    (ColorIndex(AStyle.TextColor) shl 8) or (ColorIndex(AStyle.Background) shl 20);
end;

function TWUIDataGrid.StyleBrush(AIndex: Integer): IInspectable;
begin
  if Length(FStyleBrushes) < FStyleColors.Count then
    SetLength(FStyleBrushes, FStyleColors.Count);
  Result := FStyleBrushes[AIndex];
  if Result = nil then
  begin
    Result := WUISolidBrush(FStyleColors[AIndex]);
    FStyleBrushes[AIndex] := Result;
  end;
end;

// Style d'un ton, pris une fois dans les ressources de la ListView
function TWUIDataGrid.ToneStyle(ABack: Boolean; ATone: TWUIGridCellTone): IInspectable;
const
  Prefix: array[Boolean] of string = ('WUIGridT', 'WUIGridB');
begin
  Result := nil;
  if ATone = ctNormal then
    Exit;
  Result := FToneStyles[ABack, ATone];
  if Result = nil then
    try
      Result := ((ListView as IFrameworkElement).Resources as IMap_2__IInspectable__IInspectable)
        .Lookup(WUIBoxString(Prefix[ABack] + IntToStr(Ord(ATone))));
      FToneStyles[ABack, ATone] := Result;
    except
      Result := nil;
    end;
end;

// Mise en forme d'une cellule réalisée (recyclée : tout est reposé ou effacé)
procedure TWUIDataGrid.ApplyCellStyle(const ACell, ABack: IUIElement; AText: Boolean; AStyle: Cardinal);
var
  Block: ITextBlock;
  Weight: Winapi.UI.Text.FontWeight;
  Idx: Integer;
begin
  if AText and Supports(ACell, ITextBlock, Block) then
  begin
    Idx := (AStyle shr 8) and $FFF;
    if Idx > 0 then
      Block.Foreground := StyleBrush(Idx - 1) as IBrush
    else
    begin
      (ACell as IDependencyObject).ClearValue(Winapi.Microsoft.UI.Xaml.ControlsRT.TTextBlock.ForegroundProperty);
      (ACell as IFrameworkElement).Style := ToneStyle(False, TWUIGridCellTone(AStyle and 7)) as IStyle;
    end;
    if AStyle and $40 <> 0 then
      Weight.Weight := 600
    else
      Weight.Weight := 400;
    Block.put_FontWeight(Weight);
    if AStyle and $80 <> 0 then
      Block.put_FontStyle(Winapi.CommonTypes.FontStyle.Italic)
    else
      Block.put_FontStyle(Winapi.CommonTypes.FontStyle.Normal);
  end;
  Idx := AStyle shr 20;
  if Idx > 0 then
    (ABack as IBorder).Background := StyleBrush(Idx - 1) as IBrush
  else
  begin
    (ABack as IDependencyObject).ClearValue(Winapi.Microsoft.UI.Xaml.ControlsRT.TBorder.BackgroundProperty);
    (ABack as IFrameworkElement).Style := ToneStyle(True, TWUIGridCellTone((AStyle shr 3) and 7)) as IStyle;
  end;
end;

{ Filtre par colonne (ColumnFilter) }

type
  /// Filtre d'une colonne : textes affichés retenus, et toutes les valeurs proposées
  /// quand il a été posé (elles ne sont plus dans le DataSet filtré)
  TWUIGridFilter = class
    Allowed: TDictionary<string, Boolean>;
    All: TArray<string>;
    constructor Create;
    destructor Destroy; override;
  end;

constructor TWUIGridFilter.Create;
begin
  Allowed := TDictionary<string, Boolean>.Create;
end;

destructor TWUIGridFilter.Destroy;
begin
  Allowed.Free;
  inherited;
end;

function HStr(H: HSTRING): string;
begin
  Result := TWindowsString.HStringToString(H);
  WindowsDeleteString(H);
end;

function SameFilterEvent(const A, B: TFilterRecordEvent): Boolean;
begin
  Result := (TMethod(A).Code = TMethod(B).Code) and (TMethod(A).Data = TMethod(B).Data);
end;

procedure TWUIDataGrid.SetColumnFilter(const Value: Boolean);
begin
  if FColumnFilter = Value then
    Exit;
  FColumnFilter := Value;
  if not Value and (FFilters.Count > 0) then
    ClearFilters;
  ColumnsChanged;
end;

function TWUIDataGrid.FilterOf(const AFieldName: string): TObject;
begin
  if not FFilters.TryGetValue(AFieldName, Result) then
    Result := nil;
end;

// OnFilterRecord posé sur le DataSet : celui de l'application d'abord, puis les filtres
// de colonne (texte affiché du champ parmi les valeurs retenues)
procedure TWUIDataGrid.GridFilterRecord(DataSet: TDataSet; var Accept: Boolean);
var
  F: TField;
begin
  if Assigned(FPrevFilter) then
  begin
    FPrevFilter(DataSet, Accept);
    if not Accept then
      Exit;
  end;
  for var P in FFilters do
  begin
    F := DataSet.FindField(P.Key);
    if (F <> nil) and not TWUIGridFilter(P.Value).Allowed.ContainsKey(F.DisplayText) then
    begin
      Accept := False;
      Exit;
    end;
  end;
end;

// Filtres de colonne appliqués : OnFilterRecord de la grille posé (une fois) et
// Filtered basculé pour refiltrer ; plus aucun filtre : le DataSet est rendu tel qu'il
// était. Un seul rechargement à la fin.
procedure TWUIDataGrid.ApplyFilters;
var
  DS: TDataSet;
begin
  DS := DataSet;
  if (FHookedDS <> nil) and (FHookedDS <> DS) then
    Unhook(False);
  if DS <> nil then
  begin
    Inc(FLoading);
    try
      if FFilters.Count > 0 then
      begin
        if not SameFilterEvent(DS.OnFilterRecord, GridFilterRecord) then
        begin
          FPrevFilter := DS.OnFilterRecord;
          DS.OnFilterRecord := GridFilterRecord;
        end;
        if FHookedDS <> DS then
        begin
          FHookedDS := DS;
          DS.FreeNotification(Self);
        end;
        if DS.Filtered then
        begin
          DS.Filtered := False;
          DS.Filtered := True;
        end
        else
        begin
          FOwnFiltered := True;
          DS.Filtered := True;
        end;
      end
      else if FHookedDS <> nil then
        Unhook(True);
    finally
      Dec(FLoading);
    end;
  end;
  ReloadAll;
  UpdateFilterIcons;
  if Assigned(FOnFilterChanged) then
    FOnFilterChanged(Self);
end;

// OnFilterRecord de l'application rendu au DataSet ; Filtered remis à False s'il a été
// mis par la grille, sinon refiltré (ARefilter) sans les filtres de colonne
procedure TWUIDataGrid.Unhook(ARefilter: Boolean);
var
  DS: TDataSet;
begin
  DS := FHookedDS;
  FHookedDS := nil;
  if DS = nil then
    Exit;
  DS.RemoveFreeNotification(Self);
  if SameFilterEvent(DS.OnFilterRecord, GridFilterRecord) then
    DS.OnFilterRecord := FPrevFilter;
  FPrevFilter := nil;
  if FOwnFiltered then
    DS.Filtered := False
  else if ARefilter and DS.Filtered then
  begin
    DS.Filtered := False;
    DS.Filtered := True;
  end;
  FOwnFiltered := False;
end;

// Entonnoir à l'accent sur les colonnes filtrées
procedure TWUIDataGrid.UpdateFilterIcons;
var
  Buttons: IVector_1__IUIElement;
  Icons: IVector_1__IUIElement;
  On: Boolean;
begin
  if not FColumnFilter or not IsLive then
    Exit;
  Buttons := HeaderPanel.Children as IVector_1__IUIElement;
  for var I := 0 to High(FShown) do
  begin
    if FFilterBase + I >= Integer(Buttons.Size) then
      Break;
    On := FilterOf(FShown[I].FieldName) <> nil;
    Icons := (((Buttons.GetAt(FFilterBase + I) as IContentControl).Content) as IPanel).Children as IVector_1__IUIElement;
    if On then
    begin
      Icons.GetAt(0).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
      Icons.GetAt(1).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
    end
    else
    begin
      Icons.GetAt(0).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
      Icons.GetAt(1).put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    end;
  end;
end;

procedure TWUIDataGrid.SetFilter(AColumn: TWUIDataGridColumn; const AValues: array of string);
var
  Flt: TWUIGridFilter;
begin
  if (AColumn = nil) or (AColumn.FieldName = '') then
    Exit;
  Flt := TWUIGridFilter.Create;
  for var V in AValues do
    Flt.Allowed.AddOrSetValue(V, True);
  Flt.All := Flt.Allowed.Keys.ToArray;
  FFilters.AddOrSetValue(AColumn.FieldName, Flt);
  ApplyFilters;
end;

procedure TWUIDataGrid.ClearFilter(AColumn: TWUIDataGridColumn);
begin
  if (AColumn = nil) or not FFilters.ContainsKey(AColumn.FieldName) then
    Exit;
  FFilters.Remove(AColumn.FieldName);
  ApplyFilters;
end;

procedure TWUIDataGrid.ClearFilters;
begin
  if FFilters.Count = 0 then
    Exit;
  FFilters.Clear;
  ApplyFilters;
end;

function TWUIDataGrid.Filtered(AColumn: TWUIDataGridColumn): Boolean;
begin
  Result := (AColumn <> nil) and (FilterOf(AColumn.FieldName) <> nil);
end;

function TWUIDataGrid.FilterValues(AColumn: TWUIDataGridColumn): TArray<string>;
var
  Flt: TObject;
begin
  Result := nil;
  if AColumn = nil then
    Exit;
  Flt := FilterOf(AColumn.FieldName);
  if Flt <> nil then
  begin
    Result := TWUIGridFilter(Flt).Allowed.Keys.ToArray;
    TArray.Sort<string>(Result);
  end;
end;

// Valeurs (texte affiché) du champ dans le DataSet tel qu'il est filtré, plus celles
// écartées par le filtre de cette colonne ; triées selon la valeur du champ
function TWUIDataGrid.DistinctValues(const AFieldName: string): TArray<string>;
const
  MaxValues = 5000;
var
  DS: TDataSet;
  F: TField;
  Seen: TDictionary<string, Variant>;
  BM: TBookmark;
  Flt: TObject;
begin
  Result := nil;
  DS := DataSet;
  if (DS = nil) or not DS.Active or (DS.State <> dsBrowse) then
    Exit;
  F := DS.FindField(AFieldName);
  if F = nil then
    Exit;
  Seen := TDictionary<string, Variant>.Create;
  try
    Inc(FLoading);
    Inc(FSyncing);
    DS.DisableControls;
    try
      BM := DS.GetBookmark;
      try
        DS.First;
        while not DS.Eof and (Seen.Count < MaxValues) do
        begin
          if not Seen.ContainsKey(F.DisplayText) then
            Seen.Add(F.DisplayText, F.Value);
          DS.Next;
        end;
      finally
        if (BM <> nil) and DS.BookmarkValid(BM) then
          DS.GotoBookmark(BM);
      end;
    finally
      DS.EnableControls;
      Dec(FSyncing);
      Dec(FLoading);
    end;
    Flt := FilterOf(AFieldName);
    if Flt <> nil then
      for var V in TWUIGridFilter(Flt).All do
        if not Seen.ContainsKey(V) then
          Seen.Add(V, V);
    Result := Seen.Keys.ToArray;
    TArray.Sort<string>(Result, TComparer<string>.Construct(
      function(const A, B: string): Integer
      var
        VA, VB: Variant;
      begin
        VA := Seen[A];
        VB := Seen[B];
        if VarIsNull(VA) or VarIsEmpty(VA) then
          Exit(-Ord(not (VarIsNull(VB) or VarIsEmpty(VB))));
        if VarIsNull(VB) or VarIsEmpty(VB) then
          Exit(1);
        try
          if VarIsStr(VA) or VarIsStr(VB) then
            Result := CompareText(A, B)
          else
            case VarCompareValue(VA, VB) of
              vrLessThan: Result := -1;
              vrGreaterThan: Result := 1;
            else
              Result := 0;
            end;
        except
          Result := CompareText(A, B);
        end;
      end));
  finally
    Seen.Free;
  end;
end;

function TWUIDataGrid.FilterButtonProc(ACol: Integer): TProc;
begin
  Result :=
    procedure
    begin
      ShowFilterMenu(ACol);
    end;
end;

// Menu de filtre natif (Flyout) sous l'entonnoir de la colonne ACol : recherche, case
// « tout sélectionner », valeurs à cocher (ListView en sélection multiple), Effacer, OK
procedure TWUIDataGrid.ShowFilterMenu(ACol: Integer);
var
  SB: TStringBuilder;
  Panel: IVector_1__IUIElement;
  Flt: TObject;
  A: IWUIAlive;
begin
  if (ACol < 0) or (ACol > High(FShown)) or not IsLive or (FShown[ACol].FieldName = '') then
    Exit;
  FFlyField := FShown[ACol].FieldName;
  FFlyShown := nil;   // pas de relecture des cases d'un menu précédent
  FFlyValues := DistinctValues(FFlyField);
  Flt := FilterOf(FFlyField);
  SetLength(FFlyChecked, Length(FFlyValues));
  for var I := 0 to High(FFlyValues) do
    FFlyChecked[I] := (Flt = nil) or TWUIGridFilter(Flt).Allowed.ContainsKey(FFlyValues[I]);
  SetLength(FFlyItems, Length(FFlyValues));
  for var I := 0 to High(FFlyValues) do
    if FFlyValues[I] = '' then
      FFlyItems[I] := WUIBoxString(XT(SBlanks))
    else
      FFlyItems[I] := WUIBoxString(FFlyValues[I]);
  SB := TStringBuilder.Create;
  try
    SB.Append('<Flyout ' + WUI_XMLNS + '><StackPanel Width="280" Spacing="8">');
    SB.Append('<TextBox PlaceholderText="').Append(WUIXmlEscape(XT(SSearch))).Append('"/>');
    SB.Append('<CheckBox Content="').Append(WUIXmlEscape(XT(SSelectAll))).Append('" IsChecked="')
      .Append(BoolXaml(Flt = nil)).Append('"/>');
    SB.Append('<ListView SelectionMode="Multiple" MaxHeight="300" BorderThickness="1" CornerRadius="4"' +
      ' BorderBrush="{ThemeResource ControlStrokeColorDefaultBrush}"/>');
    SB.Append('<TextBlock Foreground="{ThemeResource TextFillColorSecondaryBrush}" TextWrapping="Wrap"');
    if Length(FFlyValues) >= 5000 then
      SB.Append(' Text="').Append(WUIXmlEscape(Format(XT(SListCapped), [5000]))).Append('"/>')
    else
      SB.Append(' Visibility="Collapsed"/>');
    SB.Append('<StackPanel Orientation="Horizontal" HorizontalAlignment="Right" Spacing="8">' +
      '<Button Content="').Append(WUIXmlEscape(XT(SClearFilter))).Append('" IsEnabled="')
      .Append(BoolXaml(Flt <> nil)).Append('"/>' +
      '<Button Content="OK" MinWidth="80" Style="{StaticResource AccentButtonStyle}"/></StackPanel>');
    SB.Append('</StackPanel></Flyout>');
    FFlyout := WUILoadXaml(SB.ToString);
  finally
    SB.Free;
  end;
  Panel := ((FFlyout as IFlyout).Content as IPanel).Children as IVector_1__IUIElement;
  FFlySearch := Panel.GetAt(0);
  FFlyAll := Panel.GetAt(1);
  FFlyList := Panel.GetAt(2);
  A := Alive;
  FillFlyList('');
  (FFlySearch as ITextBox).add_TextChanged(TWUITextChangedHandler.Create(
    procedure
    begin
      FillFlyList(HStr((FFlySearch as ITextBox).Text));
    end, A));
  // éléments du menu lus par les champs : une closure qui capturerait Panel ferait
  // un cycle élément -> gestionnaire -> élément
  (FFlyAll as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    var
      Chk: IReference_1__Boolean;
    begin
      Chk := (FFlyAll as Primitives_IToggleButton).IsChecked;
      if (Chk <> nil) and Chk.Value then
        (FFlyList as IListViewBase).SelectAll
      else
        (FFlyList as IListViewBase).SelectedItems.Clear;
    end, A));
  var Buttons := (Panel.GetAt(4) as IPanel).Children as IVector_1__IUIElement;
  (Buttons.GetAt(0) as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      ApplyFlyFilter(True);
    end, A));
  (Buttons.GetAt(1) as Primitives_IButtonBase).add_Click(TWUIRoutedHandler.Create(
    procedure
    begin
      ApplyFlyFilter(False);
    end, A));
  var HB := HeaderPanel.Children as IVector_1__IUIElement;
  (FFlyout as Primitives_IFlyoutBase).ShowAt(HB.GetAt(FFilterBase + ACol) as IFrameworkElement);
end;

// Cases de la liste affichée relues (avant une nouvelle recherche, avant OK)
procedure TWUIDataGrid.CaptureFlySelection;
var
  Index: TDictionary<Pointer, Integer>;
  Sel: Winapi.CommonTypes.IVector_1__IInspectable;
begin
  if FFlyList = nil then
    Exit;
  Index := TDictionary<Pointer, Integer>.Create;
  try
    for var I in FFlyShown do
    begin
      FFlyChecked[I] := False;
      Index.AddOrSetValue(Pointer(FFlyItems[I] as IInterface), I);
    end;
    Sel := (FFlyList as IListViewBase).SelectedItems;
    for var K := 0 to Integer(Sel.Size) - 1 do
    begin
      var I: Integer;
      if Index.TryGetValue(Pointer(Sel.GetAt(K) as IInterface), I) then
        FFlyChecked[I] := True;
    end;
  finally
    Index.Free;
  end;
end;

// Liste refaite pour la recherche ASearch (contient, sans casse), cases reposées
procedure TWUIDataGrid.FillFlyList(const ASearch: string);
var
  Items, Sel: Winapi.CommonTypes.IVector_1__IInspectable;
  All: Boolean;
  S: string;
begin
  if FFlyList = nil then
    Exit;
  if FFlyShown <> nil then
    CaptureFlySelection;
  S := ASearch.Trim.ToLower;
  FFlyShown := nil;
  for var I := 0 to High(FFlyValues) do
    if (S = '') or FFlyValues[I].ToLower.Contains(S) or
      ((FFlyValues[I] = '') and XT(SBlanks).ToLower.Contains(S)) then
      FFlyShown := FFlyShown + [I];
  Items := (FFlyList as IItemsControl).Items as Winapi.CommonTypes.IVector_1__IInspectable;
  Items.Clear;
  All := True;
  for var I in FFlyShown do
  begin
    Items.Append(FFlyItems[I]);
    All := All and FFlyChecked[I];
  end;
  if All and (FFlyShown <> nil) then
    (FFlyList as IListViewBase).SelectAll
  else
  begin
    Sel := (FFlyList as IListViewBase).SelectedItems;
    for var I in FFlyShown do
      if FFlyChecked[I] then
        Sel.Append(FFlyItems[I]);
  end;
end;

// OK : valeurs cochées retenues (toutes : pas de filtre) ; AClear : filtre retiré
procedure TWUIDataGrid.ApplyFlyFilter(AClear: Boolean);
var
  Flt: TWUIGridFilter;
  All: Boolean;
  Field: string;
begin
  if FFlyList = nil then
    Exit;
  CaptureFlySelection;
  Field := FFlyField;
  All := True;
  for var C in FFlyChecked do
    All := All and C;
  if FFlyout <> nil then
    (FFlyout as Primitives_IFlyoutBase).Hide;
  if AClear or All then
  begin
    if not FFilters.ContainsKey(Field) then
      Exit;
    FFilters.Remove(Field);
  end
  else
  begin
    Flt := TWUIGridFilter.Create;
    for var I := 0 to High(FFlyValues) do
      if FFlyChecked[I] then
        Flt.Allowed.AddOrSetValue(FFlyValues[I], True);
    Flt.All := Copy(FFlyValues);
    FFilters.AddOrSetValue(Field, Flt);
  end;
  // grille rechargée après la fermeture du menu
  WUIRunLater(
    procedure
    begin
      ApplyFilters;
    end, Alive);
end;

{ Pied de grille (totaux) }

function TWUIDataGrid.HasFooter: Boolean;
begin
  for var Col in FShown do
    if (Col.Aggregate <> gaNone) or (Col.FooterText <> '') then
      Exit(True);
  Result := False;
end;

// Un seul calcul pour une rafale de changements
procedure TWUIDataGrid.QueueFooter;
begin
  if (FFooter = nil) or FFooterQueued then
    Exit;
  FFooterQueued := True;
  WUIRunLater(
    procedure
    begin
      FFooterQueued := False;
      RefreshFooter;
    end, Alive);
end;

// Total formaté comme le champ : DisplayFormat, monnaie, date
function AggregateText(F: TField; AKind: TWUIGridAggregate; const AValue: Variant): string;
var
  Fmt: string;
  V: Double;
begin
  if VarIsNull(AValue) or VarIsEmpty(AValue) then
    Exit('');
  if AKind = gaCount then
    Exit(FormatFloat('#,##0', AValue));
  V := AValue;
  if F is TDateTimeField then
  begin
    Fmt := TDateTimeField(F).DisplayFormat;
    if Fmt <> '' then
      Exit(FormatDateTime(Fmt, V))
    else if F is TDateField then
      Exit(DateToStr(V))
    else
      Exit(DateTimeToStr(V));
  end;
  if F is TNumericField then
  begin
    Fmt := TNumericField(F).DisplayFormat;
    if Fmt <> '' then
      Exit(FormatFloat(Fmt, V));
    if ((F is TFloatField) and TFloatField(F).Currency) or ((F is TBCDField) and TBCDField(F).Currency) then
      Exit(FloatToStrF(V, ffCurrency, 18, FormatSettings.CurrencyDecimals));
    if (AKind <> gaAverage) and ((F is TIntegerField) or (F is TLargeintField)) then
      Exit(FormatFloat('#,##0', V));
  end;
  Result := FormatFloat('#,##0.##', V);
end;

// Parcours de tout le DataSet (filtre compris), curseur rétabli. Pas pendant une
// saisie : déplacer le curseur enregistrerait l'enregistrement en cours ; le calcul
// suit le retour en consultation (DataChanged)
procedure TWUIGridAcc.Reset(ACount: Integer);
begin
  Sum := nil;
  Mn := nil;
  Mx := nil;
  Cnt := nil;
  SetLength(Sum, ACount);
  SetLength(Mn, ACount);
  SetLength(Mx, ACount);
  SetLength(Cnt, ACount);
end;

// Valeurs de l'enregistrement courant ajoutées aux totaux des colonnes Aggregate
procedure TWUIGridAcc.Add(const ACols: TArray<TWUIDataGridColumn>; const AFields: TArray<TField>);
var
  V: Double;
begin
  for var I := 0 to Min(High(ACols), High(Cnt)) do
  begin
    var F := AFields[I];
    if (ACols[I].Aggregate = gaNone) or (F = nil) or F.IsNull then
      Continue;
    if ACols[I].Aggregate <> gaCount then
    begin
      if not ((F is TNumericField) or (F is TDateTimeField)) then
        Continue;
      V := F.AsFloat;
      Sum[I] := Sum[I] + V;
      if (Cnt[I] = 0) or (V < Mn[I]) then
        Mn[I] := V;
      if (Cnt[I] = 0) or (V > Mx[I]) then
        Mx[I] := V;
    end;
    Inc(Cnt[I]);
  end;
end;

function TWUIGridAcc.Value(I: Integer; AKind: TWUIGridAggregate): Variant;
begin
  Result := Null;
  if (I < 0) or (I > High(Cnt)) then
    Exit;
  case AKind of
    gaSum:
      if Cnt[I] > 0 then
        Result := Sum[I];
    gaAverage:
      if Cnt[I] > 0 then
        Result := Sum[I] / Cnt[I];
    gaCount:
      Result := Cnt[I];
    gaMin:
      if Cnt[I] > 0 then
        Result := Mn[I];
    gaMax:
      if Cnt[I] > 0 then
        Result := Mx[I];
  end;
end;

procedure TWUIDataGrid.RefreshFooter;
var
  DS: TDataSet;
  Fields: TArray<TField>;
  Acc: TWUIGridAcc;
  BM: TBookmark;
  Cells: IVector_1__IUIElement;
  Any: Boolean;
  T: string;
begin
  if (FFooter = nil) or not IsLive then
    Exit;
  DS := DataSet;
  if (DS <> nil) and DS.Active and (DS.State <> dsBrowse) then
    Exit;
  Acc.Reset(Length(FShown));
  Any := False;
  for var Col in FShown do
    Any := Any or (Col.Aggregate <> gaNone);
  Fields := nil;
  if (DS <> nil) and DS.Active then
    Fields := ShownFields(DS);
  if Any and (Fields <> nil) and not DS.IsEmpty then
  begin
    Inc(FLoading);
    Inc(FSyncing);
    DS.DisableControls;
    try
      BM := DS.GetBookmark;
      try
        DS.First;
        while not DS.Eof do
        begin
          Acc.Add(FShown, Fields);
          DS.Next;
        end;
      finally
        if (BM <> nil) and DS.BookmarkValid(BM) then
          DS.GotoBookmark(BM);
      end;
    finally
      DS.EnableControls;
      Dec(FSyncing);
      Dec(FLoading);
    end;
  end;
  SetLength(FFooterValues, Length(FShown));
  Cells := (FFooter as IPanel).Children as IVector_1__IUIElement;
  for var I := 0 to Min(High(FShown), Integer(Cells.Size) - 1) do
  begin
    var Col := FShown[I];
    var F: TField := nil;
    if Fields <> nil then
      F := Fields[I];
    var Val := Acc.Value(I, Col.Aggregate);
    FFooterValues[I] := Val;
    T := Col.FooterText;
    if Col.Aggregate <> gaNone then
      T := T + AggregateText(F, Col.Aggregate, Val);
    if Assigned(FOnGetFooterText) then
      FOnGetFooterText(Self, Col, Val, T);
    SetBlockText(Cells.GetAt(I) as ITextBlock, T);
    // infobulle : nature du total (Somme, Moyenne…)
    if Col.Aggregate <> gaNone then
      TToolTipService.SetToolTip(Cells.GetAt(I) as IDependencyObject, WUIBoxString(XT(SAggName[Col.Aggregate])))
    else
      TToolTipService.SetToolTip(Cells.GetAt(I) as IDependencyObject, nil);
  end;
end;

function TWUIDataGrid.FooterValue(AColumn: TWUIDataGridColumn): Variant;
begin
  Result := Null;
  for var I := 0 to Min(High(FShown), High(FFooterValues)) do
    if FShown[I] = AColumn then
      Exit(FFooterValues[I]);
end;

{ Grille vide }

procedure TWUIDataGrid.SetEmptyText(const Value: string);
begin
  if FEmptyText = Value then
    Exit;
  FEmptyText := Value;
  ColumnsChanged;
end;

procedure TWUIDataGrid.UpdateEmpty;
begin
  if FEmptyPanel = nil then
    Exit;
  if (FRows <> nil) and (TWUIGridRows(FRows).FCount = 0) then
    FEmptyPanel.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible)
  else
    FEmptyPanel.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
end;

{ Copie (Ctrl+C) }

// Texte copié d'une cellule : texte affiché (case : texte du champ, image : infobulle),
// tabulations et sauts de ligne remplacés par des espaces
function TWUIDataGrid.CellCopyText(ARow, ACol: Integer): string;
var
  Rows: TWUIGridRows;
  P: Integer;
begin
  Rows := TWUIGridRows(FRows);
  P := ARow * Rows.FCols + ACol;
  case FShown[ACol].Kind of
    ckImage, ckBar:
      if P < Length(Rows.FHints) then
        Result := Rows.FHints[P]
      else
        Result := '';
    ckCheck:
      Result := Copy(Rows.FTexts[P], 2, MaxInt);
  else
    Result := Rows.FTexts[P];
  end;
  Result := Result.Replace(#9, ' ').Replace(#13#10, ' ').Replace(#13, ' ').Replace(#10, ' ');
end;

function TWUIDataGrid.RowsAsText(const ARows: TArray<Integer>; AHeaders: Boolean): string;
var
  Rows: TArray<Integer>;
  SB: TStringBuilder;
begin
  Result := '';
  if (FRows = nil) or (Length(FShown) = 0) then
    Exit;
  Rows := ARows;
  if Rows = nil then
    if FMultiSelect then
      Rows := SelectedRows
    else if RowIndex >= 0 then
      Rows := [RowIndex];
  SB := TStringBuilder.Create;
  try
    if AHeaders then
    begin
      for var C := 0 to High(FShown) do
      begin
        if C > 0 then
          SB.Append(#9);
        SB.Append(FShown[C].DisplayTitle);
      end;
      SB.Append(sLineBreak);
    end;
    for var R in Rows do
      if (R >= 0) and (R < TWUIGridRows(FRows).FCount) and (R <> FNewRow) then
      begin
        for var C := 0 to High(FShown) do
        begin
          if C > 0 then
            SB.Append(#9);
          SB.Append(CellCopyText(R, C));
        end;
        SB.Append(sLineBreak);
      end;
    Result := SB.ToString;
  finally
    SB.Free;
  end;
end;

procedure TWUIDataGrid.CopyToClipboard;
var
  S: string;
begin
  S := RowsAsText;
  if S <> '' then
    Clipboard.AsText := S;
end;

procedure TWUIDataGrid.SetMultiSelect(const Value: Boolean);
begin
  if FMultiSelect = Value then
    Exit;
  FMultiSelect := Value;
  ColumnsChanged;
end;

function TWUIDataGrid.IsRowSelected(AIndex: Integer): Boolean;
var
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
  Idx: Cardinal;
begin
  Result := False;
  if not IsLive then
    Exit;
  Vec := RowVector;
  if (Vec = nil) or (AIndex < 0) or (Cardinal(AIndex) >= Vec.Size) then
    Exit;
  Result := (ListView as IListViewBase).SelectedItems.IndexOf(Vec.GetAt(AIndex), Idx);
end;

function TWUIDataGrid.GetSelCount: Integer;
begin
  if IsLive then
    Result := (ListView as IListViewBase).SelectedItems.Size
  else
    Result := 0;
end;

function TWUIDataGrid.SelectedRows: TArray<Integer>;
var
  Sel: Winapi.CommonTypes.IVector_1__IInspectable;
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
  Idx: Cardinal;
  L: TList<Integer>;
begin
  Result := nil;
  if not IsLive then
    Exit;
  Vec := RowVector;
  if Vec = nil then
    Exit;
  Sel := (ListView as IListViewBase).SelectedItems;
  L := TList<Integer>.Create;
  try
    for var I := 0 to Integer(Sel.Size) - 1 do
      if Vec.IndexOf(Sel.GetAt(I), Idx) then
        L.Add(Idx);
    L.Sort;
    Result := L.ToArray;
  finally
    L.Free;
  end;
end;

// Signets des lignes sélectionnées (FSelMarks), pour les resélectionner après un
// rechargement ou une liste recréée ; O(lignes sélectionnées)
procedure TWUIDataGrid.SaveSelection;
var
  Sel: TArray<Integer>;
  N: Integer;
begin
  Sel := SelectedRows;
  SetLength(FSelMarks, Length(Sel));
  N := 0;
  for var I in Sel do
    if (I >= 0) and (I < FBookmarks.Count) then
    begin
      FSelMarks[N] := FBookmarks[I];
      Inc(N);
    end;
  SetLength(FSelMarks, N);
end;

// Lignes ajoutées à la sélection (MultiSelect), par plages contiguës (SelectRange
// natif) ; ARows : ordre croissant
procedure TWUIDataGrid.SelectRows(const ARows: array of Integer);
var
  LV: IListViewBase;
  Vec: Winapi.CommonTypes.IVector_1__IInspectable;
  Inner: IInspectable;
  I, First, Last: Integer;
begin
  Vec := RowVector;
  if not IsLive or not FMultiSelect or (Vec = nil) then
    Exit;
  LV := ListView as IListViewBase;
  Inc(FSyncing);
  try
    I := 0;
    while I <= High(ARows) do
    begin
      First := ARows[I];
      Last := First;
      while (I < High(ARows)) and (ARows[I + 1] = Last + 1) do
      begin
        Inc(I);
        Last := ARows[I];
      end;
      Inc(I);
      if (First < 0) or (Cardinal(Last) >= Vec.Size) then
        Continue;
      // groupes repliés : places différentes dans la liste affichée, lignes une à une
      if FAnyFolded then
      begin
        for var R := First to Last do
          if ViewIndex(R) >= 0 then
            LV.SelectedItems.Append(Vec.GetAt(R));
        Continue;
      end;
      try
        LV.SelectRange(TData_ItemIndexRange.CreateInstance(First, Last - First + 1, nil, Inner));
      except
        // repli : lignes ajoutées une à une à SelectedItems
        for var R := First to Last do
          LV.SelectedItems.Append(Vec.GetAt(R));
      end;
    end;
  finally
    Dec(FSyncing);
  end;
end;

// Ctrl + A comme SelectAll : la ligne active reste sélectionnée, le curseur ne bouge pas
procedure TWUIDataGrid.SelectAll;
begin
  if not IsLive or not FMultiSelect then
    Exit;
  Inc(FSyncing);
  try
    (ListView as IListViewBase).SelectAll;
  finally
    Dec(FSyncing);
  end;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

// MultiSelect : ligne active (curseur du DataSet), SelectedIndex n'étant que la
// première ligne sélectionnée
function TWUIDataGrid.GetRowIndex: Integer;
begin
  if not IsLive then
    Result := -1
  else if FMultiSelect and (FCurIdx >= 0) and (FCurIdx < FBookmarks.Count) then
    Result := FCurIdx
  else
    Result := RowOfView((ListView as Primitives_ISelector).SelectedIndex);
end;

procedure TWUIDataGrid.SetRowIndex(const Value: Integer);
var
  DS: TDataSet;
begin
  if not IsLive then
    Exit;
  // ligne d'un groupe replié : le groupe est déplié
  if GetGroupCollapsed(GroupOfRow(Value)) then
    SetGroupCollapsed(GroupOfRow(Value), False);
  DS := DataSet;
  // saisie en cours : validée d'abord par le chemin normal (lignes à jour)
  if (DS <> nil) and DS.Active and (DS.State in dsEditModes) then
    DS.CheckBrowseMode;
  // par pages : ligne pas encore chargée, lue d'abord
  if (Value >= FBookmarks.Count) and FMoreRows then
    LoadRows(Value, False);
  SelectRowLive(Value);
  if (DS <> nil) and DS.Active and (Value >= 0) and (Value < FBookmarks.Count) then
  begin
    Inc(FSyncing);
    try
      DS.GotoBookmark(FBookmarks[Value]);
    finally
      Dec(FSyncing);
    end;
  end
  else
    FCurIdx := IndexOfCurrent;
end;

// Une méthode par en-tête : une variable déclarée dans la boucle de PeerCreated
// serait partagée par toutes les méthodes anonymes (capture par référence)
function TWUIDataGrid.TitleClickProc(AIndex: Integer): TProc;
begin
  Result :=
    procedure
    begin
      TitleClick(AIndex);
    end;
end;

// Clic : tri sur cette colonne (second clic : ordre inverse) ; Maj : colonne ajoutée
// au tri ; Ctrl : colonne retirée du tri. Colonne de regroupement : ordre des groupes.
procedure TWUIDataGrid.TitleClick(AIndex: Integer);
var
  Col: TWUIDataGridColumn;
  F: string;
  I: Integer;
begin
  if (AIndex < 0) or (AIndex > High(FShown)) then
    Exit;
  Col := FShown[AIndex];
  if Assigned(FOnTitleClick) then
    FOnTitleClick(Self, Col)
  else if FTitleSort and (Col.FieldName <> '') then
  begin
    SaveDefaultLayout;
    F := Col.FieldName;
    I := SortKeyIndex(F);
    if GetKeyState(VK_CONTROL) < 0 then
      RemoveSortKey(F)
    else if SameText(F, FGroupField) then
      GroupBy(FGroupField, not FGroupDesc)
    else if GetKeyState(VK_SHIFT) < 0 then
    begin
      if I >= 0 then
        AddSortKey(F, not FSortKeys[I].Descending)
      else
        AddSortKey(F, False);
    end
    else
      SortBy(F, (Length(FSortKeys) = 1) and (I = 0) and not FSortKeys[0].Descending);
    LayoutChanged;
  end;
end;

procedure TWUIDataGrid.SortBy(const AFieldName: string; ADescending: Boolean);
begin
  if AFieldName = '' then
    ApplySort(nil)
  else if SameText(AFieldName, FGroupField) then
    GroupBy(FGroupField, ADescending)
  else
    ApplySort([SortKey(AFieldName, ADescending)]);
end;

// Tri du DataSet : champ de regroupement puis AKeys (champs absents ignorés) ; aucun :
// ordre d'origine. Propriété de tri trouvée par RTTI (Sort d'un DataSet ADO,
// IndexFieldNames d'un DataSet FireDAC) : pas de dépendance à ADO ou FireDAC.
// False : DataSet fermé, sans propriété de tri ou champ non triable (ordre inchangé).
function TWUIDataGrid.ApplySort(const AKeys: TArray<TWUIGridSortKey>): Boolean;
var
  DS: TDataSet;
  Ctx: TRttiContext;
  Prop: TRttiProperty;
  Keys, Eff: TArray<TWUIGridSortKey>;
  S: string;
begin
  Result := False;
  DS := DataSet;
  if (DS = nil) or not DS.Active then
    Exit;
  Keys := nil;
  for var K in AKeys do
    if (DS.FindField(K.FieldName) <> nil) and not SameText(K.FieldName, FGroupField) then
      Keys := Keys + [K];
  Eff := nil;
  if (FGroupField <> '') and (DS.FindField(FGroupField) <> nil) then
    Eff := [SortKey(FGroupField, FGroupDesc)];
  Eff := Eff + Keys;
  Ctx := TRttiContext.Create;
  Prop := Ctx.GetType(DS.ClassType).GetProperty('Sort');
  if (Prop = nil) or not Prop.IsWritable or
    not (Prop.PropertyType.TypeKind in [tkUString, tkString, tkWString, tkLString]) then
    Prop := Ctx.GetType(DS.ClassType).GetProperty('IndexFieldNames');
  if (Prop = nil) or not Prop.IsWritable then
    Exit;
  // le DataSet signale le changement d'ordre (DataSetChanged) : pas de rechargement
  // ici, un seul à la fin (sinon deux par tri)
  Inc(FLoading);
  try
    try
      // ordre d'origine du DataSet (index d'un détail…), rétabli par un tri vide
      if not FOrigOrderSaved then
      begin
        FOrigOrder := Prop.GetValue(DS).AsString;
        FOrigOrderSaved := True;
      end;
      S := '';
      for var K in Eff do
        if SameText(Prop.Name, 'Sort') then
        begin
          if S <> '' then
            S := S + ', ';
          if K.Descending then
            S := S + '[' + K.FieldName + '] DESC'
          else
            S := S + '[' + K.FieldName + '] ASC';
        end
        else
        begin
          if S <> '' then
            S := S + ';';
          S := S + K.FieldName;
          if K.Descending then
            S := S + ':D';
        end;
      if Eff = nil then
        S := FOrigOrder;
      Prop.SetValue(DS, S);
    except
      // champ non triable (calculé, BLOB…) : ordre inchangé
      Exit;
    end;
  finally
    Dec(FLoading);
  end;
  FSortKeys := Keys;
  Result := True;
  UpdateTitles;
  ReloadAll;
end;

// Flèche de tri sur l'en-tête des colonnes triées ; plusieurs clés : rang en exposant.
// Colonne de regroupement : flèche seule (ordre des groupes), hors du rang des clés
procedure TWUIDataGrid.UpdateTitles;
const
  Sup: array[1..9] of Char = (#$00B9, #$00B2, #$00B3, #$2074, #$2075, #$2076, #$2077, #$2078, #$2079);
var
  Buttons: IVector_1__IUIElement;
  Parts: IVector_1__IUIElement;
  Keys: TArray<TWUIGridSortKey>;
  S: string;
begin
  if not IsLive then
    Exit;
  Keys := FSortKeys;
  Buttons := HeaderPanel.Children as IVector_1__IUIElement;
  for var I := 0 to Min(High(FShown), Integer(Buttons.Size) - 1) do
  begin
    S := '';
    if (FGroupField <> '') and SameText(FShown[I].FieldName, FGroupField) then
      if FGroupDesc then
        S := SortDown.Trim
      else
        S := SortUp.Trim;
    for var K := 0 to High(Keys) do
      if SameText(FShown[I].FieldName, Keys[K].FieldName) then
      begin
        if Keys[K].Descending then
          S := SortDown.Trim
        else
          S := SortUp.Trim;
        if (Length(Keys) > 1) and (K < 9) then
          S := S + Sup[K + 1];
        Break;
      end;
    // contenu du bouton : titre, flèche
    var Content: IInspectable := (Buttons.GetAt(I) as IContentControl).Content;
    if Supports(Content, IPanel) then
    begin
      Parts := (Content as IPanel).Children as IVector_1__IUIElement;
      if Parts.Size >= 2 then
        SetBlockText(Parts.GetAt(1) as ITextBlock, S);
    end;
  end;
end;

{ Événements du lien de données }

procedure TWUIDataGrid.DataActiveChanged;
begin
  if csLoading in ComponentState then
    Exit;
  if DataSet <> nil then
    FLastState := DataSet.State
  else
    FLastState := dsInactive;
  FFromState := FLastState;
  FCurIdx := -1;
  FEditIdx := -1;
  FSortKeys := nil;
  FOrigOrderSaved := False;
  // DataSet ouvert, fermé ou changé : signets sans valeur, sélection multiple oubliée
  // (comme TDBGrid.SelectedRows) ; Reload et DetachPeer n'en retrouvent plus aucun
  FSelMarks := nil;
  ClearBookmarks;
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  // colonnes automatiques : elles dépendent des champs, le XAML est régénéré
  // (PeerCreated applique le tri en attente et le regroupement)
  if FColumns.Count = 0 then
    RecreatePeer
  // tri d'une disposition affectée avant l'ouverture, regroupement
  else if not ApplyPendingSort then
  begin
    UpdateTitles;
    ReloadAll;
  end;
  // autre DataSet sous la même source : les filtres de colonne ne le suivent pas
  if (FHookedDS <> nil) and (FHookedDS <> DataSet) then
  begin
    Unhook(False);
    FFilters.Clear;
  end;
end;

// DataSetChanged : Post, Delete, Insert, Cancel, déplacement (RecNo, GotoBookmark,
// Locate…), mais aussi filtre, tri, Refresh, Requery, fin de DisableControls.
// Opération suivie et reconnue : mise à jour ciblée (SyncChange) ; sinon Reload.
procedure TWUIDataGrid.DataChanged;
var
  DS: TDataSet;
  From: TDataSetState;
begin
  // ajout enregistré ou annulé ailleurs (CheckBrowseMode, code) : la ligne provisoire
  // est retirée, le Post l'insère à sa place
  if (FNewRow >= 0) and IsLive and ((DataSet = nil) or (DataSet.State <> dsInsert)) then
    RemovePlaceholder;
  // GotoBookmark (clic sur une ligne, RowIndex) resynchronise le DataSet et
  // signale un DataSetChanged : simple déplacement, pas de rechargement
  if FSyncing > 0 then
    Exit;
  if not IsLive then
  begin
    Invalidate;
    Exit;
  end;
  if FLoading > 0 then
    Exit;
  DS := DataSet;
  if (DS = nil) or not DS.Active then
  begin
    ReloadAll;
    Exit;
  end;
  From := FFromState;
  FFromState := DS.State;
  if not OpMarked(DS) then
    FStale := True;
  // saisie en cours (Insert, Append, SetKey…) : un rechargement (First) l'annulerait ;
  // la ligne est ajoutée au Post, un changement inconnu appliqué au retour en consultation
  if DS.State <> dsBrowse then
    Exit;
  if FStale or not SyncChange(DS, From) then
    ReloadAll
  else
    QueueFooter;
end;

procedure TWUIDataGrid.DataScrolled;
begin
  if IsLive and (FSyncing = 0) and (FLoading = 0) then
  begin
    var I := IndexOfCurrent;
    // par pages : curseur déplacé au-delà des lignes chargées (Last, Locate)
    if (I < 0) and FMoreRows then
      I := LoadRows(-1, True);
    SelectRowLive(I);
  end;
end;

procedure TWUIDataGrid.DataLayoutChanged;
begin
  if IsLive and (FColumns.Count = 0) and (FLoading = 0) then
    RecreatePeer
  else if not IsLive then
    Invalidate;
end;

procedure TWUIDataGrid.DataRecordChanged;
var
  I: Integer;
  DS: TDataSet;
begin
  if not IsLive or (FLoading > 0) then
    Exit;
  DS := DataSet;
  I := IndexOfCurrent;
  if (DS <> nil) and (I >= 0) and (FRows <> nil) and (I < TWUIGridRows(FRows).FCount) then
  begin
    FCurIdx := I;
    FillRow(FRows, I, DS, ShownFields(DS));
    // ligne réalisée : ses cellules sont mises à jour tout de suite
    FillContainer(RowContainer(I), I);
  end;
end;

procedure TWUIDataGrid.ColumnsChanged;
begin
  if csLoading in ComponentState then
    Exit;
  if IsLive then
    RecreatePeer
  else
    Invalidate;
end;

{ Aperçu au designer }

procedure TWUIDataGrid.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  Cols: TArray<TWUIDataGridColumn>;
  Widths: TArray<Integer>;
  Fixed, Stars, X, Y, H, Free: Integer;
  CR: TRect;
  Flags: Cardinal;
begin
  PaintBox(C, R, clFluentFill, clFluentStroke);
  Cols := ShownColumns;
  H := Sc(RowHeight);
  // en-têtes
  C.Brush.Color := clFluentFillAlt;
  C.FillRect(Rect(R.Left + 1, R.Top + 1, R.Right - 1, R.Top + H));
  C.Pen.Color := clFluentStroke;
  C.MoveTo(R.Left, R.Top + H);
  C.LineTo(R.Right, R.Top + H);
  if Length(Cols) = 0 then
  begin
    PaintText(C, Rect(R.Left + Sc(12), R.Top, R.Right, R.Top + H), XT(SDesignEmpty),
      clFluentTextSec, 12);
    Exit;
  end;

  Fixed := 0;
  Stars := 0;
  for var Col in Cols do
    if Col.Width > 0 then
      Inc(Fixed, Sc(Col.Width))
    else
      Inc(Stars);
  Free := Max(0, R.Width - Sc(8) - Fixed);
  SetLength(Widths, Length(Cols));
  for var I := 0 to High(Cols) do
    if Cols[I].Width > 0 then
      Widths[I] := Sc(Cols[I].Width)
    else
      Widths[I] := Max(Sc(60), Free div Max(1, Stars));

  X := R.Left + Sc(4);
  for var I := 0 to High(Cols) do
  begin
    if X >= R.Right then
      Break;
    CR := Rect(X + Sc(8), R.Top, Min(X + Widths[I] - Sc(8), R.Right), R.Top + H);
    case Cols[I].Alignment of
      taRightJustify: Flags := DT_RIGHT;
      taCenter: Flags := DT_CENTER;
    else
      Flags := DT_LEFT;
    end;
    PaintText(C, CR, Cols[I].DisplayTitle, clFluentText, 12, True, Flags or DT_VCENTER or DT_SINGLELINE or DT_END_ELLIPSIS);
    // lignes d'exemple
    Y := R.Top + H + Sc(6);
    while Y + Sc(10) < R.Bottom - Sc(4) do
    begin
      C.Brush.Color := clFluentChecked;
      C.FillRect(Rect(CR.Left, Y + Sc(9), CR.Left + Max(Sc(12), (CR.Width * 2) div 3), Y + Sc(15)));
      Inc(Y, H);
    end;
    Inc(X, Widths[I]);
  end;
end;

{ Édition en place }

function TWUIDataGrid.Editing: Boolean;
begin
  Result := FEditor <> nil;
end;

function TWUIDataGrid.Inserting: Boolean;
begin
  Result := FNewRow >= 0;
end;

function TWUIDataGrid.HasImageCols: Boolean;
begin
  Result := False;
  for var Col in FShown do
    Result := Result or (Col.Kind in [ckImage, ckBar]);
end;

// Valeur de l'éditeur en texte : saisie, élément choisi, date (format local) ; '' : vide
function TWUIDataGrid.EditorText: string;
var
  R: IReference_1__DateTime;
  I: Integer;
begin
  Result := '';
  if FEditor = nil then
    Exit;
  case FEditKind of
    gekText:
      Result := WUIHStr((FEditor as ITextBox).Text);
    gekList:
      begin
        I := (FEditor as Primitives_ISelector).SelectedIndex;
        if (I >= 0) and (I <= High(FEditItems)) then
          Result := FEditItems[I];
      end;
    gekDate:
      begin
        R := (FEditor as ICalendarDatePicker).Date;
        if R <> nil then
          Result := DateToStr(WUIWinRTToDate(R.Value));
      end;
  end;
end;

function TWUIDataGrid.GetEditText: string;
begin
  Result := EditorText;
end;

procedure TWUIDataGrid.SetEditText(const Value: string);
var
  D: TDateTime;
  Idx: Integer;
begin
  if FEditor = nil then
    Exit;
  case FEditKind of
    gekText:
      (FEditor as ITextBox).Text := TWindowsString(Value);
    gekList:
      begin
        Idx := -1;
        for var I := 0 to High(FEditItems) do
          if SameText(FEditItems[I], Value) then
          begin
            Idx := I;
            Break;
          end;
        (FEditor as Primitives_ISelector).SelectedIndex := Idx;
      end;
    gekDate:
      if (Value = '') or not TryStrToDate(Value, D) then
        (FEditor as ICalendarDatePicker).Date := nil
      else
        (FEditor as ICalendarDatePicker).Date :=
          TPropertyValue.CreateDateTime(WUIDateToWinRT(D)) as IReference_1__DateTime;
  end;
end;

// Liste déroulante ou calendrier ouverts : leurs touches et leur sortie du champ
// ne ferment pas la saisie
function TWUIDataGrid.EditorOpen: Boolean;
begin
  Result := False;
  if FEditor = nil then
    Exit;
  try
    case FEditKind of
      gekList:
        Result := (FEditor as IComboBox).IsDropDownOpen;
      gekDate:
        Result := (FEditor as ICalendarDatePicker).IsCalendarOpen;
    end;
  except
    Result := False;
  end;
end;

// Libellés de la table de référence d'un champ lookup (LookupResultField)
function LookupItems(F: TField): TArray<string>;
var
  LDS: TDataSet;
  RF: TField;
  BM: TBookmark;
begin
  Result := nil;
  LDS := F.LookupDataSet;
  RF := LDS.FindField(F.LookupResultField);
  if RF = nil then
    Exit;
  LDS.DisableControls;
  try
    BM := LDS.GetBookmark;
    LDS.First;
    while not LDS.Eof do
    begin
      Result := Result + [RF.DisplayText];
      LDS.Next;
    end;
    if (BM <> nil) and LDS.BookmarkValid(BM) then
      LDS.GotoBookmark(BM);
  finally
    LDS.EnableControls;
  end;
end;

// Éditeur selon le champ : liste (lookup, PickList), calendrier (date), texte
function TWUIDataGrid.EditorKindOf(AColumn: TWUIDataGridColumn; F: TField; out AItems: TArray<string>): TWUIGridEditorKind;
var
  Required: Boolean;
begin
  AItems := nil;
  if F.FieldKind = fkLookup then
  begin
    // choix vide (clé effacée) si aucun champ clé n'est obligatoire
    Required := False;
    for var K in F.KeyFields.Split([';']) do
    begin
      var KF := F.DataSet.FindField(Trim(K));
      Required := Required or ((KF <> nil) and KF.Required);
    end;
    if not Required then
      AItems := [''];
    AItems := AItems + LookupItems(F);
    Exit(gekList);
  end;
  if AColumn.PickList.Count > 0 then
  begin
    AItems := AColumn.PickList.ToStringArray;
    Exit(gekList);
  end;
  if F.DataType = ftDate then
    Exit(gekDate);
  Result := gekText;
end;

function TWUIDataGrid.CanEditColumn(AColumn: TWUIDataGridColumn): Boolean;
var
  DS: TDataSet;
  F: TField;
begin
  Result := False;
  DS := DataSet;
  if FReadOnly or (AColumn = nil) or AColumn.ReadOnly or not (AColumn.Kind in [ckText, ckCheck]) or
    (DS = nil) or not DS.Active or not DS.CanModify then
    Exit;
  F := DS.FindField(AColumn.FieldName);
  if F = nil then
    Exit;
  // booléen : en case à cocher seulement ; case : champ booléen seulement
  if (F.DataType = ftBoolean) <> (AColumn.Kind = ckCheck) then
    Exit;
  // champ de référence (lookup) : liste des libellés, écrite dans les champs clés
  if F.FieldKind = fkLookup then
  begin
    Result := (F.LookupDataSet <> nil) and F.LookupDataSet.Active and (F.KeyFields <> '') and
      (F.LookupKeyFields <> '') and (F.LookupResultField <> '');
    if Result then
      for var K in F.KeyFields.Split([';']) do
      begin
        var KF := DS.FindField(Trim(K));
        Result := Result and (KF <> nil) and KF.CanModify and not KF.ReadOnly;
      end;
    Exit;
  end;
  Result := F.CanModify and not F.ReadOnly and (F.FieldKind = fkData) and
    not (F.DataType in [ftBlob, ftGraphic, ftBytes, ftVarBytes, ftTypedBinary, ftADT, ftArray,
      ftReference, ftDataSet, ftInterface, ftIDispatch, ftStream, ftObject]);
end;

// Première (ADir > 0) ou dernière colonne à saisir ; cases à cocher exclues (pas de
// saisie : un clic les inverse)
function TWUIDataGrid.FirstEditable(ADir: Integer): Integer;
begin
  Result := -1;
  if ADir > 0 then
  begin
    for var I := 0 to High(FShown) do
      if CanEditColumn(FShown[I]) and (FShown[I].Kind <> ckCheck) then
        Exit(I);
  end
  else
    for var I := High(FShown) downto 0 do
      if CanEditColumn(FShown[I]) and (FShown[I].Kind <> ckCheck) then
        Exit(I);
end;

function TWUIDataGrid.EditCell(ARow: Integer; AColumn: TWUIDataGridColumn): Boolean;
var
  DS: TDataSet;
  F: TField;
  Idx: Integer;
  C: IInspectable;
  Root: IUIElement;
  Cells: IVector_1__IUIElement;
  Ed: IUIElement;
  Xaml, Common: string;
  Items: TArray<string>;
  Kind: TWUIGridEditorKind;
begin
  Result := False;
  if not IsLive or not CanEditColumn(AColumn) then
    Exit;
  Idx := -1;
  for var I := 0 to High(FShown) do
    if FShown[I] = AColumn then
      Idx := I;
  if Idx < 0 then
    Exit;
  if (FEditor <> nil) and not EndEdit(True) then
    Exit;
  if (ARow < 0) or (ARow >= FBookmarks.Count) then
    Exit;
  // autre ligne pendant un ajout : la ligne nouvelle est d'abord enregistrée (les
  // lignes ont pu bouger : la saisie demandée n'est pas ouverte)
  if (FNewRow >= 0) and (ARow <> FNewRow) then
  begin
    PostNewRow;
    Exit;
  end;
  // case à cocher : pas de saisie, la valeur est inversée
  if AColumn.Kind = ckCheck then
    Exit(ToggleCell(ARow, Idx));
  if (ARow <> FNewRow) and (RowIndex <> ARow) then
    RowIndex := ARow;
  DS := DataSet;
  F := DS.FindField(AColumn.FieldName);
  EnsureColumnVisible(Idx);
  C := RowContainer(ARow);
  if C = nil then
  begin
    // ligne amenée à l'écran à l'instant : réalisée par une mise en page
    (ListView as IUIElement).UpdateLayout;
    C := RowContainer(ARow);
  end;
  if (F = nil) or (C = nil) then
    Exit;
  Root := (C as IContentControl).ContentTemplateRoot;
  if Root = nil then
    Exit;
  Cells := (Root as IPanel).Children as IVector_1__IUIElement;
  if Idx >= Integer(Cells.Size) then
    Exit;
  // contrôle natif dans la cellule ; marges réduites pour tenir dans la hauteur de ligne
  Kind := EditorKindOf(AColumn, F, Items);
  Common := ' ' + WUI_XMLNS + ' Grid.Column="' + IntToStr(Idx) + '" Margin="2,1,2,1" MinHeight="0"' +
    ' MinWidth="0" VerticalAlignment="Center" AutomationProperties.Name="' + WUIXamlText(AColumn.DisplayTitle) + '"';
  case Kind of
    gekDate:
      Xaml := '<CalendarDatePicker' + Common + ' HorizontalAlignment="Stretch"/>';
    // ComboBox : son cadre de focus natif est dessiné 3 px au-dehors (le sélecteur de
    // date : sur ses bords) ; la ligne le rognerait en haut et en bas : hauteur réduite
    // pour qu'il y tienne (ligne - 8)
    gekList:
      Xaml := '<ComboBox' + Common + ' HorizontalAlignment="Stretch" Height="' + IntToStr(Max(20, RowHeight - 8)) +
        '" Padding="' + IntToStr(Max(2, FCellPadding + 2)) + ',0,0,0" VerticalContentAlignment="Center"/>';
  else
    Xaml := '<TextBox' + Common + ' Padding="' + IntToStr(Max(2, FCellPadding - 2)) + ',3,4,3" TextAlignment="' +
      AlignmentXaml(AColumn.Alignment) + '"';
    if (F is TStringField) and (F.Size > 0) then
      Xaml := Xaml + ' MaxLength="' + IntToStr(F.Size) + '"';
    Xaml := Xaml + '/>';
  end;
  Ed := WUILoadXaml(Xaml) as IUIElement;
  FEditor := Ed;
  FEditKind := Kind;
  FEditItems := Items;
  case Kind of
    gekDate:
      if F.IsNull then
        SetEditText('')
      else
        SetEditText(DateToStr(F.AsDateTime));
    gekList:
      begin
        var Vec := (Ed as IItemsControl).Items as Winapi.CommonTypes.IVector_1__IInspectable;
        for var S in Items do
          Vec.Append(WUIBoxString(S));
        if F.FieldKind = fkLookup then
          SetEditText(F.DisplayText)
        else
          SetEditText(F.Text);
      end;
  else
    SetEditText(F.Text);
  end;
  FEditOld := EditorText;
  Cells.Append(Ed);
  if Idx < FFrozen then
    ShiftElement(Ed, FScrollX);
  FEditCell := Cells.GetAt(Idx);
  FEditCell.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
  FEditCells := Cells;
  FEditContainer := C as IInterface;
  if ARow = FNewRow then
    FEditMark := nil
  else
    FEditMark := DS.Bookmark;
  FEditCol := Idx;
  FEditRow := ARow;
  Ed.add_PreviewKeyDown(TWUIKeyHandler.Create(
    procedure(E: Input_IKeyRoutedEventArgs)
    begin
      EditorKey(E);
    end, Alive));
  // sortie du champ : saisie enregistrée (après l'événement en cours ; pas pendant
  // l'ouverture de la liste ou du calendrier, qui prennent le focus)
  Ed.add_LostFocus(TWUIRoutedHandler.Create(
    procedure
    begin
      WUIRunLater(
        procedure
        begin
          if (FEditor = Ed) and not FCommitting and not EditorOpen then
            EndEdit(True);
        end, Alive);
    end, Alive));
  // focus une fois l'éditeur chargé
  WUIRunLater(
    procedure
    begin
      if FEditor = Ed then
      begin
        Ed.Focus(FocusState.Programmatic);
        if FEditKind = gekText then
          (Ed as ITextBox).SelectAll;
      end;
    end, Alive);
  Result := True;
end;

function TWUIDataGrid.EndEdit(ACommit: Boolean): Boolean;
var
  Txt, Err: string;
begin
  Result := True;
  if (FEditor = nil) or FCommitting then
    Exit;
  if not ACommit then
  begin
    RemoveEditor;
    HideCellError;
    Exit;
  end;
  Txt := EditorText;
  if Txt = FEditOld then
  begin
    RemoveEditor;
    HideCellError;
    Exit;
  end;
  FCommitting := True;
  try
    Result := CommitValue(FEditMark, FEditCol, Txt, Err);
  finally
    FCommitting := False;
  end;
  if Result then
  begin
    RemoveEditor;
    HideCellError;
  end
  else
    ShowCellError(Err);
end;

// Écrit le texte dans le champ de l'enregistrement AMark et l'enregistre (Post) ;
// ligne nouvelle (AMark = nil, DataSet en ajout) : écrit sans Post. Refus :
// modification annulée, AError renseigné
function TWUIDataGrid.CommitValue(const AMark: TBookmark; ACol: Integer; AText: string;
  out AError: string): Boolean;
var
  DS: TDataSet;
  F: TField;
  Adding: Boolean;
  V: Variant;
begin
  Result := False;
  AError := '';
  DS := DataSet;
  if (DS = nil) or not DS.Active or (ACol < 0) or (ACol > High(FShown)) then
    Exit;
  F := DS.FindField(FShown[ACol].FieldName);
  if F = nil then
    Exit;
  if Assigned(FOnValidateCell) then
    FOnValidateCell(Self, FShown[ACol], F, AText, AError);
  // champ obligatoire : vérifié ici (tous les jeux ne le contrôlent pas au Post)
  if (AError = '') and F.Required and (Trim(AText) = '') then
    AError := Format(XT(SRequired), [F.DisplayLabel]);
  if AError <> '' then
    Exit;
  Adding := (FNewRow >= 0) and (AMark = nil) and (DS.State = dsInsert);
  try
    if not Adding then
    begin
      if (AMark <> nil) and DS.BookmarkValid(AMark) and (DS.CompareBookmarks(AMark, DS.Bookmark) <> 0) then
      begin
        DS.CheckBrowseMode;
        DS.GotoBookmark(AMark);
      end;
      if not (DS.State in dsEditModes) then
        DS.Edit;
    end;
    if FShown[ACol].Kind = ckCheck then
      F.AsBoolean := SameText(AText, 'True')
    else if F.FieldKind = fkLookup then
    begin
      // libellé choisi -> clé(s) de la table de référence, écrites dans KeyFields
      if AText = '' then
        V := Null
      else
      begin
        V := F.LookupDataSet.Lookup(F.LookupResultField, AText, F.LookupKeyFields);
        if VarIsNull(V) then
          raise EDatabaseError.Create(AText);
      end;
      DS.FieldValues[F.KeyFields] := V;
    end
    else if AText = '' then
      F.Clear
    else
      F.Text := AText;
    if Adding then
    begin
      // ligne nouvelle : enregistrée en la quittant ; ses cellules suivent la saisie
      FillRow(FRows, FNewRow, DS, ShownFields(DS));
      FillContainer(RowContainer(FNewRow), FNewRow);
    end
    else
      DS.Post;
    Result := True;
  except
    on E: Exception do
    begin
      if not Adding and (DS.State in dsEditModes) then
        DS.Cancel;
      AError := E.Message;
    end;
  end;
end;

procedure TWUIDataGrid.RemoveEditor;
var
  Idx: Cardinal;
begin
  if FEditor = nil then
    Exit;
  try
    if (FEditCells <> nil) and FEditCells.IndexOf(FEditor, Idx) then
      FEditCells.RemoveAt(Idx);
    if FEditCell <> nil then
      FEditCell.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
  except
    // liste déjà détruite
  end;
  FEditor := nil;
  FEditCells := nil;
  FEditCell := nil;
  FEditContainer := nil;
  FEditMark := nil;
  FEditItems := nil;
  FEditRow := -1;
end;

// Erreur de saisie dans la page : bordure rouge et texte d'aide de l'éditeur (la
// saisie reste ouverte), résumé dans ErrorInfoBar
procedure TWUIDataGrid.ShowCellError(const AMsg: string);
var
  TB: ITextBox;
  CB: IComboBox;
  CDP: ICalendarDatePicker;
begin
  if FEditor <> nil then
    try
      (FEditor as IControl).BorderBrush := WUISolidBrush($1C2BC4) as IBrush;
      if Supports(FEditor, ITextBox, TB) then
        TB.Description := WUIBoxString(AMsg)
      else if Supports(FEditor, IComboBox, CB) then
        CB.Description := WUIBoxString(AMsg)
      else if Supports(FEditor, ICalendarDatePicker, CDP) then
        CDP.Description := WUIBoxString(AMsg);
    except
    end;
  if FErrorInfoBar <> nil then
  begin
    FErrorInfoBar.Severity := isError;
    FErrorInfoBar.Title := XT(SCellError);
    FErrorInfoBar.Message := AMsg;
    FErrorInfoBar.Visible := True;
    FErrorShown := True;
  end;
end;

procedure TWUIDataGrid.HideCellError;
begin
  if FErrorShown and (FErrorInfoBar <> nil) then
    FErrorInfoBar.Visible := False;
  FErrorShown := False;
end;

// Saisie ouverte ensuite sur la cellule (ligne ARow, colonne ACol de FShown) ; AError :
// message affiché sur l'éditeur ouvert
procedure TWUIDataGrid.DeferEdit(ARow, ACol: Integer; const AError: string);
begin
  if (ACol < 0) or (ACol > High(FShown)) then
    Exit;
  if (ARow <> FNewRow) and (RowIndex <> ARow) then
    RowIndex := ARow;
  var Champ := FShown[ACol].FieldName;
  WUIRunLater(
    procedure
    begin
      if (ACol <= High(FShown)) and (FShown[ACol].FieldName = Champ) and EditCell(ARow, FShown[ACol]) then
      begin
        if AError <> '' then
          ShowCellError(AError);
      end
      else
        SetFocus;
    end, Alive);
end;

// Tab / Maj+Tab (ADCol), Haut / Bas (ADRow) : saisie enregistrée, puis ouverte sur la
// cellule voisine ; en fin de ligne, ligne suivante ; après la dernière ligne,
// ligne nouvelle (AllowInsert), comme un TDBGrid
procedure TWUIDataGrid.MoveEdit(ADRow, ADCol: Integer);
var
  Row, Col, N: Integer;
  WasNew: Boolean;
begin
  Row := FEditRow;
  Col := FEditCol;
  if not EndEdit(True) then
    Exit;
  WasNew := (FNewRow >= 0) and (Row = FNewRow);
  if ADCol <> 0 then
  begin
    // case à cocher : mise au focus, pas inversée (Espace l'inverse, CheckKey)
    N := Col;
    repeat
      Inc(N, ADCol);
    until (N < 0) or (N > High(FShown)) or CanEditColumn(FShown[N]);
    if (N >= 0) and (N <= High(FShown)) then
    begin
      if FShown[N].Kind = ckCheck then
        DeferCheck(Row, N)
      else
        DeferEdit(Row, N, '');
      Exit;
    end;
    ADRow := ADCol;
    Col := FirstEditable(ADCol);
  end;
  // changement de ligne : ligne nouvelle enregistrée d'abord
  if WasNew and not PostNewRow then
    Exit;
  // place actuelle de l'enregistrement (un Post a pu le déplacer : tri)
  if RowIndex >= 0 then
    Row := RowIndex;
  Inc(Row, ADRow);
  if (Row >= FBookmarks.Count) and FMoreRows then
    LoadMore;
  if (Row >= FBookmarks.Count) and (ADRow > 0) and FAllowInsert then
  begin
    AppendRow;
    Exit;
  end;
  if (Row < 0) or (Row >= FBookmarks.Count) or (Col < 0) then
  begin
    SetFocus;
    Exit;
  end;
  if FShown[Col].Kind = ckCheck then
    DeferCheck(Row, Col)
  else
    DeferEdit(Row, Col, '');
end;

// Case à cocher de la ligne ARow mise au focus clavier après la mise en page (comme
// DeferEdit)
procedure TWUIDataGrid.DeferCheck(ARow, ACol: Integer);
begin
  if (ACol < 0) or (ACol > High(FShown)) then
    Exit;
  if RowIndex <> ARow then
    RowIndex := ARow;
  var Champ := FShown[ACol].FieldName;
  WUIRunLater(
    procedure
    begin
      if (ACol <= High(FShown)) and (FShown[ACol].FieldName = Champ) then
        FocusCheck(ARow, ACol);
    end, Alive);
end;

// Case à cocher au focus (cadre de focus natif) : focalisable le temps d'y être
// (IsTabStop rendu à False en la quittant) ; touches traitées par CheckKey, avant la
// case native (PreviewKeyDown : Espace ne l'inverse qu'une fois, par le champ)
procedure TWUIDataGrid.FocusCheck(ARow, ACol: Integer);
var
  C: IInspectable;
  Root: IUIElement;
  Cells: IVector_1__IUIElement;
  Cell: IUIElement;
  FE: IFrameworkElement;
begin
  if not IsLive or (ARow < 0) or (ARow >= FBookmarks.Count) or (ACol < 0) or (ACol > High(FShown)) then
    Exit;
  EnsureColumnVisible(ACol);
  C := RowContainer(ARow);
  if C = nil then
  begin
    (ListView as IUIElement).UpdateLayout;
    C := RowContainer(ARow);
  end;
  if C = nil then
    Exit;
  Root := (C as IContentControl).ContentTemplateRoot;
  if Root = nil then
    Exit;
  Cells := (Root as IPanel).Children as IVector_1__IUIElement;
  if ACol >= Integer(Cells.Size) then
    Exit;
  Cell := Cells.GetAt(ACol);
  if not Supports(Cell, IControl) then
    Exit;
  // gestionnaires posés une fois par case (Tag : déjà fait ; cases recyclées)
  FE := Cell as IFrameworkElement;
  if FE.Tag = nil then
  begin
    FE.Tag := WUIBoxString('WUIGridCheck');
    Cell.add_PreviewKeyDown(TWUIKeyHandler.Create(
      procedure(E: Input_IKeyRoutedEventArgs)
      begin
        CheckKey(E);
      end, Alive));
    Cell.add_LostFocus(TWUIRoutedHandler.Create(
      procedure
      begin
        if FCheckCell <> nil then
          (FCheckCell as IDependencyObject).SetValue(TUIElement.IsTabStopProperty, TPropertyValue.CreateBoolean(False));
        FCheckCell := nil;
      end, Alive));
  end;
  (Cell as IDependencyObject).SetValue(TUIElement.IsTabStopProperty, TPropertyValue.CreateBoolean(True));
  FCheckCell := Cell;
  FCheckRow := ARow;
  FCheckCol := ACol;
  Cell.Focus(FocusState.Keyboard);
end;

// Touches sur la case au focus : Espace l'inverse (et enregistre), Tab / Maj+Tab :
// cellule voisine, Haut / Bas : ligne voisine, Échap / Entrée : retour à la liste
procedure TWUIDataGrid.CheckKey(const E: Input_IKeyRoutedEventArgs);
var
  K: Integer;
begin
  if FCheckCell = nil then
    Exit;
  K := Ord(E.Key);
  case K of
    VK_SPACE:
      ToggleCell(FCheckRow, FCheckCol);
    VK_TAB, VK_UP, VK_DOWN:
      begin
        FEditRow := FCheckRow;
        FEditCol := FCheckCol;
        if K = VK_UP then
          MoveEdit(-1, 0)
        else if K = VK_DOWN then
          MoveEdit(1, 0)
        else if GetKeyState(VK_SHIFT) < 0 then
          MoveEdit(0, -1)
        else
          MoveEdit(0, 1);
      end;
    VK_ESCAPE, VK_RETURN:
      SetFocus;
  else
    Exit;
  end;
  E.Handled := True;
end;

procedure TWUIDataGrid.EditorKey(const E: Input_IKeyRoutedEventArgs);
var
  K: Integer;
begin
  if EditorOpen then
    Exit;
  K := Ord(E.Key);
  case K of
    VK_RETURN:
      begin
        E.Handled := True;
        if EndEdit(True) then
          if FNewRow < 0 then
            SetFocus
          else if PostNewRow then
            SetFocus;
      end;
    VK_ESCAPE:
      begin
        E.Handled := True;
        EndEdit(False);
        if FNewRow >= 0 then
          CancelNewRow;
        SetFocus;
      end;
    VK_TAB:
      begin
        E.Handled := True;
        if GetKeyState(VK_SHIFT) < 0 then
          MoveEdit(0, -1)
        else
          MoveEdit(0, 1);
      end;
    VK_UP, VK_DOWN:
      // liste fermée : les flèches changent l'élément choisi
      if FEditKind <> gekList then
      begin
        E.Handled := True;
        if K = VK_UP then
          MoveEdit(-1, 0)
        else
          MoveEdit(1, 0);
      end;
  end;
end;

procedure TWUIDataGrid.GridKeyDown(const E: Input_IKeyRoutedEventArgs);
var
  Row, Col, K: Integer;
begin
  K := Ord(E.Key);
  // Ctrl+C : lignes sélectionnées en texte tabulé (tableur)
  if (K = Ord('C')) and (FEditor = nil) and (GetKeyState(VK_CONTROL) < 0) and
    (GetKeyState(VK_MENU) >= 0) then
  begin
    CopyToClipboard;
    E.Handled := True;
    Exit;
  end;
  if FReadOnly or (FEditor <> nil) then
    Exit;
  case K of
    VK_INSERT:
      begin
        if AppendRow then
          E.Handled := True;
        Exit;
      end;
    VK_DELETE:
      begin
        if (GetKeyState(VK_CONTROL) < 0) and DeleteRow(RowIndex) then
          E.Handled := True;
        Exit;
      end;
    VK_ESCAPE:
      begin
        if FNewRow >= 0 then
        begin
          CancelNewRow;
          E.Handled := True;
        end;
        Exit;
      end;
    VK_F2: ;
  else
    Exit;
  end;
  Row := RowIndex;
  if Row < 0 then
    Exit;
  // colonne du dernier clic sur cette ligne, sinon la première modifiable
  if (FTapRow = Row) and (FTapCol >= 0) and (FTapCol <= High(FShown)) and CanEditColumn(FShown[FTapCol]) then
    Col := FTapCol
  else
    Col := FirstEditable(1);
  if (Col >= 0) and EditCell(Row, FShown[Col]) then
    E.Handled := True;
end;

{ Ajout et suppression de lignes }

// Ligne affichée pour l'enregistrement en cours d'ajout (pas encore dans le DataSet :
// signet vide), à la fin des lignes chargées
procedure TWUIDataGrid.AddPlaceholder;
var
  N: Integer;
begin
  N := FBookmarks.Count;
  TWUIGridRows(FRows).InsertRow(N, HasImageCols);
  FillRow(FRows, N, DataSet, ShownFields(DataSet));
  FBookmarks.Add(nil);
  FNewRow := N;
  Inc(FSyncing);
  try
    TWUIGridRows(FRows).Notify(CollectionChange.ItemInserted, N);
  finally
    Dec(FSyncing);
  end;
  UpdateEmpty;
  SelectRowLive(N);
end;

procedure TWUIDataGrid.RemovePlaceholder;
var
  I: Integer;
begin
  if FNewRow < 0 then
    Exit;
  if (FEditor <> nil) and (FEditRow = FNewRow) then
    RemoveEditor;
  I := FNewRow;
  FNewRow := -1;
  if (FRows <> nil) and (I < FBookmarks.Count) and (Length(FBookmarks[I]) = 0) then
    RemoveRowLive(I);
end;

function TWUIDataGrid.AppendRow: Boolean;
var
  DS: TDataSet;
begin
  Result := False;
  DS := DataSet;
  // liste groupée : pas de ligne provisoire (elle n'appartient à aucun groupe)
  if FReadOnly or not FAllowInsert or not IsLive or (FRows = nil) or (FGroupSource <> nil) or
    (DS = nil) or not DS.Active or not DS.CanModify or (FNewRow >= 0) then
    Exit;
  if (FEditor <> nil) and not EndEdit(True) then
    Exit;
  DS.Append;
  AddPlaceholder;
  DeferEdit(FNewRow, FirstEditable(1), '');
  Result := True;
end;

function TWUIDataGrid.PostNewRow: Boolean;
var
  DS: TDataSet;
  Col: Integer;
  N: Integer;
begin
  Result := True;
  if FNewRow < 0 then
    Exit;
  if (FEditor <> nil) and (FEditRow = FNewRow) and not EndEdit(True) then
    Exit(False);
  DS := DataSet;
  if (DS = nil) or (DS.State <> dsInsert) then
  begin
    RemovePlaceholder;
    Exit;
  end;
  // champ obligatoire vide : refus dans la page, saisie ouverte sur le champ
  for var F in DS.Fields do
    if F.Required and F.IsNull and (F.FieldKind = fkData) and not F.ReadOnly then
    begin
      var Msg := Format(XT(SRequired), [F.DisplayLabel]);
      ShowCellError(Msg);
      Col := -1;
      for var I := 0 to High(FShown) do
        if SameText(FShown[I].FieldName, F.FieldName) and CanEditColumn(FShown[I]) then
          Col := I;
      if Col >= 0 then
        DeferEdit(FNewRow, Col, Msg);
      Exit(False);
    end;
  // Post sans réaction de la grille (FSyncing) : la ligne provisoire devient celle de
  // l'enregistrement si celui-ci arrive à sa place (cas courant : ajout en fin),
  // sans retrait ni insertion animés ; sinon elle est retirée et l'enregistrement
  // inséré à sa place (mise à jour ciblée)
  N := FNewRow;
  FNewRow := -1;
  Inc(FSyncing);
  try
    try
      DS.Post;
    except
      on E: Exception do
      begin
        FNewRow := N;
        ShowCellError(E.Message);
        Exit(False);
      end;
    end;
  finally
    Dec(FSyncing);
  end;
  HideCellError;
  FFromState := DS.State;
  if DS.IsSequenced and (DS.RecNo - 1 = N) and not FMoreRows then
  begin
    FBookmarks[N] := DS.GetBookmark;
    FillRow(FRows, N, DS, ShownFields(DS));
    FillContainer(RowContainer(N), N);
    FTotal := DS.RecordCount;
    SelectRowLive(N);
  end
  else
  begin
    RemoveRowLive(N);
    if not SyncChange(DS, dsInsert) then
      ReloadAll;
  end;
end;

procedure TWUIDataGrid.CancelNewRow;
begin
  if FNewRow < 0 then
    Exit;
  if FEditor <> nil then
    EndEdit(False);
  RemovePlaceholder;
  if (DataSet <> nil) and (DataSet.State = dsInsert) then
    DataSet.Cancel;
  HideCellError;
end;

function TWUIDataGrid.DeleteRow(ARow: Integer): Boolean;
var
  DS: TDataSet;
begin
  Result := False;
  DS := DataSet;
  if FReadOnly or not FAllowDelete or not IsLive or (DS = nil) or not DS.Active or not DS.CanModify or
    (ARow < 0) or (ARow >= FBookmarks.Count) then
    Exit;
  if ARow = FNewRow then
  begin
    CancelNewRow;
    Exit(True);
  end;
  if (FEditor <> nil) and not EndEdit(True) then
    Exit;
  if RowIndex <> ARow then
    RowIndex := ARow;
  if FConfirmDelete and (MessageDlg(XT(SDeleteConfirm), TMsgDlgType.mtConfirmation,
    [TMsgDlgBtn.mbYes, TMsgDlgBtn.mbNo]) <> mrYes) then
    Exit;
  try
    DS.Delete;
    HideCellError;
    Result := True;
  except
    on E: Exception do
      ShowCellError(E.Message);
  end;
end;

{ Chargement par pages (PageSize > 0) }

procedure TWUIDataGrid.SetPageSize(const Value: Integer);
begin
  if FPageSize = Max(0, Value) then
    Exit;
  FPageSize := Max(0, Value);
  if IsLive then
    ReloadAll;
end;

// Lit la suite du DataSet après la dernière ligne chargée : une page, et au moins
// jusqu'à la ligne AUntil, ou jusqu'à l'enregistrement courant (AUntilCurrent :
// renvoie alors sa ligne, -1 si absent). Les lignes sont ajoutées une à une à la
// collection : la ListView garde sa position et sa sélection.
function TWUIDataGrid.LoadRows(AUntil: Integer; AUntilCurrent: Boolean): Integer;
var
  DS: TDataSet;
  Rows: TWUIGridRows;
  Fields: TArray<TField>;
  Current, BM: TBookmark;
  Start, N: Integer;
  HasImages: Boolean;
begin
  Result := -1;
  DS := DataSet;
  // saisie en cours : GotoBookmark la validerait ; lu plus tard
  if not FMoreRows or not IsLive or (FRows = nil) or (FLoading > 0) or (DS = nil) or not DS.Active or
    (DS.State <> dsBrowse) or (FBookmarks.Count = 0) then
    Exit;
  Rows := TWUIGridRows(FRows);
  Fields := ShownFields(DS);
  HasImages := False;
  for var Col in FShown do
    HasImages := HasImages or (Col.Kind in [ckImage, ckBar]);
  Start := FBookmarks.Count;
  N := Start;
  Inc(FLoading);
  Inc(FSyncing);
  try
    DS.DisableControls;
    try
      Current := DS.GetBookmark;
      DS.GotoBookmark(FBookmarks[Start - 1]);
      DS.Next;
      while not DS.Eof do
      begin
        if (N - Start >= FPageSize) and (N > AUntil) and (not AUntilCurrent or (Result >= 0)) then
          Break;
        BM := DS.GetBookmark;
        FBookmarks.Add(BM);
        if AUntilCurrent and (Current <> nil) and (DS.CompareBookmarks(BM, Current) = 0) then
          Result := N;
        Rows.Grow(N, HasImages);
        FillRow(Rows, N, DS, Fields);
        Inc(N);
        DS.Next;
      end;
      FMoreRows := not DS.Eof;
      if FMoreRows then
        FTotal := DS.RecordCount
      else
        FTotal := N;
      if (Current <> nil) and DS.BookmarkValid(Current) then
        DS.GotoBookmark(Current);
    finally
      DS.EnableControls;
    end;
    SetLength(Rows.FItems, N);
    for var I := Start to N - 1 do
    begin
      Rows.FCount := I + 1;
      Rows.Notify(CollectionChange.ItemInserted, I);
    end;
  finally
    Dec(FSyncing);
    Dec(FLoading);
  end;
end;

procedure TWUIDataGrid.LoadMore;
begin
  LoadRows(-1, False);
end;

procedure TWUIDataGrid.LoadAll;
begin
  LoadRows(MaxInt, False);
end;

{ Cases à cocher }

// Inverse la case (ligne ARow, colonne ACol d'une grille modifiable) : écrit et
// enregistre ; refus : erreur dans ErrorInfoBar
function TWUIDataGrid.ToggleCell(ARow, ACol: Integer): Boolean;
var
  DS: TDataSet;
  F: TField;
  Err: string;
  Mark: TBookmark;
begin
  Result := False;
  if (ARow < 0) or (ARow >= FBookmarks.Count) or (ACol < 0) or (ACol > High(FShown)) or
    not CanEditColumn(FShown[ACol]) then
    Exit;
  if (FEditor <> nil) and not EndEdit(True) then
    Exit;
  DS := DataSet;
  F := DS.FindField(FShown[ACol].FieldName);
  // ligne en cours d'ajout : valeur écrite sans Post
  if ARow = FNewRow then
  begin
    Result := CommitValue(nil, ACol, BoolToStr(F.IsNull or not F.AsBoolean, True), Err);
    if Result then
      HideCellError
    else
      ShowCellError(Err);
    Exit;
  end;
  if RowIndex <> ARow then
    RowIndex := ARow;
  Mark := FBookmarks[ARow];
  if (DS.State <> dsBrowse) or (DS.CompareBookmarks(Mark, DS.Bookmark) <> 0) then
    Exit;
  Result := CommitValue(Mark, ACol, BoolToStr(F.IsNull or not F.AsBoolean, True), Err);
  if Result then
    HideCellError
  else
    ShowCellError(Err);
end;

end.
