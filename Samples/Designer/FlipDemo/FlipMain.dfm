object frmFlip: TfrmFlip
  Left = 0
  Top = 0
  Caption = 'FlipView et PipsPager'
  ClientHeight = 560
  ClientWidth = 760
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object lblTitle: TWUILabel
    Left = 24
    Top = 16
    Width = 600
    Height = 36
    Caption = 'Visite guidée'
    TextStyle = tsSubtitle
  end
  object fvTour: TWUIFlipView
    Left = 24
    Top = 64
    Width = 640
    Height = 400
    Images.Strings = (
      '..\images\aurore.png'
      '..\images\lagon.png'
      '..\images\foret.png')
    Stretch = isUniformToFill
    OnChange = fvTourChange
    object pgWelcome: TWUIFlipViewPage
      Left = 0
      Top = 0
      Width = 640
      Height = 400
      Align = alClient
      object lblWelcome: TWUILabel
        Left = 48
        Top = 48
        Width = 540
        Height = 40
        Caption = 'Bienvenue'
        TextStyle = tsTitle
      end
      object lblWelcomeText: TWUILabel
        Left = 48
        Top = 104
        Width = 540
        Height = 72
        Caption = 'Chaque page de ce FlipView est conçue au designer, comme un onglet. Faites défiler avec les flèches, la molette, le clavier ou les points en dessous.'
        WordWrap = True
      end
      object btnStart: TWUIButton
        Left = 48
        Top = 200
        Width = 160
        Height = 32
        Accent = True
        Caption = 'Commencer'
        OnClick = btnStartClick
      end
    end
    object pgOptions: TWUIFlipViewPage
      Left = 0
      Top = 0
      Width = 640
      Height = 400
      Align = alClient
      object lblOptions: TWUILabel
        Left = 48
        Top = 48
        Width = 540
        Height = 40
        Caption = 'Vos préférences'
        TextStyle = tsTitle
      end
      object tsDark: TWUIToggleSwitch
        Left = 48
        Top = 112
        Width = 300
        Height = 60
        Header = 'Thème sombre'
      end
      object chkNews: TWUICheckBox
        Left = 48
        Top = 188
        Width = 300
        Height = 32
        Caption = 'Recevoir les nouveautés'
      end
    end
  end
  object ppTour: TWUIPipsPager
    Left = 284
    Top = 476
    Width = 120
    Height = 24
    FlipView = fvTour
  end
  object btnPrev: TWUIButton
    Left = 24
    Top = 512
    Width = 120
    Height = 32
    Caption = 'Précédent'
    OnClick = btnPrevClick
  end
  object btnNext: TWUIButton
    Left = 156
    Top = 512
    Width = 120
    Height = 32
    Caption = 'Suivant'
    OnClick = btnNextClick
  end
  object lblState: TWUILabel
    Left = 292
    Top = 518
    Width = 240
    Height = 20
    Caption = 'Élément 1 / 5'
  end
  object ppVertical: TWUIPipsPager
    Left = 684
    Top = 160
    Width = 40
    Height = 200
    FlipView = fvTour
    NextButtonVisibility = pbVisible
    Orientation = orVertical
    PreviousButtonVisibility = pbVisible
  end
end
