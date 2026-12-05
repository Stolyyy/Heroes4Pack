param([string]$In, [string]$Out, [double]$Cx = 31.5, [double]$Cy = 30.0, [double]$Radius = 12.5)
# Paints the Spider-Man face out of the Spider-Verse portal: the middle becomes a glowing portal core that fades
# into the colours already around it, with the web's orange strands carried in from the inner hexagon to the centre.
Add-Type -AssemblyName System.Drawing
$src = [Drawing.Bitmap]::FromFile($In)
$W = $src.Width; $H = $src.Height
$px = New-Object 'int[,,]' $W, $H, 4
for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) { $c = $src.GetPixel($x, $y); $px[$x, $y, 0] = $c.A; $px[$x, $y, 1] = $c.R; $px[$x, $y, 2] = $c.G; $px[$x, $y, 3] = $c.B } }
$src.Dispose()

function Get-Ring([double]$angle) {
    # average of the untouched pixels just outside the patch, around this angle
    $sr = 0; $sg = 0; $sb = 0; $n = 0
    foreach ($da in -0.25, -0.12, 0, 0.12, 0.25) {
        foreach ($rr in ($Radius + 1.0), ($Radius + 2.0)) {
            $x = [int][Math]::Round($Cx + [Math]::Cos($angle + $da) * $rr); $y = [int][Math]::Round($Cy + [Math]::Sin($angle + $da) * $rr)
            $pr = $px[$x, $y, 1]; $pg = $px[$x, $y, 2]; $pb = $px[$x, $y, 3]
            if ($pr + $pg + $pb -lt 90) { continue }                         # skip black outline pixels
            if ($pr -gt 180 -and $pg -lt 150 -and $pb -lt 110) { continue }  # and the orange strands
            $sr += $pr; $sg += $pg; $sb += $pb; $n++
        }
    }
    if ($n -eq 0) { return @(150, 130, 210) }
    return @(($sr / $n), ($sg / $n), ($sb / $n))
}

$CORE = @(236, 222, 250)   # the portal's bright centre
$bmp = New-Object Drawing.Bitmap $W, $H
for ($y = 0; $y -lt $H; $y++) {
    for ($x = 0; $x -lt $W; $x++) {
        $a = $px[$x, $y, 0]; $pr = $px[$x, $y, 1]; $pg = $px[$x, $y, 2]; $pb = $px[$x, $y, 3]
        $dx = $x - $Cx; $dy = $y - $Cy; $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
        if ($d -le $Radius) {
            $ring = Get-Ring ([Math]::Atan2($dy, $dx))
            $k = [Math]::Pow($d / $Radius, 1.4)  # bright core, easing out into the surroundings
            $pr = $CORE[0] + ($ring[0] - $CORE[0]) * $k; $pg = $CORE[1] + ($ring[1] - $CORE[1]) * $k; $pb = $CORE[2] + ($ring[2] - $CORE[2]) * $k
            $a = 255
        }
        $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb($a, [int]$pr, [int]$pg, [int]$pb))
    }
}

# the web: strands from the inner hexagon's corners to the centre, fading as they reach the glow
$STRAND = [Drawing.Color]::FromArgb(242, 128, 64)
$corners = @(@(32, 12), @(49, 21), @(49, 41), @(32, 50), @(15, 41), @(15, 21))
foreach ($c in $corners) {
    $steps = 40
    for ($i = 0; $i -le $steps; $i++) {
        $t = $i / $steps
        $x = [int][Math]::Round($c[0] + ($Cx - $c[0]) * $t); $y = [int][Math]::Round($c[1] + ($Cy - $c[1]) * $t)
        $dx = $x - $Cx; $dy = $y - $Cy; $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
        if ($d -gt $Radius -or $d -lt 2.5) { continue }  # only inside the patch, and leave the very core clear
        $o = $bmp.GetPixel($x, $y); $m = [Math]::Min(1.0, ($d - 2.5) / 5.0) * 0.85
        $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]($o.R + ($STRAND.R - $o.R) * $m), [int]($o.G + ($STRAND.G - $o.G) * $m), [int]($o.B + ($STRAND.B - $o.B) * $m)))
    }
}
# a few stars drifting in the portal
foreach ($s in @(@(27, 24), @(37, 35), @(25, 36), @(38, 23))) { $bmp.SetPixel($s[0], $s[1], [Drawing.Color]::FromArgb(255, 250, 250, 255)) }
$bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
"wrote $Out"
