# The Cryo Elder (cryomancer skin id elder), user 2026-12-05: "needs a face, and the gold parts now blue".
#  - hood.png and the animated crown: every gold pixel (warm hue, saturated) goes onto an ice blue ramp by lightness.
#  - a face plane set just behind the hood's face opening (the opening is z 2-13, y 4-9 seen from -X, which the head
#    display turns to the front): the hood's dark void with glowing eyes and a frost rune (see below).
# Rerun-safe (the gold pass is a no-op once blue). NOTE: handskins.ps1 -Only elder rewrites hood/crown/head - rerun
# this after it (elder_armor.ps1 handles the robe's blue).
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $T = "$A\textures\item\skins\cryomancer_elder"; $HeadFile = "$A\models\cryomancer\skins\cryomancer_elder\head.json"
function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
function Save($b, $f) { $ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); [IO.File]::WriteAllBytes($f, $ms.ToArray()) }

$BLUE = @('23468F', '2D62A8', '3F85C8', '5AA3DD', '79BFEA', '9AD6F5', 'BDE8FA')   # ice: indigo-blue shadow to cyan-white
function Blue-Gold([string]$file) {
    $src = [Drawing.Bitmap]::FromFile($file); $b = New-Object Drawing.Bitmap $src.Width, $src.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); $n = 0
    for ($x = 0; $x -lt $src.Width; $x++) { for ($y = 0; $y -lt $src.Height; $y++) {
        $c = $src.GetPixel($x, $y)
        if ($c.A -gt 0 -and $c.GetSaturation() -gt 0.3 -and $c.GetHue() -ge 20 -and $c.GetHue() -le 62) {
            $k = [Math]::Min($BLUE.Count - 1, [int][Math]::Floor($c.GetBrightness() * $BLUE.Count * 0.999)); $r = Hex $BLUE[$k]
            $c = [Drawing.Color]::FromArgb($c.A, $r.R, $r.G, $r.B); $n++
        }
        $b.SetPixel($x, $y, $c)
    } }
    $src.Dispose(); Save $b $file; "$(Split-Path $file -Leaf): $n gold px -> blue"
}
Blue-Gold "$T\hood.png"; Blue-Gold "$T\crown.png"

# ---- face texture (12 x 6 used; row 0 = top of the opening). Not a person (user): the hood's dark void like the
# other Cryomancer skins, but the Elder's own: a small glowing frost rune on the brow over two calm, narrow
# white-blue eyes, the shadow lifting slightly at the bottom where the light gets in.
$K = New-Object 'System.Collections.Generic.Dictionary[string,string]'   # case-sensitive keys (@{} is not)
foreach ($p in @(@('V', '070B14'), @('v', '0D1524'), @('u', '15233A'), @('R', 'E4F7FE'), @('r', '79BFEA'), @('E', 'E4F7FE'), @('e', '9AD6F5'))) { $K[$p[0]] = $p[1] }
$rows = @(                # 14 x 8: z 1-15, y 11 down to 3 (the plane is oversized so the wearer's own skin can't peek round it)
    'VVVVVVVVVVVVVV',     # y10-11 hidden behind the hood
    'VVVVVVrrVVVVVV',     # y9  rune tip
    'VVeVVrRRrVVeVV',     # y8  rune, brow glints
    'VVEEeVrrVeEEVV',     # y7  stern slanted eyes
    'VVEEEEVVEEEEVV',     # y6
    'VVVrVVVVVVrVVV',     # y5  frost streaks running down
    'uurVuuuuuuVruu',     # y4  the shadow lifts at the bottom
    'uuuuuuuuuuuuuu'      # y3  hidden behind the scarf
)
$f = New-Object Drawing.Bitmap 16, 16, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt $rows.Count; $y++) { for ($x = 0; $x -lt 14; $x++) { $h = $null; [void]$K.TryGetValue("$($rows[$y][$x])", [ref]$h); if ($h) { $f.SetPixel($x, $y, (Hex $h)) } } }
Save $f "$T\face.png"

# ---- shade the crown in the MODEL (user: "doesn't look shaded at all"). The crown spikes are hundreds of tiny boxes
# whose faces each sample 1-2 texture pixels, so texture shading never shows. Paint an 8-step ice ramp into free
# pixels (hood.png row 31, x 24-31) and point every small blue box's faces at a step chosen by the box's height (dark
# at the base, frost at the tips) plus the face's direction (tops lit, sides mid, undersides dark).
$ICE = @('1A3570', '23468F', '2D62A8', '3F85C8', '5AA3DD', '79BFEA', '9AD6F5', 'D2F1FC')
$hb = [Drawing.Bitmap]::FromFile("$T\hood.png"); $hood = New-Object Drawing.Bitmap $hb.Width, $hb.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($x = 0; $x -lt $hb.Width; $x++) { for ($y = 0; $y -lt $hb.Height; $y++) { $hood.SetPixel($x, $y, $hb.GetPixel($x, $y)) } }; $hb.Dispose()
$isBlue = { param($c) $c.A -gt 0 -and $c.GetSaturation() -gt 0.3 -and $c.GetHue() -gt 180 -and $c.GetHue() -lt 245 }
$m = Get-Content $HeadFile -Raw | ConvertFrom-Json
$crown = @()
foreach ($e in $m.elements) {
    $nb = 0; $nall = 0; $small = $true; $tex = $false
    foreach ($f in $e.faces.PSObject.Properties.Value) {
        if ($f.texture -ne '#texture') { continue }; $tex = $true; $u = $f.uv
        $x0 = [int][Math]::Floor([Math]::Min($u[0], $u[2]) * 2); $x1 = [Math]::Max($x0 + 1, [int][Math]::Ceiling([Math]::Max($u[0], $u[2]) * 2))
        $y0 = [int][Math]::Floor([Math]::Min($u[1], $u[3]) * 2); $y1 = [Math]::Max($y0 + 1, [int][Math]::Ceiling([Math]::Max($u[1], $u[3]) * 2))
        if (($x1 - $x0) * ($y1 - $y0) -gt 4) { $small = $false }
        for ($x = $x0; $x -lt [Math]::Min(32, $x1); $x++) { for ($y = $y0; $y -lt [Math]::Min(32, $y1); $y++) { $px0 = $hood.GetPixel($x, $y); if ($px0.A -gt 0) { $nall++; if ((& $isBlue $px0) -and -not ($x -ge 24 -and $y -eq 31)) { $nb++ } }; if ($x -ge 24 -and $y -eq 31) { $nb++ } } }
    }
    $cx = ([double]$e.from[0] + [double]$e.to[0]) / 2; $cy = ([double]$e.from[1] + [double]$e.to[1]) / 2
    if ($cx -ge 12 -and $cy -ge 14) { continue }   # the hood's white curl at the back-top samples near the trim; leave it
    if ($tex -and $small -and $nall -gt 0 -and $nb * 2 -gt $nall) { $crown += $e }   # mostly blue boxes only (white hood bits stay)
}
for ($i = 0; $i -lt 8; $i++) { $hood.SetPixel(24 + $i, 31, (Hex $ICE[$i])) }
Save $hood "$T\hood.png"
if ($crown.Count) {
    $ys = $crown | % { ([double]$_.from[1] + [double]$_.to[1]) / 2 }; $lo = ($ys | Measure-Object -Minimum).Minimum; $hi = ($ys | Measure-Object -Maximum).Maximum; $span = [Math]::Max(1, $hi - $lo)
    $dirOff = @{ up = 2; north = 0; south = 0; west = 1; east = -1; down = -2 }   # -X is the front: lit a touch more
    foreach ($e in $crown) {
        $base = 1 + [int][Math]::Round(4 * ((([double]$e.from[1] + [double]$e.to[1]) / 2 - $lo) / $span))   # 1..5 by height
        foreach ($fp in $e.faces.PSObject.Properties) {
            if ($fp.Value.texture -ne '#texture') { continue }
            $k = [Math]::Max(0, [Math]::Min(7, $base + $dirOff[$fp.Name])); $px = 24 + $k
            $fp.Value.uv = @(($px / 2 + 0.05), 15.55, (($px + 1) / 2 - 0.05), 15.95)
        }
    }
}
"crown boxes shaded in the model: $($crown.Count)"

# ---- face plane in the head model (replaces any earlier one)
$m.textures | Add-Member -Force face 'item/skins/cryomancer_elder/face'
$m.elements = @($m.elements | ? { -not (($_.faces.PSObject.Properties.Value | % texture) -contains '#face') })
$uv = @(0, 0, 14, 8); $edge = @(0, 0, 1, 1)
$m.elements += [pscustomobject][ordered]@{ from = @(1.5, 3, 1); to = @(2, 11, 15); faces = [pscustomobject][ordered]@{
    west = @{ uv = $uv; texture = '#face' }; east = @{ uv = $uv; texture = '#face' }
    north = @{ uv = $edge; texture = '#face' }; south = @{ uv = $edge; texture = '#face' }; up = @{ uv = $edge; texture = '#face' }; down = @{ uv = $edge; texture = '#face' } } }
[IO.File]::WriteAllText($HeadFile, ($m | ConvertTo-Json -Depth 50 -Compress), $enc)
'done'
