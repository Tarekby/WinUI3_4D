object frmShowcase: TfrmShowcase
  Left = 0
  Top = 0
  Backdrop = bdMica
  Caption = 'Designer Showcase'
  ClientHeight = 820
  ClientWidth = 1180
  Color = 15987699
  Constraints.MinHeight = 600
  Constraints.MinWidth = 960
  Font.Charset = DEFAULT_CHARSET
  Font.Color = clWindowText
  Font.Height = -12
  Font.Name = 'Segoe UI'
  Font.Style = []
  Position = poScreenCenter
  OnCreate = FormCreate
  OnWindowModeChange = FormWindowModeChange
  TextHeight = 15
  object nav: TWUINavigationView
    Left = 0
    Top = 0
    Width = 1180
    Height = 820
    Align = alClient
    Items = <
      item
        Caption = 'Home'
        Icon = 'Home'
        Page = pgHome
      end
      item
        Caption = 'Samples'
        Header = True
      end
      item
        Caption = 'Controls'
        Icon = 'Edit'
        Page = pgControls
      end
      item
        Caption = 'Customers'
        Icon = 'People'
        Badge = 0
        Page = pgCustomers
      end
      item
        Caption = 'Collections'
        Icon = 'Library'
        Page = pgCollections
      end
      item
        Caption = 'Dialogs and menus'
        Icon = 'Message'
        Page = pgDialogs
      end
      item
        Caption = 'Styles and colors'
        Icon = 'E790'
        Page = pgStyles
      end
      item
        Caption = 'Motion'
        Icon = 'Play'
        Page = pgMotion
      end
      item
        Caption = 'Drag and drop'
        Icon = 'Copy'
        Page = pgTransfer
      end
      item
        Caption = 'About'
        Icon = 'Help'
        Selectable = False
        Footer = True
      end>
    BackButtonVisible = True
    PaneTitle = 'Designer Showcase'
    SearchHint = 'Find a customer'
    SearchVisible = True
    SettingsCaption = 'Settings'
    SettingsPage = pgSettings
    OnChange = navChange
    OnItemClick = navItemClick
    OnBackRequested = navBackRequested
    OnSearchSubmit = navSearchSubmit
    object pgHome: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object lblHomeTitle: TWUILabel
        Left = 32
        Top = 24
        Width = 880
        Height = 48
        Caption = 'Welcome to WinUI for Delphi'
        TextStyle = tsTitleLarge
      end
      object lblHomeSub: TWUILabel
        Left = 32
        Top = 76
        Width = 880
        Height = 24
        Caption = 'Native WinUI 3 controls placed in the Delphi form designer, driven by Delphi event handlers and a FireDAC table.'
      end
      object ibHome: TWUIInfoBar
        Left = 32
        Top = 112
        Width = 880
        Height = 52
        Message = 'Pages are panels placed in the form designer; customers are a TFDMemTable in a TWUIDataGrid.'
        Title = 'How this app is built'
      end
      object pnlCount: TWUIPanel
        Left = 32
        Top = 184
        Width = 280
        Height = 124
        object lblCountCap: TWUILabel
          Left = 20
          Top = 16
          Width = 240
          Height = 24
          Caption = 'Customers'
        end
        object lblCount: TWUILabel
          Left = 20
          Top = 44
          Width = 240
          Height = 40
          Caption = '0'
          TextStyle = tsTitle
        end
      end
      object pnlActive: TWUIPanel
        Left = 332
        Top = 184
        Width = 280
        Height = 124
        object lblActiveCap: TWUILabel
          Left = 20
          Top = 16
          Width = 240
          Height = 24
          Caption = 'Active'
        end
        object lblActive: TWUILabel
          Left = 20
          Top = 44
          Width = 240
          Height = 40
          Caption = '0'
          TextStyle = tsTitle
        end
        object pbActive: TWUIProgressBar
          Left = 20
          Top = 86
          Width = 240
          Height = 8
        end
        object lblActivePct: TWUILabel
          Left = 20
          Top = 96
          Width = 240
          Height = 20
          Caption = '0 % of all customers'
          TextStyle = tsCaption
        end
      end
      object pnlRevenue: TWUIPanel
        Left = 632
        Top = 184
        Width = 280
        Height = 124
        object lblRevenueCap: TWUILabel
          Left = 20
          Top = 16
          Width = 240
          Height = 24
          Caption = 'Total revenue'
        end
        object lblRevenue: TWUILabel
          Left = 20
          Top = 44
          Width = 240
          Height = 40
          Caption = '$0'
          TextStyle = tsTitle
        end
      end
      object lblExplore: TWUILabel
        Left = 32
        Top = 332
        Width = 400
        Height = 28
        Caption = 'Explore'
        TextStyle = tsSubtitle
      end
      object pnlGoControls: TWUIPanel
        Left = 32
        Top = 372
        Width = 430
        Height = 156
        object lblGoControls: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 24
          Caption = 'Controls'
          TextStyle = tsBodyStrong
        end
        object lblGoControlsText: TWUILabel
          Left = 20
          Top = 44
          Width = 390
          Height = 44
          Caption = 'Buttons, inputs, pickers and sliders, with Delphi event handlers.'
          WordWrap = True
        end
        object btnGoControls: TWUIButton
          Left = 20
          Top = 104
          Width = 160
          Height = 32
          Accent = True
          Caption = 'Open controls'
          OnClick = btnGoControlsClick
        end
      end
      object pnlGoCustomers: TWUIPanel
        Left = 482
        Top = 372
        Width = 430
        Height = 156
        object lblGoCustomers: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 24
          Caption = 'Customers (data)'
          TextStyle = tsBodyStrong
        end
        object lblGoCustomersText: TWUILabel
          Left = 20
          Top = 44
          Width = 390
          Height = 44
          Caption = 'A TFDMemTable in a TWUIDataGrid: filter, sort, add with validation, edit in a dialog.'
          WordWrap = True
        end
        object btnGoCustomers: TWUIButton
          Left = 20
          Top = 104
          Width = 160
          Height = 32
          Caption = 'Open customers'
          OnClick = btnGoCustomersClick
        end
      end
      object pnlGoCollections: TWUIPanel
        Left = 32
        Top = 544
        Width = 430
        Height = 156
        object lblGoCollections: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 24
          Caption = 'Collections'
          TextStyle = tsBodyStrong
        end
        object lblGoCollectionsText: TWUILabel
          Left = 20
          Top = 44
          Width = 390
          Height = 44
          Caption = 'Tabs, TreeView, ListView, FlipView with PipsPager, calendar.'
          WordWrap = True
        end
        object btnGoCollections: TWUIButton
          Left = 20
          Top = 104
          Width = 160
          Height = 32
          Caption = 'Open collections'
          OnClick = btnGoCollectionsClick
        end
      end
      object pnlGoDialogs: TWUIPanel
        Left = 482
        Top = 544
        Width = 430
        Height = 156
        object lblGoDialogs: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 24
          Caption = 'Dialogs and menus'
          TextStyle = tsBodyStrong
        end
        object lblGoDialogsText: TWUILabel
          Left = 20
          Top = 44
          Width = 390
          Height = 44
          Caption = 'Content dialogs, a dialog designed as a form, teaching tip, flyout, menu bar and command bar.'
          WordWrap = True
        end
        object btnGoDialogs: TWUIButton
          Left = 20
          Top = 104
          Width = 160
          Height = 32
          Caption = 'Open dialogs'
          OnClick = btnGoDialogsClick
        end
      end
      object hlHomeDocs: TWUIHyperlink
        Left = 32
        Top = 716
        Width = 260
        Height = 32
        Caption = 'WinUI 3 documentation'
        URL = 'https://learn.microsoft.com/windows/apps/winui/winui3/'
      end
    end
    object pgControls: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object lblControlsTitle: TWUILabel
        Left = 32
        Top = 24
        Width = 880
        Height = 40
        Caption = 'Controls'
        TextStyle = tsTitle
      end
      object ibStatus: TWUIInfoBar
        Left = 32
        Top = 72
        Width = 880
        Height = 52
        Anchors = [akLeft, akTop, akRight]
        Closable = False
        Message = 'Use any control: its Delphi handler reports here.'
        Title = 'Last action'
      end
      object svControls: TWUIScrollView
        Left = 0
        Top = 136
        Width = 940
        Height = 636
        Anchors = [akLeft, akTop, akRight, akBottom]
        object pnlControls: TWUIPanel
          Left = 0
          Top = 0
          Width = 920
          Height = 1060
          PanelStyle = psNone
          object pnlButtons: TWUIPanel
            Left = 32
            Top = 0
            Width = 430
            Height = 196
            object lblButtons: TWUILabel
              Left = 20
              Top = 16
              Width = 390
              Height = 28
              Caption = 'Buttons'
              TextStyle = tsSubtitle
            end
            object btnPlain: TWUIButton
              Left = 20
              Top = 56
              Width = 96
              Height = 32
              Caption = 'Button'
              OnClick = ButtonClick
            end
            object btnAccent: TWUIButton
              Left = 124
              Top = 56
              Width = 96
              Height = 32
              Accent = True
              Caption = 'Accent'
              OnClick = ButtonClick
            end
            object tbToggle: TWUIToggleButton
              Left = 228
              Top = 56
              Width = 96
              Height = 32
              Caption = 'Toggle'
              OnClick = tbToggleClick
            end
            object rpCount: TWUIRepeatButton
              Left = 20
              Top = 100
              Width = 140
              Height = 32
              Caption = 'Hold to count'
              OnClick = rpCountClick
            end
            object lblRepeat: TWUILabel
              Left = 172
              Top = 104
              Width = 100
              Height = 24
              Caption = '0'
            end
            object spSend: TWUISplitButton
              Left = 20
              Top = 144
              Width = 110
              Height = 32
              Caption = 'Send'
              DropDownMenu = cmSend
              OnClick = spSendClick
            end
            object ddSort: TWUIDropDownButton
              Left = 138
              Top = 144
              Width = 120
              Height = 32
              Caption = 'Sort by'
              DropDownMenu = cmSort
            end
            object hlControls: TWUIHyperlink
              Left = 266
              Top = 144
              Width = 140
              Height = 32
              Caption = 'Hyperlink'
              URL = 'https://learn.microsoft.com/windows/apps/design/controls/'
            end
          end
          object pnlSelection: TWUIPanel
            Left = 482
            Top = 0
            Width = 430
            Height = 340
            object lblSelection: TWUILabel
              Left = 20
              Top = 16
              Width = 390
              Height = 28
              Caption = 'Selection'
              TextStyle = tsSubtitle
            end
            object chkThree: TWUICheckBox
              Left = 20
              Top = 56
              Width = 300
              Height = 32
              Caption = 'Three-state check box'
              AllowGrayed = True
              OnClick = chkThreeClick
            end
            object rbShipping: TWUIRadioButtons
              Left = 20
              Top = 96
              Width = 390
              Height = 72
              Columns = 3
              Header = 'Shipping'
              Items.Strings = (
                'Standard'
                'Express'
                'Pickup')
              ItemIndex = 0
              OnChange = rbShippingChange
            end
            object tsBusy: TWUIToggleSwitch
              Left = 20
              Top = 180
              Width = 200
              Height = 60
              Header = 'Working'
              OffText = 'Idle'
              OnText = 'Busy'
              OnClick = tsBusyClick
            end
            object prBusy: TWUIProgressRing
              Left = 240
              Top = 192
              Width = 40
              Height = 40
              Active = False
            end
            object cbCountry: TWUIComboBox
              Left = 20
              Top = 256
              Width = 240
              Height = 60
              Header = 'Country'
              Items.Strings = (
                'Denmark'
                'France'
                'Germany'
                'Japan'
                'United Kingdom'
                'United States')
              TextHint = 'Choose a country'
              OnChange = cbCountryChange
            end
          end
          object pnlValues: TWUIPanel
            Left = 32
            Top = 212
            Width = 430
            Height = 300
            object lblValues: TWUILabel
              Left = 20
              Top = 16
              Width = 390
              Height = 28
              Caption = 'Values'
              TextStyle = tsSubtitle
            end
            object slVolume: TWUISlider
              Left = 20
              Top = 56
              Width = 390
              Height = 60
              Header = 'Volume'
              Position = 40
              OnChange = slVolumeChange
            end
            object pbVolume: TWUIProgressBar
              Left = 20
              Top = 124
              Width = 390
              Height = 8
              Position = 40
            end
            object nbQuantity: TWUINumberBox
              Left = 20
              Top = 148
              Width = 200
              Height = 60
              Header = 'Quantity'
              Max = 99.000000000000000000
              Min = 1.000000000000000000
              Value = 3.000000000000000000
              OnChange = nbQuantityChange
            end
            object rtStars: TWUIRating
              Left = 20
              Top = 228
              Width = 260
              Height = 32
              Caption = 'Your rating'
              Value = 3.000000000000000000
              OnChange = rtStarsChange
            end
          end
          object pnlText: TWUIPanel
            Left = 482
            Top = 356
            Width = 430
            Height = 300
            object lblText: TWUILabel
              Left = 20
              Top = 16
              Width = 390
              Height = 28
              Caption = 'Text'
              TextStyle = tsSubtitle
            end
            object edtComment: TWUIEdit
              Left = 20
              Top = 56
              Width = 390
              Height = 60
              Header = 'Comment'
              TextHint = 'Type something'
              OnChange = edtCommentChange
            end
            object pwdSecret: TWUIPasswordEdit
              Left = 20
              Top = 128
              Width = 390
              Height = 60
              Header = 'Password'
              OnChange = pwdSecretChange
            end
            object asbFruit: TWUIAutoSuggestBox
              Left = 20
              Top = 200
              Width = 390
              Height = 60
              Glyph = 'Find'
              Header = 'Fruit (suggestions)'
              Suggestions.Strings = (
                'Apple'
                'Apricot'
                'Avocado'
                'Banana'
                'Blackberry'
                'Blueberry'
                'Cherry'
                'Grape'
                'Lemon'
                'Mango'
                'Orange'
                'Strawberry')
              TextHint = 'Try a or be'
              OnSubmit = asbFruitSubmit
              OnSuggestionChosen = asbFruitSubmit
            end
          end
          object pnlDates: TWUIPanel
            Left = 32
            Top = 672
            Width = 880
            Height = 380
            object lblDates: TWUILabel
              Left = 20
              Top = 16
              Width = 400
              Height = 28
              Caption = 'Dates and colors'
              TextStyle = tsSubtitle
            end
            object dpDue: TWUIDatePicker
              Left = 20
              Top = 56
              Width = 240
              Height = 60
              Header = 'Due date'
              TextHint = 'Pick a date'
              OnChange = dpDueChange
            end
            object dsBirthday: TWUIDateSpinner
              Left = 20
              Top = 132
              Width = 300
              Height = 60
              Header = 'Birthday'
              OnChange = dsBirthdayChange
            end
            object tpAlarm: TWUITimePicker
              Left = 20
              Top = 208
              Width = 240
              Height = 60
              ClockFormat = cf24Hour
              Header = 'Alarm'
              OnChange = tpAlarmChange
            end
            object cpColor: TWUIColorPicker
              Left = 460
              Top = 16
              Width = 330
              Height = 350
              Color = 13395456
              OnChange = cpColorChange
            end
          end
        end
      end
    end
    object pgCustomers: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object lblCustomersTitle: TWUILabel
        Left = 32
        Top = 24
        Width = 560
        Height = 40
        Caption = 'Customers'
        TextStyle = tsTitle
      end
      object asbFilter: TWUIAutoSuggestBox
        Left = 32
        Top = 76
        Width = 300
        Height = 32
        Glyph = 'Filter'
        TextHint = 'Filter by name, company or city'
        OnChange = asbFilterChange
      end
      object btnClear: TWUIButton
        Left = 344
        Top = 76
        Width = 72
        Height = 32
        Caption = 'Clear'
        OnClick = btnClearClick
      end
      object chkInactive: TWUICheckBox
        Left = 428
        Top = 76
        Width = 200
        Height = 32
        Caption = 'Show inactive'
        Checked = True
        OnClick = chkInactiveClick
      end
      object gridCustomers: TWUIDataGrid
        Left = 32
        Top = 124
        Width = 560
        Height = 576
        Anchors = [akLeft, akTop, akRight, akBottom]
        Columns = <
          item
            FieldName = 'Name'
            Width = 0
          end
          item
            FieldName = 'Company'
            Width = 0
          end
          item
            FieldName = 'City'
            Width = 110
          end
          item
            Alignment = taRightJustify
            FieldName = 'Revenue'
            Width = 100
          end
          item
            FieldName = 'Tier'
            Width = 90
          end>
        DataSource = dsCustomers
        OnDblClick = gridCustomersDblClick
      end
      object lblSummary: TWUILabel
        Left = 32
        Top = 716
        Width = 140
        Height = 32
        Anchors = [akLeft, akBottom]
        Caption = '0 customers'
      end
      object btnOpen: TWUIButton
        Left = 180
        Top = 716
        Width = 80
        Height = 32
        Anchors = [akLeft, akBottom]
        Accent = True
        Caption = 'Open'
        OnClick = btnOpenClick
      end
      object btnRemove: TWUIButton
        Left = 268
        Top = 716
        Width = 90
        Height = 32
        Anchors = [akLeft, akBottom]
        Caption = 'Remove'
        OnClick = btnRemoveClick
      end
      object lblGridHint: TWUILabel
        Left = 372
        Top = 720
        Width = 260
        Height = 24
        Anchors = [akLeft, akBottom]
        Caption = 'Double-click a customer to edit it.'
        TextStyle = tsCaption
      end
      object pnlNew: TWUIPanel
        Left = 612
        Top = 24
        Width = 300
        Height = 380
        Anchors = [akTop, akRight]
        object lblNew: TWUILabel
          Left = 20
          Top = 16
          Width = 260
          Height = 28
          Caption = 'New customer'
          TextStyle = tsSubtitle
        end
        object edtNewName: TWUIEdit
          Left = 20
          Top = 56
          Width = 260
          Height = 84
          Header = 'Name'
        end
        object edtNewCompany: TWUIEdit
          Left = 20
          Top = 148
          Width = 260
          Height = 60
          Header = 'Company'
          TextHint = 'optional'
        end
        object edtNewEmail: TWUIEdit
          Left = 20
          Top = 216
          Width = 260
          Height = 84
          Header = 'E-mail'
          TextHint = 'optional'
        end
        object btnAdd: TWUIButton
          Left = 20
          Top = 320
          Width = 260
          Height = 32
          Accent = True
          Caption = 'Add customer'
          OnClick = btnAddClick
        end
      end
    end
    object pgCollections: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object lblCollectionsTitle: TWUILabel
        Left = 32
        Top = 24
        Width = 880
        Height = 40
        Caption = 'Collections'
        TextStyle = tsTitle
      end
      object lblCollStatus: TWUILabel
        Left = 32
        Top = 72
        Width = 880
        Height = 24
        Caption = 'Pick a tab, a folder, a color or a slide.'
      end
      object pgcCollections: TWUIPageControl
        Left = 32
        Top = 108
        Width = 880
        Height = 640
        Anchors = [akLeft, akTop, akRight, akBottom]
        ActivePage = tabFolders
        TabWidthMode = twSizeToContent
        OnChange = pgcCollectionsChange
        object tabFolders: TWUITabSheet
          Left = 0
          Top = 40
          Width = 880
          Height = 600
          Caption = 'Folders'
          Icon = 'Folder'
          object bcFolder: TWUIBreadcrumbBar
            Left = 16
            Top = 16
            Width = 600
            Height = 32
            Items.Strings = (
              'Folders')
            OnItemClick = bcFolderItemClick
          end
          object tvFolders: TWUITreeView
            Left = 16
            Top = 60
            Width = 400
            Height = 520
            Items = <
              item
                Caption = 'Documents'
                Expanded = True
                Icon = 'Folder'
                Nodes = <
                  item
                    Caption = 'Invoices'
                    Icon = 'Folder'
                    Nodes = <
                      item
                        Caption = '2025'
                        Icon = 'Document'
                      end
                      item
                        Caption = '2026'
                        Icon = 'Document'
                      end>
                  end
                  item
                    Caption = 'Contracts'
                    Icon = 'Folder'
                  end
                  item
                    Caption = 'Reports'
                    Icon = 'Folder'
                  end>
              end
              item
                Caption = 'Pictures'
                Icon = 'Pictures'
                Nodes = <
                  item
                    Caption = 'Holidays'
                    Icon = 'Folder'
                  end
                  item
                    Caption = 'Screenshots'
                    Icon = 'Folder'
                  end>
              end
              item
                Caption = 'Music'
                Icon = 'Audio'
              end>
            OnItemClick = tvFoldersItemClick
          end
        end
        object tabColors: TWUITabSheet
          Left = 0
          Top = 40
          Width = 880
          Height = 600
          Caption = 'Colors'
          Icon = 'FontColor'
          object lvColors: TWUIListView
            Left = 16
            Top = 16
            Width = 840
            Height = 560
            Items = <
              item
                Caption = 'Red'
                Description = '#E81123'
                Color = 2298344
              end
              item
                Caption = 'Orange'
                Description = '#F7630C'
                Color = 812023
              end
              item
                Caption = 'Yellow'
                Description = '#FFB900'
                Color = 47615
              end
              item
                Caption = 'Green'
                Description = '#16C60C'
                Color = 837142
              end
              item
                Caption = 'Blue'
                Description = '#0078D4'
                Color = 13924352
              end
              item
                Caption = 'Purple'
                Description = '#886CE4'
                Color = 14969992
              end
              item
                Caption = 'Pink'
                Description = '#E3008C'
                Color = 9175267
              end
              item
                Caption = 'Gray'
                Description = '#767676'
                Color = 7763574
              end>
            ViewStyle = lvsTiles
            OnChange = lvColorsChange
          end
        end
        object tabSlides: TWUITabSheet
          Left = 0
          Top = 40
          Width = 880
          Height = 600
          Caption = 'Slides'
          Icon = 'Slideshow'
          object fvSlides: TWUIFlipView
            Left = 16
            Top = 16
            Width = 560
            Height = 300
            OnChange = fvSlidesChange
            object pgSlide1: TWUIFlipViewPage
              Left = 0
              Top = 0
              Width = 560
              Height = 300
              Align = alClient
              object lblSlide1: TWUILabel
                Left = 40
                Top = 120
                Width = 480
                Height = 48
                Alignment = taCenter
                Caption = 'Native controls'
                TextStyle = tsTitleLarge
              end
            end
            object pgSlide2: TWUIFlipViewPage
              Left = 0
              Top = 0
              Width = 560
              Height = 300
              Align = alClient
              object lblSlide2: TWUILabel
                Left = 40
                Top = 120
                Width = 480
                Height = 48
                Alignment = taCenter
                Caption = 'Designed in the IDE'
                TextStyle = tsTitleLarge
              end
            end
            object pgSlide3: TWUIFlipViewPage
              Left = 0
              Top = 0
              Width = 560
              Height = 300
              Align = alClient
              object lblSlide3: TWUILabel
                Left = 40
                Top = 120
                Width = 480
                Height = 48
                Alignment = taCenter
                Caption = 'Driven by Delphi'
                TextStyle = tsTitleLarge
              end
            end
            object pgSlide4: TWUIFlipViewPage
              Left = 0
              Top = 0
              Width = 560
              Height = 300
              Align = alClient
              object lblSlide4: TWUILabel
                Left = 40
                Top = 120
                Width = 480
                Height = 48
                Alignment = taCenter
                Caption = 'Like a VCL form'
                TextStyle = tsTitleLarge
              end
            end
          end
          object ppSlides: TWUIPipsPager
            Left = 256
            Top = 328
            Width = 80
            Height = 24
            FlipView = fvSlides
          end
        end
        object tabCalendar: TWUITabSheet
          Left = 0
          Top = 40
          Width = 880
          Height = 600
          Caption = 'Calendar'
          Icon = 'Calendar'
          object cvCalendar: TWUICalendarView
            Left = 16
            Top = 16
            Width = 300
            Height = 360
            SelectionMode = csMultiple
            OnChange = cvCalendarChange
          end
          object expWhat: TWUIExpander
            Left = 340
            Top = 16
            Width = 480
            Height = 140
            Caption = 'What is this?'
            object lblWhat: TWUILabel
              Left = 17
              Top = 64
              Width = 440
              Height = 60
              Caption = 'CalendarView, Expander and every control here are WinUI 3 controls; the form designer only places them.'
              WordWrap = True
            end
          end
        end
      end
    end
    object pgDialogs: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object mbMain: TWUIMenuBar
        Left = 0
        Top = 0
        Width = 940
        Height = 40
        Items = <
          item
            Caption = '&File'
          end
          item
            Caption = '&New'
            Glyph = 'Document'
            Level = 1
            ShortCut = 16462
          end
          item
            Caption = '&Open...'
            Glyph = 'OpenFile'
            Level = 1
            ShortCut = 16463
          end
          item
            Caption = 'Export as'
            Level = 1
          end
          item
            Caption = 'PDF'
            Level = 2
          end
          item
            Caption = 'CSV'
            Level = 2
          end
          item
            Kind = mkSeparator
            Level = 1
          end
          item
            Caption = 'Delete everything...'
            Glyph = 'Delete'
            Level = 1
          end
          item
            Caption = '&View'
          end
          item
            Caption = 'Show status bar'
            Checked = True
            Kind = mkCheck
            Level = 1
          end
          item
            Caption = 'Small icons'
            Kind = mkRadio
            Level = 1
          end
          item
            Caption = 'Large icons'
            Checked = True
            Kind = mkRadio
            Level = 1
          end
          item
            Caption = '&Help'
          end
          item
            Caption = 'Show a tip'
            Glyph = 'Help'
            Level = 1
          end>
        OnItemClick = mbMainItemClick
      end
      object cbMain: TWUICommandBar
        Left = 0
        Top = 40
        Width = 940
        Height = 48
        Align = alTop
        CommandsAlign = caLeft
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
            Caption = 'Share'
            Icon = 'Share'
          end
          item
            Kind = ckSeparator
          end
          item
            Caption = 'Pin'
            Icon = 'Pin'
            Kind = ckToggle
          end
          item
            Caption = 'Options'
            Icon = 'Setting'
            Placement = cpSecondary
          end
          item
            Caption = 'Delete'
            Icon = 'Delete'
            Placement = cpSecondary
          end>
        OnItemClick = cbMainItemClick
      end
      object lblDialogsTitle: TWUILabel
        Left = 32
        Top = 104
        Width = 880
        Height = 40
        Caption = 'Dialogs and menus'
        TextStyle = tsTitle
      end
      object ibDialogs: TWUIInfoBar
        Left = 32
        Top = 152
        Width = 880
        Height = 52
        Message = 'Menus, commands and dialogs report here.'
        Title = 'Status'
      end
      object lblInfoBar: TWUILabel
        Left = 32
        Top = 224
        Width = 400
        Height = 28
        Caption = 'InfoBar'
        TextStyle = tsSubtitle
      end
      object btnSevInfo: TWUIButton
        Left = 32
        Top = 260
        Width = 110
        Height = 32
        Caption = 'Information'
        OnClick = SeverityClick
      end
      object btnSevSuccess: TWUIButton
        Tag = 1
        Left = 150
        Top = 260
        Width = 110
        Height = 32
        Caption = 'Success'
        OnClick = SeverityClick
      end
      object btnSevWarning: TWUIButton
        Tag = 2
        Left = 268
        Top = 260
        Width = 110
        Height = 32
        Caption = 'Warning'
        OnClick = SeverityClick
      end
      object btnSevError: TWUIButton
        Tag = 3
        Left = 386
        Top = 260
        Width = 110
        Height = 32
        Caption = 'Error'
        OnClick = SeverityClick
      end
      object lblDialogsSub: TWUILabel
        Left = 32
        Top = 312
        Width = 400
        Height = 28
        Caption = 'Dialogs and tips'
        TextStyle = tsSubtitle
      end
      object btnConfirm: TWUIButton
        Left = 32
        Top = 348
        Width = 150
        Height = 32
        Accent = True
        Caption = 'Content dialog'
        OnClick = btnConfirmClick
      end
      object btnSignIn: TWUIButton
        Left = 190
        Top = 348
        Width = 150
        Height = 32
        Caption = 'Sign in dialog'
        OnClick = btnSignInClick
      end
      object btnTip: TWUIButton
        Left = 348
        Top = 348
        Width = 150
        Height = 32
        Caption = 'Teaching tip'
        OnClick = btnTipClick
      end
      object lblFlyouts: TWUILabel
        Left = 32
        Top = 400
        Width = 400
        Height = 28
        Caption = 'Flyouts'
        TextStyle = tsSubtitle
      end
      object btnFlyout: TWUIButton
        Left = 32
        Top = 436
        Width = 100
        Height = 32
        Caption = 'Flyout'
      end
      object pnlRightClick: TWUIPanel
        Left = 144
        Top = 432
        Width = 180
        Height = 40
        ContextMenu = cmClipboard
        object lblRightClick: TWUILabel
          Left = 16
          Top = 8
          Width = 150
          Height = 24
          Caption = 'Right-click here'
        end
      end
      object flyBrightness: TWUIFlyout
        Left = 340
        Top = 424
        Width = 260
        Height = 120
        Padding.Left = 12
        Padding.Top = 12
        Padding.Right = 12
        Padding.Bottom = 12
        Target = btnFlyout
        object lblFlyout: TWUILabel
          Left = 12
          Top = 12
          Width = 236
          Height = 24
          Caption = 'A flyout holds any content.'
        end
        object slBrightness: TWUISlider
          Left = 12
          Top = 44
          Width = 236
          Height = 60
          Header = 'Brightness'
          Position = 70
        end
      end
    end
    object pgStyles: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object lblStylesTitle: TWUILabel
        Left = 32
        Top = 24
        Width = 880
        Height = 40
        Caption = 'Styles and colors'
        TextStyle = tsTitle
      end
      object lblStylesSub: TWUILabel
        Left = 32
        Top = 72
        Width = 880
        Height = 24
        Caption =
          'Native WinUI resources: the accent color, per-control colors and' +
          ' named styles from a TWUIStyleBook.'
        TextColor = tcSecondary
      end
      object pnlAccent: TWUIPanel
        Left = 32
        Top = 112
        Width = 430
        Height = 252
        object lblAccent: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 28
          Caption = 'Accent color'
          TextStyle = tsSubtitle
        end
        object lblAccentHint: TWUILabel
          Left = 20
          Top = 48
          Width = 390
          Height = 40
          Caption =
            'TWUIStyleBook.AccentColor: every control that follows the accent' +
            ' changes at once.'
          TextColor = tcSecondary
          WordWrap = True
        end
        object btnAccSystem: TWUIButton
          Left = 20
          Top = 96
          Width = 82
          Height = 32
          Caption = 'System'
          OnClick = AccentSwatchClick
        end
        object btnAccPurple: TWUIButton
          Left = 110
          Top = 96
          Width = 82
          Height = 32
          Background = 11355278
          Foreground = clWhite
          Caption = 'Purple'
          OnClick = AccentSwatchClick
        end
        object btnAccGreen: TWUIButton
          Left = 200
          Top = 96
          Width = 82
          Height = 32
          Background = 6336039
          Foreground = clWhite
          Caption = 'Green'
          OnClick = AccentSwatchClick
        end
        object btnAccOrange: TWUIButton
          Left = 290
          Top = 96
          Width = 82
          Height = 32
          Background = 2260710
          Foreground = clWhite
          Caption = 'Orange'
          OnClick = AccentSwatchClick
        end
        object btnAccSample: TWUIButton
          Left = 20
          Top = 148
          Width = 110
          Height = 32
          Accent = True
          Caption = 'Accent'
        end
        object tsAccSample: TWUIToggleSwitch
          Left = 146
          Top = 144
          Width = 120
          Height = 40
          Checked = True
          OffText = 'Off'
          OnText = 'On'
        end
        object chkAccSample: TWUICheckBox
          Left = 278
          Top = 148
          Width = 132
          Height = 32
          Caption = 'Check box'
          Checked = True
        end
        object slAccSample: TWUISlider
          Left = 20
          Top = 196
          Width = 190
          Height = 32
          Position = 60
        end
        object pbAccSample: TWUIProgressBar
          Left = 226
          Top = 208
          Width = 184
          Height = 8
          Position = 60
        end
      end
      object pnlColors: TWUIPanel
        Left = 482
        Top = 112
        Width = 430
        Height = 252
        object lblColors: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 28
          Caption = 'Per-control colors'
          TextStyle = tsSubtitle
        end
        object lblColorsHint: TWUILabel
          Left = 20
          Top = 48
          Width = 390
          Height = 40
          Caption =
            'Background, Foreground and BorderColor: native lightweight styli' +
            'ng, hover and pressed states are kept.'
          TextColor = tcSecondary
          WordWrap = True
        end
        object btnDanger: TWUIButton
          Left = 20
          Top = 96
          Width = 120
          Height = 32
          Background = 3951847
          Foreground = clWhite
          Caption = 'Delete'
        end
        object btnApprove: TWUIButton
          Left = 150
          Top = 96
          Width = 120
          Height = 32
          Background = 6336039
          Foreground = clWhite
          Caption = 'Approve'
        end
        object edtTinted: TWUIEdit
          Left = 20
          Top = 148
          Width = 250
          Height = 32
          Background = 14809343
          BorderColor = 1219827
          Foreground = 3620957
          TextHint = 'Tinted text box'
        end
        object cbTinted: TWUIComboBox
          Left = 280
          Top = 148
          Width = 130
          Height = 32
          Foreground = 11355278
          Items.Strings = (
            'Purple'
            'Text')
          ItemIndex = 0
        end
        object lblTinted: TWUILabel
          Left = 20
          Top = 200
          Width = 390
          Height = 24
          Foreground = 12157001
          Caption = 'A label with its own Foreground'
        end
      end
      object pnlNamed: TWUIPanel
        Left = 32
        Top = 384
        Width = 880
        Height = 196
        object lblNamed: TWUILabel
          Left = 20
          Top = 16
          Width = 840
          Height = 28
          Caption = 'Named styles (TWUIStyleBook.Resources)'
          TextStyle = tsSubtitle
        end
        object lblNamedHint: TWUILabel
          Left = 20
          Top = 48
          Width = 840
          Height = 24
          Caption =
            'StyleKey picks a <Style x:Key> of the style book: written once i' +
            'n XAML, shared by every control.'
          TextColor = tcSecondary
        end
        object btnPill: TWUIButton
          Left = 20
          Top = 88
          Width = 140
          Height = 36
          Caption = 'Pill button'
          StyleKey = 'PillButton'
        end
        object btnPillAccent: TWUIButton
          Left = 172
          Top = 88
          Width = 140
          Height = 36
          Caption = 'Pill accent'
          StyleKey = 'PillAccentButton'
        end
        object btnOutline: TWUIButton
          Left = 324
          Top = 88
          Width = 140
          Height = 36
          Caption = 'Outline'
          StyleKey = 'OutlineButton'
        end
        object lblBrand: TWUILabel
          Left = 20
          Top = 140
          Width = 840
          Height = 32
          Caption = 'Brand text: a light and a dark variant (ThemeDictionaries)'
          StyleKey = 'BrandText'
        end
      end
    end
    object pgMotion: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object lblMotionTitle: TWUILabel
        Left = 32
        Top = 24
        Width = 880
        Height = 40
        Caption = 'Motion'
        TextStyle = tsTitle
      end
      object lblMotionSub: TWUILabel
        Left = 32
        Top = 72
        Width = 880
        Height = 24
        Caption =
          'Native WinUI animations: the composition engine animates, Delphi ' +
          'code only sets the new value.'
        TextColor = tcSecondary
      end
      object pnlImplicit: TWUIPanel
        Left = 32
        Top = 112
        Width = 430
        Height = 300
        Motion.Entrance = True
        object lblImplicit: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 28
          Caption = 'Implicit animations'
          TextStyle = tsSubtitle
        end
        object lblImplicitHint: TWUILabel
          Left = 20
          Top = 48
          Width = 390
          Height = 40
          Caption =
            'Motion.Implicit: set Opacity, Translate, Zoom or Rotation, WinUI ' +
            'animates the change.'
          TextColor = tcSecondary
          WordWrap = True
        end
        object pnlTarget: TWUIPanel
          Left = 20
          Top = 104
          Width = 140
          Height = 90
          Background = 11355278
          Motion.Implicit = [iaOpacity, iaTranslation, iaScale, iaRotation]
          Motion.Duration = 500
          object lblTarget: TWUILabel
            Left = 0
            Top = 33
            Width = 140
            Height = 24
            Alignment = taCenter
            Foreground = clWhite
            Caption = 'Delphi'
            TextStyle = tsBodyStrong
          end
        end
        object btnFade: TWUIButton
          Left = 20
          Top = 240
          Width = 70
          Height = 32
          Caption = 'Fade'
          OnClick = btnFadeClick
        end
        object btnSlide: TWUIButton
          Left = 96
          Top = 240
          Width = 70
          Height = 32
          Caption = 'Slide'
          OnClick = btnSlideClick
        end
        object btnGrow: TWUIButton
          Left = 172
          Top = 240
          Width = 70
          Height = 32
          Caption = 'Grow'
          OnClick = btnGrowClick
        end
        object btnSpin: TWUIButton
          Left = 248
          Top = 240
          Width = 70
          Height = 32
          Caption = 'Spin'
          OnClick = btnSpinClick
        end
        object btnResetMotion: TWUIButton
          Left = 324
          Top = 240
          Width = 86
          Height = 32
          Accent = True
          Caption = 'Reset'
          OnClick = btnResetMotionClick
        end
      end
      object pnlElevation: TWUIPanel
        Left = 482
        Top = 112
        Width = 430
        Height = 300
        Motion.Entrance = True
        object lblElevation: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 28
          Caption = 'Elevation'
          TextStyle = tsSubtitle
        end
        object lblElevationHint: TWUILabel
          Left = 20
          Top = 48
          Width = 390
          Height = 40
          Caption =
            'Motion.Elevation: a native ThemeShadow; with Motion.Implicit the' +
            ' depth is animated.'
          TextColor = tcSecondary
          WordWrap = True
        end
        object pnlLifted: TWUIPanel
          Left = 110
          Top = 104
          Width = 210
          Height = 100
          Motion.Implicit = [iaTranslation]
          Motion.Duration = 400
          Motion.Elevation = 16
          object lblLifted: TWUILabel
            Left = 0
            Top = 38
            Width = 210
            Height = 24
            Alignment = taCenter
            Caption = 'Elevation 16'
            TextStyle = tsBodyStrong
          end
        end
        object slElevation: TWUISlider
          Left = 20
          Top = 232
          Width = 390
          Height = 44
          Max = 64
          Position = 16
          OnChange = slElevationChange
        end
      end
      object pnlConnected: TWUIPanel
        Left = 32
        Top = 432
        Width = 880
        Height = 200
        Motion.Entrance = True
        object lblConnected: TWUILabel
          Left = 20
          Top = 16
          Width = 840
          Height = 28
          Caption = 'Connected animation'
          TextStyle = tsSubtitle
        end
        object lblConnectedHint: TWUILabel
          Left = 20
          Top = 48
          Width = 840
          Height = 24
          Caption =
            'WUIConnectedAnimation(Thumbnail, Detail): the thumbnail turns in' +
            'to the detail view, and back.'
          TextColor = tcSecondary
        end
        object pnlThumb: TWUIPanel
          Left = 20
          Top = 88
          Width = 140
          Height = 90
          Background = 6336039
          object lblThumb: TWUILabel
            Left = 0
            Top = 33
            Width = 140
            Height = 24
            Alignment = taCenter
            Foreground = clWhite
            Caption = 'Photo'
            TextStyle = tsBodyStrong
          end
        end
        object btnOpenDetail: TWUIButton
          Left = 180
          Top = 117
          Width = 150
          Height = 32
          Accent = True
          Caption = 'Open the detail'
          OnClick = btnOpenDetailClick
        end
      end
      object pnlDetail: TWUIPanel
        Left = 32
        Top = 112
        Width = 880
        Height = 520
        Visible = False
        Background = 6336039
        Motion.Elevation = 32
        object lblDetail: TWUILabel
          Left = 32
          Top = 28
          Width = 816
          Height = 40
          Foreground = clWhite
          Caption = 'Photo, in detail'
          TextStyle = tsTitle
        end
        object lblDetailText: TWUILabel
          Left = 32
          Top = 80
          Width = 816
          Height = 48
          Foreground = clWhite
          Caption =
            'The same element seems to grow from the thumbnail: WinUI capture' +
            's both and animates between them (ConnectedAnimationService).'
          WordWrap = True
        end
        object btnCloseDetail: TWUIButton
          Left = 32
          Top = 456
          Width = 120
          Height = 32
          Caption = 'Close'
          OnClick = btnCloseDetailClick
        end
      end
    end
    object pgTransfer: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object lblTransferTitle: TWUILabel
        Left = 32
        Top = 24
        Width = 880
        Height = 40
        Caption = 'Drag, drop and clipboard'
        TextStyle = tsTitle
      end
      object lblTransferSub: TWUILabel
        Left = 32
        Top = 72
        Width = 880
        Height = 24
        Caption =
          'Native Windows data transfer: files from Explorer, text to and fr' +
          'om other applications, the clipboard.'
        TextColor = tcSecondary
      end
      object pnlDrop: TWUIPanel
        Left = 32
        Top = 112
        Width = 430
        Height = 300
        object lblDrop: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 28
          Caption = 'Drop here'
          TextStyle = tsSubtitle
        end
        object lblDropHint: TWUILabel
          Left = 20
          Top = 48
          Width = 390
          Height = 40
          Caption =
            'OnDropFiles and OnDropText: files from Explorer, text from Word,' +
            ' a browser or the card on the right.'
          TextColor = tcSecondary
          WordWrap = True
        end
        object pnlDropZone: TWUIPanel
          Left = 20
          Top = 96
          Width = 390
          Height = 110
          PanelStyle = psLayer
          DropCaption = 'Drop into WinUI for Delphi'
          OnDropFiles = pnlDropZoneDropFiles
          OnDropText = pnlDropZoneDropText
          object lblDropZone: TWUILabel
            Left = 0
            Top = 43
            Width = 390
            Height = 24
            Alignment = taCenter
            Caption = 'Drop files or text here'
            TextColor = tcSecondary
          end
        end
        object lblDropped: TWUILabel
          Left = 20
          Top = 218
          Width = 390
          Height = 64
          Caption = 'Nothing dropped yet.'
          WordWrap = True
        end
      end
      object pnlDrag: TWUIPanel
        Left = 482
        Top = 112
        Width = 430
        Height = 300
        object lblDrag: TWUILabel
          Left = 20
          Top = 16
          Width = 390
          Height = 28
          Caption = 'Drag from here'
          TextStyle = tsSubtitle
        end
        object lblDragHint: TWUILabel
          Left = 20
          Top = 48
          Width = 390
          Height = 40
          Caption =
            'DragText: drag this card into the drop zone, or into Notepad, W' +
            'ord or a browser.'
          TextColor = tcSecondary
          WordWrap = True
        end
        object pnlDragMe: TWUIPanel
          Left = 20
          Top = 96
          Width = 390
          Height = 110
          Background = 11355278
          DragText = 'Hello from WinUI for Delphi!'
          object lblDragMe: TWUILabel
            Left = 0
            Top = 43
            Width = 390
            Height = 24
            Alignment = taCenter
            Foreground = clWhite
            Caption = 'Drag me'
            TextStyle = tsBodyStrong
          end
        end
      end
      object pnlClipboard: TWUIPanel
        Left = 32
        Top = 432
        Width = 880
        Height = 200
        object lblClipboard: TWUILabel
          Left = 20
          Top = 16
          Width = 840
          Height = 28
          Caption = 'Clipboard'
          TextStyle = tsSubtitle
        end
        object edtClip: TWUIEdit
          Left = 20
          Top = 60
          Width = 400
          Height = 32
          Text = 'Copied from WinUI for Delphi'
        end
        object btnCopy: TWUIButton
          Left = 432
          Top = 60
          Width = 100
          Height = 32
          Accent = True
          Caption = 'Copy'
          Glyph = 'Copy'
          OnClick = btnCopyClick
        end
        object btnPaste: TWUIButton
          Left = 540
          Top = 60
          Width = 100
          Height = 32
          Caption = 'Paste'
          Glyph = 'Paste'
          OnClick = btnPasteClick
        end
        object lblClip: TWUILabel
          Left = 20
          Top = 112
          Width = 840
          Height = 64
          Caption =
            'WUIWatchClipboard: this line follows the clipboard, whatever the' +
            ' application that copies.'
          TextColor = tcSecondary
          WordWrap = True
        end
      end
    end
    object pgSettings: TWUIPanel
      Left = 240
      Top = 0
      Width = 940
      Height = 820
      Align = alClient
      PanelStyle = psNone
      object lblSettingsTitle: TWUILabel
        Left = 32
        Top = 24
        Width = 600
        Height = 40
        Caption = 'Settings'
        TextStyle = tsTitle
      end
      object rbTheme: TWUIRadioButtons
        Left = 32
        Top = 80
        Width = 280
        Height = 140
        Header = 'App theme'
        Items.Strings = (
          'Light'
          'Dark'
          'Use system setting')
        ItemIndex = 2
        OnChange = rbThemeChange
      end
      object rbBackdrop: TWUIRadioButtons
        Left = 332
        Top = 80
        Width = 280
        Height = 172
        Header = 'Backdrop'
        Items.Strings = (
          'Mica'
          'Mica Alt'
          'Acrylic'
          'None')
        ItemIndex = 0
        OnChange = rbBackdropChange
      end
      object tsOnTop: TWUIToggleSwitch
        Left = 652
        Top = 80
        Width = 200
        Height = 60
        Header = 'Always on top'
        OffText = 'Off'
        OnText = 'On'
        OnClick = tsOnTopClick
      end
      object rbWindowMode: TWUIRadioButtons
        Left = 652
        Top = 156
        Width = 260
        Height = 140
        Header = 'Window (Esc: back to normal)'
        Items.Strings = (
          'Normal'
          'Full screen'
          'Picture in picture')
        ItemIndex = 0
        OnChange = rbWindowModeChange
      end
      object tsNotifications: TWUIToggleSwitch
        Left = 32
        Top = 264
        Width = 200
        Height = 60
        Checked = True
        Header = 'Notifications'
        OffText = 'Off'
        OnText = 'On'
      end
      object edtDisplayName: TWUIEdit
        Left = 32
        Top = 340
        Width = 280
        Height = 60
        Header = 'Display name'
        TextHint = 'Your name'
      end
      object cbStartPage: TWUIComboBox
        Left = 32
        Top = 416
        Width = 280
        Height = 60
        Header = 'Start page'
        Items.Strings = (
          'Home'
          'Customers'
          'Controls')
        ItemIndex = 0
      end
      object expAboutApp: TWUIExpander
        Left = 32
        Top = 496
        Width = 580
        Height = 170
        Caption = 'About this app'
        object lblAboutApp: TWUILabel
          Left = 17
          Top = 56
          Width = 540
          Height = 40
          Caption = 'Designer Showcase 1.0: a Delphi form designed like a VCL form, shown as native WinUI 3.'
          WordWrap = True
        end
        object btnOpenAbout: TWUIButton
          Left = 17
          Top = 104
          Width = 200
          Height = 32
          Caption = 'Open the About window'
          OnClick = btnOpenAboutClick
        end
      end
    end
  end
  object cmSend: TWUIContextMenu
    Items = <
      item
        Caption = 'Send now'
        Glyph = 'Send'
      end
      item
        Caption = 'Send later'
        Glyph = 'Clock'
      end>
    OnItemClick = MenuItemClick
    Left = 1100
    Top = 8
  end
  object cmSort: TWUIContextMenu
    Items = <
      item
        Caption = 'Name'
        Glyph = 'Contact'
      end
      item
        Caption = 'Date'
        Glyph = 'Calendar'
      end
      item
        Kind = mkSeparator
      end
      item
        Caption = 'Descending'
        Kind = mkCheck
      end>
    OnItemClick = MenuItemClick
    Left = 1060
    Top = 8
  end
  object cmClipboard: TWUIContextMenu
    Items = <
      item
        Caption = 'Cut'
        Glyph = 'Cut'
      end
      item
        Caption = 'Copy'
        Glyph = 'Copy'
      end
      item
        Caption = 'Paste'
        Glyph = 'Paste'
      end>
    OnItemClick = MenuItemClick
    Left = 1020
    Top = 8
  end
  object ttTip: TWUITeachingTip
    ActionCaption = 'Got it'
    CloseCaption = 'Close'
    Glyph = 'Help'
    Subtitle = 'Every control here was placed in the form designer, and every handler is a Delphi method.'
    Target = btnTip
    Title = 'Did you know?'
    OnActionClick = ttTipActionClick
    Left = 980
    Top = 8
  end
  object mtCustomers: TFDMemTable
    FetchOptions.AssignedValues = [evMode]
    FetchOptions.Mode = fmAll
    ResourceOptions.AssignedValues = [rvSilentMode]
    ResourceOptions.SilentMode = True
    UpdateOptions.AssignedValues = [uvCheckRequired]
    UpdateOptions.CheckRequired = False
    OnFilterRecord = mtCustomersFilterRecord
    Left = 940
    Top = 8
  end
  object dsCustomers: TDataSource
    DataSet = mtCustomers
    Left = 900
    Top = 8
  end
  object sbStyles: TWUIStyleBook
    Resources.Strings = (
      '<ResourceDictionary.ThemeDictionaries>'
      '  <ResourceDictionary x:Key="Light">'
      '    <SolidColorBrush x:Key="BrandBrush" Color="#FFC0392B"/>'
      '  </ResourceDictionary>'
      '  <ResourceDictionary x:Key="Dark">'
      '    <SolidColorBrush x:Key="BrandBrush" Color="#FFFF8A80"/>'
      '  </ResourceDictionary>'
      '</ResourceDictionary.ThemeDictionaries>'

        '<Style x:Key="PillButton" TargetType="Button" BasedOn="{StaticRe' +
        'source DefaultButtonStyle}">'
      '  <Setter Property="CornerRadius" Value="18"/>'
      '</Style>'

        '<Style x:Key="PillAccentButton" TargetType="Button" BasedOn="{Sta' +
        'ticResource AccentButtonStyle}">'
      '  <Setter Property="CornerRadius" Value="18"/>'
      '</Style>'

        '<Style x:Key="OutlineButton" TargetType="Button" BasedOn="{Static' +
        'Resource DefaultButtonStyle}">'
      '  <Setter Property="Background" Value="Transparent"/>'
      '  <Setter Property="BorderThickness" Value="2"/>'

        '  <Setter Property="BorderBrush" Value="{ThemeResource AccentFill' +
        'ColorDefaultBrush}"/>'

        '  <Setter Property="Foreground" Value="{ThemeResource AccentTextF' +
        'illColorPrimaryBrush}"/>'
      '</Style>'

        '<Style x:Key="BrandText" TargetType="TextBlock" BasedOn="{StaticR' +
        'esource SubtitleTextBlockStyle}">'
      '  <Setter Property="Foreground" Value="{ThemeResource BrandBrush}"/>'
      '</Style>')
    Left = 860
    Top = 8
  end
end
