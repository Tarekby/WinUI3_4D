object frmGallery: TfrmGallery
  Left = 0
  Top = 0
  Caption = 'WinUI for Delphi Gallery'
  ClientHeight = 800
  ClientWidth = 1240
  Color = 15987699
  Constraints.MinHeight = 600
  Constraints.MinWidth = 900
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  CompactSize = csSmall
  RememberPlacement = True
  Backdrop = bdMica
  TextHeight = 15
  object tbMain: TWUITitleBar
    Left = 0
    Top = 0
    Width = 1240
    Height = 48
    ShowPaneToggle = True
    Subtitle = 'Home'
    OnPaneToggleRequested = tbMainPaneToggleRequested
    ExplicitWidth = 1234
    object asbSearch: TWUIAutoSuggestBox
      Left = 440
      Top = 8
      Width = 360
      Height = 32
      Glyph = 'Find'
      Suggestions.Strings = (
        'Home'
        'Input'
        'Dates and colors'
        'Commands'
        'Collections'
        'Data binding'
        'Status and notifications'
        'Layout'
        'Text'
        'Media'
        'Web'
        'Dialogs')
      Text = ''
      TextHint = 'Search pages'
      OnSubmit = asbSearchSubmit
      OnSuggestionChosen = asbSearchSubmit
    end
  end
  object nav: TWUINavigationView
    Left = 0
    Top = 48
    Width = 1240
    Height = 752
    Items = <
      item
        Caption = 'Home'
        Icon = 'Home'
        Page = pgHome
      end
      item
        Caption = 'Input'
        Icon = 'Edit'
        Page = pgInput
      end
      item
        Caption = 'Dates and colors'
        Icon = 'Calendar'
        Page = pgPickers
      end
      item
        Caption = 'Commands'
        Icon = 'Play'
        Page = pgCommands
      end
      item
        Caption = 'Collections'
        Icon = 'List'
        Page = pgCollections
      end
      item
        Caption = 'Data binding'
        Icon = 'Link'
        Page = pgData
      end
      item
        Caption = 'Data grid'
        Icon = 'E80A'
        Page = pgGrid
      end
      item
        Caption = 'Status and notifications'
        Icon = 'Important'
        Page = pgStatus
      end
      item
        Caption = 'Layout'
        Icon = 'ViewAll'
        Page = pgLayout
      end
      item
        Caption = 'Text'
        Icon = 'Font'
        Page = pgText
      end
      item
        Caption = 'Media'
        Icon = 'Pictures'
        Page = pgMedia
      end
      item
        Caption = 'Flip view'
        Icon = 'E786'
        Page = pgFlip
      end
      item
        Caption = 'Items view'
        Icon = 'E8A9'
        Page = pgItems
      end
      item
        Caption = 'Semantic zoom'
        Icon = 'E71F'
        Page = pgZoom
      end
      item
        Caption = 'Web'
        Icon = 'World'
        Page = pgWeb
      end
      item
        Caption = 'Dialogs'
        Icon = 'Comment'
        Page = pgDialogs
      end
      item
        Caption = 'Activation'
        Icon = 'OpenWith'
        Page = pgActivation
      end
      item
        Caption = 'Extensions'
        Icon = 'EA86'
        Page = pgExtensions
      end>
    PaneToggleVisible = False
    SettingsCaption = 'Settings'
    SettingsPage = pgSettings
    OnChange = navChange
    ExplicitWidth = 1234
    ExplicitHeight = 735
    object pgInput: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblInput: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Input'
        TextStyle = tsTitle
      end
      object lblInputDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 900
        Height = 24
        Caption = 
          'Buttons, text boxes, lists, check boxes, toggle switches, slider' +
          's and suggestions.'
      end
      object btnAccent: TWUIButton
        Left = 32
        Top = 120
        Width = 140
        Height = 32
        Accent = True
        Caption = 'Submit'
      end
      object btnNormal: TWUIButton
        Left = 184
        Top = 120
        Width = 140
        Height = 32
        Caption = 'Cancel'
      end
      object edtName: TWUIEdit
        Left = 32
        Top = 176
        Width = 380
        Height = 60
        Header = 'Name'
        Text = ''
        TextHint = 'First and last name'
      end
      object pwdPass: TWUIPasswordEdit
        Left = 32
        Top = 252
        Width = 380
        Height = 60
        Header = 'Password'
        Password = 'secret'
      end
      object cbCountry: TWUIComboBox
        Left = 32
        Top = 328
        Width = 380
        Height = 60
        ItemIndex = 2
        Items.Strings = (
          'Belgium'
          'Canada'
          'France'
          'Switzerland')
        Header = 'Country'
      end
      object nbQty: TWUINumberBox
        Left = 32
        Top = 404
        Width = 200
        Height = 60
        Value = 3.00000000000000000
        Header = 'Quantity'
      end
      object memComments: TWUIMemo
        Left = 32
        Top = 480
        Width = 380
        Height = 140
        Header = 'Comments'
        Text = ''
        TextHint = 'Several lines of text (TWUIMemo)'
      end
      object chkNews: TWUICheckBox
        Left = 480
        Top = 120
        Width = 380
        Height = 32
        Caption = 'Subscribe to the newsletter'
        Checked = True
        State = cbChecked
      end
      object rbPlan: TWUIRadioButtons
        Left = 480
        Top = 176
        Width = 420
        Height = 72
        ItemIndex = 1
        Items.Strings = (
          'Free'
          'Pro'
          'Enterprise')
        Columns = 3
        Header = 'Plan'
      end
      object tsNotify: TWUIToggleSwitch
        Left = 480
        Top = 264
        Width = 300
        Height = 60
        Checked = True
        Header = 'Notifications'
      end
      object slVolume: TWUISlider
        Left = 480
        Top = 340
        Width = 380
        Height = 60
        Position = 60
        Header = 'Volume'
      end
      object asbCity: TWUIAutoSuggestBox
        Left = 480
        Top = 416
        Width = 380
        Height = 60
        Glyph = 'Find'
        Header = 'City'
        Suggestions.Strings = (
          'Boston'
          'Chicago'
          'Denver'
          'Houston'
          'New York'
          'Seattle')
        Text = ''
        TextHint = 'Search for a city'
      end
      object lblFruit: TWUILabel
        Left = 480
        Top = 492
        Width = 380
        Height = 24
        Caption = 'Favorite fruit (TWUIListBox)'
      end
      object lbFruit: TWUIListBox
        Left = 480
        Top = 520
        Width = 380
        Height = 180
        ItemIndex = 3
        Items.Strings = (
          'Apple'
          'Apricot'
          'Banana'
          'Cherry'
          'Kiwi'
          'Mango'
          'Orange'
          'Pear')
      end
    end
    object pgPickers: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblPickers: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Dates and colors'
        TextStyle = tsTitle
      end
      object lblPickersDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 900
        Height = 24
        Caption = 
          'Date pickers (calendar and spinner), time picker, calendar, rati' +
          'ng and color picker.'
      end
      object dpDelivery: TWUIDatePicker
        Left = 32
        Top = 120
        Width = 280
        Height = 84
        Description = 'Within the next three months'
        FirstDayOfWeek = fdwMonday
        Header = 'Delivery date'
        IsGroupLabelVisible = True
        TextHint = 'Pick a date'
      end
      object tpMeeting: TWUITimePicker
        Left = 32
        Top = 220
        Width = 280
        Height = 60
        ClockFormat = cf24Hour
        Header = 'Meeting time'
        MinuteIncrement = 15
      end
      object rtNote: TWUIRating
        Left = 32
        Top = 304
        Width = 260
        Height = 32
        Caption = '(128 reviews)'
        PlaceholderValue = 4.50000000000000000
        Value = -1.00000000000000000
      end
      object dsBirth: TWUIDateSpinner
        Left = 32
        Top = 360
        Width = 280
        Height = 60
        Header = 'Birth date (DatePicker)'
        MaxYear = 2030
        MinYear = 1920
      end
      object cvCalendar: TWUICalendarView
        Left = 336
        Top = 120
        Width = 300
        Height = 380
      end
      object cpColor: TWUIColorPicker
        Left = 656
        Top = 120
        Width = 330
        Height = 610
        Color = 13395456
        MoreButtonVisible = True
      end
    end
    object pgCommands: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblCommands: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Commands'
        TextStyle = tsTitle
      end
      object lblCommandsDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 900
        Height = 24
        Caption = 
          'Command bar, menu bar, toggle, drop-down, split, toggle split an' +
          'd repeat buttons (hold Zoom in), animated icons (hover Settings)' +
          ', hyperlink.'
      end
      object cbMain: TWUICommandBar
        Left = 32
        Top = 112
        Width = 900
        Height = 48
        Items = <
          item
            Caption = 'Add'
            Icon = 'Add'
          end
          item
            Caption = 'Edit'
            Icon = 'Edit'
          end
          item
            Caption = 'Delete'
            Icon = 'Delete'
          end
          item
            Kind = ckSeparator
          end
          item
            Caption = 'Share'
            Icon = 'Share'
          end
          item
            Caption = 'Settings'
            Icon = 'Setting'
            Placement = cpSecondary
          end>
        CommandsAlign = caLeft
        OnItemClick = cbMainItemClick
      end
      object mbMain: TWUIMenuBar
        Left = 32
        Top = 176
        Width = 600
        Height = 40
        Align = alNone
        Items = <
          item
            Caption = '&File'
          end
          item
            Caption = '&New'
            ShortCut = 16462
            Glyph = 'Document'
            Level = 1
          end
          item
            Caption = '&Open...'
            ShortCut = 16463
            Glyph = 'OpenFile'
            Level = 1
          end
          item
            Caption = '&Save'
            ShortCut = 16467
            Glyph = 'Save'
            Level = 1
            Split = True
          end
          item
            Caption = 'Save &as...'
            Glyph = 'SaveLocal'
            Level = 2
          end
          item
            Caption = 'Save a&ll'
            Level = 2
          end
          item
            Kind = mkSeparator
            Level = 1
          end
          item
            Caption = 'E&xit'
            Glyph = 'Cancel'
            Level = 1
          end
          item
            Caption = '&Edit'
          end
          item
            Caption = '&Copy'
            ShortCut = 16451
            Glyph = 'Copy'
            Level = 1
          end
          item
            Caption = '&Paste'
            ShortCut = 16470
            Glyph = 'Paste'
            Level = 1
          end
          item
            Caption = '&Help'
          end
          item
            Caption = '&About'
            Glyph = 'Help'
            Level = 1
          end>
        OnItemClick = mbMainItemClick
      end
      object tbBold: TWUIToggleButton
        Left = 32
        Top = 240
        Width = 110
        Height = 32
        Caption = 'Bold'
        Glyph = 'Bold'
      end
      object ddExport: TWUIDropDownButton
        Left = 154
        Top = 240
        Width = 150
        Height = 32
        Caption = 'Export'
        Glyph = 'Share'
        DropDownMenu = cmExport
      end
      object sbSave: TWUISplitButton
        Left = 316
        Top = 240
        Width = 170
        Height = 32
        Caption = 'Save'
        Glyph = 'Save'
        DropDownMenu = cmSave
      end
      object tsbList: TWUIToggleSplitButton
        Left = 498
        Top = 240
        Width = 150
        Height = 32
        Caption = 'Bullets'
        Glyph = 'Bullets'
        DropDownMenu = cmBullets
        OnChange = tsbListChange
      end
      object rbZoomOut: TWUIRepeatButton
        Left = 660
        Top = 240
        Width = 150
        Height = 32
        Caption = 'Zoom out'
        Glyph = 'ZoomOut'
        OnClick = rbZoomOutClick
      end
      object rbZoomIn: TWUIRepeatButton
        Left = 822
        Top = 240
        Width = 150
        Height = 32
        Caption = 'Zoom in'
        Glyph = 'ZoomIn'
        OnClick = rbZoomInClick
      end
      object ddEdit: TWUIDropDownButton
        Left = 340
        Top = 292
        Width = 150
        Height = 32
        Caption = 'Clipboard'
        Glyph = 'Paste'
        DropDownMenu = cbfEdit
      end
      object btnAnimSettings: TWUIButton
        Left = 502
        Top = 292
        Width = 140
        Height = 32
        AnimatedIcon = avSettings
        Caption = 'Settings'
      end
      object btnAnimFind: TWUIButton
        Left = 654
        Top = 292
        Width = 140
        Height = 32
        AnimatedIcon = avFind
        Caption = 'Find'
      end
      object btnAnimBack: TWUIButton
        Left = 806
        Top = 292
        Width = 48
        Height = 32
        Hint = 'Back'
        AnimatedIcon = avBack
      end
      object hlDocs: TWUIHyperlink
        Left = 32
        Top = 292
        Width = 300
        Height = 32
        Caption = 'WinUI 3 documentation'
        URL = 'https://learn.microsoft.com/windows/apps/winui/winui3/'
      end
      object lblCmdLog: TWUILabel
        Left = 32
        Top = 344
        Width = 700
        Height = 24
        Caption = 'Click a command'#8230
      end
      object pnlBackdrop: TWUIPanel
        Left = 32
        Top = 392
        Width = 600
        Height = 112
        Backdrop = pbAcrylic
        object lblBackdrop: TWUILabel
          Left = 16
          Top = 16
          Width = 560
          Height = 24
          Caption = 'Panel with an Acrylic backdrop (Backdrop = pbAcrylic)'
          TextStyle = tsBodyStrong
        end
        object lblBackdropDesc: TWUILabel
          Left = 16
          Top = 48
          Width = 560
          Height = 48
          Caption =
            'SystemBackdropElement (Windows App SDK 2): the system backdrop ' +
            'shows under the controls of the panel. File > Save is a split menu item.'
          WordWrap = True
        end
      end
    end
    object pgCollections: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      DesignSize = (
        1000
        752)
      object lblCollections: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Collections'
        TextStyle = tsTitle
      end
      object bcPath: TWUIBreadcrumbBar
        Left = 32
        Top = 72
        Width = 600
        Height = 32
        Items.Strings = (
          'Home'
          'Documents'
          'Invoices')
      end
      object sbView: TWUISelectorBar
        Left = 32
        Top = 112
        Width = 600
        Height = 40
        Items = <
          item
            Caption = 'Recent'
            Glyph = 'Clock'
          end
          item
            Caption = 'Shared'
            Glyph = 'Share'
          end
          item
            Caption = 'Favorites'
            Glyph = 'Favorite'
          end>
      end
      object tvFolders: TWUITreeView
        Left = 32
        Top = 168
        Width = 260
        Height = 560
        Anchors = [akLeft, akTop, akBottom]
        Items = <
          item
            Caption = 'Documents'
            Expanded = True
            Icon = 'Folder'
            Nodes = <
              item
                Caption = 'Invoices'
                Icon = 'Folder'
                Nodes = <>
              end
              item
                Caption = 'Contracts'
                Icon = 'Folder'
                Nodes = <>
              end>
          end
          item
            Caption = 'Pictures'
            Icon = 'Pictures'
            Nodes = <>
          end
          item
            Caption = 'Music'
            Icon = 'Audio'
            Nodes = <>
          end>
        OnChange = tvFoldersChange
        ExplicitHeight = 543
      end
      object lvContacts: TWUIListView
        Left = 308
        Top = 168
        Width = 320
        Height = 560
        Anchors = [akLeft, akTop, akBottom]
        ContextMenu = cmContact
        Items = <
          item
            Caption = 'Alice Martin'
            Description = 'alice.martin@example.com'
            Icon = 'Contact'
          end
          item
            Caption = 'Bruno Petit'
            Description = 'bruno.petit@example.com'
            Icon = 'Contact'
          end
          item
            Caption = 'Chloe Durand'
            Description = 'chloe.durand@example.com'
            Icon = 'Contact'
          end
          item
            Caption = 'David Leroy'
            Description = 'david.leroy@example.com'
            Icon = 'Contact'
          end>
        OnChange = lvContactsChange
        ExplicitHeight = 543
      end
      object lblCollHelp: TWUILabel
        Left = 652
        Top = 168
        Width = 300
        Height = 72
        Caption = 
          'Select a folder or a contact. Right-click a contact to open its ' +
          'context menu (TWUIContextMenu).'
        WordWrap = True
      end
      object lblCollSel: TWUILabel
        Left = 652
        Top = 256
        Width = 300
        Height = 48
        Caption = 'Nothing selected'
        TextStyle = tsBodyStrong
        WordWrap = True
      end
    end
    object pgStatus: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblStatus: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Status and notifications'
        TextStyle = tsTitle
      end
      object ibInfo: TWUIInfoBar
        Left = 32
        Top = 80
        Width = 900
        Height = 52
        Message = 'A new version is available.'
        Title = 'Information'
      end
      object ibSuccess: TWUIInfoBar
        Left = 32
        Top = 140
        Width = 900
        Height = 52
        Message = 'Your changes have been saved.'
        Severity = isSuccess
        Title = 'Success'
      end
      object ibWarning: TWUIInfoBar
        Left = 32
        Top = 200
        Width = 900
        Height = 52
        Message = 'Disk space is running low.'
        Severity = isWarning
        Title = 'Warning'
      end
      object ibError: TWUIInfoBar
        Left = 32
        Top = 260
        Width = 900
        Height = 52
        Message = 'Unable to reach the server.'
        Severity = isError
        Title = 'Error'
      end
      object pbDownload: TWUIProgressBar
        Left = 32
        Top = 340
        Width = 400
        Height = 32
        Position = 65
      end
      object pbWait: TWUIProgressBar
        Left = 32
        Top = 380
        Width = 400
        Height = 32
        Indeterminate = True
      end
      object prBusy: TWUIProgressRing
        Left = 460
        Top = 340
        Width = 48
        Height = 48
      end
      object ibMessages: TWUIInfoBadge
        Left = 540
        Top = 348
        Width = 22
        Height = 16
        Value = 12
      end
      object ibAlert: TWUIInfoBadge
        Left = 576
        Top = 348
        Width = 16
        Height = 16
        Kind = bkIcon
        Severity = bsCritical
      end
      object ibOnline: TWUIInfoBadge
        Left = 604
        Top = 348
        Width = 16
        Height = 16
        Kind = bkDot
        Severity = bsSuccess
      end
      object ppTeam: TWUIPersonPicture
        Left = 32
        Top = 436
        Width = 64
        Height = 64
        DisplayName = 'Project team'
        IsGroup = True
      end
      object ppUser: TWUIPersonPicture
        Left = 112
        Top = 436
        Width = 64
        Height = 64
        BadgeGlyph = 'Accept'
        DisplayName = 'Paul Martin'
      end
      object btnTip: TWUIButton
        Left = 32
        Top = 528
        Width = 220
        Height = 32
        Caption = 'Show a teaching tip'
        OnClick = btnTipClick
      end
      object btnBadgeCount: TWUIButton
        Left = 268
        Top = 528
        Width = 200
        Height = 32
        Hint = 'BadgeNotificationManager: the badge needs a packaged app (MSIX)'
        Caption = 'Set badge as count'
        OnClick = btnBadgeCountClick
      end
      object btnBadgeGlyph: TWUIButton
        Left = 480
        Top = 528
        Width = 200
        Height = 32
        Hint = 'BadgeNotificationManager: the badge needs a packaged app (MSIX)'
        Caption = 'Set badge glyph'
        OnClick = btnBadgeGlyphClick
      end
      object btnBadgeClear: TWUIButton
        Left = 692
        Top = 528
        Width = 200
        Height = 32
        Caption = 'Clear badge'
        OnClick = btnBadgeClearClick
      end
      object btnTask: TWUIButton
        Left = 32
        Top = 584
        Width = 280
        Height = 32
        Accent = True
        Caption = 'Run a background task'
        OnClick = btnTaskClick
      end
      object lblTask: TWUILabel
        Left = 328
        Top = 590
        Width = 620
        Height = 24
        Caption = 
          'TTask.Run computes in the background; TThread.Queue reports the ' +
          'progress, TThread.Synchronize the result.'
      end
      object pbTask: TWUIProgressBar
        Left = 32
        Top = 632
        Width = 400
        Height = 32
      end
      object btnNotify: TWUIButton
        Left = 32
        Top = 680
        Width = 280
        Height = 32
        Caption = 'Send a Windows notification'
        OnClick = btnNotifyClick
      end
      object lblNotify: TWUILabel
        Left = 328
        Top = 686
        Width = 620
        Height = 24
        Caption = 
          'TWUINotification: a toast in the Windows notification center, wi' +
          'th buttons (OnActivated).'
      end
    end
    object pgLayout: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      Padding.Left = 32
      Padding.Top = 24
      Padding.Right = 32
      Padding.Bottom = 24
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblLayout: TWUILabel
        Left = 32
        Top = 24
        Width = 936
        Height = 48
        Align = alTop
        Caption = 'Layout'
        TextStyle = tsTitle
        ExplicitWidth = 930
      end
      object expGeneral: TWUIExpander
        AlignWithMargins = True
        Left = 32
        Top = 80
        Width = 936
        Height = 160
        Margins.Left = 0
        Margins.Top = 8
        Margins.Right = 0
        Margins.Bottom = 0
        Align = alTop
        Caption = 'General options'
        ExplicitWidth = 930
        object chkAuto: TWUICheckBox
          Left = 17
          Top = 64
          Width = 400
          Height = 32
          Caption = 'Auto save'
          Checked = True
          State = cbChecked
        end
      end
      object expAdvanced: TWUIExpander
        AlignWithMargins = True
        Left = 32
        Top = 248
        Width = 936
        Height = 160
        Margins.Left = 0
        Margins.Top = 8
        Margins.Right = 0
        Margins.Bottom = 0
        Align = alTop
        Caption = 'Advanced options'
        Expanded = False
        ExplicitWidth = 930
        object tsDebug: TWUIToggleSwitch
          Left = 17
          Top = 64
          Width = 300
          Height = 60
          Header = 'Diagnostic mode'
        end
      end
      object pgcTabs: TWUIPageControl
        AlignWithMargins = True
        Left = 32
        Top = 424
        Width = 936
        Height = 304
        Margins.Left = 0
        Margins.Top = 16
        Margins.Right = 0
        Margins.Bottom = 0
        Align = alClient
        ActivePage = tabGeneral
        ExplicitWidth = 930
        ExplicitHeight = 287
        object tabGeneral: TWUITabSheet
          Left = 0
          Top = 40
          Width = 936
          Height = 264
          Align = alClient
          Caption = 'General'
          Icon = 'Home'
          ExplicitWidth = 930
          ExplicitHeight = 247
          object edtTabName: TWUIEdit
            Left = 16
            Top = 16
            Width = 320
            Height = 60
            Header = 'Project name'
            Text = 'WinUI for Delphi'
          end
        end
        object tabDisplay: TWUITabSheet
          Left = 0
          Top = 40
          Width = 936
          Height = 264
          Align = alClient
          Caption = 'View'
          Icon = 'View'
          ExplicitWidth = 930
          ExplicitHeight = 247
          object chkGrid: TWUICheckBox
            Left = 16
            Top = 16
            Width = 300
            Height = 32
            Caption = 'Show grid'
          end
        end
        object tabCanvas: TWUITabSheet
          Left = 0
          Top = 40
          Width = 936
          Height = 264
          Align = alClient
          Caption = 'Canvas and Viewbox'
          Icon = 'E740'
          ExplicitWidth = 930
          ExplicitHeight = 247
          object cvShapes: TWUICanvas
            Left = 16
            Top = 16
            Width = 260
            Height = 200
            object shpCvBack: TWUIShape
              Left = 20
              Top = 20
              Width = 140
              Height = 100
              RadiusX = 8
              RadiusY = 8
            end
            object shpCvFront: TWUIShape
              Left = 100
              Top = 70
              Width = 120
              Height = 120
              Fill = 3368652
              Shape = wstEllipse
            end
            object lblCvNote: TWUILabel
              Left = 20
              Top = 150
              Width = 120
              Height = 20
              Caption = 'TWUICanvas'
              TextStyle = tsCaption
            end
          end
          object vbForm: TWUIViewbox
            Left = 300
            Top = 16
            Width = 300
            Height = 200
            object lblVbTitle: TWUILabel
              Left = 16
              Top = 16
              Width = 268
              Height = 28
              Caption = 'Scaled by a TWUIViewbox'
              TextStyle = tsSubtitle
            end
            object rtVb: TWUIRating
              Left = 16
              Top = 64
              Width = 200
              Height = 32
              Caption = ''
              PlaceholderValue = -1.00000000000000000
              Value = 4.00000000000000000
            end
            object btnVb: TWUIButton
              Left = 16
              Top = 120
              Width = 140
              Height = 32
              Accent = True
              Caption = 'Button'
            end
          end
          object slVbWidth: TWUISlider
            Left = 624
            Top = 16
            Width = 280
            Height = 60
            Max = 320
            Min = 120
            Position = 300
            Header = 'Viewbox width'
            OnChange = slVbWidthChange
          end
        end
        object tabScroll: TWUITabSheet
          Left = 0
          Top = 40
          Width = 936
          Height = 264
          Align = alClient
          Caption = 'ScrollView'
          Icon = 'E71E'
          ExplicitWidth = 930
          ExplicitHeight = 247
          object svPhoto: TWUIScrollView
            Left = 16
            Top = 16
            Width = 520
            Height = 240
            ContentOrientation = scoBoth
            ZoomMode = szmEnabled
            OnViewChanged = svPhotoViewChanged
            object imgBig: TWUIImage
              Left = 0
              Top = 0
              Width = 900
              Height = 600
              Stretch = isUniformToFill
            end
          end
          object btnZoomIn: TWUIButton
            Left = 560
            Top = 16
            Width = 160
            Height = 32
            Caption = 'Zoom 200%'
            OnClick = btnZoomInClick
          end
          object btnScrollCenter: TWUIButton
            Left = 560
            Top = 56
            Width = 160
            Height = 32
            Caption = 'Scroll to center'
            OnClick = btnScrollCenterClick
          end
          object btnScrollReset: TWUIButton
            Left = 560
            Top = 96
            Width = 160
            Height = 32
            Caption = 'Reset'
            OnClick = btnScrollResetClick
          end
          object lblScrollState: TWUILabel
            Left = 560
            Top = 144
            Width = 360
            Height = 72
            Caption = 'Ctrl + mouse wheel zooms.'
            WordWrap = True
          end
        end
        object tabAnnotated: TWUITabSheet
          Left = 0
          Top = 40
          Width = 936
          Height = 264
          Align = alClient
          Caption = 'Annotated scroll bar'
          Icon = 'Calendar'
          ExplicitWidth = 930
          ExplicitHeight = 247
          object svMonths: TWUIScrollView
            Left = 16
            Top = 16
            Width = 520
            Height = 240
            OnExtentChanged = svMonthsExtentChanged
            object rtMonths: TWUIRichText
              Left = 0
              Top = 0
              Width = 500
              Height = 1910
            end
          end
          object asbMonths: TWUIAnnotatedScrollBar
            Left = 544
            Top = 16
            Width = 44
            Height = 240
            Labels = <
              item
                Content = 'Jan'
              end
              item
                Content = 'Apr'
                ScrollOffset = 600.00000000000000000
              end
              item
                Content = 'Jul'
                ScrollOffset = 1200.00000000000000000
              end
              item
                Content = 'Oct'
                ScrollOffset = 1800.00000000000000000
              end>
            ScrollView = svMonths
            OnDetailLabelRequested = asbMonthsDetailLabelRequested
          end
          object lblAnnotated: TWUILabel
            Left = 608
            Top = 16
            Width = 256
            Height = 120
            Caption = 
              'TWUIAnnotatedScrollBar drives the vertical scrolling of a TWUISc' +
              'rollView. Drag it: the detail label shows the month.'
            WordWrap = True
          end
        end
        object tabTwoPane: TWUITabSheet
          Left = 0
          Top = 40
          Width = 936
          Height = 264
          Align = alClient
          Caption = 'Two pane view'
          Icon = 'E89A'
          ExplicitWidth = 930
          ExplicitHeight = 247
          object tpvContacts: TWUITwoPaneView
            Left = 0
            Top = 0
            Width = 936
            Height = 264
            Align = alClient
            MinWideModeWidth = 700.00000000000000000
            Pane1Length.Kind = gsPixel
            Pane1Length.Value = 300.00000000000000000
            OnModeChanged = tpvContactsModeChanged
            ExplicitWidth = 930
            ExplicitHeight = 247
            object tpvList: TWUITwoPaneViewPart
              Left = 0
              Top = 0
              Width = 300
              Height = 264
              DesignSize = (
                300
                264)
              object lvTwoPane: TWUIListView
                Left = 16
                Top = 16
                Width = 268
                Height = 232
                Anchors = [akLeft, akTop, akRight, akBottom]
                Items = <
                  item
                    Caption = 'Alice Martin'
                    Description = 'alice.martin@example.com'
                    Icon = 'Contact'
                  end
                  item
                    Caption = 'Bruno Petit'
                    Description = 'bruno.petit@example.com'
                    Icon = 'Contact'
                  end
                  item
                    Caption = 'Chloe Durand'
                    Description = 'chloe.durand@example.com'
                    Icon = 'Contact'
                  end>
                OnChange = lvTwoPaneChange
                ExplicitHeight = 215
              end
            end
            object tpvDetail: TWUITwoPaneViewPart
              Left = 300
              Top = 0
              Width = 636
              Height = 264
              Part = tpkPane2
              object lblTwoPaneName: TWUILabel
                Left = 24
                Top = 16
                Width = 560
                Height = 40
                Caption = 'Select a contact'
                TextStyle = tsSubtitle
              end
              object lblTwoPaneInfo: TWUILabel
                Left = 24
                Top = 64
                Width = 560
                Height = 72
                Caption = 
                  'Side by side when the tab is wider than 700 DIP; narrow the wind' +
                  'ow and only the list remains (PanePriority = Pane1).'
                WordWrap = True
              end
              object lblTwoPaneMode: TWUILabel
                Left = 24
                Top = 144
                Width = 560
                Height = 24
                Caption = 'Mode: Wide'
                TextStyle = tsCaption
              end
            end
          end
        end
      end
    end
    object pgText: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblText: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Text'
        TextStyle = tsTitle
      end
      object lblDisplay: TWUILabel
        Left = 32
        Top = 64
        Width = 600
        Height = 100
        Caption = 'Display'
        TextStyle = tsDisplay
      end
      object lblTitleLarge: TWUILabel
        Left = 32
        Top = 168
        Width = 600
        Height = 64
        Caption = 'Title Large'
        TextStyle = tsTitleLarge
      end
      object lblSubtitle: TWUILabel
        Left = 32
        Top = 236
        Width = 600
        Height = 36
        Caption = 'Subtitle'
        TextStyle = tsSubtitle
      end
      object lblBodyStrong: TWUILabel
        Left = 32
        Top = 276
        Width = 600
        Height = 24
        Caption = 'Body Strong'
        TextStyle = tsBodyStrong
      end
      object lblBody: TWUILabel
        Left = 32
        Top = 302
        Width = 600
        Height = 24
        Caption = 'Body'
      end
      object lblCaption: TWUILabel
        Left = 32
        Top = 328
        Width = 600
        Height = 20
        Caption = 'Caption'
        TextStyle = tsCaption
      end
      object reNotes: TWUIRichEdit
        Left = 32
        Top = 368
        Width = 700
        Height = 200
        Header = 'Notes (RichEditBox)'
        Text = 'Rich text: select a word, then press Ctrl+B, Ctrl+I or Ctrl+U.'
      end
      object rtAbout: TWUIRichText
        Left = 32
        Top = 584
        Width = 936
        Height = 150
        Lines.Strings = (
          
            'A read-only **RichTextBlock** (TWUIRichText), written with a *si' +
            'mple* markup in Lines:'
          
            '__underline__, `code` and [links to Microsoft Learn](https://lea' +
            'rn.microsoft.com).'
          ''
          '- Text selection and copy (IsTextSelectionEnabled)'
          '- Automatic wrapping (TextWrapping)')
      end
    end
    object pgWeb: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      DesignSize = (
        1000
        752)
      object lblWeb: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Web'
        TextStyle = tsTitle
      end
      object wvPage: TWUIWebView
        Left = 32
        Top = 80
        Width = 936
        Height = 648
        Anchors = [akLeft, akTop, akRight, akBottom]
        ExplicitWidth = 930
        ExplicitHeight = 631
      end
    end
    object pgDialogs: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblDialogs: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Dialogs'
        TextStyle = tsTitle
      end
      object lblDialogsDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 900
        Height = 24
        Caption = 
          'ShowMessage, MessageDlg and InputQuery as in the VCL, TWUIConten' +
          'tDialog set in the Object Inspector, TWinUIDialog built in the d' +
          'esigner.'
      end
      object btnShowMessage: TWUIButton
        Left = 32
        Top = 120
        Width = 220
        Height = 32
        Caption = 'ShowMessage'
        OnClick = btnShowMessageClick
      end
      object btnMessageDlg: TWUIButton
        Left = 264
        Top = 120
        Width = 220
        Height = 32
        Caption = 'MessageDlg'
        OnClick = btnMessageDlgClick
      end
      object btnInputQuery: TWUIButton
        Left = 496
        Top = 120
        Width = 220
        Height = 32
        Caption = 'InputQuery'
        OnClick = btnInputQueryClick
      end
      object btnDialog: TWUIButton
        Left = 32
        Top = 168
        Width = 220
        Height = 32
        Accent = True
        Caption = 'TWinUIDialog'
        OnClick = btnDialogClick
      end
      object btnContentDialog: TWUIButton
        Left = 264
        Top = 168
        Width = 220
        Height = 32
        Caption = 'TWUIContentDialog'
        OnClick = btnContentDialogClick
      end
      object lblDlgResult: TWUILabel
        Left = 32
        Top = 224
        Width = 700
        Height = 24
        Caption = 'Result:'
      end
      object lblPickers2: TWUILabel
        Left = 32
        Top = 280
        Width = 900
        Height = 28
        Caption = 'File and folder pickers (Microsoft.Windows.Storage.Pickers)'
        TextStyle = tsSubtitle
      end
      object btnOpenFile: TWUIButton
        Left = 32
        Top = 320
        Width = 220
        Height = 32
        Caption = 'Open a file'
        OnClick = btnOpenFileClick
      end
      object btnOpenFiles: TWUIButton
        Left = 264
        Top = 320
        Width = 220
        Height = 32
        Caption = 'Open several files'
        OnClick = btnOpenFilesClick
      end
      object btnSaveFile: TWUIButton
        Left = 496
        Top = 320
        Width = 220
        Height = 32
        Caption = 'Save a file'
        OnClick = btnSaveFileClick
      end
      object btnPickFolder: TWUIButton
        Left = 728
        Top = 320
        Width = 220
        Height = 32
        Caption = 'Pick a folder'
        OnClick = btnPickFolderClick
      end
      object lblPickResult: TWUILabel
        Left = 32
        Top = 368
        Width = 916
        Height = 72
        Caption = 
          'Opening a file also shows its Windows thumbnail (TWUIImage.LoadT' +
          'humbnail).'
        WordWrap = True
      end
      object imgThumb: TWUIImage
        Left = 32
        Top = 448
        Width = 256
        Height = 256
      end
    end
    object pgExtensions: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblExtensions: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Extensions'
        TextStyle = tsTitle
      end
      object lblExtensionsDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 900
        Height = 44
        Caption = 
          'Components of Source\Extensible, written without touching the un' +
          'its of the kit: a ComboBox with a clear button (Delete or Backsp' +
          'ace also clears it), a multi-select ComboBox showing the choices' +
          ' as chips, a multi-column lookup ComboBox and a date range picke' +
          'r (below).'
        WordWrap = True
      end
      object cbExtCountry: TWUIClearComboBox
        Left = 32
        Top = 136
        Width = 300
        Height = 60
        ItemIndex = 2
        Items.Strings = (
          'Belgium'
          'Canada'
          'France'
          'Germany'
          'Japan'
          'Switzerland')
        Header = 'TWUIClearComboBox'
        TextHint = 'Choose a country'
        OnChange = cbExtCountryChange
        OnClear = cbExtCountryClear
      end
      object mcbExtTags: TWUIMultiComboBox
        Left = 360
        Top = 136
        Width = 320
        Height = 60
        Header = 'TWUIMultiComboBox'
        Items.Strings = (
          'Urgent'
          'Important'
          'Later'
          'Personal'
          'Work'
          'Travel')
        TextHint = 'Choose tags'
        Text = ''
        OnChange = mcbExtChange
      end
      object mcbExtCities: TWUIMultiComboBox
        Left = 32
        Top = 224
        Width = 648
        Height = 60
        Header = 'Search in the list from 10 items (SearchThreshold)'
        TextHint = 'Choose cities'
        Text = ''
        OnChange = mcbExtChange
      end
      object btnExtSelectAll: TWUIButton
        Left = 32
        Top = 312
        Width = 180
        Height = 32
        Caption = 'Select all tags'
        OnClick = btnExtSelectAllClick
      end
      object btnExtClear: TWUIButton
        Left = 224
        Top = 312
        Width = 180
        Height = 32
        Caption = 'Clear everything'
        OnClick = btnExtClearClick
      end
      object lblExtResult: TWUILabel
        Left = 32
        Top = 368
        Width = 900
        Height = 48
        Caption = 'Result:'
        WordWrap = True
      end
      object lblExtBind: TWUILabel
        Left = 32
        Top = 432
        Width = 700
        Height = 32
        Caption = 'LiveBindings'
        TextStyle = tsSubtitle
      end
      object lblExtBindDesc: TWUILabel
        Left = 32
        Top = 468
        Width = 900
        Height = 44
        Caption = 
          'A TFDMemTable of projects, without code: the list positions the ' +
          'record, the country is filled from the countries table (TLinkFil' +
          'lControlToField) or chosen in a multi-column lookup (ListSource,' +
          ' KeyField, ListField; KeyValue linked to the field), the tags ar' +
          'e filled from the tags table and stored in a text field ("Urgent' +
          ';Work").'
        WordWrap = True
      end
      object lstExtProjects: TWUIListBox
        Left = 32
        Top = 524
        Width = 220
        Height = 184
      end
      object cbExtProjCountry: TWUIClearComboBox
        Left = 280
        Top = 524
        Width = 300
        Height = 60
        Header = 'Country'
        TextHint = 'Choose a country'
      end
      object lcbExtProjCountry: TWUILookupComboBox
        Left = 604
        Top = 524
        Width = 340
        Height = 60
        Header = 'Country (TWUILookupComboBox)'
        TextHint = 'Type to search'
        ListSource = dsWorld
        KeyField = 'Code'
        ListField = 'Name;Capital;Continent;Code'
      end
      object mcbExtProjTags: TWUIMultiComboBox
        Left = 280
        Top = 600
        Width = 420
        Height = 60
        Header = 'Tags'
        TextHint = 'Choose tags'
        Text = ''
      end
      object lblExtProjTags: TWUILabel
        Left = 280
        Top = 676
        Width = 640
        Height = 32
        Caption = 'Tags field:'
        TextColor = tcSecondary
      end
      object lblExtRange: TWUILabel
        Left = 32
        Top = 736
        Width = 700
        Height = 32
        Caption = 'Date range'
        TextStyle = tsSubtitle
      end
      object lblExtRangeDesc: TWUILabel
        Left = 32
        Top = 772
        Width = 900
        Height = 44
        Caption = 
          'TWUIDateRangePicker: click the first day, then the last one, in ' +
          'a native CalendarView (the range is checked), or choose a preset' +
          ' on the left. Delete clears it.'
        WordWrap = True
      end
      object drpExtStay: TWUIDateRangePicker
        Left = 32
        Top = 828
        Width = 320
        Height = 60
        Header = 'Stay'
        TextHint = 'Choose your dates'
        OnChange = drpExtStayChange
      end
      object drpExtReport: TWUIDateRangePicker
        Left = 380
        Top = 828
        Width = 320
        Height = 60
        Header = 'Report period (no presets, long dates)'
        TextHint = 'Choose a period'
        DateFormat = 'd mmm yyyy'
        ShowPresets = False
        OnChange = drpExtStayChange
      end
      object lblExtStay: TWUILabel
        Left = 32
        Top = 904
        Width = 900
        Height = 32
        Caption = 'Stay: none'
        TextColor = tcSecondary
      end
    end
    object pgGrid: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      DesignSize = (
        1000
        752)
      object lblGrid: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Data grid'
        TextStyle = tsTitle
      end
      object lblGridDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 936
        Height = 44
        Anchors = [akLeft, akTop, akRight]
        Caption = 
          'TWUIDataGrid (extension) shows a TFDMemTable like a TDBGrid. Click a' +
          ' header to sort (Shift: several columns); header menu: group, freeze' +
          ', hide; drag a header to move it, its right edge to resize it. Two-' +
          'level headers (Bands), groups on several levels, row details.'
        WordWrap = True
      end
      object chkGridEdit: TWUICheckBox
        Left = 32
        Top = 124
        Width = 300
        Height = 32
        Caption = 'Edit in place (double-click or F2)'
        OnClick = chkGridEditClick
      end
      object chkGridGroup: TWUICheckBox
        Left = 360
        Top = 124
        Width = 300
        Height = 32
        Caption = 'Group by country, then customer'
        OnClick = chkGridGroupClick
      end
      object chkGridDetails: TWUICheckBox
        Left = 688
        Top = 124
        Width = 240
        Height = 32
        Caption = 'Row details'
        OnClick = chkGridDetailsClick
      end
      object gridOrders: TWUIDataGrid
        Left = 32
        Top = 168
        Width = 936
        Height = 552
        Anchors = [akLeft, akTop, akRight, akBottom]
        Columns = <
          item
            FieldName = 'Order'
            Width = 100
          end
          item
            FieldName = 'Customer'
            Width = 0
          end
          item
            FieldName = 'Country'
            Width = 130
          end
          item
            Alignment = taCenter
            FieldName = 'Date'
            Width = 110
          end
          item
            Alignment = taRightJustify
            FieldName = 'Qty'
            Width = 80
            Aggregate = gaSum
          end
          item
            Alignment = taRightJustify
            FieldName = 'Amount'
            Width = 120
            Aggregate = gaSum
          end
          item
            Alignment = taCenter
            FieldName = 'Paid'
            Width = 70
            Kind = ckCheck
          end>
        DataSource = dsOrders
        ColumnResize = True
        ColumnMenu = True
        ColumnMove = True
        AllowInsert = True
        AllowDelete = True
        Bands = 'Order=Order;Customer;Country;Date|Figures=Qty;Amount;Paid'
      end
    end
    object pgData: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      DesignSize = (
        1000
        752)
      object lblData: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Data binding'
        TextStyle = tsTitle
      end
      object lblDataDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 936
        Height = 24
        Caption = 
          'LiveBindings link a TFDMemTable to the list and to the editors, ' +
          'without code. The commands are TActions: they enable themselves.'
      end
      object cbData: TWUICommandBar
        Left = 32
        Top = 108
        Width = 900
        Height = 48
        Items = <
          item
            Action = actNew
            Icon = 'Add'
          end
          item
            Action = actSave
            Icon = 'Save'
          end
          item
            Action = actCancel
            Icon = 'Undo'
          end
          item
            Action = actDelete
            Icon = 'Delete'
          end>
        CommandsAlign = caLeft
      end
      object lvPeople: TWUIListView
        Left = 32
        Top = 172
        Width = 320
        Height = 556
        Anchors = [akLeft, akTop, akBottom]
        Items = <>
        ExplicitHeight = 539
      end
      object edtPName: TWUIEdit
        Left = 384
        Top = 172
        Width = 400
        Height = 60
        Header = 'Name'
        Text = ''
      end
      object edtPEmail: TWUIEdit
        Left = 384
        Top = 248
        Width = 400
        Height = 60
        Header = 'Email'
        Text = ''
      end
      object cbPCountry: TWUIComboBox
        Left = 384
        Top = 324
        Width = 400
        Height = 60
        Header = 'Country (lookup table)'
      end
      object nbPAge: TWUINumberBox
        Left = 384
        Top = 400
        Width = 180
        Height = 60
        Header = 'Age'
      end
      object chkPActive: TWUICheckBox
        Left = 600
        Top = 428
        Width = 184
        Height = 32
        Caption = 'Active'
      end
      object dpPBirth: TWUIDatePicker
        Left = 384
        Top = 476
        Width = 400
        Height = 60
        Header = 'Date of birth'
      end
      object lblDataState: TWUILabel
        Left = 384
        Top = 552
        Width = 400
        Height = 24
        TextStyle = tsCaption
      end
      object slLinked: TWUISlider
        Left = 384
        Top = 600
        Width = 400
        Height = 60
        Position = 40
        Header = 'Control to control: the slider drives the progress bar'
      end
      object pbLinked: TWUIProgressBar
        Left = 384
        Top = 680
        Width = 400
        Height = 24
        Position = 40
      end
    end
    object pgMedia: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblMedia: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Media'
        TextStyle = tsTitle
      end
      object lblMediaDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 936
        Height = 24
        Caption = 
          'TWUIImage (TPicture or Source, native Stretch), TWUIMediaPlayer ' +
          '(MediaPlayerElement with its transport controls) and TWUIShape.'
      end
      object imgPhoto: TWUIImage
        Left = 32
        Top = 120
        Width = 600
        Height = 400
        ContextMenu = cbfEdit
        Stretch = isUniformToFill
      end
      object rbStretch: TWUIRadioButtons
        Left = 664
        Top = 120
        Width = 280
        Height = 196
        ItemIndex = 3
        Items.Strings = (
          'None'
          'Fill'
          'Uniform'
          'Uniform to fill')
        Header = 'Stretch'
        OnChange = rbStretchChange
      end
      object slImgWidth: TWUISlider
        Left = 664
        Top = 332
        Width = 280
        Height = 60
        Max = 600
        Min = 150
        Position = 600
        Header = 'Width'
        OnChange = slImgWidthChange
      end
      object mpSound: TWUIMediaPlayer
        Left = 32
        Top = 540
        Width = 600
        Height = 112
        Source = 'C:\Windows\Media\Windows Notify System Generic.wav'
      end
      object pnlShapes: TWUIPanel
        Left = 664
        Top = 416
        Width = 280
        Height = 236
        object lblShapes: TWUILabel
          Left = 16
          Top = 12
          Width = 248
          Height = 24
          Caption = 'Shapes (TWUIShape)'
          TextStyle = tsBodyStrong
        end
        object shpRect: TWUIShape
          Left = 16
          Top = 52
          Width = 72
          Height = 72
          RadiusX = 8
          RadiusY = 8
        end
        object shpCircle: TWUIShape
          Left = 104
          Top = 52
          Width = 72
          Height = 72
          Fill = 3368652
          Shape = wstEllipse
        end
        object shpRing: TWUIShape
          Left = 192
          Top = 52
          Width = 72
          Height = 72
          Fill = clNone
          Shape = wstEllipse
          Stroke = clDefault
          StrokeThickness = 4
        end
        object shpBar: TWUIShape
          Left = 16
          Top = 148
          Width = 248
          Height = 16
          RadiusX = 8
          RadiusY = 8
          Fill = 3381606
        end
        object shpFrame: TWUIShape
          Left = 16
          Top = 180
          Width = 248
          Height = 36
          RadiusX = 4
          RadiusY = 4
          Fill = clNone
          Stroke = clDefault
          StrokeThickness = 2
        end
      end
    end
    object pgFlip: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblFlip: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Flip view'
        TextStyle = tsTitle
      end
      object lblFlipDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 936
        Height = 24
        Caption = 
          'TWUIFlipView: pages designed in the form designer, then images (' +
          'Images). TWUIPipsPager follows it through its FlipView property.'
      end
      object fvGallery: TWUIFlipView
        Left = 32
        Top = 120
        Width = 640
        Height = 380
        Stretch = isUniformToFill
        OnChange = fvGalleryChange
        object pgFlipWelcome: TWUIFlipViewPage
          Left = 0
          Top = 0
          Width = 640
          Height = 380
          Align = alClient
          object lblFlipWelcome: TWUILabel
            Left = 48
            Top = 48
            Width = 540
            Height = 40
            Caption = 'Welcome'
            TextStyle = tsTitle
          end
          object lblFlipWelcomeText: TWUILabel
            Left = 48
            Top = 104
            Width = 540
            Height = 72
            Caption = 
              'This page is a TWUIFlipViewPage: controls are dropped on it in t' +
              'he designer, like on a tab sheet. Use the arrows, the mouse whee' +
              'l, the keyboard or the pips below.'
            WordWrap = True
          end
          object btnFlipNext: TWUIButton
            Left = 48
            Top = 200
            Width = 160
            Height = 32
            Accent = True
            Caption = 'Next'
            OnClick = btnFlipNextClick
          end
        end
        object pgFlipPhoto: TWUIFlipViewPage
          Left = 0
          Top = 0
          Width = 640
          Height = 380
          Align = alClient
          object imgFlip: TWUIImage
            Left = 0
            Top = 0
            Width = 640
            Height = 380
            Align = alClient
            Stretch = isUniformToFill
          end
          object lblFlipPhoto: TWUILabel
            Left = 24
            Top = 320
            Width = 400
            Height = 36
            Caption = 'A page with a TWUIImage'
            TextStyle = tsSubtitle
          end
        end
      end
      object ppGallery: TWUIPipsPager
        Left = 292
        Top = 512
        Width = 120
        Height = 24
        FlipView = fvGallery
      end
      object lblFlipState: TWUILabel
        Left = 32
        Top = 552
        Width = 640
        Height = 24
        Caption = 'Item 1 of 2'
      end
      object ppGalleryVert: TWUIPipsPager
        Left = 696
        Top = 190
        Width = 40
        Height = 200
        FlipView = fvGallery
        NextButtonVisibility = pbVisible
        Orientation = orVertical
        PreviousButtonVisibility = pbVisible
      end
    end
    object pgItems: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblItems: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Items view'
        TextStyle = tsTitle
      end
      object lblItemsDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 936
        Height = 24
        Caption = 
          'TWUIItemsView: the native ItemsView, with a native layout (stack' +
          ', uniform grid, lined flow) and an item template.'
      end
      object ivPhotos: TWUIItemsView
        Left = 32
        Top = 112
        Width = 640
        Height = 600
        Items = <>
        IsItemInvokedEnabled = True
        ItemHeight = 190
        ItemTemplate = itCard
        ItemWidth = 190
        Layout = ilUniformGrid
        OnChange = ivPhotosChange
        OnItemInvoked = ivPhotosItemInvoked
      end
      object rbItemsLayout: TWUIRadioButtons
        Left = 696
        Top = 112
        Width = 260
        Height = 156
        ItemIndex = 1
        Items.Strings = (
          'Stack'
          'Uniform grid'
          'Lined flow')
        Header = 'Layout'
        OnChange = rbItemsLayoutChange
      end
      object rbItemsTemplate: TWUIRadioButtons
        Left = 696
        Top = 284
        Width = 260
        Height = 188
        ItemIndex = 1
        Items.Strings = (
          'Row'
          'Card'
          'Tile'
          'Photo')
        Header = 'Item template'
        OnChange = rbItemsTemplateChange
      end
      object lblItemsState: TWUILabel
        Left = 696
        Top = 488
        Width = 260
        Height = 72
        Caption = 'Click an item'
        WordWrap = True
      end
    end
    object pgZoom: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblZoom: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Semantic zoom'
        TextStyle = tsTitle
      end
      object lblZoomDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 936
        Height = 24
        Caption = 
          'TWUISemanticZoom: a grouped TWUIListView (Items[].Group) and the' +
          ' grid of its groups.'
      end
      object szContacts: TWUISemanticZoom
        Left = 32
        Top = 112
        Width = 360
        Height = 600
        OnViewChangeCompleted = szContactsViewChangeCompleted
        object lvZoomContacts: TWUIListView
          Left = 0
          Top = 0
          Width = 360
          Height = 600
          Align = alClient
          Items = <>
          OnChange = lvZoomContactsChange
        end
      end
      object btnZoomToggle: TWUIButton
        Left = 416
        Top = 112
        Width = 200
        Height = 32
        Caption = 'Show the groups'
        OnClick = btnZoomToggleClick
      end
      object lblZoomHelp: TWUILabel
        Left = 416
        Top = 160
        Width = 400
        Height = 96
        Caption = 
          'Click a letter header, use Ctrl + mouse wheel or the button abov' +
          'e to see all the groups, then pick a letter to jump to it.'
        WordWrap = True
      end
      object lblZoomState: TWUILabel
        Left = 416
        Top = 272
        Width = 400
        Height = 24
        TextStyle = tsCaption
      end
    end
    object pgActivation: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblActivation: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Activation'
        TextStyle = tsTitle
      end
      object lblActivationDesc: TWUILabel
        Left = 32
        Top = 72
        Width = 900
        Height = 48
        Caption = 
          'How the Gallery was started (WUIGetActivation): launch, file, li' +
          'nk, sign-in or notification. It is single-instance: a link or a ' +
          'file opened while it runs comes to this page (WUIOnActivated).'
        WordWrap = True
      end
      object lblActLaunchHdr: TWUILabel
        Left = 32
        Top = 136
        Width = 900
        Height = 28
        Caption = 'This launch'
        TextStyle = tsSubtitle
      end
      object lblActLaunch: TWUILabel
        Left = 32
        Top = 172
        Width = 900
        Height = 24
        Caption = '-'
      end
      object lblActRegHdr: TWUILabel
        Left = 32
        Top = 224
        Width = 900
        Height = 28
        Caption = 'Register (unpackaged app)'
        TextStyle = tsSubtitle
      end
      object lblActRegInfo: TWUILabel
        Left = 32
        Top = 260
        Width = 900
        Height = 48
        Caption = 
          'winuigallery: links and .wuigallery files, in the current user'#39 +
          's registry, without administrator rights (ActivationRegistrationMa' +
          'nager). A packaged app declares them in its manifest (make-msix.' +
          'ps1 -Protocols, -FileTypes).'
        WordWrap = True
      end
      object btnActRegister: TWUIButton
        Left = 32
        Top = 316
        Width = 260
        Height = 32
        Accent = True
        Caption = 'Register link and file type'
        OnClick = btnActRegisterClick
      end
      object btnActUnregister: TWUIButton
        Left = 304
        Top = 316
        Width = 160
        Height = 32
        Caption = 'Unregister'
        OnClick = btnActUnregisterClick
      end
      object lblActRegState: TWUILabel
        Left = 480
        Top = 322
        Width = 450
        Height = 24
        Caption = '-'
      end
      object lblActTryHdr: TWUILabel
        Left = 32
        Top = 372
        Width = 900
        Height = 28
        Caption = 'Try it'
        TextStyle = tsSubtitle
      end
      object btnActLink: TWUIButton
        Left = 32
        Top = 408
        Width = 300
        Height = 32
        Caption = 'Open winuigallery:hello?from=gallery'
        OnClick = btnActLinkClick
      end
      object btnActFile: TWUIButton
        Left = 344
        Top = 408
        Width = 260
        Height = 32
        Caption = 'Open a .wuigallery file'
        OnClick = btnActFileClick
      end
      object lblActForwardHdr: TWUILabel
        Left = 32
        Top = 464
        Width = 900
        Height = 28
        Caption = 'Forwarded to this window (WUIOnActivated)'
        TextStyle = tsSubtitle
      end
      object lstActivations: TWUIListBox
        Left = 32
        Top = 500
        Width = 900
        Height = 200
      end
    end
    object pgSettings: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblSettings: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 40
        Caption = 'Settings'
        TextStyle = tsTitle
      end
      object rbTheme: TWUIRadioButtons
        Left = 32
        Top = 84
        Width = 400
        Height = 156
        ItemIndex = 0
        Items.Strings = (
          'System'
          'Light'
          'Dark')
        Header = 'Theme'
        OnChange = rbThemeChange
      end
      object rbBackdrop: TWUIRadioButtons
        Left = 32
        Top = 256
        Width = 400
        Height = 196
        ItemIndex = 1
        Items.Strings = (
          'None'
          'Mica'
          'Mica Alt'
          'Acrylic')
        Header = 'Window backdrop'
        OnChange = rbBackdropChange
      end
      object tsCompact: TWUIToggleSwitch
        Left = 32
        Top = 468
        Width = 400
        Height = 60
        Header = 'Compact density'
        OnClick = tsCompactClick
      end
      object cbSkin: TWUIComboBox
        Left = 32
        Top = 544
        Width = 400
        Height = 60
        Header = 'Skin'
        OnChange = cbSkinChange
      end
      object lblSkinInfo: TWUILabel
        Left = 32
        Top = 616
        Width = 700
        Height = 72
        Caption =
          'Skins made with WinUI Skin Designer (Skins folder): they change t' +
          'he look of the controls, not only their colors. Fluent: no skin. ' +
          'A skin that sets the height of the fields turns the compact dens' +
          'ity off.'
        TextColor = tcSecondary
        WordWrap = True
      end
    end
    object pgHome: TWUIPanel
      Left = 240
      Top = 0
      Width = 1000
      Height = 752
      Align = alClient
      AutoScroll = True
      PanelStyle = psNone
      ExplicitWidth = 994
      ExplicitHeight = 735
      object lblHome: TWUILabel
        Left = 32
        Top = 24
        Width = 700
        Height = 65
        Caption = 'WinUI for Delphi Gallery'
        TextStyle = tsTitleLarge
      end
      object lblHomeDesc: TWUILabel
        Left = 32
        Top = 80
        Width = 900
        Height = 58
        Caption = 
          'Native WinUI 3 controls, placed in the Delphi form designer like' +
          ' VCL controls: properties in the Object Inspector, generated eve' +
          'nt handlers, LiveBindings. This application is itself a WinUI fo' +
          'r Delphi form.'
        WordWrap = True
      end
      object ibTip: TWUIInfoBar
        Left = 32
        Top = 144
        Width = 900
        Height = 52
        Closable = False
        Message = 
          'Change the theme and the backdrop (Mica, Acrylic) in Settings, a' +
          't the bottom of the pane.'
        Title = 'Tip'
      end
      object pnlCard1: TWUIPanel
        Left = 32
        Top = 220
        Width = 440
        Height = 150
        Padding.Left = 20
        Padding.Top = 16
        Padding.Right = 20
        Padding.Bottom = 16
        object lblCard1: TWUILabel
          Left = 20
          Top = 16
          Width = 400
          Height = 28
          Align = alTop
          Caption = '100% WinUI applications'
          TextStyle = tsSubtitle
        end
        object lblCard1Text: TWUILabel
          Left = 20
          Top = 44
          Width = 400
          Height = 90
          Align = alClient
          Caption = 
            'TWinUIForm: real WinUI 3 windows, with a native title bar, Mica ' +
            'backdrop, menus, NavigationView and dialogs.'
          WordWrap = True
        end
      end
      object pnlCard2: TWUIPanel
        Left = 492
        Top = 220
        Width = 440
        Height = 150
        Padding.Left = 20
        Padding.Top = 16
        Padding.Right = 20
        Padding.Bottom = 16
        object lblCard2: TWUILabel
          Left = 20
          Top = 16
          Width = 400
          Height = 28
          Align = alTop
          Caption = 'WinUI inside the VCL'
          TextStyle = tsSubtitle
        end
        object lblCard2Text: TWUILabel
          Left = 20
          Top = 44
          Width = 400
          Height = 90
          Align = alClient
          Caption = 
            'TWUIHost: a WinUI 3 area inside an existing VCL form, next to VC' +
            'L controls and third-party components.'
          WordWrap = True
        end
      end
      object ppAuthor: TWUIPersonPicture
        Left = 32
        Top = 400
        Width = 64
        Height = 64
        BadgeNumber = 3
        DisplayName = 'Jane Doe'
      end
      object lblAuthor: TWUILabel
        Left = 112
        Top = 412
        Width = 500
        Height = 40
        Caption = 'Jane Doe: three new messages'
      end
    end
  end
  object cmExport: TWUIContextMenu
    Items = <
      item
        Caption = 'PDF'
        Glyph = 'Document'
      end
      item
        Caption = 'Excel'
        Glyph = 'ViewAll'
      end>
    Left = 1100
    Top = 8
  end
  object bnApp: TWUIBadgeNotification
    Left = 980
    Top = 104
  end
  object fopPicker: TWUIFileOpenPicker
    Left = 1020
    Top = 104
  end
  object fspPicker: TWUIFileSavePicker
    SuggestedStartLocation = plDocumentsLibrary
    DefaultFileExtension = '.txt'
    FileTypeChoices.Strings = (
      'Plain text=.txt'
      'Markdown=.md;.markdown')
    SuggestedFileName = 'notes'
    Left = 1060
    Top = 104
  end
  object fdpPicker: TWUIFolderPicker
    Left = 1100
    Top = 104
  end
  object cdDelete: TWUIContentDialog
    CloseButtonText = 'Cancel'
    Content = 
      'The 3 selected files will be deleted. You can also archive them ' +
      'instead.'
    DefaultButton = dbClose
    PrimaryButtonText = 'Delete'
    SecondaryButtonText = 'Archive'
    Title = 'Delete these files?'
    Left = 1140
    Top = 104
  end
  object cbfEdit: TWUICommandBarFlyout
    Items = <
      item
        Caption = 'Cut'
        Icon = 'Cut'
      end
      item
        Caption = 'Copy'
        Icon = 'Copy'
      end
      item
        Caption = 'Paste'
        Icon = 'Paste'
      end
      item
        Caption = 'Share'
        Icon = 'Share'
      end
      item
        Caption = 'Select all'
        Icon = 'SelectAll'
        Placement = cpSecondary
      end
      item
        Caption = 'Undo'
        ShortCut = 16474
        Icon = 'Undo'
        Placement = cpSecondary
      end>
    OnItemClick = cbfEditItemClick
    Left = 1060
    Top = 56
  end
  object cmBullets: TWUIContextMenu
    Items = <
      item
        Caption = 'Bullets'
        Glyph = 'Bullets'
      end
      item
        Caption = 'Numbers'
      end
      item
        Caption = 'Letters'
      end>
    OnItemClick = cmBulletsItemClick
    Left = 1100
    Top = 56
  end
  object cmSave: TWUIContextMenu
    Items = <
      item
        Caption = 'Save as...'
        Glyph = 'SaveLocal'
      end>
    Left = 1140
    Top = 8
  end
  object ttHelp: TWUITeachingTip
    CloseCaption = 'Got it'
    Glyph = 'Help'
    Subtitle = 'TWUITeachingTip: non-visual, like a TBalloonHint'
    Target = btnTip
    Text = 
      'The tip points at the control set in Target and appears when Sho' +
      'w is called.'
    Title = 'Teaching tip'
    Left = 1180
    Top = 8
  end
  object cmContact: TWUIContextMenu
    Items = <
      item
        Caption = 'Send an email'
        Glyph = 'Mail'
      end
      item
        Caption = 'Call'
        Glyph = 'Phone'
      end
      item
        Kind = mkSeparator
      end
      item
        Caption = 'Remove from the list'
        Glyph = 'Delete'
      end>
    OnItemClick = cmContactItemClick
    Left = 1100
    Top = 64
  end
  object alData: TActionList
    Left = 1140
    Top = 64
    object actNew: TAction
      Caption = 'New'
      OnExecute = actNewExecute
      OnUpdate = actNewUpdate
    end
    object actSave: TAction
      Caption = 'Save'
      OnExecute = actSaveExecute
      OnUpdate = actEditingUpdate
    end
    object actCancel: TAction
      Caption = 'Cancel'
      OnExecute = actCancelExecute
      OnUpdate = actEditingUpdate
    end
    object actDelete: TAction
      Caption = 'Delete'
      OnExecute = actDeleteExecute
      OnUpdate = actDeleteUpdate
    end
  end
  object mtPeople: TFDMemTable
    AfterInsert = mtPeopleStateChange
    AfterEdit = mtPeopleStateChange
    AfterPost = mtPeopleStateChange
    AfterCancel = mtPeopleStateChange
    AfterDelete = mtPeopleStateChange
    AfterScroll = mtPeopleStateChange
    FieldDefs = <
      item
        Name = 'Name'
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
        Name = 'Birth'
        DataType = ftDate
      end
      item
        Name = 'Active'
        DataType = ftBoolean
      end
      item
        Name = 'Country'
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
    Left = 1100
    Top = 120
  end
  object bsPeople: TBindSourceDB
    DataSet = mtPeople
    ScopeMappings = <>
    Left = 1100
    Top = 176
  end
  object mtCountries: TFDMemTable
    FieldDefs = <
      item
        Name = 'Code'
        DataType = ftString
        Size = 2
      end
      item
        Name = 'Label'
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
    Left = 1180
    Top = 120
  end
  object bsCountries: TBindSourceDB
    DataSet = mtCountries
    ScopeMappings = <>
    Left = 1180
    Top = 176
  end
  object mtProjects: TFDMemTable
    FieldDefs = <
      item
        Name = 'Name'
        DataType = ftString
        Size = 40
      end
      item
        Name = 'Country'
        DataType = ftString
        Size = 2
      end
      item
        Name = 'Tags'
        DataType = ftString
        Size = 200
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
    Left = 1260
    Top = 120
  end
  object bsProjects: TBindSourceDB
    DataSet = mtProjects
    ScopeMappings = <>
    Left = 1260
    Top = 176
  end
  object mtTags: TFDMemTable
    FieldDefs = <
      item
        Name = 'Name'
        DataType = ftString
        Size = 30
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
    Left = 1340
    Top = 120
  end
  object bsTags: TBindSourceDB
    DataSet = mtTags
    ScopeMappings = <>
    Left = 1340
    Top = 176
  end
  object mtWorld: TFDMemTable
    FieldDefs = <
      item
        Name = 'Code'
        DataType = ftString
        Size = 2
      end
      item
        Name = 'Name'
        DataType = ftString
        Size = 40
      end
      item
        Name = 'Capital'
        DataType = ftString
        Size = 40
      end
      item
        Name = 'Continent'
        DataType = ftString
        Size = 20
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
    Left = 1420
    Top = 120
  end
  object dsWorld: TDataSource
    DataSet = mtWorld
    Left = 1420
    Top = 176
  end
  object dsOrders: TDataSource
    Left = 1420
    Top = 232
  end
  object blData: TBindingsList
    Methods = <>
    OutputConverters = <>
    Left = 1140
    Top = 232
    object lnkList: TLinkListControlToField
      Category = 'Quick Bindings'
      DataSource = bsPeople
      FieldName = 'Name'
      Control = lvPeople
      FillExpressions = <
        item
          SourceMemberName = 'Email'
          ControlMemberName = 'Description'
        end
        item
          SourceMemberName = 'Active'
          ControlMemberName = 'Icon'
          CustomFormat = 'IfThen(AsBoolean, "Contact", "BlockContact")'
        end>
      FillHeaderExpressions = <>
      FillBreakGroups = <>
    end
    object lnkName: TLinkControlToField
      Category = 'Quick Bindings'
      DataSource = bsPeople
      FieldName = 'Name'
      Control = edtPName
      Track = True
    end
    object lnkEmail: TLinkControlToField
      Category = 'Quick Bindings'
      DataSource = bsPeople
      FieldName = 'Email'
      Control = edtPEmail
      Track = True
    end
    object lnkAge: TLinkControlToField
      Category = 'Quick Bindings'
      DataSource = bsPeople
      FieldName = 'Age'
      Control = nbPAge
      Track = True
    end
    object lnkBirth: TLinkControlToField
      Category = 'Quick Bindings'
      DataSource = bsPeople
      FieldName = 'Birth'
      Control = dpPBirth
      Track = True
    end
    object lnkActive: TLinkControlToField
      Category = 'Quick Bindings'
      DataSource = bsPeople
      FieldName = 'Active'
      Control = chkPActive
      Track = True
    end
    object lnkCountry: TLinkFillControlToField
      Category = 'Quick Bindings'
      DataSource = bsPeople
      FieldName = 'Country'
      Control = cbPCountry
      Track = True
      FillDataSource = bsCountries
      FillValueFieldName = 'Code'
      FillDisplayFieldName = 'Label'
      AutoFill = True
      FillExpressions = <>
      FillHeaderExpressions = <>
      FillBreakGroups = <>
    end
    object lnkSlider: TLinkControlToProperty
      Category = 'Quick Bindings'
      Control = slLinked
      Track = True
      Component = pbLinked
      ComponentProperty = 'Position'
    end
    object lnkExtProjects: TLinkListControlToField
      Category = 'Quick Bindings'
      DataSource = bsProjects
      FieldName = 'Name'
      Control = lstExtProjects
      FillExpressions = <>
      FillHeaderExpressions = <>
      FillBreakGroups = <>
    end
    object lnkExtCountry: TLinkFillControlToField
      Category = 'Quick Bindings'
      DataSource = bsProjects
      FieldName = 'Country'
      Control = cbExtProjCountry
      Track = True
      FillDataSource = bsCountries
      FillValueFieldName = 'Code'
      FillDisplayFieldName = 'Label'
      AutoFill = True
      FillExpressions = <>
      FillHeaderExpressions = <>
      FillBreakGroups = <>
    end
    object lnkExtLookup: TLinkControlToField
      Category = 'Quick Bindings'
      DataSource = bsProjects
      FieldName = 'Country'
      Control = lcbExtProjCountry
      Track = True
    end
    object lnkExtTags: TLinkFillControlToField
      Category = 'Quick Bindings'
      DataSource = bsProjects
      FieldName = 'Tags'
      Control = mcbExtProjTags
      Track = True
      FillDataSource = bsTags
      FillDisplayFieldName = 'Name'
      AutoFill = True
      FillExpressions = <>
      FillHeaderExpressions = <>
      FillBreakGroups = <>
    end
    object lnkExtTagsLabel: TLinkPropertyToField
      Category = 'Quick Bindings'
      DataSource = bsProjects
      FieldName = 'Tags'
      Component = lblExtProjTags
      CustomFormat = '"Tags field: " + %s'
      ComponentProperty = 'Caption'
    end
  end
  object ntfGallery: TWUINotification
    Buttons.Strings = (
      'Open the gallery'
      'Dismiss')
    OnActivated = ntfGalleryActivated
    Left = 1120
    Top = 680
  end
end
