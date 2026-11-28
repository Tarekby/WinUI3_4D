object frmDataGrid: TfrmDataGrid
  Left = 0
  Top = 0
  Caption = 'TWUIDataGrid'
  ClientHeight = 680
  ClientWidth = 980
  Color = 15987699
  Density = wdCompact
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Padding.Left = 24
  Padding.Top = 16
  Padding.Right = 24
  Padding.Bottom = 16
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object lblTitre: TWUILabel
    Left = 24
    Top = 16
    Width = 932
    Height = 36
    Align = alTop
    Caption = 'Commandes (ma'#238'tre) et lignes de commande (d'#233'tail)'
    TextStyle = tsTitle
  end
  object tsCompact: TWUIToggleSwitch
    Left = 776
    Top = 16
    Width = 180
    Height = 52
    Anchors = [akTop, akRight]
    Checked = True
    Header = 'Densit'#233' compacte'
    OnClick = tsCompactClick
  end
  object lblMaitre: TWUILabel
    AlignWithMargins = True
    Left = 24
    Top = 60
    Width = 932
    Height = 24
    Margins.Left = 0
    Margins.Top = 8
    Margins.Right = 0
    Margins.Bottom = 4
    Align = alTop
    Caption = 'Clic sur un en-t'#234'te : tri. Double-clic sur une ligne : d'#233'tail. Bord droit d'#39'un en-t'#234'te : largeur.'
    TextStyle = tsCaption
  end
  object gridCommandes: TWUIDataGrid
    Left = 24
    Top = 88
    Width = 932
    Height = 300
    Align = alTop
    ColumnResize = True
    Columns = <
      item
        FieldName = 'NumCommande'
        Title = 'N'#176' commande'
      end
      item
        FieldName = 'Client'
        Title = 'Client'
        Width = 0
      end
      item
        FieldName = 'Canal'
        Title = 'Canal'
        Width = 140
      end
      item
        Alignment = taCenter
        FieldName = 'DateCommande'
        Title = 'Commande'
        Width = 100
      end
      item
        Alignment = taCenter
        FieldName = 'Echeance'
        Title = #201'ch'#233'ance'
        Width = 100
      end
      item
        Alignment = taRightJustify
        FieldName = 'Relances'
        Width = 90
      end
      item
        Alignment = taRightJustify
        FieldName = 'Montant'
        Width = 130
      end>
    DataSource = dsCommandes
    OnChange = gridCommandesChange
    OnDblClick = gridCommandesDblClick
  end
  object lblDetail: TWUILabel
    AlignWithMargins = True
    Left = 24
    Top = 396
    Width = 932
    Height = 24
    Margins.Left = 0
    Margins.Top = 16
    Margins.Right = 0
    Margins.Bottom = 4
    Align = alTop
    Caption = 'Lignes de la commande (double-clic ou F2 : modifier, Tab : cellule suivante, Inser : ajouter, Ctrl+Suppr : supprimer)'
    TextStyle = tsBodyStrong
  end
  object lblStatut: TWUILabel
    Left = 24
    Top = 640
    Width = 932
    Height = 24
    Align = alBottom
    Caption = ''
    TextStyle = tsCaption
  end
  object gridLignes: TWUIDataGrid
    AlignWithMargins = True
    Left = 24
    Top = 428
    Width = 932
    Height = 204
    Margins.Left = 0
    Margins.Top = 0
    Margins.Right = 0
    Margins.Bottom = 8
    Align = alClient
    Columns = <>
    DataSource = dsLignes
    ReadOnly = False
    ColumnResize = True
    AllowInsert = True
    AllowDelete = True
    ErrorInfoBar = ibSaisie
    OnValidateCell = gridLignesValidateCell
  end
  object ibSaisie: TWUIInfoBar
    AlignWithMargins = True
    Left = 24
    Top = 584
    Width = 932
    Height = 48
    Margins.Left = 0
    Margins.Top = 0
    Margins.Right = 0
    Margins.Bottom = 8
    Align = alBottom
    Visible = False
  end
  object dsCommandes: TDataSource
    Left = 840
    Top = 120
  end
  object dsLignes: TDataSource
    Left = 840
    Top = 460
  end
end
