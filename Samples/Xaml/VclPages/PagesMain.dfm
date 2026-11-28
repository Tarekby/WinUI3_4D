object frmPages: TfrmPages
  Left = 0
  Top = 0
  Caption = 'XAML pages in a VCL form'
  ClientHeight = 560
  ClientWidth = 760
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 17
  object pnlTools: TPanel
    Left = 0
    Top = 0
    Width = 760
    Height = 48
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object lblVcl: TLabel
      Left = 16
      Top = 15
      Width = 79
      Height = 17
      Caption = 'VCL toolbar:'
    end
    object edtName: TEdit
      Left = 112
      Top = 12
      Width = 220
      Height = 25
      TabOrder = 0
      TextHint = 'New name'
    end
    object btnAdd: TButton
      Left = 344
      Top = 11
      Width = 170
      Height = 27
      Action = actAdd
      Default = True
      TabOrder = 1
    end
    object btnBack: TButton
      Left = 524
      Top = 11
      Width = 90
      Height = 27
      Action = actBack
      TabOrder = 2
    end
  end
  object WUIHost1: TWUIHost
    Left = 0
    Top = 48
    Width = 760
    Height = 489
    Align = alClient
    TabOrder = 1
    XamlPage = 'PeoplePage'
  end
  object StatusBar: TStatusBar
    Left = 0
    Top = 537
    Width = 760
    Height = 23
    Panels = <>
    SimplePanel = True
    SimpleText = 'A VCL form: VCL toolbar and status bar, XAML pages in the TWUIHost'
  end
  object ActionList: TActionList
    Left = 680
    Top = 72
    object actAdd: TAction
      Caption = 'Add to the XAML list'
      OnExecute = actAddExecute
      OnUpdate = actAddUpdate
    end
    object actBack: TAction
      Caption = 'Back'
      OnExecute = actBackExecute
      OnUpdate = actBackUpdate
    end
  end
end
