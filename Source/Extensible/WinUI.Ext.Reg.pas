{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Ext.Reg;

// Extensions WinUI for Delphi : enregistrement des composants dans la palette de l'IDE
// (paquet de conception WinUIForDelphiD), page « WinUI 3 Extensions ».

interface

procedure Register;

implementation

{$R WinUI.Ext.Icons.dcr}   // icônes de palette (make-icons.ps1)

uses
  System.Classes, DesignIntf, DesignEditors, Data.Bind.Components, WinUI.Xaml.Lang,
  WinUI.Ext.ComboControls, WinUI.Ext.PickerControls, WinUI.Ext.DataGrid,
  WinUI.Ext.ComboBind,   // ses enregistrements LiveBindings doivent s'exécuter dans l'IDE
  WinUI.Ext.ComboTags,   // balises <wui:…> : aperçu et code généré de l'IDE
  WinUI.Ext.PickerTags,
  WinUI.Ext.DataGridTags;

const
  sPalExtensions: TXamlText = (EN: 'Extensions'; FR: 'Extensions'; DE: 'Erweiterungen'; JA: '拡張機能');

type
  // Composant LiveBindings sur une fiche qui contient un TWUIMultiComboBox : ajoute
  // WinUI.Ext.ComboBind à la clause uses (membre observable et éditeur de liste)
  TWUIExtBindSelectionEditor = class(TSelectionEditor)
  public
    procedure RequiresUnits(Proc: TGetStrProc); override;
  end;

procedure TWUIExtBindSelectionEditor.RequiresUnits(Proc: TGetStrProc);
begin
  if (Designer = nil) or (Designer.Root = nil) then
    Exit;
  for var I := 0 to Designer.Root.ComponentCount - 1 do
    if (Designer.Root.Components[I] is TWUIMultiComboBox) or (Designer.Root.Components[I] is TWUILookupComboBox) then
    begin
      Proc('WinUI.Ext.ComboBind');
      Exit;
    end;
end;

procedure Register;
begin
  RegisterComponents('WinUI 3 ' + XT(sPalExtensions), [TWUIClearComboBox, TWUIMultiComboBox,
    TWUILookupComboBox, TWUIDateRangePicker, TWUIDataGrid]);
  RegisterSelectionEditor(TContainedBindComponent, TWUIExtBindSelectionEditor);
  RegisterSelectionEditor(TBaseBindScopeComponent, TWUIExtBindSelectionEditor);
end;

end.
