param([string]$Pack)
# The seven Dragon Balls for the Shenron kill effect: flat 32x32 sprites (billboarded planes), Smash-style - an orange
# ramp lit from the top-left, a glint, 1-7 red stars. Plus a stone ball (what they turn into once the wish is granted).
#   textures/item/killeffect/dragonball_<1-7|stone>.png, models/killeffect/shenron/ball_<..>.json, items/killeffect_dragonball_<..>.json
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
$A = "$Pack\assets\minecraft"
$ORANGE = @{ edge = '8A3412'; ramp = @('C2561A', 'E27522', 'EE8A22', 'F7AE3C', 'FCD77A'); glint = 'FFF6D8'; star = 'DA3030'; starLo = '912431' }
$STONE = @{ edge = '3E3C48'; ramp = @('5E5C6A', '74727E', '8A8894', 'A3A1AC', 'BEBCC6'); glint = 'E2E0E8'; star = '5E5C6A'; starLo = '4A4856' }
$STAR = @('..X..', '.XXX.', 'XXXXX', '.XXX.', '.X.X.')
$LAYOUT = @{
    1 = @(, @(15, 15)); 2 = @(@(11, 12), @(19, 18)); 3 = @(@(11, 11), @(20, 13), @(15, 20)); 4 = @(@(11, 11), @(20, 11), @(11, 20), @(20, 20))
    5 = @(@(9, 10), @(21, 10), @(15, 15), @(9, 20), @(21, 20)); 6 = @(@(9, 11), @(15, 11), @(21, 11), @(9, 19), @(15, 19), @(21, 19))
    7 = @(@(15, 15), @(9, 11), @(21, 11), @(9, 19), @(21, 19), @(15, 8), @(15, 22))
}
function New-Ball($pal, $stars) {
    $b = New-Object Drawing.Bitmap 32, 32, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $cx = 15.5; $cy = 15.5; $R = 13.6
    for ($y = 0; $y -lt 32; $y++) { for ($x = 0; $x -lt 32; $x++) {
        $dx = ($x - $cx) / $R; $dy = ($y - $cy) / $R; $d2 = $dx * $dx + $dy * $dy
        if ($d2 -gt 1) { continue }
        if ($d2 -gt 0.86) { $b.SetPixel($x, $y, (Hex $pal.edge)); continue }
        $nz = [Math]::Sqrt(1 - $d2); $lit = (-0.55 * $dx - 0.65 * $dy + 0.52 * $nz)   # light from the top-left, toward the viewer
        $i = [Math]::Max(0, [Math]::Min(4, [int][Math]::Floor(($lit + 0.35) * 3.2)))
        $b.SetPixel($x, $y, (Hex $pal.ramp[$i]))
    } }
    foreach ($p in @(@(9, 8), @(10, 8), @(8, 9), @(9, 9), @(10, 9), @(8, 10), @(9, 10))) { $b.SetPixel($p[0], $p[1], (Hex $pal.glint)) }
    foreach ($s in $stars) { for ($r = 0; $r -lt 5; $r++) { for ($c = 0; $c -lt 5; $c++) { if ($STAR[$r][$c] -eq [char]'X') {
        $col = if ($c -ge 3 -or $r -ge 4) { $pal.starLo } else { $pal.star }
        $b.SetPixel($s[0] - 2 + $c, $s[1] - 2 + $r, (Hex $col)) } } } }
    $b
}
$plane = '{"textures":{"0":"item/killeffect/dragonball_NAME","particle":"item/killeffect/dragonball_NAME"},"elements":[{"from":[0,0,8],"to":[16,16,8],"shade":false,"light_emission":15,"faces":{"south":{"uv":[0,0,16,16],"texture":"#0"},"north":{"uv":[16,0,0,16],"texture":"#0"}}}]}'
$names = @(1..7 | % { "$_" }) + 'stone'
foreach ($n in $names) {
    $bmp = if ($n -eq 'stone') { New-Ball $STONE $LAYOUT[4] } else { New-Ball $ORANGE $LAYOUT[[int]$n] }
    $bmp.Save("$A\textures\item\killeffect\dragonball_$n.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
    [IO.File]::WriteAllText("$A\models\killeffect\shenron\ball_$n.json", $plane.Replace('NAME', $n), $enc)
    [IO.File]::WriteAllText("$A\items\killeffect_dragonball_$n.json", "{`"model`":{`"type`":`"minecraft:model`",`"model`":`"minecraft:killeffect/shenron/ball_$n`"}}", $enc)
    "wrote dragonball_$n"
}
