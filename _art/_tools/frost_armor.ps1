# Frostbreaker (cryomancer skin id frostbreaker) armour, equipment cryomancer_frostbreaker: a designed ice-axeman's
# outfit in the Frost Axe's own colours, matching the hood. Ice-cyan coat (the hood / blade), a snowy fur ruff at the
# collar, fur cuffs and a fur hem on the coat tails (no fur on the boots: too many stripes on the legs); the axe's dark leather wrap for a bandolier strap across the chest,
# the belt, bracers and boots; its sage-steel fittings for the shoulder bands, belt buckle and strap studs. Leggings:
# coat tails to the knee over deep-teal trousers. Every material is the pack's leather shading put on its own ramp
# (gi_reshade's Ramp-Rect); each pixel picks a material from the layout below (as blossom_armor.ps1). Rerun-safe.
# NOTE: handskins.ps1 -Only frostbreaker writes dyed-leather colours for this skin - rerun this script after it.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Hex, Open-Bmp, Save-Png, Ramp-Rect

$MAT = [ordered]@{
    coat    = @('2B7A8A', '3A909F', '4FA9B5', '6FCFD3', '8FE0E0', 'ADF3EF', 'C9FBF8')   # the hood / blade ice
    fur     = @('A6C8CC', 'C4E2E2', 'DFF4F3', 'F3FFFE', 'FFFFFF')                     # snowy fur (the blade's whites)
    leather = @('181114', '2A1E23', '35262C', '45333A', '58434B')                     # the axe's grip wrap
    steel   = @('3E4F4A', '5E7A71', '718F85', '96AAA4', 'B9CBC5')                     # its fittings
    pants   = @('12323B', '1A4450', '245866', '316E7D', '418594')                     # deep glacier-teal trousers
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
        if ($y -lt 40) { if ($x -ge 8 -and $x -lt 24) { return 'leather' }; return $null }
        if ($y -lt 52) { return $null }
        if ($y -eq 59) { return 'steel' }                                   # a buckle strap round the boot
        return 'leather'
    }
    if ($x -lt 80) {
        if ($y -lt 40) { return 'fur' }                                     # shoulders' top: the ruff
        $r = $y - 40
        if ($r -le 2) { return 'fur' }                                      # snowy ruff round the collar
        if ($r -ge 16 -and $r -le 20) {                                     # belt at the waist, steel buckle in front
            if ($x -ge 46 -and $x -le 49 -and $r -ge 17 -and $r -le 19) { return 'steel' }
            if ($r -eq 16 -or $r -eq 20) { return 'leather' }
            return 'leather'
        }
        if ($x -ge 40 -and $x -lt 56) {                                     # front: a bandolier, right shoulder to left hip
            $c = $x - 40; $k = $c - ($r - 2)
            if ($k -ge -3 -and $k -le 0 -and $r -le 15) { if ($r -in 7, 8, 12, 13) { return 'steel' }; return 'leather' }
        }
        if ($x -ge 64 -and $x -lt 80) {                                     # back: the same strap, mirrored
            $c = 79 - $x; $k = $c - ($r - 2)
            if ($k -ge -3 -and $k -le 0 -and $r -le 15) { return 'leather' }
        }
        if ($r -ge 21 -and $x -ge 46 -and $x -le 49) { return 'fur' }       # coat front opening below the belt, fur edged
        return 'coat'
    }
    if ($x -lt 112) {
        if ($y -lt 40) { if ($x -ge 88 -and $x -lt 104) { return 'steel' }; return $null }   # steel shoulder cap top
        $r = $y - 40
        if ($r -le 1) { return 'steel' }                                    # shoulder band
        if ($r -ge 14 -and $r -le 16) { return 'fur' }                      # fur cuff
        if ($r -ge 17) { if ($r -eq 20) { return 'steel' }; return 'leather' }   # leather bracer, steel band
        return 'coat'
    }
    $null
}
# ---- leggings layer: legs x0-31 rows 40-63, body x32-79 (under the coat)
function Pick2([int]$x, [int]$y) {
    if ($x -lt 32) {
        if ($y -lt 40) { return 'pants' }
        if ($y -le 47) { return 'coat' }                                    # coat tails over the thigh
        if ($y -le 49) { return 'fur' }                                     # fur hem
        return 'pants'
    }
    if ($y -ge 40 -and $y -le 44) { return 'leather' }                      # waist under the belt
    'coat'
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
for ($x = 32; $x -lt 80; $x++) { Shade $b $x 43 0.8; Shade $b $x 61 0.8 }       # under the ruff, under the belt
for ($x = 80; $x -lt 112; $x++) { Shade $b $x 53 0.8 }                          # above the cuff
for ($x = 0; $x -lt 32; $x++) { Shade $b $x 63 0.7 }                              # sole
Save-Png $b "$EQ\humanoid\cryomancer_frostbreaker.png"; $b.Dispose()
$b = Build "$ARM\leather_layer_2.png" 0 ${function:Pick2}
for ($x = 0; $x -lt 32; $x++) { Shade $b $x 50 0.75 }                           # under the hem
Save-Png $b "$EQ\humanoid_leggings\cryomancer_frostbreaker.png"; $b.Dispose()
[IO.File]::WriteAllText("$A\equipment\cryomancer_frostbreaker.json", '{"layers":{"humanoid":[{"texture":"minecraft:cryomancer_frostbreaker"}],"humanoid_leggings":[{"texture":"minecraft:cryomancer_frostbreaker"}]}}', $enc)

$arm = @('    armor:', '      chest:', '        equipment: "minecraft:cryomancer_frostbreaker"', '      legs:', '        equipment: "minecraft:cryomancer_frostbreaker"', '      boots:', '        equipment: "minecraft:cryomancer_frostbreaker"')
foreach ($dir in $Yml) {
    $f = "$dir\cryomancer.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
    $at = $lines.IndexOf('  frostbreaker:'); if ($at -lt 0) { throw "no frostbreaker in $f" }
    $stop = $at + 1; while ($stop -lt $lines.Count -and $lines[$stop] -match '^\s{4}') { $stop++ }
    $ai = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($lines[$i] -match '^    armor:') { $ai = $i; break } }
    if ($ai -lt 0) { $ai = $stop }
    $aend = $ai + 1; while ($aend -lt $stop -and $lines[$aend] -match '^\s{6}') { $aend++ }
    $lines.RemoveRange($ai, $aend - $ai); $lines.InsertRange($ai, [string[]]$arm)
    [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'
