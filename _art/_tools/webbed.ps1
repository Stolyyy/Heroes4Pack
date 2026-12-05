param([string]$Dir)
# Paints Webbed's pixel art (Spooderman):
#   webbed_silk  the cocoon's silk and the line (16x16): off-white, wound with strands
#   webbed_ring  a whirling ring of web (32x32): spokes and rings round a hole, clear everywhere else
Add-Type -AssemblyName System.Drawing
function New-Canvas([int]$w, [int]$h) { New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb) }
function Set-Px($bmp, [int]$x, [int]$y, $c, [int]$a = 255) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb($a, [int]$c[0], [int]$c[1], [int]$c[2])) }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }

# ---------------- silk: wound strands running round it at a slant, a few shadowed gaps
$bmp = New-Canvas 16 16; $rnd = New-Object Random 4
for ($y = 0; $y -lt 16; $y++) { for ($x = 0; $x -lt 16; $x++) {
    $c = @(232, 231, 226)
    if ((($x + 2 * $y) % 6) -eq 0) { $c = @(250, 250, 248) }       # strands catching the light
    elseif ((($x + 2 * $y) % 6) -eq 3) { $c = @(212, 210, 204) }   # the gaps between them
    if ((($x * 3 + $y) % 11) -eq 0) { $c = @(244, 244, 240) }      # a few crossing the other way
    if ($rnd.NextDouble() -lt 0.05) { $c = @(220, 218, 212) }
    Set-Px $bmp $x $y $c
} }
Save-Png $bmp 'webbed_silk'

# ---------------- a band of web for the whirling hoops (16x8): two strands twisting round each other, a thread
# along each edge, clear between
$bmp = New-Canvas 16 8
$THREAD = @(248, 248, 252); $SHADE = @(206, 208, 218)
for ($y = 0; $y -lt 8; $y++) { for ($x = 0; $x -lt 16; $x++) { $bmp.SetPixel($x, $y, [Drawing.Color]::Transparent) } }
for ($x = 0; $x -lt 16; $x++) {
    $a = [int][Math]::Round(3.5 + 2.6 * [Math]::Sin($x / 16.0 * 4 * [Math]::PI))
    $b = [int][Math]::Round(3.5 - 2.6 * [Math]::Sin($x / 16.0 * 4 * [Math]::PI))
    Set-Px $bmp $x $a $THREAD; Set-Px $bmp $x $b $SHADE
    if (($x % 4) -ne 3) { Set-Px $bmp $x 0 $THREAD 200; Set-Px $bmp $x 7 $SHADE 200 }
}
Save-Png $bmp 'webbed_band'

# ---------------- the line (2x2): flat, so it doesn't streak when it's stretched 30 blocks long
$bmp = New-Canvas 2 2
foreach ($p in @(0, 0), @(1, 0), @(0, 1), @(1, 1)) { Set-Px $bmp $p[0] $p[1] @(242, 242, 246) }
Save-Png $bmp 'webbed_strand'
