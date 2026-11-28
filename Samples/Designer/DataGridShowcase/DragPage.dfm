object DragPage: TDragPage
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
    Caption = 'Glisser-d'#233'poser de lignes'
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
    Margins.Bottom = 8
    Align = alTop
    Caption = 'Glissez une ou plusieurs lignes (Ctrl / Maj + clic) d''une liste '#224' l''autre. Un trait marque la position de d'#233'p'#244't.'
    TextColor = tcSecondary
    WordWrap = True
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
  object pnlLeft: TWUIPanel
    AlignWithMargins = True
    Left = 32
    Top = 116
    Width = 460
    Height = 592
    Margins.Left = 32
    Margins.Top = 0
    Margins.Right = 8
    Margins.Bottom = 0
    Align = alLeft
    object lblLeft: TWUILabel
      Left = 0
      Top = 0
      Width = 460
      Height = 28
      Align = alTop
      Caption = #192' exp'#233'dier'
      TextStyle = tsBodyStrong
    end
    object gridTodo: TWUIDataGrid
      Left = 0
      Top = 28
      Width = 460
      Height = 564
      Align = alClient
      ColumnResize = True
      Columns = <
        item
          FieldName = 'NumCommande'
          Width = 150
        end
        item
          FieldName = 'Client'
          Width = 0
        end
        item
          FieldName = 'Canal'
          Width = 110
        end>
      DataSource = dsTodo
      MultiSelect = True
      DragRows = True
      AcceptRows = True
      OnRowsDrop = GridRowsDrop
      OnDropCaption = GridDropCaption
    end
  end
  object pnlRight: TWUIPanel
    AlignWithMargins = True
    Left = 508
    Top = 116
    Width = 460
    Height = 592
    Margins.Left = 8
    Margins.Top = 0
    Margins.Right = 32
    Margins.Bottom = 0
    Align = alClient
    object lblRight: TWUILabel
      Left = 0
      Top = 0
      Width = 460
      Height = 28
      Align = alTop
      Caption = 'Exp'#233'di'#233'es'
      TextStyle = tsBodyStrong
    end
    object gridDone: TWUIDataGrid
      Left = 0
      Top = 28
      Width = 460
      Height = 564
      Align = alClient
      ColumnResize = True
      Columns = <
        item
          FieldName = 'NumCommande'
          Width = 150
        end
        item
          FieldName = 'Client'
          Width = 0
        end
        item
          FieldName = 'Canal'
          Width = 110
        end>
      DataSource = dsDone
      MultiSelect = True
      DragRows = True
      AcceptRows = True
      OnRowsDrop = GridRowsDrop
      OnDropCaption = GridDropCaption
    end
  end
  object dsTodo: TDataSource
    Left = 880
    Top = 24
  end
  object dsDone: TDataSource
    Left = 920
    Top = 24
  end
end
