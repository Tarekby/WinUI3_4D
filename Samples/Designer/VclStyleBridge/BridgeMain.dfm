object frmBridge: TfrmBridge
  Left = 0
  Top = 0
  Caption = 'Pont des styles VCL vers WinUI'
  ClientHeight = 560
  ClientWidth = 940
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object pnlVcl: TPanel
    Left = 0
    Top = 0
    Width = 360
    Height = 541
    Align = alLeft
    BevelOuter = bvNone
    TabOrder = 0
    object lblVcl: TLabel
      Left = 20
      Top = 16
      Width = 106
      Height = 21
      Caption = 'Contr'#244'les VCL'
      Transparent = True
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -16
      Font.Name = 'Segoe UI'
      Font.Style = [fsBold]
      ParentFont = False
    end
    object lblStyle: TLabel
      Left = 20
      Top = 52
      Width = 49
      Height = 15
      Caption = 'Style VCL'
      Transparent = True
    end
    object cbVclStyle: TComboBox
      Left = 20
      Top = 72
      Width = 320
      Height = 23
      Style = csDropDownList
      DropDownCount = 20
      TabOrder = 0
      OnChange = cbVclStyleChange
    end
    object edtVcl: TEdit
      Left = 20
      Top = 116
      Width = 200
      Height = 23
      TabOrder = 1
      Text = 'Texte VCL'
    end
    object btnVcl: TButton
      Left = 232
      Top = 114
      Width = 108
      Height = 27
      Caption = 'Bouton VCL'
      TabOrder = 2
    end
    object chkVcl: TCheckBox
      Left = 20
      Top = 156
      Width = 200
      Height = 19
      Caption = 'Case VCL'
      Checked = True
      State = cbChecked
      TabOrder = 3
    end
    object rbOne: TRadioButton
      Left = 20
      Top = 184
      Width = 140
      Height = 19
      Caption = 'Option 1'
      Checked = True
      TabOrder = 4
      TabStop = True
    end
    object rbTwo: TRadioButton
      Left = 168
      Top = 184
      Width = 140
      Height = 19
      Caption = 'Option 2'
      TabOrder = 5
    end
    object lstVcl: TListBox
      Left = 20
      Top = 216
      Width = 320
      Height = 120
      ItemHeight = 15
      Items.Strings = (
        'Premier '#233'l'#233'ment'
        'Deuxi'#232'me '#233'l'#233'ment'
        'Troisi'#232'me '#233'l'#233'ment')
      TabOrder = 6
    end
    object tbVcl: TTrackBar
      Left = 14
      Top = 348
      Width = 330
      Height = 32
      Max = 100
      Position = 40
      TabOrder = 7
    end
    object pbVcl: TProgressBar
      Left = 20
      Top = 392
      Width = 320
      Height = 16
      Position = 60
      TabOrder = 8
    end
  end
  object host: TWUIHost
    Left = 360
    Top = 0
    Width = 580
    Height = 541
    Align = alClient
    TabOrder = 1
    object lblWinUI: TWUILabel
      Left = 24
      Top = 16
      Width = 400
      Height = 36
      Caption = 'Zone WinUI 3 (TWUIHost)'
      TextStyle = tsSubtitle
    end
    object btnNormal: TWUIButton
      Left = 24
      Top = 68
      Width = 140
      Height = 32
      Caption = 'Bouton'
    end
    object btnAccent: TWUIButton
      Left = 176
      Top = 68
      Width = 140
      Height = 32
      Accent = True
      Caption = 'Accent'
    end
    object edName: TWUIEdit
      Left = 24
      Top = 116
      Width = 292
      Height = 32
      Text = 'Texte saisi'
    end
    object cbCity: TWUIComboBox
      Left = 328
      Top = 116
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
      Top = 164
      Width = 200
      Height = 32
      Caption = 'Case coch'#233'e'
      Checked = True
    end
    object tsWifi: TWUIToggleSwitch
      Left = 328
      Top = 160
      Width = 200
      Height = 40
      Checked = True
    end
    object sldVolume: TWUISlider
      Left = 24
      Top = 212
      Width = 292
      Height = 32
      Position = 40
    end
    object lstItems: TWUIListBox
      Left = 24
      Top = 260
      Width = 292
      Height = 150
      Items.Strings = (
        'Premier '#233'l'#233'ment'
        'Deuxi'#232'me '#233'l'#233'ment (s'#233'lectionn'#233')'
        'Troisi'#232'me '#233'l'#233'ment')
      ItemIndex = 1
    end
    object ibInfo: TWUIInfoBar
      Left = 328
      Top = 260
      Width = 230
      Height = 96
      Message = 'Style WinUI accord'#233' au style VCL.'
      Title = 'Pont VCL'
    end
  end
  object StatusBar: TStatusBar
    Left = 0
    Top = 541
    Width = 940
    Height = 19
    Panels = <>
    SimplePanel = True
  end
end
