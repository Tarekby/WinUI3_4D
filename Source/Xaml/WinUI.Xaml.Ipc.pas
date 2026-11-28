{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Ipc;

// Communication entre l'expert de RAD Studio et l'aperçu (XamlPreview.exe, autre
// processus) : WM_COPYDATA vers la fenêtre « XamlPreviewIpc » de l'aperçu (codes
// COPYDATA_*) et vers une fenêtre de l'IDE (codes HOST_*). Partagé par les deux côtés :
// mêmes codes, envoi avec délai maximal (un côté figé ne bloque pas l'autre), contrôle
// de l'expéditeur. Sans VCL ni WinRT.
//
// Synchronisation versionnée du texte XAML (TXamlSyncAuthority, TXamlSyncFollower)
// ------------------------------------------------------------------------------
// Un texte partagé entre deux côtés : celui qui fait foi (« autorité ») et l'autre
// (« suiveur »). Trois canaux l'utilisent :
//   - IDE (tampon du .xaml, autorité) <-> aperçu (suiveur) : COPYDATA_CONTENT et
//     HOST_SETTEXT ;
//   - hôte (autorité) <-> Monaco (suiveur, winuixaml.js) : xk.setText et message 'text',
//     dans l'aperçu (PreviewEditor) comme dans l'onglet Conception (WinUI.Xaml.IDE.Editor).
// Règles :
//   - chaque envoi de l'autorité porte une nouvelle version V et l'accusé A = dernière
//     version du suiveur qu'elle a traitée (Resolve) ;
//   - chaque envoi du suiveur porte sa version locale L (+1 à chaque modification
//     envoyée) et sa base B = dernière version de l'autorité qu'il a appliquée ;
//   - le suiveur n'applique un texte de l'autorité que si A >= L : sinon l'autorité n'a
//     pas encore vu sa dernière modification (frappe en cours), le texte est dépassé et
//     ignoré ; elle répondra après l'avoir traitée. L'écho d'un texte envoyé est donc
//     reconnu par sa version, sans fenêtre de temps ;
//   - l'autorité confronte le texte reçu à son texte actuel : base B inchangée -> repris
//     tel quel ; texte modifié entre-temps -> fusion à trois voies (XamlMergeEdit) depuis
//     la base (texte de la version B, ou dernier texte reçu du suiveur s'il n'a rien
//     appliqué depuis) ; chevauchement ou base inconnue -> le texte de l'autorité gagne.
//     Elle répond toujours (accusé), même sans changement.
// Format des messages COPYDATA_CONTENT et HOST_SETTEXT :
//   '@' V ';' A #0 fichier #0 texte   (V, A en décimal ; le fichier sert de clé : un texte
//   d'un autre fichier n'est jamais fusionné). L'ancien format « fichier#0texte » (sans
//   '@') reste lu : version 0, appliqué sans contrôle. L'expert et XamlPreview.exe sont
//   toujours déployés ensemble.
// Côté Monaco : xk.setText(texte, V, A, forcer) ; message { type: 'text', text, ver: L,
// base: B }. 'forcer' (autre fichier chargé) applique le texte quoi qu'il arrive.

interface

uses
  Winapi.Windows, Winapi.Messages;

const
  IPC_CLASS = 'XamlPreviewIpc';   // fenêtre de communication de l'aperçu

  // vers l'aperçu
  COPYDATA_OPEN = 1;      // chemin d'un fichier .xaml
  COPYDATA_CONTENT = 2;   // '@'version;accusé#0chemin#0texte : contenu du tampon de l'IDE (non enregistré)
  COPYDATA_FOCUS = 3;     // donner le focus à l'aperçu (Alt+F12 depuis le XAML)
  COPYDATA_CARET = 4;     // ligne;colonne du curseur de l'éditeur
  COPYDATA_INSPECTOR = 7; // HWND : inspecteur dans une fenêtre à part, incrustée dans cette fenêtre
  COPYDATA_LAYOUT = 8;    // 'design' (onglet Conception) ou 'preview' (fenêtre Aperçu XAML)
  COPYDATA_PALETTE = 16;  // HWND : palette dans une fenêtre à part, incrustée dans cette fenêtre
  // vers l'aperçu, tests automatisés seulement (aperçu lancé avec --test)
  COPYDATA_POINT = 5;     // x;y : clic de sélection simulé
  COPYDATA_SETATTR = 6;   // nom#0valeur : comme une saisie dans l'inspecteur
  COPYDATA_SCRIPT = 9;    // JavaScript exécuté dans l'éditeur XAML
  COPYDATA_EVENT = 10;    // événement de l'élément sélectionné, vide : par défaut
  COPYDATA_INSERT = 11;   // XAML ajouté comme un double-clic dans la palette
  COPYDATA_DROP = 12;     // x;y#0XAML : dépôt au point, XAML vide : élément sélectionné
  COPYDATA_RESIZE = 13;   // largeur;hauteur de l'élément sélectionné
  COPYDATA_DELETE = 14;   // Suppr sur l'élément sélectionné
  COPYDATA_STATE = 15;    // état de la synchronisation, réponse HOST_STATE
  COPYDATA_COMMAND = 17;  // rang de TXamlElementCommand (couper, coller…) sur l'élément sélectionné,
                          // ou « quick:Nom=Valeur » : propriété rapide du menu

  // vers l'IDE
  HOST_SELECT = 10;       // ligne;colonne;ligne;colonne : balise de l'élément cliqué
  HOST_SETATTR = 11;      // ligne;colonne#0attribut#0valeur (vide : retirer)
  HOST_SETTEXT = 12;      // '@'version;base#0fichier#0texte : nouveau texte XAML (éditeur, conception)
  HOST_SAVE = 13;         // fichier : Ctrl+S dans l'éditeur XAML de l'aperçu
  HOST_VIEWMODE = 14;     // mode;côte-à-côte : vue choisie (onglet Conception)
  HOST_ERROR = 15;        // ligne;colonne#0message, ou 0 : erreur à souligner
  HOST_EVENT = 16;        // ligne;colonne#0événement : gestionnaire à créer ou ouvrir
  // vers l'hôte de test (aperçu lancé avec --test), réponse à COPYDATA_STATE :
  // version IDE appliquée;version locale;frappe en attente#0dernier texte#0texte de l'éditeur
  HOST_STATE = 17;

  /// Posté à l'hôte quand F12 est pressée dans l'aperçu : WParam 1 = F12, 2 = Alt+F12
  WM_WINUI_KEY = WM_APP + $58;
  /// Posté à l'hôte après chaque rendu : WParam = durée du rendu en ms (l'IDE règle
  /// sa pause de frappe dessus) ; posté, il ne bloque jamais l'aperçu
  WM_WINUI_RENDER = WM_APP + $59;

type
  /// Côté qui fait foi d'un texte partagé (voir l'en-tête) : versionne ses envois et
  /// confronte les textes du suiveur à son texte actuel
  TXamlSyncAuthority = class
  private
    const
      HistorySize = 32;
    type
      TEntry = record
        Version: Cardinal;
        Key, Text: string;
      end;
    var
      FVersion: Cardinal;         // dernière version envoyée
      FHistory: array[0..HistorySize - 1] of TEntry;
      FPeerVersion: Cardinal;     // dernière version du suiveur traitée
      FPeerBase: Cardinal;        // sa base
      FPeerKey, FPeerText: string;
      FAcked: Cardinal;           // accusé porté par le dernier envoi
      FLastKey, FLastText: string;
    function Find(AVersion: Cardinal; const AKey: string; out AText: string): Boolean;
  public
    /// Nouvel envoi de AText (fichier AKey) : sa version ; AAck reçoit l'accusé à joindre
    function Outgoing(const AKey, AText: string; out AAck: Cardinal): Cardinal;
    /// Texte AText du suiveur (sa version AVersion, fondé sur ma version ABase) face à
    /// mon texte actuel ACurrent : texte à garder (ACurrent lui-même si rien ne change
    /// ou si l'autorité gagne). AVersion = 0 (ancien format) : AText
    function Resolve(AVersion, ABase: Cardinal; const AKey, AText, ACurrent: string): string;
    /// True si le suiveur attend un accusé (version traitée pas encore annoncée)
    function AckPending: Boolean;
    /// True si AText (fins de ligne comprises) est le dernier texte envoyé pour AKey
    function IsLastSent(const AKey, AText: string): Boolean;
    /// Nouveau suiveur (processus relancé) : son état est oublié
    procedure ResetPeer;
    property PeerVersion: Cardinal read FPeerVersion;
    property Version: Cardinal read FVersion;
  end;

  /// Côté qui suit (voir l'en-tête)
  TXamlSyncFollower = record
    /// Dernière version de l'autorité appliquée : base des envois
    HostVersion: Cardinal;
    /// Dernière version locale envoyée (jamais réutilisée)
    LocalVersion: Cardinal;
    /// Accusé attendu de l'autorité : dernière version locale bien remise
    Required: Cardinal;
    /// Texte de l'autorité (version AVersion, accusé AAck) : True s'il faut l'appliquer
    /// (il tient compte de tous mes envois) ; AVersion = 0 (ancien format) : toujours
    function Accept(AVersion, AAck: Cardinal): Boolean;
    /// Version d'un nouvel envoi
    function Next: Cardinal;
    /// L'envoi de la version Next n'est pas parvenu (refusé, délai dépassé) : son accusé
    /// n'est plus attendu
    procedure Undo;
  private
    PrevRequired: Cardinal;
  end;

/// Message versionné COPYDATA_CONTENT ou HOST_SETTEXT
function XamlSyncFormat(AVersion, AAck: Cardinal; const AFile, AText: string): string;

/// Lit un message COPYDATA_CONTENT ou HOST_SETTEXT ; ancien format (fichier#0texte) :
/// AVersion = AAck = 0. False si le message est mal formé
function XamlSyncParse(const AData: string; out AVersion, AAck: Cardinal; out AFile, AText: string): Boolean;

/// Fusion à trois voies : modification ABase -> AMine reportée sur ABase -> ACurrent dans
/// AResult ; False si elles se chevauchent (un texte vide est un résultat valable)
function XamlMergeEdit(const ABase, AMine, ACurrent: string; out AResult: string): Boolean;

/// Fins de ligne LF (Monaco, l'aperçu et le tampon de l'IDE n'ont pas toujours les mêmes)
function XamlNormEol(const AText: string): string;

/// Envoie AData (code AKind) à ATarget de la part de AFrom (WParam) ; False si la
/// fenêtre n'existe pas, ne répond pas dans ATimeout ms ou refuse le message (réponse 0)
function XamlIpcSend(ATarget, AFrom: HWND; AKind: Integer; const AData: string;
  ATimeout: Cardinal = 1000): Boolean;

/// Code et texte d'un WM_COPYDATA reçu (LParam)
procedure XamlIpcRead(ALParam: LPARAM; out AKind: Integer; out AData: string);

/// True si les deux fenêtres appartiennent au même processus (contrôle de l'expéditeur)
function XamlIpcSameProcess(A, B: HWND): Boolean;

/// Code réservé aux tests automatisés
function XamlIpcIsTestCommand(AKind: Integer): Boolean;

/// Texte du presse-papiers ('' s'il n'en contient pas) ; AOwner : fenêtre qui l'ouvre
function XamlClipboardText(AOwner: HWND): string;

/// AText dans le presse-papiers (fins de ligne CRLF) ; False s'il est indisponible
function XamlSetClipboardText(AOwner: HWND; const AText: string): Boolean;

implementation

uses
  System.SysUtils;

function XamlNormEol(const AText: string): string;
begin
  Result := AText.Replace(#13#10, #10);
end;

// Partie de ABase remplacée pour obtenir AText : [AStart, AEnd) (0-based) et son texte
procedure DiffSpan(const ABase, AText: string; out AStart, AEnd: Integer; out AMiddle: string);
begin
  AStart := 0;
  while (AStart < Length(ABase)) and (AStart < Length(AText)) and (ABase[AStart + 1] = AText[AStart + 1]) do
    Inc(AStart);
  var EB := Length(ABase);
  var ET := Length(AText);
  while (EB > AStart) and (ET > AStart) and (ABase[EB] = AText[ET]) do
  begin
    Dec(EB);
    Dec(ET);
  end;
  AEnd := EB;
  AMiddle := Copy(AText, AStart + 1, ET - AStart);
end;

function XamlMergeEdit(const ABase, AMine, ACurrent: string; out AResult: string): Boolean;
var
  MS, ME, CS, CE: Integer;
  MT, CT: string;
begin
  DiffSpan(ABase, AMine, MS, ME, MT);
  DiffSpan(ABase, ACurrent, CS, CE, CT);
  Result := True;
  if ME <= CS then
    AResult := Copy(ABase, 1, MS) + MT + Copy(ABase, ME + 1, CS - ME) + CT + Copy(ABase, CE + 1, MaxInt)
  else if CE <= MS then
    AResult := Copy(ABase, 1, CS) + CT + Copy(ABase, CE + 1, MS - CE) + MT + Copy(ABase, ME + 1, MaxInt)
  else
  begin
    AResult := '';
    Result := False;
  end;
end;

function XamlSyncFormat(AVersion, AAck: Cardinal; const AFile, AText: string): string;
begin
  Result := '@' + UIntToStr(AVersion) + ';' + UIntToStr(AAck) + #0 + AFile + #0 + AText;
end;

function XamlSyncParse(const AData: string; out AVersion, AAck: Cardinal; out AFile, AText: string): Boolean;
begin
  AVersion := 0;
  AAck := 0;
  AFile := '';
  AText := '';
  var Head := '';
  var Rest := AData;
  if AData.StartsWith('@') then
  begin
    var P := Pos(#0, AData);
    if P = 0 then
      Exit(False);
    Head := Copy(AData, 2, P - 2);
    Rest := Copy(AData, P + 1, MaxInt);
    var Parts := Head.Split([';']);
    if Length(Parts) <> 2 then
      Exit(False);
    AVersion := Cardinal(StrToInt64Def(Parts[0], 0));
    AAck := Cardinal(StrToInt64Def(Parts[1], 0));
  end;
  var P := Pos(#0, Rest);
  if P = 0 then
    Exit(False);
  AFile := Copy(Rest, 1, P - 1);
  AText := Copy(Rest, P + 1, MaxInt);
  Result := True;
end;

{ TXamlSyncAuthority }

function TXamlSyncAuthority.Find(AVersion: Cardinal; const AKey: string; out AText: string): Boolean;
begin
  AText := '';
  if AVersion = 0 then
    Exit(False);
  var E := FHistory[AVersion mod HistorySize];
  Result := (E.Version = AVersion) and SameText(E.Key, AKey);
  if Result then
    AText := E.Text;
end;

function TXamlSyncAuthority.Outgoing(const AKey, AText: string; out AAck: Cardinal): Cardinal;
begin
  Inc(FVersion);
  if FVersion = 0 then
    FVersion := 1;   // jamais 0 (ancien format)
  FHistory[FVersion mod HistorySize].Version := FVersion;
  FHistory[FVersion mod HistorySize].Key := AKey;
  FHistory[FVersion mod HistorySize].Text := AText;
  FLastKey := AKey;
  FLastText := AText;
  FAcked := FPeerVersion;
  AAck := FPeerVersion;
  Result := FVersion;
end;

function TXamlSyncAuthority.Resolve(AVersion, ABase: Cardinal; const AKey, AText, ACurrent: string): string;
var
  Base: string;
begin
  if AVersion = 0 then
    Exit(AText);
  // message plus ancien qu'un message déjà traité (ne devrait pas arriver) : ignoré
  if AVersion <= FPeerVersion then
    Exit(ACurrent);
  // base du texte reçu : le dernier texte du suiveur s'il n'a rien appliqué depuis (sa
  // frappe continue de celui-là), sinon le texte de la version ABase
  var HasBase := False;
  if (FPeerVersion > 0) and (ABase = FPeerBase) and SameText(AKey, FPeerKey) then
  begin
    Base := FPeerText;
    HasBase := True;
  end
  else if Find(ABase, AKey, Base) then
    HasBase := True
  else if (ABase = 0) and (FVersion = 0) then
  begin
    // rien encore envoyé : le texte reçu part du texte actuel
    Base := ACurrent;
    HasBase := True;
  end;
  FPeerVersion := AVersion;
  FPeerBase := ABase;
  FPeerKey := AKey;
  FPeerText := AText;
  if not HasBase then
    Exit(ACurrent);   // base inconnue (autre fichier, trop ancienne) : l'autorité gagne
  var B := XamlNormEol(Base);
  var M := XamlNormEol(AText);
  var C := XamlNormEol(ACurrent);
  if (M = C) or (M = B) then
    Exit(ACurrent);   // rien de nouveau
  if C = B then
    Exit(AText);      // rien n'a changé ici depuis la base : le texte reçu est repris
  if not XamlMergeEdit(B, M, C, Result) then
    Result := ACurrent;   // modifications au même endroit : l'autorité gagne
end;

function TXamlSyncAuthority.AckPending: Boolean;
begin
  Result := FAcked <> FPeerVersion;
end;

function TXamlSyncAuthority.IsLastSent(const AKey, AText: string): Boolean;
begin
  Result := (FVersion > 0) and SameText(AKey, FLastKey) and (AText = FLastText);
end;

procedure TXamlSyncAuthority.ResetPeer;
begin
  FPeerVersion := 0;
  FPeerBase := 0;
  FPeerKey := '';
  FPeerText := '';
  FAcked := 0;
end;

{ TXamlSyncFollower }

function TXamlSyncFollower.Accept(AVersion, AAck: Cardinal): Boolean;
begin
  if AVersion = 0 then
    Exit(True);
  // l'autorité n'a pas encore traité ma dernière modification : texte dépassé
  if AAck < Required then
    Exit(False);
  HostVersion := AVersion;
  Result := True;
end;

function TXamlSyncFollower.Next: Cardinal;
begin
  PrevRequired := Required;
  Inc(LocalVersion);
  Required := LocalVersion;
  Result := LocalVersion;
end;

procedure TXamlSyncFollower.Undo;
begin
  Required := PrevRequired;
end;

function XamlIpcSend(ATarget, AFrom: HWND; AKind: Integer; const AData: string; ATimeout: Cardinal): Boolean;
var
  CDS: TCopyDataStruct;
  Res: DWORD_PTR;
begin
  if (ATarget = 0) or not IsWindow(ATarget) then
    Exit(False);
  CDS.dwData := AKind;
  CDS.cbData := Length(AData) * SizeOf(Char);
  CDS.lpData := PChar(AData);
  Res := 0;
  Result := (SendMessageTimeout(ATarget, WM_COPYDATA, WPARAM(AFrom), LPARAM(@CDS),
    SMTO_ABORTIFHUNG or SMTO_NORMAL, ATimeout, @Res) <> 0) and (Res <> 0);
end;

procedure XamlIpcRead(ALParam: LPARAM; out AKind: Integer; out AData: string);
begin
  var CDS := PCopyDataStruct(ALParam);
  AKind := Integer(CDS.dwData);
  SetString(AData, PChar(CDS.lpData), CDS.cbData div SizeOf(Char));
end;

function XamlIpcSameProcess(A, B: HWND): Boolean;
var
  PA, PB: DWORD;
begin
  PA := 0;
  PB := 0;
  Result := (A <> 0) and (B <> 0) and (GetWindowThreadProcessId(A, PA) <> 0) and
    (GetWindowThreadProcessId(B, PB) <> 0) and (PA = PB);
end;

function XamlIpcIsTestCommand(AKind: Integer): Boolean;
begin
  Result := AKind in [COPYDATA_POINT, COPYDATA_SETATTR, COPYDATA_SCRIPT, COPYDATA_EVENT, COPYDATA_INSERT,
    COPYDATA_DROP, COPYDATA_RESIZE, COPYDATA_DELETE, COPYDATA_STATE, COPYDATA_COMMAND];
end;

// presse-papiers tenu par une autre application : quelques essais
function OpenClip(AOwner: HWND): Boolean;
begin
  for var I := 1 to 5 do
  begin
    if OpenClipboard(AOwner) then
      Exit(True);
    Sleep(20);
  end;
  Result := False;
end;

function XamlClipboardText(AOwner: HWND): string;
begin
  Result := '';
  if not IsClipboardFormatAvailable(CF_UNICODETEXT) or not OpenClip(AOwner) then
    Exit;
  try
    var H := GetClipboardData(CF_UNICODETEXT);
    if H = 0 then
      Exit;
    var P := GlobalLock(H);
    if P <> nil then
      try
        Result := PChar(P);
      finally
        GlobalUnlock(H);
      end;
  finally
    CloseClipboard;
  end;
end;

function XamlSetClipboardText(AOwner: HWND; const AText: string): Boolean;
begin
  Result := False;
  var S := AText.Replace(#13#10, #10).Replace(#10, #13#10);
  if not OpenClip(AOwner) then
    Exit;
  try
    EmptyClipboard;
    var Size := (Length(S) + 1) * SizeOf(Char);
    var H := GlobalAlloc(GMEM_MOVEABLE, Size);
    if H = 0 then
      Exit;
    var P := GlobalLock(H);
    if P = nil then
    begin
      GlobalFree(H);
      Exit;
    end;
    Move(PChar(S)^, P^, Size);
    GlobalUnlock(H);
    // le presse-papiers possède la mémoire dès que SetClipboardData réussit
    if SetClipboardData(CF_UNICODETEXT, H) = 0 then
      GlobalFree(H)
    else
      Result := True;
  finally
    CloseClipboard;
  end;
end;

end.
