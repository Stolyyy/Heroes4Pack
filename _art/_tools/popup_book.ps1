param([string]$Dir)
# Paints Pop-Up Book's pixel art (a general kill effect), all at 16 px to the block so every layer's pixels match:
#   popupbook_sky / _castle / _trees / _fence / _grass   the pop-up layers, back to front, cut-paper edged
#   popupbook_cover   red leather with a gold border and star      popupbook_page   a printed page
#   popupbook_edge    the page stack's edge
#   popupbook_doll_outline / _shirt / _pants / _boots   them, as a paper doll (the parts are grey: the model tints
#                                                       them with their own armour colours)
Add-Type -AssemblyName System.Drawing
function New-Canvas([int]$w, [int]$h) {
    $b = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $h; $y++) { for ($x = 0; $x -lt $w; $x++) { $b.SetPixel($x, $y, [Drawing.Color]::Transparent) } }
    return $b
}
function Set-Px($bmp, [int]$x, [int]$y, $c) { if ($x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]$c[0], [int]$c[1], [int]$c[2])) } }
function Test-Px($bmp, [int]$x, [int]$y) { $x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height -and $bmp.GetPixel($x, $y).A -gt 0 }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }
function Mix($a, $b, [double]$k) { @(($a[0] + ($b[0] - $a[0]) * $k), ($a[1] + ($b[1] - $a[1]) * $k), ($a[2] + ($b[2] - $a[2]) * $k)) }
function Add-Disc($bmp, [double]$cx, [double]$cy, [double]$r, $c, $shade) { # a filled circle, shaded down-right
    for ($y = [int]($cy - $r - 1); $y -le [int]($cy + $r + 1); $y++) { for ($x = [int]($cx - $r - 1); $x -le [int]($cx + $r + 1); $x++) {
        $dx = $x + 0.5 - $cx; $dy = $y + 0.5 - $cy
        if ($dx * $dx + $dy * $dy -le $r * $r) { Set-Px $bmp $x $y $(if ($shade -and ($dx + $dy) -gt $r * 0.6) { $shade } else { $c }) }
    } }
}
# The cut-paper edge: a 1px dark line round everything solid.
function Add-CutEdge($bmp, $c) {
    $w = $bmp.Width; $h = $bmp.Height; $edge = @()
    for ($y = 0; $y -lt $h; $y++) { for ($x = 0; $x -lt $w; $x++) {
        if (Test-Px $bmp $x $y) { continue }
        if ((Test-Px $bmp ($x + 1) $y) -or (Test-Px $bmp ($x - 1) $y) -or (Test-Px $bmp $x ($y + 1)) -or (Test-Px $bmp $x ($y - 1))) { $edge += , @($x, $y) }
    } }
    foreach ($p in $edge) { Set-Px $bmp $p[0] $p[1] $c }
}
$INK = @(60, 44, 40)

# ---------------- sky (64x48): a rounded-top panel, sky fading down, the sun, three clouds
$bmp = New-Canvas 64 48
for ($y = 1; $y -lt 48; $y++) { for ($x = 1; $x -lt 63; $x++) {
    $r = 9; $inside = $true
    foreach ($cx in ($r + 1), (62 - $r)) { if ($y -lt $r + 1 -and [Math]::Abs($x + 0.5 - $cx) -gt 0 -and (($x -lt $r + 1 -and $cx -lt 32) -or ($x -gt 62 - $r -and $cx -gt 32))) {
        $dx = $x + 0.5 - $cx; $dy = $y + 0.5 - ($r + 1); if ($dx * $dx + $dy * $dy -gt $r * $r) { $inside = $false } } }
    if (-not $inside) { continue }
    $k = $y / 47.0
    $c = Mix @(84, 146, 228) @(196, 228, 255) $k
    if (($y % 6) -eq 0 -and $k -gt 0.3) { $c = Mix $c @(255, 255, 255) 0.12 } # painted bands
    Set-Px $bmp $x $y $c
} }
for ($a = 0; $a -lt 8; $a++) { # sun rays
    $ang = $a * [Math]::PI / 4
    for ($d = 6; $d -le 9; $d++) { Set-Px $bmp ([int](48 + [Math]::Cos($ang) * $d)) ([int](13 + [Math]::Sin($ang) * $d)) @(255, 214, 80) }
}
Add-Disc $bmp 48 13 5 @(255, 224, 96) @(250, 186, 50)
foreach ($cl in @(14, 16), @(30, 9), @(38, 27)) {
    $cx = $cl[0]; $cy = $cl[1]
    Add-Disc $bmp ($cx - 4) ($cy + 1) 3.2 @(255, 255, 255) @(220, 230, 245)
    Add-Disc $bmp $cx ($cy - 1) 4.2 @(255, 255, 255) @(220, 230, 245)
    Add-Disc $bmp ($cx + 5) ($cy + 1) 3.4 @(255, 255, 255) @(220, 230, 245)
    for ($x = $cx - 7; $x -le $cx + 8; $x++) { Set-Px $bmp $x ($cy + 3) @(220, 230, 245) }
}
Add-CutEdge $bmp $INK
Save-Png $bmp 'popupbook_sky'

# ---------------- castle on a hill (64x40)
$bmp = New-Canvas 64 40
for ($x = 0; $x -lt 64; $x++) {
    $top = [int](27 - 7 * [Math]::Sin(($x + 4) / 64.0 * [Math]::PI))
    for ($y = $top; $y -lt 40; $y++) { Set-Px $bmp $x $y $(if ($y -lt $top + 2) { @(150, 214, 104) } else { Mix @(104, 186, 80) @(70, 140, 60) (($y - $top) / 18.0) }) }
}
$WALL = @(196, 196, 214); $WALL_LO = @(150, 150, 176); $ROOF = @(214, 60, 64)
for ($y = 14; $y -le 22; $y++) { for ($x = 24; $x -le 40; $x++) { Set-Px $bmp $x $y $(if ($x -ge 38) { $WALL_LO } else { $WALL }) } } # keep
for ($x = 24; $x -le 40; $x += 2) { Set-Px $bmp $x 13 $WALL }
foreach ($t in 21, 41) { # towers
    for ($y = 9; $y -le 22; $y++) { for ($x = $t; $x -le $t + 3; $x++) { Set-Px $bmp $x $y $(if ($x -eq $t + 3) { $WALL_LO } else { $WALL }) } }
    for ($r = 0; $r -le 4; $r++) { for ($x = $t + 2 - $r; $x -le $t + 1 + $r; $x++) { Set-Px $bmp $x (4 + $r) $ROOF } } # cone
}
for ($y = 4; $y -le 12; $y++) { for ($x = 30; $x -le 34; $x++) { Set-Px $bmp $x $y $(if ($x -eq 34) { $WALL_LO } else { $WALL }) } } # middle tower
for ($r = 0; $r -le 4; $r++) { for ($x = 32 - $r; $x -le 32 + $r; $x++) { Set-Px $bmp $x ($r - 1) $ROOF } }
Set-Px $bmp 32 0 @(255, 214, 80)
for ($y = 18; $y -le 22; $y++) { for ($x = 31; $x -le 33; $x++) { Set-Px $bmp $x $y @(90, 60, 50) } } # door
foreach ($wx in 26, 37, 22, 42) { Set-Px $bmp $wx 16 @(70, 70, 110); Set-Px $bmp $wx 11 @(70, 70, 110) }
Add-CutEdge $bmp $INK
Save-Png $bmp 'popupbook_castle'

# ---------------- trees (64x28): round trees either side, low bushes between
$bmp = New-Canvas 64 28
foreach ($t in @(7, 9, 7.5), @(21, 12, 6), @(45, 12, 6), @(57, 9, 7.5)) {
    $cx = $t[0]; $cy = $t[1]; $r = $t[2]
    for ($y = [int]$cy; $y -lt 28; $y++) { for ($x = [int]$cx - 1; $x -le [int]$cx; $x++) { Set-Px $bmp $x $y @(120, 80, 50) } }
    Add-Disc $bmp $cx $cy $r @(84, 170, 72) @(56, 130, 56)
    Add-Disc $bmp ($cx - $r * 0.35) ($cy - $r * 0.35) ($r * 0.35) @(120, 200, 96) $null
}
foreach ($bx in 30, 36) { Add-Disc $bmp $bx 24 4.5 @(72, 156, 64) @(52, 120, 50) }
Add-CutEdge $bmp $INK
Save-Png $bmp 'popupbook_trees'

# ---------------- picket fence with flowers (64x14)
$bmp = New-Canvas 64 14
for ($x = 0; $x -lt 64; $x++) { foreach ($ry in 5, 9) { Set-Px $bmp $x $ry @(236, 232, 222) } }
for ($px = 1; $px -lt 64; $px += 6) {
    for ($y = 2; $y -lt 14; $y++) { for ($x = $px; $x -le $px + 2; $x++) { Set-Px $bmp $x $y $(if ($x -eq $px + 2) { @(210, 204, 192) } else { @(250, 248, 240) }) } }
    Set-Px $bmp ($px + 1) 1 @(250, 248, 240)
}
$rnd = New-Object Random 5
for ($fx = 2; $fx -lt 64; $fx += 5) {
    $fy = 10 + $rnd.Next(0, 2); $col = @(@(236, 70, 90), @(255, 210, 60), @(170, 110, 230))[$rnd.Next(0, 3)]
    for ($y = $fy + 1; $y -lt 14; $y++) { Set-Px $bmp $fx $y @(70, 150, 60) }
    Set-Px $bmp $fx $fy $col; Set-Px $bmp ($fx - 1) $fy $col; Set-Px $bmp ($fx + 1) $fy $col; Set-Px $bmp $fx ($fy - 1) $col
}
Add-CutEdge $bmp $INK
Save-Png $bmp 'popupbook_fence'

# ---------------- grass and mushrooms along the front (64x8)
$bmp = New-Canvas 64 8
for ($x = 0; $x -lt 64; $x++) {
    $h = 3 + (($x * 7) % 4) - $(if (($x % 3) -eq 0) { 0 } else { 1 })
    for ($y = 8 - $h; $y -lt 8; $y++) { Set-Px $bmp $x $y $(if ($y -eq 8 - $h) { @(150, 214, 104) } else { @(96, 176, 74) }) }
}
foreach ($m in 12, 40, 55) {
    for ($y = 5; $y -lt 8; $y++) { Set-Px $bmp $m $y @(240, 232, 214) }
    for ($x = $m - 2; $x -le $m + 2; $x++) { Set-Px $bmp $x 4 @(214, 50, 50) }; for ($x = $m - 1; $x -le $m + 1; $x++) { Set-Px $bmp $x 3 @(214, 50, 50) }
    Set-Px $bmp ($m - 1) 3 @(255, 255, 255)
}
Add-CutEdge $bmp $INK
Save-Png $bmp 'popupbook_grass'

# ---------------- the book: cover, page, edge
$bmp = New-Canvas 64 40; $rnd = New-Object Random 2
$GOLD = @(236, 190, 60)
for ($y = 0; $y -lt 40; $y++) { for ($x = 0; $x -lt 64; $x++) {
    $c = @(146, 30, 40); if ($rnd.NextDouble() -lt 0.12) { $c = @(130, 24, 34) }
    if (($x -eq 3 -or $x -eq 60) -and $y -ge 3 -and $y -le 36) { $c = $GOLD }
    if (($y -eq 3 -or $y -eq 36) -and $x -ge 3 -and $x -le 60) { $c = $GOLD }
    if ($x -eq 0 -or $y -eq 0 -or $x -eq 63 -or $y -eq 39) { $c = @(100, 16, 24) }
    Set-Px $bmp $x $y $c
} }
for ($y = 12; $y -le 28; $y++) { for ($x = 22; $x -le 41; $x++) { # a gold star
    $dx = $x + 0.5 - 32; $dy = $y + 0.5 - 20.5; $r = [Math]::Sqrt($dx * $dx + $dy * $dy); $a = [Math]::Atan2($dy, $dx) + [Math]::PI / 2
    if ($r -lt 3.5 + 4.5 * [Math]::Pow([Math]::Abs([Math]::Cos(2.5 * $a)), 3)) { Set-Px $bmp $x $y $(if ($dx + $dy -lt -1) { @(255, 236, 140) } else { $GOLD }) }
} }
Save-Png $bmp 'popupbook_cover'

$bmp = New-Canvas 64 40; $rnd = New-Object Random 8
for ($y = 0; $y -lt 40; $y++) { for ($x = 0; $x -lt 64; $x++) { Set-Px $bmp $x $y $(if ($y -lt 3) { @(226, 214, 186) } else { @(246, 238, 214) }) } }
for ($ly = 7; $ly -le 34; $ly += 4) { # printed lines of text, in words
    $x = 6; while ($x -lt 58) { $len = $rnd.Next(3, 9); for ($i = 0; $i -lt $len -and $x -lt 58; $i++) { Set-Px $bmp $x $ly @(196, 186, 166); $x++ }; $x += 2 }
}
Save-Png $bmp 'popupbook_page'

$bmp = New-Canvas 16 16
for ($y = 0; $y -lt 16; $y++) { for ($x = 0; $x -lt 16; $x++) { Set-Px $bmp $x $y $(if (($y % 2) -eq 0) { @(244, 236, 212) } else { @(214, 204, 178) }) } }
Save-Png $bmp 'popupbook_edge'

# ---------------- the paper doll (16x24): shirt with sleeves, trousers, boots - grey, for tinting
$parts = @{ shirt = @(); pants = @(); boots = @() }
for ($y = 0; $y -le 9; $y++) { for ($x = 5; $x -le 10; $x++) { $parts.shirt += , @($x, $y) } }        # torso
for ($y = 0; $y -le 9; $y++) { foreach ($x in 3, 4, 11, 12) { if ($y -ge 1 -or $x -eq 4 -or $x -eq 11) { $parts.shirt += , @($x, $y) } } } # arms
for ($y = 10; $y -le 11; $y++) { for ($x = 5; $x -le 10; $x++) { $parts.pants += , @($x, $y) } }
for ($y = 12; $y -le 19; $y++) { foreach ($x in 5, 6, 7, 8, 9, 10) { $parts.pants += , @($x, $y) } }
for ($y = 20; $y -le 23; $y++) { foreach ($x in 4, 5, 6, 7, 8, 9, 10, 11) { $parts.boots += , @($x, $y) } }
$all = New-Canvas 16 24
foreach ($name in 'shirt', 'pants', 'boots') {
    $bmp = New-Canvas 16 24
    foreach ($p in $parts[$name]) {
        $x = $p[0]; $y = $p[1]
        $v = 220
        if ($x -eq 3 -or $x -eq 5 -or $y -eq 0 -or $y -eq 10 -or $y -eq 20) { $v = 255 }      # lit edges
        if ($x -eq 12 -or $x -eq 10 -or $x -eq 11 -and $name -eq 'boots' -or $y -eq 9 -or $y -eq 19 -or $y -eq 23) { $v = 176 }
        if ($name -eq 'pants' -and $y -ge 12 -and ($x -eq 7 -or $x -eq 8)) { $v = $(if ($x -eq 7) { 176 } else { 230 }) } # the gap between the legs
        if ($name -eq 'shirt' -and ($x -eq 4 -or $x -eq 11) -and $y -ge 2) { $v = 190 }                                        # arm seams
        Set-Px $bmp $x $y @($v, $v, $v); Set-Px $all $x $y @(255, 255, 255)
    }
    Save-Png $bmp "popupbook_doll_$name"
}
# the outline: the whole doll grown a pixel, plus a little card stand tab under the feet
$out = New-Canvas 16 24
for ($y = 0; $y -lt 24; $y++) { for ($x = 0; $x -lt 16; $x++) {
    if ((Test-Px $all $x $y) -or (Test-Px $all ($x + 1) $y) -or (Test-Px $all ($x - 1) $y) -or (Test-Px $all $x ($y + 1)) -or (Test-Px $all $x ($y - 1))) { Set-Px $out $x $y @(252, 250, 244) }
} }
$all.Dispose()
Save-Png $out 'popupbook_doll_outline'
