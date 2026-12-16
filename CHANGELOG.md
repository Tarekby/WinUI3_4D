# Changelog

All notable changes to WinUI for Delphi. Version numbers follow [semantic versioning](https://semver.org):
from 1.0 on, a breaking change only comes with a new major version.

## 1.1.0

### Components

- **ProgressSteps, CodeBox, PasswordStrength, HoldButton** (`WinUI.Ext.ExtraControls`, `<wui:ProgressSteps>`, `<wui:CodeBox>`, `<wui:PasswordStrength>`, `<wui:HoldButton>`), built from native controls: steps of a process (`Steps`, `CurrentStep`, `HasError`, click back to a finished step), one-time code with one box per character (`CodeLength`, `GroupSize`, `Digits`, `OnComplete`), password with a strength meter (`Score` 0 to 4), button held down `HoldTime` ms to confirm (`OnConfirm`). Sample: `Samples\Extensible\SignupDemo`.

### DataGrid

- **Multi-level grouping**: `GroupField` takes several fields, `'Status;City:D'` (same syntax as `SortOrder`); each level folds on its own. `AddGroupLevel`, `RemoveGroupLevel`, `GroupLevelOf`.
- **Row details**: `RowDetails` adds an expand chevron to each row; the detail shows `DetailFields`, or the XAML returned by `OnGetDetail`. `DetailSingle` keeps one row expanded at a time; `ExpandAllDetails`, `CollapseAllDetails` (also in the column menu), `OnDetailToggled`.
- **Two-level headers**: `Column.Band`, or `Bands` (`'Title=Field;Field|…'`) for automatic columns, puts a common title above neighboring columns. Bands follow resizing, moving and frozen columns.
- **Check boxes**: `CheckBoxes` shows the native selection check boxes of the list; `ClearSelection`, `RowBookmark`.
- A `*` column no longer shrinks below 100 px: under the sum of the minimum widths, the grid scrolls horizontally instead of cutting the columns.
- New XAML attributes of `<wui:DataGrid>`: `CheckBoxes`, `RowDetails`, `DetailFields`, `DetailSingle`, `Bands`, and an 8th column part for the band.
- **Extension points** for components built on the grid (`protected virtual`): extra record filter (`HasExtraFilter`, `AcceptRecord`), column menu (`ShowFilterMenu`), extra header rows (`WriteHeaderExtras`, `HeaderExtrasAttached`), cells filled (`CellsFilled`), cell styles and data bars (`HasCellStyles`, `HasCellBars`, `GetCellStyle`), row details (`GetDetailXaml`), paste, selection and layout changes. LiveBindings for a component that contains a grid: `WUIGridColumnManager` and `WUIGridBindEditor` (`WinUI.Ext.DataGridBind`).

### Composition and design

- **Composition layer** (`WinUI.Composition`): the Visual of any element, animated by the compositor on its own thread. Expression animations (`WUIExpression`, property sets), key frames (`WUIKeyFrames`, `WUISpin`, `WUIPulse`), springs (`WUIAddSpringHover`), a pointer light (`WUIAddPointerLight`), depth and parallax (`WUIAddPointerFollow`, `WUIAddScrollParallax`), Direct2D effects described in Delphi (`WUIAddBackdropBlur`), drop shadows (`WUIAddShadowLift`) and inertia (`WUIAddInertiaPan`, `InteractionTracker`). Reduced animations follow the Windows setting. Sample: `Samples\Designer\CompositionDemo`.
- **Design roles** (`WinUI.Design`): named surfaces (`TWUIPanel.Surface`: Page, Section, Card, Inset, Hero, Tile, Badge; `WUISurface*` styles in XAML), text roles (`WUIText*`) and a motion level (`WUIMotion`: Calm, Lively, None) that a style defines. A style that defines no role changes nothing.

### Samples

- **Gallery**: fourteen skins, switched while the application runs (Settings, or `/skin=Name`); the data grid page shows two-level headers, grouping on two levels and row details; the settings item is labeled *Settings* whatever the Windows language.
- **StyleDemo**: more than twenty styles.
- **SignupDemo** (`Samples\Extensible`) and **CompositionDemo** (`Samples\Designer`): new.

### XAML and extensions

- **Preview plug-ins** (`WinUI.Xaml.Plugins`): a `*XamlPlugin.dll` next to `XamlPreview.exe` adds the tags of an extension package to the IDE preview.
- **Designer components in XAML** (`WinUI.Ext.XamlControl`): a component made for the designer can be hosted in its own XAML tag, its attributes read through RTTI.
- `XamlUnregisterKitTag`, `XamlUnregisterKitSnippet`, `XamlUnregisterKitObject`: an extension in its own package or DLL removes what it registered in its `finalization` section.
- `TWUIContentDialog`: `ContentXaml` and `OnPrepare` for a dialog with custom content; `WUIDialogBusy` tells whether a `ContentDialog` is already open.

### Accessibility

- **Windows text size** (Accessibility > Text size, up to 225%): one-line controls (buttons, text boxes, combo boxes, NumberBox, search, date and time pickers, hyperlinks, labels without `WordWrap`) grow with the text instead of cutting it; their design height becomes a minimum. The change applies while the window is open; `WUITextScaleFactor` gives the current size. Controls at fixed coordinates do not push the ones below: leave room, or stack them with `Align = alTop`, which follows the real height. A button keeps its width: plan it for a larger text.
- **HoldButton**: Narrator, Voice Access and the Enter key, which cannot hold the button, open a confirmation flyout instead (`Confirm` button, localized). Holding the mouse or the Space key confirms as before.

### Fixes

- **Memory**: a `TWinUIForm` with its content in the title bar no longer leaks the native title bar when it closes (WinUI issue microsoft-ui-xaml#12210, about 0.6 MB per window). WinUI itself still keeps a few handles per closed window.
- **Closing RAD Studio**: an extension package that registered a XAML tag could cause an access violation in `rtl370.bpl` when the IDE closed (the tag was released after its package was unloaded). Extension packages now unregister their tags when they unload.
- Designer: a component that contains WinUI controls (a grid inside a composite component) can be dropped into a `TWUIHost`.
- **Scope styles**: reloading a style (`LoadFromString` with the same name) no longer reapplies it to a scope that is out of the visual tree (a page left but not yet freed). WinUI could crash there (access violation in `ValidateCornerRadiusValue`) when the scope held an expanded `Expander`. The scope takes the reloaded style when it is loaded again (cached page).

## 1.0.0

### Windows App SDK 2

- WinUI for Delphi now targets the **Windows App SDK 2.x**. Any 2.x runtime works (2.0, 2.7…): only the major version counts.
- The bootstrapper (2.x) is embedded in the executable, as before. The 1.8 bootstrapper is kept in `Redist\1.8`: for machines still on 1.8, define `WUI_SDK18` in the project options and rebuild (`Source\Core\WinUI.SdkVersion.inc`).
- WebView2 SDK 1.0.3719.77.
- **System backdrop on a panel**: `TWUIPanel.Backdrop` (`pbMica`, `pbMicaAlt`, `pbAcrylic`) puts a `SystemBackdropElement` behind the controls of the panel. In XAML: `<SystemBackdropElement>`.
- **Split menu items**: `TWUIMenuEntry.Split` turns an item with sub-items into a `SplitMenuFlyoutItem` (main action on one side, sub-menu arrow on the other), in `TWUIMenuBar` and `TWUIContextMenu`. In XAML: `<SplitMenuFlyoutItem>`.
- New unit `WinUI.SdkTypes`: `ISystemBackdropElement`, `ISplitMenuFlyoutItem`, `ITitleBar2`, `ITitleBarStatics2`, which the Delphi RTL headers do not declare. Named elements of these types get a typed field in the code-behind; completion, palette and XamlLint know them.

### XAML

- **XAML embedded like a DFM**: a unit links its page with `{$R *.xaml.res}` in its implementation section. The resource is generated before each build into the DCU folder, by the IDE package or by `build.bat` (`Tools\xaml-res.ps1`), and rewritten only when the `.xaml` file changes. No more `.rc` or `.res` file next to the `.xaml` files. A dictionary without a unit (`Styles.xaml`) is linked from the project: `{$R 'Styles.xaml.res'}`. With MSBuild alone, run `Tools\xaml-res.ps1 <project folder> <DCU folder>` first.
- **XAML editor in the Design tab**, replacing Monaco: a native edit control with XML colors (light or dark like the IDE), line numbers, auto-indent, Code Insight completion and highlighted problems. Nothing to ship: no browser engine, no WebView2 in the IDE. Preview, Split and XAML views, side by side or stacked.
- A unit with a `.xaml` file opens on its **Design** tab the first time, like a form.
- **XamlLint**: before each build, the IDE checks the `.xaml` files with their code-behind and lists the problems in the Messages view (file, line, code). Errors (duplicate `x:Name`, missing or private handler, wrong parameters or `Sender` type, unknown event) stop the build; warnings cover unbound fields, handlers in templates, buttons without an accessible name, unknown resources and converters, bindings to properties missing from the view model declared with `d:DataContext="{d:DesignInstance Type=…}"`. Command line: `Tools\XamlLint`.
- `<wui:MultiComboBox>`: its items are now shown in the IDE preview too.

### Components

- **ComboBoxEx** (`TWUIComboBoxEx`, `<wui:ComboBoxEx>`): a native ComboBox whose items have an icon or a round picture, a second line, a group, with type-to-search (`SearchMode` `Contains` or `StartsWith`).
- `TWUISplitView`: `OnPaneClosed` is no longer lost when the pane is closed during its opening transition.
- `WinUI.Controls` is split into `WinUI.Controls.Base`, `.Text`, `.Buttons`, `.Edits`, `.Lists`, `.Ranges` and `.Containers`. `uses WinUI.Controls` still works unchanged (same classes, same DFM). When a form is saved, RAD Studio may add the `WinUI.Controls.*` units of its components to its `uses` clause: this is expected.
- `TWUIDelegate`: one generic WinRT delegate replaces dozens of internal handler classes.

### Tools and deployment

- `Tools\Deploy\deploy-app.ps1`: builds a ready-to-copy folder in Release (the executable alone, plus `-Include` files and a README), starts the application from a copy of the folder to check that its main window appears and that WinUI is loaded, then closes it. `-Zip`, `-NoCheck`.
- `Tools\msix\make-msix.ps1`: MSIX package of an application built with either approach.
- `WinUI.CrashReport`: add it to the `uses` clause of the project; an unhandled exception leaves a text report and a minidump in `%LOCALAPPDATA%\WinUIForDelphi\Crashes`. `WUIWriteCrashReport` writes one on demand.
- When the runtime cannot start in an elevated process, the message says so and suggests restarting without elevation.
- The IDE messages of the kit are also written to `%TEMP%\WinUIForDelphi\ide.log`, to attach to a bug report.

### Version and license

- New unit `WinUI.Version`: `WUIVersionString` (`'1.0.0'`) and `WUIVersion` (`$01000000`) to compare, for example `{$IF WUIVersion >= $01000000}`.
- The RAD Studio splash screen and **Help > About** show the version and the license (Mozilla Public License 2.0).
- Both packages carry Windows version information (product, version, copyright, license), generated from `WinUI.Version` by `build-packages.bat` (`Tools\version-rc.ps1`).

### Fixes from 0.9

- Object Inspector: a `Caption` of a navigation item, a tab or a flip view page accepted only one letter.
- Designer: dialog forms opened without their own properties ("property CloseButtonText does not exist").

## 0.9.0

First public preview.
