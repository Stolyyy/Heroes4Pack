param([string]$Dir, [string]$Crystal, [string]$CardBack)
# Paints the Crack the Shard pull animation (opening a Skin Shard). The shard IS the Smash crystal
# (universal/active_crystal.png, 32x32), recoloured per rarity: normal (white), rare (aqua), legendary (the original
# orange-gold) - the colours the shard menu uses. Every piece is drawn for the same 20 px / block in game.
#   shardpull_crystal_<r>      32x32 the Smash crystal in that rarity's ramp
#   shardpull_cracks_<r>_1..3  32x32 cracks (the ramp's deepest shade) inside the crystal, each stage adds to the last
#   shardpull_rays_<r>         64x64 ray burst behind it
#   shardpull_frag_<r>_0..2    8x8 pieces cut straight out of the recoloured crystal (its points)
#   shardpull_card_<r>         40x56 reveal card centred in 64x64 (legendary: 8-frame holo shine)
#   shardpull_card_back        the Trading Card back, re-centred in 64x64
Add-Type -AssemblyName System.Drawing
function New-Canvas([int]$w, [int]$h) {
    $b = New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $h; $y++) { for ($x = 0; $x -lt $w; $x++) { $b.SetPixel($x, $y, [Drawing.Color]::Transparent) } }
    return $b
}
function Set-Px($bmp, [int]$x, [int]$y, $c) { if ($x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]$c[0], [int]$c[1], [int]$c[2])) } }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }
function Mix($a, $b, [double]$k) { @(($a[0] + ($b[0] - $a[0]) * $k), ($a[1] + ($b[1] - $a[1]) * $k), ($a[2] + ($b[2] - $a[2]) * $k)) }
function Hex([string]$h) { @([Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
function Get-Rainbow([double]$h) {
    $i = [int][Math]::Floor($h * 6) % 6; $f = $h * 6 - [Math]::Floor($h * 6); $q = 1 - $f
    switch ($i) { 0 { @(1, $f, 0) } 1 { @($q, 1, 0) } 2 { @(0, 1, $f) } 3 { @(0, $q, 1) } 4 { @($f, 0, 1) } 5 { @(1, 0, $q) } }
}

# hi, light, mid, dark, deep - legendary is the Smash crystal's own colours; the others are hue-shifted the same way
# (warm-leaning highlights, violet-leaning shadows)
$RAMPS = [ordered]@{
    normal    = @((Hex 'FFFFFF'), (Hex 'E6ECF8'), (Hex 'BCC6E0'), (Hex '8C94BE'), (Hex '5E5E96'))
    rare      = @((Hex 'EEFFF6'), (Hex '8CF2EE'), (Hex '2EC6E2'), (Hex '1C88D2'), (Hex '2C4AAE'))
    legendary = @((Hex 'FFFEFA'), (Hex 'FAC568'), (Hex 'F7A009'), (Hex 'F05902'), (Hex 'D52603'))
}

# ---------------- the crystal: each source pixel goes to the ramp step its brightness falls in
$src = [Drawing.Bitmap]::FromFile($Crystal)
$N = 32
$level = New-Object 'int[,]' $N, $N   # -1 empty, 0 hi .. 4 deep
for ($y = 0; $y -lt $N; $y++) { for ($x = 0; $x -lt $N; $x++) {
    $c = $src.GetPixel($x, $y)
    if ($c.A -lt 128) { $level[$x, $y] = -1; continue }
    # warmth = how far toward red the pixel is; the crystal's shading runs cream -> orange -> red
    $g = $c.G / 255.0; $b = $c.B / 255.0
    $v = 0.75 * $g + 0.25 * $b
    $level[$x, $y] = if ($v -gt 0.88) { 0 } elseif ($v -gt 0.68) { 1 } elseif ($v -gt 0.5) { 2 } elseif ($v -gt 0.3) { 3 } else { 4 }
} }
$src.Dispose()
function Test-In([int]$x, [int]$y) { $x -ge 0 -and $y -ge 0 -and $x -lt $N -and $y -lt $N -and $level[$x, $y] -ge 0 }
$crystals = @{}
foreach ($r in $RAMPS.Keys) {
    $p = $RAMPS[$r]
    $bmp = New-Canvas $N $N
    for ($y = 0; $y -lt $N; $y++) { for ($x = 0; $x -lt $N; $x++) { if ($level[$x, $y] -ge 0) { Set-Px $bmp $x $y $p[$level[$x, $y]] } } }
    $crystals[$r] = $bmp.Clone()
    Save-Png $bmp "shardpull_crystal_$r"
}

# ---------------- cracks: random walks out from the heart of the crystal, each stage adds branches
$rnd = New-Object Random 11
$walks = @()
$starts = @(@(16, 16, -1.3), @(16, 16, 1.9), @(15, 15, -2.7), @(16, 17, 0.5), @(16, 16, -0.3), @(16, 16, 2.9), @(15, 16, 1.2), @(16, 15, -2.0))
foreach ($s in $starts) {
    $x = [double]$s[0]; $y = [double]$s[1]; $a = [double]$s[2]; $pts = @(, @([int]$x, [int]$y))
    for ($i = 0; $i -lt 16; $i++) {
        $a += ($rnd.NextDouble() - 0.5) * 0.9
        $x += [Math]::Cos($a); $y += [Math]::Sin($a)
        $pts += , @([int][Math]::Round($x), [int][Math]::Round($y))
    }
    $walks += , $pts
}
$stages = @(@(@(0, 5), @(1, 5)), @(@(0, 9), @(1, 9), @(2, 6), @(3, 5)), @(@(0, 16), @(1, 16), @(2, 12), @(3, 11), @(4, 9), @(5, 9), @(6, 8), @(7, 8)))
foreach ($r in $RAMPS.Keys) { for ($st = 0; $st -lt 3; $st++) {
    $bmp = New-Canvas $N $N
    foreach ($w in $stages[$st]) {
        $pts = $walks[$w[0]]
        for ($i = 1; $i -le $w[1]; $i++) {
            # a solid 4-connected line between walk points, a pixel in from the crystal's edge
            $x0 = $pts[$i - 1][0]; $y0 = $pts[$i - 1][1]; $x1 = $pts[$i][0]; $y1 = $pts[$i][1]
            $line = @(, @($x0, $y0))
            while ($x0 -ne $x1 -or $y0 -ne $y1) {
                if ([Math]::Abs($x1 - $x0) -ge [Math]::Abs($y1 - $y0)) { $x0 += [Math]::Sign($x1 - $x0) } else { $y0 += [Math]::Sign($y1 - $y0) }
                $line += , @($x0, $y0)
            }
            foreach ($q in $line) {
                if ((Test-In ($q[0] - 1) $q[1]) -and (Test-In ($q[0] + 1) $q[1]) -and (Test-In $q[0] ($q[1] - 1)) -and (Test-In $q[0] ($q[1] + 1))) {
                    Set-Px $bmp $q[0] $q[1] $RAMPS[$r][4]
                }
            }
        }
    }
    Save-Png $bmp "shardpull_cracks_${r}_$($st + 1)"
} }

# ---------------- ray bursts (64x64 = twice the crystal's grid, shown at twice its size)
foreach ($r in $RAMPS.Keys) {
    $p = $RAMPS[$r]
    $bmp = New-Canvas 64 64
    for ($y = 0; $y -lt 64; $y++) { for ($x = 0; $x -lt 64; $x++) {
        $dx = $x - 31.5; $dy = $y - 31.5; $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
        if ($d -gt 31.5 -or $d -lt 3) { continue }
        $ang = ([Math]::Atan2($dy, $dx) + [Math]::PI) / (2 * [Math]::PI) * 12
        $wedge = [Math]::Floor($ang); $f = $ang - $wedge
        if (($wedge % 2) -ne 0) { continue }
        $half = 0.5 * (1 - 0.55 * $d / 31.5)
        if ([Math]::Abs($f - 0.5) -gt $half) { continue }
        $c = if ($d -lt 12) { $p[0] } elseif ($d -lt 22) { $p[1] } else { $p[2] }
        Set-Px $bmp $x $y $c
    } }
    Save-Png $bmp "shardpull_rays_$r"
}

# ---------------- fragments: 8x8 pieces cut out of the crystal (top point, upper-left point, lower-right point)
$CUTS = @(@(12, 0), @(2, 7), @(22, 17))
foreach ($r in $RAMPS.Keys) {
    for ($n = 0; $n -lt 3; $n++) {
        $bmp = New-Canvas 8 8
        for ($y = 0; $y -lt 8; $y++) { for ($x = 0; $x -lt 8; $x++) {
            $c = $crystals[$r].GetPixel($CUTS[$n][0] + $x, $CUTS[$n][1] + $y)
            if ($c.A -gt 0) { $bmp.SetPixel($x, $y, $c) }
        } }
        Save-Png $bmp "shardpull_frag_${r}_$n"
    }
}
foreach ($b in $crystals.Values) { $b.Dispose() }

# ---------------- the reveal card: 40x56 centred in 64x64 (top-left at 12,4)
$OX = 12; $OY = 4; $W = 40; $H = 56
$CREAM = @(250, 242, 214); $CREAM_LO = @(222, 206, 166)
$stars = @{ normal = 1; rare = 2; legendary = 3 }
# Two layouts: the plain card (art 11-33, info box 35-51) and the _lore card for skins with lore - a shorter art
# window (11-23) so the info box (25-51) holds the hero, the rarity, a rule (33) and the printed lore; no stars.
foreach ($variant in @(@('', 33), @('_lore', 23))) {
$suffix = $variant[0]; $AB = $variant[1]; $IT = $AB + 2; $AC = (11 + $AB) / 2.0
foreach ($r in $RAMPS.Keys) {
    $p = $RAMPS[$r]
    $base = New-Object 'object[,]' $W, $H; $kind = New-Object 'int[,]' $W, $H   # 0 frame, 1 cream, 2 art, 3 outline, 4 star
    for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
        $k = 0; $c = $p[2]
        if ($x -eq 0 -or $y -eq 0 -or $x -eq $W - 1 -or $y -eq $H - 1) { $k = 3; $c = $p[4] }
        elseif ($x -le 2 -or $y -le 2 -or $x -ge $W - 3 -or $y -ge $H - 3) {
            $c = if ($x -eq 1 -or $y -eq 1) { $p[0] } elseif ($x -eq $W - 2 -or $y -eq $H - 2) { $p[3] } else { $p[1] }
        }
        elseif ($y -ge 3 -and $y -le 9) { $k = 1; $c = if ($y -eq 9) { $CREAM_LO } else { $CREAM } }
        elseif ($y -ge 11 -and $y -le $AB -and $x -ge 4 -and $x -le 35) {
            if ($x -eq 4 -or $x -eq 35 -or $y -eq 11 -or $y -eq $AB) { $k = 3; $c = $p[3] }
            else {
                $k = 2
                $dx = $x - 19.5; $dy = $y - $AC
                $ang = [Math]::Atan2($dy, $dx); $ray = ([Math]::Floor(($ang + [Math]::PI) / (2 * [Math]::PI) * 16) % 2) -eq 0
                $d = [Math]::Min(1.0, [Math]::Sqrt($dx * $dx + $dy * $dy) / 18)
                $c = if ($d -lt 0.5) { $p[1] } else { $p[2] }
                if ($ray) { $c = if ($d -lt 0.5) { $p[0] } else { $p[1] } }
            }
        }
        elseif ($y -ge $IT -and $y -le 51 -and $x -ge 4 -and $x -le 35) {
            $k = 1; $c = $CREAM
            if ($x -eq 4 -or $y -eq $IT) { $c = $CREAM_LO }
            if ($suffix -and $y -eq ($AB + 10) -and $x -ge 10 -and $x -le 29) { $c = $CREAM_LO }   # rule under hero/rarity
        }
        else { $c = $p[1] }
        $base[$x, $y] = $c; $kind[$x, $y] = $k
    } }
    $n = if ($suffix) { 0 } else { $stars[$r] }   # lore cards print the rarity instead of stars (room for the lore)
    for ($i = 0; $i -lt $n; $i++) {
        $sx = 20 - ($n - 1) * 2 + $i * 4
        foreach ($q in @(0, -1), @(-1, 0), @(0, 0), @(1, 0), @(0, 1)) { $base[($sx + $q[0]), (48 + $q[1])] = $p[3]; $kind[($sx + $q[0]), (48 + $q[1])] = 4 }
        $base[$sx, 47] = $p[2]
    }
    $frames = if ($r -eq 'legendary') { 8 } else { 1 }
    $bmp = New-Canvas 64 (64 * $frames)
    for ($f = 0; $f -lt $frames; $f++) {
        $centre = -14 + $f * 15
        for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
            $c = $base[$x, $y]; $k = $kind[$x, $y]
            if ($frames -gt 1 -and $k -ne 1 -and $k -ne 3) {
                $t = ($x + $y) - $centre
                if ([Math]::Abs($t) -lt 9) {
                    $rb = Get-Rainbow ((($x + $y) / 40.0) % 1.0)
                    $s = (1 - [Math]::Abs($t) / 9.0) * ($(if ($k -eq 2) { 0.45 } else { 0.6 }))
                    $c = Mix $c @((150 + 105 * $rb[0]), (150 + 105 * $rb[1]), (150 + 105 * $rb[2])) $s
                }
            }
            Set-Px $bmp ($x + $OX) ($y + $OY + 64 * $f) $c
        } }
    }
    Save-Png $bmp "shardpull_card_$r$suffix"
    if ($frames -gt 1) { [IO.File]::WriteAllText("$Dir\shardpull_card_$r$suffix.png.mcmeta", '{"animation":{"frametime":2}}', (New-Object Text.UTF8Encoding $false)) }
}
}

# ---------------- the card back: Trading Card's back, moved to the same centred spot
$src = [Drawing.Bitmap]::FromFile($CardBack)
$bmp = New-Canvas 64 64
for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) { $bmp.SetPixel($x + $OX, $y + $OY, $src.GetPixel($x, $y)) } }
$src.Dispose()
Save-Png $bmp 'shardpull_card_back'
