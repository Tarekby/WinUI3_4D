{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   TWUIStyleBook : couleur d'accent et styles WinUI    }
{   de l'application                                    }
{                                                       }
{*******************************************************}

unit WinUI.Styles;

// Un TWUIStyleBook posé sur une fiche (ou un module de données) règle, pour toute
// l'application, ce que WinUI tire de ses ressources :
//   Styles         styles embarqués (XAML de TWUIStyleManager, gardés dans le .dfm) :
//                  enregistrés au chargement, comme les styles fournis
//   WinUIStyleName style de toute l'application (TWUIStyleManager.SetStyle) ; les
//                  fiches, pages, panneaux et zones TWUIHost en prennent un autre par
//                  leur propriété WinUIStyleName
//   AccentColor  couleur d'accent (SystemAccentColor et ses nuances) : boutons Accent,
//                ToggleSwitch, CheckBox, Slider, sélection des listes, liens…
//   Resources    XAML d'un ResourceDictionary : styles nommés (<Style x:Key>) que les
//                contrôles prennent par leur propriété StyleKey, styles implicites
//                (<Style TargetType> sans clé), couleurs par thème (ThemeDictionaries),
//                ressources légères de WinUI (ButtonBackground…)
// Tout reste natif : les ressources sont fusionnées dans Application.Resources après les
// ressources Fluent de WinUI, comme un App.xaml.

interface

uses
  System.SysUtils, System.Classes, Vcl.Graphics, WinUI.Interop;

type
  TWUIStyleBook = class;

  /// Un style embarqué : son XAML (celui de TWUIStyleManager.GenerateXaml, d'un fichier
  /// .xaml…). Son nom est celui du XAML (WUIStyleName)
  TWUIStyleItem = class(TCollectionItem)
  private
    FXaml: TStrings;
    procedure SetXaml(const Value: TStrings);
    procedure XamlChanged(Sender: TObject);
    function GetStyleName: string;
  protected
    function GetDisplayName: string; override;
  public
    constructor Create(Collection: TCollection); override;
    destructor Destroy; override;
    procedure Assign(Source: TPersistent); override;
    property StyleName: string read GetStyleName;
  published
    property Xaml: TStrings read FXaml write SetXaml;
  end;

  TWUIStyleItems = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUIStyleItem;
  protected
    procedure Update(Item: TCollectionItem); override;
  public
    function Add: TWUIStyleItem;
    /// Style de ce nom, nil s'il n'y en a pas
    function Find(const AName: string): TWUIStyleItem;
    property Items[Index: Integer]: TWUIStyleItem read GetItem; default;
  end;

  TWUIStyleBook = class(TComponent)
  private
    FStyles: TWUIStyleItems;
    FWinUIStyleName: string;
    FStyleSet: Boolean;   // ce livre a imposé le style de l'application
    FFollowVclStyle: Boolean;
    FAccentColor: TColor;
    FResources: TStrings;
    FKey: string;
    FAccentSet: Boolean;   // ce livre a imposé la couleur d'accent
    FAlive: IWUIAlive;
    FRetryPending: Boolean;   // nouvel essai différé de Resources (XAML incomplet)
    procedure SetAccentColor(const Value: TColor);
    procedure SetResources(const Value: TStrings);
    procedure ResourcesChanged(Sender: TObject);
    procedure ApplyAccent;
    procedure ApplyResources;
    function HasAccent: Boolean;
    procedure SetStyles(const Value: TWUIStyleItems);
    procedure SetWinUIStyleName(const Value: string);
    procedure SetFollowVclStyle(const Value: Boolean);
    procedure ApplyStyle;
  protected
    procedure Loaded; override;
    /// Styles enregistrés auprès de TWUIStyleManager (après chaque modification)
    procedure StylesChanged; virtual;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Applique tout de suite Resources (EWUIStyleError si WinUI refuse le XAML).
    /// Utile après une modification ligne par ligne, pour obtenir l'erreur sur place
    procedure Apply;
  published
    /// Couleur d'accent de l'application (clDefault : celle de Windows). Changée
    /// pendant l'exécution, les contrôles affichés suivent aussitôt. Au designer, les
    /// aperçus la prennent.
    property AccentColor: TColor read FAccentColor write SetAccentColor default clDefault;
    /// XAML d'un <ResourceDictionary>, ou seulement son contenu :
    ///   <Style x:Key="PillButton" TargetType="Button" BasedOn="{StaticResource DefaultButtonStyle}">
    ///     <Setter Property="CornerRadius" Value="16"/>
    ///   </Style>
    /// Les styles valent pour les fiches et contrôles créés ensuite (StaticResource).
    /// Changement pendant l'exécution : appliqué aussitôt s'il est valide. Modifiée
    /// ligne par ligne (Add…), la liste passe par des XAML incomplets : ils sont
    /// ignorés, et un nouvel essai a lieu au tour de boucle suivant ; s'il échoue
    /// encore, l'erreur (EWUIStyleError) est affichée par WUIHandleException.
    /// Resources.BeginUpdate / EndUpdate (ou Text := …) : une seule application.
    /// Apply : application immédiate, erreur levée sur place.
    property Resources: TStrings read FResources write SetResources;
    /// Styles embarqués dans la fiche (XAML), enregistrés auprès de TWUIStyleManager au
    /// chargement : au designer, ils s'ajoutent aux styles proposés par WinUIStyleName
    /// et colorent les aperçus. Éditeur de styles : double-clic sur le composant
    property Styles: TWUIStyleItems read FStyles write SetStyles;
    /// Style de toute l'application (TWUIStyleManager.StyleNames : fournis, embarqués) ;
    /// '' : Fluent, sans remplacement. Les aperçus du designer le prennent
    property WinUIStyleName: string read FWinUIStyleName write SetWinUIStyleName;
    /// Application VCL habillée d'un style VCL (TStyleManager) avec des zones TWUIHost :
    /// True, le style WinUI de l'application est accordé au style VCL actif, et le suit
    /// quand il change (TWUIVclStyleBridge.Follow) ; WinUIStyleName est alors ignoré.
    /// Sans effet au designer
    property FollowVclStyle: Boolean read FFollowVclStyle write SetFollowVclStyle default False;
  end;

implementation

uses
  System.Generics.Collections, WinUI.Controls, WinUI.StyleManager, WinUI.VclStyles;

{ TWUIStyleItem }

constructor TWUIStyleItem.Create(Collection: TCollection);
begin
  // avant inherited : l'ajout à la collection prévient déjà le livre (Update)
  FXaml := TStringList.Create;
  TStringList(FXaml).OnChange := XamlChanged;
  inherited;
end;

destructor TWUIStyleItem.Destroy;
begin
  FXaml.Free;
  inherited;
end;

procedure TWUIStyleItem.Assign(Source: TPersistent);
begin
  if Source is TWUIStyleItem then
    FXaml.Assign(TWUIStyleItem(Source).FXaml)
  else
    inherited;
end;

procedure TWUIStyleItem.SetXaml(const Value: TStrings);
begin
  FXaml.Assign(Value);
end;

procedure TWUIStyleItem.XamlChanged(Sender: TObject);
begin
  Changed(False);
end;

function TWUIStyleItem.GetStyleName: string;
begin
  Result := TWUIStyleManager.XamlStyleName(FXaml.Text);
end;

function TWUIStyleItem.GetDisplayName: string;
begin
  Result := StyleName;
  if Result = '' then
    Result := inherited GetDisplayName;
end;

{ TWUIStyleItems }

function TWUIStyleItems.Add: TWUIStyleItem;
begin
  Result := TWUIStyleItem(inherited Add);
end;

function TWUIStyleItems.Find(const AName: string): TWUIStyleItem;
begin
  for var I := 0 to Count - 1 do
    if SameText(Items[I].StyleName, AName) then
      Exit(Items[I]);
  Result := nil;
end;

function TWUIStyleItems.GetItem(Index: Integer): TWUIStyleItem;
begin
  Result := TWUIStyleItem(inherited GetItem(Index));
end;

procedure TWUIStyleItems.Update(Item: TCollectionItem);
begin
  inherited;
  if Owner is TWUIStyleBook then
    TWUIStyleBook(Owner).StylesChanged;
end;

var
  GBookCount: Integer;
  // Livres existants, dans l'ordre de création : quand l'un disparaît (fiche fermée
  // au designer…) ou revient à clDefault, l'accent d'un autre livre encore ouvert est
  // repris plutôt que celui par défaut
  GBooks: TList<TWUIStyleBook>;

// Dernier livre (autre que AExcept), au designer ou à l'exécution selon ADesigning,
// qui impose une couleur d'accent ; nil s'il n'y en a pas
function OtherAccentBook(AExcept: TWUIStyleBook; ADesigning: Boolean): TWUIStyleBook;
begin
  Result := nil;
  if GBooks = nil then
    Exit;
  for var I := GBooks.Count - 1 downto 0 do
  begin
    var B := GBooks[I];
    if (B <> AExcept) and B.HasAccent and ((csDesigning in B.ComponentState) = ADesigning) and
      ([csLoading, csDestroying] * B.ComponentState = []) then
      Exit(B);
  end;
end;

constructor TWUIStyleBook.Create(AOwner: TComponent);
begin
  inherited;
  FAccentColor := clDefault;
  FStyles := TWUIStyleItems.Create(Self, TWUIStyleItem);
  FAlive := WUINewAlive;
  FResources := TStringList.Create;
  TStringList(FResources).OnChange := ResourcesChanged;
  Inc(GBookCount);
  FKey := 'stylebook:' + IntToStr(GBookCount) + ':' + IntToHex(NativeUInt(Self));
  if GBooks = nil then
    GBooks := TList<TWUIStyleBook>.Create;
  GBooks.Add(Self);
end;

destructor TWUIStyleBook.Destroy;
var
  Other: TWUIStyleBook;
begin
  FAlive.Kill;   // nouvel essai différé de Resources abandonné
  if GBooks <> nil then
    GBooks.Remove(Self);
  if not (csDesigning in ComponentState) then
  begin
    try
      WUISetAppResources(FKey, '');
      if FAccentSet then
      begin
        Other := OtherAccentBook(Self, False);
        if Other <> nil then
          WUISetAccentColor(WUIColorRgb(Other.FAccentColor))
        else
          WUISetAccentColor(WUI_ACCENT_SYSTEM);
      end;
    except
      // fin de l'application : WinUI déjà arrêté
    end;
  end
  else if HasAccent then
  begin
    // accent d'une autre fiche encore ouverte au designer, sinon le bleu Fluent
    Other := OtherAccentBook(Self, True);
    if Other <> nil then
      WUISetDesignAccent(Other.FAccentColor)
    else
      WUISetDesignAccent(clDefault);
  end;
  // style de l'application imposé au designer : aperçus rendus à Fluent
  if (csDesigning in ComponentState) and FStyleSet then
    WUISetDesignAppStyle('');
  FResources.Free;
  FStyles.Free;
  inherited;
end;

function TWUIStyleBook.HasAccent: Boolean;
begin
  Result := (FAccentColor <> clDefault) and (FAccentColor <> clNone);
end;

procedure TWUIStyleBook.Loaded;
begin
  inherited;
  ApplyAccent;
  ApplyResources;
  StylesChanged;
end;

// Styles embarqués enregistrés (un XAML refusé : signalé à l'exécution, ignoré au
// designer), puis style de l'application
procedure TWUIStyleBook.StylesChanged;
begin
  if csLoading in ComponentState then
    Exit;
  for var I := 0 to FStyles.Count - 1 do
  begin
    var X := FStyles[I].Xaml.Text;
    if (Trim(X) = '') or (TWUIStyleManager.XamlStyleName(X) = '') then
      Continue;
    try
      TWUIStyleManager.LoadFromString(X);
    except
      on E: Exception do
        if not (csDesigning in ComponentState) then
          WUIShowException(E);
    end;
  end;
  if csDesigning in ComponentState then
    WUIRefreshDesignPreviews;
  ApplyStyle;
end;

procedure TWUIStyleBook.ApplyStyle;
begin
  if csLoading in ComponentState then
    Exit;
  if csDesigning in ComponentState then
  begin
    if (FWinUIStyleName <> '') or FStyleSet then
      WUISetDesignAppStyle(FWinUIStyleName);
    FStyleSet := FWinUIStyleName <> '';
    Exit;
  end;
  // style accordé au style VCL : le pont s'en charge
  if FFollowVclStyle then
  begin
    TWUIVclStyleBridge.Follow := True;
    Exit;
  end;
  if FWinUIStyleName <> '' then
  begin
    if not SameText(TWUIStyleManager.ActiveStyleName, FWinUIStyleName) then
      FStyleSet := TWUIStyleManager.TrySetStyle(FWinUIStyleName);
  end
  else if FStyleSet then
  begin
    FStyleSet := False;
    TWUIStyleManager.TrySetStyle(TWUIStyleManager.SystemStyleName);
  end;
end;

procedure TWUIStyleBook.SetStyles(const Value: TWUIStyleItems);
begin
  FStyles.Assign(Value);
end;

procedure TWUIStyleBook.SetFollowVclStyle(const Value: Boolean);
begin
  if FFollowVclStyle = Value then
    Exit;
  FFollowVclStyle := Value;
  if not (csDesigning in ComponentState) and not Value then
    TWUIVclStyleBridge.Follow := False;
  ApplyStyle;
end;

procedure TWUIStyleBook.SetWinUIStyleName(const Value: string);
begin
  if FWinUIStyleName = Value then
    Exit;
  FWinUIStyleName := Value;
  ApplyStyle;
end;

procedure TWUIStyleBook.ApplyAccent;
begin
  if csLoading in ComponentState then
    Exit;
  if csDesigning in ComponentState then
  begin
    if HasAccent then
      WUISetDesignAccent(FAccentColor)
    else
    begin
      // sans accent propre : celui d'un autre livre ouvert, sinon le bleu Fluent
      var Other := OtherAccentBook(Self, True);
      if Other <> nil then
        WUISetDesignAccent(Other.FAccentColor)
      else
        WUISetDesignAccent(clDefault);
    end;
    Exit;
  end;
  if (FAccentColor = clDefault) or (FAccentColor = clNone) then
  begin
    if FAccentSet then
      WUISetAccentColor(WUI_ACCENT_SYSTEM);
    FAccentSet := False;
  end
  else
  begin
    WUISetAccentColor(WUIColorRgb(FAccentColor));
    FAccentSet := True;
  end;
end;

procedure TWUIStyleBook.ApplyResources;
begin
  if (csLoading in ComponentState) or (csDesigning in ComponentState) then
    Exit;
  WUISetAppResources(FKey, FResources.Text);
end;

// OnChange n'est levé qu'à EndUpdate quand la liste est en BeginUpdate (TStringList).
// Modifiée ligne par ligne, elle passe par des XAML incomplets : refusés sans erreur,
// avec un seul nouvel essai au tour de boucle suivant (toutes les modifications faites
// d'ici là), qui affiche l'erreur si le XAML est toujours refusé. Un XAML valide est
// appliqué aussitôt : une fiche créée juste après trouve ses styles.
procedure TWUIStyleBook.ResourcesChanged(Sender: TObject);
begin
  if (csLoading in ComponentState) or (csDesigning in ComponentState) then
    Exit;
  try
    ApplyResources;
  except
    on EWUIStyleError do
      if not FRetryPending then
      begin
        FRetryPending := True;
        WUIRunLater(
          procedure
          begin
            FRetryPending := False;
            ApplyResources;
          end, FAlive);
      end;
  end;
end;

procedure TWUIStyleBook.Apply;
begin
  ApplyResources;
end;

procedure TWUIStyleBook.SetAccentColor(const Value: TColor);
begin
  if FAccentColor = Value then
    Exit;
  FAccentColor := Value;
  ApplyAccent;
end;

procedure TWUIStyleBook.SetResources(const Value: TStrings);
begin
  FResources.Assign(Value);
end;

initialization

finalization
  FreeAndNil(GBooks);

end.
