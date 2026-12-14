# Generates the Mortmure app icon: a stone wall with three claw marks.
# Run: powershell -ExecutionPolicy Bypass -File tools/generate_icon.ps1
Add-Type -AssemblyName System.Drawing

$root = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$S = 1024
$bmp = New-Object System.Drawing.Bitmap($S, $S)
$g = [System.Drawing.Graphics]::FromImage($bmp)
$g.SmoothingMode = [System.Drawing.Drawing2D.SmoothingMode]::AntiAlias
$g.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic

function RoundedPath([float]$x, [float]$y, [float]$w, [float]$h, [float]$r) {
    $p = New-Object System.Drawing.Drawing2D.GraphicsPath
    $d = $r * 2
    $p.AddArc($x, $y, $d, $d, 180, 90)
    $p.AddArc($x + $w - $d, $y, $d, $d, 270, 90)
    $p.AddArc($x + $w - $d, $y + $h - $d, $d, $d, 0, 90)
    $p.AddArc($x, $y + $h - $d, $d, $d, 90, 90)
    $p.CloseFigure()
    return $p
}

# background with a subtle vertical gradient
$bgRect = New-Object System.Drawing.Rectangle(0, 0, $S, $S)
$bgBrush = New-Object System.Drawing.Drawing2D.LinearGradientBrush($bgRect, [System.Drawing.Color]::FromArgb(255, 16, 16, 32), [System.Drawing.Color]::FromArgb(255, 6, 6, 12), 90)
$g.FillRectangle($bgBrush, $bgRect)

# blood moon glow
$moonGlow = New-Object System.Drawing.Drawing2D.GraphicsPath
$moonGlow.AddEllipse(620, 120, 330, 330)
$pg = New-Object System.Drawing.Drawing2D.PathGradientBrush($moonGlow)
$pg.CenterColor = [System.Drawing.Color]::FromArgb(120, 255, 77, 109)
$pg.SurroundColors = @([System.Drawing.Color]::FromArgb(0, 255, 77, 109))
$g.FillEllipse($pg, 620, 120, 330, 330)
$g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 220, 80, 100))), 690, 190, 190, 190)
$g.FillEllipse((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 16, 16, 32))), 735, 222, 160, 150)

# wall: stone block band
$wallTop = 560
$g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 52, 52, 74))), 76, $wallTop, 872, 340)
$rowH = 74
$brickW = 150
$row = 0
for ($y = $wallTop; $y -lt $wallTop + 340; $y += $rowH) {
    $offset = if ($row % 2 -eq 0) { 76 } else { 76 - [int]($brickW / 2) }
    for ($x = $offset; $x -lt 948; $x += $brickW) {
        $w = [Math]::Min($brickW - 10, 948 - $x) - 0
        if ($w -lt 20) { continue }
        $shade = 60 + (($row * 7 + [int]($x / $brickW) * 13) % 18)
        $brush = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, $shade, $shade, $shade + 22))
        $g.FillRectangle($brush, $x + 5, $y + 5, $w, $rowH - 10)
    }
    $row++
}
# wall top edge highlight
$g.FillRectangle((New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 96, 96, 126))), 76, $wallTop, 872, 12)

# three claw marks cutting across the wall
$claws = @(
    @{ x = 250; tilt = 130; w = 74; len = 520; a = 255 },
    @{ x = 470; tilt = 90;  w = 88; len = 600; a = 255 },
    @{ x = 700; tilt = 55;  w = 74; len = 520; a = 255 }
)
foreach ($c in $claws) {
    $x0 = $c.x
    $x1 = $c.x + $c.tilt
    $top = 130
    $bot = $top + $c.len
    # glow layers
    for ($i = 3; $i -ge 1; $i--) {
        $glow = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(28 * $i, 255, 77, 109))
        $w = $c.w + $i * 26
        $pts = @(
            (New-Object System.Drawing.PointF([float]($x0 - $w/2), [float]$top)),
            (New-Object System.Drawing.PointF([float]($x0 + $w/2), [float]$top)),
            (New-Object System.Drawing.PointF([float]($x1 + $w/4), [float]$bot)),
            (New-Object System.Drawing.PointF([float]($x1 - $w/4), [float]$bot))
        )
        $g.FillPolygon($glow, $pts)
    }
    # core mark
    $core = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(255, 255, 77, 109))
    $w2 = $c.w
    $pts2 = @(
        (New-Object System.Drawing.PointF([float]($x0 - $w2/2), [float]$top)),
        (New-Object System.Drawing.PointF([float]($x0 + $w2/2), [float]$top)),
        (New-Object System.Drawing.PointF([float]($x1 + $w2/4 - 6), [float]$bot)),
        (New-Object System.Drawing.PointF([float]($x1 - $w2/4 + 6), [float]$bot))
    )
    $g.FillPolygon($core, $pts2)
    # bright inner edge
    $inner = New-Object System.Drawing.SolidBrush([System.Drawing.Color]::FromArgb(200, 255, 160, 180))
    $pts3 = @(
        (New-Object System.Drawing.PointF([float]($x0 - 8), [float]$top)),
        (New-Object System.Drawing.PointF([float]($x0 + 6), [float]$top)),
        (New-Object System.Drawing.PointF([float]($x1 - 2), [float]$bot))
    )
    $g.FillPolygon($inner, $pts3)
}

# vignette
$vg = New-Object System.Drawing.Drawing2D.GraphicsPath
$vg.AddEllipse(-260, -260, $S + 520, $S + 520)
$vpg = New-Object System.Drawing.Drawing2D.PathGradientBrush($vg)
$vpg.CenterColor = [System.Drawing.Color]::FromArgb(0, 0, 0, 0)
$vpg.SurroundColors = @([System.Drawing.Color]::FromArgb(150, 0, 0, 0))
$g.FillEllipse($vpg, -260, -260, $S + 520, $S + 520)

$g.Dispose()

$master = Join-Path $root 'assets\brand\mortmure_icon_1024.png'
New-Item -ItemType Directory -Force -Path (Split-Path $master) | Out-Null
$bmp.Save($master, [System.Drawing.Imaging.ImageFormat]::Png)

# Android launcher icons
$androidSizes = @{ 'mdpi' = 48; 'hdpi' = 72; 'xhdpi' = 96; 'xxhdpi' = 144; 'xxxhdpi' = 192 }
foreach ($k in $androidSizes.Keys) {
    $size = $androidSizes[$k]
    $small = New-Object System.Drawing.Bitmap($size, $size)
    $sg = [System.Drawing.Graphics]::FromImage($small)
    $sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
    $sg.DrawImage($bmp, 0, 0, $size, $size)
    $sg.Dispose()
    $dir = Join-Path $root "android\app\src\main\res\mipmap-$k"
    New-Item -ItemType Directory -Force -Path $dir | Out-Null
    $small.Save((Join-Path $dir 'ic_launcher.png'), [System.Drawing.Imaging.ImageFormat]::Png)
    $small.Dispose()
}

# iOS app icons
$iosDir = Join-Path $root 'ios\Runner\Assets.xcassets\AppIcon.appiconset'
if (Test-Path $iosDir) {
    $contents = Get-Content (Join-Path $iosDir 'Contents.json') -Raw | ConvertFrom-Json
    foreach ($img in $contents.images) {
        if (-not $img.filename) { continue }
        $parts = $img.size.Split('x')
        $base = [double]$parts[0]
        $scale = [int]($img.scale.TrimEnd('x'))
        $px = [int][Math]::Round($base * $scale)
        $small = New-Object System.Drawing.Bitmap($px, $px)
        $sg = [System.Drawing.Graphics]::FromImage($small)
        $sg.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::HighQualityBicubic
        $sg.DrawImage($bmp, 0, 0, $px, $px)
        $sg.Dispose()
        $small.Save((Join-Path $iosDir $img.filename), [System.Drawing.Imaging.ImageFormat]::Png)
        $small.Dispose()
    }
}
$bmp.Dispose()
Write-Output "icon generated: $master"
