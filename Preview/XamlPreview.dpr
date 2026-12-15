{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

program XamlPreview;

// Aperçu XAML en direct : XamlPreview.exe [fichier.xaml]
// Rendu par WinUI 3 (Windows App SDK 2), rechargé à chaque enregistrement.

{$APPTYPE GUI}

uses
  Winapi.Windows,
  System.SysUtils,
  WinUI.Interop,
  WinUI.Xaml.Lang in '..\Source\Core\WinUI.Xaml.Lang.pas',
  WinUI.CrashReport in '..\Source\Core\WinUI.CrashReport.pas',
  WinUI.Xaml.Types in '..\Source\Xaml\WinUI.Xaml.Types.pas',
  WinUI.Xaml.Ipc in '..\Source\Xaml\WinUI.Xaml.Ipc.pas',
  WinUI.Xaml.Loader in '..\Source\Xaml\WinUI.Xaml.Loader.pas',
  WinUI.Xaml.Native in '..\Source\Xaml\WinUI.Xaml.Native.pas',
  WinUI.Xaml.Binding in '..\Source\Xaml\WinUI.Xaml.Binding.pas',
  WinUI.Xaml.DesignData in '..\Source\Xaml\WinUI.Xaml.DesignData.pas',
  WinUI.Xaml.CodeGen in '..\Source\Xaml\WinUI.Xaml.CodeGen.pas',
  WinUI.Xaml.Lint in '..\Source\Xaml\WinUI.Xaml.Lint.pas',
  WinUI.Xaml.Runtime in '..\Source\Xaml\WinUI.Xaml.Runtime.pas',
  WinUI.Xaml.Plugins in '..\Source\Xaml\WinUI.Xaml.Plugins.pas',
  // extensions (Source\Extensible) : balises du kit développées dans l'aperçu
  WinUI.Ext.ComboTags in '..\Source\Extensible\WinUI.Ext.ComboTags.pas',
  WinUI.Ext.PickerTags in '..\Source\Extensible\WinUI.Ext.PickerTags.pas',
  WinUI.Ext.DataGridTags in '..\Source\Extensible\WinUI.Ext.DataGridTags.pas',
  WinUI.Ext.ComboExXaml in '..\Source\Extensible\WinUI.Ext.ComboExXaml.pas',
  WinUI.Ext.ComboExTags in '..\Source\Extensible\WinUI.Ext.ComboExTags.pas',
  WinUI.Ext.ExtraTags in '..\Source\Extensible\WinUI.Ext.ExtraTags.pas',
  PreviewInspector in 'PreviewInspector.pas',
  PreviewPalette in 'PreviewPalette.pas',
  PreviewUi in 'PreviewUi.pas',
  PreviewDictionaries in 'PreviewDictionaries.pas',
  PreviewDesign in 'PreviewDesign.pas',
  PreviewIpc in 'PreviewIpc.pas',
  PreviewWindow in 'PreviewWindow.pas';

// Arguments : [fichier.xaml] [--host <HWND>] (mode incrusté dans RAD Studio)
//             [--lang EN|FR|DE|JA] (langue de l'IDE ; sinon celle de RAD Studio ou de Windows)
//             [--test] (accepte les commandes WM_COPYDATA des tests automatisés)
//             [--plugin <fichier.dll>]… (greffon de balises, en plus des « *XamlPlugin.dll »
//             placés à côté de l'aperçu : WinUI.Xaml.Plugins)
var
  XamlArg: string;
  HostArg: HWND;
  PluginArgs: TArray<string>;
  PluginErrors: TArray<string>;

procedure ParseArgs;
begin
  XamlArg := '';
  HostArg := 0;
  XamlLanguage := XamlIdeLanguage;
  var I := 1;
  while I <= ParamCount do
  begin
    if SameText(ParamStr(I), '--host') and (I < ParamCount) then
    begin
      HostArg := HWND(StrToInt64Def(ParamStr(I + 1), 0));
      Inc(I);
    end
    else if SameText(ParamStr(I), '--plugin') and (I < ParamCount) then
    begin
      PluginArgs := PluginArgs + [ParamStr(I + 1)];
      Inc(I);
    end
    else if SameText(ParamStr(I), '--test') then
      GTestMode := True
    else if SameText(ParamStr(I), '--lang') and (I < ParamCount) then
    begin
      var Lang: TXamlLanguage;
      if XamlLanguageFromCode(ParamStr(I + 1), Lang) then
        XamlLanguage := Lang;
      Inc(I);
    end
    else
      XamlArg := ParamStr(I);
    Inc(I);
  end;
end;

// Greffons : balises déclarées hors du kit, avant le premier chargement de XAML
procedure LoadPlugins;
var
  Err: string;
begin
  PluginErrors := XamlLoadPluginsIn(ExtractFileDir(ParamStr(0)));
  for var F in PluginArgs do
    if not XamlLoadPlugin(F, Err) then
      PluginErrors := PluginErrors + [Err];
  for var E in PluginErrors do
    OutputDebugString(PChar('XamlPreview: ' + E));
end;

begin
  ParseArgs;
  LoadPlugins;
  WUIBootstrapInitialize;
  try
    WUIRunXamlApplication(
      procedure
      begin
        WUIMergeXamlControlsResources;
        try
          Preview := TPreviewWindow.Create(XamlArg, HostArg);
          if PluginErrors <> nil then
            Preview.ShowError(XT(sPreviewTitle), string.Join(sLineBreak, PluginErrors));
        except
          on E: Exception do
          begin
            MessageBox(0, PChar(E.Message + sLineBreak + WUIRestrictedErrorText),
              PChar(XT(sPreviewTitle)), MB_OK or MB_ICONERROR);
            PostQuitMessage(1);
          end;
        end;
      end);
  finally
    WUIBootstrapShutdown;
  end;
end.
