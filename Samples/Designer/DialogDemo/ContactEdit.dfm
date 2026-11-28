object frmContact: TfrmContact
  Left = 0
  Top = 0
  BorderStyle = bsDialog
  Caption = 'Contact'
  ClientHeight = 300
  ClientWidth = 400
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poOwnerFormCenter
  OnCloseQuery = FormCloseQuery
  TextHeight = 15
  object lblTitle: TWUILabel
    Left = 24
    Top = 16
    Width = 352
    Height = 32
    Caption = 'Nouveau contact'
    TextStyle = tsSubtitle
  end
  object edtName: TWUIEdit
    Left = 24
    Top = 60
    Width = 352
    Height = 60
    Header = 'Nom'
  end
  object edtMail: TWUIEdit
    Left = 24
    Top = 132
    Width = 352
    Height = 60
    Header = 'E-mail'
    TextHint = 'nom@exemple.fr'
  end
  object btnOk: TWUIButton
    Left = 168
    Top = 244
    Width = 100
    Height = 32
    Anchors = [akRight, akBottom]
    Caption = 'OK'
    Accent = True
    ModalResult = 1
    Default = True
  end
  object btnCancel: TWUIButton
    Left = 276
    Top = 244
    Width = 100
    Height = 32
    Anchors = [akRight, akBottom]
    Caption = 'Annuler'
    ModalResult = 2
    Cancel = True
  end
end
