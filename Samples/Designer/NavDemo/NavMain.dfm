object frmNav: TfrmNav
  Left = 0
  Top = 0
  Caption = 'NavDemo'
  ClientHeight = 540
  ClientWidth = 900
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object nav: TWUINavigationView
    Left = 0
    Top = 0
    Width = 900
    Height = 540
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
      end
      item
        Caption = 'Factures'
        Icon = 'Page'
        Level = 1
        Page = pgInvoices
      end
      item
        Caption = 'Contrats'
        Icon = 'Bookmarks'
        Level = 1
        Page = pgContracts
      end
      item
        Caption = 'Contacts'
        Icon = 'People'
        Page = pgContacts
      end
      item
        Caption = 'Aide'
        Icon = 'Help'
        Footer = True
        Page = pgHelp
      end>
    PaneTitle = 'Mon application'
    SettingsPage = pgSettings
    OnChange = navChange
    object pgSettings: TWUIPanel
      Left = 240
      Top = 0
      Width = 660
      Height = 540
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
      object tsDark: TWUIToggleSwitch
        Left = 32
        Top = 84
        Width = 240
        Height = 60
        Header = 'Th'#232'me sombre'
        OnClick = tsDarkClick
      end
    end
    object pgHelp: TWUIPanel
      Left = 240
      Top = 0
      Width = 660
      Height = 540
      Align = alClient
      PanelStyle = psNone
      object lblHelp: TWUILabel
        Left = 32
        Top = 24
        Width = 560
        Height = 120
        Caption =
          'Aide : cette page est un '#233'l'#233'ment de pied de volet (Footer = True)' +
          '. Chaque '#233'l'#233'ment de la NavigationView est reli'#233' '#224' un TWUIPanel ' +
          'con'#231'u au designer, comme les onglets d'#39'un TPageControl.'
        WordWrap = True
      end
    end
    object pgContacts: TWUIPanel
      Left = 240
      Top = 0
      Width = 660
      Height = 540
      Align = alClient
      PanelStyle = psNone
      object lblContacts: TWUILabel
        Left = 32
        Top = 24
        Width = 400
        Height = 40
        Caption = 'Contacts'
        TextStyle = tsTitle
      end
      object edtSearch: TWUIEdit
        Left = 32
        Top = 84
        Width = 300
        Height = 32
        TextHint = 'Filtrer...'
        OnChange = edtSearchChange
      end
      object lstContacts: TWUIListBox
        Left = 32
        Top = 128
        Width = 596
        Height = 380
        Anchors = [akLeft, akTop, akRight, akBottom]
        Items.Strings = (
          'Ada Lovelace'
          'Alan Turing'
          'Grace Hopper'
          'Niklaus Wirth'
          'Anders Hejlsberg'
          'Margaret Hamilton')
      end
    end
    object pgDocs: TWUIPanel
      Left = 240
      Top = 0
      Width = 660
      Height = 540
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
        Width = 596
        Height = 424
        Anchors = [akLeft, akTop, akRight, akBottom]
        Items.Strings = (
          'Rapport annuel.docx'
          'Budget 2027.xlsx'
          'Pr'#233'sentation client.pptx'
          'Notes de r'#233'union.txt')
      end
    end
    object pgInvoices: TWUIPanel
      Left = 240
      Top = 0
      Width = 660
      Height = 540
      Align = alClient
      PanelStyle = psNone
      object lblInvoices: TWUILabel
        Left = 32
        Top = 24
        Width = 400
        Height = 40
        Caption = 'Factures'
        TextStyle = tsTitle
      end
      object lblInvoicesSub: TWUILabel
        Left = 32
        Top = 80
        Width = 500
        Height = 20
        Caption = 'Sous-page de Documents (Level = 1).'
      end
    end
    object pgContracts: TWUIPanel
      Left = 240
      Top = 0
      Width = 660
      Height = 540
      Align = alClient
      PanelStyle = psNone
      object lblContracts: TWUILabel
        Left = 32
        Top = 24
        Width = 400
        Height = 40
        Caption = 'Contrats'
        TextStyle = tsTitle
      end
    end
    object pgHome: TWUIPanel
      Left = 240
      Top = 0
      Width = 660
      Height = 540
      Align = alClient
      PanelStyle = psNone
      object lblHome: TWUILabel
        Left = 32
        Top = 24
        Width = 560
        Height = 40
        Caption = 'Bienvenue'
        TextStyle = tsTitle
      end
      object lblHomeSub: TWUILabel
        Left = 32
        Top = 72
        Width = 560
        Height = 40
        Caption = 'NavigationView WinUI 3 con'#231'ue dans le designer Delphi.'
        WordWrap = True
      end
      object btnGoDocs: TWUIButton
        Left = 32
        Top = 120
        Width = 180
        Height = 32
        Accent = True
        Caption = 'Voir les documents'
        OnClick = btnGoDocsClick
      end
      object btnGoInvoices: TWUIButton
        Left = 224
        Top = 120
        Width = 180
        Height = 32
        Caption = 'Voir les factures'
        OnClick = btnGoInvoicesClick
      end
    end
  end
end
