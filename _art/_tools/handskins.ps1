param([string]$Pack, [string]$Majestica, [string[]]$Yml, [string[]]$Only,
    [string]$Boss = "$env:USERPROFILE\OneDrive\Desktop\boss mode 3 (sound removed for compression)\boss mode 3 (sound removed for compression)")
# Hand-designed skins (Dec 2026), replacing the rejected auto-recolour batch. Every colour here is picked by hand:
#   * exact maps  hex -> hex for small palettes (the masterskin hood, Greenhood, Mr Monster, the Cake);
#   * ramps for painted textures with many shades (masks, Voidcrawler's face, the Hollow mask): the source colours in a
#     material (picked by a test) are ordered by lightness and spread over a ramp designed for the skin.
# Plus hand-painted extras: Sully's spots, the Birthday icing + sprinkles, the Lich King's crown spikes.
# Output: textures/item/skins/<key>_<id>/*.png, models/<dir>/skins/<key>_<id>/*.json, item cases, both hero ymls.
# Rerun-safe. Remove a skin with skin_remove.ps1.
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"
$TX = "$A\textures"

# ------------------------------------------------------------------ colour helpers
function Hex([string]$h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
function Key([Drawing.Color]$c) { '{0:X2}{1:X2}{2:X2}' -f $c.R, $c.G, $c.B }
function Luma([Drawing.Color]$c) { 0.299 * $c.R + 0.587 * $c.G + 0.114 * $c.B }
function Lerp-Ramp([string[]]$ramp, [double]$t, [bool]$smooth) {
    $t = [Math]::Max(0.0, [Math]::Min(1.0, $t)); $f = $t * ($ramp.Count - 1)
    if (-not $smooth) { return Hex $ramp[[int][Math]::Round($f)] }
    $i = [int][Math]::Floor($f); if ($i -ge $ramp.Count - 1) { return Hex $ramp[-1] }
    $a = Hex $ramp[$i]; $b = Hex $ramp[$i + 1]; $u = $f - $i
    [Drawing.Color]::FromArgb(255, [int]($a.R + ($b.R - $a.R) * $u), [int]($a.G + ($b.G - $a.G) * $u), [int]($a.B + ($b.B - $a.B) * $u))
}
function Open-Bmp([string]$file) { $s = [Drawing.Bitmap]::FromFile($file); $b = New-Object Drawing.Bitmap $s.Width, $s.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb); $g = [Drawing.Graphics]::FromImage($b); $g.DrawImage($s, 0, 0, $s.Width, $s.Height); $g.Dispose(); $s.Dispose(); $b }
# Remap: $map = @{ 'RRGGBB' = 'RRGGBB' } first; then the first rule whose test passes. A rule:
#   @{ test = { param($c) <bool> }; ramp = @(dark..light); smooth = $true; invert = $false }
# Colours in a rule are placed on its ramp by lightness (half rank, half value) so the original shading survives.
function Remap([Drawing.Bitmap]$b, [hashtable]$map, $rules) {
    $seen = @{}
    for ($y = 0; $y -lt $b.Height; $y++) { for ($x = 0; $x -lt $b.Width; $x++) { $c = $b.GetPixel($x, $y); if ($c.A -gt 0) { $seen[(Key $c)] = $c } } }
    $out = @{}; $groups = @{}
    foreach ($k in $seen.Keys) {
        if ($map -and $map.ContainsKey($k)) { $out[$k] = Hex $map[$k]; continue }
        for ($r = 0; $r -lt @($rules).Count; $r++) { if (& $rules[$r].test $seen[$k]) { if (-not $groups[$r]) { $groups[$r] = @() }; $groups[$r] += $k; break } }
    }
    foreach ($r in $groups.Keys) {
        $rule = $rules[$r]; $ks = @($groups[$r] | sort { Luma $seen[$_] })
        $lo = Luma $seen[$ks[0]]; $hi = Luma $seen[$ks[-1]]
        for ($i = 0; $i -lt $ks.Count; $i++) {
            $rank = if ($ks.Count -gt 1) { $i / ($ks.Count - 1) } else { 0.5 }
            $val = if ($hi -gt $lo) { ((Luma $seen[$ks[$i]]) - $lo) / ($hi - $lo) } else { 0.5 }
            $t = 0.5 * $rank + 0.5 * $val; if ($rule.invert) { $t = 1 - $t }
            $out[$ks[$i]] = Lerp-Ramp $rule.ramp $t ([bool]$rule.smooth)
        }
    }
    for ($y = 0; $y -lt $b.Height; $y++) { for ($x = 0; $x -lt $b.Width; $x++) {
        $c = $b.GetPixel($x, $y); if ($c.A -eq 0) { continue }
        $n = $out[(Key $c)]; if ($n) { $b.SetPixel($x, $y, [Drawing.Color]::FromArgb($c.A, $n.R, $n.G, $n.B)) }
    } }
    $b
}
function Hue-Test([double]$lo, [double]$hi, [double]$minSat = 0.15) { { param($c) $h = $c.GetHue(); $in = if ($lo -le $hi) { $h -ge $lo -and $h -le $hi } else { $h -ge $lo -or $h -le $hi }; $in -and $c.GetSaturation() -ge $minSat }.GetNewClosure() }
$ALL = { param($c) $true }

# ------------------------------------------------------------------ files
function Save-Tex([Drawing.Bitmap]$b, [string]$tag, [string]$name, [string]$mcmetaFrom) {
    $dir = "$TX\item\skins\$tag"; New-Item -ItemType Directory -Force $dir | Out-Null
    $ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); [IO.File]::WriteAllBytes("$dir\$name.png", $ms.ToArray()); $b.Dispose()
    if ($mcmetaFrom -and (Test-Path "$mcmetaFrom.mcmeta") -and ((Resolve-Path "$mcmetaFrom.mcmeta").Path -ne "$dir\$name.png.mcmeta")) { Copy-Item "$mcmetaFrom.mcmeta" "$dir\$name.png.mcmeta" -Force }
    "item/skins/$tag/$name"
}
# a pack texture ref -> recoloured copy; $fn gets the bitmap and returns it
function New-Tex([string]$ref, [string]$tag, [scriptblock]$fn, [string]$name) {
    $src = "$TX\$($ref.Replace('/', '\')).png"; if (-not $name) { $name = Split-Path $ref -Leaf }
    Save-Tex (& $fn (Open-Bmp $src)) $tag $name $src
}
function Read-Model([string]$ref) { $ref = $ref -replace '^minecraft:', ''; $f = "$A\models\$($ref.Replace('/', '\')).json"; if (Test-Path $f) { Get-Content $f -Raw | ConvertFrom-Json } }
# flatten a model (custom parents only), swap textures by $tex (old ref -> new ref), optional $post edits, save
function New-Model([string]$ref, [string]$dir, [string]$tag, [hashtable]$tex, [scriptblock]$post, [string]$name) {
    $m = Read-Model $ref; $chain = @($m); $cur = $m; $keepParent = $null
    while ($cur.parent) { $p = "$($cur.parent)"; if ($p -match 'builtin|item/generated|item/handheld' -or -not (Read-Model $p)) { $keepParent = $p; break }; $cur = Read-Model $p; $chain += $cur }
    $o = [ordered]@{}; $textures = [ordered]@{}
    if ($keepParent) { $o.parent = $keepParent }
    for ($i = $chain.Count - 1; $i -ge 0; $i--) {
        $c = $chain[$i]
        foreach ($k in 'gui_light', 'ambientocclusion', 'texture_size') { if ($c.PSObject.Properties.Name -contains $k) { $o[$k] = $c.$k } }
        if ($c.textures) { foreach ($t in $c.textures.PSObject.Properties) { $textures[$t.Name] = "$($t.Value)" } }
        if ($c.elements) { $o.elements = $c.elements }
        if ($c.display) { $o.display = $c.display }
    }
    foreach ($k in @($textures.Keys)) { $v = $textures[$k] -replace '^minecraft:', ''; if ($tex -and $tex.ContainsKey($v)) { $textures[$k] = $tex[$v] } }
    $o.textures = $textures
    $obj = [PSCustomObject]$o
    if ($post) { & $post $obj }
    if (-not $name) { $name = Split-Path $ref -Leaf }
    $out = "$A\models\$dir\skins\$tag"; New-Item -ItemType Directory -Force $out | Out-Null
    [IO.File]::WriteAllText("$out\$name.json", ($obj | ConvertTo-Json -Depth 40 -Compress), $enc)
    "$dir/skins/$tag/$name"
}
# a Blades of Majestica weapon, textures copied as they ship (optionally recoloured by $fn)
function Import-Weapon([string]$name, [string]$dir, [string]$tag) {
    $m = Get-Content "$Majestica\assets\minecraft\models\item\$name.json" -Raw | ConvertFrom-Json
    $done = @{}
    foreach ($t in @($m.textures.PSObject.Properties)) {
        $v = "$($t.Value)" -replace '^minecraft:', ''
        if (-not $done[$v]) { $src = "$Majestica\assets\minecraft\textures\$($v.Replace('/', '\')).png"; $done[$v] = Save-Tex (Open-Bmp $src) $tag ('w_' + (Split-Path $v -Leaf)) $src }
        $m.textures.($t.Name) = $done[$v]
    }
    $out = "$A\models\$dir\skins\$tag"; New-Item -ItemType Directory -Force $out | Out-Null
    [IO.File]::WriteAllText("$out\$name.json", ($m | ConvertTo-Json -Depth 40 -Compress), $enc)
    "$dir/skins/$tag/$name"
}

# ------------------------------------------------------------------ item cases
$items = @{}
foreach ($f in Get-ChildItem "$A\items" -Filter *.json) { $j = Get-Content $f.FullName -Raw | ConvertFrom-Json; if ($j.model.cases) { $items[$f.Name] = $j } }
function Set-ModelRefs($node, [hashtable]$map, [string]$all) {
    if ($node -is [System.Array]) { foreach ($x in $node) { Set-ModelRefs $x $map $all }; return }
    if ($node -is [PSCustomObject]) {
        foreach ($p in @($node.PSObject.Properties)) {
            if ($p.Name -eq 'model' -and $p.Value -is [string]) {
                $v = $p.Value -replace '^minecraft:', ''
                if ($all) { $node.model = $all } elseif ($map -and $map.ContainsKey($v)) { $node.model = $map[$v] }
            } else { Set-ModelRefs $p.Value $map $all }
        }
    }
}
# clone <key>_<part>_default as <key>_<part>_<id>; $models: old model ref -> new ref (refs not listed stay)
function Add-Case([string]$key, [string]$part, [string]$id, [hashtable]$models, [string]$all, [string]$src = 'default') {
    $from = "$key`_$part`_$src"; $to = "$key`_$part`_$id"; $hit = $false
    foreach ($fn in @($items.Keys)) {
        $j = $items[$fn]; $c = $j.model.cases | ? { @($_.when) -contains $from } | select -First 1
        if (-not $c) { continue }
        $copy = $c | ConvertTo-Json -Depth 60 | ConvertFrom-Json
        $copy.when = $to; Set-ModelRefs $copy.model $models $all
        $j.model.cases = @(@($j.model.cases | ? { @($_.when) -notcontains $to }) + $copy); $hit = $true
    }
    if (-not $hit) { throw "no case $from" }
}

# ------------------------------------------------------------------ ymls
function Get-DefaultHand([string[]]$lines) {
    $i = [Array]::IndexOf($lines, '  default:'); if ($i -lt 0) { return $null }
    for ($k = $i + 1; $k -lt $lines.Count -and ($lines[$k] -match '^\s{4}' -or $lines[$k] -eq ''); $k++) {
        if ($lines[$k] -match '^    hand:') { $blk = @($lines[$k]); for ($q = $k + 1; $q -lt $lines.Count -and $lines[$q] -match '^\s{6}'; $q++) { $blk += $lines[$q] }; return $blk }
    }
}
# card lore: (re)writes `lore:` after the skin's rarity line. Set-SkinYml rewrites the block, so call this after it.
# The full stories live in Heroes\lore\<hero>_<skin>.md; the card holds a condensed version.
function Set-SkinLore([string]$hero, [string]$id, [string]$text) {
    $loreLine = '    lore: "' + $text.Replace('"', '\"') + '"'
    foreach ($dir in $Yml) {
        $f = "$dir\$hero.yml"; $yt = [IO.File]::ReadAllText($f); $ynl = if ($yt.Contains("`r`n")) { "`r`n" } else { "`n" }
        $ls = [System.Collections.ArrayList]@($yt -split "`r?`n"); $at = $ls.IndexOf("  ${id}:"); if ($at -lt 0) { throw "no $id in $f" }
        $stop = $at + 1; while ($stop -lt $ls.Count -and $ls[$stop] -match '^\s{4}') { $stop++ }
        for ($i = $stop - 1; $i -gt $at; $i--) { if ($ls[$i] -match '^    lore:') { $ls.RemoveAt($i) } }
        for ($i = $at + 1; $i -lt $ls.Count; $i++) { if ($ls[$i] -match '^    rarity:') { $ls.Insert($i + 1, $loreLine); break } }
        [IO.File]::WriteAllText($f, ($ls -join $ynl), $enc)
    }
}
function Set-SkinYml([string]$hero, [string]$id, [string]$name, [string]$rarity, [string[]]$armor, [string]$visuals) {
    foreach ($dir in $Yml) {
        $f = "$dir\$hero.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
        $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
        $sk = $lines.IndexOf('skins:')
        $end = $sk + 1; while ($end -lt $lines.Count -and ($lines[$end] -match '^\s' -or $lines[$end] -eq '' -or $lines[$end] -match '^\s*#')) { $end++ }
        $at = -1; for ($i = $sk + 1; $i -lt $end; $i++) { if ($lines[$i] -eq "  $($id):") { $at = $i; break } }
        if ($at -ge 0) { $stop = $at + 1; while ($stop -lt $end -and ($lines[$stop] -match '^\s{4}' -or ($lines[$stop] -eq '' -and $stop + 1 -lt $end -and $lines[$stop + 1] -match '^\s{4}'))) { $stop++ }; $lines.RemoveRange($at, $stop - $at); $end -= ($stop - $at) }
        while ($end -gt $sk + 1 -and ($lines[$end - 1] -eq '' -or $lines[$end - 1] -match '^#')) { $end-- }
        $blk = @("  $($id):", "    name: `"$name`"", "    rarity: $rarity")
        $hand = Get-DefaultHand ([string[]]$lines); if ($hand) { $blk += @($hand | % { $_ -replace 'skin:\s*\S+', "skin: $id" }) }
        $blk += @('    armor:', "      chest: $($armor[0])", "      legs: $($armor[1])", "      boots: $($armor[2])")
        if ($visuals) { $blk += @($visuals -split "`r?`n" | ? { $_.Trim() -ne '' } | % { "    $_" }) }
        $lines.InsertRange($end, [string[]]$blk)
        [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
    }
}
function Want([string]$id) { -not $Only -or $Only -contains $id }
# a hidden form (ult_<skin>) the ult swaps to; never shown in the picker
function Set-HiddenSkinYml([string]$hero, [string]$id, [string[]]$armor, [string]$comment) {
    foreach ($dir in $Yml) {
        $f = "$dir\$hero.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
        $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
        $sk = $lines.IndexOf('skins:')
        $end = $sk + 1; while ($end -lt $lines.Count -and ($lines[$end] -match '^\s' -or $lines[$end] -eq '' -or $lines[$end] -match '^\s*#')) { $end++ }
        $at = -1; for ($i = $sk + 1; $i -lt $end; $i++) { if ($lines[$i] -match "^  $($id):") { $at = $i; break } }
        if ($at -ge 0) { $stop = $at + 1; while ($stop -lt $end -and $lines[$stop] -match '^\s{4}') { $stop++ }; $lines.RemoveRange($at, $stop - $at); $end -= ($stop - $at) }
        while ($end -gt $sk + 1 -and ($lines[$end - 1] -eq '' -or $lines[$end - 1] -match '^#')) { $end-- }
        $blk = @("  $($id): # $comment", '    hidden: true', '    armor:', "      chest: $($armor[0])", "      legs: $($armor[1])", "      boots: $($armor[2])")
        $lines.InsertRange($end, [string[]]$blk)
        [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
    }
}

# ------------------------------------------------------------------ boss mode pack models
# Boss-pack item models reference block/<name>; the PNGs live in <Boss>\assets\minecraft\models\textures\block (some are
# 8-bit indexed, which GDI can't open, so they are copied byte for byte). Elements painted with the unused '#texture'
# slot (another hero's texture - the dark frame pieces) are dropped. $head overrides display.head when given.
function Import-Boss([string]$model, [string]$dir, [string]$tag, [string]$name, $head, [switch]$KeepTexture) {
    $m = Get-Content "$Boss\assets\minecraft\models\item\$model.json" -Raw | ConvertFrom-Json
    if (-not $KeepTexture) {   # -KeepTexture when #texture is the model's own (Tin Patriot's armour), not a leftover
        $m.elements = @($m.elements | ? { -not @($_.faces.PSObject.Properties | ? { $_.Value.texture -eq '#texture' }).Count })
        $m.textures.PSObject.Properties.Remove('texture')
    }
    foreach ($t in @($m.textures.PSObject.Properties)) {
        $leaf = Split-Path ("$($t.Value)" -replace '^minecraft:', '') -Leaf
        $out = "$TX\item\skins\$tag"; New-Item -ItemType Directory -Force $out | Out-Null
        Copy-Item "$Boss\assets\minecraft\models\textures\block\$leaf.png" "$out\b_$leaf.png" -Force
        $m.textures.($t.Name) = "item/skins/$tag/b_$leaf"
    }
    if ($head) { $m.display | Add-Member -NotePropertyName head -NotePropertyValue $head -Force }
    $o = "$A\models\$dir\skins\$tag"; New-Item -ItemType Directory -Force $o | Out-Null
    [IO.File]::WriteAllText("$o\$name.json", ($m | ConvertTo-Json -Depth 40 -Compress), $enc)
    "$dir/skins/$tag/$name"
}

# ================================================================== CRYOMANCER (masterskin hood skins)
# the masterskin hood's 12 colours, for reference: blues 0E323E 0F4E6E 334550 457894 2292D4 5DB7E4 79BEFF AFE8FF,
# trim D55634 FF6934 F4B147 F0EC9E. It samples cryomancer.png (#texture) AND cryomancer2.png (#particle).
function New-CryoMs([string]$id, [hashtable]$hood, $maskRules, [scriptblock]$post) {
    $tag = "cryomancer_$id"
    $h1 = New-Tex 'item/cryomancer/cryomancer' $tag { param($b) Remap $b $hood @() } 'hood'
    $h2 = New-Tex 'item/cryomancer/cryomancer2' $tag { param($b) Remap $b $hood @() } 'hood2'
    $mk = New-Tex 'item/cryomancer/mage_mask' $tag { param($b) Remap $b @{} $maskRules } 'mask'
    New-Model 'cryomancer/cryomancermshead' 'cryomancer' $tag @{ 'item/cryomancer/cryomancer' = $h1; 'item/cryomancer/cryomancer2' = $h2; 'item/cryomancer/mage_mask' = $mk } $post 'head'
}
function Set-CryoSkin([string]$id, [string]$head, [string]$weapon) {
    Add-Case 'cryomancer' 'head' $id $null $head
    Add-Case 'cryomancer' 'item' $id $null $weapon
}
function Cryo-Visuals([string]$proj, [string]$center, [string[]]$cone, [string]$aura, [string]$anchor, [string]$sneakAura, [string]$comment) {
    $c = ($cone | % { "        $_" }) -join "`n"
@"
ability_visuals: # $comment
  primary:
    aoe:
      center_visual:
        particle: $center
    visuals:
      projectile_visual:
        particle: $proj
  secondary:
    visuals:
      cone_visual:
        particles:
$c
  smash:
    visuals:
      aura_visual:
        particle: $aura
  passive_sneak:
    anchor_visual:
      particle: $anchor
    aura_visual:
      particle: $sneakAura
"@
}

# ---- Blossomancer (id sakuramancer): the Mystical Spellblade's own colours - its pale orchid pinks (FCD8FB F7C5F6
# F0AAED E077D7 D85FCA, deepened to orchid shadows) and its gold guard (884B2B BE772B DE9E41 F8DCA3) as the trim.
# (The first pass was dusty plum-mauve that read dark and didn't match the blade; user, 2026-12-04.)
if (Want 'sakuramancer') {
    $hood = @{ '0E323E' = 'A8449E'; '0F4E6E' = 'D85FCA'; '334550' = 'C27AB8'; '457894' = 'E077D7'; '2292D4' = 'F0AAED'
               '5DB7E4' = 'F7C5F6'; '79BEFF' = 'FCD8FB'; 'AFE8FF' = 'FFF2FD'
               'D55634' = 'CFC4D6'; 'FF6934' = 'E6DEEA'; 'F4B147' = 'F7F3F9'; 'F0EC9E' = 'FFFFFF' }   # trim: white (the gold read badly on the mask)
    $head = New-CryoMs 'sakuramancer' $hood @(@{ test = $ALL; ramp = @('1C0C1E', '34163A', '4F2257', '6E3274', '8F4594', 'B460B2'); smooth = $true })
    Set-CryoSkin 'sakuramancer' $head (Import-Weapon 'mysticalspellblade' 'cryomancer' 'cryomancer_sakuramancer')
    # the guard's pink blossom petals had gold/cream rims: make them pink so they read as cherry petals (user,
    # 2026-12-04). Only the light golden pixels in the petal regions; the brown heart stays.
    foreach ($w in Get-ChildItem "$TX\item\skins\cryomancer_sakuramancer" -Filter 'w_*.png') {
        $bm = Open-Bmp $w.FullName; $out = New-Object Drawing.Bitmap $bm.Width, $bm.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
        $k = $bm.Width / 128
        for ($x = 0; $x -lt $bm.Width; $x++) { for ($y = 0; $y -lt $bm.Height; $y++) {
            $c = $bm.GetPixel($x, $y); $out.SetPixel($x, $y, $c)
            $u = $x / $k; $v = $y / $k
            $inPetals = ($u -ge 15 -and $u -lt 49 -and $v -ge 38 -and $v -lt 71) -or ($u -ge 11 -and $u -lt 27 -and $v -ge 68 -and $v -lt 92)
            if (-not $inPetals -or $c.A -eq 0) { continue }
            $hue = $c.GetHue(); $l = $c.GetBrightness()
            if ($hue -lt 18 -or $hue -gt 65 -or $c.GetSaturation() -lt 0.25 -or $l -lt 0.42) { continue }
            $pink = $(if ($l -gt 0.85) { 'FCD8FB' } elseif ($l -gt 0.72) { 'F7C5F6' } elseif ($l -gt 0.6) { 'F0AAED' } elseif ($l -gt 0.5) { 'E077D7' } else { 'C251B8' })
            $out.SetPixel($x, $y, (Hex $pink))
        } }
        $bm.Dispose(); $ms = New-Object IO.MemoryStream; $out.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $out.Dispose()
        [IO.File]::WriteAllBytes($w.FullName, $ms.ToArray())
    }
    Set-SkinYml 'cryomancer' 'sakuramancer' 'Blossomancer' 'legendary' @('247,197,246', '224,119,215', '190,119,43') (Cryo-Visuals 'CHERRY_LEAVES' 'CHERRY_LEAVES' @('- particle: CHERRY_LEAVES', '- particle: DUST', '  color: "#F7C5F6"', '- particle: DUST', '  color: "#F0AAED"', '- particle: SPORE_BLOSSOM_AIR') 'CHERRY_LEAVES' 'CHERRY_LEAVES' 'SPORE_BLOSSOM_AIR' 'cherry blossom: frost becomes falling petals')
}
# ---- Lunar Frost (legendary): the user's own snowy moon hood on the masterskin hood (lunar / lunar2, and the starry magemask - NOT lunarmask, a plain dark one) and
# their Moonlight sword (a Blockbench model: the blade + an animated glow, item/cryomancer/moonlight + lights), both
# made in the BBS VFX instance's copy of the pack (2026-12-04). Armour: the hood's light blue on every piece.
if (Want 'lunarfrost') {
    $tag = 'cryomancer_lunarfrost'
    $bbs = "$env:APPDATA\PrismLauncher\instances\BBS VFX\minecraft\resourcepacks\Hero4Pack\assets\minecraft"
    $out = "$TX\item\skins\$tag"; New-Item -ItemType Directory -Force $out | Out-Null
    foreach ($p in @(@('lunar', 'hood'), @('lunar2', 'hood2'), @('magemask', 'mask'), @('moonlight', 'moonlight'), @('lights', 'lights'))) {
        Copy-Item -LiteralPath "$bbs\textures\item\cryomancer\$($p[0]).png" "$out\$($p[1]).png" -Force
        if (Test-Path -LiteralPath "$bbs\textures\item\cryomancer\$($p[0]).png.mcmeta") { Copy-Item -LiteralPath "$bbs\textures\item\cryomancer\$($p[0]).png.mcmeta" "$out\$($p[1]).png.mcmeta" -Force }
    }
    $md = "$A\models\cryomancer\skins\$tag"; New-Item -ItemType Directory -Force $md | Out-Null
    $hm = (Get-Content "$A\models\cryomancer\skins\aurora_head.json" -Raw).Replace('"item/cryomancer/auroramancer2"', "`"item/skins/$tag/hood2`"").Replace('"item/cryomancer/auroramancer"', "`"item/skins/$tag/hood`"").Replace('"item/cryomancer/auroramask"', "`"item/skins/$tag/mask`"")
    [IO.File]::WriteAllText("$md\head.json", $hm, $enc)
    $sm = (Get-Content -LiteralPath "$bbs\models\item\wooden_sword.json" -Raw).Replace('"item/cryomancer/lights"', "`"item/skins/$tag/lights`"").Replace('"item/cryomancer/moonlight"', "`"item/skins/$tag/moonlight`"")
    [IO.File]::WriteAllText("$md\moonlight.json", $sm, $enc)
    Set-CryoSkin 'lunarfrost' "cryomancer/skins/$tag/head" "cryomancer/skins/$tag/moonlight"
    Set-SkinYml 'cryomancer' 'lunarfrost' 'Lunar Frost' 'legendary' @('121,190,255', '121,190,255', '121,190,255') (Cryo-Visuals 'SNOWFLAKE' 'END_ROD' @('- particle: SNOWFLAKE', '- particle: END_ROD', '- particle: DUST', '  color: "#AFE8FF"', '- particle: DUST', '  color: "#79BEFF"') 'END_ROD' 'SNOWFLAKE' 'END_ROD' 'moonlit frost: snow and pale moonlight')
    Set-SkinLore 'cryomancer' 'lunarfrost' "Exiled by the Cryo Elder, he froze his dying daughter in a glacier and swore to cure her. Now the Ancient's moonlit blade is his, and his own clan stands in his way."
}
# ---- The Cryo Elder (legendary, id elder): the Elder from Lunar Frost's story. Hood: the user's crowned hood model
# (Desktop\dark_oak_sapling.json; textures from Downloads\legacy_WarlordsMar4zip items/bluehoodunwrap3 + the animated
# gold crown items/cooked_beef_2), its blue cloth made full white (cool, top-lit) and its orange trim gold to match the
# crown. Staff: the user's ice staff (BBS VFX pack models/item/diamond_pickaxe.json + item/cryomancer/diamond_pickaxe_
# unwrap1/2 + the animated voidtwiganim), colours kept. Armour: elder_armor.ps1 (full white robe) - rerun it after this.
if (Want 'elder') {
    $tag = 'cryomancer_elder'
    $bbs = "$env:APPDATA\PrismLauncher\instances\BBS VFX\minecraft\resourcepacks\Hero4Pack\assets\minecraft"
    $wl = "$env:USERPROFILE\Downloads\legacy_WarlordsMar4zip\assets\minecraft\textures\items"
    $out = "$TX\item\skins\$tag"; New-Item -ItemType Directory -Force $out | Out-Null
    $white = @{ '0E313D' = '5C6676'; '0E323E' = '5C6676'; '122F40' = '6E7889'; '123041' = '6E7889'   # soft cool shadow (face opening, folds)
                '0F4C6C' = 'C3CBD7'; '0F4E6E' = 'C9D1DC'; '0F4E6F' = 'CFD6E0'; '0F5071' = 'D5DCE5'
                '197FB0' = 'E2E7EE'; '1982B4' = 'E6EAF0'; '218FD0' = 'ECEFF4'; '2292D4' = 'ECEFF4'
                '2B7BDF' = 'EEF1F5'; '2C7DE3' = 'F1F3F7'; '379BD5' = 'F7F9FB'; '389ED9' = 'FFFFFF'
                'D15433' = '23468F'; 'D55634' = '2D62A8'; 'FA6733' = '3F85C8'; 'FF6934' = '5AA3DD'   # orange trim -> ice: indigo-blue shadow to sky blue (was crown gold; ice since 2026-12-05)
                'EFAE46' = '79BFEA'; 'F4B147' = '9AD6F5'; 'FFD540' = 'BDE8FA'; 'F0EC9E' = 'E4F7FE'; 'EBE79B' = 'D2F1FC' }   # yellows -> lit ice up to a cyan-white glint
    Save-Tex (Remap (Open-Bmp "$wl\bluehoodunwrap3.png") $white @()) $tag 'hood' $null
    Copy-Item "$wl\cooked_beef_2.png" "$out\crown.png" -Force; Copy-Item "$wl\cooked_beef_2.png.mcmeta" "$out\crown.png.mcmeta" -Force
    foreach ($p in @(@('diamond_pickaxe_unwrap1', 'staff1'), @('diamond_pickaxe_unwrap2', 'staff2'), @('voidtwiganim', 'staffglow'))) {
        Copy-Item "$bbs\textures\item\cryomancer\$($p[0]).png" "$out\$($p[1]).png" -Force
        if (Test-Path "$bbs\textures\item\cryomancer\$($p[0]).png.mcmeta") { Copy-Item "$bbs\textures\item\cryomancer\$($p[0]).png.mcmeta" "$out\$($p[1]).png.mcmeta" -Force }
    }
    $md = "$A\models\cryomancer\skins\$tag"; New-Item -ItemType Directory -Force $md | Out-Null
    $hm = (Get-Content -LiteralPath "$env:USERPROFILE\OneDrive\Desktop\dark_oak_sapling.json" -Raw).Replace('"items/bluehoodunwrap3"', "`"item/skins/$tag/hood`"").Replace('"items/cooked_beef_2"', "`"item/skins/$tag/crown`"")
    [IO.File]::WriteAllText("$md\head.json", $hm, $enc)
    $sm = (Get-Content -LiteralPath "$bbs\models\item\diamond_pickaxe.json" -Raw).Replace('"item/cryomancer/diamond_pickaxe_unwrap1"', "`"item/skins/$tag/staff1`"").Replace('"item/cryomancer/diamond_pickaxe_unwrap2"', "`"item/skins/$tag/staff2`"").Replace('"item/cryomancer/voidtwiganim"', "`"item/skins/$tag/staffglow`"")
    [IO.File]::WriteAllText("$md\staff.json", $sm, $enc)
    Set-CryoSkin 'elder' "cryomancer/skins/$tag/head" "cryomancer/skins/$tag/staff"
    Set-SkinYml 'cryomancer' 'elder' 'The Cryo Elder' 'legendary' @('240,243,247', '240,243,247', '240,243,247') (Cryo-Visuals 'SNOWFLAKE' 'END_ROD' @('- particle: SNOWFLAKE', '- particle: END_ROD', '- particle: DUST', '  color: "#FFFFFF"', '- particle: DUST', '  color: "#79BFEA"') 'END_ROD' 'SNOWFLAKE' 'WHITE_ASH' 'the Elder: pure white frost, a glint of ice blue')
    # NOTE (2026-12-05): gold trim is ice blue now and he has a hood face - rerun elder_face.ps1 and elder_armor.ps1 after this block
    Set-SkinLore 'cryomancer' 'elder' "Centuries old, the Cryo Elder froze his own aging to rule forever. He could have saved Lunar Frost's family. He chose tradition, and now the exile's blade is coming for him."
}
# ---- Thundermancer: storm-cloud indigo hood, electric-yellow trim, the Thunderbrand
if (Want 'thundermancer') {
    $hood = @{ '0E323E' = '0A0E22'; '0F4E6E' = '161B38'; '334550' = '262A42'; '457894' = '30365C'; '2292D4' = '454E86'
               '5DB7E4' = '6670A8'; '79BEFF' = '8C97CC'; 'AFE8FF' = 'C3CCF0'
               'D55634' = 'D99A12'; 'FF6934' = 'FFCC2E'; 'F4B147' = 'FFEE70'; 'F0EC9E' = 'FFFFD8' }
    $head = New-CryoMs 'thundermancer' $hood @(@{ test = $ALL; ramp = @('03050F', '080D23', '12162C', '1F233F', '30355B', '505682'); smooth = $true })
    Set-CryoSkin 'thundermancer' $head (Import-Weapon 'thunderbrand' 'cryomancer' 'cryomancer_thundermancer')
    Set-SkinYml 'cryomancer' 'thundermancer' 'Thundermancer' 'legendary' @('48,54,92', '22,27,56', '255,204,46') (Cryo-Visuals 'ELECTRIC_SPARK' 'ELECTRIC_SPARK' @('- particle: ELECTRIC_SPARK', '- particle: DUST', '  color: "#FFCC2E"', '- particle: DUST', '  color: "#8C97CC"', '- particle: CLOUD') 'ELECTRIC_SPARK' 'ELECTRIC_SPARK' 'WAX_OFF' 'storm: frost becomes lightning')
}

# ---- Lich King: dark steel hood with frost-glow runes; the mask is cold steel-blue with the T slit left dark, exactly
# like the masterskin's own mask (a glowing slit and a spiked crown were tried and dropped), the Awakened Lichblade.
if (Want 'lichking') {
    $tag = 'cryomancer_lichking'
    $hood = @{ '0E323E' = '0B1016'; '0F4E6E' = '151E27'; '334550' = '1D2630'; '457894' = '2B3845'; '2292D4' = '3F5263'
               '5DB7E4' = '5C7283'; '79BEFF' = '7E9AAA'; 'AFE8FF' = 'B2D3DC'
               'D55634' = '249396'; 'FF6934' = '55C7B6'; 'F4B147' = 'A9FCEA'; 'F0EC9E' = 'E4FFFE' }
    $mask = @(
        @{ test = { param($c) (Luma $c) -lt 15 }; ramp = @('04070A'); smooth = $false }   # the T slit stays near-black
        @{ test = $ALL; ramp = @('1A2733', '233645', '2D4658', '3A586C', '4A6D82', '5F8499'); smooth = $true })
    $head = New-CryoMs 'lichking' $hood $mask $null
    Remove-Item "$TX\item\skins\$tag\spike.png" -ErrorAction SilentlyContinue
    # the face: no face at all - swirling snowy air filling the hood (misty icy blues, white flakes), as if he IS the snow,
    # instead of the T-slit helm (user, 2026-12-04; a skull with eye sockets came first). The mask
    # faces sample one HALF face, mirrored: texture x10 (outer edge) .. x16 (next to the centre line), y12 (top) .. 23.
    $SK = @{ 'W' = 'FFFFFF'; 'H' = 'F4FBFB'; 'L' = 'DDEBEC'; 'C' = 'CFE3EA'; 'M' = 'B9CBD0'; 'B' = 'A6C6D4'; 'D' = '8EA3AC'; 'N' = '6F8FA0'; 'S' = '5E7480' }   # (hashtable keys ignore case)
    # snowy air: hood shadow at the top, misty icy blues lightening to the middle, dithered, white flakes drifting in it
    $skull = @('SNSDNDD', 'NDBDMBD', 'DBMWMBM', 'DMCMLCL', 'BMLCWLC', 'DCLLCLH', 'BMWCLHL', 'DCLHLCL', 'BMCLWLC', 'DBMCLCL', 'NDBMCWM', 'SNDBMCB')
    $mf = "$TX\item\skins\$tag\mask.png"; $mb = Open-Bmp $mf; $mo = New-Object Drawing.Bitmap $mb.Width, $mb.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $g = [Drawing.Graphics]::FromImage($mo); $g.DrawImage($mb, 0, 0, $mb.Width, $mb.Height); $g.Dispose(); $mb.Dispose()
    for ($r = 0; $r -lt 12; $r++) { for ($c = 0; $c -lt 7; $c++) { $mo.SetPixel(10 + $c, 12 + $r, (Hex $SK["$($skull[$r][$c])"])) } }
    $ms = New-Object IO.MemoryStream; $mo.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $mo.Dispose(); [IO.File]::WriteAllBytes($mf, $ms.ToArray())
    Set-CryoSkin 'lichking' $head (Import-Weapon 'awakened_lichblade' 'cryomancer' $tag)
    # NOTE: the designed outfit is winterbane_armor.ps1 - rerun it after this (the dyed colours below overwrite it)
    Set-SkinYml 'cryomancer' 'lichking' 'Winterbane' 'legendary' @('43,56,69', '21,30,39', '85,199,182') (Cryo-Visuals 'SOUL_FIRE_FLAME' 'SCULK_SOUL' @('- particle: SNOWFLAKE', '- particle: SOUL_FIRE_FLAME', '- particle: DUST', '  color: "#A9FCEA"', '- particle: DUST', '  color: "#2B3845"', '- particle: SOUL') 'SOUL' 'SOUL_FIRE_FLAME' 'SNOWFLAKE' 'Winterbane: frost with a soul-fire glow')
    Set-SkinLore 'cryomancer' 'lichking' "The Pyromancer leader who nearly wiped out the Cryo Clan alone. The Cryo Elder's stasis froze only his mind, on one thought: Kill All Cryomancers. His body still hunts them."
}

# ---- Frostbreaker (rare): his DEFAULT hood made snow-white with ice-cyan folds and dark ash-wood clasps, a deep
# frost mask, the Frost Axe, and every frost effect turned to snow
if (Want 'frostbreaker') {
    $tag = 'cryomancer_frostbreaker'
    # the Frost Axe's own colours: its ice blade (73EFE8 ADF3EF C9FBF8 DFFEFC, deepened to glacier teal for the folds)
    # for the hood, its sage-steel fittings (718F85 96AAA4 B9CBC5) for the trim. (The first pass - grey-blue hood with
    # brown-plum trim - was called repulsive; user, 2026-12-04.)
    $hood = @{ '10303F' = '2B7A8A'; '0F4F70' = '6FCFD3'; '1981B2' = 'ADF3EF'; '2B7CE2' = 'C9FBF8'; '379DD7' = 'DFFEFC'
               'ABA295' = '5E7A71'; 'ADA598' = '718F85'; 'E3CFAF' = '96AAA4'; 'E8D3B4' = 'B9CBC5' }
    $h = New-Tex 'item/cryomancer/mage_hood' $tag { param($b) Remap $b $hood @() } 'hood'
    $mk = New-Tex 'item/cryomancer/mage_mask' $tag { param($b) Remap $b @{} @(@{ test = $ALL; ramp = @('1A4654', '225A69', '2D7080', '3D8798', '549FAF', '73BAC6'); smooth = $true }) } 'mask'   # mid glacier teal (near-black read too dark; user)
    $head = New-Model 'cryomancer/cryomancerhead' 'cryomancer' $tag @{ 'item/cryomancer/mage_hood' = $h; 'item/cryomancer/mage_mask' = $mk } $null 'head'
    Set-CryoSkin 'frostbreaker' $head (Import-Weapon 'frostaxe' 'cryomancer' $tag)
    # NOTE: the designed outfit is frost_armor.ps1 - rerun it after this (the dyed colours below overwrite it)
    Set-SkinYml 'cryomancer' 'frostbreaker' 'Frostbreaker' 'rare' @('221,247,247', '108,147,160', '53,38,44') (Cryo-Visuals 'SNOWFLAKE' 'ITEM_SNOWBALL' @('- particle: SNOWFLAKE', '- particle: ITEM_SNOWBALL', '- particle: DUST', '  color: "#FFFFFF"', '- particle: DUST', '  color: "#73D8E0"', '- particle: CLOUD') 'SNOWFLAKE' 'SNOWFLAKE' 'WHITE_ASH' 'a blizzard: frost becomes driving snow')
}

# ================================================================== VOIDCRAWLER
# his face (nightcrawler.png, 173 painted shades): blue skin = hue 195-265, magenta hair = hue 265-20, greys = eyes,
# teeth, outlines. Each skin gives ramps for skin + hair, a glow for the bright eye greys.
function New-VoidSkin([string]$id, [string[]]$skinRamp, [string[]]$hairRamp, [string[]]$eyeRamp, [hashtable]$dash, [string]$weapon) {
    $tag = "voidcrawler_$id"
    $face = New-Tex 'item/nightcrawler/nightcrawler' $tag { param($b) Remap $b @{} @(
            @{ test = (Hue-Test 190 265); ramp = $skinRamp; smooth = $true }
            @{ test = (Hue-Test 265 25); ramp = $hairRamp; smooth = $true }
            @{ test = { param($c) $c.GetBrightness() -gt 0.55 }; ramp = $eyeRamp; smooth = $true }) } 'face'
    $head = New-Model 'voidcrawler/voidcrawlerhead' 'voidcrawler' $tag @{ 'item/nightcrawler/nightcrawler' = $face } $null 'head'
    $d = New-Tex 'item/nightcrawler/dash_anim' $tag { param($b) Remap $b $dash @() } 'dash'
    $dm = New-Model 'voidcrawler/dash' 'voidcrawler' $tag @{ 'item/nightcrawler/dash_anim' = $d } $null 'dash'
    Add-Case 'voidcrawler' 'head' $id $null $head
    Add-Case 'voidcrawler' 'item' $id $null (Import-Weapon $weapon 'voidcrawler' $tag)
    Add-Case 'voidcrawler' 'dash' $id $null $dm
}
# ---- Astral Crawler: ashen-violet skin, black hair burning crimson at the tips, red eyes - the Edge of the Astral Plane
if ($false -and (Want 'astral')) { # removed 2026-12-05 at the user's request; kept for reference
    New-VoidSkin 'astral' @('120D1C', '1F1730', '2E2246', '40305E', '574379', '715A96', '9078B4', 'B5A0D2') `
        @('0E0B12', '19131D', '2A1222', '430E2A', '5C1040', '8E1C3A') @('C83A3A', 'E45F5F', 'F1AAAA') `
        @{ '246082' = '8E1C3A'; '181E3B' = '3A1A3E'; '150F2B' = '1E1228' } 'edgeoftheastralplane'
    Set-SkinYml 'voidcrawler' 'astral' 'Astral Crawler' 'legendary' @('64,48,94', '19,14,26', '142,28,58') @"
ability_visuals: # a tear in the astral plane: the teleport boom is crimson and violet
  secondary:
    boom_visual:
      particle: REVERSE_PORTAL
"@
}
# ---- Requiem: ash-grey skin cooling to teal, hair of abyssal teal flame, ember-orange eyes - the Requiem of the Ninth Abyss
if (Want 'requiem') {
    New-VoidSkin 'requiem' @('121417', '1C2023', '282D31', '363E41', '465253', '5A6A68', '738983', '93AAA2') `
        @('011A26', '013846', '014C4F', '007464', '009779', '00C192', '00E6AE') @('CF1D00', 'FC6405', 'FF9F51') `
        @{ '246082' = '009779'; '181E3B' = '014C4F'; '150F2B' = '19121D' } 'requiem_of_hell'
    Set-SkinYml 'voidcrawler' 'requiem' 'Requiem' 'legendary' @('0,151,121', '25,18,29', '1,56,70') @"
ability_visuals: # the ninth abyss: the teleport boom is soul fire
  secondary:
    boom_visual:
      particle: SOUL_FIRE_FLAME
"@
}

# ================================================================== GREENHOOD: Dark Archer (Malcolm Merlyn)
# all-black hood (cool shadows, warm-grey lights so it isn't dead grey), dark brown hair/beard, a blood-red bow
if (Want 'darkarcher') {
    $tag = 'greenhood_darkarcher'
    $hood = @{ '2D7F89' = '141218'; '5EA343' = '1F1C24'; '7FBF60' = '2C2832'; 'C0EA70' = '3E3944'; 'E6FC81' = '554E58'
               '7D2100' = '24140F'; '8D3200' = '311B13'; 'AC5100' = '42261A'; 'CA7D00' = '573423'; 'A56900' = '4B2D1F'; 'B10C00' = '6A1414' }
    $h = New-Tex 'item/greenhood/greenhood' $tag { param($b) Remap $b $hood @() } 'hood'
    $head = New-Model 'greenhood/green_hood' 'greenhood' $tag @{ 'item/greenhood/greenhood' = $h } $null 'head'
    $bow = New-Tex 'item/greenhood/bow' $tag { param($b) Remap $b @{ '5EA343' = '5A1418'; '7FBF60' = '7A1C20'; 'C0EA70' = 'A0282A'; 'E6FC81' = 'C8403A' } @() } 'bow'
    $bm = @{}; foreach ($n in 'bow', 'bow_pulling_0', 'bow_pulling_1', 'bow_pulling_2') { $bm["greenhood/$n"] = New-Model "greenhood/$n" 'greenhood' $tag @{ 'item/greenhood/bow' = $bow } $null $n }
    Add-Case 'greenhood' 'head' 'darkarcher' $null $head
    Add-Case 'greenhood' 'item' 'darkarcher' $bm $null
    Set-SkinYml 'greenhood' 'darkarcher' 'Dark Archer' 'rare' @('30,28,36', '20,18,24', '30,28,36') @"
ability_visuals: # the bolt is black smoke with a blood-red core
  secondary:
    visuals:
      arm_visual:
        particles:
          - particle: SMOKE
            count: 1
          - particle: DUST
            color: "#A0282A"
            size: 0.9
      armed_visual:
        particles:
          - particle: SMOKE
            count: 2
            spread: 0.25
          - particle: DUST
            color: "#A0282A"
            size: 0.6
            spread: 0.15
      trail_visual:
        particles:
          - particle: SMOKE
            count: 1
          - particle: DUST
            color: "#1F1C24"
            size: 0.8
            spread: 0.05
          - particle: DUST
            color: "#A0282A"
            size: 0.5
            spread: 0.05
      hit_visual:
        particles:
          - particle: LARGE_SMOKE
            count: 1
            speed: 0.05
          - particle: DUST
            color: "#A0282A"
            size: 1.0
"@
}

# ================================================================== BUG: Void Knight
# the white shell turns to void (black with a faint violet sheen, shading kept), the black eyes turn to white light
if (Want 'voidknight') {
    $tag = 'bug_voidknight'
    $VOID = @('09080D', '121019', '1B1826', '262236', '332D48', '48406A')
    $mask = New-Tex 'item/bug/hollow' $tag { param($b) Remap $b @{} @(
            @{ test = { param($c) $c.GetBrightness() -ge 0.4 }; ramp = $VOID; smooth = $true }
            @{ test = $ALL; ramp = @('B8B0DC', 'E6E1F6', 'FFFFFF'); smooth = $true; invert = $true }) } 'hollow'
    $head = New-Model 'bug/hollowhelmet' 'bug' $tag @{ 'item/bug/hollow' = $mask } $null 'head'
    $nail = New-Tex 'item/bug/hollow_nail' $tag { param($b) Remap $b @{} @(@{ test = $ALL; ramp = @('08070C', '14121C', '221E30', '383250', '5A5280', '9088BC'); smooth = $true }) } 'nail'
    $nm = New-Model 'bug/hollow_nail' 'bug' $tag @{ 'item/bug/hollow_nail' = $nail } $null 'nail'
    $dash = New-Tex 'item/bug/bug_dash' $tag { param($b) Remap $b @{ '978A83' = '332D48'; '71706A' = '1B1826'; '676963' = '121019' } @() } 'dash'
    $dm = New-Model 'bug/bug_dash' 'bug' $tag @{ 'item/bug/bug_dash' = $dash } $null 'dash'
    $sp = New-Tex 'item/bug/venge' $tag { param($b) Remap $b @{} @(
            @{ test = { param($c) $c.GetBrightness() -ge 0.4 }; ramp = @('0E0C14', '1A1724', '2A2538', '3E3852'); smooth = $true }
            @{ test = $ALL; ramp = @('EDE8FF'); smooth = $false }) } 'venge'
    $vm = New-Model 'bug/venge' 'bug' $tag @{ 'item/bug/venge' = $sp } $null 'venge'
    Add-Case 'bug' 'head' 'voidknight' $null $head
    Add-Case 'bug' 'item' 'voidknight' $null $nm
    Add-Case 'bug' 'dash' 'voidknight' $null $dm
    Add-Case 'bug' 'spirit' 'voidknight' $null $vm
    $vd = @'
- particle: DUST
  color: "#09080D"
  speed: 1.0
- particle: DUST
  color: "#332D48"
  speed: 1.0
- particle: SQUID_INK
  speed: 1.0
- particle: LARGE_SMOKE
  speed: 1.0
'@
    $vw = @'
- particle: DUST
  color: "#09080D"
  spread: 1.0
  speed: 1.0
- particle: DUST
  color: "#332D48"
  spread: 1.0
  speed: 1.0
- particle: SQUID_INK
  spread: 1.0
  speed: 1.0
'@
    $ind = { param($t, $n) ($t -split "`r?`n" | ? { $_ } | % { (' ' * $n) + $_ }) -join "`n" }
    Set-SkinYml 'bug' 'voidknight' 'Void Knight' 'legendary' @('18,16,25', '9,8,13', '18,16,25') @"
ability_visuals: # the void: every soul effect is black ink and shade
  secondary:
    forms:
      up:
        visuals:
          cone_visual:
            particles:
$(& $ind $vd 12)
      down:
        shockwave:
          visuals:
            wave_visual:
              particles:
$(& $ind $vw 14)
  smash:
    visuals:
      aura_visual:
        particle: SQUID_INK
"@
}

# ================================================================== MR MONSTER: Sully
# turquoise fur (indigo shadows, mint-cyan lights) with violet spots, ivory horns, blue eyes
if (Want 'sully') {
    $tag = 'mrmonster_sully'
    $FUR = @{ '5F182C' = '14304F'; '751436' = '173F63'; 'A12E58' = '1A5C85'; '9E3C56' = '24668F'; 'B33A59' = '22769E'
              'D04D71' = '2B93B9'; 'DD587E' = '36A8C8'; 'ED6689' = '4CBED6'; 'F26D97' = '6CD2E0'
              '53101F' = '15304E'; '6D172E' = '1A4A74'; '831C39' = '1F5F8C'; '9B2246' = '2A79A6' }
    $SPOT = @{ '5F182C' = '2A1745'; '751436' = '33195A'; 'A12E58' = '47227A'; '9E3C56' = '4E2B80'; 'B33A59' = '58308E'
               'D04D71' = '6A3CA6'; 'DD587E' = '7A48B6'; 'ED6689' = '8C58C4'; 'F26D97' = '9E6BD0'
               '53101F' = '2A1745'; '6D172E' = '3A1D66'; '831C39' = '4A247E'; '9B2246' = '5C2F94' }
    $REST = @{ '5F4B42' = '6E5A48'; '5F4C43' = '6E5A48'; '796B60' = '947D63'; '9B8D84' = 'B9A486'; 'B09F96' = 'CDBB98'; 'DCCFBD' = 'EDE2C2'; '318BA1' = '3F7BD9' }
    # spots: blobs of radius 1.2-2.3 at fixed spots per texture; face texture (unwrap2) keeps its middle clear
    $spots = @{
        'carpet_green_unwrap1' = @(@(4, 6, 1.8), @(10, 14, 2.2), @(3, 22, 1.6), @(13, 25, 1.9), @(24, 4, 1.4), @(19, 17, 1.6))
        'carpet_green_unwrap2' = @(@(5, 4, 1.6), @(26, 5, 1.8), @(15, 2, 1.4), @(4, 26, 1.7), @(27, 25, 1.5))
        'carpet_green_unwrap3' = @(@(6, 8, 2.2), @(17, 5, 1.8), @(25, 13, 2.0), @(9, 19, 1.9), @(20, 23, 2.3), @(28, 28, 1.6), @(3, 28, 1.5), @(14, 13, 1.4))
        'carpet_green_unwrap4' = @(@(5, 5, 1.8), @(16, 9, 2.1), @(26, 6, 1.6), @(8, 18, 1.7), @(22, 20, 2.0), @(14, 27, 1.6))
        'carpet_green_unwrap5' = @(@(6, 6, 2.0), @(18, 10, 2.2), @(27, 4, 1.5), @(10, 22, 1.9), @(24, 24, 1.8))
        'sullyhand' = @(@(5, 5, 2.0), @(17, 7, 2.3), @(27, 14, 1.8), @(8, 18, 2.1), @(21, 24, 2.0), @(12, 28, 1.6), @(29, 29, 1.4))
    }
    $paint = {
        param($b, $name)
        $sp = $spots[$name]
        for ($y = 0; $y -lt $b.Height; $y++) { for ($x = 0; $x -lt $b.Width; $x++) {
            $c = $b.GetPixel($x, $y); if ($c.A -eq 0) { continue }; $k = Key $c
            $inSpot = $false
            foreach ($s in $sp) { $dx = $x + 0.5 - $s[0]; $dy = $y + 0.5 - $s[1]; $wob = 0.35 * [Math]::Sin($x * 1.7 + $y * 2.3); if ($dx * $dx + $dy * $dy * 1.15 -le ($s[2] + $wob) * ($s[2] + $wob)) { $inSpot = $true; break } }
            $n = if ($inSpot -and $SPOT.ContainsKey($k)) { $SPOT[$k] } elseif ($FUR.ContainsKey($k)) { $FUR[$k] } elseif ($REST.ContainsKey($k)) { $REST[$k] } else { $null }
            if ($n) { $h = Hex $n; $b.SetPixel($x, $y, [Drawing.Color]::FromArgb($c.A, $h.R, $h.G, $h.B)) }
        } }
        $b
    }
    $tex = @{}
    foreach ($n in 'carpet_green_unwrap1', 'carpet_green_unwrap2', 'carpet_green_unwrap3', 'carpet_green_unwrap4', 'carpet_green_unwrap5', 'sullyhand') {
        $nn = $n; $tex["item/mrmonster/$n"] = New-Tex "item/mrmonster/$n" $tag { param($b) & $paint $b $nn } ($n -replace 'carpet_green_', 'fur_')
    }
    $head = New-Model 'mrmonster/monsterhead' 'mrmonster' $tag $tex $null 'head'
    $fist = New-Model 'mrmonster/monsterfist' 'mrmonster' $tag $tex $null 'fist'
    Add-Case 'mrmonster' 'head' 'sully' $null $head
    Add-Case 'mrmonster' 'item' 'sully' $null $fist
    Set-SkinYml 'mrmonster' 'sully' 'Sulky' 'rare' @('43,147,185', '88,48,142', '43,147,185') $null
}

# ================================================================== CAKE MONSTER: Birthday
# strawberry icing poured over his chocolate rim, dripping down over the brown and into his mouth, rainbow sprinkles;
# the rolling pin iced and sprinkled the same way
if ($false -and (Want 'birthday')) {   # REMOVED 2026-12-05 (user: looked bad) - kept only for reference, never rebuild
    $tag = 'cakemonster_birthday'
    $ICE = @('C24A7A', 'E874A2', 'F9A6C6', 'FFD6E6')   # shadow, mid, light, highlight
    $SPR = @('FFE14D', '59C7F2', '7EE07A', 'FF6B5A', 'B98CFF', 'FFFFFF')
    $BROWN = @('712700', '863800', '914700', 'A65609', 'D77C30')
    $face = New-Tex 'item/cake_munster/cake_munster' $tag {
        param($b)
        $W = $b.Width; $H = $b.Height
        $iced = New-Object 'bool[,]' $W, $H; $kind = New-Object 'int[,]' $W, $H   # 1 = icing, 2 = drip
        $drips = @{ 1 = 5; 4 = 3; 6 = 6; 9 = 2; 11 = 4; 14 = 7; 17 = 3; 19 = 5; 21 = 4 }   # column -> extra length
        for ($x = 0; $x -lt 23; $x++) {
            $y0 = -1; for ($y = 0; $y -lt $H; $y++) { if ($BROWN -contains (Key $b.GetPixel($x, $y))) { $y0 = $y; break } }
            if ($y0 -lt 0) { continue }
            $th = 2 + [int](([Math]::Sin($x * 1.3) + 1) * 0.75)   # 2-3 thick, wavy
            for ($y = $y0; $y -lt [Math]::Min($H, $y0 + $th); $y++) { $c = $b.GetPixel($x, $y); if ($c.A -gt 0) { $iced[$x, $y] = $true; $kind[$x, $y] = 1 } }
            if ($drips.ContainsKey($x)) {
                for ($y = $y0 + $th; $y -lt [Math]::Min($H, $y0 + $th + $drips[$x]); $y++) {
                    $k = Key $b.GetPixel($x, $y); if ($b.GetPixel($x, $y).A -eq 0 -or $k -in @('A6BCC3', 'E1E5E4', '32445D')) { break }
                    $iced[$x, $y] = $true; $kind[$x, $y] = 2
                }
            }
        }
        for ($y = 0; $y -lt $H; $y++) { for ($x = 0; $x -lt $W; $x++) {
            if (-not $iced[$x, $y]) { continue }
            $above = $y -gt 0 -and $iced[$x, ($y - 1)]; $below = $y + 1 -lt $H -and $iced[$x, ($y + 1)]
            $right = $x + 1 -lt $W -and $iced[($x + 1), $y]
            $i = if (-not $above) { 3 } elseif (-not $below) { 0 } elseif ($kind[$x, $y] -eq 2) { if (-not $right) { 0 } else { 1 } } elseif ((($x + $y) % 5) -eq 0) { 1 } else { 2 }
            $b.SetPixel($x, $y, (Hex $ICE[$i]))
        } }
        # sprinkles on the icing band (not the drips): every few columns, never touching
        $n = 0; $last = -9
        for ($x = 1; $x -lt 22; $x++) {
            if ($x - $last -lt 3) { continue }
            for ($y = 0; $y -lt $H; $y++) { if ($kind[$x, $y] -eq 1 -and $y -gt 0 -and $iced[$x, ($y - 1)]) { $b.SetPixel($x, $y, (Hex $SPR[$n % $SPR.Count])); $n++; $last = $x; break } }
        }
        $b
    } 'face'
    $head = New-Model 'cakemonster/cakehead' 'cakemonster' $tag @{ 'item/cake_munster/cake_munster' = $face } $null 'head'
    # rolling pin: both barrel strips (px 13-31 x 0-13 and 0-17 x 16-29) iced over most of their circumference
    # (wood shows through a wavy band), sprinkled; the handles and end grain stay wood
    $pin = New-Tex 'item/cake_munster/rolling_pin' $tag {
        param($b)
        $strips = @(@(13, 31, 0, 13), @(0, 17, 16, 29))
        $ls = @(); foreach ($s in $strips) { for ($y = $s[2]; $y -le $s[3]; $y++) { for ($x = $s[0]; $x -le $s[1]; $x++) { $c = $b.GetPixel($x, $y); if ($c.A) { $ls += Luma $c } } } }
        $lo = ($ls | measure -Min).Minimum; $hi = ($ls | measure -Max).Maximum
        $si = 0
        foreach ($s in $strips) {
            $hgt = $s[3] - $s[2] + 1
            for ($x = $s[0]; $x -le $s[1]; $x++) {
                $edge = $s[2] + [int]($hgt * 0.72 + 1.6 * [Math]::Sin(($x - $s[0]) * 0.9) + $(if (($x % 4) -eq 1) { 2 } else { 0 }))   # wavy lower edge + drips
                for ($y = $s[2]; $y -le [Math]::Min($s[3], $edge); $y++) {
                    $c = $b.GetPixel($x, $y); if ($c.A -eq 0) { continue }
                    $t = ((Luma $c) - $lo) / [Math]::Max(1, $hi - $lo)
                    $i = if ($y -eq $edge -or $y -eq $s[3]) { 0 } elseif ($y -eq $s[2]) { 2 } else { [int][Math]::Min(3, [Math]::Floor($t * 3 + 0.8)) }
                    $b.SetPixel($x, $y, (Hex $ICE[$i]))
                }
            }
            # sprinkles: a loose grid, jittered
            for ($y = $s[2] + 1; $y -lt $s[2] + $hgt * 0.65; $y += 3) {
                for ($x = $s[0] + 1 + ([int][Math]::Floor($y / 3) % 2) * 2; $x -lt $s[1]; $x += 4) {
                    $b.SetPixel($x, $y, (Hex $SPR[$si % $SPR.Count])); $si++
                }
            }
        }
        $b
    } 'rolling_pin'
    $pm = New-Model 'cakemonster/rollingpin' 'cakemonster' $tag @{ 'item/cake_munster/rolling_pin' = $pin } $null 'rollingpin'
    $dash = New-Tex 'item/cake_munster/cake_dash_anim' $tag { param($b) Remap $b @{ '712700' = 'C24A7A'; '7E3206' = 'E874A2'; 'D77C30' = 'FFD6E6' } @() } 'dash'
    $dm = New-Model 'cakemonster/dash' 'cakemonster' $tag @{ 'item/cake_munster/cake_dash_anim' = $dash } $null 'dash'
    Add-Case 'cakemonster' 'head' 'birthday' $null $head
    Add-Case 'cakemonster' 'item' 'birthday' $null $pm
    Add-Case 'cakemonster' 'dash' 'birthday' $null $dm
    Add-Case 'cakemonster' 'cake' 'birthday' $null $null
    Add-Case 'cakemonster' 'tnt' 'birthday' $null $null
    Set-SkinYml 'cakemonster' 'birthday' 'Birthday Monster' 'rare' @('249,166,198', '113,39,0', '249,166,198') $null
}

# ================================================================== BOSS MODE PACK HEADS
# ---- Krillin (Karakot): the boss-pack head, Karakot's fist. Placement = the boss pack's, with the same x1.1 / +2 z
# adjustment this pack gave Goku over the boss original. No Super Saiyan form: the ult keeps the bald head and gold ki.
if (Want 'krillin') {
    $tag = 'karakot_krillin'
    $head = Import-Boss 'netherrack' 'karakot' $tag 'head' ([pscustomobject]@{ translation = @(0, -1.67, 1); scale = @(0.76, 0.76, 1.1) })
    foreach ($p in 'head', 'item', 'ki', 'kame', 'kametrail') {
        $mm = if ($p -eq 'head') { $head } else { $null }
        Add-Case 'karakot' $p 'krillin' $null $mm
        Add-Case 'karakot' $p 'ult_krillin' $null $mm 'ult'
    }
    $armor = @('240,122,34', '240,122,34', '36,58,128')   # orange gi, navy boots
    Set-SkinYml 'karakot' 'krillin' 'Krilling' 'rare' $armor $null
    Set-HiddenSkinYml 'karakot' 'ult_krillin' $armor "Krillin has no Super Saiyan form: same look, the ult's gold ki"
}

# ---- Tin Patriot (Tinman): boss-pack helmet (same rig as Superior Tinman, same placement); the masterskin
# Bulkbuster gun recoloured red / white / blue - reds -> Patriot blues, oranges -> Patriot reds, gold -> white, by shade.
if (Want 'tinpatriot') {
    $tag = 'tinman_tinpatriot'
    $head = Import-Boss 'lapis_block' 'tinman' $tag 'head' $null -KeepTexture
    $gun = New-Tex 'item/tinman/bulkbuster_gun' $tag { param($b) Remap $b @{
            '380707' = '000A3E'; '7F1800' = '000E61'; '811B00' = '000E61'; '9F0000' = '003C85'; 'A20000' = '003C85'; 'B20800' = '0062B2'; 'B50900' = '0062B2'
            'A34E00' = 'A00C16'; 'A45100' = 'A00C16'; 'C33700' = 'BC0F1A'; 'C63B00' = 'DB111E'
            'DFCF00' = 'E2E2E2'; 'E0D700' = 'FFFFFF' } @() } 'gun'
    $gm = New-Model 'tinman/mstinmangun' 'tinman' $tag @{ 'item/tinman/bulkbuster_gun' = $gun } $null 'gun'
    Add-Case 'tinman' 'head' 'tinpatriot' $null $head
    Add-Case 'tinman' 'item' 'tinpatriot' $null $gm
    # Rocket Punch / missiles: the masterskin rocket (rocket_punch_ms, red + gold) -> Patriot blue body, white trim,
    # the dark-bronze trim shade as a red accent
    $rk = New-Tex 'item/tinman/rocket_punch_ms' $tag { param($b) Remap $b @{
            '931616' = '003C85'; 'B01B1B' = '0062B2'; 'C51E1E' = '0076C8'; 'DC2121' = '008CD1'
            'FFD53D' = 'FFFFFF'; 'E2A116' = 'D5D5D5'; '904700' = 'BC0F1A' } @() } 'rocket'
    $rm = New-Model 'tinman/tinpunchms' 'tinman' $tag @{ 'item/tinman/rocket_punch_ms' = $rk } $null 'rocket'
    Add-Case 'tinman' 'punch' 'tinpatriot' $null $rm
    foreach ($p in 'laser', 'overload') { Add-Case 'tinman' $p 'tinpatriot' $null $null }
    Set-SkinYml 'tinman' 'tinpatriot' 'Tin Patriot' 'legendary' @('0,60,133', '188,15,26', '0,60,133') $null
}

# ---- Void Husk (VoidCrawler, id zombievoid; full lore Heroes\lore\voidcrawler_zombievoid.md): rotting indigo boss-pack head (boss placement), shirtless (indigo skin), black pants
# and boots. The Creation Splitter's crimson blade/flames become his void indigo, shade for shade; its violet-black
# grip trim becomes his dried-maroon; the green gems his lavender-grey; the navy hilt stays.
if (Want 'zombievoid') {
    $tag = 'voidcrawler_zombievoid'
    $head = Import-Boss 'granite_wall' 'voidcrawler' $tag 'head' $null
    $sw = Import-Weapon 'creationsplitter' 'voidcrawler' $tag
    $null = New-Tex "item/skins/$tag/w_creationsplitter" $tag { param($b) Remap $b @{
            '370505' = '0E082D'; '430606' = '120B31'; '500F23' = '191237'; '700C0C' = '1D163F'; '970515' = '231C4F'; 'B8082D' = '2D2664'
            'D31648' = '3A3379'; 'DC3C68' = '4B4592'; 'FF4576' = '5852A2'; 'E35981' = '5E58A8'; 'FF618C' = '6C66B4'; 'E97095' = '706AB7'
            'FF779D' = '7D78C1'; 'FF7FA4' = '837EC5'; 'FF88AB' = '8A85CA'; 'FF95B6' = '9590D1'; 'FF9FBE' = '9E9AD6'; 'FFC7DF' = 'C2BFE6'; 'FFE2EE' = 'DEDCF3'
            '13081B' = '120518'; '120F1B' = '150D14'; '170E1D' = '1A0D10'; '1A161D' = '1C0C13'; '211C31' = '221013'; '271533' = '2A1218'
            '2D1E38' = '2F1A1C'; '332936' = '3A1E22'; '49384A' = '4E2A2E'
            '212B28' = '1E1B3E'; '3E4F4A' = '434162'; '4C605A' = '55537A'; '718F85' = '7E7CA0'; 'B9CBC5' = 'BAB9B8' } @() } 'w_creationsplitter'
    $null = New-Tex "item/skins/$tag/w_flame_of_darkness" $tag { param($b) Remap $b @{
            'B8082D' = '5A54A3'; 'B5092D' = '56509E'; 'B20A2D' = '524C99'; 'B2092D' = '524C99' } @() } 'w_flame_of_darkness'
    Add-Case 'voidcrawler' 'head' 'zombievoid' $null $head
    Add-Case 'voidcrawler' 'item' 'zombievoid' $null $sw
    Add-Case 'voidcrawler' 'dash' 'zombievoid' $null $null
    Set-SkinYml 'voidcrawler' 'zombievoid' 'Void Husk' 'legendary' @('41,37,76', '18,16,20', '18,16,20') $null
    Set-SkinLore 'voidcrawler' 'zombievoid' "An ancient cursed entity was sealed in this blade, out of reach of all but a dimension hopper. Void absorbs every weapon he wields. This one absorbed him, and left a husk."
}

foreach ($fn in $items.Keys) { [IO.File]::WriteAllText("$A\items\$fn", ($items[$fn] | ConvertTo-Json -Depth 100), $enc) }
'done'
