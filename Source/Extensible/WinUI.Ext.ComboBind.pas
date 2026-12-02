{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.ComboBind;

// Extensions WinUI for Delphi : LiveBindings des ComboBox étendus (WinUI.Ext.ComboControls).
// Ajoutée automatiquement à la clause uses par l'IDE (WinUI.Ext.Reg) quand une fiche
// contient un composant LiveBindings et un de ces ComboBox, comme WinUI.Bind pour les
// contrôles de base.
//
// - TWUIClearComboBox : rien à faire ici, c'est un TWUIComboBox (WinUI.Bind le lie déjà :
//   SelectedValue, TLinkListControlToField, TLinkFillControlToField) ; le ✕ efface la
//   sélection comme un choix de l'utilisateur, la source liée suit.
// - TWUIMultiComboBox : membre observable Text (choix séparés par Delimiter, ex.
//   « Lisbon;Paris ») pour TLinkControlToField ; éditeur de liste pour remplir Items par
//   TLinkFillControlToField (FillDataSource, FillDisplayFieldName), la sélection étant
//   liée au champ par Text. Pas de positionnement (TLinkListControlToField) : plusieurs
//   choix ne désignent pas un enregistrement courant.
// - TWUILookupComboBox (WinUI.Ext.PickerControls) : membre observable KeyValue (la clé
//   choisie) pour TLinkControlToField ; la liste vient de ListSource, comme
//   TDBLookupComboBox, pas d'un lien de remplissage.
// - TWUIComboBoxEx (WinUI.Ext.ComboExControls) : membre observable Text (texte de
//   l'élément choisi, ou saisi si Editable) pour TLinkControlToField ; les éléments
//   (ItemsEx : icône, groupe) viennent de la collection ou du code.

interface

implementation

uses
  System.Classes, System.SysUtils, Vcl.Controls, Data.Bind.Components, Data.Bind.Editors,
  Vcl.Bind.Editors, WinUI.Ext.ComboControls, WinUI.Ext.PickerControls, WinUI.Ext.ComboExControls;

const
  sDfm = 'DFM';

type
  // Élément courant pendant le remplissage : Items[FIndex] (FillExpressions : Text)
  TWUIMultiItemEditorObject = class(TBaseListBoxItemEditorObject)
  private
    FCombo: TWUIMultiComboBox;
  protected
    procedure SetText(const Value: string); override;
    function GetText: string; override;
    function GetControlItems: TStrings; override;
    function GetControlItemIndex: Integer; override;
    procedure SetControlItemIndex(AIndex: Integer); override;
    procedure ControlClear; override;
  public
    constructor Create(ACombo: TWUIMultiComboBox);
  end;

  // Remplissage de Items ; pas d'élément courant (sélection multiple), pas de lookup
  TWUIMultiBindListEditor = class(TBaseBindListListBoxEditor, IBindFillControlMembers)
  private
    FCombo: TWUIMultiComboBox;
  protected
    function CreateItemsEditor(AControl: TControl): TBaseListBoxItemEditorObject; override;
    function GetSelected: TLookupKey; override;
    function ListCount: Integer; override;
    function GetListItem(I: Integer): TLookupKey; override;
    procedure SetSelected(ALookupKey: TLookupKey); override;
    function GetItemIndex: Integer; override;
    procedure SetItemIndex(AIndex: Integer); override;
    function GetSelectedText: string; override;
    procedure SetSelectedText(const AValue: string); override;
    procedure GetItemMemberNames(ANames: TStrings); override;
  public
    constructor Create(ACombo: TWUIMultiComboBox);
  end;

  TWUIMultiEditorFactory = class(TBindEditorFactory)
  public
    constructor Create; override;
    function Supports(AIntf: TGuid; AObject: TObject): Boolean; override;
    function CreateEditor(AIntf: TGuid; AObject: TObject): IInterface; override;
  end;

{ TWUIMultiItemEditorObject }

constructor TWUIMultiItemEditorObject.Create(ACombo: TWUIMultiComboBox);
begin
  inherited Create;
  FCombo := ACombo;
end;

function TWUIMultiItemEditorObject.GetText: string;
begin
  Result := FCombo.Items[FIndex];
end;

procedure TWUIMultiItemEditorObject.SetText(const Value: string);
begin
  FCombo.Items[FIndex] := Value;
end;

function TWUIMultiItemEditorObject.GetControlItems: TStrings;
begin
  Result := FCombo.Items;
end;

function TWUIMultiItemEditorObject.GetControlItemIndex: Integer;
begin
  Result := -1;
end;

procedure TWUIMultiItemEditorObject.SetControlItemIndex(AIndex: Integer);
begin
end;

procedure TWUIMultiItemEditorObject.ControlClear;
begin
  FCombo.Items.Clear;
end;

{ TWUIMultiBindListEditor }

constructor TWUIMultiBindListEditor.Create(ACombo: TWUIMultiComboBox);
begin
  FCombo := ACombo;
  inherited Create(ACombo);
end;

function TWUIMultiBindListEditor.CreateItemsEditor(AControl: TControl): TBaseListBoxItemEditorObject;
begin
  Result := TWUIMultiItemEditorObject.Create(AControl as TWUIMultiComboBox);
end;

function TWUIMultiBindListEditor.GetSelected: TLookupKey;
begin
  Result := 0;
end;

function TWUIMultiBindListEditor.ListCount: Integer;
begin
  Result := FCombo.Items.Count;
end;

function TWUIMultiBindListEditor.GetListItem(I: Integer): TLookupKey;
begin
  if (I >= 0) and (I < FCombo.Items.Count) then
    Result := TLookupKey(FCombo.Items.Objects[I])
  else
    Result := 0;
end;

procedure TWUIMultiBindListEditor.SetSelected(ALookupKey: TLookupKey);
begin
end;

function TWUIMultiBindListEditor.GetItemIndex: Integer;
begin
  Result := -1;
end;

procedure TWUIMultiBindListEditor.SetItemIndex(AIndex: Integer);
begin
end;

// « Texte sélectionné » d'une liste : ici tous les choix (Text)
function TWUIMultiBindListEditor.GetSelectedText: string;
begin
  Result := FCombo.Text;
end;

procedure TWUIMultiBindListEditor.SetSelectedText(const AValue: string);
begin
  FCombo.Text := AValue;
end;

// Membre proposé dans l'éditeur des FillExpressions
procedure TWUIMultiBindListEditor.GetItemMemberNames(ANames: TStrings);
begin
  ANames.Add('Text');
end;

{ TWUIMultiEditorFactory }

constructor TWUIMultiEditorFactory.Create;
begin
  inherited;
end;

function TWUIMultiEditorFactory.Supports(AIntf: TGuid; AObject: TObject): Boolean;
begin
  Result := ((AIntf = IBindListEditorCommon) or (AIntf = IBindListEditor)) and
    (AObject is TWUIMultiComboBox);
end;

function TWUIMultiEditorFactory.CreateEditor(AIntf: TGuid; AObject: TObject): IInterface;
begin
  Result := TWUIMultiBindListEditor.Create(TWUIMultiComboBox(AObject));
end;

initialization
  RegisterBindEditorFactory([TWUIMultiEditorFactory]);
  RegisterObservableMember(TArray<TClass>.Create(TWUIMultiComboBox), 'Text', sDfm);
  RegisterObservableMemberOptions(TArray<TClass>.Create(TWUIMultiComboBox), [moTrack]);
  // membre de l'élément courant qui reçoit FillDisplayFieldName pendant le remplissage
  RegisterListItemValueExpression(TArray<TClass>.Create(TWUIMultiComboBox), 'Text');
  RegisterObservableMember(TArray<TClass>.Create(TWUILookupComboBox), 'KeyValue', sDfm);
  RegisterObservableMemberOptions(TArray<TClass>.Create(TWUILookupComboBox), [moTrack]);
  RegisterObservableMember(TArray<TClass>.Create(TWUIComboBoxEx), 'Text', sDfm);
  RegisterObservableMemberOptions(TArray<TClass>.Create(TWUIComboBoxEx), [moTrack]);

finalization
  UnregisterObservableMember(TArray<TClass>.Create(TWUIComboBoxEx));
  UnregisterObservableMemberOptions(TArray<TClass>.Create(TWUIComboBoxEx));
  UnregisterObservableMember(TArray<TClass>.Create(TWUILookupComboBox));
  UnregisterObservableMemberOptions(TArray<TClass>.Create(TWUILookupComboBox));
  UnregisterBindEditorFactory([TWUIMultiEditorFactory]);
  UnregisterObservableMember(TArray<TClass>.Create(TWUIMultiComboBox));
  UnregisterObservableMemberOptions(TArray<TClass>.Create(TWUIMultiComboBox));
  UnregisterListItemValueExpression(TArray<TClass>.Create(TWUIMultiComboBox));
end.
