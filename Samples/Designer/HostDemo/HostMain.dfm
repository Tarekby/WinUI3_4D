object frmHost: TfrmHost
  Left = 0
  Top = 0
  Caption = 'HostDemo - VCL + WinUI 3'
  ClientHeight = 480
  ClientWidth = 820
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object splitter: TSplitter
    Left = 300
    Top = 0
    Height = 461
  end
  object pnlVcl: TPanel
    Left = 0
    Top = 0
    Width = 300
    Height = 461
    Align = alLeft
    BevelOuter = bvNone
    Padding.Left = 12
    Padding.Top = 12
    Padding.Right = 12
    Padding.Bottom = 12
    TabOrder = 0
    object lblVcl: TLabel
      Left = 12
      Top = 12
      Width = 276
      Height = 15
      Align = alTop
      Caption = 'Contr'#244'les VCL'
    end
    object chkEnable: TCheckBox
      Left = 12
      Top = 36
      Width = 260
      Height = 17
      Caption = 'Activer le bouton WinUI "Envoyer"'
      Checked = True
      State = cbChecked
      TabOrder = 0
      OnClick = chkEnableClick
    end
    object edtVcl: TEdit
      Left = 12
      Top = 64
      Width = 180
      Height = 23
      TabOrder = 1
      Text = 'Jeanne Dupont'
    end
    object btnVcl: TButton
      Left = 198
      Top = 63
      Width = 90
      Height = 25
      Caption = 'Vers WinUI'
      TabOrder = 2
      OnClick = btnVclClick
    end
    object memLog: TMemo
      Left = 12
      Top = 100
      Width = 276
      Height = 349
      Anchors = [akLeft, akTop, akRight, akBottom]
      ScrollBars = ssVertical
      TabOrder = 3
    end
  end
  object host: TWUIHost
    Left = 303
    Top = 0
    Width = 517
    Height = 461
    Align = alClient
    Padding.Left = 24
    Padding.Top = 24
    Padding.Right = 24
    Padding.Bottom = 24
    TabOrder = 1
    object lblTitle: TWUILabel
      Left = 24
      Top = 24
      Width = 469
      Height = 36
      Align = alTop
      Caption = 'Zone WinUI 3'
      TextStyle = tsSubtitle
    end
    object edtName: TWUIEdit
      Left = 24
      Top = 72
      Width = 300
      Height = 60
      Header = 'Nom'
      TextHint = 'Votre nom'
      OnChange = edtNameChange
    end
    object cbCountry: TWUIComboBox
      Left = 24
      Top = 144
      Width = 300
      Height = 60
      Items.Strings = (
        'France'
        'Belgique'
        'Suisse'
        'Canada')
      ItemIndex = 0
      Header = 'Pays'
    end
    object tsNotify: TWUIToggleSwitch
      Left = 24
      Top = 216
      Width = 300
      Height = 60
      Header = 'Notifications'
      OnClick = tsNotifyClick
    end
    object rtNote: TWUIRating
      Left = 24
      Top = 288
      Width = 200
      Height = 32
      Caption = 'Votre avis'
      OnChange = rtNoteChange
    end
    object btnSend: TWUIButton
      Left = 24
      Top = 340
      Width = 120
      Height = 32
      Accent = True
      Caption = 'Envoyer'
      OnClick = btnSendClick
    end
  end
  object StatusBar: TStatusBar
    Left = 0
    Top = 461
    Width = 820
    Height = 19
    Panels = <>
    SimplePanel = True
  end
end