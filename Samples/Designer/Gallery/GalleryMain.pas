unit GalleryMain;

// WinUI for Delphi Gallery: every control, grouped by family, in a modern window
// (WinUI title bar, Mica backdrop, NavigationView).

interface

uses
  System.SysUtils, System.Classes, System.UITypes, System.Actions, System.Rtti, System.Threading,
  System.Bindings.Outputs, Vcl.Controls, Vcl.Graphics, Vcl.ActnList,
  Data.DB, Data.Bind.EngExt, Vcl.Bind.DBEngExt, Data.Bind.Components, Data.Bind.DBScope,
  Vcl.Bind.Editors, FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param,
  FireDAC.Stan.Error, FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client,
  WinUI.Forms, WinUI.Controls, WinUI.Navigation, WinUI.Tabs, WinUI.Lists, WinUI.Commands,
  WinUI.MenuEntries, WinUI.MenuBar, WinUI.Inputs, WinUI.Extras,
  WinUI.Ext.ComboControls,   // extensions (Source\Extensible)
  WinUI.Ext.PickerControls,
  WinUI.Ext.DataGrid,
  WinUI.Ext.ComboBind,       // their LiveBindings (added by the IDE with a binding)
  WinUI.Advanced, WinUI.WebView, WinUI.Display, WinUI.Media, WinUI.Layout,
  WinUI.Paging, WinUI.ItemsView, WinUI.Pickers, WinUI.Bind,
  WinUI.App, WinUI.Dialogs, WinUI.Windowing, GallerySkins;

type
  TfrmGallery = class(TWinUIForm)
    tbMain: TWUITitleBar;
    asbSearch: TWUIAutoSuggestBox;
    nav: TWUINavigationView;
    pgHome: TWUIPanel;
    lblHome: TWUILabel;
    lblHomeDesc: TWUILabel;
    ibTip: TWUIInfoBar;
    pnlCard1: TWUIPanel;
    lblCard1: TWUILabel;
    lblCard1Text: TWUILabel;
    pnlCard2: TWUIPanel;
    lblCard2: TWUILabel;
    lblCard2Text: TWUILabel;
    ppAuthor: TWUIPersonPicture;
    lblAuthor: TWUILabel;
    pgInput: TWUIPanel;
    lblInput: TWUILabel;
    lblInputDesc: TWUILabel;
    btnAccent: TWUIButton;
    btnNormal: TWUIButton;
    edtName: TWUIEdit;
    pwdPass: TWUIPasswordEdit;
    cbCountry: TWUIComboBox;
    nbQty: TWUINumberBox;
    chkNews: TWUICheckBox;
    rbPlan: TWUIRadioButtons;
    tsNotify: TWUIToggleSwitch;
    slVolume: TWUISlider;
    asbCity: TWUIAutoSuggestBox;
    memComments: TWUIMemo;
    lblFruit: TWUILabel;
    lbFruit: TWUIListBox;
    pgPickers: TWUIPanel;
    lblPickers: TWUILabel;
    lblPickersDesc: TWUILabel;
    dpDelivery: TWUIDatePicker;
    tpMeeting: TWUITimePicker;
    rtNote: TWUIRating;
    dsBirth: TWUIDateSpinner;
    cvCalendar: TWUICalendarView;
    cpColor: TWUIColorPicker;
    pgCommands: TWUIPanel;
    lblCommands: TWUILabel;
    lblCommandsDesc: TWUILabel;
    cbMain: TWUICommandBar;
    mbMain: TWUIMenuBar;
    tbBold: TWUIToggleButton;
    ddExport: TWUIDropDownButton;
    sbSave: TWUISplitButton;
    hlDocs: TWUIHyperlink;
    lblCmdLog: TWUILabel;
    pnlBackdrop: TWUIPanel;
    lblBackdrop: TWUILabel;
    lblBackdropDesc: TWUILabel;
    pgCollections: TWUIPanel;
    lblCollections: TWUILabel;
    bcPath: TWUIBreadcrumbBar;
    sbView: TWUISelectorBar;
    tvFolders: TWUITreeView;
    lvContacts: TWUIListView;
    lblCollHelp: TWUILabel;
    lblCollSel: TWUILabel;
    pgGrid: TWUIPanel;
    lblGrid: TWUILabel;
    lblGridDesc: TWUILabel;
    chkGridEdit: TWUICheckBox;
    chkGridGroup: TWUICheckBox;
    chkGridDetails: TWUICheckBox;
    gridOrders: TWUIDataGrid;
    dsOrders: TDataSource;
    pgData: TWUIPanel;
    lblData: TWUILabel;
    lblDataDesc: TWUILabel;
    cbData: TWUICommandBar;
    lvPeople: TWUIListView;
    edtPName: TWUIEdit;
    edtPEmail: TWUIEdit;
    cbPCountry: TWUIComboBox;
    nbPAge: TWUINumberBox;
    chkPActive: TWUICheckBox;
    dpPBirth: TWUIDatePicker;
    lblDataState: TWUILabel;
    slLinked: TWUISlider;
    pbLinked: TWUIProgressBar;
    pgMedia: TWUIPanel;
    lblMedia: TWUILabel;
    lblMediaDesc: TWUILabel;
    imgPhoto: TWUIImage;
    rbStretch: TWUIRadioButtons;
    slImgWidth: TWUISlider;
    mpSound: TWUIMediaPlayer;
    pnlShapes: TWUIPanel;
    lblShapes: TWUILabel;
    shpRect: TWUIShape;
    shpCircle: TWUIShape;
    shpRing: TWUIShape;
    shpBar: TWUIShape;
    shpFrame: TWUIShape;
    ntfGallery: TWUINotification;
    pgFlip: TWUIPanel;
    lblFlip: TWUILabel;
    lblFlipDesc: TWUILabel;
    fvGallery: TWUIFlipView;
    pgFlipWelcome: TWUIFlipViewPage;
    lblFlipWelcome: TWUILabel;
    lblFlipWelcomeText: TWUILabel;
    btnFlipNext: TWUIButton;
    pgFlipPhoto: TWUIFlipViewPage;
    imgFlip: TWUIImage;
    lblFlipPhoto: TWUILabel;
    ppGallery: TWUIPipsPager;
    lblFlipState: TWUILabel;
    ppGalleryVert: TWUIPipsPager;
    pgStatus: TWUIPanel;
    lblStatus: TWUILabel;
    ibInfo: TWUIInfoBar;
    ibSuccess: TWUIInfoBar;
    ibWarning: TWUIInfoBar;
    ibError: TWUIInfoBar;
    pbDownload: TWUIProgressBar;
    pbWait: TWUIProgressBar;
    prBusy: TWUIProgressRing;
    ibMessages: TWUIInfoBadge;
    ibAlert: TWUIInfoBadge;
    ibOnline: TWUIInfoBadge;
    ppTeam: TWUIPersonPicture;
    ppUser: TWUIPersonPicture;
    btnTip: TWUIButton;
    btnTask: TWUIButton;
    lblTask: TWUILabel;
    pbTask: TWUIProgressBar;
    btnNotify: TWUIButton;
    lblNotify: TWUILabel;
    pgLayout: TWUIPanel;
    lblLayout: TWUILabel;
    expGeneral: TWUIExpander;
    chkAuto: TWUICheckBox;
    expAdvanced: TWUIExpander;
    tsDebug: TWUIToggleSwitch;
    pgcTabs: TWUIPageControl;
    tabGeneral: TWUITabSheet;
    edtTabName: TWUIEdit;
    tabDisplay: TWUITabSheet;
    chkGrid: TWUICheckBox;
    pgText: TWUIPanel;
    lblText: TWUILabel;
    lblDisplay: TWUILabel;
    lblTitleLarge: TWUILabel;
    lblSubtitle: TWUILabel;
    lblBodyStrong: TWUILabel;
    lblBody: TWUILabel;
    lblCaption: TWUILabel;
    reNotes: TWUIRichEdit;
    rtAbout: TWUIRichText;
    pgWeb: TWUIPanel;
    lblWeb: TWUILabel;
    wvPage: TWUIWebView;
    pgDialogs: TWUIPanel;
    lblDialogs: TWUILabel;
    lblDialogsDesc: TWUILabel;
    btnShowMessage: TWUIButton;
    btnMessageDlg: TWUIButton;
    btnInputQuery: TWUIButton;
    btnDialog: TWUIButton;
    btnContentDialog: TWUIButton;
    lblDlgResult: TWUILabel;
    pgActivation: TWUIPanel;
    lblActivation: TWUILabel;
    lblActivationDesc: TWUILabel;
    lblActLaunchHdr: TWUILabel;
    lblActLaunch: TWUILabel;
    lblActRegHdr: TWUILabel;
    lblActRegInfo: TWUILabel;
    btnActRegister: TWUIButton;
    btnActUnregister: TWUIButton;
    lblActRegState: TWUILabel;
    lblActTryHdr: TWUILabel;
    btnActLink: TWUIButton;
    btnActFile: TWUIButton;
    lblActForwardHdr: TWUILabel;
    lstActivations: TWUIListBox;
    pgExtensions: TWUIPanel;
    lblExtensions: TWUILabel;
    lblExtensionsDesc: TWUILabel;
    cbExtCountry: TWUIClearComboBox;
    mcbExtTags: TWUIMultiComboBox;
    mcbExtCities: TWUIMultiComboBox;
    btnExtSelectAll: TWUIButton;
    btnExtClear: TWUIButton;
    lblExtResult: TWUILabel;
    pgSettings: TWUIPanel;
    lblSettings: TWUILabel;
    rbTheme: TWUIRadioButtons;
    rbBackdrop: TWUIRadioButtons;
    tsCompact: TWUIToggleSwitch;
    cbSkin: TWUIComboBox;
    lblSkinInfo: TWUILabel;
    cmExport: TWUIContextMenu;
    cmSave: TWUIContextMenu;
    cmBullets: TWUIContextMenu;
    cbfEdit: TWUICommandBarFlyout;
    ddEdit: TWUIDropDownButton;
    btnAnimSettings: TWUIButton;
    btnAnimFind: TWUIButton;
    btnAnimBack: TWUIButton;
    tabCanvas: TWUITabSheet;
    cvShapes: TWUICanvas;
    shpCvBack: TWUIShape;
    shpCvFront: TWUIShape;
    lblCvNote: TWUILabel;
    vbForm: TWUIViewbox;
    lblVbTitle: TWUILabel;
    rtVb: TWUIRating;
    btnVb: TWUIButton;
    slVbWidth: TWUISlider;
    tabScroll: TWUITabSheet;
    tabAnnotated: TWUITabSheet;
    svMonths: TWUIScrollView;
    rtMonths: TWUIRichText;
    asbMonths: TWUIAnnotatedScrollBar;
    lblAnnotated: TWUILabel;
    svPhoto: TWUIScrollView;
    imgBig: TWUIImage;
    btnZoomIn: TWUIButton;
    btnScrollCenter: TWUIButton;
    btnScrollReset: TWUIButton;
    lblScrollState: TWUILabel;
    lblPickers2: TWUILabel;
    btnOpenFile: TWUIButton;
    btnOpenFiles: TWUIButton;
    btnSaveFile: TWUIButton;
    btnPickFolder: TWUIButton;
    lblPickResult: TWUILabel;
    imgThumb: TWUIImage;
    fopPicker: TWUIFileOpenPicker;
    fspPicker: TWUIFileSavePicker;
    fdpPicker: TWUIFolderPicker;
    cdDelete: TWUIContentDialog;
    btnBadgeCount: TWUIButton;
    btnBadgeGlyph: TWUIButton;
    btnBadgeClear: TWUIButton;
    bnApp: TWUIBadgeNotification;
    pgItems: TWUIPanel;
    pgZoom: TWUIPanel;
    lblZoom: TWUILabel;
    lblZoomDesc: TWUILabel;
    szContacts: TWUISemanticZoom;
    lvZoomContacts: TWUIListView;
    tabTwoPane: TWUITabSheet;
    tpvContacts: TWUITwoPaneView;
    tpvList: TWUITwoPaneViewPart;
    tpvDetail: TWUITwoPaneViewPart;
    lvTwoPane: TWUIListView;
    lblTwoPaneName: TWUILabel;
    lblTwoPaneInfo: TWUILabel;
    lblTwoPaneMode: TWUILabel;
    btnZoomToggle: TWUIButton;
    lblZoomHelp: TWUILabel;
    lblZoomState: TWUILabel;
    lblItems: TWUILabel;
    lblItemsDesc: TWUILabel;
    ivPhotos: TWUIItemsView;
    rbItemsLayout: TWUIRadioButtons;
    rbItemsTemplate: TWUIRadioButtons;
    lblItemsState: TWUILabel;
    tsbList: TWUIToggleSplitButton;
    rbZoomOut: TWUIRepeatButton;
    rbZoomIn: TWUIRepeatButton;
    ttHelp: TWUITeachingTip;
    cmContact: TWUIContextMenu;
    alData: TActionList;
    actNew: TAction;
    actSave: TAction;
    actCancel: TAction;
    actDelete: TAction;
    mtPeople: TFDMemTable;
    bsPeople: TBindSourceDB;
    mtCountries: TFDMemTable;
    bsCountries: TBindSourceDB;
    blData: TBindingsList;
    lnkList: TLinkListControlToField;
    lnkName: TLinkControlToField;
    lnkEmail: TLinkControlToField;
    lnkAge: TLinkControlToField;
    lnkBirth: TLinkControlToField;
    lnkActive: TLinkControlToField;
    lnkCountry: TLinkFillControlToField;
    lnkSlider: TLinkControlToProperty;
    lblExtBind: TWUILabel;
    lblExtBindDesc: TWUILabel;
    lstExtProjects: TWUIListBox;
    cbExtProjCountry: TWUIClearComboBox;
    mcbExtProjTags: TWUIMultiComboBox;
    lblExtProjTags: TWUILabel;
    mtProjects: TFDMemTable;
    bsProjects: TBindSourceDB;
    mtTags: TFDMemTable;
    bsTags: TBindSourceDB;
    lnkExtProjects: TLinkListControlToField;
    lnkExtCountry: TLinkFillControlToField;
    lnkExtTags: TLinkFillControlToField;
    lnkExtTagsLabel: TLinkPropertyToField;
    lcbExtProjCountry: TWUILookupComboBox;
    mtWorld: TFDMemTable;
    dsWorld: TDataSource;
    lnkExtLookup: TLinkControlToField;
    lblExtRange: TWUILabel;
    lblExtRangeDesc: TWUILabel;
    drpExtStay: TWUIDateRangePicker;
    drpExtReport: TWUIDateRangePicker;
    lblExtStay: TWUILabel;
    procedure FormCreate(Sender: TObject);
    procedure tvFoldersChange(Sender: TObject; Node: TWUITreeNode);
    procedure lvContactsChange(Sender: TObject);
    procedure cmContactItemClick(Sender: TObject; Entry: TWUIMenuEntry);
    procedure mtPeopleStateChange(DataSet: TDataSet);
    procedure actNewExecute(Sender: TObject);
    procedure actNewUpdate(Sender: TObject);
    procedure actSaveExecute(Sender: TObject);
    procedure actCancelExecute(Sender: TObject);
    procedure actEditingUpdate(Sender: TObject);
    procedure actDeleteExecute(Sender: TObject);
    procedure actDeleteUpdate(Sender: TObject);
    procedure rbStretchChange(Sender: TObject);
    procedure slImgWidthChange(Sender: TObject);
    procedure navChange(Sender: TObject);
    procedure szContactsViewChangeCompleted(Sender: TObject);
    procedure tpvContactsModeChanged(Sender: TObject);
    procedure lvTwoPaneChange(Sender: TObject);
    procedure lvZoomContactsChange(Sender: TObject);
    procedure btnZoomToggleClick(Sender: TObject);
    procedure tbMainPaneToggleRequested(Sender: TObject);
    procedure asbSearchSubmit(Sender: TObject; const AText: string);
    procedure cbMainItemClick(Sender: TObject; Item: TWUICommandItem);
    procedure tsbListChange(Sender: TObject);
    procedure cmBulletsItemClick(Sender: TObject; Entry: TWUIMenuEntry);
    procedure cbfEditItemClick(Sender: TObject; Item: TWUICommandItem);
    procedure slVbWidthChange(Sender: TObject);
    procedure svPhotoViewChanged(Sender: TObject);
    procedure asbMonthsDetailLabelRequested(Sender: TObject; ScrollOffset: Double; var Text: string);
    procedure svMonthsExtentChanged(Sender: TObject);
    procedure btnZoomInClick(Sender: TObject);
    procedure btnScrollCenterClick(Sender: TObject);
    procedure btnScrollResetClick(Sender: TObject);
    procedure btnOpenFileClick(Sender: TObject);
    procedure btnBadgeCountClick(Sender: TObject);
    procedure btnBadgeGlyphClick(Sender: TObject);
    procedure btnBadgeClearClick(Sender: TObject);
    procedure btnOpenFilesClick(Sender: TObject);
    procedure btnSaveFileClick(Sender: TObject);
    procedure btnPickFolderClick(Sender: TObject);
    procedure ivPhotosChange(Sender: TObject);
    procedure ivPhotosItemInvoked(Sender: TObject; Item: TWUIViewItem);
    procedure rbItemsLayoutChange(Sender: TObject);
    procedure rbItemsTemplateChange(Sender: TObject);
    procedure rbZoomOutClick(Sender: TObject);
    procedure rbZoomInClick(Sender: TObject);
    procedure mbMainItemClick(Sender: TObject; Entry: TWUIMenuEntry);
    procedure btnTipClick(Sender: TObject);
    procedure btnTaskClick(Sender: TObject);
    procedure btnNotifyClick(Sender: TObject);
    procedure fvGalleryChange(Sender: TObject);
    procedure btnFlipNextClick(Sender: TObject);
    procedure ntfGalleryActivated(Sender: TObject; ButtonIndex: Integer; const Argument: string);
    procedure btnShowMessageClick(Sender: TObject);
    procedure btnMessageDlgClick(Sender: TObject);
    procedure btnInputQueryClick(Sender: TObject);
    procedure btnDialogClick(Sender: TObject);
    procedure btnContentDialogClick(Sender: TObject);
    procedure btnActRegisterClick(Sender: TObject);
    procedure btnActUnregisterClick(Sender: TObject);
    procedure btnActLinkClick(Sender: TObject);
    procedure btnActFileClick(Sender: TObject);
    procedure cbExtCountryChange(Sender: TObject);
    procedure cbExtCountryClear(Sender: TObject);
    procedure mcbExtChange(Sender: TObject);
    procedure btnExtSelectAllClick(Sender: TObject);
    procedure btnExtClearClick(Sender: TObject);
    procedure rbThemeChange(Sender: TObject);
    procedure rbBackdropChange(Sender: TObject);
    procedure tsCompactClick(Sender: TObject);
    procedure cbSkinChange(Sender: TObject);
    procedure chkGridEditClick(Sender: TObject);
    procedure chkGridGroupClick(Sender: TObject);
    procedure chkGridDetailsClick(Sender: TObject);
    procedure drpExtStayChange(Sender: TObject);
  private
    FWebLoaded: Boolean;
    FZoom: Integer;
    FMonthTops: array[0..11] of Double;
    FLines: TSkinLines;        // sizes of the one-line controls set by the skin
    FFillingSkins: Boolean;
    procedure FillZoomContacts;
    procedure FillSkins;
    procedure ApplySkin(const AName: string);
    procedure LoadOrders;
    procedure PlaceMonthLabels;
    procedure ShowActivationPage;
    procedure ActivationForwarded(const A: TWUIActivation);
    procedure UpdateActRegistration;
  end;

var
  frmGallery: TfrmGallery;

implementation

{$R *.dfm}
{$R 'GalleryMedia.res' 'GalleryMedia.rc'}

uses
  System.Math, System.StrUtils, System.IOUtils, System.Win.Registry, Winapi.Windows, Winapi.ShellAPI,
  WinUI.Interop,   // WUIIsPackaged
  Vcl.Imaging.pngimage, Winapi.Microsoft.CommonTypes,
  Winapi.Microsoft.UI.Xaml, Winapi.Microsoft.UI.Xaml.ControlsRT, WinUI.StyleManager, AddressDialog;

/// Text of an activation (page Activation)
function ActivationText(const A: TWUIActivation): string; forward;

const
  MonthNames: array[0..11] of string = ('January', 'February', 'March', 'April', 'May', 'June',
    'July', 'August', 'September', 'October', 'November', 'December');

procedure LoadSampleData(People, Countries: TFDMemTable);

  procedure Add(const AName, AMail: string; AAge: Integer; ABirth: TDate; AActive: Boolean;
    const ACountry: string);
  begin
    People.AppendRecord([AName, AMail, AAge, ABirth, AActive, ACountry]);
  end;

begin
  // Lookup table first: the country combo box is filled from it
  Countries.CreateDataSet;
  Countries.AppendRecord(['US', 'United States']);
  Countries.AppendRecord(['CA', 'Canada']);
  Countries.AppendRecord(['GB', 'United Kingdom']);
  Countries.AppendRecord(['FR', 'France']);
  Countries.First;

  People.CreateDataSet;
  Add('Alice Martin', 'alice.martin@example.com', 34, EncodeDate(1992, 3, 14), True, 'US');
  Add('Bruno Petit', 'bruno.petit@example.com', 41, EncodeDate(1985, 7, 2), False, 'FR');
  Add('Chloe Durand', 'chloe.durand@example.com', 28, EncodeDate(1998, 11, 23), True, 'CA');
  Add('David Leroy', 'david.leroy@example.com', 52, EncodeDate(1974, 1, 9), True, 'GB');
  Add('Emma Wilson', 'emma.wilson@example.com', 37, EncodeDate(1989, 5, 30), True, 'US');
  Add('Frank Moore', 'frank.moore@example.com', 45, EncodeDate(1981, 8, 17), False, 'CA');
  People.First;
end;

procedure TfrmGallery.FormCreate(Sender: TObject);
begin
  FZoom := 100;
  // skin of the command line (set before the form was created): one-line controls at
  // its field height, before their WinUI controls are created
  FLines := SkinLines(GallerySkinName);
  // size and position kept from one session to the next (RememberPlacement), except for
  // a skin of the command line: several Galleries side by side
  if GallerySkinName <> TWUIStyleManager.SystemStyleName then
    RememberPlacement := False;
  FitLineHeights(Self, TSkinLines.Fluent, FLines);
  gridOrders.CellHeight := FLines.GridRow;
  tsCompact.Enabled := FLines.IsFluent;
  LoadOrders;
  FillSkins;
  FillZoomContacts;
  // Activation: how this Gallery was started; a link or a file opens on its page
  lblActLaunch.Caption := ActivationText(WUIGetActivation);
  WUIOnActivated :=
    procedure(A: TWUIActivation)
    begin
      ActivationForwarded(A);
    end;
  UpdateActRegistration;
  if WUIGetActivation.Kind in [akFile, akProtocol, akNotification] then
    ShowActivationPage;
  // delivery within the next three months
  dpDelivery.MinDate := Date;
  dpDelivery.MaxDate := IncMonth(Date, 3);
  LoadSampleData(mtPeople, mtCountries);
  // As in the VCL, a TLinkFillControlToField fills itself only if its tables
  // are open when it becomes active: they are opened after the form is loaded
  lnkCountry.Active := False;
  lnkCountry.Active := True;
  // Extensions: projects with a country and tags (text field, choices separated by ";")
  mtTags.CreateDataSet;
  for var Tag in ['Urgent', 'Important', 'Later', 'Personal', 'Work', 'Travel'] do
    mtTags.AppendRecord([Tag]);
  mtTags.First;
  // multi-column lookup list (TWUILookupComboBox.ListSource): opened before the projects,
  // whose Country field gives its KeyValue
  mtWorld.CreateDataSet;
  for var C in ['US=United States;Washington;North America', 'CA=Canada;Ottawa;North America',
    'MX=Mexico;Mexico City;North America', 'BR=Brazil;Brasilia;South America', 'GB=United Kingdom;London;Europe',
    'FR=France;Paris;Europe', 'DE=Germany;Berlin;Europe', 'IT=Italy;Rome;Europe', 'ES=Spain;Madrid;Europe',
    'JP=Japan;Tokyo;Asia', 'IN=India;New Delhi;Asia', 'AU=Australia;Canberra;Oceania', 'EG=Egypt;Cairo;Africa',
    'MA=Morocco;Rabat;Africa'] do
  begin
    var Cols := C.Split(['=', ';']);
    mtWorld.AppendRecord([Cols[0], Cols[1], Cols[2], Cols[3]]);
  end;
  mtWorld.First;
  mtProjects.CreateDataSet;
  mtProjects.AppendRecord(['Website', 'FR', 'Work;Urgent']);
  mtProjects.AppendRecord(['Holidays', 'CA', 'Personal;Travel']);
  mtProjects.AppendRecord(['Annual report', 'GB', 'Work;Important;Later']);
  mtProjects.AppendRecord(['Moving', 'US', '']);
  mtProjects.First;
  // filled when they become active (as lnkCountry above)
  lnkExtProjects.Active := False;
  lnkExtProjects.Active := True;
  lnkExtCountry.Active := False;
  lnkExtCountry.Active := True;
  lnkExtTags.Active := False;
  lnkExtTags.Active := True;
  lnkExtLookup.Active := False;
  lnkExtLookup.Active := True;

  // Picture stored as a resource (GalleryMedia.rc)
  var Png := TPngImage.Create;
  try
    Png.LoadFromResourceName(HInstance, 'LANDSCAPE');
    imgPhoto.Picture.Assign(Png);
    imgFlip.Picture.Assign(Png);
    imgBig.Picture.Assign(Png);
  finally
    Png.Free;
  end;

  // Flip view: images added after the designed pages, from the images folder
  // (next to the exe, or one level up for the Win32 / Win64 builds)
  var Dir := ExtractFilePath(ParamStr(0)) + 'images\';
  if not DirectoryExists(Dir) then
    Dir := ExtractFilePath(ParamStr(0)) + '..\images\';
  for var Name in ['aurore.png', 'lagon.png', 'foret.png'] do
    if FileExists(Dir + Name) then
      fvGallery.Images.Add(Dir + Name);

  // Items view: items with an image file, an embedded picture or an icon
  ivPhotos.Items.BeginUpdate;
  try
    ivPhotos.Items.Add('Aurora', 'Sunrise, pink sky', Dir + 'aurore.png', 'Favorite');
    ivPhotos.Items.Add('Lagoon', 'Blue water', Dir + 'lagon.png', 'Globe');
    ivPhotos.Items.Add('Forest', 'Green hills', Dir + 'foret.png', 'Flag');
    ivPhotos.Items.Add('Landscape', 'Picture in a resource', '', 'Pictures').Picture.Assign(imgPhoto.Picture);
    ivPhotos.Items.Add('Lagoon at noon', 'Second visit', Dir + 'lagon.png', 'Camera');
    ivPhotos.Items.Add('Evening forest', 'Last light', Dir + 'foret.png', 'Clock');
  finally
    ivPhotos.Items.EndUpdate;
  end;
  fvGalleryChange(nil);

  // Extensions: a long list, the search appears (SearchThreshold = 10)
  mcbExtCities.Items.CommaText := 'Amsterdam,Athens,Barcelona,Berlin,Brussels,Budapest,Copenhagen,Dublin,' +
    'Edinburgh,Florence,Geneva,Hamburg,Helsinki,Lisbon,London,Lyon,Madrid,Milan,Munich,Oslo,Paris,Prague,Rome,Vienna';
  mcbExtCities.SelectedItems := ['Lisbon', 'Paris'];

  // Annotated scroll bar: twelve months of text
  rtMonths.Lines.BeginUpdate;
  try
    for var M := 1 to 12 do
    begin
      rtMonths.Lines.Add('# ' + MonthNames[M - 1]);
      for var K := 1 to 6 do
        rtMonths.Lines.Add(Format('Entry %d of %s: notes, photos and appointments of the month.',
          [K, MonthNames[M - 1]]));
      rtMonths.Lines.Add('');
    end;
  finally
    rtMonths.Lines.EndUpdate;
  end;
end;

procedure TfrmGallery.fvGalleryChange(Sender: TObject);
begin
  lblFlipState.Caption := Format('Item %d of %d', [fvGallery.SelectedIndex + 1, fvGallery.ItemCount]);
end;

procedure TfrmGallery.btnFlipNextClick(Sender: TObject);
begin
  fvGallery.SelectNext;
end;

procedure TfrmGallery.tvFoldersChange(Sender: TObject; Node: TWUITreeNode);
begin
  if Node <> nil then
    lblCollSel.Caption := 'Folder: ' + Node.Caption;
end;

procedure TfrmGallery.lvContactsChange(Sender: TObject);
begin
  if lvContacts.Selected <> nil then
    lblCollSel.Caption := 'Contact: ' + lvContacts.Selected.Caption;
end;

procedure TfrmGallery.cmContactItemClick(Sender: TObject; Entry: TWUIMenuEntry);
begin
  // ContextMenu: the right-clicked item is not necessarily the selected one
  lblCollSel.Caption := Entry.Caption;
  if lvContacts.Selected <> nil then
    lblCollSel.Caption := lblCollSel.Caption + ': ' + lvContacts.Selected.Caption;
end;

procedure TfrmGallery.mtPeopleStateChange(DataSet: TDataSet);
begin
  case mtPeople.State of
    dsInsert: lblDataState.Caption := 'New record';
    dsEdit: lblDataState.Caption := Format('Record %d of %d, editing', [mtPeople.RecNo, mtPeople.RecordCount]);
  else
    lblDataState.Caption := Format('Record %d of %d', [mtPeople.RecNo, mtPeople.RecordCount]);
  end;
end;

procedure TfrmGallery.actNewExecute(Sender: TObject);
begin
  mtPeople.Append;
  mtPeople.FieldByName('Name').AsString := 'New contact';
  mtPeople.FieldByName('Active').AsBoolean := True;
  mtPeople.FieldByName('Country').AsString := 'US';
end;

procedure TfrmGallery.actNewUpdate(Sender: TObject);
begin
  actNew.Enabled := mtPeople.Active and not (mtPeople.State in dsEditModes);
end;

procedure TfrmGallery.actSaveExecute(Sender: TObject);
begin
  mtPeople.Post;
end;

procedure TfrmGallery.actCancelExecute(Sender: TObject);
begin
  mtPeople.Cancel;
end;

// Save and Cancel: only while a record is being edited
procedure TfrmGallery.actEditingUpdate(Sender: TObject);
begin
  (Sender as TAction).Enabled := mtPeople.State in dsEditModes;
end;

procedure TfrmGallery.actDeleteExecute(Sender: TObject);
begin
  mtPeople.Delete;
end;

procedure TfrmGallery.actDeleteUpdate(Sender: TObject);
begin
  actDelete.Enabled := mtPeople.Active and not mtPeople.IsEmpty and
    not (mtPeople.State in dsEditModes);
end;

procedure TfrmGallery.rbStretchChange(Sender: TObject);
begin
  if rbStretch.ItemIndex >= 0 then
    imgPhoto.Stretch := TWUIImageStretch(rbStretch.ItemIndex);
end;

procedure TfrmGallery.slImgWidthChange(Sender: TObject);
begin
  imgPhoto.Width := slImgWidth.Position;
end;

const
  // Local HTML page (NavigateToString): shown without network access
  WebPage =
    '<!doctype html><html><head><meta charset="utf-8"><style>' +
    'body{font-family:"Segoe UI Variable","Segoe UI",sans-serif;margin:0;padding:32px;' +
    'min-height:100vh;box-sizing:border-box;' +
    'background:linear-gradient(135deg,#0f6cbd,#5b2c83);color:#fff}' +
    'h1{font-weight:600;font-size:34px;margin:0 0 8px}p{font-size:16px;opacity:.9;max-width:640px}' +
    '.cards{display:flex;gap:16px;margin-top:24px}.card{background:rgba(255,255,255,.14);' +
    'border-radius:8px;padding:16px 20px;width:180px}.card b{font-size:22px;display:block}' +
    '</style></head><body><h1>TWUIWebView</h1>' +
    '<p>The Edge browser (WebView2) in a WinUI for Delphi form: web address (URL, Navigate) ' +
    'or HTML supplied by the application (NavigateToString), JavaScript (ExecuteScript).</p>' +
    '<div class="cards"><div class="card"><b>Navigate</b>http(s) address</div>' +
    '<div class="card"><b>NavigateToString</b>local HTML</div>' +
    '<div class="card"><b>ExecuteScript</b>JSON result</div></div></body></html>';

// Subtitle = current page; the Web page loads on the first visit
// Contacts groupés par initiale : TWUIListView groupée dans un TWUISemanticZoom
procedure TfrmGallery.FillZoomContacts;
const
  Names: array[0..33] of string = ('Adam Roux', 'Alice Martin', 'Arthur Petit', 'Bruno Leroy',
    'Béatrice Morel', 'Camille Faure', 'Chloé Durand', 'Claire Rousseau', 'David Fournier',
    'Denis Girard', 'Emma Bonnet', 'Éric Lambert', 'Fanny Mercier', 'Gaël Blanc', 'Hugo Garnier',
    'Inès Chevalier', 'Jade François', 'Jules Legrand', 'Karim Gauthier', 'Léa Perrin',
    'Louis Robin', 'Manon Clément', 'Mathis Morin', 'Nina Henry', 'Noah Roussel', 'Olivia Masson',
    'Paul Marchand', 'Rose Duval', 'Sacha Denis', 'Théo Lemaire', 'Ugo Noël', 'Victor Meyer',
    'Yasmine Dufour', 'Zoé Barbier');
var
  Initial: string;
begin
  lvZoomContacts.Items.BeginUpdate;
  try
    for var N in Names do
    begin
      // initiale sans accent (É -> E)
      Initial := N.Substring(0, 1);
      if Pos(Initial, 'ÉÈÊ') > 0 then
        Initial := 'E';
      with lvZoomContacts.Items.Add(N, N.Split([' '])[0].ToLower + '@example.com', 'Contact') do
        Group := Initial;
    end;
  finally
    lvZoomContacts.Items.EndUpdate;
  end;
end;

procedure TfrmGallery.szContactsViewChangeCompleted(Sender: TObject);
begin
  if szContacts.IsZoomedInViewActive then
    btnZoomToggle.Caption := 'Show the groups'
  else
    btnZoomToggle.Caption := 'Back to the list';
end;

procedure TfrmGallery.lvZoomContactsChange(Sender: TObject);
begin
  if lvZoomContacts.Selected <> nil then
    lblZoomState.Caption := Format('Selected: %s (group %s)',
      [lvZoomContacts.Selected.Caption, lvZoomContacts.Selected.Group]);
end;

procedure TfrmGallery.tpvContactsModeChanged(Sender: TObject);
const
  Modes: array[TWUITwoPaneViewMode] of string = ('single pane', 'Wide', 'Tall');
begin
  lblTwoPaneMode.Caption := 'Mode: ' + Modes[tpvContacts.Mode];
end;

procedure TfrmGallery.lvTwoPaneChange(Sender: TObject);
begin
  if lvTwoPane.Selected <> nil then
    lblTwoPaneName.Caption := lvTwoPane.Selected.Caption + ' - ' + lvTwoPane.Selected.Description;
end;

procedure TfrmGallery.btnZoomToggleClick(Sender: TObject);
begin
  szContacts.ToggleActiveView;
end;

procedure TfrmGallery.navChange(Sender: TObject);
begin
  if nav.SettingsSelected then
    tbMain.Subtitle := 'Settings'
  else if nav.ItemIndex >= 0 then
    tbMain.Subtitle := nav.Items[nav.ItemIndex].Caption;
  if (nav.ActivePage = pgWeb) and not FWebLoaded then
  begin
    FWebLoaded := True;
    wvPage.NavigateToString(WebPage);
  end;
end;

procedure TfrmGallery.tbMainPaneToggleRequested(Sender: TObject);
begin
  nav.PaneOpen := not nav.PaneOpen;
end;

procedure TfrmGallery.asbSearchSubmit(Sender: TObject; const AText: string);
begin
  for var I := 0 to nav.Items.Count - 1 do
    if SameText(nav.Items[I].Caption, AText) then
    begin
      nav.ItemIndex := I;    // set in code: no OnChange
      navChange(nav);
      Exit;
    end;
end;

procedure TfrmGallery.tsbListChange(Sender: TObject);
begin
  lblCmdLog.Caption := 'List: ' + IfThen(tsbList.IsChecked, 'on (' + tsbList.Caption + ')', 'off');
end;

procedure TfrmGallery.cmBulletsItemClick(Sender: TObject; Entry: TWUIMenuEntry);
begin
  tsbList.Caption := Entry.Caption;
  tsbList.IsChecked := True;
  tsbListChange(nil);
end;

procedure TfrmGallery.ivPhotosChange(Sender: TObject);
begin
  if ivPhotos.SelectedItem <> nil then
    lblItemsState.Caption := 'Selected: ' + ivPhotos.SelectedItem.Caption;
end;

procedure TfrmGallery.ivPhotosItemInvoked(Sender: TObject; Item: TWUIViewItem);
begin
  lblItemsState.Caption := 'Invoked: ' + Item.Caption + ' (' + Item.Description + ')';
end;

procedure TfrmGallery.rbItemsLayoutChange(Sender: TObject);
begin
  ivPhotos.Layout := TWUIItemsLayout(rbItemsLayout.ItemIndex);
end;

procedure TfrmGallery.rbItemsTemplateChange(Sender: TObject);
begin
  ivPhotos.ItemTemplate := TWUIItemTemplateKind(rbItemsTemplate.ItemIndex);
end;

// Badge on the taskbar icon (BadgeNotificationManager)
// (the badge needs a packaged app: IsSupported is False for this unpackaged exe)
procedure TfrmGallery.btnBadgeCountClick(Sender: TObject);
begin
  if TWUIBadgeNotification.IsSupported then
    bnApp.SetBadgeAsCount(4)
  else
    ShowMessage('Badge notifications need a packaged app (MSIX).');
end;

procedure TfrmGallery.btnBadgeGlyphClick(Sender: TObject);
begin
  if TWUIBadgeNotification.IsSupported then
    bnApp.SetBadgeAsGlyph(bgActivity)
  else
    ShowMessage('Badge notifications need a packaged app (MSIX).');
end;

procedure TfrmGallery.btnBadgeClearClick(Sender: TObject);
begin
  if TWUIBadgeNotification.IsSupported then
    bnApp.ClearBadge;
end;

// Pickers: the methods wait for the dialog, like TOpenDialog.Execute
procedure TfrmGallery.btnOpenFileClick(Sender: TObject);
begin
  if not fopPicker.PickSingleFile then
  begin
    lblPickResult.Caption := 'No file selected.';
    Exit;
  end;
  lblPickResult.Caption := 'File: ' + fopPicker.Path;
  if not imgThumb.LoadThumbnail(fopPicker.Path, 256) then
    lblPickResult.Caption := lblPickResult.Caption + sLineBreak + '(no thumbnail for this file)';
end;

procedure TfrmGallery.btnOpenFilesClick(Sender: TObject);
begin
  if fopPicker.PickMultipleFiles then
    lblPickResult.Caption := Format('%d file(s): %s', [fopPicker.Paths.Count,
      string.Join(', ', fopPicker.Paths.ToStringArray)])
  else
    lblPickResult.Caption := 'No file selected.';
end;

procedure TfrmGallery.btnSaveFileClick(Sender: TObject);
begin
  if fspPicker.PickSaveFile then
    lblPickResult.Caption := 'Save as: ' + fspPicker.Path
  else
    lblPickResult.Caption := 'Cancelled.';
end;

procedure TfrmGallery.btnPickFolderClick(Sender: TObject);
begin
  if fdpPicker.PickSingleFolder then
    lblPickResult.Caption := 'Folder: ' + fdpPicker.Path
  else
    lblPickResult.Caption := 'Cancelled.';
end;

// ScrollView: animated scroll and zoom, position reported by OnViewChanged
// AnnotatedScrollBar: about 200 DIP per month in rtMonths
// Les repères suivent la position réelle des titres de mois : chaque mois forme
// deux paragraphes (titre, entrées), mesurés une fois la mise en page faite
procedure TfrmGallery.svMonthsExtentChanged(Sender: TObject);
begin
  TThread.ForceQueue(nil, PlaceMonthLabels);
end;

procedure TfrmGallery.PlaceMonthLabels;
begin
  for var M := 0 to 11 do
    FMonthTops[M] := rtMonths.ParagraphTop(2 * M);
  if FMonthTops[11] <= 0 then
    Exit;
  // repères janvier, avril, juillet, octobre
  for var I := 0 to asbMonths.Labels.Count - 1 do
    TWUIScrollBarLabel(asbMonths.Labels.Items[I]).ScrollOffset := FMonthTops[Min(I * 3, 11)];
end;

procedure TfrmGallery.asbMonthsDetailLabelRequested(Sender: TObject; ScrollOffset: Double; var Text: string);
begin
  var M := 0;
  while (M < 11) and (FMonthTops[M + 1] > 0) and (FMonthTops[M + 1] <= ScrollOffset + 1) do
    Inc(M);
  Text := MonthNames[M];
end;

procedure TfrmGallery.svPhotoViewChanged(Sender: TObject);
begin
  lblScrollState.Caption := Format('Offset %.0f, %.0f - zoom %.0f%%',
    [svPhoto.HorizontalOffset, svPhoto.VerticalOffset, svPhoto.ZoomFactor * 100]);
end;

procedure TfrmGallery.btnZoomInClick(Sender: TObject);
begin
  svPhoto.ZoomTo(2);
end;

procedure TfrmGallery.btnScrollCenterClick(Sender: TObject);
begin
  svPhoto.ScrollTo(190, 180);
end;

procedure TfrmGallery.btnScrollResetClick(Sender: TObject);
begin
  svPhoto.ZoomTo(1, False);
  svPhoto.ScrollTo(0, 0, False);
end;

procedure TfrmGallery.slVbWidthChange(Sender: TObject);
begin
  // the content keeps its design layout; the Viewbox scales it to its size
  // (Uniform: width and height change together)
  vbForm.SetBounds(vbForm.Left, vbForm.Top, Round(slVbWidth.Position), Round(slVbWidth.Position * 2 / 3));
end;

procedure TfrmGallery.cbfEditItemClick(Sender: TObject; Item: TWUICommandItem);
begin
  lblCmdLog.Caption := 'Command bar flyout: ' + Item.Caption;
  if cbfEdit.PopupComponent = imgPhoto then
    lblMediaDesc.Caption := 'Image context menu: ' + Item.Caption;
end;

// TWUIRepeatButton: OnClick is repeated while the button is held down
procedure TfrmGallery.rbZoomOutClick(Sender: TObject);
begin
  FZoom := Max(FZoom - 1, 10);
  lblCmdLog.Caption := Format('Zoom: %d%%', [FZoom]);
end;

procedure TfrmGallery.rbZoomInClick(Sender: TObject);
begin
  FZoom := Min(FZoom + 1, 400);
  lblCmdLog.Caption := Format('Zoom: %d%%', [FZoom]);
end;

procedure TfrmGallery.cbMainItemClick(Sender: TObject; Item: TWUICommandItem);
begin
  lblCmdLog.Caption := 'Command: ' + Item.Caption;
end;

procedure TfrmGallery.mbMainItemClick(Sender: TObject; Entry: TWUIMenuEntry);
begin
  lblCmdLog.Caption := 'Menu: ' + StringReplace(Entry.Caption, '&', '', [rfReplaceAll]);
end;

procedure TfrmGallery.btnTipClick(Sender: TObject);
begin
  ttHelp.Show;
end;

function IsPrime(N: Integer): Boolean;
begin
  if N < 2 then
    Exit(False);
  var D := 2;
  while D * D <= N do
  begin
    if N mod D = 0 then
      Exit(False);
    Inc(D);
  end;
  Result := True;
end;

// Calcul en arrière-plan (TTask) : l'interface reste réactive. Les contrôles
// ne sont touchés que sur le thread principal, via TThread.Queue / Synchronize.
procedure TfrmGallery.btnTaskClick(Sender: TObject);
begin
  btnTask.Enabled := False;
  pbTask.Position := 0;
  lblTask.Caption := 'Counting the prime numbers below 2,000,000' + #8230;
  TTask.Run(
    procedure
    const
      Steps = 20;
      Chunk = 100000;
    var
      Primes: Integer;
    begin
      Primes := 0;
      for var Step := 1 to Steps do
      begin
        for var N := (Step - 1) * Chunk to Step * Chunk - 1 do
          if IsPrime(N) then
            Inc(Primes);
        var Percent := Step * 100 div Steps;
        TThread.Queue(nil,
          procedure
          begin
            pbTask.Position := Percent;
          end);
      end;
      var WorkerId := TThread.Current.ThreadID;
      TThread.Synchronize(nil,
        procedure
        begin
          lblTask.Caption := Format('Done: %d prime numbers, computed on thread %d (interface: thread %d).',
            [Primes, WorkerId, MainThreadID]);
          btnTask.Enabled := True;
        end);
    end);
end;

procedure TfrmGallery.btnNotifyClick(Sender: TObject);
begin
  ntfGallery.Argument := 'order=42';
  ntfGallery.Show('Order ready', 'Order #42 is ready for pickup.');
  lblNotify.Caption := 'Notification sent: see the Windows notification center.';
end;

procedure TfrmGallery.ntfGalleryActivated(Sender: TObject; ButtonIndex: Integer; const Argument: string);
begin
  if ButtonIndex < 0 then
    lblNotify.Caption := 'Notification clicked (' + Argument + ')'
  else
    lblNotify.Caption := 'Button "' + ntfGallery.Buttons[ButtonIndex] + '" clicked (' + Argument + ')';
end;

procedure TfrmGallery.btnShowMessageClick(Sender: TObject);
begin
  ShowMessage('Hello from WinUI for Delphi!');
  lblDlgResult.Caption := 'Result: ShowMessage closed';
end;

procedure TfrmGallery.btnMessageDlgClick(Sender: TObject);
begin
  case WinUI.Forms.MessageDlg('Save your changes?', mtConfirmation, mbYesNoCancel) of
    mrYes: lblDlgResult.Caption := 'Result: Yes';
    mrNo: lblDlgResult.Caption := 'Result: No';
  else
    lblDlgResult.Caption := 'Result: Cancel';
  end;
end;

procedure TfrmGallery.btnInputQueryClick(Sender: TObject);
var
  S: string;
begin
  S := 'Jane';
  if InputQuery('Sign in', 'Your first name', S) then
    lblDlgResult.Caption := 'Result: hello ' + S
  else
    lblDlgResult.Caption := 'Result: input cancelled';
end;

procedure TfrmGallery.btnDialogClick(Sender: TObject);
var
  D: TfrmAddress;
begin
  D := TfrmAddress.Create(nil);
  try
    if D.ShowModal = mrOk then
      lblDlgResult.Caption := Format('Result: %s, %s', [D.edtStreet.Text, D.cbCity.Text])
    else
      lblDlgResult.Caption := 'Result: address cancelled';
  finally
    D.Free;
  end;
end;

// Native ContentDialog set in the Object Inspector: Execute returns the button clicked
procedure TfrmGallery.btnContentDialogClick(Sender: TObject);
begin
  case cdDelete.Execute of
    dbPrimary: lblDlgResult.Caption := 'Result: files deleted';
    dbSecondary: lblDlgResult.Caption := 'Result: files archived';
  else
    lblDlgResult.Caption := 'Result: nothing changed';
  end;
end;

{ Extensions }

procedure TfrmGallery.cbExtCountryChange(Sender: TObject);
begin
  lblExtResult.Caption := 'Result: country ' + IfThen(cbExtCountry.Text = '', '(none)', cbExtCountry.Text);
end;

procedure TfrmGallery.cbExtCountryClear(Sender: TObject);
begin
  lblExtResult.Caption := 'Result: country cleared (OnClear)';
end;

procedure TfrmGallery.mcbExtChange(Sender: TObject);
begin
  var Box := Sender as TWUIMultiComboBox;
  lblExtResult.Caption := Format('Result: %d chosen in %s: %s',
    [Box.SelectedCount, Box.Name, string.Join(', ', Box.SelectedItems)]);
end;

procedure TfrmGallery.btnExtSelectAllClick(Sender: TObject);
begin
  mcbExtTags.SelectAll;   // by code: no OnChange, as in the VCL
  lblExtResult.Caption := 'Result: all tags selected (SelectAll)';
end;

procedure TfrmGallery.btnExtClearClick(Sender: TObject);
begin
  cbExtCountry.ItemIndex := -1;
  mcbExtTags.ClearSelection;
  mcbExtCities.ClearSelection;
  lblExtResult.Caption := 'Result: everything cleared';
end;

procedure TfrmGallery.drpExtStayChange(Sender: TObject);
begin
  var P := Sender as TWUIDateRangePicker;
  if P.DayCount = 0 then
    lblExtStay.Caption := P.Header + ': none'
  else
    lblExtStay.Caption := Format('%s: %s (%d day(s), StartDate %s, EndDate %s)',
      [P.Header, P.Text, P.DayCount, DateToStr(P.StartDate), DateToStr(P.EndDate)]);
end;
procedure TfrmGallery.rbThemeChange(Sender: TObject);
const
  Themes: array[0..2] of TWUITheme = (wtDefault, wtLight, wtDark);
begin
  if rbTheme.ItemIndex >= 0 then
    Theme := Themes[rbTheme.ItemIndex];
end;

procedure TfrmGallery.rbBackdropChange(Sender: TObject);
const
  Backdrops: array[0..3] of TWUIBackdrop = (bdNone, bdMica, bdMicaAlt, bdAcrylic);
begin
  if rbBackdrop.ItemIndex >= 0 then
    Backdrop := Backdrops[rbBackdrop.ItemIndex];
end;

// Native compact sizing (DensityStyles/Compact.xaml) for the whole window
procedure TfrmGallery.tsCompactClick(Sender: TObject);
begin
  if tsCompact.Checked then
    Density := wdCompact
  else
    Density := wdDefault;
end;

// Skins (GallerySkins): Fluent, then those of the Skins folder; the active one selected
procedure TfrmGallery.FillSkins;
begin
  FFillingSkins := True;
  try
    cbSkin.Items.BeginUpdate;
    try
      cbSkin.Items.Clear;
      cbSkin.Items.Add(TWUIStyleManager.SystemStyleName);
      for var N in GallerySkinNames do
        cbSkin.Items.Add(N);
    finally
      cbSkin.Items.EndUpdate;
    end;
    cbSkin.ItemIndex := Max(0, cbSkin.Items.IndexOf(GallerySkinName));
  finally
    FFillingSkins := False;
  end;
end;

procedure TfrmGallery.cbSkinChange(Sender: TObject);
begin
  // filling, or the selection given back by the native list once loaded
  if FFillingSkins or (cbSkin.ItemIndex < 0) or SameText(cbSkin.Items[cbSkin.ItemIndex], GallerySkinName) then
    Exit;
  ApplySkin(cbSkin.Items[cbSkin.ItemIndex]);
end;

// A skin with the window open: its colors change at once, but its sizes, implicit styles
// and templates are read when the controls are created, so they are created again (as
// for the density). The one-line controls take the skin's field height first.
procedure TfrmGallery.ApplySkin(const AName: string);
begin
  if not SetGallerySkin(AName) then
  begin
    FillSkins;   // refused: the previous skin stays selected
    Exit;
  end;
  var Lines := SkinLines(AName);
  if not Lines.IsFluent and tsCompact.Checked then
  begin
    // the skin sets the size of the fields: the compact density is turned off
    tsCompact.Checked := False;
    Density := wdDefault;
  end;
  tsCompact.Enabled := Lines.IsFluent;
  FitLineHeights(Self, FLines, Lines);
  gridOrders.CellHeight := Lines.GridRow;
  FLines := Lines;
  for var I := 0 to ControlCount - 1 do
    if (Controls[I] is TWUIControl) and not TWUIControl(Controls[I]).IsWindowTitleBar then
      TWUIControl(Controls[I]).RecreatePeer;
  WUIRequestLayout;
end;

// Data grid: orders in a TFDMemTable made in code (the grid reads any TDataSet)
procedure TfrmGallery.LoadOrders;
const
  Customers: array[0..7] of string = ('Contoso', 'Fabrikam', 'Northwind', 'Adventure Works',
    'Tailspin Toys', 'Wide World Importers', 'Litware', 'Proseware');
  Countries: array[0..5] of string = ('France', 'Germany', 'Japan', 'Canada', 'Brazil', 'Morocco');
  Carriers: array[0..2] of string = ('Express', 'Standard', 'Freight');
  Notes: array[0..3] of string = ('Leave at reception', 'Gift wrap', 'Call before delivery', '');
begin
  var Orders := TFDMemTable.Create(Self);
  Orders.FieldDefs.Add('Order', ftString, 10);
  Orders.FieldDefs.Add('Customer', ftString, 30);
  Orders.FieldDefs.Add('Country', ftString, 20);
  Orders.FieldDefs.Add('Date', ftDate);
  Orders.FieldDefs.Add('Qty', ftInteger);
  Orders.FieldDefs.Add('Amount', ftCurrency);
  Orders.FieldDefs.Add('Paid', ftBoolean);
  // not in the columns: shown in the row details (RowDetails, DetailFields empty)
  Orders.FieldDefs.Add('Carrier', ftString, 20);
  Orders.FieldDefs.Add('Tracking', ftString, 20);
  Orders.FieldDefs.Add('Note', ftString, 60);
  Orders.CreateDataSet;
  for var I := 1 to 60 do
    Orders.AppendRecord([Format('SO-%.4d', [1000 + I]), Customers[(I * 5) mod 8], Countries[(I * 7) mod 6],
      EncodeDate(2026, 1 + I mod 12, 1 + (I * 11) mod 28), 1 + (I * 13) mod 40,
      (10 + (I * 37) mod 90) * 12.5, I mod 3 <> 0, Carriers[I mod 3],
      Format('%s-%.6d', [Copy(Carriers[I mod 3], 1, 2).ToUpper, 482000 + I * 137]), Notes[I mod 4]]);
  Orders.First;
  dsOrders.DataSet := Orders;
end;

procedure TfrmGallery.chkGridEditClick(Sender: TObject);
begin
  gridOrders.ReadOnly := not chkGridEdit.Checked;
end;

procedure TfrmGallery.chkGridDetailsClick(Sender: TObject);
begin
  gridOrders.RowDetails := chkGridDetails.Checked;
end;

procedure TfrmGallery.chkGridGroupClick(Sender: TObject);
begin
  if chkGridGroup.Checked then
    gridOrders.GroupField := 'Country;Customer'   // two levels, each folds on its own
  else
    gridOrders.GroupField := '';
end;

// English captions for MessageDlg / InputQuery buttons and titles
procedure SetEnglishDialogCaptions;
const
  Buttons: array[TMsgDlgBtn] of string = ('Yes', 'No', 'OK', 'Cancel', 'Abort', 'Retry',
    'Ignore', 'All', 'No to All', 'Yes to All', 'Help', 'Close');
  Titles: array[TMsgDlgType] of string = ('Warning', 'Error', 'Information', 'Confirmation', '');
begin
  for var B := Low(TMsgDlgBtn) to High(TMsgDlgBtn) do
    WUIDialogButtonCaptions[B] := Buttons[B];
  for var T := Low(TMsgDlgType) to High(TMsgDlgType) do
    WUIDialogTitles[T] := Titles[T];
end;

{ Activation }

const
  // link scheme and file type of the Activation page
  ACT_SCHEME = 'winuigallery';
  ACT_EXT = '.wuigallery';

function ActivationText(const A: TWUIActivation): string;
begin
  case A.Kind of
    akLaunch:
      if A.Arguments = '' then
        Result := 'Launch, no arguments'
      else
        Result := 'Launch: ' + A.Arguments;
    akFile: Result := 'File (' + A.Verb + '): ' + string.Join(', ', A.Files);
    akProtocol: Result := 'Link: ' + A.Uri;
    akStartup: Result := 'Sign-in (startup task ' + A.TaskId + ')';
    akNotification: Result := 'Notification: ' + A.Arguments;
  else
    Result := Format('Other activation (ExtendedActivationKind %d)', [A.RawKind]);
  end;
end;

procedure TfrmGallery.ShowActivationPage;
begin
  for var I := 0 to nav.Items.Count - 1 do
    if nav.Items[I].Page = pgActivation then
    begin
      nav.ItemIndex := I;    // set in code: no OnChange
      navChange(nav);
      Exit;
    end;
end;

// Another launch (link, file, command line) came to this Gallery, now in the foreground
procedure TfrmGallery.ActivationForwarded(const A: TWUIActivation);
begin
  lstActivations.Items.Insert(0, FormatDateTime('hh:nn:ss  ', Now) + ActivationText(A));
  ShowActivationPage;
end;

// Registered: the file type has the Gallery among its applications (OpenWithProgids)
procedure TfrmGallery.UpdateActRegistration;
var
  Names: TStringList;
begin
  if WUIIsPackaged then
  begin
    btnActRegister.Enabled := False;
    btnActUnregister.Enabled := False;
    lblActRegState.Caption := 'Packaged app: declared in the manifest';
    Exit;
  end;
  var Registered := False;
  var R := TRegistry.Create(KEY_READ);
  Names := TStringList.Create;
  try
    R.RootKey := HKEY_CURRENT_USER;
    if R.OpenKeyReadOnly('Software\Classes\' + ACT_EXT + '\OpenWithProgids') then
    begin
      R.GetValueNames(Names);
      Registered := Names.Count > 0;
    end;
  finally
    Names.Free;
    R.Free;
  end;
  btnActLink.Enabled := Registered;
  btnActFile.Enabled := Registered;
  btnActUnregister.Enabled := Registered;
  if Registered then
    lblActRegState.Caption := 'Registered for this Gallery'
  else
    lblActRegState.Caption := 'Not registered';
end;

procedure TfrmGallery.btnActRegisterClick(Sender: TObject);
begin
  WUIRegisterProtocol(ACT_SCHEME, 'WinUI for Delphi Gallery');
  WUIRegisterFileTypes([ACT_EXT], 'WinUI for Delphi Gallery sample');
  UpdateActRegistration;
end;

procedure TfrmGallery.btnActUnregisterClick(Sender: TObject);
begin
  WUIUnregisterProtocol(ACT_SCHEME);
  WUIUnregisterFileTypes([ACT_EXT]);
  UpdateActRegistration;
end;

// Opened by Windows as from a browser or the Explorer: a new Gallery process starts,
// gives its activation to this one (single instance) and ends
procedure TfrmGallery.btnActLinkClick(Sender: TObject);
begin
  ShellExecute(0, 'open', PChar(ACT_SCHEME + ':hello?from=gallery'), nil, nil, SW_SHOWNORMAL);
end;

procedure TfrmGallery.btnActFileClick(Sender: TObject);
begin
  var F := TPath.Combine(TPath.GetTempPath, 'Sample' + ACT_EXT);
  TFile.WriteAllText(F, 'WinUI for Delphi Gallery sample');
  ShellExecute(0, 'open', PChar(F), nil, nil, SW_SHOWNORMAL);
end;


initialization
  SetEnglishDialogCaptions;

end.
