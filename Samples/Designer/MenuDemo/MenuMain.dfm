object frmMenu: TfrmMenu
  Left = 0
  Top = 0
  Caption = 'MenuDemo'
  ClientHeight = 380
  ClientWidth = 600
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Menu = MainMenu1
  Position = poScreenCenter
  TextHeight = 15
  object memText: TWUIMemo
    AlignWithMargins = True
    Left = 16
    Top = 12
    Width = 568
    Height = 324
    Margins.Left = 16
    Margins.Top = 12
    Margins.Right = 16
    Margins.Bottom = 8
    Align = alClient
    PopupMenu = PopupMenu1
    TextHint = 'Tapez du texte, ou clic droit pour le menu contextuel'
    OnChange = memTextChange
  end
  object lblStatus: TWUILabel
    AlignWithMargins = True
    Left = 16
    Top = 344
    Width = 568
    Height = 24
    Margins.Left = 16
    Margins.Top = 0
    Margins.Right = 16
    Margins.Bottom = 12
    Align = alBottom
    Caption = 'Pr'#234't'
  end
  object MainMenu1: TWUIMainMenu
    Left = 480
    Top = 40
    object mnuFile: TMenuItem
      Caption = '&Fichier'
      object mnuNew: TMenuItem
        Caption = '&Nouveau'
        ImageName = 'Document'
        ShortCut = 16462
        OnClick = mnuNewClick
      end
      object mnuInsertDate: TMenuItem
        Caption = 'Ins'#233'rer la &date'
        ImageName = 'Calendar'
        ShortCut = 116
        OnClick = mnuInsertDateClick
      end
      object mnuRecent: TMenuItem
        Caption = 'Documents &r'#233'cents'
        ImageName = 'Clock'
        object mnuRecentEmpty: TMenuItem
          Caption = '(aucun)'
          Enabled = False
        end
      end
      object mnuClearRecent: TMenuItem
        Caption = '&Vider les r'#233'cents'
        ImageName = 'Delete'
        OnClick = mnuClearRecentClick
      end
      object N1: TMenuItem
        Caption = '-'
      end
      object mnuQuit: TMenuItem
        Caption = '&Quitter'
        ImageName = 'Cancel'
        ShortCut = 16465
        OnClick = mnuQuitClick
      end
    end
    object mnuView: TMenuItem
      Caption = '&Affichage'
      object mnuAddPopup: TMenuItem
        Caption = 'Ajouter au menu &contextuel'
        ImageName = 'Add'
        OnClick = mnuAddPopupClick
      end
      object mnuDark: TMenuItem
        AutoCheck = True
        Caption = 'Th'#232'me &sombre'
        ShortCut = 16452
        OnClick = mnuDarkClick
      end
      object mnuStatus: TMenuItem
        AutoCheck = True
        Caption = 'Barre d'#39#233'&tat'
        Checked = True
        OnClick = mnuStatusClick
      end
      object mnuSize: TMenuItem
        Caption = 'Ta&ille du texte'
        ImageName = 'FontSize'
        object mnuSmall: TMenuItem
          AutoCheck = True
          Caption = '&Petite'
          GroupIndex = 1
          RadioItem = True
          OnClick = SizeClick
        end
        object mnuNormal: TMenuItem
          AutoCheck = True
          Caption = '&Normale'
          Checked = True
          GroupIndex = 1
          RadioItem = True
          OnClick = SizeClick
        end
        object mnuLarge: TMenuItem
          AutoCheck = True
          Caption = '&Grande'
          GroupIndex = 1
          RadioItem = True
          OnClick = SizeClick
        end
      end
    end
    object mnuHelp: TMenuItem
      Caption = '&Aide'
      object mnuAbout: TMenuItem
        Caption = '&A propos...'
        ImageName = 'Help'
        ShortCut = 112
        OnClick = mnuAboutClick
      end
    end
  end
  object PopupMenu1: TWUIPopupMenu
    Left = 480
    Top = 104
    object popUpper: TMenuItem
      Caption = 'Tout en &majuscules'
      ImageName = 'FontIncrease'
      OnClick = popUpperClick
    end
    object popLower: TMenuItem
      Caption = 'Tout en m&inuscules'
      ImageName = 'FontDecrease'
      OnClick = popLowerClick
    end
    object N2: TMenuItem
      Caption = '-'
    end
    object popClear: TMenuItem
      Caption = '&Effacer'
      ImageName = 'Clear'
      OnClick = popClearClick
    end
  end
end
