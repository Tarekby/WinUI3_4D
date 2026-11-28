object frmSignIn: TfrmSignIn
  Left = 0
  Top = 0
  Caption = 'Sign in'
  ClientHeight = 176
  ClientWidth = 320
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  CloseButtonText = 'Cancel'
  DefaultButton = dbPrimary
  PrimaryButtonText = 'Sign in'
  TextHeight = 15
  object edtUser: TWUIEdit
    Left = 0
    Top = 0
    Width = 320
    Height = 60
    Anchors = [akLeft, akTop, akRight]
    Header = 'User name'
  end
  object pwdPassword: TWUIPasswordEdit
    Left = 0
    Top = 72
    Width = 320
    Height = 60
    Anchors = [akLeft, akTop, akRight]
    Header = 'Password'
  end
  object chkRemember: TWUICheckBox
    Left = 0
    Top = 144
    Width = 200
    Height = 32
    Caption = 'Remember me'
  end
end
