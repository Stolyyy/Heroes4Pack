# Karakot "Goku Black" gi (equipment karakot_black): grey wrap top over a black long-sleeved turtleneck, wide red sash,
# black pants, white boots. Built like gi_reshade/eoz_gi: every part is the pack's leather armour shading put onto a
# hue-shifted ramp by lightness, inside the old gi's silhouette, so it matches every other hero's armour.
# Rewrites the gokublack + ult_gokublack armour in both karakot.yml copies (name/rarity kept). Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Hex, Open-Bmp, Save-Png, Ramp-Rect, $RAMP
function Darken($b, $x, $y, $f) { $c = $b.GetPixel($x, $y); if ($c.A -gt 0) { $b.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]($c.R * $f), [int]($c.G * $f), [int]($c.B * $f))) } }

$GREY  = @('34343C', '42424A', '51515A', '60606A', '70707A', '80808A', '92929C', 'A6A6B0')
$UNDER = @('0C0C10', '131318', '1A1A20', '222229', '2B2B33', '35353E', '41414B', '4E4E59')   # undershirt / pants
$RED   = @('3A080E', '5C0E16', '7E131D', 'A01A24', 'C0222C', 'D8343A', 'EA5250', 'F47A72')
$WHT   = @('68707F', '858D9C', 'A2A9B6', 'BCC2CD', 'D3D8E0', 'E5E9EF', 'F3F5F8', 'FFFFFF')

$l1 = Open-Bmp "$ARM\leather_layer_1.png"; $mask = Open-Bmp "$Pack\_art\_backup\karakot_gi_humanoid.png"
$b = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$blk = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)   # black version of the torso, for the V

# ---- boots (legs x0-31, y52-63 + top/sole faces): white, the top row shadowed by the pants blousing over
Ramp-Rect $l1 $b 0 52 32 64 $WHT $mask
Ramp-Rect $l1 $b 8 32 16 40 $WHT $mask
Ramp-Rect $l1 $b 16 32 24 40 @('5A606C', '747B88', '8E95A2') $mask    # soles
for ($x = 0; $x -lt 32; $x++) { Darken $b $x 52 0.72 }

# ---- torso: grey wrap top; arms: black sleeves
$tm = New-Object Drawing.Bitmap 128, 64; for ($x = 32; $x -lt 80; $x++) { for ($y = 32; $y -lt 64; $y++) { $tm.SetPixel($x, $y, [Drawing.Color]::White) } }
Ramp-Rect $l1 $b 32 32 80 64 $GREY $tm
Ramp-Rect $l1 $blk 32 32 80 64 $UNDER $tm; $tm.Dispose()
Ramp-Rect $l1 $b 80 32 112 64 $UNDER $mask
$l1.Dispose(); $mask.Dispose()

# V crossover on the front (x40-55, y40-51): black turtleneck inside the V, lapel edge in shadow
for ($r = 0; $r -lt 12; $r++) {
    $half = 5.5 - $r * 0.5
    for ($c = 0; $c -lt 16; $c++) {
        $d = [Math]::Abs($c - 7.5); $x = 40 + $c; $y = 40 + $r
        if ($d -lt $half) { $b.SetPixel($x, $y, $blk.GetPixel($x, $y)) }
        elseif ($d -lt $half + 1) { $b.SetPixel($x, $y, (Hex $GREY[1])) }
    }
}
# turtleneck collar on the top face (neck hole x45-50, y36-39) and round the back of the collar row
for ($x = 45; $x -le 50; $x++) { for ($y = 36; $y -lt 40; $y++) { $b.SetPixel($x, $y, $blk.GetPixel($x, $y)) } }
for ($x = 68; $x -lt 76; $x++) { $b.SetPixel($x, 40, $blk.GetPixel($x, 40)) }
$blk.Dispose()

# ---- wide red sash (body x32-79, rows 58-62, at the waist): leather shading on the red ramp, a fold line through the middle
$l1 = Open-Bmp "$ARM\leather_layer_1.png"; $all = New-Object Drawing.Bitmap 128, 64
for ($x = 32; $x -lt 80; $x++) { for ($y = 58; $y -le 62; $y++) { $all.SetPixel($x, $y, [Drawing.Color]::White) } }
Ramp-Rect $l1 $b 32 58 80 63 $RED $all; $l1.Dispose(); $all.Dispose()
for ($x = 32; $x -lt 80; $x++) { Darken $b $x 58 0.8; Darken $b $x 60 0.82; Darken $b $x 62 0.65; Darken $b $x 63 0.7 }   # top edge, fold, underside, shadow on the grey

New-Item -ItemType Directory -Force "$EQ\humanoid", "$EQ\humanoid_leggings" | Out-Null
Save-Png $b "$EQ\humanoid\karakot_black.png"; $b.Dispose()

# ---- pants: black
$l2 = Open-Bmp "$ARM\leather_layer_2.png"; $mask = Open-Bmp "$Pack\_art\_backup\karakot_gi_humanoid_leggings.png"
$p = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
Ramp-Rect $l2 $p 0 0 128 64 @('0C0C10', '131318', '1B1B21', '24242B', '2E2E36', '393942', '46464F') $mask; $l2.Dispose(); $mask.Dispose()
Save-Png $p "$EQ\humanoid_leggings\karakot_black.png"; $p.Dispose()
[IO.File]::WriteAllText("$A\equipment\karakot_black.json", '{"layers":{"humanoid":[{"texture":"minecraft:karakot_black"}],"humanoid_leggings":[{"texture":"minecraft:karakot_black"}]}}', $enc)

# ---- ymls: swap the dyed-leather armour of gokublack / ult_gokublack for the gi (name, rarity, hidden kept)
$arm = @('    armor:', '      chest:', '        equipment: "minecraft:karakot_black"', '      legs:', '        equipment: "minecraft:karakot_black"', '      boots:', '        equipment: "minecraft:karakot_black"')
foreach ($dir in $Yml) {
    $f = "$dir\karakot.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
    foreach ($id in 'gokublack', 'ult_gokublack') {
        $at = -1; for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match "^  $($id):") { $at = $i; break } }
        if ($at -lt 0) { throw "no $id in $f" }
        $stop = $at + 1; while ($stop -lt $lines.Count -and $lines[$stop] -match '^\s{4}') { $stop++ }
        $ai = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($lines[$i] -match '^    armor:') { $ai = $i; break } }
        if ($ai -lt 0) { $ai = $stop }
        $aend = $ai + 1; while ($aend -lt $stop -and $lines[$aend] -match '^\s{6}') { $aend++ }
        $lines.RemoveRange($ai, $aend - $ai); $lines.InsertRange($ai, [string[]]$arm)
    }
    [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'
