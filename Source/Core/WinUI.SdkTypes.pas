{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.SdkTypes;

// Interfaces du Windows App SDK absentes des en-têtes Delphi de la RTL (produits pour une
// version antérieure du SDK). IID et ordre des méthodes relevés dans Microsoft.UI.Xaml.winmd
// 2.7 (et 1.8 pour SplitMenuFlyoutItem, identique) : une méthode par entrée de la table,
// dans l'ordre du winmd, après celles d'IInspectable.
// Les types marqués 2.0+ n'existent pas dans un runtime 1.8 (WUI_SDK18) : y accéder par
// Supports, ou par les fonctions ci-dessous, qui rendent nil quand ils manquent.

interface

uses
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Foundation,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.Media,
  Winapi.Microsoft.UI.Xaml.ControlsRT;

type
  /// Microsoft.UI.Xaml.Controls.SystemBackdropElement (Windows App SDK 2.0+) : fond
  /// système (Mica, Acrylic…) d'une zone de l'interface, sous le contenu qui le recouvre
  ISystemBackdropElement = interface(IInspectable)
  ['{6E741848-7DC4-5FE1-9BFB-942249E62AE1}']
    function get_SystemBackdrop: ISystemBackdrop; safecall;
    procedure put_SystemBackdrop(value: ISystemBackdrop); safecall;
    function get_CornerRadius: CornerRadius; safecall;
    procedure put_CornerRadius(value: CornerRadius); safecall;
    property SystemBackdrop: ISystemBackdrop read get_SystemBackdrop write put_SystemBackdrop;
    property CornerRadius: CornerRadius read get_CornerRadius write put_CornerRadius;
  end;

  /// Microsoft.UI.Xaml.Controls.ITitleBar2 (Windows App SDK 2.0+) : zones de déplacement
  /// de la fenêtre recalculées par le TitleBar lui-même
  ITitleBar2 = interface(IInspectable)
  ['{55533AC5-80BF-5B29-8BE9-4FADB734DB0A}']
    function get_AutoRefreshDragRegions: Boolean; safecall;
    procedure put_AutoRefreshDragRegions(value: Boolean); safecall;
    procedure RecomputeDragRegions; safecall;
    property AutoRefreshDragRegions: Boolean read get_AutoRefreshDragRegions write put_AutoRefreshDragRegions;
  end;

  /// Statiques de TitleBar (Windows App SDK 2.0+) : propriété attachée IsDragRegion, posée
  /// sur un élément du contenu de la barre (True : il déplace la fenêtre ; nil : défaut)
  ITitleBarStatics2 = interface(IInspectable)
  ['{CD36D484-36F5-510C-9ECD-7E289C97F263}']
    function get_AutoRefreshDragRegionsProperty: IDependencyProperty; safecall;
    function get_IsDragRegionProperty: IDependencyProperty; safecall;
    function GetIsDragRegion(element: IUIElement): IReference_1__Boolean; safecall;
    procedure SetIsDragRegion(element: IUIElement; value: IReference_1__Boolean); safecall;
  end;

  /// Microsoft.UI.Xaml.Controls.SplitMenuFlyoutItem (Windows App SDK 1.8+) : élément de
  /// menu à deux parties, l'action principale (Click, comme un MenuFlyoutItem) et un sous-menu
  ISplitMenuFlyoutItem = interface(IInspectable)
  ['{37A1A0B1-4661-5E17-B456-4FEED397C23D}']
    function get_Items: IVector_1__IMenuFlyoutItemBase; safecall;
    function get_SubMenuPresenterStyle: IStyle; safecall;
    procedure put_SubMenuPresenterStyle(value: IStyle); safecall;
    function get_SubMenuItemStyle: IStyle; safecall;
    procedure put_SubMenuItemStyle(value: IStyle); safecall;
    property Items: IVector_1__IMenuFlyoutItemBase read get_Items;
  end;

/// Statiques 2.0+ de TitleBar ; nil si le runtime chargé ne les a pas (1.8)
function WUITitleBarStatics2: ITitleBarStatics2;

implementation

uses
  Winapi.Windows, System.SysUtils, System.Win.WinRT;

var
  GTitleBarStatics2: ITitleBarStatics2;

function WUITitleBarStatics2: ITitleBarStatics2;
var
  Factory: IInspectable;
begin
  // gardée une fois obtenue ; un échec n'est pas retenu (appel avant l'amorçage du runtime)
  if (GTitleBarStatics2 = nil) and
    Succeeded(RoGetActivationFactory(TWindowsString('Microsoft.UI.Xaml.Controls.TitleBar'),
    ITitleBarStatics2, Factory)) and (Factory <> nil) then
    GTitleBarStatics2 := Factory as ITitleBarStatics2;
  Result := GTitleBarStatics2;
end;

initialization

finalization
  // runtime peut-être déjà déchargé : la référence est abandonnée, pas relâchée
  Pointer(GTitleBarStatics2) := nil;

end.
