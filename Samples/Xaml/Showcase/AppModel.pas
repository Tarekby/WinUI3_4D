unit AppModel;

// Shared data of the showcase: one customer store, bound with {Binding} by the
// shell (badge), the home page (figures) and the customer pages. No UI code here.

interface

uses
  System.SysUtils, System.Math, System.Rtti, System.Generics.Collections, Winapi.WinRT,
  WinUI.Xaml.Binding;

type
  TCustomerStore = class;

  /// App converter: amount -> "$12,500" (<local:Money x:Key="Money"/>, xmlns:local="using:AppModel")
  TMoney = class(TXamlConverter)
  public
    function Convert(const AValue: TValue; const AParameter: string): TValue; override;
  end;

  TCustomer = class(TXamlViewModel)
  private
    FStore: TCustomerStore;            // weak: the store owns the customers
    FName: string;
    FCompany: string;
    FEmail: string;
    FCity: string;
    FTier: Integer;
    FRevenue: Double;
    FActive: Boolean;
    procedure SetName(const Value: string);
    procedure SetCompany(const Value: string);
    procedure SetEmail(const Value: string);
    procedure SetCity(const Value: string);
    procedure SetTier(const Value: Integer);
    procedure SetRevenue(const Value: Double);
    procedure SetActive(const Value: Boolean);
    function GetTierName: string;
    function GetSubtitle: string;
  public
    constructor Create(AStore: TCustomerStore; const AName, ACompany, AEmail, ACity: string;
      ATier: Integer; ARevenue: Double; AActive: Boolean);
    function ToString: string; override;
  published
    [Required('Name is required'), MinLength(2, 'Use at least 2 characters')]
    property Name: string read FName write SetName;
    property Company: string read FCompany write SetCompany;
    [Email('Not a valid e-mail address')]
    property Email: string read FEmail write SetEmail;
    property City: string read FCity write SetCity;
    /// 0 Standard, 1 Gold, 2 Platinum (ComboBox SelectedIndex)
    property Tier: Integer read FTier write SetTier;
    property TierName: string read GetTierName;
    [Range(0, 10000000, 'Revenue must be between 0 and 10,000,000')]
    property Revenue: Double read FRevenue write SetRevenue;
    property Active: Boolean read FActive write SetActive;
    property Subtitle: string read GetSubtitle;
  end;

  TCustomerStore = class(TXamlViewModel)
  private
    FAll: TList<IInspectable>;          // every customer (keeps them alive)
    FCustomers: TXamlList;              // filtered view, bound to the list
    FCustomersRef: IInspectable;        // counted reference: freed with the store, even if never shown
    FSearch: string;
    FShowInactive: Boolean;
    FSelected: TCustomer;
    FNewName: string;
    FNewCompany: string;
    FNewEmail: string;
    procedure SetSearch(const Value: string);
    procedure SetShowInactive(const Value: Boolean);
    procedure SetSelected(const Value: TCustomer);
    procedure SetNewName(const Value: string);
    procedure SetNewCompany(const Value: string);
    procedure SetNewEmail(const Value: string);
    function GetCount: Integer;
    function GetActiveCount: Integer;
    function GetActivePercent: Double;
    function GetTotalRevenue: Double;
    function GetSummary: string;
    function Customer(AIndex: Integer): TCustomer;
    procedure Rebuild;
  public
    constructor Create;
    destructor Destroy; override;
    procedure FiguresChanged;
    procedure RemoveCustomer(ACustomer: TCustomer);
  published
    property Customers: TXamlList read FCustomers;
    property Search: string read FSearch write SetSearch;
    property ShowInactive: Boolean read FShowInactive write SetShowInactive;
    property Selected: TCustomer read FSelected write SetSelected;
    property Count: Integer read GetCount;
    property ActiveCount: Integer read GetActiveCount;
    property ActivePercent: Double read GetActivePercent;
    property TotalRevenue: Double read GetTotalRevenue;
    property Summary: string read GetSummary;
    // "New customer" form, validated like any view model property
    [Required('Enter a name'), MinLength(2, 'Use at least 2 characters')]
    property NewName: string read FNewName write SetNewName;
    property NewCompany: string read FNewCompany write SetNewCompany;
    [Email('Not a valid e-mail address')]
    property NewEmail: string read FNewEmail write SetNewEmail;
    // commands (Command="{Binding Add}") and their state
    procedure Add;
    function CanAdd: Boolean;
    procedure Remove;
    function CanRemove: Boolean;
    procedure ClearSearch;
    function CanClearSearch: Boolean;
  end;

/// The single store of the application (created on first use)
function Store: TCustomerStore;
/// Releases the store (main window closed, before WinUI stops)
procedure ReleaseStore;

implementation

const
  TierNames: array[0..2] of string = ('Standard', 'Gold', 'Platinum');

var
  GStore: IInspectable;
  GStoreObj: TCustomerStore;

function Store: TCustomerStore;
begin
  if GStoreObj = nil then
  begin
    GStoreObj := TCustomerStore.Create;
    GStore := GStoreObj;
  end;
  Result := GStoreObj;
end;

procedure ReleaseStore;
begin
  GStoreObj := nil;
  GStore := nil;
end;

{ TMoney }

function TMoney.Convert(const AValue: TValue; const AParameter: string): TValue;
var
  V: Double;
begin
  V := 0;
  if not AValue.IsEmpty then
    if AValue.IsOrdinal then
      V := AValue.AsOrdinal
    else
      V := AValue.AsExtended;
  Result := '$' + FormatFloat('#,##0', V, TFormatSettings.Invariant);
end;

{ TCustomer }

constructor TCustomer.Create(AStore: TCustomerStore; const AName, ACompany, AEmail, ACity: string;
  ATier: Integer; ARevenue: Double; AActive: Boolean);
begin
  inherited Create;
  FStore := AStore;
  FName := AName;
  FCompany := ACompany;
  FEmail := AEmail;
  FCity := ACity;
  FTier := ATier;
  FRevenue := ARevenue;
  FActive := AActive;
end;

function TCustomer.ToString: string;
begin
  Result := FName;
end;

function TCustomer.GetTierName: string;
begin
  Result := TierNames[EnsureRange(FTier, 0, High(TierNames))];
end;

function TCustomer.GetSubtitle: string;
begin
  Result := FCompany;
  if FCity <> '' then
    if Result = '' then
      Result := FCity
    else
      Result := Result + ' · ' + FCity;
end;

procedure TCustomer.SetName(const Value: string);
begin
  SetField(FName, Value, 'Name');
end;

procedure TCustomer.SetCompany(const Value: string);
begin
  if SetField(FCompany, Value, 'Company') then
    Changed('Subtitle');
end;

procedure TCustomer.SetEmail(const Value: string);
begin
  SetField(FEmail, Value, 'Email');
end;

procedure TCustomer.SetCity(const Value: string);
begin
  if SetField(FCity, Value, 'City') then
    Changed('Subtitle');
end;

procedure TCustomer.SetTier(const Value: Integer);
begin
  if SetField(FTier, Value, 'Tier') then
    Changed('TierName');
end;

procedure TCustomer.SetRevenue(const Value: Double);
begin
  if SetField(FRevenue, Value, 'Revenue') and (FStore <> nil) then
    FStore.FiguresChanged;
end;

procedure TCustomer.SetActive(const Value: Boolean);
begin
  if SetField(FActive, Value, 'Active') and (FStore <> nil) then
    FStore.FiguresChanged;
end;

{ TCustomerStore }

constructor TCustomerStore.Create;

  procedure AddCustomer(const AName, ACompany, AEmail, ACity: string; ATier: Integer;
    ARevenue: Double; AActive: Boolean);
  begin
    FAll.Add(TCustomer.Create(Self, AName, ACompany, AEmail, ACity, ATier, ARevenue, AActive));
  end;

begin
  inherited Create;
  FAll := TList<IInspectable>.Create;
  FCustomers := TXamlList.Create;
  // a binding keeps the list alive once it has read it; the Customers page may never
  // be opened, so the store holds its own counted reference
  FCustomersRef := FCustomers;
  FShowInactive := True;
  AddCustomer('Ada Lovelace', 'Analytical Engines', 'ada@engines.example', 'London', 2, 125000, True);
  AddCustomer('Alan Turing', 'Bletchley Labs', 'alan@bletchley.example', 'Manchester', 1, 86000, True);
  AddCustomer('Grace Hopper', 'COBOL Works', 'grace@cobol.example', 'New York', 2, 142500, True);
  AddCustomer('Niklaus Wirth', 'Pascal & Co', 'niklaus@pascal.example', 'Zurich', 1, 64300, True);
  AddCustomer('Anders Hejlsberg', 'Turbo Tools', 'anders@turbo.example', 'Copenhagen', 0, 38900, False);
  AddCustomer('Margaret Hamilton', 'Apollo Software', 'margaret@apollo.example', 'Boston', 0, 51200, True);
  Rebuild;
end;

destructor TCustomerStore.Destroy;
begin
  FAll.Free;
  inherited;
end;

function TCustomerStore.Customer(AIndex: Integer): TCustomer;
begin
  Result := XamlObjectOf(FAll[AIndex]) as TCustomer;
end;

// Filtered view: one notification for the whole list
procedure TCustomerStore.Rebuild;
var
  Items: TArray<IInspectable>;
  Filter: string;
begin
  Filter := FSearch.Trim.ToLower;
  for var I := 0 to FAll.Count - 1 do
  begin
    var C := Customer(I);
    if (FShowInactive or C.Active) and ((Filter = '') or C.Name.ToLower.Contains(Filter) or
      C.Company.ToLower.Contains(Filter) or C.City.ToLower.Contains(Filter)) then
      Items := Items + [FAll[I]];
  end;
  FCustomers.SetItems(Items);
  if (FSelected <> nil) and (FCustomers.IndexOfObject(FSelected) < 0) then
    Selected := nil;
  Changed('Summary');
end;

procedure TCustomerStore.FiguresChanged;
begin
  Changed('Count');
  Changed('ActiveCount');
  Changed('ActivePercent');
  Changed('TotalRevenue');
  Changed('Summary');
end;

function TCustomerStore.GetCount: Integer;
begin
  Result := FAll.Count;
end;

function TCustomerStore.GetActiveCount: Integer;
begin
  Result := 0;
  for var I := 0 to FAll.Count - 1 do
    if Customer(I).Active then
      Inc(Result);
end;

function TCustomerStore.GetActivePercent: Double;
begin
  if FAll.Count = 0 then
    Result := 0
  else
    Result := 100 * ActiveCount / FAll.Count;
end;

function TCustomerStore.GetTotalRevenue: Double;
begin
  Result := 0;
  for var I := 0 to FAll.Count - 1 do
    Result := Result + Customer(I).Revenue;
end;

function TCustomerStore.GetSummary: string;
begin
  if FCustomers.Count = FAll.Count then
    Result := Format('%d customers', [FAll.Count])
  else
    Result := Format('%d of %d customers', [FCustomers.Count, FAll.Count]);
end;

procedure TCustomerStore.SetSearch(const Value: string);
begin
  if SetField(FSearch, Value, 'Search') then
    Rebuild;
end;

procedure TCustomerStore.SetShowInactive(const Value: Boolean);
begin
  if SetField(FShowInactive, Value, 'ShowInactive') then
    Rebuild;
end;

procedure TCustomerStore.SetSelected(const Value: TCustomer);
begin
  SetField(FSelected, Value, 'Selected');
end;

procedure TCustomerStore.SetNewName(const Value: string);
begin
  SetField(FNewName, Value, 'NewName');
end;

procedure TCustomerStore.SetNewCompany(const Value: string);
begin
  SetField(FNewCompany, Value, 'NewCompany');
end;

procedure TCustomerStore.SetNewEmail(const Value: string);
begin
  SetField(FNewEmail, Value, 'NewEmail');
end;

procedure TCustomerStore.Add;
begin
  if not ValidateAll then
    Exit;
  var C := TCustomer.Create(Self, FNewName.Trim, FNewCompany.Trim, FNewEmail.Trim, '', 0, 0, True);
  FAll.Add(C);
  Rebuild;
  Selected := C;
  // empty form: no error shown until the next input
  FNewName := '';
  FNewCompany := '';
  FNewEmail := '';
  Changed('NewName');
  Changed('NewCompany');
  Changed('NewEmail');
  FiguresChanged;
end;

function TCustomerStore.CanAdd: Boolean;
begin
  Result := not HasErrors;
end;

procedure TCustomerStore.Remove;
begin
  if FSelected <> nil then
    RemoveCustomer(FSelected);
end;

function TCustomerStore.CanRemove: Boolean;
begin
  Result := FSelected <> nil;
end;

procedure TCustomerStore.RemoveCustomer(ACustomer: TCustomer);
begin
  if ACustomer = FSelected then
    Selected := nil;
  for var I := FAll.Count - 1 downto 0 do
    if Customer(I) = ACustomer then
    begin
      ACustomer.FStore := nil;
      FAll.Delete(I);           // the list view still holds it until Rebuild
      Break;
    end;
  Rebuild;
  FiguresChanged;
end;

procedure TCustomerStore.ClearSearch;
begin
  Search := '';
end;

function TCustomerStore.CanClearSearch: Boolean;
begin
  Result := FSearch <> '';
end;

initialization
  XamlRegisterConverter(TMoney);
end.
