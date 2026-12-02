unit ProfilWindow;

// Exemple MVVM : la fenêtre ne contient aucun code d'interface. Le XAML est lié
// ({Binding}) au modèle de vue TProfil : saisie dans les deux sens, propriétés
// calculées, liste observable, sélection, commandes et convertisseurs.

interface

uses
  System.SysUtils, System.StrUtils, System.Rtti, System.TypInfo, Winapi.WinRT, WinUI.Xaml.Runtime, WinUI.Xaml.Binding;

type
  /// Convertisseur de l'application : âge -> catégorie
  /// (<local:CategorieAge x:Key="CategorieAge"/> avec xmlns:local="using:ProfilWindow")
  TCategorieAge = class(TXamlConverter)
  public
    function Convert(const AValue: TValue; const AParameter: string): TValue; override;
  end;

  TContact = class(TXamlViewModel)
  private
    FNom: string;
    FEmail: string;
  public
    constructor Create(const ANom, AEmail: string);
    function ToString: string; override;
  published
    property Nom: string read FNom;
    property Email: string read FEmail;
  end;

  TProfil = class(TXamlViewModel)
  private
    FPrenom: string;
    FNom: string;
    FEmail: string;
    FAge: Integer;
    FAbonne: Boolean;
    FContacts: TXamlList;
    FSelection: TContact;
    procedure SetPrenom(const Value: string);
    procedure SetNom(const Value: string);
    procedure SetEmail(const Value: string);
    procedure SetAge(const Value: Integer);
    procedure SetAbonne(const Value: Boolean);
    procedure SetSelection(const Value: TContact);
    function GetNomComplet: string;
    function GetEtat: string;
    function GetResume: string;
  public
    constructor Create;
  published
    // validation : erreurs dans {Binding PrenomError}, {Binding HasErrors}, {Binding ErrorSummary}
    [Required('Le prénom est obligatoire')]
    property Prenom: string read FPrenom write SetPrenom;
    [Required('Le nom est obligatoire'), MinLength(2)]
    property Nom: string read FNom write SetNom;
    [Email]
    property Email: string read FEmail write SetEmail;
    [Range(18, 120, 'Il faut avoir au moins 18 ans')]
    property Age: Integer read FAge write SetAge;
    property Abonne: Boolean read FAbonne write SetAbonne;
    property NomComplet: string read GetNomComplet;
    property Etat: string read GetEtat;
    property Resume: string read GetResume;
    property Contacts: TXamlList read FContacts;
    property Selection: TContact read FSelection write SetSelection;
    // commandes (Command="{Binding Ajouter}") et leur état
    procedure Ajouter;
    function PeutAjouter: Boolean;
    procedure Vider;
    function PeutVider: Boolean;
  end;

  TProfilWindow = class(TXamlWindow)
  protected
    procedure Loaded; override;
  end;

implementation

{$R *.xaml.res}

{ TCategorieAge }

function TCategorieAge.Convert(const AValue: TValue; const AParameter: string): TValue;
begin
  var Age := 0;
  if not AValue.IsEmpty then
    if AValue.Kind = tkFloat then
      Age := Round(AValue.AsExtended)
    else
      Age := AValue.AsInt64;
  if Age < 18 then
    Result := '  (mineur)'
  else if Age < 65 then
    Result := '  (adulte)'
  else
    Result := '  (senior)';
end;

{ TContact }

constructor TContact.Create(const ANom, AEmail: string);
begin
  inherited Create;
  FNom := ANom;
  FEmail := AEmail;
end;

function TContact.ToString: string;
begin
  Result := FNom;
end;

{ TProfil }

constructor TProfil.Create;
begin
  inherited Create;
  FContacts := TXamlList.Create;
  FContacts.Add(TContact.Create('Alice Martin', 'alice.martin@example.com'));
  FContacts.Add(TContact.Create('Bruno Petit', 'bruno.petit@example.com'));
  FPrenom := 'Chloé';
  FNom := 'Durand';
  FAge := 34;
end;

procedure TProfil.SetPrenom(const Value: string);
begin
  if SetField(FPrenom, Value, 'Prenom') then
    Changed('NomComplet');
end;

procedure TProfil.SetNom(const Value: string);
begin
  if SetField(FNom, Value, 'Nom') then
    Changed('NomComplet');
end;

procedure TProfil.SetEmail(const Value: string);
begin
  SetField(FEmail, Value, 'Email');
end;

procedure TProfil.SetAge(const Value: Integer);
begin
  if SetField(FAge, Value, 'Age') then
    Changed('Etat');
end;

procedure TProfil.SetAbonne(const Value: Boolean);
begin
  if SetField(FAbonne, Value, 'Abonne') then
    Changed('Etat');
end;

procedure TProfil.SetSelection(const Value: TContact);
begin
  SetField(FSelection, Value, 'Selection');
end;

function TProfil.GetNomComplet: string;
begin
  Result := (FPrenom + ' ' + FNom).Trim;
  if Result = '' then
    Result := '(sans nom)';
end;

function TProfil.GetEtat: string;
begin
  Result := Format('%d ans, %s', [FAge, IfThen(FAbonne, 'abonné', 'non abonné')]);
end;

function TProfil.GetResume: string;
begin
  Result := Format('%d contact(s)', [FContacts.Count]);
end;

procedure TProfil.Ajouter;
begin
  if not ValidateAll then
    Exit;
  var Email := FEmail;
  if Email = '' then
    Email := (FPrenom + '.' + FNom).ToLower.Replace(' ', '') + '@example.com';
  FContacts.Add(TContact.Create(GetNomComplet, Email));
  Changed('Resume');
end;

function TProfil.PeutAjouter: Boolean;
begin
  Result := (FPrenom.Trim <> '') and not HasErrors;
end;

procedure TProfil.Vider;
begin
  Selection := nil;
  FContacts.Clear;
  Changed('Resume');
end;

function TProfil.PeutVider: Boolean;
begin
  Result := FContacts.Count > 0;
end;

{ TProfilWindow }

procedure TProfilWindow.Loaded;
begin
  DataContext := TProfil.Create;
  SetSize(900, 640);
end;

initialization
  XamlRegisterConverter(TCategorieAge);

end.
