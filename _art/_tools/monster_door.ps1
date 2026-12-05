param([string]$Dir)
# Paints Monster Door's pixel art (Mr Monster): a kid's closet door in four designs, its painted wooden frame, the red
# "door's live" lamp, the dark behind it and the eyes in that dark.
Add-Type -AssemblyName System.Drawing

function New-Canvas([int]$w, [int]$h) { New-Object Drawing.Bitmap $w, $h, ([Drawing.Imaging.PixelFormat]::Format32bppArgb) }
function Set-Px($bmp, [int]$x, [int]$y, $c) { if ($x -ge 0 -and $y -ge 0 -and $x -lt $bmp.Width -and $y -lt $bmp.Height) { $bmp.SetPixel($x, $y, [Drawing.Color]::FromArgb(255, [int]$c[0], [int]$c[1], [int]$c[2])) } }
function Save-Png($bmp, [string]$name) { $bmp.Save("$Dir\$name.png", [Drawing.Imaging.ImageFormat]::Png); $bmp.Dispose(); "wrote $name.png" }
function Clear-Canvas($bmp) { for ($y = 0; $y -lt $bmp.Height; $y++) { for ($x = 0; $x -lt $bmp.Width; $x++) { $bmp.SetPixel($x, $y, [Drawing.Color]::Transparent) } } }

# ---------------- the doors (16x32): panelled, painted, a pattern on the panels, a keyhole under the knob
$DESIGNS = @(
    @{ name = 'daisy'; base = @(242, 150, 186); hi = @(255, 196, 218); lo = @(198, 98, 140); pat = 'daisy' }
    @{ name = 'stars'; base = @(110, 172, 236); hi = @(168, 212, 255); lo = @(64, 116, 186); pat = 'stars' }
    @{ name = 'dots'; base = @(132, 206, 96); hi = @(184, 236, 150); lo = @(84, 150, 58); pat = 'dots' }
    @{ name = 'moon'; base = @(150, 104, 206); hi = @(196, 156, 240); lo = @(100, 62, 154); pat = 'moon' }
)
$WHITE = @(250, 248, 240); $YEL = @(255, 214, 64); $YEL_HI = @(255, 244, 168); $KEY = @(40, 30, 36)
$PANELS = @(@(3, 3, 12, 13), @(3, 17, 12, 28))   # x1, y1, x2, y2

function Add-Daisy($bmp, $x, $y) { Set-Px $bmp $x $y $YEL; foreach ($o in @(-1, 0), @(1, 0), @(0, -1), @(0, 1)) { Set-Px $bmp ($x + $o[0]) ($y + $o[1]) $WHITE } }
function Add-Star($bmp, $x, $y) { Set-Px $bmp $x $y $YEL_HI; foreach ($o in @(-1, 0), @(1, 0), @(0, -1), @(0, 1)) { Set-Px $bmp ($x + $o[0]) ($y + $o[1]) $YEL } }
function Add-Dot($bmp, $x, $y) { foreach ($o in @(0, 0), @(1, 0), @(0, 1), @(1, 1)) { Set-Px $bmp ($x + $o[0]) ($y + $o[1]) $WHITE } }

foreach ($d in $DESIGNS) {
    $bmp = New-Canvas 16 32
    for ($y = 0; $y -lt 32; $y++) { for ($x = 0; $x -lt 16; $x++) {
        $c = $d.base
        if ($x -eq 0 -or $x -eq 15 -or $y -eq 0 -or $y -eq 31) { $c = $d.lo }
        elseif ($x -eq 1 -or $y -eq 1) { $c = $d.hi }   # the door's own lit edge
        Set-Px $bmp $x $y $c
    } }
    # inset panels: shadow along their top and left, light along their bottom and right
    foreach ($p in $PANELS) {
        for ($x = $p[0]; $x -le $p[2]; $x++) { Set-Px $bmp $x $p[1] $d.lo; Set-Px $bmp $x $p[3] $d.hi }
        for ($y = $p[1]; $y -le $p[3]; $y++) { Set-Px $bmp $p[0] $y $d.lo; Set-Px $bmp $p[2] $y $d.hi }
    }
    switch ($d.pat) {
        'daisy' { foreach ($s in @(6, 7), @(10, 10), @(6, 21), @(9, 25), @(10, 19)) { Add-Daisy $bmp $s[0] $s[1] } }
        'stars' { foreach ($s in @(6, 6), @(9, 10), @(10, 5), @(6, 21), @(9, 25), @(10, 19)) { Add-Star $bmp $s[0] $s[1] } }
        'dots' { foreach ($y in 5, 9, 19, 23, 26) { foreach ($x in 5, 9) { $sx = $x + (($y / 4) % 2); Add-Dot $bmp $sx $y } } }
        'moon' {
            # a crescent moon up top, little stars below
            foreach ($px in @(6, 5), @(7, 5), @(5, 6), @(5, 7), @(5, 8), @(5, 9), @(6, 10), @(7, 10), @(6, 6), @(6, 9)) { Set-Px $bmp $px[0] $px[1] $YEL_HI }
            foreach ($s in @(10, 7), @(6, 21), @(9, 25), @(10, 19)) { Add-Star $bmp $s[0] $s[1] }
        }
    }
    # keyhole under the knob
    Set-Px $bmp 13 18 $KEY; Set-Px $bmp 13 19 $KEY
    Save-Png $bmp "monsterdoor_door_$($d.name)"
}

# ---------------- the frame (16x16): white painted wood, a little grain, worn edges
$bmp = New-Canvas 16 16
for ($y = 0; $y -lt 16; $y++) { for ($x = 0; $x -lt 16; $x++) {
    $c = @(238, 235, 226)
    if ($x -eq 4 -or $x -eq 11) { $c = @(226, 222, 212) }
    if (($x + $y * 3) % 13 -eq 0) { $c = @(230, 226, 216) }
    if ($x -eq 0 -or $y -eq 0) { $c = @(250, 249, 244) }
    if ($x -eq 15 -or $y -eq 15) { $c = @(204, 198, 186) }
    Set-Px $bmp $x $y $c
} }
Save-Png $bmp 'monsterdoor_frame'

# ---------------- the dark behind the door (16x32): black, a touch less black at the edges
$bmp = New-Canvas 16 32
for ($y = 0; $y -lt 32; $y++) { for ($x = 0; $x -lt 16; $x++) {
    $e = [Math]::Min([Math]::Min($x, 15 - $x), [Math]::Min($y, 31 - $y))
    $v = [Math]::Max(0, 3 - $e) * 5
    Set-Px $bmp $x $y @((6 + $v), (4 + $v), (10 + $v))
} }
Save-Png $bmp 'monsterdoor_dark'

# ---------------- the eyes in the dark (16x8): open, and blinking shut
$GLOW = @(226, 246, 96); $GLOW_LO = @(150, 186, 40); $PUPIL = @(16, 10, 10)
$bmp = New-Canvas 16 8; Clear-Canvas $bmp
foreach ($ex in 2, 10) {
    for ($y = 2; $y -le 5; $y++) { for ($x = $ex; $x -le $ex + 3; $x++) {
        $corner = ($x -eq $ex -or $x -eq $ex + 3) -and ($y -eq 2 -or $y -eq 5)
        if ($corner) { continue }
        $c = if ($y -eq 5 -or $x -eq $ex -or $x -eq $ex + 3) { $GLOW_LO } else { $GLOW }
        Set-Px $bmp $x $y $c
    } }
    Set-Px $bmp ($ex + 2) 3 $PUPIL; Set-Px $bmp ($ex + 2) 4 $PUPIL   # slit pupils
}
Save-Png $bmp 'monsterdoor_eyes_open'
$bmp = New-Canvas 16 8; Clear-Canvas $bmp
foreach ($ex in 2, 10) { for ($x = $ex; $x -le $ex + 3; $x++) { Set-Px $bmp $x 4 $GLOW_LO } }
Save-Png $bmp 'monsterdoor_eyes_shut'

# ---------------- the lamp (8x8), on and off; the brass knob; the hinges
function Save-Lamp([string]$name, $core, $hi, $rim) {
    $bmp = New-Canvas 8 8
    for ($y = 0; $y -lt 8; $y++) { for ($x = 0; $x -lt 8; $x++) {
        $c = $core
        if ($x -eq 0 -or $y -eq 0 -or $x -eq 7 -or $y -eq 7) { $c = $rim }
        elseif ($x -le 2 -and $y -le 2) { $c = $hi }
        Set-Px $bmp $x $y $c
    } }
    Save-Png $bmp $name
}
Save-Lamp 'monsterdoor_lamp_on' @(236, 34, 30) @(255, 176, 160) @(130, 12, 12)
Save-Lamp 'monsterdoor_lamp_off' @(104, 22, 24) @(140, 50, 50) @(56, 10, 12)
Save-Lamp 'monsterdoor_knob' @(214, 170, 64) @(255, 234, 150) @(146, 104, 36)
Save-Lamp 'monsterdoor_hinge' @(120, 120, 130) @(170, 170, 180) @(70, 70, 80)
