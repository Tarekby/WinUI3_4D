object frmControls: TfrmControls
  Left = 0
  Top = 0
  Caption = 'ControlsDemo'
  ClientHeight = 440
  ClientWidth = 640
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object lblTitle: TWUILabel
    AlignWithMargins = True
    Left = 24
    Top = 16
    Width = 592
    Height = 40
    Margins.Left = 24
    Margins.Top = 16
    Margins.Right = 24
    Margins.Bottom = 0
    Align = alTop
    Caption = 'Nouveaux contr'#244'les'
    TextStyle = tsTitle
  end
  object pnlForm: TWUIPanel
    AlignWithMargins = True
    Left = 24
    Top = 72
    Width = 592
    Height = 296
    Margins.Left = 24
    Margins.Top = 16
    Margins.Right = 24
    Margins.Bottom = 16
    Align = alClient
    object dtBirth: TWUIDatePicker
      Left = 16
      Top = 16
      Width = 200
      Height = 60
      Header = 'Date de naissance'
      TextHint = 'Choisir une date'
      OnChange = dtBirthChange
    end
    object nbQty: TWUINumberBox
      Left = 232
      Top = 16
      Width = 150
      Height = 60
      Value = 2.000000000000000000
      Min = 1.000000000000000000
      Max = 99.000000000000000000
      Header = 'Quantit'#233
      OnChange = AmountChange
    end
    object nbPrice: TWUINumberBox
      Left = 398
      Top = 16
      Width = 170
      Height = 60
      Value = 19.900000000000000000
      Increment = 0.500000000000000000
      Header = 'Prix unitaire ('#8364')'
      SpinButtons = sbCompact
      OnChange = AmountChange
    end
    object lblAge: TWUILabel
      Left = 16
      Top = 96
      Width = 360
      Height = 24
      Caption = 'lblAge'
    end
    object lblTotal: TWUILabel
      Left = 16
      Top = 128
      Width = 360
      Height = 24
      Caption = 'lblTotal'
      TextStyle = tsBodyStrong
    end
    object ring: TWUIProgressRing
      Left = 16
      Top = 176
      Width = 32
      Height = 32
      Active = False
    end
    object btnBusy: TWUIButton
      Left = 64
      Top = 176
      Width = 120
      Height = 32
      Caption = 'D'#233'marrer'
      OnClick = btnBusyClick
    end
    object lnkDoc: TWUIHyperlink
      Left = 8
      Top = 232
      Width = 240
      Height = 32
      Caption = 'Documentation WinUI 3'
      URL = 'https://learn.microsoft.com/windows/apps/winui/winui3/'
    end
  end
  object pnlBottom: TWUIPanel
    Left = 0
    Top = 384
    Width = 640
    Height = 56
    Align = alBottom
    PanelStyle = psNone
    object btnClose: TWUIButton
      AlignWithMargins = True
      Left = 516
      Top = 12
      Width = 100
      Height = 32
      Margins.Left = 0
      Margins.Top = 12
      Margins.Right = 24
      Margins.Bottom = 12
      Align = alRight
      Caption = 'Fermer'
      Accent = True
      OnClick = btnCloseClick
    end
  end
end
