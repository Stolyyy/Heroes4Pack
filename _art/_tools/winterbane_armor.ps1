# Winterbane (cryomancer skin id lichking) armour, equipment cryomancer_winterbane: the Pyromancer leader's royal armour
# (his lore: the Cryo Elder's stasis froze his mind, his body kept walking), weathered and frozen over. Underneath:
# Pyromancer crimson plate (the Pyromancer skin's 229,0,22, faded and frost-dulled) with tarnished gold trim and dark
# iron mail. On top: ice crusted over it in patches (heavier on the shoulders and creeping up from the boots), snowy
# rime on the shoulders, icicles hanging off the pauldrons and the belt, and his flame emblem on the chest frozen in a
# ring of ice, still burning blue (soul fire, the Lichblade edge's 2D3DB5..30D5FA). Leggings: a crimson tasset skirt
# with a gold hem, frosted, icicles, over iron greaves. Every material is the pack's leather shading on its own ramp
# (gi_reshade's Ramp-Rect), each pixel picks a material from the layout below (as blossom_armor.ps1).
# (A first pass - frozen-steel plate with frost runes - didn't read as the Pyromancer's armour; the second kept its red and
# gold, but he's centuries old: the armour has turned blue like his hood, so the colours are the hood's (user, 2026-12-04).)
# NOTE: handskins.ps1 -Only lichking writes dyed-leather colours for this skin - rerun this script after it. Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Hex, Open-Bmp, Save-Png, Ramp-Rect

$MAT = [ordered]@{
    red  = @('0B1016', '151E27', '1D2630', '2B3845', '3F5263', '5C7283')   # the once-crimson plate, frozen blue (the hood's steel-blues)
    gold = @('1B6E72', '249396', '55C7B6', '87E4D0', 'A9FCEA')             # the once-gold trim, now the hood's frost-teal trim
    iron = @('06090D', '0D131A', '151D26', '202A35', '2D3946')             # mail, near-black blue
    ice  = @('4F7486', '6C93A6', '8DB4C4', 'B0D2DC', 'D6EEF2')             # translucent ice crust / icicles
    rime = @('C4D8DE', 'DDEBEC', 'EEF6F7', 'FAFDFD', 'FFFFFF')             # snow on the shoulders
    robe  = @('0A161B', '0F1F25', '152F3A', '1B3E4E', '225667', '286D7F')  # first version's legs: abyssal teal robe
    glow  = @('249396', '55C7B6', '87E4D0', 'A9FCEA', 'E4FFFE')            # its glowing hem / boot band
    plate = @('0B121A', '19212C', '2B3745', '3E4B5A', '5A6988', '8B9BB4')  # its steel greaves / boots
    soul = @('1E2A8C', '2D3DB5', '2A5FD1', '30A8EA', '30D5FA')             # the frozen flame, burning blue
}
function Layers($src, [int]$y0) {
    $full = New-Object Drawing.Bitmap 128, 64; for ($x = 0; $x -lt 128; $x++) { for ($y = $y0; $y -lt 64; $y++) { $full.SetPixel($x, $y, [Drawing.Color]::White) } }
    $L = @{}; foreach ($m in $MAT.Keys) { $L[$m] = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); Ramp-Rect $src $L[$m] 0 $y0 128 64 $MAT[$m] $full }
    $full.Dispose(); $L
}
# frost: blotchy patches from a cheap 2x2-blocked hash (2 texture px = 1 in-game px), more where $dens is high
function Hash([int]$i, [int]$j) { $h = [long](($i + 50) * 374761 + ($j + 50) * 668265 + ($i + 50) * ($j + 50) * 1442695); $h = ($h -bxor ($h -shr 13)) * 1274126177 % 2147483647; [Math]::Abs($h % 1000) / 1000.0 }
function Noise([int]$x, [int]$y) {   # smooth value noise over 6-px cells: frost lies in blobs, not speckles
    $s = 5.0; $fx = $x / $s; $fy = $y / $s; $i = [Math]::Floor($fx); $j = [Math]::Floor($fy); $u = $fx - $i; $v = $fy - $j
    $u = $u * $u * (3 - 2 * $u); $v = $v * $v * (3 - 2 * $v)
    $a = (Hash $i $j) + ((Hash ($i + 1) $j) - (Hash $i $j)) * $u; $b = (Hash $i ($j + 1)) + ((Hash ($i + 1) ($j + 1)) - (Hash $i ($j + 1))) * $u
    # snap to 2x2 so a frost pixel is a whole in-game pixel
    0.7 * ($a + ($b - $a) * $v) + 0.3 * (Hash ($x + 977) ($y + 331))   # + per-pixel grain: ragged edges
}
function Frosted([int]$x, [int]$y, [double]$dens) { (Noise ([Math]::Floor($x / 2) * 2) ([Math]::Floor($y / 2) * 2)) -lt $dens }
# the flame emblem (front x40-55, rows 41-55): a teardrop flame, 8 wide x 12 tall at 2x
function Flame([int]$c, [int]$r) {
    $fy = $r - 3; if ($fy -lt 0 -or $fy -gt 10) { return $false }
    $w = @(0.5, 1, 1.5, 2, 2.5, 3, 3.2, 3.4, 3.2, 2.8, 2)[$fy]
    $dx = [Math]::Abs($c - 7.5 - $(if ($fy -lt 4) { 0.6 - $fy * 0.15 } else { 0 }))   # tip leans a little
    $dx -le $w
}

# ---- chest layer (body + arms + boots). Body front x40-55 / sides 32-39, 56-63 / back 64-79, rows 40-63; top x40-55
# y32-39; arms x80-111 (top 88-95 / under 96-103 at y32-39); boots x0-31 rows 52-63 (top 8-15 / sole 16-23 at y32-39).
function Pick([int]$x, [int]$y) {
    if ($x -lt 32) {                                                        # boots (the first version's, user): steel, a glowing band
        if ($y -lt 40) { if ($x -ge 8 -and $x -lt 24) { return 'plate' }; return $null }
        if ($y -lt 52) { return $null }
        if ($y -eq 56 -or $y -eq 57) { return 'glow' }
        return 'plate'
    }
    if ($x -lt 80) {
        if ($y -lt 40) { return 'rime' }                                    # snow drifted on the shoulders
        $r = $y - 40
        if ($r -le 1) { return 'rime' }
        if ($r -eq 2 -and (Frosted $x $y 0.6)) { return 'rime' }
        if ($r -ge 16 -and $r -le 20) {                                     # gold belt, frosted in places
            if (Frosted $x $y 0.25) { return 'ice' }
            if ($r -eq 16 -or $r -eq 20) { return 'gold' }
            return 'red'
        }
        if ($r -ge 21 -and $r -le 23 -and ($x % 5) -eq 1 -and $r - 21 -lt (1 + ($x % 3))) { return 'ice' }   # icicles off the belt
        if ($x -ge 40 -and $x -lt 56) {                                     # breastplate: gold rim, frozen flame emblem
            $c = $x - 40
            if ($r -le 15) {
                if (Flame $c $r) { return 'soul' }
                $d = [Math]::Abs($c - 7.5) + [Math]::Abs($r - 8.5) * 0.8
                if ($d -le 6.2 -and (Flame ($c - 1) $r -or (Flame ($c + 1) $r) -or (Flame $c ($r - 1)) -or (Flame $c ($r + 1)))) { return 'ice' }   # ice round the flame
                if ($c -eq 0 -or $c -eq 15) { return 'gold' }
            }
        }
        $dens = $(if ($r -ge 21) { 0.27 } else { 0.22 + (5 - [Math]::Min(5, $r)) * 0.07 })   # more ice near the shoulders
        if (Frosted $x $y $dens) { return 'ice' }
        if ($r -ge 21) { if ($x -ge 40 -and $x -lt 56 -and ($x -eq 47 -or $x -eq 48)) { return 'gold' }; return 'red' }   # crimson tabard below, gold seam
        if ($x -lt 40 -or $x -ge 56 -and $x -lt 64) { return 'iron' }      # mail at the sides
        return 'red'
    }
    if ($x -lt 112) {
        if ($y -lt 40) { if ($x -ge 88 -and $x -lt 104) { return 'rime' }; return $null }
        $r = $y - 40
        if ($r -le 1) { return 'rime' }
        if ($r -le 5) { if ($r -eq 5) { return 'gold' }; if (Frosted $x $y 0.45) { return 'ice' }; return 'red' }   # crimson pauldron, gold rim
        if ($r -le 8 -and ($x % 4) -eq 1 -and $r - 6 -lt (1 + ($x % 3))) { return 'ice' }                         # icicles off it
        if ($r -ge 16) { if ($r -eq 16) { return 'gold' }; if (Frosted $x $y 0.3) { return 'ice' }; return 'red' } # gauntlet
        if (Frosted $x $y 0.1) { return 'ice' }
        return 'iron'                                                       # mail sleeve
    }
    $null
}
# ---- leggings layer: legs x0-31 rows 40-63, body x32-79 (under the breastplate)
function Pick2([int]$x, [int]$y) {   # the first version's legs (user liked them): ragged robe, glowing hem, steel greaves
    if ($x -lt 32) {
        if ($y -lt 40) { return 'robe' }
        $hem = 49 + $(if (($x % 4) -lt 2) { 1 } else { 0 })                  # ragged hem
        if ($y -lt $hem) { if ($y -eq $hem - 1) { return 'glow' }; return 'robe' }
        return 'plate'
    }
    'robe'
}
function Build($srcFile, [int]$y0, $pick) {
    $src = Open-Bmp $srcFile; $L = Layers $src $y0; $src.Dispose()
    $b = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($x = 0; $x -lt 128; $x++) { for ($y = $y0; $y -lt 64; $y++) {
        $m = & $pick $x $y; if (-not $m) { continue }
        $c = $L[$m].GetPixel($x, $y); if ($c.A -gt 0) { $b.SetPixel($x, $y, $c) }
    } }
    $b; foreach ($k in @($L.Keys)) { $L[$k].Dispose() }
}
function Shade($b, [int]$x, [int]$y, [double]$f) { $c = $b.GetPixel($x, $y); if ($c.A -gt 0) { $b.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]($c.R * $f), [int]($c.G * $f), [int]($c.B * $f))) } }

New-Item -ItemType Directory -Force "$EQ\humanoid", "$EQ\humanoid_leggings" | Out-Null
$b = Build "$ARM\leather_layer_1.png" 32 ${function:Pick}
Save-Png $b "$EQ\humanoid\cryomancer_winterbane.png"; $b.Dispose()
$b = Build "$ARM\leather_layer_2.png" 0 ${function:Pick2}
Save-Png $b "$EQ\humanoid_leggings\cryomancer_winterbane.png"; $b.Dispose()
[IO.File]::WriteAllText("$A\equipment\cryomancer_winterbane.json", '{"layers":{"humanoid":[{"texture":"minecraft:cryomancer_winterbane"}],"humanoid_leggings":[{"texture":"minecraft:cryomancer_winterbane"}]}}', $enc)

$arm = @('    armor:', '      chest:', '        equipment: "minecraft:cryomancer_winterbane"', '      legs:', '        equipment: "minecraft:cryomancer_winterbane"', '      boots:', '        equipment: "minecraft:cryomancer_winterbane"')
foreach ($dir in $Yml) {
    $f = "$dir\cryomancer.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
    $at = $lines.IndexOf('  lichking:'); if ($at -lt 0) { throw "no lichking in $f" }
    $stop = $at + 1; while ($stop -lt $lines.Count -and $lines[$stop] -match '^\s{4}') { $stop++ }
    $ai = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($lines[$i] -match '^    armor:') { $ai = $i; break } }
    if ($ai -lt 0) { $ai = $stop }
    $aend = $ai + 1; while ($aend -lt $stop -and $lines[$aend] -match '^\s{6}') { $aend++ }
    $lines.RemoveRange($ai, $aend - $ai); $lines.InsertRange($ai, [string[]]$arm)
    [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'
