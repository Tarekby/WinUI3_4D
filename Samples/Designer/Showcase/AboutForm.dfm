object frmAbout: TfrmAbout
  Left = 0
  Top = 0
  Backdrop = bdAcrylic
  Caption = 'About Designer Showcase'
  ClientHeight = 368
  ClientWidth = 460
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Padding.Left = 32
  Padding.Top = 24
  Padding.Right = 32
  Padding.Bottom = 24
  Position = poScreenCenter
  OnClose = FormClose
  OnCreate = FormCreate
  TextHeight = 15
  object fiInfo: TWUIFontIcon
    Left = 32
    Top = 32
    Width = 56
    Height = 56
    Glyph = 'E946'
    Size = 48
    TextColor = tcAccent
  end
  object lblTitle: TWUILabel
    Left = 32
    Top = 100
    Width = 396
    Height = 40
    Caption = 'Designer Showcase'
    TextStyle = tsTitle
  end
  object lblVersion: TWUILabel
    Left = 32
    Top = 148
    Width = 396
    Height = 20
    Caption = 'Version 1.0'
    TextColor = tcSecondary
  end
  object lblText: TWUILabel
    Left = 32
    Top = 180
    Width = 396
    Height = 60
    Anchors = [akLeft, akTop, akRight]
    Caption = 'Built with Delphi and WinUI for Delphi: forms designed in the IDE like VCL forms, shown as native WinUI 3 windows (Windows App SDK).'
    WordWrap = True
  end
  object lblOpened: TWUILabel
    Left = 32
    Top = 252
    Width = 396
    Height = 20
    TextColor = tcSecondary
    TextStyle = tsCaption
  end
  object btnClose: TWUIButton
    Left = 356
    Top = 284
    Width = 72
    Height = 32
    Anchors = [akTop, akRight]
    Accent = True
    Caption = 'Close'
    OnClick = btnCloseClick
  end
end
