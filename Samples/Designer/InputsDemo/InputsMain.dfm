object frmInputs: TfrmInputs
  Left = 0
  Top = 0
  Caption = 'InputsDemo'
  ClientHeight = 400
  ClientWidth = 640
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  TextHeight = 15
  object lblTitle: TWUILabel
    Left = 24
    Top = 16
    Width = 400
    Height = 36
    Caption = 'Contr'#244'les de saisie'
    TextStyle = tsTitle
  end
  object tpMeeting: TWUITimePicker
    Left = 24
    Top = 64
    Width = 260
    Height = 60
    ClockFormat = cf24Hour
    Header = 'Heure du rendez-vous'
    MinuteIncrement = 15
    OnChange = tpMeetingChange
  end
  object asbCity: TWUIAutoSuggestBox
    Left = 320
    Top = 64
    Width = 296
    Height = 60
    Header = 'Ville'
    Suggestions.Strings = (
      'Bordeaux'
      'Brest'
      'Lille'
      'Lyon'
      'Marseille'
      'Montpellier'
      'Nantes'
      'Nice'
      'Paris'
      'Rennes'
      'Strasbourg'
      'Toulouse')
    TextHint = 'Rechercher une ville'
    OnSubmit = asbCitySubmit
    OnSuggestionChosen = asbCitySuggestionChosen
  end
  object tbBold: TWUIToggleButton
    Left = 24
    Top = 148
    Width = 110
    Height = 32
    Caption = 'Gras'
    Glyph = 'Bold'
    OnClick = tbBoldClick
  end
  object ddExport: TWUIDropDownButton
    Left = 148
    Top = 148
    Width = 136
    Height = 32
    Caption = 'Exporter'
    DropDownMenu = cmExport
    Glyph = 'Share'
  end
  object sbSave: TWUISplitButton
    Left = 300
    Top = 148
    Width = 160
    Height = 32
    Caption = 'Enregistrer'
    DropDownMenu = cmSave
    Glyph = 'Save'
    OnClick = sbSaveClick
  end
  object rtNote: TWUIRating
    Left = 24
    Top = 208
    Width = 300
    Height = 32
    Caption = '(12 avis)'
    PlaceholderValue = 3.500000000000000000
    OnChange = rtNoteChange
  end
  object lblLog: TWUILabel
    Left = 24
    Top = 340
    Width = 592
    Height = 24
    Caption = 'Pr'#234't'
  end
  object cmExport: TWUIContextMenu
    Items = <
      item
        Caption = 'PDF'
        Glyph = 'Document'
        OnClick = ExportClick
      end
      item
        Caption = 'Excel'
        Glyph = 'ViewAll'
        OnClick = ExportClick
      end
      item
        Caption = 'CSV'
        Glyph = 'List'
        OnClick = ExportClick
      end>
    Left = 520
    Top = 200
  end
  object cmSave: TWUIContextMenu
    Items = <
      item
        Caption = 'Enregistrer sous...'
        Glyph = 'SaveLocal'
        OnClick = cmSaveItems0Click
      end>
    Left = 520
    Top = 256
  end
end
