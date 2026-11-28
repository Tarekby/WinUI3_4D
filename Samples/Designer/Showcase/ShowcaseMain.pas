unit ShowcaseMain;

// WinUI for Delphi showcase: the same application as Samples\Xaml\Showcase, built the
// VCL way. One form designed in the IDE (title bar, NavigationView whose pages are
// panels), a dialog designed as a form, and a second window. Customers are a
// TFDMemTable shown by a TWUIDataGrid.

interface

uses
  Winapi.Windows, System.SysUtils, System.Classes, System.UITypes, System.Math, System.StrUtils,
  Vcl.Controls, Vcl.Graphics, Vcl.StdCtrls, Vcl.Forms,
  Data.DB, FireDAC.Stan.Intf, FireDAC.Stan.Option, FireDAC.Stan.Param,
  FireDAC.Stan.Error, FireDAC.DatS, FireDAC.Phys.Intf, FireDAC.DApt.Intf,
  FireDAC.Comp.DataSet, FireDAC.Comp.Client, FireDAC.UI.Intf, FireDAC.VCLUI.Wait,
  WinUI.Forms, WinUI.Controls, WinUI.Navigation, WinUI.Tabs, WinUI.Lists, WinUI.Commands,
  WinUI.MenuEntries, WinUI.MenuBar, WinUI.Inputs, WinUI.Extras,
  WinUI.Advanced, WinUI.Layout, WinUI.Paging, WinUI.Ext.DataGrid, WinUI.Styles, WinUI.Windowing, WinUI.DataTransfer;

type
  TfrmShowcase = class(TWinUIForm)
    nav: TWUINavigationView;
    pgHome: TWUIPanel;
    lblHomeTitle: TWUILabel;
    lblHomeSub: TWUILabel;
    ibHome: TWUIInfoBar;
    pnlCount: TWUIPanel;
    lblCountCap: TWUILabel;
    lblCount: TWUILabel;
    pnlActive: TWUIPanel;
    lblActiveCap: TWUILabel;
    lblActive: TWUILabel;
    pbActive: TWUIProgressBar;
    lblActivePct: TWUILabel;
    pnlRevenue: TWUIPanel;
    lblRevenueCap: TWUILabel;
    lblRevenue: TWUILabel;
    lblExplore: TWUILabel;
    pnlGoControls: TWUIPanel;
    lblGoControls: TWUILabel;
    lblGoControlsText: TWUILabel;
    btnGoControls: TWUIButton;
    pnlGoCustomers: TWUIPanel;
    lblGoCustomers: TWUILabel;
    lblGoCustomersText: TWUILabel;
    btnGoCustomers: TWUIButton;
    pnlGoCollections: TWUIPanel;
    lblGoCollections: TWUILabel;
    lblGoCollectionsText: TWUILabel;
    btnGoCollections: TWUIButton;
    pnlGoDialogs: TWUIPanel;
    lblGoDialogs: TWUILabel;
    lblGoDialogsText: TWUILabel;
    btnGoDialogs: TWUIButton;
    hlHomeDocs: TWUIHyperlink;
    pgControls: TWUIPanel;
    lblControlsTitle: TWUILabel;
    ibStatus: TWUIInfoBar;
    svControls: TWUIScrollView;
    pnlControls: TWUIPanel;
    pnlButtons: TWUIPanel;
    lblButtons: TWUILabel;
    btnPlain: TWUIButton;
    btnAccent: TWUIButton;
    tbToggle: TWUIToggleButton;
    rpCount: TWUIRepeatButton;
    lblRepeat: TWUILabel;
    spSend: TWUISplitButton;
    ddSort: TWUIDropDownButton;
    hlControls: TWUIHyperlink;
    pnlSelection: TWUIPanel;
    lblSelection: TWUILabel;
    chkThree: TWUICheckBox;
    rbShipping: TWUIRadioButtons;
    tsBusy: TWUIToggleSwitch;
    prBusy: TWUIProgressRing;
    cbCountry: TWUIComboBox;
    pnlValues: TWUIPanel;
    lblValues: TWUILabel;
    slVolume: TWUISlider;
    pbVolume: TWUIProgressBar;
    nbQuantity: TWUINumberBox;
    rtStars: TWUIRating;
    pnlText: TWUIPanel;
    lblText: TWUILabel;
    edtComment: TWUIEdit;
    pwdSecret: TWUIPasswordEdit;
    asbFruit: TWUIAutoSuggestBox;
    pnlDates: TWUIPanel;
    lblDates: TWUILabel;
    dpDue: TWUIDatePicker;
    dsBirthday: TWUIDateSpinner;
    tpAlarm: TWUITimePicker;
    cpColor: TWUIColorPicker;
    pgCustomers: TWUIPanel;
    lblCustomersTitle: TWUILabel;
    asbFilter: TWUIAutoSuggestBox;
    btnClear: TWUIButton;
    chkInactive: TWUICheckBox;
    gridCustomers: TWUIDataGrid;
    lblSummary: TWUILabel;
    btnOpen: TWUIButton;
    btnRemove: TWUIButton;
    lblGridHint: TWUILabel;
    pnlNew: TWUIPanel;
    lblNew: TWUILabel;
    edtNewName: TWUIEdit;
    edtNewCompany: TWUIEdit;
    edtNewEmail: TWUIEdit;
    btnAdd: TWUIButton;
    pgCollections: TWUIPanel;
    lblCollectionsTitle: TWUILabel;
    lblCollStatus: TWUILabel;
    pgcCollections: TWUIPageControl;
    tabFolders: TWUITabSheet;
    bcFolder: TWUIBreadcrumbBar;
    tvFolders: TWUITreeView;
    tabColors: TWUITabSheet;
    lvColors: TWUIListView;
    tabSlides: TWUITabSheet;
    fvSlides: TWUIFlipView;
    pgSlide1: TWUIFlipViewPage;
    lblSlide1: TWUILabel;
    pgSlide2: TWUIFlipViewPage;
    lblSlide2: TWUILabel;
    pgSlide3: TWUIFlipViewPage;
    lblSlide3: TWUILabel;
    pgSlide4: TWUIFlipViewPage;
    lblSlide4: TWUILabel;
    ppSlides: TWUIPipsPager;
    tabCalendar: TWUITabSheet;
    cvCalendar: TWUICalendarView;
    expWhat: TWUIExpander;
    lblWhat: TWUILabel;
    pgDialogs: TWUIPanel;
    mbMain: TWUIMenuBar;
    cbMain: TWUICommandBar;
    lblDialogsTitle: TWUILabel;
    ibDialogs: TWUIInfoBar;
    lblInfoBar: TWUILabel;
    btnSevInfo: TWUIButton;
    btnSevSuccess: TWUIButton;
    btnSevWarning: TWUIButton;
    btnSevError: TWUIButton;
    lblDialogsSub: TWUILabel;
    btnConfirm: TWUIButton;
    btnSignIn: TWUIButton;
    btnTip: TWUIButton;
    lblFlyouts: TWUILabel;
    btnFlyout: TWUIButton;
    pnlRightClick: TWUIPanel;
    lblRightClick: TWUILabel;
    flyBrightness: TWUIFlyout;
    lblFlyout: TWUILabel;
    slBrightness: TWUISlider;
    pgStyles: TWUIPanel;
    lblStylesTitle: TWUILabel;
    lblStylesSub: TWUILabel;
    pnlAccent: TWUIPanel;
    lblAccent: TWUILabel;
    lblAccentHint: TWUILabel;
    btnAccSystem: TWUIButton;
    btnAccPurple: TWUIButton;
    btnAccGreen: TWUIButton;
    btnAccOrange: TWUIButton;
    btnAccSample: TWUIButton;
    tsAccSample: TWUIToggleSwitch;
    chkAccSample: TWUICheckBox;
    slAccSample: TWUISlider;
    pbAccSample: TWUIProgressBar;
    pnlColors: TWUIPanel;
    lblColors: TWUILabel;
    lblColorsHint: TWUILabel;
    btnDanger: TWUIButton;
    btnApprove: TWUIButton;
    edtTinted: TWUIEdit;
    cbTinted: TWUIComboBox;
    lblTinted: TWUILabel;
    pnlNamed: TWUIPanel;
    lblNamed: TWUILabel;
    lblNamedHint: TWUILabel;
    btnPill: TWUIButton;
    btnPillAccent: TWUIButton;
    btnOutline: TWUIButton;
    lblBrand: TWUILabel;
    sbStyles: TWUIStyleBook;
    pgMotion: TWUIPanel;
    lblMotionTitle: TWUILabel;
    lblMotionSub: TWUILabel;
    pnlImplicit: TWUIPanel;
    lblImplicit: TWUILabel;
    lblImplicitHint: TWUILabel;
    pnlTarget: TWUIPanel;
    lblTarget: TWUILabel;
    btnFade: TWUIButton;
    btnSlide: TWUIButton;
    btnGrow: TWUIButton;
    btnSpin: TWUIButton;
    btnResetMotion: TWUIButton;
    pnlElevation: TWUIPanel;
    lblElevation: TWUILabel;
    lblElevationHint: TWUILabel;
    pnlLifted: TWUIPanel;
    lblLifted: TWUILabel;
    slElevation: TWUISlider;
    pnlConnected: TWUIPanel;
    lblConnected: TWUILabel;
    lblConnectedHint: TWUILabel;
    pnlThumb: TWUIPanel;
    lblThumb: TWUILabel;
    btnOpenDetail: TWUIButton;
    pnlDetail: TWUIPanel;
    lblDetail: TWUILabel;
    lblDetailText: TWUILabel;
    btnCloseDetail: TWUIButton;
    pgTransfer: TWUIPanel;
    lblTransferTitle: TWUILabel;
    lblTransferSub: TWUILabel;
    pnlDrop: TWUIPanel;
    lblDrop: TWUILabel;
    lblDropHint: TWUILabel;
    pnlDropZone: TWUIPanel;
    lblDropZone: TWUILabel;
    lblDropped: TWUILabel;
    pnlDrag: TWUIPanel;
    lblDrag: TWUILabel;
    lblDragHint: TWUILabel;
    pnlDragMe: TWUIPanel;
    lblDragMe: TWUILabel;
    pnlClipboard: TWUIPanel;
    lblClipboard: TWUILabel;
    edtClip: TWUIEdit;
    btnCopy: TWUIButton;
    btnPaste: TWUIButton;
    lblClip: TWUILabel;
    pgSettings: TWUIPanel;
    lblSettingsTitle: TWUILabel;
    rbTheme: TWUIRadioButtons;
    rbBackdrop: TWUIRadioButtons;
    tsOnTop: TWUIToggleSwitch;
    rbWindowMode: TWUIRadioButtons;
    tsNotifications: TWUIToggleSwitch;
    edtDisplayName: TWUIEdit;
    cbStartPage: TWUIComboBox;
    expAboutApp: TWUIExpander;
    lblAboutApp: TWUILabel;
    btnOpenAbout: TWUIButton;
    cmSend: TWUIContextMenu;
    cmSort: TWUIContextMenu;
    cmClipboard: TWUIContextMenu;
    ttTip: TWUITeachingTip;
    mtCustomers: TFDMemTable;
    dsCustomers: TDataSource;
    procedure FormCreate(Sender: TObject);
    procedure navChange(Sender: TObject);
    procedure navItemClick(Sender: TObject; Item: TWUINavItem);
    procedure navBackRequested(Sender: TObject);
    procedure navSearchSubmit(Sender: TObject; const AText: string);
    procedure btnGoControlsClick(Sender: TObject);
    procedure btnGoCustomersClick(Sender: TObject);
    procedure btnGoCollectionsClick(Sender: TObject);
    procedure btnGoDialogsClick(Sender: TObject);
    procedure ButtonClick(Sender: TObject);
    procedure tbToggleClick(Sender: TObject);
    procedure rpCountClick(Sender: TObject);
    procedure spSendClick(Sender: TObject);
    procedure MenuItemClick(Sender: TObject; Entry: TWUIMenuEntry);
    procedure chkThreeClick(Sender: TObject);
    procedure rbShippingChange(Sender: TObject);
    procedure tsBusyClick(Sender: TObject);
    procedure cbCountryChange(Sender: TObject);
    procedure slVolumeChange(Sender: TObject);
    procedure nbQuantityChange(Sender: TObject);
    procedure rtStarsChange(Sender: TObject);
    procedure edtCommentChange(Sender: TObject);
    procedure pwdSecretChange(Sender: TObject);
    procedure asbFruitSubmit(Sender: TObject; const AText: string);
    procedure dpDueChange(Sender: TObject);
    procedure dsBirthdayChange(Sender: TObject);
    procedure tpAlarmChange(Sender: TObject);
    procedure cpColorChange(Sender: TObject);
    procedure asbFilterChange(Sender: TObject);
    procedure btnClearClick(Sender: TObject);
    procedure chkInactiveClick(Sender: TObject);
    procedure gridCustomersDblClick(Sender: TObject);
    procedure btnOpenClick(Sender: TObject);
    procedure btnRemoveClick(Sender: TObject);
    procedure btnAddClick(Sender: TObject);
    procedure mtCustomersFilterRecord(DataSet: TDataSet; var Accept: Boolean);
    procedure pgcCollectionsChange(Sender: TObject);
    procedure bcFolderItemClick(Sender: TObject; Index: Integer);
    procedure tvFoldersItemClick(Sender: TObject; Node: TWUITreeNode);
    procedure lvColorsChange(Sender: TObject);
    procedure fvSlidesChange(Sender: TObject);
    procedure cvCalendarChange(Sender: TObject);
    procedure mbMainItemClick(Sender: TObject; Entry: TWUIMenuEntry);
    procedure cbMainItemClick(Sender: TObject; Item: TWUICommandItem);
    procedure SeverityClick(Sender: TObject);
    procedure btnConfirmClick(Sender: TObject);
    procedure btnSignInClick(Sender: TObject);
    procedure btnTipClick(Sender: TObject);
    procedure ttTipActionClick(Sender: TObject);
    procedure rbThemeChange(Sender: TObject);
    procedure rbBackdropChange(Sender: TObject);
    procedure tsOnTopClick(Sender: TObject);
    procedure rbWindowModeChange(Sender: TObject);
    procedure FormWindowModeChange(Sender: TObject);
    procedure pnlDropZoneDropFiles(Sender: TObject; Files: TStrings);
    procedure pnlDropZoneDropText(Sender: TObject; const Text: string);
    procedure btnCopyClick(Sender: TObject);
    procedure btnPasteClick(Sender: TObject);
    procedure AccentSwatchClick(Sender: TObject);
    procedure btnFadeClick(Sender: TObject);
    procedure btnSlideClick(Sender: TObject);
    procedure btnGrowClick(Sender: TObject);
    procedure btnSpinClick(Sender: TObject);
    procedure btnResetMotionClick(Sender: TObject);
    procedure slElevationChange(Sender: TObject);
    procedure btnOpenDetailClick(Sender: TObject);
    procedure btnCloseDetailClick(Sender: TObject);
    procedure btnOpenAboutClick(Sender: TObject);
  private
    FRepeats: Integer;
    FHistory: TArray<TWUIPanel>;   // pages left, for the Back button
    FCurrent: TWUIPanel;
    FFilter: string;
    procedure CreateCustomers;
    procedure FiguresChanged;
    procedure Refilter;
    function ItemOf(APage: TWUIPanel): TWUINavItem;
    procedure ShowPage(APage: TWUIPanel);
    procedure SecondInstance(const AArguments: string);
    procedure ClipboardChanged;
    procedure EditCurrentCustomer;
    procedure Report(const AText: string);
    procedure ReportDialog(ASeverity: TWUIInfoSeverity; const AText: string);
    procedure OpenAbout;
  end;

var
  frmShowcase: TfrmShowcase;

implementation

{$R *.dfm}

uses
  System.RegularExpressions, Vcl.Menus, CustomerDialog, SignInDialog, AboutForm;

const
  TierNames: array[0..2] of string = ('Standard', 'Gold', 'Platinum');

function Money(const AValue: Double): string;
begin
  Result := '$' + FormatFloat('#,##0', AValue, TFormatSettings.Invariant);
end;

function IsEmail(const S: string): Boolean;
begin
  Result := TRegEx.IsMatch(S, '^[^@\s]+@[^@\s]+\.[^@\s]+$');
end;

{ Form }

procedure TfrmShowcase.FormCreate(Sender: TObject);
begin
  // English application: number and date formats, and the captions of the
  // MessageDlg and ShowMessage boxes of WinUI for Delphi
  FormatSettings := TFormatSettings.Create('en-US');
  // single instance (Showcase.dpr): a second launch brings this window back
  WUIOnSecondInstance :=
    procedure(AArguments: string)
    begin
      SecondInstance(AArguments);
    end;
  WUIDialogButtonCaptions[TMsgDlgBtn.mbYes] := 'Yes';
  WUIDialogButtonCaptions[TMsgDlgBtn.mbNo] := 'No';
  WUIDialogButtonCaptions[TMsgDlgBtn.mbOK] := 'OK';
  WUIDialogButtonCaptions[TMsgDlgBtn.mbCancel] := 'Cancel';
  WUIDialogTitles[TMsgDlgType.mtConfirmation] := 'Confirm';
  WUIDialogTitles[TMsgDlgType.mtWarning] := 'Warning';
  WUIDialogTitles[TMsgDlgType.mtError] := 'Error';
  WUIDialogTitles[TMsgDlgType.mtInformation] := 'Information';
  CreateCustomers;
  FCurrent := pgHome;
  FiguresChanged;
end;

procedure TfrmShowcase.CreateCustomers;

  procedure Add(const AName, ACompany, AEmail, ACity: string; ATier: Integer;
    ARevenue: Double; AActive: Boolean);
  begin
    mtCustomers.AppendRecord([AName, ACompany, AEmail, ACity, TierNames[ATier], ARevenue, AActive]);
  end;

begin
  mtCustomers.FieldDefs.Add('Name', ftString, 60);
  mtCustomers.FieldDefs.Add('Company', ftString, 60);
  mtCustomers.FieldDefs.Add('Email', ftString, 80);
  mtCustomers.FieldDefs.Add('City', ftString, 40);
  mtCustomers.FieldDefs.Add('Tier', ftString, 10);
  mtCustomers.FieldDefs.Add('Revenue', ftFloat);
  mtCustomers.FieldDefs.Add('Active', ftBoolean);
  mtCustomers.CreateDataSet;
  (mtCustomers.FieldByName('Revenue') as TFloatField).DisplayFormat := '$#,##0';
  (mtCustomers.FieldByName('Active') as TBooleanField).DisplayValues := 'Yes;No';
  Add('Ada Lovelace', 'Analytical Engines', 'ada@engines.example', 'London', 2, 125000, True);
  Add('Alan Turing', 'Bletchley Labs', 'alan@bletchley.example', 'Manchester', 1, 86000, True);
  Add('Grace Hopper', 'COBOL Works', 'grace@cobol.example', 'New York', 2, 142500, True);
  Add('Niklaus Wirth', 'Pascal & Co', 'niklaus@pascal.example', 'Zurich', 1, 64300, True);
  Add('Anders Hejlsberg', 'Turbo Tools', 'anders@turbo.example', 'Copenhagen', 0, 38900, False);
  Add('Margaret Hamilton', 'Apollo Software', 'margaret@apollo.example', 'Boston', 0, 51200, True);
  mtCustomers.Filtered := True;     // OnFilterRecord: search text and inactive customers
  mtCustomers.First;
end;

// Figures of the home page and badge of the menu, over all the customers (a cloned
// cursor: the grid and its current record are not touched)
procedure TfrmShowcase.FiguresChanged;
var
  All: TFDMemTable;
  Count, Active: Integer;
  Revenue: Double;
begin
  Count := 0;
  Active := 0;
  Revenue := 0;
  All := TFDMemTable.Create(nil);
  try
    All.CloneCursor(mtCustomers, True);
    All.First;
    while not All.Eof do
    begin
      Inc(Count);
      if All.FieldByName('Active').AsBoolean then
        Inc(Active);
      Revenue := Revenue + All.FieldByName('Revenue').AsFloat;
      All.Next;
    end;
  finally
    All.Free;
  end;
  lblCount.Caption := IntToStr(Count);
  lblActive.Caption := IntToStr(Active);
  pbActive.Position := IfThen(Count = 0, 0, Round(100 * Active / Count));
  lblActivePct.Caption := Format('%d %% of all customers', [pbActive.Position]);
  lblRevenue.Caption := Money(Revenue);
  ItemOf(pgCustomers).Badge := Count;
  if mtCustomers.RecordCount = Count then
    lblSummary.Caption := Format('%d customers', [Count])
  else
    lblSummary.Caption := Format('%d of %d customers', [mtCustomers.RecordCount, Count]);
end;

{ Navigation }

// History for the Back button of the pane: the page left is remembered
procedure TfrmShowcase.navChange(Sender: TObject);
begin
  if (FCurrent <> nil) and (FCurrent <> nav.ActivePage) then
    FHistory := FHistory + [FCurrent];
  FCurrent := nav.ActivePage;
  nav.BackEnabled := Length(FHistory) > 0;
  // Drag and drop page: from now on, the clipboard line follows every copy
  if FCurrent = pgTransfer then
  begin
    WUIWatchClipboard(ClipboardChanged);
    ClipboardChanged;
  end;
end;

procedure TfrmShowcase.navBackRequested(Sender: TObject);
begin
  if Length(FHistory) = 0 then
    Exit;
  var Previous := FHistory[High(FHistory)];
  SetLength(FHistory, High(FHistory));
  FCurrent := nil;                 // going back: nothing to remember
  ShowPage(Previous);
end;

// "About" is not selectable: the native ItemInvoked reports the click
procedure TfrmShowcase.navItemClick(Sender: TObject; Item: TWUINavItem);
begin
  if (Item <> nil) and (Item.Caption = 'About') then
    OpenAbout;
end;

function TfrmShowcase.ItemOf(APage: TWUIPanel): TWUINavItem;
begin
  for var I := 0 to nav.Items.Count - 1 do
    if nav.Items[I].Page = APage then
      Exit(nav.Items[I]);
  Result := nil;
end;

procedure TfrmShowcase.ShowPage(APage: TWUIPanel);
begin
  var Item := ItemOf(APage);
  if Item = nil then
    Exit;
  nav.ItemIndex := Item.Index;     // set in code: no OnChange
  navChange(nav);
end;

// Search box of the pane: filters the customers and shows them
procedure TfrmShowcase.navSearchSubmit(Sender: TObject; const AText: string);
begin
  asbFilter.Text := AText;
  FFilter := AText.Trim.ToLower;
  Refilter;
  ShowPage(pgCustomers);
end;

procedure TfrmShowcase.btnGoControlsClick(Sender: TObject);
begin
  ShowPage(pgControls);
end;

procedure TfrmShowcase.btnGoCustomersClick(Sender: TObject);
begin
  ShowPage(pgCustomers);
end;

procedure TfrmShowcase.btnGoCollectionsClick(Sender: TObject);
begin
  ShowPage(pgCollections);
end;

procedure TfrmShowcase.btnGoDialogsClick(Sender: TObject);
begin
  ShowPage(pgDialogs);
end;

// Opened once the click is over: the clicked menu item takes the focus after its
// event and would bring this window back in front of the new one
procedure TfrmShowcase.OpenAbout;
begin
  TThread.ForceQueue(nil,
    procedure
    begin
      TfrmAbout.Create(Application).Show;
    end);
end;

procedure TfrmShowcase.btnOpenAboutClick(Sender: TObject);
begin
  OpenAbout;
end;

{ Controls }

procedure TfrmShowcase.Report(const AText: string);
begin
  if ibStatus <> nil then
    ibStatus.Message := AText;
end;

procedure TfrmShowcase.ButtonClick(Sender: TObject);
begin
  Report('Clicked "' + (Sender as TWUIButton).Caption + '"');
end;

procedure TfrmShowcase.tbToggleClick(Sender: TObject);
begin
  Report('Toggle button ' + IfThen(tbToggle.Checked, 'checked', 'unchecked'));
end;

procedure TfrmShowcase.rpCountClick(Sender: TObject);
begin
  Inc(FRepeats);
  lblRepeat.Caption := IntToStr(FRepeats);
  Report(Format('Repeat button: %d clicks', [FRepeats]));
end;

procedure TfrmShowcase.spSendClick(Sender: TObject);
begin
  Report('Split button: main part clicked');
end;

procedure TfrmShowcase.MenuItemClick(Sender: TObject; Entry: TWUIMenuEntry);
begin
  var Text := 'Menu item "' + StripHotkey(Entry.Caption) + '"';
  if Entry.Kind = mkCheck then
    Text := Text + IfThen(Entry.Checked, ' (on)', ' (off)');
  if pgDialogs = nav.ActivePage then
    ReportDialog(isInformational, Text)
  else
    Report(Text);
end;

procedure TfrmShowcase.chkThreeClick(Sender: TObject);
const
  States: array[TCheckBoxState] of string = ('unchecked', 'checked', 'indeterminate');
begin
  Report('Check box ' + States[chkThree.State]);
end;

procedure TfrmShowcase.rbShippingChange(Sender: TObject);
begin
  Report('Shipping: ' + rbShipping.Text);
end;

procedure TfrmShowcase.tsBusyClick(Sender: TObject);
begin
  prBusy.Active := tsBusy.Checked;
  Report('Toggle switch ' + IfThen(tsBusy.Checked, 'on: the ring turns', 'off'));
end;

procedure TfrmShowcase.cbCountryChange(Sender: TObject);
begin
  Report('Country: ' + cbCountry.Text);
end;

procedure TfrmShowcase.slVolumeChange(Sender: TObject);
begin
  pbVolume.Position := slVolume.Position;
  Report(Format('Volume: %d', [slVolume.Position]));
end;

procedure TfrmShowcase.nbQuantityChange(Sender: TObject);
begin
  if IsNan(nbQuantity.Value) then
    Report('Quantity: empty')
  else
    Report(Format('Quantity: %.0f', [nbQuantity.Value]));
end;

procedure TfrmShowcase.rtStarsChange(Sender: TObject);
begin
  if rtStars.Value < 0 then
    Report('Rating cleared')
  else
    Report(Format('Rating: %.0f star(s)', [rtStars.Value]));
end;

procedure TfrmShowcase.edtCommentChange(Sender: TObject);
begin
  Report(Format('Comment: %d character(s)', [Length(edtComment.Text)]));
end;

procedure TfrmShowcase.pwdSecretChange(Sender: TObject);
begin
  Report(Format('Password: %d character(s), never shown', [Length(pwdSecret.Password)]));
end;

procedure TfrmShowcase.asbFruitSubmit(Sender: TObject; const AText: string);
begin
  Report('Fruit: ' + AText);
end;

procedure TfrmShowcase.dpDueChange(Sender: TObject);
begin
  if dpDue.IsEmpty then
    Report('Due date cleared')
  else
    Report('Due date: ' + FormatDateTime('yyyy-mm-dd', dpDue.Date));
end;

procedure TfrmShowcase.dsBirthdayChange(Sender: TObject);
begin
  Report('Birthday: ' + FormatDateTime('yyyy-mm-dd', dsBirthday.Date));
end;

procedure TfrmShowcase.tpAlarmChange(Sender: TObject);
begin
  Report('Alarm: ' + FormatDateTime('hh:nn', tpAlarm.Time));
end;

procedure TfrmShowcase.cpColorChange(Sender: TObject);
begin
  var C := ColorToRGB(cpColor.Color);
  Report(Format('Color: #%.2x%.2x%.2x', [GetRValue(C), GetGValue(C), GetBValue(C)]));
end;

{ Customers }

procedure TfrmShowcase.mtCustomersFilterRecord(DataSet: TDataSet; var Accept: Boolean);
begin
  Accept := chkInactive.Checked or DataSet.FieldByName('Active').AsBoolean;
  if Accept and (FFilter <> '') then
    Accept := DataSet.FieldByName('Name').AsString.ToLower.Contains(FFilter) or
      DataSet.FieldByName('Company').AsString.ToLower.Contains(FFilter) or
      DataSet.FieldByName('City').AsString.ToLower.Contains(FFilter);
end;

procedure TfrmShowcase.Refilter;
begin
  mtCustomers.Filtered := False;
  mtCustomers.Filtered := True;
  FiguresChanged;
end;

procedure TfrmShowcase.asbFilterChange(Sender: TObject);
begin
  FFilter := asbFilter.Text.Trim.ToLower;
  Refilter;
end;

procedure TfrmShowcase.btnClearClick(Sender: TObject);
begin
  asbFilter.Text := '';
  FFilter := '';
  Refilter;
end;

procedure TfrmShowcase.chkInactiveClick(Sender: TObject);
begin
  Refilter;
end;

procedure TfrmShowcase.EditCurrentCustomer;
begin
  if mtCustomers.IsEmpty then
    Exit;
  case TfrmCustomer.Execute(mtCustomers) of
    mrOk:
      FiguresChanged;
    mrAbort:   // "Delete" of the dialog: confirmed here, once the dialog is closed
      btnRemoveClick(nil);
  end;
end;

procedure TfrmShowcase.gridCustomersDblClick(Sender: TObject);
begin
  EditCurrentCustomer;
end;

procedure TfrmShowcase.btnOpenClick(Sender: TObject);
begin
  EditCurrentCustomer;
end;

procedure TfrmShowcase.btnRemoveClick(Sender: TObject);
begin
  if mtCustomers.IsEmpty then
    Exit;
  if MessageDlg('Delete ' + mtCustomers.FieldByName('Name').AsString + '?' + sLineBreak +
    'The customer is removed from the list. This cannot be undone.', mtConfirmation,
    [mbYes, mbNo], 0) = mrYes then
  begin
    mtCustomers.Delete;
    FiguresChanged;
  end;
end;

// New customer: validation messages in the Description of each field
procedure TfrmShowcase.btnAddClick(Sender: TObject);
var
  Name, Email: string;
begin
  Name := edtNewName.Text.Trim;
  Email := edtNewEmail.Text.Trim;
  if Name = '' then
    edtNewName.Description := 'Enter a name'
  else if Length(Name) < 2 then
    edtNewName.Description := 'Use at least 2 characters'
  else
    edtNewName.Description := '';
  if (Email <> '') and not IsEmail(Email) then
    edtNewEmail.Description := 'Not a valid e-mail address'
  else
    edtNewEmail.Description := '';
  if (edtNewName.Description <> '') or (edtNewEmail.Description <> '') then
    Exit;
  mtCustomers.AppendRecord([Name, edtNewCompany.Text.Trim, Email, '', TierNames[0], 0, True]);
  edtNewName.Text := '';
  edtNewCompany.Text := '';
  edtNewEmail.Text := '';
  FiguresChanged;
end;

{ Collections }

procedure TfrmShowcase.pgcCollectionsChange(Sender: TObject);
begin
  lblCollStatus.Caption := 'Tab: ' + pgcCollections.ActivePage.Caption;
end;

procedure TfrmShowcase.tvFoldersItemClick(Sender: TObject; Node: TWUITreeNode);
var
  Names: TArray<string>;
begin
  while Node <> nil do
  begin
    Names := [Node.Caption] + Names;
    Node := Node.Parent;
  end;
  bcFolder.Items.Text := 'Folders' + sLineBreak + string.Join(sLineBreak, Names);
  lblCollStatus.Caption := 'Folder: ' + string.Join(' / ', Names);
end;

procedure TfrmShowcase.bcFolderItemClick(Sender: TObject; Index: Integer);
begin
  lblCollStatus.Caption := 'Breadcrumb: ' + bcFolder.Items[Index];
end;

procedure TfrmShowcase.lvColorsChange(Sender: TObject);
begin
  if lvColors.Selected <> nil then
    lblCollStatus.Caption := 'Color: ' + lvColors.Selected.Caption + ' ' + lvColors.Selected.Description;
end;

procedure TfrmShowcase.fvSlidesChange(Sender: TObject);
begin
  lblCollStatus.Caption := Format('Slide %d of 4', [fvSlides.SelectedIndex + 1]);
end;

procedure TfrmShowcase.cvCalendarChange(Sender: TObject);
begin
  lblCollStatus.Caption := Format('%d date(s) selected in the calendar', [Length(cvCalendar.SelectedDates)]);
end;

{ Dialogs and menus }

procedure TfrmShowcase.ReportDialog(ASeverity: TWUIInfoSeverity; const AText: string);
begin
  ibDialogs.Severity := ASeverity;
  ibDialogs.Message := AText;
  ibDialogs.Visible := True;
end;

procedure TfrmShowcase.mbMainItemClick(Sender: TObject; Entry: TWUIMenuEntry);
begin
  if Entry.Caption = 'Delete everything...' then
    btnConfirmClick(nil)
  else if Entry.Caption = 'Show a tip' then
    btnTipClick(nil)
  else
    MenuItemClick(Sender, Entry);
end;

procedure TfrmShowcase.cbMainItemClick(Sender: TObject; Item: TWUICommandItem);
begin
  if Item.Kind = ckToggle then
    ReportDialog(isInformational, 'Command "' + Item.Caption + '" ' + IfThen(Item.Checked, 'on', 'off'))
  else
    ReportDialog(isInformational, 'Command "' + Item.Caption + '"');
end;

procedure TfrmShowcase.SeverityClick(Sender: TObject);
const
  Texts: array[0..3] of string = ('An information', 'It worked', 'Be careful', 'Something failed');
begin
  var Level := (Sender as TWUIButton).Tag;
  ReportDialog(TWUIInfoSeverity(Level), Texts[Level] + ': severity ' + IntToStr(Level));
end;

// Three free buttons in a native ContentDialog, blocking like MessageDlg
procedure TfrmShowcase.btnConfirmClick(Sender: TObject);
begin
  case WUIButtonsDlg('This is a native ContentDialog. Nothing is really deleted.', mtWarning,
    ['Delete', 'Archive', 'Cancel'], [mrYes, mrNo, mrCancel], 'Delete everything?') of
    mrYes: ReportDialog(isError, 'Dialog: Delete chosen (nothing was deleted)');
    mrNo: ReportDialog(isWarning, 'Dialog: Archive chosen');
  else
    ReportDialog(isInformational, 'Dialog: cancelled');
  end;
end;

// A dialog designed as a form (TWinUIDialog), shown in a ContentDialog
procedure TfrmShowcase.btnSignInClick(Sender: TObject);
var
  Name: string;
begin
  if TfrmSignIn.Execute(Name) then
    ReportDialog(isSuccess, 'Signed in as ' + Name)
  else
    ReportDialog(isInformational, 'Sign in cancelled');
end;

procedure TfrmShowcase.btnTipClick(Sender: TObject);
begin
  ttTip.Show;
end;

procedure TfrmShowcase.ttTipActionClick(Sender: TObject);
begin
  ttTip.Hide;
  ReportDialog(isSuccess, 'Teaching tip acknowledged');
end;

{ Settings }

procedure TfrmShowcase.rbThemeChange(Sender: TObject);
const
  Themes: array[0..2] of TWUITheme = (wtLight, wtDark, wtDefault);
begin
  if rbTheme.ItemIndex >= 0 then
    Theme := Themes[rbTheme.ItemIndex];
end;

procedure TfrmShowcase.rbBackdropChange(Sender: TObject);
const
  Backdrops: array[0..3] of TWUIBackdrop = (bdMica, bdMicaAlt, bdAcrylic, bdNone);
begin
  if rbBackdrop.ItemIndex >= 0 then
    Backdrop := Backdrops[rbBackdrop.ItemIndex];
end;

// Settings: native AppWindow presenters
procedure TfrmShowcase.tsOnTopClick(Sender: TObject);
begin
  AlwaysOnTop := tsOnTop.Checked;
end;

procedure TfrmShowcase.rbWindowModeChange(Sender: TObject);
const
  Modes: array[0..2] of TWUIWindowMode = (wmNormal, wmFullScreen, wmCompactOverlay);
begin
  if rbWindowMode.ItemIndex >= 0 then
    WindowMode := Modes[rbWindowMode.ItemIndex];
end;

// Esc brings the normal window back: the radio buttons follow
procedure TfrmShowcase.FormWindowModeChange(Sender: TObject);
begin
  rbWindowMode.ItemIndex := Ord(WindowMode);
end;

// Another launch of the application: its command line arrives here (single instance)
procedure TfrmShowcase.SecondInstance(const AArguments: string);
begin
  ShowPage(pgHome);
  ibHome.Title := 'Already running';
  if AArguments <> '' then
    ibHome.Message := 'Launched again with: ' + AArguments
  else
    ibHome.Message := 'Launched again: the first window came back instead of a second one.';
  ibHome.Visible := True;
end;

// Drag and drop page: native drop target (OnDropFiles / OnDropText of the panel)
procedure TfrmShowcase.pnlDropZoneDropFiles(Sender: TObject; Files: TStrings);
var
  Names: string;
begin
  Names := '';
  for var I := 0 to Min(Files.Count, 5) - 1 do
    Names := Names + IfThen(Names <> '', ', ', '') + ExtractFileName(Files[I]);
  if Files.Count > 5 then
    Names := Names + ', ...';
  lblDropped.Caption := Format('%d file(s) dropped: %s', [Files.Count, Names]);
end;

procedure TfrmShowcase.pnlDropZoneDropText(Sender: TObject; const Text: string);
begin
  lblDropped.Caption := 'Text dropped: "' + Text + '"';
end;

// Native clipboard (Windows.ApplicationModel.DataTransfer.Clipboard)
procedure TfrmShowcase.btnCopyClick(Sender: TObject);
begin
  WUIClipboardSetText(edtClip.Text);
end;

procedure TfrmShowcase.btnPasteClick(Sender: TObject);
begin
  var C := WUIClipboardContent;
  if C.HasFiles then
    edtClip.Text := Format('%d file(s): %s', [Length(C.Files), C.Files[0]])
  else
    edtClip.Text := C.Text;
end;

// WUIWatchClipboard: any copy, in any application
procedure TfrmShowcase.ClipboardChanged;
begin
  var C := WUIClipboardContent;
  if C.HasFiles then
    lblClip.Caption := Format('Clipboard now holds %d file(s), copied in Explorer.', [Length(C.Files)])
  else if C.HasText then
    lblClip.Caption := 'Clipboard now holds: "' + Copy(C.Text, 1, 120) + '"'
  else
    lblClip.Caption := 'Clipboard: nothing this page can read (an image, perhaps).';
end;

// Styles page: each swatch is a button colored by its Background; the style book's
// AccentColor recolors, live, everything that follows the accent
procedure TfrmShowcase.AccentSwatchClick(Sender: TObject);
begin
  if Sender = btnAccSystem then
    sbStyles.AccentColor := clDefault
  else
    sbStyles.AccentColor := (Sender as TWUIButton).Background;
end;

// Motion page: pnlTarget has Motion.Implicit = all four, so each new value below is
// animated by WinUI (500 ms); the code only sets the target value
procedure TfrmShowcase.btnFadeClick(Sender: TObject);
begin
  if pnlTarget.Opacity < 1 then
    pnlTarget.Opacity := 1
  else
    pnlTarget.Opacity := 0.25;
end;

procedure TfrmShowcase.btnSlideClick(Sender: TObject);
begin
  if pnlTarget.TranslateX = 0 then
    pnlTarget.Translate(250, 0)
  else
    pnlTarget.Translate(0, 0);
end;

procedure TfrmShowcase.btnGrowClick(Sender: TObject);
begin
  if pnlTarget.Zoom = 1 then
    pnlTarget.Zoom := 1.3
  else
    pnlTarget.Zoom := 1;
end;

procedure TfrmShowcase.btnSpinClick(Sender: TObject);
begin
  pnlTarget.Rotation := pnlTarget.Rotation + 90;
end;

procedure TfrmShowcase.btnResetMotionClick(Sender: TObject);
begin
  pnlTarget.Opacity := 1;
  pnlTarget.Translate(0, 0);
  pnlTarget.Zoom := 1;
  pnlTarget.Rotation := 0;
end;

// Native shadow: the depth follows the slider, animated (Motion.Implicit = [iaTranslation])
procedure TfrmShowcase.slElevationChange(Sender: TObject);
begin
  pnlLifted.Motion.Elevation := slElevation.Position;
  lblLifted.Caption := Format('Elevation %d', [slElevation.Position]);
end;

// Connected animation: the thumbnail seems to grow into the detail panel...
procedure TfrmShowcase.btnOpenDetailClick(Sender: TObject);
begin
  WUIConnectedAnimation(pnlThumb, pnlDetail);
end;

// ...and to shrink back into the thumbnail
procedure TfrmShowcase.btnCloseDetailClick(Sender: TObject);
begin
  WUIConnectedAnimation(pnlDetail, pnlThumb,
    procedure
    begin
      pnlDetail.Visible := False;
    end);
end;

end.
