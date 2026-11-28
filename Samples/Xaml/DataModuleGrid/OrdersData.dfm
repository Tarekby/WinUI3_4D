object dmOrders: TdmOrders
  OnCreate = DataModuleCreate
  Height = 240
  Width = 360
  object tblOrders: TFDMemTable
    FieldDefs = <
      item
        Name = 'Number'
        DataType = ftString
        Size = 12
      end
      item
        Name = 'Customer'
        DataType = ftString
        Size = 60
      end
      item
        Name = 'Channel'
        DataType = ftString
        Size = 30
      end
      item
        Name = 'Ordered'
        DataType = ftDate
      end
      item
        Name = 'Amount'
        DataType = ftCurrency
        Precision = 19
      end
      item
        Name = 'Paid'
        DataType = ftBoolean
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
    Left = 56
    Top = 40
  end
  object bsOrders: TBindSourceDB
    DataSet = tblOrders
    ScopeMappings = <>
    Left = 176
    Top = 40
  end
end
