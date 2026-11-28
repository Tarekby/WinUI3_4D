object CustomerPage: TCustomerPage
  Left = 0
  Top = 0
  Width = 720
  Height = 600
  Color = 15987699
  ParentBackground = False
  ParentColor = False
  TabOrder = 0
  OnNavigatedTo = WinUIPageNavigatedTo
  OnNavigatingFrom = WinUIPageNavigatingFrom
  object lblName: TWUILabel
    Left = 32
    Top = 24
    Width = 656
    Height = 40
    Anchors = [akLeft, akTop, akRight]
    Caption = 'Client'
    TextStyle = tsTitle
  end
  object lblParam: TWUILabel
    Left = 32
    Top = 68
    Width = 656
    Height = 24
    Anchors = [akLeft, akTop, akRight]
    Caption = 'Param'#232'tre'
    TextColor = tcSecondary
  end
  object edtNote: TWUIEdit
    Left = 32
    Top = 108
    Width = 400
    Height = 60
    Header = 'Note'
  end
  object chkDirty: TWUICheckBox
    Left = 32
    Top = 184
    Width = 480
    Height = 32
    Caption = 'Modifications non enregistr'#233'es (la page refuse d'#39#234'tre quitt'#233'e)'
  end
  object ibBlocked: TWUIInfoBar
    Left = 32
    Top = 228
    Width = 656
    Height = 56
    Anchors = [akLeft, akTop, akRight]
    Message = 'D'#233'cochez la case pour pouvoir quitter la page.'
    Severity = isWarning
    Title = 'Navigation annul'#233'e'
    Visible = False
  end
  object btnBack: TWUIButton
    Left = 32
    Top = 300
    Width = 120
    Height = 32
    Caption = 'Retour'
    Glyph = 'Back'
    OnClick = btnBackClick
  end
end
