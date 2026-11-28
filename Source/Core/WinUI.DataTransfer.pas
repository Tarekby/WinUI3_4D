{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Glisser-déposer et presse-papiers natifs            }
{                                                       }
{*******************************************************}

unit WinUI.DataTransfer;

// Glisser-déposer et presse-papiers de Windows, natifs :
//   - cible de dépôt sur n'importe quel élément WinUI (AllowDrop, DragOver, Drop) :
//     fichiers glissés depuis l'Explorateur, texte d'une autre application ou du même
//     programme ; légende et curseur de copie de Windows ;
//   - source de glisser (CanDrag, DragStarting) : du texte, déposable dans une autre
//     application (Bloc-notes, Word…) ou dans le programme ;
//   - presse-papiers WinRT (Windows.ApplicationModel.DataTransfer.Clipboard) : texte,
//     fichiers copiés dans l'Explorateur, notification de changement.
// Partagée par le designer (WinUI.Controls) et le runtime XAML.

interface

uses
  System.SysUtils, Winapi.WinRT, System.Win.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, WinUI.Interop;

type
  /// Contenu glissé ou copié : texte et / ou chemins de fichiers et de dossiers
  TWUIDataContent = record
    Text: string;
    Files: TArray<string>;
    function HasText: Boolean;
    function HasFiles: Boolean;
  end;

/// Contenu lisible d'un DataPackageView : texte et chemins des éléments de stockage
/// (les opérations asynchrones sont attendues en pompant les messages)
function WUIReadDataView(const AView: IDataPackageView): TWUIDataContent;

type
  /// Le contenu glissé (fichiers et / ou texte) est-il accepté ?
  TWUIDropAccept = reference to function(AHasFiles, AHasText: Boolean): Boolean;

/// Cible de dépôt native : AElement accepte les fichiers et le texte glissés (curseur
/// de copie, ACaption sous le curseur, '' : légende de Windows). AOnDrop reçoit le
/// contenu juste après le dépôt. AAlive : abandon si le composant est détruit
procedure WUIEnableDrop(const AElement: IUIElement; const AOnDrop: TProc<TWUIDataContent>;
  const ACaption: string = ''; const AAlive: IWUIAlive = nil); overload;
/// Idem, avec un filtre : AAccept décide d'après le contenu glissé (nil : fichiers ou
/// texte acceptés) ; refusé, le curseur interdit le dépôt. ACaption est lue à chaque
/// survol (nil ou '' : légende de Windows)
procedure WUIEnableDrop(const AElement: IUIElement; const AAccept: TWUIDropAccept;
  const AOnDrop: TProc<TWUIDataContent>; const ACaption: TFunc<string>;
  const AAlive: IWUIAlive = nil); overload;

/// Source de glisser native : AElement peut être glissé ; AGetText donne le texte
/// transporté au début du glisser ('' : glisser refusé)
procedure WUIEnableDrag(const AElement: IUIElement; const AGetText: TFunc<string>;
  const AAlive: IWUIAlive = nil);

/// Presse-papiers de Windows (WinRT) : texte copié. AFlush : il reste disponible après
/// la fin du programme. False si le presse-papiers est occupé par une autre application
/// (rien n'est copié) ; le résultat peut être ignoré
function WUIClipboardSetText(const AText: string; AFlush: Boolean = True): Boolean;
/// Texte du presse-papiers ('' s'il n'en contient pas)
function WUIClipboardGetText: string;
/// Contenu du presse-papiers : texte, fichiers copiés dans l'Explorateur
function WUIClipboardContent: TWUIDataContent;
/// AProc est appelé (fil de l'interface) à chaque changement du presse-papiers, dans
/// n'importe quelle application ; nil : plus de notification
procedure WUIWatchClipboard(const AProc: TProc);

implementation

uses
  System.Classes, Winapi.Windows, Winapi.ApplicationModel.DataTransfer;

type
  TWUIDragHandler = class(TWUIProcHandler<IDragEventArgs>, DragEventHandler)
  public
    procedure Invoke(sender: IInspectable; e: IDragEventArgs); safecall;
  end;

  TWUIDragStartingHandler = class(TWUIProcHandler<IDragStartingEventArgs>,
    TypedEventHandler_2__IUIElement__IDragStartingEventArgs)
  public
    procedure Invoke(sender: IUIElement; args: IDragStartingEventArgs); safecall;
  end;

  /// Presse-papiers changé : levé sur un fil quelconque, d'où l'objet agile
  TWUIClipboardHandler = class(TInterfacedObject, EventHandler_1__IInspectable, IWUIAgileObject)
  public
    procedure Invoke(sender: IInspectable; args: IInspectable); safecall;
  end;

var
  GClipboardProc: TProc;
  GClipboardToken: EventRegistrationToken;
  GClipboardWatched: Boolean;

function TWUIDataContent.HasText: Boolean;
begin
  Result := Text <> '';
end;

function TWUIDataContent.HasFiles: Boolean;
begin
  Result := Files <> nil;
end;

procedure TWUIDragHandler.Invoke(sender: IInspectable; e: IDragEventArgs);
begin
  Fire(e);
end;

procedure TWUIDragStartingHandler.Invoke(sender: IUIElement; args: IDragStartingEventArgs);
begin
  Fire(args);
end;

procedure TWUIClipboardHandler.Invoke(sender: IInspectable; args: IInspectable);
begin
  // GClipboardProc lue sur le fil de l'interface : nil après WUIWatchClipboard(nil)
  // ou la finalisation, la notification est alors ignorée
  WUIQueueToMain(
    procedure
    begin
      if Assigned(GClipboardProc) then
        GClipboardProc();
    end);
end;

var
  // Identifiants des formats standard, lus une fois (DragOver est très fréquent)
  GFormatsRead: Boolean;
  GFmtStorageItems: string;
  GFmtText: string;

procedure ReadFormats;
begin
  if GFormatsRead then
    Exit;
  // HSTRING renvoyés par les propriétés statiques : libérés
  GFmtStorageItems := WUITakeHString(TStandardDataFormats.StorageItems);
  GFmtText := WUITakeHString(TStandardDataFormats.Text);
  GFormatsRead := True;
end;

function HasFormat(const AView: IDataPackageView; const AFormat: string): Boolean;
begin
  try
    Result := (AView <> nil) and (AFormat <> '') and AView.Contains(TWindowsString(AFormat));
  except
    Result := False;
  end;
end;

function ViewHasFiles(const AView: IDataPackageView): Boolean;
begin
  try
    ReadFormats;
  except
    Exit(False);
  end;
  Result := HasFormat(AView, GFmtStorageItems);
end;

function ViewHasText(const AView: IDataPackageView): Boolean;
begin
  try
    ReadFormats;
  except
    Exit(False);
  end;
  Result := HasFormat(AView, GFmtText);
end;

function WUIReadDataView(const AView: IDataPackageView): TWUIDataContent;
begin
  Result := Default(TWUIDataContent);
  if AView = nil then
    Exit;
  if ViewHasFiles(AView) then
    try
      var Op := AView.GetStorageItemsAsync;
      if WUIAwaitAsync(Op) then
      begin
        var Items := Op.GetResults;
        for var I := 0 to Integer(Items.Size) - 1 do
          Result.Files := Result.Files + [WUITakeHString(Items.GetAt(I).Path)];
      end;
    except
      // éléments illisibles : le texte seul
    end;
  if ViewHasText(AView) then
    try
      var Op := AView.GetTextAsync;
      if WUIAwaitAsync(Op) then
        Result.Text := WUITakeHString(Op.GetResults);
    except
      Result.Text := '';
    end;
end;

procedure WUIEnableDrop(const AElement: IUIElement; const AOnDrop: TProc<TWUIDataContent>;
  const ACaption: string; const AAlive: IWUIAlive);
var
  Caption: TFunc<string>;
  CaptionText: string;
begin
  Caption := nil;
  CaptionText := ACaption;
  if CaptionText <> '' then
    Caption :=
      function: string
      begin
        Result := CaptionText;
      end;
  WUIEnableDrop(AElement, nil, AOnDrop, Caption, AAlive);
end;

procedure WUIEnableDrop(const AElement: IUIElement; const AAccept: TWUIDropAccept;
  const AOnDrop: TProc<TWUIDataContent>; const ACaption: TFunc<string>;
  const AAlive: IWUIAlive);
begin
  if AElement = nil then
    Exit;
  AElement.AllowDrop := True;
  AElement.add_DragOver(TWUIDragHandler.Create(
    procedure(E: IDragEventArgs)
    begin
      var View := E.DataView;
      var Files := ViewHasFiles(View);
      var Text := ViewHasText(View);
      var Ok := Files or Text;
      if Ok and Assigned(AAccept) then
        Ok := AAccept(Files, Text);
      if Ok then
      begin
        E.AcceptedOperation := DataPackageOperation.Copy;
        var Cap := '';
        if Assigned(ACaption) then
          Cap := ACaption();
        if (Cap <> '') and (E.DragUIOverride <> nil) then
          E.DragUIOverride.Caption := TWindowsString(Cap);
      end
      else
        E.AcceptedOperation := DataPackageOperation.None;
      E.Handled := True;
    end, AAlive));
  AElement.add_Drop(TWUIDragHandler.Create(
    procedure(E: IDragEventArgs)
    begin
      E.Handled := True;
      // lecture asynchrone après le gestionnaire natif ; le report garde le
      // DataPackageView valide jusque-là
      var Deferral := E.GetDeferral;
      var View := E.DataView;
      // sans AAlive : le report doit toujours être terminé, même composant détruit
      WUIRunLater(
        procedure
        begin
          var Content := Default(TWUIDataContent);
          try
            if (AAlive = nil) or AAlive.IsAlive then
              Content := WUIReadDataView(View);
          finally
            Deferral.Complete;
          end;
          // WUIReadDataView pompe les messages : le composant a pu être détruit pendant
          if (AAlive <> nil) and not AAlive.IsAlive then
            Exit;
          if Assigned(AOnDrop) and (Content.HasText or Content.HasFiles) then
            AOnDrop(Content);
        end);
    end, AAlive));
end;

procedure WUIEnableDrag(const AElement: IUIElement; const AGetText: TFunc<string>;
  const AAlive: IWUIAlive);
begin
  if AElement = nil then
    Exit;
  AElement.CanDrag := True;
  AElement.add_DragStarting(TWUIDragStartingHandler.Create(
    procedure(E: IDragStartingEventArgs)
    begin
      var Text := '';
      if Assigned(AGetText) then
        Text := AGetText();
      if Text = '' then
      begin
        E.Cancel := True;
        Exit;
      end;
      E.Data.RequestedOperation := DataPackageOperation.Copy;
      E.Data.SetText(TWindowsString(Text));
    end, AAlive));
end;

function WUIClipboardSetText(const AText: string; AFlush: Boolean): Boolean;
begin
  var Package := TDataPackage.Create;
  Package.RequestedOperation := DataPackageOperation.Copy;
  Package.SetText(TWindowsString(AText));
  try
    TClipboard.SetContent(Package);
  except
    Exit(False);   // presse-papiers occupé par une autre application : rien n'est copié
  end;
  Result := True;
  if AFlush then
    try
      TClipboard.Flush;
    except
      // presse-papiers occupé : le contenu reste lié au programme
    end;
end;

function WUIClipboardContent: TWUIDataContent;
begin
  try
    Result := WUIReadDataView(TClipboard.GetContent);
  except
    Result := Default(TWUIDataContent);   // presse-papiers occupé par une autre application
  end;
end;

function WUIClipboardGetText: string;
begin
  Result := WUIClipboardContent.Text;
end;

procedure WUIWatchClipboard(const AProc: TProc);
begin
  GClipboardProc := AProc;
  if Assigned(AProc) and not GClipboardWatched then
  begin
    GClipboardToken := TClipboard.add_ContentChanged(TWUIClipboardHandler.Create);
    GClipboardWatched := True;
  end
  else if not Assigned(AProc) and GClipboardWatched then
  begin
    try
      TClipboard.remove_ContentChanged(GClipboardToken);
    except
      // WinRT déjà arrêté
    end;
    GClipboardWatched := False;
  end;
end;

initialization

finalization
  // plus aucune notification n'appelle l'application (closure peut-être déjà libérée)
  GClipboardProc := nil;
  // Désabonnement du presse-papiers (WinRT système, pas WinUI). Pas dans une DLL : sa
  // finalisation s'exécute dans DllMain, sous le verrou du chargeur, où aucun appel
  // WinRT ne doit être fait (voir WUIAbandonIslands) ; l'abonnement est alors abandonné
  // avec le processus, comme les autres références du kit
  if GClipboardWatched and not IsLibrary then
    try
      TClipboard.remove_ContentChanged(GClipboardToken);
    except
      // WinRT déjà arrêté : rien à faire
    end;
  GClipboardWatched := False;

end.
