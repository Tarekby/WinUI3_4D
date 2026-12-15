object frmComposition: TfrmComposition
  Left = 0
  Top = 0
  Caption = 'Couche de composition'
  ClientHeight = 696
  ClientWidth = 1188
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  Backdrop = bdMica
  OnShow = FormShow
  TextHeight = 15
  object pnlPage: TWUIPanel
    Left = 0
    Top = 0
    Width = 1188
    Height = 696
    Align = alClient
    AutoScroll = True
    PanelStyle = psNone
    object pnlSpring: TWUIPanel
      Left = 24
      Top = 24
      Width = 364
      Height = 316
      object lblTSpring: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Ressort'
        TextStyle = tsSubtitle
      end
      object lblHSpring: TWUILabel
        Left = 20
        Top = 48
        Width = 324
        Height = 40
        Caption = 'Survolez et appuyez : l'#39#233'chelle rejoint sa cible avec un rebond.'
        TextColor = tcSecondary
        WordWrap = True
      end
      object pnlTileA: TWUIPanel
        Left = 20
        Top = 112
        Width = 100
        Height = 100
        Background = 13924352
        PanelStyle = psNone
        object lblTileA: TWUILabel
          Left = 12
          Top = 10
          Width = 76
          Height = 28
          Caption = 'Un'
          Foreground = clWhite
          TextStyle = tsSubtitle
        end
      end
      object pnlTileB: TWUIPanel
        Left = 132
        Top = 112
        Width = 100
        Height = 100
        Background = 13838016
        PanelStyle = psNone
        object lblTileB: TWUILabel
          Left = 12
          Top = 10
          Width = 76
          Height = 28
          Caption = 'Deux'
          Foreground = clWhite
          TextStyle = tsSubtitle
        end
      end
      object pnlTileC: TWUIPanel
        Left = 244
        Top = 112
        Width = 100
        Height = 100
        Background = 1471481
        PanelStyle = psNone
        object lblTileC: TWUILabel
          Left = 12
          Top = 10
          Width = 76
          Height = 28
          Caption = 'Trois'
          Foreground = clWhite
          TextStyle = tsSubtitle
        end
      end
      object lblSpringCode: TWUILabel
        Left = 20
        Top = 236
        Width = 324
        Height = 80
        Caption = 
          'WUIAddSpringHover(El(pnlTileA)) : un ressort anime l'#39#233'chelle, su' +
          'r le fil de composition.'
        TextColor = tcSecondary
        WordWrap = True
        TextStyle = tsCaption
      end
    end
    object pnlLight: TWUIPanel
      Left = 404
      Top = 24
      Width = 364
      Height = 316
      object lblTLight: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Lumi'#232're'
        TextStyle = tsSubtitle
      end
      object lblHLight: TWUILabel
        Left = 20
        Top = 48
        Width = 324
        Height = 40
        Caption = 'Projecteur : un d'#233'grad'#233' radial de composition suit le pointeur.'
        TextColor = tcSecondary
        WordWrap = True
      end
      object pnlStage: TWUIPanel
        Left = 20
        Top = 108
        Width = 324
        Height = 188
        Background = 4922142
        PanelStyle = psNone
      end
      object pnlStageText: TWUIPanel
        Left = 20
        Top = 108
        Width = 324
        Height = 188
        PanelStyle = psNone
        object lblStageTitle: TWUILabel
          Left = 24
          Top = 40
          Width = 270
          Height = 40
          Caption = 'Lumi'#232're'
          Foreground = clWhite
          TextStyle = tsTitle
        end
        object lblStageBody: TWUILabel
          Left = 24
          Top = 88
          Width = 270
          Height = 60
          Caption = 
            'Survolez la carte : le centre du d'#233'grad'#233' rejoint le pointeur par' +
            ' un ressort.'
          Foreground = clWhite
          WordWrap = True
        end
      end
    end
    object pnlExpr: TWUIPanel
      Left = 784
      Top = 24
      Width = 364
      Height = 316
      object lblTExpr: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Expression'
        TextStyle = tsSubtitle
      end
      object lblHExpr: TWUILabel
        Left = 20
        Top = 48
        Width = 324
        Height = 40
        Caption = 
          'Un seul nombre pilote trois propri'#233't'#233's, recalcul'#233'es '#224' chaque ima' +
          'ge.'
        TextColor = tcSecondary
        WordWrap = True
      end
      object sldAngle: TWUISlider
        Left = 20
        Top = 96
        Width = 324
        Height = 60
        Header = 'Angle (jeu de propri'#233't'#233's)'
        Max = 360
        OnChange = sldAngleChange
      end
      object pnlDial: TWUIPanel
        Left = 28
        Top = 184
        Width = 88
        Height = 88
        Background = 13924352
        PanelStyle = psNone
        object lblDial: TWUILabel
          Left = 12
          Top = 10
          Width = 64
          Height = 28
          Caption = 'Rotation'
          Foreground = clWhite
          TextStyle = tsCaption
        end
      end
      object pnlFade: TWUIPanel
        Left = 138
        Top = 184
        Width = 88
        Height = 88
        Background = 13838016
        PanelStyle = psNone
        object lblFade: TWUILabel
          Left = 12
          Top = 10
          Width = 64
          Height = 28
          Caption = 'Opacit'#233
          Foreground = clWhite
          TextStyle = tsCaption
        end
      end
      object pnlGrow: TWUIPanel
        Left = 248
        Top = 184
        Width = 88
        Height = 88
        Background = 1471481
        PanelStyle = psNone
        object lblGrow: TWUILabel
          Left = 12
          Top = 10
          Width = 64
          Height = 28
          Caption = #201'chelle'
          Foreground = clWhite
          TextStyle = tsCaption
        end
      end
      object lblExprCode: TWUILabel
        Left = 20
        Top = 276
        Width = 324
        Height = 32
        Caption = 'RotationAngleInDegrees = a.Angle ; Opacity = 1 - a.Angle / 400'
        TextColor = tcSecondary
        WordWrap = True
        TextStyle = tsCaption
      end
    end
    object pnlKeys: TWUIPanel
      Left = 24
      Top = 356
      Width = 364
      Height = 316
      object lblTKeys: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Images cl'#233's'
        TextStyle = tsSubtitle
      end
      object lblHKeys: TWUILabel
        Left = 20
        Top = 48
        Width = 324
        Height = 40
        Caption = 'Animations en boucle jou'#233'es par le compositeur.'
        TextColor = tcSecondary
        WordWrap = True
      end
      object pnlSpinner: TWUIPanel
        Left = 40
        Top = 132
        Width = 72
        Height = 72
        Background = 15547260
        PanelStyle = psNone
      end
      object pnlPulse: TWUIPanel
        Left = 146
        Top = 132
        Width = 72
        Height = 72
        Background = 13838016
        PanelStyle = psNone
      end
      object pnlBlink: TWUIPanel
        Left = 252
        Top = 132
        Width = 72
        Height = 72
        Background = 8501520
        PanelStyle = psNone
      end
      object lblKeysA: TWUILabel
        Left = 20
        Top = 216
        Width = 112
        Height = 20
        Caption = 'Rotation'
        TextColor = tcSecondary
        TextStyle = tsCaption
      end
      object lblKeysB: TWUILabel
        Left = 132
        Top = 216
        Width = 100
        Height = 20
        Caption = 'Pulsation'
        TextColor = tcSecondary
        TextStyle = tsCaption
      end
      object lblKeysC: TWUILabel
        Left = 244
        Top = 216
        Width = 100
        Height = 20
        Caption = 'Clignotement'
        TextColor = tcSecondary
        TextStyle = tsCaption
      end
      object lblKeysCode: TWUILabel
        Left = 20
        Top = 252
        Width = 324
        Height = 60
        Caption = 
          'WUISpin, WUIPulse, WUIKeyFrames : images cl'#233's sans fin, aller-re' +
          'tour, courbe Fluent.'
        TextColor = tcSecondary
        WordWrap = True
        TextStyle = tsCaption
      end
    end
    object pnlFollow: TWUIPanel
      Left = 404
      Top = 356
      Width = 364
      Height = 316
      object lblTFollow: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Profondeur'
        TextStyle = tsSubtitle
      end
      object lblHFollow: TWUILabel
        Left = 20
        Top = 48
        Width = 324
        Height = 40
        Caption = 'Le premier plan suit le pointeur, le fond part '#224' l'#39'oppos'#233'.'
        TextColor = tcSecondary
        WordWrap = True
      end
      object pnlFollowStage: TWUIPanel
        Left = 20
        Top = 108
        Width = 324
        Height = 188
        Background = 4922142
        PanelStyle = psNone
        object pnlFollowBack: TWUIPanel
          Left = 40
          Top = 20
          Width = 244
          Height = 148
          Background = 15547260
          PanelStyle = psNone
        end
        object pnlFollowCard: TWUIPanel
          Left = 82
          Top = 48
          Width = 160
          Height = 92
          Background = 13924352
          PanelStyle = psNone
          object lblFollowCard: TWUILabel
            Left = 12
            Top = 10
            Width = 136
            Height = 28
            Caption = 'Au premier plan'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
          object lblFollowCard2: TWUILabel
            Left = 12
            Top = 42
            Width = 136
            Height = 40
            Caption = 'Suit le pointeur'
            Foreground = clWhite
            TextStyle = tsCaption
          end
        end
      end
    end
    object pnlParallax: TWUIPanel
      Left = 784
      Top = 356
      Width = 364
      Height = 316
      object lblTParallax: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Parallaxe'
        TextStyle = tsSubtitle
      end
      object lblHParallax: TWUILabel
        Left = 20
        Top = 48
        Width = 324
        Height = 40
        Caption = 'Faites d'#233'filer : le fond va deux fois moins vite que les cartes.'
        TextColor = tcSecondary
        WordWrap = True
      end
      object pnlScroll: TWUIPanel
        Left = 20
        Top = 108
        Width = 324
        Height = 188
        AutoScroll = True
        PanelStyle = psNone
        object pnlBand: TWUIPanel
          Left = 0
          Top = 0
          Width = 324
          Height = 640
          Background = 15547260
          PanelStyle = psNone
          object pnlStripe0: TWUIPanel
            Left = 0
            Top = 0
            Width = 324
            Height = 40
            Background = 15547260
            PanelStyle = psNone
          end
          object pnlStripe1: TWUIPanel
            Left = 0
            Top = 40
            Width = 324
            Height = 40
            Background = 11936091
            PanelStyle = psNone
          end
          object pnlStripe2: TWUIPanel
            Left = 0
            Top = 80
            Width = 324
            Height = 40
            Background = 15547260
            PanelStyle = psNone
          end
          object pnlStripe3: TWUIPanel
            Left = 0
            Top = 120
            Width = 324
            Height = 40
            Background = 11936091
            PanelStyle = psNone
          end
          object pnlStripe4: TWUIPanel
            Left = 0
            Top = 160
            Width = 324
            Height = 40
            Background = 15547260
            PanelStyle = psNone
          end
          object pnlStripe5: TWUIPanel
            Left = 0
            Top = 200
            Width = 324
            Height = 40
            Background = 11936091
            PanelStyle = psNone
          end
          object pnlStripe6: TWUIPanel
            Left = 0
            Top = 240
            Width = 324
            Height = 40
            Background = 15547260
            PanelStyle = psNone
          end
          object pnlStripe7: TWUIPanel
            Left = 0
            Top = 280
            Width = 324
            Height = 40
            Background = 11936091
            PanelStyle = psNone
          end
          object pnlStripe8: TWUIPanel
            Left = 0
            Top = 320
            Width = 324
            Height = 40
            Background = 15547260
            PanelStyle = psNone
          end
          object pnlStripe9: TWUIPanel
            Left = 0
            Top = 360
            Width = 324
            Height = 40
            Background = 11936091
            PanelStyle = psNone
          end
          object pnlStripe10: TWUIPanel
            Left = 0
            Top = 400
            Width = 324
            Height = 40
            Background = 15547260
            PanelStyle = psNone
          end
          object pnlStripe11: TWUIPanel
            Left = 0
            Top = 440
            Width = 324
            Height = 40
            Background = 11936091
            PanelStyle = psNone
          end
          object pnlStripe12: TWUIPanel
            Left = 0
            Top = 480
            Width = 324
            Height = 40
            Background = 15547260
            PanelStyle = psNone
          end
          object pnlStripe13: TWUIPanel
            Left = 0
            Top = 520
            Width = 324
            Height = 40
            Background = 11936091
            PanelStyle = psNone
          end
          object pnlStripe14: TWUIPanel
            Left = 0
            Top = 560
            Width = 324
            Height = 40
            Background = 15547260
            PanelStyle = psNone
          end
          object pnlStripe15: TWUIPanel
            Left = 0
            Top = 600
            Width = 324
            Height = 40
            Background = 11936091
            PanelStyle = psNone
          end
          object lblBand: TWUILabel
            Left = 12
            Top = 6
            Width = 300
            Height = 28
            Caption = 'Fond (parallaxe)'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
          object lblMark0: TWUILabel
            Left = 12
            Top = 50
            Width = 84
            Height = 28
            Caption = 'Fond 1'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
          object lblMark1: TWUILabel
            Left = 12
            Top = 130
            Width = 84
            Height = 28
            Caption = 'Fond 2'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
          object lblMark2: TWUILabel
            Left = 12
            Top = 210
            Width = 84
            Height = 28
            Caption = 'Fond 3'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
          object lblMark3: TWUILabel
            Left = 12
            Top = 290
            Width = 84
            Height = 28
            Caption = 'Fond 4'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
          object lblMark4: TWUILabel
            Left = 12
            Top = 370
            Width = 84
            Height = 28
            Caption = 'Fond 5'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
          object lblMark5: TWUILabel
            Left = 12
            Top = 450
            Width = 84
            Height = 28
            Caption = 'Fond 6'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
          object lblMark6: TWUILabel
            Left = 12
            Top = 530
            Width = 84
            Height = 28
            Caption = 'Fond 7'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
        end
        object pnlScrollCard0: TWUIPanel
          Left = 120
          Top = 40
          Width = 180
          Height = 84
          object lblScrollCard0: TWUILabel
            Left = 16
            Top = 14
            Width = 148
            Height = 28
            Caption = 'Carte 1'
            TextStyle = tsBodyStrong
          end
        end
        object pnlScrollCard1: TWUIPanel
          Left = 120
          Top = 150
          Width = 180
          Height = 84
          object lblScrollCard1: TWUILabel
            Left = 16
            Top = 14
            Width = 148
            Height = 28
            Caption = 'Carte 2'
            TextStyle = tsBodyStrong
          end
        end
        object pnlScrollCard2: TWUIPanel
          Left = 120
          Top = 260
          Width = 180
          Height = 84
          object lblScrollCard2: TWUILabel
            Left = 16
            Top = 14
            Width = 148
            Height = 28
            Caption = 'Carte 3'
            TextStyle = tsBodyStrong
          end
        end
        object pnlScrollCard3: TWUIPanel
          Left = 120
          Top = 370
          Width = 180
          Height = 84
          object lblScrollCard3: TWUILabel
            Left = 16
            Top = 14
            Width = 148
            Height = 28
            Caption = 'Carte 4'
            TextStyle = tsBodyStrong
          end
        end
        object pnlScrollCard4: TWUIPanel
          Left = 120
          Top = 480
          Width = 180
          Height = 84
          object lblScrollCard4: TWUILabel
            Left = 16
            Top = 14
            Width = 148
            Height = 28
            Caption = 'Carte 5'
            TextStyle = tsBodyStrong
          end
        end
      end
    end
    object pnlFx: TWUIPanel
      Left = 24
      Top = 688
      Width = 364
      Height = 316
      object lblTFx: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Effets'
        TextStyle = tsSubtitle
      end
      object sldBlur: TWUISlider
        Left = 20
        Top = 48
        Width = 156
        Height = 60
        Header = 'Flou'
        Max = 40
        Position = 12
        OnChange = sldEffectChange
      end
      object sldSat: TWUISlider
        Left = 188
        Top = 48
        Width = 156
        Height = 60
        Header = 'Saturation'
        Max = 200
        Position = 130
        OnChange = sldEffectChange
      end
      object pnlFxStage: TWUIPanel
        Left = 20
        Top = 116
        Width = 324
        Height = 180
        Background = 4922142
        PanelStyle = psNone
        object pnlFx0: TWUIPanel
          Left = 16
          Top = 16
          Width = 76
          Height = 64
          Background = 13924352
          PanelStyle = psNone
        end
        object pnlFx1: TWUIPanel
          Left = 124
          Top = 16
          Width = 76
          Height = 64
          Background = 12719296
          PanelStyle = psNone
        end
        object pnlFx2: TWUIPanel
          Left = 232
          Top = 16
          Width = 76
          Height = 64
          Background = 1474809
          PanelStyle = psNone
        end
        object pnlFx3: TWUIPanel
          Left = 16
          Top = 100
          Width = 76
          Height = 64
          Background = 8314999
          PanelStyle = psNone
        end
        object pnlFx4: TWUIPanel
          Left = 124
          Top = 100
          Width = 76
          Height = 64
          Background = 7980033
          PanelStyle = psNone
        end
        object pnlFx5: TWUIPanel
          Left = 232
          Top = 100
          Width = 76
          Height = 64
          Background = 15547260
          PanelStyle = psNone
        end
        object lblFxBig: TWUILabel
          Left = 16
          Top = 70
          Width = 292
          Height = 36
          Caption = 'Flou et saturation'
          Foreground = clWhite
          TextStyle = tsSubtitle
        end
        object pnlGlass: TWUIPanel
          Left = 72
          Top = 30
          Width = 180
          Height = 120
          PanelStyle = psNone
        end
      end
    end
    object pnlShadow: TWUIPanel
      Left = 404
      Top = 688
      Width = 364
      Height = 316
      object lblTShadow: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Ombre port'#233'e'
        TextStyle = tsSubtitle
      end
      object lblHShadow: TWUILabel
        Left = 20
        Top = 48
        Width = 324
        Height = 40
        Caption = 
          'Survolez : la carte se soul'#232've, son ombre (DropShadow) grandit e' +
          't s'#39'adoucit.'
        TextColor = tcSecondary
        WordWrap = True
      end
      object pnlShadowStage: TWUIPanel
        Left = 20
        Top = 108
        Width = 324
        Height = 188
        Background = 15592941
        PanelStyle = psNone
        object pnlShadowHost: TWUIPanel
          Left = 82
          Top = 44
          Width = 160
          Height = 100
          PanelStyle = psNone
        end
        object pnlShadowCard: TWUIPanel
          Left = 82
          Top = 44
          Width = 160
          Height = 100
          Background = 16777215
          PanelStyle = psNone
          object lblShadowCard: TWUILabel
            Left = 14
            Top = 12
            Width = 132
            Height = 28
            Caption = 'Carte'
            TextStyle = tsBodyStrong
          end
          object lblShadowCard2: TWUILabel
            Left = 14
            Top = 44
            Width = 132
            Height = 40
            Caption = 'Survolez, appuyez'
            TextColor = tcSecondary
            TextStyle = tsCaption
          end
        end
      end
    end
    object pnlPan: TWUIPanel
      Left = 784
      Top = 688
      Width = 364
      Height = 316
      object lblTPan: TWUILabel
        Left = 20
        Top = 16
        Width = 324
        Height = 28
        Caption = 'Inertie'
        TextStyle = tsSubtitle
      end
      object lblHPan: TWUILabel
        Left = 20
        Top = 48
        Width = 324
        Height = 40
        Caption = 
          'Faites glisser (souris, doigt) et l'#226'chez : InteractionTracker' +
          ', avec '#233'lan et but'#233'es.'
        TextColor = tcSecondary
        WordWrap = True
      end
      object pnlPanStage: TWUIPanel
        Left = 20
        Top = 108
        Width = 324
        Height = 188
        Background = 4922142
        PanelStyle = psNone
        object pnlPan0: TWUIPanel
          Left = 20
          Top = 24
          Width = 120
          Height = 140
          Background = 13924352
          PanelStyle = psNone
          object lblPan0: TWUILabel
            Left = 12
            Top = 10
            Width = 96
            Height = 28
            Caption = 'Un'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
        end
        object pnlPan1: TWUIPanel
          Left = 20
          Top = 24
          Width = 120
          Height = 140
          Background = 12719296
          PanelStyle = psNone
          object lblPan1: TWUILabel
            Left = 12
            Top = 10
            Width = 96
            Height = 28
            Caption = 'Deux'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
        end
        object pnlPan2: TWUIPanel
          Left = 20
          Top = 24
          Width = 120
          Height = 140
          Background = 1474809
          PanelStyle = psNone
          object lblPan2: TWUILabel
            Left = 12
            Top = 10
            Width = 96
            Height = 28
            Caption = 'Trois'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
        end
        object pnlPan3: TWUIPanel
          Left = 20
          Top = 24
          Width = 120
          Height = 140
          Background = 8314999
          PanelStyle = psNone
          object lblPan3: TWUILabel
            Left = 12
            Top = 10
            Width = 96
            Height = 28
            Caption = 'Quatre'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
        end
        object pnlPan4: TWUIPanel
          Left = 20
          Top = 24
          Width = 120
          Height = 140
          Background = 7980033
          PanelStyle = psNone
          object lblPan4: TWUILabel
            Left = 12
            Top = 10
            Width = 96
            Height = 28
            Caption = 'Cinq'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
        end
        object pnlPan5: TWUIPanel
          Left = 20
          Top = 24
          Width = 120
          Height = 140
          Background = 15547260
          PanelStyle = psNone
          object lblPan5: TWUILabel
            Left = 12
            Top = 10
            Width = 96
            Height = 28
            Caption = 'Six'
            Foreground = clWhite
            TextStyle = tsBodyStrong
          end
        end
      end
    end
    object pnlEndSpace: TWUIPanel
      Left = 24
      Top = 1004
      Width = 1140
      Height = 24
      PanelStyle = psNone
    end
  end
end
