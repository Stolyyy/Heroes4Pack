param([string]$Dir)
# Paints Out of Thin Air's pixel art (Voidcrawler): a jagged tear in reality, 16x32 each -
#   thinair_void   the void showing through it: near-black violet, a few stars, a deeper middle
#   thinair_rim    its glowing torn edge only (sits a touch in front and a touch bigger)
#   thinair_shard  the bits of them the blade drinks in (8x8)
Add-Type -AssemblyName System.Drawing
function New-Canvas([int]$w, [int]$h) { New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb) }
function Set-Px($bmp, [int]$x, [int]$y, $c) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]$c[0], [int]$c[1], [int]$c[2])) }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }

# The tear's half-width at each row: a lens, widest a bit above the middle, with a jagged zigzag so it looks torn.
$JAG = @(0, 1, 0, -1, 1, 0, -1, 0, 1, -1, 0, 1, 0, -1, 0, 1, -1, 0, 1, 0, -1, 1, 0, 0, -1, 1, 0, -1, 0, 1, 0, -1)
function Get-HalfWidth([int]$y) {
    $k = ($y + 0.5) / 32.0
    $lens = [Math]::Sin([Math]::Pow($k, 0.9) * [Math]::PI)   # 0 at the ends
    return [Math]::Max(0.0, 6.2 * $lens + 0.6 * $JAG[$y] - 0.4)
}

$bmp = New-Canvas 16 32; $rim = New-Canvas 16 32
$rnd = New-Object Random 9
for ($y = 0; $y -lt 32; $y++) {
    $hw = Get-HalfWidth $y
    for ($x = 0; $x -lt 16; $x++) {
        $bmp.SetPixel($x, $y, [Drawing.Color]::Transparent); $rim.SetPixel($x, $y, [Drawing.Color]::Transparent)
        $d = [Math]::Abs($x + 0.5 - 8)
        if ($hw -le 0) { continue }
        if ($d -lt $hw) {
            # inside: the void - deepest down the middle, a violet haze toward the edges
            $e = $d / $hw
            $c = @((14 + 40 * $e * $e), (4 + 8 * $e * $e), (26 + 60 * $e * $e))
            if ($rnd.NextDouble() -lt 0.05 -and $e -lt 0.8) { $c = @(230, 214, 255) }      # stars
            elseif ($rnd.NextDouble() -lt 0.04 -and $e -lt 0.8) { $c = @(120, 90, 190) }    # far stars
            Set-Px $bmp $x $y $c
        }
        # the torn edge: a hot magenta lip with a white-hot inner line
        if ($d -ge $hw - 1.0 -and $d -lt $hw + 1.0) {
            $c = if ($d -lt $hw) { @(255, 220, 255) } else { @(214, 70, 255) }
            Set-Px $rim $x $y $c
        }
    }
}
# close the ends of the rim
foreach ($y in 0..31) { if ((Get-HalfWidth $y) -gt 0) { if ($y -ge 1) { Set-Px $rim 7 ($y - 1) @(214, 70, 255); Set-Px $rim 8 ($y - 1) @(214, 70, 255) }; break } }
foreach ($y in 31..0) { if ((Get-HalfWidth $y) -gt 0) { if ($y + 1 -le 31) { Set-Px $rim 7 ($y + 1) @(214, 70, 255); Set-Px $rim 8 ($y + 1) @(214, 70, 255) }; break } }
Save-Png $bmp 'thinair_void'
Save-Png $rim 'thinair_rim'

# ---------------- a shard of them: a violet crystal chip, top-lit
$bmp = New-Canvas 8 8
for ($y = 0; $y -lt 8; $y++) { for ($x = 0; $x -lt 8; $x++) {
    $c = @(122, 52, 200)
    if ($x + $y -lt 5) { $c = @(206, 150, 255) }
    elseif ($x + $y -gt 10) { $c = @(66, 20, 120) }
    if ($x -eq 0 -or $y -eq 0) { $c = @(240, 210, 255) }
    Set-Px $bmp $x $y $c
} }
Save-Png $bmp 'thinair_shard'

# ---------------- a drop of blood (8x8): deep red, a wet highlight top-left, darker underneath
$bmp = New-Canvas 8 8
for ($y = 0; $y -lt 8; $y++) { for ($x = 0; $x -lt 8; $x++) {
    $c = @(150, 10, 18)
    if ($x + $y -gt 9) { $c = @(96, 4, 12) }
    elseif ($x + $y -lt 4) { $c = @(196, 30, 36) }
    if (($x -eq 1 -and $y -eq 1) -or ($x -eq 2 -and $y -eq 1)) { $c = @(240, 120, 120) }
    Set-Px $bmp $x $y $c
} }
Save-Png $bmp 'thinair_blood'
