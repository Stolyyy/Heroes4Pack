param([string]$Dir)
# Paints the Spider-Verse portal's layers (64x64 each). In game they're stacked at different depths and spun at
# different speeds, so the tunnel is real 3D rather than painted on:
#   spiderverse_portal_shell.png   - the lilac crystal shell with the outermost orange frame (front)
#   spiderverse_portal_frame1..3   - the orange hexagon frames going back, each glowing a bit hotter
#   spiderverse_portal_back.png    - the purple space at the far end, with its white glow
Add-Type -AssemblyName System.Drawing
$N = 64; $Cx = 31.5; $Cy = 31.5; $HexR = 31.0
$FrameScale = 0.82   # the shell's frame, as a share of the whole texture

function Get-Hex([double]$dx, [double]$dy, [double]$deg) {
    $ang = -$deg * [Math]::PI / 180
    $hx = $dx * [Math]::Cos($ang) - $dy * [Math]::Sin($ang); $hy = $dx * [Math]::Sin($ang) + $dy * [Math]::Cos($ang)
    $ax = [Math]::Abs($hx) / 0.8660254
    return [Math]::Max($ax, [Math]::Abs($hy) + $ax * 0.5)
}
function Mix($c1, $c2, [double]$k) {
    $k = [Math]::Max(0.0, [Math]::Min(1.0, $k))
    return @(($c1[0] + ($c2[0] - $c1[0]) * $k), ($c1[1] + ($c2[1] - $c1[1]) * $k), ($c1[2] + ($c2[2] - $c1[2]) * $k))
}

$EDGE = @(170, 40, 40)
$FRAME_OUT = @(232, 78, 32); $FRAME_MID = @(250, 122, 40); $FRAME_IN = @(255, 196, 70); $FRAME_HI = @(255, 232, 140)
$SPACE_OUT = @(58, 18, 118); $SPACE_IN = @(140, 100, 250); $GLOW = @(230, 225, 255); $WHITE = @(255, 255, 255)
$SHELL = @(150, 100, 225); $SHELL_HI = @(232, 205, 255)

# One orange frame pixel, $edgePx in from the frame's outline; $null where it's not frame.
function Get-Frame([double]$edgePx, [double]$thick, [double]$hot) {
    if ($edgePx -lt 0) { return $null }
    if ($edgePx -lt 0.8) { return $EDGE }
    if ($edgePx -lt $thick) {
        $k = ($edgePx - 0.8) / ($thick - 0.8)
        if ($k -lt 0.35) { $c = Mix $FRAME_OUT $FRAME_MID ($k / 0.35) }
        elseif ($k -lt 0.75) { $c = Mix $FRAME_MID $FRAME_IN (($k - 0.35) / 0.4) }
        else { $c = $FRAME_HI }
        return (Mix $c $FRAME_HI $hot)
    }
    if ($edgePx -lt $thick + 0.9) { return $EDGE }
    return $null
}

function Save-Layer([string]$name, [scriptblock]$paint) {
    $bmp = New-Object Drawing.Bitmap $N, $N, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($py = 0; $py -lt $N; $py++) {
        for ($px = 0; $px -lt $N; $px++) {
            $res = & $paint $px $py
            if ($null -eq $res) { $bmp.SetPixel($px, $py, [Drawing.Color]::FromArgb(0, 0, 0, 0)); continue }
            $c = $res[0]; $al = $res[1]
            if ($py % 2 -eq 1) { $c = Mix $c @(0, 0, 0) 0.08 } # scanlines
            $bmp.SetPixel($px, $py, [Drawing.Color]::FromArgb([int]$al, [int]$c[0], [int]$c[1], [int]$c[2]))
        }
    }
    $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
    "wrote $name.png"
}

# ---- front: the crystal shell round the outermost frame; open in the middle
Save-Layer 'spiderverse_portal_shell' {
    param($px, $py)
    $dx = $px - $Cx; $dy = $py - $Cy
    $df = Get-Hex ($dx / ($HexR * $FrameScale)) ($dy / ($HexR * $FrameScale)) 0
    if ($df -le 1.0) {
        $f = Get-Frame ((1 - $df) * $HexR * $FrameScale) 5.0 0
        if ($null -eq $f) { return $null }
        return @($f, 255)
    }
    $d1 = Get-Hex ($dx / $HexR) ($dy / $HexR) 0
    $d2 = Get-Hex (($dx - 0.5) / ($HexR * 0.97)) (($dy + 0.5) / ($HexR * 0.97)) 22
    $dm = [Math]::Min($d1, $d2)
    if ($dm -gt 1.0) { return $null }
    $c = Mix $SHELL $SHELL_HI ((1 - $dm) * 3.5 - 0.15); $al = 185
    $in1 = (1 - $d1) * $HexR; $in2 = (1 - $d2) * $HexR * 0.97
    if (($d1 -le 1 -and $in1 -lt 1.0) -or ($d2 -le 1 -and $in2 -lt 1.0) -or ([Math]::Abs($d1 - $d2) -lt 0.015 -and $dm -gt 0.9)) { $c = $SHELL_HI; $al = 245 }
    return @($c, $al)
}

# ---- the frames going back: each fills its texture (the game sizes them), each a bit hotter
foreach ($lv in 1, 2, 3) {
    $hot = 0.15 * $lv
    Save-Layer "spiderverse_portal_frame$lv" {
        param($px, $py)
        $d = Get-Hex (($px - $Cx) / $HexR) (($py - $Cy) / $HexR) 0
        if ($d -gt 1.0) { return $null }
        $f = Get-Frame ((1 - $d) * $HexR) 7.0 $hot
        if ($null -eq $f) { return $null }
        return @($f, 255)
    }
}

# ---- the far end: purple space, stars, and the glow
$rnd = New-Object Random 7
Save-Layer 'spiderverse_portal_back' {
    param($px, $py)
    $dx = $px - $Cx; $dy = $py - $Cy
    $d = Get-Hex ($dx / $HexR) ($dy / $HexR) 0
    if ($d -gt 1.0) { return $null }
    $c = Mix $SPACE_OUT $SPACE_IN ((1 - $d) * 1.2)
    $roll = $rnd.NextDouble()
    if ($roll -lt 0.035) { $c = Mix $c $WHITE 0.8 }
    elseif ($roll -lt 0.08) { $c = Mix $c @(255, 60, 170) 0.4 }
    $gd = [Math]::Sqrt($dx * $dx + $dy * $dy)
    $c = Mix $c $GLOW ([Math]::Pow([Math]::Max(0, 1 - $gd / 16.0), 1.6))
    if ($gd -lt 3.5) { $c = $WHITE }
    return @($c, 255)
}
