param([string]$Out)
# Paints the Spider-Verse portal kill effect's texture (64x64) from scratch, after the films' Spider Society portal:
# thick orange hexagon frames nested one inside the next, each turned a little further, receding down a purple tunnel
# to a white glow, with scanlines over it - inside a pale lilac crystal shell.
# (spiderverse_portal.ps1 is the earlier comic-vortex version.)
Add-Type -AssemblyName System.Drawing
$N = 64; $Cx = 31.5; $Cy = 31.5
$HexR = 31.0                 # centre to point, at full size
$TunnelScale = 0.82          # the outermost orange frame, inside the shell
$Levels = 4
$Shrink = 0.6               # each frame this much the size of the one outside it
$Twist = 9.0                # degrees each frame turns
$Drift = @(0.9, -0.7)        # px the tunnel's centre drifts per frame (looking slightly into it)

# hex distance (0 centre, 1 outline), pointy-top regular hexagon of circumradius 1, after turning by $deg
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

$EDGE = @(170, 40, 40)                                           # thin dark line round each frame
$FRAME_OUT = @(232, 78, 32); $FRAME_MID = @(250, 122, 40); $FRAME_IN = @(255, 196, 70); $FRAME_HI = @(255, 232, 140)
$SPACE_OUT = @(58, 18, 118); $SPACE_IN = @(140, 100, 250); $GLOW = @(230, 225, 255); $WHITE = @(255, 255, 255)
$SHELL = @(150, 100, 225); $SHELL_HI = @(232, 205, 255)

$bmp = New-Object Drawing.Bitmap $N, $N, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$rnd = New-Object Random 7
for ($py = 0; $py -lt $N; $py++) {
    for ($px = 0; $px -lt $N; $px++) {
        $dx = $px - $Cx; $dy = $py - $Cy
        $col = $null; $alpha = 255

        # which frame are we inside? walk in from the outermost
        $level = -1; $dl = 0; $sc = 0
        for ($i = 0; $i -lt $Levels; $i++) {
            $s = $TunnelScale * [Math]::Pow($Shrink, $i)
            $ox = $Drift[0] * $i; $oy = $Drift[1] * $i
            $d = Get-Hex (($dx - $ox) / ($HexR * $s)) (($dy - $oy) / ($HexR * $s)) ($Twist * $i)
            if ($d -le 1.0) { $level = $i; $dl = $d; $sc = $s } else { break }
        }

        if ($level -lt 0) {
            # the crystal shell: two hexagons, one turned, overlapping into a faceted gem
            $d1 = Get-Hex ($dx / $HexR) ($dy / $HexR) 0
            $d2 = Get-Hex (($dx - 0.5) / ($HexR * 0.97)) (($dy + 0.5) / ($HexR * 0.97)) 22
            $dm = [Math]::Min($d1, $d2)
            if ($dm -gt 1.0) { $bmp.SetPixel($px, $py, [Drawing.Color]::FromArgb(0, 0, 0, 0)); continue }
            $col = Mix $SHELL $SHELL_HI ((1 - $dm) * 3.5 - 0.15)
            $alpha = 185
            # facet lines: both outlines, and where the two hexagons cross
            $in1 = (1 - $d1) * $HexR; $in2 = (1 - $d2) * $HexR * 0.97
            if (($d1 -le 1 -and $in1 -lt 1.0) -or ($d2 -le 1 -and $in2 -lt 1.0) -or ([Math]::Abs($d1 - $d2) -lt 0.015 -and $dm -gt 0.9)) { $col = $SHELL_HI; $alpha = 245 }
        } else {
            $edgePx = (1 - $dl) * $HexR * $sc          # px in from this frame's outline
            $thick = [Math]::Max(1.6, 4.6 * [Math]::Pow($sc / $TunnelScale, 0.9))
            if ($edgePx -lt 0.7) {
                $col = $EDGE
            } elseif ($edgePx -lt $thick) {
                # the frame: dark outside, bright inner bevel facing down the tunnel
                $k = ($edgePx - 0.7) / ($thick - 0.7)
                if ($k -lt 0.35) { $col = Mix $FRAME_OUT $FRAME_MID ($k / 0.35) }
                elseif ($k -lt 0.75) { $col = Mix $FRAME_MID $FRAME_IN (($k - 0.35) / 0.4) }
                else { $col = $FRAME_HI }
                $col = Mix $col $FRAME_HI (0.12 * $level)  # deeper frames glow more
            } elseif ($edgePx -lt $thick + 0.8) {
                $col = $EDGE
            } else {
                # the tunnel's space: deep purple out here, blue-violet and brighter further in
                $depth = ($level + (1 - $dl)) / $Levels
                $col = Mix $SPACE_OUT $SPACE_IN ($depth * 1.3)
                if ($rnd.NextDouble() -lt 0.04) { $col = Mix $col $WHITE 0.8 }             # stars
                elseif ($rnd.NextDouble() -lt 0.05) { $col = Mix $col @(255, 60, 170) 0.4 } # magenta specks
            }
        }

        # the glow at the end of the tunnel
        $ex = $Cx + $Drift[0] * ($Levels - 0.3); $ey = $Cy + $Drift[1] * ($Levels - 0.3)
        $gd = [Math]::Sqrt(($px - $ex) * ($px - $ex) + ($py - $ey) * ($py - $ey))
        if ($level -ge 2) { $col = Mix $col $GLOW ([Math]::Pow([Math]::Max(0, 1 - $gd / 6.5), 1.5)) }
        if ($gd -lt 1.8) { $col = $WHITE }

        # scanlines over the portal (not the shell)
        if ($level -ge 0 -and $py % 2 -eq 1) { $col = Mix $col @(0, 0, 0) 0.10 }

        $bmp.SetPixel($px, $py, [Drawing.Color]::FromArgb([int]$alpha, [int]$col[0], [int]$col[1], [int]$col[2]))
    }
}
$bmp.Save($Out, [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose()
"wrote $Out"
