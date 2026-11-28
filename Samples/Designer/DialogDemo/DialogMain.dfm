object frmDialogs: TfrmDialogs
  Left = 0
  Top = 0
  Caption = 'DialogDemo'
  ClientHeight = 520
  ClientWidth = 520
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 15
  object lblTitle: TWUILabel
    Left = 32
    Top = 24
    Width = 440
    Height = 40
    Caption = 'Dialogues WinUI 3'
    TextStyle = tsTitle
  end
  object btnMessage: TWUIButton
    Left = 32
    Top = 88
    Width = 220
    Height = 32
    Caption = 'ShowMessage'
    OnClick = btnMessageClick
  end
  object btnConfirm: TWUIButton
    Left = 268
    Top = 88
    Width = 220
    Height = 32
    Caption = 'MessageDlg (confirmation)'
    OnClick = btnConfirmClick
  end
  object btnError: TWUIButton
    Left = 32
    Top = 136
    Width = 220
    Height = 32
    Caption = 'MessageDlg (erreur)'
    OnClick = btnErrorClick
  end
  object btnInput: TWUIButton
    Left = 268
    Top = 136
    Width = 220
    Height = 32
    Caption = 'InputQuery'
    OnClick = btnInputClick
  end
  object btnDialog: TWUIButton
    Left = 268
    Top = 184
    Width = 220
    Height = 32
    Caption = 'Bo'#238'te de dialogue (TWinUIDialog)'
    OnClick = btnDialogClick
  end
  object btnModal: TWUIButton
    Left = 32
    Top = 184
    Width = 220
    Height = 32
    Caption = 'Fiche modale (ShowModal)'
    Accent = True
    OnClick = btnModalClick
  end
  object tsDark: TWUIToggleSwitch
    Left = 32
    Top = 236
    Width = 220
    Height = 60
    Header = 'Th'#232'me sombre'
    OnClick = tsDarkClick
  end
  object lblResult: TWUILabel
    Left = 32
    Top = 320
    Width = 456
    Height = 24
    Anchors = [akLeft, akTop, akRight]
    Caption = 'R'#233'sultat :'
  end
end
