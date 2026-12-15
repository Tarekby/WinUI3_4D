{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Contrôles : modèle VCL (designer / DFM / RTTI)      }
{   + liaison aux contrôles WinUI 3 réels à l'exécution }
{                                                       }
{*******************************************************}

unit WinUI.Controls;

{
  Principe
  --------
  Chaque contrôle est un TCustomControl VCL : le designer RAD Studio le place,
  le dessine (aperçu Fluent), l'enregistre dans le DFM et génère les
  gestionnaires d'événements comme pour la VCL.

  À l'exécution, la fiche VCL n'est jamais affichée (aucun handle Windows n'est
  créé) : TWinUIForm génère le XAML équivalent, le charge dans une fenêtre
  WinUI 3, puis chaque contrôle se lie à son "peer" WinUI (FindName) pour
  router propriétés et événements.
}


{ Façade : réexporte la base (WinUI.Controls.Base) et tous les contrôles du designer
  (WinUI.Controls.Text, .Buttons, .Edits, .Lists, .Ranges, .Containers). Les unités
  et fiches existantes gardent « uses WinUI.Controls » ; les classes sont les mêmes. }

interface

uses
  Winapi.Windows,
  Winapi.Messages,
  System.SysUtils,
  System.Classes,
  System.Types,
  System.UITypes,
  System.Generics.Collections,
  Vcl.Graphics,
  Vcl.Controls,
  Vcl.StdCtrls,     // TCheckBoxState (TWUICheckBox.State), placée avant WinRT
  Winapi.WinRT,
  Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Menus,
  WinUI.MenuEntries,
  WinUI.Interop,
  WinUI.Motion,
  WinUI.DataTransfer,
  WinUI.Design,
  WinUI.Controls.Base, WinUI.Controls.Text, WinUI.Controls.Buttons, WinUI.Controls.Edits, WinUI.Controls.Lists, WinUI.Controls.Ranges, WinUI.Controls.Containers;

const
  WUI_XMLNS = WinUI.Controls.Base.WUI_XMLNS;
  WM_WUI_LAYOUT = WinUI.Controls.Base.WM_WUI_LAYOUT;
  clFluentAccentDefault = WinUI.Controls.Base.clFluentAccentDefault;
  clFluentCritical = WinUI.Controls.Base.clFluentCritical;
  clFluentCaution = WinUI.Controls.Base.clFluentCaution;
  clFluentSuccess = WinUI.Controls.Base.clFluentSuccess;
  wdDefault = WinUI.Controls.Base.wdDefault;
  wdCompact = WinUI.Controls.Base.wdCompact;
  tsBody = WinUI.Controls.Base.tsBody;
  tsBodyStrong = WinUI.Controls.Base.tsBodyStrong;
  tsCaption = WinUI.Controls.Base.tsCaption;
  tsSubtitle = WinUI.Controls.Base.tsSubtitle;
  tsTitle = WinUI.Controls.Base.tsTitle;
  tsTitleLarge = WinUI.Controls.Base.tsTitleLarge;
  tsDisplay = WinUI.Controls.Base.tsDisplay;
  tsNumber = WinUI.Controls.Base.tsNumber;
  sfNone = WinUI.Design.sfNone;
  sfPage = WinUI.Design.sfPage;
  sfSection = WinUI.Design.sfSection;
  sfCard = WinUI.Design.sfCard;
  sfInset = WinUI.Design.sfInset;
  sfHero = WinUI.Design.sfHero;
  sfTile = WinUI.Design.sfTile;
  sfBadge = WinUI.Design.sfBadge;
  tcDefault = WinUI.Controls.Base.tcDefault;
  tcSecondary = WinUI.Controls.Base.tcSecondary;
  tcTertiary = WinUI.Controls.Base.tcTertiary;
  tcAccent = WinUI.Controls.Base.tcAccent;
  tcCritical = WinUI.Controls.Base.tcCritical;
  tcCaution = WinUI.Controls.Base.tcCaution;
  tcSuccess = WinUI.Controls.Base.tcSuccess;
  avNone = WinUI.Controls.Base.avNone;
  avAccept = WinUI.Controls.Base.avAccept;
  avBack = WinUI.Controls.Base.avBack;
  avChevronDownSmall = WinUI.Controls.Base.avChevronDownSmall;
  avChevronRightDownSmall = WinUI.Controls.Base.avChevronRightDownSmall;
  avChevronUpDownSmall = WinUI.Controls.Base.avChevronUpDownSmall;
  avFind = WinUI.Controls.Base.avFind;
  avGlobalNavigationButton = WinUI.Controls.Base.avGlobalNavigationButton;
  avSettings = WinUI.Controls.Base.avSettings;
  cdmMonth = WinUI.Controls.Base.cdmMonth;
  cdmYear = WinUI.Controls.Base.cdmYear;
  cdmDecade = WinUI.Controls.Base.cdmDecade;
  fdwDefault = WinUI.Controls.Base.fdwDefault;
  fdwSunday = WinUI.Controls.Base.fdwSunday;
  fdwMonday = WinUI.Controls.Base.fdwMonday;
  fdwTuesday = WinUI.Controls.Base.fdwTuesday;
  fdwWednesday = WinUI.Controls.Base.fdwWednesday;
  fdwThursday = WinUI.Controls.Base.fdwThursday;
  fdwFriday = WinUI.Controls.Base.fdwFriday;
  fdwSaturday = WinUI.Controls.Base.fdwSaturday;
  sbHidden = WinUI.Controls.Base.sbHidden;
  sbCompact = WinUI.Controls.Base.sbCompact;
  sbInline = WinUI.Controls.Base.sbInline;
  psCard = WinUI.Controls.Base.psCard;
  psLayer = WinUI.Controls.Base.psLayer;
  psNone = WinUI.Controls.Base.psNone;
  isInformational = WinUI.Controls.Base.isInformational;
  isSuccess = WinUI.Controls.Base.isSuccess;
  isWarning = WinUI.Controls.Base.isWarning;
  isError = WinUI.Controls.Base.isError;

  pbNone = WinUI.Controls.Containers.pbNone;
  pbMica = WinUI.Controls.Containers.pbMica;
  pbMicaAlt = WinUI.Controls.Containers.pbMicaAlt;
  pbAcrylic = WinUI.Controls.Containers.pbAcrylic;

type
  TWUIDensity = WinUI.Controls.Base.TWUIDensity;
  IWUIHost = WinUI.Controls.Base.IWUIHost;
  IWUIStyleScope = WinUI.Controls.Base.IWUIStyleScope;
  IWUIAlive = WinUI.Controls.Base.IWUIAlive;
  TWUIDropFilesEvent = WinUI.Controls.Base.TWUIDropFilesEvent;
  TWUIDropTextEvent = WinUI.Controls.Base.TWUIDropTextEvent;
  TWUIImplicitAnimation = WinUI.Controls.Base.TWUIImplicitAnimation;
  TWUIImplicitAnimations = WinUI.Controls.Base.TWUIImplicitAnimations;
  TWUIPeerApplied = WinUI.Controls.Base.TWUIPeerApplied;
  TWUIMotion = WinUI.Controls.Base.TWUIMotion;
  TWUIControl = WinUI.Controls.Base.TWUIControl;
  TWUITextStyle = WinUI.Controls.Base.TWUITextStyle;
  TWUITextColor = WinUI.Controls.Base.TWUITextColor;
  TWUILabel = WinUI.Controls.Text.TWUILabel;
  TWUIAnimatedVisual = WinUI.Controls.Base.TWUIAnimatedVisual;
  TWUIButton = WinUI.Controls.Buttons.TWUIButton;
  TWUITextChangingEvent = WinUI.Controls.Base.TWUITextChangingEvent;
  TWUIEdit = WinUI.Controls.Edits.TWUIEdit;
  TWUIMemo = WinUI.Controls.Edits.TWUIMemo;
  TWUIPasswordEdit = WinUI.Controls.Edits.TWUIPasswordEdit;
  TWUICustomToggle = WinUI.Controls.Buttons.TWUICustomToggle;
  TWUICheckBox = WinUI.Controls.Buttons.TWUICheckBox;
  TWUIRadioButton = WinUI.Controls.Buttons.TWUIRadioButton;
  TWUIToggleSwitch = WinUI.Controls.Buttons.TWUIToggleSwitch;
  TWUICustomList = WinUI.Controls.Lists.TWUICustomList;
  TWUIComboBox = WinUI.Controls.Lists.TWUIComboBox;
  TWUIListBox = WinUI.Controls.Lists.TWUIListBox;
  TWUICustomRange = WinUI.Controls.Ranges.TWUICustomRange;
  TWUISlider = WinUI.Controls.Ranges.TWUISlider;
  TWUIProgressBar = WinUI.Controls.Ranges.TWUIProgressBar;
  TWUIProgressRing = WinUI.Controls.Ranges.TWUIProgressRing;
  TWUICalendarDisplayMode = WinUI.Controls.Base.TWUICalendarDisplayMode;
  TWUIFirstDayOfWeek = WinUI.Controls.Base.TWUIFirstDayOfWeek;
  TWUIDatePicker = WinUI.Controls.Edits.TWUIDatePicker;
  TWUISpinButtons = WinUI.Controls.Base.TWUISpinButtons;
  TWUINumberBox = WinUI.Controls.Edits.TWUINumberBox;
  TWUIHyperlink = WinUI.Controls.Text.TWUIHyperlink;
  TWUICustomContainer = WinUI.Controls.Containers.TWUICustomContainer;
  TWUIPanelStyle = WinUI.Controls.Base.TWUIPanelStyle;
  TWUIPanel = WinUI.Controls.Containers.TWUIPanel;
  TWUIInfoSeverity = WinUI.Controls.Base.TWUIInfoSeverity;
  TWUIInfoBar = WinUI.Controls.Containers.TWUIInfoBar;
  TWUIPanelBackdrop = WinUI.Controls.Containers.TWUIPanelBackdrop;
  TWUISurface = WinUI.Design.TWUISurface;

var
  // variables de WinUI.Controls.Base, mêmes emplacements mémoire
  WUILayoutChildrenProc: TBaseVar_WUILayoutChildrenProc absolute BaseVar_WUILayoutChildrenProc;
  clFluentText: TColor absolute BaseVar_clFluentText;
  clFluentTextSec: TColor absolute BaseVar_clFluentTextSec;
  clFluentTextHint: TColor absolute BaseVar_clFluentTextHint;
  clFluentFill: TColor absolute BaseVar_clFluentFill;
  clFluentFillAlt: TColor absolute BaseVar_clFluentFillAlt;
  clFluentCard: TColor absolute BaseVar_clFluentCard;
  clFluentSelected: TColor absolute BaseVar_clFluentSelected;
  clFluentChecked: TColor absolute BaseVar_clFluentChecked;
  clFluentStroke: TColor absolute BaseVar_clFluentStroke;
  clFluentStrokeStr: TColor absolute BaseVar_clFluentStrokeStr;
  clFluentBackground: TColor absolute BaseVar_clFluentBackground;
  clFluentAccent: TColor absolute BaseVar_clFluentAccent;
  clFluentLink: TColor absolute BaseVar_clFluentLink;

function WUISymbolNames: TArray<string>;
function WUIIconGlyph(const AIcon: string): Integer;
procedure WUIResolveIcon(const AIcon: string; out SymbolName: string; out Glyph: Integer);
function WUITextColorResource(AColor: TWUITextColor): string;
function WUITextColorDesign(AColor: TWUITextColor): TColor;
procedure WUISetCompactResources(const AElement: IFrameworkElement; ACompact: Boolean);
procedure WUICompactPickerFlyouts(AAdd: Boolean);
procedure WUIDensityChanged(AContainer: TWinControl);
function WUIGlyphXaml(const AIcon: string; const AElement: string = 'FontIcon'; ASize: Integer = 0;
  Standalone: Boolean = False): string;
procedure WUIAttr(SB: TStringBuilder; const AName, AValue: string);
function WUIHStr(H: HSTRING): string;
function WUIColorXaml(AColor: TColor): string;
function WUISolidBrush(AColor: TColor): IInspectable;
procedure WUISetDesignAccent(AColor: TColor);
procedure WUISetDesignAppStyle(const AName: string);
procedure WUIRefreshDesignPreviews;
procedure WUIDesignBringToFront(AControl: Vcl.Controls.TControl);
procedure WUISelectDesignStyle(const AName: string);
function WUIDesignStyleOf(AControl: Vcl.Controls.TControl): string;
procedure WUIApplyScopeStyle(const AElement: IFrameworkElement; const AName: string);
function WUIColorRgb(AColor: TColor): Cardinal;
procedure WUIConnectedAnimation(ASource, ADest: TWUIControl; const AShow: TProc = nil);
procedure WUICaptureChildren(AParent: TWinControl);
procedure WUIAttachChildren(AParent: TWinControl; const AScope: IFrameworkElement);
procedure WUIDetachChildren(AParent: TWinControl; AIgnoreErrors: Boolean = False);
procedure WUISetHostCompactFlyouts(var AActive: Boolean; AOn: Boolean);

implementation

function WUISymbolNames: TArray<string>;
begin
  Result := WinUI.Controls.Base.WUISymbolNames;
end;

function WUIIconGlyph(const AIcon: string): Integer;
begin
  Result := WinUI.Controls.Base.WUIIconGlyph(AIcon);
end;

procedure WUIResolveIcon(const AIcon: string; out SymbolName: string; out Glyph: Integer);
begin
  WinUI.Controls.Base.WUIResolveIcon(AIcon, SymbolName, Glyph);
end;

function WUITextColorResource(AColor: TWUITextColor): string;
begin
  Result := WinUI.Controls.Base.WUITextColorResource(AColor);
end;

function WUITextColorDesign(AColor: TWUITextColor): TColor;
begin
  Result := WinUI.Controls.Base.WUITextColorDesign(AColor);
end;

procedure WUISetCompactResources(const AElement: IFrameworkElement; ACompact: Boolean);
begin
  WinUI.Controls.Base.WUISetCompactResources(AElement, ACompact);
end;

procedure WUICompactPickerFlyouts(AAdd: Boolean);
begin
  WinUI.Controls.Base.WUICompactPickerFlyouts(AAdd);
end;

procedure WUIDensityChanged(AContainer: TWinControl);
begin
  WinUI.Controls.Base.WUIDensityChanged(AContainer);
end;

function WUIGlyphXaml(const AIcon: string; const AElement: string = 'FontIcon'; ASize: Integer = 0;
  Standalone: Boolean = False): string;
begin
  Result := WinUI.Controls.Base.WUIGlyphXaml(AIcon, AElement, ASize, Standalone);
end;

procedure WUIAttr(SB: TStringBuilder; const AName, AValue: string);
begin
  WinUI.Controls.Base.WUIAttr(SB, AName, AValue);
end;

function WUIHStr(H: HSTRING): string;
begin
  Result := WinUI.Controls.Base.WUIHStr(H);
end;

function WUIColorXaml(AColor: TColor): string;
begin
  Result := WinUI.Controls.Base.WUIColorXaml(AColor);
end;

function WUISolidBrush(AColor: TColor): IInspectable;
begin
  Result := WinUI.Controls.Base.WUISolidBrush(AColor);
end;

procedure WUISetDesignAccent(AColor: TColor);
begin
  WinUI.Controls.Base.WUISetDesignAccent(AColor);
end;

procedure WUISetDesignAppStyle(const AName: string);
begin
  WinUI.Controls.Base.WUISetDesignAppStyle(AName);
end;

procedure WUIRefreshDesignPreviews;
begin
  WinUI.Controls.Base.WUIRefreshDesignPreviews;
end;

procedure WUIDesignBringToFront(AControl: Vcl.Controls.TControl);
begin
  WinUI.Controls.Base.WUIDesignBringToFront(AControl);
end;

procedure WUISelectDesignStyle(const AName: string);
begin
  WinUI.Controls.Base.WUISelectDesignStyle(AName);
end;

function WUIDesignStyleOf(AControl: Vcl.Controls.TControl): string;
begin
  Result := WinUI.Controls.Base.WUIDesignStyleOf(AControl);
end;

procedure WUIApplyScopeStyle(const AElement: IFrameworkElement; const AName: string);
begin
  WinUI.Controls.Base.WUIApplyScopeStyle(AElement, AName);
end;

function WUIColorRgb(AColor: TColor): Cardinal;
begin
  Result := WinUI.Controls.Base.WUIColorRgb(AColor);
end;

procedure WUIConnectedAnimation(ASource, ADest: TWUIControl; const AShow: TProc = nil);
begin
  WinUI.Controls.Base.WUIConnectedAnimation(ASource, ADest, AShow);
end;

procedure WUICaptureChildren(AParent: TWinControl);
begin
  WinUI.Controls.Base.WUICaptureChildren(AParent);
end;

procedure WUIAttachChildren(AParent: TWinControl; const AScope: IFrameworkElement);
begin
  WinUI.Controls.Base.WUIAttachChildren(AParent, AScope);
end;

procedure WUIDetachChildren(AParent: TWinControl; AIgnoreErrors: Boolean = False);
begin
  WinUI.Controls.Base.WUIDetachChildren(AParent, AIgnoreErrors);
end;

procedure WUISetHostCompactFlyouts(var AActive: Boolean; AOn: Boolean);
begin
  WinUI.Controls.Base.WUISetHostCompactFlyouts(AActive, AOn);
end;

end.
