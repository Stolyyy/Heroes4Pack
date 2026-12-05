# Blossomancer (cryomancer skin id sakuramancer) armour, equipment cryomancer_blossom: a designed mage robe, not a tint.
# Orchid robe (the hood / Mystical Spellblade pinks) with a shallow V over a deep plum undershirt, white lapels and a
# white placket down to a plum sash at the waist (white edges), full sleeves with white cuffs and a flared end, little
# five-petal blossoms scattered over body, sleeves and the skirt, plum boots with a white top band. Leggings: orchid
# skirt to the knee with a white hem. Every material is the pack's leather shading put on its own ramp (gi_reshade's
# Ramp-Rect), each pixel picks a material from the layout below (like ui_gi.ps1). Rerun-safe.
# NOTE: handskins.ps1 -Only sakuramancer writes dyed-leather colours for this skin - rerun this script after it.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Hex, Open-Bmp, Save-Png, Ramp-Rect

$MAT = [ordered]@{
    robe  = @('6E2A6A', '8E3584', 'A8449E', 'C251B8', 'D85FCA', 'E077D7', 'F0AAED')   # the blade's orchids
    under = @('231029', '341838', '462148', '5A2C5E', '6E3874')                      # deep plum undershirt / sash / boots
    white = @('B9AEC4', 'D6CEDD', 'EEE9F2', 'FAF8FB', 'FFFFFF')                      # the hood's white trim
    petal = @('E2A0DC', 'EDB6E8', 'F7C5F6', 'FCD8FB', 'FFEAFD')                      # blossom petals
    heart = @('5A2C5E', '74387C', '8E3584')                                          # blossom heart (a plain + read as a cross)
}
# blossom centres: four light petals round a dark heart
$BLOOM1 = @(@(43, 45), @(52, 50), @(44, 53), @(51, 62), @(42, 62), @(67, 43), @(75, 47), @(69, 52), @(77, 54), @(66, 62), @(74, 62),
    @(35, 46), @(36, 62), @(60, 51), @(60, 62), @(83, 44), @(92, 49), @(101, 45), @(108, 51), @(86, 54), @(98, 55), @(90, 42), @(105, 42))
$BLOOM2 = @(@(3, 43), @(12, 46), @(20, 42), @(28, 46), @(9, 41), @(25, 41))
function Bloom($list, [int]$x, [int]$y) {
    foreach ($p in $list) {
        $dx = $x - $p[0]; $dy = $y - $p[1]
        if ($dx -eq 0 -and $dy -eq 0) { return 'heart' }
        if ([Math]::Abs($dx) + [Math]::Abs($dy) -eq 1) { return 'petal' }
    }
    $null
}
function Layers($src, [int]$y0) {
    $full = New-Object Drawing.Bitmap 128, 64; for ($x = 0; $x -lt 128; $x++) { for ($y = $y0; $y -lt 64; $y++) { $full.SetPixel($x, $y, [Drawing.Color]::White) } }
    $L = @{}; foreach ($m in $MAT.Keys) { $L[$m] = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); Ramp-Rect $src $L[$m] 0 $y0 128 64 $MAT[$m] $full }
    $full.Dispose(); $L
}

# ---- chest layer (body + arms + boots). Body front x40-55 / sides 32-39, 56-63 / back 64-79, rows 40-63; top x40-55
# y32-39; arms x80-111 (top 88-95 / under 96-103 at y32-39); boots x0-31 rows 52-63 (top 8-15 / sole 16-23 at y32-39).
function Pick([int]$x, [int]$y) {
    if ($x -lt 32) {
        if ($y -lt 40) { if ($x -ge 8 -and $x -lt 24) { return 'under' }; return $null }
        if ($y -lt 52) { return $null }
        if ($y -le 53) { return 'white' }                                  # white band round the boot top
        return 'under'
    }
    if ($x -lt 80) {
        if ($y -lt 40) { if ($x -ge 45 -and $x -le 50 -and $y -ge 36) { return 'under' }; return 'robe' }
        $r = $y - 40
        if ($r -ge 16 -and $r -le 20) { if ($r -eq 16 -or $r -eq 20) { return 'white' }; return 'under' }   # sash, white edges
        if ($x -ge 40 -and $x -lt 56) {
            $c = $x - 40; $d = [Math]::Abs($c - 7.5)
            if ($r -le 8) { $half = 5.0 - $r * 0.6; if ($d -lt $half) { return 'under' }; if ($d -lt $half + 1.6) { return 'white' } }   # shallow V, white lapels
            if ($r -le 15 -and $d -lt 1) { return 'white' }               # placket down to the sash
        }
        $bl = Bloom $BLOOM1 $x $y; if ($bl) { return $bl }
        return 'robe'
    }
    if ($x -lt 112) {
        if ($y -lt 40) { if ($x -ge 88 -and $x -lt 104) { return 'robe' }; return $null }
        $r = $y - 40
        if ($r -ge 18 -and $r -le 20) { return 'white' }                  # cuff
        $bl = Bloom $BLOOM1 $x $y; if ($bl) { return $bl }
        return 'robe'                                                      # full sleeve, flared end below the cuff
    }
    $null
}
# ---- leggings layer: legs x0-31 rows 40-63 (outer/front/inner/back like the boots), body x32-79 (under the robe top)
function Pick2([int]$x, [int]$y) {
    if ($x -lt 32) {
        if ($y -lt 40) { return 'robe' }
        if ($y -eq 50 -or $y -eq 51) { return 'white' }                   # skirt hem at the knee
        if ($y -gt 51) { return 'under' }
        $bl = Bloom $BLOOM2 $x $y; if ($bl) { return $bl }
        return 'robe'
    }
    if ($y -ge 40 -and $y -le 44) { return 'under' }                      # waistband (under the sash)
    'robe'
}

function Build($srcFile, $outFile, [int]$y0, $pick) {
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
$b = Build "$ARM\leather_layer_1.png" $null 32 ${function:Pick}
for ($x = 32; $x -lt 80; $x++) { Shade $b $x 61 0.78 }                                   # shadow under the sash
for ($x = 80; $x -lt 112; $x++) { Shade $b $x 57 0.8; Shade $b $x 61 0.75 }              # above / below the cuff
for ($x = 0; $x -lt 32; $x++) { Shade $b $x 54 0.75; Shade $b $x 63 0.7 }                # under the boot band, sole
Save-Png $b "$EQ\humanoid\cryomancer_blossom.png"; $b.Dispose()
$b = Build "$ARM\leather_layer_2.png" $null 0 ${function:Pick2}
for ($x = 0; $x -lt 32; $x++) { Shade $b $x 52 0.75 }                                    # under the hem
Save-Png $b "$EQ\humanoid_leggings\cryomancer_blossom.png"; $b.Dispose()
[IO.File]::WriteAllText("$A\equipment\cryomancer_blossom.json", '{"layers":{"humanoid":[{"texture":"minecraft:cryomancer_blossom"}],"humanoid_leggings":[{"texture":"minecraft:cryomancer_blossom"}]}}', $enc)

$arm = @('    armor:', '      chest:', '        equipment: "minecraft:cryomancer_blossom"', '      legs:', '        equipment: "minecraft:cryomancer_blossom"', '      boots:', '        equipment: "minecraft:cryomancer_blossom"')
foreach ($dir in $Yml) {
    $f = "$dir\cryomancer.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
    $at = $lines.IndexOf('  sakuramancer:'); if ($at -lt 0) { throw "no sakuramancer in $f" }
    $stop = $at + 1; while ($stop -lt $lines.Count -and $lines[$stop] -match '^\s{4}') { $stop++ }
    $ai = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($lines[$i] -match '^    armor:') { $ai = $i; break } }
    if ($ai -lt 0) { $ai = $stop }
    $aend = $ai + 1; while ($aend -lt $stop -and $lines[$aend] -match '^\s{6}') { $aend++ }
    $lines.RemoveRange($ai, $aend - $ai); $lines.InsertRange($ai, [string[]]$arm)
    [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'