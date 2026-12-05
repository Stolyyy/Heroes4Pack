param([string]$Dir)
# Paints the Shattered Ice kill effect's pixel art:
#   shatteredice_side_0..3   the ice block's sides (16x32, translucent), cracking more at each stage
#   shatteredice_top         its top and bottom (16x16)
#   shatteredice_frost       the frost patch spreading over the ground (32x32)
Add-Type -AssemblyName System.Drawing

function Mix($c1, $c2, [double]$k) {
    $k = [Math]::Max(0.0, [Math]::Min(1.0, $k))
    return @(($c1[0] + ($c2[0] - $c1[0]) * $k), ($c1[1] + ($c2[1] - $c1[1]) * $k), ($c1[2] + ($c2[2] - $c1[2]) * $k))
}
function New-Canvas([int]$w, [int]$h) { New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb) }
function Set-Px($bmp, [int]$x, [int]$y, $c, [int]$a) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb($a, [int]$c[0], [int]$c[1], [int]$c[2])) }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }

$ICE_HI = @(196, 236, 255); $ICE = @(150, 208, 248); $ICE_DEEP = @(96, 160, 226)
$RIM = @(226, 246, 255); $STREAK = @(240, 252, 255); $CRACK = @(250, 254, 255); $CRACK_SH = @(70, 120, 190)

# ---------------- the cracks: branches walked out from an impact point, in the order they appear
$SW = 16; $SH = 32
$rnd = New-Object Random 21
$crackOrder = New-Object 'int[,]' $SW, $SH   # 0 = no crack, else the step it appears at
$step = 0
$tips = New-Object System.Collections.ArrayList
foreach ($dv in @(-0.9, 0.5), @(0.8, -0.6), @(0.3, 1.0), @(-0.4, -1.0)) { [void]$tips.Add(@(7.0, 15.0, $dv[0], $dv[1])) }
for ($gen = 0; $gen -lt 26; $gen++) {
    $next = New-Object System.Collections.ArrayList
    foreach ($tp in $tips) {
        $x = $tp[0] + $tp[2]; $y = $tp[1] + $tp[3]
        $ix = [int][Math]::Round($x); $iy = [int][Math]::Round($y)
        if ($ix -lt 1 -or $ix -ge $SW - 1 -or $iy -lt 1 -or $iy -ge $SH - 1) { continue }
        $step++
        if ($crackOrder[$ix, $iy] -eq 0) { $crackOrder[$ix, $iy] = $gen + 1 }
        # wander, and now and then fork
        $dx = $tp[2] + ($rnd.NextDouble() - 0.5) * 0.6; $dy = $tp[3] + ($rnd.NextDouble() - 0.5) * 0.6
        $len = [Math]::Sqrt($dx * $dx + $dy * $dy); $dx /= $len; $dy /= $len
        [void]$next.Add(@($x, $y, $dx, $dy))
        if ($rnd.NextDouble() -lt 0.14 -and $next.Count -lt 9) { [void]$next.Add(@($x, $y, (-$dy * 0.8 + $dx * 0.4), ($dx * 0.8 + $dy * 0.4))) }
    }
    $tips = $next
}
# how far the cracks have spread at each stage (generations)
$StageGen = @(0, 5, 10, 17)

for ($stage = 0; $stage -lt 4; $stage++) {
    $bmp = New-Canvas $SW $SH
    for ($y = 0; $y -lt $SH; $y++) {
        for ($x = 0; $x -lt $SW; $x++) {
            $v = $y / ($SH - 1.0)
            $c = Mix $ICE_HI $ICE ($v * 1.4)
            $c = Mix $c $ICE_DEEP (($v - 0.55) * 2.2)
            $a = 150
            # two diagonal light streaks
            $diag = ($x + $y * 0.5)
            if ([Math]::Abs($diag - 9) -lt 0.8 -or [Math]::Abs($diag - 13.5) -lt 0.5) { $c = Mix $c $STREAK 0.7; $a = 190 }
            # bubbles
            if (($x -eq 11 -and $y -eq 22) -or ($x -eq 4 -and $y -eq 26) -or ($x -eq 12 -and $y -eq 6) -or ($x -eq 3 -and $y -eq 9)) { $c = $STREAK; $a = 210 }
            # rim: brighter edges so the block reads as a block
            if ($x -eq 0 -or $x -eq $SW - 1 -or $y -eq 0 -or $y -eq $SH - 1) { $c = $RIM; $a = 215 }
            # cracks up to this stage, with a dark fringe under them
            $g = $crackOrder[$x, $y]
            if ($g -gt 0 -and $g -le $StageGen[$stage]) { $c = $CRACK; $a = 245 }
            elseif ($stage -gt 0 -and $y -gt 0) {
                $ga = $crackOrder[$x, ($y - 1)]
                if ($ga -gt 0 -and $ga -le $StageGen[$stage] -and $x -gt 0 -and $x -lt $SW - 1 -and $y -lt $SH - 1) { $c = Mix $c $CRACK_SH 0.6; $a = 200 }
            }
            Set-Px $bmp $x $y $c $a
        }
    }
    Save-Png $bmp "shatteredice_side_$stage"
}

# ---------------- top/bottom
$bmp = New-Canvas 16 16
for ($y = 0; $y -lt 16; $y++) { for ($x = 0; $x -lt 16; $x++) {
    $c = Mix $ICE_HI $ICE (($x + $y) / 30.0); $a = 160
    if ($x -eq 0 -or $x -eq 15 -or $y -eq 0 -or $y -eq 15) { $c = $RIM; $a = 215 }
    if ([Math]::Abs($x - $y) -eq 0 -and $x -gt 2 -and $x -lt 9) { $c = $STREAK; $a = 200 }
    Set-Px $bmp $x $y $c $a
} }
Save-Png $bmp 'shatteredice_top'

# ---------------- the frost patch: a rough round of frost with six-armed crystals in it, fading at the edge
$FW = 32; $FC = 15.5
$FROST = @(232, 246, 255); $FROST_B = @(176, 220, 250)
$bmp = New-Canvas $FW $FW; $rnd = New-Object Random 9
$rough = @(); for ($i = 0; $i -lt 24; $i++) { $rough += 0.86 + $rnd.NextDouble() * 0.14 }
for ($y = 0; $y -lt $FW; $y++) { for ($x = 0; $x -lt $FW; $x++) {
    $dx = $x - $FC; $dy = $y - $FC; $d = [Math]::Sqrt($dx * $dx + $dy * $dy) / 15.5
    $u = ([Math]::Atan2($dy, $dx) + [Math]::PI) / (2 * [Math]::PI) * 24
    $i0 = [int][Math]::Floor($u) % 24; $i1 = ($i0 + 1) % 24; $f = $u - [Math]::Floor($u)
    $edge = $rough[$i0] + ($rough[$i1] - $rough[$i0]) * $f
    if ($d -gt $edge) { $bmp.SetPixel($x, $y, [Drawing.Color]::Transparent); continue }
    $c = Mix $FROST $FROST_B ($d / $edge); $a = [int](210 - 120 * [Math]::Pow($d / $edge, 2))
    # six-armed crystal arms from the middle
    $th = [Math]::Atan2($dy, $dx) * 180 / [Math]::PI
    $arm = (($th % 60) + 60) % 60
    $dist = [Math]::Sqrt($dx * $dx + $dy * $dy)
    if (($arm -lt 4 -or $arm -gt 56) -and $dist -gt 1) { $c = $FROST; $a = 235 }
    # little side ticks off the arms
    if ($dist -gt 5 -and ([int]$dist % 4 -eq 0) -and ($arm -gt 8 -and $arm -lt 14 -or $arm -gt 46 -and $arm -lt 52)) { $c = $FROST; $a = 225 }
    if ($rnd.NextDouble() -lt 0.06) { $c = @(255, 255, 255); $a = 240 } # glints
    Set-Px $bmp $x $y $c $a
} }
Save-Png $bmp 'shatteredice_frost'
