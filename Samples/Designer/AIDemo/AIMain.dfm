object frmAI: TfrmAI
  Left = 0
  Top = 0
  Caption = 'IA locale de Windows'
  ClientHeight = 620
  ClientWidth = 980
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnShow = FormShow
  TextHeight = 15
  object pgMain: TWUIPageControl
    Left = 0
    Top = 0
    Width = 980
    Height = 620
    Align = alClient
    ActivePage = tabOcr
    object tabOcr: TWUITabSheet
      Caption = 'Texte d'#39'une image (OCR)'
      Icon = 'Scan'
      object btnOpen: TWUIButton
        Left = 24
        Top = 20
        Width = 180
        Height = 32
        Caption = 'Ouvrir une image'#8230
        Glyph = 'OpenFile'
        OnClick = btnOpenClick
      end
      object btnSample: TWUIButton
        Left = 214
        Top = 20
        Width = 180
        Height = 32
        Caption = 'Image d'#39'exemple'
        Glyph = 'Pictures'
        OnClick = btnSampleClick
      end
      object ibOcr: TWUIInfoBar
        Left = 410
        Top = 14
        Width = 540
        Height = 48
        Title = 'OCR'
      end
      object imgOcr: TWUIImage
        Left = 24
        Top = 76
        Width = 450
        Height = 480
      end
      object memOcr: TWUIMemo
        Left = 490
        Top = 76
        Width = 460
        Height = 480
        Header = 'Texte reconnu'
      end
    end
    object tabText: TWUITabSheet
      Caption = 'R'#233'sum'#233' et r'#233#233'criture'
      Icon = 'Edit'
      object ibText: TWUIInfoBar
        Left = 24
        Top = 14
        Width = 926
        Height = 48
        Title = 'Phi Silica'
      end
      object memInput: TWUIMemo
        Left = 24
        Top = 76
        Width = 450
        Height = 430
        Header = 'Texte'
        Text =
          'Le kit WinUI for Delphi cr'#233'e de vraies fen'#234'tres WinUI 3 depuis le ' +
          'concepteur de fiches de RAD Studio. Les contr'#244'les sont natifs : ' +
          'animations, accessibilit'#233', th'#232'me sombre et styles viennent de WinUI. ' +
          'Une appli VCL existante peut migrer fiche par fiche gr'#226'ce '#224' l'#39'outil de migration.'
      end
      object btnSummarize: TWUIButton
        Left = 24
        Top = 520
        Width = 140
        Height = 32
        Accent = True
        Caption = 'R'#233'sumer'
        Glyph = 'List'
        OnClick = btnSummarizeClick
      end
      object btnRewrite: TWUIButton
        Left = 174
        Top = 520
        Width = 140
        Height = 32
        Caption = 'R'#233#233'crire'
        Glyph = 'Edit'
        OnClick = btnRewriteClick
      end
      object memOutput: TWUIMemo
        Left = 490
        Top = 76
        Width = 460
        Height = 430
        Header = 'R'#233'sultat'
        ReadOnly = True
      end
    end
    object tabImage: TWUITabSheet
      Caption = 'Description d'#39'image'
      Icon = 'View'
      object ibImage: TWUIInfoBar
        Left = 24
        Top = 14
        Width = 926
        Height = 48
        Title = 'Description d'#39'image'
      end
      object imgDescribe: TWUIImage
        Left = 24
        Top = 76
        Width = 450
        Height = 430
      end
      object btnDescribe: TWUIButton
        Left = 24
        Top = 520
        Width = 180
        Height = 32
        Accent = True
        Caption = 'D'#233'crire l'#39'image'
        Glyph = 'View'
        OnClick = btnDescribeClick
      end
      object memDescription: TWUIMemo
        Left = 490
        Top = 76
        Width = 460
        Height = 430
        Header = 'Description'
        ReadOnly = True
      end
    end
  end
  object odImage: TWUIFileOpenPicker
    FileTypeFilter.Strings = (
      '.png'
      '.jpg'
      '.jpeg'
      '.bmp'
      '.tif'
      '.gif')
    Left = 900
    Top = 560
  end
  object ocr: TWUITextRecognizer
    Left = 840
    Top = 560
  end
  object lm: TWUILanguageModel
    Left = 780
    Top = 560
  end
  object describer: TWUIImageDescriber
    Left = 720
    Top = 560
  end
end
