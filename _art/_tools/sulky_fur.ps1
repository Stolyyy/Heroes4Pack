# Mr Monster "Sulky" skin armour (equipment mrmonster_sully): blue fur all over with purple spots, matching the head
# (the head's own fur palette, textures item/skins/mrmonster_sully/fur_unwrap*). No pants: the leggings are fur too.
# Like the gi scripts, the shading is the pack's leather armour put onto the fur / spot ramps by lightness.
# Writes the sully armour in both mrmonster.yml copies. NOTE: handskins.ps1 -Only sully writes dyed-leather colours
# for this skin - rerun this script after it. Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Hex, Open-Bmp, Save-Png, Ramp-Rect

$FUR  = @('14304F', '173F63', '1A5C85', '22769E', '2B93B9', '36A8C8', '4CBED6', '6CD2E0')   # the head's fur, dark -> light
$SPOT = @('2A1745', '47227A', '58308E', '6A3CA6', '7A48B6', '9E6BD0')                     # its purple spots
# purple spots: (x, y, size) on the 128x64 2x armour texture - scattered over back, shoulders, arms and legs
$spots = @(@(66, 42, 3), @(73, 47, 3), @(68, 53, 2), @(76, 57, 3), @(43, 33, 2), @(52, 35, 2), @(34, 46, 2), @(58, 50, 2),
    @(82, 43, 2), @(105, 46, 3), @(92, 54, 2), @(100, 59, 2), @(89, 33, 2), @(2, 54, 2), @(13, 57, 2), @(26, 55, 3), @(20, 61, 2))
function In-Spot([int]$x, [int]$y) { foreach ($s in $spots) { if ($x -ge $s[0] -and $x -lt $s[0] + $s[2] -and $y -ge $s[1] -and $y -lt $s[1] + $s[2]) { return $true } }; $false }

function Build($srcFile, $outFile, [int]$y0) {
    $src = Open-Bmp $srcFile; $full = New-Object Drawing.Bitmap 128, 64
    for ($x = 0; $x -lt 128; $x++) { for ($y = $y0; $y -lt 64; $y++) { $full.SetPixel($x, $y, [Drawing.Color]::White) } }
    $furB = New-Object Drawing.Bitmap 128, 64; $purB = New-Object Drawing.Bitmap 128, 64   # not $fur: PowerShell names are case-insensitive ($FUR)
    Ramp-Rect $src $furB 0 $y0 128 64 $FUR $full; Ramp-Rect $src $purB 0 $y0 128 64 $SPOT $full
    $b = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($x = 0; $x -lt 128; $x++) { for ($y = $y0; $y -lt 64; $y++) {
        $c = $(if (In-Spot $x $y) { $purB.GetPixel($x, $y) } else { $furB.GetPixel($x, $y) })
        if ($c.A -gt 0) { $b.SetPixel($x, $y, $c) }
    } }
    Save-Png $b $outFile; $b.Dispose(); $furB.Dispose(); $purB.Dispose(); $full.Dispose(); $src.Dispose()
}
New-Item -ItemType Directory -Force "$EQ\humanoid", "$EQ\humanoid_leggings" | Out-Null
Build "$ARM\leather_layer_1.png" "$EQ\humanoid\mrmonster_sully.png" 32
Build "$ARM\leather_layer_2.png" "$EQ\humanoid_leggings\mrmonster_sully.png" 0
[IO.File]::WriteAllText("$A\equipment\mrmonster_sully.json", '{"layers":{"humanoid":[{"texture":"minecraft:mrmonster_sully"}],"humanoid_leggings":[{"texture":"minecraft:mrmonster_sully"}]}}', $enc)

# ---- ymls: sully's armour -> the fur equipment (name/rarity kept)
$arm = @('    armor:', '      chest:', '        equipment: "minecraft:mrmonster_sully"', '      legs:', '        equipment: "minecraft:mrmonster_sully"', '      boots:', '        equipment: "minecraft:mrmonster_sully"')
foreach ($dir in $Yml) {
    $f = "$dir\mrmonster.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
    $at = $lines.IndexOf('  sully:'); if ($at -lt 0) { throw "no sully in $f" }
    $stop = $at + 1; while ($stop -lt $lines.Count -and $lines[$stop] -match '^\s{4}') { $stop++ }
    $ai = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($lines[$i] -match '^    armor:') { $ai = $i; break } }
    if ($ai -lt 0) { $ai = $stop }
    $aend = $ai + 1; while ($aend -lt $stop -and $lines[$aend] -match '^\s{6}') { $aend++ }
    $lines.RemoveRange($ai, $aend - $ai); $lines.InsertRange($ai, [string[]]$arm)
    [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'
