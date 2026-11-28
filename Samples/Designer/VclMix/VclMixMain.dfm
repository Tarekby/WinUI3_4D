object frmMix: TfrmMix
  Left = 0
  Top = 0
  Caption = 'VCL + WinUI 3'
  ClientHeight = 600
  ClientWidth = 1040
  Color = clBtnFace
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -13
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnDestroy = FormDestroy
  TextHeight = 17
  object splitter: TSplitter
    Left = 540
    Top = 56
    Width = 5
    Height = 521
  end
  object pnlTop: TPanel
    Left = 0
    Top = 0
    Width = 1040
    Height = 56
    Align = alTop
    BevelOuter = bvNone
    TabOrder = 0
    object lblApp: TLabel
      Left = 16
      Top = 16
      Width = 140
      Height = 25
      Caption = 'Customers (VCL)'
      Font.Charset = DEFAULT_CHARSET
      Font.Color = clWindowText
      Font.Height = -18
      Font.Name = 'Segoe UI Semibold'
      Font.Style = []
      ParentFont = False
    end
    object edtSearch: TEdit
      Left = 180
      Top = 14
      Width = 200
      Height = 25
      TabOrder = 0
      TextHint = 'Search name or city'
      OnChange = edtSearchChange
    end
    object btnNew: TButton
      Left = 392
      Top = 12
      Width = 120
      Height = 30
      Caption = 'New customer'
      TabOrder = 1
      OnClick = btnNewClick
    end
    object chkLock: TCheckBox
      Left = 528
      Top = 17
      Width = 120
      Height = 21
      Caption = 'Lock editing'
      TabOrder = 2
      OnClick = chkLockClick
    end
    object btnTheme: TButton
      Left = 904
      Top = 12
      Width = 120
      Height = 30
      Anchors = [akTop, akRight]
      Caption = 'Dark theme'
      TabOrder = 3
      OnClick = btnThemeClick
    end
  end
  object lvCustomers: TListView
    Left = 0
    Top = 56
    Width = 540
    Height = 521
    Align = alLeft
    BorderStyle = bsNone
    Columns = <
      item
        Caption = 'Name'
        Width = 150
      end
      item
        Caption = 'City'
        Width = 90
      end
      item
        Alignment = taRightJustify
        Caption = 'Credit'
        Width = 100
      end
      item
        Caption = 'Active'
        Width = 70
      end
      item
        Caption = 'Rating'
        Width = 100
      end>
    HideSelection = False
    ReadOnly = True
    RowSelect = True
    TabOrder = 1
    ViewStyle = vsReport
    OnSelectItem = lvCustomersSelectItem
  end
  object host: TWUIHost
    Left = 545
    Top = 56
    Width = 495
    Height = 521
    Align = alClient
    Padding.Left = 24
    Padding.Top = 16
    Theme = wtLight
    Padding.Right = 24
    Padding.Bottom = 16
    TabOrder = 2
    object ppAvatar: TWUIPersonPicture
      Left = 24
      Top = 16
      Width = 64
      Height = 64
    end
    object lblName: TWUILabel
      Left = 104
      Top = 18
      Width = 360
      Height = 32
      Caption = 'Customer'
      TextStyle = tsSubtitle
    end
    object lblSub: TWUILabel
      Left = 104
      Top = 54
      Width = 360
      Height = 20
      Caption = 'WinUI 3 controls hosted in a VCL form'
      TextStyle = tsCaption
    end
    object edtName: TWUIEdit
      Left = 24
      Top = 96
      Width = 320
      Height = 60
      Header = 'Name'
      OnChange = WinUIChanged
    end
    object cbCity: TWUIComboBox
      Left = 24
      Top = 164
      Width = 320
      Height = 60
      Items.Strings = (
        'Berlin'
        'Brussels'
        'Lyon'
        'Milan'
        'Paris'
        'Tokyo'
        'Zurich')
      Header = 'City'
      OnChange = WinUIChanged
    end
    object nbCredit: TWUINumberBox
      Left = 24
      Top = 232
      Width = 320
      Height = 60
      Max = 100000.000000000000000000
      Increment = 500.000000000000000000
      Header = 'Credit limit (EUR)'
      SpinButtons = sbInline
      OnChange = WinUIChanged
    end
    object tsActive: TWUIToggleSwitch
      Left = 24
      Top = 300
      Width = 320
      Height = 60
      Header = 'Active customer'
      OffText = 'No'
      OnText = 'Yes'
      OnClick = WinUIChanged
    end
    object rtRating: TWUIRating
      Left = 24
      Top = 368
      Width = 200
      Height = 32
      Caption = 'Rating'
      OnChange = WinUIChanged
    end
    object btnSave: TWUIButton
      Left = 24
      Top = 412
      Width = 120
      Height = 32
      Accent = True
      Caption = 'Save'
      OnClick = btnSaveClick
    end
    object ibInfo: TWUIInfoBar
      Left = 24
      Top = 456
      Width = 440
      Height = 56
      Closable = False
      Visible = False
    end
  end
  object StatusBar: TStatusBar
    Left = 0
    Top = 577
    Width = 1040
    Height = 23
    Panels = <
      item
        Width = 760
      end
      item
        Width = 200
      end>
  end
end
