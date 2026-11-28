{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

{*******************************************************}
{                                                       }
{   WinUI for Delphi - WinUI 3 natif pour Delphi        }
{   TWUIDataBinder : contrôles WinUI liés aux champs    }
{   d'un TDataSet, validation affichée dans la page     }
{                                                       }
{*******************************************************}

unit WinUI.DataBinder;

(*
  Comme les contrôles « DB » de la VCL (TDBEdit, TDBCheckBox…), sans contrôles
  particuliers : un TWUIDataBinder relie des contrôles WinUI ordinaires aux champs
  d'un jeu de données.

    Binder.DataSource := dsClients;
    Binder.Links.Add(edtNom, 'NOM');          // ou en conception (collection Links)
    Binder.Post;                              // contrôles -> champs, validation, Post

  - Lecture : à chaque changement d'enregistrement (ouverture, déplacement,
    Cancel, Refresh), chaque contrôle prend la valeur de son champ.
  - Propriété utilisée selon le champ et le contrôle (RTTI) : champ booléen -> Checked ;
    date -> Date ; nombre -> Value ; sinon KeyValue (liste de choix), ItemIndex
    (TWUIRadioButtons sur un champ entier), Text, et Caption pour un libellé (lecture seule).
  - Écriture : Post (bouton « Enregistrer ») met le jeu en modification, recopie les
    contrôles dans les champs, valide, puis enregistre. Un Post fait ailleurs (code,
    navigateur) reprend aussi les valeurs des contrôles modifiés (UpdateData).
  - Validation dans la page (recommandation WinUI, pas de boîte de dialogue) : champ
    obligatoire vide, valeur refusée par le champ (OnValidate, conversion, contraintes)
    ou par le Post : bordure du contrôle en rouge (BorderColor), message sous le champ
    (Description, s'il en a une) et synthèse dans ErrorInfoBar. Effacés à la correction.
  - OnValidate : règles propres à la fiche (AErrors.Add(Contrôle, 'message')).
*)

interface

uses
  System.SysUtils, System.Classes, System.Generics.Collections, Data.DB, Vcl.Graphics, Vcl.Controls,
  WinUI.Controls;

type
  TWUIDataBinder = class;

  TWUIFieldLink = class(TCollectionItem)
  private
    FControl: TControl;
    FFieldName: string;
    FDescription: string;      // Description d'origine du contrôle (rendue après une erreur)
    FHasError: Boolean;
    procedure SetControl(const Value: TControl);
    function GetBinder: TWUIDataBinder;
  protected
    function GetDisplayName: string; override;
  public
    function Field: TField;
    property Binder: TWUIDataBinder read GetBinder;
  published
    property Control: TControl read FControl write SetControl;
    property FieldName: string read FFieldName write FFieldName;
  end;

  TWUIFieldLinks = class(TOwnedCollection)
  private
    function GetItem(Index: Integer): TWUIFieldLink;
  public
    function Add: TWUIFieldLink; overload;
    function Add(AControl: TControl; const AFieldName: string): TWUIFieldLink; overload;
    function FindControl(AControl: TControl): TWUIFieldLink;
    property Items[Index: Integer]: TWUIFieldLink read GetItem; default;
  end;

  /// Erreurs de validation : contrôle -> message
  TWUIValidationErrors = class
  private
    FList: TList<TPair<TControl, string>>;
  public
    constructor Create;
    destructor Destroy; override;
    procedure Add(AControl: TControl; const AMessage: string);
    function Count: Integer;
    property List: TList<TPair<TControl, string>> read FList;
  end;

  TWUIValidateEvent = procedure(Sender: TObject; AErrors: TWUIValidationErrors) of object;

  TWUIDataBinder = class(TComponent)
  private
    FLink: TDataLink;
    FLinks: TWUIFieldLinks;
    FErrorInfoBar: TWUIInfoBar;
    FOnValidate: TWUIValidateEvent;
    FLoading: Boolean;
    FErrorColor: TColor;
    function GetDataSource: TDataSource;
    procedure SetDataSource(const Value: TDataSource);
    procedure SetLinks(const Value: TWUIFieldLinks);
    procedure SetErrorInfoBar(const Value: TWUIInfoBar);
    function ControlValue(L: TWUIFieldLink; out AValue: Variant): Boolean;
    procedure SetControlValue(L: TWUIFieldLink);
    procedure ShowErrors(AErrors: TWUIValidationErrors);
  protected
    procedure Notification(AComponent: TComponent; Operation: TOperation); override;
    procedure Loaded; override;
  public
    constructor Create(AOwner: TComponent); override;
    destructor Destroy; override;
    /// Champs -> contrôles (enregistrement courant)
    procedure Refresh;
    /// Contrôles -> champs (le jeu doit être en modification) ; erreurs de conversion ou
    /// de validation des champs ajoutées à AErrors
    procedure UpdateFields(AErrors: TWUIValidationErrors);
    /// Vérifie sans enregistrer (champs obligatoires, OnValidate) ; True si tout va bien
    function Validate: Boolean;
    /// Modification, contrôles -> champs, validation, Post ; False (erreurs affichées
    /// dans la page) si la saisie est refusée
    function Post: Boolean;
    /// Abandonne la saisie : Cancel du jeu, contrôles rechargés, erreurs effacées
    procedure Cancel;
    /// Efface les erreurs affichées
    procedure ClearErrors;
  published
    property DataSource: TDataSource read GetDataSource write SetDataSource;
    property Links: TWUIFieldLinks read FLinks write SetLinks;
    /// Synthèse des erreurs (facultative) : rendue visible avec la liste des erreurs
    property ErrorInfoBar: TWUIInfoBar read FErrorInfoBar write SetErrorInfoBar;
    /// Bordure des contrôles en erreur
    property ErrorColor: TColor read FErrorColor write FErrorColor default TColor($1C2BC4);
    property OnValidate: TWUIValidateEvent read FOnValidate write FOnValidate;
  end;

implementation

uses
  System.TypInfo, System.Variants, WinUI.Xaml.Lang;

const
  sRequired: TXamlText = (EN: '%s is required'; FR: '%s est obligatoire'; DE: '%s ist erforderlich'; JA: '%s は必須です');
  sErrorsTitle: TXamlText = (EN: 'Please correct the entry'; FR: 'Saisie à corriger'; DE: 'Bitte Eingabe korrigieren';
    JA: '入力を修正してください');

type
  TBinderDataLink = class(TDataLink)
  private
    FBinder: TWUIDataBinder;
  protected
    procedure ActiveChanged; override;
    procedure RecordChanged(Field: TField); override;
    procedure UpdateData; override;
  end;

procedure TBinderDataLink.ActiveChanged;
begin
  FBinder.Refresh;
end;

procedure TBinderDataLink.RecordChanged(Field: TField);
begin
  // modification d'un champ par code (Field = nil : tout l'enregistrement)
  if not FBinder.FLoading then
    FBinder.Refresh;
end;

procedure TBinderDataLink.UpdateData;
begin
  // Post fait ailleurs : valeurs des contrôles reprises (erreurs : exception du Post)
  var Errors := TWUIValidationErrors.Create;
  try
    FBinder.UpdateFields(Errors);
    FBinder.ShowErrors(Errors);
    if Errors.Count > 0 then
      Abort;
  finally
    Errors.Free;
  end;
end;

{ TWUIFieldLink }

function TWUIFieldLink.GetBinder: TWUIDataBinder;
begin
  Result := TWUIDataBinder(Collection.Owner);
end;

function TWUIFieldLink.GetDisplayName: string;
begin
  if FControl <> nil then
    Result := FControl.Name + ' = ' + FFieldName
  else
    Result := inherited GetDisplayName;
end;

procedure TWUIFieldLink.SetControl(const Value: TControl);
begin
  if FControl = Value then
    Exit;
  if (FControl <> nil) and (Collection <> nil) then
    FControl.RemoveFreeNotification(Binder);
  FControl := Value;
  if (FControl <> nil) and (Collection <> nil) then
    FControl.FreeNotification(Binder);
  if (Collection <> nil) and not (csLoading in Binder.ComponentState) then
    Binder.Refresh;
end;

function TWUIFieldLink.Field: TField;
begin
  Result := nil;
  var DS := Binder.DataSource;
  if (DS <> nil) and (DS.DataSet <> nil) and (FFieldName <> '') then
    Result := DS.DataSet.FindField(FFieldName);
end;

{ TWUIFieldLinks }

function TWUIFieldLinks.Add: TWUIFieldLink;
begin
  Result := TWUIFieldLink(inherited Add);
end;

function TWUIFieldLinks.Add(AControl: TControl; const AFieldName: string): TWUIFieldLink;
begin
  Result := Add;
  Result.FFieldName := AFieldName;
  Result.Control := AControl;
end;

function TWUIFieldLinks.FindControl(AControl: TControl): TWUIFieldLink;
begin
  for var I := 0 to Count - 1 do
    if Items[I].Control = AControl then
      Exit(Items[I]);
  Result := nil;
end;

function TWUIFieldLinks.GetItem(Index: Integer): TWUIFieldLink;
begin
  Result := TWUIFieldLink(inherited GetItem(Index));
end;

{ TWUIValidationErrors }

constructor TWUIValidationErrors.Create;
begin
  inherited;
  FList := TList<TPair<TControl, string>>.Create;
end;

destructor TWUIValidationErrors.Destroy;
begin
  FList.Free;
  inherited;
end;

procedure TWUIValidationErrors.Add(AControl: TControl; const AMessage: string);
begin
  FList.Add(TPair<TControl, string>.Create(AControl, AMessage));
end;

function TWUIValidationErrors.Count: Integer;
begin
  Result := FList.Count;
end;

{ TWUIDataBinder }

constructor TWUIDataBinder.Create(AOwner: TComponent);
begin
  inherited;
  FLinks := TWUIFieldLinks.Create(Self, TWUIFieldLink);
  FLink := TBinderDataLink.Create;
  TBinderDataLink(FLink).FBinder := Self;
  FErrorColor := TColor($1C2BC4);   // rouge « critique » de Fluent
end;

destructor TWUIDataBinder.Destroy;
begin
  TBinderDataLink(FLink).FBinder := nil;
  FLink.Free;
  FLinks.Free;
  inherited;
end;

procedure TWUIDataBinder.Loaded;
begin
  inherited;
  for var I := 0 to FLinks.Count - 1 do
    if FLinks[I].Control <> nil then
      FLinks[I].Control.FreeNotification(Self);
  Refresh;
end;

procedure TWUIDataBinder.Notification(AComponent: TComponent; Operation: TOperation);
begin
  inherited;
  if Operation <> opRemove then
    Exit;
  if AComponent = FErrorInfoBar then
    FErrorInfoBar := nil;
  if FLinks <> nil then
    for var I := 0 to FLinks.Count - 1 do
      if FLinks[I].FControl = AComponent then
        FLinks[I].FControl := nil;
  if (FLink <> nil) and (AComponent = FLink.DataSource) then
    FLink.DataSource := nil;
end;

function TWUIDataBinder.GetDataSource: TDataSource;
begin
  Result := FLink.DataSource;
end;

procedure TWUIDataBinder.SetDataSource(const Value: TDataSource);
begin
  FLink.DataSource := Value;
  if Value <> nil then
    Value.FreeNotification(Self);
end;

procedure TWUIDataBinder.SetLinks(const Value: TWUIFieldLinks);
begin
  FLinks.Assign(Value);
end;

procedure TWUIDataBinder.SetErrorInfoBar(const Value: TWUIInfoBar);
begin
  FErrorInfoBar := Value;
  if Value <> nil then
    Value.FreeNotification(Self);
end;

// Propriété du contrôle qui porte la valeur du champ
function ValueProp(AControl: TControl; AField: TField): string;

  function Has(const AName: string): Boolean;
  begin
    Result := GetPropInfo(AControl, AName) <> nil;
  end;

begin
  Result := '';
  if AField = nil then
    Exit;
  if (AField.DataType = ftBoolean) and Has('Checked') then
    Exit('Checked');
  if (AField.DataType in [ftDate, ftDateTime, ftTimeStamp, ftTime]) and Has('Date') then
    Exit('Date');
  if Has('KeyValue') then
    Exit('KeyValue');
  if AField is TNumericField then
  begin
    if Has('Value') then
      Exit('Value');
    if Has('ItemIndex') and not Has('Text') then
      Exit('ItemIndex');
  end;
  if Has('Text') then
    Exit('Text');
  if Has('Checked') then
    Exit('Checked');
  if Has('Caption') then
    Exit('Caption');
end;

procedure TWUIDataBinder.SetControlValue(L: TWUIFieldLink);
begin
  var F := L.Field;
  var C := L.Control;
  if (F = nil) or (C = nil) then
    Exit;
  var P := ValueProp(C, F);
  if P = '' then
    Exit;
  if P = 'Checked' then
    SetPropValue(C, P, (not F.IsNull) and F.AsBoolean)
  else if P = 'Date' then
  begin
    if not F.IsNull then
      SetPropValue(C, P, Double(F.AsDateTime));
  end
  else if P = 'Value' then
  begin
    if F.IsNull then
      SetPropValue(C, P, 0)
    else
      SetPropValue(C, P, F.AsFloat);
  end
  else if P = 'ItemIndex' then
  begin
    if F.IsNull then
      SetPropValue(C, P, -1)
    else
      SetPropValue(C, P, F.AsInteger);
  end
  else if P = 'KeyValue' then
    SetPropValue(C, P, F.Value)
  else
    SetPropValue(C, P, F.AsString);   // Text, Caption : texte d'affichage du champ
end;

function TWUIDataBinder.ControlValue(L: TWUIFieldLink; out AValue: Variant): Boolean;
begin
  var F := L.Field;
  var C := L.Control;
  Result := False;
  if (F = nil) or (C = nil) or F.ReadOnly or F.Calculated or F.Lookup then
    Exit;
  var P := ValueProp(C, F);
  if (P = '') or (P = 'Caption') then
    Exit;   // libellé : lecture seule
  AValue := GetPropValue(C, P);
  if (P = 'Text') and (VarToStr(AValue) = '') then
    AValue := Null;
  if P = 'Date' then
    AValue := VarFromDateTime(TDateTime(Double(AValue)));
  Result := True;
end;

procedure TWUIDataBinder.Refresh;
begin
  if (FLinks = nil) or (csLoading in ComponentState) or (csDesigning in ComponentState) then
    Exit;
  if not FLink.Active then
    Exit;
  FLoading := True;
  try
    for var I := 0 to FLinks.Count - 1 do
      SetControlValue(FLinks[I]);
  finally
    FLoading := False;
  end;
  // nouvel enregistrement : erreurs de l'ancien effacées
  if not (FLink.DataSet.State in [dsEdit, dsInsert]) then
    ClearErrors;
end;

procedure TWUIDataBinder.UpdateFields(AErrors: TWUIValidationErrors);
var
  V: Variant;
begin
  FLoading := True;
  try
    for var I := 0 to FLinks.Count - 1 do
    begin
      var L := FLinks[I];
      if not ControlValue(L, V) then
        Continue;
      var F := L.Field;
      try
        // seulement si la valeur change (un Post ailleurs ne réécrit pas tout)
        if VarIsNull(V) and F.IsNull then
          Continue;
        if not VarIsNull(V) and not F.IsNull and (VarToStr(V) = F.AsString) then
          Continue;
        if VarIsNull(V) then
          F.Clear
        else
          F.Value := V;
      except
        on E: Exception do
          AErrors.Add(L.Control, E.Message);
      end;
    end;
  finally
    FLoading := False;
  end;
end;

function TWUIDataBinder.Validate: Boolean;
var
  V: Variant;
begin
  var Errors := TWUIValidationErrors.Create;
  try
    for var I := 0 to FLinks.Count - 1 do
    begin
      var L := FLinks[I];
      var F := L.Field;
      if (F = nil) or not F.Required then
        Continue;
      if ControlValue(L, V) and (VarIsNull(V) or (VarToStr(V) = '')) then
        Errors.Add(L.Control, Format(XT(sRequired), [F.DisplayLabel]));
    end;
    if Assigned(FOnValidate) then
      FOnValidate(Self, Errors);
    ShowErrors(Errors);
    Result := Errors.Count = 0;
  finally
    Errors.Free;
  end;
end;

function TWUIDataBinder.Post: Boolean;
begin
  Result := False;
  var DS := FLink.DataSet;
  if (DS = nil) or not DS.Active then
    Exit;
  if not Validate then
    Exit;
  if not (DS.State in [dsEdit, dsInsert]) then
  begin
    // Edit relit l'enregistrement (RecordChanged) : la saisie des contrôles ne doit pas être écrasée
    FLoading := True;
    try
      DS.Edit;
    finally
      FLoading := False;
    end;
  end;
  var Errors := TWUIValidationErrors.Create;
  try
    UpdateFields(Errors);
    if Errors.Count = 0 then
      try
        FLoading := True;
        try
          DS.Post;
        finally
          FLoading := False;
        end;
      except
        on E: EAbort do
          Exit;   // UpdateData a déjà affiché les erreurs
        on E: Exception do
        begin
          // refus du jeu (contrainte, champ obligatoire…) : sur le contrôle du champ en cause
          var Target: TControl := nil;
          if (E is EDatabaseError) then
            for var I := 0 to FLinks.Count - 1 do
              if (FLinks[I].Field <> nil) and E.Message.Contains(FLinks[I].Field.DisplayName) then
                Target := FLinks[I].Control;
          Errors.Add(Target, E.Message);
        end;
      end;
    ShowErrors(Errors);
    Result := Errors.Count = 0;
  finally
    Errors.Free;
  end;
end;

procedure TWUIDataBinder.Cancel;
begin
  var DS := FLink.DataSet;
  if (DS <> nil) and (DS.State in [dsEdit, dsInsert]) then
    DS.Cancel;
  ClearErrors;
  Refresh;
end;

procedure TWUIDataBinder.ClearErrors;
begin
  for var I := 0 to FLinks.Count - 1 do
  begin
    var L := FLinks[I];
    if not L.FHasError or (L.Control = nil) then
      Continue;
    L.FHasError := False;
    if GetPropInfo(L.Control, 'BorderColor') <> nil then
      SetOrdProp(L.Control, 'BorderColor', clDefault);
    if GetPropInfo(L.Control, 'Description') <> nil then
      SetStrProp(L.Control, 'Description', L.FDescription);
  end;
  if FErrorInfoBar <> nil then
    FErrorInfoBar.Visible := False;
end;

procedure TWUIDataBinder.ShowErrors(AErrors: TWUIValidationErrors);
begin
  ClearErrors;
  if AErrors.Count = 0 then
    Exit;
  var Summary := TStringList.Create;
  try
    for var E in AErrors.List do
    begin
      Summary.Add(E.Value);
      if E.Key = nil then
        Continue;
      var L := FLinks.FindControl(E.Key);
      if L = nil then
        Continue;
      if not L.FHasError and (GetPropInfo(E.Key, 'Description') <> nil) then
        L.FDescription := GetStrProp(E.Key, 'Description');
      L.FHasError := True;
      if GetPropInfo(E.Key, 'BorderColor') <> nil then
        SetOrdProp(E.Key, 'BorderColor', FErrorColor);
      if GetPropInfo(E.Key, 'Description') <> nil then
        SetStrProp(E.Key, 'Description', E.Value);
    end;
    if FErrorInfoBar <> nil then
    begin
      FErrorInfoBar.Severity := isError;
      FErrorInfoBar.Title := XT(sErrorsTitle);
      FErrorInfoBar.Message := string.Join(' ; ', Summary.ToStringArray);
      FErrorInfoBar.Visible := True;
    end;
  finally
    Summary.Free;
  end;
end;

end.
