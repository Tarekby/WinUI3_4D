# Icônes de palette des extensions (BMP 16/24/32 px), même style que les icônes du kit,
# compilées en Source\Extensible\WinUI.Ext.Icons.dcr (lié par WinUI.Ext.Reg)
# Usage : powershell -ExecutionPolicy Bypass -File Source\Extensible\make-icons.ps1
Add-Type -AssemblyName System.Drawing
$out = Join-Path $PSScriptRoot 'Icons'
New-Item -ItemType Directory -Force $out | Out-Null
$accent = [System.Drawing.Color]::FromArgb(0, 95, 184)
$transp = [System.Drawing.Color]::FromArgb(255, 0, 255)   # pixel bas-gauche = couleur transparente

$icons = [ordered]@{
  'TWUICLEARCOMBOBOX' = 'clear'
  'TWUIMULTICOMBOBOX' = 'multi'
  'TWUILOOKUPCOMBOBOX' = 'lookup'
  'TWUICOMBOBOXEX' = 'ex'
  'TWUIDATERANGEPICKER' = 'range'
  'TWUIDATAGRID' = 'grid'
  'TWUIPROGRESSSTEPS' = 'steps'
  'TWUICODEBOX' = 'code'
  'TWUIPASSWORDSTRENGTH' = 'password'
  'TWUIHOLDBUTTON' = 'hold'
}

function New-Icon([string]$name, [string]$kind, [int]$size) {
  $bmp = New-Object System.Drawing.Bitmap $size, $size, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
  $g = [System.Drawing.Graphics]::FromImage($bmp)
  $g.Clear($transp)
  $g.SmoothingMode = 'AntiAlias'
  $r = [Math]::Max(3, [int]($size / 5))
  $path = New-Object System.Drawing.Drawing2D.GraphicsPath
  $w = $size - 1
  $path.AddArc(0, 0, $r, $r, 180, 90); $path.AddArc($w - $r, 0, $r, $r, 270, 90)
  $path.AddArc($w - $r, $w - $r, $r, $r, 0, 90); $path.AddArc(0, $w - $r, $r, $r, 90, 90); $path.CloseFigure()
  $g.FillPath((New-Object System.Drawing.SolidBrush $accent), $path)
  $white = [System.Drawing.Brushes]::White
  $pen = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), ([Math]::Max(1, $size / 12))
  $s = $size
  # détails (flèche, croix) d'un trait plus fin : lisibles en 16 et 24 px
  $thin = New-Object System.Drawing.Pen ([System.Drawing.Color]::White), ([Math]::Max(1, $size / 18))
  if ($kind -notin 'range', 'grid', 'steps', 'code', 'password', 'hold') {
    # zone du ComboBox et sa flèche
    $g.DrawRectangle($pen, $s*0.1, $s*0.33, $s*0.8, $s*0.34)
    $g.DrawLine($thin, $s*0.66, $s*0.45, $s*0.73, $s*0.55); $g.DrawLine($thin, $s*0.73, $s*0.55, $s*0.8, $s*0.45)
  }
  switch ($kind) {
    'clear' {
      # texte puis croix d'effacement
      $g.DrawLine($pen, $s*0.18, $s*0.5, $s*0.32, $s*0.5)
      $g.DrawLine($thin, $s*0.42, $s*0.41, $s*0.56, $s*0.59); $g.DrawLine($thin, $s*0.56, $s*0.41, $s*0.42, $s*0.59)
    }
    'multi' {
      # deux puces
      $g.FillRectangle($white, $s*0.17, $s*0.42, $s*0.18, $s*0.16)
      $g.FillRectangle($white, $s*0.39, $s*0.42, $s*0.18, $s*0.16)
    }
    'ex' {
      # icône ronde puis texte
      $g.FillEllipse($white, $s*0.17, $s*0.42, $s*0.16, $s*0.16)
      $g.DrawLine($thin, $s*0.4, $s*0.5, $s*0.56, $s*0.5)
    }
    'lookup' {
      # deux colonnes de texte
      $g.DrawLine($pen, $s*0.18, $s*0.5, $s*0.3, $s*0.5)
      $g.DrawLine($thin, $s*0.38, $s*0.5, $s*0.56, $s*0.5)
    }
    'grid' {
      # grille : cadre, ligne des titres, lignes et une séparation de colonnes
      $g.DrawRectangle($pen, $s*0.14, $s*0.2, $s*0.72, $s*0.6); $g.FillRectangle($white, $s*0.14, $s*0.2, $s*0.72, $s*0.14)
      $g.DrawLine($pen, $s*0.14, $s*0.5, $s*0.86, $s*0.5); $g.DrawLine($pen, $s*0.14, $s*0.65, $s*0.86, $s*0.65)
      $g.DrawLine($pen, $s*0.42, $s*0.2, $s*0.42, $s*0.8)
    }
    'range' {
      # calendrier : cadre, barre du haut, plage de jours
      $g.DrawRectangle($pen, $s*0.15, $s*0.2, $s*0.7, $s*0.62)
      $g.FillRectangle($white, $s*0.15, $s*0.2, $s*0.7, $s*0.14)
      $g.FillRectangle($white, $s*0.27, $s*0.5, $s*0.46, $s*0.14)
    }
    'steps' {
      # deux étapes franchies (pleines), une à venir (cercle), reliées par un trait
      $d = $s*0.2; $y = $s*0.4
      $g.DrawLine($thin, $s*0.2, $s*0.5, $s*0.8, $s*0.5)
      $g.FillEllipse($white, $s*0.1, $y, $d, $d); $g.FillEllipse($white, $s*0.4, $y, $d, $d)
      $g.FillEllipse((New-Object System.Drawing.SolidBrush $accent), $s*0.7, $y, $d, $d)
      $g.DrawEllipse($thin, $s*0.7, $y, $d, $d)
    }
    'code' {
      # trois cases de code, la première remplie
      foreach ($i in 0..2) { $g.DrawRectangle($thin, $s*(0.1 + $i*0.28), $s*0.32, $s*0.22, $s*0.36) }
      $g.FillEllipse($white, $s*0.16, $s*0.45, $s*0.1, $s*0.1)
    }
    'password' {
      # champ masqué puis jauge de force
      $g.DrawRectangle($thin, $s*0.1, $s*0.22, $s*0.8, $s*0.3)
      foreach ($i in 0..2) { $g.FillEllipse($white, $s*(0.2 + $i*0.16), $s*0.32, $s*0.1, $s*0.1) }
      $g.FillRectangle($white, $s*0.1, $s*0.66, $s*0.5, $s*0.1)
      $g.DrawLine($thin, $s*0.64, $s*0.71, $s*0.9, $s*0.71)
    }
    'hold' {
      # bouton à moitié rempli
      $g.DrawRectangle($pen, $s*0.1, $s*0.3, $s*0.8, $s*0.4)
      $g.FillRectangle($white, $s*0.1, $s*0.3, $s*0.45, $s*0.4)
    }
  }
  $g.Dispose()
  $bmp.SetPixel(0, $size - 1, $transp)
  $file = Join-Path $out ("{0}{1}.bmp" -f $name, $(if ($size -eq 24) { '' } else { $size }))
  $bmp.Save($file, [System.Drawing.Imaging.ImageFormat]::Bmp)
  $bmp.Dispose()
  return $file
}

$rc = @()
foreach ($k in $icons.Keys) {
  foreach ($size in 16, 24, 32) {
    $file = New-Icon $k $icons[$k] $size
    $resName = if ($size -eq 24) { $k } else { "$k$size" }
    $rc += "$resName BITMAP `"$($file.Replace('\','\'))`""
  }
}
$rcFile = Join-Path $out 'WinUI.Ext.Icons.rc'
$rc | Set-Content -Encoding ascii $rcFile
$bds = if ($env:BDS) { $env:BDS } else { 'C:\Program Files (x86)\Embarcadero\Studio\37.0' }
& (Join-Path $bds 'bin\brcc32.exe') -fo (Join-Path $PSScriptRoot 'WinUI.Ext.Icons.dcr') $rcFile | Out-Null
Get-Item (Join-Path $PSScriptRoot 'WinUI.Ext.Icons.dcr')
