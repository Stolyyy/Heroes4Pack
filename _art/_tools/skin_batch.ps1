param([string]$Pack, [string]$Majestica, [string[]]$Yml, [string[]]$Only)
# Batch skin maker (Dec 2026). Every skin in $SKINS is made the same way:
#  * every item case the hero has for its default skin (<key>_<x>_default, in any items/*.json, nested select/condition
#    cases included) is cloned to <key>_<x>_<skin>, with every model it points at cloned and RECOLOURED by the skin's
#    rules (models flattened to stand alone: models/<dir>/skins/<skin>/<name>.json; textures copied to the same atlas
#    root: textures/<item|block>/skins/<key>_<skin>/...);
#  * optional overrides: a different base head model, a Blades of Majestica weapon (imported, optionally recoloured);
#  * the skin block goes into both hero ymls ($Yml = the plugin folder + the source resources folder), with the
#    default skin's hand: block copied over (trident/bow/crossbow heroes need it) and any ability_visuals.
# Recolour rules: per pixel, the FIRST rule that matches (hue range h=lo,hi wrapping past 360; sat range s; light range
# l) applies: hue (absolute) or dh (shift), sat (x), setSat, light (+), lmul (x), invert (l -> 1-l).
Add-Type -AssemblyName System.Drawing
$ErrorActionPreference = 'Stop'
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets"

# ------------------------------------------------------------------ colour
function ConvertTo-Rgb([double]$h, [double]$s, [double]$l) {
    $h = (($h % 360) + 360) % 360; $s = [Math]::Max([double]0, [Math]::Min([double]1, $s)); $l = [Math]::Max([double]0, [Math]::Min([double]1, $l))
    $ch = (1 - [Math]::Abs(2 * $l - 1)) * $s; $xx = $ch * (1 - [Math]::Abs((($h / 60) % 2) - 1)); $m = $l - $ch / 2
    $sec = [int][Math]::Floor($h / 60)
    $rgb = if ($sec -eq 0) { @($ch, $xx, 0) } elseif ($sec -eq 1) { @($xx, $ch, 0) } elseif ($sec -eq 2) { @(0, $ch, $xx) } elseif ($sec -eq 3) { @(0, $xx, $ch) } elseif ($sec -eq 4) { @($xx, 0, $ch) } else { @($ch, 0, $xx) }
    @([int][Math]::Max(0, [Math]::Min(255, [Math]::Round(($rgb[0] + $m) * 255))), [int][Math]::Max(0, [Math]::Min(255, [Math]::Round(($rgb[1] + $m) * 255))), [int][Math]::Max(0, [Math]::Min(255, [Math]::Round(($rgb[2] + $m) * 255))))
}
function Test-Range($v, $r) { if ($null -eq $r) { return $true }; if ($r[0] -le $r[1]) { return $v -ge $r[0] -and $v -le $r[1] }; return $v -ge $r[0] -or $v -le $r[1] }
function Convert-Pixel([Drawing.Color]$c, $rules) {
    if ($c.A -eq 0) { return $c }
    $h = [double]$c.GetHue(); $s = [double]$c.GetSaturation(); $l = [double]$c.GetBrightness()
    foreach ($r in $rules) {
        if (-not (Test-Range $h $r.h)) { continue }
        if (-not (Test-Range $s $(if ($r.s) { $r.s } else { @(0, 1) }))) { continue }
        if (-not (Test-Range $l $(if ($r.l) { $r.l } else { @(0, 1) }))) { continue }
        if ($r.h -and -not $r.s -and $s -lt 0.12) { continue }   # a hue rule never touches greys unless it says so
        if ($null -ne $r.hue) { $h = $r.hue + $(if ($r.keep) { ($h - $r.keep) } else { 0 }) }
        if ($null -ne $r.dh) { $h += $r.dh }
        if ($null -ne $r.setSat) { $s = $r.setSat }
        if ($null -ne $r.sat) { $s *= $r.sat }
        if ($r.invert) { $l = 1 - $l }
        if ($null -ne $r.lmul) { $l *= $r.lmul }
        if ($null -ne $r.light) { $l += $r.light }
        $rgb = ConvertTo-Rgb $h $s $l
        return [Drawing.Color]::FromArgb($c.A, $rgb[0], $rgb[1], $rgb[2])
    }
    return $c
}

# ------------------------------------------------------------------ textures / models
function Split-Ref([string]$ref) { if ($ref.Contains(':')) { $i = $ref.IndexOf(':'); return @($ref.Substring(0, $i), $ref.Substring($i + 1)) }; @('minecraft', $ref) }
$texDone = @{}
function Convert-Texture([string]$ref, $rules, [string]$tag, [double]$stars = 0) {
    if ($ref.StartsWith('#')) { return $ref }
    $ns, $p = Split-Ref $ref
    $key = "$tag|$ns|$p"; if ($texDone.ContainsKey($key)) { return $texDone[$key] }
    $src = "$A\$ns\textures\$($p.Replace('/', '\')).png"
    if ($ns -ne 'minecraft' -or -not (Test-Path $src)) { $texDone[$key] = $ref; return $ref }   # vanilla / other namespace: leave it
    $root = $p.Split('/')[0]; $rest = $p.Substring($root.Length + 1).Replace('/', '_')
    $newP = "$root/skins/$tag/$rest"; $dst = "$A\minecraft\textures\$($newP.Replace('/', '\')).png"
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    $bmp = [Drawing.Bitmap]::FromFile($src); $out = New-Object Drawing.Bitmap $bmp.Width, $bmp.Height, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
    $cache = @{}
    for ($y = 0; $y -lt $bmp.Height; $y++) { for ($x = 0; $x -lt $bmp.Width; $x++) {
        $c = $bmp.GetPixel($x, $y); $argb = $c.ToArgb()
        if (-not $cache.ContainsKey($argb)) { $cache[$argb] = Convert-Pixel $c $rules }
        $n = $cache[$argb]
        if ($stars -gt 0 -and $n.A -gt 0 -and $n.GetBrightness() -lt 0.4) {   # a starfield: a few fixed sparkles on the dark parts
            $hsh = (($x * 73856093) -bxor ($y * 19349663) -bxor ($p.Length * 83492791)) -band 0x7FFFFFFF
            if (($hsh % 1000) / 1000.0 -lt $stars) { $n = if ($hsh % 3 -eq 0) { [Drawing.Color]::FromArgb($n.A, 255, 246, 216) } else { [Drawing.Color]::FromArgb($n.A, 214, 190, 255) } }
        }
        $out.SetPixel($x, $y, $n)
    } }
    $bmp.Dispose()
    $ms = New-Object IO.MemoryStream; $out.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $out.Dispose(); [IO.File]::WriteAllBytes($dst, $ms.ToArray())
    if (Test-Path "$src.mcmeta") { Copy-Item "$src.mcmeta" "$dst.mcmeta" -Force }
    $texDone[$key] = $newP; return $newP
}
function Read-Model([string]$ref) {
    $ns, $p = Split-Ref $ref; $f = "$A\$ns\models\$($p.Replace('/', '\')).json"
    if (-not (Test-Path $f)) { return $null }
    Get-Content $f -Raw | ConvertFrom-Json
}
$modelDone = @{}
function Convert-Model([string]$ref, $rules, [string]$tag, [double]$stars = 0) {
    $key = "$tag|$ref"; if ($modelDone.ContainsKey($key)) { return $modelDone[$key] }
    $ns, $p = Split-Ref $ref
    $m = Read-Model $ref
    if ($ns -ne 'minecraft' -or -not $m) { $modelDone[$key] = $ref; return $ref }
    # flatten the parent chain (custom parents only; vanilla generated/handheld stay as parents)
    $textures = [ordered]@{}; $elements = $null; $display = $null; $parentKeep = $null; $extra = [ordered]@{}
    $chain = @($m); $cur = $m
    while ($cur.parent) {
        $par = "$($cur.parent)"
        if ($par -match 'builtin|item/generated|item/handheld' -or -not (Read-Model $par)) { $parentKeep = $par; break }
        $cur = Read-Model $par; $chain += $cur
    }
    for ($i = $chain.Count - 1; $i -ge 0; $i--) {
        $c = $chain[$i]
        if ($c.textures) { foreach ($t in $c.textures.PSObject.Properties) { $textures[$t.Name] = "$($t.Value)" } }
        if ($c.elements) { $elements = $c.elements }
        if ($c.display) { $display = $c.display }
        foreach ($k in 'gui_light', 'ambientocclusion', 'texture_size') { if ($c.PSObject.Properties.Name -contains $k) { $extra[$k] = $c.$k } }
    }
    foreach ($k in @($textures.Keys)) { $textures[$k] = Convert-Texture $textures[$k] $rules $tag $stars }
    $o = [ordered]@{}
    if ($parentKeep) { $o.parent = $parentKeep }
    foreach ($k in $extra.Keys) { $o[$k] = $extra[$k] }
    $o.textures = $textures
    if ($elements) { $o.elements = $elements }
    if ($display) { $o.display = $display }
    $dir = Split-Path $p.Replace('/', '\') -Parent; $name = Split-Path $p.Replace('/', '\') -Leaf
    $newP = (($dir, 'skins', $tag, $name) -join '/').Replace('\', '/').TrimStart('/')
    $dst = "$A\minecraft\models\$($newP.Replace('/', '\')).json"
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    [IO.File]::WriteAllText($dst, ($o | ConvertTo-Json -Depth 40 -Compress), $enc)
    $modelDone[$key] = $newP; return $newP
}
function Import-Weapon([string]$name, $rules, [string]$folder, [string]$tag) {
    $src = Get-Content "$Majestica\assets\minecraft\models\item\$name.json" -Raw | ConvertFrom-Json
    foreach ($t in @($src.textures.PSObject.Properties)) {
        $ns, $p = Split-Ref "$($t.Value)"
        $file = "$Majestica\assets\$ns\textures\$($p.Replace('/', '\')).png"
        $dstP = "item/$folder/skins/$tag/" + (Split-Path $p.Replace('/', '\') -Leaf)
        $dst = "$A\minecraft\textures\$($dstP.Replace('/', '\')).png"
        New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
        Copy-Item $file $dst -Force; if (Test-Path "$file.mcmeta") { Copy-Item "$file.mcmeta" "$dst.mcmeta" -Force }
        $src.textures.($t.Name) = $dstP
    }
    $mref = "$folder/skins/$tag/$name"
    $dst = "$A\minecraft\models\$($mref.Replace('/', '\')).json"
    New-Item -ItemType Directory -Force (Split-Path $dst) | Out-Null
    [IO.File]::WriteAllText($dst, ($src | ConvertTo-Json -Depth 40 -Compress), $enc)
    if ($rules) { $done = Convert-Model $mref $rules "$tag-w"; return $done }   # recoloured copy of the imported one
    $mref
}

# ------------------------------------------------------------------ item cases
$itemFiles = @{}
foreach ($f in Get-ChildItem "$A\minecraft\items" -Filter *.json) {
    $j = Get-Content $f.FullName -Raw | ConvertFrom-Json
    if ($j.model.cases) { $itemFiles[$f.Name] = $j }
}
function Copy-Walk($node, $rules, [string]$tag, [double]$stars) {   # deep copy, every model ref recoloured
    if ($null -eq $node) { return $null }
    if ($node -is [System.Array]) { return , @($node | % { Copy-Walk $_ $rules $tag $stars }) }
    if ($node -is [PSCustomObject]) {
        $o = [ordered]@{}
        foreach ($pr in $node.PSObject.Properties) {
            if ($pr.Name -eq 'model' -and $pr.Value -is [string]) { $o.model = Convert-Model $pr.Value $rules $tag $stars }
            else { $o[$pr.Name] = Copy-Walk $pr.Value $rules $tag $stars }
        }
        return [PSCustomObject]$o
    }
    return $node
}
function Set-Override($node, [string]$model) {   # point every model ref in a (copied) case at $model
    if ($node -is [System.Array]) { foreach ($x in $node) { Set-Override $x $model }; return }
    if ($node -is [PSCustomObject]) {
        foreach ($pr in $node.PSObject.Properties) {
            if ($pr.Name -eq 'model' -and $pr.Value -is [string]) { $node.model = $model } else { Set-Override $pr.Value $model }
        }
    }
}
function Add-SkinCases($s) {
    $key = $s.key; $id = $s.id; $tag = "$key`_$id"; $made = @()
    foreach ($fn in @($itemFiles.Keys)) {
        $j = $itemFiles[$fn]; $new = @()
        foreach ($c in $j.model.cases) {
            $whens = @($c.when) | % { "$_" }
            $mine = @($whens | ? { $_ -match "^$([regex]::Escape($key))_(.+)_default$" })
            if (-not $mine.Count) { continue }
            $part = [regex]::Match($mine[0], "^$([regex]::Escape($key))_(.+)_default$").Groups[1].Value
            $newWhen = @($mine | % { $_ -replace '_default$', "_$id" })
            $override = if ($s.models -and $s.models.ContainsKey($part)) { $s.models[$part] } else { $null }
            $copy = Copy-Walk $c.model $s.rules $tag $(if ($s.stars -and $part -eq 'head') { $s.stars } else { 0 })
            if ($override) { Set-Override $copy $override }
            $new += [PSCustomObject]([ordered]@{ when = $(if ($newWhen.Count -eq 1) { $newWhen[0] } else { $newWhen }); model = $copy })
            $made += "${fn}:$($newWhen -join ',')"
        }
        foreach ($x in @($s.cross)) {   # another hero's model this hero borrows by its own skin id
            if (-not $x -or $x.file -ne $fn) { continue }
            $c = $j.model.cases | ? { (@($_.when) -join ',') -eq $x.from } | select -first 1
            if ($c) { $new += [PSCustomObject]([ordered]@{ when = $x.to; model = (Copy-Walk $c.model $s.rules $tag 0) }); $made += "${fn}:$($x.to)" }
        }
        if ($new.Count) {
            $newWhens = @($new | % { @($_.when) } | % { "$_" })
            $keep = @($j.model.cases | ? { -not (@(@($_.when) | % { "$_" }) | ? { $newWhens -contains $_ }) })   # rerun-safe
            $j.model.cases = @($keep) + @($new)
        }
    }
    $made
}

# ------------------------------------------------------------------ ymls
function Get-DefaultHand([string]$text) {
    $lines = $text -split "`r?`n"; $i = [Array]::IndexOf($lines, '  default:'); if ($i -lt 0) { $i = ($lines | Select-String -Pattern '^  default:' | select -first 1).LineNumber - 1 }
    if ($i -lt 0) { return $null }
    for ($k = $i + 1; $k -lt $lines.Count -and ($lines[$k] -match '^\s{4}' -or $lines[$k] -eq ''); $k++) {
        if ($lines[$k] -match '^    hand:') {
            $blk = @($lines[$k]); for ($q = $k + 1; $q -lt $lines.Count -and $lines[$q] -match '^\s{6}'; $q++) { $blk += $lines[$q] }
            return $blk
        }
    }
    $null
}
function Set-SkinYml($s) {
    foreach ($file in $Yml) {
        $f = "$file\$($s.hero).yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
        $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
        $sk = $lines.IndexOf('skins:'); if ($sk -lt 0) { throw "no skins: in $f" }
        $end = $sk + 1; while ($end -lt $lines.Count -and ($lines[$end] -match '^\s' -or $lines[$end] -eq '' -or $lines[$end] -match '^\s*#')) { $end++ }
        # drop an earlier copy of this skin (rerun-safe)
        $at = -1; for ($i = $sk + 1; $i -lt $end; $i++) { if ($lines[$i] -eq "  $($s.id):") { $at = $i; break } }
        if ($at -ge 0) { $stop = $at + 1; while ($stop -lt $end -and ($lines[$stop] -match '^\s{4}' -or ($lines[$stop] -eq '' -and $stop + 1 -lt $end -and $lines[$stop + 1] -match '^\s{4}'))) { $stop++ }; $lines.RemoveRange($at, $stop - $at); $end -= ($stop - $at) }
        while ($end -gt $sk + 1 -and ($lines[$end - 1] -eq '' -or $lines[$end - 1] -match '^#')) { $end-- }   # above the next section's comments
        $blk = @("  $($s.id):", "    name: `"$($s.name)`"", "    rarity: $($s.rarity)")
        $hand = Get-DefaultHand $t
        if ($hand) { $blk += @($hand | % { $_ -replace 'skin:\s*\S+', "skin: $($s.id)" }) }
        $blk += @('    armor:', "      chest: $($s.armor[0])", "      legs: $($s.armor[1])", "      boots: $($s.armor[2])")
        if ($s.visuals) { $blk += @($s.visuals -split "`r?`n" | ? { $_ -ne '' }) }
        $lines.InsertRange($end, [string[]]$blk)
        [IO.File]::WriteAllText($f, ($lines -join $nl), $enc)
    }
}

# ------------------------------------------------------------------ the skins
. "$PSScriptRoot\skin_batch_specs.ps1"
$report = @()
foreach ($s in $SKINS) {
    if ($Only -and $Only -notcontains $s.id) { continue }
    $tag = "$($s.key)_$($s.id)"
    if ($s.weapon) { $s.models = if ($s.models) { $s.models } else { @{} }; $s.models['item'] = Import-Weapon $s.weapon.name $s.weapon.rules $s.key $s.id }
    if ($s.headBase) { $s.models = if ($s.models) { $s.models } else { @{} }; $s.models['head'] = Convert-Model $s.headBase $s.rules $tag $(if ($s.stars) { $s.stars } else { 0 }) }
    $made = Add-SkinCases $s
    Set-SkinYml $s
    $report += "{0,-12} {1,-14} cases={2}" -f $s.hero, $s.id, $made.Count
}
foreach ($fn in $itemFiles.Keys) { [IO.File]::WriteAllText("$A\minecraft\items\$fn", ($itemFiles[$fn] | ConvertTo-Json -Depth 100), $enc) }
$report
