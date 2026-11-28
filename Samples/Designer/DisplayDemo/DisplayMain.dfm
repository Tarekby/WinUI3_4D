object frmDisplay: TfrmDisplay
  Left = 0
  Top = 0
  Caption = 'Affichage et média'
  ClientHeight = 600
  ClientWidth = 940
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 15
  object pnlShapes: TWUIPanel
    Left = 24
    Top = 24
    Width = 420
    Height = 200
    object lblShapes: TWUILabel
      Left = 16
      Top = 12
      Width = 200
      Height = 24
      Caption = 'Formes'
      TextStyle = tsBodyStrong
    end
    object shpRect: TWUIShape
      Left = 16
      Top = 48
      Width = 80
      Height = 80
    end
    object shpRound: TWUIShape
      Left = 112
      Top = 48
      Width = 120
      Height = 80
      RadiusX = 12
      RadiusY = 12
      Fill = 3381606
      Stroke = 1645077
      StrokeThickness = 2
    end
    object shpCircle: TWUIShape
      Left = 248
      Top = 48
      Width = 80
      Height = 80
      Fill = 3368652
      Shape = wstEllipse
    end
    object shpRing: TWUIShape
      Left = 344
      Top = 48
      Width = 60
      Height = 60
      Fill = clNone
      Shape = wstEllipse
      Stroke = clDefault
      StrokeThickness = 4
    end
    object btnColor: TWUIButton
      Left = 16
      Top = 148
      Width = 180
      Height = 32
      Caption = 'Couleur du panneau'
      OnClick = btnColorClick
    end
  end
  object rtAbout: TWUIRichText
    Left = 472
    Top = 24
    Width = 440
    Height = 200
    Lines.Strings = (
      '# Texte riche'
      'Un **RichTextBlock** natif, écrit avec un balisage *simple* :'
      '__souligné__, `code` et [lien vers Microsoft Learn](https://learn.microsoft.com).'
      ''
      '- Sélection et copie du texte'
      '- Retour à la ligne automatique')
  end
  object dsBirth: TWUIDateSpinner
    Left = 24
    Top = 248
    Width = 296
    Height = 60
    Header = 'Date de naissance'
    MinYear = 1920
    MaxYear = 2030
    OnChange = dsBirthChange
  end
  object lblDate: TWUILabel
    Left = 24
    Top = 316
    Width = 420
    Height = 20
    Caption = 'Aucune date'
  end
  object mpPlayer: TWUIMediaPlayer
    Left = 472
    Top = 248
    Width = 440
    Height = 200
    Source = 'C:\Windows\Media\Alarm01.wav'
    OnMediaEnded = mpPlayerMediaEnded
    OnMediaFailed = mpPlayerMediaFailed
    OnMediaOpened = mpPlayerMediaOpened
  end
  object btnPlay: TWUIButton
    Left = 472
    Top = 460
    Width = 100
    Height = 32
    Caption = 'Lecture'
    OnClick = btnPlayClick
  end
  object btnPause: TWUIButton
    Left = 584
    Top = 460
    Width = 100
    Height = 32
    Caption = 'Pause'
    OnClick = btnPauseClick
  end
  object lblMedia: TWUILabel
    Left = 700
    Top = 466
    Width = 212
    Height = 20
    Caption = 'Média non ouvert'
  end
  object btnNotify: TWUIButton
    Left = 24
    Top = 360
    Width = 200
    Height = 32
    Caption = 'Envoyer une notification'
    OnClick = btnNotifyClick
  end
  object lblNotif: TWUILabel
    Left = 24
    Top = 400
    Width = 420
    Height = 20
    Caption = 'Aucune notification'
  end
  object ntfDemo: TWUINotification
    Buttons.Strings = (
      'Voir'
      'Plus tard')
    OnActivated = ntfDemoActivated
    Left = 400
    Top = 360
  end
end
