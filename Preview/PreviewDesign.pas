{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit PreviewDesign;

// Surface de conception de l'aperçu XAML : glisser-déposer natif de WinUI (CanDragItems,
// CanDrag, AllowDrop) et poignées de taille (Thumb).
//  - Un contrôle de la palette se dépose dans un conteneur, l'élément sélectionné se
//    déplace ; la place suit le conteneur (Grid : ligne et colonne, Canvas : position,
//    StackPanel : rang), sans marges calculées.
//  - Poignées : largeur et hauteur de l'élément sélectionné.
//  - Suppr retire l'élément ; un double-clic dans la palette l'insère.
// Toute modification est un texte XAML, remis à la fenêtre (TDesignHost.ApplyDesignText),
// qui le rend puis l'envoie à l'IDE.
// TDesignHost est ce que la surface connaît de la fenêtre (TPreviewWindow en dérive) :
// l'état de la sélection et du dernier rendu, et quelques opérations.

interface

uses
  Winapi.Windows, System.SysUtils, System.Types, Winapi.WinRT, Winapi.CommonTypes,
  Winapi.Microsoft.CommonTypes, Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT,
  WinUI.Xaml.Loader;

type
  /// Ce que la surface de conception utilise de la fenêtre de l'aperçu
  TDesignHost = class
  protected
    FWnd: HWND;                       // fenêtre WinUI de l'aperçu
    FStatus: ITextBlock;              // ligne d'état
    FSource: string;                  // dernier texte rendu
    FContent: IFrameworkElement;      // racine rendue
    FPrepared: TXamlPrepared;         // préparation du dernier rendu valide
    FOverlay: IFrameworkElement;      // calque des cadres, au-dessus du rendu
    FSelRect: IFrameworkElement;      // cadre de sélection
    FSelectMode: Boolean;
    FSel: Integer;                    // index de l'élément sélectionné, -1 : aucun
    FSelObj: IFrameworkElement;
    /// Objet affiché d'un élément du source (AIndex remonte au premier parent affiché)
    function ObjectOf(var AIndex: Integer): IFrameworkElement; virtual; abstract;
    /// Élément du source derrière un élément de l'arbre
    function SourceElementOf(const AElem: IUIElement; out AObj: IFrameworkElement): Integer; virtual; abstract;
    /// Élément du source sous un point (coordonnées de la fenêtre), -1 : aucun
    function ElementAt(const APoint: TPointF; out AObj: IFrameworkElement): Integer; virtual; abstract;
    /// False (et message) si le texte actuel est plus récent que le rendu
    function CanDesign: Boolean; virtual; abstract;
    /// Nouveau texte XAML : rendu, puis envoyé à l'IDE (ou écrit dans le fichier)
    procedure ApplyDesignText(const AText: string; ASelectStart: Integer); virtual; abstract;
    procedure Render(const Source: string); virtual; abstract;
    procedure SetSelectMode(AOn: Boolean); virtual; abstract;
    procedure UpdateHighlights; virtual; abstract;
  end;

  /// Glisser-déposer et poignées de taille, sur le calque de la fenêtre AHost
  TDesignSurface = class
  private
    type
      /// Place visée par un dépôt
      TDropInfo = record
        Parent: Integer;          // index de FPrepared.Elements du conteneur
        Index: Integer;           // rang parmi ses enfants, -1 : à la fin
        Attrs: TArray<string>;    // nom, valeur… donnés à l'élément déposé
        Caption: string;          // texte montré près du pointeur
        Zone: TRectF;             // cadre de la zone visée (calque)
        Line: TRectF;             // trait d'insertion (calque) ; largeur nulle : aucun
      end;
    var
      FHost: TDesignHost;
      FPaletteList: IInspectable;
      FDropRect: IFrameworkElement;
      FDropLine: IFrameworkElement;
      FThumbs: array[0..2] of IFrameworkElement;   // droite, bas, coin
      FDragSnippet: string;        // XAML glissé depuis la palette
      FDragMoving: Boolean;        // déplacement de l'élément sélectionné
      FGrab: TPointF;              // point saisi, dans l'élément déplacé
      FPressOnSel: Boolean;        // dernier appui sur un élément (il est sélectionné)
      FResizeKind: Integer;        // poignée en cours, -1 : aucune
      FResizeSize: TSizeF;         // taille au début du redimensionnement
      FResizeCursor: TPoint;       // pointeur (écran) au début
      FResizeNew: TSizeF;
      FResizeMoved: Boolean;       // la poignée a bougé (un simple clic n'écrit rien)
    function AcceptsDrop(AIndex: Integer): Boolean;
    function ComputeDrop(const APoint: TPointF; out AInfo: TDropInfo): Boolean;
    procedure ShowDrop(const AInfo: TDropInfo; AVisible: Boolean);
    procedure PlaceBox(const ABox: IFrameworkElement; const ARect: TRectF);
    function ToOverlay(const AObj: IFrameworkElement; const ARect: TRectF): TRectF;
    procedure DropAt(const APoint: TPointF);
  public
    /// AFind : élément nommé de l'interface de l'aperçu (calque, cadres, poignées, palette)
    constructor Create(AHost: TDesignHost; const AFind: TFunc<string, IInspectable>);
    /// Poignées placées sur le cadre de sélection (après chaque mise en page)
    procedure PlaceThumbs;
    /// Liste de palette (celle de l'aperçu, ou celle de la fenêtre à part incrustée dans
    /// l'IDE) reliée au glisser-déposer et au double-clic
    procedure AttachPaletteList(const AList: IInspectable);
    /// Appui sur le calque : sur un élément (sélectionné, il peut être glissé ensuite) au
    /// point APoint (coordonnées de la fenêtre), ou dans le vide
    procedure Pressed(AOnElement: Boolean; const APoint: TPointF);
    /// Voir TPreviewWindow
    procedure InsertSnippet(const ASnippet: string);
    procedure DropSnippetAt(const APoint: TPointF; const ASnippet: string);
    procedure ResizeSelection(AWidth, AHeight: Double);
    procedure DeleteSelection;
    // événements natifs du glisser-déposer et des poignées (XamlAddHandler)
    procedure PaletteDragStarting(Sender: IInspectable; E: IInspectable);
    procedure PaletteDoubleTapped(Sender: IInspectable; E: IInspectable);
    procedure PaletteDragCompleted(Sender: IInspectable; E: IInspectable);
    procedure OverlayDragStarting(Sender: IInspectable; E: IInspectable);
    procedure OverlayDragOver(Sender: IInspectable; E: IInspectable);
    procedure OverlayDragLeave(Sender: IInspectable; E: IInspectable);
    procedure OverlayDrop(Sender: IInspectable; E: IInspectable);
    procedure OverlayDropCompleted(Sender: IInspectable; E: IInspectable);
    procedure ThumbStarted(Sender: IInspectable; E: IInspectable);
    procedure ThumbDelta(Sender: IInspectable; E: IInspectable);
    procedure ThumbCompleted(Sender: IInspectable; E: IInspectable);
  end;

/// Même objet WinRT (identité COM : IUnknown)
function SameObj(const A, B: IInterface): Boolean;

implementation

uses
  System.Math, System.StrUtils, System.Win.WinRT, Winapi.Foundation, Winapi.Microsoft.UI.Xaml.Media, WinUI.Interop,
  WinUI.Xaml.Lang, WinUI.Xaml.CodeGen, WinUI.Xaml.Binding, WinUI.Xaml.Runtime, PreviewPalette, PreviewUi;

function SameObj(const A, B: IInterface): Boolean;
begin
  if (A = nil) or (B = nil) then
    Exit((A = nil) and (B = nil));
  Result := (A as IUnknown) = (B as IUnknown);
end;

{ TDesignSurface }

constructor TDesignSurface.Create(AHost: TDesignHost; const AFind: TFunc<string, IInspectable>);
begin
  inherited Create;
  FHost := AHost;
  FResizeKind := -1;
  // glisser-déposer natif : palette -> aperçu, élément sélectionné -> autre place
  FDropRect := AFind('dropRect') as IFrameworkElement;
  FDropLine := AFind('dropLine') as IFrameworkElement;
  XamlAddHandler(FHost.FOverlay, 'DragStarting', Self, 'OverlayDragStarting');
  XamlAddHandler(FHost.FOverlay, 'DragOver', Self, 'OverlayDragOver');
  XamlAddHandler(FHost.FOverlay, 'DragLeave', Self, 'OverlayDragLeave');
  XamlAddHandler(FHost.FOverlay, 'Drop', Self, 'OverlayDrop');
  XamlAddHandler(FHost.FOverlay, 'DropCompleted', Self, 'OverlayDropCompleted');
  FPaletteList := AFind('paletteList');
  AttachPaletteList(FPaletteList);
  // poignées de taille
  FThumbs[0] := AFind('thumbRight') as IFrameworkElement;
  FThumbs[1] := AFind('thumbBottom') as IFrameworkElement;
  FThumbs[2] := AFind('thumbCorner') as IFrameworkElement;
  for var T in FThumbs do
  begin
    XamlAddHandler(T, 'DragStarted', Self, 'ThumbStarted');
    XamlAddHandler(T, 'DragDelta', Self, 'ThumbDelta');
    XamlAddHandler(T, 'DragCompleted', Self, 'ThumbCompleted');
  end;
end;

procedure TDesignSurface.AttachPaletteList(const AList: IInspectable);
begin
  XamlAddHandler(AList, 'DragItemsStarting', Self, 'PaletteDragStarting');
  XamlAddHandler(AList, 'DoubleTapped', Self, 'PaletteDoubleTapped');
  XamlAddHandler(AList, 'DragItemsCompleted', Self, 'PaletteDragCompleted');
end;

procedure TDesignSurface.Pressed(AOnElement: Boolean; const APoint: TPointF);
begin
  FPressOnSel := AOnElement;
  if AOnElement and (FHost.FSelObj <> nil) then
    FGrab := (FHost.FSelObj as IUIElement).TransformToVisual(nil).Inverse.TransformPoint(APoint);
end;

// Rectangle d'un élément dans le calque
function TDesignSurface.ToOverlay(const AObj: IFrameworkElement; const ARect: TRectF): TRectF;
begin
  // Rect WinRT dans un TRectF : Left = X, Top = Y, Right = largeur, Bottom = hauteur
  Result := (AObj as IUIElement).TransformToVisual(FHost.FOverlay as IUIElement).TransformBounds(ARect);
end;

// Cadre ABox placé sur ARect (calque ; Right = largeur, Bottom = hauteur), masqué si vide
procedure TDesignSurface.PlaceBox(const ABox: IFrameworkElement; const ARect: TRectF);
begin
  var UI := ABox as IUIElement;
  if (ARect.Right <= 0) or (ARect.Bottom <= 0) then
  begin
    if UI.get_Visibility <> Winapi.Microsoft.CommonTypes.Visibility.Collapsed then
      UI.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Collapsed);
    Exit;
  end;
  var M := ABox.Margin;
  if (Abs(M.Left - ARect.Left) > 0.5) or (Abs(M.Top - ARect.Top) > 0.5) then
  begin
    M.Left := ARect.Left;
    M.Top := ARect.Top;
    M.Right := 0;
    M.Bottom := 0;
    ABox.Margin := M;
  end;
  if IsNan(ABox.Width) or (Abs(ABox.Width - ARect.Right) > 0.5) then
    ABox.Width := ARect.Right;
  if IsNan(ABox.Height) or (Abs(ABox.Height - ARect.Bottom) > 0.5) then
    ABox.Height := ARect.Bottom;
  if UI.get_Visibility <> Winapi.Microsoft.CommonTypes.Visibility.Visible then
    UI.put_Visibility(Winapi.Microsoft.CommonTypes.Visibility.Visible);
end;

// Poignées sur le cadre de sélection : élément affiché lui-même (pas la racine, pas un
// élément de modèle) ; immobiles pendant un redimensionnement
procedure TDesignSurface.PlaceThumbs;
begin
  if FThumbs[0] = nil then
    Exit;
  if FResizeKind >= 0 then
    Exit;
  var Show := FHost.FSelectMode and (FHost.FSelObj <> nil) and not FDragMoving and (FHost.FSel > 0) and
    (FHost.FSel <= High(FHost.FPrepared.Elements)) and
    ((FHost.FSelRect as IUIElement).get_Visibility = Winapi.Microsoft.CommonTypes.Visibility.Visible);
  if Show then
  begin
    var V := FHost.FSel;
    Show := (FHost.ObjectOf(V) <> nil) and (V = FHost.FSel);
  end;
  var M := FHost.FSelRect.Margin;
  var W := FHost.FSelRect.Width;
  var H := FHost.FSelRect.Height;
  for var K := 0 to 2 do
    if not Show then
      PlaceBox(FThumbs[K], TRectF.Empty)
    else
    begin
      var X := M.Left + W - 4;
      var Y := M.Top + H - 4;
      if K = 0 then
        Y := M.Top + H / 2 - 4
      else if K = 1 then
        X := M.Left + W / 2 - 4;
      PlaceBox(FThumbs[K], TRectF.Create(X, Y, 8, 8));
    end;
end;

// L'élément AIndex reçoit-il un élément déposé ? (affiché lui-même ; panneau, ou
// contenu unique encore vide ; jamais l'élément déplacé ni l'un de ses enfants)
function TDesignSurface.AcceptsDrop(AIndex: Integer): Boolean;
begin
  Result := False;
  if (AIndex < 0) or (AIndex > High(FHost.FPrepared.Elements)) then
    Exit;
  var El := FHost.FPrepared.Elements[AIndex];
  var Sel := FHost.FSel;
  if FDragMoving and (Sel >= 0) and (El.Start >= FHost.FPrepared.Elements[Sel].Start) and
    (El.Start < FHost.FPrepared.Elements[Sel].Finish) then
    Exit;
  var V := AIndex;
  if (FHost.ObjectOf(V) = nil) or (V <> AIndex) then
    Exit;
  case XamlContainerKind(El.Tag) of
    xcPanel:
      Result := True;
    xcSingle:
      begin
        for var A in XamlTagAttributes(FHost.FSource, El.Start) do
          if (A.Name = 'Content') or (A.Name = 'Child') then
            Exit;
        for var C in XamlContentChildren(FHost.FSource, El.Start) do
          if not FDragMoving or (Sel < 0) or (C.Start <> FHost.FPrepared.Elements[Sel].Start) then
            Exit;
        Result := True;
      end;
  end;
end;

// Place visée au point (coordonnées de la fenêtre) : premier conteneur qui accepte,
// en remontant depuis l'élément sous le pointeur ; la place suit sa disposition
function TDesignSurface.ComputeDrop(const APoint: TPointF; out AInfo: TDropInfo): Boolean;
var
  HitObjIgnored: IFrameworkElement; // objet sous le point (inutile ici : seul le rang compte)
begin
  Result := False;
  AInfo := Default(TDropInfo);
  AInfo.Parent := -1;
  AInfo.Index := -1;
  var Content := FHost.FContent;
  if Content = nil then
    Exit;
  var Target := -1;
  // élément sous le point comme pour la sélection (panneau vide compris, contenu d'un
  // ScrollViewer avant son modèle : un dépôt sur sa barre de défilement vise donc son
  // contenu), puis premier conteneur qui accepte en remontant
  var Index := FHost.ElementAt(APoint, HitObjIgnored);
  while (Index >= 0) and (Target < 0) do
    if AcceptsDrop(Index) then
      Target := Index
    else
      Index := FHost.FPrepared.Elements[Index].Parent;
  // fond vide de la racine (sans Background, pas touché par le test)
  if (Target < 0) and AcceptsDrop(0) then
  begin
    var R := ToOverlay(Content, TRectF.Create(0, 0, Content.ActualWidth, Content.ActualHeight));
    var P := (FHost.FOverlay as IUIElement).TransformToVisual(nil).Inverse.TransformPoint(APoint);
    if (P.X >= R.Left) and (P.Y >= R.Top) and (P.X < R.Left + R.Right) and (P.Y < R.Top + R.Bottom) then
      Target := 0;
  end;
  if Target < 0 then
    Exit;
  var El := FHost.FPrepared.Elements[Target];
  var V := Target;
  var TObj := FHost.ObjectOf(V);
  var Local := (TObj as IUIElement).TransformToVisual(nil).Inverse.TransformPoint(APoint);
  var Tag := XamlLocalName(El.Tag);
  var Detail := '';
  AInfo.Parent := Target;
  AInfo.Zone := ToOverlay(TObj, TRectF.Create(0, 0, TObj.ActualWidth, TObj.ActualHeight));
  // propriétés attachées de l'ancien conteneur retirées, sauf celles du nouveau
  var ClearGrid: TArray<string> := ['Grid.Row', '', 'Grid.Column', '', 'Grid.RowSpan', '', 'Grid.ColumnSpan', ''];
  var ClearCanvas: TArray<string> := ['Canvas.Left', '', 'Canvas.Top', ''];
  if XamlIsKindOf(Tag, 'Grid') then
  begin
    // cellule sous le pointeur (tailles réelles des lignes et colonnes, espacements)
    var G := TObj as IGrid;
    var Row := 0;
    var Col := 0;
    var Cell := TRectF.Create(0, 0, TObj.ActualWidth, TObj.ActualHeight);
    var Rows := G.RowDefinitions;
    var Pos := 0.0;
    for var I := 0 to Integer(Rows.Size) - 1 do
    begin
      var H := Rows.GetAt(I).ActualHeight;
      if (Local.Y < Pos + H + G.RowSpacing / 2) or (I = Integer(Rows.Size) - 1) then
      begin
        Row := I;
        Cell.Top := Pos;
        Cell.Bottom := H;
        Break;
      end;
      Pos := Pos + H + G.RowSpacing;
    end;
    var Cols := G.ColumnDefinitions;
    Pos := 0;
    for var I := 0 to Integer(Cols.Size) - 1 do
    begin
      var W := Cols.GetAt(I).ActualWidth;
      if (Local.X < Pos + W + G.ColumnSpacing / 2) or (I = Integer(Cols.Size) - 1) then
      begin
        Col := I;
        Cell.Left := Pos;
        Cell.Right := W;
        Break;
      end;
      Pos := Pos + W + G.ColumnSpacing;
    end;
    AInfo.Zone := ToOverlay(TObj, Cell);
    AInfo.Attrs := ['Grid.Row', IfThen(Row > 0, IntToStr(Row), ''), 'Grid.Column', IfThen(Col > 0, IntToStr(Col), ''),
      'Grid.RowSpan', '', 'Grid.ColumnSpan', ''] + ClearCanvas;
    if (Rows.Size > 1) or (Cols.Size > 1) then
      Detail := Format(XT(sCell), [Row, Col]);
  end
  else if XamlIsKindOf(Tag, 'Canvas') then
  begin
    // position : là où le pointeur lâche le point saisi
    var X := Round(Local.X);
    var Y := Round(Local.Y);
    if FDragMoving then
    begin
      X := Round(Local.X - FGrab.X);
      Y := Round(Local.Y - FGrab.Y);
    end;
    AInfo.Attrs := ['Canvas.Left', IntToStr(X), 'Canvas.Top', IntToStr(Y)] + ClearGrid;
    Detail := Format(XT(sPosition), [X, Y]);
  end
  else
  begin
    AInfo.Attrs := ClearGrid + ClearCanvas;
    if XamlIsKindOf(Tag, 'StackPanel') then
    begin
      // rang : avant le premier enfant dont le milieu est après le pointeur
      var Vertical: Boolean := (TObj as IStackPanel).get_Orientation = Winapi.Microsoft.UI.Xaml.ControlsRT.Orientation.Vertical;
      var Kids := XamlContentChildren(FHost.FSource, El.Start);
      var Last := TRectF.Empty;
      for var I := 0 to High(Kids) do
      begin
        var K := -1;
        for var J := 0 to High(FHost.FPrepared.Elements) do
          if FHost.FPrepared.Elements[J].Start = Kids[I].Start then
            K := J;
        var KV := K;
        var KObj: IFrameworkElement := nil;
        if K >= 0 then
          KObj := FHost.ObjectOf(KV);
        if (KObj = nil) or (KV <> K) or (FDragMoving and (K = FHost.FSel)) then
          Continue;
        var R := (KObj as IUIElement).TransformToVisual(TObj as IUIElement).TransformBounds(
          TRectF.Create(0, 0, KObj.ActualWidth, KObj.ActualHeight));
        if (Vertical and (Local.Y < R.Top + R.Bottom / 2)) or (not Vertical and (Local.X < R.Left + R.Right / 2)) then
        begin
          AInfo.Index := I;
          // trait d'insertion avant cet enfant
          if Vertical then
            AInfo.Line := ToOverlay(TObj, TRectF.Create(0, Max(0, R.Top - 2), TObj.ActualWidth, 2))
          else
            AInfo.Line := ToOverlay(TObj, TRectF.Create(Max(0, R.Left - 2), 0, 2, TObj.ActualHeight));
          Break;
        end;
        Last := R;
      end;
      // à la fin : trait après le dernier enfant
      if (AInfo.Index < 0) and (Last.Right > 0) then
        if Vertical then
          AInfo.Line := ToOverlay(TObj, TRectF.Create(0, Last.Top + Last.Bottom, TObj.ActualWidth, 2))
        else
          AInfo.Line := ToOverlay(TObj, TRectF.Create(Last.Left + Last.Right, 0, 2, TObj.ActualHeight));
      Detail := Format(XT(sRank), [IfThen(AInfo.Index < 0, Length(Kids), AInfo.Index) + 1]);
    end;
  end;
  var TargetName := Tag;
  if (El.Name <> '') and not El.Name.StartsWith('__xk') then
    TargetName := Tag + ' ' + El.Name;
  if FDragMoving then
    AInfo.Caption := Format(XT(sMoveInto), [TargetName])
  else
    AInfo.Caption := Format(XT(sInsertInto), [TargetName]);
  if Detail <> '' then
    AInfo.Caption := AInfo.Caption + ' (' + Detail + ')';
  Result := True;
end;

procedure TDesignSurface.ShowDrop(const AInfo: TDropInfo; AVisible: Boolean);
begin
  if AVisible then
  begin
    PlaceBox(FDropRect, AInfo.Zone);
    PlaceBox(FDropLine, AInfo.Line);
  end
  else
  begin
    PlaceBox(FDropRect, TRectF.Empty);
    PlaceBox(FDropLine, TRectF.Empty);
  end;
end;

// Dépôt au point : XAML de la palette inséré, ou élément sélectionné déplacé
procedure TDesignSurface.DropAt(const APoint: TPointF);
var
  Info: TDropInfo;
begin
  if not ComputeDrop(APoint, Info) or not FHost.CanDesign then
    Exit;
  var Source := FHost.FSource;
  var ParentStart := FHost.FPrepared.Elements[Info.Parent].Start;
  var NewStart := 0;
  var Text := '';
  if FDragMoving then
  begin
    if (FHost.FSel < 0) or (FHost.FSel > High(FHost.FPrepared.Elements)) then
      Exit;
    var El := FHost.FPrepared.Elements[FHost.FSel];
    // attributs (ligne, colonne, position) d'abord, dans l'élément en place
    var WithAttrs := XamlSetAttributes(Source, El.Start, Info.Attrs);
    var Delta := Length(WithAttrs) - Length(Source);
    if (El.Parent = Info.Parent) and (Info.Index < 0) then
    begin
      // même conteneur sans rang (Grid, Canvas…) : seule la place change
      Text := WithAttrs;
      NewStart := El.Start;
    end
    else
    begin
      if ParentStart > El.Start then
        Inc(ParentStart, Delta);
      Text := XamlMoveElement(WithAttrs, El.Start, El.Finish + Delta, ParentStart, Info.Index, NewStart);
    end;
  end
  else if FDragSnippet <> '' then
    Text := XamlInsertChild(Source, ParentStart, Info.Index, XamlSetAttributes(FDragSnippet, 1, Info.Attrs), NewStart);
  if Text <> '' then
    FHost.ApplyDesignText(Text, NewStart);
end;

procedure TDesignSurface.DropSnippetAt(const APoint: TPointF; const ASnippet: string);
begin
  FDragSnippet := ASnippet;
  FDragMoving := ASnippet = '';
  try
    DropAt(APoint);
  finally
    FDragSnippet := '';
    FDragMoving := False;
  end;
end;

procedure TDesignSurface.InsertSnippet(const ASnippet: string);
begin
  if (FHost.FContent = nil) or (ASnippet = '') or not FHost.CanDesign then
    Exit;
  var Sel := FHost.FSel;
  var Parent := -1;
  var Index := -1;
  if (Sel >= 0) and (Sel <= High(FHost.FPrepared.Elements)) then
    if AcceptsDrop(Sel) then
      Parent := Sel
    else if AcceptsDrop(FHost.FPrepared.Elements[Sel].Parent) then
    begin
      // après l'élément sélectionné, dans son conteneur
      Parent := FHost.FPrepared.Elements[Sel].Parent;
      var Kids := XamlContentChildren(FHost.FSource, FHost.FPrepared.Elements[Parent].Start);
      for var I := 0 to High(Kids) do
        if Kids[I].Start = FHost.FPrepared.Elements[Sel].Start then
          Index := I + 1;
    end;
  if (Parent < 0) and AcceptsDrop(0) then
    Parent := 0;
  if Parent < 0 then
    Exit;
  var NewStart: Integer;
  var Text := XamlInsertChild(FHost.FSource, FHost.FPrepared.Elements[Parent].Start, Index, ASnippet, NewStart);
  FHost.ApplyDesignText(Text, NewStart);
end;

procedure TDesignSurface.DeleteSelection;
begin
  var Sel := FHost.FSel;
  if (Sel < 0) or (Sel > High(FHost.FPrepared.Elements)) or (FHost.FPrepared.Elements[Sel].Parent < 0) or
    not FHost.CanDesign then
    Exit;
  var El := FHost.FPrepared.Elements[Sel];
  // le conteneur, avant l'élément, garde sa position : il devient la sélection
  FHost.ApplyDesignText(XamlRemoveElement(FHost.FSource, El.Start, El.Finish), FHost.FPrepared.Elements[El.Parent].Start);
end;

procedure TDesignSurface.ResizeSelection(AWidth, AHeight: Double);
begin
  if (FHost.FSel < 0) or (FHost.FSel > High(FHost.FPrepared.Elements)) or not FHost.CanDesign then
  begin
    if FHost.FSource <> '' then
      FHost.Render(FHost.FSource);   // efface l'essai en direct
    Exit;
  end;
  var Attrs: TArray<string> := [];
  if AWidth > 0 then
    Attrs := Attrs + ['Width', IntToStr(Round(AWidth))];
  if AHeight > 0 then
    Attrs := Attrs + ['Height', IntToStr(Round(AHeight))];
  var El := FHost.FPrepared.Elements[FHost.FSel];
  FHost.ApplyDesignText(XamlSetAttributes(FHost.FSource, El.Start, Attrs), El.Start);
end;

procedure TDesignSurface.PaletteDragStarting(Sender: IInspectable; E: IInspectable);
begin
  var Args := E as IDragItemsStartingEventArgs;
  var Item: TObject := nil;
  if Args.Items.Size > 0 then
    Item := XamlObjectOf(Args.Items.GetAt(0));
  if not (Item is TPaletteItem) or TPaletteItem(Item).IsHeader then
  begin
    Args.Cancel := True;
    Exit;
  end;
  FDragSnippet := TPaletteItem(Item).Snippet;
  FDragMoving := False;
  // le texte suit aussi : déposé dans un éditeur de code, il y est inséré
  Args.Data.SetText(TWindowsString(FDragSnippet));
  Args.Data.RequestedOperation := DataPackageOperation.Copy;
  // le calque reçoit les dépôts en mode Sélection
  if not FHost.FSelectMode then
    FHost.SetSelectMode(True);
end;

// Glisser de la palette terminé (déposé ou abandonné) : le XAML glissé ne vaut plus
procedure TDesignSurface.PaletteDragCompleted(Sender: IInspectable; E: IInspectable);
begin
  WUIRunLater(
    procedure
    begin
      if not FDragMoving then
        FDragSnippet := '';
    end);
end;

procedure TDesignSurface.PaletteDoubleTapped(Sender: IInspectable; E: IInspectable);
begin
  // liste double-cliquée : celle de l'aperçu ou celle de la fenêtre à part
  var List := Sender;
  if not Supports(List, Primitives_ISelector) then
    List := FPaletteList;
  var Item := XamlObjectOf((List as Primitives_ISelector).SelectedItem);
  if (Item is TPaletteItem) and not TPaletteItem(Item).IsHeader then
    InsertSnippet(TPaletteItem(Item).Snippet);
end;

procedure TDesignSurface.OverlayDragStarting(Sender: IInspectable; E: IInspectable);
begin
  var Args := E as IDragStartingEventArgs;
  // seul un élément qu'on vient d'appuyer (sélectionné), hors racine, se déplace
  var Sel := FHost.FSel;
  if not FHost.FSelectMode or not FPressOnSel or (FResizeKind >= 0) or (Sel <= 0) or
    (Sel > High(FHost.FPrepared.Elements)) or (FHost.FPrepared.Elements[Sel].Parent < 0) then
  begin
    Args.Cancel := True;
    Exit;
  end;
  FDragMoving := True;
  FDragSnippet := '';
  var El := FHost.FPrepared.Elements[Sel];
  Args.Data.SetText(TWindowsString(Copy(FHost.FSource, El.Start, El.Finish - El.Start)));
  Args.Data.RequestedOperation := DataPackageOperation.Move;
  Args.AllowedOperations := DataPackageOperation.Move;
  // image du glisser : celle du texte (le calque entier n'a pas de sens)
  Args.DragUI.SetContentFromDataPackage;
  PlaceThumbs;
end;

procedure TDesignSurface.OverlayDragOver(Sender: IInspectable; E: IInspectable);
var
  Info: TDropInfo;
begin
  var Args := E as IDragEventArgs;
  // glisser venu d'ailleurs (fichier, texte d'une autre application) : refusé
  if (not FDragMoving and (FDragSnippet = '')) or not ComputeDrop(Args.GetPosition(nil), Info) then
  begin
    Args.AcceptedOperation := DataPackageOperation.None;
    ShowDrop(Info, False);
    Exit;
  end;
  if FDragMoving then
    Args.AcceptedOperation := DataPackageOperation.Move
  else
    Args.AcceptedOperation := DataPackageOperation.Copy;
  Args.DragUIOverride.Caption := TWindowsString(Info.Caption);
  Args.DragUIOverride.IsCaptionVisible := True;
  ShowDrop(Info, True);
  Args.Handled := True;
end;

procedure TDesignSurface.OverlayDragLeave(Sender: IInspectable; E: IInspectable);
var
  Info: TDropInfo;
begin
  ShowDrop(Info, False);
end;

procedure TDesignSurface.OverlayDrop(Sender: IInspectable; E: IInspectable);
var
  Info: TDropInfo;
begin
  var Args := E as IDragEventArgs;
  ShowDrop(Info, False);
  Args.Handled := True;
  if not FDragMoving and (FDragSnippet = '') then
    Exit;
  var Point := Args.GetPosition(nil);
  // différé : le dépôt se termine avant le nouveau rendu
  WUIRunLater(
    procedure
    begin
      try
        DropAt(Point);
      finally
        FDragSnippet := '';
        FDragMoving := False;
      end;
    end);
end;

procedure TDesignSurface.OverlayDropCompleted(Sender: IInspectable; E: IInspectable);
var
  Info: TDropInfo;
begin
  // glisser abandonné (Échap, lâché hors de l'aperçu)
  ShowDrop(Info, False);
  WUIRunLater(
    procedure
    begin
      FDragSnippet := '';
      FDragMoving := False;
      FHost.UpdateHighlights;
    end);
end;

procedure TDesignSurface.ThumbStarted(Sender: IInspectable; E: IInspectable);
begin
  var SelObj := FHost.FSelObj;
  if SelObj = nil then
    Exit;
  FResizeKind := -1;
  for var K := 0 to 2 do
    if SameObj(Sender, FThumbs[K]) then
      FResizeKind := K;
  FResizeSize := TSizeF.Create(SelObj.ActualWidth, SelObj.ActualHeight);
  FResizeNew := FResizeSize;
  FResizeMoved := False;
  GetCursorPos(FResizeCursor);
end;

// Taille suivie au pointeur (écran, ramené en DIP) : indépendant du calcul des
// déplacements du Thumb, qui reste immobile pendant ce temps
procedure TDesignSurface.ThumbDelta(Sender: IInspectable; E: IInspectable);
var
  P: TPoint;
begin
  var SelObj := FHost.FSelObj;
  if (FResizeKind < 0) or (SelObj = nil) then
    Exit;
  GetCursorPos(P);
  var Scale := GetDpiForWindow(FHost.FWnd) / 96;
  if Scale <= 0 then
    Scale := 1;
  if FResizeKind in [0, 2] then
  begin
    FResizeNew.cx := Max(4, Round(FResizeSize.cx + (P.X - FResizeCursor.X) / Scale));
    FResizeMoved := FResizeMoved or (Abs(FResizeNew.cx - FResizeSize.cx) >= 1);
    SelObj.Width := FResizeNew.cx;
  end;
  if FResizeKind in [1, 2] then
  begin
    FResizeNew.cy := Max(4, Round(FResizeSize.cy + (P.Y - FResizeCursor.Y) / Scale));
    FResizeMoved := FResizeMoved or (Abs(FResizeNew.cy - FResizeSize.cy) >= 1);
    SelObj.Height := FResizeNew.cy;
  end;
  FHost.FStatus.Text := TWindowsString(Format(XT(sSizeInfo), [Round(FResizeNew.cx), Round(FResizeNew.cy)]));
end;

procedure TDesignSurface.ThumbCompleted(Sender: IInspectable; E: IInspectable);
begin
  var Kind := FResizeKind;
  FResizeKind := -1;
  if Kind < 0 then
    Exit;
  // un simple clic sur une poignée ne fige pas la taille
  if not FResizeMoved then
    Exit;
  var W := -1.0;
  var H := -1.0;
  if Kind in [0, 2] then
    W := FResizeNew.cx;
  if Kind in [1, 2] then
    H := FResizeNew.cy;
  var Canceled := (E as Primitives_IDragCompletedEventArgs).Canceled;
  // après l'événement de la poignée : le rendu remplace l'arbre
  WUIRunLater(
    procedure
    begin
      if Canceled then
        FHost.Render(FHost.FSource)
      else
        ResizeSelection(W, H);
    end);
end;

end.
