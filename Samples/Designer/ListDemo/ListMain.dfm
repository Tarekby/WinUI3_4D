object frmList: TfrmList
  Left = 0
  Top = 0
  Caption = 'ListDemo'
  ClientHeight = 480
  ClientWidth = 720
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object tvFolders: TWUITreeView
    AlignWithMargins = True
    Left = 16
    Top = 16
    Width = 240
    Height = 392
    Margins.Left = 16
    Margins.Top = 16
    Margins.Right = 0
    Margins.Bottom = 16
    Align = alLeft
    Items = <
      item
        Caption = 'Documents'
        Expanded = True
        Icon = 'Folder'
        Nodes = <
          item
            Caption = 'Factures'
            Icon = 'Folder'
            Nodes = <
              item
                Caption = '2025'
                Icon = 'Document'
              end
              item
                Caption = '2026'
                Icon = 'Document'
              end>
          end
          item
            Caption = 'Contrats'
            Icon = 'Folder'
          end>
      end
      item
        Caption = 'Images'
        Icon = 'Pictures'
      end
      item
        Caption = 'Musique'
        Icon = 'Audio'
      end>
    OnChange = tvFoldersChange
    OnItemClick = tvFoldersItemClick
  end
  object lvContacts: TWUIListView
    AlignWithMargins = True
    Left = 272
    Top = 16
    Width = 432
    Height = 392
    Margins.Left = 16
    Margins.Top = 16
    Margins.Right = 16
    Margins.Bottom = 16
    Align = alClient
    Items = <
      item
        Caption = 'Alice Martin'
        Description = 'alice.martin@exemple.fr'
        Icon = 'Contact'
      end
      item
        Caption = 'Bruno Petit'
        Description = 'bruno.petit@exemple.fr'
        Icon = 'Contact'
      end
      item
        Caption = 'Chlo'#233' Durand'
        Description = 'chloe.durand@exemple.fr'
        Icon = 'Contact'
      end
      item
        Caption = 'David Leroy'
        Description = 'david.leroy@exemple.fr'
        Icon = 'Contact'
      end>
    Header = 'Contacts'
    OnChange = lvContactsChange
    OnDblClick = lvContactsDblClick
  end
  object pnlBottom: TWUIPanel
    Left = 0
    Top = 424
    Width = 720
    Height = 56
    Align = alBottom
    PanelStyle = psNone
    object lblInfo: TWUILabel
      Left = 16
      Top = 18
      Width = 240
      Height = 20
      Caption = 'lblInfo'
    end
    object chkMulti: TWUICheckBox
      Left = 264
      Top = 12
      Width = 132
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Cases '#224' cocher'
      OnClick = chkMultiClick
    end
    object btnAdd: TWUIButton
      Left = 404
      Top = 12
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Ajouter'
      OnClick = btnAddClick
    end
    object btnRename: TWUIButton
      Left = 508
      Top = 12
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Renommer'
      OnClick = btnRenameClick
    end
    object btnDelete: TWUIButton
      Left = 612
      Top = 12
      Width = 92
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Supprimer'
      OnClick = btnDeleteClick
    end
  end
end
