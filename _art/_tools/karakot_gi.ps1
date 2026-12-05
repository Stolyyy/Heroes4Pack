param([string]$Equip, [string]$Orig)
# Karakot's (Goku's) gi: the Smash pack's own Karakot armour recoloured to Goku's gi colours, plus the UI ult's ripped top:
#   humanoid/karakot_gi.png           orange gi top, blue undershirt collar + sleeves, Kame symbol, blue sash + wristbands,
#                                     blue boots with a white top trim and the red tie (boots use this layer's leg boxes)
#   humanoid_leggings/karakot_gi.png  orange pants
#   humanoid/karakot_ui_torn.png      the Ultra Instinct ult: same colours, the top ripped (bare chest), same boots
# The letter masks (64x32 vanilla armour layout) only say WHICH material each spot is; the shading comes from the pack's
# texture (128x64), each material's pixels ranked by that texture's brightness onto the material's ramp.
#   $Equip = assets\minecraft\textures\entity\equipment     $Orig = _art\_original (smash_karakot_armor[_legs].png)
Add-Type -AssemblyName System.Drawing
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }

# ramps (dark -> light; repeated steps = more of that shade). Skin = Goku's own face tones (goku.png).
$RAMP = @{
    'S' = @('B85843', 'CD7760', 'DB8E79', 'DB8E79', 'EBA38E', 'EBA38E', 'EBA38E', 'EBB28E')
    'O' = @('C2501E', 'DE6E1E', 'F28C24', 'F28C24', 'FAAE48', 'FCC870')
    'N' = @('1E2A78', '2C44A8', '3A62C8', '3A62C8', '5E86E0')
    'W' = @('D2D2D3', 'FFFFFF', 'FFFFFF')
    'X' = @('912431', 'DA3030')
}

function New-Mask { New-Object 'char[,]' 64, 32 }
function Set-Face($Mask, [int]$X, [int]$Y, [string[]]$Rows) {
    for ($r = 0; $r -lt $Rows.Count; $r++) { for ($c = 0; $c -lt $Rows[$r].Length; $c++) { if ($Rows[$r][$c] -ne '.') { $Mask[($X + $c), ($Y + $r)] = $Rows[$r][$c] } } }
}
function Set-Arms($Mask, [string[]]$Rows, [string]$Top) {
    foreach ($x in 40, 44, 48, 52) { Set-Face $Mask $x 20 $Rows }
    Set-Face $Mask 44 16 @($Top, $Top, $Top, $Top); Set-Face $Mask 48 16 @('SSSS', 'SSSS', 'SSSS', 'SSSS')
}
function Set-Boots($Mask) {   # leg boxes of the humanoid layer: front x4, sides x0/x8, back x12; bottom x8 y16
    $leg = @('....', '....', '....', '....', '....', '....', 'WWWW', 'NNNN', 'NNNN', 'NNNN', 'XXXX', 'NNNN')
    foreach ($x in 0, 4, 8, 12) { Set-Face $Mask $x 20 $leg }
    Set-Face $Mask 8 16 @('NNNN', 'NNNN', 'NNNN', 'NNNN')
}

# shade a mask with a pack texture -> PNG
function Save-Shaded($Mask, [string]$Pack, [string]$Out, [scriptblock]$Post = $null) {
    $src = [Drawing.Bitmap]::FromFile($Pack); $W = $src.Width; $H = $src.Height; $sc = $W / 64
    $lists = @{}; foreach ($k in $RAMP.Keys) { $lists[$k] = New-Object System.Collections.Generic.List[double] }
    for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
        $m = $Mask[[int][Math]::Floor($x / $sc), [int][Math]::Floor($y / $sc)]; if ($m -eq [char]0) { continue }
        $p = $src.GetPixel($x, $y); $l = if ($p.A -gt 0) { [double]$p.GetBrightness() } else { 0.5 }
        $lists[[string]$m].Add($l)
    } }
    $sorted = @{}; foreach ($k in $lists.Keys) { $a = $lists[$k].ToArray(); [Array]::Sort($a); $sorted[$k] = $a }
    $bmp = New-Object Drawing.Bitmap $W, $H, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
        $m = $Mask[[int][Math]::Floor($x / $sc), [int][Math]::Floor($y / $sc)]; if ($m -eq [char]0) { continue }
        $k = [string]$m; $a = $sorted[$k]; $p = $src.GetPixel($x, $y); $l = if ($p.A -gt 0) { [double]$p.GetBrightness() } else { 0.5 }
        $i = [Array]::BinarySearch($a, $l); if ($i -lt 0) { $i = -$i - 1 }; while ($i -gt 0 -and $a[$i - 1] -eq $l) { $i-- }
        $r = $RAMP[$k]; $bmp.SetPixel($x, $y, (Hex $r[[Math]::Min($r.Count - 1, [int][Math]::Floor($i / $a.Length * $r.Count))]))
    } }
    if ($Post) { & $Post $bmp }
    $src.Dispose(); $bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $Out"
}

# ---- the gi: the Smash pack's own Karakot armour, recoloured only (same pixels, its shading ranked onto Goku's colours) ----
# smash_karakot_top.png (the pack's navy top + boots): all -> Goku's blue (chest, sleeves, boots)
# smash_karakot_pants.png (the pack's pants): -> gi orange
function Convert-Recolour([string]$Src, [string]$Out, [scriptblock]$Material) {
    $s = [Drawing.Bitmap]::FromFile($Src); $W = $s.Width; $H = $s.Height; $sc = $W / 64
    $lists = @{}; foreach ($k in $RAMP.Keys) { $lists[$k] = New-Object System.Collections.Generic.List[double] }
    for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) { $px = $s.GetPixel($x, $y); if ($px.A -eq 0) { continue }
        $lists[(& $Material ([int][Math]::Floor($x / $sc)) ([int][Math]::Floor($y / $sc)))].Add([double]$px.GetBrightness()) } }
    $sorted = @{}; foreach ($k in $lists.Keys) { $arr = $lists[$k].ToArray(); [Array]::Sort($arr); $sorted[$k] = $arr }
    $bmp = New-Object Drawing.Bitmap $W, $H, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) { $px = $s.GetPixel($x, $y); if ($px.A -eq 0) { continue }
        $k = & $Material ([int][Math]::Floor($x / $sc)) ([int][Math]::Floor($y / $sc)); $arr = $sorted[$k]; $l = [double]$px.GetBrightness()
        $i = [Array]::BinarySearch($arr, $l); if ($i -lt 0) { $i = -$i - 1 }; while ($i -gt 0 -and $arr[$i - 1] -eq $l) { $i-- }
        $r = $RAMP[$k]; $c = Hex $r[[Math]::Min($r.Count - 1, [int][Math]::Floor($i / $arr.Length * $r.Count))]
        $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb($px.A, $c.R, $c.G, $c.B)) } }
    $s.Dispose(); $bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $Out"
}
# 64x32 layout: legs (boots) x0-15, body x16-39, arms x40-55
Convert-Recolour "$Orig\smash_karakot_top.png" "$Equip\humanoid\karakot_gi.png" { param($x, $y) 'N' }
Convert-Recolour "$Orig\smash_karakot_pants.png" "$Equip\humanoid_leggings\karakot_gi.png" { param($x, $y) 'O' }
# ---- the Ultra Instinct ult: top ripped. Bare chest, the gi hanging from his left shoulder to his right hip, a scrap of
# the undershirt on that shoulder, the sash, bare arms with wristbands; same boots ----
$torn = New-Mask
Set-Face $torn 20 20 @('SSSSSOON', 'SSSSSOON', 'SSSSOOOS', 'SSSOOOSS', 'SSOOOSSS', 'SOOOSSSS', 'OOOSSSSS', 'OOSSSSSS', 'OSSSSSSS', 'NNNNNNNN', 'NNNNNNNN', 'OOONNOOO')
Set-Face $torn 32 20 @('NOOSSSSS', 'NOOSSSSS', 'SOOOSSSS', 'SSOOOSSS', 'SSSOOOSS', 'SSSSOOOS', 'SSSSSOOO', 'SSSSSSOO', 'SSSSSSSO', 'NNNNNNNN', 'NNNNNNNN', 'OOOOOOOO')
Set-Face $torn 16 20 @('SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSOO', 'SOOO', 'OOOO', 'NNNN', 'NNNN', 'OOOO')
Set-Face $torn 28 20 @('OOON', 'OOON', 'SOOS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'NNNN', 'NNNN', 'OOOO')
Set-Face $torn 20 16 @('SSSSSOON', 'SSSSSOON', 'SSSSOOON', 'SSSSOOON'); Set-Face $torn 28 16 @('NNNNNNNN', 'NNNNNNNN', 'NNNNNNNN', 'NNNNNNNN')
Set-Arms $torn @('SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'SSSS', 'NNNN', 'NNNN', 'SSSS', 'SSSS') 'SSSS'
Set-Boots $torn
Save-Shaded $torn "$Orig\smash_karakot_armor.png" "$Equip\humanoid\karakot_ui_torn.png"
