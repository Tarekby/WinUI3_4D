object frmMain: TfrmMain
  Left = 0
  Top = 0
  Caption = 'WinUI for Delphi - D'#233'mo'
  ClientHeight = 560
  ClientWidth = 820
  Color = clWhite
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object lblTitle: TWUILabel
    Left = 24
    Top = 16
    Width = 500
    Height = 40
    Caption = 'Titre'
    TextStyle = tsTitle
  end
  object InfoBar1: TWUIInfoBar
    Left = 24
    Top = 64
    Width = 772
    Height = 52
    Anchors = [akLeft, akTop, akRight]
    Message = 'Remplissez le formulaire puis cliquez sur OK.'
    Title = 'Bienvenue'
  end
  object pnlForm: TWUIPanel
    Left = 24
    Top = 128
    Width = 520
    Height = 348
    Anchors = [akLeft, akTop, akBottom]
    object edtNom: TWUIEdit
      Left = 16
      Top = 12
      Width = 236
      Height = 60
      Header = 'Nom'
      TextHint = 'Votre nom'
      OnChange = edtNomChange
    end
    object edtPassword: TWUIPasswordEdit
      Left = 268
      Top = 12
      Width = 236
      Height = 60
      Header = 'Mot de passe'
    end
    object cbPays: TWUIComboBox
      Left = 16
      Top = 84
      Width = 236
      Height = 60
      Header = 'Pays'
      ItemIndex = 0
      Items.Strings = (
        'France'
        'Belgique'
        'Suisse'
        'Canada')
      OnChange = cbPaysChange
    end
    object chkNews: TWUICheckBox
      Left = 268
      Top = 112
      Width = 236
      Height = 32
      Caption = 'Recevoir la newsletter'
      OnClick = chkNewsClick
    end
    object tsDark: TWUIToggleSwitch
      Left = 16
      Top = 156
      Width = 236
      Height = 60
      Header = 'Th'#232'me sombre'
      OnClick = tsDarkClick
    end
    object sldVolume: TWUISlider
      Left = 268
      Top = 156
      Width = 236
      Height = 60
      Header = 'Volume'
      Position = 40
      OnChange = sldVolumeChange
    end
    object pbVolume: TWUIProgressBar
      Left = 268
      Top = 228
      Width = 236
      Height = 8
      Position = 40
    end
    object btnAjouter: TWUIButton
      Left = 16
      Top = 240
      Width = 236
      Height = 32
      Caption = 'Ajouter un bouton'
      OnClick = btnAjouterClick
    end
  end
  object lstLog: TWUIListBox
    Left = 560
    Top = 128
    Width = 236
    Height = 348
    Anchors = [akLeft, akTop, akRight, akBottom]
  end
  object btnOK: TWUIButton
    Left = 676
    Top = 500
    Width = 120
    Height = 32
    Anchors = [akRight, akBottom]
    Accent = True
    Caption = 'OK'
    Enabled = False
    OnClick = btnOKClick
  end
end
