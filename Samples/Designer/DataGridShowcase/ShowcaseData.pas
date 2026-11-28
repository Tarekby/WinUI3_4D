unit ShowcaseData;

// Jeux de données de la démo (TFDMemTable remplis par code)

interface

uses
  System.SysUtils, System.Classes, System.Variants, Data.DB,
  FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param, FireDAC.Stan.Error,
  FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf, FireDAC.Comp.DataSet, FireDAC.Comp.Client;

const
  Clients: array[0..5] of string = ('Atelier Duval', 'Boulangerie Martin', 'Garage du Port',
    'Pharmacie Centrale', 'Librairie Lumière', 'Hôtel des Pins');
  Canaux: array[0..2] of string = ('Boutique', 'Site web', 'Téléphone');
  Statuts: array[0..3] of string = ('Payée', 'En attente', 'Annulée', 'Impayée');
  Produits: array[0..3] of string = ('Ordinateur portable', 'Écran 27 pouces', 'Clavier sans fil', 'Station d''accueil');

/// Commandes : NumCommande, Client, Canal, DateCommande, Echeance, Relances,
/// Montant, Statut, Commentaire
function NewCommandes(AOwner: TComponent; ACount: Integer): TFDMemTable;
/// Lignes d'une commande (détail de AMaster par NumCommande)
function NewLignes(AOwner: TComponent; AMaster: TDataSource; ACount: Integer): TFDMemTable;
/// Villes (table de référence)
function NewVilles(AOwner: TComponent): TFDMemTable;
/// Personnes : NOM (obligatoire), NAISSANCE (date), VILLE_ID + VILLE (lookup),
/// STATUT, ACTIF (booléen), SALAIRE
function NewPersonnes(AOwner: TComponent; AVilles: TDataSet): TFDMemTable;

implementation

const
  Commentaires: array[0..3] of string = (
    'Livraison en point relais, prévenir le client par SMS.',
    'Facture à adresser au service comptable ; référence de la commande obligatoire sur le bon de livraison.',
    'Paiement en trois fois sans frais.',
    '');

function NewCommandes(AOwner: TComponent; ACount: Integer): TFDMemTable;
begin
  Result := TFDMemTable.Create(AOwner);
  with Result.FieldDefs do
  begin
    Add('NumCommande', ftString, 12);
    Add('Client', ftString, 60);
    Add('Canal', ftString, 30);
    Add('DateCommande', ftDate);
    Add('Echeance', ftDate);
    Add('Relances', ftInteger);
    Add('Montant', ftCurrency);
    Add('Statut', ftString, 20);
    Add('Commentaire', ftString, 200);
  end;
  Result.CreateDataSet;
  Result.FieldByName('NumCommande').DisplayLabel := 'N° commande';
  Result.FieldByName('DateCommande').DisplayLabel := 'Commande';
  Result.FieldByName('Echeance').DisplayLabel := 'Échéance';
  (Result.FieldByName('Montant') as TCurrencyField).DisplayFormat := '#,##0.00 €';
  Result.LogChanges := False;
  Result.DisableControls;
  try
    for var I := 1 to ACount do
    begin
      var D := EncodeDate(2026, 1 + I mod 12, 1 + I mod 28);
      Result.AppendRecord([Format('CMD-%.5d', [I]), Clients[I mod 6], Canaux[I mod 3],
        D, D + 30 + 15 * (I mod 3), I mod 4, 1500 + (I mod 97) * 250.5, Statuts[I mod 4], Commentaires[I mod 4]]);
    end;
    Result.First;
  finally
    Result.EnableControls;
  end;
end;

function NewLignes(AOwner: TComponent; AMaster: TDataSource; ACount: Integer): TFDMemTable;
begin
  Result := TFDMemTable.Create(AOwner);
  with Result.FieldDefs do
  begin
    Add('NumCommande', ftString, 12);
    Add('Produit', ftString, 40);
    Add('Quantite', ftInteger);
    Add('Livre', ftBoolean);
  end;
  Result.CreateDataSet;
  for var I := 1 to ACount do
    for var J := 0 to I mod 4 do
      Result.AppendRecord([Format('CMD-%.5d', [I]), Produits[J], 1 + (I + J) mod 4, Odd(I + J)]);
  Result.FieldByName('NumCommande').Visible := False;
  Result.FieldByName('Quantite').DisplayLabel := 'Quantité';
  Result.FieldByName('Livre').DisplayLabel := 'Livré';
  Result.IndexFieldNames := 'NumCommande';
  Result.MasterSource := AMaster;
  Result.MasterFields := 'NumCommande';
end;

function NewVilles(AOwner: TComponent): TFDMemTable;
const
  Noms: array[0..5] of string = ('Brest', 'Quimper', 'Morlaix', 'Lorient', 'Vannes', 'Rennes');
begin
  Result := TFDMemTable.Create(AOwner);
  Result.FieldDefs.Add('ID', ftInteger);
  Result.FieldDefs.Add('NOM', ftString, 40);
  Result.CreateDataSet;
  for var I := 0 to High(Noms) do
    Result.AppendRecord([I + 1, Noms[I]]);
  Result.First;
end;

function NewPersonnes(AOwner: TComponent; AVilles: TDataSet): TFDMemTable;
const
  Prenoms: array[0..7] of string = ('Anne', 'Yann', 'Gwenola', 'Erwan', 'Maëlle', 'Ronan', 'Soazig', 'Tanguy');
  Noms: array[0..7] of string = ('Le Gall', 'Kerboul', 'Morvan', 'Le Bihan', 'Guéguen', 'Tanguy', 'Le Goff', 'Quéré');
  Etats: array[0..2] of string = ('Prospect', 'Client', 'Ancien client');
begin
  Result := TFDMemTable.Create(AOwner);
  with TStringField.Create(Result) do
  begin
    FieldName := 'NOM';
    DisplayLabel := 'Nom';
    Size := 60;
    Required := True;
    DataSet := Result;
  end;
  with TDateField.Create(Result) do
  begin
    FieldName := 'NAISSANCE';
    DisplayLabel := 'Naissance';
    DataSet := Result;
  end;
  with TIntegerField.Create(Result) do
  begin
    FieldName := 'VILLE_ID';
    Visible := False;
    DataSet := Result;
  end;
  with TStringField.Create(Result) do
  begin
    FieldName := 'VILLE';
    DisplayLabel := 'Ville';
    FieldKind := fkLookup;
    KeyFields := 'VILLE_ID';
    LookupDataSet := AVilles;
    LookupKeyFields := 'ID';
    LookupResultField := 'NOM';
    Size := 40;
    DataSet := Result;
  end;
  with TStringField.Create(Result) do
  begin
    FieldName := 'STATUT';
    DisplayLabel := 'Statut';
    Size := 20;
    DataSet := Result;
  end;
  with TBooleanField.Create(Result) do
  begin
    FieldName := 'ACTIF';
    DisplayLabel := 'Actif';
    DataSet := Result;
  end;
  with TCurrencyField.Create(Result) do
  begin
    FieldName := 'SALAIRE';
    DisplayLabel := 'Salaire';
    DisplayFormat := '#,##0 €';
    DataSet := Result;
  end;
  Result.CreateDataSet;
  for var I := 0 to 11 do
    Result.AppendRecord([Prenoms[I mod 8] + ' ' + Noms[(I * 3) mod 8], EncodeDate(1960 + I * 3, 1 + I mod 12, 1 + I),
      1 + I mod 6, Null, Etats[I mod 3], Odd(I), 28000 + I * 1750]);
  Result.First;
end;

end.
