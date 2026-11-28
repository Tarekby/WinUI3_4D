object frmAddress: TfrmAddress
  Left = 0
  Top = 0
  Caption = 'Nouvelle adresse'
  ClientHeight = 300
  ClientWidth = 420
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  CloseButtonText = 'Annuler'
  PrimaryButtonText = 'Enregistrer'
  OnPrimaryButtonClick = FormPrimaryButtonClick
  TextHeight = 15
  object edtStreet: TWUIEdit
    Left = 0
    Top = 0
    Width = 420
    Height = 60
    Anchors = [akLeft, akTop, akRight]
    Header = 'Rue'
    TextHint = '12 rue des Lilas'
  end
  object edtZip: TWUIEdit
    Left = 0
    Top = 72
    Width = 120
    Height = 60
    Header = 'Code postal'
  end
  object cbCity: TWUIComboBox
    Left = 136
    Top = 72
    Width = 284
    Height = 60
    Anchors = [akLeft, akTop, akRight]
    Header = 'Ville'
    Items.Strings = (
      'Bordeaux'
      'Lille'
      'Lyon'
      'Marseille'
      'Nantes'
      'Paris')
    TextHint = 'Choisir une ville'
  end
  object chkMain: TWUICheckBox
    Left = 0
    Top = 148
    Width = 300
    Height = 32
    Caption = 'Adresse principale'
  end
  object ibError: TWUIInfoBar
    Left = 0
    Top = 196
    Width = 420
    Height = 80
    Anchors = [akLeft, akTop, akRight]
    Closable = False
    Message = 'Renseignez la rue et choisissez une ville.'
    Severity = isError
    Title = 'Adresse incompl'#232'te'
    Visible = False
  end
end