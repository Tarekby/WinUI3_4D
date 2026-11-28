object VolumePage: TVolumePage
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
    Caption = 'Gros volume, lecture par pages'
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
    Caption = 'PageSize > 0 : seule la premi'#232're page est lue '#224' l''ouverture, la suite en descendant dans la liste. Comparez l''ouverture avec PageSize = 0 (tout lire).'
    TextColor = tcSecondary
    WordWrap = True
  end
  object pnlTools: TWUIPanel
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
    object nbRows: TWUINumberBox
      Left = 0
      Top = 4
      Width = 160
      Height = 60
      Value = 100000.000000000000000000
      Min = 1000.000000000000000000
      Max = 1000000.000000000000000000
      Increment = 10000.000000000000000000
      Header = 'Lignes'
      Decimals = 0
    end
    object nbPage: TWUINumberBox
      Left = 170
      Top = 4
      Width = 160
      Height = 60
      Value = 200.000000000000000000
      Max = 100000.000000000000000000
      Increment = 50.000000000000000000
      Header = 'PageSize (0 : tout)'
      Decimals = 0
    end
    object btnOpen: TWUIButton
      Left = 350
      Top = 28
      Width = 130
      Height = 32
      Accent = True
      Caption = 'Ouvrir'
      Glyph = 'Play'
      OnClick = btnOpenClick
    end
    object btnLast: TWUIButton
      Left = 490
      Top = 28
      Width = 170
      Height = 32
      Caption = 'Aller '#224' la fin (Last)'
      Glyph = 'Download'
      OnClick = btnLastClick
    end
    object btnLoadAll: TWUIButton
      Left = 670
      Top = 28
      Width = 170
      Height = 32
      Caption = 'Tout lire (LoadAll)'
      Glyph = 'Library'
      OnClick = btnLoadAllClick
    end
  end
  object ibStats: TWUIInfoBar
    AlignWithMargins = True
    Left = 32
    Top = 696
    Width = 936
    Height = 48
    Margins.Left = 32
    Margins.Top = 8
    Margins.Right = 32
    Margins.Bottom = 16
    Align = alBottom
    Title = 'Mesure'
    Message = 'Choisissez le nombre de lignes et la taille de page, puis Ouvrir.'
  end
  object grid: TWUIDataGrid
    AlignWithMargins = True
    Left = 32
    Top = 196
    Width = 936
    Height = 492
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
        FieldName = 'Canal'
        Width = 130
      end
      item
        FieldName = 'DateCommande'
        Width = 130
      end
      item
        FieldName = 'Montant'
        Width = 120
        Alignment = taRightJustify
      end>
    DataSource = dsBig
  end
  object dsBig: TDataSource
    Left = 880
    Top = 24
  end
  object tmStats: TTimer
    Interval = 500
    OnTimer = tmStatsTimer
    Left = 920
    Top = 24
  end
end
