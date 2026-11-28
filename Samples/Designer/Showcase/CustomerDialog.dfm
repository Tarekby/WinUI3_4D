object frmCustomer: TfrmCustomer
  Left = 0
  Top = 0
  Caption = 'Customer'
  ClientHeight = 476
  ClientWidth = 440
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  CloseButtonText = 'Cancel'
  PrimaryButtonText = 'Save'
  SecondaryButtonText = 'Delete'
  SecondaryResult = 3
  OnPrimaryButtonClick = FormPrimaryButtonClick
  TextHeight = 15
  object ppAvatar: TWUIPersonPicture
    Left = 0
    Top = 0
    Width = 64
    Height = 64
  end
  object lblRevenue: TWUILabel
    Left = 80
    Top = 20
    Width = 360
    Height = 24
    Caption = '$0'
  end
  object edtName: TWUIEdit
    Left = 0
    Top = 76
    Width = 440
    Height = 84
    Anchors = [akLeft, akTop, akRight]
    Header = 'Name'
    OnChange = edtNameChange
  end
  object edtCompany: TWUIEdit
    Left = 0
    Top = 168
    Width = 212
    Height = 60
    Header = 'Company'
  end
  object edtCity: TWUIEdit
    Left = 228
    Top = 168
    Width = 212
    Height = 60
    Header = 'City'
  end
  object edtEmail: TWUIEdit
    Left = 0
    Top = 236
    Width = 440
    Height = 84
    Anchors = [akLeft, akTop, akRight]
    Header = 'E-mail'
  end
  object cbTier: TWUIComboBox
    Left = 0
    Top = 328
    Width = 212
    Height = 60
    Header = 'Tier'
    Items.Strings = (
      'Standard'
      'Gold'
      'Platinum')
  end
  object nbRevenue: TWUINumberBox
    Left = 228
    Top = 328
    Width = 212
    Height = 60
    Header = 'Revenue ($)'
    Increment = 1000.000000000000000000
    Min = 0.000000000000000000
    SpinButtons = sbCompact
  end
  object tsActive: TWUIToggleSwitch
    Left = 0
    Top = 404
    Width = 200
    Height = 60
    Header = 'Active customer'
    OffText = 'No'
    OnText = 'Yes'
  end
end
