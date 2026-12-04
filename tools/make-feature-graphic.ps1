# Google Play feature graphic (1024 x 500, no transparency):
# navy background, the home-plate mark, the HomestandLIVE wordmark and the
# tagline. Writes android/store/feature-graphic.png.
#   powershell -ExecutionPolicy Bypass -File tools/make-feature-graphic.ps1
# (or: Get-Content tools/make-feature-graphic.ps1 | powershell -Command -)
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent $PSScriptRoot
$markPath = Join-Path $root 'iOS/Assets.xcassets/BrandMark.imageset/mark@3x.png'
$out = Join-Path $root 'android/store/feature-graphic.png'

$W = 1024; $H = 500
$bmp = New-Object System.Drawing.Bitmap $W, $H, ([System.Drawing.Imaging.PixelFormat]::Format24bppRgb)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = 'AntiAlias'
$g.InterpolationMode = 'HighQualityBicubic'
$g.TextRenderingHint = 'AntiAliasGridFit'

# Background: app navy with a soft lift toward the top left.
$bg = New-Object System.Drawing.Drawing2D.LinearGradientBrush (New-Object System.Drawing.Point 0, 0), (New-Object System.Drawing.Point $W, $H), ([System.Drawing.Color]::FromArgb(255, 0x1A, 0x2A, 0x4A)), ([System.Drawing.Color]::FromArgb(255, 0x0B, 0x12, 0x20))
$g.FillRectangle($bg, 0, 0, $W, $H)

# Mark on the left.
$mark = [System.Drawing.Image]::FromFile($markPath)
$m = 300
$g.DrawImage($mark, 70, [int](($H - $m) / 2), $m, $m)

# Wordmark: white "Homestand" + stamp-red "LIVE", then the gold tagline.
$x = 400
$font = New-Object System.Drawing.Font 'Segoe UI Black', 64, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
$fmt = [System.Drawing.StringFormat]::GenericTypographic
$white = [System.Drawing.Brushes]::White
$red = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 0xD4, 0x2A, 0x3A))
$gold = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(255, 0xF2, 0xB0, 0x1E))
$soft = New-Object System.Drawing.SolidBrush ([System.Drawing.Color]::FromArgb(200, 255, 255, 255))
$y = 160
$g.DrawString('Homestand', $font, $white, $x, $y, $fmt)
$w1 = $g.MeasureString('Homestand', $font, 2000, $fmt).Width
$g.DrawString('LIVE', $font, $red, $x + $w1, $y, $fmt)

$tag = New-Object System.Drawing.Font 'Segoe UI Semibold', 30, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
$g.DrawString('Small-college sports, wherever you watch.', $tag, $gold, $x + 2, $y + 92, $fmt)
$sub = New-Object System.Drawing.Font 'Segoe UI', 24, ([System.Drawing.FontStyle]::Regular), ([System.Drawing.GraphicsUnit]::Pixel)
$dot = ' ' + [char]0x00B7 + ' '   # middle dot, ASCII-safe for Windows PowerShell
$g.DrawString(('Live games', 'scores', 'stats', 'standings') -join $dot, $sub, $soft, $x + 2, $y + 140, $fmt)

$bmp.Save($out, [System.Drawing.Imaging.ImageFormat]::Png)
$g.Dispose(); $bmp.Dispose(); $mark.Dispose()
Write-Output "wrote $out"
