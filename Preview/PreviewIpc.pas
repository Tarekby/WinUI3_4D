{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit PreviewIpc;

// Communication de l'aperçu XAML avec l'expert RAD Studio (ou l'hôte de test) et
// minuteurs de la fenêtre :
//  - fenêtre de communication (classe XamlPreviewIpc, enfant de la fenêtre WinUI) :
//    l'hôte la retrouve par sa classe et lui envoie WM_COPYDATA (codes : WinUI.Xaml.Ipc) ;
//  - crochet clavier (F12 relayée à l'IDE en mode incrusté) ;
//  - minuteur de scrutation (TPreviewWindow.Tick) et pause de frappe de l'éditeur XAML
//    (TPreviewWindow.FlushEdit).

interface

uses
  Winapi.Windows;

/// Crée la fenêtre de communication, enfant (invisible) de AParent
procedure CreateIpcWindow(AParent: HWND);

/// Mode incrusté : F12 tapée dans l'aperçu est relayée à ATarget (WM_WINUI_KEY)
procedure InstallKeyHook(ATarget: HWND);

/// Nouvelle fenêtre hôte (l'IDE déplace l'aperçu) : elle reçoit F12
procedure SetKeyTarget(ATarget: HWND);

/// F12 (AAlt = False) ou Alt+F12 relayée à l'hôte, comme une touche tapée dans l'aperçu
procedure RelayKey(AAlt: Boolean);

/// Minuteur de scrutation (300 ms) : TPreviewWindow.Tick
function StartTickTimer: UINT_PTR;

/// Pause de frappe de l'éditeur XAML : TPreviewWindow.FlushEdit après ADelay ms
/// (le minuteur précédent est remplacé)
procedure ScheduleEditFlush(ADelay: Cardinal);

/// Pause de frappe annulée
procedure CancelEditFlush;

/// Fermeture de la fenêtre : minuteur de frappe et crochet clavier retirés
procedure ShutdownIpc;

implementation

uses
  Winapi.Messages, System.SysUtils, System.Types, System.Math, WinUI.Interop, WinUI.Xaml.Ipc, WinUI.Xaml.CodeGen,
  PreviewWindow;

// Codes WM_COPYDATA échangés avec l'expert RAD Studio : WinUI.Xaml.Ipc

const
  QuickPrefix = 'quick:';   // COPYDATA_COMMAND « quick:Nom=Valeur » : propriété rapide
  ItemsPrefix = 'items:';   // COPYDATA_COMMAND « items:A|B|C » (« items:? » : saisie) : éléments d'une liste
  PickPrefix = 'pick:';     // COPYDATA_COMMAND « pick:Nom » (test) : clic au centre de l'élément nommé

var
  GContent: string;          // dernier texte reçu de l'IDE, pas encore rendu
  GContentQueued: Boolean;
  GKeyHook: HHOOK;
  GKeyTarget: HWND;
  GEditTimer: UINT_PTR;

// Crochet clavier du thread de l'aperçu (mode incrusté) : les touches tapées dans
// l'aperçu n'arrivent pas à l'IDE (autre processus), F12 lui est donc relayée
function KeyHookProc(Code: Integer; WP: WPARAM; LP: LPARAM): LRESULT; stdcall;
begin
  if (Code = HC_ACTION) and (WP = VK_F12) then
  begin
    if LP and (1 shl 31) = 0 then   // appui (pas relâchement)
      PostMessage(GKeyTarget, WM_WINUI_KEY, IfThen(LP and (1 shl 29) <> 0, 2, 1), 0);
    Exit(1);
  end;
  Result := CallNextHookEx(GKeyHook, Code, WP, LP);
end;

procedure TimerProc(Wnd: HWND; Msg: UINT; Id: UINT_PTR; Time: DWORD); stdcall;
begin
  try
    if Preview <> nil then
      Preview.Tick;
  except
    // un fichier verrouillé un instant par l'éditeur : nouvel essai au tour suivant
  end;
end;

// Fenêtre de communication de l'aperçu (classe XamlPreviewIpc, enfant de la
// fenêtre WinUI) : l'hôte la retrouve par sa classe et lui envoie WM_COPYDATA.
// Le traitement (chargement XAML) est différé pour ne pas bloquer l'IDE, qui
// attend la fin de SendMessage.
function IpcWndProc(Wnd: HWND; Msg: UINT; WP: WPARAM; LP: LPARAM): LRESULT; stdcall;
begin
  if (Msg = WM_COPYDATA) and (Preview <> nil) then
  begin
    var Kind: Integer;
    var Data: string;
    XamlIpcRead(LP, Kind, Data);
    // expéditeur : l'IDE qui héberge l'aperçu (même processus que la fenêtre hôte) ;
    // commandes de test seulement avec --test
    if not GTestMode and ((Preview.EmbedHost = 0) or not XamlIpcSameProcess(HWND(WP), Preview.EmbedHost) or
      XamlIpcIsTestCommand(Kind)) then
      Exit(0);
    // texte de l'éditeur : seul le plus récent est rendu (pas de retard à rattraper si
    // plusieurs arrivent pendant un rendu ; le plus récent porte la version et l'accusé
    // les plus récents)
    if Kind = COPYDATA_CONTENT then
    begin
      GContent := Data;
      if not GContentQueued then
      begin
        GContentQueued := True;
        WUIRunLater(
          procedure
          var
            Version, Ack: Cardinal;
            F, Text: string;
          begin
            GContentQueued := False;
            if (Preview <> nil) and XamlSyncParse(GContent, Version, Ack, F, Text) then
              Preview.RenderText(F, Text, Version, Ack);
          end);
      end;
      Exit(1);
    end;
    WUIRunLater(
      procedure
      begin
        if Preview = nil then
          Exit;   // aperçu fermé entre-temps
        case Kind of
          // (COPYDATA_CONTENT est traité plus haut : seul le plus récent est rendu)
          COPYDATA_OPEN:
            Preview.OpenFile(Data);
          COPYDATA_FOCUS:
            Preview.FocusPreview;
          COPYDATA_EVENT:
            Preview.GoToEvent(Data);
          COPYDATA_INSERT:
            Preview.InsertSnippet(Data);
          COPYDATA_DELETE:
            Preview.DeleteSelection;
          COPYDATA_COMMAND:
            begin
              // commandes de test « pick:Nom[|<balise/>] » (clic ou dépôt), « items:A|B|C »
              // (éléments d'une liste), « quick:Nom=Valeur » (propriété rapide du menu) ;
              // sinon rang de la commande
              if Data.StartsWith(PickPrefix) then
                Preview.TestPick(Data.Substring(Length(PickPrefix)))
              else if Data.StartsWith(ItemsPrefix) then
                Preview.TestItems(Data.Substring(Length(ItemsPrefix)))
              else if Data.StartsWith(QuickPrefix) then
              begin
                var NV := Data.Substring(Length(QuickPrefix)).Split(['='], 2);
                if Length(NV) = 2 then
                  Preview.TestQuick(NV[0], NV[1]);
              end
              else
              begin
                var C := StrToIntDef(Data, -1);
                if (C >= Ord(Low(TXamlElementCommand))) and (C <= Ord(High(TXamlElementCommand))) then
                  Preview.RunCommand(TXamlElementCommand(C));
              end;
            end;
          COPYDATA_RESIZE:
            begin
              var WH := Data.Split([';']);
              if Length(WH) = 2 then
                Preview.ResizeSelection(StrToFloatDef(WH[0], 0, TFormatSettings.Invariant),
                  StrToFloatDef(WH[1], 0, TFormatSettings.Invariant));
            end;
          COPYDATA_DROP:
            begin
              var P := Pos(#0, Data);
              var XY := Copy(Data, 1, P - 1).Split([';']);
              if (P > 0) and (Length(XY) = 2) then
                Preview.DropSnippetAt(TPointF.Create(StrToFloatDef(XY[0], 0, TFormatSettings.Invariant),
                  StrToFloatDef(XY[1], 0, TFormatSettings.Invariant)), Copy(Data, P + 1, MaxInt));
            end;
          COPYDATA_SCRIPT:
            Preview.EditorScript(Data);
          COPYDATA_LAYOUT:
            Preview.SetLayout(Data);
          COPYDATA_INSPECTOR:
            Preview.AttachInspector(HWND(StrToInt64Def(Data, 0)));
          COPYDATA_PALETTE:
            Preview.AttachPalette(HWND(StrToInt64Def(Data, 0)));
          COPYDATA_SETATTR:
            begin
              var NV := Data.Split([#0]);
              if Length(NV) = 2 then
                Preview.SetAttribute(NV[0], NV[1]);
            end;
          COPYDATA_POINT:
            begin
              var XY := Data.Split([';']);
              if Length(XY) = 2 then
                Preview.SelectAtPoint(TPointF.Create(StrToFloatDef(XY[0], 0, TFormatSettings.Invariant),
                  StrToFloatDef(XY[1], 0, TFormatSettings.Invariant)));
            end;
          COPYDATA_CARET:
            begin
              var Parts := Data.Split([';']);
              if Length(Parts) = 2 then
                Preview.SelectAtCaret(StrToIntDef(Parts[0], 0), StrToIntDef(Parts[1], 0));
            end;
          COPYDATA_STATE:
            Preview.ReportState;
        end;
      end);
    Exit(1);
  end;
  Result := DefWindowProc(Wnd, Msg, WP, LP);
end;

procedure CreateIpcWindow(AParent: HWND);
var
  WC: TWndClass;
begin
  FillChar(WC, SizeOf(WC), 0);
  WC.lpfnWndProc := @IpcWndProc;
  WC.hInstance := HInstance;
  WC.lpszClassName := IPC_CLASS;
  Winapi.Windows.RegisterClass(WC);
  // fenêtre enfant invisible, de taille nulle
  CreateWindowEx(0, IPC_CLASS, nil, WS_CHILD, 0, 0, 0, 0, AParent, 0, HInstance, nil);
end;

procedure InstallKeyHook(ATarget: HWND);
begin
  GKeyTarget := ATarget;
  GKeyHook := SetWindowsHookEx(WH_KEYBOARD, @KeyHookProc, 0, GetCurrentThreadId);
end;

procedure SetKeyTarget(ATarget: HWND);
begin
  GKeyTarget := ATarget;
end;

procedure RelayKey(AAlt: Boolean);
begin
  if GKeyTarget <> 0 then
    PostMessage(GKeyTarget, WM_WINUI_KEY, IfThen(AAlt, 2, 1), 0);
end;

function StartTickTimer: UINT_PTR;
begin
  Result := SetTimer(0, 0, 300, @TimerProc);
end;

// Pause de frappe dans l'éditeur XAML écoulée : rendu et envoi à l'IDE
procedure EditTimerProc(Wnd: HWND; Msg: UINT; Id: UINT_PTR; Time: DWORD); stdcall;
begin
  KillTimer(0, GEditTimer);
  GEditTimer := 0;
  try
    if Preview <> nil then
      Preview.FlushEdit;
  except
  end;
end;

procedure ScheduleEditFlush(ADelay: Cardinal);
begin
  if GEditTimer <> 0 then
    KillTimer(0, GEditTimer);
  GEditTimer := SetTimer(0, 0, ADelay, @EditTimerProc);
end;

procedure CancelEditFlush;
begin
  if GEditTimer <> 0 then
  begin
    KillTimer(0, GEditTimer);
    GEditTimer := 0;
  end;
end;

procedure ShutdownIpc;
begin
  CancelEditFlush;
  if GKeyHook <> 0 then
    UnhookWindowsHookEx(GKeyHook);
  GKeyHook := 0;
end;

end.
