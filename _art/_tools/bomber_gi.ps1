# Karakot "Bomber Jacket" skin: Goku's casual outfit (open orange bomber jacket with black ribbed collar/waistband and
# black sleeves with a round "59" patch, white tee, brown belt with a gold buckle, pale green slacks, brown/white
# sneakers), Super Saiyan already in base form.
# Every material is the pack's leather armour shading put onto a hue-shifted ramp by lightness (like gi_reshade /
# eoz_gi), then each pixel picks its material from a hand-drawn layout of the 2x armour texture.
# Also writes equipment/karakot_bomber.json, item cases (bomber + ult_bomber, both cloned from the Super Saiyan 'ult'
# cases, fist = the skin-toned eoz fist) and both karakot.yml copies. Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
. "$PSScriptRoot\gi_reshade.ps1" -Pack $Pack -FunctionsOnly     # Hex, Open-Bmp, Save-Png, Ramp-Rect, $RAMP

$MAT = [ordered]@{
    orange = @('5A1E06', '8A3008', 'B4460C', 'D45E12', 'EC7618', 'F68E26', 'FBA640', 'FFBE62')
    black  = @('0A0C14', '10131D', '171B28', '1F2434', '282E40', '323A4E', '3E475E', '4C566E')   # navy-black sleeves/collar
    white  = @('9AA2B2', 'B2B9C6', 'C6CCD6', 'D6DBE3', 'E4E8EE', 'EFF2F5', 'F8F9FB', 'FFFFFF')
    skin   = @('B85843', 'CD7760', 'DB8E79', 'EBA38E', 'EBB28E')
    brown  = @('2E1608', '43220E', '5A3014', '70401C', '865226', '9C6432')
    gold   = @('7A5410', '9E7018', 'C49428', 'E0B640', 'F4D468')
    green  = @('4A6428', '5C7A30', '70903A', '86A646', '9CBA56', 'B2CC6A', 'C6DC84', 'D8EAA2')
    red    = @('7E131D', 'A01A24', 'C0222C', 'D8343A')
    shoe   = @('3A1E10', '522A16', '6A381C', '824624', '98562E')
}
$full = New-Object Drawing.Bitmap 128, 64; for ($x = 0; $x -lt 128; $x++) { for ($y = 32; $y -lt 64; $y++) { $full.SetPixel($x, $y, [Drawing.Color]::White) } }
$l1 = Open-Bmp "$ARM\leather_layer_1.png"; $L = @{}
foreach ($m in $MAT.Keys) {
    $L[$m] = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    Ramp-Rect $l1 $L[$m] 32 32 112 64 $MAT[$m] $full      # body + arms
    Ramp-Rect $l1 $L[$m] 0 32 32 64 $MAT[$m] $full        # legs
}
$l1.Dispose()

# ---- which material each pixel is (null = leave transparent). Body front x40-55 / sides 32-39, 56-63 / back 64-79,
# rows 40-63; body top face x40-55 y32-39; arms x80-111 rows 40-63 (outer 80-87, front 88-95, inner 96-103,
# back 104-111), arm top 88-95 / under-hand 96-103 at y32-39; legs x0-31 (boots part rows 52-63, top 8-15, sole 16-23).
$lapel = @{ 0 = @(1, 2, 3, 4, 11, 12, 13, 14); 1 = @(2, 3, 4, 11, 12, 13); 2 = @(3, 4, 11, 12); 3 = @(4, 11) }
$patch = @('.RRRR.', 'RWWWWR', 'RWKKWR', 'RWKKWR', 'RWWWWR', '.RRRR.')
function Pick([int]$x, [int]$y) {
    if ($x -lt 32) {                                                     # legs / shoes
        if ($y -lt 40) { if ($x -ge 8 -and $x -lt 16) { return 'green' } elseif ($x -ge 16 -and $x -lt 24) { return 'shoe' } else { return $null } }
        if ($y -lt 52) { return $null }
        if ($y -le 59) { return 'green' }
        if ($y -eq 60) { return 'white' }; if ($y -eq 61 -and (($x % 8) -ge 3 -and ($x % 8) -le 4)) { return 'white' }   # white upper / tongue
        return 'shoe'
    }
    if ($x -lt 80) {                                                     # body
        if ($y -lt 40) {
            if ($x -ge 40 -and $x -lt 56) { $c = $x - 40; if ($c -ge 6 -and $c -le 9 -and $y -ge 36) { return 'skin' }; if ($c -ge 4 -and $c -le 11 -and $y -ge 34) { return 'black' }; return 'orange' }
            return 'orange'
        }
        $r = $y - 40
        if ($x -ge 40 -and $x -lt 56) {                                  # front: open jacket over the tee
            $c = $x - 40
            if ($c -ge 5 -and $c -le 10) {
                if ($r -ge 19 -and $r -le 20) { if ($c -eq 7 -or $c -eq 8) { return 'gold' }; return 'brown' }
                if ($r -ge 21) { return 'green' }
                if ($r -le 1 -and $c -ge 6 -and $c -le 9) { return 'skin' }
                return 'white'
            }
            if ($lapel.ContainsKey($r) -and $lapel[$r] -contains $c) { return 'black' }
            if ($r -ge 20) { return 'rib' }
            return 'orange'
        }
        if ($r -ge 20) { return 'rib' }
        if ($x -ge 64 -and (($r -eq 0 -and $x -ge 68 -and $x -le 75) -or ($r -eq 1 -and $x -ge 69 -and $x -le 74))) { return 'black' }   # collar tab at the back of the neck only
        return 'orange'
    }
    if ($x -lt 112) {                                                    # arms
        if ($y -lt 40) { if ($x -ge 88 -and $x -lt 96) { return 'black' }; if ($x -ge 96 -and $x -lt 104) { return 'skin' }; return $null }
        $r = $y - 40
        if ($r -ge 22) { return 'skin' }
        if ($r -ge 18) { return 'rib' }
        if ($x -ge 81 -and $x -le 86 -and $r -ge 4 -and $r -le 9) {     # "59" patch on the outer face
            $ch = $patch[$r - 4][$x - 81]; if ($ch -eq 'R') { return 'red' }; if ($ch -eq 'W') { return 'white' }; if ($ch -eq 'K') { return 'black' }
        }
        return 'black'
    }
    return $null
}
$b = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($x = 0; $x -lt 128; $x++) { for ($y = 32; $y -lt 64; $y++) {
    $m = Pick $x $y; if (-not $m) { continue }
    if ($m -eq 'rib') { $c = $L.black.GetPixel($x, $y); if ($c.A -eq 0) { continue }; $f = if ($x % 2) { 0.7 } else { 1.0 }; $b.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]($c.R * $f), [int]($c.G * $f), [int]($c.B * $f))); continue }
    $c = $L[$m].GetPixel($x, $y); if ($c.A -gt 0) { $b.SetPixel($x, $y, $c) }
} }
function Shade($x, $y, $f) { $c = $b.GetPixel($x, $y); if ($c.A -gt 0) { $b.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]($c.R * $f), [int]($c.G * $f), [int]($c.B * $f))) } }
for ($y = 44; $y -lt 60; $y++) { Shade 44 $y 0.72; Shade 51 $y 0.72 }               # jacket front edges / zip lines
foreach ($c in 1, 2, 3, 12, 13, 14) { Shade (40 + $c) 50 0.68 }                     # pocket flaps
for ($x = 0; $x -lt 32; $x++) { Shade $x 52 0.75 }                                  # pants hem shadow at the top of the shoes
New-Item -ItemType Directory -Force "$EQ\humanoid", "$EQ\humanoid_leggings" | Out-Null
Save-Png $b "$EQ\humanoid\karakot_bomber.png"; $b.Dispose(); foreach ($k in @($L.Keys)) { $L[$k].Dispose() }; $full.Dispose()

# ---- slacks: pale green
$l2 = Open-Bmp "$ARM\leather_layer_2.png"; $mask = Open-Bmp "$Pack\_art\_backup\karakot_gi_humanoid_leggings.png"
$p = New-Object Drawing.Bitmap 128, 64, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
Ramp-Rect $l2 $p 0 0 128 64 $MAT.green $mask; $l2.Dispose(); $mask.Dispose()
Save-Png $p "$EQ\humanoid_leggings\karakot_bomber.png"; $p.Dispose()
[IO.File]::WriteAllText("$A\equipment\karakot_bomber.json", '{"layers":{"humanoid":[{"texture":"minecraft:karakot_bomber"}],"humanoid_leggings":[{"texture":"minecraft:karakot_bomber"}]}}', $enc)

# ---- base head: the Super Saiyan head with pale, creamy Full Power hair (exact hex map of goku_saiyan's 5 hair yellows)
$PALE = @{ 'E8DB6A' = 'FFFCE6'; 'E1D24B' = 'FBF3B0'; 'D6C846' = 'F2E588'; 'CDB700' = 'E2CF62'; 'D19C47' = 'D6B266' }
$hs = [Drawing.Bitmap]::FromFile("$A\textures\item\kakarot\goku_saiyan.png")
$hb = New-Object Drawing.Bitmap $hs.Width, $hs.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); $hg = [Drawing.Graphics]::FromImage($hb); $hg.DrawImage($hs, 0, 0, $hs.Width, $hs.Height); $hg.Dispose(); $hs.Dispose()
for ($x = 0; $x -lt $hb.Width; $x++) { for ($y = 0; $y -lt $hb.Height; $y++) {
    $c = $hb.GetPixel($x, $y); if ($c.A -eq 0) { continue }
    $n = $PALE['{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B]; if ($n) { $hb.SetPixel($x, $y, [Drawing.Color]::FromArgb($c.A, (Hex $n).R, (Hex $n).G, (Hex $n).B)) }
} }
New-Item -ItemType Directory -Force "$A\textures\item\kakarot\skins\bomber" | Out-Null
Save-Png $hb "$A\textures\item\kakarot\skins\bomber\pale.png"; $hb.Dispose()
[IO.File]::WriteAllText("$A\models\karakot\skins\bomber_head.json", '{"parent":"minecraft:karakot/karakotheadult","textures":{"texture":"item/kakarot/skins/bomber/pale","particle":"item/kakarot/skins/bomber/pale"}}', $enc)

# ---- base ki: the Super Saiyan ki blast (ki_blast_saiyan, animated) in the same pale lemon as the base hair
$PALEKI = @{ 'EFC840' = 'F2DE8A'; 'EFD341' = 'F4E494'; 'EFDD41' = 'F6EA9C'; 'F4D950' = 'F7E6A2'; 'F4E350' = 'F8EEAA'; 'F9E95F' = 'FBF2B8'; 'FBEF87' = 'FDF6CC'; 'FCF4AF' = 'FEF9DE'; 'FEFAD7' = 'FFFDEE' }
$ks = [Drawing.Bitmap]::FromFile("$A\textures\item\kakarot\ki_blast_saiyan.png")
$kb = New-Object Drawing.Bitmap $ks.Width, $ks.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); $kg = [Drawing.Graphics]::FromImage($kb); $kg.DrawImage($ks, 0, 0, $ks.Width, $ks.Height); $kg.Dispose(); $ks.Dispose()
for ($x = 0; $x -lt $kb.Width; $x++) { for ($y = 0; $y -lt $kb.Height; $y++) {
    $c = $kb.GetPixel($x, $y); if ($c.A -eq 0) { continue }
    $n = $PALEKI['{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B]; if ($n) { $hc = Hex $n; $kb.SetPixel($x, $y, [Drawing.Color]::FromArgb($c.A, $hc.R, $hc.G, $hc.B)) }
} }
Save-Png $kb "$A\textures\item\kakarot\skins\bomber\ki.png"; $kb.Dispose()
Copy-Item "$A\textures\item\kakarot\ki_blast_saiyan.png.mcmeta" "$A\textures\item\kakarot\skins\bomber\ki.png.mcmeta" -Force
[IO.File]::WriteAllText("$A\models\karakot\skins\bomber_ki.json", '{"parent":"minecraft:karakot/kiult","textures":{"texture":"item/kakarot/skins/bomber/ki","glass_blue":"item/kakarot/ki_blast_trail"}}', $enc)

# ---- item cases: both forms Super Saiyan (cloned from 'ult'), fist in the face's skin tones
foreach ($f in Get-ChildItem "$A\items" -Filter *.json) {
    $j = Get-Content $f.FullName -Raw | ConvertFrom-Json; if (-not $j.model.cases) { continue }; $changed = $false
    foreach ($nwSkin in 'bomber', 'ult_bomber') {
        foreach ($c in @($j.model.cases)) { foreach ($w in @($c.when)) {
            if ($w -match '^karakot_([a-z]+)_ult$') {
                $nw = "karakot_$($Matches[1])_$nwSkin"
                $j.model.cases = @($j.model.cases | ? { @($_.when) -notcontains $nw })
                $n = $c | ConvertTo-Json -Depth 50 | ConvertFrom-Json; $n.when = $nw
                if ($Matches[1] -eq 'item' -and $n.model.model -eq 'karakot/karakotfist') { $n.model.model = 'karakot/skins/eoz_fist' }
                # ult: the boss mode pack's taller, spikier Super Saiyan head (oak_sapling + gokusian -> skins/ssj2_head)
                if ($nwSkin -eq 'ult_bomber' -and $Matches[1] -eq 'head') { $n.model.model = 'karakot/skins/ssj2_head' }
                if ($nwSkin -eq 'bomber' -and $Matches[1] -eq 'head') { $n.model.model = 'karakot/skins/bomber_head' }   # pale Full Power hair
                if ($nwSkin -eq 'bomber' -and $Matches[1] -eq 'ki') { $n.model.model = 'karakot/skins/bomber_ki' }   # pale ki to match
                $j.model.cases = @($j.model.cases) + $n; $changed = $true
            }
        } }
    }
    if ($changed) { [IO.File]::WriteAllText($f.FullName, ($j | ConvertTo-Json -Depth 100), $enc) }
}

# ---- ymls
$arm = @('    armor:', '      chest:', '        equipment: "minecraft:karakot_bomber"', '      legs:', '        equipment: "minecraft:karakot_bomber"', '      boots:', '        equipment: "minecraft:karakot_bomber"')
$blocks = [ordered]@{
    'bomber'     = @('  bomber: # Goku''s casual bomber jacket outfit, Super Saiyan in base form', '    name: "Bomber Jacket"', '    rarity: legendary') + $arm
    'ult_bomber' = @('  ult_bomber: # taller, spikier Super Saiyan hair while the ult is active', '    hidden: true') + $arm }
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
