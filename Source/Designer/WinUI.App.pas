{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Objet Application : Initialize / CreateForm / Run   }
{                                                       }
{*******************************************************}

unit WinUI.App;

{
  À placer APRÈS Vcl.Forms dans la clause uses du .dpr : l'identificateur
  Application désigne alors celui de WinUI for Delphi (Application.CreateForm /
  Application.Run), et l'IDE gère la liste des fiches auto-créées comme pour un
  projet VCL.
}

interface

uses
  System.SysUtils,
  System.Classes,
  System.Generics.Collections,
  WinUI.Forms;

type
  TWUIExceptionEvent = procedure(Sender: TObject; E: Exception) of object;

  TWinUIApplication = class
  private type
    TPendingForm = record
      FormClass: TComponentClass;
      Reference: PPointer;
    end;
  private
    FPending: TList<TPendingForm>;
    // propriétaire des fiches de CreateForm, comme TApplication en VCL : une fiche
    // libérée (Free, caFree) s'en retire d'elle-même, les autres sont libérées par Run
    FFormOwner: TComponent;
    FMainForm: TWinUIForm;
    FTitle: string;
    FMainFormOnTaskbar: Boolean;
    FTerminated: Boolean;
    FOnException: TWUIExceptionEvent;
    procedure Launched;
    procedure MainFormClosed(AForm: TWinUIForm);
    procedure DoCreateForm(const P: TPendingForm);
  public
    constructor Create;
    destructor Destroy; override;
    procedure Initialize;
    /// Comme la VCL : la première fiche créée devient la fiche principale.
    /// Avant Run, la création est différée jusqu'au démarrage de WinUI.
    procedure CreateForm(InstanceClass: TComponentClass; var Reference);
    procedure Run;
    /// Ferme toutes les fenêtres et quitte l'application
    procedure Terminate;
    procedure HandleException(Sender: TObject; E: Exception);
    property MainForm: TWinUIForm read FMainForm;
    property MainFormOnTaskbar: Boolean read FMainFormOnTaskbar write FMainFormOnTaskbar;
    property Terminated: Boolean read FTerminated;
    property Title: string read FTitle write FTitle;
    property OnException: TWUIExceptionEvent read FOnException write FOnException;
  end;

var
  Application: TWinUIApplication;

implementation

uses
  Winapi.Windows,
  System.Rtti,
  Vcl.Forms,
  WinUI.Interop;

// La fiche principale du kit est aussi celle de l'Application VCL. Sinon la première
// fiche créée par Vcl.Forms.Application.CreateForm (unité qui n'utilise pas WinUI.App,
// où Application désigne celui de la VCL) le devient : son Close depuis le code
// (TCustomForm.Close) appelait alors Application.Terminate au lieu de la masquer, et
// l'application s'arrêtait. Champ privé : RTTI (Vcl.Forms le remet à nil à la
// destruction de la fiche, TApplication.ControlDestroyed).
procedure DeclareVclMainForm(AForm: TForm);
begin
  if Vcl.Forms.Application.MainForm = AForm then
    Exit;
  try
    var Ctx := TRttiContext.Create;
    var Fld := Ctx.GetType(Vcl.Forms.TApplication).GetField('FMainForm');
    if Fld <> nil then
      Fld.SetValue(Vcl.Forms.Application, AForm);
  except
    // sans RTTI du champ : comportement d'avant
  end;
end;

// Application.Terminate de la VCL pendant que le kit tourne : il postait WM_QUIT sans
// fermer les fenêtres WinUI, et WinUI s'arrêtait en erreur fatale (Microsoft.UI.Input,
// c0000602). Il passe désormais par la fermeture ordonnée du kit : la fiche principale
// VCL (WinUI) est fermée comme par sa croix, ce qui termine l'application si c'est la
// fiche principale du kit ; sinon Terminate du kit. Hors Run du kit (VCL, îlots) :
// comportement VCL.
function VclTerminateProc: Boolean;
begin
  Result := True;
  if (Application = nil) or (Application.MainForm = nil) or not WUIXamlRunning then
    Exit;
  Result := False;   // le kit poste lui-même WM_QUIT, une fois les fenêtres fermées
  var F := Vcl.Forms.Application.MainForm;
  // seulement la fiche principale du kit : masquer une autre fiche ne terminerait pas
  // l'application (RTTI de FMainForm indisponible, autre fiche retenue par la VCL)
  if (F is TWinUIForm) and (TObject(F) = TObject(Application.MainForm)) and
     (TWinUIForm(F).Window <> nil) then
    F.Hide
  else
    Application.Terminate;
end;

{ TWinUIApplication }

constructor TWinUIApplication.Create;
begin
  inherited;
  FPending := TList<TPendingForm>.Create;
  FFormOwner := TComponent.Create(nil);
  WUIMainFormClosed := MainFormClosed;
  WUIHandleException :=
    procedure(E: Exception)
    begin
      HandleException(Self, E);
    end;
end;

destructor TWinUIApplication.Destroy;
begin
  // les crochets de l'Interop ne visent plus cet objet
  WUIMainFormClosed := nil;
  WUIHandleException := nil;
  FPending.Free;
  FFormOwner.Free;
  inherited;
end;

// La fenêtre cachée de l'Application VCL (TApplication) ne doit jamais apparaître :
// à chaque fiche créée, la VCL (Screen.AddForm -> UpdateVisible) la rend visible
// dès qu'une fiche est « visible » (c'est le cas de la fiche WinUI affichée), ce
// qui ajoute un second bouton dans la barre des tâches. Fenêtre outil : ni barre
// des tâches, ni Alt+Tab, même rendue visible. MainFormOnTaskBar = True : sinon
// la VCL retire WS_EX_TOOLWINDOW à chaque fiche créée (TCustomForm.CreateParams).
procedure HideVclApplicationWindow;
var
  H: HWND;
begin
  Vcl.Forms.Application.MainFormOnTaskBar := True;
  H := Vcl.Forms.Application.Handle;
  if H = 0 then
    Exit;
  SetWindowLong(H, GWL_EXSTYLE, (GetWindowLong(H, GWL_EXSTYLE) or WS_EX_TOOLWINDOW) and not WS_EX_APPWINDOW);
  ShowWindow(H, SW_HIDE);
end;

procedure TWinUIApplication.Initialize;
begin
  HideVclApplicationWindow;
end;

procedure TWinUIApplication.HandleException(Sender: TObject; E: Exception);
begin
  // Abort : exception silencieuse, comme en VCL
  if E is EAbort then
    Exit;
  if Assigned(FOnException) then
    FOnException(Sender, E)
  else
    MessageBox(GetActiveWindow, PChar(E.Message), PChar(E.ClassName), MB_OK or MB_ICONERROR);
end;

procedure TWinUIApplication.CreateForm(InstanceClass: TComponentClass; var Reference);
var
  P: TPendingForm;
begin
  P.FormClass := InstanceClass;
  P.Reference := @Reference;
  if WUIXamlRunning then
    DoCreateForm(P)
  else
    FPending.Add(P);
end;

// Comme TApplication.CreateForm : la référence (Form1) est affectée AVANT le
// constructeur, OnCreate peut donc s'en servir ; remise à nil si la création échoue
procedure TWinUIApplication.DoCreateForm(const P: TPendingForm);
var
  Instance: TComponent;
begin
  Instance := TComponent(P.FormClass.NewInstance);
  P.Reference^ := Instance;
  try
    Instance.Create(FFormOwner);
  except
    P.Reference^ := nil;
    raise;
  end;
  if (FMainForm = nil) and (Instance is TWinUIForm) then
  begin
    FMainForm := TWinUIForm(Instance);
    DeclareVclMainForm(FMainForm);
  end;
end;

procedure TWinUIApplication.Launched;
begin
  try
    WUIMergeXamlControlsResources;
    for var P in FPending do
      DoCreateForm(P);
    FPending.Clear;
    if FMainForm <> nil then
    begin
      if (FTitle <> '') and (FMainForm.Caption = '') then
        FMainForm.Caption := FTitle;
      FMainForm.Show;
    end;
  except
    on E: Exception do
    begin
      // fiche principale impossible (constructeur, DFM, XAML) : l'erreur est montrée et
      // l'application se termine, au lieu de tourner sans fenêtre
      FPending.Clear;
      HandleException(Self, E);
      PostQuitMessage(1);
      Exit;
    end;
  end;
  if (FMainForm = nil) or (FMainForm.Window = nil) then
    PostQuitMessage(0);
end;

procedure TWinUIApplication.MainFormClosed(AForm: TWinUIForm);
begin
  if AForm = FMainForm then
    Terminate;
end;

procedure TWinUIApplication.Terminate;
begin
  if FTerminated then
    Exit;
  FTerminated := True;
  // Toutes les fenêtres WinUI, comme la VCL (Screen.Forms) : aussi les fiches
  // créées par TFiche.Create(…), hors CreateForm. Une fenêtre restée ouverte
  // empêche la boucle WinUI de se terminer. Copie : Close peut libérer la fiche.
  var Open: TArray<TWinUIForm> := nil;
  for var I := 0 to Screen.FormCount - 1 do
    if (Screen.Forms[I] is TWinUIForm) and (TWinUIForm(Screen.Forms[I]).Window <> nil) then
      Open := Open + [TWinUIForm(Screen.Forms[I])];
  for var F in Open do
    F.Close;
  // tant que WinUI tourne : après la boucle, ses ressources ne répondent plus
  WUIRemoveAppResources;
  PostQuitMessage(0);
end;

procedure TWinUIApplication.Run;
begin
  try
    WUIBootstrapInitialize;
  except
    on E: Exception do
    begin
      HandleException(Self, E);
      Exit;
    end;
  end;
  try
    WUIRunXamlApplication(Launched);
  finally
    // fiches de CreateForm encore vivantes (les autres se sont retirées du propriétaire)
    FFormOwner.DestroyComponents;
    FMainForm := nil;
    WUIBootstrapShutdown;
  end;
end;

initialization
  Application := TWinUIApplication.Create;
  AddTerminateProc(VclTerminateProc);

finalization
  FreeAndNil(Application);

end.
