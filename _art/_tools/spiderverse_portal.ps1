param([string]$Out)
# Paints the Spider-Verse portal kill effect's texture (64x64) from scratch, in the films' look: a glowing hexagonal
# rim with a magenta/cyan colour split, a comic-book vortex of magenta / cyan / yellow bands spiralling into a white
# core, halftone dots in the dark, a faint web over it, and a few glitched, slipped rows.
Add-Type -AssemblyName System.Drawing
$N = 64; $Cx = 31.5; $Cy = 31.5
$A = 29.5     # half width (the hexagon's vertical sides)
$R = 31.0     # centre to top / bottom point
$RIM = 0.86   # where the rim starts (hex distance)

# hex distance: 0 at the centre, 1 on the outline (pointy-top hexagon)
function Get-Hex([double]$dx, [double]$dy) {
    $ax = [Math]::Abs($dx) / $A
    return [Math]::Max($ax, ([Math]::Abs($dy) + ($R / 2) * $ax) / $R)
}
function Mix($c1, $c2, [double]$k) {
    $k = [Math]::Max(0.0, [Math]::Min(1.0, $k))
    return @(($c1[0] + ($c2[0] - $c1[0]) * $k), ($c1[1] + ($c2[1] - $c1[1]) * $k), ($c1[2] + ($c2[2] - $c1[2]) * $k))
}

$MAGENTA = @(255, 40, 170); $CYAN = @(30, 215, 255); $YELLOW = @(255, 225, 60)
$BANDS = @($MAGENTA, $CYAN, $YELLOW)
$VOID = @(28, 8, 62); $VOID2 = @(60, 14, 110)
$WHITE = @(255, 250, 255)
$OUTLINE = @(26, 6, 34)
$RIM_OUT = @(235, 70, 30); $RIM_IN = @(255, 215, 90)

# RGBA buffer
$img = New-Object 'double[,,]' $N, $N, 4
for ($y = 0; $y -lt $N; $y++) {
    for ($x = 0; $x -lt $N; $x++) {
        $dx = $x - $Cx; $dy = $y - $Cy
        $d = Get-Hex $dx $dy
        $col = $null; $alpha = 255
        if ($d -gt 1.0) {
            # outside: the rim's colour split, magenta to the left, cyan to the right
            $dm = Get-Hex ($dx + 1.6) $dy; $dc = Get-Hex ($dx - 1.6) $dy
            if ($dm -le 1.0 -and $dx -lt 0) { $col = $MAGENTA; $alpha = 230 }
            elseif ($dc -le 1.0 -and $dx -gt 0) { $col = $CYAN; $alpha = 230 }
            else { $alpha = 0; $col = @(0, 0, 0) }
        } elseif ($d -gt 0.965) {
            $col = $OUTLINE
        } elseif ($d -gt $RIM) {
            # the rim: hot orange outside to yellow-white inside, glowing
            $k = (0.965 - $d) / (0.965 - $RIM)
            $col = Mix $RIM_OUT $RIM_IN ($k * $k)
            if ($k -gt 0.85) { $col = Mix $col $WHITE 0.5 }
        } elseif ($d -gt $RIM - 0.035) {
            $col = $OUTLINE
        } else {
            # the vortex
            $rr = $d / ($RIM - 0.035)
            $th = [Math]::Atan2($dy, $dx)
            $s = $th / (2 * [Math]::PI) * 3 + 2.0 * [Math]::Log($rr + 0.04)
            $band = $s - [Math]::Floor($s)
            $which = ([int][Math]::Floor($s) % 3 + 3) % 3
            $bg = Mix $VOID $VOID2 (1 - $rr)
            if ($band -lt 0.42) {
                # a colour band, brightest down its middle
                $edge = 1 - [Math]::Abs($band - 0.21) / 0.21
                $col = Mix $bg $BANDS[$which] (0.55 + 0.45 * $edge)
            } else {
                $col = $bg
                # halftone: dots that grow toward the next band
                $dot = (($x + [int]($y / 3) % 2 * 1) % 3 -eq 0) -and ($y % 3 -eq 0)
                if ($dot -and $rr -gt 0.5) { $col = Mix $bg $BANDS[($which + 1) % 3] 0.55 }
            }
            # the core: white-hot, bleeding out
            $glow = [Math]::Pow([Math]::Max(0, 1 - $rr / 0.4), 1.3)
            $col = Mix $col $WHITE $glow
        }
        $img[$x, $y, 0] = $col[0]; $img[$x, $y, 1] = $col[1]; $img[$x, $y, 2] = $col[2]; $img[$x, $y, 3] = $alpha
    }
}

# a faint web over the vortex: spokes to the hexagon's corners, and two rings
$inner = $RIM - 0.035
for ($y = 0; $y -lt $N; $y++) {
    for ($x = 0; $x -lt $N; $x++) {
        $dx = $x - $Cx; $dy = $y - $Cy; $d = Get-Hex $dx $dy
        if ($d -ge $inner -or $d -lt 0.22) { continue }
        $th = [Math]::Atan2($dy, $dx) * 180 / [Math]::PI
        $onSpoke = $false
        foreach ($c in -90, -30, 30, 90, 150, -150) {
            $diff = [Math]::Abs((($th - $c + 540) % 360) - 180)
            $dist = [Math]::Sqrt($dx * $dx + $dy * $dy) * [Math]::Sin($diff * [Math]::PI / 180)
            if ($diff -lt 90 -and [Math]::Abs($dist) -lt 0.5) { $onSpoke = $true }
        }
        $onRing = ([Math]::Abs($d - 0.42) -lt 0.012) -or ([Math]::Abs($d - 0.64) -lt 0.012)
        if ($onSpoke -or $onRing) {
            $k = 0.45
            for ($ch = 0; $ch -lt 3; $ch++) { $img[$x, $y, $ch] = $img[$x, $y, $ch] + ($WHITE[$ch] - $img[$x, $y, $ch]) * $k }
        }
    }
}

# stars in the dark
foreach ($p in @(14, 30), @(49, 33), @(22, 47), @(41, 15), @(44, 46), @(18, 20)) {
    if ($img[$p[0], $p[1], 3] -gt 0) { $img[$p[0], $p[1], 0] = 255; $img[$p[0], $p[1], 1] = 255; $img[$p[0], $p[1], 2] = 255 }
}

# glitch: a few rows slip sideways, tinted to one side of the colour split
$bmp = New-Object Drawing.Bitmap $N, $N, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$glitch = @{ 10 = @(3, 'c'); 11 = @(3, 'c'); 27 = @(-2, 'm'); 40 = @(-4, 'm'); 41 = @(-4, 'm'); 42 = @(-4, 'm'); 53 = @(2, 'c') }
for ($y = 0; $y -lt $N; $y++) {
    for ($x = 0; $x -lt $N; $x++) {
        $sx = $x; $tint = $null
        if ($glitch.ContainsKey($y)) { $sx = $x - $glitch[$y][0]; $tint = $glitch[$y][1] }
        if ($sx -lt 0 -or $sx -ge $N) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb(0, 0, 0, 0)); continue }
        $pr = $img[$sx, $y, 0]; $pg = $img[$sx, $y, 1]; $pb = $img[$sx, $y, 2]; $pa = $img[$sx, $y, 3]
        if ($tint -eq 'c' -and $pa -gt 0) { $pr = $pr * 0.7 + 30 * 0.3; $pg = $pg * 0.7 + 215 * 0.3; $pb = $pb * 0.7 + 255 * 0.3 }
        if ($tint -eq 'm' -and $pa -gt 0) { $pr = $pr * 0.7 + 255 * 0.3; $pg = $pg * 0.7 + 40 * 0.3; $pb = $pb * 0.7 + 170 * 0.3 }
        $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb([int]$pa, [int]$pr, [int]$pg, [int]$pb))
    }
}
$bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
"wrote $Out"
