object frmCommands: TfrmCommands
  Left = 0
  Top = 0
  Caption = 'CommandDemo'
  ClientHeight = 420
  ClientWidth = 760
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object cbMain: TWUICommandBar
    Left = 0
    Top = 0
    Width = 760
    Height = 48
    Align = alTop
    CommandsAlign = caLeft
    Items = <
      item
        Action = actNew
        Icon = 'Add'
      end
      item
        Caption = 'Ouvrir'
        Icon = 'OpenFile'
        ShortCut = 16463
        OnClick = cbMainItems1Click
      end
      item
        Action = actSave
        Icon = 'Save'
      end
      item
        Kind = ckSeparator
      end
      item
        Action = actBold
        Icon = 'Bold'
        Kind = ckToggle
      end
      item
        Caption = 'Italique'
        Hint = 'Italique (sans action)'
        Icon = 'Italic'
        Kind = ckToggle
        ShortCut = 16457
        OnClick = cbMainItems5Click
      end
      item
        Kind = ckSeparator
      end
      item
        Caption = 'Supprimer'
        Icon = 'Delete'
        OnClick = cbMainItems7Click
      end
      item
        Caption = 'Ic'#244'nes seules'
        Kind = ckToggle
        Placement = cpSecondary
        OnClick = cbMainItems8Click
      end
      item
        Caption = 'D'#233'bordement dynamique'
        Checked = True
        Kind = ckToggle
        Placement = cpSecondary
        OnClick = cbMainOverflowClick
      end
      item
        Caption = 'Ajouter une commande'
        Icon = 'Add'
        Placement = cpSecondary
        OnClick = cbMainItems9Click
      end
      item
        Caption = #192' propos'
        Icon = 'Help'
        Placement = cpSecondary
        OnClick = cbMainItems10Click
      end>
    OnItemClick = cbMainItemClick
  end
  object memText: TWUIMemo
    AlignWithMargins = True
    Left = 16
    Top = 56
    Width = 728
    Height = 292
    Margins.Left = 16
    Margins.Top = 8
    Margins.Right = 16
    Margins.Bottom = 16
    Align = alClient
    OnChange = memTextChange
  end
  object pnlBottom: TWUIPanel
    Left = 0
    Top = 364
    Width = 760
    Height = 56
    Align = alBottom
    PanelStyle = psNone
    object lblStatus: TWUILabel
      Left = 16
      Top = 18
      Width = 400
      Height = 20
      Caption = 'lblStatus'
    end
    object btnSave: TWUIButton
      Left = 616
      Top = 12
      Width = 128
      Height = 32
      Action = actSave
      Anchors = [akTop, akRight]
      Accent = True
    end
  end
  object ActionList1: TActionList
    Left = 560
    Top = 200
    object actNew: TAction
      Caption = 'Nouveau'
      Hint = 'Nouveau document (Ctrl+N)'
      ShortCut = 16462
      OnExecute = actNewExecute
    end
    object actSave: TAction
      Caption = 'Enregistrer'
      Hint = 'Enregistrer (Ctrl+S)'
      ShortCut = 16467
      OnExecute = actSaveExecute
      OnUpdate = actSaveUpdate
    end
    object actBold: TAction
      AutoCheck = True
      Caption = 'Gras'
      ShortCut = 16450
      OnExecute = actBoldExecute
    end
  end
end
