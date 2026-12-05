param([string]$Dir)
# Paints Curtain Call's pixel art (a general kill effect) - a little theatre made of flats, all 16 px to the block:
#   curtaincall_arch      the proscenium (80x72): gold columns, red valance with a scalloped swag, open middle
#   curtaincall_backdrop  painted night (72x56): moon, stars, a town on the hills
#   curtaincall_flats     cut-out trees either side (72x40)
#   curtaincall_curtain   red velvet (32x64), gold fringe
#   curtaincall_floor     the stage boards (80x48)
#   curtaincall_beam / _spot   the spotlight's cone (32x64) and its pool on the floor (32x16), see-through
#   curtaincall_sign      "THE END" on a board, hung on ropes (56x40)
Add-Type -AssemblyName System.Drawing
function New-Canvas([int]$w, [int]$h) {
    $b = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $h; $y++) { for ($x = 0; $x -lt $w; $x++) { $b.SetPixel($x, $y, [Drawing.Color]::Transparent) } }
    return $b
}
function Set-Px($bmp, [int]$x, [int]$y, $c, [int]$a = 255) { if ($x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb($a, [int]$c[0], [int]$c[1], [int]$c[2])) } }
function Test-Px($bmp, [int]$x, [int]$y) { $x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height -and $bmp.GetPixel($x, $y).A -gt 0 }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }
function Mix($a, $b, [double]$k) { @(($a[0] + ($b[0] - $a[0]) * $k), ($a[1] + ($b[1] - $a[1]) * $k), ($a[2] + ($b[2] - $a[2]) * $k)) }
function Add-CutEdge($bmp, $c) {
    $edge = @()
    for ($y = 0; $y -lt $bmp.Height; $y++) { for ($x = 0; $x -lt $bmp.Width; $x++) {
        if (Test-Px $bmp $x $y) { continue }
        if ((Test-Px $bmp ($x + 1) $y) -or (Test-Px $bmp ($x - 1) $y) -or (Test-Px $bmp $x ($y + 1)) -or (Test-Px $bmp $x ($y - 1))) { $edge += , @($x, $y) }
    } }
    foreach ($p in $edge) { Set-Px $bmp $p[0] $p[1] $c }
}
$GOLD = @(236, 190, 60); $GOLD_HI = @(255, 236, 140); $GOLD_LO = @(170, 118, 28); $GOLD_DK = @(110, 70, 16)
$RED = @(176, 26, 38); $RED_HI = @(216, 50, 60); $RED_LO = @(120, 14, 26); $RED_DK = @(80, 8, 18)

# ---------------- the arch
$bmp = New-Canvas 80 72
for ($y = 0; $y -lt 72; $y++) { for ($x = 0; $x -lt 80; $x++) {
    $c = $null
    if ($x -lt 10 -or $x -ge 70) { # columns, fluted
        $cx = if ($x -lt 10) { $x } else { $x - 70 }
        $c = switch ($cx) { 0 { $GOLD_DK } 1 { $GOLD_HI } 9 { $GOLD_DK } 8 { $GOLD_LO } default { if (($cx % 3) -eq 0) { $GOLD_LO } else { $GOLD } } }
        if ($y -ge 66 -or ($y -ge 4 -and $y -le 7)) { $c = if ($y -eq 66 -or $y -eq 4) { $GOLD_HI } else { $GOLD_LO } } # plinth and capital
    } elseif ($y -lt 4) { $c = if ($y -eq 0) { $GOLD_HI } elseif ($y -eq 3) { $GOLD_DK } else { $GOLD } }          # top beam
    elseif ($y -le 15) { # the valance: velvet with gold trim
        $c = if ($y -eq 5 -or $y -eq 14) { $GOLD } elseif ((($x - 10) % 6) -lt 2) { $RED_LO } else { $RED }
    } elseif ($y -le 20) { # scalloped swags along its bottom
        $u = (($x - 10) % 12) + 0.5 - 6; $depth = 20 - 5 * ($u * $u) / 36.0
        if ($y -lt $depth) { $c = if ($y -ge $depth - 1) { $GOLD } else { $RED_LO } }
    }
    if ($c) { Set-Px $bmp $x $y $c }
} }
for ($y = 0; $y -le 3; $y++) { for ($x = 34 + $y; $x -le 45 - $y; $x++) { Set-Px $bmp $x (-$y + 3 - 3) $GOLD } } # (crest base flush with the beam)
foreach ($p in @(39, 0), @(40, 0)) { Set-Px $bmp $p[0] $p[1] $GOLD_HI }
for ($tx = 16; $tx -lt 70; $tx += 12) { Set-Px $bmp $tx 21 $GOLD; Set-Px $bmp $tx 22 $GOLD_LO } # tassels
Save-Png $bmp 'curtaincall_arch'

# ---------------- the backdrop: night, a moon, stars, a town on the hills
$bmp = New-Canvas 72 56; $rnd = New-Object Random 6
for ($y = 0; $y -lt 56; $y++) { for ($x = 0; $x -lt 72; $x++) {
    $c = Mix @(18, 22, 66) @(70, 56, 130) ($y / 55.0)
    if ($rnd.NextDouble() -lt 0.025 -and $y -lt 36) { $c = @(255, 250, 220) }
    Set-Px $bmp $x $y $c
} }
for ($y = 4; $y -le 18; $y++) { for ($x = 48; $x -le 62; $x++) { # a crescent moon
    $d1 = [Math]::Pow($x + 0.5 - 55, 2) + [Math]::Pow($y + 0.5 - 11, 2); $d2 = [Math]::Pow($x + 0.5 - 58, 2) + [Math]::Pow($y + 0.5 - 9, 2)
    if ($d1 -le 42 -and $d2 -gt 34) { Set-Px $bmp $x $y $(if ($d1 -gt 30) { @(236, 220, 150) } else { @(255, 244, 190) }) }
} }
for ($x = 0; $x -lt 72; $x++) { # far hills, then the town's rooftops
    $hill = [int](42 - 4 * [Math]::Sin($x / 72.0 * 2 * [Math]::PI + 1))
    for ($y = $hill; $y -lt 56; $y++) { Set-Px $bmp $x $y @(46, 36, 90) }
}
$hx = 4
while ($hx -lt 68) {
    $w = 5 + $rnd.Next(0, 4); $top = 40 + $rnd.Next(0, 6)
    for ($y = $top; $y -lt 56; $y++) { for ($x = $hx; $x -lt $hx + $w; $x++) { Set-Px $bmp $x $y @(30, 22, 60) } }
    for ($r = 0; $r -lt [int]($w / 2) + 1; $r++) { for ($x = $hx + $r; $x -lt $hx + $w - $r; $x++) { Set-Px $bmp $x ($top - $r) @(30, 22, 60) } } # gable
    if ($rnd.NextDouble() -lt 0.8) { Set-Px $bmp ($hx + 2) ($top + 3) @(255, 214, 110) }
    if ($rnd.NextDouble() -lt 0.5) { Set-Px $bmp ($hx + $w - 2) ($top + 6) @(255, 214, 110) }
    $hx += $w + 1 + $rnd.Next(0, 3)
}
Save-Png $bmp 'curtaincall_backdrop'

# ---------------- the flats: a cut-out pine either side
$bmp = New-Canvas 72 40
foreach ($t in 9, 62) {
    for ($y = 32; $y -lt 40; $y++) { for ($x = $t - 1; $x -le $t + 1; $x++) { Set-Px $bmp $x $y @(90, 60, 40) } }
    for ($tier = 0; $tier -lt 3; $tier++) {
        $ty = 4 + $tier * 9
        for ($r = 0; $r -lt 12; $r++) {
            $half = [int](($r + 2) * (0.55 + $tier * 0.12))
            for ($x = $t - $half; $x -le $t + $half; $x++) { Set-Px $bmp $x ($ty + $r) $(if ($x -gt $t + $half - 2) { @(28, 70, 54) } elseif ($x -lt $t - $half + 2) { @(70, 130, 90) } else { @(40, 96, 70) }) }
        }
    }
}
Add-CutEdge $bmp @(16, 20, 30)
Save-Png $bmp 'curtaincall_flats'

# ---------------- the curtain: velvet folds, a darker top, gold fringe
$bmp = New-Canvas 32 64
for ($y = 0; $y -lt 64; $y++) { for ($x = 0; $x -lt 32; $x++) {
    $f = ($x % 8) / 7.0; $light = 1 - [Math]::Abs($f - 0.4) * 1.8
    $c = if ($light -gt 0.7) { $RED_HI } elseif ($light -gt 0.25) { $RED } elseif ($light -gt -0.2) { $RED_LO } else { $RED_DK }
    if ($y -lt 3) { $c = Mix $c @(0, 0, 0) 0.35 }
    if ($y -ge 59) { $c = if ($y -eq 59) { $GOLD_HI } elseif ((($x + $y) % 2) -eq 0) { $GOLD } else { $GOLD_LO } }
    Set-Px $bmp $x $y $c
} }
Save-Png $bmp 'curtaincall_curtain'

# ---------------- the stage floor: boards running back from the audience
$bmp = New-Canvas 80 48; $rnd = New-Object Random 11
for ($y = 0; $y -lt 48; $y++) { for ($x = 0; $x -lt 80; $x++) {
    $board = [Math]::Floor($x / 8); $tone = @(@(150, 98, 58), @(138, 88, 52), @(160, 106, 64))[$board % 3]
    $c = $tone
    if (($x % 8) -eq 0) { $c = @(92, 56, 32) }
    elseif ((($y + $board * 13) % 24) -eq 0) { $c = @(100, 62, 36) }               # board ends
    elseif ($rnd.NextDouble() -lt 0.06) { $c = Mix $tone @(0, 0, 0) 0.12 }
    if ($y -ge 45) { $c = if ($y -eq 45) { $GOLD_HI } else { $GOLD } }               # the gilded lip
    Set-Px $bmp $x $y $c
} }
Save-Png $bmp 'curtaincall_floor'

# ---------------- the spotlight: a soft cone, and its pool of light
$WARM = @(255, 246, 204)
$bmp = New-Canvas 32 64
for ($y = 0; $y -lt 64; $y++) {
    $half = 3 + 13 * $y / 63.0
    for ($x = 0; $x -lt 32; $x++) {
        $d = [Math]::Abs($x + 0.5 - 16) / $half
        if ($d -lt 1) { Set-Px $bmp $x $y $WARM ([int](20 + 60 * (1 - $d * $d) * (0.5 + 0.5 * $y / 63.0))) }
    }
}
Save-Png $bmp 'curtaincall_beam'
$bmp = New-Canvas 32 16
for ($y = 0; $y -lt 16; $y++) { for ($x = 0; $x -lt 32; $x++) {
    $d = [Math]::Pow(($x + 0.5 - 16) / 16, 2) + [Math]::Pow(($y + 0.5 - 8) / 8, 2)
    if ($d -lt 1) { Set-Px $bmp $x $y $WARM ([int](40 + 110 * (1 - $d))) }
} }
Save-Png $bmp 'curtaincall_spot'

# ---------------- THE END, on a board on two ropes
$FONT = @{
    'T' = @('11111', '00100', '00100', '00100', '00100', '00100', '00100'); 'H' = @('10001', '10001', '10001', '11111', '10001', '10001', '10001')
    'E' = @('11111', '10000', '10000', '11110', '10000', '10000', '11111'); 'N' = @('10001', '11001', '10101', '10011', '10001', '10001', '10001')
    'D' = @('11110', '10001', '10001', '10001', '10001', '10001', '11110')
}
$bmp = New-Canvas 56 40
foreach ($rx in 9, 46) { for ($y = 0; $y -lt 24; $y++) { Set-Px $bmp $rx $y $(if (($y % 3) -eq 0) { @(170, 140, 96) } else { @(214, 186, 136) }) } }
for ($y = 24; $y -lt 40; $y++) { for ($x = 2; $x -lt 54; $x++) {
    $c = @(232, 210, 160)
    if ($y -eq 24 -or $x -eq 2) { $c = @(250, 236, 196) }
    if ($y -eq 39 -or $x -eq 53) { $c = @(150, 112, 64) }
    if ($y -eq 25 -or $y -eq 38 -or $x -eq 3 -or $x -eq 52) { if ($c[0] -eq 232) { $c = $GOLD } }
    Set-Px $bmp $x $y $c
} }
foreach ($p in @(9, 24), @(46, 24)) { Set-Px $bmp $p[0] $p[1] @(120, 120, 130) } # the eyelets
$x0 = 8
foreach ($ch in 'T', 'H', 'E', ' ', 'E', 'N', 'D') {
    if ($ch -ne ' ') {
        $g = $FONT[$ch]
        for ($r = 0; $r -lt 7; $r++) { for ($q = 0; $q -lt 5; $q++) { if ($g[$r][$q] -eq '1') { Set-Px $bmp ($x0 + $q) (28 + $r) $RED_LO } } }
        $x0 += 6
    } else { $x0 += 4 }
}
Save-Png $bmp 'curtaincall_sign'
