# Karakot "Ultra Instinct" skin, base form: Goku's regular Super-era gi (equipment karakot_ui_gi) - orange gi top with a
# V neck over a blue undershirt whose sleeves end at mid upper arm, bare forearms with blue wristbands, the "go" kanji
# patch on the left chest, blue sash at the waist with a knot, orange pants, blue boots with a red stripe, rope tie and
# red sole.
# Every material is the pack's leather armour shading put onto a hue-shifted ramp by lightness (like gi_reshade /
# eoz_gi / bomber_gi), then each pixel picks its material from a hand-drawn layout of the 2x armour texture.
# Sets ultrainstinct chest+legs and ult_ultrainstinct legs to it in both karakot.yml copies (boots stay the Mastered UI
# ones the user asked for; the ult top stays the torn one). Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Hex, Open-Bmp, Save-Png, Ramp-Rect, $RAMP

$MAT = [ordered]@{
    orange = @('6A2606', '9A3A08', 'C4520E', 'E26A14', 'F2821E', 'F99A30', 'FCB24C', 'FFCA70')
    blue   = @('0B1238', '15215E', '1E2F80', '2A42A0', '3A5AC0', '4C72D6', '5E86E0')   # Goku's deep blue, no pale top end
    skin   = @('B85843', 'CD7760', 'DB8E79', 'EBA38E', 'EBB28E')
    white  = @('C6CCD6', 'E4E8EE', 'F8F9FB', 'FFFFFF')
    red    = @('5C0E16', '7E131D', 'A01A24', 'C0222C', 'D8343A')
    rope   = @('7A5A2E', '9C7840', 'BE9A5A', 'D8B878')
}
$full = New-Object Drawing.Bitmap 128, 64; for ($x = 0; $x -lt 128; $x++) { for ($y = 32; $y -lt 64; $y++) { $full.SetPixel($x, $y, [Drawing.Color]::White) } }
$l1 = Open-Bmp "$ARM\leather_layer_1.png"; $L = @{}
foreach ($m in $MAT.Keys) {
    $L[$m] = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    Ramp-Rect $l1 $L[$m] 32 32 112 64 $MAT[$m] $full      # body + arms
    Ramp-Rect $l1 $L[$m] 0 32 32 64 $MAT[$m] $full        # legs
}
$l1.Dispose()

# ---- material per pixel. Body front x40-55 / sides 32-39, 56-63 / back 64-79, rows 40-63; body top x40-55 y32-39;
# arms x80-111 rows 40-63 (top 88-95 / under-hand 96-103 at y32-39); legs x0-31 (boots rows 52-63: outer 0-7,
# front 8-15, inner 16-23, back 24-31; top 8-15 / sole 16-23 at y32-39).
$kanji = @('.WWW.', 'WKKKW', 'WKWKW', 'WKKWW', '.WWW.')   # the "go" patch, wearer's left chest (front cols 1-5, rows 48-52)
$knot = @('.BB..', 'BBBB.', 'BBBBB', '.BBB.', '.B.B.', '.B.B.', '.B..B', '.B..B', 'B...B', 'B...B')   # front cols 4-8, rows 55-63: knot on the sash + two tails over the gi below
function Pick([int]$x, [int]$y) {
    if ($x -lt 32) {
        if ($y -lt 40) { if ($x -ge 8 -and $x -lt 16) { return 'blue' } elseif ($x -ge 16 -and $x -lt 24) { return 'red' } else { return $null } }
        if ($y -lt 52) { return $null }
        if ($y -eq 63) { return 'red' }                                   # sole edge
        if ($y -eq 60) { return 'rope' }                                  # rope tie round the ankle
        if (($x -eq 11 -or $x -eq 12) -and $y -ge 53) { return 'red' }    # red stripe up the front
        return 'blue'
    }
    if ($x -lt 80) {
        if ($y -lt 40) {
            if ($x -ge 45 -and $x -le 50 -and $y -ge 36) { return 'blue' }   # undershirt collar
            return 'orange'
        }
        $r = $y - 40
        if ($x -ge 40 -and $x -lt 56) {
            $c = $x - 40
            if ($r -ge 15) { $kr = $r - 15; $kc = $c - 4; if ($kr -lt $knot.Count -and $kc -ge 0 -and $kc -lt 5 -and $knot[$kr][$kc] -eq 'B') { return 'knot' } }
            if ($r -ge 16 -and $r -le 20) { return 'blue' }                # sash
            if ($r -ge 8 -and $r -le 12 -and $c -ge 1 -and $c -le 5) { $ch = $kanji[$r - 8][$c - 1]; if ($ch -eq 'W') { return 'white' }; if ($ch -eq 'K') { return 'kanji' } }   # texture's low cols = wearer's left
            if ($r -le 8) { $half = 5.0 - $r * 0.6;   <# shallow V: a deep one looked off on the blocky torso #> $d = [Math]::Abs($c - 7.5); if ($d -lt $half) { return 'blue' }; if ($d -lt $half + 1) { return 'lapel' } }

            return 'orange'
        }
        if ($r -ge 16 -and $r -le 20) { return 'blue' }
        return 'orange'
    }
    if ($x -lt 112) {
        if ($y -lt 40) { if ($x -ge 88 -and $x -lt 96) { return 'blue' }; if ($x -ge 96 -and $x -lt 104) { return 'skin' }; return $null }
        $r = $y - 40
        if ($r -le 9) { return 'blue' }                                   # undershirt sleeve to mid upper arm
        if ($r -ge 16 -and $r -le 19) { return 'blue' }                   # wristband
        return 'skin'
    }
    return $null
}
# ---- the Mastered UI ult top: the gi top ripped away - the blue undershirt (sleeveless, ragged at the shoulders) with
# torn orange remnants hanging over the sash, bare arms, wristbands. Same sash, knot and boots as the gi.
$jag = @(1, 3, 0, 2, 3, 1, 0, 2, 1, 2)                    # ragged top edge of the orange remnants, per column
function Pick-Torn([int]$x, [int]$y) {
    if ($x -lt 32) { return (Pick $x $y) }
    if ($x -lt 80) {
        if ($y -lt 40) { if ($x -ge 45 -and $x -le 50 -and $y -ge 36) { return 'skin' }; return 'blue' }   # neck hole
        $r = $y - 40
        if ($x -ge 40 -and $x -lt 56) {
            $c = $x - 40
            if ($r -ge 15) { $kr = $r - 15; $kc = $c - 4; if ($kr -lt $knot.Count -and $kc -ge 0 -and $kc -lt 5 -and $knot[$kr][$kc] -eq 'B') { return 'knot' } }
            if (($r -eq 0 -and $c -ge 6 -and $c -le 9) -or ($r -eq 1 -and $c -ge 7 -and $c -le 8)) { return 'skin' }   # crew neck dip
        }
        if ($r -ge 16 -and $r -le 20) { return 'blue' }                # sash
        if ($r -ge 21) { return 'orange' }
        if ($r -ge 11 + $jag[$x % $jag.Count]) { return 'rag' }        # torn gi remnant above the sash
        return 'blue'
    }
    if ($x -lt 112) {
        if ($y -lt 40) { if ($x -ge 88 -and $x -lt 96) { return 'blue' }; if ($x -ge 96 -and $x -lt 104) { return 'skin' }; return $null }
        $r = $y - 40
        if ($r -le 2 -or ($r -eq 3 -and ($x % 3) -ne 0) -or ($r -eq 4 -and ($x % 4) -eq 1)) { return 'blue' }   # ragged sleeveless shoulder
        if ($r -ge 16 -and $r -le 19) { return 'blue' }                # wristband
        return 'skin'
    }
    return $null
}

foreach ($variant in @(@('Pick', 'karakot_ui_gi'), @('Pick-Torn', 'karakot_ui_ult'))) {
$b = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
function Put($x, $y, $c, $f) { if ($c.A -gt 0) { $b.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]($c.R * $f), [int]($c.G * $f), [int]($c.B * $f))) } }
for ($x = 0; $x -lt 128; $x++) { for ($y = 32; $y -lt 64; $y++) {
    $m = & $variant[0] $x $y; if (-not $m) { continue }
    switch ($m) {
        'lapel' { Put $x $y $L.orange.GetPixel($x, $y) 0.62 }           # lapel edge in shadow
        'kanji' { Put $x $y (Hex '1C1C22') 1.0 }
        'rag'   { Put $x $y $L.orange.GetPixel($x, $y) $(if ($y -eq 40 + 11 + $jag[$x % $jag.Count]) { 0.7 } else { 1.0 }) }   # frayed edge in shadow
        'knot'  { Put $x $y $L.blue.GetPixel($x, $y) 1.18 }               # the knot sits proud of the sash, catching light
        default { Put $x $y $L[$m].GetPixel($x, $y) 1.0 }
    }
} }
for ($x = 32; $x -lt 80; $x++) { $c = $b.GetPixel($x, 56); Put $x 56 $c 0.8; $c = $b.GetPixel($x, 60); Put $x 60 $c 0.7; $c = $b.GetPixel($x, 61); Put $x 61 $c 0.8 }   # sash edges + shadow under it
for ($x = 80; $x -lt 112; $x++) { if ($variant[0] -eq 'Pick') { $c = $b.GetPixel($x, 49); Put $x 49 $c 0.6 }; foreach ($y in 56, 59) { $c = $b.GetPixel($x, $y); Put $x $y $c 0.82 } }   # sleeve hem, wristband edges
for ($x = 0; $x -lt 32; $x++) { $c = $b.GetPixel($x, 52); Put $x 52 $c 0.7 }    # pants overhang shadow on the boots
New-Item -ItemType Directory -Force "$EQ\humanoid", "$EQ\humanoid_leggings" | Out-Null
Save-Png $b "$EQ\humanoid\$($variant[1]).png"; $b.Dispose()
}
foreach ($k in @($L.Keys)) { $L[$k].Dispose() }; $full.Dispose()

# ---- pants: orange
$l2 = Open-Bmp "$ARM\leather_layer_2.png"; $mask = Open-Bmp "$Pack\_art\_backup\karakot_gi_humanoid_leggings.png"
$p = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
Ramp-Rect $l2 $p 0 0 128 64 $MAT.orange $mask; $l2.Dispose(); $mask.Dispose()
Save-Png $p "$EQ\humanoid_leggings\karakot_ui_gi.png"; $p.Dispose()
[IO.File]::WriteAllText("$A\equipment\karakot_ui_ult.json", '{"layers":{"humanoid":[{"texture":"minecraft:karakot_ui_ult"}],"humanoid_leggings":[{"texture":"minecraft:karakot_ui_gi"}]}}', $enc)
[IO.File]::WriteAllText("$A\equipment\karakot_ui_gi.json", '{"layers":{"humanoid":[{"texture":"minecraft:karakot_ui_gi"}],"humanoid_leggings":[{"texture":"minecraft:karakot_ui_gi"}]}}', $enc)

# ---- ymls: point the given slots of the two UI skins at the new gi (only the equipment line under that slot)
$slots = @{ 'ultrainstinct' = @('chest', 'legs'); 'ult_ultrainstinct' = @('chest', 'legs') }
foreach ($dir in $Yml) {
    $f = "$dir\karakot.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = @($t -split "`r?`n")
    foreach ($id in $slots.Keys) {
        $at = -1; for ($i = 0; $i -lt $lines.Count; $i++) { if ($lines[$i] -match "^  $($id):") { $at = $i; break } }
        if ($at -lt 0) { throw "no $id in $f" }
        $stop = $at + 1; while ($stop -lt $lines.Count -and $lines[$stop] -match '^\s{4}') { $stop++ }
        foreach ($slot in $slots[$id]) {
            for ($i = $at; $i -lt $stop - 1; $i++) {
                if ($lines[$i] -match "^      $($slot):" -and $lines[$i + 1] -match '^        equipment:') { $lines[$i + 1] = $(if ($id -eq 'ult_ultrainstinct' -and $slot -eq 'chest') { '        equipment: "minecraft:karakot_ui_ult"' } else { '        equipment: "minecraft:karakot_ui_gi"' }) }
            }
        }
    }
    [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'
