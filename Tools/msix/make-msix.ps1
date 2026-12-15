<#
.SYNOPSIS
  Package MSIX d'une application WinUI for Delphi ou WinUI for Delphi (Win32 ou Win64).

.DESCRIPTION
  Prépare le dossier du package (exe, fichiers ajoutés, logos, AppxManifest.xml rempli
  depuis AppxManifest.template.xml), puis, au choix :
    -Register  inscrit le dossier tel quel (mode développeur de Windows requis) ;
    -Pack      produit le fichier .msix (makeappx du Windows SDK) ;
    -CertFile  signe le .msix (signtool) ; -NewTestCert crée un certificat de test.
  L'architecture (x86, x64, arm64) est lue dans l'en-tête de l'exe. Le même exe
  fonctionne packagé ou non : en packagé, WinUI for Delphi saute l'amorçage (WUIIsPackaged)
  et le runtime vient de la dépendance Microsoft.WindowsAppRuntime.2 du manifeste
  (-RuntimeName Microsoft.WindowsAppRuntime.1.8 -RuntimeMinVersion 8000.836.2153.0 pour un kit
  compilé avec WUI_SDK18).

.EXAMPLE
  .\make-msix.ps1 -Exe ..\..\Samples\Designer\Gallery\Win64\Gallery.exe -Notifications -Register
.EXAMPLE
  .\make-msix.ps1 -Exe C:\App\Win32\MonAppli.exe -Display "Mon appli" -Publisher "CN=Ma Société" -Pack -NewTestCert
.EXAMPLE
  .\make-msix.ps1 -Exe C:\App\Win64\MonAppli.exe -Protocols monappli -FileTypes .mondoc,.mondoc2 -Register
  liens monappli:… et fichiers .mondoc ouverts par l'application (WUIGetActivation, WUIOnActivated)
#>
param(
  [string]$Exe,
  # Nom du package (lettres, chiffres, point, tiret) ; par défaut le nom de l'exe
  [string]$Name,
  [string]$Display,
  [string]$Description,
  # Doit correspondre exactement au sujet du certificat de signature
  [string]$Publisher,
  [string]$PublisherDisplay,
  [string]$Version = '1.0.0.0',
  # Dossier du package ; par défaut <dossier de l'exe>\msix
  [string]$Out,
  # Image carrée (png, jpg…) déclinée en logos ; par défaut des initiales sur fond bleu
  [string]$Logo,
  # Fichiers ou dossiers copiés à côté de l'exe (DLL, données…)
  [string[]]$Include = @(),
  # Activateur COM des notifications (TWUINotification)
  [switch]$Notifications,
  # Protocoles ouverts par l'application (monappli : liens monappli:…)
  [string[]]$Protocols = @(),
  # Extensions de fichiers ouvertes par l'application (.mondoc)
  [string[]]$FileTypes = @(),
  # Paquet framework du runtime Windows App SDK et sa version minimale
  [string]$RuntimeName = 'Microsoft.WindowsAppRuntime.2',
  [string]$RuntimeMinVersion = '2.0.0.0',
  [switch]$Register,
  [switch]$Unregister,
  [switch]$Pack,
  [string]$CertFile,
  [string]$CertPassword,
  # Certificat auto-signé de test (sujet = Publisher), exporté en .pfx et .cer à côté du .msix
  [switch]$NewTestCert
)
$ErrorActionPreference = 'Stop'
$Here = Split-Path -Parent $MyInvocation.MyCommand.Path

function Fail($msg) { Write-Host "ERREUR : $msg" -ForegroundColor Red; exit 1 }
function Xml($s) { [System.Security.SecurityElement]::Escape($s) }

# --- désinscription seule (-Name suffit)
if ($Unregister -and $Name -and -not $Exe) {
  $p = Get-AppxPackage $Name
  if ($p) { $p | Remove-AppxPackage; "Désinscrit : $($p.PackageFullName)" } else { "Aucun package '$Name' inscrit." }
  exit 0
}

# --- paramètres
if (-not $Exe) { Fail "-Exe est obligatoire (sauf -Unregister -Name)" }
if (-not (Test-Path $Exe)) { Fail "exe introuvable : $Exe" }
$Exe = (Resolve-Path $Exe).Path
$ExeName = Split-Path $Exe -Leaf
$Base = [System.IO.Path]::GetFileNameWithoutExtension($ExeName)
if (-not $Name) { $Name = ($Base -replace '[^A-Za-z0-9.\-]', '') }
if ($Name -notmatch '^[A-Za-z0-9.\-]{3,50}$') { Fail "nom de package invalide : '$Name' (3 à 50 caractères : lettres, chiffres, point, tiret)" }
if (-not $Display) { $Display = $Base }
if (-not $Description) { $Description = $Display }
if (-not $Publisher) { $Publisher = "CN=$Name" }
if (-not $PublisherDisplay) { $PublisherDisplay = ($Publisher -replace '^CN=([^,]*).*$', '$1') }
if ($Version -notmatch '^\d+\.\d+\.\d+\.\d+$') { Fail "version invalide : $Version (forme a.b.c.d)" }
if (-not $Out) { $Out = Join-Path (Split-Path $Exe) 'msix' }

# --- architecture depuis l'en-tête PE
$fs = [System.IO.File]::OpenRead($Exe)
try {
  $br = New-Object System.IO.BinaryReader $fs
  $fs.Position = 0x3C; $pe = $br.ReadInt32()
  $fs.Position = $pe + 4; $machine = $br.ReadUInt16()
} finally { $fs.Dispose() }
$Arch = switch ($machine) { 0x14C { 'x86' } 0x8664 { 'x64' } 0xAA64 { 'arm64' } default { Fail ("architecture inconnue : 0x{0:X}" -f $machine) } }

# --- désinscription seule
if ($Unregister) {
  $p = Get-AppxPackage $Name
  if ($p) { $p | Remove-AppxPackage; "Désinscrit : $($p.PackageFullName)" } else { "Aucun package '$Name' inscrit." }
  exit 0
}

# --- runtime Windows App SDK de la même architecture
$rt = Get-AppxPackage $RuntimeName | Where-Object { $_.Architecture -eq $Arch -and [version]$_.Version -ge [version]$RuntimeMinVersion }
if (-not $rt) { Write-Warning "$RuntimeName ($Arch, >= $RuntimeMinVersion) n'est pas installé sur ce poste : l'application ne démarrera pas packagée." }

# --- dossier du package
$Full = [System.IO.Path]::GetFullPath($Out)
if (Test-Path $Full) {
  # ne vide qu'un dossier de package déjà produit par ce script
  if (-not (Test-Path (Join-Path $Full 'AppxManifest.xml'))) { Fail "$Full existe et n'est pas un dossier de package : choisir un autre -Out" }
  $old = Get-AppxPackage $Name
  if ($old -and ($old.InstallLocation -eq $Full)) { $old | Remove-AppxPackage }  # fichiers verrouillés sinon
  Remove-Item $Full -Recurse -Force
}
New-Item -ItemType Directory -Force (Join-Path $Full 'Assets') | Out-Null
Copy-Item $Exe (Join-Path $Full $ExeName)
foreach ($i in $Include) {
  if (-not (Test-Path $i)) { Fail "fichier à inclure introuvable : $i" }
  Copy-Item $i $Full -Recurse -Force
}

# --- logos
Add-Type -AssemblyName System.Drawing
$src = $null
if ($Logo) {
  if (-not (Test-Path $Logo)) { Fail "logo introuvable : $Logo" }
  $src = [System.Drawing.Image]::FromFile((Resolve-Path $Logo).Path)
}
$initials = (($Display -split '[\s_\-.]+' | Where-Object { $_ } | ForEach-Object { $_.Substring(0, 1) }) -join '').ToUpper()
if ($initials.Length -gt 2) { $initials = $initials.Substring(0, 2) }
foreach ($s in @(@('Square44x44Logo', 44), @('Square150x150Logo', 150), @('StoreLogo', 50))) {
  $n = $s[1]
  $b = New-Object System.Drawing.Bitmap $n, $n
  $g = [System.Drawing.Graphics]::FromImage($b)
  $g.InterpolationMode = 'HighQualityBicubic'; $g.SmoothingMode = 'AntiAlias'; $g.TextRenderingHint = 'AntiAliasGridFit'
  if ($src) {
    $g.Clear([System.Drawing.Color]::Transparent)
    $g.DrawImage($src, 0, 0, $n, $n)
  } else {
    $g.Clear([System.Drawing.Color]::FromArgb(0, 95, 184))
    $f = New-Object System.Drawing.Font 'Segoe UI', ($n / 3), ([System.Drawing.FontStyle]::Bold), ([System.Drawing.GraphicsUnit]::Pixel)
    $sf = New-Object System.Drawing.StringFormat; $sf.Alignment = 'Center'; $sf.LineAlignment = 'Center'
    $g.DrawString($initials, $f, [System.Drawing.Brushes]::White, (New-Object System.Drawing.RectangleF 0, 0, $n, $n), $sf)
    $f.Dispose()
  }
  $b.Save((Join-Path $Full "Assets\$($s[0]).png"), [System.Drawing.Imaging.ImageFormat]::Png)
  $g.Dispose(); $b.Dispose()
}
if ($src) { $src.Dispose() }

# --- manifeste
# CLSID de l'activateur des notifications : stable pour un nom de package donné
# (une réinstallation garde le même), dérivé du nom par MD5
$md5 = [System.Security.Cryptography.MD5]::Create()
$h = $md5.ComputeHash([System.Text.Encoding]::UTF8.GetBytes("WinUIForDelphi.Notifications/$Name"))
$h[6] = ($h[6] -band 0x0F) -bor 0x30; $h[8] = ($h[8] -band 0x3F) -bor 0x80
$Clsid = ([guid]::new($h)).ToString().ToUpper()

$m = [System.IO.File]::ReadAllText((Join-Path $Here 'AppxManifest.template.xml'))
if ($Notifications) {
  $m = $m -replace '[ \t]*<!--/?NOTIFICATIONS-->\r?\n', ''
} else {
  $m = [regex]::Replace($m, '[ \t]*<!--NOTIFICATIONS-->.*?<!--/NOTIFICATIONS-->\r?\n', '', 'Singleline')
}
# protocoles et types de fichiers (activations lues par WUIGetActivation)
$act = @()
foreach ($p in $Protocols) {
  $s = $p.TrimEnd(':').ToLower()
  if ($s -notmatch '^[a-z][a-z0-9.+\-]*$') { Fail "protocole invalide : $p" }
  $act += "<uap:Extension Category=`"windows.protocol`"><uap:Protocol Name=`"$s`"><uap:DisplayName>$(Xml $Display)</uap:DisplayName></uap:Protocol></uap:Extension>"
}
if ($FileTypes.Count -gt 0) {
  $ft = ($FileTypes | ForEach-Object {
    $e = $_.ToLower(); if (-not $e.StartsWith('.')) { $e = ".$e" }
    if ($e -notmatch '^\.[a-z0-9_\-]+$') { Fail "extension invalide : $_" }
    "<uap:FileType>$e</uap:FileType>" }) -join ''
  $assoc = ($Name.ToLower() -replace '[^a-z0-9]', '')
  $act += "<uap:Extension Category=`"windows.fileTypeAssociation`"><uap:FileTypeAssociation Name=`"$assoc`"><uap:DisplayName>$(Xml $Display)</uap:DisplayName><uap:SupportedFileTypes>$ft</uap:SupportedFileTypes></uap:FileTypeAssociation></uap:Extension>"
}
if (-not $Notifications -and $act.Count -eq 0) {
  $m = [regex]::Replace($m, '[ \t]*<!--EXTENSIONS-->.*?<!--/EXTENSIONS-->\r?\n', '', 'Singleline')
} else {
  $m = $m -replace '[ \t]*<!--/?EXTENSIONS-->\r?\n', ''
}
$m = [regex]::Replace($m, '^<!--.*?-->\r?\n', '', 'Singleline, Multiline')  # en-tête du modèle
$tokens = @{
  Name = $Name; Publisher = $Publisher; Version = $Version; Arch = $Arch; Display = $Display
  PublisherDisplay = $PublisherDisplay; Description = $Description; Exe = $ExeName
  RuntimeName = $RuntimeName; RuntimeMinVersion = $RuntimeMinVersion; Clsid = $Clsid
}
foreach ($k in $tokens.Keys) { $m = $m.Replace("`$($k)", (Xml $tokens[$k])) }
# XML déjà formé : inséré tel quel, une extension par ligne ; aucune : ligne retirée
$ind = ''; if ($m -match '([ \t]*)\$\(Activations\)') { $ind = $Matches[1] }
$m = [regex]::Replace($m, '[ \t]*\$\(Activations\)\r?\n', (($act | ForEach-Object { "$ind$_`n" }) -join '').Replace('$', '$$'))
if ($m -match '\$\((\w+)\)') { Fail "jeton non remplacé dans le modèle : $($Matches[0])" }
[System.IO.File]::WriteAllText((Join-Path $Full 'AppxManifest.xml'), $m, (New-Object System.Text.UTF8Encoding $false))
"Dossier du package : $Full ($Arch)"

# --- outils du Windows SDK
function SdkTool($tool) {
  $root = Join-Path ${env:ProgramFiles(x86)} 'Windows Kits\10\bin'
  $c = Get-ChildItem $root -Directory -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '^10\.' } |
    Sort-Object { [version]$_.Name } -Descending | ForEach-Object { Join-Path $_.FullName "x64\$tool" } |
    Where-Object { Test-Path $_ } | Select-Object -First 1
  if (-not $c) { Fail "$tool introuvable : installer le Windows SDK" }
  $c
}

# --- inscription du dossier (mode développeur)
if ($Register) {
  $old = Get-AppxPackage $Name
  if ($old) { $old | Remove-AppxPackage }  # même version, manifeste modifié : refusé sinon (0x80073CFB)
  Add-AppxPackage -Register (Join-Path $Full 'AppxManifest.xml') -ForceApplicationShutdown
  $p = Get-AppxPackage $Name
  "Inscrit : $($p.PackageFullName)"
  "Lancement : explorer.exe shell:AppsFolder\$($p.PackageFamilyName)!App"
}

# --- fichier .msix
if ($Pack -or $CertFile -or $NewTestCert) {
  $Msix = "$Full.msix"
  $mk = SdkTool 'makeappx.exe'
  & $mk pack /o /h SHA256 /d $Full /p $Msix | Out-Null
  if ($LASTEXITCODE -ne 0) { Fail "makeappx a échoué (code $LASTEXITCODE)" }
  "Package : $Msix"

  if ($NewTestCert) {
    $cert = New-SelfSignedCertificate -Type Custom -Subject $Publisher -KeyUsage DigitalSignature `
      -FriendlyName "$Name (test MSIX)" -CertStoreLocation 'Cert:\CurrentUser\My' `
      -TextExtension @('2.5.29.37={text}1.3.6.1.5.5.7.3.3', '2.5.29.19={text}')
    if (-not $CertPassword) { $CertPassword = [guid]::NewGuid().ToString('N').Substring(0, 12) }
    $CertFile = "$Full.pfx"
    Export-PfxCertificate -Cert $cert -FilePath $CertFile -Password (ConvertTo-SecureString $CertPassword -AsPlainText -Force) | Out-Null
    Export-Certificate -Cert $cert -FilePath "$Full.cer" | Out-Null
    Remove-Item "Cert:\CurrentUser\My\$($cert.Thumbprint)"
    "Certificat de test : $CertFile (mot de passe : $CertPassword), public : $Full.cer"
  }
  if ($CertFile) {
    $st = SdkTool 'signtool.exe'
    $sa = @('sign', '/fd', 'SHA256', '/f', $CertFile)
    if ($CertPassword) { $sa += @('/p', $CertPassword) }
    & $st @sa $Msix | Out-Null
    if ($LASTEXITCODE -ne 0) { Fail "signtool a échoué (code $LASTEXITCODE) : le sujet du certificat doit être exactement '$Publisher'" }
    "Signé avec $CertFile"
    if ($NewTestCert) {
      "Pour l'installer, faire d'abord confiance au certificat (administrateur) :"
      "  Import-Certificate -FilePath '$Full.cer' -CertStoreLocation Cert:\LocalMachine\TrustedPeople"
      "puis : Add-AppxPackage '$Msix'"
    }
  } else {
    "Non signé : Windows refuse de l'installer tel quel (-CertFile ou -NewTestCert pour signer)."
  }
}
