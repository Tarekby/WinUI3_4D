object frmAdvanced: TfrmAdvanced
  Left = 0
  Top = 0
  Caption = 'AdvancedDemo'
  ClientHeight = 780
  ClientWidth = 1240
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnShow = FormShow
  TextHeight = 15
  object lblTitle: TWUILabel
    Left = 24
    Top = 16
    Width = 600
    Height = 40
    Caption = 'Contr'#244'les natifs avanc'#233's'
    TextStyle = tsTitle
  end
  object cpColor: TWUIColorPicker
    Left = 24
    Top = 72
    Width = 320
    Height = 470
    Color = 8421376
    MoreButtonVisible = True
    OnChange = cpColorChange
  end
  object pnlSwatch: TWUIPanel
    Left = 24
    Top = 560
    Width = 320
    Height = 48
    object lblSwatch: TWUILabel
      Left = 12
      Top = 12
      Width = 290
      Height = 24
      Caption = 'Couleur : #008080'
    end
  end
  object cvDate: TWUICalendarView
    Left = 368
    Top = 72
    Width = 300
    Height = 380
    OnChange = cvDateChange
  end
  object btnHelp: TWUIButton
    Left = 368
    Top = 468
    Width = 180
    Height = 32
    Caption = 'Aide sur la couleur'
    OnClick = btnHelpClick
  end
  object sbView: TWUISelectorBar
    Left = 692
    Top = 72
    Width = 524
    Height = 40
    Anchors = [akLeft, akTop, akRight]
    Items = <
      item
        Caption = 'Accueil'
        Glyph = 'Home'
      end
      item
        Caption = 'WinUI 3'
        Glyph = 'World'
      end
      item
        Caption = 'Delphi'
        Glyph = 'Edit'
      end>
    OnChange = sbViewChange
  end
  object wvPage: TWUIWebView
    Left = 692
    Top = 120
    Width = 524
    Height = 360
    Anchors = [akLeft, akTop, akRight, akBottom]
    OnNavigationCompleted = wvPageNavigationCompleted
  end
  object reNotes: TWUIRichEdit
    Left = 692
    Top = 496
    Width = 524
    Height = 220
    Anchors = [akLeft, akRight, akBottom]
    Header = 'Notes'
    Text = 'S'#233'lectionnez du texte puis utilisez Gras, Italique, Soulign'#233' (ou Ctrl+B, Ctrl+I, Ctrl+U).'
    OnChange = reNotesChange
  end
  object btnBold: TWUIButton
    Left = 692
    Top = 728
    Width = 90
    Height = 32
    Anchors = [akLeft, akBottom]
    Caption = 'Gras'
    OnClick = btnBoldClick
  end
  object btnItalic: TWUIButton
    Left = 790
    Top = 728
    Width = 90
    Height = 32
    Anchors = [akLeft, akBottom]
    Caption = 'Italique'
    OnClick = btnItalicClick
  end
  object btnUnderline: TWUIButton
    Left = 888
    Top = 728
    Width = 90
    Height = 32
    Anchors = [akLeft, akBottom]
    Caption = 'Soulign'#233
    OnClick = btnUnderlineClick
  end
  object lblLog: TWUILabel
    Left = 24
    Top = 740
    Width = 640
    Height = 24
    Anchors = [akLeft, akBottom]
    Caption = 'Pr'#234't'
  end
  object ttHelp: TWUITeachingTip
    ActionCaption = 'R'#233'initialiser'
    CloseCaption = 'Fermer'
    Glyph = 'Help'
    Subtitle = 'Spectre, curseurs et code hexad'#233'cimal'
    Target = cpColor
    Text = 'Cliquez dans le spectre ou saisissez un code couleur. Le bouton R'#233'initialiser remet la couleur d'#39'origine.'
    Title = 'Choisir une couleur'
    OnActionClick = ttHelpActionClick
    Left = 600
    Top = 16
  end
end