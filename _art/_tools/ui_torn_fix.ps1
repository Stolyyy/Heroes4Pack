# Karakot Mastered Ultra Instinct torn-gi top (equipment humanoid/karakot_ui_torn.png, 128x64 = 2x armour layout):
#  * the torso front is repainted with clean, top-lit muscle shading (pecs, sternum, abs, obliques) in the texture's
#    own 5 skin shades - the old front was blotchy. Orange torn-gi strap pixels and the blue belt are kept.
#  * the blue armbands near the bottom of both arms are replaced by skin continuing the arm's own column shading.
# Works from _art/_backup/karakot_ui_torn_orig.png (made on first run), so it is rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$tex = "$Pack\assets\minecraft\textures\entity\equipment\humanoid\karakot_ui_torn.png"
$bak = "$Pack\_art\_backup\karakot_ui_torn_orig.png"
if (-not (Test-Path $bak)) { New-Item -ItemType Directory -Force (Split-Path $bak) | Out-Null; Copy-Item $tex $bak }

function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
$S = @{ '1' = (Hex 'EBB28E'); '2' = (Hex 'EBA38E'); '3' = (Hex 'DB8E79'); '4' = (Hex 'CD7760'); '5' = (Hex 'B85843') }
$skinKeys = @('EBB28E', 'EBA38E', 'DB8E79', 'CD7760', 'B85843')
function IsSkin($c) { $skinKeys -contains ('{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B) }
function IsBand($c) { $c.B -gt $c.R -and $c.A -gt 0 }   # the blues

$src = [Drawing.Bitmap]::FromFile($bak); $b = New-Object Drawing.Bitmap $src.Width, $src.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [Drawing.Graphics]::FromImage($b); $g.DrawImage($src, 0, 0, $src.Width, $src.Height); $g.Dispose(); $src.Dispose()

# ---- torso front: x40-55, y40-57 (16 x 18). Light from above: pecs catch it, the line under them and the
# sternum/linea alba sit in shadow, abs are 3-row blocks (lit top, base, shaded bottom), the flanks roll off.
$front = @(
    '3222223333222223',   # 40 collar line
    '3221111221111223',   # 41 pecs, lit
    '3211111221111123',
    '3212111331112123',   # 43
    '3222212332122223',
    '3222222332222223',   # 45
    '3322222332222233',
    '4344444334444434',   # 47 under the pecs
    '4333333443333334',   # 48
    '4311112442111134',   # 49 abs row 1
    '4322223443222234',
    '4333334444333334',   # 51
    '4311112442111134',   # 52 abs row 2
    '4322223443222234',
    '4333334444333334',   # 54
    '4311112442111134',   # 55 abs row 3
    '4322223443222234',
    '5433344444433345')   # 57 above the belt
for ($r = 0; $r -lt $front.Count; $r++) {
    for ($c = 0; $c -lt 16; $c++) {
        $x = 40 + $c; $y = 40 + $r
        if (IsSkin $b.GetPixel($x, $y)) { $b.SetPixel($x, $y, $S[[string]$front[$r][$c]]) }   # orange strap stays
    }
}

# ---- armbands: arms are x80-111; the band is the blue rows 56-59. Each column takes the skin shade it has just
# above the band (row 55) for the top half and just below it (row 60) for the bottom half.
for ($x = 80; $x -lt 112; $x++) {
    $above = $b.GetPixel($x, 55); $below = $b.GetPixel($x, 60)
    for ($y = 56; $y -le 59; $y++) {
        if (IsBand $b.GetPixel($x, $y)) { $b.SetPixel($x, $y, $(if ($y -le 57) { $above } else { $below })) }
    }
}

# ---- everything else that is skin (arms, torso sides, back, top faces): the old texture was the gi recoloured to
# skin, so the gi's seam lines became dark vertical stripes. Reshade each face as a lit cylinder: lighter in the
# middle, rolling off to the edges, a touch darker toward the bottom. $prof = shade per column; rows past $lowFrom +1.
function Shade-Face([int]$x0, [int]$y0, [int]$w, [int]$h, [int[]]$prof, [int]$lowFrom, [scriptblock]$extra) {
    for ($r = 0; $r -lt $h; $r++) { for ($c = 0; $c -lt $w; $c++) {
        $x = $x0 + $c; $y = $y0 + $r
        if (-not (IsSkin $b.GetPixel($x, $y))) { continue }
        $sh = $prof[$c] + $(if ($y -ge $lowFrom) { 1 } else { 0 })
        if ($extra) { $sh = [int](@(& $extra $c $r $sh)[-1]) }
        $sh = [int]$sh; if ($sh -lt 1) { $sh = 1 }; if ($sh -gt 5) { $sh = 5 }
        $b.SetPixel($x, $y, $S[[string]$sh])
    } }
}
$armFront = @(3, 2, 2, 1, 1, 2, 2, 3); $armOuter = @(3, 3, 2, 2, 2, 2, 3, 3); $armInner = @(4, 3, 3, 3, 3, 3, 3, 4); $armBack = @(4, 3, 3, 2, 2, 3, 3, 4)
$bicep = { param($c, $r, $s) if ($r -ge 4 -and $r -le 9 -and $s -gt 1) { $s - 1 } elseif ($r -eq 11 -or $r -eq 12) { $s + 1 } else { $s } }   # bicep lit, elbow crease
Shade-Face 80 40 8 24 $armOuter 56 $null
Shade-Face 88 40 8 24 $armFront 56 $bicep
Shade-Face 96 40 8 24 $armInner 56 { param($c, $r, $s) if ($r -eq 11 -or $r -eq 12) { $s + 1 } else { $s } }
Shade-Face 104 40 8 24 $armBack 56 $null
Shade-Face 88 32 8 8 @(2, 2, 1, 1, 1, 1, 2, 2) 99 $null    # shoulder tops
Shade-Face 96 32 8 8 @(4, 4, 4, 4, 4, 4, 4, 4) 99 $null    # under the hand
$side = @(4, 3, 3, 2, 2, 3, 3, 4)
Shade-Face 32 40 8 18 $side 53 $null
Shade-Face 56 40 8 18 $side 53 $null
Shade-Face 40 32 16 8 @(2, 2, 1, 1, 1, 1, 1, 2, 2, 1, 1, 1, 1, 1, 2, 2) 99 $null   # shoulders seen from above
# back: shoulder blades lit, spine in shadow, lower back a shade darker
Shade-Face 64 40 16 18 @(4, 3, 2, 2, 2, 2, 3, 4, 4, 3, 2, 2, 2, 2, 3, 4) 53 { param($c, $r, $s)
    if ($r -ge 1 -and $r -le 6 -and (($c -ge 2 -and $c -le 5) -or ($c -ge 10 -and $c -le 13))) { 1 }
    elseif ($r -eq 7 -and $c -ge 1 -and $c -le 14 -and $c -ne 7 -and $c -ne 8) { 4 }
    else { $s } }

$ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
[IO.File]::WriteAllBytes($tex, $ms.ToArray())
'done'
