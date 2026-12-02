<#
.SYNOPSIS
  Écrit la ressource VERSIONINFO des paquets d'après Source\Core\WinUI.Version.pas.

.DESCRIPTION
  Lit les constantes WUIVersion* / WUIProductName / WUICopyright / WUILicense* (source
  unique de la version) et écrit un .rc ; build-packages.bat le compile avec brcc32.
  Le fichier n'est réécrit que s'il change.

.EXAMPLE
  .\Tools\version-rc.ps1 IDE\WinUIForDelphiVersion.rc
#>
param([Parameter(Mandatory)] [string]$Out)

$ErrorActionPreference = 'Stop'
$Src = Join-Path (Split-Path -Parent $PSScriptRoot) 'Source\Core\WinUI.Version.pas'
$Text = [IO.File]::ReadAllText($Src)

function Get-Const([string]$Name) {
  $m = [regex]::Match($Text, "(?m)^\s*$Name\s*=\s*('(?<s>[^']*)'|(?<n>\d+))\s*;")
  if (-not $m.Success) { throw "constante $Name introuvable dans $Src" }
  if ($m.Groups['s'].Success) { $m.Groups['s'].Value } else { [int]$m.Groups['n'].Value }
}

$Major = Get-Const 'WUIVersionMajor'
$Minor = Get-Const 'WUIVersionMinor'
$Patch = Get-Const 'WUIVersionPatch'
$Build = Get-Const 'WUIVersionBuild'
$Label = Get-Const 'WUIVersionLabel'
$Product = Get-Const 'WUIProductName'
$Copyright = Get-Const 'WUICopyright'
$License = Get-Const 'WUILicenseName'
$Url = Get-Const 'WUILicenseUrl'
$Version = "$Major.$Minor.$Patch" + $(if ($Label) { "-$Label" } else { '' })
$Flags = if ($Label) { '0x2' } else { '0x0' }   # VS_FF_PRERELEASE

$Rc = @"
/* Généré par Tools\version-rc.ps1 depuis Source\Core\WinUI.Version.pas : ne pas modifier.
   Valeurs de winver.h, absent pour brcc32 : 0x3F VS_FFI_FILEFLAGSMASK, 0x4 VOS__WINDOWS32, 0x2 VFT_DLL */
1 VERSIONINFO
FILEVERSION $Major,$Minor,$Patch,$Build
PRODUCTVERSION $Major,$Minor,$Patch,$Build
FILEFLAGSMASK 0x3F
FILEFLAGS $Flags
FILEOS 0x4
FILETYPE 0x2
BEGIN
  BLOCK "StringFileInfo"
  BEGIN
    BLOCK "040904B0"
    BEGIN
      VALUE "CompanyName", "$Product contributors\0"
      VALUE "FileDescription", "$Product - WinUI 3 for Delphi\0"
      VALUE "FileVersion", "$Version\0"
      VALUE "ProductName", "$Product\0"
      VALUE "ProductVersion", "$Version\0"
      VALUE "LegalCopyright", "$Copyright. $License\0"
      VALUE "Comments", "$License ($Url)\0"
    END
  END
  BLOCK "VarFileInfo"
  BEGIN
    VALUE "Translation", 0x0409, 1200
  END
END
"@ -replace "`r?`n", "`r`n"

# ANSI pour brcc32 : le texte généré ne contient que de l'ASCII hors commentaire
$Bytes = [Text.Encoding]::GetEncoding(1252).GetBytes($Rc)
if ((Test-Path $Out) -and ([Convert]::ToBase64String([IO.File]::ReadAllBytes($Out)) -eq [Convert]::ToBase64String($Bytes))) {
  exit 0
}
[IO.File]::WriteAllBytes($Out, $Bytes)
Write-Host "$Out : $Version"
