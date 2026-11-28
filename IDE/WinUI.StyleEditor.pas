{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Éditeur de styles (TWUIStyleBook) : graines,        }
{   aperçu, contrastes, import / export .xaml           }
{                                                       }
{*******************************************************}

unit WinUI.StyleEditor;

// Fiche VCL construite en code (aucun .dfm) : utilisée par l'éditeur de composant du
// TWUIStyleBook dans l'IDE, et utilisable telle quelle par un outil autonome. Les styles
// générés gardent leurs graines dans leur XAML (TWUIStyleManager.TryGetSeedOfXaml) : ils
// se rouvrent ici. Un style écrit à la main s'affiche, s'exporte ou se retire seulement.
// L'aperçu est dessiné avec les couleurs que prennent les aperçus du designer
// (TWUIStyleManager.DesignColorsOfXaml), thème clair.

interface

uses
  System.SysUtils, System.Classes;

/// Édite une liste de styles (XAML). AAppStyle : style de l'application ('' : Fluent).
/// True si l'utilisateur valide (AStyles et AAppStyle sont alors remplacés)
function WUIEditStyles(var AStyles: TArray<string>; var AAppStyle: string): Boolean;

implementation

uses
  Winapi.Windows, Winapi.Messages, System.Types, System.UITypes, System.Math, System.IOUtils,
  Vcl.Graphics, Vcl.Controls, Vcl.Forms, Vcl.StdCtrls, Vcl.ExtCtrls, Vcl.ComCtrls, Vcl.Dialogs,
  WinUI.Interop, WinUI.StyleManager, WinUI.Xaml.Lang;

const
  sTitle: TXamlText = (EN: 'WinUI styles'; FR: 'Styles WinUI'; DE: 'WinUI-Stile'; JA: 'WinUI スタイル');
  sStyles: TXamlText = (EN: 'Embedded styles'; FR: 'Styles embarqués'; DE: 'Eingebettete Stile'; JA: '埋め込みスタイル');
  sNew: TXamlText = (EN: 'New'; FR: 'Nouveau'; DE: 'Neu'; JA: '新規');
  sDuplicate: TXamlText = (EN: 'Duplicate'; FR: 'Dupliquer'; DE: 'Duplizieren'; JA: '複製');
  sDelete: TXamlText = (EN: 'Delete'; FR: 'Supprimer'; DE: 'Löschen'; JA: '削除');
  sImport: TXamlText = (EN: 'Import .xaml…'; FR: 'Importer .xaml…'; DE: '.xaml importieren…'; JA: '.xaml のインポート…');
  sExport: TXamlText = (EN: 'Export .xaml…'; FR: 'Exporter .xaml…'; DE: '.xaml exportieren…'; JA: '.xaml のエクスポート…');
  sName: TXamlText = (EN: 'Name'; FR: 'Nom'; DE: 'Name'; JA: '名前');
  sAccent: TXamlText = (EN: 'Accent color'; FR: 'Couleur d''accent'; DE: 'Akzentfarbe'; JA: 'アクセント カラー');
  sAccentSystem: TXamlText = (EN: 'Windows accent'; FR: 'Accent de Windows'; DE: 'Windows-Akzent'; JA: 'Windows のアクセント');
  sTint: TXamlText = (EN: 'Background tint'; FR: 'Teinte des fonds'; DE: 'Hintergrundtönung'; JA: '背景の色合い');
  sTintNone: TXamlText = (EN: 'Fluent grays'; FR: 'Gris de Fluent'; DE: 'Fluent-Grautöne'; JA: 'Fluent のグレー');
  sChoose: TXamlText = (EN: 'Choose…'; FR: 'Choisir…'; DE: 'Auswählen…'; JA: '選択…');
  sStrength: TXamlText = (EN: 'Tint strength: %d %%'; FR: 'Intensité de la teinte : %d %%'; DE: 'Tönungsstärke: %d %%'; JA: '色合いの強さ: %d %%');
  sDepth: TXamlText = (EN: 'Depth (light theme): %d %%'; FR: 'Profondeur (thème clair) : %d %%'; DE: 'Tiefe (helles Design): %d %%'; JA: '深さ (ライト テーマ): %d %%');
  sRadius: TXamlText = (EN: 'Corner radius'; FR: 'Arrondi'; DE: 'Eckenradius'; JA: '角の丸み');
  sFont: TXamlText = (EN: 'Font'; FR: 'Police'; DE: 'Schriftart'; JA: 'フォント');
  sFluent: TXamlText = (EN: '(Fluent)'; FR: '(Fluent)'; DE: '(Fluent)'; JA: '(Fluent)');
  sTintText: TXamlText = (EN: 'Tint the text too'; FR: 'Teinter aussi le texte'; DE: 'Auch den Text tönen'; JA: 'テキストにも色合いを付ける');
  sAppStyle: TXamlText = (EN: 'Application style (WinUIStyleName)'; FR: 'Style de l''application (WinUIStyleName)';
    DE: 'Anwendungsstil (WinUIStyleName)'; JA: 'アプリケーションのスタイル (WinUIStyleName)');
  sContrastOk: TXamlText = (EN: 'Contrasts OK (WCAG 4.5:1)'; FR: 'Contrastes suffisants (WCAG 4,5:1)';
    DE: 'Kontraste ausreichend (WCAG 4,5:1)'; JA: 'コントラストは十分です (WCAG 4.5:1)');
  sHandWritten: TXamlText = (
    EN: 'Hand-written style: it can be exported or deleted, not edited here.';
    FR: 'Style écrit à la main : il s''exporte ou se supprime, mais ne se modifie pas ici.';
    DE: 'Handgeschriebener Stil: Er kann exportiert oder gelöscht, hier aber nicht bearbeitet werden.';
    JA: '手書きのスタイルです。エクスポートまたは削除はできますが、ここでは編集できません。');
  sNoName: TXamlText = (EN: 'Each style needs a unique name.'; FR: 'Chaque style doit avoir un nom unique.';
    DE: 'Jeder Stil benötigt einen eindeutigen Namen.'; JA: '各スタイルには一意の名前が必要です。');
  sBadXaml: TXamlText = (EN: 'Not a style: %s'; FR: 'Ce n''est pas un style : %s'; DE: 'Kein Stil: %s'; JA: 'スタイルではありません: %s');
  sPreview: TXamlText = (EN: 'Preview'; FR: 'Aperçu'; DE: 'Vorschau'; JA: 'プレビュー');
  sPreviewSub: TXamlText = (EN: 'Secondary text'; FR: 'Texte secondaire'; DE: 'Sekundärer Text'; JA: 'セカンダリ テキスト');
  sButton: TXamlText = (EN: 'Button'; FR: 'Bouton'; DE: 'Schaltfläche'; JA: 'ボタン');
  sAccentButton: TXamlText = (EN: 'Accent'; FR: 'Accent'; DE: 'Akzent'; JA: 'アクセント');
  sCheck: TXamlText = (EN: 'Option'; FR: 'Option'; DE: 'Option'; JA: 'オプション');
  sTyped: TXamlText = (EN: 'Typed text'; FR: 'Texte saisi'; DE: 'Eingegebener Text'; JA: '入力したテキスト');
  sOK: TXamlText = (EN: 'OK'; FR: 'OK'; DE: 'OK'; JA: 'OK');
  sCancel: TXamlText = (EN: 'Cancel'; FR: 'Annuler'; DE: 'Abbrechen'; JA: 'キャンセル');
  sNewName: TXamlText = (EN: 'Style%d'; FR: 'Style%d'; DE: 'Stil%d'; JA: 'Style%d');
  sCopyName: TXamlText = (EN: '%s copy'; FR: '%s copie'; DE: '%s Kopie'; JA: '%s コピー');

type
  TStyleEntry = record
    Xaml: string;
    Seeded: Boolean;
    Seed: TWUIStyleSeed;
  end;

  TWUIStyleEditorForm = class(TForm)
  private
    FEntries: TArray<TStyleEntry>;
    FUpdating: Boolean;
    lbStyles: TListBox;
    btnNew, btnDup, btnDel, btnImport, btnExport: TButton;
    pnlSeed: TPanel;
    edName: TEdit;
    shAccent, shTint: TShape;
    chkAccentSys, chkTintNone, chkTintText, chkApp: TCheckBox;
    btnAccent, btnTint: TButton;
    lblStrength, lblDepth: TLabel;
    tbStrength, tbDepth: TTrackBar;
    cbRadius, cbFont: TComboBox;
    lblInfo: TLabel;
    pbPreview: TPaintBox;
    dlgColor: TColorDialog;
    dlgOpen: TOpenDialog;
    dlgSave: TSaveDialog;
    function Current: Integer;
    /// Pixels de conception (96 ppp) -> pixels de la fenêtre : dans l'IDE (souvent à
    /// 125 ou 150 %), la police suit le ppp, les positions doivent le suivre aussi
    function S(V: Integer): Integer;
    function AddLabel(AParent: TWinControl; const AText: string; ALeft, ATop: Integer): TLabel;
    function AddButton(AParent: TWinControl; const AText: string; ALeft, ATop, AWidth: Integer;
      AClick: TNotifyEvent): TButton;
    procedure BuildUI;
    procedure RefreshList;
    procedure ShowEntry;
    procedure SeedChanged(Sender: TObject);
    procedure ListClick(Sender: TObject);
    procedure NewClick(Sender: TObject);
    procedure DupClick(Sender: TObject);
    procedure DelClick(Sender: TObject);
    procedure ImportClick(Sender: TObject);
    procedure ExportClick(Sender: TObject);
    procedure AccentClick(Sender: TObject);
    procedure TintClick(Sender: TObject);
    procedure AppClick(Sender: TObject);
    procedure PreviewPaint(Sender: TObject);
    procedure FormCloseQuery(Sender: TObject; var CanClose: Boolean);
    function UniqueName(const ABase: string): string;
  public
    AppStyle: string;
    constructor CreateEditor(const AStyles: TArray<string>; const AAppStyle: string);
    function Styles: TArray<string>;
  end;

function RgbToColor(ARgb: Cardinal): TColor;
begin
  Result := RGB((ARgb shr 16) and $FF, (ARgb shr 8) and $FF, ARgb and $FF);
end;

function ColorToRgb24(AColor: TColor): Cardinal;
begin
  var C := Cardinal(ColorToRGB(AColor));
  Result := (Cardinal(GetRValue(C)) shl 16) or (Cardinal(GetGValue(C)) shl 8) or GetBValue(C);
end;

{ TWUIStyleEditorForm }

constructor TWUIStyleEditorForm.CreateEditor(const AStyles: TArray<string>; const AAppStyle: string);
begin
  CreateNew(nil);
  AppStyle := AAppStyle;
  for var X in AStyles do
  begin
    var E: TStyleEntry;
    E.Xaml := X;
    E.Seeded := TWUIStyleManager.TryGetSeedOfXaml(X, E.Seed);
    if E.Seed.Name = '' then
      E.Seed.Name := TWUIStyleManager.XamlStyleName(X);
    FEntries := FEntries + [E];
  end;
  BuildUI;
  RefreshList;
  if lbStyles.Count > 0 then
    lbStyles.ItemIndex := 0;
  ShowEntry;
end;

function TWUIStyleEditorForm.AddLabel(AParent: TWinControl; const AText: string; ALeft, ATop: Integer): TLabel;
begin
  Result := TLabel.Create(Self);
  Result.Parent := AParent;
  Result.Caption := AText;
  Result.SetBounds(ALeft, ATop, S(200), S(17));
end;

function TWUIStyleEditorForm.AddButton(AParent: TWinControl; const AText: string; ALeft, ATop, AWidth: Integer;
  AClick: TNotifyEvent): TButton;
begin
  Result := TButton.Create(Self);
  Result.Parent := AParent;
  Result.Caption := AText;
  Result.SetBounds(ALeft, ATop, AWidth, S(27));
  Result.OnClick := AClick;
end;

procedure TWUIStyleEditorForm.BuildUI;
begin
  Caption := XT(sTitle);
  Position := poScreenCenter;
  BorderStyle := bsSizeable;
  Font.Name := 'Segoe UI';
  Font.Size := 9;
  ClientWidth := S(900);
  ClientHeight := S(560);
  Constraints.MinWidth := S(900);
  Constraints.MinHeight := S(560);
  OnCloseQuery := FormCloseQuery;
  dlgColor := TColorDialog.Create(Self);
  dlgColor.Options := [cdFullOpen, cdAnyColor];
  dlgOpen := TOpenDialog.Create(Self);
  dlgOpen.Filter := 'XAML (*.xaml)|*.xaml';
  dlgOpen.Options := dlgOpen.Options + [ofAllowMultiSelect, ofFileMustExist];
  dlgSave := TSaveDialog.Create(Self);
  dlgSave.Filter := 'XAML (*.xaml)|*.xaml';
  dlgSave.DefaultExt := 'xaml';
  dlgSave.Options := dlgSave.Options + [ofOverwritePrompt];

  // gauche : liste des styles
  var Left := TPanel.Create(Self);
  Left.Parent := Self;
  Left.Align := alLeft;
  Left.Width := S(210);
  Left.BevelOuter := bvNone;
  AddLabel(Left, XT(sStyles), S(12), S(12));
  lbStyles := TListBox.Create(Self);
  lbStyles.Parent := Left;
  lbStyles.SetBounds(S(12), S(32), S(186), S(300));
  lbStyles.Anchors := [akLeft, akTop, akRight, akBottom];
  lbStyles.OnClick := ListClick;
  btnNew := AddButton(Left, XT(sNew), S(12), S(340), S(90), NewClick);
  btnDup := AddButton(Left, XT(sDuplicate), S(108), S(340), S(90), DupClick);
  btnDel := AddButton(Left, XT(sDelete), S(12), S(372), S(186), DelClick);
  btnImport := AddButton(Left, XT(sImport), S(12), S(404), S(186), ImportClick);
  btnExport := AddButton(Left, XT(sExport), S(12), S(436), S(186), ExportClick);
  for var B in [btnNew, btnDup, btnDel, btnImport, btnExport] do
    B.Anchors := [akLeft, akBottom];
  lbStyles.Height := S(300);

  // bas : application, OK / Annuler
  var Bottom := TPanel.Create(Self);
  Bottom.Parent := Self;
  Bottom.Align := alBottom;
  Bottom.Height := S(48);
  Bottom.BevelOuter := bvNone;
  chkApp := TCheckBox.Create(Self);
  chkApp.Parent := Bottom;
  chkApp.Caption := XT(sAppStyle);
  chkApp.SetBounds(S(12), S(14), S(360), S(20));
  chkApp.OnClick := AppClick;
  var Ok := AddButton(Bottom, XT(sOK), ClientWidth - S(196), S(10), S(88), nil);
  Ok.ModalResult := mrOk;
  Ok.Default := True;
  Ok.Anchors := [akRight, akTop];
  var Cancel := AddButton(Bottom, XT(sCancel), ClientWidth - S(100), S(10), S(88), nil);
  Cancel.ModalResult := mrCancel;
  Cancel.Cancel := True;
  Cancel.Anchors := [akRight, akTop];

  // milieu : graines
  // droite : aperçu (avant les graines, qui prennent la place restante)
  pbPreview := TPaintBox.Create(Self);
  pbPreview.Parent := Self;
  pbPreview.Align := alRight;
  pbPreview.Width := S(380);
  pbPreview.AlignWithMargins := True;
  pbPreview.Margins.SetBounds(S(8), S(12), S(12), S(8));
  pbPreview.OnPaint := PreviewPaint;

  pnlSeed := TPanel.Create(Self);
  pnlSeed.Parent := Self;
  pnlSeed.Align := alClient;
  pnlSeed.BevelOuter := bvNone;
  AddLabel(pnlSeed, XT(sName), S(8), S(12));
  edName := TEdit.Create(Self);
  edName.Parent := pnlSeed;
  edName.SetBounds(S(8), S(32), S(280), S(25));
  edName.OnChange := SeedChanged;

  AddLabel(pnlSeed, XT(sAccent), S(8), S(68));
  shAccent := TShape.Create(Self);
  shAccent.Parent := pnlSeed;
  shAccent.SetBounds(S(8), S(88), S(40), S(27));
  btnAccent := AddButton(pnlSeed, XT(sChoose), S(56), S(88), S(90), AccentClick);
  chkAccentSys := TCheckBox.Create(Self);
  chkAccentSys.Parent := pnlSeed;
  chkAccentSys.Caption := XT(sAccentSystem);
  chkAccentSys.SetBounds(S(156), S(92), S(140), S(20));
  chkAccentSys.OnClick := SeedChanged;

  AddLabel(pnlSeed, XT(sTint), S(8), S(126));
  shTint := TShape.Create(Self);
  shTint.Parent := pnlSeed;
  shTint.SetBounds(S(8), S(146), S(40), S(27));
  btnTint := AddButton(pnlSeed, XT(sChoose), S(56), S(146), S(90), TintClick);
  chkTintNone := TCheckBox.Create(Self);
  chkTintNone.Parent := pnlSeed;
  chkTintNone.Caption := XT(sTintNone);
  chkTintNone.SetBounds(S(156), S(150), S(140), S(20));
  chkTintNone.OnClick := SeedChanged;

  lblStrength := AddLabel(pnlSeed, '', S(8), S(184));
  tbStrength := TTrackBar.Create(Self);
  tbStrength.Parent := pnlSeed;
  tbStrength.SetBounds(S(0), S(202), S(296), S(30));
  tbStrength.Max := 60;
  tbStrength.Frequency := 5;
  tbStrength.OnChange := SeedChanged;
  lblDepth := AddLabel(pnlSeed, '', S(8), S(238));
  tbDepth := TTrackBar.Create(Self);
  tbDepth.Parent := pnlSeed;
  tbDepth.SetBounds(S(0), S(256), S(296), S(30));
  tbDepth.Max := 100;
  tbDepth.Frequency := 10;
  tbDepth.OnChange := SeedChanged;

  AddLabel(pnlSeed, XT(sRadius), S(8), S(294));
  cbRadius := TComboBox.Create(Self);
  cbRadius.Parent := pnlSeed;
  cbRadius.Style := csDropDownList;
  cbRadius.SetBounds(S(8), S(314), S(130), S(25));
  cbRadius.Items.Add(XT(sFluent));
  for var I := 0 to 16 do
    cbRadius.Items.Add(IntToStr(I));
  cbRadius.OnChange := SeedChanged;
  AddLabel(pnlSeed, XT(sFont), S(150), S(294));
  cbFont := TComboBox.Create(Self);
  cbFont.Parent := pnlSeed;
  cbFont.SetBounds(S(150), S(314), S(138), S(25));
  cbFont.Items.Add(XT(sFluent));
  for var F in ['Segoe UI', 'Segoe UI Variable Display', 'Georgia', 'Cascadia Code', 'Bahnschrift', 'Calibri'] do
    cbFont.Items.Add(F);
  cbFont.OnChange := SeedChanged;
  chkTintText := TCheckBox.Create(Self);
  chkTintText.Parent := pnlSeed;
  chkTintText.Caption := XT(sTintText);
  chkTintText.SetBounds(S(8), S(352), S(280), S(20));
  chkTintText.OnClick := SeedChanged;
  lblInfo := AddLabel(pnlSeed, '', S(8), S(382));
  lblInfo.AutoSize := False;
  lblInfo.WordWrap := True;
  lblInfo.SetBounds(S(8), S(382), S(284), S(110));
end;

function TWUIStyleEditorForm.S(V: Integer): Integer;
begin
  Result := MulDiv(V, CurrentPPI, 96);
end;

function TWUIStyleEditorForm.Current: Integer;
begin
  Result := lbStyles.ItemIndex;
  if (Result < 0) or (Result >= Length(FEntries)) then
    Result := -1;
end;

procedure TWUIStyleEditorForm.RefreshList;
begin
  var Idx := lbStyles.ItemIndex;
  lbStyles.Items.BeginUpdate;
  try
    lbStyles.Items.Clear;
    for var E in FEntries do
    begin
      var N := E.Seed.Name;
      if SameText(N, AppStyle) and (N <> '') then
        N := N + '  ★';
      lbStyles.Items.Add(N);
    end;
  finally
    lbStyles.Items.EndUpdate;
  end;
  lbStyles.ItemIndex := Min(Idx, lbStyles.Count - 1);
end;

procedure TWUIStyleEditorForm.ShowEntry;
begin
  var I := Current;
  FUpdating := True;
  try
    var Has := I >= 0;
    var Editable := Has and FEntries[I].Seeded;
    for var C in TArray<TControl>.Create(edName, btnAccent, chkAccentSys, btnTint, chkTintNone, tbStrength,
      tbDepth, cbRadius, cbFont, chkTintText) do
      C.Enabled := Editable;
    btnDup.Enabled := Has;
    btnDel.Enabled := Has;
    btnExport.Enabled := Has;
    chkApp.Enabled := Has;
    if not Has then
    begin
      lblInfo.Caption := '';
      chkApp.Checked := False;
      pbPreview.Invalidate;
      Exit;
    end;
    var S := FEntries[I].Seed;
    edName.Text := S.Name;
    chkApp.Checked := SameText(S.Name, AppStyle);
    chkAccentSys.Checked := S.Accent = WUI_ACCENT_SYSTEM;
    if S.Accent <> WUI_ACCENT_SYSTEM then
      shAccent.Brush.Color := RgbToColor(S.Accent)
    else
      shAccent.Brush.Color := clBtnFace;
    chkTintNone.Checked := S.Tint = WUI_ACCENT_SYSTEM;
    if S.Tint <> WUI_ACCENT_SYSTEM then
      shTint.Brush.Color := RgbToColor(S.Tint)
    else
      shTint.Brush.Color := clBtnFace;
    tbStrength.Position := Round(S.TintStrength * 100);
    tbDepth.Position := Round(S.TintDepth * 100);
    if S.CornerRadius < 0 then
      cbRadius.ItemIndex := 0
    else
      cbRadius.ItemIndex := Min(S.CornerRadius, 16) + 1;
    if S.FontFamily = '' then
      cbFont.ItemIndex := 0
    else
      cbFont.Text := S.FontFamily;
    chkTintText.Checked := S.TintText;
  finally
    FUpdating := False;
  end;
  lblStrength.Caption := Format(XT(sStrength), [tbStrength.Position]);
  lblDepth.Caption := Format(XT(sDepth), [tbDepth.Position]);
  if FEntries[I].Seeded then
  begin
    var W := TWUIStyleManager.ContrastWarnings(FEntries[I].Seed);
    if Length(W) = 0 then
    begin
      lblInfo.Font.Color := clGreen;
      lblInfo.Caption := XT(sContrastOk);
    end
    else
    begin
      lblInfo.Font.Color := clRed;
      lblInfo.Caption := string.Join(sLineBreak, W);
    end;
  end
  else
  begin
    lblInfo.Font.Color := clWindowText;
    lblInfo.Caption := XT(sHandWritten);
  end;
  pbPreview.Invalidate;
end;

procedure TWUIStyleEditorForm.SeedChanged(Sender: TObject);
begin
  if FUpdating then
    Exit;
  var I := Current;
  if (I < 0) or not FEntries[I].Seeded then
    Exit;
  var S := FEntries[I].Seed;
  var OldName := S.Name;
  S.Name := Trim(edName.Text);
  if chkAccentSys.Checked then
    S.Accent := WUI_ACCENT_SYSTEM
  else if S.Accent = WUI_ACCENT_SYSTEM then
    S.Accent := $0078D4;
  if chkTintNone.Checked then
    S.Tint := WUI_ACCENT_SYSTEM
  else if S.Tint = WUI_ACCENT_SYSTEM then
    S.Tint := $4A6E8F;
  S.TintStrength := tbStrength.Position / 100;
  S.TintDepth := tbDepth.Position / 100;
  if cbRadius.ItemIndex <= 0 then
    S.CornerRadius := -1
  else
    S.CornerRadius := cbRadius.ItemIndex - 1;
  if (cbFont.ItemIndex = 0) or (Trim(cbFont.Text) = '') or (cbFont.Text = XT(sFluent)) then
    S.FontFamily := ''
  else
    S.FontFamily := Trim(cbFont.Text);
  S.TintText := chkTintText.Checked;
  FEntries[I].Seed := S;
  if S.Name <> '' then
    FEntries[I].Xaml := TWUIStyleManager.GenerateXaml(S);
  // style de l'application renommé : suivi
  if SameText(OldName, AppStyle) and (OldName <> '') then
    AppStyle := S.Name;
  if S.Name <> OldName then
  begin
    lbStyles.Items[I] := S.Name;
    RefreshList;
  end;
  ShowEntry;
end;

procedure TWUIStyleEditorForm.ListClick(Sender: TObject);
begin
  ShowEntry;
end;

function TWUIStyleEditorForm.UniqueName(const ABase: string): string;

  function Taken(const N: string): Boolean;
  begin
    for var E in FEntries do
      if SameText(E.Seed.Name, N) then
        Exit(True);
    Result := SameText(N, TWUIStyleManager.SystemStyleName);
  end;

begin
  Result := ABase;
  var K := 2;
  while Taken(Result) do
  begin
    Result := ABase + ' ' + IntToStr(K);
    Inc(K);
  end;
end;

procedure TWUIStyleEditorForm.NewClick(Sender: TObject);
var
  E: TStyleEntry;
begin
  E.Seed := TWUIStyleSeed.Create(UniqueName(Format(XT(sNewName), [Length(FEntries) + 1])));
  E.Seed.Accent := $0F7B8A;
  E.Seed.Tint := $4A6E8F;
  E.Seed.TintStrength := 0.22;
  E.Seed.TintDepth := 0.6;
  E.Seeded := True;
  E.Xaml := TWUIStyleManager.GenerateXaml(E.Seed);
  FEntries := FEntries + [E];
  RefreshList;
  lbStyles.ItemIndex := High(FEntries);
  ShowEntry;
  edName.SetFocus;
end;

procedure TWUIStyleEditorForm.DupClick(Sender: TObject);
begin
  var I := Current;
  if I < 0 then
    Exit;
  var E := FEntries[I];
  var N := UniqueName(Format(XT(sCopyName), [E.Seed.Name]));
  if E.Seeded then
  begin
    E.Seed.Name := N;
    E.Xaml := TWUIStyleManager.GenerateXaml(E.Seed);
  end
  else
  begin
    E.Xaml := E.Xaml.Replace('>' + E.Seed.Name + '<', '>' + N + '<');
    E.Seed.Name := N;
  end;
  FEntries := FEntries + [E];
  RefreshList;
  lbStyles.ItemIndex := High(FEntries);
  ShowEntry;
end;

procedure TWUIStyleEditorForm.DelClick(Sender: TObject);
begin
  var I := Current;
  if I < 0 then
    Exit;
  if SameText(FEntries[I].Seed.Name, AppStyle) then
    AppStyle := '';
  Delete(FEntries, I, 1);
  RefreshList;
  if lbStyles.Count > 0 then
    lbStyles.ItemIndex := Min(I, lbStyles.Count - 1);
  ShowEntry;
end;

procedure TWUIStyleEditorForm.ImportClick(Sender: TObject);
begin
  if not dlgOpen.Execute then
    Exit;
  for var F in dlgOpen.Files do
  begin
    var X := TFile.ReadAllText(F, TEncoding.UTF8);
    var E: TStyleEntry;
    E.Seeded := TWUIStyleManager.TryGetSeedOfXaml(X, E.Seed);
    var N := TWUIStyleManager.XamlStyleName(X);
    if not X.Contains('<ResourceDictionary') and not X.Contains('<Color') then
    begin
      MessageDlg(Format(XT(sBadXaml), [ExtractFileName(F)]), mtError, [mbOK], 0);
      Continue;
    end;
    if N = '' then
    begin
      // style sans nom : celui du fichier
      N := UniqueName(TPath.GetFileNameWithoutExtension(F));
      X := WUIResourceDictionaryXaml(X);
      X := X.Insert(X.IndexOf('>') + 1, #13#10'<x:String x:Key="WUIStyleName">' + N + '</x:String>');
    end;
    E.Xaml := X;
    E.Seed.Name := N;
    // même nom : remplacé
    var Found := -1;
    for var K := 0 to High(FEntries) do
      if SameText(FEntries[K].Seed.Name, N) then
        Found := K;
    if Found >= 0 then
      FEntries[Found] := E
    else
      FEntries := FEntries + [E];
  end;
  RefreshList;
  if lbStyles.ItemIndex < 0 then
    lbStyles.ItemIndex := lbStyles.Count - 1;
  ShowEntry;
end;

procedure TWUIStyleEditorForm.ExportClick(Sender: TObject);
begin
  var I := Current;
  if I < 0 then
    Exit;
  dlgSave.FileName := FEntries[I].Seed.Name + '.xaml';
  if dlgSave.Execute then
    TFile.WriteAllText(dlgSave.FileName, FEntries[I].Xaml, TEncoding.UTF8);
end;

procedure TWUIStyleEditorForm.AccentClick(Sender: TObject);
begin
  var I := Current;
  if I < 0 then
    Exit;
  if FEntries[I].Seed.Accent <> WUI_ACCENT_SYSTEM then
    dlgColor.Color := RgbToColor(FEntries[I].Seed.Accent);
  if not dlgColor.Execute then
    Exit;
  FEntries[I].Seed.Accent := ColorToRgb24(dlgColor.Color);
  FUpdating := True;
  chkAccentSys.Checked := False;
  FUpdating := False;
  SeedChanged(nil);
end;

procedure TWUIStyleEditorForm.TintClick(Sender: TObject);
begin
  var I := Current;
  if I < 0 then
    Exit;
  if FEntries[I].Seed.Tint <> WUI_ACCENT_SYSTEM then
    dlgColor.Color := RgbToColor(FEntries[I].Seed.Tint);
  if not dlgColor.Execute then
    Exit;
  FEntries[I].Seed.Tint := ColorToRgb24(dlgColor.Color);
  FUpdating := True;
  chkTintNone.Checked := False;
  FUpdating := False;
  SeedChanged(nil);
end;

procedure TWUIStyleEditorForm.AppClick(Sender: TObject);
begin
  if FUpdating then
    Exit;
  var I := Current;
  if I < 0 then
    Exit;
  if chkApp.Checked then
    AppStyle := FEntries[I].Seed.Name
  else if SameText(AppStyle, FEntries[I].Seed.Name) then
    AppStyle := '';
  RefreshList;
end;

procedure TWUIStyleEditorForm.FormCloseQuery(Sender: TObject; var CanClose: Boolean);
begin
  if ModalResult <> mrOk then
    Exit;
  // noms présents et uniques
  for var I := 0 to High(FEntries) do
  begin
    var N := FEntries[I].Seed.Name;
    var Bad := (Trim(N) = '') or SameText(N, TWUIStyleManager.SystemStyleName);
    for var K := 0 to I - 1 do
      Bad := Bad or SameText(FEntries[K].Seed.Name, N);
    if Bad then
    begin
      lbStyles.ItemIndex := I;
      ShowEntry;
      MessageDlg(XT(sNoName), mtWarning, [mbOK], 0);
      CanClose := False;
      Exit;
    end;
  end;
end;

function TWUIStyleEditorForm.Styles: TArray<string>;
begin
  Result := nil;
  for var E in FEntries do
    Result := Result + [E.Xaml];
end;

// Aperçu (thème clair) : couleurs des aperçus du designer pour ce style
procedure TWUIStyleEditorForm.PreviewPaint(Sender: TObject);
var
  C: TCanvas;
  D: TWUIStyleDesignColors;
  Radius: Integer;

  function Pick(AStyle: Cardinal; ADefault: TColor): TColor;
  begin
    if AStyle = WUI_ACCENT_SYSTEM then
      Result := ADefault
    else
      Result := RgbToColor(AStyle);
  end;

  function Sc(V: Integer): Integer;
  begin
    Result := MulDiv(V, CurrentPPI, 96);
  end;

  procedure Box(R: TRect; AFill, AStroke: TColor; ARadius: Integer);
  begin
    C.Brush.Color := AFill;
    C.Pen.Color := AStroke;
    C.RoundRect(R.Left, R.Top, R.Right, R.Bottom, Sc(ARadius * 2), Sc(ARadius * 2));
  end;

  procedure Text(R: TRect; const S: string; AColor: TColor; AFlags: Cardinal = DT_LEFT);
  begin
    C.Brush.Style := bsClear;
    C.Font.Color := AColor;
    DrawText(C.Handle, PChar(S), -1, R, AFlags or DT_VCENTER or DT_SINGLELINE or DT_NOPREFIX);
    C.Brush.Style := bsSolid;
  end;

begin
  C := pbPreview.Canvas;
  var I := Current;
  D := TWUIStyleDesignColors.Empty;
  var FontName := 'Segoe UI';
  if I >= 0 then
  begin
    D := TWUIStyleManager.DesignColorsOfXaml(FEntries[I].Xaml);
    if FEntries[I].Seeded and (FEntries[I].Seed.FontFamily <> '') then
      FontName := FEntries[I].Seed.FontFamily;
  end;
  Radius := 4;
  if D.CornerRadius >= 0 then
    Radius := D.CornerRadius;
  var Bg := Pick(D.Background, TColor($F3F3F3));
  var Card := Pick(D.Card, TColor($FBFBFB));
  var Fill := Pick(D.Fill, TColor($FFFFFF));
  var Stroke := Pick(D.Stroke, TColor($E5E5E5));
  var Strong := Pick(D.StrokeStrong, TColor($868686));
  var Txt := Pick(D.Text, TColor($1A1A1A));
  var Txt2 := Pick(D.TextSecondary, TColor($5D5D5D));
  var Acc := Pick(D.Accent, TColor($B85F00));
  var W := pbPreview.Width;
  C.Brush.Color := Bg;
  C.Pen.Color := Bg;
  C.FillRect(pbPreview.ClientRect);
  C.Font.Name := FontName;
  // carte
  var R := Rect(Sc(16), Sc(16), W - Sc(16), Sc(16) + Sc(300));
  Box(R, Card, Stroke, Radius * 2);
  C.Font.Height := -Sc(20);
  C.Font.Style := [fsBold];
  Text(Rect(R.Left + Sc(20), R.Top + Sc(14), R.Right, R.Top + Sc(44)), XT(sPreview), Txt);
  C.Font.Style := [];
  C.Font.Height := -Sc(14);
  Text(Rect(R.Left + Sc(20), R.Top + Sc(46), R.Right, R.Top + Sc(66)), XT(sPreviewSub), Txt2);
  // boutons
  var Y := R.Top + Sc(84);
  var B := Rect(R.Left + Sc(20), Y, R.Left + Sc(140), Y + Sc(32));
  Box(B, Fill, Stroke, Radius);
  Text(B, XT(sButton), Txt, DT_CENTER);
  B.Offset(Sc(132), 0);
  Box(B, Acc, Acc, Radius);
  Text(B, XT(sAccentButton), clWhite, DT_CENTER);
  // champ de saisie
  Y := Y + Sc(48);
  var E := Rect(R.Left + Sc(20), Y, R.Left + Sc(272), Y + Sc(32));
  Box(E, Fill, Stroke, Radius);
  C.Pen.Color := Acc;
  C.Brush.Color := Acc;
  C.FillRect(Rect(E.Left + Sc(2), E.Bottom - Sc(2), E.Right - Sc(2), E.Bottom));
  Text(Rect(E.Left + Sc(10), E.Top, E.Right, E.Bottom), XT(sTyped), Txt);
  // case cochée et interrupteur
  Y := Y + Sc(48);
  var K := Rect(R.Left + Sc(20), Y + Sc(6), R.Left + Sc(40), Y + Sc(26));
  Box(K, Acc, Acc, 2);
  C.Pen.Color := clWhite;
  C.Pen.Width := Sc(2);
  C.MoveTo(K.Left + Sc(4), K.Top + Sc(10));
  C.LineTo(K.Left + Sc(8), K.Top + Sc(14));
  C.LineTo(K.Left + Sc(16), K.Top + Sc(5));
  C.Pen.Width := 1;
  Text(Rect(K.Right + Sc(8), K.Top, K.Right + Sc(120), K.Bottom), XT(sCheck), Txt);
  var T := Rect(R.Left + Sc(160), Y + Sc(6), R.Left + Sc(200), Y + Sc(26));
  C.Brush.Color := Acc;
  C.Pen.Color := Acc;
  C.RoundRect(T.Left, T.Top, T.Right, T.Bottom, T.Height, T.Height);
  C.Brush.Color := clWhite;
  C.Pen.Color := clWhite;
  C.Ellipse(T.Right - Sc(17), T.Top + Sc(3), T.Right - Sc(3), T.Bottom - Sc(3));
  // curseur
  Y := Y + Sc(48);
  C.Pen.Color := Strong;
  C.Brush.Color := Strong;
  C.FillRect(Rect(R.Left + Sc(20), Y + Sc(9), R.Left + Sc(272), Y + Sc(11)));
  C.Brush.Color := Acc;
  C.FillRect(Rect(R.Left + Sc(20), Y + Sc(9), R.Left + Sc(150), Y + Sc(11)));
  C.Brush.Color := clWhite;
  C.Pen.Color := Stroke;
  C.Ellipse(R.Left + Sc(140), Y, R.Left + Sc(160), Y + Sc(20));
  C.Brush.Color := Acc;
  C.Pen.Color := Acc;
  C.Ellipse(R.Left + Sc(145), Y + Sc(5), R.Left + Sc(155), Y + Sc(15));
end;

function WUIEditStyles(var AStyles: TArray<string>; var AAppStyle: string): Boolean;
begin
  var F := TWUIStyleEditorForm.CreateEditor(AStyles, AAppStyle);
  try
    Result := F.ShowModal = mrOk;
    if Result then
    begin
      AStyles := F.Styles;
      AAppStyle := F.AppStyle;
    end;
  finally
    F.Free;
  end;
end;

end.
