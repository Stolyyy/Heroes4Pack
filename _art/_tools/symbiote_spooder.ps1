# Symbiote + Comic Symbiote (spooderman skins symbiote / comic_symbiote), user 2026-12-05: their own webs and Spooder
# Buddies. Hand-built exact palette maps (no hue rotation) off the default spider, legs, webbing and the Webbed kill
# effect's silk. The body's red ramp goes onto each suit's dark ramp, its bright stripes go onto the suit's sheen, and
# only the eyes and emblem go white.
#  - spider:  models spooderman/skins/<skin>_spider (cases spooderman_spooderbuddy_<skin>) + yml piece_visuals
#  - web:     model spooderman/skins/<skin>_web (case spooderman_web_<skin>)
#  - Webbed:  killeffect/webbed_{cocoon,hoop,strand}_<skin> (item killeffect_webbed_<model>_<skin>); the plugin picks
#             them by the killer's equipped skin (WebbedKillEffect.WEB_SKINS).
# Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $ST = "$A\textures\item\spooderman"; $KT = "$A\textures\item\killeffect"

function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
function Recolor([string]$src, [string]$dst, $map) {
    $s = [Drawing.Bitmap]::FromFile($src); $b = New-Object Drawing.Bitmap $s.Width, $s.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); $miss = @{}
    for ($x = 0; $x -lt $s.Width; $x++) { for ($y = 0; $y -lt $s.Height; $y++) {
        $c = $s.GetPixel($x, $y); if ($c.A -eq 0) { continue }
        $k = '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B
        if ($map.ContainsKey($k)) { $r = Hex $map[$k]; $c = [Drawing.Color]::FromArgb($c.A, $r.R, $r.G, $r.B) } else { $miss[$k] = 1 }
        $b.SetPixel($x, $y, $c)
    } }
    $s.Dispose(); $ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); [IO.File]::WriteAllBytes($dst, $ms.ToArray())
    if ($miss.Count) { throw "$(Split-Path $src -Leaf): unmapped $($miss.Keys -join ',')" }
}
function Save-Json($obj, [string]$file) { New-Item -ItemType Directory -Force (Split-Path $file) | Out-Null; [IO.File]::WriteAllText($file, ($obj | ConvertTo-Json -Depth 60 -Compress), $enc) }

$SKINS = [ordered]@{
    symbiote = @{
        # the default spider's colours -> the black-violet suit, white markings
        spider = @{ '142632' = '0D0811'; '292929' = '0D0811'
            '4E2124' = '130B19'; '5A1B24' = '130B19'; '681226' = '130B19'
            '592626' = '160E1D'; '601E23' = '160E1D'; '612626' = '160E1D'; '6A1C21' = '160E1D'
            '741521' = '1E1629'; '781522' = '1E1629'; '7C1621' = '231C2C'; '7F1620' = '231C2C'
            '85171F' = '231C2C'; '8C181D' = '231C2C'; '921A1B' = '2B263D'; 'B02123' = '2B263D'
            'BD2426' = '2F3049'; 'C82728' = '2F3049'; 'D32929' = '47424F'; 'DA2B2B' = '47424F'   # stripes: the suit's sheen
            '0D2F52' = 'E5E6F3'; 'EE6C3F' = 'F9F9FA' }                                          # eyes and emblem: white
        legs   = @{ '2B182A' = '0D0811'; 'EE6C3F' = 'E5E6F3' }
        web    = @{ 'EBEBEB' = '2B263D' }
        silk   = @{ 'FAFAF8' = '47424F'; 'F4F4F0' = '2F3049'; 'E8E7E2' = '2B263D'; 'DCDAD4' = '231C2C'; 'D4D2CC' = '160E1D' }
        band   = @{ 'F8F8FC' = '47424F'; 'CED0DA' = '231C2C' }
        strand = @{ 'F2F2F6' = '2B263D' }
    }
    comic_symbiote = @{
        # -> the black suit with its navy-blue sheen, white markings
        spider = @{ '142632' = '000000'; '292929' = '000000'
            '4E2124' = '00021C'; '5A1B24' = '00021C'; '681226' = '00021C'
            '592626' = '00032A'; '601E23' = '00032A'; '612626' = '00032A'; '6A1C21' = '00032A'
            '741521' = '001239'; '781522' = '001239'; '7C1621' = '001B44'; '7F1620' = '001B44'
            '85171F' = '001239'; '8C181D' = '001239'; '921A1B' = '001B44'; 'B02123' = '001F50'
            'BD2426' = '001F50'; 'C82728' = '122D81'; 'D32929' = '163387'; 'DA2B2B' = '163387'   # stripes: the navy sheen
            '0D2F52' = 'E3E3E5'; 'EE6C3F' = 'FFFFFF' }                                          # eyes and emblem: white
        legs   = @{ '2B182A' = '000000'; 'EE6C3F' = 'FFFFFF' }
        web    = @{ 'EBEBEB' = '001239' }
        silk   = @{ 'FAFAF8' = '163387'; 'F4F4F0' = '001F50'; 'E8E7E2' = '001239'; 'DCDAD4' = '00032A'; 'D4D2CC' = '000000' }
        band   = @{ 'F8F8FC' = '001F50'; 'CED0DA' = '00032A' }
        strand = @{ 'F2F2F6' = '001239' }
    }
}

$stone = Get-Content "$A\items\stone.json" -Raw | ConvertFrom-Json
$sponge = Get-Content "$A\items\sponge.json" -Raw | ConvertFrom-Json
function Set-Case($items, [string]$when, [string]$model) {
    $c = $items.model.cases | ? { @($_.when) -contains $when } | select -First 1; if (-not $c) { throw "no case $when" }
    $c.model = [pscustomobject]@{ type = 'model'; model = $model }
}

foreach ($skin in $SKINS.Keys) {
    $m = $SKINS[$skin]
    # ---- Spooder Buddy
    Recolor "$ST\spider.png" "$ST\${skin}_spider.png" $m.spider
    foreach ($side in 'left', 'right') {
        Recolor "$ST\spider_${side}_legs.png" "$ST\${skin}_spider_${side}_legs.png" $m.legs
        Copy-Item "$ST\spider_${side}_legs.png.mcmeta" "$ST\${skin}_spider_${side}_legs.png.mcmeta" -Force
    }
    $sp = Get-Content "$A\models\spooderman\spider.json" -Raw | ConvertFrom-Json
    $sp.textures.texture = "item/spooderman/${skin}_spider"
    $sp.textures.spider_left_legs = "item/spooderman/${skin}_spider_left_legs"
    $sp.textures.spider_right_legs = "item/spooderman/${skin}_spider_right_legs"
    Save-Json $sp "$A\models\spooderman\skins\${skin}_spider.json"
    Set-Case $sponge "spooderman_spooderbuddy_$skin" "spooderman/skins/${skin}_spider"
    # ---- Shooting Ropes web
    Recolor "$ST\webbing.png" "$ST\${skin}_webbing.png" $m.web
    $wb = Get-Content "$A\models\spooderman\web.json" -Raw | ConvertFrom-Json
    $wb.textures.texture = "item/spooderman/${skin}_webbing"
    Save-Json $wb "$A\models\spooderman\skins\${skin}_web.json"
    Set-Case $stone "spooderman_web_$skin" "spooderman/skins/${skin}_web"
    # ---- Webbed kill effect: band, silk, strand
    $tex = @{ hoop = 'band'; cocoon = 'silk'; strand = 'strand' }
    foreach ($model in 'hoop', 'cocoon', 'strand') {
        $t = $tex[$model]
        Recolor "$KT\webbed_$t.png" "$KT\webbed_${t}_$skin.png" $m[$t]
        $km = Get-Content "$A\models\killeffect\webbed_$model.json" -Raw | ConvertFrom-Json
        foreach ($p in @($km.textures.PSObject.Properties)) { $p.Value = "minecraft:item/killeffect/webbed_${t}_$skin" }
        Save-Json $km "$A\models\killeffect\webbed_${model}_$skin.json"
        Save-Json ([ordered]@{ model = [ordered]@{ type = 'minecraft:model'; model = "minecraft:killeffect/webbed_${model}_$skin" } }) "$A\items\killeffect_webbed_${model}_$skin.json"
    }
}
[IO.File]::WriteAllText("$A\items\stone.json", ($stone | ConvertTo-Json -Depth 100 -Compress), $enc)
[IO.File]::WriteAllText("$A\items\sponge.json", ($sponge | ConvertTo-Json -Depth 100 -Compress), $enc)

# ---- yml: the in-game Spooder Buddies wear the skin's spider (as 2099's do)
foreach ($dir in $Yml) {
    $f = "$dir\spooderman.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $ls = [System.Collections.ArrayList]@($t -split "`r?`n")
    foreach ($skin in $SKINS.Keys) {
        $at = $ls.IndexOf("  ${skin}:"); if ($at -lt 0) { throw "no $skin in $f" }
        $stop = $at + 1; while ($stop -lt $ls.Count -and ($ls[$stop] -match '^\s{4}' -or $ls[$stop] -eq '')) { $stop++ }
        while ($ls[$stop - 1] -eq '') { $stop-- }
        $pv = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($ls[$i] -match '^    piece_visuals:') { $pv = $i; break } }
        if ($pv -ge 0) { $end = $pv + 1; while ($end -lt $stop -and $ls[$end] -match '^\s{6}') { $end++ }; $ls.RemoveRange($pv, $end - $pv); $stop -= ($end - $pv) }
        $q = '"' + $skin + '"'
        $ls.InsertRange($stop, [string[]]@("    piece_visuals: # $skin Spooder Buddies", '      spooderbuddy:', '        head:', '          hero: spooderman', '          texture: spooderbuddy', "          skin: $q",
            '        body:', '          hero: spooderman', '          texture: spooderbuddy', "          skin: $q", '          scale: 1.6', '          anchor_y: 0.75', '          model_yaw: 0'))
    }
    [IO.File]::WriteAllText($f, ($ls -join $nl), $enc)
}
'done'
