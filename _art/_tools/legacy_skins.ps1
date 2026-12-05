# Skins imported from the original Smash Heroes packs (user, 2026-12-04). The models stay ours; only textures (and a
# grafted part) come from the old packs. Old 1.8 CIT armour = greyscale base tinted by the dye + an overlay on top; both
# old packs' overlays are fully opaque, so the overlay *is* the final look and goes straight into a modern equipment texture.
#  - shoop cyborg  "Cyborg Shoop" (legendary): Downloads\Cyborg Shoop.zip - cyborg head, cyan lightning, beam, red cyborg
#    armour; every secondary charge level the same cyan blue.
#  - voidcrawler classy "Classy Void" (rare): Downloads\Classy Void Crawler.zip - the cane (iron_axe.json) as his weapon,
#    our own head with the pack's monocle grafted on (same head geometry frame), the black suit and red tie.
# Rerun-safe. -Src points at the extracted zips.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [Parameter(Mandatory)][string]$CyborgSrc, [Parameter(Mandatory)][string]$ClassySrc,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $TX = "$A\textures"; $EQ = "$TX\entity\equipment"
function Put($src, $dst) { New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null; Copy-Item $src $dst -Force; if (Test-Path "$src.mcmeta") { Copy-Item "$src.mcmeta" "$dst.mcmeta" -Force } }
function Save-Json($o, $f) { New-Item -ItemType Directory -Force (Split-Path $f) | Out-Null; [IO.File]::WriteAllText($f, ($o | ConvertTo-Json -Depth 100 -Compress), $enc) }
# model copy with texture refs swapped
function Copy-Model([string]$from, [string]$to, [hashtable]$swap) {
    $m = Get-Content "$A\models\$from.json" -Raw | ConvertFrom-Json
    foreach ($p in $m.textures.PSObject.Properties) { $v = "$($p.Value)" -replace '^minecraft:', ''; if ($swap.ContainsKey($v)) { $p.Value = $swap[$v] } }
    Save-Json $m "$A\models\$to.json"
}
$items = @{}; foreach ($n in 'stone', 'stick', 'sponge') { $items[$n] = Get-Content "$A\items\$n.json" -Raw | ConvertFrom-Json }
# clone the "<from>" case as "<to>" pointing at $model (null = keep the default's model)
function Add-Case([string]$from, [string]$to, [string]$model) {
    $hit = $false
    foreach ($n in @($items.Keys)) {
        $j = $items[$n]; $c = $j.model.cases | ? { @($_.when) -contains $from } | select -First 1; if (-not $c) { continue }
        $copy = $c | ConvertTo-Json -Depth 60 | ConvertFrom-Json; $copy.when = $to
        if ($model) { $copy.model = [pscustomobject]@{ type = 'model'; model = $model } }
        $j.model.cases = @(@($j.model.cases | ? { @($_.when) -notcontains $to }) + $copy); $hit = $true
    }
    if (-not $hit) { throw "no case $from" }
}
# replace (or add) a skin block under skins:
function Set-Skin([string]$hero, [string]$id, [string[]]$blk) {
    foreach ($dir in $Yml) {
        $f = "$dir\$hero.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
        $lines = [System.Collections.ArrayList]@($t -split "`r?`n"); $sk = $lines.IndexOf('skins:')
        $end = $sk + 1; while ($end -lt $lines.Count -and ($lines[$end] -match '^\s' -or $lines[$end] -eq '')) { $end++ }
        $at = $lines.IndexOf("  ${id}:")
        if ($at -gt $sk -and $at -lt $end) { $stop = $at + 1; while ($stop -lt $end -and $lines[$stop] -match '^\s{4}') { $stop++ }; $lines.RemoveRange($at, $stop - $at); $end -= ($stop - $at) }
        while ($end -gt $sk + 1 -and $lines[$end - 1] -eq '') { $end-- }
        $lines.InsertRange($end, [string[]](@("  ${id}:") + $blk))
        [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
    }
}
function Set-Equipment([string]$name, [string]$l1, [string]$l2) {
    Put $l1 "$EQ\humanoid\$name.png"; Put $l2 "$EQ\humanoid_leggings\$name.png"
    [IO.File]::WriteAllText("$A\equipment\$name.json", "{`"layers`":{`"humanoid`":[{`"texture`":`"minecraft:$name`"}],`"humanoid_leggings`":[{`"texture`":`"minecraft:$name`"}]}}", $enc)
    @('    armor:', '      chest:', "        equipment: `"minecraft:$name`"", '      legs:', "        equipment: `"minecraft:$name`"", '      boots:', "        equipment: `"minecraft:$name`"")
}

# ================================================================ Cyborg Shoop
$c = "$CyborgSrc\assets\minecraft"; $st = "item/shoop/skins/cyborg"
Put "$c\textures\blocks\shwoopda.png" "$TX\$st\shoop.png"
Put "$c\textures\blocks\lightning.png" "$TX\$st\lightning.png"
Put "$c\textures\items\Shoop_Beam.png" "$TX\$st\shoop_beam.png"
$sw = @{ 'item/shoop/shoop' = "$st/shoop"; 'item/shoop/lightning' = "$st/lightning"; 'item/shoop/shoop_beam' = "$st/shoop_beam" }
Copy-Model 'shoop/shoophead' 'shoop/skins/cyborg_head' $sw
Copy-Model 'shoop/shooplaser' 'shoop/skins/cyborg_laser_item' $sw
Copy-Model 'shoop/laser' 'shoop/skins/cyborg_laser' $sw
Copy-Model 'shoop/rtl' 'shoop/skins/cyborg_rtl' $sw
Copy-Model 'shoop/shoopult' 'shoop/skins/cyborg_ult' $sw
Add-Case 'shoop_head_default' 'shoop_head_cyborg' 'shoop/skins/cyborg_head'
Add-Case 'shoop_item_default' 'shoop_item_cyborg' 'shoop/skins/cyborg_laser_item'
Add-Case 'shoop_laser_default' 'shoop_laser_cyborg' 'shoop/skins/cyborg_laser'
Add-Case 'shoop_rtl_default' 'shoop_rtl_cyborg' 'shoop/skins/cyborg_rtl'
Add-Case 'shoop_ult_default' 'shoop_ult_cyborg' 'shoop/skins/cyborg_ult'
$cit = "$c\mcpatcher\cit\heroes\shoop"
$arm = Set-Equipment 'shoop_cyborg' "$cit\shoop1o.png" "$cit\shoop2o.png"
$BLUE = '0,229,255'   # the cyborg's cyan lightning
$vis = @('    ability_visuals: # every charge level is the cyborg''s cyan', '      secondary:', '        charge_levels:')
foreach ($k in 1..4) { $vis += @("          `"$k`":", '            trail_visual:', "              color: $BLUE") }
$vis += @('          "5":', '            trail_visual:', '              particles:', '                - particle: DUST', "                  color: $BLUE", '                - particle: DUST', "                  color: $BLUE")
Set-Skin 'shoop' 'cyborg' (@('    name: "Cyborg Shoop"', '    rarity: legendary') + $arm + $vis)

# ================================================================ Classy Void
$v = "$ClassySrc\assets\minecraft"; $vt = "item/nightcrawler/skins/classy"; $vm = 'voidcrawler/skins/voidcrawler_classy'
Put "$v\textures\blocks\stone_pickaxe1.png" "$TX\$vt\cane.png"
Put "$v\textures\items\monocle.png" "$TX\$vt\monocle.png"
# the cane: its elements, our sword's hand/gui transforms (both stand along +Y), recentred on the cane
$cane = Get-Content "$v\models\item\iron_axe.json" -Raw | ConvertFrom-Json
$sword = Get-Content "$A\models\voidcrawler\bluesword.json" -Raw | ConvertFrom-Json
$o = [ordered]@{ textures = [ordered]@{ texture = "$vt/cane"; particle = "$vt/cane" }; elements = $cane.elements; display = $sword.display }
Save-Json $o "$A\models\$vm\cane.json"
# the head: ours plus the pack's monocle (the old head shares our head's coordinate frame)
$head = Get-Content "$A\models\voidcrawler\voidcrawlerhead.json" -Raw | ConvertFrom-Json
$old = Get-Content "$v\models\block\gold_ore.json" -Raw | ConvertFrom-Json
$mono = @($old.elements | ? { ($_.faces.PSObject.Properties.Value | % texture) -contains '#2' })
foreach ($e in $mono) { foreach ($f in $e.faces.PSObject.Properties.Value) { $f.texture = '#monocle'; if ($f.PSObject.Properties.Name -contains 'cullface') { $f.PSObject.Properties.Remove('cullface') } } }
$head.textures | Add-Member -Force monocle "$vt/monocle"
$head.elements = @($head.elements) + $mono
Save-Json $head "$A\models\$vm\head.json"
Add-Case 'voidcrawler_head_default' 'voidcrawler_head_classy' "$vm/head"
Add-Case 'voidcrawler_item_default' 'voidcrawler_item_classy' "$vm/cane"
$cit = "$v\mcpatcher\cit\heroes\void"
$arm = Set-Equipment 'voidcrawler_classy' "$cit\void1o.png" "$cit\void2o.png"
Set-Skin 'voidcrawler' 'classy' (@('    name: "Classy Void"', '    rarity: rare', '    lore: "Void Crawler accidentally picked up an old man''s cane. Now he''s quite the classy fellow."') + $arm)

foreach ($n in @($items.Keys)) { Save-Json $items[$n] "$A\items\$n.json" }
"done: monocle elements $($mono.Count)"
