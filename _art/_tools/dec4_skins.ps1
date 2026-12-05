param([string]$Item, [string]$Vanilla)
# Three recolour skins, every texture kept pixel for pixel (the models are built on them):
#   Bluehood (Greenhood)      hood + bow accents green -> royal blue
#   Red Velvet (Cake Monster) chocolate -> red velvet sponge, cream crumbs; steel rolling pin; red velvet thrown cakes
#   Goku Black (Karakot)      green potara earring; pink ki; Super Saiyan Rose hair for the ult
# $Item = assets\minecraft\textures\item, $Vanilla = _art\_original\vanilla (cake_side/top/bottom)
Add-Type -AssemblyName System.Drawing
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
function Key($c) { '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B }

# one-for-one colour map (exact hex -> hex); $Fix = extra per-pixel overrides "x,y" -> hex
function Convert-Map([string]$Src, [string]$Dst, [hashtable]$Map, [hashtable]$Fix = @{}) {
    $s = [Drawing.Bitmap]::FromFile($Src); $b = New-Object Drawing.Bitmap $s.Width, $s.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $s.Height; $y++) { for ($x = 0; $x -lt $s.Width; $x++) {
        $c = $s.GetPixel($x, $y)
        if ($c.A -gt 0 -and $Map.ContainsKey((Key $c))) { $n = Hex $Map[(Key $c)]; $c = [Drawing.Color]::FromArgb($c.A, $n.R, $n.G, $n.B) }
        if ($Fix.ContainsKey("$x,$y")) { $c = Hex $Fix["$x,$y"] }
        $b.SetPixel($x, $y, $c)
    } }
    $s.Dispose(); $b.Save($Dst, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); "wrote $(Split-Path $Dst -Leaf)"
}

# brightness rank -> ramp step (for textures with too many colours to map by hand, e.g. wood grain)
function Convert-Rank([string]$Src, [string]$Dst, [string[]]$Ramp) {
    $s = [Drawing.Bitmap]::FromFile($Src); $b = New-Object Drawing.Bitmap $s.Width, $s.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $ls = New-Object System.Collections.Generic.List[double]
    for ($y = 0; $y -lt $s.Height; $y++) { for ($x = 0; $x -lt $s.Width; $x++) { $c = $s.GetPixel($x, $y); if ($c.A -gt 0) { $ls.Add([double]$c.GetBrightness()) } } }
    $sorted = $ls.ToArray(); [Array]::Sort($sorted)
    for ($y = 0; $y -lt $s.Height; $y++) { for ($x = 0; $x -lt $s.Width; $x++) {
        $c = $s.GetPixel($x, $y)
        if ($c.A -gt 0) {
            $l = [double]$c.GetBrightness(); $lo = [Array]::BinarySearch($sorted, $l); if ($lo -lt 0) { $lo = -$lo - 1 }
            while ($lo -gt 0 -and $sorted[$lo - 1] -eq $l) { $lo-- }
            $k = $lo / $sorted.Length; $i = [Math]::Min($Ramp.Count - 1, [int][Math]::Floor($k * $Ramp.Count))
            $n = Hex $Ramp[$i]; $c = [Drawing.Color]::FromArgb($c.A, $n.R, $n.G, $n.B)
        }
        $b.SetPixel($x, $y, $c)
    } }
    $s.Dispose(); $b.Save($Dst, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); "wrote $(Split-Path $Dst -Leaf)"
}

# HSL hue swap: every coloured pixel (inside the hue window) gets the target hue, hue-shifted by lightness
# (lights lean warmer pink, shadows lean violet); saturation, lightness and alpha kept, so the energy reads the same.
function ConvertFrom-Hsl([double]$h, [double]$s, [double]$l) {
    $h = (($h % 360) + 360) % 360 / 360
    if ($s -eq 0) { $r = $g = $bb = $l } else {
        $q = if ($l -lt 0.5) { $l * (1 + $s) } else { $l + $s - $l * $s }; $p = 2 * $l - $q
        $f = { param($t) if ($t -lt 0) { $t += 1 }; if ($t -gt 1) { $t -= 1 }; if ($t -lt 1 / 6) { $p + ($q - $p) * 6 * $t } elseif ($t -lt 0.5) { $q } elseif ($t -lt 2 / 3) { $p + ($q - $p) * (2 / 3 - $t) * 6 } else { $p } }
        $r = & $f ($h + 1 / 3); $g = & $f $h; $bb = & $f ($h - 1 / 3)
    }
    @([int][Math]::Round($r * 255), [int][Math]::Round($g * 255), [int][Math]::Round($bb * 255))
}
function Convert-Hue([string]$Src, [string]$Dst, [double]$Target, [double]$HueLo = 0, [double]$HueHi = 360, [double]$Sat = 1) {
    $s = [Drawing.Bitmap]::FromFile($Src); $b = New-Object Drawing.Bitmap $s.Width, $s.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $s.Height; $y++) { for ($x = 0; $x -lt $s.Width; $x++) {
        $c = $s.GetPixel($x, $y)
        if ($c.A -gt 0 -and $c.GetSaturation() -gt 0.12 -and $c.GetHue() -ge $HueLo -and $c.GetHue() -le $HueHi) {
            $l = $c.GetBrightness(); $rgb = ConvertFrom-Hsl ($Target + ($l - 0.5) * 30) ($c.GetSaturation() * $Sat) $l
            $c = [Drawing.Color]::FromArgb($c.A, $rgb[0], $rgb[1], $rgb[2])
        }
        $b.SetPixel($x, $y, $c)
    } }
    $s.Dispose(); $b.Save($Dst, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); "wrote $(Split-Path $Dst -Leaf)"
    if (Test-Path "$Src.mcmeta") { Copy-Item "$Src.mcmeta" "$Dst.mcmeta" -Force }
}

# ---- Bluehood: the five hood greens -> a royal blue ramp (cyan-leaning lights, violet-leaning shadows) ----
$BLUE = @{ '5EA343' = '2B3F9E'; '7FBF60' = '3D68CC'; 'C0EA70' = '5FA2EE'; 'E6FC81' = '9AD2FB'; 'FFFB91' = 'D6F2FF' }
$g = "$Item\greenhood"
Convert-Map "$g\greenhood.png" "$g\bluehood.png" $BLUE
Convert-Map "$g\bow.png" "$g\bluehood_bow.png" $BLUE

# ---- Red Velvet: chocolate -> red velvet sponge (Smash reds), crumbs -> cream frosting ----
$c = "$Item\cake_munster"
$VELVET = @{ '712700' = '5F192C'; '863800' = '7A1D30'; '914700' = '912431'; 'A65609' = 'B02A33'; 'D77C30' = 'DA3030'
             'B68E51' = 'E0D3B8'; 'D4C491' = 'FDF4D8' }
Convert-Map "$c\cake_munster.png" "$c\redvelvet.png" $VELVET
# the thrown cakes: vanilla cake's brown sponge -> red velvet, frosting and cherries kept
$SPONGE = @{ '6B3420' = '4A1424'; '7F3A1D' = '5F192C'; '8D4324' = '7A1D30'; 'A74B24' = '912431'; 'BB581D' = 'B02A33'; 'C76124' = 'C8383A' }
foreach ($n in 'cake_side', 'cake_top', 'cake_bottom') { Convert-Map "$Vanilla\$n.png" "$c\redvelvet_$n.png" $SPONGE }
# steel rolling pin: the wood grain by brightness rank onto a steel ramp, so it reads as brushed metal
Convert-Rank "$c\rolling_pin.png" "$c\redvelvet_rolling_pin.png" @('5C6176', '7A8196', 'A8AFBE', 'C4CBD8', 'E2E7EF')

# ---- Goku Black ----
$k = "$Item\kakarot"
# green potara earring on his left ear (ring on top, the green bead under it)
Convert-Map "$k\goku.png" "$k\gokublack.png" @{} @{ '22,19' = 'F5CC27'; '22,20' = '3FBF5A' }
# Super Saiyan Rose for the ult: the gold hair -> rose ramp, teal eyes -> grey
$ROSE = @{ 'CDB700' = 'B04A7C'; 'D19C47' = 'D06E9C'; 'D6C846' = 'E892B8'; 'E1D24B' = 'F4B2CE'; 'E8DB6A' = 'FDD6E6'; '6ACD96' = 'BABABA' }
Convert-Map "$k\goku_saiyan.png" "$k\gokublack_rose.png" $ROSE @{ '22,19' = 'F5CC27'; '22,20' = '3FBF5A' }
# pink ki (Black's signature), rose ki for the ult
foreach ($n in 'ki_blast', 'ki_blast_trail', 'kame_do_sphere', 'kame_do_anim', 'kame_do_trail', 'ki_blast_saiyan') {
    Convert-Hue "$k\$n.png" "$k\gokublack_$n.png" 318 0 360 0.72   # softer pink-lavender, like his Rose aura
}
