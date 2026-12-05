# Bubu (karakot skin id boo): bright pink Ki Blasts and a chocolate Kame Do (user, 2026-12-04). Each default effect
# texture is put on a new ramp by (absolute) lightness (alpha and any animation strip kept), into item/kakarot/skins/boo/, with
# models karakot/skins/boo_<ki|kame|kametrail> (the default models re-pointed at them) and the boo cases in
# items/stone.json switched over. Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $SRC = "$A\textures\item\kakarot"; $OUT = "$SRC\skins\boo"
New-Item -ItemType Directory -Force $OUT | Out-Null
function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
$PINK  = @('E8409A', 'F55AA8', 'FF74B8', 'FF8EC6', 'FFA8D4', 'FFC2E2', 'FFDCEF', 'FFF4FA')   # bright bubblegum pink, white-hot core
$CHOCO = @('2E170C', '452312', '5E321B', '784326', '925733', 'AC6E44', 'C68C60', 'DDAE84')   # dark to milk chocolate
function Recolour([string]$name, $ramp) {
    $src = [Drawing.Bitmap]::FromFile("$SRC\$name.png")
    $b = New-Object Drawing.Bitmap $src.Width, $src.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $min = 1.0; $max = 0.0
    for ($x = 0; $x -lt $src.Width; $x++) { for ($y = 0; $y -lt $src.Height; $y++) { $c = $src.GetPixel($x, $y); if ($c.A -gt 0) { $l = $c.GetBrightness(); if ($l -lt $min) { $min = $l }; if ($l -gt $max) { $max = $l } } } }
    $span = [Math]::Max(0.001, $max - $min)
    for ($x = 0; $x -lt $src.Width; $x++) { for ($y = 0; $y -lt $src.Height; $y++) {
        $c = $src.GetPixel($x, $y); if ($c.A -eq 0) { continue }
        $k = [Math]::Min($ramp.Count - 1, [int][Math]::Floor($c.GetBrightness() * $ramp.Count))   # absolute lightness: a flat core stays flat
        $r = Hex $ramp[$k]; $b.SetPixel($x, $y, [Drawing.Color]::FromArgb($c.A, $r.R, $r.G, $r.B))
    } }
    $src.Dispose(); $ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose()
    [IO.File]::WriteAllBytes("$OUT\$name.png", $ms.ToArray())
    if (Test-Path "$SRC\$name.png.mcmeta") { Copy-Item "$SRC\$name.png.mcmeta" "$OUT\$name.png.mcmeta" -Force }
}
Recolour 'ki_blast' $PINK; Recolour 'ki_blast_trail' $PINK
Recolour 'kame_do_sphere' $CHOCO; Recolour 'kame_do_anim' $CHOCO; Recolour 'kame_do_trail' $CHOCO

$md = "$A\models\karakot\skins"; New-Item -ItemType Directory -Force $md | Out-Null
[IO.File]::WriteAllText("$md\boo_ki.json", '{"parent":"minecraft:karakot/ki","textures":{"texture":"item/kakarot/skins/boo/ki_blast","glass_blue":"item/kakarot/skins/boo/ki_blast_trail"}}', $enc)
[IO.File]::WriteAllText("$md\boo_kame.json", '{"parent":"minecraft:karakot/kame","textures":{"texture":"item/kakarot/skins/boo/kame_do_sphere","fx":"item/kakarot/skins/boo/kame_do_anim"}}', $enc)
[IO.File]::WriteAllText("$md\boo_kametrail.json", '{"parent":"minecraft:karakot/kametrail","textures":{"texture":"item/kakarot/skins/boo/kame_do_trail"}}', $enc)

# point the boo cases at them (stone.json: "when": "karakot_<x>_boo" -> "model": "karakot/<x>")
$f = "$A\items\stone.json"; $t = [IO.File]::ReadAllText($f)
foreach ($x in 'ki', 'kame', 'kametrail') {
    $t = [regex]::Replace($t, "(`"karakot_${x}_boo`"[\s\S]{0,200}?`"model`":\s*`")[^`"]+(`")", "`${1}karakot/skins/boo_$x`${2}")
}
[IO.File]::WriteAllText($f, $t, $enc)
'done'
