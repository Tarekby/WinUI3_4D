object frmStyles: TfrmStyles
  Left = 0
  Top = 0
  Caption = 'StyleDemo'
  ClientHeight = 680
  ClientWidth = 1320
  Color = 15987699
  Constraints.MinHeight = 520
  Constraints.MinWidth = 1180
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object pnlSide: TWUIPanel
    Left = 0
    Top = 0
    Width = 300
    Height = 680
    Align = alLeft
    object lblStyles: TWUILabel
      Left = 24
      Top = 20
      Width = 250
      Height = 36
      Caption = 'Styles'
      TextStyle = tsSubtitle
    end
    object cbStyle: TWUIComboBox
      Left = 24
      Top = 64
      Width = 250
      Height = 60
      Header = 'Style de l'#39'application'
      OnChange = cbStyleChange
    end
    object rbTheme: TWUIRadioButtons
      Left = 24
      Top = 140
      Width = 250
      Height = 140
      Header = 'Th'#232'me'
      Items.Strings = (
        'Syst'#232'me'
        'Clair'
        'Sombre')
      ItemIndex = 0
      OnChange = rbThemeChange
    end
    object btnLoad: TWUIButton
      Left = 24
      Top = 292
      Width = 250
      Height = 32
      Caption = 'Charger un style (.xaml)'#8230
      Glyph = 'OpenFile'
      OnClick = btnLoadClick
    end
    object lblInfo: TWUILabel
      Left = 24
      Top = 336
      Width = 250
      Height = 80
      TextColor = tcSecondary
      WordWrap = True
    end
    object cbScope: TWUIComboBox
      Left = 24
      Top = 424
      Width = 250
      Height = 60
      Header = 'Style du panneau Aper'#231'u'
      OnChange = cbScopeChange
    end
  end
  object pnlSample: TWUIPanel
    Left = 300
    Top = 0
    Width = 680
    Height = 680
    Align = alClient
    object lblSample: TWUILabel
      Left = 24
      Top = 20
      Width = 500
      Height = 36
      Caption = 'Aper'#231'u'
      TextStyle = tsSubtitle
    end
    object btnNormal: TWUIButton
      Left = 24
      Top = 72
      Width = 140
      Height = 32
      Caption = 'Bouton'
    end
    object btnAccent: TWUIButton
      Left = 176
      Top = 72
      Width = 140
      Height = 32
      Accent = True
      Caption = 'Accent'
    end
    object btnDisabled: TWUIButton
      Left = 328
      Top = 72
      Width = 140
      Height = 32
      Caption = 'D'#233'sactiv'#233
      Enabled = False
    end
    object edName: TWUIEdit
      Left = 24
      Top = 124
      Width = 292
      Height = 32
      Text = 'Texte saisi'
    end
    object cbCity: TWUIComboBox
      Left = 328
      Top = 124
      Width = 200
      Height = 32
      Items.Strings = (
        'Paris'
        'Lyon'
        'Nantes')
      ItemIndex = 0
    end
    object chkOption: TWUICheckBox
      Left = 24
      Top = 176
      Width = 200
      Height = 32
      Caption = 'Case coch'#233'e'
      Checked = True
    end
    object tsWifi: TWUIToggleSwitch
      Left = 328
      Top = 172
      Width = 200
      Height = 40
      Checked = True
    end
    object sldVolume: TWUISlider
      Left = 24
      Top = 228
      Width = 292
      Height = 32
      Position = 40
    end
    object pbLoad: TWUIProgressBar
      Left = 328
      Top = 240
      Width = 200
      Height = 8
      Position = 60
    end
    object lstItems: TWUIListBox
      Left = 24
      Top = 280
      Width = 292
      Height = 160
      Items.Strings = (
        'Premier '#233'l'#233'ment'
        'Deuxi'#232'me '#233'l'#233'ment (s'#233'lectionn'#233')'
        'Troisi'#232'me '#233'l'#233'ment')
      ItemIndex = 1
    end
    object ibInfo: TWUIInfoBar
      Left = 328
      Top = 280
      Width = 300
      Height = 72
      Message = 'Les couleurs viennent du style.'
      Title = 'Information'
    end
    object ibWarning: TWUIInfoBar
      Left = 328
      Top = 368
      Width = 300
      Height = 72
      Message = 'Survol, appui et focus restent natifs.'
      Severity = isWarning
      Title = 'Attention'
    end
  end
  object pnlGen: TWUIPanel
    Left = 980
    Top = 0
    Width = 340
    Height = 680
    Align = alRight
    object pnlGenBody: TWUIPanel
      Left = 0
      Top = 0
      Width = 340
      Height = 616
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
    object lblGen: TWUILabel
      Left = 24
      Top = 20
      Width = 290
      Height = 36
      Caption = 'G'#233'n'#233'rateur'
      TextStyle = tsSubtitle
    end
    object rbColor: TWUIRadioButtons
      Left = 24
      Top = 64
      Width = 290
      Height = 64
      Columns = 2
      Header = 'Couleur modifi'#233'e'
      Items.Strings = (
        'Accent'
        'Teinte des fonds')
      ItemIndex = 0
      OnChange = rbColorChange
    end
    object cpColor: TWUIColorPicker
      Left = 24
      Top = 136
      Width = 290
      Height = 390
      ChannelInputVisible = False
      SpectrumShape = cssRing
      OnChange = cpColorChange
    end
    object sldTint: TWUISlider
      Left = 24
      Top = 536
      Width = 140
      Height = 60
      Header = 'Intensit'#233' de la teinte'
      Max = 60
      Position = 22
      OnChange = SeedChange
    end
    object sldDepth: TWUISlider
      Left = 174
      Top = 536
      Width = 140
      Height = 60
      Header = 'Profondeur (clair)'
      Position = 60
      OnChange = SeedChange
    end
    object nbRadius: TWUINumberBox
      Left = 24
      Top = 604
      Width = 130
      Height = 60
      Header = 'Arrondi'
      Max = 16.000000000000000000
      Value = 4.000000000000000000
      OnChange = SeedChange
    end
    object cbFont: TWUIComboBox
      Left = 166
      Top = 604
      Width = 148
      Height = 60
      Header = 'Police'
      Items.Strings = (
        '(Fluent)'
        'Segoe UI'
        'Georgia'
        'Cascadia Code'
        'Bahnschrift')
      ItemIndex = 0
      OnChange = SeedChange
    end
    object chkTintText: TWUICheckBox
      Left = 24
      Top = 674
      Width = 290
      Height = 32
      Caption = 'Teinter aussi le texte'
      OnClick = SeedChange
    end
    object ibContrast: TWUIInfoBar
      Left = 24
      Top = 712
      Width = 290
      Height = 72
      Severity = isWarning
      Title = 'Contraste'
      Visible = False
    end
    end
    object pnlGenFooter: TWUIPanel
      Left = 0
      Top = 616
      Width = 340
      Height = 64
      Align = alBottom
      PanelStyle = psNone
    object btnSave: TWUIButton
      Left = 24
      Top = 16
      Width = 290
      Height = 32
      Caption = 'Enregistrer le style (.xaml)'#8230
      Glyph = 'Save'
      OnClick = btnSaveClick
    end
    end
  end
  object odStyle: TWUIFileOpenPicker
    CommitButtonText = 'Charger'
    FileTypeFilter.Strings = (
      '.xaml')
    Left = 40
    Top = 600
  end
  object sdStyle: TWUIFileSavePicker
    CommitButtonText = 'Enregistrer'
    DefaultFileExtension = '.xaml'
    FileTypeChoices.Strings = (
      'Style XAML=.xaml')
    Left = 120
    Top = 600
  end
end
