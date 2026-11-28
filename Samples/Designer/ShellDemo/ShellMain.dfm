object frmShell: TfrmShell
  Left = 0
  Top = 0
  Backdrop = bdMica
  Caption = 'ShellDemo'
  ClientHeight = 620
  ClientWidth = 960
  Color = 15987699
  Constraints.MinHeight = 400
  Constraints.MinWidth = 640
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  TextHeight = 15
  object tbMain: TWUITitleBar
    Left = 0
    Top = 0
    Width = 960
    Height = 48
    ShowBackButton = True
    ShowPaneToggle = True
    Subtitle = 'Accueil'
    OnBackRequested = tbMainBackRequested
    OnPaneToggleRequested = tbMainPaneToggleRequested
    object asbSearch: TWUIAutoSuggestBox
      Left = 300
      Top = 8
      Width = 360
      Height = 32
      Suggestions.Strings = (
        'Accueil'
        'Documents')
      TextHint = 'Rechercher une page'
      OnSubmit = asbSearchSubmit
      OnSuggestionChosen = asbSearchSubmit
    end
    object ppUser: TWUIPersonPicture
      AlignWithMargins = True
      Left = 782
      Top = 8
      Width = 32
      Height = 32
      Margins.Left = 8
      Margins.Top = 8
      Margins.Right = 8
      Margins.Bottom = 8
      Align = alRight
      DisplayName = 'Jeanne Dupont'
    end
  end
  object nav: TWUINavigationView
    Left = 0
    Top = 48
    Width = 960
    Height = 572
    Align = alClient
    Items = <
      item
        Caption = 'Accueil'
        Icon = 'Home'
        Page = pgHome
      end
      item
        Caption = 'Documents'
        Icon = 'Document'
        Page = pgDocs
      end>
    PaneToggleVisible = False
    SettingsPage = pgSettings
    OnChange = navChange
    object pgHome: TWUIPanel
      Left = 240
      Top = 0
      Width = 720
      Height = 572
      Align = alClient
      PanelStyle = psNone
      object lblHome: TWUILabel
        Left = 32
        Top = 24
        Width = 400
        Height = 40
        Caption = 'Accueil'
        TextStyle = tsTitle
      end
      object lblHomeText: TWUILabel
        Left = 32
        Top = 80
        Width = 600
        Height = 80
        Caption =
          'La barre de titre est un TWUITitleBar (contr'#244'le natif TitleBar) : bout' +
          'ons Retour et volet, sous-titre = page courante. Le fond est Mica (' +
          'Backdrop) ; changez-le dans Param'#232'tres.'
        WordWrap = True
      end
    end
    object pgDocs: TWUIPanel
      Left = 240
      Top = 0
      Width = 720
      Height = 572
      Align = alClient
      PanelStyle = psNone
      object lblDocs: TWUILabel
        Left = 32
        Top = 24
        Width = 400
        Height = 40
        Caption = 'Documents'
        TextStyle = tsTitle
      end
      object lstDocs: TWUIListBox
        Left = 32
        Top = 84
        Width = 656
        Height = 456
        Anchors = [akLeft, akTop, akRight, akBottom]
        Items.Strings = (
          'Rapport annuel.docx'
          'Budget 2027.xlsx'
          'Pr'#233'sentation client.pptx'
          'Notes de r'#233'union.txt')
      end
    end
    object pgSettings: TWUIPanel
      Left = 240
      Top = 0
      Width = 720
      Height = 572
      Align = alClient
      PanelStyle = psNone
      object lblSettings: TWUILabel
        Left = 32
        Top = 24
        Width = 400
        Height = 40
        Caption = 'Param'#232'tres'
        TextStyle = tsTitle
      end
      object rbTheme: TWUIRadioButtons
        Left = 32
        Top = 84
        Width = 400
        Height = 156
        Header = 'Th'#232'me'
        Items.Strings = (
          'Syst'#232'me'
          'Clair'
          'Sombre')
        ItemIndex = 0
        OnChange = rbThemeChange
      end
      object rbBackdrop: TWUIRadioButtons
        Left = 32
        Top = 256
        Width = 400
        Height = 196
        Header = 'Fond de la fen'#234'tre'
        Items.Strings = (
          'Aucun'
          'Mica'
          'Mica Alt'
          'Acrylic')
        ItemIndex = 1
        OnChange = rbBackdropChange
      end
    end
  end
end