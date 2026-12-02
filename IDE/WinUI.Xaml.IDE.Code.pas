{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE.Code;

// Expert WinUI for Delphi : création et synchronisation du code.
//  - Fichier > Nouveau > Autre > WinUI for Delphi :
//      « Application WinUI XAML » : projet dont la fenêtre principale est MainWindow ;
//      « Fenêtre XAML » : Nom.xaml et Nom.pas (classe TNom) ajoutés au projet actif.
//  - Ressource du XAML : avant chaque compilation, Nom.xaml.res est généré dans le
//    dossier des .dcu ; l'unité le lie par {$R *.xaml.res}, comme {$R *.dfm} (pas de .rc).
//  - Voir > Synchroniser le code XAML : complète le code-behind du .xaml (ou du .pas)
//    actif : champs des éléments nommés, méthodes des gestionnaires (WinUI.Xaml.CodeGen).
//    Les ajouts passent par l'éditeur (une seule annulation), rien n'est retiré.

interface

uses
  ToolsAPI;

procedure Register;

// Lecture des tampons et des fichiers (XamlBufferText, XamlFindSourceEditor,
// XamlReaderText) : WinUI.Xaml.IDE.Buffer

/// Complète le code-behind APasFile d'après AXamlFile (champs des x:Name, méthodes des
/// gestionnaires, unités) ; AQuiet : automatique, sans boîte ni changement d'onglet
procedure SyncXamlCode(const AXamlFile, APasFile: string; AQuiet: Boolean);

/// Libellé « Synchroniser le code XAML » dans la langue de l'IDE (menus)
function XamlSyncCaption: string;

/// Le tampon du .xaml AFile (ouvert au besoin, sans être montré) prend le texte AText en une
/// seule modification annulable (la partie qui diffère) ; l'aperçu et le suivi des
/// x:Name sont prévenus
procedure XamlApplyText(const AFile, AText: string);

/// x:Name renommé dans le XAML AXamlFile : le champ AOld du code-behind (.pas de même
/// nom) devient ANew, déclaration et utilisations, en une modification annulable.
/// True si le code-behind est à jour (renommé, ou aucun champ AOld à renommer) ; False
/// si le renommage a échoué (le champ garde son ancien nom)
function RenameXamlField(const AXamlFile, AOld, ANew: string): Boolean;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.StrUtils, System.IOUtils,
  System.RegularExpressions, System.Generics.Collections, System.Win.Registry, Vcl.Dialogs, Vcl.Menus, Vcl.Forms,
  Vcl.Controls, Vcl.ExtCtrls, WinUI.Xaml.CodeGen, WinUI.Xaml.Lint, WinUI.Xaml.Loader, WinUI.Xaml.IDE,
  WinUI.Xaml.IDE.Buffer, WinUI.Xaml.Lang;

{$I WinUI.Paths.inc} // const WUISourceDirs (généré par build-packages.bat)

const
  sNestedGroup: TXamlText = (
    EN: '%s: XAML files nested under their units in the .dproj; close and reopen the project group now, ' +
      'before changing the project (otherwise saving it would remove the nesting).';
    FR: '%s : fichiers XAML rangés sous leurs unités dans le .dproj ; fermez puis rouvrez le groupe de projets ' +
      'maintenant, avant de modifier le projet (sinon son enregistrement retirerait le rangement).';
    DE: '%s: XAML-Dateien in der .dproj unter ihren Units eingeordnet; schließen Sie die Projektgruppe jetzt und ' +
      'öffnen Sie sie erneut, bevor Sie das Projekt ändern (sonst würde das Speichern die Anordnung entfernen).';
    JA: '%s: .dproj で XAML ファイルをユニットの下に配置しました。プロジェクトを変更する前に、今すぐプロジェクト ' +
      'グループを閉じて開き直してください (そうしないと保存時に配置が失われます)。');
  sNestedProject: TXamlText = (
    EN: '%s: XAML files nested under their units; reopen the project to see the nesting.';
    FR: '%s : fichiers XAML rangés sous leurs unités ; rouvrez le projet pour voir le rangement.';
    DE: '%s: XAML-Dateien unter ihren Units eingeordnet; öffnen Sie das Projekt erneut, um die Anordnung zu sehen.';
    JA: '%s: XAML ファイルをユニットの下に配置しました。表示するにはプロジェクトを開き直してください。');
  sNestFailed: TXamlText = (
    EN: 'Could not nest the XAML files: %s';
    FR: 'Rangement des fichiers XAML impossible : %s';
    DE: 'XAML-Dateien konnten nicht eingeordnet werden: %s';
    JA: 'XAML ファイルを配置できませんでした: %s');
  sAppWizardName: TXamlText = (EN: 'WinUI 3 XAML Application'; FR: 'Application WinUI 3 XAML';
    DE: 'WinUI 3-XAML-Anwendung'; JA: 'WinUI 3 XAML アプリケーション');
  sAppWizardComment: TXamlText = (
    EN: 'WinUI 3 application whose user interface is written in XAML, with a Delphi code-behind';
    FR: 'Application WinUI 3 dont l''interface est écrite en XAML, code-behind Delphi';
    DE: 'WinUI 3-Anwendung, deren Benutzeroberfläche in XAML geschrieben ist, mit Code-Behind in Delphi';
    JA: 'UI を XAML で記述し、コード ビハインドを Delphi で記述する WinUI 3 アプリケーション');
  sNewAppTitle: TXamlText = (EN: 'New WinUI 3 XAML application'; FR: 'Nouvelle application WinUI 3 XAML';
    DE: 'Neue WinUI 3-XAML-Anwendung'; JA: '新しい WinUI 3 XAML アプリケーション');
  sDelphiProject: TXamlText = (EN: 'Delphi project'; FR: 'Projet Delphi'; DE: 'Delphi-Projekt'; JA: 'Delphi プロジェクト');
  sBadProgramName: TXamlText = (
    EN: '"%s" is not a valid Delphi program name.';
    FR: '« %s » n''est pas un nom de programme Delphi valide.';
    DE: '"%s" ist kein gültiger Delphi-Programmname.';
    JA: '"%s" は有効な Delphi プログラム名ではありません。');
  sMainWindowExists: TXamlText = (
    EN: 'This folder already contains MainWindow.xaml or .pas: choose an empty folder.';
    FR: 'Ce dossier contient déjà MainWindow.xaml ou .pas : choisissez un dossier vide.';
    DE: 'Dieser Ordner enthält bereits MainWindow.xaml oder .pas: wählen Sie einen leeren Ordner.';
    JA: 'このフォルダーには既に MainWindow.xaml または .pas があります。空のフォルダーを選択してください。');
  sWindowWizardName: TXamlText = (EN: 'WinUI 3 XAML Window'; FR: 'Fenêtre WinUI 3 XAML'; DE: 'WinUI 3-XAML-Fenster'; JA: 'WinUI 3 XAML ウィンドウ');
  sWindowWizardComment: TXamlText = (
    EN: 'XAML window (Name.xaml) and its Delphi code-behind (Name.pas) for the active project';
    FR: 'Fenêtre XAML (Nom.xaml) et son code-behind Delphi (Nom.pas) pour le projet actif';
    DE: 'XAML-Fenster (Name.xaml) und sein Delphi-Code-Behind (Name.pas) für das aktive Projekt';
    JA: 'アクティブなプロジェクト用の XAML ウィンドウ (Name.xaml) と Delphi コード ビハインド (Name.pas)');
  sSaveProjectWindow: TXamlText = (
    EN: 'Save the project first: the window files are created in its folder.';
    FR: 'Enregistrez d''abord le projet : les fichiers de la fenêtre sont créés dans son dossier.';
    DE: 'Speichern Sie zuerst das Projekt: die Fensterdateien werden in seinem Ordner erstellt.';
    JA: '先にプロジェクトを保存してください。ウィンドウのファイルはプロジェクトのフォルダーに作成されます。');
  sNewWindowTitle: TXamlText = (EN: 'New WinUI 3 XAML window'; FR: 'Nouvelle fenêtre WinUI 3 XAML';
    DE: 'Neues WinUI 3-XAML-Fenster'; JA: '新しい WinUI 3 XAML ウィンドウ');
  sNamePrompt: TXamlText = (
    EN: 'Name (.xaml/.pas files, class T + name):';
    FR: 'Nom (fichiers .xaml/.pas, classe T + nom) :';
    DE: 'Name (Dateien .xaml/.pas, Klasse T + Name):';
    JA: '名前 (.xaml/.pas ファイル、クラス名は T + 名前):');
  sBadName: TXamlText = (
    EN: '"%s" is not a valid name (letters, digits, _).';
    FR: '« %s » n''est pas un nom valide (lettres, chiffres, _).';
    DE: '"%s" ist kein gültiger Name (Buchstaben, Ziffern, _).';
    JA: '"%s" は有効な名前ではありません (英字、数字、_)。');
  sFilesExist: TXamlText = (
    EN: '%s.xaml or .pas already exists in %s.';
    FR: '%s.xaml ou .pas existe déjà dans %s.';
    DE: '%s.xaml oder .pas ist in %s bereits vorhanden.';
    JA: '%s.xaml または .pas が %s に既に存在します。');
  sPageWizardName: TXamlText = (EN: 'WinUI 3 XAML Page'; FR: 'Page WinUI 3 XAML'; DE: 'WinUI 3-XAML-Seite'; JA: 'WinUI 3 XAML ページ');
  sPageWizardComment: TXamlText = (
    EN: 'XAML page (Name.xaml) and its Delphi code-behind (Name.pas), shown in a Frame by navigation';
    FR: 'Page XAML (Nom.xaml) et son code-behind Delphi (Nom.pas), affichée dans un Frame par la navigation';
    DE: 'XAML-Seite (Name.xaml) und ihr Delphi-Code-Behind (Name.pas), per Navigation in einem Frame angezeigt';
    JA: 'ナビゲーションで Frame に表示される XAML ページ (Name.xaml) と Delphi コード ビハインド (Name.pas)');
  sSaveProjectPage: TXamlText = (
    EN: 'Save the project first: the page files are created in its folder.';
    FR: 'Enregistrez d''abord le projet : les fichiers de la page sont créés dans son dossier.';
    DE: 'Speichern Sie zuerst das Projekt: die Seitendateien werden in seinem Ordner erstellt.';
    JA: '先にプロジェクトを保存してください。ページのファイルはプロジェクトのフォルダーに作成されます。');
  sNewPageTitle: TXamlText = (EN: 'New WinUI 3 XAML page'; FR: 'Nouvelle page WinUI 3 XAML'; DE: 'Neue WinUI 3-XAML-Seite'; JA: '新しい WinUI 3 XAML ページ');
  sSavedBeforeCompile: TXamlText = (EN: 'Saved before compiling: %s'; FR: 'Enregistré avant compilation : %s';
    DE: 'Vor dem Compilieren gespeichert: %s'; JA: 'コンパイル前に保存しました: %s');
  sSaveBeforeCompileFailed: TXamlText = (
    EN: 'Saving the .xaml files before compiling: %s';
    FR: 'Enregistrement des .xaml avant compilation : %s';
    DE: 'Speichern der .xaml-Dateien vor dem Compilieren: %s';
    JA: 'コンパイル前の .xaml ファイルの保存: %s');
  sNotRenamed: TXamlText = (EN: '%s: %s not renamed to %s (%s)'; FR: '%s : %s non renommé en %s (%s)';
    DE: '%s: %s nicht in %s umbenannt (%s)'; JA: '%s: %s を %s に名前変更できませんでした (%s)');
  sRenamed: TXamlText = (EN: '%s: %s renamed to %s (%d occurrence(s))'; FR: '%s : %s renommé en %s (%d occurrence(s))';
    DE: '%s: %s in %s umbenannt (%d Vorkommen)'; JA: '%s: %s を %s に名前変更しました (%d 箇所)');
  sOpenXamlFile: TXamlText = (
    EN: 'Open a .xaml file (or its .pas code-behind) in the editor.';
    FR: 'Ouvrez un fichier .xaml (ou son code-behind .pas) dans l''éditeur.';
    DE: 'Öffnen Sie eine .xaml-Datei (oder ihren .pas-Code-Behind) im Editor.';
    JA: 'エディターで .xaml ファイル (またはその .pas コード ビハインド) を開いてください。');
  sFileNotFound: TXamlText = (EN: '%s not found.'; FR: '%s introuvable.'; DE: '%s nicht gefunden.'; JA: '%s が見つかりません。');
  sCodeBehindNotFound: TXamlText = (
    EN: '%s not found (code-behind expected next to the XAML).';
    FR: '%s introuvable (code-behind attendu à côté du XAML).';
    DE: '%s nicht gefunden (Code-Behind neben dem XAML erwartet).';
    JA: '%s が見つかりません (コード ビハインドは XAML と同じ場所に必要です)。');
  sOrphanHeader: TXamlText = (
    EN: 'Warning: field(s) without an x:Name element in %s (the application will stop at startup):';
    FR: 'Attention : champ(s) sans élément x:Name dans %s (l''application s''arrêtera au démarrage) :';
    DE: 'Warnung: Feld(er) ohne Element mit x:Name in %s (die Anwendung bricht beim Start ab):';
    JA: '警告: %s に x:Name の要素がないフィールドがあります (アプリケーションは起動時に停止します):');
  sOrphanLine: TXamlText = (
    EN: '  %s: add x:Name="%s" to an element, or remove the field';
    FR: '  %s : ajoutez x:Name="%s" à un élément, ou retirez le champ';
    DE: '  %s: fügen Sie einem Element x:Name="%s" hinzu oder entfernen Sie das Feld';
    JA: '  %s: 要素に x:Name="%s" を追加するか、フィールドを削除してください');
  sUpToDate: TXamlText = (EN: '%s is up to date with %s.'; FR: '%s est à jour avec %s.';
    DE: '%s ist mit %s auf dem neuesten Stand.'; JA: '%s は %s と同期しています。');
  sCompleted: TXamlText = (EN: '%s completed from %s:'; FR: '%s complété d''après %s :';
    DE: '%s anhand von %s ergänzt:'; JA: '%1:s をもとに %0:s を更新しました:');
  sRemoveOrphansAsk: TXamlText = (
    EN: 'These fields of %s have no x:Name element in %s any more and are not used anywhere in the code:'#13#10#13#10 +
      '%s'#13#10#13#10'Remove them from the code-behind?';
    FR: 'Ces champs de %s n''ont plus d''élément x:Name dans %s et ne sont employés nulle part dans le code :'#13#10#13#10 +
      '%s'#13#10#13#10'Les retirer du code-behind ?';
    DE: 'Diese Felder von %s haben kein Element mit x:Name mehr in %s und werden im Code nirgends verwendet:'#13#10#13#10 +
      '%s'#13#10#13#10'Aus dem Code-behind entfernen?';
    JA: '%s の次のフィールドは %s に x:Name の要素がなくなり、コードのどこでも使われていません:'#13#10#13#10 +
      '%s'#13#10#13#10'コードビハインドから削除しますか?');
  sOrphansRemoved: TXamlText = (EN: 'Field(s) removed from %s: %s'; FR: 'Champ(s) retiré(s) de %s : %s';
    DE: 'Aus %s entfernte(s) Feld(er): %s'; JA: '%s から削除したフィールド: %s');
  sSyncMenu: TXamlText = (EN: 'Synchronize XAML code'; FR: 'Synchroniser le code XAML';
    DE: 'XAML-Code synchronisieren'; JA: 'XAML コードの同期');

const
  CATEGORY_ID = 'WinUIForDelphi.Gallery';
  sMessageGroup = 'WinUI for Delphi';

type
  TXamlSourceFile = class(TInterfacedObject, IOTAFile)
  private
    FSource: string;
  public
    constructor Create(const ASource: string);
    function GetSource: string;
    function GetAge: TDateTime;
  end;

  TXamlProjectCreator = class(TInterfacedObject, IOTACreator, IOTAProjectCreator,
    IOTAProjectCreator50, IOTAProjectCreator80, IOTAProjectCreator160, IOTAProjectCreator190)
  private
    FFileName: string;
  public
    constructor Create(const AFileName: string);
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
    // IOTAProjectCreator190
    function GetSupportedPlatforms: TArray<string>;
  end;

  TXamlCustomWizard = class(TNotifierObject, IOTAWizard, IOTARepositoryWizard,
    IOTARepositoryWizard60, IOTARepositoryWizard80, IOTARepositoryWizard160)
  protected
    /// Icône de l'assistant (ressource ICON de WinUIForDelphiLogo.res)
    function GetIconName: string; virtual; abstract;
  public
    // IOTAWizard
    function GetIDString: string; virtual; abstract;
    function GetName: string; virtual; abstract;
    function GetState: TWizardState;
    procedure Execute; virtual; abstract;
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

  TXamlAppWizard = class(TXamlCustomWizard, IOTAProjectWizard)
  protected
    function GetIconName: string; override;
  public
    function GetIDString: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  TXamlWindowWizard = class(TXamlCustomWizard, IOTAFormWizard)
  protected
    function GetIconName: string; override;
  public
    function GetIDString: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  TXamlPageWizard = class(TXamlCustomWizard, IOTAFormWizard)
  protected
    function GetIconName: string; override;
  public
    function GetIDString: string; override;
    function GetName: string; override;
    function GetComment: string; override;
    procedure Execute; override;
  end;

  TSyncMenuHandler = class
    procedure Click(Sender: TObject);
  end;

var
  GSyncItem: TMenuItem;
  GSyncHandler: TSyncMenuHandler;

{ Outils }

function ActiveProject: IOTAProject;
begin
  Result := nil;
  var Group := (BorlandIDEServices as IOTAModuleServices).MainProjectGroup;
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

// Messages de l'expert dans la vue Messages (onglet WinUI for Delphi)
procedure ShowMessages(const ALines: array of string; AShow: Boolean = True);
var
  Services: IOTAMessageServices;
begin
  if not Supports(BorlandIDEServices, IOTAMessageServices, Services) then
    Exit;
  var Group := Services.GetGroup(sMessageGroup);
  if Group = nil then
    Group := Services.AddMessageGroup(sMessageGroup);
  Services.ClearMessageGroup(Group);
  for var Line in ALines do
    Services.AddTitleMessage(Line, Group);
  if AShow then
    Services.ShowMessageView(Group);
end;

// Unités WinUI for Delphi et WinUI for Delphi dans le chemin de recherche du projet
procedure EnsureSearchPath(const AProject: IOTAProject);
var
  Configs: IOTAProjectOptionsConfigurations;
begin
  if (AProject = nil) or not Supports(AProject.ProjectOptions, IOTAProjectOptionsConfigurations, Configs) then
    Exit;
  var Path := Configs.BaseConfiguration.Value['DCC_UnitSearchPath'];
  var Added := '';
  for var Dir in WUISourceDirs do
    if not ContainsText(';' + Path + ';', ';' + Dir + ';') then
      Added := Added + Dir + ';';
  if Added = '' then
    Exit;
  if Path = '' then
    Path := '$(DCC_UnitSearchPath)';
  Configs.BaseConfiguration.Value['DCC_UnitSearchPath'] := Added + Path;
end;

const
  // dossier des .dcu, où sont générées les ressources des .xaml (Nom.xaml.res)
  XamlResSearchDir = '$(DCC_DcuOutput)';

// Dossier des .dcu dans les chemins de ressources du projet : le compilateur y trouve
// les Nom.xaml.res liés par {$R *.xaml.res}. Fait une fois par projet.
procedure EnsureXamlResPath(const AProject: IOTAProject);
var
  Configs: IOTAProjectOptionsConfigurations;
begin
  if (AProject = nil) or not Supports(AProject.ProjectOptions, IOTAProjectOptionsConfigurations, Configs) then
    Exit;
  var Path := Configs.BaseConfiguration.Value['DCC_ResourcePath'];
  if ContainsText(';' + Path + ';', ';' + XamlResSearchDir + ';') then
    Exit;
  if Path = '' then
    Path := '$(DCC_ResourcePath)';
  Configs.BaseConfiguration.Value['DCC_ResourcePath'] := XamlResSearchDir + ';' + Path;
end;

function WindowFile(const ADir, ABaseName, AExt: string): string;
begin
  Result := TPath.Combine(ADir, ABaseName + AExt);
end;

function WindowFilesExist(const ADir, ABaseName: string): Boolean;
begin
  Result := TFile.Exists(WindowFile(ADir, ABaseName, '.xaml')) or
    TFile.Exists(WindowFile(ADir, ABaseName, '.pas'));
end;

// .xaml d'une unité ajouté au projet (s'il n'y est pas), puis rangé sous elle dans le
// gestionnaire de projets, comme le .dfm d'une fiche (renommé avec elle par
// « Enregistrer sous »)
procedure AddWindowFiles(const AProject: IOTAProject; const APas: string);
begin
  var F := ChangeFileExt(APas, '.xaml');
  if TFile.Exists(F) and (AProject.FindModuleInfo(F) = nil) then
    AProject.AddFile(F, False);
end;

// Rangement des .xaml sous leurs unités dans le gestionnaire de projets, comme
// un .dfm : métadonnée <DependentUpon> du .dproj. Aucune API ne l'écrit pour Delphi
// (AddFileWithParent est ignoré) et l'IDE ne relit pas un .dproj modifié (Refresh n'y
// fait rien) : le projet est enregistré, le .dproj complété, puis tout est fermé
// (Fichier > Tout fermer, qui propose d'enregistrer) et rouvert.
// Fait quand l'IDE est au repos (aucune fenêtre modale : assistant terminé), sans
// garder de référence au projet pendant sa fermeture.
type
  TXamlLinker = class
  private
    FTimer: TTimer;
    FUnits: TArray<string>;   // unités, chemins complets
    FWait: Integer;
    procedure Tick(Sender: TObject);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Schedule(const AUnits: TArray<string>);
  end;

var
  GLinker: TXamlLinker;

constructor TXamlLinker.Create;
begin
  inherited Create;
  FTimer := TTimer.Create(nil);
  FTimer.Enabled := False;
  FTimer.Interval := 300;
  FTimer.OnTimer := Tick;
end;

destructor TXamlLinker.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TXamlLinker.Schedule(const AUnits: TArray<string>);
begin
  FUnits := FUnits + AUnits;
  FWait := 0;
  FTimer.Enabled := True;
end;

type
  TLinkPlan = record
    Dproj: string;            // projet des unités
    Reopen: string;           // fichier à rouvrir : groupe enregistré, sinon le projet
    SeveralProjects: Boolean;
    OpenFiles: TArray<string>;
  end;

// Enregistre le projet des unités et relève ce qu'il faudra rouvrir. Les références
// à l'IDE (projet, groupe) sont libérées à la sortie de la fonction.
function PrepareLink(const AUnits: TArray<string>; out APlan: TLinkPlan): Boolean;
begin
  Result := False;
  APlan := Default(TLinkPlan);
  var Modules := BorlandIDEServices as IOTAModuleServices;
  var Group := Modules.MainProjectGroup;
  if Group = nil then
    Exit;
  var Project: IOTAProject := nil;
  for var I := 0 to Group.ProjectCount - 1 do
    if Group.Projects[I].FindModuleInfo(AUnits[0]) <> nil then
      Project := Group.Projects[I];
  // unités d'un autre projet que la première : rangées au prochain assistant de leur projet
  if Project <> nil then
    for var U in AUnits do
      if Project.FindModuleInfo(U) = nil then
        Exit;
  if Project = nil then
    Exit;
  Project.Save(False, True);
  APlan.Dproj := ChangeFileExt(Project.FileName, '.dproj');
  APlan.SeveralProjects := Group.ProjectCount > 1;
  APlan.Reopen := APlan.Dproj;
  if SameText(ExtractFileExt(Group.FileName), '.groupproj') and TFile.Exists(Group.FileName) then
    APlan.Reopen := Group.FileName;
  for var I := 0 to Modules.ModuleCount - 1 do
  begin
    var F := Modules.Modules[I].FileName;
    var Ext := LowerCase(ExtractFileExt(F));
    if (Ext <> '.dproj') and (Ext <> '.groupproj') and (Project.FindModuleInfo(F) <> nil) then
      APlan.OpenFiles := APlan.OpenFiles + [F];
  end;
  Result := TFile.Exists(APlan.Dproj);
end;

// Complète le .dproj ; False s'il n'y avait rien à changer
function WriteLinks(const ADproj: string; const AUnits: TArray<string>): Boolean;
begin
  var Relative: TArray<string>;
  for var Pas in AUnits do
    Relative := Relative + [ExtractRelativePath(ExtractFilePath(ADproj), Pas)];
  var Bytes := TFile.ReadAllBytes(ADproj);
  var Skip := 0;
  if (Length(Bytes) >= 3) and (Bytes[0] = $EF) and (Bytes[1] = $BB) and (Bytes[2] = $BF) then
    Skip := 3;
  var Text := TEncoding.UTF8.GetString(Bytes, Skip, Length(Bytes) - Skip);
  var Linked := XamlLinkProjectItems(Text, Relative);
  Result := Linked <> Text;
  if not Result then
    Exit;
  Bytes := TEncoding.UTF8.GetBytes(Linked);
  if Skip = 3 then
    Bytes := [$EF, $BB, $BF] + Bytes;
  TFile.WriteAllBytes(ADproj, Bytes);
end;

function ProjectOpen: Boolean;
begin
  Result := (BorlandIDEServices as IOTAModuleServices).MainProjectGroup <> nil;
end;

// Fichier > Tout fermer : l'action de l'IDE (enregistrement proposé)
function CloseAll: Boolean;
var
  Services: INTAServices;
begin
  Result := False;
  if not Supports(BorlandIDEServices, INTAServices, Services) then
    Exit;
  for var I := 0 to Services.ActionList.ActionCount - 1 do
    if SameText(Services.ActionList.Actions[I].Name, 'FileCloseAllCommand') then
    begin
      Services.ActionList.Actions[I].Execute;
      Exit(not ProjectOpen);
    end;
end;

procedure TXamlLinker.Tick(Sender: TObject);
var
  Plan: TLinkPlan;
begin
  // assistant ou boîte de dialogue encore ouverts : attente (2 minutes au plus)
  if Application.ModalLevel > 0 then
  begin
    Inc(FWait);
    if FWait > 400 then
      FTimer.Enabled := False;
    Exit;
  end;
  FTimer.Enabled := False;
  var Units := FUnits;
  FUnits := nil;
  try
    if (Length(Units) = 0) or not PrepareLink(Units, Plan) or not WriteLinks(Plan.Dproj, Units) then
      Exit;
    var Name := ExtractFileName(Plan.Dproj);
    if Plan.SeveralProjects then
    begin
      ShowMessages([Format(XT(sNestedGroup), [Name])]);
      Exit;
    end;
    if not CloseAll then
    begin
      ShowMessages([Format(XT(sNestedProject), [Name])]);
      Exit;
    end;
    var Actions := BorlandIDEServices as IOTAActionServices;
    Actions.OpenProject(Plan.Reopen, True);
    for var F in Plan.OpenFiles do
      Actions.OpenFile(F);
  except
    on E: Exception do
      ShowMessages([Format(XT(sNestFailed), [E.Message])]);
  end;
end;

// Nom.xaml et Nom.pas écrits dans ADir, puis ajoutés au projet : l'unité entre dans
// la clause uses ; elle lie son XAML par {$R *.xaml.res} (ressource générée avant
// chaque compilation, voir GenerateXamlRes)
procedure AddWindow(const AProject: IOTAProject; const ADir, ABaseName, ATitle: string;
  APage: Boolean = False);
begin
  if APage then
  begin
    TFile.WriteAllText(WindowFile(ADir, ABaseName, '.xaml'), XamlPageTemplate(ABaseName, ATitle), TEncoding.UTF8);
    TFile.WriteAllText(WindowFile(ADir, ABaseName, '.pas'), XamlPageUnitTemplate(ABaseName), TEncoding.UTF8);
  end
  else
  begin
    TFile.WriteAllText(WindowFile(ADir, ABaseName, '.xaml'), XamlWindowTemplate(ABaseName, ATitle), TEncoding.UTF8);
    TFile.WriteAllText(WindowFile(ADir, ABaseName, '.pas'), XamlUnitTemplate(ABaseName), TEncoding.UTF8);
  end;
  EnsureXamlResPath(AProject);
  AProject.AddFile(WindowFile(ADir, ABaseName, '.pas'), True);
  AddWindowFiles(AProject, WindowFile(ADir, ABaseName, '.pas'));
  GLinker.Schedule([WindowFile(ADir, ABaseName, '.pas')]);
end;

// Code-behind puis XAML dans l'éditeur (le XAML au premier plan), et l'aperçu
procedure OpenWindow(const ADir, ABaseName: string);
begin
  var Actions := BorlandIDEServices as IOTAActionServices;
  Actions.OpenFile(WindowFile(ADir, ABaseName, '.pas'));
  Actions.OpenFile(WindowFile(ADir, ABaseName, '.xaml'));
  ShowXamlPreview;
end;

{ TXamlSourceFile }

constructor TXamlSourceFile.Create(const ASource: string);
begin
  inherited Create;
  FSource := ASource;
end;

function TXamlSourceFile.GetAge: TDateTime;
begin
  Result := -1;
end;

function TXamlSourceFile.GetSource: string;
begin
  Result := FSource;
end;

{ TXamlProjectCreator }

constructor TXamlProjectCreator.Create(const AFileName: string);
begin
  inherited Create;
  FFileName := AFileName;
end;

function TXamlProjectCreator.GetCreatorType: string;
begin
  Result := sApplication;
end;

function TXamlProjectCreator.GetExisting: Boolean;
begin
  Result := False;
end;

function TXamlProjectCreator.GetFileSystem: string;
begin
  Result := '';
end;

function TXamlProjectCreator.GetOwner: IOTAModule;
begin
  Result := (BorlandIDEServices as IOTAModuleServices).MainProjectGroup;
end;

function TXamlProjectCreator.GetUnnamed: Boolean;
begin
  // emplacement choisi par l'utilisateur : les fichiers de la fenêtre y sont écrits
  Result := False;
end;

function TXamlProjectCreator.GetFileName: string;
begin
  Result := FFileName;
end;

function TXamlProjectCreator.GetOptionFileName: string;
begin
  Result := '';
end;

function TXamlProjectCreator.GetShowSource: Boolean;
begin
  Result := False;
end;

procedure TXamlProjectCreator.NewDefaultModule;
begin
end;

function TXamlProjectCreator.NewOptionSource(const ProjectName: string): IOTAFile;
begin
  Result := nil;
end;

procedure TXamlProjectCreator.NewProjectResource(const Project: IOTAProject);
begin
end;

function TXamlProjectCreator.NewProjectSource(const ProjectName: string): IOTAFile;
begin
  Result := TXamlSourceFile.Create(XamlProjectTemplate(ProjectName, 'MainWindow'));
end;

procedure TXamlProjectCreator.NewDefaultProjectModule(const Project: IOTAProject);
begin
  AddWindow(Project, ExtractFilePath(FFileName), 'MainWindow', ChangeFileExt(ExtractFileName(FFileName), ''));
end;

function TXamlProjectCreator.GetProjectPersonality: string;
begin
  Result := sDelphiPersonality;
end;

function TXamlProjectCreator.GetFrameworkType: string;
begin
  Result := sFrameworkTypeVCL;
end;

function TXamlProjectCreator.GetSupportedPlatforms: TArray<string>;
begin
  Result := ['Win32', 'Win64'];
end;

function TXamlProjectCreator.GetPlatforms: TArray<string>;
begin
  Result := ['Win32', 'Win64'];
end;

function TXamlProjectCreator.GetPreferredPlatform: string;
begin
  Result := 'Win32';
end;

procedure TXamlProjectCreator.SetInitialOptions(const NewProject: IOTAProject);
begin
  EnsureSearchPath(NewProject);
end;

{ TXamlCustomWizard }

function TXamlCustomWizard.GetState: TWizardState;
begin
  Result := [wsEnabled];
end;

function TXamlCustomWizard.GetAuthor: string;
begin
  Result := 'WinUI for Delphi';
end;

function TXamlCustomWizard.GetPage: string;
begin
  Result := 'WinUI for Delphi';
end;

function TXamlCustomWizard.GetGlyph: THandle;
begin
  // icône partagée du module (comme les assistants du designer) : Windows choisit la
  // taille selon l'échelle d'affichage
  Result := LoadIcon(HInstance, PChar(GetIconName));
end;

function TXamlAppWizard.GetIconName: string;
begin
  Result := 'WUIWIZXAMLAPP';
end;

function TXamlWindowWizard.GetIconName: string;
begin
  Result := 'WUIWIZXAMLWINDOW';
end;

function TXamlPageWizard.GetIconName: string;
begin
  Result := 'WUIWIZXAMLPAGE';
end;

function TXamlCustomWizard.GetDesigner: string;
begin
  Result := dAny;
end;

function TXamlCustomWizard.GetGalleryCategory: IOTAGalleryCategory;
begin
  Result := GalleryCategory;
end;

function TXamlCustomWizard.GetPersonality: string;
begin
  Result := sDelphiPersonality;
end;

function TXamlCustomWizard.GetFrameworkTypes: TArray<string>;
begin
  Result := [sFrameworkTypeVCL];
end;

function TXamlCustomWizard.GetPlatforms: TArray<string>;
begin
  Result := ['Win32', 'Win64'];
end;

{ TXamlAppWizard }

function TXamlAppWizard.GetIDString: string;
begin
  Result := 'WinUIForDelphi.XamlProjectWizard';
end;

function TXamlAppWizard.GetName: string;
begin
  Result := XT(sAppWizardName);
end;

function TXamlAppWizard.GetComment: string;
begin
  Result := XT(sAppWizardComment);
end;

procedure TXamlAppWizard.Execute;
var
  Dialog: TFileSaveDialog;
  FileName: string;
begin
  // l'emplacement est demandé d'abord : la fenêtre principale y est écrite tout de suite
  Dialog := TFileSaveDialog.Create(nil);
  try
    Dialog.Title := XT(sNewAppTitle);
    Dialog.DefaultExtension := 'dproj';
    with Dialog.FileTypes.Add do
    begin
      DisplayName := XT(sDelphiProject);
      FileMask := '*.dproj';
    end;
    var Dir := GetEnvironmentVariable('BDSPROJECTSDIR');
    if (Dir = '') or not TDirectory.Exists(Dir) then
      Dir := GetCurrentDir;
    Dialog.DefaultFolder := Dir;
    var N := 1;
    while TFile.Exists(TPath.Combine(Dir, 'XamlApp' + IntToStr(N) + '.dproj')) do
      Inc(N);
    Dialog.FileName := 'XamlApp' + IntToStr(N);
    Dialog.Options := Dialog.Options + [fdoOverWritePrompt, fdoPathMustExist];
    if not Dialog.Execute then
      Exit;
    FileName := Dialog.FileName;
  finally
    Dialog.Free;
  end;
  var Name := ChangeFileExt(ExtractFileName(FileName), '');
  if not IsValidIdent(Name) then
  begin
    ShowMessage(Format(XT(sBadProgramName), [Name]));
    Exit;
  end;
  var Dir := ExtractFilePath(FileName);
  if WindowFilesExist(Dir, 'MainWindow') then
  begin
    ShowMessage(XT(sMainWindowExists));
    Exit;
  end;
  var Module := (BorlandIDEServices as IOTAModuleServices).CreateModule(
    TXamlProjectCreator.Create(ChangeFileExt(FileName, '.dpr')));
  if Module <> nil then
    Module.Save(False, True);
  OpenWindow(Dir, 'MainWindow');
end;

{ TXamlWindowWizard }

function TXamlWindowWizard.GetIDString: string;
begin
  Result := 'WinUIForDelphi.XamlWindowWizard';
end;

function TXamlWindowWizard.GetName: string;
begin
  Result := XT(sWindowWizardName);
end;

function TXamlWindowWizard.GetComment: string;
begin
  Result := XT(sWindowWizardComment);
end;

procedure TXamlWindowWizard.Execute;
begin
  var Project := ActiveProject;
  if (Project = nil) or not TFile.Exists(Project.FileName) then
  begin
    ShowMessage(XT(sSaveProjectWindow));
    Exit;
  end;
  var Dir := ExtractFilePath(Project.FileName);
  var Name := 'MainWindow';
  var N := 1;
  while WindowFilesExist(Dir, Name) do
  begin
    Inc(N);
    Name := 'Window' + IntToStr(N);
  end;
  repeat
    if not InputQuery(XT(sNewWindowTitle), XT(sNamePrompt), Name) then
      Exit;
    Name := Name.Trim;
    if not TRegEx.IsMatch(Name, '^[A-Za-z_][A-Za-z0-9_]*$') then
      ShowMessage(Format(XT(sBadName), [Name]))
    else if WindowFilesExist(Dir, Name) then
      ShowMessage(Format(XT(sFilesExist), [Name, Dir]))
    else
      Break;
  until False;
  AddWindow(Project, Dir, Name, Name);
  EnsureSearchPath(Project);
  OpenWindow(Dir, Name);
end;

{ TXamlPageWizard }

function TXamlPageWizard.GetIDString: string;
begin
  Result := 'WinUIForDelphi.XamlPageWizard';
end;

function TXamlPageWizard.GetName: string;
begin
  Result := XT(sPageWizardName);
end;

function TXamlPageWizard.GetComment: string;
begin
  Result := XT(sPageWizardComment);
end;

procedure TXamlPageWizard.Execute;
begin
  var Project := ActiveProject;
  if (Project = nil) or not TFile.Exists(Project.FileName) then
  begin
    ShowMessage(XT(sSaveProjectPage));
    Exit;
  end;
  var Dir := ExtractFilePath(Project.FileName);
  var Name := 'Page1';
  var N := 1;
  while WindowFilesExist(Dir, Name) do
  begin
    Inc(N);
    Name := 'Page' + IntToStr(N);
  end;
  repeat
    if not InputQuery(XT(sNewPageTitle), XT(sNamePrompt), Name) then
      Exit;
    Name := Name.Trim;
    if not TRegEx.IsMatch(Name, '^[A-Za-z_][A-Za-z0-9_]*$') then
      ShowMessage(Format(XT(sBadName), [Name]))
    else if WindowFilesExist(Dir, Name) then
      ShowMessage(Format(XT(sFilesExist), [Name, Dir]))
    else
      Break;
  until False;
  AddWindow(Project, Dir, Name, Name, True);
  EnsureSearchPath(Project);
  OpenWindow(Dir, Name);
end;

{ Enregistrement des .xaml avant compilation }

// Le XAML entre dans l'exécutable par sa ressource Nom.xaml.res, générée depuis le
// disque (pas depuis l'éditeur, contrairement au .pas) : avant chaque compilation, les
// .xaml modifiés dans l'IDE sont enregistrés. Seulement eux : le reste du projet
// est compilé depuis l'éditeur, comme d'habitude.
type
  TXamlCompileNotifier = class(TNotifierObject, IOTAIDENotifier, IOTAIDENotifier50)
  public
    procedure FileNotification(NotifyCode: TOTAFileNotification; const FileName: string;
      var Cancel: Boolean);
    procedure BeforeCompile(const Project: IOTAProject; var Cancel: Boolean); overload;
    procedure AfterCompile(Succeeded: Boolean); overload;
    procedure BeforeCompile(const Project: IOTAProject; IsCodeInsight: Boolean;
      var Cancel: Boolean); overload;
    procedure AfterCompile(Succeeded: Boolean; IsCodeInsight: Boolean); overload;
  end;

var
  GCompileNotifier: Integer = -1;

// (plus bas, après SyncXamlCode)
procedure SyncBeforeCompile(const AProject: IOTAProject); forward;
procedure LintBeforeCompile(const AProject: IOTAProject; var ACancel: Boolean); forward;
procedure AttachSaveNotifier(const AFile: string); forward;

procedure SaveModifiedXaml;
begin
  var Modules := BorlandIDEServices as IOTAModuleServices;
  for var I := Modules.ModuleCount - 1 downto 0 do
  begin
    var Module := Modules.Modules[I];
    if not SameText(ExtractFileExt(Module.FileName), '.xaml') then
      Continue;
    var Modified := False;
    for var J := 0 to Module.ModuleFileCount - 1 do
      if Module.ModuleFileEditors[J].Modified then
        Modified := True;
    if Modified and Module.Save(False, True) then
      XamlLog(Format(XT(sSavedBeforeCompile), [ExtractFileName(Module.FileName)]));
  end;
end;

// $(Platform), $(Config) et variables d'environnement d'une option de projet
function ExpandProjectMacros(const AValue, APlatform, AConfig: string): string;
begin
  Result := StringReplace(AValue, '$(Platform)', APlatform, [rfReplaceAll, rfIgnoreCase]);
  Result := StringReplace(Result, '$(Config)', AConfig, [rfReplaceAll, rfIgnoreCase]);
  for var M in TRegEx.Matches(Result, '\$\((\w+)\)') do
    Result := StringReplace(Result, M.Value, GetEnvironmentVariable(M.Groups[1].Value), [rfReplaceAll]);
end;

// Ressources des .xaml du projet (Nom.xaml.res) écrites dans le dossier des .dcu de
// la configuration active, que EnsureXamlResPath met dans les chemins de ressources :
// .xaml du projet, .xaml voisins de ses unités, et ceux du dossier du projet (un
// dictionnaire de styles sans unité, lié par {$R 'Styles.xaml.res'} dans le .dpr)
procedure GenerateXamlRes(const AProject: IOTAProject);
var
  Configs: IOTAProjectOptionsConfigurations;
begin
  if (AProject = nil) or not Supports(AProject.ProjectOptions, IOTAProjectOptionsConfigurations, Configs) then
    Exit;
  var ProjDir := ExtractFilePath(AProject.FileName);
  var Files := TDictionary<string, string>.Create;
  try
    var Add :=
      procedure(const AFile: string)
      begin
        if TFile.Exists(AFile) then
          Files.AddOrSetValue(ExpandFileName(AFile).ToLower, ExpandFileName(AFile));
      end;
    for var I := 0 to AProject.GetModuleCount - 1 do
    begin
      var F := AProject.GetModule(I).FileName;
      if SameText(ExtractFileExt(F), '.xaml') then
        Add(F)
      else if SameText(ExtractFileExt(F), '.pas') then
        Add(ChangeFileExt(F, '.xaml'));
    end;
    if TDirectory.Exists(ProjDir) then
      for var F in TDirectory.GetFiles(ProjDir, '*.xaml') do
        Add(F);
    if Files.Count = 0 then
      Exit;
    EnsureXamlResPath(AProject);
    var OutDir := ExpandProjectMacros(Configs.ActiveConfiguration.Value['DCC_DcuOutput'],
      AProject.CurrentPlatform, Configs.ActiveConfigurationName);
    OutDir := ExpandFileName(TPath.Combine(ProjDir, OutDir));
    for var F in Files.Values do
      XamlWriteRes(F, OutDir);
  finally
    Files.Free;
  end;
end;

procedure TXamlCompileNotifier.FileNotification(NotifyCode: TOTAFileNotification;
  const FileName: string; var Cancel: Boolean);
begin
  try
    case NotifyCode of
      ofnFileOpening:
        // projet en chargement : ses unités rouvertes gardent la vue du bureau
        if MatchText(ExtractFileExt(FileName), ['.dproj', '.groupproj']) then
          XamlProjectLoading(True);
      ofnProjectDesktopLoad:
        XamlProjectLoading(False);
      ofnFileOpened:
        begin
          // .xaml ou code-behind ouvert : synchronisé avant chacun de ses enregistrements
          AttachSaveNotifier(FileName);
          // code-behind ouvert simplement : onglet Conception, comme une fiche VCL
          XamlFileOpened(FileName);
        end;
    end;
  except
    // ne jamais gêner l'IDE
  end;
end;

procedure TXamlCompileNotifier.BeforeCompile(const Project: IOTAProject; var Cancel: Boolean);
begin
end;

procedure TXamlCompileNotifier.AfterCompile(Succeeded: Boolean);
begin
end;

procedure TXamlCompileNotifier.BeforeCompile(const Project: IOTAProject; IsCodeInsight: Boolean;
  var Cancel: Boolean);
begin
  if IsCodeInsight then
    Exit;
  // messages de la compilation précédente retirés (le journal ide.log les garde)
  try
    var Services: IOTAMessageServices;
    if Supports(BorlandIDEServices, IOTAMessageServices, Services) then
    begin
      var Group := Services.GetGroup(sMessageGroup);
      if Group <> nil then
        Services.ClearMessageGroup(Group);
    end;
  except
  end;
  // code-behind complété d'après le XAML (le compilateur lit les tampons)
  try
    SyncBeforeCompile(Project);
  except
    on E: Exception do
      XamlLog(E.Message);
  end;
  try
    SaveModifiedXaml;
  except
    on E: Exception do
      XamlLog(Format(XT(sSaveBeforeCompileFailed), [E.Message]));
  end;
  // ressources des .xaml (Nom.xaml.res), liées par {$R *.xaml.res}
  try
    GenerateXamlRes(Project);
  except
    on E: Exception do
      XamlLog(E.Message);
  end;
  // vérification des .xaml (WinUI.Xaml.Lint) : une erreur arrête la compilation
  try
    LintBeforeCompile(Project, Cancel);
  except
    on E: Exception do
      XamlLog(E.Message);
  end;
end;

procedure TXamlCompileNotifier.AfterCompile(Succeeded: Boolean; IsCodeInsight: Boolean);
begin
end;

{ Synchronisation du code }

procedure XamlApplyText(const AFile, AText: string);
begin
  var Editor := XamlFindSourceEditor(AFile, True);
  if (Editor = nil) or not XamlReplaceText(Editor, AText) then
    Exit;
  // aperçu (rendu) et suivi des x:Name (renommage du champ du .pas) : texte du tampon
  XamlPreviewShowText(AFile, XamlReaderText(Editor.CreateReader));
end;

function RenameXamlField(const AXamlFile, AOld, ANew: string): Boolean;
var
  Edits: TArray<TXamlTextEdit>;
  Err: string;
begin
  var Pas := ChangeFileExt(AXamlFile, '.pas');
  // ouvert au besoin (sans être montré)
  var Editor := XamlFindSourceEditor(Pas, True);
  // pas de code-behind : aucun champ à renommer ; présent mais pas ouvert : échec
  if Editor = nil then
    Exit(not TFile.Exists(Pas));
  var Text := XamlReaderText(Editor.CreateReader);
  // élément sans champ dans le code-behind : rien à faire
  if not TRegEx.IsMatch(Text, '\b' + TRegEx.Escape(AOld) + '\s*:[^=]', [roIgnoreCase]) then
    Exit(True);
  if not XamlRenameField(Text, AOld, ANew, Edits, Err) then
  begin
    ShowMessages([Format(XT(sNotRenamed), [ExtractFileName(Pas), AOld, ANew, Err])], False);
    Exit(False);
  end;
  Result := XamlApplyEdits(Editor, Text, Edits);
  if Result then
    ShowMessages([Format(XT(sRenamed), [ExtractFileName(Pas), AOld, ANew, Length(Edits)])], False);
end;

procedure SyncActiveXaml;
var
  XamlFile, PasFile: string;
begin
  var Buffer := (BorlandIDEServices as IOTAEditorServices).TopBuffer;
  if Buffer = nil then
  begin
    ShowMessage(XT(sOpenXamlFile));
    Exit;
  end;
  var Current := Buffer.FileName;
  if SameText(ExtractFileExt(Current), '.xaml') then
  begin
    XamlFile := Current;
    PasFile := ChangeFileExt(Current, '.pas');
  end
  else if SameText(ExtractFileExt(Current), '.pas') then
  begin
    PasFile := Current;
    XamlFile := ChangeFileExt(Current, '.xaml');
  end
  else
  begin
    ShowMessage(XT(sOpenXamlFile));
    Exit;
  end;
  if (XamlFindSourceEditor(XamlFile) = nil) and not TFile.Exists(XamlFile) then
  begin
    ShowMessage(Format(XT(sFileNotFound), [ExtractFileName(XamlFile)]));
    Exit;
  end;
  if (XamlFindSourceEditor(PasFile) = nil) and not TFile.Exists(PasFile) then
  begin
    ShowMessage(Format(XT(sCodeBehindNotFound), [ExtractFileName(PasFile)]));
    Exit;
  end;

  SyncXamlCode(XamlFile, PasFile, False);
end;

var
  // dernier avertissement par code-behind (synchro automatique : pas de répétition)
  GOrphanWarned: TDictionary<string, string>;

// Avertissement sur les champs de contrôle sans élément x:Name (resteraient à nil) ;
// AQuiet : seulement si la liste a changé depuis le dernier avertissement
function OrphanWarnings(const APas, AXaml, APasFile, AXamlFile: string; AQuiet: Boolean): TArray<string>;
var
  Orphans: TArray<string>;
begin
  Result := nil;
  try
    Orphans := OrphanFields(APas, AXaml);
  except
    on E: EXamlCodeGen do
      Exit;
  end;
  var Key := string.Join(',', Orphans);
  if GOrphanWarned = nil then
    GOrphanWarned := TDictionary<string, string>.Create;
  var Last: string;
  var Changed := not GOrphanWarned.TryGetValue(APasFile.ToLower, Last) or (Last <> Key);
  GOrphanWarned.AddOrSetValue(APasFile.ToLower, Key);
  if (Orphans = nil) or (AQuiet and not Changed) then
    Exit;
  Result := [Format(XT(sOrphanHeader), [ExtractFileName(AXamlFile)])];
  for var N in Orphans do
    Result := Result + [Format(XT(sOrphanLine), [N, N])];
end;

// Synchronisation demandée : les champs sans élément que le code n'emploie pas sont
// proposés au retrait (ceux qui sont employés restent signalés : à régler à la main)
procedure OfferOrphanRemoval(const AEditor: IOTASourceEditor; const AXaml, APasFile, AXamlFile: string);
begin
  if AEditor = nil then
    Exit;
  var Pas := XamlReaderText(AEditor.CreateReader);
  var Unused: TArray<string> := nil;
  try
    for var N in OrphanFields(Pas, AXaml) do
      if not XamlFieldUsed(Pas, N) then
        Unused := Unused + [N];
  except
    on EXamlCodeGen do
      Exit;
  end;
  if Unused = nil then
    Exit;
  if MessageDlg(Format(XT(sRemoveOrphansAsk), [ExtractFileName(APasFile), ExtractFileName(AXamlFile),
    '  ' + string.Join(#13#10'  ', Unused)]), mtConfirmation, [mbYes, mbNo], 0) <> mrYes then
    Exit;
  if XamlApplyEdits(AEditor, Pas, XamlRemoveFields(Pas, AXaml, Unused)) then
  begin
    // la liste a changé : le prochain avertissement automatique repart de zéro
    if GOrphanWarned <> nil then
      GOrphanWarned.Remove(APasFile.ToLower);
    ShowMessages([Format(XT(sOrphansRemoved), [ExtractFileName(APasFile), string.Join(', ', Unused)])], False);
  end;
end;

procedure SyncXamlCode(const AXamlFile, APasFile: string; AQuiet: Boolean);
begin
  if (XamlFindSourceEditor(APasFile) = nil) and not TFile.Exists(APasFile) then
    Exit;
  var Xaml := XamlBufferText(AXamlFile);
  if XamlFindSourceEditor(APasFile) = nil then
    if AQuiet then
      (BorlandIDEServices as IOTAModuleServices).OpenModule(APasFile)
    else
    begin
      XamlCodeRequested;   // le champ ajouté se voit : l'unité s'ouvre sur le code
      (BorlandIDEServices as IOTAActionServices).OpenFile(APasFile);
    end;
  var Editor := XamlFindSourceEditor(APasFile);
  if Editor = nil then
    Exit;
  var Pas := XamlReaderText(Editor.CreateReader);
  var Log := TStringList.Create;
  try
    var Inserts: TArray<TXamlCodeInsert>;
    try
      Inserts := SyncInserts(Pas, Xaml, Log);
    except
      on E: EXamlCodeGen do
      begin
        if not AQuiet then
          ShowMessages([XamlLabel(ExtractFileName(APasFile), E.Message)]);
        Exit;
      end;
    end;
    var Warnings := OrphanWarnings(Pas, Xaml, APasFile, AXamlFile, AQuiet);
    if Length(Inserts) = 0 then
    begin
      if not AQuiet then
      begin
        var UpToDate: TArray<string> := [Format(XT(sUpToDate), [ExtractFileName(APasFile),
          ExtractFileName(AXamlFile)])];
        ShowMessages(UpToDate + Warnings);
        if Warnings <> nil then
          OfferOrphanRemoval(Editor, Xaml, APasFile, AXamlFile);
      end
      else if Warnings <> nil then
        ShowMessages(Warnings, False);
      Exit;
    end;
    // insertions dans l'ordre, positions du tampon d'origine
    var Edits: TArray<TXamlTextEdit>;
    SetLength(Edits, Length(Inserts));
    for var K := 0 to High(Inserts) do
    begin
      Edits[K].Pos := Inserts[K].Pos;
      Edits[K].Len := 0;
      Edits[K].Text := Inserts[K].Text;
    end;
    if not XamlApplyEdits(Editor, Pas, Edits) then
      Exit;
    if not AQuiet then
      Editor.Show;
    var Lines: TArray<string> := [Format(XT(sCompleted), [ExtractFileName(APasFile),
      ExtractFileName(AXamlFile)])];
    for var L in Log do
      Lines := Lines + ['  ' + L];
    Lines := Lines + Warnings;
    // automatique : noté sans prendre le focus (la frappe continue dans le XAML)
    ShowMessages(Lines, not AQuiet);
    if not AQuiet and (Warnings <> nil) then
      OfferOrphanRemoval(Editor, Xaml, APasFile, AXamlFile);
  finally
    Log.Free;
  end;
end;

{ Synchronisation avant compilation et avant enregistrement }

// Unités du projet qui ont un .xaml voisin : code-behind complété (sans dialogue). Un
// .pas fermé n'est ouvert que s'il manque quelque chose ; les champs sans élément (arrêt
// au démarrage) sont rappelés dans la vue Messages à chaque compilation
procedure SyncBeforeCompile(const AProject: IOTAProject);
begin
  if AProject = nil then
    Exit;
  for var I := 0 to AProject.GetModuleCount - 1 do
  begin
    var Pas := AProject.GetModule(I).FileName;
    if not SameText(ExtractFileExt(Pas), '.pas') then
      Continue;
    var XamlFile := ChangeFileExt(Pas, '.xaml');
    if (XamlFindSourceEditor(XamlFile) = nil) and not TFile.Exists(XamlFile) then
      Continue;
    try
      if GOrphanWarned <> nil then
        GOrphanWarned.Remove(Pas.ToLower);
      var Xaml := XamlBufferText(XamlFile);
      if XamlFindSourceEditor(Pas) = nil then
      begin
        if not TFile.Exists(Pas) then
          Continue;
        // fermé et à jour : ouvert seulement pour retirer des champs sans élément
        var Text := XamlReadTextFile(Pas);
        if Length(SyncInserts(Text, Xaml)) = 0 then
        begin
          var Warnings := OrphanWarnings(Text, Xaml, Pas, XamlFile, True);
          if Warnings = nil then
            Continue;
          ShowMessages(Warnings, False);
          var Unused := False;
          for var N in OrphanFields(Text, Xaml) do
            if not XamlFieldUsed(Text, N) then
              Unused := True;
          if Unused then
            OfferOrphanRemoval(XamlFindSourceEditor(Pas, True), Xaml, Pas, XamlFile);
          Continue;
        end;
      end;
      SyncXamlCode(XamlFile, Pas, True);
      // champs sans élément : l'application s'arrêterait au démarrage, leur retrait est
      // proposé (ceux que le code n'emploie pas)
      var Editor := XamlFindSourceEditor(Pas);
      if Editor <> nil then
        OfferOrphanRemoval(Editor, Xaml, Pas, XamlFile);
    except
      on E: EXamlCodeGen do
        ;   // .xaml voisin d'une unité qui n'est pas son code-behind
    end;
  end;
end;

const
  sLintError: TXamlText = (EN: 'error'; FR: 'erreur'; DE: 'Fehler'; JA: 'エラー');
  sLintWarning: TXamlText = (EN: 'warning'; FR: 'avertissement'; DE: 'Warnung'; JA: '警告');
  sLintStopped: TXamlText = (
    EN: 'Compilation stopped: %d XAML error(s); the application would stop when loading the window';
    FR: 'Compilation arrêtée : %d erreur(s) XAML ; l''application s''arrêterait au chargement de la fenêtre';
    DE: 'Compilierung angehalten: %d XAML-Fehler; die Anwendung würde beim Laden des Fensters anhalten';
    JA: 'コンパイルを停止しました: XAML エラー %d 件。ウィンドウの読み込み時にアプリケーションが停止します');
  sLintReported: TXamlText = (
    EN: '%d XAML error(s) reported, compilation continues (XamlLintBlocks = 0)';
    FR: '%d erreur(s) XAML signalée(s), la compilation continue (XamlLintBlocks = 0)';
    DE: '%d XAML-Fehler gemeldet, die Compilierung wird fortgesetzt (XamlLintBlocks = 0)';
    JA: 'XAML エラー %d 件を報告しました。コンパイルは続行します (XamlLintBlocks = 0)');

// HKCU\Software\WinUIForDelphi, XamlLintBlocks = 0 (chaîne ou DWORD) : les erreurs XAML
// sont signalées sans arrêter la compilation
function LintBlocks: Boolean;
begin
  Result := True;
  var Reg := TRegistry.Create(KEY_READ);
  try
    Reg.RootKey := HKEY_CURRENT_USER;
    if Reg.OpenKeyReadOnly('Software\WinUIForDelphi') and Reg.ValueExists('XamlLintBlocks') then
      case Reg.GetDataType('XamlLintBlocks') of
        rdInteger: Result := Reg.ReadInteger('XamlLintBlocks') <> 0;
        rdString, rdExpandString: Result := Reg.ReadString('XamlLintBlocks').Trim <> '0';
      end;
  finally
    Reg.Free;
  end;
end;

// .xaml des unités du projet vérifiés avec leur code-behind (tampons ouverts compris) et
// les autres sources du projet : problèmes dans la vue Messages (double-clic : la ligne).
// Les champs sans élément (WUI201) sont déjà signalés par SyncBeforeCompile
procedure LintBeforeCompile(const AProject: IOTAProject; var ACancel: Boolean);
var
  Services: IOTAMessageServices;
  Ref: Pointer;
begin
  if (AProject = nil) or not Supports(BorlandIDEServices, IOTAMessageServices, Services) then
    Exit;
  // sources du projet : unités et .xaml (tampon s'il est ouvert)
  var Pairs := TList<TPair<string, string>>.Create;   // .xaml -> .pas
  var Texts := TDictionary<string, string>.Create;
  try
    for var I := 0 to AProject.GetModuleCount - 1 do
    begin
      var F := AProject.GetModule(I).FileName;
      if not SameText(ExtractFileExt(F), '.pas') and not SameText(ExtractFileExt(F), '.xaml') then
        Continue;
      if (XamlFindSourceEditor(F) = nil) and not TFile.Exists(F) then
        Continue;
      try
        Texts.AddOrSetValue(LowerCase(F), XamlBufferText(F));
      except
        Continue;   // illisible : ignoré
      end;
      if SameText(ExtractFileExt(F), '.pas') then
      begin
        var X := ChangeFileExt(F, '.xaml');
        if (XamlFindSourceEditor(X) <> nil) or TFile.Exists(X) then
        begin
          if not Texts.ContainsKey(LowerCase(X)) then
            Texts.AddOrSetValue(LowerCase(X), XamlBufferText(X));
          Pairs.Add(TPair<string, string>.Create(X, F));
        end;
      end;
    end;
    var Errors := 0;
    var Group: IOTAMessageGroup := nil;
    for var P in Pairs do
    begin
      var Xaml := Texts[LowerCase(P.Key)];
      var Pas := Texts[LowerCase(P.Value)];
      var Others: TArray<string> := nil;
      for var KV in Texts do
        if (KV.Key <> LowerCase(P.Key)) and (KV.Key <> LowerCase(P.Value)) then
          Others := Others + [KV.Value];
      for var D in XamlDiagnostics(Xaml, Pas, P.Key, Others + XamlLintSources(P.Key)) do
      begin
        if D.Code = 'WUI201' then
          Continue;
        if D.IsError then
          Inc(Errors);
        if Group = nil then
        begin
          Group := Services.GetGroup(sMessageGroup);
          if Group = nil then
            Group := Services.AddMessageGroup(sMessageGroup);
        end;
        Services.AddToolMessage(P.Key, Format('%s %s: %s', [IfThen(D.IsError, XT(sLintError), XT(sLintWarning)),
          D.Code, D.Message]), 'WinUI', D.Line, D.Col, nil, Ref, Group);
      end;
    end;
    if Errors = 0 then
      Exit;
    if LintBlocks then
    begin
      ACancel := True;
      XamlLog(Format(XT(sLintStopped), [Errors]));
    end
    else
      XamlLog(Format(XT(sLintReported), [Errors]));
    Services.ShowMessageView(Group);
  finally
    Texts.Free;
    Pairs.Free;
  end;
end;

type
  // Avant tout enregistrement d'un .xaml ou de son code-behind (AllowSave est appelé
  // juste avant chaque sorte d'enregistrement : Ctrl+S, Tout enregistrer, compilation)
  TXamlSaveNotifier = class(TNotifierObject, IOTANotifier, IOTAModuleNotifier, IOTAModuleNotifier80)
  private
    FFile: string;
  public
    constructor Create(const AFile: string);
    procedure Destroyed;
    function CheckOverwrite: Boolean;
    procedure ModuleRenamed(const NewName: string);
    function AllowSave: Boolean;
    function GetOverwriteFileNameCount: Integer;
    function GetOverwriteFileName(Index: Integer): string;
    procedure SetSaveFileName(const FileName: string);
  end;

var
  GSaveNotifiers: TDictionary<string, Integer>;   // fichier (minuscules) -> index du notificateur
  GSaveSyncing: Boolean;                           // synchronisation en cours (pas de réentrée)

constructor TXamlSaveNotifier.Create(const AFile: string);
begin
  inherited Create;
  FFile := AFile;
end;

// Module fermé : l'IDE libère ses notificateurs
procedure TXamlSaveNotifier.Destroyed;
begin
  if GSaveNotifiers <> nil then
    GSaveNotifiers.Remove(FFile.ToLower);
end;

function TXamlSaveNotifier.CheckOverwrite: Boolean;
begin
  Result := True;
end;

procedure TXamlSaveNotifier.ModuleRenamed(const NewName: string);
begin
  if GSaveNotifiers <> nil then
  begin
    var Index: Integer;
    if GSaveNotifiers.TryGetValue(FFile.ToLower, Index) then
    begin
      GSaveNotifiers.Remove(FFile.ToLower);
      GSaveNotifiers.AddOrSetValue(NewName.ToLower, Index);
    end;
  end;
  FFile := NewName;
end;

function TXamlSaveNotifier.AllowSave: Boolean;
begin
  Result := True;
  if GSaveSyncing then
    Exit;
  GSaveSyncing := True;
  try
    try
      var XamlFile := ChangeFileExt(FFile, '.xaml');
      var Pas := ChangeFileExt(FFile, '.pas');
      if ((XamlFindSourceEditor(XamlFile) <> nil) or TFile.Exists(XamlFile)) and
        ((XamlFindSourceEditor(Pas) <> nil) or TFile.Exists(Pas)) then
        SyncXamlCode(XamlFile, Pas, True);
    except
      on E: Exception do
        XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
    end;
  finally
    GSaveSyncing := False;
  end;
end;

function TXamlSaveNotifier.GetOverwriteFileNameCount: Integer;
begin
  Result := 0;
end;

function TXamlSaveNotifier.GetOverwriteFileName(Index: Integer): string;
begin
  Result := '';
end;

procedure TXamlSaveNotifier.SetSaveFileName(const FileName: string);
begin
end;

// .xaml, ou .pas qui a un .xaml voisin : notificateur d'enregistrement posé une fois
procedure AttachSaveNotifier(const AFile: string);
begin
  var Ext := ExtractFileExt(AFile);
  if SameText(Ext, '.pas') then
  begin
    var XamlFile := ChangeFileExt(AFile, '.xaml');
    if (XamlFindSourceEditor(XamlFile) = nil) and not TFile.Exists(XamlFile) then
      Exit;
  end
  else if not SameText(Ext, '.xaml') then
    Exit;
  if GSaveNotifiers = nil then
    GSaveNotifiers := TDictionary<string, Integer>.Create;
  if GSaveNotifiers.ContainsKey(AFile.ToLower) then
    Exit;
  var Module := (BorlandIDEServices as IOTAModuleServices).FindModule(AFile);
  if Module = nil then
    Exit;
  GSaveNotifiers.Add(AFile.ToLower, Module.AddNotifier(TXamlSaveNotifier.Create(AFile)));
end;

// Déchargement du paquet : notificateurs retirés des modules encore ouverts
procedure DetachSaveNotifiers;
begin
  if GSaveNotifiers = nil then
    Exit;
  var Services := BorlandIDEServices as IOTAModuleServices;
  for var Pair in GSaveNotifiers.ToArray do
    try
      var Module := Services.FindModule(Pair.Key);
      if Module <> nil then
        Module.RemoveNotifier(Pair.Value);
    except
    end;
  FreeAndNil(GSaveNotifiers);
end;

procedure TSyncMenuHandler.Click(Sender: TObject);
begin
  SyncActiveXaml;
end;

function XamlSyncCaption: string;
begin
  Result := XT(sSyncMenu);
end;

procedure AddSyncMenuItem;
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
  GSyncHandler := TSyncMenuHandler.Create;
  GSyncItem := TMenuItem.Create(nil);
  GSyncItem.Name := 'XamlSyncItem';
  GSyncItem.Caption := XT(sSyncMenu);
  GSyncItem.OnClick := GSyncHandler.Click;
  ViewMenu.Add(GSyncItem);
  XamlTrackFree(GSyncItem, @GSyncItem);
end;

procedure Register;
begin
  RegisterPackageWizard(TXamlAppWizard.Create);
  GLinker := TXamlLinker.Create;
  RegisterPackageWizard(TXamlWindowWizard.Create);
  RegisterPackageWizard(TXamlPageWizard.Create);
  AddSyncMenuItem;
  GCompileNotifier := (BorlandIDEServices as IOTAServices).AddNotifier(TXamlCompileNotifier.Create);
  // fichiers déjà ouverts (paquet installé ou rechargé pendant la session)
  var Modules := BorlandIDEServices as IOTAModuleServices;
  for var I := 0 to Modules.ModuleCount - 1 do
    try
      AttachSaveNotifier(Modules.Modules[I].FileName);
    except
    end;
end;

initialization

finalization
  DetachSaveNotifiers;
  if GCompileNotifier >= 0 then
    (BorlandIDEServices as IOTAServices).RemoveNotifier(GCompileNotifier);
  FreeAndNil(GSyncItem);
  FreeAndNil(GLinker);
  FreeAndNil(GSyncHandler);
  FreeAndNil(GOrphanWarned);

end.
