# Changelog

All notable changes to WinUI for Delphi. Version numbers follow [semantic versioning](https://semver.org):
from 1.0 on, a breaking change only comes with a new major version.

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
