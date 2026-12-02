@echo off
rem WinUI for Delphi : paquets pour RAD Studio
rem   build-packages.bat         -> IDE 32 bits (BPL dans Bpl)
rem   build-packages.bat Win64   -> IDE 64 bits (BPL dans Bpl\Win64)
rem WinUIForDelphiR (runtime : composants) et WinUIForDelphiD (conception : composants,
rem assistants, aperçu XAML), plus XamlPreview.exe à côté.
setlocal
if not defined BDS set "BDS=C:\Program Files (x86)\Embarcadero\Studio\37.0"
call "%BDS%\bin\rsvars.bat"
set PLAT=%1
if "%PLAT%"=="" set PLAT=Win32
set DCC=dcc32
if /I "%PLAT%"=="Win64" set DCC=dcc64
set ROOT=%~dp0
set SRC=%ROOT%Source\Core;%ROOT%Source\Designer;%ROOT%Source\Xaml;%ROOT%Source\Extensible
set OUT=%ROOT%Packages\%PLAT%
set BPL=%BDSCOMMONDIR%\Bpl
if /I "%PLAT%"=="Win64" set BPL=%BDSCOMMONDIR%\Bpl\Win64
if not exist "%OUT%\dcu" mkdir "%OUT%\dcu"

rem Dossiers des sources, ajoutés par les assistants au chemin de recherche
> "%ROOT%IDE\WinUI.Paths.inc" echo const WUISourceDirs: array[0..3] of string = ('%ROOT%Source\Core', '%ROOT%Source\Designer', '%ROOT%Source\Xaml', '%ROOT%Source\Extensible');

rem Aperçu XAML (toujours x86 : il tourne à côté de l'IDE)
call "%ROOT%build.bat" Preview Win32 > nul || (echo Echec de XamlPreview & exit /b 1)

rem plateformes des composants pour la palette (ressource PLATFORMTARGETS)
brcc32 -fo"%ROOT%IDE\WinUIForDelphiPlatforms.res" "%ROOT%IDE\WinUIForDelphiPlatforms.rc" > nul

rem informations de version des BPL, d'après Source\Core\WinUI.Version.pas
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%Tools\version-rc.ps1" "%ROOT%IDE\WinUIForDelphiVersion.rc" || (echo Echec de version-rc & exit /b 1)
brcc32 -fo"%ROOT%IDE\WinUIForDelphiVersion.res" "%ROOT%IDE\WinUIForDelphiVersion.rc" > nul || (echo Echec de brcc32 & exit /b 1)

pushd "%ROOT%Packages"
%DCC% -B -Q -U"%SRC%;%OUT%" -R"%SRC%;%ROOT%IDE" -I"%SRC%;%ROOT%IDE" -LE"%BPL%" -LN"%OUT%" -NU"%OUT%\dcu" -NSSystem;Winapi;System.Win;Vcl WinUIForDelphiR.dpk
if errorlevel 1 goto fail
%DCC% -B -Q -U"%SRC%;%OUT%" -R"%SRC%;%ROOT%IDE" -I"%SRC%;%ROOT%IDE" -LE"%BPL%" -LN"%OUT%" -NU"%OUT%\dcu" -NSSystem;Winapi;System.Win;Vcl WinUIForDelphiD.dpk
if errorlevel 1 goto fail
popd

copy /Y "%ROOT%Preview\Win32\XamlPreview.exe" "%BPL%\" > nul
echo.
echo WinUIForDelphiR.bpl, WinUIForDelphiD.bpl et XamlPreview.exe dans %BPL%
exit /b 0
:fail
popd
exit /b 1
