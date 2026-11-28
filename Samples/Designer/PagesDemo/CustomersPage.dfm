object CustomersPage: TCustomersPage
  Left = 0
  Top = 0
  Width = 720
  Height = 600
  Color = 15987699
  ParentBackground = False
  ParentColor = False
  TabOrder = 0
  CacheMode = pcRequired
  object lblTitle: TWUILabel
    Left = 32
    Top = 24
    Width = 400
    Height = 40
    Caption = 'Clients'
    TextStyle = tsTitle
  end
  object lblCache: TWUILabel
    Left = 32
    Top = 68
    Width = 656
    Height = 40
    Anchors = [akLeft, akTop, akRight]
    Caption =
      'CacheMode = pcRequired : la page est gard'#233'e, le filtre reste au re' +
      'tour. Cliquez sur un client pour ouvrir sa fiche.'
    TextColor = tcSecondary
    WordWrap = True
  end
  object edtSearch: TWUIEdit
    Left = 32
    Top = 116
    Width = 300
    Height = 32
    TextHint = 'Filtrer...'
    OnChange = edtSearchChange
  end
  object lstCustomers: TWUIListBox
    Left = 32
    Top = 160
    Width = 656
    Height = 408
    Anchors = [akLeft, akTop, akRight, akBottom]
    Items.Strings = (
      'Ada Lovelace'
      'Alan Turing'
      'Grace Hopper'
      'Niklaus Wirth'
      'Anders Hejlsberg'
      'Margaret Hamilton'
      'Edsger Dijkstra'
      'Barbara Liskov')
    OnClick = lstCustomersClick
  end
end
