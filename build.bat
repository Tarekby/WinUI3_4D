@echo off
rem WinUI for Delphi : compile un projet (dossier contenant un .dpr)
rem   build.bat <Dossier> [Win32|Win64]
rem   ex. build.bat Samples\Designer\Gallery Win64   build.bat Samples\Xaml\Showcase   build.bat Preview
rem Sortie : <Dossier>\<Plateforme>. Avant : les .rc du dossier sont compilés, et le XAML
rem embarqué est généré (Nom.xaml -> <Plateforme>\dcu\Nom.xaml.res, Tools\xaml-res.ps1).
setlocal
if not defined BDS set "BDS=C:\Program Files (x86)\Embarcadero\Studio\37.0"
call "%BDS%\bin\rsvars.bat"
set NAME=%~1
if "%NAME%"=="" (echo Usage : build.bat ^<Dossier^> [Win32^|Win64] & exit /b 1)
set PLAT=%2
if "%PLAT%"=="" set PLAT=Win32
set DCC=dcc32
if /I "%PLAT%"=="Win64" set DCC=dcc64
set ROOT=%~dp0
set SRC=%ROOT%Source\Core;%ROOT%Source\Designer;%ROOT%Source\Xaml;%ROOT%Source\Extensible
set OUT=%ROOT%%NAME%\%PLAT%
if not exist "%OUT%\dcu" mkdir "%OUT%\dcu"
pushd "%ROOT%%NAME%"
for %%R in (*.rc) do brcc32 -fo"%%~nR.res" "%%R" > nul
rem chaque Nom.xaml : <Plateforme>\dcu\Nom.xaml.res, lié par {$R *.xaml.res} dans l'unité
powershell -NoProfile -ExecutionPolicy Bypass -File "%ROOT%Tools\xaml-res.ps1" "%CD%" "%OUT%\dcu"
if errorlevel 1 (popd & exit /b 1)
rem *.dpr correspond aussi à *.dproj (extensions de 3 lettres) : filtre exact
for %%F in (*.dpr) do if /I "%%~xF"==".dpr" %DCC% -B -Q -U"%SRC%" -R"%SRC%;%OUT%\dcu" -I"%SRC%" -E"%OUT%" -NU"%OUT%\dcu" -NSSystem;Winapi;System.Win;Vcl %%F
set ERR=%ERRORLEVEL%
popd
exit /b %ERR%
