{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.XamlCombos;

// Extensions WinUI for Delphi : ComboBox étendus dans les fenêtres et pages XAML
// (WinUI.Xaml.Runtime). Ajouter cette unité à la clause uses du projet.
//
//   xmlns:wui="using:WinUIForDelphi"
//
//   <ComboBox x:Name="cbCountry" wui:ComboBox.ClearButton="True" PlaceholderText="Country"/>
//     vrai ComboBox natif, avec un bouton ✕ qui efface la sélection ;
//
//   <wui:MultiComboBox x:Name="cbTags" Header="Tags" Items="Urgent;Normal;Low"/>
//     sélection multiple en puces. Champ du code-behind : cbTags: TXamlMultiComboBox
//     (créé et relié par la vue) ; cbTags.Items, SelectedItems, OnChange…

interface

uses
  System.SysUtils, System.Classes, Winapi.Microsoft.UI.Xaml, WinUI.Xaml.Loader, WinUI.Xaml.Runtime,
  WinUI.Ext.Combos;

type
  /// MultiComboBox d'une vue XAML : mêmes propriétés que TWUIMultiComboCore
  TXamlMultiComboBox = class(TXamlKitObject)
  private
    FCore: TWUIMultiComboCore;
    FMarkupApplied: Boolean;
    FOnChange: TNotifyEvent;
    FTagElement: IDependencyObject;   // Grid racine dont Tag porte Text="{Binding …}"
    FTagToken: Int64;
    FSyncTag: Boolean;
    procedure CoreChanged(Sender: TObject);
    procedure ItemsChanged(Sender: TObject);
    procedure TagChanged;
    procedure UnhookTag;
    function GetText: string;
    procedure SetText(const Value: string);
    function GetItems: TStrings;
    procedure SetItems(const Value: TStrings);
    function GetSelected(Index: Integer): Boolean;
    procedure SetSelected(Index: Integer; Value: Boolean);
    function GetSelectedCount: Integer;
    function GetSelectedItems: TArray<string>;
    procedure SetSelectedItems(const Value: TArray<string>);
    function GetPlaceholderText: string;
    procedure SetPlaceholderText(const Value: string);
    function GetHeader: string;
    procedure SetHeader(const Value: string);
    function GetSearchThreshold: Integer;
    procedure SetSearchThreshold(const Value: Integer);
  public
    constructor Create; override;
    destructor Destroy; override;
    procedure Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement); override;
    procedure Detach; override;
    procedure ClearSelection;
    procedure SelectAll;
    property Items: TStrings read GetItems write SetItems;
    property Selected[Index: Integer]: Boolean read GetSelected write SetSelected;
    property SelectedCount: Integer read GetSelectedCount;
    property SelectedItems: TArray<string> read GetSelectedItems write SetSelectedItems;
    property PlaceholderText: string read GetPlaceholderText write SetPlaceholderText;
    property Header: string read GetHeader write SetHeader;
    property SearchThreshold: Integer read GetSearchThreshold write SetSearchThreshold;
    /// Choix séparés par « ; », dans l'ordre de Items (par code : pas d'OnChange).
    /// XAML : Text="Urgent;Low", ou Text="{Binding Tags, Mode=TwoWay}"
    property Text: string read GetText write SetText;
    /// Sender : ce TXamlMultiComboBox
    property OnChange: TNotifyEvent read FOnChange write FOnChange;
  end;

implementation

uses
  Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.Interop, WinUI.Ext.ComboTags;

type
  // Tag de la Grid racine changé (DependencyPropertyChangedCallback). L'objet Delphi est
  // capturé, pas l'élément : le rappel est retiré par Detach, avant sa destruction
  TWUITagChangedHandler = class(TWUIProcHandler, DependencyPropertyChangedCallback)
  public
    procedure Invoke(sender: IDependencyObject; dp: IDependencyProperty); safecall;
  end;

procedure TWUITagChangedHandler.Invoke(sender: IDependencyObject; dp: IDependencyProperty);
begin
  Fire;
end;

{ TXamlMultiComboBox }

constructor TXamlMultiComboBox.Create;
begin
  inherited Create;
  FCore := TWUIMultiComboCore.Create(Self);
  FCore.OnChange := CoreChanged;
  // éléments posés après la liaison (Loaded) : les choix de Tag sont repris
  FCore.OnItemsChanged := ItemsChanged;
end;

procedure TXamlMultiComboBox.ItemsChanged(Sender: TObject);
begin
  TagChanged;
end;

destructor TXamlMultiComboBox.Destroy;
begin
  UnhookTag;
  FCore.Free;
  inherited;
end;

function SplitChoices(const AText: string): TArray<string>;
begin
  Result := nil;
  for var S in AText.Split([';']) do
    if S.Trim <> '' then
      Result := Result + [S.Trim];
end;

function TXamlMultiComboBox.GetText: string;
begin
  Result := string.Join(';', FCore.SelectedItems);
end;

procedure TXamlMultiComboBox.SetText(const Value: string);
begin
  FCore.SelectedItems := SplitChoices(Value);
end;

// Choix de l'utilisateur : Tag (donc la source d'une liaison TwoWay) suit, puis OnChange
procedure TXamlMultiComboBox.CoreChanged(Sender: TObject);
begin
  if FTagElement <> nil then
  begin
    FSyncTag := True;
    try
      (FTagElement as IFrameworkElement).Tag := WUIBoxString(GetText);
    finally
      FSyncTag := False;
    end;
  end;
  if Assigned(FOnChange) then
    FOnChange(Self);
end;

// Tag changé par la liaison (source modifiée, autre DataContext…)
procedure TXamlMultiComboBox.TagChanged;
begin
  if FSyncTag or (FTagElement = nil) then
    Exit;
  SetText(WUIUnboxString((FTagElement as IFrameworkElement).Tag));
end;

procedure TXamlMultiComboBox.UnhookTag;
begin
  if FTagElement = nil then
    Exit;
  try
    FTagElement.UnregisterPropertyChangedCallback(TFrameworkElement.TagProperty, FTagToken);
  except
    // élément déjà détruit (fermeture)
  end;
  FTagElement := nil;
end;

procedure TXamlMultiComboBox.Attach(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
begin
  // valeurs du XAML : au premier chargement (le code les a peut-être changées depuis,
  // un rechargement à chaud ne les écrase pas)
  if not FMarkupApplied then
  begin
    FMarkupApplied := True;
    FCore.PlaceholderText := XamlKitProp(AKit.Props, 'PlaceholderText', '');
    FCore.Header := XamlKitProp(AKit.Props, 'Header', '');
    FCore.SearchThreshold := StrToIntDef(XamlKitProp(AKit.Props, 'SearchThreshold', ''), FCore.SearchThreshold);
    var Items := TStringList.Create;
    try
      for var S in XamlKitProp(AKit.Props, 'Items', '').Split([';']) do
        if S.Trim <> '' then
          Items.Add(S.Trim);
      for var S in AKit.Items do
        Items.Add(S);
      if Items.Count > 0 then
        FCore.Items := Items;
    finally
      Items.Free;
    end;
    var Text := XamlKitProp(AKit.Props, 'Text', '');
    if not Text.TrimLeft.StartsWith('{') then
      SetText(Text);
  end;
  UnhookTag;   // rechargement à chaud : nouvel élément
  FCore.Attach(AElement, AKit.Name);
  // Text="{Binding …}" : porté par Tag (WinUI.Ext.ComboTags), suivi dans les deux sens
  if XamlKitProp(AKit.Props, 'Text', '').TrimLeft.StartsWith('{') then
  begin
    FTagElement := AElement as IDependencyObject;
    FTagToken := FTagElement.RegisterPropertyChangedCallback(TFrameworkElement.TagProperty,
      TWUITagChangedHandler.Create(TagChanged));
    TagChanged;   // valeur déjà posée par la liaison
  end;
end;

procedure TXamlMultiComboBox.Detach;
begin
  UnhookTag;
  FCore.Detach;
end;

procedure TXamlMultiComboBox.ClearSelection;
begin
  FCore.ClearSelection;
end;

procedure TXamlMultiComboBox.SelectAll;
begin
  FCore.SelectAll;
end;

function TXamlMultiComboBox.GetItems: TStrings;
begin
  Result := FCore.Items;
end;

procedure TXamlMultiComboBox.SetItems(const Value: TStrings);
begin
  FCore.Items := Value;
end;

function TXamlMultiComboBox.GetSelected(Index: Integer): Boolean;
begin
  Result := FCore.Selected[Index];
end;

procedure TXamlMultiComboBox.SetSelected(Index: Integer; Value: Boolean);
begin
  FCore.Selected[Index] := Value;
end;

function TXamlMultiComboBox.GetSelectedCount: Integer;
begin
  Result := FCore.SelectedCount;
end;

function TXamlMultiComboBox.GetSelectedItems: TArray<string>;
begin
  Result := FCore.SelectedItems;
end;

procedure TXamlMultiComboBox.SetSelectedItems(const Value: TArray<string>);
begin
  FCore.SelectedItems := Value;
end;

function TXamlMultiComboBox.GetPlaceholderText: string;
begin
  Result := FCore.PlaceholderText;
end;

procedure TXamlMultiComboBox.SetPlaceholderText(const Value: string);
begin
  FCore.PlaceholderText := Value;
end;

function TXamlMultiComboBox.GetHeader: string;
begin
  Result := FCore.Header;
end;

procedure TXamlMultiComboBox.SetHeader(const Value: string);
begin
  FCore.Header := Value;
end;

function TXamlMultiComboBox.GetSearchThreshold: Integer;
begin
  Result := FCore.SearchThreshold;
end;

procedure TXamlMultiComboBox.SetSearchThreshold(const Value: Integer);
begin
  FCore.SearchThreshold := Value;
end;


// wui:ComboBox.ClearButton="True" sur un ComboBox natif
procedure ApplyClearButton(const AElement: IFrameworkElement; const AKit: TXamlKitElement);
var
  Combo: IComboBox;
begin
  if SameText(AKit.Value, 'True') and Supports(AElement, IComboBox, Combo) then
    WUIInstallClearButton(Combo);
end;

initialization
  XamlRegisterKitObject('MultiComboBox', TXamlMultiComboBox);
  XamlRegisterKitBehavior('ComboBox.ClearButton', ApplyClearButton);

end.
