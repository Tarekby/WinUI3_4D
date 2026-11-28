object SettingsPage: TSettingsPage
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
    Caption = 'Param'#232'tres'
    TextStyle = tsTitle
  end
  object tsDark: TWUIToggleSwitch
    Left = 32
    Top = 84
    Width = 240
    Height = 60
    Header = 'Th'#232'me sombre'
    OnClick = tsDarkClick
  end
end
