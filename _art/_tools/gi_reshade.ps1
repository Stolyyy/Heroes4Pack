# Karakot's gi (equipment karakot_gi, both layers) rebuilt from the pack's own leather armour (models/armor/
# leather_layer_1/2.png) so it carries the same folds, seams and ~23-step shading as every other hero's armour.
# The old gi was that armour posterised to 4 flat blues / 5 flat oranges.
# Each grey is placed on a hand-made hue-shifted ramp by lightness (half rank, half value - see handskins Remap), and
# only pixels the old gi covered are painted (same silhouette). Old textures are kept in _art/_backup.
# Dot-source it for Ramp-Rect (eoz_gi.ps1 does).
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path, [switch]$FunctionsOnly)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing

function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
function Luma($c) { 0.299 * $c.R + 0.587 * $c.G + 0.114 * $c.B }
function Open-Bmp($f) { $s = [Drawing.Bitmap]::FromFile($f); $b = New-Object Drawing.Bitmap $s.Width, $s.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); $g = [Drawing.Graphics]::FromImage($b); $g.DrawImage($s, 0, 0, $s.Width, $s.Height); $g.Dispose(); $s.Dispose(); $b }
function Save-Png($b, $f) { $ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); [IO.File]::WriteAllBytes($f, $ms.ToArray()) }
function Lerp-Ramp([string[]]$ramp, [double]$t) {
    $t = [Math]::Max(0.0, [Math]::Min(1.0, $t)); $f = $t * ($ramp.Count - 1); $i = [int][Math]::Floor($f)
    if ($i -ge $ramp.Count - 1) { return Hex $ramp[-1] }
    $a = Hex $ramp[$i]; $b = Hex $ramp[$i + 1]; $u = $f - $i
    [Drawing.Color]::FromArgb(255, [int]($a.R + ($b.R - $a.R) * $u), [int]($a.G + ($b.G - $a.G) * $u), [int]($a.B + ($b.B - $a.B) * $u))
}
# Recolour the pixels of $src inside the rect onto $ramp by lightness, writing into $dst (only where $mask has a
# pixel, if given). Colours are ranked within the rect, so each region uses its whole ramp.
function Ramp-Rect($src, $dst, [int]$x0, [int]$y0, [int]$x1, [int]$y1, [string[]]$ramp, $mask) {
    $seen = @{}
    for ($y = $y0; $y -lt $y1; $y++) { for ($x = $x0; $x -lt $x1; $x++) { $c = $src.GetPixel($x, $y); if ($c.A -gt 0) { $seen[$c.ToArgb()] = $c } } }
    if (-not $seen.Count) { return }
    $ks = @($seen.Keys | sort { Luma $seen[$_] }); $lo = Luma $seen[$ks[0]]; $hi = Luma $seen[$ks[-1]]; $out = @{}
    for ($i = 0; $i -lt $ks.Count; $i++) {
        $rank = if ($ks.Count -gt 1) { $i / ($ks.Count - 1) } else { 0.5 }
        $val = if ($hi -gt $lo) { ((Luma $seen[$ks[$i]]) - $lo) / ($hi - $lo) } else { 0.5 }
        $out[$ks[$i]] = Lerp-Ramp $ramp (0.5 * $rank + 0.5 * $val)
    }
    for ($y = $y0; $y -lt $y1; $y++) { for ($x = $x0; $x -lt $x1; $x++) {
        $c = $src.GetPixel($x, $y); if ($c.A -eq 0) { continue }
        if ($mask -and $mask.GetPixel($x, $y).A -eq 0) { continue }
        $n = $out[$c.ToArgb()]; $dst.SetPixel($x, $y, [Drawing.Color]::FromArgb($c.A, $n.R, $n.G, $n.B))
    } }
}
# hue-shifted ramps, dark -> light (shadows lean cool/violet, lights lean warm/cyan)
$RAMP = @{
    blue   = @('0B1238', '15215E', '1E2F80', '2A42A0', '3A5AC0', '4C72D6', '6690E6', '8AB0F2', 'B0CCF8')
    orange = @('3A1206', '6A250A', '9A3A0E', 'C25218', 'DE6E1E', 'F08A2C', 'F8A848', 'FCC870', 'FFE0A8')
    teal   = @('06222A', '0C3A46', '12505D', '1A6878', '238395', '2E9DAE', '46B6C4', '6ACDD6', '9AE2E8')
    green  = @('0E201B', '163128', '1F4438', '2A5848', '356A58', '427C69', '52907B', '6BA691', '8FC0AE')
    black  = @('0C0C0E', '141418', '1C1C22', '26262E', '30303A', '3C3C48', '4A4A58', '5C5C6C', '727284')
}
if ($FunctionsOnly) { return }

$A = "$Pack\assets\minecraft"; $EQ = "$A\textures\entity\equipment"; $ARM = "$A\textures\models\armor"
$bak = "$Pack\_art\_backup"; New-Item -ItemType Directory -Force $bak | Out-Null
foreach ($l in 'humanoid', 'humanoid_leggings') { if (-not (Test-Path "$bak\karakot_gi_$l.png")) { Copy-Item "$EQ\$l\karakot_gi.png" "$bak\karakot_gi_$l.png" } }

# chest layer: everything blue (the undershirt, wristbands, boots), shaped by the old gi's silhouette
$l1 = Open-Bmp "$ARM\leather_layer_1.png"; $mask = Open-Bmp "$bak\karakot_gi_humanoid.png"; $out = New-Object Drawing.Bitmap 128, 64
Ramp-Rect $l1 $out 0 32 32 64 $RAMP.blue $mask     # legs / boots
Ramp-Rect $l1 $out 32 32 80 64 $RAMP.blue $mask    # torso
Ramp-Rect $l1 $out 80 32 112 64 $RAMP.blue $mask   # arms
Save-Png $out "$EQ\humanoid\karakot_gi.png"; $l1.Dispose(); $mask.Dispose(); $out.Dispose()

# leggings layer: the orange pants
$l2 = Open-Bmp "$ARM\leather_layer_2.png"; $mask = Open-Bmp "$bak\karakot_gi_humanoid_leggings.png"; $out = New-Object Drawing.Bitmap 128, 64
Ramp-Rect $l2 $out 0 0 128 64 $RAMP.orange $mask
Save-Png $out "$EQ\humanoid_leggings\karakot_gi.png"; $l2.Dispose(); $mask.Dispose(); $out.Dispose()
'done'
