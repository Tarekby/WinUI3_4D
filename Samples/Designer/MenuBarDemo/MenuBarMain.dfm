object frmMenuBar: TfrmMenuBar
  Left = 0
  Top = 0
  Caption = 'MenuBarDemo'
  ClientHeight = 400
  ClientWidth = 600
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object mbMain: TWUIMenuBar
    Left = 0
    Top = 0
    Width = 600
    Height = 40
    Items = <
      item
        Caption = '&Fichier'
      end
      item
        Caption = '&Nouveau'
        Glyph = 'Document'
        Level = 1
        ShortCut = 16462
        OnClick = mbMainItems1Click
      end
      item
        Caption = 'Ins'#233'rer la &date'
        Glyph = 'Calendar'
        Level = 1
        ShortCut = 116
        OnClick = mbMainItems2Click
      end
      item
        Caption = 'Documents &r'#233'cents'
        Glyph = 'Clock'
        Level = 1
      end
      item
        Caption = '(aucun)'
        Enabled = False
        Level = 2
      end
      item
        Caption = '&Vider les r'#233'cents'
        Glyph = 'Delete'
        Level = 1
        OnClick = mbMainItems5Click
      end
      item
        Kind = mkSeparator
        Level = 1
      end
      item
        Caption = '&Quitter'
        Glyph = 'Cancel'
        Level = 1
        ShortCut = 16465
        OnClick = mbMainItems7Click
      end
      item
        Caption = '&Affichage'
      end
      item
        Caption = 'Th'#232'me &sombre'
        Kind = mkCheck
        Level = 1
        ShortCut = 16452
        OnClick = mbMainItems9Click
      end
      item
        Caption = 'Barre d'#39#233'&tat'
        Checked = True
        Kind = mkCheck
        Level = 1
        OnClick = mbMainItems10Click
      end
      item
        Caption = 'Ta&ille du texte'
        Glyph = 'FontSize'
        Level = 1
      end
      item
        Caption = '&Petite'
        Kind = mkRadio
        Level = 2
        OnClick = SizeClick
      end
      item
        Caption = '&Normale'
        Checked = True
        Kind = mkRadio
        Level = 2
        OnClick = SizeClick
      end
      item
        Caption = '&Grande'
        Kind = mkRadio
        Level = 2
        OnClick = SizeClick
      end
      item
        Caption = '&Aide'
      end
      item
        Caption = '&'#192' propos...'
        Glyph = 'Help'
        Level = 1
        ShortCut = 112
        OnClick = mbMainItems16Click
      end
      >
  end
  object memText: TWUIMemo
    AlignWithMargins = True
    Left = 16
    Top = 52
    Width = 568
    Height = 300
    Margins.Left = 16
    Margins.Top = 12
    Margins.Right = 16
    Margins.Bottom = 8
    Align = alClient
    ContextMenu = cmText
    TextHint = 'Tapez du texte, ou clic droit pour le menu contextuel'
    OnChange = memTextChange
  end
  object lblStatus: TWUILabel
    AlignWithMargins = True
    Left = 16
    Top = 360
    Width = 568
    Height = 24
    Margins.Left = 16
    Margins.Top = 0
    Margins.Right = 16
    Margins.Bottom = 16
    Align = alBottom
    Caption = 'Pr'#234't'
  end
  object cmText: TWUIContextMenu
    Items = <
      item
        Caption = 'Tout en &majuscules'
        Glyph = 'FontIncrease'
        OnClick = cmTextItems0Click
      end
      item
        Caption = 'Tout en m&inuscules'
        Glyph = 'FontDecrease'
        OnClick = cmTextItems1Click
      end
      item
        Kind = mkSeparator
      end
      item
        Action = actClear
        Glyph = 'Clear'
      end
      >
    OnPopup = cmTextPopup
    Left = 480
    Top = 120
  end
  object ActionList1: TActionList
    Left = 480
    Top = 180
    object actClear: TAction
      Caption = '&Effacer'
      Hint = 'Effacer le texte'
      OnExecute = actClearExecute
      OnUpdate = actClearUpdate
    end
  end
end
