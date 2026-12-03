{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE.Design;

// Expert WinUI for Delphi : lien entre l'éditeur et l'aperçu (mode conception).
//  - Clic sur un élément de l'aperçu (mode Sélection) : le .xaml passe au premier
//    plan et le curseur se place sur la balise de l'élément.
//  - Curseur déplacé dans le .xaml : l'aperçu sélectionne l'élément qui le contient.
//  - Valeur modifiée dans l'inspecteur de l'aperçu : l'attribut est écrit dans le
//    tampon de l'éditeur (une modification annulable), puis l'aperçu est rafraîchi.
//  - x:Name renommé (frappe ou inspecteur) : le champ du code-behind suit, comme le
//    champ d'un composant renommé dans une fiche VCL.

interface

procedure Register;

implementation

uses
  System.SysUtils, System.Classes, System.RegularExpressions, System.Generics.Collections, Vcl.ExtCtrls, Vcl.Controls,
  ToolsAPI, WinUI.Xaml.IDE,
  WinUI.Xaml.IDE.Code, WinUI.Xaml.CodeGen, WinUI.Xaml.Loader, WinUI.Xaml.IDE.Editor, WinUI.Xaml.IDE.Buffer, WinUI.Xaml.Lang,
  WinUI.Xaml.Ipc;

const
  sEventHandler: TXamlText = (EN: 'event %s -> %s'; FR: 'événement %s -> %s';
    DE: 'Ereignis %s -> %s'; JA: 'イベント %s -> %s');

const
  // codes échangés avec l'aperçu : WinUI.Xaml.Ipc
  CaretInterval = 60;     // ms entre deux relevés du curseur (relevé peu coûteux)

type
  /// Suit le curseur de l'éditeur (pas de notification de l'IDE pour cela)
  TCaretWatcher = class
  private
    FTimer: TTimer;
    FFile: string;
    FLine, FCol: Integer;
    procedure Tick(Sender: TObject);
  public
    constructor Create;
    destructor Destroy; override;
    /// Position connue de l'aperçu (pas de renvoi)
    procedure Known(const AFile: string; ALine, ACol: Integer);
  end;

var
  GCaret: TCaretWatcher;
  // Onglet Conception : sélection de l'aperçu arrivée quand le .xaml n'avait pas de vue
  // d'éditeur (ouvert sans onglet) ; appliquée dès qu'il en a une (Alt+F12, onglet cliqué)
  GPendingSelect: string;
  GPendingFile: string;

// Vue du .xaml de l'aperçu : la vue de premier plan, sinon le fichier est ouvert
function PreviewView(AActivate: Boolean): IOTAEditView;
begin
  Result := nil;
  var F := XamlPreviewFile;
  if F = '' then
    Exit;
  // onglet Conception affiché : la vue du code est mise à jour sans être montrée
  if XamlPreviewInDesignTab then
  begin
    var Editor := XamlFindSourceEditor(F);
    if (Editor <> nil) and (Editor.EditViewCount > 0) then
      Result := Editor.EditViews[0];
    Exit;
  end;
  var Services := BorlandIDEServices as IOTAEditorServices;
  var Top := Services.TopView;
  if (Top <> nil) and (Top.Buffer <> nil) and SameText(Top.Buffer.FileName, F) then
    Exit(Top);
  if not AActivate then
    Exit;
  (BorlandIDEServices as IOTAActionServices).OpenFile(F);
  Top := Services.TopView;
  if (Top <> nil) and (Top.Buffer <> nil) and SameText(Top.Buffer.FileName, F) then
    Result := Top;
end;

// Position (1-based) dans le texte d'une ligne et d'une colonne (caractères)
function OffsetOf(const AText: string; ALine, ACol: Integer): Integer;
begin
  Result := 1;
  for var L := 2 to ALine do
  begin
    var P := AText.IndexOf(#10, Result - 1);
    if P < 0 then
      Exit(0);
    Result := P + 2;
  end;
  Inc(Result, ACol - 1);
end;

// TOTACharPos.CharIndex : index (0-based) dans la ligne du tampon, qui est en UTF-8 ;
// c'est un nombre d'octets (CharPosToPos donne un décalage en octets, voir
// WinUI.Xaml.IDE.Insight), alors que l'aperçu compte en caractères UTF-16. Les deux
// conversions lisent le début de la ligne dans le tampon.

// Octets UTF-8 (au plus AMax) du début de la ligne ALine du tampon de AView, sans la fin de ligne
function LineBytes(const AView: IOTAEditView; ALine, AMax: Integer): TBytes;
var
  CharPos: TOTACharPos;
begin
  Result := nil;
  if AMax <= 0 then
    Exit;
  CharPos.Line := ALine;
  CharPos.CharIndex := 0;
  var Start := AView.CharPosToPos(CharPos);
  if Start < 0 then
    Exit;
  SetLength(Result, AMax);
  var Reader := AView.Buffer.CreateReader;
  var Read := Reader.GetText(Start, PAnsiChar(@Result[0]), AMax);
  if Read < 0 then
    Read := 0;
  SetLength(Result, Read);
  for var I := 0 to High(Result) do
    if (Result[I] = 10) or (Result[I] = 13) then
    begin
      SetLength(Result, I);
      Break;
    end;
end;

// Colonne en caractères (1-based) -> CharIndex (octets, 0-based) de la ligne ALine
function CharIndexOf(const AView: IOTAEditView; ALine, ACol: Integer): Integer;
begin
  if ACol <= 1 then
    Exit(0);
  // un caractère UTF-16 fait au plus 3 octets UTF-8 (une paire de substitution : 4 pour 2)
  var S := TEncoding.UTF8.GetString(LineBytes(AView, ALine, (ACol - 1) * 3 + 3));
  Result := TEncoding.UTF8.GetByteCount(Copy(S, 1, ACol - 1));
  // au-delà de la fin de la ligne : colonnes virtuelles gardées
  if ACol - 1 > Length(S) then
    Inc(Result, ACol - 1 - Length(S));
end;

// CharIndex (octets, 0-based) -> colonne en caractères (1-based) de la ligne ALine
function ColumnOf(const AView: IOTAEditView; ALine, ACharIndex: Integer): Integer;
begin
  if ACharIndex <= 0 then
    Exit(1);
  var Bytes := LineBytes(AView, ALine, ACharIndex);
  Result := Length(TEncoding.UTF8.GetString(Bytes)) + 1;
  if ACharIndex > Length(Bytes) then
    Inc(Result, ACharIndex - Length(Bytes));
end;

// Clic dans l'aperçu : curseur sur le nom de la balise
procedure SelectInEditor(const AData: string);
var
  CharPos: TOTACharPos;
  EditPos: TOTAEditPos;
begin
  // « ligne;colonne » de « < », puis « ;ligne;colonne » de la fin de la balise ouvrante
  var Parts := AData.Split([';']);
  if Length(Parts) < 2 then
    Exit;
  // onglet Conception : la balise est sélectionnée dans son volet XAML
  if XamlPreviewInDesignTab and (GActiveCodePane <> nil) and (Length(Parts) = 4) then
    GActiveCodePane.Reveal(StrToIntDef(Parts[0], 1), StrToIntDef(Parts[1], 1), StrToIntDef(Parts[2], 1),
      StrToIntDef(Parts[3], 1));
  var View := PreviewView(True);
  if View = nil then
  begin
    if XamlPreviewInDesignTab then
    begin
      GPendingSelect := AData;
      GPendingFile := XamlPreviewFile;
    end;
    Exit;
  end;
  GPendingSelect := '';
  // colonne en caractères -> octets de la ligne -> colonne de l'éditeur (tabulations développées)
  CharPos.Line := StrToIntDef(Parts[0], 1);
  var Col := StrToIntDef(Parts[1], 1) + 1;   // après « < » : sur le nom de la balise
  CharPos.CharIndex := CharIndexOf(View, CharPos.Line, Col);
  View.ConvertPos(False, EditPos, CharPos);
  View.CursorPos := EditPos;
  View.MoveViewToCursor;
  View.Paint;
  GCaret.Known(View.Buffer.FileName, CharPos.Line, Col);
end;

// Nom (tel qu'écrit) de la balise qui commence à AStart (« < »), lu par l'analyseur
// commun (XamlParseTag) ; vide si ce n'est pas une balise complète. Les positions
// viennent de l'aperçu, qui a analysé le même texte : la balise y est complète
function TagNameAt(const AText: string; AStart: Integer): string;
var
  Tag: TXamlTag;
begin
  Result := '';
  if XamlParseTag(AText, AStart, Tag) then
    Result := Tag.Name;
end;

// Position « ligne;colonne[;balise] » de l'aperçu dans le texte actuel : 0 si elle ne
// vaut plus (texte modifié depuis le rendu, autre balise à cet endroit)
function TagOffset(const AText, APos: string): Integer;
begin
  Result := 0;
  var P := APos.Split([';']);
  if Length(P) < 2 then
    Exit;
  var Start := OffsetOf(AText, StrToIntDef(P[0], 0), StrToIntDef(P[1], 0));
  if (Start < 1) or (Start > Length(AText)) or (AText[Start] <> '<') then
    Exit;
  if (Length(P) >= 3) and (P[2] <> '') then
  begin
    if TagNameAt(AText, Start) <> P[2] then
      Exit;
  end;
  Result := Start;
end;

// Inspecteur : attribut écrit dans le tampon (annulable), aperçu rafraîchi aussitôt
procedure SetAttribute(const AData: string);
var
  Edit: TXamlTextEdit;
begin
  var Parts := AData.Split([#0]);
  if Length(Parts) <> 3 then
    Exit;
  var F := XamlPreviewFile;
  // texte de l'éditeur pas encore rendu par l'aperçu : ses positions ne valent plus
  if (F = '') or XamlPreviewTextPending then
    Exit;
  var Editor := XamlFindSourceEditor(F, True);
  if Editor = nil then
    Exit;
  var Text := XamlReaderText(Editor.CreateReader);
  var Start := TagOffset(Text, Parts[0]);
  if (Start < 1) or not XamlSetAttribute(Text, Start, Parts[1], Parts[2], Edit) then
    Exit;
  if XamlApplyEdits(Editor, Text, [Edit]) then
    XamlPreviewShowText(F, XamlReaderText(Editor.CreateReader));
end;

// Texte modifié dans l'aperçu (glisser-déposer, poignées, Suppr, menu de l'élément),
// versionné (WinUI.Xaml.Ipc) : confronté au tampon, qui a pu changer depuis le texte
// dont l'aperçu est parti (frappe dans l'IDE) -> repris, fusionné, ou le tampon gagne.
// L'aperçu reçoit toujours une réponse (accusé, avec le texte du tampon)
procedure SetXamlText(const AData: string);
var
  Version, Base: Cardinal;
  F, Text: string;
begin
  if not XamlSyncParse(AData, Version, Base, F, Text) then
    Exit;
  try
    var Editor := XamlFindSourceEditor(F, True);
    if Editor = nil then
      Exit;
    var Current := XamlReaderText(Editor.CreateReader);
    var Target := XamlPreviewResolveText(Version, Base, F, Text, Current);
    // écrit dans le tampon : le texte repart vers l'aperçu (XamlPreviewShowText), accusé compris
    if XamlNormEol(Target) <> XamlNormEol(Current) then
      XamlApplyText(F, Target);
    if XamlPreviewAckPending then
      XamlPreviewShowText(F, XamlReaderText(Editor.CreateReader));
  finally
    // fichier introuvable ou erreur : l'accusé part quand même
    if XamlPreviewAckPending then
      XamlPreviewResendText;
  end;
end;

// Curseur dans le corps de la méthode AMethod du .pas (onglet Code, focus clavier)
procedure GoToMethod(const APas, AMethod: string);
var
  EditPos: TOTAEditPos;
begin
  ShowXamlCode(APas);
  var Editor := XamlFindSourceEditor(APas);
  if Editor = nil then
    Exit;
  Editor.Show;
  if Editor.EditViewCount = 0 then
    Exit;
  var Text := XamlBufferText(APas);
  var M := TRegEx.Match(Text, '^\s*procedure\s+\w+\.' + TRegEx.Escape(AMethod) + '\b', [roMultiLine, roIgnoreCase]);
  if not M.Success then
    Exit;
  // ligne qui suit le « begin » de la méthode
  var B := TRegEx.Match(Copy(Text, M.Index, MaxInt), '\bbegin\b', [roIgnoreCase]);
  var Offset := M.Index;
  if B.Success then
    Offset := M.Index + B.Index - 1;
  var Line := 1;
  for var I := 1 to Offset - 1 do
    if Text[I] = #10 then
      Inc(Line);
  var View := Editor.EditViews[0];
  EditPos.Line := Line + 1;
  EditPos.Col := 3;
  View.CursorPos := EditPos;
  View.MoveViewToCursor;
  View.Paint;
  // focus clavier à l'éditeur (il peut être dans l'aperçu, un autre processus)
  if (View.GetEditWindow <> nil) and (View.GetEditWindow.Form <> nil) then
  begin
    var Control := View.GetEditWindow.Form.FindComponent('Editor');
    if (Control is TWinControl) and TWinControl(Control).CanFocus then
      TWinControl(Control).SetFocus;
  end;
end;

// Événement d'un élément (bouton de l'inspecteur, double-clic dans l'aperçu), comme un
// double-clic en VCL : gestionnaire nommé dans le XAML s'il ne l'est pas, méthode créée
// dans le .pas, curseur dans son corps
procedure OpenEventHandler(const AData: string);
var
  Edit: TXamlTextEdit;
begin
  var P := Pos(#0, AData);
  if P = 0 then
    Exit;
  var Event := Copy(AData, P + 1, MaxInt);
  var F := XamlPreviewFile;
  if (F = '') or (Event = '') or XamlPreviewTextPending then
    Exit;
  var Pas := ChangeFileExt(F, '.pas');
  var Text := XamlBufferText(F);
  var Start := TagOffset(Text, Copy(AData, 1, P - 1));
  if Start < 1 then
    Exit;
  var Handler := '';
  var ElemName := '';
  for var A in XamlTagAttributes(Text, Start) do
  begin
    if A.Name = Event then
      Handler := XamlDecodeValue(A.Value);
    if (A.Name = 'x:Name') or (A.Name = 'Name') then
      ElemName := A.Value;
  end;
  if Handler = '' then
  begin
    var Tag := XamlLocalName(TagNameAt(Text, Start));
    var PasText := '';
    if (XamlFindSourceEditor(Pas) <> nil) or FileExists(Pas) then
      PasText := XamlBufferText(Pas);
    Handler := XamlHandlerName(ElemName, Tag, Event, Text + PasText);
    if XamlSetAttribute(Text, Start, Event, Handler, Edit) then
      XamlApplyText(F, Copy(Text, 1, Edit.Pos - 1) + Edit.Text + Copy(Text, Edit.Pos + Edit.Len, MaxInt));
  end;
  XamlLog(Format(XT(sEventHandler), [Event, Handler]));
  SyncXamlCode(F, Pas, True);
  GoToMethod(Pas, Handler);
end;

procedure PreviewCommand(AKind: Integer; const AData: string);
begin
  case AKind of
    HOST_SELECT:
      SelectInEditor(AData);
    HOST_SETATTR:
      SetAttribute(AData);
    HOST_SETTEXT:
      SetXamlText(AData);
    HOST_EVENT:
      OpenEventHandler(AData);
  end;
end;

{ TCaretWatcher }

constructor TCaretWatcher.Create;
begin
  inherited Create;
  FTimer := TTimer.Create(nil);
  FTimer.Interval := CaretInterval;
  FTimer.OnTimer := Tick;
end;

destructor TCaretWatcher.Destroy;
begin
  FTimer.Free;
  inherited;
end;

procedure TCaretWatcher.Known(const AFile: string; ALine, ACol: Integer);
begin
  FFile := AFile;
  FLine := ALine;
  FCol := ACol;
end;

procedure TCaretWatcher.Tick(Sender: TObject);
var
  CharPos: TOTACharPos;
  EditPos: TOTAEditPos;
begin
  try
    // texte en attente : l'aperçu ne connaît pas encore les positions à jour
    if XamlPreviewTextPending then
      Exit;
    var View := PreviewView(False);
    if View = nil then
      Exit;
    // sélection de l'aperçu en attente d'une vue : la vue est là
    if (GPendingSelect <> '') and SameText(View.Buffer.FileName, GPendingFile) then
    begin
      var Data := GPendingSelect;
      GPendingSelect := '';
      SelectInEditor(Data);
      Exit;
    end;
    EditPos := View.CursorPos;
    View.ConvertPos(True, EditPos, CharPos);
    var Line := CharPos.Line;
    var Col := ColumnOf(View, Line, CharPos.CharIndex);   // octets -> caractères
    var F := View.Buffer.FileName;
    if SameText(F, FFile) and (Line = FLine) and (Col = FCol) then
      Exit;
    Known(F, Line, Col);
    XamlPreviewSend(COPYDATA_CARET, Format('%d;%d', [Line, Col]));
    // la Structure XAML suit aussi le curseur, comme l'aperçu (sinon elle garde
    // l'ancien élément pendant que l'aperçu sélectionne le nouveau)
    XamlOutlineCaret(Line, Col);
  except
    // ne jamais gêner l'éditeur
  end;
end;

{ TNameTracker }

type
  /// Suit les x:Name d'un .xaml d'un texte au suivant. À structure égale (mêmes
  /// balises, même ordre), un élément dont le nom change est un renommage : le champ
  /// du code-behind suit. Le dernier nom valide de chaque élément est retenu, ce qui
  /// couvre la saisie lettre à lettre et l'effacement puis la frappe d'un autre nom.
  /// Les renommages se font entre deux états stables (pause de frappe, ou avant un
  /// changement de structure) : une seule modification annulable et un seul message par
  /// renommage, pas un par touche.
  TNameTracker = class
  private
    FFile: string;
    FSyncTimer: TTimer;      // synchronisation automatique du code-behind après une pause
    FSyncFile: string;
    FTags: TArray<string>;
    FKnown: TArray<string>;   // nom de chaque élément connu du code-behind ('' : aucun)
    FPending: TArray<string>; // dernier nom valide saisi de chaque élément ('' : aucun)
    FFailed: TArray<string>;  // nom refusé au dernier renommage (pas de nouvel essai, ni message)
    procedure ApplyRenames;
    procedure SyncTick(Sender: TObject);
  public
    procedure TextChanged(const AFile, AText: string);
    destructor Destroy; override;
  end;

var
  GNames: TNameTracker;

function IsIdentifier(const S: string): Boolean;
begin
  Result := TRegEx.IsMatch(S, '^[A-Za-z_]\w*$');
end;

destructor TNameTracker.Destroy;
begin
  FSyncTimer.Free;
  inherited;
end;

// Comme un composant déposé sur une fiche : un élément nommé (x:Name) ou un gestionnaire
// ajouté au XAML a son champ ou sa méthode dans le .pas, 2 s après la dernière frappe
// Noms saisis depuis le dernier état stable : le champ du code-behind est renommé ;
// FKnown ne suit que si le code-behind est à jour (sinon le champ resterait orphelin)
procedure TNameTracker.ApplyRenames;
begin
  if (FFile = '') or (Length(FPending) <> Length(FKnown)) or (Length(FFailed) <> Length(FKnown)) then
    Exit;
  for var I := 0 to High(FKnown) do
  begin
    var N := FPending[I];
    if (N = '') or (N = FKnown[I]) then
      Continue;
    // élément nouvellement nommé (SyncXamlCode crée son champ), ou nom d'un autre élément
    // (permutation) : rien à renommer
    if (FKnown[I] = '') or (TArray.IndexOf<string>(FKnown, N) >= 0) then
    begin
      FKnown[I] := N;
      Continue;
    end;
    if N = FFailed[I] then
      Continue;   // déjà refusé (message affiché) : attend un autre nom
    if RenameXamlField(FFile, FKnown[I], N) then
      FKnown[I] := N
    else
      FFailed[I] := N;
  end;
end;

procedure TNameTracker.SyncTick(Sender: TObject);
begin
  FSyncTimer.Enabled := False;
  try
    // renommages d'abord : SyncXamlCode ne crée pas un second champ pour le nouveau nom
    ApplyRenames;
    if FSyncFile <> '' then
      SyncXamlCode(FSyncFile, ChangeFileExt(FSyncFile, '.pas'), True);
  except
    // ne jamais gêner l'éditeur
  end;
end;

procedure TNameTracker.TextChanged(const AFile, AText: string);
begin
  if FSyncTimer = nil then
  begin
    FSyncTimer := TTimer.Create(nil);
    FSyncTimer.Interval := 2000;
    FSyncTimer.OnTimer := SyncTick;
  end;
  FSyncFile := AFile;
  FSyncTimer.Enabled := False;
  FSyncTimer.Enabled := True;
  var Prepared := PrepareXaml(AText, True);
  var Count := Length(Prepared.Elements);
  var Tags: TArray<string>;
  var Names: TArray<string>;
  SetLength(Tags, Count);
  SetLength(Names, Count);
  for var I := 0 to Count - 1 do
  begin
    Tags[I] := Prepared.Elements[I].Tag;
    Names[I] := Prepared.Elements[I].Name;
    if Names[I].StartsWith('__xk') or not IsIdentifier(Names[I]) then
      Names[I] := '';   // nom généré, vide, ou en cours de frappe
  end;
  var Same := SameText(AFile, FFile) and (Count = Length(FTags));
  for var I := 0 to Count - 1 do
    if Same and (Tags[I] <> FTags[I]) then
      Same := False;
  if not Same then
  begin
    // autre fichier, ou structure modifiée : renommages en attente de l'état précédent
    // (stable), puis nouvelle référence
    try
      ApplyRenames;
    except
      // ne jamais gêner l'éditeur
    end;
    FFile := AFile;
    FTags := Tags;
    FKnown := Copy(Names);
    FPending := Copy(Names);
    FFailed := nil;
    SetLength(FFailed, Count);
    Exit;
  end;
  // même structure : dernier nom valide retenu, renommé à la pause (SyncTick)
  for var I := 0 to Count - 1 do
    if Names[I] <> '' then
      FPending[I] := Names[I];
end;

procedure XamlTextChanged(const AFile, AText: string);
begin
  if GNames <> nil then
    GNames.TextChanged(AFile, AText);
end;

procedure Register;
begin
  GCaret := TCaretWatcher.Create;
  GOnPreviewCommand := PreviewCommand;
  GNames := TNameTracker.Create;
  GOnXamlText := XamlTextChanged;
end;

initialization

finalization
  GOnXamlText := nil;
  FreeAndNil(GNames);
  GOnPreviewCommand := nil;
  FreeAndNil(GCaret);

end.
