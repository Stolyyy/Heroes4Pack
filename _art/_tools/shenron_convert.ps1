param([string]$Geo, [string]$Png, [string]$Pack, [string]$RigOut)
# Converts the Bedrock Shenron model (shenron.geo.json + shenron.png, 1024x1024 box-UV) into Java item models, one per
# moving piece, plus a rig file the plugin animates (ShenronKillEffect).
#  * Bedrock -> Blockbench space the way Blockbench imports it: x flipped (from.x = -(origin.x + size.x), pivots -x),
#    rotations [-x, -y, z]; rotation matrices R = Rz * Ry * Rx (as BbAnimation uses).
#  * Java model elements can't take arbitrary/compound rotations, so a bone's cubes are grouped by their rotation: each
#    group is one piece. Its geometry is stored un-rotated in its own frame (q = (x - pivot_c) + R^-1 (pivot_c - anchor)),
#    and the rig gives the plugin that rotation to apply on the display (anchor = the bone's pivot).
#  * Each piece is shrunk by its own k so it fits the -16..32 model box: model px = q * k + 8.
# Outputs: textures/item/killeffect/shenron.png, models/killeffect/shenron/b<n>.json, items/killeffect_shenron_<n>.json,
#          the rig JSON ($RigOut): bones (name, parent, pivot, rotation), pieces (bone, model, k, rot), locators.
$ErrorActionPreference = 'Stop'
$enc = New-Object Text.UTF8Encoding $false
$g = (Get-Content -LiteralPath $Geo -Raw | ConvertFrom-Json).'minecraft:geometry'[0]
$TW = [double]$g.description.texture_width; $TH = [double]$g.description.texture_height
$A = "$Pack\assets\minecraft"
New-Item -ItemType Directory -Force "$A\textures\item\killeffect", "$A\models\killeffect\shenron" | Out-Null
Copy-Item -LiteralPath $Png "$A\textures\item\killeffect\shenron.png" -Force
Get-ChildItem "$A\models\killeffect\shenron" -Filter 'b*.json' -ErrorAction SilentlyContinue | Remove-Item
Get-ChildItem "$A\items" -Filter 'killeffect_shenron_*.json' -ErrorAction SilentlyContinue | Remove-Item

function Get-Rot([double[]]$r) {   # degrees, Blockbench space -> 3x3 (row-major), R = Rz Ry Rx
    $x = $r[0] * [Math]::PI / 180; $y = $r[1] * [Math]::PI / 180; $z = $r[2] * [Math]::PI / 180
    $cx = [Math]::Cos($x); $sx = [Math]::Sin($x); $cy = [Math]::Cos($y); $sy = [Math]::Sin($y); $cz = [Math]::Cos($z); $sz = [Math]::Sin($z)
    $Rx = @(@(1, 0, 0), @(0, $cx, - $sx), @(0, $sx, $cx)); $Ry = @(@($cy, 0, $sy), @(0, 1, 0), @(- $sy, 0, $cy)); $Rz = @(@($cz, - $sz, 0), @($sz, $cz, 0), @(0, 0, 1))
    Mul (Mul $Rz $Ry) $Rx
}
function Mul($a, $b) { $m = @(@(0, 0, 0), @(0, 0, 0), @(0, 0, 0)); for ($i = 0; $i -lt 3; $i++) { for ($j = 0; $j -lt 3; $j++) { $m[$i][$j] = $a[$i][0] * $b[0][$j] + $a[$i][1] * $b[1][$j] + $a[$i][2] * $b[2][$j] } }; , $m }
function MulTv($m, $v) { @(($m[0][0] * $v[0] + $m[1][0] * $v[1] + $m[2][0] * $v[2]), ($m[0][1] * $v[0] + $m[1][1] * $v[1] + $m[2][1] * $v[2]), ($m[0][2] * $v[0] + $m[1][2] * $v[1] + $m[2][2] * $v[2])) }   # R^T v
function R4([double]$v) { [Math]::Round($v, 4) }

# Blockbench box UV (sizes floored), optional mirror -> {face: [u1,v1,u2,v2]} in texture px
function Get-BoxUv([double[]]$uv, [double[]]$size, [bool]$mirror) {
    $w = [Math]::Floor($size[0]); $h = [Math]::Floor($size[1]); $d = [Math]::Floor($size[2])
    $f = [ordered]@{
        east = @(0, $d, $d, $h); west = @(($d + $w), $d, $d, $h); up = @(($d + $w), $d, (- $w), (- $d))
        down = @(($d + 2 * $w), 0, (- $w), $d); south = @((2 * $d + $w), $d, $w, $h); north = @($d, $d, $w, $h)
    }
    if ($mirror) {
        foreach ($k in @($f.Keys)) { $e = $f[$k]; $f[$k] = @(($e[0] + $e[2]), $e[1], (- $e[2]), $e[3]) }
        $t = $f['east']; $f['east'] = $f['west']; $f['west'] = $t
    }
    $out = [ordered]@{}; foreach ($k in $f.Keys) { $e = $f[$k]; $out[$k] = @(($uv[0] + $e[0]), ($uv[1] + $e[1]), ($uv[0] + $e[0] + $e[2]), ($uv[1] + $e[1] + $e[3])) }
    $out
}

$bones = @(); $index = @{}
foreach ($b in $g.bones) { $index[$b.name] = $bones.Count; $bones += $b }
$rigBones = @(); $pieces = @(); $locators = @(); $n = 0
foreach ($b in $bones) {
    $piv = if ($b.pivot) { @((- [double]$b.pivot[0]), [double]$b.pivot[1], [double]$b.pivot[2]) } else { @(0, 0, 0) }
    $rot = if ($b.rotation) { @((- [double]$b.rotation[0]), (- [double]$b.rotation[1]), [double]$b.rotation[2]) } else { @(0, 0, 0) }
    $parent = if ($b.parent) { $index[$b.parent] } else { -1 }
    $rigBones += [ordered]@{ name = $b.name; parent = $parent; pivot = @($piv | % { R4 $_ }); rotation = @($rot | % { R4 $_ }) }
    if ($b.locators) { foreach ($l in $b.locators.PSObject.Properties) { $o = $l.Value.offset; $locators += [ordered]@{ name = $l.Name; bone = $index[$b.name]; pos = @((R4 (- [double]$o[0])), (R4 $o[1]), (R4 $o[2])) } } }
    if (-not $b.cubes) { continue }
    # group this bone's cubes by rotation
    $groups = [ordered]@{}
    foreach ($c in $b.cubes) {
        $cr = if ($c.rotation) { @((- [double]$c.rotation[0]), (- [double]$c.rotation[1]), [double]$c.rotation[2]) } else { @(0, 0, 0) }
        $key = ($cr | % { R4 $_ }) -join ','
        if (-not $groups.Contains($key)) { $groups[$key] = New-Object System.Collections.ArrayList }
        [void]$groups[$key].Add(@{ c = $c; r = $cr })
    }
    foreach ($key in $groups.Keys) {
        $cubes = $groups[$key]; $r = $cubes[0].r; $Rm = Get-Rot $r
        $boxes = @()
        foreach ($e in $cubes) {
            $c = $e.c; $s = @([double]$c.size[0], [double]$c.size[1], [double]$c.size[2])
            $from = @((- ([double]$c.origin[0] + $s[0])), [double]$c.origin[1], [double]$c.origin[2])
            $pc = if ($c.pivot) { @((- [double]$c.pivot[0]), [double]$c.pivot[1], [double]$c.pivot[2]) } else { $piv }
            $off = MulTv $Rm @(($pc[0] - $piv[0]), ($pc[1] - $piv[1]), ($pc[2] - $piv[2]))     # R^-1 (pc - anchor)
            $q0 = @(($from[0] - $pc[0] + $off[0]), ($from[1] - $pc[1] + $off[1]), ($from[2] - $pc[2] + $off[2]))
            $q1 = @(($q0[0] + $s[0]), ($q0[1] + $s[1]), ($q0[2] + $s[2]))
            $boxes += @{ q0 = $q0; q1 = $q1; s = $s; uv = (Get-BoxUv @([double]$c.uv[0], [double]$c.uv[1]) $s ([bool]$c.mirror)) }
        }
        $max = 1; foreach ($x in $boxes) { foreach ($v in $x.q0 + $x.q1) { $max = [Math]::Max($max, [Math]::Abs($v)) } }
        $k = [Math]::Min(1.0, 23.5 / $max)
        $elements = @()
        foreach ($x in $boxes) {
            $faces = [ordered]@{}
            foreach ($fn in $x.uv.Keys) {
                $zero = switch ($fn) { { $_ -in 'north', 'south' } { $x.s[0] -eq 0 -or $x.s[1] -eq 0 } { $_ -in 'east', 'west' } { $x.s[2] -eq 0 -or $x.s[1] -eq 0 } default { $x.s[0] -eq 0 -or $x.s[2] -eq 0 } }
                if ($zero) { continue }
                $u = $x.uv[$fn]; $faces[$fn] = [ordered]@{ uv = @((R4 ($u[0] / $TW * 16)), (R4 ($u[1] / $TH * 16)), (R4 ($u[2] / $TW * 16)), (R4 ($u[3] / $TH * 16))); texture = '#0' }
            }
            if ($faces.Count -eq 0) { continue }
            $elements += [ordered]@{ from = @(0..2 | % { R4 ($x.q0[$_] * $k + 8) }); to = @(0..2 | % { R4 ($x.q1[$_] * $k + 8) }); faces = $faces }
        }
        $model = [ordered]@{ textures = [ordered]@{ '0' = 'item/killeffect/shenron'; particle = 'item/killeffect/shenron' }; elements = $elements }
        [IO.File]::WriteAllText("$A\models\killeffect\shenron\b$n.json", ($model | ConvertTo-Json -Depth 20 -Compress), $enc)
        [IO.File]::WriteAllText("$A\items\killeffect_shenron_$n.json", "{`"model`":{`"type`":`"minecraft:model`",`"model`":`"minecraft:killeffect/shenron/b$n`"}}", $enc)
        $pieces += [ordered]@{ bone = $index[$b.name]; model = $n; k = (R4 $k); rot = @($r | % { R4 $_ }) }
        $n++
    }
}
$rig = [ordered]@{ texture = 'shenron'; bones = $rigBones; pieces = $pieces; locators = $locators }
[IO.File]::WriteAllText($RigOut, ($rig | ConvertTo-Json -Depth 10 -Compress), $enc)
"bones=$($rigBones.Count) pieces=$n locators=$($locators.Count)"
