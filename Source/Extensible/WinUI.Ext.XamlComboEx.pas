{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.XamlComboEx;

// Extensions WinUI for Delphi : ComboBoxEx dans les fenêtres et pages XAML
// (WinUI.Xaml.Runtime). Ajouter cette unité à la clause uses du projet.
//
//   xmlns:wui="using:WinUIForDelphi"
//
//   <wui:ComboBoxEx x:Name="cbCity" SearchMode="Contains" IsEditable="True">
//     <x:String>Lisbon;Europe;&#xE909;</x:String> …
//   </wui:ComboBoxEx>
//     vrai ComboBox natif : icônes ou images, groupes, recherche (WinUI.Ext.ComboExTags).
//     Champ du code-behind : cbCity: TXamlComboBoxEx (créé et relié par la vue) ;
//     cbCity.ItemIndex, Text, AddItem, OnChange…

interface

uses
  System.SysUtils, System.Classes, Winapi.Microsoft.UI.Xaml, WinUI.Xaml.Loader, WinUI.Xaml.Runtime,
  WinUI.Ext.ComboExXaml, WinUI.Ext.ComboEx;

type
  /// ComboBoxEx d'une vue XAML : mêmes propriétés que TWUIComboExCore
  TXamlComboBoxEx = class(TXamlKitObject)
  private
    FCore: TWUIComboExCore;
    FMarkupApplied: Boolean;
    FOnChange: TNotifyEvent;
    procedure CoreChanged(Sender: TObject);
    function GetItemIndex: Integer;
    procedure SetItemIndex(const Value: Integer);
    function GetText: string;
    procedure SetText(const Value: string);
    function GetSearchMode: TWUIComboSearchMode;
    procedure SetSearchMode(const Value: TWUIComboSearchMode);
    function GetGrouped: Boolean;
    procedure SetGrouped(const Value: Boolean);
    function GetCount: Integer;
    function GetEntry(Index: Integer): TWUIComboExEntry;
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    /// Ajoute un élément (AGlyph : code d'une icône Segoe, 0 : aucune)
    procedure AddItem(const AText: string; const AGroup: string = ''; AGlyph: Integer = 0;
      const AImage: string = ''; const ADescription: string = '');
    procedure Clear;
    /// Remplace tous les éléments
    procedure SetItems(const AEntries: TArray<TWUIComboExEntry>);
    property Count: Integer read GetCount;
    property Items[Index: Integer]: TWUIComboExEntry read GetEntry;
    /// Élément choisi (-1 : aucun) ; par code : pas d'OnChange
    property ItemIndex: Integer read GetItemIndex write SetItemIndex;
    /// Texte de l'élément choisi, ou texte saisi (IsEditable)
    property Text: string read GetText write SetText;
    property SearchMode: TWUIComboSearchMode read GetSearchMode write SetSearchMode;
    property Grouped: Boolean read GetGrouped write SetGrouped;
    /// Sender : ce TXamlComboBoxEx
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Ext.ComboExTags;

{ TXamlComboBoxEx }

constructor TXamlComboBoxEx.Create;
begin
  inherited Create;
  FCore := TWUIComboExCore.Create(Self);
  FCore.OnChange := CoreChanged;
end;

destructor TXamlComboBoxEx.Destroy;
begin
  FCore.Free;
  inherited;
end;

procedure TXamlComboBoxEx.CoreChanged(Sender: TObject);
begin
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

procedure TXamlComboBoxEx.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
begin
  // valeurs du XAML : au premier chargement (le code les a peut-être changées depuis,
  // un rechargement à chaud ne les écrase pas)
  if not FMarkupApplied then
  begin
    FMarkupApplied := True;
    FCore.SearchMode := XamlComboExSearchMode(XamlKitProp(AKit.Props, 'SearchMode', ''));
    FCore.Grouped := not SameText(XamlKitProp(AKit.Props, 'Grouped', ''), 'False');
    FCore.ImageSize := StrToIntDef(XamlKitProp(AKit.Props, 'ImageSize', ''), CBX_IMAGE_SIZE);
    FCore.ImageShape := XamlComboExImageShape(XamlKitProp(AKit.Props, 'ImageShape', ''));
    FCore.SetEntries(XamlComboExEntries(AKit.Props, AKit.Items));
    FCore.ItemIndex := StrToIntDef(XamlKitProp(AKit.Props, 'SelectedIndex', ''), -1);
  end;
  FCore.Attach(AElement as IComboBox);
end;

procedure TXamlComboBoxEx.Detach;
begin
  FCore.Detach;
end;

procedure TXamlComboBoxEx.AddItem(const AText, AGroup: string; AGlyph: Integer; const AImage, ADescription: string);
var
  E: TWUIComboExEntry;
begin
  E.Text := AText;
  E.Group := AGroup;
  E.Glyph := AGlyph;
  E.Image := AImage;
  E.Description := ADescription;
  FCore.SetEntries(FCore.Entries + [E]);
end;

procedure TXamlComboBoxEx.Clear;
begin
  FCore.SetEntries(nil);
end;

procedure TXamlComboBoxEx.SetItems(const AEntries: TArray<TWUIComboExEntry>);
begin
  FCore.SetEntries(AEntries);
end;

function TXamlComboBoxEx.GetCount: Integer;
begin
  Result := Length(FCore.Entries);
end;

function TXamlComboBoxEx.GetEntry(Index: Integer): TWUIComboExEntry;
begin
  Result := FCore.Entries[Index];
end;

function TXamlComboBoxEx.GetItemIndex: Integer;
begin
  Result := FCore.ItemIndex;
end;

procedure TXamlComboBoxEx.SetItemIndex(const Value: Integer);
begin
  FCore.ItemIndex := Value;
end;

function TXamlComboBoxEx.GetText: string;
begin
  Result := FCore.Text;
end;

procedure TXamlComboBoxEx.SetText(const Value: string);
begin
  FCore.Text := Value;
end;

function TXamlComboBoxEx.GetSearchMode: TWUIComboSearchMode;
begin
  Result := FCore.SearchMode;
end;

procedure TXamlComboBoxEx.SetSearchMode(const Value: TWUIComboSearchMode);
begin
  FCore.SearchMode := Value;
end;

function TXamlComboBoxEx.GetGrouped: Boolean;
begin
  Result := FCore.Grouped;
end;

procedure TXamlComboBoxEx.SetGrouped(const Value: Boolean);
begin
  FCore.Grouped := Value;
end;

initialization
  XamlRegisterKitObject('ComboBoxEx', TXamlComboBoxEx);

end.
