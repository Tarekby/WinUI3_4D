object frmMain: TfrmMain
  Left = 0
  Top = 0
  Caption = 'TWUIDataGrid : d'#233'monstration compl'#232'te'
  ClientHeight = 760
  ClientWidth = 1240
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 15
  object nav: TWUINavigationView
    Left = 0
    Top = 0
    Width = 1240
    Height = 760
    Align = alClient
    Items = <
      item
        Caption = 'Lecture et colonnes'
        Icon = 'List'
        PageClass = 'TReadPage'
      end
      item
        Caption = 'Ma'#238'tre-d'#233'tail'
        Icon = 'TwoPage'
        PageClass = 'TMasterDetailPage'
      end
      item
        Caption = 'Saisie'
        Icon = 'Edit'
        PageClass = 'TEditPage'
      end
      item
        Caption = 'Gros volume'
        Icon = 'Library'
        PageClass = 'TVolumePage'
      end
      item
        Caption = 'Images et barres'
        Icon = 'Pictures'
        PageClass = 'TVisualPage'
      end
      item
        Caption = 'Mise en forme'
        Icon = 'FontColor'
        PageClass = 'TStylePage'
      end
      item
        Caption = 'Glisser-d'#233'poser'
        Icon = 'Switch'
        PageClass = 'TDragPage'
      end>
    PaneTitle = 'TWUIDataGrid'
    Frame = fraMain
    BackButtonVisible = True
    object fraMain: TWUIFrame
      Left = 240
      Top = 0
      Width = 1000
      Height = 760
      Align = alClient
      StartPage = 'TReadPage'
    end
  end
end
