param([string]$Dir)
# Paints the Comic Panel kill effect's pixel art:
#   comicpanel_back_l / _r   the panel's background (48x56): a sunburst with Ben-Day dots, split down a ragged tear
#                            into its two halves (each the full panel, the other half clear, so they line up in game)
#   comicpanel_kapow         the KAPOW! burst (72x44)
#   comicpanel_kapow_shadow  its black drop shadow
#   comicpanel_ink / _side   the 3D frame's ink: front and edges
Add-Type -AssemblyName System.Drawing

function Mix($c1, $c2, [double]$k) {
    $k = [Math]::Max(0.0, [Math]::Min(1.0, $k))
    return @(($c1[0] + ($c2[0] - $c1[0]) * $k), ($c1[1] + ($c2[1] - $c1[1]) * $k), ($c1[2] + ($c2[2] - $c1[2]) * $k))
}
function New-Canvas([int]$w, [int]$h) { New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb) }
function Set-Px($bmp, [int]$x, [int]$y, $c, [int]$a = 255) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb($a, [int]$c[0], [int]$c[1], [int]$c[2])) }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }

# ---------------- the background: sunburst + Ben-Day dots, torn in two
$BW = 48; $BH = 56; $Fx = 24.0; $Fy = 24.0  # focal point: about where their chest is
$RAY_A = @(255, 222, 74); $RAY_B = @(252, 168, 52)
$DOT_A = @(246, 150, 60); $DOT_B = @(226, 76, 56)
$Rays = 18
# the tear: a ragged line down the middle (x for each row)
$tear = @(); $rnd = New-Object Random 11; $tx = 24
for ($y = 0; $y -lt $BH; $y++) { $tx += $rnd.Next(-1, 2); $tx = [Math]::Max(21, [Math]::Min(27, $tx)); $tear += $tx }

$left = New-Canvas $BW $BH; $right = New-Canvas $BW $BH
for ($y = 0; $y -lt $BH; $y++) {
    for ($x = 0; $x -lt $BW; $x++) {
        $dx = $x + 0.5 - $Fx; $dy = $y + 0.5 - $Fy
        $th = [Math]::Atan2($dy, $dx); $dist = [Math]::Sqrt($dx * $dx + $dy * $dy)
        $ray = [int][Math]::Floor(($th + [Math]::PI) / (2 * [Math]::PI) * $Rays) % 2
        $c = if ($ray -eq 0) { $RAY_A } else { $RAY_B }
        # Ben-Day dots on a staggered 4px grid, growing with distance from the focal point
        $gj = [Math]::Round($y / 4.0); $gy = 4 * $gj; $gx = 4 * [Math]::Round(($x - ($gj % 2) * 2) / 4.0) + ($gj % 2) * 2
        $dd = [Math]::Sqrt(($x - $gx) * ($x - $gx) + ($y - $gy) * ($y - $gy))
        $dotR = [Math]::Min(1.1, $dist / 24.0)
        if ($dist -gt 7 -and $dd -le $dotR) { $c = if ($ray -eq 0) { $DOT_A } else { $DOT_B } }
        # a soft white flash right behind them
        $c = Mix $c @(255, 252, 235) ([Math]::Max(0.0, 1 - $dist / 9.0))
        if ($x -lt $tear[$y]) { Set-Px $left $x $y $c; $right.SetPixel($x, $y, [Drawing.Color]::Transparent) }
        else { Set-Px $right $x $y $c; $left.SetPixel($x, $y, [Drawing.Color]::Transparent) }
    }
}
Save-Png $left 'comicpanel_back_l'
Save-Png $right 'comicpanel_back_r'

# ---------------- KAPOW!
$KW = 96; $KH = 56; $Kx = 48.0; $Ky = 28.0
$Spikes = 13
$rnd = New-Object Random 5
$jag = @(); for ($i = 0; $i -lt $Spikes; $i++) { $jag += 0.88 + $rnd.NextDouble() * 0.2 }
# star mask: 0 outside, 1 the red outer burst, 2 the yellow inner burst
function Get-Star([double]$x, [double]$y, [double]$size) {
    $dx = ($x - $Kx) / (46.0 * $size); $dy = ($y - $Ky) / (27.0 * $size)
    $d = [Math]::Sqrt($dx * $dx + $dy * $dy)
    $u = ([Math]::Atan2($dy, $dx) + [Math]::PI) / (2 * [Math]::PI) * $Spikes
    $i = [int][Math]::Floor($u) % $Spikes; $f = $u - [Math]::Floor($u)
    $tri = 1 - [Math]::Abs($f - 0.5) * 2               # 1 at a spike's tip, 0 between spikes
    $edge = (0.62 + 0.38 * $tri) * $jag[$i]
    return ($d -le $edge)
}
$mask = New-Object 'int[,]' $KW, $KH
for ($y = 0; $y -lt $KH; $y++) { for ($x = 0; $x -lt $KW; $x++) {
    if (Get-Star ($x + 0.5) ($y + 0.5) 0.8) { $mask[$x, $y] = 2 } elseif (Get-Star ($x + 0.5) ($y + 0.5) 1.0) { $mask[$x, $y] = 1 }
} }

# the letters: a 5x7 font, each font pixel drawn 2x2, leaning forward
$GLYPHS = @{
    'K' = @('10001', '10010', '10100', '11000', '10100', '10010', '10001')
    'A' = @('01110', '10001', '10001', '11111', '10001', '10001', '10001')
    'P' = @('11110', '10001', '10001', '11110', '10000', '10000', '10000')
    'O' = @('01110', '10001', '10001', '10001', '10001', '10001', '01110')
    'W' = @('10001', '10001', '10001', '10101', '10101', '11011', '10001')
    '!' = @('1', '1', '1', '1', '1', '0', '1')
}
$letters = New-Object 'bool[,]' $KW, $KH
$text = 'KAPOW!'
$totalW = 0; foreach ($ch in $text.ToCharArray()) { $totalW += $GLYPHS["$ch"][0].Length * 2 + 3 }; $totalW -= 3
$cx = [int](($KW - $totalW) / 2) - 1; $top = [int](($KH - 21) / 2)
foreach ($ch in $text.ToCharArray()) {
    $g = $GLYPHS["$ch"]
    for ($r = 0; $r -lt 7; $r++) {
        $lean = 0   # italic: upper rows shifted right
        for ($c = 0; $c -lt $g[$r].Length; $c++) {
            if ($g[$r][$c] -ne '1') { continue }
            for ($oy = 0; $oy -lt 3; $oy++) { for ($ox = 0; $ox -lt 2; $ox++) {
                $px = $cx + $c * 2 + $ox + $lean; $py = $top + $r * 3 + $oy
                if ($px -ge 0 -and $px -lt $KW -and $py -ge 0 -and $py -lt $KH) { $letters[$px, $py] = $true }
            } }
        }
    }
    $cx += $g[0].Length * 2 + 3
}

$INK = @(18, 16, 24); $RED = @(226, 46, 44); $RED_HI = @(246, 96, 70); $YEL = @(255, 222, 58); $YEL_HI = @(255, 246, 150)
$LET = @(226, 36, 46); $LET_HI = @(255, 112, 96); $LET_EXT = @(104, 12, 24)
# the letters' 3D extrusion, down and to the right
$ext = New-Object 'bool[,]' $KW, $KH
for ($y = 0; $y -lt $KH; $y++) { for ($x = 0; $x -lt $KW; $x++) {
    if ($letters[$x, $y]) { continue }
    foreach ($k in 1) { if ($x - $k -ge 0 -and $y - $k -ge 0 -and $letters[($x - $k), ($y - $k)]) { $ext[$x, $y] = $true } }
} }
$kapow = New-Canvas $KW $KH; $shadow = New-Canvas $KW $KH
for ($y = 0; $y -lt $KH; $y++) {
    for ($x = 0; $x -lt $KW; $x++) {
        $m = $mask[$x, $y]
        $outside = $m -eq 0
        # outlines: a pixel next to a different region gets ink
        $border = $false; $letEdge = $false
        foreach ($o in @(-1, 0), @(1, 0), @(0, -1), @(0, 1)) {
            $nx = $x + $o[0]; $ny = $y + $o[1]
            $nm = if ($nx -ge 0 -and $nx -lt $KW -and $ny -ge 0 -and $ny -lt $KH) { $mask[$nx, $ny] } else { 0 }
            if (-not $outside -and $nm -eq 0) { $border = $true }
        }
        $isLet = $letters[$x, $y]; $isExt = $ext[$x, $y]
        if (-not $isLet -and -not $isExt) {
            foreach ($o in @(0, -1), @(-1, 0), @(1, 0), @(0, 1), @(1, 1)) {
                $nx = $x + $o[0]; $ny = $y + $o[1]
                if ($nx -ge 0 -and $nx -lt $KW -and $ny -ge 0 -and $ny -lt $KH -and ($letters[$nx, $ny] -or $ext[$nx, $ny])) { $letEdge = $true }
            }
        }
        if ($outside -and -not ($isLet -or $isExt -or $letEdge)) { $kapow.SetPixel($x, $y, [Drawing.Color]::Transparent); $shadow.SetPixel($x, $y, [Drawing.Color]::Transparent); continue }
        Set-Px $shadow $x $y $INK
        # the letters sit on top of everything, bursting out past the star if they have to
        if ($isLet) {
            $hi = ($y -gt 0 -and -not $letters[$x, ($y - 1)])          # lit from above
            Set-Px $kapow $x $y ($(if ($hi) { $LET_HI } else { $LET })); continue
        }
        if ($isExt) { Set-Px $kapow $x $y $LET_EXT; continue }
        if ($letEdge) { Set-Px $kapow $x $y $INK; continue }
        if ($border) { Set-Px $kapow $x $y $INK; continue }
        if ($m -eq 2) {
            $c = $YEL; if ($y -lt $Ky - 6) { $c = Mix $YEL $YEL_HI 0.5 }
            Set-Px $kapow $x $y $c
        } else {
            $inner = $false; foreach ($o in @(-1, 0), @(1, 0), @(0, -1), @(0, 1)) { $nx = $x + $o[0]; $ny = $y + $o[1]; if ($mask[$nx, $ny] -eq 2) { $inner = $true } }
            $c = if ($inner) { $INK } elseif ($y -lt $Ky - 8) { $RED_HI } else { $RED }
            Set-Px $kapow $x $y $c
        }
    }
}
Save-Png $kapow 'comicpanel_kapow'
Save-Png $shadow 'comicpanel_kapow_shadow'

# ---------------- the frame's ink (16x16): flat colours (any grain streaks and shimmers on the long thin bars)
$inkBmp = New-Canvas 16 16; $side = New-Canvas 16 16; $rnd = New-Object Random 3
for ($y = 0; $y -lt 16; $y++) { for ($x = 0; $x -lt 16; $x++) {
    Set-Px $inkBmp $x $y @(20, 18, 26)
    Set-Px $side $x $y @(52, 50, 64)
} }
Save-Png $inkBmp 'comicpanel_ink'
Save-Png $side 'comicpanel_ink_side'
