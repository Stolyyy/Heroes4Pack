# The Cryo Elder (cryomancer skin id elder) armour, equipment cryomancer_elder: a full white ceremonial robe to match
# his white crowned hood. Cool, top-lit whites for the robe; a pale silver undershirt in a shallow V with gold lapels
# (the crown's gold); a white sash with gold edges and a gold clasp at the waist; full sleeves with gold cuffs; a long
# robe skirt down over the boots with a gold hem; white boots. Every material is the pack's leather shading on its own
# ramp (gi_reshade's Ramp-Rect), each pixel picks a material from the layout below (as blossom_armor.ps1). Rerun-safe.
# NOTE: handskins.ps1 -Only elder writes dyed-leather colours for this skin - rerun this script after it.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Hex, Open-Bmp, Save-Png, Ramp-Rect

$MAT = [ordered]@{
    robe  = @('B4BDCA', 'C6CED9', 'D6DCE5', 'E4E9EF', 'F0F3F7', 'FAFBFD', 'FFFFFF')   # the hood's whites
    under = @('8E99AA', 'A2ACBB', 'B5BECA', 'C6CDD7', 'D4DAE2')                      # pale silver undershirt
    gold  = @('23468F', '2D62A8', '3F85C8', '5AA3DD', '79BFEA', '9AD6F5')            # trim: was the crown's gold; ice blue (the hood's ramp) since 2026-12-05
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
        if ($y -lt 40) { if ($x -ge 8 -and $x -lt 24) { return 'robe' }; return $null }
        if ($y -lt 52) { return $null }
        if ($y -eq 52 -or $y -eq 53) { return 'gold' }                     # the robe's gold hem at the ankle
        return 'robe'
    }
    if ($x -lt 80) {
        if ($y -lt 40) { return 'robe' }
        $r = $y - 40
        if ($r -ge 16 -and $r -le 20) {                                     # white sash, gold edges, a gold clasp in front
            if ($r -eq 16 -or $r -eq 20) { return 'gold' }
            if ($x -ge 46 -and $x -le 49) { return 'gold' }
            return 'robe'
        }
        if ($x -ge 40 -and $x -lt 56) {
            $c = $x - 40; $d = [Math]::Abs($c - 7.5)
            if ($r -le 8) { $half = 5.0 - $r * 0.6; if ($d -lt $half) { return 'under' }; if ($d -lt $half + 1.6) { return 'gold' } }   # shallow V, gold lapels
            if ($r -ge 21 -and $d -lt 1) { return 'gold' }                  # gold seam down the robe front
        }
        return 'robe'
    }
    if ($x -lt 112) {
        if ($y -lt 40) { if ($x -ge 88 -and $x -lt 104) { return 'robe' }; return $null }
        $r = $y - 40
        if ($r -ge 18 -and $r -le 20) { return 'gold' }                    # gold cuff
        return 'robe'                                                       # full sleeve, wide end below the cuff
    }
    $null
}
# ---- leggings layer: the robe skirt to the ankle (legs x0-31 rows 40-63), body x32-79 under the sash
function Pick2([int]$x, [int]$y) {
    if ($x -lt 32) {
        if ($y -lt 40) { return 'robe' }
        return 'robe'
    }
    if ($y -ge 40 -and $y -le 44) { return 'robe' }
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
for ($x = 32; $x -lt 80; $x++) { Shade $b $x 61 0.85 }                          # shadow under the sash
for ($x = 80; $x -lt 112; $x++) { Shade $b $x 57 0.85 }                         # above the cuff
for ($x = 0; $x -lt 32; $x++) { Shade $b $x 63 0.8 }                            # sole
Save-Png $b "$EQ\humanoid\cryomancer_elder.png"; $b.Dispose()
$b = Build "$ARM\leather_layer_2.png" 0 ${function:Pick2}
Save-Png $b "$EQ\humanoid_leggings\cryomancer_elder.png"; $b.Dispose()
[IO.File]::WriteAllText("$A\equipment\cryomancer_elder.json", '{"layers":{"humanoid":[{"texture":"minecraft:cryomancer_elder"}],"humanoid_leggings":[{"texture":"minecraft:cryomancer_elder"}]}}', $enc)

$arm = @('    armor:', '      chest:', '        equipment: "minecraft:cryomancer_elder"', '      legs:', '        equipment: "minecraft:cryomancer_elder"', '      boots:', '        equipment: "minecraft:cryomancer_elder"')
foreach ($dir in $Yml) {
    $f = "$dir\cryomancer.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
    $at = $lines.IndexOf('  elder:'); if ($at -lt 0) { throw "no elder in $f" }
    $stop = $at + 1; while ($stop -lt $lines.Count -and $lines[$stop] -match '^\s{4}') { $stop++ }
    $ai = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($lines[$i] -match '^    armor:') { $ai = $i; break } }
    if ($ai -lt 0) { $ai = $stop }
    $aend = $ai + 1; while ($aend -lt $stop -and $lines[$aend] -match '^\s{6}') { $aend++ }
    $lines.RemoveRange($ai, $aend - $ai); $lines.InsertRange($ai, [string[]]$arm)
    [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'
