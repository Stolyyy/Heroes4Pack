# Spider-Man 2099 versions of Spooderman's web and Spooder Buddy, in the 2099 suit's own colours
# (sampled from assets/smash/textures/entity/equipment/humanoid/2099.png).
Add-Type -AssemblyName System.Drawing
$t = 'C:\Users\pomal\AppData\Roaming\PrismLauncher\instances\MapEditor\minecraft\resourcepacks\Hero4Pack\assets\minecraft\textures\item\spooderman'

$SUIT_RED = @(192, 0, 0)       # the suit's main red (its most common red)
$RED_HI = @(197, 0, 0)         # its brightest red
$RED_LO = @(162, 0, 0)         # its shadow red
# the suit's blue ramp, darkest to brightest, keyed by the buddy's original red brightness
$BLUES = @(
    @(45, 11, 29, 76),
    @(55, 17, 43, 119),
    @(65, 25, 55, 143),
    @(78, 36, 73, 183)
)
$LEG_DARK = @(7, 17, 45)       # the suit's near-black blue
$DARKEST = @(3, 9, 25)

function Get-Lum($r, $g, $b) { 0.299 * $r + 0.587 * $g + 0.114 * $b }

function Get-Blue($lum) {
    if ($lum -le $BLUES[0][0]) { return $BLUES[0][1..3] }
    for ($i = 0; $i -lt $BLUES.Count - 1; $i++) {
        $a = $BLUES[$i]; $b = $BLUES[$i + 1]
        if ($lum -le $b[0]) {
            $k = ($lum - $a[0]) / ($b[0] - $a[0])
            return @([int]($a[1] + ($b[1] - $a[1]) * $k), [int]($a[2] + ($b[2] - $a[2]) * $k), [int]($a[3] + ($b[3] - $a[3]) * $k))
        }
    }
    return $BLUES[-1][1..3]
}

# One buddy pixel -> its 2099 colour.
function Convert-BuddyPixel($r, $g, $b) {
    $lum = Get-Lum $r $g $b
    $reddish = $r -gt 1.6 * $g -and $r -gt 1.3 * $b
    if ($reddish) {
        if ($lum -ge 120) { return $SUIT_RED }   # orange leg joints -> red accents
        if ($lum -ge 85) { return $RED_HI }      # bright markings on the shell -> red
        if ($lum -ge 80) { return $RED_LO }
        return (Get-Blue $lum)                   # the shell itself -> 2099 blue
    }
    if ($b -gt $r -and $b -gt 70) { return $SUIT_RED } # the blue band between segments -> the red stripe
    if ($lum -lt 50) {                                 # dark legs / outlines
        if ($lum -lt 25) { return $DARKEST }
        return $LEG_DARK
    }
    return @($r, $g, $b)
}

function Convert-Texture($in, $out, [scriptblock]$map) {
    $src = [Drawing.Bitmap]::FromFile($in)
    $bmp = New-Object Drawing.Bitmap $src.Width, $src.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $src.Height; $y++) {
        for ($x = 0; $x -lt $src.Width; $x++) {
            $p = $src.GetPixel($x, $y)
            if ($p.A -eq 0) { $bmp.SetPixel($x, $y, $p); continue }
            $c = & $map $p.R $p.G $p.B
            $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb($p.A, $c[0], $c[1], $c[2]))
        }
    }
    $src.Dispose()
    $bmp.Save($out, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
    "wrote $(Split-Path $out -Leaf)"
}

# Web: the suit's red, every strand.
Convert-Texture "$t\webbing.png" "$t\2099_webbing.png" { param($r, $g, $b) $SUIT_RED }
# Buddy: body and both animated leg strips.
Convert-Texture "$t\spider.png" "$t\2099_spider.png" { param($r, $g, $b) Convert-BuddyPixel $r $g $b }
foreach ($side in 'left', 'right') {
    Convert-Texture "$t\spider_${side}_legs.png" "$t\2099_spider_${side}_legs.png" { param($r, $g, $b) Convert-BuddyPixel $r $g $b }
    Copy-Item "$t\spider_${side}_legs.png.mcmeta" "$t\2099_spider_${side}_legs.png.mcmeta" -Force
}
