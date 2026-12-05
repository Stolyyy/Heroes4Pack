param([string]$Dir)
# Bulk's Red Bulk skin: bulk.png / bulkhand.png recoloured one for one (same pixels, so they sit on the same models).
# Green skin -> a hue-shifted red ramp (the shared Smash reds in the middle); brown hair -> black that greys toward the
# top (the tips and the top of the head grey).
#   redbulk       head (32x32)
#   redbulk_hand  fist (32x32)
Add-Type -AssemblyName System.Drawing
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }

# skin: highlight -> deepest shadow (warm highlight, violet-maroon shadows)
$SKIN = @{
    'B3DA77' = 'F2704E'; '7FBF60' = 'DA3030'; '509F5B' = 'B82A34'; '357749' = '912431'; '28575A' = '5F192C'; '1B3F41' = '3A1024'
    '8A192E' = '4A1020'   # the gums: darker, or they vanish into red skin
}
# hair, by height: grey at the top, black below
$HAIR_GREY = @{ '5F4134' = 'B4B4BC'; '472E2B' = '84848E' }      # rows 3-4: the tips
$HAIR_MID = @{ '5F4134' = '6E6E78'; '472E2B' = '4A4A54' }       # row 5: going grey
$HAIR_BLACK = @{ '5F4134' = '33303A'; '472E2B' = '1D1A22' }     # row 6+
$TOP = @{ '36313D' = '9C9CA6'; '3D3745' = 'ACACB6'; '1D1628' = '70707C' }   # the top of the head (rows 0-2)

$src = [Drawing.Bitmap]::FromFile("$Dir\bulk.png")
$bmp = New-Object Drawing.Bitmap 32, 32, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt 32; $y++) { for ($x = 0; $x -lt 32; $x++) {
    $c = $src.GetPixel($x, $y)
    if ($c.A -ge 128) {
        $k = '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B
        $hair = if ($y -le 4) { $HAIR_GREY } elseif ($y -eq 5) { $HAIR_MID } else { $HAIR_BLACK }
        if ($y -le 2 -and $TOP.ContainsKey($k)) { $c = Hex $TOP[$k] }
        elseif ($hair.ContainsKey($k)) { $c = Hex $hair[$k] }
        elseif ($SKIN.ContainsKey($k)) { $c = Hex $SKIN[$k] }
    }
    $bmp.SetPixel($x, $y, $c)
} }
$bmp.Save("$Dir\redbulk.png", [Drawing.Imaging.ImageFormat]::Png); "wrote redbulk.png"
$src.Dispose(); $bmp.Dispose()

$HAND = @{ '46A054' = 'DA3030'; '3A8944' = 'B82A34'; '2E7436' = '912431'; '1F5A24' = '5F192C' }
$src = [Drawing.Bitmap]::FromFile("$Dir\bulkhand.png")
$bmp = New-Object Drawing.Bitmap 32, 32, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt 32; $y++) { for ($x = 0; $x -lt 32; $x++) {
    $c = $src.GetPixel($x, $y)
    if ($c.A -ge 128) { $k = '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B; if ($HAND.ContainsKey($k)) { $c = Hex $HAND[$k] } }
    $bmp.SetPixel($x, $y, $c)
} }
$bmp.Save("$Dir\redbulk_hand.png", [Drawing.Imaging.ImageFormat]::Png); "wrote redbulk_hand.png"
$src.Dispose(); $bmp.Dispose()
