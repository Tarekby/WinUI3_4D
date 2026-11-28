object HomePage: THomePage
  Left = 0
  Top = 0
  Width = 720
  Height = 600
  Color = 15987699
  ParentBackground = False
  ParentColor = False
  TabOrder = 0
  OnCreate = WinUIPageCreate
  object lblTitle: TWUILabel
    Left = 32
    Top = 24
    Width = 400
    Height = 40
    Caption = 'Accueil'
    TextStyle = tsTitle
  end
  object lblText: TWUILabel
    Left = 32
    Top = 72
    Width = 656
    Height = 60
    Anchors = [akLeft, akTop, akRight]
    Caption =
      'Chaque page est un cadre con'#231'u au designer (TWinUIPage), avec son ' +
      'unit'#233' et son .dfm. Le Frame natif (TWUIFrame) les affiche ; Retour' +
      ' et transitions sont ceux de WinUI.'
    TextColor = tcSecondary
    WordWrap = True
  end
  object btnCustomers: TWUIButton
    Left = 32
    Top = 148
    Width = 180
    Height = 32
    Accent = True
    Caption = 'Voir les clients'
    OnClick = btnCustomersClick
  end
  object btnCustomer: TWUIButton
    Left = 224
    Top = 148
    Width = 220
    Height = 32
    Caption = 'Ouvrir la fiche de Grace'
    OnClick = btnCustomerClick
  end
  object lblInstance: TWUILabel
    Left = 32
    Top = 204
    Width = 656
    Height = 40
    Anchors = [akLeft, akTop, akRight]
    Caption = 'Instance'
    TextStyle = tsCaption
    WordWrap = True
  end
end
