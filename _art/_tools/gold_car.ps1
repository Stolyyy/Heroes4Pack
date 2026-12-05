param([string]$Vanilla, [string]$Out)
# Golden Bulk's car: every vanilla block texture the road roller is built from, recoloured into the real gold block
# palette (pattern kept, so planks still read as planks etc.). Each pixel's brightness rank within that texture picks a step
# of the gold ramp. The coal (roller, tyres) uses the darker raw-gold end; the glass stays glass.
#   bulkcar_gold_<texture>  16x16
Add-Type -AssemblyName System.Drawing
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }

# vanilla gold_block, dark -> light (raw_gold_block's two darkest under it for the coal)
$GOLD = @('CC8E27', 'D39632', 'F9BD23', 'F5CC27', 'FFD83E', 'FFEC4F', 'FFFD90', 'FEFFBD')
$DARKGOLD = @('AE6D26', 'C98C1C', 'CC8E27', 'D39632', 'F9BD23')
$JOBS = [ordered]@{ red_sandstone = $GOLD; oak_planks = $GOLD; smooth_stone_slab_side = $GOLD; quartz_block_side = $GOLD; coal_block = $DARKGOLD }

foreach ($name in $JOBS.Keys) {
    $ramp = $JOBS[$name]
    $src = [Drawing.Bitmap]::FromFile("$Vanilla\$name.png")
    $lum = New-Object 'double[,]' $src.Width, $src.Height; $lo = 9; $hi = -1
    for ($y = 0; $y -lt $src.Height; $y++) { for ($x = 0; $x -lt $src.Width; $x++) {
        $c = $src.GetPixel($x, $y); $l = (0.3 * $c.R + 0.59 * $c.G + 0.11 * $c.B) / 255
        $lum[$x, $y] = $l; $lo = [Math]::Min($lo, $l); $hi = [Math]::Max($hi, $l)
    } }
    $all = @(foreach ($v in $lum) { $v })
    $bmp = New-Object Drawing.Bitmap $src.Width, $src.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $src.Height; $y++) { for ($x = 0; $x -lt $src.Width; $x++) {
        # rank, not min-max: a few outlier pixels would otherwise flatten the rest into one shade
        $l = $lum[$x, $y]; $below = @($all | Where-Object { $_ -lt $l }).Count; $same = @($all | Where-Object { $_ -eq $l }).Count
        $k = ($below + $same / 2.0) / $all.Count
        $i = [Math]::Min($ramp.Count - 1, [int][Math]::Floor($k * $ramp.Count))
        $bmp.SetPixel($x, $y, (Hex $ramp[$i]))
    } }
    $bmp.Save("$Out\bulkcar_gold_$name.png", [Drawing.Imaging.ImageFormat]::Png); "wrote bulkcar_gold_$name.png"
    $src.Dispose(); $bmp.Dispose()
}
