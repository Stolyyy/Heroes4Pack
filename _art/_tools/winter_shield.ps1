param([string]$Dir)
# Sgt's Bucks skin: the Winter Soldier shield. Same 32x32 layout as sgt/shield.png (disc rows 3-27, strap rows 28-31
# copied as is): the default shield's own pixels recoloured to steel one for one (its lines are what the 3D model is built on), and a red star where the S was.
#   winter_shield      front
#   winter_shieldback  back (the default back with its red rim turned steel)
Add-Type -AssemblyName System.Drawing
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }

# steel ramp: warm highlight, cool/violet shadows; the shared Smash red for the star
$HI = Hex 'E2E7EF'; $LIGHT = Hex 'C4CBD8'; $MID = Hex 'A8AFBE'; $DARK = Hex '7A8196'; $EDGE = Hex '3E3E58'
$RED_HI = Hex 'DA3030'; $RED = Hex '912431'; $RED_LO = Hex '5F192C'
# the default shield's own pixels, recoloured one for one so every line the 3D model is built on stays put
$MAP = @{ '5F192C' = $EDGE; '912431' = $DARK; 'DA3030' = $MID; 'D2D2D3' = $LIGHT; 'FFFFFF' = (Hex 'FFFFFF') }   # the glint stays pure white

# the star where the S was: 9 px, hand-placed (centre column x 16, rows y 11-19)
$STAR = @('....#....', '....#....', '...###...', '#########', '.#######.', '..#####..', '..#####..', '.###.###.', '.##...##.')
function Test-StarPx([int]$x, [int]$y) { $r = $y - 11; $q = $x - 12; $r -ge 0 -and $r -lt $STAR.Count -and $q -ge 0 -and $q -lt 9 -and $STAR[$r][$q] -eq [char]'#' }

$src = [Drawing.Bitmap]::FromFile("$Dir\shield.png")
$bmp = New-Object Drawing.Bitmap 32, 32, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt 32; $y++) { for ($x = 0; $x -lt 32; $x++) {
    $c = $src.GetPixel($x, $y)
    if ($y -lt 28 -and $c.A -ge 128) {   # the disc (rows 28+ are the strap: left as is)
        $k = '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B
        if ($MAP.ContainsKey($k)) { $c = $MAP[$k] }
        $dx = $x - 16; $dy = $y - 15
        if ($dx * $dx + $dy * $dy -le 21) {   # inside the inner ring: a plain steel dome under the star
            $c = if ($dx + $dy -le -4) { $HI } else { $LIGHT }
            if (Test-StarPx $x $y) {
                $c = if ($x -le 16) { $RED_HI } else { $RED }   # left half lit, right half shaded, like the folded star
                if ($y -ge 18 -and $x -gt 16) { $c = $RED_LO }
            }
        }
    }
    $bmp.SetPixel($x, $y, $c)
} }
$bmp.Save("$Dir\winter_shield.png", [Drawing.Imaging.ImageFormat]::Png); "wrote winter_shield.png"
$src.Dispose(); $bmp.Dispose()

# the back: the default back, its red rim turned steel (strap rows left alone)
$src = [Drawing.Bitmap]::FromFile("$Dir\shieldback.png")
$bmp = New-Object Drawing.Bitmap 32, 32, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt 32; $y++) { for ($x = 0; $x -lt 32; $x++) {
    $c = $src.GetPixel($x, $y)
    if ($y -lt 28 -and $c.A -ge 128) {
        $k = '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B
        if ($k -eq '5F192C') { $c = $EDGE } elseif ($k -eq 'DA3030') { $c = $MID } elseif ($k -eq 'FFFFFF') { $c = $HI } elseif ($k -eq 'D2D2D3') { $c = $LIGHT } elseif ($k -eq 'A6A6A6') { $c = $DARK }
    }
    $bmp.SetPixel($x, $y, $c)
} }
$bmp.Save("$Dir\winter_shieldback.png", [Drawing.Imaging.ImageFormat]::Png); "wrote winter_shieldback.png"
$src.Dispose(); $bmp.Dispose()
