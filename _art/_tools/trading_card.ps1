param([string]$Dir)
# Paints Trading Card's pixel art (a general kill effect: they're printed onto a holo card, which is sealed into a pack).
#   tradingcard_front  40x56 card in a 64x64 frame, 8 frames: gold holo border with a rainbow shine sweeping across
#   tradingcard_back   40x56 in 64x64: navy card back, gold border, red oval with a star
#   tradingcard_edge   2x2 cream
#   tradingcard_ko     32x16 red "K.O." rubber stamp
#   tradingcard_pack_front / _back  48x60 in 64x64: purple foil booster pack, gold star, HEROES banner, crimped bottom
#   tradingcard_pack_side  2x2 silver; tradingcard_crimp 16x16 the sealed top
Add-Type -AssemblyName System.Drawing
function New-Canvas([int]$w, [int]$h) {
    $b = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $h; $y++) { for ($x = 0; $x -lt $w; $x++) { $b.SetPixel($x, $y, [Drawing.Color]::Transparent) } }
    return $b
}
function Set-Px($bmp, [int]$x, [int]$y, $c) { if ($x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]$c[0], [int]$c[1], [int]$c[2])) } }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }
function Mix($a, $b, [double]$k) { @(($a[0] + ($b[0] - $a[0]) * $k), ($a[1] + ($b[1] - $a[1]) * $k), ($a[2] + ($b[2] - $a[2]) * $k)) }
function Get-Rainbow([double]$h) { # h 0..1
    $c = [Drawing.Color]::White
    $i = [int][Math]::Floor($h * 6) % 6; $f = $h * 6 - [Math]::Floor($h * 6)
    $q = 1 - $f
    switch ($i) { 0 { @(1, $f, 0) } 1 { @($q, 1, 0) } 2 { @(0, 1, $f) } 3 { @(0, $q, 1) } 4 { @($f, 0, 1) } 5 { @(1, 0, $q) } }
}
$FONT = @{
    'H' = @('101', '101', '111', '101', '101'); 'E' = @('111', '100', '110', '100', '111'); 'R' = @('110', '101', '110', '101', '101')
    'O' = @('111', '101', '101', '101', '111'); 'S' = @('111', '100', '111', '001', '111'); 'K' = @('101', '101', '110', '101', '101')
}
function Add-Glyph($bmp, [string]$ch, [int]$x0, [int]$y0, [int]$px, $c) {
    $g = $FONT[$ch]
    for ($r = 0; $r -lt 5; $r++) { for ($q = 0; $q -lt 3; $q++) { if ($g[$r][$q] -eq '1') {
        for ($a = 0; $a -lt $px; $a++) { for ($b = 0; $b -lt $px; $b++) { Set-Px $bmp ($x0 + $q * $px + $a) ($y0 + $r * $px + $b) $c } } } } }
}

$GOLD = @(236, 190, 60); $GOLD_HI = @(255, 236, 140); $GOLD_LO = @(170, 118, 28); $OUT = @(70, 44, 12)
$CREAM = @(250, 242, 214); $CREAM_LO = @(222, 206, 166)

# ---------------- the front: what each pixel is, then the holo shine painted over per frame
# kind: 0 border, 1 cream panel, 2 art window, 3 outline, 4 star
$W = 40; $H = 56
$base = New-Object 'object[,]' $W, $H; $kind = New-Object 'int[,]' $W, $H
for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
    $k = 0; $c = $GOLD
    if ($x -eq 0 -or $y -eq 0 -or $x -eq $W - 1 -or $y -eq $H - 1) { $k = 3; $c = $OUT }
    elseif ($x -le 2 -or $y -le 2 -or $x -ge $W - 3 -or $y -ge $H - 3) {
        $c = if ($x -eq 1 -or $y -eq 1) { $GOLD_HI } elseif ($x -eq $W - 2 -or $y -eq $H - 2) { $GOLD_LO } else { $GOLD }
    }
    elseif ($y -ge 3 -and $y -le 9) { $k = 1; $c = if ($y -eq 9) { $CREAM_LO } else { $CREAM } }          # name bar
    elseif ($y -ge 11 -and $y -le 33 -and $x -ge 4 -and $x -le 35) {                                       # art window
        if ($x -eq 4 -or $x -eq 35 -or $y -eq 11 -or $y -eq 33) { $k = 3; $c = $GOLD_LO }
        else {
            $k = 2
            $dx = $x - 19.5; $dy = $y - 22
            $ang = [Math]::Atan2($dy, $dx); $ray = ([Math]::Floor(($ang + [Math]::PI) / (2 * [Math]::PI) * 16) % 2) -eq 0
            $d = [Math]::Min(1.0, [Math]::Sqrt($dx * $dx + $dy * $dy) / 18)
            $c = Mix @(120, 200, 255) @(70, 60, 170) $d
            if ($ray) { $c = Mix $c @(255, 255, 255) 0.18 }
        }
    }
    elseif ($y -ge 35 -and $y -le 51 -and $x -ge 4 -and $x -le 35) {                                       # info box
        $k = 1; $c = $CREAM
        if ($x -eq 4 -or $y -eq 35) { $c = $CREAM_LO }
        if (($y -eq 45 -or $y -eq 48) -and $x -ge 7 -and $x -le 24) { $c = $CREAM_LO }
    }
    $base[$x, $y] = $c; $kind[$x, $y] = $k
} }
foreach ($sx in 26, 30, 34) { # three rarity stars, bottom right of the info box
    foreach ($p in @(0, -1), @(-1, 0), @(0, 0), @(1, 0), @(0, 1)) { $base[($sx + $p[0] - 1), (49 + $p[1])] = $GOLD; $kind[($sx + $p[0] - 1), (49 + $p[1])] = 4 }
    $base[($sx - 1), 49] = $GOLD_HI
}
$FRAMES = 8
$bmp = New-Canvas 64 (64 * $FRAMES)
for ($f = 0; $f -lt $FRAMES; $f++) {
    $centre = -14 + $f * 15   # where the shine's diagonal band is (along x + y)
    for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
        $c = $base[$x, $y]; $k = $kind[$x, $y]
        $t = ($x + $y) - $centre
        if ($k -ne 1 -and $k -ne 3 -and [Math]::Abs($t) -lt 9) {
            $rb = Get-Rainbow ((($x + $y) / 40.0) % 1.0)
            $s = (1 - [Math]::Abs($t) / 9.0) * ($(if ($k -eq 2) { 0.45 } else { 0.6 }))
            $c = Mix $c @((150 + 105 * $rb[0]), (150 + 105 * $rb[1]), (150 + 105 * $rb[2])) $s
        }
        Set-Px $bmp $x ($y + 64 * $f) $c
    } }
}
Save-Png $bmp 'tradingcard_front'
[IO.File]::WriteAllText("$Dir\tradingcard_front.png.mcmeta", '{"animation":{"frametime":2}}', (New-Object Text.UTF8Encoding $false))

# ---------------- the back
$bmp = New-Canvas 64 64
for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
    $c = if ((($x + $y) % 6) -lt 3) { @(34, 46, 120) } else { @(28, 38, 104) }
    if ($x -le 2 -or $y -le 2 -or $x -ge $W - 3 -or $y -ge $H - 3) { $c = if ($x -eq 1 -or $y -eq 1) { $GOLD_HI } else { $GOLD } }
    if ($x -eq 0 -or $y -eq 0 -or $x -eq $W - 1 -or $y -eq $H - 1) { $c = $OUT }
    $e = [Math]::Pow(($x - 19.5) / 13.5, 2) + [Math]::Pow(($y - 27.5) / 19, 2)
    if ($e -lt 1.0) {
        $c = if ($e -gt 0.8) { $GOLD } else { @(196, 36, 40) }
    }
    Set-Px $bmp $x $y $c
} }
# a white star in the oval
for ($y = 17; $y -le 38; $y++) { for ($x = 10; $x -le 29; $x++) {
    $dx = $x - 19.5; $dy = $y - 27.5; $r = [Math]::Sqrt($dx * $dx + $dy * $dy); $a = [Math]::Atan2($dy, $dx) + [Math]::PI / 2
    $lim = 4 + 5 * [Math]::Pow([Math]::Abs([Math]::Cos(2.5 * $a)), 3)
    if ($r -lt $lim) { Set-Px $bmp $x $y $(if ($dx + $dy -lt -2) { @(255, 255, 255) } else { @(236, 230, 240) }) }
} }
Save-Png $bmp 'tradingcard_back'

$bmp = New-Canvas 2 2; foreach ($p in @(0, 0), @(1, 0), @(0, 1), @(1, 1)) { Set-Px $bmp $p[0] $p[1] $CREAM }; Save-Png $bmp 'tradingcard_edge'
$bmp = New-Canvas 2 2; foreach ($p in @(0, 0), @(1, 0), @(0, 1), @(1, 1)) { Set-Px $bmp $p[0] $p[1] @(196, 200, 212) }; Save-Png $bmp 'tradingcard_pack_side'

# ---------------- the K.O. stamp
$RED = @(214, 32, 36); $rnd = New-Object Random 3
$bmp = New-Canvas 32 16
for ($x = 0; $x -lt 32; $x++) { if ($x -gt 0 -and $x -lt 31) { Set-Px $bmp $x 0 $RED; Set-Px $bmp $x 15 $RED } }
for ($y = 1; $y -lt 15; $y++) { Set-Px $bmp 0 $y $RED; Set-Px $bmp 31 $y $RED }
Add-Glyph $bmp 'K' 4 3 2 $RED
foreach ($p in @(11, 11), @(12, 11), @(11, 12), @(12, 12)) { Set-Px $bmp $p[0] $p[1] $RED }
Add-Glyph $bmp 'O' 15 3 2 $RED
foreach ($p in @(22, 11), @(23, 11), @(22, 12), @(23, 12)) { Set-Px $bmp $p[0] $p[1] $RED }
for ($y = 0; $y -lt 16; $y++) { for ($x = 0; $x -lt 32; $x++) { if ($rnd.NextDouble() -lt 0.04) { $bmp.SetPixel($x, $y, [Drawing.Color]::Transparent) } } } # worn ink
Save-Png $bmp 'tradingcard_ko'

# ---------------- the booster pack, front and back (48x60): purple foil, a glossy streak, crimped bottom
function New-Pack([bool]$front) {
    $b = New-Canvas 64 64
    for ($y = 0; $y -lt 60; $y++) { for ($x = 0; $x -lt 48; $x++) {
        $k = $y / 59.0
        $c = Mix @(150, 50, 200) @(70, 20, 120) $k
        if ([Math]::Abs(($x - $y * 0.5) - 6) -lt 3) { $c = Mix $c @(255, 255, 255) 0.35 }        # glossy streak
        if ($x -eq 0 -or $x -eq 47) { $c = Mix $c @(0, 0, 0) 0.3 }
        if ($y -ge 55) { $c = if (($x % 2) -eq 0) { @(210, 214, 226) } else { @(160, 166, 182) } } # crimp
        Set-Px $b $x $y $c
    } }
    if ($front) {
        # a gold star
        for ($y = 8; $y -le 36; $y++) { for ($x = 8; $x -le 40; $x++) {
            $dx = $x - 23.5; $dy = $y - 22; $r = [Math]::Sqrt($dx * $dx + $dy * $dy); $a = [Math]::Atan2($dy, $dx) + [Math]::PI / 2
            $lim = 7 + 8 * [Math]::Pow([Math]::Abs([Math]::Cos(2.5 * $a)), 3)
            if ($r -lt $lim) { Set-Px $b $x $y $(if ($r -gt $lim - 1.2) { $GOLD_LO } elseif ($dx + $dy -lt -3) { $GOLD_HI } else { $GOLD }) }
        } }
        # the HEROES banner
        for ($y = 40; $y -le 49; $y++) { for ($x = 4; $x -le 43; $x++) { Set-Px $b $x $y $(if ($y -eq 40 -or $y -eq 49) { @(140, 16, 20) } else { @(206, 34, 40) }) } }
        $i = 0; foreach ($ch in 'H', 'E', 'R', 'O', 'E', 'S') { Add-Glyph $b $ch (12 + $i * 4) 42 1 @(255, 255, 255); $i++ }
    } else {
        for ($x = 6; $x -le 20; $x++) { $bar = (($x * 7) % 5) -lt 2; for ($y = 44; $y -le 51; $y++) { Set-Px $b $x $y $(if ($bar) { @(20, 20, 20) } else { @(250, 250, 250) }) } }
    }
    return $b
}
Save-Png (New-Pack $true) 'tradingcard_pack_front'
Save-Png (New-Pack $false) 'tradingcard_pack_back'
$bmp = New-Canvas 16 16
for ($y = 0; $y -lt 16; $y++) { for ($x = 0; $x -lt 16; $x++) { Set-Px $bmp $x $y $(if (($x % 2) -eq 0) { @(214, 218, 230) } else { @(160, 166, 182) }) } }
Save-Png $bmp 'tradingcard_crimp'
