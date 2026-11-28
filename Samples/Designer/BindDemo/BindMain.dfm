object frmBind: TfrmBind
  Left = 0
  Top = 0
  Caption = 'BindDemo - LiveBindings'
  ClientHeight = 460
  ClientWidth = 1758
  Color = 15987699
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  TextHeight = 15
  object lvContacts: TWUIListView
    AlignWithMargins = True
    Left = 16
    Top = 16
    Width = 280
    Height = 372
    Margins.Left = 16
    Margins.Top = 16
    Margins.Right = 0
    Margins.Bottom = 16
    Align = alLeft
    Items = <>
    Header = 'Contacts'
  end
  object pnlDetail: TWUIPanel
    AlignWithMargins = True
    Left = 312
    Top = 16
    Width = 649
    Height = 372
    Margins.Left = 16
    Margins.Top = 16
    Margins.Right = 16
    Margins.Bottom = 16
    Align = alLeft
    DesignSize = (
      649
      372)
    object edtName: TWUIEdit
      Left = 16
      Top = 16
      Width = 617
      Height = 60
      Anchors = [akLeft, akTop, akRight]
      Header = 'Nom'
      Text = ''
      ExplicitWidth = 360
    end
    object edtEmail: TWUIEdit
      Left = 16
      Top = 88
      Width = 617
      Height = 60
      Anchors = [akLeft, akTop, akRight]
      Header = 'E-mail'
      Text = ''
      ExplicitWidth = 360
    end
    object nbAge: TWUINumberBox
      Left = 16
      Top = 160
      Width = 120
      Height = 60
      Max = 120.000000000000000000
      Header = #194'ge'
      SpinButtons = sbCompact
    end
    object dtBirth: TWUIDatePicker
      Left = 152
      Top = 160
      Width = 200
      Height = 60
      Header = 'Date de naissance'
    end
    object cbPays: TWUIComboBox
      Left = 368
      Top = 160
      Width = 200
      Height = 60
      Header = 'Pays'
    end
    object chkActive: TWUICheckBox
      Left = 16
      Top = 236
      Width = 200
      Height = 32
      Caption = 'Client actif'
    end
  end
  object pnlBottom: TWUIPanel
    Left = 0
    Top = 404
    Width = 1758
    Height = 56
    Align = alBottom
    PanelStyle = psNone
    ExplicitWidth = 720
    DesignSize = (
      1758
      56)
    object lblState: TWUILabel
      Left = 16
      Top = 18
      Width = 300
      Height = 20
      Caption = 'lblState'
    end
    object btnNew: TWUIButton
      Left = 1442
      Top = 12
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Nouveau'
      OnClick = btnNewClick
      ExplicitLeft = 404
    end
    object btnPost: TWUIButton
      Left = 1546
      Top = 12
      Width = 96
      Height = 32
      Anchors = [akTop, akRight]
      Accent = True
      Caption = 'Enregistrer'
      OnClick = btnPostClick
      ExplicitLeft = 508
    end
    object btnDelete: TWUIButton
      Left = 1650
      Top = 12
      Width = 92
      Height = 32
      Anchors = [akTop, akRight]
      Caption = 'Supprimer'
      OnClick = btnDeleteClick
      ExplicitLeft = 612
    end
  end
  object lv1: TWUIListView
    Left = 1104
    Top = 56
    Width = 260
    Height = 220
    Items = <>
    Header = 'contacts'
  end
  object mtContacts: TFDMemTable
    AfterInsert = mtContactsStateChange
    AfterEdit = mtContactsStateChange
    AfterPost = mtContactsStateChange
    AfterCancel = mtContactsStateChange
    AfterDelete = mtContactsStateChange
    AfterScroll = mtContactsStateChange
    FieldDefs = <
      item
        Name = 'Nom'
        DataType = ftString
        Size = 60
      end
      item
        Name = 'Email'
        DataType = ftString
        Size = 80
      end
      item
        Name = 'Age'
        DataType = ftInteger
      end
      item
        Name = 'Naissance'
        DataType = ftDate
      end
      item
        Name = 'Actif'
        DataType = ftBoolean
      end
      item
        Name = 'CodePays'
        DataType = ftString
        Size = 2
      end>
    IndexDefs = <>
    FetchOptions.AssignedValues = [evMode]
    FetchOptions.Mode = fmAll
    ResourceOptions.AssignedValues = [rvSilentMode]
    ResourceOptions.SilentMode = True
    UpdateOptions.AssignedValues = [uvCheckRequired, uvAutoCommitUpdates]
    UpdateOptions.CheckRequired = False
    UpdateOptions.AutoCommitUpdates = True
    StoreDefs = True
    Left = 640
    Top = 16
  end
  object BindSourceDB1: TBindSourceDB
    DataSet = mtContacts
    ScopeMappings = <>
    Left = 640
    Top = 72
  end
  object mtPays: TFDMemTable
    FieldDefs = <
      item
        Name = 'Code'
        DataType = ftString
        Size = 2
      end
      item
        Name = 'Libelle'
        DataType = ftString
        Size = 40
      end>
    IndexDefs = <>
    FetchOptions.AssignedValues = [evMode]
    FetchOptions.Mode = fmAll
    ResourceOptions.AssignedValues = [rvSilentMode]
    ResourceOptions.SilentMode = True
    UpdateOptions.AssignedValues = [uvCheckRequired, uvAutoCommitUpdates]
    UpdateOptions.CheckRequired = False
    UpdateOptions.AutoCommitUpdates = True
    StoreDefs = True
    Left = 760
    Top = 16
  end
  object BindSourcePays: TBindSourceDB
    DataSet = mtPays
    ScopeMappings = <>
    Left = 760
    Top = 72
  end
  object BindingsList1: TBindingsList
    Methods = <>
    OutputConverters = <>
    Left = 640
    Top = 128
    object LinkListControlToField1: TLinkListControlToField
      Category = 'Liaisons rapides'
      DataSource = BindSourceDB1
      FieldName = 'Nom'
      Control = lvContacts
      FillExpressions = <
        item
          SourceMemberName = 'Email'
          ControlMemberName = 'Description'
        end
        item
          SourceMemberName = 'Actif'
          ControlMemberName = 'Icon'
          CustomFormat = 'IfThen(AsBoolean, "Contact", "BlockContact")'
        end>
      FillHeaderExpressions = <>
      FillBreakGroups = <>
    end
    object LinkControlToField1: TLinkControlToField
      Category = 'Liaisons rapides'
      DataSource = BindSourceDB1
      FieldName = 'Nom'
      Control = edtName
      Track = True
    end
    object LinkControlToField2: TLinkControlToField
      Category = 'Liaisons rapides'
      DataSource = BindSourceDB1
      FieldName = 'Email'
      Control = edtEmail
      Track = True
    end
    object LinkControlToField3: TLinkControlToField
      Category = 'Liaisons rapides'
      DataSource = BindSourceDB1
      FieldName = 'Age'
      Control = nbAge
      Track = True
    end
    object LinkControlToField4: TLinkControlToField
      Category = 'Liaisons rapides'
      DataSource = BindSourceDB1
      FieldName = 'Naissance'
      Control = dtBirth
      Track = True
    end
    object LinkControlToField5: TLinkControlToField
      Category = 'Liaisons rapides'
      DataSource = BindSourceDB1
      FieldName = 'Actif'
      Control = chkActive
      Track = True
    end
    object LinkListControlToField2: TLinkListControlToField
      Category = 'Liaisons rapides'
      DataSource = BindSourceDB1
      FieldName = 'Nom'
      Control = lv1
      FillExpressions = <
        item
          SourceMemberName = 'Email'
          ControlMemberName = 'Description'
        end>
      FillHeaderExpressions = <>
      FillBreakGroups = <>
    end
    object LinkFillControlToField1: TLinkFillControlToField
      Category = 'Liaisons rapides'
      DataSource = BindSourceDB1
      FieldName = 'CodePays'
      Control = cbPays
      Track = True
      FillDataSource = BindSourcePays
      FillValueFieldName = 'Code'
      FillDisplayFieldName = 'Libelle'
      AutoFill = True
      FillExpressions = <>
      FillHeaderExpressions = <>
      FillBreakGroups = <>
    end
  end
end
