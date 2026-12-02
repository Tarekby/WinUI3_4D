# Third-party notices

WinUI for Delphi is licensed under the [Mozilla Public License 2.0](LICENSE).
It ships with, or embeds, the following third-party components, which remain under their own licenses.

| Component | Where | License |
|---|---|---|
| **Microsoft Edge WebView2 SDK** — `WebView2Loader.dll`, `Microsoft.Web.WebView2.Core.dll` | `Redist\x86`, `Redist\x64`, and embedded as resources in `Source\Designer\WinUI.WebView2.*.res` | Microsoft WebView2 SDK license — <https://www.nuget.org/packages/Microsoft.Web.WebView2> |
| **Windows App SDK Bootstrapper** — `Microsoft.WindowsAppRuntime.Bootstrap.dll` (2.x, and 1.8 for `WUI_SDK18`) | `Redist\x86`, `Redist\x64`, `Redist\1.8`, and embedded as a resource in `Source\Core\WinUI.Bootstrap*.res` | Microsoft Software License Terms for the Windows App SDK (redistributable component) — <https://www.nuget.org/packages/Microsoft.WindowsAppSDK> |

Not included, installed separately on the machine that runs the applications:

- **Windows App SDK 2.x runtime** (Microsoft), which provides WinUI 3 (1.8 for applications built with `WUI_SDK18`).
- **Microsoft Edge WebView2 Runtime**, for the `WebView` control only, already present on Windows 11.

Microsoft, Windows, WinUI, Edge and Fluent are trademarks of the Microsoft group of companies.
Delphi and RAD Studio are trademarks of Embarcadero Technologies.
WinUI for Delphi is an independent project and is not affiliated with or endorsed by Microsoft or Embarcadero.
