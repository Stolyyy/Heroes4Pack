param([string]$Dir)
# Karakot's Ultra Instinct skin. Base look = the pack's Ultra Instinct "Sign" texture (black hair, silver streaks) as is;
# the ult = Mastered Ultra Instinct: the same pixels with all the hair recoloured silver-white (lavender-grey shading),
# plus white ki. $Dir = assets\minecraft\textures\item\kakarot
#   ultrainstinct_mastered            head (32x32, same layout as goku.png / ultrainstinct.png)
#   ultrainstinct_<ki texture>        white ki (animated sheets keep their .mcmeta)
Add-Type -AssemblyName System.Drawing
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }

# hair: outline -> deep silver (still reads as an edge), dark streaks -> mid silver, silver streaks -> near white
$HAIR = @{ '1F1419' = '6E6A86'; '433A3E' = 'ADABC2'; '88878E' = 'ECECF4' }
$src = [Drawing.Bitmap]::FromFile("$Dir\ultrainstinct.png")
$bmp = New-Object Drawing.Bitmap 32, 32, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt 32; $y++) { for ($x = 0; $x -lt 32; $x++) {
    $c = $src.GetPixel($x, $y)
    if ($c.A -gt 0) {
        $k = '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B
        $eye = $y -ge 17 -and $y -le 20 -and (($x -ge 7 -and $x -le 12) -or ($x -ge 15 -and $x -le 20))   # pupils stay dark
        if ($HAIR.ContainsKey($k) -and -not $eye -and $y -lt 25) { $c = Hex $HAIR[$k] }
    }
    $bmp.SetPixel($x, $y, $c)
} }
$bmp.Save("$Dir\ultrainstinct_mastered.png", [Drawing.Imaging.ImageFormat]::Png); "wrote ultrainstinct_mastered.png"
$src.Dispose(); $bmp.Dispose()

# white ki: every coloured pixel -> a pale silver-lavender of matching brightness, lifted so the edges glow instead of greying out
foreach ($n in 'ki_blast', 'ki_blast_trail', 'kame_do_sphere', 'kame_do_anim', 'kame_do_trail') {
    $src = [Drawing.Bitmap]::FromFile("$Dir\$n.png")
    $bmp = New-Object Drawing.Bitmap $src.Width, $src.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $src.Height; $y++) { for ($x = 0; $x -lt $src.Width; $x++) {
        $c = $src.GetPixel($x, $y)
        if ($c.A -gt 0 -and $c.GetSaturation() -gt 0.12) {
            $l = 0.42 + 0.58 * [double]$c.GetBrightness()          # lift
            $v = [int][Math]::Round($l * 255)
            $c = [Drawing.Color]::FromArgb($c.A, [Math]::Max(0, $v - 14), [Math]::Max(0, $v - 10), [Math]::Min(255, $v + 6))   # cool silver tint
        }
        $bmp.SetPixel($x, $y, $c)
    } }
    $bmp.Save("$Dir\ultrainstinct_$n.png", [Drawing.Imaging.ImageFormat]::Png); "wrote ultrainstinct_$n.png"
    $src.Dispose(); $bmp.Dispose()
    if (Test-Path "$Dir\$n.png.mcmeta") { Copy-Item "$Dir\$n.png.mcmeta" "$Dir\ultrainstinct_$n.png.mcmeta" -Force }
}
