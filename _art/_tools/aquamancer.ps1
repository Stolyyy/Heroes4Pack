param([string]$Pack, [string]$Majestica)
# Aquamancer (Cryomancer skin): his masterskin hood + mask recoloured onto the Aquantic Sacred Blade's palette (Blades of
# Majestica), fish fins on both sides of the hood, and the blade itself as his weapon.
#   textures/item/cryomancer/aquamancer/{hood,mask,fin,aquantic_blade}.png
#   models/cryomancer/skins/aquamancer_head.json, aquamancer_item.json
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$enc = New-Object Text.UTF8Encoding $false
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
$A = "$Pack\assets\minecraft"
$T = "$A\textures\item\cryomancer\aquamancer"
New-Item -ItemType Directory -Force $T, "$A\models\cryomancer\skins" | Out-Null

# the blade's own ramp, dark -> light
$RAMP = @('163755', '0B5F6B', '008782', '00AAA5', '27D3CB', '78FAE6', 'B4FFF3', 'E0FFFA')

# ---- hood: his MASTERSKIN hood (cryomancer.png), exact map - its blues onto the blade's teal ramp, its orange/gold
# trim onto the blade's blue accents (so the trim still stands out, in the sword's own colours)
$HOOD = @{ '0E323E' = '163755'; '0F4E6E' = '0B5F6B'; '334550' = '0B5F6B'; '457894' = '008782'; '2292D4' = '00AAA5'
           '5DB7E4' = '27D3CB'; '79BEFF' = '78FAE6'; 'AFE8FF' = 'B4FFF3'
           'D55634' = '3E83D1'; 'FF6934' = '50B9EB'; 'F4B147' = '8CDAFF'; 'F0EC9E' = 'E0FFFA' }
# The masterskin hood uses TWO textures: cryomancer.png (#texture) and cryomancer2.png (#particle - 111 of its faces
# sample it, the face/trim pieces), so both get the same map.
foreach ($pair in @(@('cryomancer.png', 'hood.png'), @('cryomancer2.png', 'hood2.png'))) {
    $src = [Drawing.Bitmap]::FromFile("$A\textures\item\cryomancer\$($pair[0])")
    $out = New-Object Drawing.Bitmap $src.Width, $src.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    for ($y = 0; $y -lt $src.Height; $y++) { for ($x = 0; $x -lt $src.Width; $x++) {
        $p = $src.GetPixel($x, $y); if ($p.A -eq 0) { continue }
        $k = '{0:X2}{1:X2}{2:X2}' -f $p.R, $p.G, $p.B
        $c = if ($HOOD.ContainsKey($k)) { Hex $HOOD[$k] } else { $p }
        $out.SetPixel($x, $y, [Drawing.Color]::FromArgb($p.A, $c.R, $c.G, $c.B))
    } }
    $src.Dispose(); $out.Save("$T\$($pair[1])"); $out.Dispose()
}

# ---- mask: many dark blues -> brightness rank onto the dark half of the ramp
$src = [Drawing.Bitmap]::FromFile("$A\textures\item\cryomancer\mage_mask.png")
$ls = New-Object System.Collections.Generic.List[double]
for ($y = 0; $y -lt $src.Height; $y++) { for ($x = 0; $x -lt $src.Width; $x++) { $p = $src.GetPixel($x, $y); if ($p.A -gt 0) { $ls.Add([double]$p.GetBrightness()) } } }
$arr = $ls.ToArray(); [Array]::Sort($arr)
$MR = @('0A1E2E', '163755', '0B5F6B', '006C68', '008782', '13ADA7')
$out = New-Object Drawing.Bitmap $src.Width, $src.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($y = 0; $y -lt $src.Height; $y++) { for ($x = 0; $x -lt $src.Width; $x++) {
    $p = $src.GetPixel($x, $y); if ($p.A -eq 0) { continue }
    $l = [double]$p.GetBrightness(); $i = [Array]::BinarySearch($arr, $l); if ($i -lt 0) { $i = -$i - 1 }; while ($i -gt 0 -and $arr[$i - 1] -eq $l) { $i-- }
    $c = Hex $MR[[Math]::Min($MR.Count - 1, [int][Math]::Floor($i / $arr.Length * $MR.Count))]
    $out.SetPixel($x, $y, [Drawing.Color]::FromArgb($p.A, $c.R, $c.G, $c.B))
} }
$src.Dispose(); $out.Save("$T\mask.png"); $out.Dispose()

# ---- fin: 16x16, root at the front-bottom (u=0 = front), four spines fanning back and up, webbing scalloped between
# (front = left; the fin sweeps back and up into four points)
$fin = New-Object Drawing.Bitmap 16, 16, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$g = [Drawing.Graphics]::FromImage($fin); $g.SmoothingMode = 'None'; $g.PixelOffsetMode = 'Half'
$root = [Drawing.PointF]::new(1.5, 13.5)
$tips = @([Drawing.PointF]::new(5, 2), [Drawing.PointF]::new(9.5, 1), [Drawing.PointF]::new(13.5, 3), [Drawing.PointF]::new(15, 8.5))
$notch = @([Drawing.PointF]::new(7, 6.5), [Drawing.PointF]::new(11, 6), [Drawing.PointF]::new(12.5, 8.5))
$poly = @([Drawing.PointF]::new(0.5, 14.5), $tips[0], $notch[0], $tips[1], $notch[1], $tips[2], $notch[2], $tips[3], [Drawing.PointF]::new(11, 13), [Drawing.PointF]::new(4, 14.5))
$g.FillPolygon((New-Object Drawing.SolidBrush (Hex '00AAA5')), [Drawing.PointF[]]$poly)
# lighter webbing toward the outer edge
$inner = @($root, [Drawing.PointF]::new(4.5, 5), [Drawing.PointF]::new(9, 4), [Drawing.PointF]::new(12.5, 5.5), [Drawing.PointF]::new(13.5, 9), [Drawing.PointF]::new(10, 12))
$g.FillPolygon((New-Object Drawing.SolidBrush (Hex '27D3CB')), [Drawing.PointF[]]$inner)
$g.FillPolygon((New-Object Drawing.SolidBrush (Hex '00AAA5')), [Drawing.PointF[]]@($root, [Drawing.PointF]::new(4, 9), [Drawing.PointF]::new(9, 10.5), [Drawing.PointF]::new(5, 13.5)))
$g.DrawPolygon((New-Object Drawing.Pen (Hex '0B5F6B'), 1), [Drawing.PointF[]]$poly)
foreach ($tip in $tips) { $g.DrawLine((New-Object Drawing.Pen (Hex '78FAE6'), 1), $root, $tip) }
$g.Dispose()
foreach ($tip in $tips) { $fin.SetPixel([int][Math]::Floor($tip.X - 0.01), [int][Math]::Floor($tip.Y), (Hex 'E0FFFA')) }
$copy = $fin.Clone([Drawing.Rectangle]::new(0, 0, 16, 16), [Drawing.Imaging.PixelFormat]::Format32bppArgb)   # a clean copy: the one GDI drew on won't save
$ms = New-Object IO.MemoryStream; $copy.Save($ms, [Drawing.Imaging.ImageFormat]::Png); [IO.File]::WriteAllBytes("$T\fin.png", $ms.ToArray())
$copy.Dispose(); $fin.Dispose()

# ---- head model: the masterskin hood, retextured, plus a fin on each side (flared out toward the back)
$m = Get-Content "$A\models\cryomancer\cryomancermshead.json" -Raw | ConvertFrom-Json
$m.textures.texture = 'item/cryomancer/aquamancer/hood'
$m.textures.magemask = 'item/cryomancer/aquamancer/mask'
$m.textures | Add-Member -NotePropertyName fin -NotePropertyValue 'item/cryomancer/aquamancer/fin' -Force
$m.textures.particle = 'item/cryomancer/aquamancer/hood2'   # NOT just the break particle: many faces use #particle
# 3D fins, extruded like a vanilla item: each row's run of opaque fin pixels is one slab, THICK thick. The fin's
# plane is z 12 (front, u = 0) back to z -4, y 20 (top, v = 0) down to y 8: 1 unit per pixel across, 0.75 up.
$THICK = 0.75; $PU = 1.0; $PV = 0.75; $Z0 = 12; $Y0 = 20
$finBmp = [Drawing.Bitmap]::FromFile("$T\fin.png")
$runs = @()   # (row v, first u, last u)
for ($v = 0; $v -lt 16; $v++) {
    $u = 0
    while ($u -lt 16) {
        if ($finBmp.GetPixel($u, $v).A -eq 0) { $u++; continue }
        $s = $u; while ($u + 1 -lt 16 -and $finBmp.GetPixel($u + 1, $v).A -gt 0) { $u++ }
        $runs += , @($v, $s, $u); $u++
    }
}
$finBmp.Dispose()
function New-Fin([double]$X, [double]$Angle) {
    foreach ($r in $runs) {
        $v = $r[0]; $u0 = $r[1]; $u1 = $r[2]
        [ordered]@{
            from = @(($X - $THICK / 2), ($Y0 - $PV * ($v + 1)), ($Z0 - $PU * ($u1 + 1)))
            to = @(($X + $THICK / 2), ($Y0 - $PV * $v), ($Z0 - $PU * $u0))
            rotation = [ordered]@{ angle = $Angle; axis = 'y'; origin = @($X, 14, 12) }
            faces = [ordered]@{
                east = [ordered]@{ uv = @($u0, $v, ($u1 + 1), ($v + 1)); texture = '#fin' }   # seen from +x: front on the left
                west = [ordered]@{ uv = @(($u1 + 1), $v, $u0, ($v + 1)); texture = '#fin' }   # seen from -x: mirrored
                up = [ordered]@{ uv = @($u0, $v, ($u1 + 1), ($v + 1)); rotation = 90; texture = '#fin' }
                down = [ordered]@{ uv = @($u0, $v, ($u1 + 1), ($v + 1)); rotation = 90; texture = '#fin' }
                south = [ordered]@{ uv = @($u0, $v, ($u0 + 1), ($v + 1)); texture = '#fin' }       # front end
                north = [ordered]@{ uv = @($u1, $v, ($u1 + 1), ($v + 1)); texture = '#fin' }       # back end
            }
        }
    }
}
$els = [System.Collections.ArrayList]@($m.elements)
foreach ($e in (New-Fin 17.4 -22.5)) { [void]$els.Add($e) }   # right side: back edge flares out (+x)
foreach ($e in (New-Fin -1.4 22.5)) { [void]$els.Add($e) }    # left side: back edge flares out (-x)
$m.elements = $els.ToArray()
[IO.File]::WriteAllText("$A\models\cryomancer\skins\aquamancer_head.json", ($m | ConvertTo-Json -Depth 30 -Compress), $enc)

# ---- weapon: the Aquantic Sacred Blade as it ships (its own hand/gui transforms), texture copied in
Copy-Item "$Majestica\assets\minecraft\textures\item\aquantic_sacret_blade.png" "$T\aquantic_blade.png" -Force
$b = Get-Content "$Majestica\assets\minecraft\models\item\aquantic_sacred_blade.json" -Raw | ConvertFrom-Json
$b.textures.'0' = 'item/cryomancer/aquamancer/aquantic_blade'
$b.textures.particle = 'item/cryomancer/aquamancer/aquantic_blade'
[IO.File]::WriteAllText("$A\models\cryomancer\skins\aquamancer_item.json", ($b | ConvertTo-Json -Depth 30 -Compress), $enc)
"done"
