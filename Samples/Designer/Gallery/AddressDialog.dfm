object frmAddress: TfrmAddress
  Left = 0
  Top = 0
  Caption = 'New address'
  ClientHeight = 300
  ClientWidth = 420
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  CloseButtonText = 'Cancel'
  PrimaryButtonText = 'Save'
  OnPrimaryButtonClick = FormPrimaryButtonClick
  TextHeight = 15
  object edtStreet: TWUIEdit
    Left = 0
    Top = 0
    Width = 420
    Height = 60
    Anchors = [akLeft, akTop, akRight]
    Header = 'Street'
    TextHint = '12 Maple Street'
  end
  object edtZip: TWUIEdit
    Left = 0
    Top = 72
    Width = 120
    Height = 60
    Header = 'ZIP code'
  end
  object cbCity: TWUIComboBox
    Left = 136
    Top = 72
    Width = 284
    Height = 60
    Anchors = [akLeft, akTop, akRight]
    Header = 'City'
    Items.Strings = (
      'Boston'
      'Chicago'
      'Denver'
      'Houston'
      'New York'
      'Seattle')
    TextHint = 'Choose a city'
  end
  object chkMain: TWUICheckBox
    Left = 0
    Top = 148
    Width = 300
    Height = 32
    Caption = 'Primary address'
  end
  object ibError: TWUIInfoBar
    Left = 0
    Top = 196
    Width = 420
    Height = 80
    Anchors = [akLeft, akTop, akRight]
    Closable = False
    Message = 'Enter the street and choose a city.'
    Severity = isError
    Title = 'Incomplete address'
    Visible = False
  end
end