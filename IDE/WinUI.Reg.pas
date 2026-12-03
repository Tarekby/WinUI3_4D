{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Enregistrement IDE : palette, module de fiche,      }
{   assistants "Application WinUI 3" / "Fiche WinUI 3"  }
{                                                       }
{*******************************************************}

unit WinUI.Reg;

interface

procedure Register;

implementation

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.StrUtils,
  System.Math,
  System.TypInfo,
  Vcl.Menus,
  Vcl.Consts,
  System.Win.Registry,
  Vcl.Controls,
  DesignIntf,
  DesignEditors,
  ColnEdit,
  ToolsAPI,
  Vcl.Graphics,
  Vcl.Imaging.pngimage,
  Data.Bind.Components,
  WinUI.Version,
  WinUI.Controls,
  WinUI.Navigation,
  WinUI.Tabs,
  WinUI.Lists,
  WinUI.Commands,
  WinUI.Menus,
  WinUI.MenuEntries,
  WinUI.MenuBar,
  WinUI.Inputs,
  WinUI.Extras,
  WinUI.Advanced,
  WinUI.WebView,
  WinUI.Host,
  WinUI.Styles,
  WinUI.AI,
  WinUI.DataBinder,
  WinUI.Layout,
  WinUI.Display,
  WinUI.Media,
  WinUI.Paging,
  WinUI.ItemsView,
  WinUI.Pickers,
  WinUI.Bind,       // ses enregistrements LiveBindings doivent s'exécuter dans l'IDE
  WinUI.Forms,
  WinUI.Pages,
  WinUI.StyleManager,
  WinUI.StyleEditor,
  WinUI.Xaml.Lang;  // messages dans la langue de RAD Studio

{$I WinUI.Paths.inc} // const WUISourceDirs (généré par build-packages.bat)

const
  CATEGORY_ID = 'WinUIForDelphi.Gallery';

  // --- textes visibles (langue de RAD Studio : XamlIdeLanguage, voir Register)
  // assistants (Fichier > Nouveau)
  sAppWizardName: TXamlText = (EN: 'WinUI 3 Forms Application'; FR: 'Application WinUI 3 Fiches';
    DE: 'WinUI 3-Formularanwendung'; JA: 'WinUI 3 フォーム アプリケーション');
  sAppWizardComment: TXamlText = (
    EN: 'New WinUI 3 application (Windows App SDK 2) built in the designer, VCL style';
    FR: 'Nouvelle application WinUI 3 (Windows App SDK 2) conçue au designer, façon VCL';
    DE: 'Neue WinUI 3-Anwendung (Windows App SDK 2), im Designer gestaltet wie in der VCL';
    JA: 'デザイナーで VCL のように作成する新しい WinUI 3 アプリケーション (Windows App SDK 2)');
  sFormWizardName: TXamlText = (EN: 'WinUI 3 Form'; FR: 'Fiche WinUI 3'; DE: 'WinUI 3-Formular';
    JA: 'WinUI 3 フォーム');
  sFormWizardComment: TXamlText = (EN: 'New WinUI 3 form (window) for the active project';
    FR: 'Nouvelle fiche (fenêtre) WinUI 3 pour le projet actif';
    DE: 'Neues WinUI 3-Formular (Fenster) für das aktive Projekt';
    JA: 'アクティブなプロジェクト用の新しい WinUI 3 フォーム (ウィンドウ)');
  sDialogWizardName: TXamlText = (EN: 'WinUI 3 Dialog'; FR: 'Boîte de dialogue WinUI 3';
    DE: 'WinUI 3-Dialogfeld'; JA: 'WinUI 3 ダイアログ');
  sDialogWizardComment: TXamlText = (
    EN: 'Dialog built in the designer, shown by ShowModal in a native ContentDialog';
    FR: 'Boîte de dialogue conçue au designer, affichée par ShowModal dans un ContentDialog natif';
    DE: 'Im Designer gestaltetes Dialogfeld, von ShowModal in einem nativen ContentDialog angezeigt';
    JA: 'デザイナーで作成し、ShowModal でネイティブの ContentDialog に表示するダイアログ');
  sPageWizardName: TXamlText = (EN: 'WinUI 3 Page'; FR: 'Page WinUI 3'; DE: 'WinUI 3-Seite';
    JA: 'WinUI 3 ページ');
  sPageWizardComment: TXamlText = (
    EN: 'Page built in the designer like a frame, shown by native navigation in a TWUIFrame';
    FR: 'Page conçue au designer comme un cadre, affichée par la navigation native d''un TWUIFrame';
    DE: 'Wie ein Frame im Designer gestaltete Seite, per nativer Navigation in einem TWUIFrame angezeigt';
    JA: 'フレームのようにデザイナーで作成し、TWUIFrame のネイティブ ナビゲーションで表示するページ');
  sPageRegisterComment: TXamlText = (
    EN: '// name known to TWUIFrame.StartPage and TWUINavItem.PageClass';
    FR: '// nom connu de TWUIFrame.StartPage et de TWUINavItem.PageClass';
    DE: '// Name für TWUIFrame.StartPage und TWUINavItem.PageClass';
    JA: '// TWUIFrame.StartPage と TWUINavItem.PageClass で使う名前');
  // pages de la palette (après le préfixe « WinUI 3 », voir PalettePage)
  sPalBasicInput: TXamlText = (EN: 'Basic input'; FR: 'Saisie de base'; DE: 'Grundlegende Eingabe';
    JA: '基本入力');
  sPalText: TXamlText = (EN: 'Text'; FR: 'Texte'; DE: 'Text'; JA: 'テキスト');
  sPalDateTime: TXamlText = (EN: 'Date and time'; FR: 'Date et heure'; DE: 'Datum und Uhrzeit';
    JA: '日付と時刻');
  sPalCollections: TXamlText = (EN: 'Collections'; FR: 'Collections'; DE: 'Sammlungen';
    JA: 'コレクション');
  sPalNavigation: TXamlText = (EN: 'Navigation'; FR: 'Navigation'; DE: 'Navigation';
    JA: 'ナビゲーション');
  sPalMenus: TXamlText = (EN: 'Menus and toolbars'; FR: 'Menus et barres d''outils';
    DE: 'Menüs und Symbolleisten'; JA: 'メニューとツール バー');
  sPalLayout: TXamlText = (EN: 'Layout'; FR: 'Disposition'; DE: 'Layout'; JA: 'レイアウト');
  sPalStatus: TXamlText = (EN: 'Status and info'; FR: 'État et informations'; DE: 'Status und Info';
    JA: '状態と情報');
  sPalDialogs: TXamlText = (EN: 'Dialogs and flyouts'; FR: 'Dialogues et flyouts';
    DE: 'Dialoge und Flyouts'; JA: 'ダイアログとフライアウト');
  sPalMedia: TXamlText = (EN: 'Media'; FR: 'Média'; DE: 'Medien'; JA: 'メディア');
  sPalStyles: TXamlText = (EN: 'Styles'; FR: 'Styles'; DE: 'Stile'; JA: 'スタイル');
  sPalAI: TXamlText = (EN: 'AI'; FR: 'IA'; DE: 'KI'; JA: 'AI');
  sVerbStyleEditor: TXamlText = (EN: 'Style editor…'; FR: 'Éditeur de styles…'; DE: 'Stil-Editor…';
    JA: 'スタイル エディター…');
  // code généré (commentaires, comme ceux de la VCL dans la langue de l'IDE)
  sPrivateDecl: TXamlText = (EN: 'Private declarations'; FR: 'Déclarations privées';
    DE: 'Private-Deklarationen'; JA: 'Private 宣言');
  sPublicDecl: TXamlText = (EN: 'Public declarations'; FR: 'Déclarations publiques';
    DE: 'Public-Deklarationen'; JA: 'Public 宣言');
  sProgramComment: TXamlText = (
    EN: '// WinUI 3 application (WinUI for Delphi). WinUI.App must stay after Vcl.Forms:'#13#10 +
      '// "Application" then means the WinUI 3 application, not the VCL one.';
    FR: '// Application WinUI 3 (WinUI for Delphi). WinUI.App doit rester après Vcl.Forms :'#13#10 +
      '// "Application" désigne alors l''application WinUI 3, pas celle de la VCL.';
    DE: '// WinUI 3-Anwendung (WinUI for Delphi). WinUI.App muss nach Vcl.Forms stehen:'#13#10 +
      '// "Application" bezeichnet dann die WinUI 3-Anwendung, nicht die der VCL.';
    JA: '// WinUI 3 アプリケーション (WinUI for Delphi)。WinUI.App は Vcl.Forms の後に置いてください:'#13#10 +
      '// "Application" は VCL ではなく WinUI 3 のアプリケーションを指します。');
  // verbes des éditeurs de composants (clic droit dans le concepteur)
  sVerbAddPage: TXamlText = (EN: 'Add page'; FR: 'Ajouter une page'; DE: 'Seite hinzufügen';
    JA: 'ページの追加');
  sVerbAddSubPage: TXamlText = (EN: 'Add subpage'; FR: 'Ajouter une sous-page'; DE: 'Unterseite hinzufügen';
    JA: 'サブページの追加');
  sVerbNextPage: TXamlText = (EN: 'Next page'; FR: 'Page suivante'; DE: 'Nächste Seite'; JA: '次のページ');
  sVerbPrevPage: TXamlText = (EN: 'Previous page'; FR: 'Page précédente'; DE: 'Vorherige Seite';
    JA: '前のページ');
  sVerbNewPage: TXamlText = (EN: 'New page'; FR: 'Nouvelle page'; DE: 'Neue Seite'; JA: '新しいページ');
  sVerbNewTab: TXamlText = (EN: 'New tab'; FR: 'Nouvel onglet'; DE: 'Neue Registerkarte'; JA: '新しいタブ');
  sVerbNextTab: TXamlText = (EN: 'Next tab'; FR: 'Onglet suivant'; DE: 'Nächste Registerkarte';
    JA: '次のタブ');
  sVerbPrevTab: TXamlText = (EN: 'Previous tab'; FR: 'Onglet précédent'; DE: 'Vorherige Registerkarte';
    JA: '前のタブ');
  sVerbEditCommands: TXamlText = (EN: 'Edit commands...'; FR: 'Modifier les commandes...';
    DE: 'Befehle bearbeiten...'; JA: 'コマンドの編集...');
  sVerbNewButton: TXamlText = (EN: 'New button'; FR: 'Nouveau bouton'; DE: 'Neue Schaltfläche';
    JA: '新しいボタン');
  sVerbNewSeparator: TXamlText = (EN: 'New separator'; FR: 'Nouveau séparateur'; DE: 'Neues Trennzeichen';
    JA: '新しい区切り線');
  sVerbColumns: TXamlText = (EN: 'Columns...'; FR: 'Colonnes...'; DE: 'Spalten...'; JA: '列...');
  sVerbRows: TXamlText = (EN: 'Rows...'; FR: 'Lignes...'; DE: 'Zeilen...'; JA: '行...');
  sVerbAddColumn: TXamlText = (EN: 'Add column'; FR: 'Ajouter une colonne'; DE: 'Spalte hinzufügen';
    JA: '列の追加');
  sVerbAddRow: TXamlText = (EN: 'Add row'; FR: 'Ajouter une ligne'; DE: 'Zeile hinzufügen'; JA: '行の追加');
  sVerbEditItems: TXamlText = (EN: 'Edit items...'; FR: 'Modifier les éléments...';
    DE: 'Elemente bearbeiten...'; JA: '項目の編集...');
  sVerbNewMenu: TXamlText = (EN: 'New menu'; FR: 'Nouveau menu'; DE: 'Neues Menü'; JA: '新しいメニュー');
  sVerbNewSubItem: TXamlText = (EN: 'New subitem (of the last item)';
    FR: 'Nouveau sous-élément (du dernier élément)'; DE: 'Neues Unterelement (des letzten Elements)';
    JA: '新しいサブ項目 (最後の項目の下)');
  sVerbNewItem: TXamlText = (EN: 'New item'; FR: 'Nouvel élément'; DE: 'Neues Element'; JA: '新しい項目');
  // libellés par défaut des éléments ajoutés (suivis d'un numéro)
  sDefPage: TXamlText = (EN: 'Page %d'; FR: 'Page %d'; DE: 'Seite %d'; JA: 'ページ %d');
  sDefTab: TXamlText = (EN: 'Tab %d'; FR: 'Onglet %d'; DE: 'Registerkarte %d'; JA: 'タブ %d');
  sDefMenu: TXamlText = (EN: 'Menu %d'; FR: 'Menu %d'; DE: 'Menü %d'; JA: 'メニュー %d');
  sDefSubItem: TXamlText = (EN: 'Subitem %d'; FR: 'Sous-élément %d'; DE: 'Unterelement %d'; JA: 'サブ項目 %d');
  sDefItem: TXamlText = (EN: 'Item %d'; FR: 'Élément %d'; DE: 'Element %d'; JA: '項目 %d');
  sDefCommand: TXamlText = (EN: 'Command %d'; FR: 'Commande %d'; DE: 'Befehl %d'; JA: 'コマンド %d');
  // contrôle VCL déposé sur une fiche WinUI
  sVclControlRefused: TXamlText = (
    EN: '%s is a VCL control: it is not shown in a WinUI form. ' +
      'Use the equivalent WinUI for Delphi control (WinUI 3 palette, e.g. TWUICheckBox).';
    FR: '%s est un contrôle VCL : il ne s''affiche pas dans une fiche WinUI. ' +
      'Utilisez le contrôle WinUI for Delphi équivalent (palette WinUI 3, ex. TWUICheckBox).';
    DE: '%s ist ein VCL-Steuerelement: Es wird in einem WinUI-Formular nicht angezeigt. ' +
      'Verwenden Sie das entsprechende WinUI for Delphi-Steuerelement (Palette WinUI 3, z. B. TWUICheckBox).';
    JA: '%s は VCL コントロールのため、WinUI フォームには表示されません。' +
      '同等の WinUI for Delphi コントロール (WinUI 3 パレット、例: TWUICheckBox) を使用してください。');
  // boîte « À propos » de l'IDE
  sKitDescription: TXamlText = (
    EN: 'WinUI 3 components (Windows App SDK 2) for Delphi: VCL-style palette ' +
      'and designer, real WinUI windows, LiveBindings, VCL host forms.';
    FR: 'Composants WinUI 3 (Windows App SDK 2) pour Delphi : palette ' +
      'et designer façon VCL, vraies fenêtres WinUI, LiveBindings, fiches VCL hôtes.';
    DE: 'WinUI 3-Komponenten (Windows App SDK 2) für Delphi: Palette und Designer ' +
      'wie in der VCL, echte WinUI-Fenster, LiveBindings, VCL-Hostformulare.';
    JA: 'Delphi 用 WinUI 3 コンポーネント (Windows App SDK 2): VCL と同じパレットと' +
      'デザイナー、本物の WinUI ウィンドウ、LiveBindings、VCL ホスト フォーム。');
  // écran d'accueil et « À propos » : licence (%s : nom de la licence)
  sKitLicense: TXamlText = (
    EN: 'Open source - %s';
    FR: 'Open source - %s';
    DE: 'Open Source - %s';
    JA: 'オープンソース - %s');
  // « À propos » : version (%s), licence (%s), adresse de la licence (%s)
  sKitAboutVersion: TXamlText = (
    EN: 'Version %s. Distributed under the %s: %s';
    FR: 'Version %s. Distribué sous %s : %s';
    DE: 'Version %s. Lizenziert unter der %s: %s';
    JA: 'バージョン %s。%s で配布: %s');

type
  TWUISourceFile = class(TInterfacedObject, IOTAFile)
  private
    FSource: string;
  public
    constructor Create(const ASource: string);
    function GetSource: string;
    function GetAge: TDateTime;
  end;

  // ---------------------------------------------------------- Créateur de fiche
  TWUIFormCreator = class(TInterfacedObject, IOTACreator, IOTAModuleCreator)
  private
    FOwner: IOTAModule;
    FMainForm: Boolean;
    FDialog: Boolean;     // TWinUIDialog (boîte de dialogue) au lieu de TWinUIForm
    FPage: Boolean;       // TWinUIPage (page cadre) au lieu de TWinUIForm
  public
    constructor Create(const AOwner: IOTAModule; AMainForm: Boolean; ADialog: Boolean = False;
      APage: Boolean = False);
    // IOTACreator
    function GetCreatorType: string;
    function GetExisting: Boolean;
    function GetFileSystem: string;
    function GetOwner: IOTAModule;
    function GetUnnamed: Boolean;
    // IOTAModuleCreator
    function GetAncestorName: string;
    function GetImplFileName: string;
    function GetIntfFileName: string;
    function GetFormName: string;
    function GetMainForm: Boolean;
    function GetShowForm: Boolean;
    function GetShowSource: Boolean;
    function NewFormFile(const FormIdent, AncestorIdent: string): IOTAFile;
    function NewImplSource(const ModuleIdent, FormIdent, AncestorIdent: string): IOTAFile;
    function NewIntfSource(const ModuleIdent, FormIdent, AncestorIdent: string): IOTAFile;
    procedure FormCreated(const FormEditor: IOTAFormEditor);
  end;

  // ---------------------------------------------------------- Créateur de projet
  TWUIProjectCreator = class(TInterfacedObject, IOTACreator, IOTAProjectCreator,
    IOTAProjectCreator50, IOTAProjectCreator80, IOTAProjectCreator160, IOTAProjectCreator190)
  private
    FFileName: string;
  public
    constructor Create;
    // IOTACreator
    function GetCreatorType: string;
    function GetExisting: Boolean;
    function GetFileSystem: string;
    function GetOwner: IOTAModule;
    function GetUnnamed: Boolean;
    // IOTAProjectCreator
    function GetFileName: string;
    function GetOptionFileName: string;
    function GetShowSource: Boolean;
    procedure NewDefaultModule;
    function NewOptionSource(const ProjectName: string): IOTAFile;
    procedure NewProjectResource(const Project: IOTAProject);
    function NewProjectSource(const ProjectName: string): IOTAFile;
    // IOTAProjectCreator50
    procedure NewDefaultProjectModule(const Project: IOTAProject);
    // IOTAProjectCreator80
    function GetProjectPersonality: string;
    // IOTAProjectCreator160
    function GetFrameworkType: string;
    function GetPlatforms: TArray<string>;
    function GetPreferredPlatform: string;
    procedure SetInitialOptions(const NewProject: IOTAProject);
    // IOTAProjectCreator190 : sans elle, l'IDE n'appelle pas GetFrameworkType ; le projet
    // est créé sans framework et l'IDE demande d'activer la VCL à l'ajout de la fiche
    function GetSupportedPlatforms: TArray<string>;
  end;

  // ---------------------------------------------------------- Assistants (Fichier > Nouveau > Autre)
  TWUICustomWizard = class(TNotifierObject, IOTAWizard, IOTARepositoryWizard,
    IOTARepositoryWizard60, IOTARepositoryWizard80, IOTARepositoryWizard160)
  public
    // IOTAWizard
    function GetIDString: string; virtual; abstract;
    function GetName: string; virtual; abstract;
    function GetState: TWizardState;
    procedure Execute; virtual; abstract;
    // Icône (ressource ICON de WinUIForDelphiLogo.res)
    function GetIconName: string; virtual; abstract;
    // IOTARepositoryWizard
    function GetAuthor: string;
    function GetComment: string; virtual; abstract;
    function GetPage: string;
    function GetGlyph: THandle;
    // IOTARepositoryWizard60
    function GetDesigner: string;
    // IOTARepositoryWizard80
    function GetGalleryCategory: IOTAGalleryCategory;
    function GetPersonality: string;
    // IOTARepositoryWizard160
    function GetFrameworkTypes: TArray<string>;
    function GetPlatforms: TArray<string>;
  end;

  TWUIProjectWizard = class(TWUICustomWizard, IOTAProjectWizard)
  public
    function GetIDString: string; override;
    function GetIconName: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  TWUIFormWizard = class(TWUICustomWizard, IOTAFormWizard)
  public
    function GetIDString: string; override;
    function GetIconName: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  TWUIDialogWizard = class(TWUICustomWizard, IOTAFormWizard)
  public
    function GetIDString: string; override;
    function GetIconName: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  TWUIPageWizard = class(TWUICustomWizard, IOTAFormWizard)
  public
    function GetIDString: string; override;
    function GetIconName: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

function ActiveProject: IOTAProject;
var
  Group: IOTAProjectGroup;
  Services: IOTAModuleServices;
begin
  Result := nil;
  Services := BorlandIDEServices as IOTAModuleServices;
  Group := Services.MainProjectGroup;
  if Group <> nil then
    Result := Group.ActiveProject;
end;

function GalleryCategory: IOTAGalleryCategory;
var
  Manager: IOTAGalleryCategoryManager;
begin
  Manager := BorlandIDEServices as IOTAGalleryCategoryManager;
  Result := Manager.FindCategory(CATEGORY_ID);
  if Result = nil then
    Result := Manager.AddCategory(Manager.FindCategory(sCategoryDelphiNew), CATEGORY_ID, 'WinUI for Delphi');
end;

{ TWUISourceFile }

constructor TWUISourceFile.Create(const ASource: string);
begin
  inherited Create;
  FSource := ASource;
end;

function TWUISourceFile.GetAge: TDateTime;
begin
  Result := -1;
end;

function TWUISourceFile.GetSource: string;
begin
  Result := FSource;
end;

{ TWUIFormCreator }

constructor TWUIFormCreator.Create(const AOwner: IOTAModule; AMainForm: Boolean; ADialog: Boolean;
  APage: Boolean);
begin
  inherited Create;
  FOwner := AOwner;
  FMainForm := AMainForm and not APage;
  FDialog := ADialog;
  FPage := APage;
end;

function TWUIFormCreator.GetCreatorType: string;
begin
  Result := sForm;
end;

function TWUIFormCreator.GetExisting: Boolean;
begin
  Result := False;
end;

function TWUIFormCreator.GetFileSystem: string;
begin
  Result := '';
end;

function TWUIFormCreator.GetOwner: IOTAModule;
begin
  Result := FOwner;
end;

function TWUIFormCreator.GetUnnamed: Boolean;
begin
  Result := True;
end;

function TWUIFormCreator.GetAncestorName: string;
begin
  if FPage then
    Result := 'WinUIPage'
  else if FDialog then
    Result := 'WinUIDialog'
  else
    Result := 'WinUIForm';
end;

function TWUIFormCreator.GetImplFileName: string;
begin
  Result := '';
end;

function TWUIFormCreator.GetIntfFileName: string;
begin
  Result := '';
end;

function TWUIFormCreator.GetFormName: string;
begin
  Result := '';
end;

function TWUIFormCreator.GetMainForm: Boolean;
begin
  Result := FMainForm;
end;

function TWUIFormCreator.GetShowForm: Boolean;
begin
  Result := True;
end;

function TWUIFormCreator.GetShowSource: Boolean;
begin
  Result := True;
end;

function TWUIFormCreator.NewFormFile(const FormIdent, AncestorIdent: string): IOTAFile;
begin
  Result := nil;
end;

function TWUIFormCreator.NewImplSource(const ModuleIdent, FormIdent, AncestorIdent: string): IOTAFile;
const
  Src =
    'unit %0:s;'#13#10 +
    #13#10 +
    'interface'#13#10 +
    #13#10 +
    'uses'#13#10 +
    '  Winapi.Windows, System.SysUtils, System.Classes, Vcl.Controls,'#13#10 +
    '  WinUI.Forms, WinUI.Controls, WinUI.App;'#13#10 +
    #13#10 +
    'type'#13#10 +
    '  T%1:s = class(T%2:s)'#13#10 +
    '  private'#13#10 +
    '    { %3:s }'#13#10 +
    '  public'#13#10 +
    '    { %4:s }'#13#10 +
    '  end;'#13#10 +
    #13#10 +
    'var'#13#10 +
    '  %1:s: T%1:s;'#13#10 +
    #13#10 +
    'implementation'#13#10 +
    #13#10 +
    '{$R *.dfm}'#13#10 +
    #13#10 +
    'end.'#13#10;
  // Page : pas de variable globale (le Frame crée les pages), classe enregistrée
  // pour être retrouvée par son nom (StartPage, PageClass)
  PageSrc =
    'unit %0:s;'#13#10 +
    #13#10 +
    'interface'#13#10 +
    #13#10 +
    'uses'#13#10 +
    '  Winapi.Windows, System.SysUtils, System.Classes, System.Variants, Vcl.Controls,'#13#10 +
    '  WinUI.Controls, WinUI.Pages;'#13#10 +
    #13#10 +
    'type'#13#10 +
    '  T%1:s = class(T%2:s)'#13#10 +
    '  private'#13#10 +
    '    { %3:s }'#13#10 +
    '  public'#13#10 +
    '    { %4:s }'#13#10 +
    '  end;'#13#10 +
    #13#10 +
    'implementation'#13#10 +
    #13#10 +
    '{$R *.dfm}'#13#10 +
    #13#10 +
    'initialization'#13#10 +
    '  %5:s'#13#10 +
    '  RegisterClass(T%1:s);'#13#10 +
    #13#10 +
    'end.'#13#10;
begin
  if FPage then
    Result := TWUISourceFile.Create(Format(PageSrc, [ModuleIdent, FormIdent, AncestorIdent,
      XT(sPrivateDecl), XT(sPublicDecl), XT(sPageRegisterComment)]))
  else
    Result := TWUISourceFile.Create(Format(Src, [ModuleIdent, FormIdent, AncestorIdent, XT(sPrivateDecl),
      XT(sPublicDecl)]));
end;

function TWUIFormCreator.NewIntfSource(const ModuleIdent, FormIdent, AncestorIdent: string): IOTAFile;
begin
  Result := nil;
end;

// Boîte de dialogue : boutons OK / Annuler et taille de contenu habituelle
procedure TWUIFormCreator.FormCreated(const FormEditor: IOTAFormEditor);
var
  Root: IOTAComponent;
  S: string;
  N: Integer;
begin
  if not FDialog and not FPage then
    Exit;
  Root := FormEditor.GetRootComponent;
  if Root = nil then
    Exit;
  // Page : taille de la zone de contenu habituelle (le cadre de la VCL fait 320 x 240)
  if FPage then
  begin
    N := 640;
    Root.SetPropByName('Width', N);
    N := 480;
    Root.SetPropByName('Height', N);
    Exit;
  end;
  // libellés de la VCL, dans la langue de l'IDE (sans le '&' des raccourcis)
  S := LoadResString(@SMsgDlgOK).Replace('&', '');
  Root.SetPropByName('PrimaryButtonText', S);
  S := LoadResString(@SMsgDlgCancel).Replace('&', '');
  Root.SetPropByName('CloseButtonText', S);
  N := 400;
  Root.SetPropByName('ClientWidth', N);
  N := 200;
  Root.SetPropByName('ClientHeight', N);
end;

{ TWUIProjectCreator }

// L'IDE exige un nom de fichier complet pour le nouveau projet (sinon violation
// d'accès dans TDelphiProjectModuleHandler.Validate) : ProjectN.dpr libre dans
// le dossier des projets (BDSPROJECTSDIR).
constructor TWUIProjectCreator.Create;
var
  Dir: string;
  N: Integer;
begin
  inherited Create;
  Dir := GetEnvironmentVariable('BDSPROJECTSDIR');
  if (Dir = '') or not DirectoryExists(Dir) then
    Dir := GetCurrentDir;
  N := 1;
  repeat
    FFileName := IncludeTrailingPathDelimiter(Dir) + 'WinUIProject' + IntToStr(N) + '.dpr';
    Inc(N);
  until not FileExists(FFileName) and not FileExists(ChangeFileExt(FFileName, '.dproj'));
end;

function TWUIProjectCreator.GetCreatorType: string;
begin
  Result := sApplication; // le source fourni par NewProjectSource remplace celui par défaut
end;

function TWUIProjectCreator.GetExisting: Boolean;
begin
  Result := False;
end;

function TWUIProjectCreator.GetFileSystem: string;
begin
  Result := '';
end;

function TWUIProjectCreator.GetOwner: IOTAModule;
begin
  Result := (BorlandIDEServices as IOTAModuleServices).MainProjectGroup;
end;

function TWUIProjectCreator.GetUnnamed: Boolean;
begin
  Result := True;
end;

function TWUIProjectCreator.GetFileName: string;
begin
  Result := FFileName;
end;

function TWUIProjectCreator.GetOptionFileName: string;
begin
  Result := '';
end;

function TWUIProjectCreator.GetShowSource: Boolean;
begin
  Result := False;
end;

procedure TWUIProjectCreator.NewDefaultModule;
begin
end;

function TWUIProjectCreator.NewOptionSource(const ProjectName: string): IOTAFile;
begin
  Result := nil;
end;

procedure TWUIProjectCreator.NewProjectResource(const Project: IOTAProject);
begin
end;

function TWUIProjectCreator.NewProjectSource(const ProjectName: string): IOTAFile;
const
  Src =
    'program %0:s;'#13#10 +
    #13#10 +
    '%1:s'#13#10 +
    'uses'#13#10 +
    '  Vcl.Forms,'#13#10 +
    '  WinUI.App;'#13#10 +
    #13#10 +
    '{$R *.res}'#13#10 +
    #13#10 +
    'begin'#13#10 +
    '  Application.Initialize;'#13#10 +
    '  Application.Run;'#13#10 +
    'end.'#13#10;
begin
  Result := TWUISourceFile.Create(Format(Src, [ProjectName, XT(sProgramComment)]));
end;

procedure TWUIProjectCreator.NewDefaultProjectModule(const Project: IOTAProject);
begin
  (BorlandIDEServices as IOTAModuleServices).CreateModule(TWUIFormCreator.Create(Project, True));
end;

function TWUIProjectCreator.GetProjectPersonality: string;
begin
  Result := sDelphiPersonality;
end;

function TWUIProjectCreator.GetFrameworkType: string;
begin
  Result := sFrameworkTypeVCL;
end;

function TWUIProjectCreator.GetSupportedPlatforms: TArray<string>;
begin
  Result := ['Win32', 'Win64'];
end;

function TWUIProjectCreator.GetPlatforms: TArray<string>;
begin
  Result := ['Win32', 'Win64'];
end;

function TWUIProjectCreator.GetPreferredPlatform: string;
begin
  Result := 'Win32';
end;

procedure TWUIProjectCreator.SetInitialOptions(const NewProject: IOTAProject);
var
  Configs: IOTAProjectOptionsConfigurations;
begin
  if Supports(NewProject.ProjectOptions, IOTAProjectOptionsConfigurations, Configs) then
    Configs.BaseConfiguration.Value['DCC_UnitSearchPath'] :=
      string.Join(';', WUISourceDirs) + ';$(DCC_UnitSearchPath)';
end;

{ TWUICustomWizard }

function TWUICustomWizard.GetState: TWizardState;
begin
  Result := [wsEnabled];
end;

function TWUICustomWizard.GetAuthor: string;
begin
  Result := 'WinUI for Delphi';
end;

function TWUICustomWizard.GetPage: string;
begin
  Result := 'WinUI for Delphi';
end;

function TWUICustomWizard.GetGlyph: THandle;
begin
  // icône partagée du module : Windows choisit la taille selon l'échelle d'affichage
  Result := LoadIcon(HInstance, PChar(GetIconName));
end;

function TWUICustomWizard.GetDesigner: string;
begin
  Result := dVCL;
end;

function TWUICustomWizard.GetGalleryCategory: IOTAGalleryCategory;
begin
  Result := GalleryCategory;
end;

function TWUICustomWizard.GetPersonality: string;
begin
  Result := sDelphiPersonality;
end;

function TWUICustomWizard.GetFrameworkTypes: TArray<string>;
begin
  Result := [sFrameworkTypeVCL];
end;

function TWUICustomWizard.GetPlatforms: TArray<string>;
begin
  Result := ['Win32', 'Win64'];
end;

{ TWUIProjectWizard }

const
  // identifiant de l'assistant projet (aussi utilisé par le menu Fichier > Nouveau)
  sProjectWizardId = 'WinUIForDelphi.ProjectWizard';

function TWUIProjectWizard.GetIconName: string;
begin
  Result := 'WUIWIZAPP';
end;

function TWUIProjectWizard.GetIDString: string;
begin
  Result := sProjectWizardId;
end;

function TWUIProjectWizard.GetName: string;
begin
  Result := XT(sAppWizardName);
end;

function TWUIProjectWizard.GetComment: string;
begin
  Result := XT(sAppWizardComment);
end;

procedure TWUIProjectWizard.Execute;
begin
  (BorlandIDEServices as IOTAModuleServices).CreateModule(TWUIProjectCreator.Create);
end;

{ TWUIFormWizard }

function TWUIFormWizard.GetIconName: string;
begin
  Result := 'WUIWIZFORM';
end;

function TWUIFormWizard.GetIDString: string;
begin
  Result := 'WinUIForDelphi.FormWizard';
end;

function TWUIFormWizard.GetName: string;
begin
  Result := XT(sFormWizardName);
end;

function TWUIFormWizard.GetComment: string;
begin
  Result := XT(sFormWizardComment);
end;

procedure TWUIFormWizard.Execute;
begin
  (BorlandIDEServices as IOTAModuleServices).CreateModule(TWUIFormCreator.Create(ActiveProject, False));
end;

{ TWUIDialogWizard }

function TWUIDialogWizard.GetIconName: string;
begin
  Result := 'WUIWIZDIALOG';
end;

function TWUIDialogWizard.GetIDString: string;
begin
  Result := 'WinUIForDelphi.DialogWizard';
end;

function TWUIDialogWizard.GetName: string;
begin
  Result := XT(sDialogWizardName);
end;

function TWUIDialogWizard.GetComment: string;
begin
  Result := XT(sDialogWizardComment);
end;

procedure TWUIDialogWizard.Execute;
begin
  (BorlandIDEServices as IOTAModuleServices).CreateModule(TWUIFormCreator.Create(ActiveProject, False, True));
end;

{ TWUIPageWizard }

function TWUIPageWizard.GetIconName: string;
begin
  Result := 'WUIWIZXAMLPAGE';   // même icône que la page XAML
end;

function TWUIPageWizard.GetIDString: string;
begin
  Result := 'WinUIForDelphi.PageWizard';
end;

function TWUIPageWizard.GetName: string;
begin
  Result := XT(sPageWizardName);
end;

function TWUIPageWizard.GetComment: string;
begin
  Result := XT(sPageWizardComment);
end;

procedure TWUIPageWizard.Execute;
begin
  (BorlandIDEServices as IOTAModuleServices).CreateModule(
    TWUIFormCreator.Create(ActiveProject, False, False, True));
end;

{ Éditeurs }

type
  // Clic droit sur la NavigationView : comme "Nouvelle page" d'un TPageControl
  TWUINavigationViewEditor = class(TComponentEditor)
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
  end;

  // Clic droit sur un TWUIPageControl ou un de ses onglets : comme TPageControl
  TWUIPageControlEditor = class(TComponentEditor)
  private
    function PageControl: TWUIPageControl;
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
  end;

  // TWUIFlipView : pages ajoutées par le menu contextuel, comme les onglets
  TWUIFlipViewEditor = class(TComponentEditor)
  private
    function FlipView: TWUIFlipView;
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
  end;

  // Double-clic sur une TWUICommandBar : éditeur de collection des commandes
  TWUICommandBarEditor = class(TComponentEditor)
  private
    procedure AddItem(AKind: TWUICommandKind);
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
    procedure Edit; override;
  end;

  // TWUIMenuBar / TWUIContextMenu : éditeur des éléments (liste plate + Level,
  // indentée comme un arbre) et ajouts rapides
  TWUIMenuEntriesEditor = class(TComponentEditor)
  private
    function Entries: TWUIMenuEntries;
    function IsBar: Boolean;
    procedure AddEntry(ALevel: Integer; AKind: TWUIMenuEntryKind; const ACaption: string);
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
    procedure Edit; override;
  end;

  // TWUIGrid (Grid native) : double-clic = colonnes ; clic droit : lignes, ajouts
  TWUIGridEditor = class(TComponentEditor)
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
    procedure Edit; override;
  end;

  // Composant LiveBindings sur une fiche WinUI : ajoute WinUI.Bind à la
  // clause uses (éditeurs de liste et membres observables des contrôles)
  TWUIBindSelectionEditor = class(TSelectionEditor)
  public
    procedure RequiresUnits(Proc: TGetStrProc); override;
  end;

  // Éléments d'un TWUIMainMenu / TWUIPopupMenu : le concepteur de menus crée
  // des TMenuItem, sans propriété Glyph. Ce filtre ajoute à l'inspecteur une
  // propriété « Glyph » (symboles WinUI) qui lit et écrit TMenuItem.ImageName.
  TWUIMenuItemSelectionEditor = class(TSelectionEditor, ISelectionPropertyFilter)
  public
    procedure FilterProperties(const ASelection: IDesignerSelections;
      const ASelectionProperties: IInterfaceList);
  end;

  TWUIMenuGlyphProperty = class(TStringProperty)
  public
    procedure Bind(Index: Integer; AItem: TMenuItem);
    function GetName: string; override;
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

  // Éditeur de styles du TWUIStyleBook (double-clic)
  TWUIStyleBookEditor = class(TComponentEditor)
  public
    function GetVerbCount: Integer; override;
    function GetVerb(Index: Integer): string; override;
    procedure ExecuteVerb(Index: Integer); override;
    procedure Edit; override;
  end;

  // Liste déroulante des styles (TWUIStyleManager.StyleNames) : WinUIStyleName
  TWUIStyleNameProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

  // Liste déroulante des champs du jeu lié : TWUIFieldLink.FieldName (TWUIDataBinder.Links)
  TWUIBinderFieldProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

  // Liste déroulante des symboles WinUI pour TWUINavItem.Icon
  TWUIIconProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

  // Liste déroulante des pages cadres (TWinUIPage) du projet actif : TWUIFrame.StartPage,
  // TWUINavItem.PageClass, TWUINavigationView.SettingsPageClass
  TWUIPageClassProperty = class(TStringProperty)
  public
    function GetAttributes: TPropertyAttributes; override;
    procedure GetValues(Proc: TGetStrProc); override;
  end;

{ TWUIStyleBookEditor }

function TWUIStyleBookEditor.GetVerbCount: Integer;
begin
  Result := 1;
end;

function TWUIStyleBookEditor.GetVerb(Index: Integer): string;
begin
  Result := XT(sVerbStyleEditor);
end;

procedure TWUIStyleBookEditor.Edit;
begin
  ExecuteVerb(0);
end;

procedure TWUIStyleBookEditor.ExecuteVerb(Index: Integer);
begin
  var Book := Component as TWUIStyleBook;
  var Styles: TArray<string> := nil;
  for var I := 0 to Book.Styles.Count - 1 do
    Styles := Styles + [Book.Styles[I].Xaml.Text];
  var App := Book.WinUIStyleName;
  if not WUIEditStyles(Styles, App) then
    Exit;
  Book.Styles.BeginUpdate;
  try
    Book.Styles.Clear;
    for var X in Styles do
      Book.Styles.Add.Xaml.Text := X;
  finally
    Book.Styles.EndUpdate;   // styles enregistrés, aperçus redessinés
  end;
  Book.WinUIStyleName := App;
  Designer.Modified;
end;

{ TWUIStyleNameProperty }

function TWUIStyleNameProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paValueList, paMultiSelect, paRevertable];
end;

procedure TWUIStyleNameProperty.GetValues(Proc: TGetStrProc);
begin
  for var N in TWUIStyleManager.StyleNames do
    Proc(N);
end;

function TWUIBinderFieldProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paValueList, paSortList, paRevertable];
end;

procedure TWUIBinderFieldProperty.GetValues(Proc: TGetStrProc);
begin
  var L := GetComponent(0) as TWUIFieldLink;
  var B := L.Binder;
  if (B = nil) or (B.DataSource = nil) or (B.DataSource.DataSet = nil) then
    Exit;
  var DS := B.DataSource.DataSet;
  if DS.Fields.Count > 0 then
    for var I := 0 to DS.Fields.Count - 1 do
      Proc(DS.Fields[I].FieldName)
  else
  begin
    // champs non persistants : définitions du jeu
    try
      DS.FieldDefs.Update;
    except
      // jeu non ouvrable en conception : liste vide
    end;
    for var I := 0 to DS.FieldDefs.Count - 1 do
      Proc(DS.FieldDefs[I].Name);
  end;
end;

function TWUINavigationViewEditor.GetVerbCount: Integer;
begin
  Result := 4;
end;

function TWUINavigationViewEditor.GetVerb(Index: Integer): string;
begin
  case Index of
    0: Result := XT(sVerbAddPage);
    1: Result := XT(sVerbAddSubPage);
    2: Result := XT(sVerbNextPage);
    3: Result := XT(sVerbPrevPage);
  end;
end;

procedure TWUINavigationViewEditor.ExecuteVerb(Index: Integer);
var
  Nav: TWUINavigationView;
  Page: TWUIPanel;
  Item, Parent: TWUINavItem;
  Pos: Integer;
begin
  Nav := Component as TWUINavigationView;
  case Index of
    0, 1:
      begin
        // Sous-page : insérée après les sous-éléments de l'élément sélectionné
        Parent := nil;
        if (Index = 1) and (Nav.ItemIndex >= 0) and (Nav.ItemIndex < Nav.Items.Count) then
          Parent := Nav.Items[Nav.ItemIndex];
        Page := Designer.CreateComponent(TWUIPanel, Nav, 0, 0, 100, 100) as TWUIPanel;
        Page.Align := alClient;
        Page.PanelStyle := psNone;
        if Parent <> nil then
        begin
          Pos := Parent.Index + 1;
          while (Pos < Nav.Items.Count) and (Nav.Items[Pos].Level > Parent.Level) do
            Inc(Pos);
          Item := Nav.Items.Insert(Pos) as TWUINavItem;
          Item.Level := Parent.Level + 1;
          Item.Footer := Parent.Footer;
          Parent.Expanded := True;
        end
        else
          Item := Nav.Items.Add;
        Item.Caption := Format(XT(sDefPage), [Nav.Items.Count]);
        Item.Icon := 'Document';
        Item.Page := Page;
        Nav.ItemIndex := Item.Index;
        Designer.SelectComponent(Page);
      end;
    2:
      if Nav.Items.Count > 0 then
        Nav.ItemIndex := (Nav.ItemIndex + 1) mod Nav.Items.Count;
    3:
      if Nav.Items.Count > 0 then
        Nav.ItemIndex := (Nav.ItemIndex + Nav.Items.Count - 1) mod Nav.Items.Count;
  end;
  Designer.Modified;
end;

function TWUIPageControlEditor.PageControl: TWUIPageControl;
begin
  if Component is TWUITabSheet then
    Result := TWUITabSheet(Component).PageControl
  else
    Result := Component as TWUIPageControl;
end;

function TWUIPageControlEditor.GetVerbCount: Integer;
begin
  if PageControl = nil then
    Result := 0
  else
    Result := 3;
end;

function TWUIPageControlEditor.GetVerb(Index: Integer): string;
begin
  case Index of
    0: Result := XT(sVerbNewTab);
    1: Result := XT(sVerbNextTab);
    2: Result := XT(sVerbPrevTab);
  end;
end;

procedure TWUIPageControlEditor.ExecuteVerb(Index: Integer);
var
  PC: TWUIPageControl;
  Sheet: TWUITabSheet;
begin
  PC := PageControl;
  case Index of
    0:
      begin
        Sheet := Designer.CreateComponent(TWUITabSheet, PC, 0, 0, 100, 100) as TWUITabSheet;
        Sheet.Caption := Format(XT(sDefTab), [PC.PageCount]);
        PC.ActivePage := Sheet;
        Designer.SelectComponent(Sheet);
      end;
    1: PC.SelectNextPage(True);
    2: PC.SelectNextPage(False);
  end;
  Designer.Modified;
end;

{ TWUIFlipViewEditor }

function TWUIFlipViewEditor.FlipView: TWUIFlipView;
begin
  if Component is TWUIFlipView then
    Result := TWUIFlipView(Component)
  else if Component is TWUIFlipViewPage then
    Result := TWUIFlipViewPage(Component).FlipView
  else
    Result := nil;
end;

function TWUIFlipViewEditor.GetVerbCount: Integer;
begin
  if FlipView = nil then
    Result := 0
  else
    Result := 3;
end;

function TWUIFlipViewEditor.GetVerb(Index: Integer): string;
begin
  case Index of
    0: Result := XT(sVerbNewPage);
    1: Result := XT(sVerbNextPage);
    2: Result := XT(sVerbPrevPage);
  end;
end;

procedure TWUIFlipViewEditor.ExecuteVerb(Index: Integer);
var
  FV: TWUIFlipView;
  Page: TWUIFlipViewPage;
begin
  FV := FlipView;
  case Index of
    0:
      begin
        Page := Designer.CreateComponent(TWUIFlipViewPage, FV, 0, 0, 100, 100) as TWUIFlipViewPage;
        FV.SelectedIndex := Page.PageIndex;
        Designer.SelectComponent(Page);
      end;
    1: FV.SelectNext;
    2: FV.SelectPrevious;
  end;
  Designer.Modified;
end;

function TWUICommandBarEditor.GetVerbCount: Integer;
begin
  Result := 3;
end;

function TWUICommandBarEditor.GetVerb(Index: Integer): string;
begin
  case Index of
    0: Result := XT(sVerbEditCommands);
    1: Result := XT(sVerbNewButton);
    2: Result := XT(sVerbNewSeparator);
  end;
end;

procedure TWUICommandBarEditor.Edit;
begin
  ExecuteVerb(0);
end;

{ TWUIGridEditor }

function TWUIGridEditor.GetVerbCount: Integer;
begin
  Result := 4;
end;

function TWUIGridEditor.GetVerb(Index: Integer): string;
begin
  case Index of
    0: Result := XT(sVerbColumns);
    1: Result := XT(sVerbRows);
    2: Result := XT(sVerbAddColumn);
    3: Result := XT(sVerbAddRow);
  end;
end;

procedure TWUIGridEditor.Edit;
begin
  ExecuteVerb(0);
end;

// Grid native (lignes / colonnes) : éditeurs de collection, comme un TGridPanel
procedure TWUIGridEditor.ExecuteVerb(Index: Integer);
var
  G: TWUIGrid;
begin
  G := Component as TWUIGrid;
  case Index of
    0: ShowCollectionEditor(Designer, G, G.Columns, 'Columns');
    1: ShowCollectionEditor(Designer, G, G.Rows, 'Rows');
    2:
      begin
        G.Columns.Add;
        Designer.Modified;
      end;
    3:
      begin
        G.Rows.Add;
        Designer.Modified;
      end;
  end;
end;

{ TWUIMenuEntriesEditor }

function TWUIMenuEntriesEditor.IsBar: Boolean;
begin
  Result := Component is TWUIMenuBar;
end;

function TWUIMenuEntriesEditor.Entries: TWUIMenuEntries;
begin
  if IsBar then
    Result := TWUIMenuBar(Component).Items
  else
    Result := (Component as TWUIContextMenu).Items;
end;

function TWUIMenuEntriesEditor.GetVerbCount: Integer;
begin
  Result := 4;
end;

function TWUIMenuEntriesEditor.GetVerb(Index: Integer): string;
begin
  case Index of
    0: Result := XT(sVerbEditItems);
    1: if IsBar then Result := XT(sVerbNewMenu) else Result := XT(sVerbNewSubItem);
    2: Result := XT(sVerbNewItem);
    3: Result := XT(sVerbNewSeparator);
  end;
end;

procedure TWUIMenuEntriesEditor.Edit;
begin
  ExecuteVerb(0);
end;

procedure TWUIMenuEntriesEditor.AddEntry(ALevel: Integer; AKind: TWUIMenuEntryKind;
  const ACaption: string);
var
  E: TWUIMenuEntry;
begin
  E := Entries.Add;
  E.Kind := AKind;
  E.Level := ALevel;
  if AKind <> mkSeparator then
    E.Caption := ACaption;
  Designer.Modified;
  ShowCollectionEditor(Designer, Component, Entries, 'Items');
end;

// Barre : un menu = élément de niveau 0, ses éléments = niveau 1 (ajoutés à la
// fin, donc sous le dernier menu). Menu contextuel : éléments de niveau 0.
procedure TWUIMenuEntriesEditor.ExecuteVerb(Index: Integer);
var
  ItemLevel: Integer;
begin
  if IsBar then
    ItemLevel := 1
  else
    ItemLevel := 0;
  case Index of
    0: ShowCollectionEditor(Designer, Component, Entries, 'Items');
    1: if IsBar then
         AddEntry(0, mkItem, Format(XT(sDefMenu), [Length(Entries.Children(-1)) + 1]))
       else
         AddEntry(1, mkItem, Format(XT(sDefSubItem), [Entries.Count + 1]));
    2: AddEntry(ItemLevel, mkItem, Format(XT(sDefItem), [Entries.Count + 1]));
    3: AddEntry(ItemLevel, mkSeparator, '');
  end;
end;

// Commandes d'une TWUICommandBar ou d'un TWUICommandBarFlyout
function CommandItemsOf(C: TComponent): TWUICommandItems;
begin
  if C is TWUICommandBarFlyout then
    Result := TWUICommandBarFlyout(C).Items
  else
    Result := (C as TWUICommandBar).Items;
end;

procedure TWUICommandBarEditor.AddItem(AKind: TWUICommandKind);
var
  Items: TWUICommandItems;
  Item: TWUICommandItem;
begin
  Items := CommandItemsOf(Component);
  Item := Items.Add;
  Item.Kind := AKind;
  if AKind = ckButton then
  begin
    Item.Caption := Format(XT(sDefCommand), [Items.Count]);
    Item.Icon := 'Favorite';
  end;
  Designer.Modified;
  ShowCollectionEditor(Designer, Component, Items, 'Items');
end;

procedure TWUICommandBarEditor.ExecuteVerb(Index: Integer);
begin
  case Index of
    0: ShowCollectionEditor(Designer, Component, CommandItemsOf(Component), 'Items');
    1: AddItem(ckButton);
    2: AddItem(ckSeparator);
  end;
end;

{ TWUIMenuGlyphProperty }

procedure TWUIMenuGlyphProperty.Bind(Index: Integer; AItem: TMenuItem);
begin
  // la valeur est celle de ImageName (même RTTI), présentée sous le nom Glyph
  SetPropEntry(Index, AItem, System.TypInfo.GetPropInfo(TMenuItem, 'ImageName'));
end;

function TWUIMenuGlyphProperty.GetName: string;
begin
  Result := 'Glyph';
end;

function TWUIMenuGlyphProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paValueList, paSortList, paMultiSelect];
end;

procedure TWUIMenuGlyphProperty.GetValues(Proc: TGetStrProc);
begin
  for var S in WUISymbolNames do
    Proc(S);
end;

{ TWUIMenuItemSelectionEditor }

procedure TWUIMenuItemSelectionEditor.FilterProperties(const ASelection: IDesignerSelections;
  const ASelectionProperties: IInterfaceList);
var
  Prop: TWUIMenuGlyphProperty;
begin
  if ASelection.Count = 0 then
    Exit;
  for var I := 0 to ASelection.Count - 1 do
    if not ((ASelection[I] is TMenuItem) and WUIIsGlyphMenuItem(TMenuItem(ASelection[I]))) then
      Exit;
  Prop := TWUIMenuGlyphProperty.Create(Designer, ASelection.Count);
  for var I := 0 to ASelection.Count - 1 do
    Prop.Bind(I, TMenuItem(ASelection[I]));
  Prop.Initialize;
  ASelectionProperties.Add(Prop as IProperty);
end;

// Fiche WinUI, ou fiche VCL qui contient des contrôles WinUI (zone TWUIHost) : les
// éditeurs de liste et membres observables de WinUI.Bind sont nécessaires
procedure TWUIBindSelectionEditor.RequiresUnits(Proc: TGetStrProc);
begin
  if (Designer = nil) or (Designer.Root = nil) then
    Exit;
  if Designer.Root is TWinUIForm then
  begin
    Proc('WinUI.Bind');
    Exit;
  end;
  for var I := 0 to Designer.Root.ComponentCount - 1 do
    if (Designer.Root.Components[I] is TWUIControl) or (Designer.Root.Components[I] is TWUIHost) then
    begin
      Proc('WinUI.Bind');
      Exit;
    end;
end;

function TWUIIconProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paValueList, paSortList, paMultiSelect];
end;

procedure TWUIIconProperty.GetValues(Proc: TGetStrProc);
begin
  for var S in WUISymbolNames do
    Proc(S);
end;

{ TWUIPageClassProperty }

function TWUIPageClassProperty.GetAttributes: TPropertyAttributes;
begin
  Result := [paValueList, paSortList, paMultiSelect];
end;

// Modules du projet actif dont la classe de conception est TWinUIPage (ou une page
// ouverte dont la racine en dérive) ; valeur : nom de la classe (T + nom du cadre)
procedure TWUIPageClassProperty.GetValues(Proc: TGetStrProc);
var
  Project: IOTAProject;
  Info: IOTAModuleInfo;
  Module: IOTAModule;
  Editor: IOTAFormEditor;
  Seen: TStringList;
begin
  Project := ActiveProject;
  if Project = nil then
    Exit;
  Seen := TStringList.Create;
  try
    Seen.CaseSensitive := False;
    for var I := 0 to Project.GetModuleCount - 1 do
    begin
      Info := Project.GetModule(I);
      if (Info = nil) or (Info.FormName = '') then
        Continue;
      var IsPage := SameText(Info.DesignClass, 'TWinUIPage') or SameText(Info.DesignClass, 'WinUIPage');
      if not IsPage then
      begin
        // classe de conception non renseignée : page ouverte dans l'IDE
        Module := (BorlandIDEServices as IOTAModuleServices).FindModule(Info.FileName);
        if Module <> nil then
          for var J := 0 to Module.GetModuleFileCount - 1 do
            if Supports(Module.GetModuleFileEditor(J), IOTAFormEditor, Editor) and
              (Editor.GetRootComponent <> nil) then
            begin
              var Root := TObject(Editor.GetRootComponent.GetComponentHandle);
              IsPage := Root is TWinUIPage;
              Break;
            end;
      end;
      if IsPage and (Seen.IndexOf(Info.FormName) < 0) then
      begin
        Seen.Add(Info.FormName);
        Proc('T' + Info.FormName);
      end;
    end;
  finally
    Seen.Free;
  end;
end;

{ Chemin de bibliothèque }

// Ajoute les dossiers Source\Core, Designer et Xaml au chemin de bibliothèque Win32/Win64 de l'IDE (comme
// l'installateur d'une bibliothèque de composants) : tout projet trouve ainsi
// WinUI.App, WinUI.Forms, etc. sans réglage par projet.
procedure EnsureLibraryPath;

  function WithKit(const Path: string): string;
  begin
    Result := Path;
    for var Dir in WUISourceDirs do
      if not ContainsText(';' + Result + ';', ';' + Dir + ';') then
        if Result = '' then
          Result := Dir
        else
          Result := Result + ';' + Dir;
  end;

var
  Reg: TRegistry;
  Base: string;
begin
  try
    Base := (BorlandIDEServices as IOTAServices).GetBaseRegistryKey;
    Reg := TRegistry.Create;
    try
      Reg.RootKey := HKEY_CURRENT_USER;
      for var Plat in ['Win32', 'Win64'] do
        if Reg.OpenKey(Base + '\Library\' + Plat, False) then
        try
          Reg.WriteString('Search Path', WithKit(Reg.ReadString('Search Path')));
        finally
          Reg.CloseKey;
        end;
    finally
      Reg.Free;
    end;
    // Prise en compte immédiate pour la plateforme courante
    var Opts := (BorlandIDEServices as IOTAServices).GetEnvironmentOptions;
    Opts.Values['LibraryPath'] := WithKit(Opts.Values['LibraryPath']);
  except
    // Non bloquant : l'utilisateur peut ajouter le chemin à la main
  end;
end;

{ Module de conception des fiches WinUI }

type
  // Une fiche WinUI n'affiche à l'exécution que les contrôles WinUI for Delphi : les
  // contrôles visuels VCL (TCheckBox, TPanel…) n'y apparaîtraient jamais. Comme
  // pour un module de données, la palette les masque et le designer les refuse.
  // Les composants non visuels (actions, données, LiveBindings, menus) restent permis.
  TWUIFormModule = class(TCustomModule)
  public
    procedure ValidateComponent(Component: TComponent); override;
    function ValidateComponentClass(ComponentClass: TComponentClass): Boolean; override;
  end;

function TWUIFormModule.ValidateComponentClass(ComponentClass: TComponentClass): Boolean;
begin
  Result := not ComponentClass.InheritsFrom(Vcl.Controls.TControl) or
    ComponentClass.InheritsFrom(TWUIControl);
end;

procedure TWUIFormModule.ValidateComponent(Component: TComponent);
begin
  if not ValidateComponentClass(TComponentClass(Component.ClassType)) then
    raise Exception.CreateFmt(XT(sVclControlRefused), [Component.ClassName]);
  inherited;
end;

{ Splash et boîte « À propos » de RAD Studio }

{$R WinUIForDelphiLogo.res}

const
  sKitTitle = 'WinUI for Delphi';   // nom propre (description : sKitDescription, multilingue)
  // Tailles du logo : l'IDE choisit selon l'échelle d'affichage
  LogoSizes: array[0..5] of Integer = (24, 32, 48, 64, 96, 128);

var
  GLogo: TGraphicArray;
  GAboutIndex: Integer = -1;

function KitLogo: TGraphicArray;
begin
  if GLogo = nil then
  begin
    SetLength(GLogo, Length(LogoSizes));
    for var I := 0 to High(LogoSizes) do
    begin
      var Png := TPngImage.Create;
      Png.LoadFromResourceName(HInstance, 'WUIKITLOGO' + IntToStr(LogoSizes[I]));
      GLogo[I] := Png;
    end;
  end;
  Result := GLogo;
end;

// Au chargement du paquet : le splash n'est visible que pendant le démarrage de l'IDE
procedure AddToSplashScreen;
begin
  // « WinUI for Delphi 1.0.0 » ; licence à la place de l'état d'enregistrement
  if SplashScreenServices <> nil then
    SplashScreenServices.AddPluginBitmap(sKitTitle + ' ' + WUIVersionString, KitLogo, False,
      Format(XT(sKitLicense), [WUILicenseName]));
end;

procedure AddToAboutBox;
var
  About: IOTAAboutBoxServices;
begin
  if (GAboutIndex < 0) and Supports(BorlandIDEServices, IOTAAboutBoxServices, About) then
    GAboutIndex := About.AddPluginInfo(sKitTitle + ' ' + WUIVersionString,
      XT(sKitDescription) + sLineBreak + sLineBreak +
      Format(XT(sKitAboutVersion), [WUIVersionString, WUILicenseName, WUILicenseUrl]) + sLineBreak + WUICopyright,
      KitLogo, False, Format(XT(sKitLicense), [WUILicenseName]));
end;

procedure RemoveFromAboutBox;
var
  About: IOTAAboutBoxServices;
begin
  if (GAboutIndex >= 0) and Supports(BorlandIDEServices, IOTAAboutBoxServices, About) then
    About.RemovePluginInfo(GAboutIndex);
  GAboutIndex := -1;
  for var G in GLogo do
    G.Free;
  GLogo := nil;
end;

{ Fichier > Nouveau }

// Ajoute « Application WinUI 3 Fiches » puis « Application WinUI 3 XAML » au menu
// Fichier > Nouveau, après « Application multi-périphérique ». Pas d'API ToolsAPI pour
// ce menu : la liste est celle que l'IDE enregistre via « Personnaliser… » (valeur par
// défaut de la clé New Menu Items : identifiants séparés par des virgules, plus une
// valeur vide par identifiant). Chaque entrée n'est ajoutée qu'une fois (une valeur
// témoin par entrée) : si l'utilisateur la retire, elle ne revient pas.
procedure AddToNewMenu;
type
  TNewMenuEntry = record
    Id, After, Flag: string;
  end;
const
  sKitKey = '\WinUIForDelphi';
  sNewMenuKey = '\New Menu Items';
  sFmxAppId = 'NewDelphiFmiApp';
  // identifiant de TXamlAppWizard (WinUI.Xaml.IDE.Code)
  sXamlProjectWizardId = 'WinUIForDelphi.XamlProjectWizard';
  // Liste de Delphi tant que l'utilisateur ne l'a pas personnalisée (RAD Studio 13)
  sDefaultNewMenu = 'NewVCLDelphiApp,NewDelphiFmiApp,NewDelphiPackage,NewDelphiConsoleApp,' +
    'NewDelphiDll,DunitX.Wizard.NewProjectWizard.Delphi.Personality,Separator.IDString6,' +
    'NewVCLDelphiForm,NewVCLDelphiFrame,NewDelphiDataModule,NewDelphiFmxFrame,' +
    'NewDelphiHDMobFmxForm,NewDelphi3DMobFmxForm,NewDelphiUnit,Separator.IDString14,' +
    'Separator.IDString15';
  // 'NewMenuItemAdded' : nom historique du témoin de l'application Fiches
  ENTRIES: array[0..1] of TNewMenuEntry = (
    (Id: sProjectWizardId; After: sFmxAppId; Flag: 'NewMenuItemAdded'),
    (Id: sXamlProjectWizardId; After: sProjectWizardId; Flag: 'NewMenuXamlAppAdded'));
var
  Services: IOTAServices;
  Reg: TRegistry;
  Base: string;
  Items: TArray<string>;
  Todo: TArray<TNewMenuEntry>;
begin
  if not Supports(BorlandIDEServices, IOTAServices, Services) then
    Exit;
  Base := Services.GetBaseRegistryKey;
  Reg := TRegistry.Create;
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    Todo := nil;
    if Reg.OpenKey(Base + sKitKey, True) then
    begin
      for var E in ENTRIES do
        if not Reg.ValueExists(E.Flag) then
          Todo := Todo + [E];
      Reg.CloseKey;
    end;
    if Todo = nil then
      Exit;
    if not Reg.OpenKey(Base + sNewMenuKey, True) then
      Exit;
    var List := '';
    if Reg.ValueExists('') then
      List := Reg.ReadString('');
    if List = '' then
      List := sDefaultNewMenu;
    Items := List.Split([',']);
    var Changed := False;
    for var E in Todo do
      if IndexText(E.Id, Items) < 0 then
      begin
        // après l'entrée voulue ; à défaut après l'application multi-périphérique,
        // à défaut en 3e position
        var Pos := IndexText(E.After, Items) + 1;
        if Pos <= 0 then
          Pos := IndexText(sFmxAppId, Items) + 1;
        if Pos <= 0 then
          Pos := Min(2, Length(Items));
        Insert(E.Id, Items, Pos);
        Changed := True;
      end;
    if Changed then
    begin
      // l'IDE écrit aussi une valeur vide par identifiant
      for var Id in Items do
        if not Reg.ValueExists(Id) then
          Reg.WriteString(Id, '');
      Reg.WriteString('', string.Join(',', Items));
    end;
    Reg.CloseKey;
    if Reg.OpenKey(Base + sKitKey, True) then
      for var E in Todo do
        Reg.WriteInteger(E.Flag, 1);
  finally
    Reg.Free;
  end;
end;

{ Register }

{ Avertissements du designer }

const
  sBarTitleIgnored: TXamlText = (
    EN: '%s is a menu bar title: WinUI ignores %s there (a MenuBarItem shows its text only, ' +
      'without icon, check mark or radio button). Set Level = 1 to put the item in a menu.';
    FR: '%s est un titre de la barre de menus : WinUI y ignore %s (un MenuBarItem n''affiche que ' +
      'son texte, sans icône, coche ni bouton radio). Mettez Level = 1 pour placer l''élément dans un menu.';
    DE: '%s ist ein Titel der Menüleiste: WinUI ignoriert dort %s (ein MenuBarItem zeigt nur seinen ' +
      'Text, ohne Symbol, Häkchen oder Optionsfeld). Setzen Sie Level = 1, um das Element in ein Menü zu verschieben.';
    JA: '%s はメニュー バーのタイトルです。WinUI はここでは %s を無視します (MenuBarItem は' +
      'テキストのみを表示し、アイコン、チェック マーク、ラジオ ボタンは表示しません)。' +
      '項目をメニューに入れるには Level = 1 にしてください。');
  sListSep: TXamlText = (EN: ', '; FR: ', '; DE: ', '; JA: '、');
  sBarTitleItem: TXamlText = (EN: '%s.Items[%d] "%s"'; FR: '%s.Items[%d] « %s »';
    DE: '%s.Items[%d] „%s“'; JA: '%s.Items[%d]「%s」');

// Titre de barre de menus qui reçoit un réglage que WinUI n'affiche pas (WinUI.MenuEntries) :
// ligne dans la vue Messages, onglet « WinUI for Delphi », affichée
procedure BarTitleIgnored(Entry: TWUIMenuEntry; What: TWUIBarTitleIgnoredSet);
const
  Names: array[TWUIBarTitleIgnored] of string = ('Glyph', 'Kind = mkCheck', 'Kind = mkRadio',
    'Kind = mkSeparator');
var
  Services: IOTAMessageServices;
  Parts: TArray<string>;
  Who: string;
begin
  if not Supports(BorlandIDEServices, IOTAMessageServices, Services) then
    Exit;
  for var W in What do
    Parts := Parts + [Names[W]];
  Who := Format(XT(sBarTitleItem), [TComponent(Entry.Collection.Owner).Name, Entry.Index,
    StripHotkey(Entry.Caption)]);
  var Group := Services.GetGroup('WinUI for Delphi');
  if Group = nil then
    Group := Services.AddMessageGroup('WinUI for Delphi');
  Services.AddTitleMessage(XamlLabel('WinUI for Delphi',
    Format(XT(sBarTitleIgnored), [Who, string.Join(XT(sListSep), Parts)])), Group);
  Services.ShowMessageView(Group);
end;

const
  // classes dont la propriété Glyph (glyphe Segoe Fluent Icons) reçoit le sélecteur d'icône
  IconGlyphClasses: array[0..11] of TClass = (TWUIButton, TWUIRepeatButton, TWUIToggleButton,
    TWUICustomMenuButton, TWUIFontIcon, TWUIAutoSuggestBox, TWUIInfoBadge, TWUITitleBar, TWUITeachingTip,
    TWUISelectorBarItem, TWUIMenuEntry, TWUIMenuItem);
  // classes dont la propriété Icon reçoit le sélecteur d'icône
  IconIconClasses: array[0..5] of TClass = (TWUIViewItem, TWUICommandItem, TWUINavItem, TWUITabSheet,
    TWUIListItem, TWUITreeNode);

// Nom d'une page de la palette : « WinUI 3 » + catégorie dans la langue de l'IDE,
// pour que les pages restent groupées et reconnaissables
function PalettePage(const ACategory: TXamlText): string;
begin
  Result := 'WinUI 3 ' + XT(ACategory);
end;

procedure Register;
begin
  // langue de RAD Studio (BDSSetLang) pour XT : déjà posée par l'initialisation de
  // WinUI.Xaml.IDE, redite ici pour ne pas dépendre de l'ordre des unités du paquet
  XamlLanguage := XamlIdeLanguage;
  WUIOnBarTitleIgnored := BarTitleIgnored;
  AddToAboutBox;
  RegisterCustomModule(TWinUIForm, TWUIFormModule);
  // boîte de dialogue : enregistrée elle aussi, sinon l'IDE conçoit ses fiches comme
  // des TWinUIForm (classe enregistrée la plus proche) et ne connaît pas ses propriétés
  // (« La propriété CloseButtonText n'existe pas » à l'ouverture)
  RegisterCustomModule(TWinUIDialog, TWUIFormModule);
  // page cadre (TFrame) : mêmes règles de palette que la fiche WinUI
  RegisterCustomModule(TWinUIPage, TWUIFormModule);
  // Palette : une page par catégorie de la WinUI 3 Gallery de Microsoft, toutes
  // préfixées « WinUI 3 » (nom dans la langue de RAD Studio)
  RegisterComponents(PalettePage(sPalBasicInput), [TWUIButton, TWUIRepeatButton, TWUIToggleButton,
    TWUIDropDownButton, TWUISplitButton, TWUIToggleSplitButton, TWUIHyperlink, TWUICheckBox,
    TWUIRadioButton, TWUIRadioButtons, TWUIToggleSwitch, TWUISlider, TWUIComboBox, TWUIRating,
    TWUIColorPicker]);
  RegisterComponents(PalettePage(sPalText), [TWUILabel, TWUIEdit, TWUIPasswordEdit, TWUIMemo,
    TWUINumberBox, TWUIAutoSuggestBox, TWUIRichEdit, TWUIRichText]);
  RegisterComponents(PalettePage(sPalDateTime), [TWUIDatePicker, TWUITimePicker, TWUICalendarView,
    TWUIDateSpinner]);
  // TWUIDataBinder : lie des contrôles de saisie ordinaires aux champs (comme TDBEdit &
  // co), erreurs dans la page ; la grille TWUIDataGrid est une extension (WinUI.Ext.Reg)
  RegisterComponents(PalettePage(sPalCollections), [TWUIListBox, TWUIListView, TWUITreeView,
    TWUIItemsView, TWUIDataBinder, TWUIFlipView, TWUIPipsPager]);
  RegisterComponents(PalettePage(sPalNavigation), [TWUINavigationView, TWUIPageControl,
    TWUIBreadcrumbBar, TWUISelectorBar, TWUITitleBar, TWUIFrame]);
  RegisterComponents(PalettePage(sPalMenus), [TWUIMainMenu, TWUIPopupMenu, TWUIMenuBar,
    TWUIContextMenu, TWUICommandBar, TWUICommandBarFlyout]);
  RegisterComponents(PalettePage(sPalLayout), [TWUIPanel, TWUIStackPanel, TWUIGrid, TWUICanvas,
    TWUIScrollBox, TWUIScrollView, TWUIAnnotatedScrollBar, TWUIViewbox, TWUISplitView,
    TWUITwoPaneView, TWUISemanticZoom, TWUIExpander]);
  RegisterClass(TWUIScrollBarLabel);
  RegisterNoIcon([TWUISplitViewPart, TWUITwoPaneViewPart]);
  RegisterComponents(PalettePage(sPalStatus), [TWUIInfoBar, TWUIInfoBadge, TWUIProgressBar,
    TWUIProgressRing, TWUITeachingTip, TWUINotification, TWUIBadgeNotification]);
  // TWUIContentDialog : ContentDialog natif en composant non visuel (comme TTaskDialog)
  RegisterComponents(PalettePage(sPalDialogs), [TWUIContentDialog, TWUIFlyout, TWUIFileOpenPicker,
    TWUIFileSavePicker, TWUIFolderPicker]);
  RegisterComponents(PalettePage(sPalMedia), [TWUIImage, TWUIPersonPicture, TWUIFontIcon, TWUIShape,
    TWUIMediaPlayer, TWUIWebView]);
  // Couleur d'accent et styles WinUI de l'application (comme un App.xaml)
  RegisterComponents(PalettePage(sPalStyles), [TWUIStyleBook]);
  // IA locale de Windows : OCR (tout PC), Phi Silica et description d'image (PC Copilot+)
  RegisterComponents(PalettePage(sPalAI), [TWUITextRecognizer, TWUILanguageModel, TWUIImageDescriber]);
  RegisterComponentEditor(TWUIStyleBook, TWUIStyleBookEditor);
  // styles : ceux du kit et ceux des TWUIStyleBook ouverts
  RegisterPropertyEditor(TypeInfo(string), TWUIFieldLink, 'FieldName', TWUIBinderFieldProperty);
  RegisterPropertyEditor(TypeInfo(string), TWUIStyleBook, 'WinUIStyleName', TWUIStyleNameProperty);
  RegisterPropertyEditor(TypeInfo(string), TWinUIForm, 'WinUIStyleName', TWUIStyleNameProperty);
  RegisterPropertyEditor(TypeInfo(string), TWinUIPage, 'WinUIStyleName', TWUIStyleNameProperty);
  RegisterPropertyEditor(TypeInfo(string), TWUIPanel, 'WinUIStyleName', TWUIStyleNameProperty);
  RegisterPropertyEditor(TypeInfo(string), TWUIHost, 'WinUIStyleName', TWUIStyleNameProperty);
  // sélecteur d'icône (TWUIIconProperty) : propriétés Glyph, Icon et BadgeGlyph
  for var C in IconGlyphClasses do
    RegisterPropertyEditor(TypeInfo(string), C, 'Glyph', TWUIIconProperty);
  for var C in IconIconClasses do
    RegisterPropertyEditor(TypeInfo(string), C, 'Icon', TWUIIconProperty);
  RegisterPropertyEditor(TypeInfo(string), TWUIPersonPicture, 'BadgeGlyph', TWUIIconProperty);
  RegisterPropertyEditor(TypeInfo(string), TWUIFrame, 'StartPage', TWUIPageClassProperty);
  RegisterPropertyEditor(TypeInfo(string), TWUINavItem, 'PageClass', TWUIPageClassProperty);
  RegisterPropertyEditor(TypeInfo(string), TWUINavigationView, 'SettingsPageClass', TWUIPageClassProperty);
  RegisterComponentEditor(TWUICommandBarFlyout, TWUICommandBarEditor);
  RegisterNoIcon([TWUIFlipViewPage]);
  RegisterClass(TWUIFlipViewPage);
  RegisterComponentEditor(TWUIFlipView, TWUIFlipViewEditor);
  RegisterComponentEditor(TWUIFlipViewPage, TWUIFlipViewEditor);
  RegisterClass(TWUISplitViewPart);
  RegisterClass(TWUITwoPaneViewPart);
  // TWUIHost se pose sur une fiche VCL classique
  RegisterComponents('WinUI 3 VCL', [TWUIHost]);
  RegisterComponentEditor(TWUIGrid, TWUIGridEditor);
  RegisterComponentEditor(TWUIMenuBar, TWUIMenuEntriesEditor);
  RegisterComponentEditor(TWUIContextMenu, TWUIMenuEntriesEditor);
  RegisterSelectionEditor(TMenuItem, TWUIMenuItemSelectionEditor);
  RegisterComponentEditor(TWUICommandBar, TWUICommandBarEditor);
  RegisterNoIcon([TWUITabSheet]);
  RegisterComponentEditor(TWUINavigationView, TWUINavigationViewEditor);
  RegisterComponentEditor(TWUIPageControl, TWUIPageControlEditor);
  RegisterComponentEditor(TWUITabSheet, TWUIPageControlEditor);
  RegisterSelectionEditor(TContainedBindComponent, TWUIBindSelectionEditor);
  RegisterSelectionEditor(TBaseBindScopeComponent, TWUIBindSelectionEditor);
  RegisterPackageWizard(TWUIProjectWizard.Create);
  RegisterPackageWizard(TWUIFormWizard.Create);
  RegisterPackageWizard(TWUIDialogWizard.Create);
  RegisterPackageWizard(TWUIPageWizard.Create);
  // Réglages de l'IDE (registre) en dernier : un échec (droits, clé verrouillée)
  // n'empêche ni la palette ni les assistants
  try
    AddToNewMenu;
  except
  end;
  try
    EnsureLibraryPath;
  except
  end;
end;

initialization
  AddToSplashScreen;

finalization
  WUIOnBarTitleIgnored := nil;
  RemoveFromAboutBox;

end.
