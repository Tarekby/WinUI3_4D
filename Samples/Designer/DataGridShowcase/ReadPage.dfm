object ReadPage: TReadPage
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
    Caption = 'Lecture, tri et colonnes'
    TextStyle = tsTitle
  end
  object lblHelp: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 68
    Width = 936
    Height = 80
    Margins.Left = 32
    Margins.Top = 4
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alTop
    Caption = 'Clic sur un en-t'#234'te : tri ; Maj+clic : tri sur plusieurs colonnes, Ctrl+clic : colonne retir'#233'e du tri. Bord droit d'#39'un en-t'#234'te : glisser pour la largeur, double-clic pour l'#39'ajuster au contenu. Clic droit sur un en-t'#234'te : colonnes affich'#233'es, ajustement, d'#233'placement, tri, regroupement, disposition d'#39'origine. Glisser un en-t'#234'te : d'#233'placer la colonne. Entonnoir : filtrer sur les valeurs de la colonne. Les deux premi'#232'res colonnes restent fig'#233'es pendant le d'#233'filement horizontal (menu de l'#39'en-t'#234'te : figer jusqu'#39#224' une colonne). Ctrl+C : lignes s'#233'lectionn'#233'es copi'#233'es pour un tableur. La disposition est retenue d'#39'un lancement '#224' l'#39'autre.'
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
    object tsGridLines: TWUIToggleSwitch
      Left = 4
      Top = 4
      Width = 80
      Height = 64
      Header = 'Traits'
      OffText = 'Non'
      OnText = 'Oui'
      OnClick = tsGridLinesClick
    end
    object tsTextHints: TWUIToggleSwitch
      Left = 92
      Top = 4
      Width = 90
      Height = 64
      Header = 'Infobulles'
      OffText = 'Non'
      OnText = 'Oui'
      OnClick = tsTextHintsClick
    end
    object tsMulti: TWUIToggleSwitch
      Left = 190
      Top = 4
      Width = 135
      Height = 64
      Header = 'S'#233'lection multiple'
      OffText = 'Non'
      OnText = 'Oui'
      OnClick = tsMultiClick
    end
    object tsCompact: TWUIToggleSwitch
      Left = 333
      Top = 4
      Width = 130
      Height = 64
      Header = 'Densit'#233' compacte'
      OffText = 'Non'
      OnText = 'Oui'
      OnClick = tsCompactClick
    end
    object tsResize: TWUIToggleSwitch
      Left = 471
      Top = 4
      Width = 140
      Height = 64
      Checked = True
      Header = 'Largeur '#224' la souris'
      OffText = 'Non'
      OnText = 'Oui'
      OnClick = tsResizeClick
    end
    object tsGroup: TWUIToggleSwitch
      Left = 619
      Top = 4
      Width = 130
      Height = 64
      Header = 'Grouper par canal'
      OffText = 'Non'
      OnText = 'Oui'
      OnClick = tsGroupClick
    end
    object edtFilter: TWUIEdit
      Left = 757
      Top = 4
      Width = 175
      Height = 60
      Header = 'Filtre (client)'
      TextHint = 'ex. garage'
      OnChange = edtFilterChange
    end
  end
  object ibStatus: TWUIInfoBar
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
    Title = #201'tat'
    Message = 'Cliquez sur une ligne ou une cellule.'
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
    ColumnMenu = True
    ColumnMove = True
    ColumnFilter = True
    FrozenColumns = 2
    EmptyText = 'Aucune commande ne correspond au filtre.'
    Columns = <
      item
        FieldName = 'NumCommande'
        Width = 160
        Aggregate = gaCount
        FooterText = 'Commandes : '
      end
      item
        FieldName = 'Client'
        Width = 175
      end
      item
        FieldName = 'Canal'
        Width = 115
      end
      item
        FieldName = 'DateCommande'
        Width = 130
        Alignment = taCenter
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
        Width = 120
        Alignment = taRightJustify
        Aggregate = gaSum
      end
      item
        FieldName = 'Statut'
        Width = 110
      end
      item
        FieldName = 'Commentaire'
        Width = 260
      end>
    DataSource = dsCommandes
    OnChange = gridChange
    OnCellClick = gridCellClick
    OnColumnResized = gridColumnResized
    OnLayoutChanged = gridLayoutChanged
    OnFilterChanged = gridFilterChanged
  end
  object dsCommandes: TDataSource
    Left = 880
    Top = 24
  end
end
