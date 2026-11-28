object EditPage: TEditPage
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
    Caption = 'Saisie en place'
    TextStyle = tsTitle
  end
  object lblHelp: TWUILabel
    AlignWithMargins = True
    Left = 32
    Top = 68
    Width = 936
    Height = 60
    Margins.Left = 32
    Margins.Top = 4
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alTop
    Caption = 'Double-clic ou F2 : modifier (texte, calendrier, liste selon le champ). Entr'#233'e : enregistrer ; '#201'chap : abandonner ; Tab / Maj+Tab : cellule suivante / pr'#233'c'#233'dente ; Haut / Bas : ligne voisine. Clic sur une case : l''inverser. Inser (ou Bas apr'#232's la derni'#232're ligne) : ajouter ; Ctrl+Suppr : supprimer.'
    TextColor = tcSecondary
    WordWrap = True
  end
  object pnlTools: TWUIPanel
    AlignWithMargins = True
    Left = 32
    Top = 136
    Width = 936
    Height = 72
    Margins.Left = 32
    Margins.Top = 8
    Margins.Right = 32
    Margins.Bottom = 8
    Align = alTop
    object btnAdd: TWUIButton
      Left = 0
      Top = 28
      Width = 130
      Height = 32
      Accent = True
      Caption = 'Ajouter'
      Glyph = 'Add'
      OnClick = btnAddClick
    end
    object btnEdit: TWUIButton
      Left = 140
      Top = 28
      Width = 130
      Height = 32
      Caption = 'Modifier'
      Glyph = 'Edit'
      OnClick = btnEditClick
    end
    object btnDelete: TWUIButton
      Left = 280
      Top = 28
      Width = 130
      Height = 32
      Caption = 'Supprimer'
      Glyph = 'Delete'
      OnClick = btnDeleteClick
    end
    object tsReadOnly: TWUIToggleSwitch
      Left = 440
      Top = 4
      Width = 170
      Height = 64
      Header = 'Lecture seule'
      OnClick = tsReadOnlyClick
    end
    object tsConfirm: TWUIToggleSwitch
      Left = 620
      Top = 4
      Width = 220
      Height = 64
      Checked = True
      Header = 'Confirmer la suppression'
      OnClick = tsConfirmClick
    end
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
  object ibErrors: TWUIInfoBar
    AlignWithMargins = True
    Left = 32
    Top = 652
    Width = 936
    Height = 48
    Margins.Left = 32
    Margins.Top = 8
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alBottom
    Visible = False
  end
  object grid: TWUIDataGrid
    AlignWithMargins = True
    Left = 32
    Top = 216
    Width = 936
    Height = 428
    Margins.Left = 32
    Margins.Top = 0
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alClient
    ColumnResize = True
    Columns = <
      item
        FieldName = 'NOM'
        Width = 0
        Aggregate = gaCount
        FooterText = 'Personnes : '
      end
      item
        FieldName = 'NAISSANCE'
        Width = 170
      end
      item
        FieldName = 'VILLE'
        Width = 150
      end
      item
        FieldName = 'STATUT'
        Width = 160
      end
      item
        FieldName = 'ACTIF'
        Width = 80
        Kind = ckCheck
      end
      item
        FieldName = 'SALAIRE'
        Width = 130
        Alignment = taRightJustify
        Aggregate = gaAverage
      end>
    DataSource = dsPersonnes
    ReadOnly = False
    ErrorInfoBar = ibErrors
    OnValidateCell = gridValidateCell
    AllowInsert = True
    AllowDelete = True
    OnChange = gridChange
  end
  object dsPersonnes: TDataSource
    Left = 880
    Top = 24
  end
end
