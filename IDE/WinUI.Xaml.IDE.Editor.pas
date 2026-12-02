{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE.Editor;

// Expert WinUI for Delphi : volet XAML de l'onglet Conception, sous ou à côté de l'aperçu
// (vues Aperçu / Partagé / XAML choisies dans la barre de l'aperçu). Contrôle d'édition
// de Windows (TRichEdit, Msftedit) : ni navigateur ni fichier à distribuer.
//  - Il travaille sur le tampon du .xaml de l'IDE : la frappe y est écrite (une
//    modification annulable, après une courte pause), Ctrl+S l'enregistre, et une
//    modification faite ailleurs (éditeur Delphi, inspecteur, conception) revient dans le
//    volet. Une frappe pas encore écrite est fusionnée avec le tampon (XamlMergeEdit) ;
//    si elles se chevauchent, le tampon gagne.
//  - Coloration XML, numéros de ligne, indentation automatique, complétion : celle du
//    Code Insight (WinUI.Xaml.CodeGen.XamlCompletionItems).
//  - Curseur -> élément sélectionné dans l'aperçu et la Structure XAML ; clic dans
//    l'aperçu -> balise sélectionnée ici. Erreur de chargement et vérifications
//    (XamlDiagnostics, XamlLint) surlignées ; le message de la ligne du curseur est dans
//    la barre d'état du volet.
//  - Raccourcis : F12 onglet Code, Alt+F12 le .xaml dans l'éditeur Delphi, Ctrl+S,
//    Ctrl+Espace (complétion). Les autres raccourcis de l'IDE (compilation…) restent
//    actifs ; le menu Édition de l'IDE agit sur le volet (EditAction).
// La coloration ne touche pas l'historique d'annulation (ITextDocument.Undo(tomSuspend)).

interface

uses
  Winapi.Windows, Winapi.Messages, System.SysUtils, System.Classes, System.Types, Vcl.Controls, Vcl.ExtCtrls,
  Vcl.StdCtrls, Vcl.ComCtrls, Vcl.Graphics, Vcl.Menus, DesignIntf, WinUI.Xaml.CodeGen;

type
  TXamlCodePane = class;

  /// Zone de texte du volet : touches, collage en texte brut, défilement suivi
  TXamlCodeEdit = class(TRichEdit)
  private
    FPane: TXamlCodePane;
    procedure CNKeyDown(var Message: TWMKeyDown); message CN_KEYDOWN;
    procedure CNSysKeyDown(var Message: TWMKeyDown); message CN_SYSKEYDOWN;
    procedure WMPaste(var Message: TMessage); message WM_PASTE;
  protected
    procedure CreateParams(var Params: TCreateParams); override;
    procedure CreateWnd; override;
    procedure DestroyWnd; override;
    procedure WndProc(var Message: TMessage); override;
  end;

  /// Couleurs du volet (thème clair ou sombre de l'IDE)
  TXamlCodeColors = record
    Back, Text, Delim, Tag, Attr, Value, Markup, Comment: TColor;
    Gutter, GutterText, ErrBack, WarnBack, ErrMark, WarnMark: TColor;
  end;

  TXamlCodePane = class(TPanel)
  private
    FEdit: TXamlCodeEdit;
    FGutter: TPaintBox;
    FStatus: TPanel;
    FStatusPos: TLabel;
    FList: TListBox;             // complétion
    FMenu: TPopupMenu;
    FDoc: IInterface;            // ITextDocument du contrôle (annulation suspendue)
    FFile: string;               // .xaml édité
    FBase: string;               // dernier texte commun au volet et au tampon (LF)
    FApplying: Boolean;          // texte posé par le volet (pas une frappe)
    FColoring: Boolean;
    FIgnoreCaret: Boolean;       // sélection venue de l'aperçu (pas de renvoi)
    FTimer: TTimer;              // pause de frappe avant l'écriture dans le tampon
    FColorTimer: TTimer;         // coloration après la frappe
    FCaretTimer: TTimer;         // curseur -> aperçu, Structure XAML
    FCheckTimer: TTimer;         // vérifications (XamlDiagnostics, XamlLint)
    FChecked: string;            // XAML + code-behind des dernières vérifications
    FDiags: TArray<TXamlDiagnostic>;
    FErrLine, FErrCol: Integer;  // erreur de chargement de l'aperçu (0 : aucune)
    FErrText: string;
    FColors: TXamlCodeColors;
    FItems: TArray<TXamlCompletionItem>;
    FListStart: Integer;         // début du texte remplacé par la proposition choisie
    FLineHeight: Integer;
    procedure ApplyLook;
    function RawText: string;
    function EditText: string;
    function CaretIndex: Integer;
    procedure SetSel(AStart, AEnd: Integer);
    procedure IndexToLineCol(AIndex: Integer; out ALine, ACol: Integer);
    function LineColToIndex(ALine, ACol: Integer): Integer;
    procedure SetEditorText(const AText: string; AReset: Boolean);
    procedure ReplaceSel(const AText: string; ACanUndo: Boolean = True);
    procedure Colorize;
    procedure ScheduleColor;
    procedure EditChange(Sender: TObject);
    procedure EditSelChange(Sender: TObject);
    procedure FlushTick(Sender: TObject);
    procedure ColorTick(Sender: TObject);
    procedure CaretTick(Sender: TObject);
    procedure CheckTick(Sender: TObject);
    procedure GutterPaint(Sender: TObject);
    procedure UpdateStatus;
    procedure FlushEdit;
    procedure SaveXaml;
    procedure GoToCode(AAlt: Boolean);
    function HandleKey(AKey: Word; AShift: TShiftState): Boolean;
    procedure CharTyped(AChar: Char);
    procedure InsertNewLine;
    procedure Indent(AOut: Boolean);
    procedure PastePlain;
    procedure ShowCompletion(AAuto: Boolean);
    procedure HideCompletion;
    procedure AcceptCompletion;
    procedure ListDrawItem(Control: TWinControl; Index: Integer; Rect: TRect; State: TOwnerDrawState);
    procedure ListDblClick(Sender: TObject);
    procedure ListClick(Sender: TObject);
    procedure MenuPopup(Sender: TObject);
    procedure MenuClick(Sender: TObject);
    procedure SuspendUndo(ASuspend: Boolean);
  protected
    procedure WndProc(var Message: TMessage); override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Fichier .xaml à éditer, avec le texte de son tampon
    procedure Load(const AXamlFile, AText: string);
    /// Texte du .xaml changé dans l'IDE (autre éditeur, inspecteur, conception, écriture de
    /// la frappe) : repris par le volet, fusionné avec une frappe pas encore écrite
    procedure ExternalText(const AFile, AText: string);
    /// Balise de l'élément sélectionné dans l'aperçu
    procedure Reveal(ALine1, ACol1, ALine2, ACol2: Integer);
    /// Erreur de chargement surlignée (ALine = 0 : aucune)
    procedure SetError(ALine, ACol: Integer; const AMessage: string);
    procedure FocusEditor;
    /// Menu Édition de l'IDE : action faite si le volet a le focus
    function EditAction(AAction: TEditAction; AForce: Boolean = False): Boolean;
    function EditState(AForce: Boolean = False): TEditState;
    property XamlFile: string read FFile;
  end;

var
  /// Volet de l'onglet Conception affiché (nil : aucun)
  GActiveCodePane: TXamlCodePane;

implementation

uses
  System.IOUtils, System.StrUtils, System.Math, System.Character, Winapi.RichEdit, Vcl.Clipbrd, Vcl.Forms,
  Vcl.Themes, ToolsAPI, WinUI.Xaml.IDE, WinUI.Xaml.IDE.Code, WinUI.Xaml.IDE.Buffer, WinUI.Xaml.Lint,
  WinUI.Xaml.Lang, WinUI.Xaml.Ipc;

const
  sStatusPos: TXamlText = (EN: 'Ln %d, Col %d'; FR: 'Ligne %d, col. %d'; DE: 'Zeile %d, Spalte %d';
    JA: '%d 行、%d 列');
  sStatusSummary: TXamlText = (EN: '%d error(s), %d warning(s)'; FR: '%d erreur(s), %d avertissement(s)';
    DE: '%d Fehler, %d Warnung(en)'; JA: 'エラー %d 件、警告 %d 件');
  sLoadErrorAt: TXamlText = (EN: 'Load error, line %d: %s'; FR: 'Erreur de chargement, ligne %d : %s';
    DE: 'Ladefehler, Zeile %d: %s'; JA: '読み込みエラー (%d 行目): %s');
  sMenuUndo: TXamlText = (EN: 'Undo'; FR: 'Annuler'; DE: 'Rückgängig'; JA: '元に戻す');
  sMenuRedo: TXamlText = (EN: 'Redo'; FR: 'Rétablir'; DE: 'Wiederholen'; JA: 'やり直し');
  sMenuCut: TXamlText = (EN: 'Cut'; FR: 'Couper'; DE: 'Ausschneiden'; JA: '切り取り');
  sMenuCopy: TXamlText = (EN: 'Copy'; FR: 'Copier'; DE: 'Kopieren'; JA: 'コピー');
  sMenuPaste: TXamlText = (EN: 'Paste'; FR: 'Coller'; DE: 'Einfügen'; JA: '貼り付け');
  sMenuSelectAll: TXamlText = (EN: 'Select all'; FR: 'Tout sélectionner'; DE: 'Alles markieren';
    JA: 'すべて選択');
  sMenuComplete: TXamlText = (EN: 'Complete (Ctrl+Space)'; FR: 'Compléter (Ctrl+Espace)';
    DE: 'Vervollständigen (Strg+Leertaste)'; JA: '入力候補 (Ctrl+Space)');

  IndentSize = 4;
  // caractères qui ouvrent la complétion, comme dans le Code Insight
  TriggerChars = ['<', ' ', '"', '.', '/', ':', '{'];
  WM_XAML_COMPLETE = WM_APP + $61;   // complétion rouverte après une insertion

  // TOM (tom.h) : suspension de l'historique d'annulation pendant la coloration
  tomSuspend = -9999995;
  tomResume = -9999994;

type
  /// ITextDocument (tom.h), jusqu'à Undo : seul Undo(tomSuspend / tomResume) sert
  ITextDocumentUndo = interface(IDispatch)
    ['{8CC497C0-A1DF-11CE-8098-00AA0047BE5D}']
    function GetName(out Name: WideString): HResult; stdcall;
    function GetSelection(out Sel: IUnknown): HResult; stdcall;
    function GetStoryCount(out Count: Integer): HResult; stdcall;
    function GetStoryRanges(out Ranges: IUnknown): HResult; stdcall;
    function GetSaved(out Value: Integer): HResult; stdcall;
    function SetSaved(Value: Integer): HResult; stdcall;
    function GetDefaultTabStop(out Value: Single): HResult; stdcall;
    function SetDefaultTabStop(Value: Single): HResult; stdcall;
    function New: HResult; stdcall;
    function Open(var FileName: OleVariant; Flags, CodePage: Integer): HResult; stdcall;
    function Save(var FileName: OleVariant; Flags, CodePage: Integer): HResult; stdcall;
    function Freeze(out Count: Integer): HResult; stdcall;
    function Unfreeze(out Count: Integer): HResult; stdcall;
    function BeginEditCollection: HResult; stdcall;
    function EndEditCollection: HResult; stdcall;
    function Undo(Count: Integer; out Prop: Integer): HResult; stdcall;
  end;

  TColorSpan = record
    Start, Len: Integer;
    Color: TColor;
  end;

function IsNameChar(C: Char): Boolean; inline;
begin
  Result := C.IsLetterOrDigit or (C = '_') or (C = ':') or (C = '.') or (C = '-');
end;

function IdeDark: Boolean;
var
  Theming: IOTAIDEThemingServices;
begin
  Result := False;
  if Supports(BorlandIDEServices, IOTAIDEThemingServices, Theming) and Theming.IDEThemingEnabled then
  begin
    var C := ColorToRGB(Theming.StyleServices.GetSystemColor(clWindow));
    Result := (GetRValue(C) * 299 + GetGValue(C) * 587 + GetBValue(C) * 114) div 1000 < 128;
  end;
end;

// Couleurs de Visual Studio pour le XAML (thèmes clair et sombre)
function CodeColors(ADark: Boolean): TXamlCodeColors;
begin
  if ADark then
  begin
    Result.Back := $1E1E1E;
    Result.Text := $D4D4D4;
    Result.Delim := $808080;
    Result.Tag := $D69C56;      // RGB(86,156,214)
    Result.Attr := $FEDC9C;     // RGB(156,220,254)
    Result.Value := $7891CE;    // RGB(206,145,120)
    Result.Markup := $B0C94E;   // RGB(78,201,176)
    Result.Comment := $55996A;  // RGB(106,153,85)
    Result.Gutter := $1E1E1E;
    Result.GutterText := $858585;
    Result.ErrBack := $1D1D5A;
    Result.WarnBack := $123F4D;
    Result.ErrMark := $4848F1;
    Result.WarnMark := $00C4CC;
  end
  else
  begin
    Result.Back := clWhite;
    Result.Text := clBlack;
    Result.Delim := $FF0000;    // RGB(0,0,255)
    Result.Tag := $1515A3;      // RGB(163,21,21)
    Result.Attr := $0000FF;     // RGB(255,0,0)
    Result.Value := $FF0000;
    Result.Markup := $91AF2B;   // RGB(43,145,175)
    Result.Comment := $008000;
    Result.Gutter := $F7F7F7;
    Result.GutterText := $937823;  // RGB(35,120,147)
    Result.ErrBack := $D6D6FF;
    Result.WarnBack := $C4F2FF;
    Result.ErrMark := $2020E0;
    Result.WarnMark := $0090E0;
  end;
end;

{ TXamlCodeEdit }

// Sélection visible sans le focus (balise montrée depuis l'aperçu). Pas par la propriété
// HideSelection : son accesseur crée la fenêtre du contrôle, impossible avant que le volet
// ait une fenêtre parente (l'IDE crée le cadre de l'onglet à l'enregistrement)
procedure TXamlCodeEdit.CreateParams(var Params: TCreateParams);
begin
  inherited;
  Params.Style := Params.Style or ES_NOHIDESEL;
end;

procedure TXamlCodeEdit.CreateWnd;
var
  Ole: IUnknown;
begin
  inherited;
  // pas de changement de police automatique (texte en code, claviers asiatiques compris)
  SendMessage(Handle, EM_SETLANGOPTIONS, 0,
    SendMessage(Handle, EM_GETLANGOPTIONS, 0, 0) and not (IMF_AUTOFONT or IMF_AUTOKEYBOARD or IMF_DUALFONT));
  SendMessage(Handle, EM_EXLIMITTEXT, 0, 64 * 1024 * 1024);
  SendMessage(Handle, EM_AUTOURLDETECT, 0, 0);
  if FPane <> nil then
  begin
    FPane.FDoc := nil;
    if (SendMessage(Handle, EM_GETOLEINTERFACE, 0, LPARAM(@Ole)) <> 0) and (Ole <> nil) then
    begin
      var Doc: ITextDocumentUndo;
      if Supports(Ole, ITextDocumentUndo, Doc) then
        FPane.FDoc := Doc;
    end;
  end;
end;

procedure TXamlCodeEdit.DestroyWnd;
begin
  if FPane <> nil then
    FPane.FDoc := nil;
  inherited;
end;

// Touches : celles du volet, puis celles que le contrôle traite lui-même (texte,
// déplacements, Ctrl+C/X/V/Z/Y/A) ; les autres combinaisons vont aux raccourcis de l'IDE
procedure TXamlCodeEdit.CNKeyDown(var Message: TWMKeyDown);
begin
  var Shift := KeyDataToShiftState(Message.KeyData);
  var Key := Message.CharCode;
  try
    if (FPane <> nil) and FPane.HandleKey(Key, Shift) then
    begin
      Message.Result := 1;
      Exit;
    end;
  except
    on E: Exception do
      XamlLog(E.Message);
  end;
  var Ctrl := ssCtrl in Shift;
  var Alt := ssAlt in Shift;
  var Keep := False;
  if not Ctrl and not Alt then
    Keep := (Key < VK_F1) or (Key > VK_F24)
  else if Ctrl and not Alt then
    Keep := (Key < 256) and (Byte(Key) in [Ord('A'), Ord('C'), Ord('V'), Ord('X'), Ord('Z'), Ord('Y'), VK_LEFT,
      VK_RIGHT, VK_UP, VK_DOWN, VK_HOME, VK_END, VK_PRIOR, VK_NEXT, VK_BACK, VK_DELETE, VK_INSERT]);
  if Keep then
    Message.Result := 0   // message remis au contrôle, sans raccourci de l'IDE
  else
    inherited;
end;

procedure TXamlCodeEdit.CNSysKeyDown(var Message: TWMKeyDown);
begin
  // Alt+F12 : le .xaml dans l'éditeur Delphi
  if (Message.CharCode = VK_F12) and (FPane <> nil) then
  begin
    FPane.GoToCode(True);
    Message.Result := 1;
    Exit;
  end;
  inherited;
end;

procedure TXamlCodeEdit.WMPaste(var Message: TMessage);
begin
  if FPane <> nil then
    FPane.PastePlain;
end;

procedure TXamlCodeEdit.WndProc(var Message: TMessage);
begin
  inherited;
  if FPane = nil then
    Exit;
  case Message.Msg of
    WM_CHAR:
      FPane.CharTyped(Char(Message.WParam));
    WM_VSCROLL, WM_MOUSEWHEEL, WM_SIZE, WM_KEYDOWN, WM_LBUTTONDOWN, WM_MOUSEMOVE:
      FPane.FGutter.Invalidate;
    WM_KILLFOCUS:
      // le focus va à la liste (clic) : elle reste ; ailleurs, elle se ferme
      if (FPane.FList.Visible) and (HWND(Message.WParam) <> FPane.FList.Handle) then
        FPane.HideCompletion;
  end;
end;

{ TXamlCodePane }

constructor TXamlCodePane.Create(AOwner: TComponent);
begin
  inherited;
  BevelOuter := bvNone;
  Caption := '';
  ShowCaption := False;
  FullRepaint := False;
  FStatus := TPanel.Create(Self);
  FStatus.Parent := Self;
  FStatus.Align := alBottom;
  FStatus.BevelOuter := bvNone;
  FStatus.Height := MulDiv(20, Screen.PixelsPerInch, 96);
  FStatus.Alignment := taLeftJustify;
  FStatus.ShowCaption := True;
  FStatus.Caption := '';
  FStatusPos := TLabel.Create(Self);
  FStatusPos.Parent := FStatus;
  FStatusPos.Align := alRight;
  FStatusPos.Layout := tlCenter;
  FStatusPos.AlignWithMargins := True;
  FStatusPos.Margins.SetBounds(4, 0, 8, 0);
  FGutter := TPaintBox.Create(Self);
  FGutter.Parent := Self;
  FGutter.Align := alLeft;
  FGutter.Width := MulDiv(44, Screen.PixelsPerInch, 96);
  FGutter.OnPaint := GutterPaint;
  FEdit := TXamlCodeEdit.Create(Self);
  FEdit.FPane := Self;
  FEdit.Parent := Self;
  FEdit.Align := alClient;
  FEdit.BorderStyle := bsNone;
  // couleurs du volet (thème clair ou sombre de l'IDE) : le crochet de style VCL du
  // RichEdit impose sinon la couleur du thème à chaque EM_SETCHARFORMAT (pas de coloration)
  FEdit.StyleElements := [seBorder];
  FEdit.WordWrap := False;
  FEdit.ScrollBars := ssBoth;
  FEdit.WantTabs := True;
  FEdit.WantReturns := True;
  FEdit.PlainText := False;
  FEdit.OnChange := EditChange;
  FEdit.OnSelectionChange := EditSelChange;
  FList := TListBox.Create(Self);
  FList.Parent := Self;
  FList.Visible := False;
  FList.Style := lbOwnerDrawFixed;
  FList.OnDrawItem := ListDrawItem;
  FList.OnDblClick := ListDblClick;
  FList.OnClick := ListClick;
  FList.TabStop := False;
  FMenu := TPopupMenu.Create(Self);
  FMenu.OnPopup := MenuPopup;
  for var I := 0 to 7 do
  begin
    var Item := TMenuItem.Create(FMenu);
    Item.Tag := I;
    Item.OnClick := MenuClick;
    FMenu.Items.Add(Item);
  end;
  FEdit.PopupMenu := FMenu;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.OnTimer := FlushTick;
  FColorTimer := TTimer.Create(Self);
  FColorTimer.Enabled := False;
  FColorTimer.Interval := 120;
  FColorTimer.OnTimer := ColorTick;
  FCaretTimer := TTimer.Create(Self);
  FCaretTimer.Enabled := False;
  FCaretTimer.Interval := 150;
  FCaretTimer.OnTimer := CaretTick;
  // le code-behind peut changer sans le XAML (champ retiré) : relu régulièrement
  FCheckTimer := TTimer.Create(Self);
  FCheckTimer.Interval := 700;
  FCheckTimer.OnTimer := CheckTick;
  // couleurs et police : au premier Load (le volet a alors une fenêtre parente)
  FColors := CodeColors(False);
  FLineHeight := 16;
end;

destructor TXamlCodePane.Destroy;
begin
  if GActiveCodePane = Self then
    GActiveCodePane := nil;
  FDoc := nil;
  if FEdit <> nil then
    FEdit.FPane := nil;
  inherited;
end;

procedure TXamlCodePane.WndProc(var Message: TMessage);
begin
  if Message.Msg = WM_XAML_COMPLETE then
  begin
    try
      ShowCompletion(True);
    except
      on E: Exception do
        XamlLog(E.Message);
    end;
    Exit;
  end;
  inherited;
end;

// Police de l'éditeur Delphi et couleurs du thème de l'IDE
procedure TXamlCodePane.ApplyLook;
var
  Services: IOTAEditorServices;
  Theming: IOTAIDEThemingServices;
begin
  if not HandleAllocated and (Parent = nil) then
    Exit;
  FColors := CodeColors(IdeDark);
  var FontName := 'Consolas';
  var FontSize := 10;
  if Supports(BorlandIDEServices, IOTAEditorServices, Services) and (Services.EditOptions <> nil) then
  begin
    if Services.EditOptions.FontName <> '' then
      FontName := Services.EditOptions.FontName;
    if Services.EditOptions.FontSize > 0 then
      FontSize := Services.EditOptions.FontSize;
  end;
  FEdit.Font.Name := FontName;
  FEdit.Font.Size := FontSize;
  FEdit.Font.Color := FColors.Text;
  FEdit.Color := FColors.Back;
  FList.Font.Name := FontName;
  FList.Font.Size := FontSize;
  FGutter.Font.Name := FontName;
  FGutter.Font.Size := Max(FontSize - 1, 7);
  if Supports(BorlandIDEServices, IOTAIDEThemingServices, Theming) and Theming.IDEThemingEnabled then
    try
      Theming.ApplyTheme(FStatus);
      Theming.ApplyTheme(FList);
    except
      // thème de l'IDE non appliqué : couleurs par défaut
    end;
  var B := TBitmap.Create;
  try
    B.Canvas.Font.Assign(FEdit.Font);
    FLineHeight := B.Canvas.TextHeight('Ag') + 2;
    FList.ItemHeight := FLineHeight + 4;
  finally
    B.Free;
  end;
end;

// Texte du contrôle, une fin de paragraphe = un caractère (#13) : positions identiques
// à celles du contrôle
function TXamlCodePane.RawText: string;
var
  Len: TGetTextLengthEx;
  Get: TGetTextEx;
begin
  Len.flags := GTL_NUMCHARS or GTL_PRECISE;
  Len.codepage := 1200;
  var N := SendMessage(FEdit.Handle, EM_GETTEXTLENGTHEX, WPARAM(@Len), 0);
  if N <= 0 then
    Exit('');
  SetLength(Result, N + 1);
  FillChar(Get, SizeOf(Get), 0);
  Get.cb := (N + 1) * SizeOf(Char);
  Get.flags := GT_DEFAULT;
  Get.codepage := 1200;
  N := SendMessage(FEdit.Handle, EM_GETTEXTEX, WPARAM(@Get), LPARAM(PChar(Result)));
  SetLength(Result, Max(N, 0));
end;

// Texte du volet en fins de ligne LF (mêmes positions que le contrôle)
function TXamlCodePane.EditText: string;
begin
  Result := RawText.Replace(#13, #10);
end;

function TXamlCodePane.CaretIndex: Integer;
var
  R: TCharRange;
begin
  SendMessage(FEdit.Handle, EM_EXGETSEL, 0, LPARAM(@R));
  Result := R.cpMax;
end;

procedure TXamlCodePane.SetSel(AStart, AEnd: Integer);
var
  R: TCharRange;
begin
  R.cpMin := AStart;
  R.cpMax := AEnd;
  SendMessage(FEdit.Handle, EM_EXSETSEL, 0, LPARAM(@R));
end;

// Position (0-based) -> ligne et colonne (1-based, caractères UTF-16, comme l'aperçu)
procedure TXamlCodePane.IndexToLineCol(AIndex: Integer; out ALine, ACol: Integer);
begin
  var L := SendMessage(FEdit.Handle, EM_EXLINEFROMCHAR, 0, AIndex);
  ALine := L + 1;
  ACol := AIndex - SendMessage(FEdit.Handle, EM_LINEINDEX, L, 0) + 1;
end;

// Position juste après le dernier caractère de la ligne ALine (1-based)
function LineEndIndex(AEdit: TXamlCodeEdit; ALine: Integer): Integer;
begin
  var Next := SendMessage(AEdit.Handle, EM_LINEINDEX, ALine, 0);
  if Next < 0 then
    Result := AEdit.GetTextLen
  else
    Result := Next - 1;
end;

function TXamlCodePane.LineColToIndex(ALine, ACol: Integer): Integer;
begin
  var Start := SendMessage(FEdit.Handle, EM_LINEINDEX, Max(ALine - 1, 0), 0);
  if Start < 0 then
    Exit(FEdit.GetTextLen);
  Result := Start + Max(ACol - 1, 0);
end;

procedure TXamlCodePane.SuspendUndo(ASuspend: Boolean);
var
  Prop: Integer;
begin
  if FDoc <> nil then
    if ASuspend then
      (FDoc as ITextDocumentUndo).Undo(tomSuspend, Prop)
    else
      (FDoc as ITextDocumentUndo).Undo(tomResume, Prop);
end;

// Remplace la sélection (frappe de l'utilisateur, insertion : annulable)
procedure TXamlCodePane.ReplaceSel(const AText: string; ACanUndo: Boolean);
begin
  SendMessage(FEdit.Handle, EM_REPLACESEL, Ord(ACanUndo), LPARAM(PChar(AText.Replace(#13#10, #13).Replace(#10, #13))));
end;

// Texte posé par le volet (autre fichier, texte venu de l'IDE) : seule la partie qui
// change est remplacée, le curseur et le défilement restent. Venu de l'IDE, il vide
// l'historique d'annulation du volet (celui du tampon de l'IDE garde tout)
procedure TXamlCodePane.SetEditorText(const AText: string; AReset: Boolean);
var
  Scroll: TPoint;
begin
  var NewRaw := XamlNormEol(AText).Replace(#10, #13);
  var OldRaw := RawText;
  if NewRaw = OldRaw then
    Exit;
  FApplying := True;
  try
    SendMessage(FEdit.Handle, EM_GETSCROLLPOS, 0, LPARAM(@Scroll));
    var Caret := CaretIndex;
    var P := 0;
    var MaxP := Min(Length(OldRaw), Length(NewRaw));
    while (P < MaxP) and (OldRaw[P + 1] = NewRaw[P + 1]) do
      Inc(P);
    var S := 0;
    while (S < MaxP - P) and (OldRaw[Length(OldRaw) - S] = NewRaw[Length(NewRaw) - S]) do
      Inc(S);
    var OldEnd := Length(OldRaw) - S;
    var Mid := Copy(NewRaw, P + 1, Length(NewRaw) - S - P);
    SendMessage(FEdit.Handle, WM_SETREDRAW, 0, 0);
    try
      SetSel(P, OldEnd);
      SendMessage(FEdit.Handle, EM_REPLACESEL, 0, LPARAM(PChar(Mid)));
      if AReset then
        Caret := 0
      else if Caret >= OldEnd then
        Inc(Caret, Length(Mid) - (OldEnd - P))
      else if Caret > P then
        Caret := P + Length(Mid);
      SetSel(Caret, Caret);
      if AReset then
        Scroll := Point(0, 0);
      SendMessage(FEdit.Handle, EM_SETSCROLLPOS, 0, LPARAM(@Scroll));
    finally
      SendMessage(FEdit.Handle, WM_SETREDRAW, 1, 0);
      InvalidateRect(FEdit.Handle, nil, True);
    end;
    SendMessage(FEdit.Handle, EM_EMPTYUNDOBUFFER, 0, 0);
  finally
    FApplying := False;
  end;
  Colorize;
  FGutter.Invalidate;
end;

procedure TXamlCodePane.ScheduleColor;
begin
  FColorTimer.Enabled := False;
  FColorTimer.Enabled := True;
end;

procedure TXamlCodePane.ColorTick(Sender: TObject);
begin
  FColorTimer.Enabled := False;
  try
    Colorize;
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

// Coloration XML (balises, attributs, valeurs, extensions {…}, commentaires) et fond des
// passages signalés (vérifications, erreur de chargement). Format de base remis à
// tout le texte : un collage riche n'y laisse pas sa police
procedure TXamlCodePane.Colorize;
var
  Spans: TArray<TColorSpan>;
  Count: Integer;
  Sel: TCharRange;
  Scroll: TPoint;
  CF: TCharFormat2W;
  T: string;

  procedure Add(AStart, ALen: Integer; AColor: TColor);
  begin
    if ALen <= 0 then
      Exit;
    if Count = Length(Spans) then
      SetLength(Spans, Count * 2 + 64);
    Spans[Count].Start := AStart - 1;   // 1-based -> position du contrôle
    Spans[Count].Len := ALen;
    Spans[Count].Color := AColor;
    Inc(Count);
  end;

  procedure Tokenize;
  begin
    var N := Length(T);
    var I := 1;
    while I <= N do
    begin
      if T[I] <> '<' then
      begin
        Inc(I);
        Continue;
      end;
      if Copy(T, I, 4) = '<!--' then
      begin
        var E := PosEx('-->', T, I + 4);
        if E = 0 then
          E := N + 1
        else
          Inc(E, 3);
        Add(I, E - I, FColors.Comment);
        I := E;
        Continue;
      end;
      if (Copy(T, I, 9) = '<![CDATA[') or ((I < N) and ((T[I + 1] = '?') or (T[I + 1] = '!'))) then
      begin
        var E := PosEx('>', T, I + 1);
        if E = 0 then
          E := N;
        Add(I, E - I + 1, FColors.Delim);
        I := E + 1;
        Continue;
      end;
      // balise : < ou </, nom, attributs, > ou />
      var Start := I;
      Inc(I);
      if (I <= N) and (T[I] = '/') then
        Inc(I);
      Add(Start, I - Start, FColors.Delim);
      Start := I;
      while (I <= N) and IsNameChar(T[I]) do
        Inc(I);
      Add(Start, I - Start, FColors.Tag);
      while I <= N do
      begin
        var C := T[I];
        if C = '>' then
        begin
          Add(I, 1, FColors.Delim);
          Inc(I);
          Break;
        end;
        if (C = '/') and (I < N) and (T[I + 1] = '>') then
        begin
          Add(I, 2, FColors.Delim);
          Inc(I, 2);
          Break;
        end;
        if C = '<' then
          Break;   // balise non fermée : la suivante commence
        if IsNameChar(C) then
        begin
          Start := I;
          while (I <= N) and IsNameChar(T[I]) do
            Inc(I);
          Add(Start, I - Start, FColors.Attr);
          Continue;
        end;
        if C = '=' then
        begin
          Add(I, 1, FColors.Delim);
          Inc(I);
          Continue;
        end;
        if (C = '"') or (C = '''') then
        begin
          var Q := C;
          Start := I;
          Inc(I);
          while (I <= N) and (T[I] <> Q) and (T[I] <> '<') do
            Inc(I);
          if (I <= N) and (T[I] = Q) then
            Inc(I);
          Add(Start, I - Start, FColors.Value);
          // extensions de balisage : { et son nom, } (dans la valeur)
          var J := Start + 1;
          while J < I - 1 do
          begin
            if T[J] = '{' then
            begin
              var K := J + 1;
              while (K < I - 1) and IsNameChar(T[K]) do
                Inc(K);
              Add(J, K - J, FColors.Markup);
              J := K;
              Continue;
            end;
            if T[J] = '}' then
              Add(J, 1, FColors.Markup);
            Inc(J);
          end;
          Continue;
        end;
        Inc(I);
      end;
    end;
  end;

  procedure SetColor(AStart, ALen: Integer; AColor: TColor; ABack: Boolean);
  var
    R: TCharRange;
  begin
    R.cpMin := AStart;
    R.cpMax := AStart + ALen;
    SendMessage(FEdit.Handle, EM_EXSETSEL, 0, LPARAM(@R));
    FillChar(CF, SizeOf(CF), 0);
    CF.cbSize := SizeOf(CF);
    if ABack then
    begin
      CF.dwMask := CFM_BACKCOLOR;
      CF.crBackColor := ColorToRGB(AColor);
    end
    else
    begin
      CF.dwMask := CFM_COLOR;
      CF.crTextColor := ColorToRGB(AColor);
    end;
    SendMessage(FEdit.Handle, EM_SETCHARFORMAT, SCF_SELECTION, LPARAM(@CF));
  end;

begin
  if not FEdit.HandleAllocated or FColoring then
    Exit;
  FColorTimer.Enabled := False;
  T := EditText;
  Count := 0;
  Tokenize;
  FColoring := True;
  var Mask := SendMessage(FEdit.Handle, EM_GETEVENTMASK, 0, 0);
  SendMessage(FEdit.Handle, EM_SETEVENTMASK, 0, 0);
  SendMessage(FEdit.Handle, EM_EXGETSEL, 0, LPARAM(@Sel));
  SendMessage(FEdit.Handle, EM_GETSCROLLPOS, 0, LPARAM(@Scroll));
  SendMessage(FEdit.Handle, WM_SETREDRAW, 0, 0);
  SuspendUndo(True);
  try
    // format de base : police de l'éditeur Delphi, couleurs du thème
    FillChar(CF, SizeOf(CF), 0);
    CF.cbSize := SizeOf(CF);
    CF.dwMask := CFM_COLOR or CFM_BACKCOLOR or CFM_FACE or CFM_SIZE or CFM_BOLD or CFM_ITALIC or CFM_UNDERLINE or
      CFM_STRIKEOUT or CFM_CHARSET;
    CF.crTextColor := ColorToRGB(FColors.Text);
    CF.crBackColor := ColorToRGB(FColors.Back);
    CF.yHeight := FEdit.Font.Size * 20;
    CF.bCharSet := DEFAULT_CHARSET;
    StrPLCopy(PWideChar(@CF.szFaceName[0]), FEdit.Font.Name, Length(CF.szFaceName) - 1);
    SendMessage(FEdit.Handle, EM_SETCHARFORMAT, SCF_ALL, LPARAM(@CF));
    for var I := 0 to Count - 1 do
      SetColor(Spans[I].Start, Spans[I].Len, Spans[I].Color, False);
    // passages signalés : de la colonne à la fin du passage (sinon de la ligne)
    for var D in FDiags do
    begin
      var A := LineColToIndex(D.Line, D.Col);
      var LineEnd := LineEndIndex(FEdit, D.Line);
      var B := LineEnd;
      if D.EndCol > D.Col then
        B := Min(LineColToIndex(D.Line, D.EndCol), LineEnd);
      if B <= A then
        B := Max(LineEnd, A + 1);
      if D.IsError then
        SetColor(A, B - A, FColors.ErrBack, True)
      else
        SetColor(A, B - A, FColors.WarnBack, True);
    end;
    if FErrLine > 0 then
    begin
      var A := LineColToIndex(FErrLine, Max(FErrCol, 1));
      var B := LineEndIndex(FEdit, FErrLine);
      if B <= A then
        B := A + 1;
      SetColor(A, B - A, FColors.ErrBack, True);
    end;
  finally
    SuspendUndo(False);
    SendMessage(FEdit.Handle, EM_EXSETSEL, 0, LPARAM(@Sel));
    SendMessage(FEdit.Handle, EM_SETSCROLLPOS, 0, LPARAM(@Scroll));
    SendMessage(FEdit.Handle, WM_SETREDRAW, 1, 0);
    InvalidateRect(FEdit.Handle, nil, False);
    SendMessage(FEdit.Handle, EM_SETEVENTMASK, 0, Mask);
    FColoring := False;
  end;
end;

procedure TXamlCodePane.GutterPaint(Sender: TObject);
var
  P: TPoint;
begin
  var C := FGutter.Canvas;
  C.Brush.Color := FColors.Gutter;
  C.FillRect(FGutter.ClientRect);
  if not FEdit.HandleAllocated then
    Exit;
  C.Font.Assign(FGutter.Font);
  C.Font.Color := FColors.GutterText;
  C.Brush.Style := bsClear;
  // largeur selon le nombre de lignes
  var LineCount := SendMessage(FEdit.Handle, EM_GETLINECOUNT, 0, 0);
  var W := C.TextWidth(StringOfChar('9', Max(Length(IntToStr(LineCount)), 3))) + MulDiv(18, FGutter.CurrentPPI, 96);
  if FGutter.Width <> W then
    FGutter.Width := W;
  // lignes signalées (pastille)
  var Marks: TArray<Integer>;      // 1 : avertissement, 2 : erreur
  SetLength(Marks, LineCount + 2);
  for var D in FDiags do
    if (D.Line > 0) and (D.Line <= LineCount) then
      Marks[D.Line] := Max(Marks[D.Line], IfThen(D.IsError, 2, 1));
  if (FErrLine > 0) and (FErrLine <= LineCount) then
    Marks[FErrLine] := 2;
  var Caret := CaretIndex;
  var CaretLine := SendMessage(FEdit.Handle, EM_EXLINEFROMCHAR, 0, Caret);
  var First := SendMessage(FEdit.Handle, EM_GETFIRSTVISIBLELINE, 0, 0);
  var Dot := MulDiv(6, FGutter.CurrentPPI, 96);
  for var L := First to LineCount - 1 do
  begin
    var Idx := SendMessage(FEdit.Handle, EM_LINEINDEX, L, 0);
    if Idx < 0 then
      Break;
    SendMessage(FEdit.Handle, EM_POSFROMCHAR, WPARAM(@P), Idx);
    if P.y > FGutter.Height then
      Break;
    var S := IntToStr(L + 1);
    if L = CaretLine then
      C.Font.Style := [fsBold]
    else
      C.Font.Style := [];
    C.TextOut(W - C.TextWidth(S) - MulDiv(6, FGutter.CurrentPPI, 96), P.y, S);
    if Marks[L + 1] > 0 then
    begin
      C.Brush.Style := bsSolid;
      C.Brush.Color := IfThen(Marks[L + 1] = 2, FColors.ErrMark, FColors.WarnMark);
      C.Pen.Color := C.Brush.Color;
      var Y := P.y + (FLineHeight - Dot) div 2;
      C.Ellipse(3, Y, 3 + Dot, Y + Dot);
      C.Brush.Style := bsClear;
    end;
  end;
end;

// Barre d'état : message de la ligne du curseur, sinon le compte des problèmes ; position
procedure TXamlCodePane.UpdateStatus;
begin
  if not FEdit.HandleAllocated then
    Exit;
  var Line, Col: Integer;
  IndexToLineCol(CaretIndex, Line, Col);
  FStatusPos.Caption := Format(XT(sStatusPos), [Line, Col]);
  var Msg := '';
  if (FErrLine > 0) and (FErrLine = Line) then
    Msg := Format(XT(sLoadErrorAt), [FErrLine, FErrText]);
  if Msg = '' then
    for var D in FDiags do
      if D.Line = Line then
      begin
        Msg := Trim(D.Code + '  ' + D.Message);
        Break;
      end;
  if Msg = '' then
  begin
    var Errors := 0;
    var Warnings := 0;
    for var D in FDiags do
      if D.IsError then
        Inc(Errors)
      else
        Inc(Warnings);
    if FErrLine > 0 then
      Msg := Format(XT(sLoadErrorAt), [FErrLine, FErrText])
    else if Errors + Warnings > 0 then
      Msg := Format(XT(sStatusSummary), [Errors, Warnings]);
  end;
  FStatus.Caption := '  ' + Msg.Replace(#13, ' ').Replace(#10, ' ');
end;

procedure TXamlCodePane.Load(const AXamlFile, AText: string);
begin
  GActiveCodePane := Self;
  if SameText(AXamlFile, FFile) then
  begin
    ExternalText(AXamlFile, AText);
    Exit;
  end;
  // autre fichier : la frappe en attente de l'ancien est écrite d'abord
  if FTimer.Enabled then
    FlushEdit;
  HideCompletion;
  ApplyLook;
  FFile := AXamlFile;
  FBase := XamlNormEol(AText);
  FDiags := nil;
  FChecked := '';
  FErrLine := 0;
  FErrText := '';
  SetEditorText(AText, True);
  UpdateStatus;
end;

procedure TXamlCodePane.ExternalText(const AFile, AText: string);
begin
  if not SameText(AFile, FFile) then
    Exit;
  var Ext := XamlNormEol(AText);
  var Mine := EditText;
  if Ext = Mine then
  begin
    FBase := Ext;
    Exit;
  end;
  if FTimer.Enabled then
  begin
    // frappe pas encore écrite : reportée sur le nouveau texte, sinon le tampon gagne
    var Merged: string;
    if XamlMergeEdit(FBase, Mine, Ext, Merged) then
    begin
      FBase := Ext;
      SetEditorText(Merged, False);
      Exit;   // la pause en cours écrira la frappe fusionnée
    end;
    FTimer.Enabled := False;
  end;
  FBase := Ext;
  SetEditorText(Ext, False);
end;

procedure TXamlCodePane.EditChange(Sender: TObject);
begin
  if FApplying or FColoring then
    Exit;
  // pause de frappe : limite les écritures dans le tampon
  FTimer.Enabled := False;
  FTimer.Interval := XamlTypingPause;
  FTimer.Enabled := True;
  ScheduleColor;
  FGutter.Invalidate;
end;

procedure TXamlCodePane.FlushTick(Sender: TObject);
begin
  FlushEdit;
end;

// Pause de frappe écoulée : le tampon du .xaml prend la frappe. Si le tampon a changé
// depuis le texte dont elle part, seule la frappe y est reportée ; si les deux se
// chevauchent, le tampon gagne et revient dans le volet
procedure TXamlCodePane.FlushEdit;
begin
  FTimer.Enabled := False;
  if FFile = '' then
    Exit;
  try
    var Editor := XamlFindSourceEditor(FFile, True);
    if Editor = nil then
      Exit;
    var Mine := EditText;
    if Mine = FBase then
      Exit;
    var Current := XamlNormEol(XamlReaderText(Editor.CreateReader));
    var Target := Mine;
    if Current <> FBase then
      if not XamlMergeEdit(FBase, Mine, Current, Target) then
        Target := Current;
    FBase := Target;
    // écrit dans le tampon : l'IDE renvoie le texte (XamlPreviewShowText -> ExternalText)
    if Target <> Current then
      XamlApplyText(FFile, Target);
    if Target <> Mine then
      SetEditorText(Target, False);
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

procedure TXamlCodePane.EditSelChange(Sender: TObject);
begin
  if FApplying or FColoring then
    Exit;
  FGutter.Invalidate;
  UpdateStatus;
  if FIgnoreCaret then
    Exit;
  FCaretTimer.Enabled := False;
  FCaretTimer.Enabled := True;
end;

// Curseur arrêté : l'élément qui le contient est sélectionné dans l'aperçu et la
// Structure XAML (la frappe en attente part d'abord : positions à jour)
procedure TXamlCodePane.CaretTick(Sender: TObject);
begin
  FCaretTimer.Enabled := False;
  try
    if FTimer.Enabled then
      FlushEdit;
    var Line, Col: Integer;
    IndexToLineCol(CaretIndex, Line, Col);
    XamlPreviewSend(COPYDATA_CARET, Format('%d;%d', [Line, Col]));
    XamlOutlineCaret(Line, Col);
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

procedure TXamlCodePane.Reveal(ALine1, ACol1, ALine2, ACol2: Integer);
begin
  if not FEdit.HandleAllocated then
    Exit;
  FCaretTimer.Enabled := False;
  FIgnoreCaret := True;
  try
    SetSel(LineColToIndex(ALine2, ACol2), LineColToIndex(ALine1, ACol1));
    SendMessage(FEdit.Handle, EM_SCROLLCARET, 0, 0);
  finally
    FIgnoreCaret := False;
  end;
  FGutter.Invalidate;
  UpdateStatus;
end;

procedure TXamlCodePane.SetError(ALine, ACol: Integer; const AMessage: string);
begin
  if (ALine = FErrLine) and (ACol = FErrCol) and (AMessage = FErrText) then
    Exit;
  FErrLine := Max(ALine, 0);
  FErrCol := ACol;
  FErrText := AMessage;
  ScheduleColor;
  FGutter.Invalidate;
  UpdateStatus;
end;

// Vérifications du XAML affiché, avec le code-behind (tampon s'il est ouvert) ;
// appliquées seulement si elles changent
procedure TXamlCodePane.CheckTick(Sender: TObject);
begin
  if (FFile = '') or not Showing or not FEdit.HandleAllocated then
    Exit;
  try
    var Text := EditText;
    var Pas := '';
    var PasFile := ChangeFileExt(FFile, '.pas');
    if (XamlFindSourceEditor(PasFile) <> nil) or TFile.Exists(PasFile) then
      Pas := XamlBufferText(PasFile);
    var Key := Text + #0 + Pas;
    if Key = FChecked then
      Exit;
    FChecked := Key;
    var Diags := XamlDiagnostics(Text, Pas, FFile, XamlLintSources(FFile));
    var Same := Length(Diags) = Length(FDiags);
    for var I := 0 to High(Diags) do
      if Same and ((Diags[I].Line <> FDiags[I].Line) or (Diags[I].Col <> FDiags[I].Col) or
        (Diags[I].EndCol <> FDiags[I].EndCol) or (Diags[I].Message <> FDiags[I].Message)) then
        Same := False;
    if Same then
      Exit;
    FDiags := Diags;
    ScheduleColor;
    FGutter.Invalidate;
    UpdateStatus;
  except
    on E: Exception do
      XamlLog(XamlLabel(ExtractFileName(FFile), E.Message));
  end;
end;

procedure TXamlCodePane.FocusEditor;
begin
  if FEdit.CanFocus then
    FEdit.SetFocus;
end;

procedure TXamlCodePane.SaveXaml;
begin
  FlushEdit;
  var Module := (BorlandIDEServices as IOTAModuleServices).FindModule(FFile);
  if Module <> nil then
    Module.Save(False, True);
end;

// F12 : onglet Code de l'unité ; Alt+F12 : le .xaml dans l'éditeur Delphi
procedure TXamlCodePane.GoToCode(AAlt: Boolean);
begin
  FlushEdit;
  if FFile = '' then
    Exit;
  if AAlt then
    (BorlandIDEServices as IOTAActionServices).OpenFile(FFile)
  else
    ShowXamlCode(ChangeFileExt(FFile, '.pas'));
end;

// Touches du volet (avant le contrôle et les raccourcis de l'IDE) ; True : traitée
function TXamlCodePane.HandleKey(AKey: Word; AShift: TShiftState): Boolean;
begin
  Result := True;
  var Ctrl := ssCtrl in AShift;
  if FList.Visible then
    case AKey of
      VK_UP, VK_DOWN, VK_PRIOR, VK_NEXT:
        begin
          var Step := 1;
          if (AKey = VK_PRIOR) or (AKey = VK_NEXT) then
            Step := Max(FList.ClientHeight div FList.ItemHeight - 1, 1);
          if (AKey = VK_UP) or (AKey = VK_PRIOR) then
            Step := -Step;
          FList.ItemIndex := EnsureRange(FList.ItemIndex + Step, 0, FList.Count - 1);
          Exit;
        end;
      VK_RETURN, VK_TAB:
        begin
          AcceptCompletion;
          Exit;
        end;
      VK_ESCAPE:
        begin
          HideCompletion;
          Exit;
        end;
      VK_LEFT, VK_RIGHT, VK_HOME, VK_END:
        HideCompletion;
    end;
  if (AKey = VK_SPACE) and Ctrl then
    ShowCompletion(False)
  else if (AKey = Ord('S')) and Ctrl and not (ssShift in AShift) then
    SaveXaml
  else if (AKey = VK_F12) and not Ctrl then
    GoToCode(ssAlt in AShift)
  else if (AKey = VK_RETURN) and (AShift = []) then
    InsertNewLine
  else if (AKey = VK_TAB) and not Ctrl then
    Indent(ssShift in AShift)
  else if ((AKey = Ord('V')) and Ctrl and not (ssShift in AShift)) or ((AKey = VK_INSERT) and (AShift = [ssShift])) then
    PastePlain
  else
    Result := False;
end;

// Caractère tapé (déjà inséré) : complétion ouverte ou suivie
procedure TXamlCodePane.CharTyped(AChar: Char);
begin
  if FApplying then
    Exit;
  if FList.Visible then
  begin
    if IsNameChar(AChar) or (AChar = #8) or CharInSet(AChar, TriggerChars) then
      ShowCompletion(True)
    else
      HideCompletion;
  end
  else if CharInSet(AChar, TriggerChars) then
    ShowCompletion(True);
end;

// Entrée : même indentation que la ligne, un cran de plus après une balise ouvrante
procedure TXamlCodePane.InsertNewLine;
begin
  HideCompletion;
  var T := EditText;
  var Caret := CaretIndex;
  var LineStart := Caret;
  while (LineStart > 0) and (T[LineStart] <> #10) do
    Dec(LineStart);
  var Line := Copy(T, LineStart + 1, Caret - LineStart);
  var Lead := 0;
  while (Lead < Length(Line)) and ((Line[Lead + 1] = ' ') or (Line[Lead + 1] = #9)) do
    Inc(Lead);
  var IndentText := Copy(Line, 1, Lead);
  var Trimmed := TrimRight(Line);
  if Trimmed.EndsWith('>') and not Trimmed.EndsWith('/>') and not Trimmed.EndsWith('-->') and
    not Trimmed.EndsWith('?>') then
  begin
    // balise ouvrante sur cette ligne (pas une fermante </…>)
    var Open := Trimmed.LastIndexOf('<');
    if (Open >= 0) and (Open + 1 < Length(Trimmed)) and (Trimmed.Chars[Open + 1] <> '/') and
      (Trimmed.Chars[Open + 1] <> '!') then
      IndentText := IndentText + StringOfChar(' ', IndentSize);
  end;
  ReplaceSel(#13 + IndentText);
end;

// Tab / Maj+Tab : indentation du curseur, ou des lignes sélectionnées
procedure TXamlCodePane.Indent(AOut: Boolean);
var
  R: TCharRange;
begin
  HideCompletion;
  SendMessage(FEdit.Handle, EM_EXGETSEL, 0, LPARAM(@R));
  var L1 := SendMessage(FEdit.Handle, EM_EXLINEFROMCHAR, 0, R.cpMin);
  var L2 := SendMessage(FEdit.Handle, EM_EXLINEFROMCHAR, 0, R.cpMax);
  if (L2 > L1) and (R.cpMax = SendMessage(FEdit.Handle, EM_LINEINDEX, L2, 0)) then
    Dec(L2);   // sélection jusqu'au début d'une ligne : celle-ci n'est pas prise
  if (L1 = L2) and not AOut then
  begin
    ReplaceSel(StringOfChar(' ', IndentSize));
    Exit;
  end;
  var A := SendMessage(FEdit.Handle, EM_LINEINDEX, L1, 0);
  var B := SendMessage(FEdit.Handle, EM_LINEINDEX, L2 + 1, 0);
  if B < 0 then
    B := FEdit.GetTextLen
  else
    Dec(B);   // sans la fin de la dernière ligne
  var Block := Copy(RawText, A + 1, B - A);
  var Lines := Block.Split([#13]);
  var Removed := 0;
  for var I := 0 to High(Lines) do
    if AOut then
    begin
      var N := 0;
      while (N < IndentSize) and (N < Length(Lines[I])) and (Lines[I][N + 1] = ' ') do
        Inc(N);
      Lines[I] := Copy(Lines[I], N + 1, MaxInt);
      if I = 0 then
        Removed := N;
    end
    else if Lines[I] <> '' then
      Lines[I] := StringOfChar(' ', IndentSize) + Lines[I];
  var NewBlock := string.Join(#13, Lines);
  SetSel(A, B);
  ReplaceSel(NewBlock);
  if L1 = L2 then
    // une seule ligne (Maj+Tab) : curseur ou sélection gardés, décalés des espaces retirés
    SetSel(Max(A, R.cpMin - Removed), Max(A, R.cpMax - Removed))
  else
    SetSel(A, A + Length(NewBlock));
end;

// Collage en texte brut (pas de mise en forme venue d'ailleurs)
procedure TXamlCodePane.PastePlain;
begin
  if Clipboard.HasFormat(CF_UNICODETEXT) or Clipboard.HasFormat(CF_TEXT) then
    ReplaceSel(Clipboard.AsText);
end;

// Complétion au curseur : mêmes listes que le Code Insight. AAuto : ouverte par un
// caractère tapé (fermée s'il n'y a rien à proposer)
procedure TXamlCodePane.ShowCompletion(AAuto: Boolean);
var
  P: TPoint;
begin
  if FFile = '' then
    Exit;
  var T := EditText;
  var Caret := CaretIndex;
  var Pas := '';
  var PasFile := ChangeFileExt(FFile, '.pas');
  try
    if (XamlFindSourceEditor(PasFile) <> nil) or TFile.Exists(PasFile) then
      Pas := XamlBufferText(PasFile);
  except
  end;
  var Prefix: string;
  var All := XamlCompletionItems(Copy(T, 1, Caret), Copy(T, Caret + 1, 4000), Pas, FFile, Prefix);
  // ce qui commence par le texte tapé d'abord, puis ce qui le contient
  var Starts: TArray<TXamlCompletionItem>;
  var Contains: TArray<TXamlCompletionItem>;
  for var I in All do
    if (Prefix = '') or StartsText(Prefix, I.Text) then
      Starts := Starts + [I]
    else if ContainsText(I.Text, Prefix) then
      Contains := Contains + [I];
  FItems := Starts + Contains;
  if Length(FItems) = 0 then
  begin
    HideCompletion;
    Exit;
  end;
  FListStart := Caret - Length(Prefix);
  FList.Items.BeginUpdate;
  try
    FList.Items.Clear;
    for var I in FItems do
      FList.Items.Add(I.Text);
  finally
    FList.Items.EndUpdate;
  end;
  FList.ItemIndex := 0;
  // taille et place : sous la ligne du curseur, au-dessus s'il n'y a pas la place
  var C := FList.Canvas;
  C.Font.Assign(FList.Font);
  var W := 0;
  for var I in FItems do
    W := Max(W, C.TextWidth(I.Text) + C.TextWidth(I.Detail));
  W := EnsureRange(W + FList.ItemHeight + MulDiv(48, CurrentPPI, 96), MulDiv(220, CurrentPPI, 96),
    MulDiv(560, CurrentPPI, 96));
  var H := Min(Length(FItems), 10) * FList.ItemHeight + 4;
  SendMessage(FEdit.Handle, EM_POSFROMCHAR, WPARAM(@P), FListStart);
  var Pt := FEdit.ClientToParent(Point(P.x, P.y), Self);
  // sous la ligne, sinon au-dessus ; du côté le plus grand, raccourcie à la place disponible
  var Below := FStatus.Top - (Pt.Y + FLineHeight);
  var Above := Pt.Y;
  var Y := Pt.Y + FLineHeight;
  if H > Below then
    if Above > Below then
    begin
      H := Min(H, Max(Above, FList.ItemHeight + 4));
      Y := Pt.Y - H;
    end
    else
      H := Max(Below, FList.ItemHeight + 4);
  H := Max((H - 4) div FList.ItemHeight, 1) * FList.ItemHeight + 4;
  if Y + H > FStatus.Top then
    Y := Max(FStatus.Top - H, 0);
  var X := EnsureRange(Pt.X - FList.ItemHeight, 0, Max(ClientWidth - W, 0));
  FList.SetBounds(X, Y, W, H);
  FList.Visible := True;
  FList.BringToFront;
end;

procedure TXamlCodePane.HideCompletion;
begin
  if FList.Visible then
    FList.Visible := False;
end;

// Proposition choisie : remplace ce qui est tapé ; curseur entre les guillemets d'une
// propriété ; liste suivante (valeurs, gestionnaires, clés) ouverte à la suite
procedure TXamlCodePane.AcceptCompletion;
begin
  var Index := FList.ItemIndex;
  HideCompletion;
  if (Index < 0) or (Index > High(FItems)) then
    Exit;
  var Item := FItems[Index];
  var Caret := CaretIndex;
  SetSel(Min(FListStart, Caret), Caret);
  ReplaceSel(Item.Insert);
  var After := Min(FListStart, Caret) + Length(Item.Insert.Replace(#13#10, #13).Replace(#10, #13)) - Item.CaretBack;
  SetSel(After, After);
  if (Item.CaretBack > 0) or (Item.Kind = xikMarkup) then
    PostMessage(Handle, WM_XAML_COMPLETE, 0, 0);
  FocusEditor;
end;

procedure TXamlCodePane.ListDblClick(Sender: TObject);
begin
  AcceptCompletion;
end;

procedure TXamlCodePane.ListClick(Sender: TObject);
begin
  FocusEditor;
end;

// Ligne de la liste : sorte (lettre colorée), texte, détail à droite
procedure TXamlCodePane.ListDrawItem(Control: TWinControl; Index: Integer; Rect: TRect; State: TOwnerDrawState);
const
  KindLetters: array[0..8] of Char = ('T', 'P', 'E', 'A', 'V', 'X', 'H', '{', 'R');
  KindColors: array[0..8] of TColor = ($C07020, $808000, $1080E0, $A04090, $208020, $808080, $1080E0, $2080B0,
    $6060B0);
begin
  if (Index < 0) or (Index > High(FItems)) then
    Exit;
  var C := FList.Canvas;
  C.FillRect(Rect);
  var Item := FItems[Index];
  var K := EnsureRange(Ord(Item.Kind), 0, 8);
  var Box := System.Types.Rect(Rect.Left + 3, Rect.Top + 3, Rect.Left + Rect.Height - 3, Rect.Bottom - 3);
  var RowBack := C.Brush.Color;
  C.Brush.Color := KindColors[K];
  C.Pen.Color := KindColors[K];
  C.RoundRect(Box.Left, Box.Top, Box.Right, Box.Bottom, 4, 4);
  C.Font.Color := clWhite;
  C.Font.Style := [fsBold];
  C.Brush.Style := bsClear;
  var L := string(KindLetters[K]);
  C.TextOut(Box.Left + (Box.Width - C.TextWidth(L)) div 2, Box.Top + (Box.Height - C.TextHeight(L)) div 2, L);
  C.Brush.Color := RowBack;
  C.Font.Style := [];
  // texte lisible sur le fond de la ligne (sélection claire ou sombre selon le thème)
  var Back := ColorToRGB(C.Brush.Color);
  if (GetRValue(Back) * 299 + GetGValue(Back) * 587 + GetBValue(Back) * 114) div 1000 >= 140 then
    C.Font.Color := clBlack
  else
    C.Font.Color := clWhite;
  C.TextOut(Box.Right + 6, Rect.Top + 2, Item.Text);
  if Item.Detail <> '' then
  begin
    if not (odSelected in State) then
      C.Font.Color := IfThen(C.Font.Color = clBlack, $707070, $A0A0A0);
    C.TextOut(Rect.Right - C.TextWidth(Item.Detail) - 6, Rect.Top + 2, Item.Detail);
  end;
  C.Brush.Style := bsSolid;
end;

procedure TXamlCodePane.MenuPopup(Sender: TObject);
begin
  var Captions: array[0..7] of string;
  Captions[0] := XT(sMenuUndo);
  Captions[1] := XT(sMenuRedo);
  Captions[2] := '-';
  Captions[3] := XT(sMenuCut);
  Captions[4] := XT(sMenuCopy);
  Captions[5] := XT(sMenuPaste);
  Captions[6] := XT(sMenuSelectAll);
  Captions[7] := XamlSyncCaption;
  var State := EditState(True);
  for var I := 0 to FMenu.Items.Count - 1 do
  begin
    var Item := FMenu.Items[I];
    Item.Caption := Captions[Item.Tag];
    case Item.Tag of
      0: Item.Enabled := esCanUndo in State;
      1: Item.Enabled := esCanRedo in State;
      3: Item.Enabled := esCanCut in State;
      4: Item.Enabled := esCanCopy in State;
      5: Item.Enabled := esCanPaste in State;
    end;
  end;
end;

procedure TXamlCodePane.MenuClick(Sender: TObject);
begin
  FocusEditor;
  case TMenuItem(Sender).Tag of
    0: EditAction(eaUndo, True);
    1: EditAction(eaRedo, True);
    3: EditAction(eaCut, True);
    4: EditAction(eaCopy, True);
    5: EditAction(eaPaste, True);
    6: EditAction(eaSelectAll, True);
    7:
      // Synchroniser le code XAML : la frappe en attente d'abord, puis comme le menu Voir
      begin
        FlushEdit;
        if FFile <> '' then
          SyncXamlCode(FFile, ChangeFileExt(FFile, '.pas'), False);
      end;
  end;
end;

function TXamlCodePane.EditAction(AAction: TEditAction; AForce: Boolean): Boolean;
begin
  Result := FEdit.HandleAllocated and (AForce or FEdit.Focused);
  if not Result then
    Exit;
  case AAction of
    eaUndo:
      FEdit.Undo;
    eaRedo:
      SendMessage(FEdit.Handle, EM_REDO, 0, 0);
    eaCut:
      FEdit.CutToClipboard;
    eaCopy:
      FEdit.CopyToClipboard;
    eaPaste:
      PastePlain;
    eaDelete:
      FEdit.ClearSelection;
    eaSelectAll:
      FEdit.SelectAll;
  else
    Result := False;
  end;
end;

function TXamlCodePane.EditState(AForce: Boolean): TEditState;
begin
  Result := [];
  if not FEdit.HandleAllocated or not (AForce or FEdit.Focused) then
    Exit;
  if SendMessage(FEdit.Handle, EM_CANUNDO, 0, 0) <> 0 then
    Include(Result, esCanUndo);
  if SendMessage(FEdit.Handle, EM_CANREDO, 0, 0) <> 0 then
    Include(Result, esCanRedo);
  if FEdit.SelLength > 0 then
    Result := Result + [esCanCut, esCanCopy, esCanDelete];
  if Clipboard.HasFormat(CF_UNICODETEXT) or Clipboard.HasFormat(CF_TEXT) then
    Include(Result, esCanPaste);
  Include(Result, esCanSelectAll);
end;

end.
