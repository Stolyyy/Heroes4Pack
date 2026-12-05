# Karakot "End of Z" skin: Goku's teal sleeveless gi from the end of Dragon Ball Z / Super.
# Built, like the gi itself (gi_reshade.ps1), from the pack's leather armour so it has the same shading as every
# other hero's armour - each leather grey goes onto a hand-made ramp by lightness, inside the gi's silhouette:
#   humanoid (chest/boots layer): blue gi -> teal; open V neck showing the chest; bare arms with orange wristbands;
#     white sash with a knot and hanging tails; lower legs -> orange shin wraps over black boots.
#   humanoid_leggings: orange pants -> dark green.
# Bare skin uses the five skin shades and muscle layout of the Mastered UI top (ui_torn_fix.ps1).
# Also writes: equipment/karakot_eoz.json, item cases (eoz + ult_eoz), both karakot.yml copies. Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"

function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
function Key($c) { '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B }
function Open-Bmp($f) { $s = [Drawing.Bitmap]::FromFile($f); $b = New-Object Drawing.Bitmap $s.Width, $s.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); $g = [Drawing.Graphics]::FromImage($b); $g.DrawImage($s, 0, 0, $s.Width, $s.Height); $g.Dispose(); $s.Dispose(); $b }
function Save-Png($b, $f) { $ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); [IO.File]::WriteAllBytes($f, $ms.ToArray()); $b.Dispose() }
function Map-Rect($b, $x0, $y0, $x1, $y1, $map) { for ($y = $y0; $y -lt $y1; $y++) { for ($x = $x0; $x -lt $x1; $x++) { $c = $b.GetPixel($x, $y); if ($c.A -eq 0) { continue }; $n = $map[(Key $c)]; if ($n) { $b.SetPixel($x, $y, (Hex $n)) } } } }

# gi blues (light C, base A, mid D, dark B) -> teal / black / orange
$TEAL = @{ '5E86E0' = '52BFCC'; '3A62C8' = '2A9AAE'; '2C44A8' = '1E7689'; '1E2A78' = '12505D' }
$BOOT = @{ '5E86E0' = '44444F'; '3A62C8' = '2C2C35'; '2C44A8' = '1F1F26'; '1E2A78' = '141418' }
$WRAP = @{ '5E86E0' = 'FFB04A'; '3A62C8' = 'F28C24'; '2C44A8' = 'D9701C'; '1E2A78' = 'B05516' }
$SKIN = @{ 1 = 'EBB28E'; 2 = 'EBA38E'; 3 = 'DB8E79'; 4 = 'CD7760'; 5 = 'B85843' }
$ORNG = @{ 1 = 'FFB04A'; 2 = 'F28C24'; 3 = 'E27B1F'; 4 = 'C9661A'; 5 = 'A85014' }
$WHITE = @{ 1 = 'FFFFFF'; 2 = 'EEF0F4'; 3 = 'D6DAE2'; 4 = 'B5BCC9'; 5 = '8F98A8' }
$skinShade = @{}; foreach ($k in $SKIN.Keys) { $skinShade[$SKIN[$k]] = $k }

. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Ramp-Rect + $RAMP
$ARM = "$A\textures\models\armor"
$l1 = Open-Bmp "$ARM\leather_layer_1.png"; $mask = Open-Bmp "$Pack\_art\_backup\karakot_gi_humanoid.png"
$b = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$torn = Open-Bmp "$EQ\humanoid\karakot_ui_torn.png"    # its arms are bare, cleanly shaded skin

# ---- boots: lower legs (x0-31, y52-63) - shin wraps above, black boots below; leg top/bottom faces (y32-39)
Ramp-Rect $l1 $b 0 52 32 57 $RAMP.orange $mask
Ramp-Rect $l1 $b 0 57 32 64 $RAMP.black $mask
Ramp-Rect $l1 $b 8 32 16 40 $RAMP.orange $mask    # top of the wraps
Ramp-Rect $l1 $b 16 32 24 40 $RAMP.black $mask    # soles
# wrap bands: every other row a shade darker so it reads as wound cloth
for ($y = 52; $y -lt 57; $y += 2) { for ($x = 0; $x -lt 32; $x++) { $c = $b.GetPixel($x, $y); if ($c.A -gt 0) { $b.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]($c.R * 0.85), [int]($c.G * 0.85), [int]($c.B * 0.85))) } } }

# ---- the gi itself: everything else teal
Ramp-Rect $l1 $b 32 32 80 64 $RAMP.teal $mask
Ramp-Rect $l1 $b 80 32 112 64 $RAMP.teal $mask
# ---- arms (x80-111, y40-63): half sleeves, then bare forearms
# half sleeves: teal down to mid upper arm (rows 40-49, the leather-shaded teal already painted), hem in shadow,
# bare skin below. (A short shoulder cap read as shoulder pads; fully bare arms clipped into the chest.)
# The bare skin and the wristbands are the leather armour's own arm shading on hue-shifted skin / orange ramps,
# like the rest of the gi (the torn top's flat cylinder shading didn't match Smash Heroes armour).
$SKINRAMP = @('B85843', 'CD7760', 'DB8E79', 'EBA38E', 'EBB28E')   # the face's / fist's five skin shades
$armMask = New-Object Drawing.Bitmap 128, 64; for ($x = 80; $x -lt 112; $x++) { for ($y = 32; $y -lt 64; $y++) { $armMask.SetPixel($x, $y, [Drawing.Color]::White) } }
Ramp-Rect $l1 $b 80 50 112 64 $SKINRAMP $armMask   # forearm + hand
Ramp-Rect $l1 $b 80 56 112 60 @('9A3A0E', 'C25218', 'DE6E1E', 'F08A2C', 'F8A848') $armMask   # wristbands
Ramp-Rect $l1 $b 96 32 104 40 $SKINRAMP $armMask   # under the hand
for ($x = 80; $x -lt 112; $x++) { foreach ($y in 56, 59) { $c = $b.GetPixel($x, $y); $b.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]($c.R * 0.85), [int]($c.G * 0.85), [int]($c.B * 0.85))) } }   # band edges
for ($x = 80; $x -lt 112; $x++) { $c = $b.GetPixel($x, 49); $b.SetPixel($x, 49, [Drawing.Color]::FromArgb(255, [int]($c.R * 0.6), [int]($c.G * 0.6), [int]($c.B * 0.6))) }
$armMask.Dispose(); $torn.Dispose()
$l1.Dispose(); $mask.Dispose()

# ---- open V neck on the front (x40-55, y40-51): skin inside the V (pecs, sternum, first abs), teal lapels
$front = @('3222223333222223', '3221111221111223', '3211111221111123', '3212111331112123', '3222212332122223', '3222222332222223',
    '3322222332222233', '4344444334444434', '4333333443333334', '4311112442111134', '4322223443222234', '4333334444333334')
for ($r = 0; $r -lt 12; $r++) {
    $half = 6.5 - $r * 0.55                    # V: wide at the collar, closing at the sternum
    for ($c = 0; $c -lt 16; $c++) {
        $d = [Math]::Abs($c - 7.5)
        if ($d -lt $half) { $b.SetPixel(40 + $c, 40 + $r, (Hex $SKIN[[int][string]$front[$r][$c]])) }
        elseif ($d -lt $half + 1) { $b.SetPixel(40 + $c, 40 + $r, (Hex '12505D')) }   # lapel edge in shadow
    }
}
# skin of the neck on the top face (x40-55, y32-39), the shoulders stay teal
for ($c = 5; $c -le 10; $c++) { for ($y = 36; $y -lt 40; $y++) { $b.SetPixel(40 + $c, $y, (Hex $SKIN[2])) } }

# ---- white sash round the waist (body x32-79, rows 53-56), knot front-left with two tails hanging down
$sashRow = @{ 53 = 2; 54 = 1; 55 = 3; 56 = 4 }
foreach ($y in 53..56) { for ($x = 32; $x -lt 80; $x++) { $b.SetPixel($x, $y, (Hex $WHITE[$sashRow[$y]])) } }
$knot = @('..2112..', '.211112.', '.211113.', '.321134.', '..3443..')   # rows 52-56 at front x44-51
for ($r = 0; $r -lt $knot.Count; $r++) { for ($c = 0; $c -lt 8; $c++) { $ch = $knot[$r][$c]; if ($ch -ne '.') { $b.SetPixel(44 + $c, 52 + $r, (Hex $WHITE[[int][string]$ch])) } } }
foreach ($tail in @(@(44, 1), @(50, 0))) {   # (x, lean): two tails from the knot to the hem
    for ($y = 57; $y -lt 64; $y++) {
        $x = $tail[0] - [int](($y - 57) * $tail[1] / 3)
        $b.SetPixel($x, $y, (Hex $WHITE[2])); $b.SetPixel($x + 1, $y, (Hex $WHITE[4]))
    }
}
New-Item -ItemType Directory -Force "$EQ\humanoid", "$EQ\humanoid_leggings" | Out-Null
Save-Png $b "$EQ\humanoid\karakot_eoz.png"

# ---- pants: orange -> dark green (light D, E, base B, A, dark C)
$l2 = Open-Bmp "$ARM\leather_layer_2.png"; $mask = Open-Bmp "$Pack\_art\_backup\karakot_gi_humanoid_leggings.png"
$p = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
Ramp-Rect $l2 $p 0 0 128 64 $RAMP.green $mask; $l2.Dispose(); $mask.Dispose()
Save-Png $p "$EQ\humanoid_leggings\karakot_eoz.png"
[IO.File]::WriteAllText("$A\equipment\karakot_eoz.json", '{"layers":{"humanoid":[{"texture":"minecraft:karakot_eoz"}],"humanoid_leggings":[{"texture":"minecraft:karakot_eoz"}]}}', $enc)

# ---- item cases: eoz = default Goku (head, fist, ki), ult_eoz = Mastered Ultra Instinct's (end of the story: silver head, white ki)
foreach ($f in Get-ChildItem "$A\items" -Filter *.json) {
    $j = Get-Content $f.FullName -Raw | ConvertFrom-Json; if (-not $j.model.cases) { continue }; $changed = $false
    foreach ($pair in @(@('default', 'eoz'), @('ult_ultrainstinct', 'ult_eoz'))) {
        foreach ($c in @($j.model.cases)) {
            foreach ($w in @($c.when)) {
                if ($w -match "^karakot_([a-z]+)_$($pair[0])$") {
                    $nw = "karakot_$($Matches[1])_$($pair[1])"
                    $j.model.cases = @($j.model.cases | ? { @($_.when) -notcontains $nw })
                    $n = $c | ConvertTo-Json -Depth 50 | ConvertFrom-Json; $n.when = $nw
                    # own fist: goku_hand remapped to the face's skin shades (textures item/kakarot/skins/eoz/hand.png)
                    if ($Matches[1] -eq 'item' -and $n.model.model -eq 'karakot/karakotfist') { $n.model.model = 'karakot/skins/eoz_fist' }
                    $j.model.cases = @($j.model.cases) + $n; $changed = $true
                }
            }
        }
    }
    if ($changed) { [IO.File]::WriteAllText($f.FullName, ($j | ConvertTo-Json -Depth 100), $enc) }
}

# ---- ymls
$arm = @('    armor:', '      chest:', '        equipment: "minecraft:karakot_eoz"', '      legs:', '        equipment: "minecraft:karakot_eoz"', '      boots:', '        equipment: "minecraft:karakot_eoz"')
$blocks = [ordered]@{
    'eoz'     = @('  eoz:', '    name: "EOZ"', '    rarity: legendary') + $arm
    'ult_eoz' = @('  ult_eoz: # Mastered Ultra Instinct in the End of Z gi, only while the ult is active', '    hidden: true') + $arm }
foreach ($dir in $Yml) {
    $f = "$dir\karakot.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
    foreach ($id in $blocks.Keys) {
        $at = -1; for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match "^  $($id):") { $at = $i; break } }
        if ($at -ge 0) { $stop = $at + 1; while ($stop -lt $lines.Count -and $lines[$stop] -match '^\s{4}') { $stop++ }; $lines.RemoveRange($at, $stop - $at) }
    }
    $end = $lines.IndexOf('skins:') + 1; while ($end -lt $lines.Count -and ($lines[$end] -match '^\s' -or $lines[$end] -eq '')) { $end++ }
    while ($lines[$end - 1] -eq '') { $end-- }
    foreach ($id in $blocks.Keys) { $lines.InsertRange($end, [string[]]$blocks[$id]); $end += $blocks[$id].Count }
    [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'
