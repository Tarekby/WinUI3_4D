# WinUI for Delphi : ressources des .xaml d'un dossier, pour la compilation en ligne de
# commande (build.bat, Tools\Deploy\deploy-app.ps1). Dans l'IDE, l'expert fait la même
# chose avant chaque compilation (WinUI.Xaml.CodeGen.XamlWriteRes).
#   xaml-res.ps1 <DossierSource> <DossierSortie>
# Chaque Nom.xaml de DossierSource donne DossierSortie\Nom.xaml.res : ressource RCDATA
# « NOM », liée par {$R *.xaml.res} dans l'unité (comme {$R *.dfm}) ; il faut donc
# passer DossierSortie au compilateur dans les chemins de ressources (-R).
# Le fichier n'est réécrit que si son contenu change.
param(
  [Parameter(Mandatory = $true)][string]$Source,
  [Parameter(Mandatory = $true)][string]$Out
)
$ErrorActionPreference = 'Stop'

function Add-Words([System.Collections.Generic.List[byte]]$B, [int[]]$Words) {
  foreach ($W in $Words) { $B.Add([byte]($W -band 0xFF)); $B.Add([byte](($W -shr 8) -band 0xFF)) }
}
function Add-DWord([System.Collections.Generic.List[byte]]$B, [long]$V) {
  Add-Words $B @(($V -band 0xFFFF), (($V -shr 16) -band 0xFFFF))
}
function Add-Align([System.Collections.Generic.List[byte]]$B) {
  while ($B.Count % 4 -ne 0) { $B.Add(0) }
}

# Même format que XamlResBytes (WinUI.Xaml.CodeGen)
function Get-ResBytes([string]$Name, [byte[]]$Data) {
  $R = New-Object 'System.Collections.Generic.List[byte]'
  Add-DWord $R 0; Add-DWord $R 32; Add-Words $R @(0xFFFF, 0, 0xFFFF, 0)
  Add-DWord $R 0; Add-Words $R @(0, 0); Add-DWord $R 0; Add-DWord $R 0
  $H = New-Object 'System.Collections.Generic.List[byte]'
  Add-Words $H @(0xFFFF, 10)
  foreach ($C in $Name.ToUpperInvariant().ToCharArray()) { Add-Words $H @([int]$C) }
  Add-Words $H @(0)
  Add-Align $H
  Add-DWord $H 0; Add-Words $H @(0x30, 0); Add-DWord $H 0; Add-DWord $H 0
  Add-DWord $R $Data.Length
  Add-DWord $R (8 + $H.Count)
  $R.AddRange($H)
  $R.AddRange($Data)
  Add-Align $R
  return , $R.ToArray()
}

New-Item -ItemType Directory -Force -Path $Out | Out-Null
foreach ($X in Get-ChildItem -LiteralPath $Source -Filter '*.xaml' -File) {
  if ($X.Extension -ne '.xaml') { continue }
  $Name = [IO.Path]::GetFileNameWithoutExtension($X.Name)
  $Bytes = Get-ResBytes $Name ([IO.File]::ReadAllBytes($X.FullName))
  $Res = Join-Path $Out "$Name.xaml.res"
  if (Test-Path -LiteralPath $Res) {
    $Old = [IO.File]::ReadAllBytes($Res)
    if (($Old.Length -eq $Bytes.Length) -and
        ([Convert]::ToBase64String($Old) -eq [Convert]::ToBase64String($Bytes))) { continue }
  }
  [IO.File]::WriteAllBytes($Res, $Bytes)
}
