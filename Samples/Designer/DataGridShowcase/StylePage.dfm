object StylePage: TStylePage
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
    Caption = 'Mise en forme conditionnelle'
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
    Caption = 'OnGetCellStyle donne le ton du texte et du fond, le gras et l'#39'italique de chaque cellule. Les tons sont les couleurs du th'#232'me Fluent : ils suivent le mode clair ou sombre sans code.'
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
    object tsStyle: TWUIToggleSwitch
      Left = 0
      Top = 4
      Width = 200
      Height = 64
      Checked = True
      Header = 'Mise en forme'
      OnClick = tsStyleClick
    end
    object tsLines: TWUIToggleSwitch
      Left = 210
      Top = 4
      Width = 200
      Height = 64
      Header = 'Traits'
      OnClick = tsLinesClick
    end
  end
  object lblLegend: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 704
    Width = 936
    Height = 40
    Margins.Left = 32
    Margins.Top = 8
    Margins.Right = 32
    Margins.Bottom = 16
    Align = alBottom
    Caption = 'Statut : pay'#233'e en vert, en attente en orang'#233', impay'#233'e en rouge et gras, annul'#233'e en gris italique. '#201'ch'#233'ance avant juin 2026 en orang'#233'. Montant de 20'#160'000 '#8364' ou plus en gras, couleur d'#39'accent. Aucune relance : gris.'
    TextColor = tcSecondary
    WordWrap = True
  end
  object grid: TWUIDataGrid
    AlignWithMargins = True
    Left = 32
    Top = 196
    Width = 936
    Height = 500
    Margins.Left = 32
    Margins.Top = 0
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alClient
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
        FieldName = 'Statut'
        Width = 150
      end
      item
        FieldName = 'Echeance'
        Width = 130
        Alignment = taCenter
      end
      item
        FieldName = 'Relances'
        Width = 120
        Alignment = taRightJustify
      end
      item
        FieldName = 'Montant'
        Width = 130
        Alignment = taRightJustify
      end>
    DataSource = dsCommandes
    OnGetCellStyle = gridGetCellStyle
  end
  object dsCommandes: TDataSource
    Left = 880
    Top = 24
  end
end
