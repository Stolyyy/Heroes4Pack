param([string]$Dir)
# Paints Wanted Poster's pixel art (a general kill effect), all 16 px to the block:
#   wanted_poster      40x52 aged paper: WANTED, a portrait box, REWARD (their name and the bounty are text on it)
#   wanted_hole        8x8 a bullet hole            wanted_caught   40x14 red CAUGHT stamp
#   wanted_post        8x64 the wooden post         wanted_tumbleweed  16x16
#   wanted_mesas       96x24 far-off mesas          wanted_cacti       80x28 saguaros and rocks
Add-Type -AssemblyName System.Drawing
function New-Canvas([int]$w, [int]$h) {
    $b = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $h; $y++) { for ($x = 0; $x -lt $w; $x++) { $b.SetPixel($x, $y, [Drawing.Color]::Transparent) } }
    return $b
}
function Set-Px($bmp, [int]$x, [int]$y, $c) { if ($x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]$c[0], [int]$c[1], [int]$c[2])) } }
function Clear-Px($bmp, [int]$x, [int]$y) { if ($x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height) { $bmp.SetPixel($x, $y, [Drawing.Color]::Transparent) } }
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
$BIG = @{ # 5x7
    'W' = @('10001', '10001', '10001', '10101', '10101', '11011', '10001'); 'A' = @('01110', '10001', '10001', '11111', '10001', '10001', '10001')
    'N' = @('10001', '11001', '10101', '10011', '10001', '10001', '10001'); 'T' = @('11111', '00100', '00100', '00100', '00100', '00100', '00100')
    'E' = @('11111', '10000', '10000', '11110', '10000', '10000', '11111'); 'D' = @('11110', '10001', '10001', '10001', '10001', '10001', '11110')
    'C' = @('01111', '10000', '10000', '10000', '10000', '10000', '01111'); 'U' = @('10001', '10001', '10001', '10001', '10001', '10001', '01110')
    'G' = @('01111', '10000', '10000', '10011', '10001', '10001', '01111'); 'H' = @('10001', '10001', '10001', '11111', '10001', '10001', '10001')
}
$SMALL = @{ # 3x5
    'R' = @('110', '101', '110', '101', '101'); 'E' = @('111', '100', '110', '100', '111'); 'W' = @('101', '101', '101', '111', '101')
    'A' = @('010', '101', '111', '101', '101'); 'D' = @('110', '101', '101', '101', '110')
}
function Add-Word($bmp, [string]$word, $font, [int]$gw, [int]$x0, [int]$y0, $c) {
    $x = $x0
    foreach ($ch in $word.ToCharArray()) {
        $g = $font["$ch"]
        for ($r = 0; $r -lt $g.Count; $r++) { for ($q = 0; $q -lt $gw; $q++) { if ($g[$r][$q] -eq '1') { Set-Px $bmp ($x + $q) ($y0 + $r) $c } } }
        $x += $gw + 1
    }
}

# ---------------- the poster
$INK = @(64, 38, 24); $PAPER = @(228, 206, 158); $PAPER_DK = @(196, 166, 114)
$bmp = New-Canvas 40 52; $rnd = New-Object Random 13
for ($y = 0; $y -lt 52; $y++) { for ($x = 0; $x -lt 40; $x++) {
    $e = [Math]::Min([Math]::Min($x, 39 - $x), [Math]::Min($y, 51 - $y))
    $c = Mix $PAPER_DK $PAPER ([Math]::Min(1.0, $e / 4.0))                        # aged edges
    if ($rnd.NextDouble() -lt 0.07) { $c = Mix $c @(150, 116, 70) 0.25 }            # flecks
    Set-Px $bmp $x $y $c
} }
foreach ($s in @(30, 44, 4), @(7, 46, 3)) { # a couple of stains
    for ($y = $s[1] - $s[2]; $y -le $s[1] + $s[2]; $y++) { for ($x = $s[0] - $s[2]; $x -le $s[0] + $s[2]; $x++) {
        $d = [Math]::Sqrt([Math]::Pow($x - $s[0], 2) + [Math]::Pow($y - $s[1], 2))
        if ([Math]::Abs($d - $s[2] + 0.5) -lt 0.6) { Set-Px $bmp $x $y (Mix $PAPER_DK @(150, 116, 70) 0.3) }
    } }
}
Add-Word $bmp 'WANTED' $BIG 5 2 3 $INK
for ($x = 4; $x -le 35; $x++) { Set-Px $bmp $x 11 $INK }                            # rule under the header
for ($y = 13; $y -le 34; $y++) { for ($x = 8; $x -le 31; $x++) {                    # the portrait box
    $c = if ($x -eq 8 -or $x -eq 31 -or $y -eq 13 -or $y -eq 34) { $INK } else { Mix $PAPER @(170, 140, 96) 0.35 }
    Set-Px $bmp $x $y $c
} }
Add-Word $bmp 'REWARD' $SMALL 3 9 41 $INK
foreach ($n in @(2, 2), @(37, 2)) { Set-Px $bmp $n[0] $n[1] @(90, 90, 100); Set-Px $bmp ($n[0] + 1) $n[1] @(150, 150, 160) } # nails
foreach ($p in @(39, 51), @(38, 51), @(39, 50), @(37, 51), @(39, 49), @(38, 50), @(0, 51), @(0, 50), @(1, 51)) { Clear-Px $bmp $p[0] $p[1] } # torn corners
Save-Png $bmp 'wanted_poster'

# ---------------- a bullet hole
$bmp = New-Canvas 8 8
foreach ($p in @(3, 3), @(4, 3), @(3, 4), @(4, 4)) { Set-Px $bmp $p[0] $p[1] @(16, 10, 8) }
foreach ($p in @(2, 3), @(2, 4), @(5, 3), @(5, 4), @(3, 2), @(4, 2), @(3, 5), @(4, 5)) { Set-Px $bmp $p[0] $p[1] @(80, 50, 30) }
foreach ($p in @(1, 2), @(6, 5), @(5, 1), @(2, 6), @(6, 2)) { Set-Px $bmp $p[0] $p[1] @(150, 116, 70) }
Save-Png $bmp 'wanted_hole'

# ---------------- CAUGHT, in red ink
$RED = @(200, 30, 34); $rnd = New-Object Random 17
$bmp = New-Canvas 40 14
for ($x = 1; $x -le 38; $x++) { Set-Px $bmp $x 0 $RED; Set-Px $bmp $x 13 $RED }
for ($y = 1; $y -le 12; $y++) { Set-Px $bmp 0 $y $RED; Set-Px $bmp 39 $y $RED }
Add-Word $bmp 'CAUGHT' $BIG 5 3 3 $RED
for ($y = 0; $y -lt 14; $y++) { for ($x = 0; $x -lt 40; $x++) { if ($rnd.NextDouble() -lt 0.05) { Clear-Px $bmp $x $y } } }
Save-Png $bmp 'wanted_caught'

# ---------------- the post
$bmp = New-Canvas 8 64
for ($y = 0; $y -lt 64; $y++) { for ($x = 0; $x -lt 8; $x++) {
    $c = switch ($x) { 0 { @(150, 104, 62) } 7 { @(84, 54, 32) } 6 { @(104, 70, 42) } default { @(126, 86, 52) } }
    if ((($y * 3 + $x * 7) % 17) -eq 0) { $c = @(96, 62, 36) }                     # grain
    if ($y -eq 0) { $c = @(170, 124, 80) }
    Set-Px $bmp $x $y $c
} }
Save-Png $bmp 'wanted_post'

# ---------------- tumbleweed: a scribbled ball of twigs
$bmp = New-Canvas 16 16; $rnd = New-Object Random 21
for ($i = 0; $i -lt 26; $i++) {
    $a = $rnd.NextDouble() * [Math]::PI * 2; $b = $a + 1.2 + $rnd.NextDouble() * 2; $r0 = 2 + $rnd.NextDouble() * 4.5
    for ($s = 0; $s -le 20; $s++) {
        $t = $a + ($b - $a) * $s / 20.0; $r = $r0 + $rnd.NextDouble() * 1.2
        Set-Px $bmp ([int](7.5 + [Math]::Cos($t) * $r)) ([int](7.5 + [Math]::Sin($t) * $r)) $(if ($i % 3 -eq 0) { @(120, 84, 44) } else { @(168, 124, 70) })
    }
}
for ($i = 0; $i -lt 10; $i++) { $x = 4 + $rnd.Next(0, 8); $y = 4 + $rnd.Next(0, 8); Set-Px $bmp $x $y @(140, 100, 56) }
Save-Png $bmp 'wanted_tumbleweed'

# ---------------- far mesas (96x24): flat-topped, dusty, fading
$bmp = New-Canvas 96 24
$tops = @(@(0, 22, 8), @(18, 40, 4), @(46, 58, 11), @(64, 90, 6))
foreach ($m in $tops) { for ($x = $m[0]; $x -le $m[1]; $x++) {
    $slope = [Math]::Min($x - $m[0], $m[1] - $x)
    $top = $m[2] + [Math]::Max(0, 4 - $slope)
    for ($y = $top; $y -lt 24; $y++) {
        $c = Mix @(196, 112, 84) @(150, 80, 80) (($y - $top) / 14.0)
        if ((($y - $top) % 5) -eq 2) { $c = Mix $c @(120, 60, 64) 0.3 }               # rock strata
        Set-Px $bmp $x $y $c
    }
} }
for ($x = 0; $x -lt 96; $x++) { for ($y = 21; $y -lt 24; $y++) { Set-Px $bmp $x $y @(170, 100, 76) } }
Add-CutEdge $bmp @(90, 46, 50)
Save-Png $bmp 'wanted_mesas'

# ---------------- saguaros and rocks (80x28)
$bmp = New-Canvas 80 28
$GREEN = @(84, 150, 82); $GREEN_LO = @(52, 110, 64); $GREEN_HI = @(130, 190, 110)
function Add-Saguaro($bmp, [int]$cx, [int]$top, [int]$armL, [int]$armR) {
    for ($y = $top; $y -lt 28; $y++) { for ($x = $cx - 2; $x -le $cx + 2; $x++) { Set-Px $bmp $x $y $(if ($x -eq $cx - 2) { $GREEN_HI } elseif ($x -eq $cx + 2) { $GREEN_LO } else { $GREEN }) } }
    foreach ($arm in @(-1, $armL), @(1, $armR)) {
        $side = $arm[0]; $ay = $arm[1]; if ($ay -lt 0) { continue }
        for ($x = 3; $x -le 6; $x++) { Set-Px $bmp ($cx + $side * $x) $ay $GREEN; Set-Px $bmp ($cx + $side * $x) ($ay + 1) $GREEN_LO }
        for ($y = $ay - 6; $y -le $ay; $y++) { for ($x = 5; $x -le 7; $x++) { Set-Px $bmp ($cx + $side * $x) $y $(if ($x -eq 5) { $GREEN_HI } else { $GREEN }) } }
    }
    for ($y = $top + 2; $y -lt 28; $y += 3) { Set-Px $bmp $cx $y $GREEN_LO }       # ribs
}
Add-Saguaro $bmp 10 4 14 10
Add-Saguaro $bmp 68 7 -1 15
foreach ($r in @(30, 25, 5), @(50, 26, 4), @(40, 27, 3)) { for ($y = $r[1] - 2; $y -lt 28; $y++) { for ($x = $r[0] - $r[2]; $x -le $r[0] + $r[2]; $x++) { Set-Px $bmp $x $y $(if ($y -eq $r[1] - 2) { @(190, 150, 110) } else { @(156, 116, 84) }) } } }
Add-CutEdge $bmp @(40, 50, 30)
Save-Png $bmp 'wanted_cacti'
