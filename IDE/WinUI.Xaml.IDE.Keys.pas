{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE.Keys;

// Raccourcis de l'expert WinUI for Delphi, comme pour une fiche VCL (unité / conception / texte) :
//  - F12     : code-behind (.pas) <-> onglet Conception ; depuis le XAML, vers le code-behind
//  - Alt+F12 : texte XAML <-> aperçu
//
//   .pas  --F12-->  Conception  --F12-->  .pas (onglet Code)
//   .xaml --F12-->  .pas
//   .xaml --Alt+F12-->  aperçu  --Alt+F12-->  .xaml
//
// Dans l'éditeur : liaison clavier partielle, qui ne prend la touche que pour un .xaml
// ou un .pas qui a un .xaml de même nom (sans .dfm) ; ailleurs, F12 garde son rôle VCL.
// Dans l'aperçu (autre processus) : XamlPreview relaie F12 à l'IDE (GOnPreviewKey).

interface

procedure Register;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.IOUtils, Vcl.Menus, Vcl.Forms,
  Vcl.Controls, Vcl.ActnList, System.Actions, ToolsAPI, WinUI.Xaml.IDE, WinUI.Xaml.Lang;

const
  sKeyBinding: TXamlText = (
    EN: 'WinUI XAML: F12 / Alt+F12 (code-behind, preview, XAML)';
    FR: 'WinUI XAML : F12 / Alt+F12 (code-behind, aperçu, XAML)';
    DE: 'WinUI XAML: F12 / Alt+F12 (Code-Behind, Vorschau, XAML)';
    JA: 'WinUI XAML: F12 / Alt+F12 (コード ビハインド、プレビュー、XAML)');

type
  TXamlKeyBinding = class(TNotifierObject, IOTAKeyboardBinding)
  private
    procedure F12(const Context: IOTAKeyContext; KeyCode: TShortcut; var BindingResult: TKeyBindingResult);
    procedure AltF12(const Context: IOTAKeyContext; KeyCode: TShortcut; var BindingResult: TKeyBindingResult);
  public
    function GetBindingType: TBindingType;
    function GetDisplayName: string;
    function GetName: string;
    procedure BindKeyboard(const BindingServices: IOTAKeyBindingServices);
  end;

var
  GBindingIndex: Integer = -1;

type
  /// F12 hors de l'éditeur (focus dans la barre d'onglets, un autre panneau…) : c'est l'action
  /// F12 de l'IDE (fiche / unité) qui la reçoit. Tant que la Conception WinUI for Delphi est
  /// affichée, elle revient à l'onglet Code ; sinon l'action d'origine s'exécute.
  TF12ActionHook = class
  private
    FAction: TContainedAction;
    FOldExecute: TNotifyEvent;
    FOldUpdate: TNotifyEvent;
    procedure Execute(Sender: TObject);
    procedure Update(Sender: TObject);
  public
    constructor Create;
    destructor Destroy; override;
  end;

var
  GF12Hook: TF12ActionHook;

function IsXaml(const AFile: string): Boolean;
begin
  Result := SameText(ExtractFileExt(AFile), '.xaml');
end;

function FileAvailable(const AFile: string): Boolean;
begin
  Result := TFile.Exists(AFile) or ((BorlandIDEServices as IOTAModuleServices).FindModule(AFile) <> nil);
end;

// .pas d'une fenêtre XAML : .xaml de même nom, et pas de fiche VCL (.dfm)
function IsCodeBehind(const AFile: string): Boolean;
begin
  Result := SameText(ExtractFileExt(AFile), '.pas') and FileAvailable(ChangeFileExt(AFile, '.xaml')) and
    not TFile.Exists(ChangeFileExt(AFile, '.dfm'));
end;

// Ouvre le fichier dans l'éditeur et lui donne le focus clavier (il peut être dans
// l'aperçu, un autre processus)
procedure OpenInEditor(const AFile: string);
begin
  XamlCodeRequested;   // une unité ouverte ainsi montre son code, pas la Conception
  (BorlandIDEServices as IOTAActionServices).OpenFile(AFile);
  var View := (BorlandIDEServices as IOTAEditorServices).TopView;
  if (View = nil) or (View.GetEditWindow = nil) then
    Exit;
  var Form := View.GetEditWindow.Form;
  if Form = nil then
    Exit;
  Form.Show;
  var Editor := Form.FindComponent('Editor');
  if (Editor is TWinControl) and TWinControl(Editor).CanFocus then
    TWinControl(Editor).SetFocus
  else if Form.CanFocus then
    Form.SetFocus;
end;

// Aperçu d'un .xaml : ouvert dans l'éditeur (l'aperçu suit l'éditeur), puis focus à l'aperçu
procedure ShowPreviewOf(const AXaml: string);
begin
  (BorlandIDEServices as IOTAActionServices).OpenFile(AXaml);
  FocusXamlPreview;
end;

// Touche pressée dans l'aperçu
procedure PreviewKey(AAlt: Boolean);
begin
  var Xaml := XamlPreviewFile;
  if Xaml = '' then
    Exit;
  if AAlt then
    OpenInEditor(Xaml)
  else if XamlPreviewInDesignTab then
    ShowXamlCode(ChangeFileExt(Xaml, '.pas'))   // Conception -> Code, comme une fiche
  else if FileAvailable(ChangeFileExt(Xaml, '.pas')) then
    OpenInEditor(ChangeFileExt(Xaml, '.pas'));
end;

{ TF12ActionHook }

constructor TF12ActionHook.Create;
var
  Services: INTAServices;
begin
  inherited Create;
  if not Supports(BorlandIDEServices, INTAServices, Services) then
    Exit;
  for var I := 0 to Services.ActionList.ActionCount - 1 do
    if (Services.ActionList.Actions[I] is TCustomAction) and
      (TCustomAction(Services.ActionList.Actions[I]).ShortCut = ShortCut(VK_F12, [])) then
    begin
      FAction := Services.ActionList.Actions[I];
      Break;
    end;
  if FAction = nil then
    Exit;
  // action de l'IDE : détruite par lui à la fermeture, peut-être avant ce paquet
  XamlTrackFree(FAction, @FAction);
  FOldExecute := FAction.OnExecute;
  FOldUpdate := FAction.OnUpdate;
  FAction.OnExecute := Execute;
  FAction.OnUpdate := Update;
end;

destructor TF12ActionHook.Destroy;
begin
  if FAction <> nil then
  begin
    FAction.OnExecute := FOldExecute;
    FAction.OnUpdate := FOldUpdate;
  end;
  inherited;
end;

procedure TF12ActionHook.Execute(Sender: TObject);
begin
  if XamlPreviewInDesignTab and (XamlPreviewFile <> '') then
    ShowXamlCode(ChangeFileExt(XamlPreviewFile, '.pas'))
  else if Assigned(FOldExecute) then
    FOldExecute(Sender);
end;

procedure TF12ActionHook.Update(Sender: TObject);
begin
  if XamlPreviewInDesignTab and (Sender is TCustomAction) then
    TCustomAction(Sender).Enabled := True
  else if Assigned(FOldUpdate) then
    FOldUpdate(Sender);
end;

{ TXamlKeyBinding }

function TXamlKeyBinding.GetBindingType: TBindingType;
begin
  Result := btPartial;
end;

function TXamlKeyBinding.GetDisplayName: string;
begin
  Result := XT(sKeyBinding);
end;

function TXamlKeyBinding.GetName: string;
begin
  Result := 'WinUIForDelphi.XamlKeys';
end;

procedure TXamlKeyBinding.BindKeyboard(const BindingServices: IOTAKeyBindingServices);
begin
  BindingServices.AddKeyBinding([ShortCut(VK_F12, [])], F12, nil);
  BindingServices.AddKeyBinding([ShortCut(VK_F12, [ssAlt])], AltF12, nil);
end;

procedure TXamlKeyBinding.F12(const Context: IOTAKeyContext; KeyCode: TShortcut;
  var BindingResult: TKeyBindingResult);
begin
  BindingResult := krUnhandled;
  if (Context = nil) or (Context.EditBuffer = nil) then
    Exit;
  var F := Context.EditBuffer.FileName;
  if IsXaml(F) and FileAvailable(ChangeFileExt(F, '.pas')) then
  begin
    OpenInEditor(ChangeFileExt(F, '.pas'));
    BindingResult := krHandled;
  end
  else if IsCodeBehind(F) then
  begin
    // bascule, comme F12 entre une fiche et son unité
    if XamlPreviewInDesignTab then
      ShowXamlCode(F)
    else
      ShowXamlDesign(F);
    BindingResult := krHandled;
  end;
end;

procedure TXamlKeyBinding.AltF12(const Context: IOTAKeyContext; KeyCode: TShortcut;
  var BindingResult: TKeyBindingResult);
begin
  BindingResult := krUnhandled;
  if (Context = nil) or (Context.EditBuffer = nil) then
    Exit;
  var F := Context.EditBuffer.FileName;
  if IsXaml(F) then
  begin
    FocusXamlPreview;
    BindingResult := krHandled;
  end;
end;

procedure Register;
var
  Services: IOTAKeyboardServices;
begin
  if Supports(BorlandIDEServices, IOTAKeyboardServices, Services) then
    GBindingIndex := Services.AddKeyboardBinding(TXamlKeyBinding.Create);
  GOnPreviewKey := PreviewKey;
  GF12Hook := TF12ActionHook.Create;
end;

procedure Unregister;
var
  Services: IOTAKeyboardServices;
begin
  GOnPreviewKey := nil;
  FreeAndNil(GF12Hook);
  if (GBindingIndex >= 0) and Supports(BorlandIDEServices, IOTAKeyboardServices, Services) then
    Services.RemoveKeyboardBinding(GBindingIndex);
  GBindingIndex := -1;
end;

initialization

finalization
  Unregister;

end.
