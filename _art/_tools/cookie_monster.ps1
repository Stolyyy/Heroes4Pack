# cakemonster skin id cookie, "Legally Distinct Blue Cookie Eating Monster" (user, 2026-12-04): the cake head's brown
# sponge becomes blue fur (hand-built exact palette map; googly eyes, black mouth and the crumbs in it kept), the
# thrown cake becomes a chocolate chip cookie (a flatter cake shape with drawn cookie textures), blue dyed armour.
# Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $SRC = "$A\textures\item\cake_munster"; $OUT = "$SRC\skins\cookie"
New-Item -ItemType Directory -Force $OUT, "$A\models\cakemonster\skins\cakemonster_cookie" | Out-Null
function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
function Save($b, $f) { $ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); [IO.File]::WriteAllBytes($f, $ms.ToArray()) }

# ---- head: brown sponge -> blue fur, darkest to lightest (top-lit, slightly purple in the shadows)
$map = @{ '712700' = '1B2E8A'; '863800' = '2140A8'; '914700' = '2A52C0'; 'A65609' = '3468D6'; 'D77C30' = '5B92EE' }
$b = [Drawing.Bitmap]::FromFile("$SRC\cake_munster.png"); $o = New-Object Drawing.Bitmap $b.Width, $b.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($x = 0; $x -lt $b.Width; $x++) { for ($y = 0; $y -lt $b.Height; $y++) {
    $c = $b.GetPixel($x, $y); $k = '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B
    if ($c.A -gt 0 -and $map.ContainsKey($k)) { $n = Hex $map[$k]; $c = [Drawing.Color]::FromArgb($c.A, $n.R, $n.G, $n.B) }
    $o.SetPixel($x, $y, $c)
} }
$b.Dispose(); Save $o "$OUT\head.png"

# ---- weapon: a blue fur fist (user, 2026-12-04) - Pug's fur fist model, its fur put on the head's blue by lightness rank
$FUR = @('1B2E8A', '2140A8', '2A52C0', '3468D6', '4A80E6', '5B92EE')
$b = [Drawing.Bitmap]::FromFile("$A\textures\item\pug\pug_hand.png"); $o = New-Object Drawing.Bitmap $b.Width, $b.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
$lv = @(); for ($x = 0; $x -lt $b.Width; $x++) { for ($y = 0; $y -lt $b.Height; $y++) { $c = $b.GetPixel($x, $y); if ($c.A -gt 0) { $lv += $c.GetBrightness() } } }
$lv = @($lv | Sort-Object -Unique)
for ($x = 0; $x -lt $b.Width; $x++) { for ($y = 0; $y -lt $b.Height; $y++) {
    $c = $b.GetPixel($x, $y); if ($c.A -eq 0) { continue }
    $k = [int][Math]::Floor([Array]::IndexOf($lv, $c.GetBrightness()) * $FUR.Count / $lv.Count)
    $n = Hex $FUR[[Math]::Min($FUR.Count - 1, $k)]; $o.SetPixel($x, $y, [Drawing.Color]::FromArgb($c.A, $n.R, $n.G, $n.B))
} }
$b.Dispose(); Save $o "$OUT\fist.png"

# ---- cookie textures (16x16): baked dough with toasted speckle, chocolate chips, a darker baked rim
$DOUGH = @('A8692E', 'BF7F3C', 'D0944D', 'DDA962'); $CHIP = @('3A1E10', '4E2A16', '663A20')
function Rnd([int]$x, [int]$y, [int]$s) { $h = ($x * 73856093) -bxor ($y * 19349663) -bxor ($s * 83492791); $h = $h -band 0x7fffffff; ($h % 1000) / 1000.0 }
$top = New-Object Drawing.Bitmap 16, 16; $bot = New-Object Drawing.Bitmap 16, 16; $side = New-Object Drawing.Bitmap 16, 16
for ($x = 0; $x -lt 16; $x++) { for ($y = 0; $y -lt 16; $y++) {
    $d = [Math]::Sqrt([Math]::Pow($x - 7.5, 2) + [Math]::Pow($y - 7.5, 2))
    $i = if ($d -gt 6.2) { 0 } elseif ($d -gt 5.2) { 1 } else { 2 + [int]((Rnd $x $y 1) -gt 0.55) }   # baked rim, golden middle
    if ($y -lt 6 -and $i -ge 2 -and (Rnd $x $y 2) -gt 0.6) { $i = 3 }                              # top-lit
    $top.SetPixel($x, $y, (Hex $DOUGH[$i])); $bot.SetPixel($x, $y, (Hex $DOUGH[[Math]::Max(0, $i - 1)]))
} }
foreach ($p in @(@(4, 4), @(10, 3), @(7, 7), @(3, 9), @(11, 9), @(6, 12), @(10, 12))) {             # chocolate chips, lit top-left
    $x = $p[0]; $y = $p[1]
    $top.SetPixel($x, $y, (Hex $CHIP[2])); $top.SetPixel($x + 1, $y, (Hex $CHIP[1])); $top.SetPixel($x, $y + 1, (Hex $CHIP[1])); $top.SetPixel($x + 1, $y + 1, (Hex $CHIP[0]))
}
for ($x = 0; $x -lt 16; $x++) { for ($y = 0; $y -lt 16; $y++) {
    $i = if ($y -le 0) { 3 } elseif ($y -ge 3) { 0 } else { 1 + [int]((Rnd $x $y 3) -gt 0.5) }
    $c = Hex $DOUGH[$i]; if ($y -ge 1 -and $y -le 2 -and (Rnd $x $y 4) -gt 0.85) { $c = Hex $CHIP[1] }      # chips peeking out the edge
    $side.SetPixel($x, $y, $c)
} }
Save $top "$OUT\cookie_top.png"; Save $bot "$OUT\cookie_bottom.png"; Save $side "$OUT\cookie_side.png"

# ---- models
$md = "$A\models\cakemonster\skins\cakemonster_cookie"
$h = Get-Content "$A\models\cakemonster\cakehead.json" -Raw | ConvertFrom-Json; $h.textures.texture = 'item/cake_munster/skins/cookie/head'
[IO.File]::WriteAllText("$md\head.json", ($h | ConvertTo-Json -Depth 100 -Compress), $enc)
$c = Get-Content "$A\models\cakemonster\cake.json" -Raw | ConvertFrom-Json
$c.textures = [pscustomobject]@{ particle = 'item/cake_munster/skins/cookie/cookie_side'; bottom = 'item/cake_munster/skins/cookie/cookie_bottom'; top = 'item/cake_munster/skins/cookie/cookie_top'; side = 'item/cake_munster/skins/cookie/cookie_side' }
foreach ($e in $c.elements) {                     # flatten the cake into a cookie: 3 px thick, side faces show the 3 px band
    $e.to[1] = [Math]::Min([double]$e.to[1], 3)
    foreach ($f in $e.faces.PSObject.Properties) { if ($f.Name -notin 'up', 'down') { $f.Value.uv = @($f.Value.uv[0], 0, $f.Value.uv[2], 3) } }
}
[IO.File]::WriteAllText("$md\fist.json", '{"parent":"minecraft:pug/pugfist","textures":{"texture":"item/cake_munster/skins/cookie/fist","particle":"item/cake_munster/skins/cookie/fist"}}', $enc)
[IO.File]::WriteAllText("$md\cookie.json", ($c | ConvertTo-Json -Depth 100 -Compress), $enc)

# ---- cases (clone default, repoint)
$cases = @{ 'sponge' = @(, @('cakemonster_head_default', 'cakemonster_head_cookie', 'cakemonster/skins/cakemonster_cookie/head'))
    'stick' = @(, @('cakemonster_item_default', 'cakemonster_item_cookie', 'cakemonster/skins/cakemonster_cookie/fist'))
    'stone' = @(@('cakemonster_cake_default', 'cakemonster_cake_cookie', 'cakemonster/skins/cakemonster_cookie/cookie'), @('cakemonster_dash_default', 'cakemonster_dash_cookie', $null), @('cakemonster_tnt_default', 'cakemonster_tnt_cookie', $null)) }
foreach ($n in $cases.Keys) {
    $f = "$A\items\$n.json"; $j = Get-Content $f -Raw | ConvertFrom-Json
    foreach ($r in $cases[$n]) {
        $src = $j.model.cases | ? { @($_.when) -contains $r[0] } | select -First 1; if (-not $src) { throw "no $($r[0])" }
        $copy = $src | ConvertTo-Json -Depth 60 | ConvertFrom-Json; $copy.when = $r[1]
        if ($r[2]) { $copy.model = [pscustomobject]@{ type = 'model'; model = $r[2] } }
        $j.model.cases = @(@($j.model.cases | ? { @($_.when) -notcontains $r[1] }) + $copy)
    }
    [IO.File]::WriteAllText($f, ($j | ConvertTo-Json -Depth 100 -Compress), $enc)
}

# ---- yml
$blk = @('  cookie:', '    name: "Legally Distinct Blue Cookie Eating Monster"', '    rarity: rare', '    armor:', '      chest: 38,92,214', '      legs: 30,72,184', '      boots: 38,92,214')
foreach ($dir in $Yml) {
    $f = "$dir\cakemonster.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $lines = [System.Collections.ArrayList]@($t -split "`r?`n"); $sk = $lines.IndexOf('skins:')
    $end = $sk + 1; while ($end -lt $lines.Count -and ($lines[$end] -match '^\s' -or $lines[$end] -eq '')) { $end++ }
    $at = $lines.IndexOf('  cookie:')
    if ($at -gt $sk -and $at -lt $end) { $stop = $at + 1; while ($stop -lt $end -and $lines[$stop] -match '^\s{4}') { $stop++ }; $lines.RemoveRange($at, $stop - $at); $end -= ($stop - $at) }
    while ($end -gt $sk + 1 -and $lines[$end - 1] -eq '') { $end-- }
    $lines.InsertRange($end, [string[]]$blk); [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
}
'done'
