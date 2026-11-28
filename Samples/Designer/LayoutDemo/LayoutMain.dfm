object frmLayout: TfrmLayout
  Left = 0
  Top = 0
  Caption = 'Conteneurs de mise en page'
  ClientHeight = 640
  ClientWidth = 1000
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 15
  object sv: TWUISplitView
    Left = 0
    Top = 0
    Width = 1000
    Height = 640
    Align = alClient
    OpenPaneLength = 220
    object svPane: TWUISplitViewPart
      Left = 0
      Top = 0
      Width = 220
      Height = 640
      Part = spkPane
      object spNav: TWUIStackPanel
        Left = 0
        Top = 0
        Width = 220
        Height = 640
        Align = alClient
        Padding.Left = 12
        Padding.Top = 12
        Padding.Right = 12
        Padding.Bottom = 12
        object lblNav: TWUILabel
          Left = 12
          Top = 12
          Width = 196
          Height = 28
          Anchors = [akLeft, akTop, akRight]
          Caption = 'Navigation'
          TextStyle = tsSubtitle
        end
        object btnHome: TWUIButton
          Left = 12
          Top = 48
          Width = 196
          Height = 32
          Anchors = [akLeft, akTop, akRight]
          Caption = 'Accueil'
        end
        object btnCustomers: TWUIButton
          Left = 12
          Top = 88
          Width = 196
          Height = 32
          Anchors = [akLeft, akTop, akRight]
          Caption = 'Clients'
        end
        object btnOrders: TWUIButton
          Left = 12
          Top = 128
          Width = 196
          Height = 32
          Anchors = [akLeft, akTop, akRight]
          Caption = 'Commandes'
        end
        object btnTogglePane: TWUIButton
          Left = 12
          Top = 168
          Width = 196
          Height = 32
          Anchors = [akLeft, akTop, akRight]
          Caption = 'R'#233'duire le volet'
          OnClick = btnTogglePaneClick
        end
      end
    end
    object svContent: TWUISplitViewPart
      Left = 220
      Top = 0
      Width = 780
      Height = 640
      object sb: TWUIScrollBox
        Left = 0
        Top = 0
        Width = 780
        Height = 640
        Align = alClient
        object lblTitle: TWUILabel
          Left = 24
          Top = 16
          Width = 700
          Height = 40
          Caption = 'Fiche client'
          TextStyle = tsTitle
        end
        object btnFilter: TWUIButton
          Left = 24
          Top = 64
          Width = 140
          Height = 32
          Caption = 'Filtres...'
        end
        object gp: TWUIGrid
          Left = 24
          Top = 112
          Width = 720
          Height = 760
          Anchors = [akLeft, akTop, akRight]
          ColumnSpacing = 12
          RowSpacing = 12
          Columns = <
            item
              Kind = gsAuto
              Value = 140.000000000000000000
            end
            item
            end>
          Rows = <
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end
            item
              Kind = gsPixel
              Value = 64.000000000000000000
            end>
          object lblName: TWUILabel
            Left = 0
            Top = 22
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'Nom'
          end
          object edtName: TWUIEdit
            Left = 152
            Top = 14
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblCompany: TWUILabel
            Left = 0
            Top = 98
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'Soci'#233't'#233
          end
          object edtCompany: TWUIEdit
            Left = 152
            Top = 90
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblEmail: TWUILabel
            Left = 0
            Top = 174
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'E-mail'
          end
          object edtEmail: TWUIEdit
            Left = 152
            Top = 166
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblPhone: TWUILabel
            Left = 0
            Top = 250
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'T'#233'l'#233'phone'
          end
          object edtPhone: TWUIEdit
            Left = 152
            Top = 242
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblStreet: TWUILabel
            Left = 0
            Top = 326
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'Rue'
          end
          object edtStreet: TWUIEdit
            Left = 152
            Top = 318
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblZip: TWUILabel
            Left = 0
            Top = 402
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'Code postal'
          end
          object edtZip: TWUIEdit
            Left = 152
            Top = 394
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblCity: TWUILabel
            Left = 0
            Top = 478
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'Ville'
          end
          object edtCity: TWUIEdit
            Left = 152
            Top = 470
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblCountry: TWUILabel
            Left = 0
            Top = 554
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'Pays'
          end
          object edtCountry: TWUIEdit
            Left = 152
            Top = 546
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblNotes: TWUILabel
            Left = 0
            Top = 630
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'Remarques'
          end
          object edtNotes: TWUIEdit
            Left = 152
            Top = 622
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
          object lblLast: TWUILabel
            Left = 0
            Top = 706
            Width = 130
            Height = 24
            Anchors = [akLeft]
            Caption = 'Dernier contact'
          end
          object edtLast: TWUIEdit
            Left = 152
            Top = 698
            Width = 560
            Height = 36
            Anchors = [akLeft, akRight]
          end
        end
      end
    end
  end
  object flyFilter: TWUIFlyout
    Left = 640
    Top = 60
    Width = 260
    Height = 170
    Target = btnFilter
    object chkActive: TWUICheckBox
      Left = 12
      Top = 12
      Width = 230
      Height = 32
      Caption = 'Clients actifs seulement'
      Checked = True
    end
    object chkOrders: TWUICheckBox
      Left = 12
      Top = 52
      Width = 230
      Height = 32
      Caption = 'Avec commandes'
    end
    object btnApply: TWUIButton
      Left = 12
      Top = 120
      Width = 120
      Height = 32
      Accent = True
      Caption = 'Appliquer'
      OnClick = btnApplyClick
    end
  end
end
