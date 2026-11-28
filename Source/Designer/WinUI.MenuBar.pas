{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   Barre de menus : TWUIMenuBar (MenuBar)              }
{                                                       }
{*******************************************************}

unit WinUI.MenuBar;

{
  Comme dans WinUI, la barre de menus est un contrôle (aligné en haut par
  défaut) : elle se place, s'aperçoit et se dimensionne au designer comme les
  autres contrôles. Les éléments (Items, TWUIMenuEntry) sont décrits dans
  WinUI.MenuEntries : éléments de niveau 0 = titres de la barre
  (MenuBarItem), niveaux suivants = menus déroulants.
}

interface

uses
  Winapi.Windows,
  System.SysUtils,
  System.Classes,
  System.Types,
  Vcl.Graphics,
  Vcl.Controls,
  Winapi.WinRT,
  Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Controls,
  WinUI.MenuEntries;

type
  /// Barre de menus WinUI (MenuBar), éditée comme une collection d'éléments
  TWUIMenuBar = class(TWUIControl, IWUIMenuEntriesOwner, IWUIMenuBarOwner)
  private
    FItems: TWUIMenuEntries;
    FOnItemClick: TWUIMenuEntryEvent;
    FBar: IMenuBar;
    procedure SetItems(const Value: TWUIMenuEntries);
    procedure Rebuild;
  protected
    function XamlTag: string; override;
    procedure PeerCreated; override;
    procedure DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect); override;
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    { IWUIMenuEntriesOwner }
    procedure EntriesChanged(Item: TWUIMenuEntry);
    procedure EntryClicked(Item: TWUIMenuEntry);
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    procedure DetachPeer; override;
    /// OnUpdate des actions liées aux éléments (appelé par la fiche)
    procedure InitiateAction; override;
    /// Rectangle (pixels, aperçu) du titre de l'élément racine Index
    function TitleRect(Index: Integer): TRect;
    /// MenuBar WinUI, nil hors exécution
    property MenuBar: IMenuBar read FBar;
  published
    /// En haut de la fiche par défaut (comme un menu)
    property Align default alTop;
    property Items: TWUIMenuEntries read FItems write SetItems;
    /// Clic sur un élément (après son OnClick / son action)
    property OnItemClick: TWUIMenuEntryEvent read FOnItemClick write FOnItemClick;
  end;

implementation

uses
  Vcl.Menus,
  System.Win.WinRT,
  Winapi.Microsoft.UI.Xaml,
  WinUI.Interop,
  WinUI.Xaml.Lang;

const
  // texte de l'aperçu de conception (EN/FR/DE/JA)
  sMenuBarEmpty: TXamlText = (EN: 'MenuBar: Items (menus)'; FR: 'MenuBar : Items (menus)';
    DE: 'MenuBar: Items (Menüs)'; JA: 'MenuBar: Items (メニュー)');

{ TWUIMenuBar }

constructor TWUIMenuBar.Create(AOwner: TComponent);
begin
  inherited;
  FItems := TWUIMenuEntries.Create(Self, TWUIMenuEntry);
  // InitiateAction appelé par la fiche (actions liées aux éléments)
  ControlStyle := ControlStyle + [csActionClient];
  Align := alTop;
  SetBounds(0, 0, 400, 40);
end;

destructor TWUIMenuBar.Destroy;
begin
  if FItems <> nil then
    FItems.ReleasePeers;
  FreeAndNil(FItems);
  inherited;
end;

procedure TWUIMenuBar.SetItems(const Value: TWUIMenuEntries);
begin
  FItems.Assign(Value);
end;

procedure TWUIMenuBar.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if (Operation = opRemove) and (AComponent is TBasicAction) and (FItems <> nil) then
    for var I := 0 to FItems.Count - 1 do
      if FItems[I].Action = AComponent then
        FItems[I].Action := nil;
end;

procedure TWUIMenuBar.InitiateAction;
begin
  inherited;
  FItems.UpdateActions;
end;

function TWUIMenuBar.XamlTag: string;
begin
  Result := 'MenuBar';
end;

procedure TWUIMenuBar.PeerCreated;
begin
  FBar := Peer as IMenuBar;
  Rebuild;
end;

procedure TWUIMenuBar.DetachPeer;
begin
  FItems.ReleasePeers;
  FBar := nil;
  inherited;
end;

// Titres (éléments racines) créés par code dans la MenuBar ; les séparateurs
// de niveau 0 n'ont pas d'équivalent dans une barre de menus
procedure TWUIMenuBar.Rebuild;
var
  Roots: TArray<TWUIMenuEntry>;

  BarItem: IMenuBarItem;
begin
  if FBar = nil then
    Exit;
  Roots := nil;
  for var I in FItems.Children(-1) do
    if FItems[I].Kind <> mkSeparator then
      Roots := Roots + [FItems[I]];
  // Les MenuBarItem sont toujours recréés : vider la collection Items d'un
  // MenuBarItem ne retire pas les éléments de son menu affiché (ils
  // s'accumulent). Une régénération demandée pendant un clic de menu est
  // reportée après le clic (TWUIMenuEntries.EntryClicked), menu fermé.
  FItems.ReleasePeers;
  FBar.Items.Clear;
  for var K := 0 to High(Roots) do
  begin
    BarItem := WUILoadXaml(FItems.BarItemXaml(Roots[K].Index)) as IMenuBarItem;
    FBar.Items.Append(BarItem);
    FItems.BindBarItem(Roots[K].Index, BarItem);
  end;
end;

procedure TWUIMenuBar.EntriesChanged(Item: TWUIMenuEntry);
begin
  if FBar = nil then
    Invalidate
  else if Item = nil then
    Rebuild
  else
    FItems.UpdatePeer(Item);
end;

procedure TWUIMenuBar.EntryClicked(Item: TWUIMenuEntry);
begin
  if Assigned(FOnItemClick) then
    FOnItemClick(Self, Item);
end;

{ Aperçu designer : titres de la barre, comme la MenuBar WinUI }

function TWUIMenuBar.TitleRect(Index: Integer): TRect;
var
  X, W: Integer;
begin
  Result := TRect.Empty;
  Canvas.Font.Name := 'Segoe UI';
  Canvas.Font.Height := -Sc(14);
  X := Sc(4);
  for var I in FItems.Children(-1) do
  begin
    if (FItems[I].Kind = mkSeparator) or not FItems[I].Visible then
      Continue;
    W := Canvas.TextWidth(StripHotkey(FItems[I].Caption)) + Sc(24);
    if I = Index then
      Exit(Rect(X, Sc(4), X + W, ClientHeight - Sc(4)));
    Inc(X, W);
  end;
end;

procedure TWUIMenuBar.DesignPaint(C: Vcl.Graphics.TCanvas; R: TRect);
var
  TR: TRect;
  Any: Boolean;
begin
  Any := False;
  for var I in FItems.Children(-1) do
  begin
    TR := TitleRect(I);
    if TR.IsEmpty then
      Continue;
    Any := True;
    if FItems[I].Enabled and Enabled then
      PaintText(C, TR, StripHotkey(FItems[I].Caption), clFluentText, 14, False,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE)
    else
      PaintText(C, TR, StripHotkey(FItems[I].Caption), clFluentTextHint, 14, False,
        DT_CENTER or DT_VCENTER or DT_SINGLELINE);
  end;
  if not Any then
  begin
    C.Pen.Color := clFluentStroke;
    C.Pen.Style := psDot;
    C.Brush.Style := bsClear;
    C.Rectangle(R);
    C.Pen.Style := psSolid;
    PaintPlaceholder(C, R, XT(sMenuBarEmpty));
  end;
end;

end.
