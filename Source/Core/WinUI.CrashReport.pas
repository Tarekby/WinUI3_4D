{ This Source Code Form is subject to the terms of the Mozilla Public License, v. 2.0.
  If a copy of the MPL was not distributed with this file, You can obtain one at
  https://mozilla.org/MPL/2.0/.  Copyright (c) 2026 WinUI for Delphi contributors. }

unit WinUI.CrashReport;

{ Rapport de plantage natif. Ajouter l'unité à la clause uses du projet (.dpr) suffit.
  Une exception que rien n'a traitée (violation d'accès dans du code natif, thread créé
  sans gestionnaire…) écrit, avant que Windows ne ferme le processus :
    <dossier>\<exe>-<date>-<pid>.txt  rapport lisible (exception, module fautif,
                                      versions, runtime WinUI chargé, modules)
    <dossier>\<exe>-<date>-<pid>.dmp  minidump (WinDbg, Visual Studio)
  <dossier> : %LOCALAPPDATA%\WinUIForDelphi\Crashes, ou WUICrashReportDir.
  Le rapport d'erreurs de Windows (WER) suit ensuite comme d'habitude.
  Limites : un arrêt immédiat (RaiseFailFastException, dont les erreurs non gérées de
  WinUI 0xC000027B) contourne ce filtre ; un débordement de pile peut ne rien laisser.
  Inactif dans l'IDE, dans une DLL et sous le débogueur (qui reçoit l'exception avant). }

interface

uses
  Winapi.Windows;

var
  /// Dossier des rapports ('' : %LOCALAPPDATA%\WinUIForDelphi\Crashes)
  WUICrashReportDir: string;

/// Installe le filtre d'exceptions non traitées (fait à l'initialisation de l'unité)
procedure WUIEnableCrashReports;
/// Écrit un rapport (et son minidump) pour l'exception décrite ; renvoie le chemin du
/// rapport texte ('' en cas d'échec). AExceptionPointers = nil : rapport sans exception
function WUIWriteCrashReport(AExceptionPointers: PExceptionPointers): string;
/// Dernier rapport écrit par ce processus ('' : aucun)
function WUILastCrashReport: string;

implementation

uses
  System.SysUtils, System.StrUtils, System.Classes, System.IOUtils, Winapi.TlHelp32, WinUI.Interop;

const
  {$I WinUI.SdkVersion.inc}
  cDelphiExceptionCode = $0EEDFADE;
  MiniDumpWithUnloadedModules = $00000020;
  MiniDumpWithIndirectlyReferencedMemory = $00000040;
  MiniDumpWithProcessThreadData = $00000100;
  MiniDumpWithThreadInfo = $00001000;
  EXCEPTION_CONTINUE_SEARCH = 0;
  GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT = $00000002;
  GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS = $00000004;

type
  // MINIDUMP_EXCEPTION_INFORMATION (dbghelp.h, structures alignées sur 4 octets)
  {$ALIGN 4}
  TMinidumpExceptionInformation = record
    ThreadId: DWORD;
    ExceptionPointers: PExceptionPointers;
    ClientPointers: BOOL;
  end;
  {$ALIGN ON}
  PMinidumpExceptionInformation = ^TMinidumpExceptionInformation;

  TExceptionFilter = function(ExceptionInfo: PExceptionPointers): LongInt; stdcall;

  TMiniDumpWriteDump = function(hProcess: THandle; ProcessId: DWORD; hFile: THandle;
    DumpType: DWORD; ExceptionParam: PMinidumpExceptionInformation;
    UserStreamParam, CallbackParam: Pointer): BOOL; stdcall;

function GetModuleHandleEx(dwFlags: DWORD; lpModuleName: PChar; var phModule: HMODULE): BOOL;
  stdcall; external kernel32 name 'GetModuleHandleExW';

var
  GInstalled: Boolean;
  GPrevious: Pointer;   // filtre installé avant le nôtre (TExceptionFilter)
  GMiniDumpWriteDump: TMiniDumpWriteDump;
  GLastReport: string;
  GWriting: Integer;   // un seul rapport à la fois (exception pendant le rapport)

function ReportDir: string;
begin
  Result := WUICrashReportDir;
  if Result = '' then
    Result := TPath.Combine(TPath.GetCachePath, 'WinUIForDelphi\Crashes');
end;

function ModuleOf(AAddress: Pointer; out ABase: Pointer): string;
var
  Module: HMODULE;
  Buf: array[0..MAX_PATH] of Char;
begin
  Result := '';
  ABase := nil;
  if GetModuleHandleEx(GET_MODULE_HANDLE_EX_FLAG_FROM_ADDRESS or
    GET_MODULE_HANDLE_EX_FLAG_UNCHANGED_REFCOUNT, PChar(AAddress), Module) then
  begin
    ABase := Pointer(Module);
    SetString(Result, Buf, GetModuleFileName(Module, Buf, Length(Buf)));
  end;
end;

function FileVersionOf(const AFile: string): string;
var
  Dummy: DWORD;
  Size: DWORD;
  Info: TBytes;
  Fixed: PVSFixedFileInfo;
  Len: UINT;
begin
  Result := '';
  Size := GetFileVersionInfoSize(PChar(AFile), Dummy);
  if Size = 0 then
    Exit;
  SetLength(Info, Size);
  if GetFileVersionInfo(PChar(AFile), 0, Size, Info) and
    VerQueryValue(Info, '\', Pointer(Fixed), Len) and (Len >= SizeOf(TVSFixedFileInfo)) then
    Result := Format('%d.%d.%d.%d', [HiWord(Fixed.dwFileVersionMS), LoWord(Fixed.dwFileVersionMS),
      HiWord(Fixed.dwFileVersionLS), LoWord(Fixed.dwFileVersionLS)]);
end;

// « (version a.b.c.d) », ou rien si le fichier n'a pas d'informations de version
function VersionText(const AFile: string): string;
begin
  Result := FileVersionOf(AFile);
  if Result <> '' then
    Result := ' (version ' + Result + ')';
end;

function ExceptionName(ACode: DWORD): string;
begin
  case ACode of
    EXCEPTION_ACCESS_VIOLATION: Result := 'access violation';
    EXCEPTION_STACK_OVERFLOW: Result := 'stack overflow';
    EXCEPTION_ILLEGAL_INSTRUCTION: Result := 'illegal instruction';
    EXCEPTION_INT_DIVIDE_BY_ZERO: Result := 'integer divide by zero';
    EXCEPTION_PRIV_INSTRUCTION: Result := 'privileged instruction';
    EXCEPTION_IN_PAGE_ERROR: Result := 'in-page error';
    EXCEPTION_DATATYPE_MISALIGNMENT: Result := 'datatype misalignment';
    $C0000374: Result := 'heap corruption';
    $C0000409: Result := 'stack buffer overrun';
    $C000027B: Result := 'unhandled WinRT/XAML error (stowed exception)';
    $E06D7363: Result := 'C++ exception';
    cDelphiExceptionCode: Result := 'Delphi exception';
  else
    Result := 'exception';
  end;
end;

// Classe et message d'une exception Delphi (ExceptionInformation[1] : l'objet)
function DelphiExceptionText(ARec: PExceptionRecord): string;
begin
  Result := '';
  if (ARec.ExceptionCode <> cDelphiExceptionCode) or (ARec.NumberParameters < 2) then
    Exit;
  try
    var Obj := TObject(Pointer(ARec.ExceptionInformation[1]));
    if Obj is Exception then
      Result := Obj.ClassName + ': ' + Exception(Obj).Message
    else if Obj <> nil then
      Result := Obj.ClassName;
  except
    Result := '(exception object unreadable)';
  end;
end;

procedure AddModules(AList: TStrings);
var
  Snap: THandle;
  Entry: TModuleEntry32;
begin
  Snap := CreateToolhelp32Snapshot(TH32CS_SNAPMODULE, GetCurrentProcessId);
  if Snap = INVALID_HANDLE_VALUE then
    Exit;
  try
    Entry.dwSize := SizeOf(Entry);
    if Module32First(Snap, Entry) then
      repeat
        AList.Add(Format('  %p  %s', [Entry.modBaseAddr, string(Entry.szExePath)]));
      until not Module32Next(Snap, Entry);
  finally
    CloseHandle(Snap);
  end;
end;

function WriteDump(const AFile: string; AExceptionPointers: PExceptionPointers): Boolean;
var
  H: THandle;
  Info: TMinidumpExceptionInformation;
  PInfo: PMinidumpExceptionInformation;
begin
  Result := False;
  if not Assigned(GMiniDumpWriteDump) then
    Exit;
  H := CreateFile(PChar(AFile), GENERIC_WRITE, 0, nil, CREATE_ALWAYS, FILE_ATTRIBUTE_NORMAL, 0);
  if H = INVALID_HANDLE_VALUE then
    Exit;
  try
    PInfo := nil;
    if AExceptionPointers <> nil then
    begin
      Info.ThreadId := GetCurrentThreadId;
      Info.ExceptionPointers := AExceptionPointers;
      Info.ClientPointers := False;
      PInfo := @Info;
    end;
    Result := GMiniDumpWriteDump(GetCurrentProcess, GetCurrentProcessId, H,
      MiniDumpWithIndirectlyReferencedMemory or MiniDumpWithUnloadedModules or
      MiniDumpWithProcessThreadData or MiniDumpWithThreadInfo, PInfo, nil, nil);
  finally
    CloseHandle(H);
  end;
end;

function WUIWriteCrashReport(AExceptionPointers: PExceptionPointers): string;
var
  Lines: TStringList;
  Base: Pointer;
begin
  Result := '';
  if InterlockedIncrement(GWriting) > 1 then
  begin
    InterlockedDecrement(GWriting);
    Exit;
  end;
  try
    try
      var Dir := ReportDir;
      ForceDirectories(Dir);
      var Exe := ParamStr(0);
      // horodatage à la milliseconde et numéro de processus : deux rapports de la même
      // seconde (ou de deux instances) ne s'écrasent pas
      var Stem := TPath.Combine(Dir, Format('%s-%s-%d', [ChangeFileExt(ExtractFileName(Exe), ''),
        FormatDateTime('yyyymmdd-hhnnss-zzz', Now), GetCurrentProcessId]));
      Lines := TStringList.Create;
      try
        Lines.Add('WinUI for Delphi crash report');
        Lines.Add('Date: ' + FormatDateTime('yyyy-mm-dd hh:nn:ss', Now));
        Lines.Add('Program: ' + Exe + VersionText(Exe));
        Lines.Add(Format('Architecture: %s, process %d, thread %d%s', [
          {$IFDEF CPUX64}'x64'{$ELSE}'x86'{$ENDIF}, GetCurrentProcessId, GetCurrentThreadId,
          IfThen(GetCurrentThreadId = MainThreadID, ' (main thread)', '')]));
        Lines.Add('Windows: ' + TOSVersion.ToString);
        Lines.Add('Elevated: ' + BoolToStr(WUIIsElevated, True));
        var Xaml := GetModuleHandle('Microsoft.UI.Xaml.dll');
        var XamlPath := '';
        if Xaml <> 0 then
          XamlPath := GetModuleName(Xaml);
        Lines.Add('Windows App SDK: target ' + WINDOWSAPPSDK_RELEASE_NAME + ', runtime ' +
          IfThen(XamlPath <> '', XamlPath, 'not loaded'));
        if AExceptionPointers <> nil then
        begin
          var Rec := AExceptionPointers.ExceptionRecord;
          var Module := ModuleOf(Rec.ExceptionAddress, Base);
          Lines.Add('');
          Lines.Add(Format('Exception: 0x%.8x (%s) at %p', [Rec.ExceptionCode,
            ExceptionName(Rec.ExceptionCode), Rec.ExceptionAddress]));
          if Module <> '' then
            Lines.Add(Format('Module: %s + 0x%x%s', [Module,
              NativeUInt(Rec.ExceptionAddress) - NativeUInt(Base), VersionText(Module)]));
          if (Rec.ExceptionCode = EXCEPTION_ACCESS_VIOLATION) and (Rec.NumberParameters >= 2) then
            Lines.Add(Format('Access: %s of address %p', [
              IfThen(Rec.ExceptionInformation[0] = 0, 'read', IfThen(Rec.ExceptionInformation[0] = 8,
              'execution', 'write')), Pointer(Rec.ExceptionInformation[1])]));
          var Delphi := DelphiExceptionText(Rec);
          if Delphi <> '' then
          begin
            Lines.Add('Delphi exception: ' + Delphi);
            // adresse du raise (ExceptionInformation[0]) : plus parlante que celle de
            // RaiseException dans KERNELBASE
            var At := Pointer(Rec.ExceptionInformation[0]);
            var RaisedIn := ModuleOf(At, Base);
            if RaisedIn <> '' then
              Lines.Add(Format('Raised at: %p, %s + 0x%x', [At, RaisedIn, NativeUInt(At) - NativeUInt(Base)]));
          end;
        end;
        if WriteDump(Stem + '.dmp', AExceptionPointers) then
          Lines.Add('Minidump: ' + Stem + '.dmp')
        else
          Lines.Add(Format('Minidump: not written (error %d)', [GetLastError]));
        Lines.Add('');
        Lines.Add('Modules:');
        AddModules(Lines);
        Lines.SaveToFile(Stem + '.txt', TEncoding.UTF8);
        Result := Stem + '.txt';
        GLastReport := Result;
      finally
        Lines.Free;
      end;
    except
      Result := '';
    end;
  finally
    InterlockedDecrement(GWriting);
  end;
end;

function CrashFilter(ExceptionInfo: PExceptionPointers): LongInt; stdcall;
begin
  WUIWriteCrashReport(ExceptionInfo);
  // le filtre précédent (ou WER) décide de la suite
  if GPrevious <> nil then
    Result := TExceptionFilter(GPrevious)(ExceptionInfo)
  else
    Result := EXCEPTION_CONTINUE_SEARCH;
end;

procedure WUIEnableCrashReports;
begin
  if GInstalled then
    Exit;
  // chargée maintenant : pas de LoadLibrary dans un processus déjà en train de tomber
  var Lib := LoadLibrary('dbghelp.dll');
  if Lib <> 0 then
    @GMiniDumpWriteDump := GetProcAddress(Lib, 'MiniDumpWriteDump');
  GPrevious := SetUnhandledExceptionFilter(@CrashFilter);
  GInstalled := True;
end;

function WUILastCrashReport: string;
begin
  Result := GLastReport;
end;

initialization
  if not IsLibrary and not WUIDesignHost then
    WUIEnableCrashReports;

finalization
  if GInstalled then
    SetUnhandledExceptionFilter(GPrevious);

end.
