{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.IDE.Insight;

// Complétion (Code Insight) des fichiers .xaml dans l'éditeur de RAD Studio.
//  - Dans une balise ouvrante (après un blanc, ou Ctrl+Espace sur un nom en cours) :
//    x:Name, les propriétés modifiables et les événements de l'élément, hérités compris.
//    Une propriété insère Text="" (curseur entre les guillemets) ; un événement insère
//    Click="btnOk_Click" (nom tiré du x:Name de l'élément).
//    Les propriétés attachées du parent (Grid.Row dans une Grid), de ToolTipService et
//    d'AutomationProperties, ou du propriétaire tapé (« Canvas. ») sont proposées aussi.
//  - Dans la valeur d'une propriété énumérée ou booléenne : ses valeurs.
//  - Après « < » : les balises instanciables et les éléments propriétés du parent
//    (Grid.RowDefinitions) ; après « Balise. » : ses éléments propriétés ; après « </ » :
//    la balise à fermer.
//  - Dans la valeur d'un événement (après Click=", ou Ctrl+Espace) : un nom nouveau
//    et les gestionnaires déjà déclarés dans le code-behind (.pas de même nom).
// Le contexte et les listes viennent de WinUI.Xaml.CodeGen (testé hors de l'IDE).

interface

procedure Register;

implementation

uses
  System.SysUtils, System.Classes, System.IOUtils, System.Generics.Collections, System.Generics.Defaults,
  ToolsAPI, WinUI.Xaml.CodeGen, WinUI.Xaml.IDE.Buffer, WinUI.Xaml.Lang;

type
  TXamlSymbol = record
    Text: string;        // affiché et filtré
    TypeText: string;    // colonne de droite (type de E, « nouveau »…)
    ClassText: string;   // colonne de gauche
    Flags: TOTAViewerSymbolFlags;
    Insert: string;      // texte inséré à la place du mot en cours
    CaretBack: Integer;  // recul du curseur après l'insertion (entre les guillemets)
  end;

  TXamlSymbolList = class(TInterfacedObject, IOTACodeInsightSymbolList)
  private
    FItems: TList<TXamlSymbol>;
    FFiltered: TList<Integer>;
    FSortOrder: TOTASortOrder;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(const ASymbol: TXamlSymbol);
    function Find(const AText: string; out ASymbol: TXamlSymbol): Boolean;
    // IOTACodeInsightSymbolList
    procedure Clear;
    function GetCount: Integer;
    function GetSymbolIsReadWrite(I: Integer): Boolean;
    function GetSymbolIsAbstract(I: Integer): Boolean;
    function GetViewerSymbolFlags(I: Integer): TOTAViewerSymbolFlags;
    function GetViewerVisibilityFlags(I: Integer): TOTAViewerVisibilityFlags;
    function GetProcDispatchFlags(I: Integer): TOTAProcDispatchFlags;
    procedure SetSortOrder(const Value: TOTASortOrder);
    function GetSortOrder: TOTASortOrder;
    function FindIdent(const AnIdent: string): Integer;
    function FindSymIndex(const Ident: string; var Index: Integer): Boolean;
    procedure SetFilter(const FilterText: string);
    function GetSymbolText(Index: Integer): string;
    function GetSymbolTypeText(Index: Integer): string;
    function GetSymbolClassText(I: Integer): string;
  end;

  TXamlCodeInsight = class(TInterfacedObject, IOTACodeInsightManager100, IOTACodeInsightManager)
  private
    FEnabled: Boolean;
    FList: TXamlSymbolList;
    FListIntf: IOTACodeInsightSymbolList;
    function CurrentView: IOTAEditView;
    function Context(const AView: IOTAEditView; const AExtra: string; out ABefore, AAfter: string): TXamlCompletion;
  public
    constructor Create;
    // IOTACodeInsightManager100
    function GetName: string;
    function GetIDString: string;
    function GetEnabled: Boolean;
    procedure SetEnabled(Value: Boolean);
    function EditorTokenValidChars(PreValidating: Boolean): TSysCharSet;
    procedure AllowCodeInsight(var Allow: Boolean; const Key: Char);
    function PreValidateCodeInsight(const Str: string): Boolean;
    function IsViewerBrowsable(Index: Integer): Boolean;
    function GetMultiSelect: Boolean;
    procedure GetSymbolList(out SymbolList: IOTACodeInsightSymbolList);
    procedure OnEditorKey(Key: Char; var CloseViewer: Boolean; var Accept: Boolean);
    function HandlesFile(const AFileName: string): Boolean;
    function GetLongestItem: string;
    procedure GetParameterList(out ParameterList: IOTACodeInsightParameterList);
    procedure GetCodeInsightType(AChar: Char; AElement: Integer; out CodeInsightType: TOTACodeInsightType;
      out InvokeType: TOTAInvokeType);
    function InvokeCodeCompletion(HowInvoked: TOTAInvokeType; var Str: string): Boolean;
    function InvokeParameterCodeInsight(HowInvoked: TOTAInvokeType; var SelectedIndex: Integer): Boolean;
    procedure ParameterCodeInsightAnchorPos(var EdPos: TOTAEditPos);
    function ParameterCodeInsightParamIndex(EdPos: TOTAEditPos): Integer;
    function GetHintText(HintLine, HintCol: Integer): string;
    function GotoDefinition(out AFileName: string; out ALineNum: Integer; Index: Integer = -1): Boolean;
    procedure Done(Accepted: Boolean; out DisplayParams: Boolean);
    // IOTACodeInsightManager
    function GetOptionSetName: string;
  end;

var
  GInsightIndex: Integer = -1;

const
  // « . » et « : » font partie des noms : Grid.Row, x:Name, controls:MonBouton
  IdentChars = ['A'..'Z', 'a'..'z', '0'..'9', '_', '.', ':'];

function Symbol(const AText, ATypeText, AClassText: string; AFlags: TOTAViewerSymbolFlags;
  const AInsert: string): TXamlSymbol;
begin
  Result.Text := AText;
  Result.TypeText := ATypeText;
  Result.ClassText := AClassText;
  Result.Flags := AFlags;
  Result.Insert := AInsert;
  Result.CaretBack := 0;
end;

{ TXamlSymbolList }

constructor TXamlSymbolList.Create;
begin
  inherited Create;
  FItems := TList<TXamlSymbol>.Create;
  FFiltered := TList<Integer>.Create;
end;

destructor TXamlSymbolList.Destroy;
begin
  FFiltered.Free;
  FItems.Free;
  inherited;
end;

procedure TXamlSymbolList.Add(const ASymbol: TXamlSymbol);
begin
  FItems.Add(ASymbol);
  FFiltered.Add(FItems.Count - 1);
end;

function TXamlSymbolList.Find(const AText: string; out ASymbol: TXamlSymbol): Boolean;
begin
  for var S in FItems do
    if SameText(S.Text, AText) then
    begin
      ASymbol := S;
      Exit(True);
    end;
  Result := False;
end;

procedure TXamlSymbolList.Clear;
begin
  FItems.Clear;
  FFiltered.Clear;
end;

function TXamlSymbolList.GetCount: Integer;
begin
  Result := FFiltered.Count;
end;

function TXamlSymbolList.GetSymbolIsReadWrite(I: Integer): Boolean;
begin
  Result := False;
end;

function TXamlSymbolList.GetSymbolIsAbstract(I: Integer): Boolean;
begin
  Result := False;
end;

function TXamlSymbolList.GetViewerSymbolFlags(I: Integer): TOTAViewerSymbolFlags;
begin
  Result := FItems[FFiltered[I]].Flags;
end;

function TXamlSymbolList.GetViewerVisibilityFlags(I: Integer): TOTAViewerVisibilityFlags;
begin
  Result := vvfPublic;
end;

function TXamlSymbolList.GetProcDispatchFlags(I: Integer): TOTAProcDispatchFlags;
begin
  Result := pdfNone;
end;

procedure TXamlSymbolList.SetSortOrder(const Value: TOTASortOrder);
begin
  FSortOrder := Value;
end;

function TXamlSymbolList.GetSortOrder: TOTASortOrder;
begin
  Result := FSortOrder;
end;

function TXamlSymbolList.FindIdent(const AnIdent: string): Integer;
begin
  for var I := 0 to FFiltered.Count - 1 do
    if FItems[FFiltered[I]].Text.StartsWith(AnIdent, True) then
      Exit(I);
  Result := -1;
end;

function TXamlSymbolList.FindSymIndex(const Ident: string; var Index: Integer): Boolean;
begin
  for var I := 0 to FFiltered.Count - 1 do
    if SameText(FItems[FFiltered[I]].Text, Ident) then
    begin
      Index := I;
      Exit(True);
    end;
  Result := False;
end;

procedure TXamlSymbolList.SetFilter(const FilterText: string);
begin
  FFiltered.Clear;
  for var I := 0 to FItems.Count - 1 do
    if (FilterText = '') or FItems[I].Text.StartsWith(FilterText, True) then
      FFiltered.Add(I);
end;

function TXamlSymbolList.GetSymbolText(Index: Integer): string;
begin
  Result := FItems[FFiltered[Index]].Text;
end;

function TXamlSymbolList.GetSymbolTypeText(Index: Integer): string;
begin
  Result := FItems[FFiltered[Index]].TypeText;
end;

function TXamlSymbolList.GetSymbolClassText(I: Integer): string;
begin
  Result := FItems[FFiltered[I]].ClassText;
end;

{ TXamlCodeInsight }

constructor TXamlCodeInsight.Create;
begin
  inherited Create;
  FEnabled := True;
  FList := TXamlSymbolList.Create;
  FListIntf := FList;
end;

function TXamlCodeInsight.CurrentView: IOTAEditView;
begin
  Result := nil;
  var Services: IOTACodeInsightServices;
  if Supports(BorlandIDEServices, IOTACodeInsightServices, Services) then
    Services.GetEditView(Result);
  if Result = nil then
    Result := (BorlandIDEServices as IOTAEditorServices).TopView;
end;

// Contexte au curseur : ABefore, AAfter : texte avant et après le curseur ; AExtra est
// ajouté à ABefore (touche qui déclenche la complétion, pas encore insérée)
function TXamlCodeInsight.Context(const AView: IOTAEditView; const AExtra: string;
  out ABefore, AAfter: string): TXamlCompletion;
var
  EdPos: TOTAEditPos;
  CharPos: TOTACharPos;
begin
  Result := Default(TXamlCompletion);
  ABefore := '';
  AAfter := '';
  if (AView = nil) or (AView.Buffer = nil) then
    Exit;
  // octets UTF-8 : CharPosToPos donne un décalage en octets
  var Reader := AView.Buffer.CreateReader;
  var Bytes := XamlReaderBytes(Reader);
  Reader := nil;   // lecteur libéré avant les conversions de position
  EdPos := AView.CursorPos;
  AView.ConvertPos(True, EdPos, CharPos);
  var Offset := AView.CharPosToPos(CharPos);
  if (Offset < 0) or (Offset > Length(Bytes)) then
    Exit;
  ABefore := TEncoding.UTF8.GetString(Bytes, 0, Offset);
  AAfter := TEncoding.UTF8.GetString(Bytes, Offset, Length(Bytes) - Offset);
  if (AExtra <> '') and not ABefore.EndsWith(AExtra) then
    ABefore := ABefore + AExtra;
  Result := XamlCompletionAt(ABefore, AAfter);
end;

function TXamlCodeInsight.GetName: string;
begin
  Result := 'XAML (WinUI for Delphi)';
end;

function TXamlCodeInsight.GetIDString: string;
begin
  Result := 'WinUIForDelphi.XamlCodeInsight';
end;

function TXamlCodeInsight.GetEnabled: Boolean;
begin
  Result := FEnabled;
end;

procedure TXamlCodeInsight.SetEnabled(Value: Boolean);
begin
  FEnabled := Value;
end;

function TXamlCodeInsight.EditorTokenValidChars(PreValidating: Boolean): TSysCharSet;
begin
  Result := IdentChars;
end;

procedure TXamlCodeInsight.AllowCodeInsight(var Allow: Boolean; const Key: Char);
begin
  Allow := True;
end;

function TXamlCodeInsight.PreValidateCodeInsight(const Str: string): Boolean;
begin
  Result := True;
end;

function TXamlCodeInsight.IsViewerBrowsable(Index: Integer): Boolean;
begin
  Result := False;
end;

function TXamlCodeInsight.GetMultiSelect: Boolean;
begin
  Result := False;
end;

procedure TXamlCodeInsight.GetSymbolList(out SymbolList: IOTACodeInsightSymbolList);
begin
  SymbolList := FListIntf;
end;

procedure TXamlCodeInsight.OnEditorKey(Key: Char; var CloseViewer: Boolean; var Accept: Boolean);
begin
  if CharInSet(Key, IdentChars) then
  begin
    CloseViewer := False;
    Accept := False;
  end
  else
  begin
    CloseViewer := True;
    Accept := CharInSet(Key, [#13, #9]);
  end;
end;

function TXamlCodeInsight.HandlesFile(const AFileName: string): Boolean;
begin
  Result := SameText(ExtractFileExt(AFileName), '.xaml');
end;

function TXamlCodeInsight.GetLongestItem: string;
begin
  Result := XT(sTxtHandler);
end;

procedure TXamlCodeInsight.GetParameterList(out ParameterList: IOTACodeInsightParameterList);
begin
  ParameterList := nil;
end;

procedure TXamlCodeInsight.GetCodeInsightType(AChar: Char; AElement: Integer;
  out CodeInsightType: TOTACodeInsightType; out InvokeType: TOTAInvokeType);
var
  Before, After: string;
begin
  CodeInsightType := citNone;
  InvokeType := itManual;
  try
    case AChar of
      #0:
        CodeInsightType := citCodeInsight;    // Ctrl+Espace
      ' ', '"', '{':
        // automatique : blanc dans une balise, guillemet ouvrant d'un événement ou
        // d'une propriété qui a des propositions (énumération, booléen, Style),
        // « { » d'une extension de balisage, blanc après {StaticResource / {ThemeResource
        begin
          var View := CurrentView;
          var C := Context(View, AChar, Before, After);
          var Auto := (C.Kind = xckAttribute) and (AChar = ' ') or (C.Kind = xckHandler) and (AChar = '"');
          if not Auto and (C.Kind = xckValue) then
            case AChar of
              '{':
                Auto := C.Markup = '{';
              ' ':
                Auto := (C.Markup = 'StaticResource') or (C.Markup = 'ThemeResource');
              '"':
                begin
                  var Prefix: string;
                  Auto := (C.Markup = '') and (View <> nil) and (View.Buffer <> nil) and
                    (Length(XamlCompletionItems(Before, After, '', View.Buffer.FileName, Prefix)) > 0);
                end;
            end;
          if Auto then
          begin
            CodeInsightType := citCodeInsight;
            InvokeType := itTimer;
          end;
        end;
      '<', '/', '.':
        // automatique : nom de balise (« < »), balise à fermer (« </ »), élément
        // propriété ou propriété attachée (« Grid. »)
        begin
          var C := Context(CurrentView, AChar, Before, After);
          if (AChar = '<') and (C.Kind = xckTag) or (AChar = '/') and (C.Kind = xckCloseTag) or
            (AChar = '.') and (C.Kind in [xckTag, xckAttribute]) then
          begin
            CodeInsightType := citCodeInsight;
            InvokeType := itTimer;
          end;
        end;
    end;
  except
    CodeInsightType := citNone;   // ne jamais gêner la frappe
  end;
end;

// Proposition de la complétion commune (XamlCompletionItems : mêmes listes que l'éditeur
// XAML Monaco et l'aperçu) -> symbole du Code Insight : colonne de gauche (ClassText) et
// icône (Flags) selon la sorte de proposition et le contexte AContext
function SymbolOf(const AItem: TXamlCompletionItem; AContext: TXamlCompletionKind): TXamlSymbol;
begin
  Result.Text := AItem.Text;
  Result.TypeText := AItem.Detail;
  Result.Insert := AItem.Insert;
  Result.CaretBack := AItem.CaretBack;
  case AItem.Kind of
    xikTag:
      begin
        Result.ClassText := XT(sTxtTag);
        Result.Flags := vsfType;
      end;
    xikProperty:
      begin
        Result.Flags := vsfProperty;
        if AContext = xckTag then
          Result.ClassText := XT(sTxtPropertyElement)   // après « < » : Grid.RowDefinitions
        else if AItem.Text.StartsWith('d:') then
          Result.ClassText := XT(sTxtDesign)            // valeur de conception (aperçu)
        else
          Result.ClassText := XT(sTxtProperty);
      end;
    xikEvent:
      begin
        Result.ClassText := XT(sTxtEvent);
        Result.Flags := vsfEvent;
      end;
    xikAttached:
      begin
        Result.ClassText := XT(sTxtAttachedKind);
        Result.Flags := vsfProperty;
        // le type seul : la colonne de gauche dit déjà « attachée »
        var Suffix := '  ' + XT(sTxtAttached);
        if Result.TypeText.EndsWith(Suffix) then
          SetLength(Result.TypeText, Length(Result.TypeText) - Length(Suffix));
      end;
    xikValue:
      begin
        Result.ClassText := XT(sTxtValue);
        Result.Flags := vsfConstant;
      end;
    xikDirective:
      begin
        // x:Name, ou d:DataContext (conception)
        if AItem.Text.StartsWith('d:') then
          Result.ClassText := XT(sTxtDesign)
        else
          Result.ClassText := XT(sTxtDirective);
        Result.Flags := vsfReservedWord;
      end;
    xikHandler:
      begin
        Result.ClassText := XT(sTxtHandler);
        Result.Flags := vsfProcedure;
      end;
    xikMarkup:
      begin
        Result.ClassText := XT(sTxtMarkup);
        Result.Flags := vsfReservedWord;
      end;
    xikResource:
      begin
        Result.ClassText := XT(sTxtResource);
        Result.Flags := vsfConstant;
      end;
  end;
end;

function TXamlCodeInsight.InvokeCodeCompletion(HowInvoked: TOTAInvokeType; var Str: string): Boolean;
var
  Before, After, Prefix: string;
begin
  Result := False;
  FList.Clear;
  try
    var View := CurrentView;
    var C := Context(View, '', Before, After);
    if C.Kind = xckNone then
      Exit;
    // listes de WinUI.Xaml.CodeGen ; code-behind vide : les noms de gestionnaires
    // nouveaux ne tiennent compte que du XAML, et ceux du .pas sont ajoutés plus bas
    // (avec le nom du fichier en colonne de droite)
    var Items := XamlCompletionItems(Before, After, '', View.Buffer.FileName, Prefix);
    // balises (après « < ») et attributs (hors « d: ») : x:Name en tête, puis le reste
    // mêlé par ordre alphabétique
    var Sorted := ((C.Kind = xckTag) and not C.Prefix.Contains('.')) or
      ((C.Kind = xckAttribute) and not C.Prefix.StartsWith('d:'));
    var Rest := TList<TXamlSymbol>.Create;
    try
      for var Item in Items do
        if Sorted and (Item.Kind <> xikDirective) then
          Rest.Add(SymbolOf(Item, C.Kind))
        else
          FList.Add(SymbolOf(Item, C.Kind));
      if Sorted then
        Rest.Sort(TComparer<TXamlSymbol>.Construct(
          function(const A, B: TXamlSymbol): Integer
          begin
            Result := CompareText(A.Text, B.Text);
          end));
      for var S in Rest do
        FList.Add(S);
    finally
      Rest.Free;
    end;
    if C.Kind = xckHandler then
    begin
      // gestionnaires déjà déclarés dans le code-behind (.pas de même nom)
      var Pas := ChangeFileExt(View.Buffer.FileName, '.pas');
      if TFile.Exists(Pas) or ((BorlandIDEServices as IOTAModuleServices).FindModule(Pas) <> nil) then
        for var H in XamlCodeHandlers(XamlBufferText(Pas)) do
          if (Length(Items) = 0) or not SameText(H, Items[0].Text) then
            FList.Add(Symbol(H, ExtractFileName(Pas), XT(sTxtHandler), vsfProcedure, H));
    end;
    Str := C.Prefix;
    FList.SetFilter(Str);
    Result := FList.GetCount > 0;
  except
    Result := False;
  end;
end;

function TXamlCodeInsight.InvokeParameterCodeInsight(HowInvoked: TOTAInvokeType; var SelectedIndex: Integer): Boolean;
begin
  Result := False;
end;

procedure TXamlCodeInsight.ParameterCodeInsightAnchorPos(var EdPos: TOTAEditPos);
begin
end;

function TXamlCodeInsight.ParameterCodeInsightParamIndex(EdPos: TOTAEditPos): Integer;
begin
  Result := 0;
end;

function TXamlCodeInsight.GetHintText(HintLine, HintCol: Integer): string;
begin
  Result := '';
end;

function TXamlCodeInsight.GotoDefinition(out AFileName: string; out ALineNum: Integer; Index: Integer): Boolean;
begin
  AFileName := '';
  ALineNum := 0;
  Result := False;
end;

procedure TXamlCodeInsight.Done(Accepted: Boolean; out DisplayParams: Boolean);
var
  Services: IOTACodeInsightServices;
  Viewer: IOTACodeInsightViewer;
  S: TXamlSymbol;
begin
  DisplayParams := False;
  if not Accepted or not Supports(BorlandIDEServices, IOTACodeInsightServices, Services) then
    Exit;
  Services.GetViewer(Viewer);
  if (Viewer = nil) or not FList.Find(Viewer.SelectedString, S) then
    Exit;
  Services.InsertText(S.Insert, True);
  // propriété : curseur entre les guillemets, prêt pour la valeur
  if S.CaretBack > 0 then
  begin
    var View := CurrentView;
    if (View <> nil) and (View.Position <> nil) then
    begin
      View.Position.MoveRelative(0, -S.CaretBack);
      View.Paint;
    end;
  end;
end;

function TXamlCodeInsight.GetOptionSetName: string;
begin
  Result := '';
end;

procedure Register;
var
  Services: IOTACodeInsightServices;
begin
  if Supports(BorlandIDEServices, IOTACodeInsightServices, Services) then
    GInsightIndex := Services.AddCodeInsightManager(TXamlCodeInsight.Create);
end;

procedure Unregister;
var
  Services: IOTACodeInsightServices;
begin
  if (GInsightIndex >= 0) and Supports(BorlandIDEServices, IOTACodeInsightServices, Services) then
    Services.RemoveCodeInsightManager(GInsightIndex);
  GInsightIndex := -1;
end;

initialization

finalization
  Unregister;

end.
