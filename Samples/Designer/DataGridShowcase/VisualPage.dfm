object VisualPage: TVisualPage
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
    Caption = 'Images, barres et texte long'
    TextStyle = tsTitle
  end
  object lblHelp: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 68
    Width = 936
    Height = 40
    Margins.Left = 32
    Margins.Top = 4
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alTop
    Caption = 'Barre de couleur (statut) et ic'#244'ne (canal de vente) fournies par OnGetCellImage, avec leur infobulle. Le commentaire passe sur deux lignes avec TextLines = 2.'
    TextColor = tcSecondary
    WordWrap = True
  end
  object pnlOptions: TWUIPanel
    AlignWithMargins = True
    Left = 32
    Top = 116
    Width = 936
    Height = 72
    Margins.Left = 32
    Margins.Top = 8
    Margins.Right = 32
    Margins.Bottom = 8
    Align = alTop
    object tsTwoLines: TWUIToggleSwitch
      Left = 0
      Top = 4
      Width = 260
      Height = 64
      Header = 'Texte sur deux lignes'
      OnClick = tsTwoLinesClick
    end
  end
  object gridLegend: TWUIDataGrid
    AlignWithMargins = True
    Left = 32
    Top = 584
    Width = 936
    Height = 160
    Margins.Left = 32
    Margins.Top = 0
    Margins.Right = 32
    Margins.Bottom = 16
    Align = alBottom
    Columns = <
      item
        FieldName = 'Statut'
        Width = 24
        Kind = ckBar
      end
      item
        FieldName = 'Statut'
        Width = 160
      end
      item
        FieldName = 'Sens'
        Width = 0
      end>
    DataSource = dsLegend
    ShowHeader = False
    Selectable = False
    OnGetCellImage = gridGetCellImage
  end
  object lblLegend: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 552
    Width = 936
    Height = 24
    Margins.Left = 32
    Margins.Top = 12
    Margins.Right = 32
    Margins.Bottom = 4
    Align = alBottom
    Caption = 'L'#233'gende (ShowHeader = False, Selectable = False)'
    TextStyle = tsBodyStrong
  end
  object grid: TWUIDataGrid
    AlignWithMargins = True
    Left = 32
    Top = 196
    Width = 936
    Height = 340
    Margins.Left = 32
    Margins.Top = 0
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alClient
    ColumnResize = True
    Columns = <
      item
        FieldName = 'Statut'
        Title = ' '
        Width = 24
        Kind = ckBar
      end
      item
        FieldName = 'Canal'
        Width = 44
        Kind = ckImage
      end
      item
        FieldName = 'NumCommande'
        Width = 160
      end
      item
        FieldName = 'Client'
        Width = 200
      end
      item
        FieldName = 'Commentaire'
        Width = 0
      end
      item
        FieldName = 'Montant'
        Width = 120
        Alignment = taRightJustify
      end>
    DataSource = dsCommandes
    ImageSize = 24
    TextHints = True
    OnGetCellImage = gridGetCellImage
  end
  object dsCommandes: TDataSource
    Left = 880
    Top = 24
  end
  object dsLegend: TDataSource
    Left = 920
    Top = 24
  end
end
