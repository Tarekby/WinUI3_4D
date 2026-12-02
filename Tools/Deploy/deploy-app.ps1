<#
.SYNOPSIS
  Prépare le dossier à livrer d'une application WinUI for Delphi et vérifie qu'il démarre.

.DESCRIPTION
  1. Compile le projet en Release (sans informations de débogage), pour la plateforme demandée.
  2. Remplit le dossier de livraison : l'exe (la DLL d'amorçage du Windows App SDK et
     WebView2 y sont embarquées en ressource), les fichiers de -Include, un README.txt
     (prérequis : Windows App Runtime 2.x de la même architecture).
  3. Vérifie le dossier : copie dans %TEMP%, lancement hors du dépôt, fenêtre principale
     attendue, runtime WinUI chargé depuis le paquet installé, puis fermeture.
  4. -Zip : archive le dossier.
  Le projet peut être hors du dépôt : seules ses unités et Source\* sont compilées.

.EXAMPLE
  .\Tools\Deploy\deploy-app.ps1 -Project Samples\Xaml\Showcase -Platform Win64 -Zip
  .\Tools\Deploy\deploy-app.ps1 -Project C:\Apps\Facturation\Facturation.dpr -Out C:\Livraison\Facturation
#>
[CmdletBinding()]
param(
  # dossier du projet, ou son .dpr
  [Parameter(Mandatory)] [string]$Project,
  [ValidateSet('Win32', 'Win64')] [string]$Platform = 'Win64',
  # dossier de livraison ; par défaut <projet>\Deploy\<plateforme>
  [string]$Out,
  # fichiers ou dossiers livrés à côté de l'exe (données, DLL…)
  [string[]]$Include = @(),
  [switch]$Zip,
  # pas de lancement de contrôle (poste sans runtime, intégration continue sans session)
  [switch]$NoCheck,
  # durée d'attente de la fenêtre principale au lancement de contrôle, en secondes
  [int]$StartTimeout = 20
)

$ErrorActionPreference = 'Stop'
$Kit = Split-Path -Parent (Split-Path -Parent $PSScriptRoot)
$Bds = if ($env:BDS) { $env:BDS } else { 'C:\Program Files (x86)\Embarcadero\Studio\37.0' }

function Fail([string]$Message) {
  Write-Host "ÉCHEC : $Message" -ForegroundColor Red
  exit 1
}

# --- projet
$Project = (Resolve-Path $Project).Path
if (Test-Path $Project -PathType Leaf) {
  $Dpr = $Project
  $ProjDir = Split-Path -Parent $Project
} else {
  $ProjDir = $Project
  $Dpr = Get-ChildItem $ProjDir -Filter *.dpr | Where-Object { $_.Extension -eq '.dpr' } | Select-Object -First 1 -ExpandProperty FullName
  if (-not $Dpr) { Fail "aucun .dpr dans $ProjDir" }
}
$Name = [IO.Path]::GetFileNameWithoutExtension($Dpr)
if (-not $Out) { $Out = Join-Path $ProjDir "Deploy\$Platform" }
$Out = [IO.Path]::GetFullPath($Out)
$Arch = if ($Platform -eq 'Win64') { 'x64' } else { 'x86' }

# --- 1. compilation Release
$BuildDir = Join-Path $env:TEMP "WinUIForDelphi\Deploy\$Name-$Platform"
Remove-Item $BuildDir -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path "$BuildDir\dcu" | Out-Null
$Src = (@('Source\Core', 'Source\Designer', 'Source\Xaml', 'Source\Extensible') | ForEach-Object { Join-Path $Kit $_ }) -join ';'
$Dcc = if ($Platform -eq 'Win64') { 'dcc64' } else { 'dcc32' }
$Log = Join-Path $BuildDir 'build.log'
Write-Host "Compilation de $Name ($Platform, Release)"
# XAML embarqué : Nom.xaml.res dans le dossier des .dcu, lié par {$R *.xaml.res}
& (Join-Path $Kit 'Tools\xaml-res.ps1') $ProjDir "$BuildDir\dcu"
$Cmd = "`"$Bds\bin\rsvars.bat`" && cd /d `"$ProjDir`" && (for %R in (*.rc) do brcc32 -fo`"%~nR.res`" `"%R`" > nul) && " +
  "$Dcc -B -Q -`$D- -`$L- -`$Y- -`$C- -DRELEASE -U`"$Src`" -R`"$Src;$BuildDir\dcu`" -I`"$Src`" -E`"$BuildDir`" -NU`"$BuildDir\dcu`" " +
  "-NSSystem;Winapi;System.Win;Vcl `"$(Split-Path -Leaf $Dpr)`""
cmd /c $Cmd > $Log 2>&1
$Exe = Join-Path $BuildDir "$Name.exe"
if (($LASTEXITCODE -ne 0) -or -not (Test-Path $Exe)) {
  Get-Content $Log | Select-String '(Erreur|Error|Fatale|Fatal)' | Select-Object -First 10 | ForEach-Object { Write-Host "  $_" }
  Fail "compilation (journal : $Log)"
}

# --- 2. dossier de livraison
Remove-Item $Out -Recurse -Force -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force -Path $Out | Out-Null
Copy-Item $Exe $Out
foreach ($I in $Include) {
  $P = if ([IO.Path]::IsPathRooted($I)) { $I } else { Join-Path $ProjDir $I }
  if (-not (Test-Path $P)) { Fail "fichier à inclure introuvable : $P" }
  Copy-Item $P $Out -Recurse -Force
}
$Readme = @"
$Name

Requirements
- Windows 10 version 1809 or later, Windows 11 recommended.
- Windows App Runtime 2.x ($Arch), installed once per PC:
  https://learn.microsoft.com/windows/apps/windows-app-sdk/downloads
  If it is missing, the application says so when it starts.
- Do not run the application as administrator.

Install
Copy this folder anywhere and start $Name.exe. Nothing else needs to be installed.
"@
Set-Content -Path (Join-Path $Out 'README.txt') -Value $Readme -Encoding UTF8
$Size = [math]::Round(((Get-ChildItem $Out -Recurse | Measure-Object Length -Sum).Sum) / 1MB, 1)
Write-Host "Dossier de livraison : $Out ($Size Mo)" -ForegroundColor Green

# --- 3. vérification hors du dépôt
if (-not $NoCheck) {
  $Runtime = Get-AppxPackage 'Microsoft.WindowsAppRuntime.2' -ErrorAction SilentlyContinue |
    Where-Object { $_.Architecture -eq $Arch } | Sort-Object { [version]$_.Version } | Select-Object -Last 1
  if (-not $Runtime) {
    Write-Warning "Windows App Runtime 2.x ($Arch) absent de ce poste : lancement de contrôle impossible (-NoCheck pour l'ignorer)."
    exit 1
  }
  $Check = Join-Path $env:TEMP "WinUIForDelphi\DeployCheck\$Name-$Platform"
  Remove-Item $Check -Recurse -Force -ErrorAction SilentlyContinue
  Copy-Item $Out $Check -Recurse
  Write-Host "Lancement de contrôle depuis $Check"
  $P = Start-Process (Join-Path $Check "$Name.exe") -WorkingDirectory $Check -PassThru
  $Deadline = (Get-Date).AddSeconds($StartTimeout)
  while (-not $P.HasExited -and ((Get-Date) -lt $Deadline)) {
    Start-Sleep -Milliseconds 500
    $P.Refresh()
    if ($P.MainWindowHandle -ne 0 -and $P.MainWindowTitle) { break }
  }
  if ($P.HasExited) {
    Fail "l'application s'est arrêtée au démarrage (code $($P.ExitCode)). Rapport éventuel : %LOCALAPPDATA%\WinUIForDelphi\Crashes"
  }
  $P.Refresh()
  $Title = $P.MainWindowTitle
  # runtime réellement chargé (un processus 32 bits se lit avec le PowerShell 32 bits)
  $Ps = if ($Platform -eq 'Win32') { "$env:windir\SysWOW64\WindowsPowerShell\v1.0\powershell.exe" } else { 'powershell.exe' }
  $Xaml = & $Ps -NoProfile -Command "(Get-Process -Id $($P.Id) -ErrorAction SilentlyContinue).Modules | Where-Object { `$_.ModuleName -eq 'Microsoft.UI.Xaml.dll' } | ForEach-Object FileName"
  Stop-Process $P.Id -Force -ErrorAction SilentlyContinue
  if (-not $Title) { Fail "aucune fenêtre principale après $StartTimeout s" }
  if (-not $Xaml) { Fail "fenêtre « $Title » ouverte, mais WinUI n'est pas chargé" }
  Write-Host "Contrôle OK : fenêtre « $Title », runtime $(Split-Path -Leaf (Split-Path -Parent $Xaml))" -ForegroundColor Green
}

# --- 4. archive
if ($Zip) {
  $ZipFile = "$Out.zip"
  Remove-Item $ZipFile -ErrorAction SilentlyContinue
  Compress-Archive -Path (Join-Path $Out '*') -DestinationPath $ZipFile
  Write-Host "Archive : $ZipFile" -ForegroundColor Green
}
exit 0
