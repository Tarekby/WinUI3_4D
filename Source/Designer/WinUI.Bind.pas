{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   LiveBindings : membres observables et éditeurs de   }
{   liste des contrôles WinUI for Delphi                       }
{                                                       }
{*******************************************************}

unit WinUI.Bind;

{
  Ajoutée automatiquement à la clause uses par l'IDE dès qu'une fiche WinUI
  contient des composants LiveBindings (TBindingsList, TLinkControlToField…).

  - Contrôles simples (Edit, CheckBox, ToggleSwitch, Slider, NumberBox,
    DatePicker…) : membre observable enregistré ici ; les notifications de
    saisie sont envoyées par les contrôles eux-mêmes (CanObserve).
  - Listes (TWUIListView, TWUIListBox, TWUIComboBox) : éditeurs de liste pour
    TLinkListControlToField / TLinkFillControlToField, sur le modèle des
    éditeurs VCL (Vcl.Bind.Editors).
}

interface

implementation

uses
  System.Classes,
  System.SysUtils,
  System.Generics.Collections,
  Vcl.Controls,
  Data.Bind.Components,
  Data.Bind.Editors,
  Vcl.Bind.Editors,
  WinUI.Controls,
  WinUI.Lists,
  WinUI.Inputs,
  WinUI.Extras,
  WinUI.Advanced;

const
  sDfm = 'DFM';

type
  // TStrings sur les éléments d'une TWUIListView : Strings = Caption,
  // Objects = clé de lookup des LiveBindings
  TWUIListItemsStrings = class(TStrings)
  private
    FListView: TWUIListView;
  protected
    function Get(Index: Integer): string; override;
    function GetCount: Integer; override;
    function GetObject(Index: Integer): TObject; override;
    procedure Put(Index: Integer; const S: string); override;
    procedure PutObject(Index: Integer; AObject: TObject); override;
    procedure SetUpdateState(Updating: Boolean); override;
  public
    constructor Create(AListView: TWUIListView);
    procedure Clear; override;
    procedure Delete(Index: Integer); override;
    procedure Insert(Index: Integer; const S: string); override;
  end;

  // Élément courant pendant le remplissage : cible des FillExpressions
  // (Caption, Description, Icon)
  TWUIListViewItemEditorObject = class(TBaseListBoxItemEditorObject)
  private
    FListView: TWUIListView;
    FStrings: TWUIListItemsStrings;
    function CurrentItem: TWUIListItem;
    function GetCaption: string;
    procedure SetCaption(const Value: string);
    function GetDescription: string;
    procedure SetDescription(const Value: string);
    function GetIcon: string;
    procedure SetIcon(const Value: string);
  protected
    procedure SetText(const Value: string); override;
    function GetText: string; override;
    function GetControlItems: TStrings; override;
    function GetControlItemIndex: Integer; override;
    procedure SetControlItemIndex(AIndex: Integer); override;
    procedure ControlClear; override;
  public
    constructor Create(AListView: TWUIListView);
    destructor Destroy; override;
    property Caption: string read GetCaption write SetCaption;
    property Description: string read GetDescription write SetDescription;
    property Icon: string read GetIcon write SetIcon;
  end;

  // Élément courant d'une TWUIListBox / TWUIComboBox (Items: TStrings)
  TWUIStringsItemEditorObject = class(TBaseListBoxItemEditorObject)
  private
    FList: TWUICustomList;
  protected
    procedure SetText(const Value: string); override;
    function GetText: string; override;
    function GetControlItems: TStrings; override;
    function GetControlItemIndex: Integer; override;
    procedure SetControlItemIndex(AIndex: Integer); override;
    procedure ControlClear; override;
  public
    constructor Create(AList: TWUICustomList);
  end;

  // Éditeur de liste commun : la liste est vue au travers de ControlItems.
  // IBindFillControlMembers : le concepteur LiveBindings y lit les membres
  // d'élément (Item.Caption, Item.Description, Item.Icon) ; l'éditeur ListBox
  // VCL dont on hérite ne la déclare pas.
  TWUIBindListEditor = class(TBaseBindListListBoxEditor, IBindFillControlMembers)
  private
    FControl: TControl;
    FItemsEditor: TBaseListBoxItemEditorObject; // appartient à la classe de base
    function Items: TStrings;
    function Index: Integer;
  protected
    function CreateItemsEditor(AControl: TControl): TBaseListBoxItemEditorObject; override;
    function GetSelected: TLookupKey; override;
    function ListCount: Integer; override;
    function GetListItem(I: Integer): TLookupKey; override;
    procedure SetSelected(ALookupKey: TLookupKey); override;
    function GetItemIndex: Integer; override;
    procedure SetItemIndex(AIndex: Integer); override;
    procedure GetItemMemberNames(ANames: TStrings); override;
  public
    constructor Create(AControl: TControl);
    destructor Destroy; override;
  end;

  TWUIListEditorFactory = class(TBindEditorFactory)
  public
    constructor Create; override;
    function Supports(AIntf: TGuid; AObject: TObject): Boolean; override;
    function CreateEditor(AIntf: TGuid; AObject: TObject): IInterface; override;
  end;

var
  GEditors: TEditors;

{ TWUIListItemsStrings }

constructor TWUIListItemsStrings.Create(AListView: TWUIListView);
begin
  inherited Create;
  FListView := AListView;
end;

function TWUIListItemsStrings.Get(Index: Integer): string;
begin
  Result := FListView.Items[Index].Caption;
end;

function TWUIListItemsStrings.GetCount: Integer;
begin
  Result := FListView.Items.Count;
end;

function TWUIListItemsStrings.GetObject(Index: Integer): TObject;
begin
  Result := TObject(FListView.Items[Index].BindKey);
end;

procedure TWUIListItemsStrings.Put(Index: Integer; const S: string);
begin
  FListView.Items[Index].Caption := S;
end;

procedure TWUIListItemsStrings.PutObject(Index: Integer; AObject: TObject);
begin
  FListView.Items[Index].BindKey := NativeInt(AObject);
end;

procedure TWUIListItemsStrings.SetUpdateState(Updating: Boolean);
begin
  if Updating then
    FListView.Items.BeginUpdate
  else
    FListView.Items.EndUpdate;
end;

procedure TWUIListItemsStrings.Clear;
begin
  FListView.Items.Clear;
end;

procedure TWUIListItemsStrings.Delete(Index: Integer);
begin
  FListView.Items.Delete(Index);
end;

procedure TWUIListItemsStrings.Insert(Index: Integer; const S: string);
begin
  FListView.Items.Insert(Index).Caption := S;
end;

{ TWUIListViewItemEditorObject }

constructor TWUIListViewItemEditorObject.Create(AListView: TWUIListView);
begin
  inherited Create;
  FListView := AListView;
  FStrings := TWUIListItemsStrings.Create(AListView);
end;

destructor TWUIListViewItemEditorObject.Destroy;
begin
  FStrings.Free;
  inherited;
end;

function TWUIListViewItemEditorObject.CurrentItem: TWUIListItem;
begin
  Result := FListView.Items[FIndex];
end;

function TWUIListViewItemEditorObject.GetCaption: string;
begin
  Result := CurrentItem.Caption;
end;

procedure TWUIListViewItemEditorObject.SetCaption(const Value: string);
begin
  CurrentItem.Caption := Value;
end;

function TWUIListViewItemEditorObject.GetDescription: string;
begin
  Result := CurrentItem.Description;
end;

procedure TWUIListViewItemEditorObject.SetDescription(const Value: string);
begin
  CurrentItem.Description := Value;
end;

function TWUIListViewItemEditorObject.GetIcon: string;
begin
  Result := CurrentItem.Icon;
end;

procedure TWUIListViewItemEditorObject.SetIcon(const Value: string);
begin
  CurrentItem.Icon := Value;
end;

function TWUIListViewItemEditorObject.GetText: string;
begin
  Result := GetCaption;
end;

procedure TWUIListViewItemEditorObject.SetText(const Value: string);
begin
  SetCaption(Value);
end;

function TWUIListViewItemEditorObject.GetControlItems: TStrings;
begin
  Result := FStrings;
end;

function TWUIListViewItemEditorObject.GetControlItemIndex: Integer;
begin
  Result := FListView.ItemIndex;
end;

procedure TWUIListViewItemEditorObject.SetControlItemIndex(AIndex: Integer);
begin
  FListView.ItemIndex := AIndex;
end;

procedure TWUIListViewItemEditorObject.ControlClear;
begin
  FListView.Items.Clear;
end;

{ TWUIStringsItemEditorObject }

constructor TWUIStringsItemEditorObject.Create(AList: TWUICustomList);
begin
  inherited Create;
  FList := AList;
end;

function TWUIStringsItemEditorObject.GetText: string;
begin
  Result := FList.Items[FIndex];
end;

procedure TWUIStringsItemEditorObject.SetText(const Value: string);
begin
  FList.Items[FIndex] := Value;
end;

function TWUIStringsItemEditorObject.GetControlItems: TStrings;
begin
  Result := FList.Items;
end;

function TWUIStringsItemEditorObject.GetControlItemIndex: Integer;
begin
  Result := FList.ItemIndex;
end;

procedure TWUIStringsItemEditorObject.SetControlItemIndex(AIndex: Integer);
begin
  FList.ItemIndex := AIndex;
end;

procedure TWUIStringsItemEditorObject.ControlClear;
begin
  FList.Items.Clear;
end;

{ TWUIBindListEditor }

constructor TWUIBindListEditor.Create(AControl: TControl);
begin
  FControl := AControl;
  inherited Create(AControl);
  GEditors.Add(FControl, Self);
end;

destructor TWUIBindListEditor.Destroy;
begin
  if GEditors <> nil then
    GEditors.Remove(FControl);
  inherited;
end;

function TWUIBindListEditor.CreateItemsEditor(AControl: TControl): TBaseListBoxItemEditorObject;
begin
  if AControl is TWUIListView then
    Result := TWUIListViewItemEditorObject.Create(TWUIListView(AControl))
  else
    Result := TWUIStringsItemEditorObject.Create(AControl as TWUICustomList);
  FItemsEditor := Result;
end;

function TWUIBindListEditor.Items: TStrings;
begin
  Result := FItemsEditor.ControlItems;
end;

function TWUIBindListEditor.Index: Integer;
begin
  if FControl is TWUIListView then
    Result := TWUIListView(FControl).ItemIndex
  else
    Result := TWUICustomList(FControl).ItemIndex;
end;

function TWUIBindListEditor.GetSelected: TLookupKey;
var
  I: Integer;
begin
  I := Index;
  if (I >= 0) and (I < Items.Count) then
    Result := TLookupKey(Items.Objects[I])
  else
    Result := 0;
end;

function TWUIBindListEditor.ListCount: Integer;
begin
  Result := Items.Count;
end;

function TWUIBindListEditor.GetListItem(I: Integer): TLookupKey;
begin
  if I < Items.Count then
    Result := TLookupKey(Items.Objects[I])
  else
    Result := 0;
end;

procedure TWUIBindListEditor.SetSelected(ALookupKey: TLookupKey);
var
  Found: Integer;
begin
  Found := -1;
  if ALookupKey <> 0 then
    for var I := 0 to Items.Count - 1 do
      if TLookupKey(Items.Objects[I]) = ALookupKey then
      begin
        Found := I;
        Break;
      end;
  SetItemIndex(Found);
end;

function TWUIBindListEditor.GetItemIndex: Integer;
begin
  Result := Index;
end;

procedure TWUIBindListEditor.SetItemIndex(AIndex: Integer);
begin
  if AIndex >= Items.Count then
    Exit;
  if FControl is TWUIListView then
    TWUIListView(FControl).ItemIndex := AIndex
  else
    TWUICustomList(FControl).ItemIndex := AIndex;
end;

// Membres proposés dans l'éditeur des FillExpressions
procedure TWUIBindListEditor.GetItemMemberNames(ANames: TStrings);
begin
  if FControl is TWUIListView then
  begin
    ANames.Add('Caption');
    ANames.Add('Description');
    ANames.Add('Icon');
  end
  else
    ANames.Add('Text');
end;

{ TWUIListEditorFactory }

constructor TWUIListEditorFactory.Create;
begin
  inherited;
end;

function TWUIListEditorFactory.Supports(AIntf: TGuid; AObject: TObject): Boolean;
begin
  Result := ((AIntf = IBindListEditorCommon) or (AIntf = IBindListEditor)) and
    ((AObject is TWUIListView) or (AObject is TWUICustomList));
end;

function TWUIListEditorFactory.CreateEditor(AIntf: TGuid; AObject: TObject): IInterface;
var
  LEditor: IInterface;
begin
  // une seule instance par contrôle : elle mémorise les clés de lookup
  if GEditors.TryGetValue(TComponent(AObject), LEditor) then
    Result := LEditor
  else
    Result := TWUIBindListEditor.Create(TControl(AObject));
end;

initialization
  GEditors := TEditors.Create(nil);
  RegisterBindEditorFactory([TWUIListEditorFactory]);
  RegisterObservableMember(TArray<TClass>.Create(TWUIEdit, TWUIMemo), 'Text', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIPasswordEdit), 'Password', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUICheckBox, TWUIRadioButton, TWUIToggleSwitch),
    'Checked', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUISlider), 'Position', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUINumberBox), 'Value', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIDatePicker), 'Date', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUITimePicker), 'Time', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIToggleButton), 'Checked', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIRating), 'Value', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIAutoSuggestBox), 'Text', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIColorPicker), 'Color', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUICalendarView), 'Date', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIRichEdit), 'Text', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIDateSpinner), 'Date', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIToggleSplitButton), 'IsChecked', sDfm);
  RegisterObservableMember(TArray<TClass>.Create(TWUIListBox, TWUIComboBox, TWUIListView,
    TWUIRadioButtons), 'SelectedValue(Self)', sDfm);
  RegisterListItemValueExpression(TArray<TClass>.Create(TWUIListBox, TWUIComboBox, TWUIRadioButtons), 'Text');
  RegisterListItemValueExpression(TArray<TClass>.Create(TWUIListView), 'Caption');
  RegisterObservableMemberOptions(TArray<TClass>.Create(TWUIEdit, TWUIMemo, TWUIPasswordEdit,
    TWUICheckBox, TWUIRadioButton, TWUIToggleSwitch, TWUISlider, TWUINumberBox, TWUIDatePicker,
    TWUIListBox, TWUIComboBox, TWUIListView, TWUITimePicker, TWUIToggleButton, TWUIRating,
    TWUIAutoSuggestBox, TWUIRadioButtons, TWUIColorPicker, TWUICalendarView, TWUIRichEdit,
    TWUIDateSpinner, TWUIToggleSplitButton), [moTrack]);
  // propriété proposée par défaut pour LinkPropertyToField
  RegisterValuePropertyName(TArray<TClass>.Create(TWUILabel, TWUIButton, TWUIHyperlink), 'Caption', sDfm);
  RegisterValuePropertyName(TArray<TClass>.Create(TWUIProgressBar), 'Position', sDfm);
  RegisterValuePropertyName(TArray<TClass>.Create(TWUIInfoBar), 'Message', sDfm);
  RegisterValuePropertyName(TArray<TClass>.Create(TWUIInfoBadge), 'Value', sDfm);
  RegisterValuePropertyName(TArray<TClass>.Create(TWUIPersonPicture), 'DisplayName', sDfm);
  RegisterValuePropertyName(TArray<TClass>.Create(TWUIExpander), 'Caption', sDfm);

finalization
  FreeAndNil(GEditors);
  UnregisterBindEditorFactory([TWUIListEditorFactory]);
  UnregisterObservableMember(TArray<TClass>.Create(TWUIEdit, TWUIMemo, TWUIPasswordEdit,
    TWUICheckBox, TWUIRadioButton, TWUIToggleSwitch, TWUISlider, TWUINumberBox, TWUIDatePicker,
    TWUIListBox, TWUIComboBox, TWUIListView, TWUITimePicker, TWUIToggleButton, TWUIRating,
    TWUIAutoSuggestBox, TWUIRadioButtons, TWUIColorPicker, TWUICalendarView, TWUIRichEdit,
    TWUIDateSpinner, TWUIToggleSplitButton));
  UnregisterValuePropertyName(TArray<TClass>.Create(TWUILabel, TWUIButton, TWUIHyperlink,
    TWUIProgressBar, TWUIInfoBar, TWUIInfoBadge, TWUIPersonPicture, TWUIExpander));
  UnregisterListItemValueExpression(TArray<TClass>.Create(TWUIListBox, TWUIComboBox, TWUIListView,
    TWUIRadioButtons));
  UnregisterObservableMemberOptions(TArray<TClass>.Create(TWUIEdit, TWUIMemo, TWUIPasswordEdit,
    TWUICheckBox, TWUIRadioButton, TWUIToggleSwitch, TWUISlider, TWUINumberBox, TWUIDatePicker,
    TWUIListBox, TWUIComboBox, TWUIListView, TWUITimePicker, TWUIToggleButton, TWUIRating,
    TWUIAutoSuggestBox, TWUIRadioButtons, TWUIColorPicker, TWUICalendarView, TWUIRichEdit,
    TWUIDateSpinner, TWUIToggleSplitButton));

end.
