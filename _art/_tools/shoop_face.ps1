# Shoop's "IMMA FIRIN" kill effect face (the Shoop da Whoop meme mouth), as flat pixel layers the effect stacks at
# different depths (like the Spider-Verse portal): back (dark mouth + tongue), teeth, lips (thick red rim), eyes
# (whites), pupils (moved on their own so they wobble googly). 64x64 each, flat 2-4 shade ramps, top-lit.
# Writes textures item/killeffect/shoop_<layer>.png, models killeffect/shoop_<layer>.json, items killeffect_shoop_<layer>.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$A = "$Pack\assets\minecraft"; $enc = New-Object Text.UTF8Encoding $false
function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
$N = 64
# ---- shapes: a lopsided, tilted open mouth (outer rim and the hole), on a 64 grid
function Mask($pts) {
    $bm = New-Object Drawing.Bitmap $N, $N; $g = [Drawing.Graphics]::FromImage($bm); $g.SmoothingMode = 'None'
    $g.FillPolygon([Drawing.Brushes]::White, [Drawing.Point[]]@($pts | % { New-Object Drawing.Point $_[0], $_[1] })); $g.Dispose()
    $m = New-Object 'bool[,]' $N, $N; for ($x = 0; $x -lt $N; $x++) { for ($y = 0; $y -lt $N; $y++) { $m[$x, $y] = $bm.GetPixel($x, $y).A -gt 0 } }; $bm.Dispose(); , $m
}
$outer = Mask @(@(15, 19), @(27, 14), @(40, 20), @(51, 15), @(56, 25), @(54, 53), @(41, 60), @(22, 62), @(10, 54), @(10, 28))
$inner = Mask @(@(19, 25), @(28, 21), @(40, 27), @(48, 23), @(50, 30), @(48, 50), @(37, 55), @(22, 56), @(16, 50), @(16, 30))
function In($m, $x, $y) { $x -ge 0 -and $y -ge 0 -and $x -lt $N -and $y -lt $N -and $m[$x, $y] }
function New-Layer { New-Object Drawing.Bitmap $N, $N, ([Drawing.Imaging.PixelFormat]::Format32bppArgb) }
$L = @{}

# ---- back: the dark inside of the mouth (deeper in the middle) and the tongue at the bottom. Fills the whole outer
# shape (under the lips too), so the layers stacked in depth never show a gap round the hole from an angle.
$b = New-Layer
for ($x = 0; $x -lt $N; $x++) { for ($y = 0; $y -lt $N; $y++) {
    if (-not (In $outer $x $y)) { continue }
    $dx = ($x - 33) / 13.0; $dy = ($y - 40) / 13.0
    $b.SetPixel($x, $y, (Hex $(if ($dx * $dx + $dy * $dy -lt 1) { '0C0A0E' } else { '1E1820' })))
    $tx = ($x - 32) / 13.0; $ty = ($y - 55) / 6.0
    if ($tx * $tx + $ty * $ty -lt 1 -and (In $inner $x $y)) {   # tongue: top-lit purple, a centre groove
        $c = if ($ty -lt -0.55) { 'B04A90' } elseif ($ty -lt 0) { '8E3274' } else { '6A1E55' }
        if ([Math]::Abs($x - 32) -le 0 -and $ty -lt 0.3) { $c = '5A1848' }
        $b.SetPixel($x, $y, (Hex $c))
    }
} }
$L.back = $b

# ---- teeth: a jagged row hanging from the top of the hole, a shorter one rising from the bottom
$b = New-Layer
for ($x = 0; $x -lt $N; $x++) {
    $top = -1; $bot = -1
    for ($y = 0; $y -lt $N; $y++) { if (In $inner $x $y) { if ($top -lt 0) { $top = $y }; $bot = $y } }
    if ($top -lt 0) { continue }
    $saw = @(3, 4, 4, 3, 1)[$x % 5]                                   # pointed teeth
    for ($y = $top; $y -lt $top + $saw; $y++) { $b.SetPixel($x, $y, (Hex $(if ($y -eq $top + $saw - 1) { 'C9CED8' } else { 'FFFFFF' }))) }
    if ($x -ge 36) { $s2 = @(2, 3, 3, 2, 0)[($x + 2) % 5]; for ($y = $bot - $s2 + 1; $y -le $bot; $y++) { $b.SetPixel($x, $y, (Hex $(if ($y -eq $bot - $s2 + 1) { 'FFFFFF' } else { 'DCE0E8' }))) } }
}
$L.teeth = $b

# ---- lips: thick red rim. dark outer outline, shadow where it rolls into the hole, a highlight along the top
$b = New-Layer
for ($x = 0; $x -lt $N; $x++) { for ($y = 0; $y -lt $N; $y++) {
    if (-not (In $outer $x $y) -or (In $inner $x $y)) { continue }
    $edge = -not ((In $outer ($x - 1) $y) -and (In $outer ($x + 1) $y) -and (In $outer $x ($y - 1)) -and (In $outer $x ($y + 1)))
    $rim = (In $inner ($x - 1) $y) -or (In $inner ($x + 1) $y) -or (In $inner $x ($y - 1)) -or (In $inner $x ($y + 1))
    $lit = -not (In $outer $x ($y - 2)) -and -not $edge
    $c = if ($edge) { '6E0C0A' } elseif ($rim) { 'A8160F' } elseif ($lit) { 'FF5A46' } else { 'E3241C' }
    $b.SetPixel($x, $y, (Hex $c))
} }
$L.lips = $b

# ---- eyes: two googly whites perched on the top of the lips; pupils on their own layer
$eyes = @(@(23, 11, 8.5), @(47, 9, 8.5))
$b = New-Layer; $p = New-Layer
foreach ($e in $eyes) {
    for ($x = 0; $x -lt $N; $x++) { for ($y = 0; $y -lt $N; $y++) {
        $d = [Math]::Sqrt(($x - $e[0]) * ($x - $e[0]) + ($y - $e[1]) * ($y - $e[1]))
        if ($d -le $e[2]) { $b.SetPixel($x, $y, (Hex $(if ($d -gt $e[2] - 1.2) { '16161A' } elseif (($x - $e[0]) + ($y - $e[1]) -gt 5) { 'DDE2EA' } else { 'FFFFFF' }))) }
        $pd = [Math]::Sqrt(($x - $e[0] - 2) * ($x - $e[0] - 2) + ($y - $e[1] - 1) * ($y - $e[1] - 1))
        if ($pd -le 3.3) { $p.SetPixel($x, $y, (Hex '141418')) }
    } }
    $p.SetPixel([int]$e[0] + 1, [int]$e[1], (Hex 'FFFFFF'))       # glint
}
$L.eyes = $b; $L.pupils = $p

# ---- write textures, flat plane models (as the Spider-Verse portal layers), item definitions
New-Item -ItemType Directory -Force "$A\textures\item\killeffect", "$A\models\killeffect" | Out-Null
foreach ($k in $L.Keys) {
    $ms = New-Object IO.MemoryStream; $L[$k].Save($ms, [Drawing.Imaging.ImageFormat]::Png); [IO.File]::WriteAllBytes("$A\textures\item\killeffect\shoop_$k.png", $ms.ToArray()); $L[$k].Dispose()
    [IO.File]::WriteAllText("$A\models\killeffect\shoop_$k.json", "{`n  `"textures`": { `"0`": `"item/killeffect/shoop_$k`", `"particle`": `"item/killeffect/shoop_$k`" },`n  `"elements`": [`n    { `"from`": [0, 0, 8], `"to`": [16, 16, 8],`n      `"faces`": {`n        `"north`": { `"uv`": [16, 0, 0, 16], `"texture`": `"#0`" },`n        `"south`": { `"uv`": [0, 0, 16, 16], `"texture`": `"#0`" }`n      } }`n  ]`n}`n", $enc)
    [IO.File]::WriteAllText("$A\items\killeffect_shoop_$k.json", "{`"model`":{`"type`":`"minecraft:model`",`"model`":`"minecraft:killeffect/shoop_$k`"}}", $enc)
}
'done'
