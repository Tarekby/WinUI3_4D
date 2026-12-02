{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.Xaml.Lint;

// Vérifications d'un .xaml et de son code-behind, sans WinRT : ce que l'application ne
// découvrirait qu'au démarrage (gestionnaire introuvable, mauvaise signature…) ou jamais
// (bouton sans nom pour un lecteur d'écran, binding vers une propriété absente).
// Utilisé par XamlDiagnostics : par l'IDE avant chaque compilation (vue Messages ; une
// erreur arrête la compilation) et par l'outil XamlLint.
//
// Erreurs (l'application s'arrêterait au chargement de la fenêtre) :
//   WUI101  x:Name en double (WinUI.Xaml.CodeGen)
//   WUI102  gestionnaire absent du code-behind
//   WUI103  gestionnaire privé ou protégé (introuvable par RTTI)
//   WUI104  paramètres du gestionnaire : trois ou plus, ou d'un type qui n'est ni une
//           interface ni une enveloppe TX… (TObject, string…)
//   WUI105  Sender d'un type que l'élément n'est pas (Sender: TXButton sur une CheckBox)
//   WUI106  événement inconnu pour cet élément
// Avertissements :
//   WUI201  champ du code-behind sans élément x:Name (WinUI.Xaml.CodeGen)
//   WUI202  gestionnaire dans un modèle (DataTemplate…) : ignoré
//   WUI203  bouton sans texte ni nom accessible (AutomationProperties.Name, ToolTip, x:Uid)
//   WUI204  ressource {StaticResource}/{ThemeResource} inconnue
//   WUI205  convertisseur inconnu (Converter={StaticResource …})
//   WUI206  binding vers une propriété absente du modèle de vue déclaré par
//           d:DataContext="{d:DesignInstance Type=TClasse}"
//   WUI207  classe de d:DesignInstance introuvable dans les sources

interface

uses
  System.SysUtils, WinUI.Xaml.CodeGen;

/// Diagnostics de WinUI.Xaml.Lint pour AXaml et son code-behind APas ('' : sans code).
/// AXamlFile : chemin du .xaml (ressources des dictionnaires du même dossier) ; ASources :
/// textes des autres fichiers du projet (.pas : modèles de vue et leurs ancêtres ;
/// .xaml : ressources x:Key)
function XamlLint(const AXaml, APas, AXamlFile: string;
  const ASources: TArray<string>): TArray<TXamlDiagnostic>;

/// Autres sources du dossier de AXamlFile pour XamlLint : ses .pas (modèles de vue) et
/// ses .xaml (ressources), hors AXamlFile et son code-behind. Lues sur le disque, gardées
/// en mémoire tant que le fichier ne change pas
function XamlLintSources(const AXamlFile: string): TArray<string>;

/// Ligne au format des compilateurs : fichier(ligne,colonne): error WUI102: message
function XamlLintText(const AFile: string; const ADiag: TXamlDiagnostic): string;

implementation

uses
  System.Classes, System.StrUtils, System.Math, System.IOUtils, System.RegularExpressions, System.Generics.Collections,
  WinUI.Xaml.Lang, WinUI.Xaml.Loader;

const
  sHandlerMissing: TXamlText = (
    EN: 'Handler %s not found in %s (the window would stop when loading)';
    FR: 'Gestionnaire %s introuvable dans %s (la fenêtre s''arrêterait au chargement)';
    DE: 'Ereignisbehandlung %s in %s nicht gefunden (das Fenster würde beim Laden anhalten)';
    JA: 'ハンドラー %s が %s に見つかりません (ウィンドウの読み込み時に停止します)');
  sHandlerHidden: TXamlText = (
    EN: '%s.%s is %s: declare it public or published';
    FR: '%s.%s est %s : déclarez-le public ou published';
    DE: '%s.%s ist %s: als public oder published deklarieren';
    JA: '%s.%s は %s です。public または published で宣言してください');
  sTooManyParams: TXamlText = (
    EN: '%s.%s: at most two parameters (Sender, E)';
    FR: '%s.%s : au plus deux paramètres (Sender, E)';
    DE: '%s.%s: höchstens zwei Parameter (Sender, E)';
    JA: '%s.%s: パラメーターは 2 つまでです (Sender, E)');
  sBadParamType: TXamlText = (
    EN: '%s.%s: parameter %s is %s; expected an interface (IInspectable, IButton, IRoutedEventArgs…) or a TX… wrapper (TXButton, TXRoutedEventArgs…)';
    FR: '%s.%s : le paramètre %s est %s ; attendu : une interface (IInspectable, IButton, IRoutedEventArgs…) ou une enveloppe TX… (TXButton, TXRoutedEventArgs…)';
    DE: '%s.%s: Parameter %s ist %s; erwartet: ein Interface (IInspectable, IButton, IRoutedEventArgs…) oder ein TX…-Wrapper (TXButton, TXRoutedEventArgs…)';
    JA: '%s.%s: パラメーター %s は %s です。インターフェイス (IInspectable、IButton、IRoutedEventArgs など) または TX… ラッパー (TXButton、TXRoutedEventArgs など) が必要です');
  sSenderType: TXamlText = (
    EN: '%s.%s: Sender is declared %s, but <%s> is not a %s. Shared handler: declare Sender: IInspectable';
    FR: '%s.%s : Sender est déclaré %s, mais <%s> n''est pas un %s. Gestionnaire partagé : déclarez Sender: IInspectable';
    DE: '%s.%s: Sender ist als %s deklariert, aber <%s> ist kein %s. Gemeinsame Ereignisbehandlung: Sender: IInspectable deklarieren';
    JA: '%s.%s: Sender は %s として宣言されていますが、<%s> は %s ではありません。共有ハンドラーでは Sender: IInspectable を宣言してください');
  sUnknownEvent: TXamlText = (
    EN: '<%s> has no event %s';
    FR: '<%s> n''a pas d''événement %s';
    DE: '<%s> hat kein Ereignis %s';
    JA: '<%s> にはイベント %s がありません');
  sTemplateHandler: TXamlText = (
    EN: 'Handler %s inside a template (%s) is not connected: use a command or handle the event on the list';
    FR: 'Le gestionnaire %s dans un modèle (%s) n''est pas relié : utilisez une commande ou l''événement de la liste';
    DE: 'Ereignisbehandlung %s in einer Vorlage (%s) wird nicht verbunden: einen Befehl oder das Ereignis der Liste verwenden';
    JA: 'テンプレート (%s) 内のハンドラー %s は接続されません。コマンドまたはリストのイベントを使用してください');
  sNoAccessibleName: TXamlText = (
    EN: '<%s> shows no text: a screen reader cannot name it (add AutomationProperties.Name or ToolTipService.ToolTip)';
    FR: '<%s> n''affiche aucun texte : un lecteur d''écran ne peut pas le nommer (ajoutez AutomationProperties.Name ou ToolTipService.ToolTip)';
    DE: '<%s> zeigt keinen Text: eine Sprachausgabe kann es nicht benennen (AutomationProperties.Name oder ToolTipService.ToolTip hinzufügen)';
    JA: '<%s> にテキストがありません。スクリーン リーダーが名前を読み上げられません (AutomationProperties.Name または ToolTipService.ToolTip を追加してください)');
  sUnknownResource: TXamlText = (
    EN: 'Resource "%s" not found (this file, the dictionaries of its folder, WinUI themes)';
    FR: 'Ressource « %s » introuvable (ce fichier, les dictionnaires de son dossier, thèmes WinUI)';
    DE: 'Ressource „%s“ nicht gefunden (diese Datei, die Wörterbücher ihres Ordners, WinUI-Designs)';
    JA: 'リソース "%s" が見つかりません (このファイル、同じフォルダーのディクショナリ、WinUI テーマ)');
  sUnknownConverter: TXamlText = (
    EN: 'Converter "%s" not found: declare it in the resources (<local:%s x:Key="%s"/>)';
    FR: 'Convertisseur « %s » introuvable : déclarez-le dans les ressources (<local:%s x:Key="%s"/>)';
    DE: 'Konverter „%s“ nicht gefunden: in den Ressourcen deklarieren (<local:%s x:Key="%s"/>)';
    JA: 'コンバーター "%s" が見つかりません。リソースで宣言してください (<local:%s x:Key="%s"/>)');
  sUnknownBinding: TXamlText = (
    EN: 'Binding: %s has no property %s';
    FR: 'Binding : %s n''a pas de propriété %s';
    DE: 'Binding: %s hat keine Eigenschaft %s';
    JA: 'バインディング: %s にプロパティ %s がありません');
  sDesignClassMissing: TXamlText = (
    EN: 'd:DesignInstance: class %s not found in the project sources';
    FR: 'd:DesignInstance : classe %s introuvable dans les sources du projet';
    DE: 'd:DesignInstance: Klasse %s in den Projektquellen nicht gefunden';
    JA: 'd:DesignInstance: クラス %s がプロジェクトのソースに見つかりません');
  sSectionPrivate: TXamlText = (EN: 'private'; FR: 'privé'; DE: 'private'; JA: 'private');
  sSectionProtected: TXamlText = (EN: 'protected'; FR: 'protégé'; DE: 'protected'; JA: 'protected');

  /// Boutons dont le contenu est le seul nom accessible
  AccessibleButtons: array[0..8] of string = ('Button', 'ToggleButton', 'RepeatButton',
    'HyperlinkButton', 'AppBarButton', 'AppBarToggleButton', 'DropDownButton', 'SplitButton',
    'ToggleSplitButton');

type
  THandlerDecl = record
    Params: string;       // texte entre parenthèses ('' : aucun)
    Hidden: string;       // section private / protected ('' : visible par RTTI)
  end;

  TParam = record
    Name, TypeName: string;
  end;

type
  TCachedSource = record
    Stamp: TDateTime;
    Text: string;
  end;

var
  GSourceCache: TDictionary<string, TCachedSource>;
  GSenderTags: TDictionary<string, string>;   // IButton / TXButton -> Button
  GEventNames: TDictionary<string, Boolean>;  // tous les événements connus

function XamlLintSources(const AXamlFile: string): TArray<string>;
begin
  Result := nil;
  var Dir := ExtractFilePath(AXamlFile);
  if (Dir = '') or not TDirectory.Exists(Dir) then
    Exit;
  if GSourceCache = nil then
    GSourceCache := TDictionary<string, TCachedSource>.Create;
  var Pas := ChangeFileExt(AXamlFile, '.pas');
  for var F in TDirectory.GetFiles(Dir, '*.pas') + TDirectory.GetFiles(Dir, '*.xaml') do
  begin
    if SameText(F, AXamlFile) or SameText(F, Pas) then
      Continue;
    try
      var Stamp := TFile.GetLastWriteTime(F);
      var C: TCachedSource;
      var Key := LowerCase(F);
      if not GSourceCache.TryGetValue(Key, C) or (C.Stamp <> Stamp) then
      begin
        C.Stamp := Stamp;
        C.Text := XamlReadTextFile(F);
        GSourceCache.AddOrSetValue(Key, C);
      end;
      Result := Result + [C.Text];
    except
      // fichier illisible (verrouillé…) : ignoré
    end;
  end;
end;

function XamlLintText(const AFile: string; const ADiag: TXamlDiagnostic): string;
begin
  Result := Format('%s(%d,%d): %s %s: %s', [AFile, ADiag.Line, ADiag.Col,
    IfThen(ADiag.IsError, 'error', 'warning'), ADiag.Code, ADiag.Message]);
end;

// Interfaces et enveloppes TX… des balises connues (et de leurs bases) -> balise
procedure LoadSenderTags;
begin
  if GSenderTags <> nil then
    Exit;
  GSenderTags := TDictionary<string, string>.Create;
  for var Tag in XamlElementTags do
    for var C in XamlTypeChain(Tag) do
      if not GSenderTags.ContainsKey('TX' + C) then
      begin
        var U: string;
        var Intf := XamlTypeIntf(C, U);
        if (Intf <> '') and not SameText(Intf, 'IInspectable') then
          GSenderTags.AddOrSetValue(Intf.Substring(Intf.LastIndexOf('.') + 1), C);
        GSenderTags.AddOrSetValue('TX' + C, C);
      end;
end;

function IsEventName(const AName: string): Boolean;
begin
  if GEventNames = nil then
  begin
    GEventNames := TDictionary<string, Boolean>.Create;
    for var E in XamlEventsOf('') do   // balise inconnue : tous les événements
      GEventNames.AddOrSetValue(E.Name, True);
  end;
  Result := GEventNames.ContainsKey(AName);
end;

function HasEvent(const ATag, AEvent: string): Boolean;
begin
  for var E in XamlEventsOf(ATag) do
    if E.Name = AEvent then
      Exit(True);
  Result := False;
end;

function IsIdent(const S: string): Boolean;
begin
  Result := TRegEx.IsMatch(S, '^[A-Za-z_]\w*$');
end;

// Type d'un paramètre de gestionnaire accepté par XamlAddHandler : interface
// (IInspectable, IButton, Primitives_ISelector…) ou enveloppe TX… (pas les classes TXaml…)
function IsHandlerParamType(const AType: string): Boolean;
begin
  Result := TRegEx.IsMatch(AType, '^(\w+_)?I[A-Z0-9]\w*$') or
    (AType.StartsWith('TX') and not AType.StartsWith('TXaml'));
end;

function ParseParams(const AText: string): TArray<TParam>;
begin
  Result := nil;
  for var Group in AText.Split([';']) do
  begin
    var G := Group.Trim;
    if G = '' then
      Continue;
    G := TRegEx.Replace(G, '^(const|var|out|constref)\s+', '', [roIgnoreCase]);
    var Colon := G.IndexOf(':');
    var TypeName := '';
    var Names := G;
    if Colon >= 0 then
    begin
      Names := G.Substring(0, Colon);
      TypeName := G.Substring(Colon + 1);
      var Eq := TypeName.IndexOf('=');
      if Eq >= 0 then
        TypeName := TypeName.Substring(0, Eq);
      TypeName := TypeName.Trim;
      TypeName := TypeName.Substring(TypeName.LastIndexOf('.') + 1);   // unité qualifiée
    end;
    for var N in Names.Split([',']) do
    begin
      var P: TParam;
      P.Name := N.Trim;
      P.TypeName := TypeName;
      Result := Result + [P];
    end;
  end;
end;

// Méthodes déclarées dans le corps de la classe du code-behind, avec leur section
function CodeHandlers(const APas, AXaml: string; out AClass: string): TDictionary<string, THandlerDecl>;
begin
  Result := TDictionary<string, THandlerDecl>.Create;
  var BodyStart, BodyEnd: Integer;
  if not XamlCodeClass(APas, AXaml, AClass, BodyStart, BodyEnd) then
  begin
    FreeAndNil(Result);
    Exit;
  end;
  var Body := Copy(APas, BodyStart, BodyEnd - BodyStart);
  var Sections := TRegEx.Matches(Body,
    '^[ \t]*(strict[ \t]+private|strict[ \t]+protected|private|protected|public|published)\b',
    [roMultiLine, roIgnoreCase]);
  for var M in TRegEx.Matches(Body,
    '^[ \t]*(?:class[ \t]+)?(?:procedure|function)[ \t]+(\w+)[ \t]*(\(([^)]*)\))?',
    [roMultiLine, roIgnoreCase]) do
  begin
    var D: THandlerDecl;
    D.Params := '';
    if (M.Groups.Count > 3) and M.Groups[3].Success then
      D.Params := M.Groups[3].Value;
    D.Hidden := '';
    for var S in Sections do
      if S.Index < M.Index then
      begin
        var K := LowerCase(S.Groups[1].Value);
        if K.Contains('private') then
          D.Hidden := XT(sSectionPrivate)
        else if K.Contains('protected') then
          D.Hidden := XT(sSectionProtected)
        else
          D.Hidden := '';
      end;
    Result.AddOrSetValue(LowerCase(M.Groups[1].Value), D);
  end;
end;

// Propriétés d'une classe Delphi (et de ses ancêtres) trouvée dans les sources ;
// AComplete = False si un ancêtre est introuvable (rien ne peut alors être affirmé)
function ClassProperties(const AClass: string; const ASources: TArray<string>;
  out AFound, AComplete: Boolean): TStringList;
begin
  Result := TStringList.Create;
  Result.CaseSensitive := False;
  Result.Sorted := True;
  Result.Duplicates := dupIgnore;
  AFound := False;
  AComplete := True;
  var Name := AClass;
  for var Depth := 1 to 16 do
  begin
    if SameText(Name, 'TObject') or SameText(Name, 'TInterfacedObject') or
      SameText(Name, 'TInspectableObject') or SameText(Name, 'TPersistent') then
      Exit;
    if SameText(Name, 'TXamlViewModel') then
    begin
      Result.Add('HasErrors');
      Result.Add('ErrorSummary');
      Exit;
    end;
    var Parent := '';
    var Found := False;
    for var Src in ASources do
    begin
      var M := TRegEx.Match(Src, '\b' + TRegEx.Escape(Name) +
        '\s*=\s*class\b(?!\s*;)\s*(\(\s*([\w.]+))?', [roIgnoreCase]);
      if not M.Success then
        Continue;
      Found := True;
      if (M.Groups.Count > 2) and M.Groups[2].Success then
        Parent := M.Groups[2].Value.Substring(M.Groups[2].Value.LastIndexOf('.') + 1)
      else
        Parent := 'TObject';
      var Stop := Length(Src);
      var E := TRegEx.Create('^[ \t]*end[ \t]*;', [roMultiLine, roIgnoreCase]).Match(Src, M.Index + M.Length);
      if E.Success then
        Stop := E.Index;
      var Body := Copy(Src, M.Index, Stop - M.Index);
      for var P in TRegEx.Matches(Body, '\bproperty\s+(\w+)', [roIgnoreCase]) do
        Result.Add(P.Groups[1].Value);
      Break;
    end;
    if not Found then
    begin
      // la classe demandée elle-même : introuvable ; un ancêtre : liste incomplète
      if Depth > 1 then
        AComplete := False;
      Exit;
    end;
    AFound := True;
    Name := Parent;
  end;
end;

function XamlLint(const AXaml, APas, AXamlFile: string;
  const ASources: TArray<string>): TArray<TXamlDiagnostic>;
var
  Tags: TArray<TXamlTag>;
  LineStarts: TList<Integer>;
  Diags: TList<TXamlDiagnostic>;

  procedure Add(APos, ALen: Integer; AError: Boolean; const ACode, AMessage: string);
  var
    D: TXamlDiagnostic;
  begin
    // ligne : dernier début de ligne <= APos
    var Lo := 0;
    var Hi := LineStarts.Count - 1;
    while Lo < Hi do
    begin
      var Mid := (Lo + Hi + 1) div 2;
      if LineStarts[Mid] <= APos then
        Lo := Mid
      else
        Hi := Mid - 1;
    end;
    D.Line := Lo + 1;
    D.Col := APos - LineStarts[Lo] + 1;
    D.EndCol := D.Col + Max(ALen, 1);
    D.IsError := AError;
    D.Code := ACode;
    D.Message := AMessage;
    Diags.Add(D);
  end;

  function Attr(const ATag: TXamlTag; const AName: string): string;
  begin
    Result := '';
    for var A in ATag.Attrs do
      if A.Name = AName then
        Exit(A.Value);
  end;

  function HasAttr(const ATag: TXamlTag; const AName: string): Boolean;
  begin
    for var A in ATag.Attrs do
      if A.Name = AName then
        Exit(True);
    Result := False;
  end;

  // --- gestionnaires et événements
  procedure CheckEvents;
  begin
    var Cls := '';
    var Handlers: TDictionary<string, THandlerDecl> := nil;
    if APas <> '' then
      Handlers := CodeHandlers(APas, AXaml, Cls);
    try
      LoadSenderTags;
      var Root := True;
      for var T in Tags do
      begin
        if T.Closing then
          Continue;
        var IsRoot := Root;
        Root := False;
        if T.Name.Contains('.') then
          Continue;   // élément propriété (Grid.RowDefinitions…)
        var Tag := XamlLocalName(T.Name);
        var Known := not T.Name.Contains(':') and (Length(XamlTypeChain(Tag)) > 0);
        for var A in T.Attrs do
        begin
          if A.Name.Contains(':') or A.Name.Contains('.') or not IsEventName(A.Name) or
            not IsIdent(A.Value) then
            Continue;
          if T.InTemplate then
          begin
            Add(A.Pos, Length(A.Name), False, 'WUI202', Format(XT(sTemplateHandler), [A.Value, Tag]));
            Continue;
          end;
          if Known and not (IsRoot and (Tag = 'Window')) and not HasEvent(Tag, A.Name) then
          begin
            Add(A.Pos, Length(A.Name), True, 'WUI106', Format(XT(sUnknownEvent), [Tag, A.Name]));
            Continue;
          end;
          if Handlers = nil then
            Continue;   // pas de code-behind reconnaissable
          var D: THandlerDecl;
          if not Handlers.TryGetValue(LowerCase(A.Value), D) then
          begin
            Add(A.ValuePos, Length(A.Value), True, 'WUI102', Format(XT(sHandlerMissing), [A.Value, Cls]));
            Continue;
          end;
          if D.Hidden <> '' then
            Add(A.ValuePos, Length(A.Value), True, 'WUI103', Format(XT(sHandlerHidden), [Cls, A.Value, D.Hidden]));
          var Params := ParseParams(D.Params);
          if Length(Params) > 2 then
          begin
            Add(A.ValuePos, Length(A.Value), True, 'WUI104', Format(XT(sTooManyParams), [Cls, A.Value]));
            Continue;
          end;
          for var P in Params do
            if (P.TypeName <> '') and not IsHandlerParamType(P.TypeName) then
              Add(A.ValuePos, Length(A.Value), True, 'WUI104',
                Format(XT(sBadParamType), [Cls, A.Value, P.Name, P.TypeName]));
          // Sender typé : l'élément doit être de ce type (ou en dériver)
          if Known and not IsRoot and (Length(Params) > 0) and IsHandlerParamType(Params[0].TypeName) then
          begin
            var SenderTag: string;
            if GSenderTags.TryGetValue(Params[0].TypeName, SenderTag) and not XamlIsKindOf(Tag, SenderTag) then
              Add(A.ValuePos, Length(A.Value), True, 'WUI105',
                Format(XT(sSenderType), [Cls, A.Value, Params[0].TypeName, Tag, SenderTag]));
          end;
        end;
      end;
    finally
      Handlers.Free;
    end;
  end;

  // --- accessibilité : bouton sans texte ni nom
  procedure CheckAccessibility;
  begin
    for var I := 0 to High(Tags) do
    begin
      var T := Tags[I];
      if T.Closing or T.Name.Contains(':') or (IndexStr(T.Name, AccessibleButtons) < 0) then
        Continue;
      if HasAttr(T, 'AutomationProperties.Name') or HasAttr(T, 'AutomationProperties.LabeledBy') or
        HasAttr(T, 'ToolTipService.ToolTip') or HasAttr(T, 'x:Uid') or HasAttr(T, 'Command') or
        (Attr(T, 'Label').Trim <> '') or (Attr(T, 'Content').Trim <> '') then
        Continue;
      // contenu entre les balises : du texte, un TextBlock, ou ces propriétés en éléments
      if (T.Match > I) then
      begin
        var Inner := Copy(AXaml, T.Finish, Tags[T.Match].Start - T.Finish);
        if TRegEx.IsMatch(Inner, '<(\w+:)?(TextBlock|AutomationProperties\.Name|ToolTipService\.ToolTip|' +
          '\w+\.Label|\w+\.Content)\b') then
          Continue;
        var Text := TRegEx.Replace(Inner, '<!--.*?-->|<[^>]*>', '', [roSingleLine]);
        if Text.Trim <> '' then
          Continue;
      end;
      Add(T.Start + 1, Length(T.Name), False, 'WUI203', Format(XT(sNoAccessibleName), [T.Name]));
    end;
  end;

  // --- ressources et convertisseurs
  procedure CheckResources;
  begin
    var Keys := TStringList.Create;
    try
      Keys.Sorted := True;
      Keys.CaseSensitive := True;
      Keys.Duplicates := dupIgnore;
      for var K in XamlResourceKeys(AXaml, AXamlFile, True) do
        Keys.Add(K.Key);
      for var Src in ASources do
        for var M in TRegEx.Matches(Src, '\bx:Key\s*=\s*"([^"]+)"') do
          Keys.Add(M.Groups[1].Value);
      for var T in Tags do
        if not T.Closing then
          for var A in T.Attrs do
            for var M in TRegEx.Matches(A.Value, '(Converter\s*=\s*)?\{\s*(StaticResource|ThemeResource)\s+([^\s},]+)') do
            begin
              var Key := M.Groups[3].Value;
              if Keys.IndexOf(Key) >= 0 then
                Continue;
              var IsConverter := M.Groups[1].Success and (M.Groups[1].Length > 0);
              var Pos := A.ValuePos + M.Groups[3].Index - 1;
              if IsConverter then
                Add(Pos, Length(Key), False, 'WUI205', Format(XT(sUnknownConverter), [Key, Key, Key]))
              else
                Add(Pos, Length(Key), False, 'WUI204', Format(XT(sUnknownResource), [Key]));
            end;
    finally
      Keys.Free;
    end;
  end;

  // --- bindings vers le modèle de vue déclaré par d:DesignInstance
  procedure CheckBindings;
  begin
    var Sources := ASources;
    if APas <> '' then
      Sources := [APas] + Sources;
    for var I := 0 to High(Tags) do
    begin
      var T := Tags[I];
      if T.Closing then
        Continue;
      var DC := Attr(T, 'd:DataContext');
      var DM := TRegEx.Match(DC, '^\{\s*\w+:DesignInstance\s+(?:Type\s*=\s*)?(?:\w+:)?([A-Za-z_][\w.]*)');
      if not DM.Success then
        Continue;
      var Cls := DM.Groups[1].Value;
      Cls := Cls.Substring(Cls.LastIndexOf('.') + 1);
      var Found, Complete: Boolean;
      var Props := ClassProperties(Cls, Sources, Found, Complete);
      try
        if not Found then
        begin
          for var A in T.Attrs do
            if A.Name = 'd:DataContext' then
              Add(A.ValuePos, Length(A.Value), False, 'WUI207', Format(XT(sDesignClassMissing), [Cls]));
          Continue;
        end;
        if not Complete then
          Continue;   // ancêtre inconnu : ses propriétés le sont aussi
        var Last := I;
        if T.Match > I then
          Last := T.Match;
        for var J := I to Last do
        begin
          var E := Tags[J];
          if E.Closing or E.InTemplate then
            Continue;
          // autre contexte de données entre l'élément et E : hors de portée
          var Outside := False;
          var P := J;
          while (P >= 0) and (P <> I) do
          begin
            if HasAttr(Tags[P], 'DataContext') or HasAttr(Tags[P], 'd:DataContext') then
              Outside := True;
            P := Tags[P].Parent;
          end;
          if Outside then
            Continue;
          for var A in E.Attrs do
            for var M in TRegEx.Matches(A.Value, '\{\s*Binding\b([^{}]*)') do
            begin
              var Args := M.Groups[1].Value;
              if ContainsText(Args, 'ElementName') or ContainsText(Args, 'RelativeSource') or
                TRegEx.IsMatch(Args, '\bSource\s*=') then
                Continue;
              var PM := TRegEx.Match(Args, '^\s*(?:Path\s*=\s*)?([A-Za-z_]\w*)');
              if not PM.Success then
                PM := TRegEx.Match(Args, '\bPath\s*=\s*([A-Za-z_]\w*)');
              if not PM.Success then
                Continue;
              var Prop := PM.Groups[1].Value;
              if (Prop = 'Path') or TRegEx.IsMatch(Args, '^\s*' + Prop + '\s*=') then
                Continue;   // « Mode=… » seul : pas de chemin
              if Props.IndexOf(Prop) < 0 then
                Add(A.ValuePos + (M.Groups[1].Index - 1) + (PM.Groups[1].Index - 1), Length(Prop), False, 'WUI206',
                  Format(XT(sUnknownBinding), [Cls, Prop]));
            end;
        end;
      finally
        Props.Free;
      end;
    end;
  end;

begin
  Tags := XamlTokenize(AXaml);
  LineStarts := TList<Integer>.Create;
  Diags := TList<TXamlDiagnostic>.Create;
  try
    LineStarts.Add(1);
    for var K := 1 to Length(AXaml) do
      if AXaml[K] = #10 then
        LineStarts.Add(K + 1);
    CheckEvents;
    CheckAccessibility;
    CheckResources;
    CheckBindings;
    Result := Diags.ToArray;
  finally
    Diags.Free;
    LineStarts.Free;
  end;
end;

initialization

finalization
  GSourceCache.Free;
  GSenderTags.Free;
  GEventNames.Free;

end.
