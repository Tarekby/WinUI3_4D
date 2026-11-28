{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE.Outline;

// Structure XAML : arbre des éléments du .xaml affiché dans l'onglet Conception, à la
// place du contenu de la fenêtre Structure de RAD Studio (permutation : TToolSwap dans
// WinUI.Xaml.IDE).
//  - Construit par l'analyseur commun (PrepareXaml, mode conception : éléments objets,
//    dans l'ordre du source) ; reconstruit seulement si la forme de l'arbre change.
//  - Clic sur un nœud : élément sélectionné dans l'aperçu (curseur), l'éditeur XAML et
//    l'éditeur Delphi (comme un clic dans l'aperçu), donc aussi dans Propriétés XAML.
//  - Sélection dans l'aperçu, curseur de l'éditeur XAML : nœud sélectionné.
//  - Suppr : élément retiré du XAML (comme Suppr dans l'aperçu), en une modification
//    annulable du tampon.
//  - Glisser-déposer d'un nœud : avant ou après un autre (marque d'insertion native de
//    l'arbre), ou dedans s'il accepte des enfants (nœud surligné) ; l'élément est déplacé
//    dans le XAML (XamlMoveElement), en une modification annulable.
//  - Menu contextuel (et raccourcis) : couper, copier, coller, dupliquer, supprimer,
//    monter, descendre, sélectionner le conteneur (XamlElementCommand, commun avec
//    l'aperçu) ; le presse-papiers reçoit le XAML de l'élément.

interface

uses
  System.Classes, System.Types, Vcl.Controls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Menus, WinUI.Xaml.Loader,
  WinUI.Xaml.CodeGen;

type
  TXamlOutline = class(TPanel)
  private
    type
      /// Position du dépôt par rapport au nœud survolé
      TDropMode = (dpBefore, dpAfter, dpInto);
      /// Place visée par un dépôt dans l'arbre
      TDropPlace = record
        Parent: Integer;      // élément qui recevra le nœud déposé
        Index: Integer;       // rang parmi ses enfants (avant le retrait), -1 : à la fin
        Node: TTreeNode;      // nœud survolé
        Mode: TDropMode;
      end;
    var
    FTree: TTreeView;
    FTimer: TTimer;
    FFile: string;               // .xaml de l'arbre affiché
    FText: string;               // son texte
    FPendingFile, FPendingText: string;
    FElements: TArray<TXamlSourceElement>;
    FNodes: TArray<TTreeNode>;   // élément -> nœud
    FSignature: string;          // forme de l'arbre (balises, noms, parents)
    FUpdating: Boolean;          // sélection posée par le code (pas un clic)
    FDragIndex: Integer;         // élément glissé (fixé au début du glisser), -1 : aucun
    FNotifyPending: Boolean;     // sélection à annoncer au relâchement du bouton
    FMenu: TPopupMenu;
    FMenuItems: array[TXamlElementCommand] of TMenuItem;
    FQuick: TArray<TXamlQuickProperty>;   // propriétés rapides de la sélection (menu ouvert)
    FQuickItems: TArray<TMenuItem>;       // leurs entrées en tête du menu
    FQuickSel: Integer;                   // élément auquel elles s'appliquent
    procedure BuildQuickItems;
    procedure QuickClick(Sender: TObject);
    procedure ApplyQuick(const AName, AValue: string);
    procedure ItemsClick(Sender: TObject);
    procedure BuildMenu;
    procedure MenuPopup(Sender: TObject);
    procedure MenuClick(Sender: TObject);
    procedure TreeContextPopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
    function EnsureCurrent: Boolean;
    procedure Reload(const AText: string);
    procedure ApplyText(const AText: string);
    function IndexOfStart(AStart: Integer): Integer;
    procedure SelectAndNotify(AIndex: Integer);
    procedure RunCommand(ACommand: TXamlElementCommand);
    procedure Tick(Sender: TObject);
    procedure TreeStartDrag(Sender: TObject; var DragObject: TDragObject);
    procedure TreeMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
    procedure Rebuild;
    procedure TreeChange(Sender: TObject; Node: TTreeNode);
    procedure TreeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
    procedure LineColOf(AOffset: Integer; out ALine, ACol: Integer);
    function OffsetOf(ALine, ACol: Integer): Integer;
    procedure SelectIndex(AIndex: Integer);
    function SelectedIndex: Integer;
    procedure NotifySelection(AIndex: Integer);
    function ComputeDrop(X, Y: Integer; out APlace: TDropPlace): Boolean;
    procedure ShowDropMark(const APlace: TDropPlace; AVisible: Boolean);
    procedure TreeDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState; var Accept: Boolean);
    procedure TreeDragDrop(Sender, Source: TObject; X, Y: Integer);
    procedure TreeEndDrag(Sender, Target: TObject; X, Y: Integer);
  public
    constructor Create(AOwner: TComponent); override;
    /// Nouveau texte d'un .xaml (frappe, dépôt, inspecteur) : arbre mis à jour après une pause
    procedure SetText(const AFile, AText: string);
    /// Élément sélectionné dans l'aperçu : « < » de sa balise (ligne, colonne)
    procedure SelectAtTag(ALine, ACol: Integer);
    /// Curseur de l'éditeur XAML : élément le plus intérieur qui le contient
    procedure SelectAtCaret(ALine, ACol: Integer);
  end;

implementation

uses
  Winapi.Windows, Winapi.CommCtrl, System.SysUtils, System.Math, System.UITypes, Vcl.Forms, Vcl.Dialogs, Vcl.StdCtrls,
  ToolsAPI, WinUI.Xaml.Ipc, WinUI.Xaml.IDE,
  WinUI.Xaml.IDE.Code, WinUI.Xaml.IDE.Buffer, WinUI.Xaml.Lang;

const
  TextPause = 250;   // ms après le dernier texte reçu
  sDropRefused: TXamlText = (
    EN: 'XAML Structure: drop refused here (dragged element %d, point %d;%d)';
    FR: 'Structure XAML : dépôt refusé ici (élément glissé %d, point %d;%d)';
    DE: 'XAML-Struktur: Ablegen hier abgelehnt (gezogenes Element %d, Punkt %d;%d)';
    JA: 'XAML 構造: ここにはドロップできません (ドラッグした要素 %d、位置 %d;%d)');
  sDropNoChange: TXamlText = (
    EN: 'XAML Structure: %s could not be moved into %s';
    FR: 'Structure XAML : %s n''a pas pu être déplacé dans %s';
    DE: 'XAML-Struktur: %s konnte nicht nach %s verschoben werden';
    JA: 'XAML 構造: %s を %s に移動できませんでした');

{ TXamlOutline }

constructor TXamlOutline.Create(AOwner: TComponent);
var
  Theming: IOTAIDEThemingServices;
begin
  inherited;
  BevelOuter := bvNone;
  Caption := '';
  FTree := TTreeView.Create(Self);
  FTree.Parent := Self;
  FTree.Align := alClient;
  FTree.BorderStyle := bsNone;
  FTree.ReadOnly := True;
  FTree.HideSelection := False;
  FTree.RowSelect := True;
  FTree.ShowRoot := True;
  FTree.OnChange := TreeChange;
  FTree.OnKeyDown := TreeKeyDown;
  // glisser natif de l'arbre (seuil de Windows) : un simple clic reste une sélection
  FTree.DragMode := dmAutomatic;
  FTree.OnDragOver := TreeDragOver;
  FTree.OnDragDrop := TreeDragDrop;
  FTree.OnEndDrag := TreeEndDrag;
  FTree.OnStartDrag := TreeStartDrag;
  FTree.OnMouseUp := TreeMouseUp;
  FTree.OnContextPopup := TreeContextPopup;
  FDragIndex := -1;
  BuildMenu;
  FTimer := TTimer.Create(Self);
  FTimer.Enabled := False;
  FTimer.Interval := TextPause;
  FTimer.OnTimer := Tick;
  // couleurs du thème de l'IDE (clair, sombre)
  if Supports(BorlandIDEServices, IOTAIDEThemingServices, Theming) and Theming.IDEThemingEnabled then
    Theming.ApplyTheme(Self);
end;

procedure TXamlOutline.SetText(const AFile, AText: string);
begin
  if not SameText(ExtractFileExt(AFile), '.xaml') then
    Exit;
  FPendingFile := AFile;
  FPendingText := AText;
  // autre fichier : tout de suite (passage d'un onglet à l'autre)
  if not SameText(AFile, FFile) then
  begin
    Tick(nil);
    Exit;
  end;
  FTimer.Enabled := False;
  FTimer.Enabled := True;
end;

procedure TXamlOutline.Tick(Sender: TObject);
begin
  FTimer.Enabled := False;
  if FPendingFile = '' then
    Exit;
  if SameText(FPendingFile, FFile) and (FPendingText = FText) then
    Exit;
  try
    Rebuild;
  except
    // XAML illisible : l'arbre précédent reste
  end;
end;

procedure TXamlOutline.Rebuild;
begin
  var Prepared := PrepareXaml(FPendingText, True);
  var NewFile := not SameText(FPendingFile, FFile);
  FFile := FPendingFile;
  FText := FPendingText;
  var Elements := Prepared.Elements;
  var Signature := '';
  for var E in Elements do
    Signature := Signature + E.Tag + '|' + E.Name + '|' + IntToStr(E.Parent) + ';';
  var Sel := SelectedIndex;
  FElements := Elements;
  // même forme (attribut ou texte modifié) : seules les positions changent
  if not NewFile and (Signature = FSignature) then
    Exit;
  FSignature := Signature;
  FUpdating := True;
  FTree.Items.BeginUpdate;
  try
    FTree.Items.Clear;
    SetLength(FNodes, Length(Elements));
    for var I := 0 to High(Elements) do
    begin
      var E := Elements[I];
      var Text := XamlLocalName(E.Tag);
      // nom donné par l'utilisateur (pas les noms générés __xk…)
      if (E.Name <> '') and not E.Name.StartsWith('__xk') then
        Text := Text + '  ' + E.Name;
      var Parent: TTreeNode := nil;
      if (E.Parent >= 0) and (E.Parent < I) then
        Parent := FNodes[E.Parent];
      FNodes[I] := FTree.Items.AddChildObject(Parent, Text, Pointer(I));
    end;
    FTree.FullExpand;
  finally
    FTree.Items.EndUpdate;
    FUpdating := False;
  end;
  // même fichier : la sélection reste sur le même rang si l'élément y est encore
  if not NewFile and (Sel >= 0) and (Sel <= High(FNodes)) then
    SelectIndex(Sel)
  else if Length(FNodes) > 0 then
    FTree.TopItem := FNodes[0];
end;

function TXamlOutline.SelectedIndex: Integer;
begin
  if (FTree.Selected = nil) then
    Exit(-1);
  Result := Integer(FTree.Selected.Data);
end;

procedure TXamlOutline.SelectIndex(AIndex: Integer);
begin
  // arbre pas affiché (fenêtre Structure fermée ou en cours de création) : rien
  if (AIndex < 0) or (AIndex > High(FNodes)) or (FNodes[AIndex] = nil) or not FTree.HandleAllocated then
    Exit;
  FUpdating := True;
  try
    FTree.Selected := FNodes[AIndex];
    FNodes[AIndex].MakeVisible;
  finally
    FUpdating := False;
  end;
end;

procedure TXamlOutline.LineColOf(AOffset: Integer; out ALine, ACol: Integer);
begin
  ALine := 1;
  var LineStart := 1;
  for var K := 1 to Min(AOffset, Length(FText) + 1) - 1 do
    if FText[K] = #10 then
    begin
      Inc(ALine);
      LineStart := K + 1;
    end;
  ACol := AOffset - LineStart + 1;
end;

function TXamlOutline.OffsetOf(ALine, ACol: Integer): Integer;
begin
  Result := 1;
  for var L := 2 to ALine do
  begin
    var P := FText.IndexOf(#10, Result - 1);
    if P < 0 then
      Exit(Length(FText) + 1);
    Result := P + 2;
  end;
  Inc(Result, Max(ACol, 1) - 1);
end;

// Clic (ou flèches) sur un nœud : comme un clic sur l'élément dans l'aperçu
procedure TXamlOutline.TreeChange(Sender: TObject; Node: TTreeNode);
begin
  // seulement un choix de l'utilisateur (clic, flèches : l'arbre a le focus) ; jamais une
  // sélection rétablie par la VCL (fenêtre recréée), qui renverrait un ancien élément
  if FUpdating or (Node = nil) or not FTree.Focused then
    Exit;
  // bouton encore enfoncé (clic, ou début d'un glisser) : annoncé au relâchement, pour ne
  // pas solliciter l'aperçu et les éditeurs pendant le geste
  if GetKeyState(VK_LBUTTON) < 0 then
  begin
    FNotifyPending := True;
    Exit;
  end;
  NotifySelection(Integer(Node.Data));
end;

// Relâchement après un simple clic (la VCL le simule quand aucun glisser ne commence)
procedure TXamlOutline.TreeMouseUp(Sender: TObject; Button: TMouseButton; Shift: TShiftState; X, Y: Integer);
begin
  if (Button = mbLeft) and FNotifyPending and not FTree.Dragging then
  begin
    FNotifyPending := False;
    NotifySelection(SelectedIndex);
  end;
end;

// Début du glisser : l'élément glissé est retenu (la sélection peut encore bouger)
procedure TXamlOutline.TreeStartDrag(Sender: TObject; var DragObject: TDragObject);
begin
  FDragIndex := SelectedIndex;
end;

// Élément AIndex sélectionné dans l'aperçu, l'éditeur XAML et l'éditeur Delphi
procedure TXamlOutline.NotifySelection(AIndex: Integer);
begin
  if (AIndex < 0) or (AIndex > High(FElements)) then
    Exit;
  try
    var E := FElements[AIndex];
    var L2, C2: Integer;
    LineColOf(E.StartTagEnd, L2, C2);
    // aperçu : élément au curseur (sur le nom de la balise) ; il met Propriétés XAML à jour
    XamlPreviewSend(COPYDATA_CARET, Format('%d;%d', [E.Line, E.Col + 1]));
    // éditeur XAML (Monaco) et éditeur Delphi : balise sélectionnée
    if Assigned(GOnPreviewCommand) then
      GOnPreviewCommand(HOST_SELECT, Format('%d;%d;%d;%d', [E.Line, E.Col, L2, C2]));
  except
    on Ex: Exception do
      XamlLog(Ex.Message);
  end;
end;

// Raccourcis des commandes, si le menu ne les a pas déjà pris (Suppr, Ctrl+C…)
procedure TXamlOutline.TreeKeyDown(Sender: TObject; var Key: Word; Shift: TShiftState);
var
  Cmd: TXamlElementCommand;
begin
  if (Key = VK_DELETE) and (Shift = []) then
    Cmd := xecDelete
  else if Shift = [ssCtrl] then
    case Key of
      Ord('X'): Cmd := xecCut;
      Ord('C'): Cmd := xecCopy;
      Ord('V'): Cmd := xecPaste;
      Ord('D'): Cmd := xecDuplicate;
      VK_UP: Cmd := xecMoveUp;
      VK_DOWN: Cmd := xecMoveDown;
    else
      Exit;
    end
  else
    Exit;
  Key := 0;
  RunCommand(Cmd);
end;

{ Commandes (menu contextuel) }

procedure TXamlOutline.BuildMenu;
const
  Keys: array[TXamlElementCommand] of TShortCut = (
    scCtrl or Ord('X'), scCtrl or Ord('C'), scCtrl or Ord('V'), scCtrl or Ord('D'), VK_DELETE,
    scCtrl or VK_UP, scCtrl or VK_DOWN, 0);
begin
  FMenu := TPopupMenu.Create(Self);
  FMenu.OnPopup := MenuPopup;
  for var C := Low(TXamlElementCommand) to High(TXamlElementCommand) do
  begin
    // séparateurs : après Supprimer et après Descendre
    if C in [xecMoveUp, xecSelectParent] then
      FMenu.Items.Add(NewLine);
    var Item := TMenuItem.Create(FMenu);
    Item.Caption := XT(XamlElementCommandTexts[C]);
    Item.ShortCut := Keys[C];
    Item.Tag := Ord(C);
    Item.OnClick := MenuClick;
    FMenu.Items.Add(Item);
    FMenuItems[C] := Item;
  end;
  FTree.PopupMenu := FMenu;
end;

// Ouverture : libellés dans la langue courante, commandes impossibles grisées
procedure TXamlOutline.MenuPopup(Sender: TObject);
var
  R: TXamlCommandResult;
begin
  var Current := EnsureCurrent;
  var Clip := '';
  if Current then
    Clip := XamlClipboardText(Handle);
  for var C := Low(TXamlElementCommand) to High(TXamlElementCommand) do
  begin
    FMenuItems[C].Caption := XT(XamlElementCommandTexts[C]);
    try
      FMenuItems[C].Enabled := Current and XamlElementCommand(FText, FElements, SelectedIndex, C, Clip, R);
    except
      FMenuItems[C].Enabled := False;
    end;
  end;
  BuildQuickItems;
end;

{ Propriétés rapides (en tête du menu, comme les réglages du concepteur VCL) }

const
  // Tag d'une entrée : rang de la propriété * QuickBase + code (0 : par défaut, J + 1 :
  // valeur J, QuickText : saisie d'un texte libre)
  QuickBase = 1000;
  QuickText = QuickBase - 1;

// Entrées des propriétés de la sélection : « Content… » (saisie), puis un sous-menu par
// propriété à choix (valeur actuelle cochée, « (par défaut) » retire l'attribut)
procedure TXamlOutline.BuildQuickItems;
begin
  for var Item in FQuickItems do
    Item.Free;
  FQuickItems := nil;
  FQuick := nil;
  FQuickSel := SelectedIndex;
  if (FQuickSel < 0) or (FText = '') then
    Exit;
  var Items: TArray<string>;
  var HasItems := False;
  try
    FQuick := XamlQuickProperties(FText, FElements, FQuickSel);
    HasItems := XamlItemsOf(FText, FElements[FQuickSel].Start, Items);
  except
    FQuick := nil;
  end;
  if (Length(FQuick) = 0) and not HasItems then
    Exit;
  var At := 0;
  // liste (ComboBox, ListView…) : « Éléments… » d'abord
  if HasItems then
  begin
    var Item := TMenuItem.Create(FMenu);
    Item.Caption := XT(sItemsMenu);
    Item.OnClick := ItemsClick;
    FMenu.Items.Insert(At, Item);
    FQuickItems := FQuickItems + [Item];
    Inc(At);
  end;
  for var I := 0 to High(FQuick) do
  begin
    var Q := FQuick[I];
    var Item := TMenuItem.Create(FMenu);
    if Length(Q.Values) = 0 then
    begin
      Item.Caption := Q.Name + '…';
      Item.Tag := I * QuickBase + QuickText;
      Item.OnClick := QuickClick;
    end
    else
    begin
      Item.Caption := Q.Name;
      for var J := -1 to High(Q.Values) do
      begin
        var Sub := TMenuItem.Create(Item);
        if J < 0 then
          Sub.Caption := XT(sQuickDefault)
        else
          Sub.Caption := Q.Values[J];
        Sub.RadioItem := True;
        Sub.GroupIndex := 1;
        Sub.Checked := ((J < 0) and (Q.Current = '')) or ((J >= 0) and SameText(Q.Values[J], Q.Current));
        Sub.Tag := I * QuickBase + J + 1;
        Sub.OnClick := QuickClick;
        Item.Add(Sub);
      end;
    end;
    FMenu.Items.Insert(At, Item);
    FQuickItems := FQuickItems + [Item];
    Inc(At);
  end;
  var Line := NewLine;
  FMenu.Items.Insert(At, Line);
  FQuickItems := FQuickItems + [Line];
end;

procedure TXamlOutline.QuickClick(Sender: TObject);
begin
  var Tag := (Sender as TMenuItem).Tag;
  var I := Tag div QuickBase;
  var J := Tag mod QuickBase;
  if (I < 0) or (I > High(FQuick)) then
    Exit;
  var Q := FQuick[I];
  if J = QuickText then
  begin
    var Value := Q.Current;
    var IsName := XamlIsNameProperty(Q.Name);
    var Prompt := Q.Name;
    if IsName then
      Prompt := Prompt + ' (' + XT(sQuickNameHint) + ')';
    // nom : vide le retire ; refusé s'il n'est pas un identificateur ou s'il est déjà pris
    while InputQuery(Format(XT(sQuickEditTitle), [Q.Name]), Format(XT(sQuickEditPrompt), [Prompt]), Value) do
    begin
      if IsName then
      begin
        Value := Value.Trim;
        var Err := XamlCheckElementName(FText, Value, Q.Current);
        if Err <> '' then
        begin
          MessageDlg(Err, mtWarning, [mbOK], 0);
          Continue;
        end;
      end;
      ApplyQuick(Q.Name, Value);
      Break;
    end;
  end
  else if J = 0 then
    ApplyQuick(Q.Name, '')
  else if J - 1 <= High(Q.Values) then
    ApplyQuick(Q.Name, Q.Values[J - 1]);
end;

// Attribut AName de l'élément du menu : AValue ('' : retiré), en une modification annulable
procedure TXamlOutline.ApplyQuick(const AName, AValue: string);
var
  Edit: TXamlTextEdit;
begin
  try
    var Sel := FQuickSel;
    // texte changé depuis l'ouverture du menu : les positions ne valent plus
    if not EnsureCurrent or (Sel < 0) or (Sel > High(FElements)) then
      Exit;
    if not XamlSetAttribute(FText, FElements[Sel].Start, AName, AValue, Edit) then
      Exit;
    ApplyText(Copy(FText, 1, Edit.Pos - 1) + Edit.Text + Copy(FText, Edit.Pos + Edit.Len, MaxInt));
    SelectAndNotify(Sel);
  except
    on Ex: Exception do
      XamlLog(Ex.Message);
  end;
end;

// Saisie des éléments d'une liste, un par ligne (lignes vides ignorées) ; False : annulée
function EditItems(const ATitle, APrompt: string; var AItems: TArray<string>): Boolean;
var
  F: TForm;

  // dimensions données à 96 ppp, mises à l'échelle de la fiche
  function Px(V: Integer): Integer;
  begin
    Result := MulDiv(V, F.CurrentPPI, 96);
  end;

begin
  F := TForm.CreateNew(nil);
  try
    F.Caption := ATitle;
    F.BorderIcons := [biSystemMenu];
    F.Position := poMainFormCenter;
    F.Font.Assign(Screen.MessageFont);
    F.ClientWidth := Px(360);
    F.ClientHeight := Px(300);
    F.Constraints.MinWidth := Px(240);
    F.Constraints.MinHeight := Px(200);
    var Lbl := TLabel.Create(F);
    Lbl.Parent := F;
    Lbl.Caption := APrompt;
    Lbl.SetBounds(Px(12), Px(10), Px(336), Px(16));
    var Memo := TMemo.Create(F);
    Memo.Parent := F;
    Memo.SetBounds(Px(12), Px(30), Px(336), Px(222));
    Memo.Anchors := [akLeft, akTop, akRight, akBottom];
    Memo.ScrollBars := ssBoth;
    Memo.WordWrap := False;
    Memo.Lines.Text := string.Join(sLineBreak, AItems);
    var Ok := TButton.Create(F);
    Ok.Parent := F;
    Ok.Caption := XT(sQuickOk);
    Ok.ModalResult := mrOk;
    Ok.SetBounds(Px(192), Px(262), Px(75), Px(26));
    Ok.Anchors := [akRight, akBottom];
    var Cancel := TButton.Create(F);
    Cancel.Parent := F;
    Cancel.Caption := XT(sQuickCancel);
    Cancel.ModalResult := mrCancel;
    Cancel.Cancel := True;
    Cancel.SetBounds(Px(273), Px(262), Px(75), Px(26));
    Cancel.Anchors := [akRight, akBottom];
    F.ActiveControl := Memo;
    Result := F.ShowModal = mrOk;
    if Result then
    begin
      AItems := nil;
      for var Line in Memo.Lines do
        if Line.Trim <> '' then
          AItems := AItems + [Line.Trim];
    end;
  finally
    F.Free;
  end;
end;

// « Éléments… » : éléments de la liste du menu, réécrits en une modification annulable
procedure TXamlOutline.ItemsClick(Sender: TObject);
var
  Items: TArray<string>;
begin
  try
    var Sel := FQuickSel;
    if not EnsureCurrent or (Sel < 0) or (Sel > High(FElements)) or
      not XamlItemsOf(FText, FElements[Sel].Start, Items) then
      Exit;
    var Title := XamlLocalName(FElements[Sel].Tag);
    if (FElements[Sel].Name <> '') and not FElements[Sel].Name.StartsWith('__xk') then
      Title := Title + ' ' + FElements[Sel].Name;
    if not EditItems(Format(XT(sItemsTitle), [Title]), XT(sItemsPrompt), Items) then
      Exit;
    ApplyText(XamlSetItems(FText, FElements[Sel].Start, Items));
    SelectAndNotify(Sel);
  except
    on Ex: Exception do
      XamlLog(Ex.Message);
  end;
end;

procedure TXamlOutline.MenuClick(Sender: TObject);
begin
  RunCommand(TXamlElementCommand((Sender as TMenuItem).Tag));
end;

// Clic droit sur un nœud : il est sélectionné (et annoncé) avant l'ouverture du menu
procedure TXamlOutline.TreeContextPopup(Sender: TObject; MousePos: TPoint; var Handled: Boolean);
begin
  if (MousePos.X < 0) or (MousePos.Y < 0) then
    Exit;   // touche Menu : sélection actuelle
  var Node := FTree.GetNodeAt(MousePos.X, MousePos.Y);
  if (Node = nil) or (Node = FTree.Selected) then
    Exit;
  if FTree.CanFocus then
    FTree.SetFocus;
  FTree.Selected := Node;   // TreeChange l'annonce (arbre focalisé, bouton gauche relâché)
end;

// Arbre au niveau du tampon (frappe pas encore reçue : refait) ; False si le .xaml est illisible
function TXamlOutline.EnsureCurrent: Boolean;
begin
  Result := False;
  if FFile = '' then
    Exit;
  try
    var Current := XamlBufferText(FFile);
    if Current <> FText then
      Reload(Current);
    Result := FText = Current;
  except
    // XAML illisible : commandes indisponibles
  end;
end;

// Arbre refait pour le texte AText du .xaml affiché
procedure TXamlOutline.Reload(const AText: string);
begin
  FPendingFile := FFile;
  FPendingText := AText;
  Rebuild;
end;

// AText dans le tampon du .xaml (une modification annulable), puis arbre refait
procedure TXamlOutline.ApplyText(const AText: string);
begin
  XamlApplyText(FFile, AText);
  Reload(XamlBufferText(FFile));
end;

// Rang de l'élément dont la balise commence en AStart, -1 : aucun
function TXamlOutline.IndexOfStart(AStart: Integer): Integer;
begin
  for var I := 0 to High(FElements) do
    if FElements[I].Start = AStart then
      Exit(I);
  Result := -1;
end;

// Élément AIndex sélectionné dans l'arbre, puis partout (aperçu, éditeurs)
procedure TXamlOutline.SelectAndNotify(AIndex: Integer);
begin
  SelectIndex(AIndex);
  NotifySelection(AIndex);
end;

// Commande sur l'élément sélectionné : une modification annulable du tampon, puis
// l'élément obtenu sélectionné partout (aperçu, éditeurs)
procedure TXamlOutline.RunCommand(ACommand: TXamlElementCommand);
var
  R: TXamlCommandResult;
begin
  try
    if not EnsureCurrent then
      Exit;
    var Clip := '';
    if ACommand = xecPaste then
      Clip := XamlClipboardText(Handle);
    if not XamlElementCommand(FText, FElements, SelectedIndex, ACommand, Clip, R) then
      Exit;
    if R.Copy <> '' then
      XamlSetClipboardText(Handle, R.Copy);
    if R.Text <> '' then
      ApplyText(R.Text);
    // (aucun élément à ce rang : rien)
    if R.Select > 0 then
      SelectAndNotify(IndexOfStart(R.Select));
  except
    on Ex: Exception do
      XamlLog(Ex.Message);
  end;
end;

{ Glisser-déposer }

// Place visée au point (X, Y) pour le nœud glissé (le nœud sélectionné) : avant ou après
// le nœud survolé (son conteneur doit accepter plusieurs enfants), ou dedans (au milieu
// de la ligne, s'il accepte un enfant de plus). False : dépôt impossible ici.
function TXamlOutline.ComputeDrop(X, Y: Integer; out APlace: TDropPlace): Boolean;
begin
  Result := False;
  APlace := Default(TDropPlace);
  var Src := FDragIndex;
  if Src < 0 then
    Src := SelectedIndex;
  // la racine ne se déplace pas
  if (Src <= 0) or (Src > High(FElements)) or (FElements[Src].Parent < 0) then
    Exit;
  var Node := FTree.GetNodeAt(X, Y);
  if Node = nil then
    Exit;
  var T := Integer(Node.Data);
  if (T < 0) or (T > High(FElements)) then
    Exit;
  // ni sur lui-même, ni dans l'un de ses descendants
  if (FElements[T].Start >= FElements[Src].Start) and (FElements[T].Start < FElements[Src].Finish) then
    Exit;
  APlace.Node := Node;
  var R := Node.DisplayRect(False);
  var Rel := Y - R.Top;
  var H := Max(R.Height, 1);
  var Into := XamlCanHoldChild(FText, FElements[T].Start);
  // dedans : milieu de la ligne (ou toute la ligne de la racine)
  if Into and ((FElements[T].Parent < 0) or ((Rel >= H div 4) and (Rel < H - H div 4))) then
  begin
    APlace.Parent := T;
    APlace.Index := -1;
    APlace.Mode := dpInto;
    Exit(True);
  end;
  var Par := FElements[T].Parent;
  if (Par < 0) or (XamlContainerKind(FElements[Par].Tag) <> xcPanel) then
    Exit;
  // rang du nœud survolé parmi les enfants de son conteneur
  var Children := XamlContentChildren(FText, FElements[Par].Start);
  var Rank := -1;
  for var K := 0 to High(Children) do
    if Children[K].Start = FElements[T].Start then
      Rank := K;
  if Rank < 0 then
    Exit;
  APlace.Parent := Par;
  if Rel < H div 2 then
  begin
    APlace.Index := Rank;
    APlace.Mode := dpBefore;
  end
  else
  begin
    APlace.Index := Rank + 1;
    APlace.Mode := dpAfter;
  end;
  Result := True;
end;

// Marque native : trait d'insertion (avant, après) ou nœud surligné (dedans)
procedure TXamlOutline.ShowDropMark(const APlace: TDropPlace; AVisible: Boolean);
begin
  if not FTree.HandleAllocated then
    Exit;
  var Shown := AVisible and (APlace.Node <> nil);
  if Shown and (APlace.Mode <> dpInto) then
    TreeView_SetInsertMark(FTree.Handle, LPARAM(APlace.Node.ItemId), APlace.Mode = dpAfter)
  else
    TreeView_SetInsertMark(FTree.Handle, 0, False);
  if Shown and (APlace.Mode = dpInto) then
    FTree.DropTarget := APlace.Node
  else
    FTree.DropTarget := nil;
end;

procedure TXamlOutline.TreeDragOver(Sender, Source: TObject; X, Y: Integer; State: TDragState;
  var Accept: Boolean);
var
  Place: TDropPlace;
begin
  // au relâchement, la VCL redemande l'accord avec dsDragLeave (DragDone) : il doit
  // rester True pour que OnDragDrop soit appelé ; seule la marque disparaît
  Accept := (Source = FTree) and ComputeDrop(X, Y, Place);
  ShowDropMark(Place, Accept and (State <> dsDragLeave));
end;

procedure TXamlOutline.TreeEndDrag(Sender, Target: TObject; X, Y: Integer);
begin
  ShowDropMark(Default(TDropPlace), False);
  FDragIndex := -1;
  // glisser abandonné : le nœud appuyé reste sélectionné, il est annoncé maintenant
  if FNotifyPending then
  begin
    FNotifyPending := False;
    NotifySelection(SelectedIndex);
  end;
end;

// Dépôt : l'élément glissé est déplacé dans le tampon du .xaml, puis sélectionné
procedure TXamlOutline.TreeDragDrop(Sender, Source: TObject; X, Y: Integer);
var
  Place: TDropPlace;
  NewStart: Integer;
begin
  ShowDropMark(Default(TDropPlace), False);
  try
    var Src := FDragIndex;
    var Current := XamlBufferText(FFile);
    // tampon plus récent que l'arbre (frappe, pause pas écoulée) : arbre refait d'abord,
    // l'élément glissé retrouvé au même rang
    if Current <> FText then
    begin
      Reload(Current);
      FDragIndex := Src;
    end;
    if (Source <> FTree) or not ComputeDrop(X, Y, Place) then
    begin
      XamlLog(Format(XT(sDropRefused), [FDragIndex, X, Y]));
      Exit;
    end;
    if Src < 0 then
      Src := SelectedIndex;
    var S := FElements[Src];
    var New := XamlMoveElement(Current, S.Start, S.Finish, FElements[Place.Parent].Start, Place.Index, NewStart);
    if (New = '') or (New = Current) then
    begin
      XamlLog(Format(XT(sDropNoChange), [XamlLocalName(S.Tag), XamlLocalName(FElements[Place.Parent].Tag)]));
      Exit;
    end;
    FNotifyPending := False;
    ApplyText(New);
    // l'élément déplacé, à sa nouvelle place
    SelectAndNotify(IndexOfStart(NewStart));
  except
    on Ex: Exception do
      XamlLog(Ex.Message);
  end;
end;

procedure TXamlOutline.SelectAtTag(ALine, ACol: Integer);
begin
  for var I := 0 to High(FElements) do
    if (FElements[I].Line = ALine) and (FElements[I].Col = ACol) then
    begin
      SelectIndex(I);
      Exit;
    end;
end;

procedure TXamlOutline.SelectAtCaret(ALine, ACol: Integer);
begin
  if FText = '' then
    Exit;
  var Offset := OffsetOf(ALine, ACol);
  // le plus intérieur : le dernier qui le contient (les enfants suivent leur parent)
  var Best := -1;
  for var I := 0 to High(FElements) do
    if (FElements[I].Start <= Offset) and (Offset < FElements[I].Finish) then
      Best := I;
  if (Best >= 0) and (Best <> SelectedIndex) then
    SelectIndex(Best);
end;

end.
