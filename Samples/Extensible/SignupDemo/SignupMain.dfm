object frmSignup: TfrmSignup
  Left = 0
  Top = 0
  Caption = 'Extensible: steps, code, password, hold'
  ClientHeight = 620
  ClientWidth = 820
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
    Caption = 'Steps, code, password strength, hold to confirm'
    TextStyle = tsSubtitle
  end
  object psOrder: TWUIProgressSteps
    Left = 24
    Top = 64
    Width = 772
    Height = 64
    Steps.Strings = (
      'Cart;3 items'
      'Delivery;Address and date'
      'Payment'
      'Confirmation')
    CurrentStep = 1
    AllowStepClick = True
    OnChange = psOrderChange
  end
  object btnPrevious: TWUIButton
    Left = 24
    Top = 140
    Width = 110
    Height = 32
    Caption = 'Previous'
    OnClick = btnPreviousClick
  end
  object btnNext: TWUIButton
    Left = 146
    Top = 140
    Width = 110
    Height = 32
    Caption = 'Next'
    OnClick = btnNextClick
  end
  object chkError: TWUICheckBox
    Left = 276
    Top = 140
    Width = 260
    Height = 32
    Caption = 'Error on the current step'
    OnClick = chkErrorClick
  end
  object cbCode: TWUICodeBox
    Left = 24
    Top = 196
    Width = 400
    Height = 80
    Header = 'Verification code'
    GroupSize = 3
    OnComplete = cbCodeComplete
  end
  object pwNew: TWUIPasswordStrength
    Left = 24
    Top = 292
    Width = 400
    Height = 100
    Header = 'New password'
    TextHint = 'At least 12 characters'
    OnChange = pwNewChange
  end
  object hbDelete: TWUIHoldButton
    Left = 24
    Top = 408
    Width = 260
    Height = 36
    Caption = 'Hold to delete the account'
    HoldTime = 1500
    Kind = hkCritical
    OnConfirm = hbDeleteConfirm
  end
  object psAccount: TWUIProgressSteps
    Left = 480
    Top = 196
    Width = 300
    Height = 300
    Steps.Strings = (
      'Account;E-mail confirmed'
      'Profile;Name and photo'
      'Bank details;IBAN refused'
      'Done')
    CurrentStep = 2
    HasError = True
    Orientation = soVertical
  end
  object lblStatus: TWUILabel
    Left = 24
    Top = 520
    Width = 772
    Height = 60
    Caption = 'Status'
    WordWrap = True
  end
end
