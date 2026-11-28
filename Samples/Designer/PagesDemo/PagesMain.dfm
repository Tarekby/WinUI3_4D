object frmPages: TfrmPages
  Left = 0
  Top = 0
  Caption = 'PagesDemo'
  ClientHeight = 600
  ClientWidth = 960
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
    Width = 960
    Height = 600
    Align = alClient
    Items = <
      item
        Caption = 'Accueil'
        Icon = 'Home'
        PageClass = 'THomePage'
      end
      item
        Caption = 'Clients'
        Icon = 'People'
        PageClass = 'TCustomersPage'
      end>
    PaneTitle = 'Pages (cadres)'
    Frame = fraMain
    SettingsPageClass = 'TSettingsPage'
    BackButtonVisible = True
    object fraMain: TWUIFrame
      Left = 240
      Top = 0
      Width = 720
      Height = 600
      Align = alClient
      OnNavigated = fraMainNavigated
    end
  end
end
