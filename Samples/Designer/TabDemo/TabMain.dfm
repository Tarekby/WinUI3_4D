object frmTabs: TfrmTabs
  Left = 0
  Top = 0
  Caption = 'TabDemo - Pr'#233'f'#233'rences'
  ClientHeight = 420
  ClientWidth = 560
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object pgcMain: TWUIPageControl
    AlignWithMargins = True
    Left = 16
    Top = 12
    Width = 528
    Height = 352
    Margins.Left = 16
    Margins.Top = 12
    Margins.Right = 16
    Margins.Bottom = 0
    Align = alClient
    ActivePage = tabGeneral
    OnChange = pgcMainChange
    OnChanging = pgcMainChanging
    object tabGeneral: TWUITabSheet
      Left = 0
      Top = 40
      Width = 528
      Height = 312
      Caption = 'G'#233'n'#233'ral'
      Icon = 'Home'
      object edtName: TWUIEdit
        Left = 16
        Top = 16
        Width = 320
        Height = 60
        Header = 'Nom de l'#39'utilisateur'
        TextHint = 'Pr'#233'nom Nom'
      end
      object chkStartup: TWUICheckBox
        Left = 16
        Top = 92
        Width = 320
        Height = 32
        Caption = 'D'#233'marrer avec Windows'
      end
      object chkLock: TWUICheckBox
        Left = 16
        Top = 128
        Width = 320
        Height = 32
        Caption = 'Bloquer le changement d'#39'onglet (OnChanging)'
      end
    end
    object tabLook: TWUITabSheet
      Left = 0
      Top = 40
      Width = 528
      Height = 312
      Caption = 'Apparence'
      Icon = 'Font'
      object tglDark: TWUIToggleSwitch
        Left = 16
        Top = 16
        Width = 240
        Height = 60
        Header = 'Th'#232'me sombre'
        OnClick = tglDarkClick
      end
      object sldSize: TWUISlider
        Left = 16
        Top = 92
        Width = 320
        Height = 60
        Max = 40
        Min = 10
        Position = 14
        Header = 'Taille du texte'
      end
    end
    object tabAdvanced: TWUITabSheet
      Left = 0
      Top = 40
      Width = 528
      Height = 312
      Caption = 'Avanc'#233
      Icon = 'Repair'
      object infAdvanced: TWUIInfoBar
        AlignWithMargins = True
        Left = 16
        Top = 16
        Width = 496
        Height = 52
        Margins.Left = 16
        Margins.Top = 16
        Margins.Right = 16
        Margins.Bottom = 0
        Align = alTop
        Closable = False
        Message = 'Les onglets peuvent aussi '#234'tre cr'#233#233's par code.'
        Title = 'Astuce'
      end
      object btnAddTab: TWUIButton
        Left = 16
        Top = 88
        Width = 180
        Height = 32
        Caption = 'Ajouter un onglet'
        OnClick = btnAddTabClick
      end
      object btnRemoveTab: TWUIButton
        Left = 208
        Top = 88
        Width = 220
        Height = 32
        Caption = 'Supprimer le dernier onglet'
        OnClick = btnRemoveTabClick
      end
    end
  end
  object pnlBottom: TWUIPanel
    Left = 0
    Top = 364
    Width = 560
    Height = 56
    Align = alBottom
    PanelStyle = psNone
    object lblStatus: TWUILabel
      Left = 16
      Top = 18
      Width = 300
      Height = 20
      Caption = 'lblStatus'
    end
    object btnPrev: TWUIButton
      Left = 336
      Top = 12
      Width = 100
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Pr'#233'c'#233'dent'
      OnClick = btnPrevClick
    end
    object btnNext: TWUIButton
      Left = 444
      Top = 12
      Width = 100
      Height = 32
      Anchors = [akTop, akRight]
      Accent = True
      Caption = 'Suivant'
      OnClick = btnNextClick
    end
  end
end
