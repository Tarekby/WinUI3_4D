object frmCombo: TfrmCombo
  Left = 0
  Top = 0
  Caption = 'Extensible ComboBoxes'
  ClientHeight = 610
  ClientWidth = 760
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
    Caption = 'Extensible ComboBoxes'
    TextStyle = tsSubtitle
  end
  object cbCountry: TWUIClearComboBox
    Left = 24
    Top = 72
    Width = 300
    Height = 60
    Header = 'Country (clear button)'
    TextHint = 'Choose a country'
    Items.Strings = (
      'Belgium'
      'Canada'
      'France'
      'Germany'
      'Japan'
      'Switzerland')
    ItemIndex = 2
    OnChange = cbCountryChange
    OnClear = cbCountryClear
  end
  object cbEditable: TWUIClearComboBox
    Left = 360
    Top = 72
    Width = 300
    Height = 60
    Header = 'Editable (clear button)'
    TextHint = 'Type or choose'
    Editable = True
    Items.Strings = (
      'Small'
      'Medium'
      'Large')
  end
  object mcbTags: TWUIMultiComboBox
    Left = 24
    Top = 160
    Width = 300
    Height = 60
    Header = 'Tags (multi-select)'
    Items.Strings = (
      'Urgent'
      'Important'
      'Later'
      'Personal'
      'Work'
      'Travel')
    TextHint = 'Choose tags'
    OnChange = mcbTagsChange
  end
  object mcbCities: TWUIMultiComboBox
    Left = 360
    Top = 160
    Width = 300
    Height = 60
    Header = 'Cities (search from 10 items)'
    TextHint = 'Choose cities'
    OnChange = mcbTagsChange
  end
  object cbxCity: TWUIComboBoxEx
    Left = 24
    Top = 248
    Width = 300
    Height = 60
    Editable = True
    Header = 'City (ComboBoxEx: groups, icons, search)'
    SearchMode = smContains
    TextHint = 'Type part of a name'
    OnChange = cbxChange
  end
  object cbxStatus: TWUIComboBoxEx
    Left = 360
    Top = 248
    Width = 300
    Height = 60
    Header = 'Status (ComboBoxEx: icons)'
    ItemsEx = <
      item
        Caption = 'To do'
        Glyph = 'Clock'
      end
      item
        Caption = 'In progress'
        Glyph = 'Sync'
      end
      item
        Caption = 'Done'
        Glyph = 'Accept'
      end
      item
        Caption = 'Blocked'
        Glyph = 'Important'
      end>
    ItemIndex = 1
    OnChange = cbxChange
  end
  object cbxPeople: TWUIComboBoxEx
    Left = 24
    Top = 336
    Width = 300
    Height = 60
    Header = 'Assigned to (ComboBoxEx: round pictures)'
    ImageSize = 40
    ImageShape = imCircle
    OnChange = cbxChange
  end
  object btnSelect: TWUIButton
    Left = 24
    Top = 424
    Width = 140
    Height = 32
    Caption = 'Select all tags'
    OnClick = btnSelectClick
  end
  object btnClear: TWUIButton
    Left = 180
    Top = 424
    Width = 140
    Height = 32
    Caption = 'Clear everything'
    OnClick = btnClearClick
  end
  object lblStatus: TWUILabel
    Left = 24
    Top = 480
    Width = 712
    Height = 60
    Caption = 'Status'
    WordWrap = True
  end
end
