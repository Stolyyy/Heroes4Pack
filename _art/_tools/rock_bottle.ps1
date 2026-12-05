# Monster of Rock (cakemonster skin id rock) -> legendary (user, 2026-12-05): he pukes glass bottles instead of cakes.
# Bottle = the user's Downloads\vine-bottle.zip spyglass_in_hand model (2 boxes, 16x16 texture), given a FIXED
# display (scaled up, tipped like it's tumbling) and pointed at by the cakemonster_cake_rock case (Regurgicake and
# Cake Storm both draw the "cake" key). Walls shatter into green glass with the glass break sound. Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path, [Parameter(Mandatory)][string]$Src,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"
$tex = "$A\textures\item\cake_munster\skins\rock"; New-Item -ItemType Directory -Force $tex | Out-Null
Copy-Item "$Src\assets\minecraft\textures\item\spyglass_model.png" "$tex\bottle.png" -Force
$m = Get-Content "$Src\assets\minecraft\models\item\spyglass_in_hand.json" -Raw | ConvertFrom-Json
$o = [ordered]@{
    textures = [ordered]@{ spyglass = 'item/cake_munster/skins/rock/bottle'; particle = 'item/cake_munster/skins/rock/bottle' }
    elements = $m.elements
    # projectiles draw in HEAD mode (templates.yml visual.display.transform): lay the bottle flat, tipped over
    # straight along the flight line (user: not diagonal)
    display  = [ordered]@{
        head  = [ordered]@{ rotation = @(90, 0, 0); scale = @(1.7, 1.7, 1.7) }
        fixed = [ordered]@{ rotation = @(90, 0, 0); scale = @(1.7, 1.7, 1.7) }
    }
}
[IO.File]::WriteAllText("$A\models\cakemonster\skins\rock_bottle.json", ($o | ConvertTo-Json -Depth 50 -Compress), $enc)

$f = "$A\items\stone.json"; $j = Get-Content $f -Raw | ConvertFrom-Json
$c = $j.model.cases | ? { @($_.when) -contains 'cakemonster_cake_rock' } | select -First 1; if (-not $c) { throw 'no cakemonster_cake_rock case' }
$c.model = [pscustomobject]@{ type = 'model'; model = 'cakemonster/skins/rock_bottle' }
[IO.File]::WriteAllText($f, ($j | ConvertTo-Json -Depth 100 -Compress), $enc)

$vis = @('    ability_visuals: # bottles: they shatter on walls',
    '      secondary:', '        visuals:', '          wall_sound:', '            sound: block.glass.break', '            pitch: 1.0',
    '          wall_visual:', '            type: PARTICLE', '            particle: BLOCK', '            material: GREEN_STAINED_GLASS', '            count: 12',
    '      smash:', '        visuals:', '          wall_sound:', '            sound: block.glass.break', '            pitch: 1.6',
    '          wall_visual:', '            type: PARTICLE', '            particle: BLOCK', '            material: BLACK_STAINED_GLASS', '            count: 12')
foreach ($dir in $Yml) {
    $yf = "$dir\cakemonster.yml"; $t = [IO.File]::ReadAllText($yf); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $ls = [System.Collections.ArrayList]@($t -split "`r?`n"); $at = $ls.IndexOf('  rock:'); if ($at -lt 0) { throw "no rock in $yf" }
    $stop = $at + 1; while ($stop -lt $ls.Count -and $ls[$stop] -match '^\s{4}') { $stop++ }
    for ($i = $at + 1; $i -lt $stop; $i++) { if ($ls[$i] -match '^    rarity:') { $ls[$i] = '    rarity: legendary' } }
    $vi = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($ls[$i] -match '^    ability_visuals:') { $vi = $i; break } }
    if ($vi -ge 0) { $ls.RemoveRange($vi, $stop - $vi); $stop = $vi }
    $ls.InsertRange($stop, [string[]]$vis)
    [IO.File]::WriteAllText($yf, ($ls -join $nl), $enc)
}
'done'
