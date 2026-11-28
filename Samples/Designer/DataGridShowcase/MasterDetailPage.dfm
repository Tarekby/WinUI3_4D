object MasterDetailPage: TMasterDetailPage
  Left = 0
  Top = 0
  Width = 1000
  Height = 760
  Color = 15987699
  ParentBackground = False
  ParentColor = False
  TabOrder = 0
  CacheMode = pcRequired
  object lblTitle: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 24
    Width = 936
    Height = 40
    Margins.Left = 32
    Margins.Top = 24
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alTop
    Caption = 'Ma'#238'tre-d'#233'tail'
    TextStyle = tsTitle
  end
  object lblHelp: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 68
    Width = 936
    Height = 24
    Margins.Left = 32
    Margins.Top = 4
    Margins.Right = 32
    Margins.Bottom = 8
    Align = alTop
    Caption = 'Deux TFDMemTable reli'#233's par MasterSource. Choisir une commande affiche ses lignes.'
    TextColor = tcSecondary
    WordWrap = True
  end
  object gridCommandes: TWUIDataGrid
    AlignWithMargins = True
    Left = 32
    Top = 100
    Width = 936
    Height = 320
    Margins.Left = 32
    Margins.Top = 0
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alTop
    ColumnResize = True
    Columns = <
      item
        FieldName = 'NumCommande'
        Width = 160
      end
      item
        FieldName = 'Client'
        Width = 0
      end
      item
        FieldName = 'Canal'
        Width = 130
      end
      item
        FieldName = 'Statut'
        Width = 140
      end
      item
        FieldName = 'Montant'
        Width = 120
        Alignment = taRightJustify
      end>
    DataSource = dsCommandes
    OnChange = gridCommandesChange
  end
  object lblDetail: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 436
    Width = 936
    Height = 24
    Margins.Left = 32
    Margins.Top = 16
    Margins.Right = 32
    Margins.Bottom = 4
    Align = alTop
    Caption = 'Lignes de la commande (colonnes automatiques)'
    TextStyle = tsBodyStrong
  end
  object lblStatus: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 716
    Width = 936
    Height = 24
    Margins.Left = 32
    Margins.Top = 8
    Margins.Right = 32
    Margins.Bottom = 16
    Align = alBottom
    Caption = ''
    TextStyle = tsCaption
  end
  object gridLignes: TWUIDataGrid
    AlignWithMargins = True
    Left = 32
    Top = 464
    Width = 936
    Height = 244
    Margins.Left = 32
    Margins.Top = 0
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alClient
    ColumnResize = True
    Columns = <>
    DataSource = dsLignes
  end
  object dsCommandes: TDataSource
    Left = 880
    Top = 24
  end
  object dsLignes: TDataSource
    Left = 920
    Top = 24
  end
end
