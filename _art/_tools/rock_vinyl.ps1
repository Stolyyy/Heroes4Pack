# Vinyl record for Monster of Rock (cakemonster skin id rock), user 2026-12-05. A 14 px disc, 0.5 px thick, built from
# one box per texture row (so the top face maps 1:1 onto a drawn 16x16 record): black grooved vinyl with a top-left
# sheen, his purple label (the mohawk's purple), a spindle hole. Model cakemonster/skins/rock_vinyl, item key
# cakemonster_vinyl_rock; his Cake Storm draws it (Regurgicake keeps the bottles). Rerun-safe.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path,
    [string[]]$Yml = @('C:\Users\pomal\HeroesServer\plugins\Heroes\heroes', "$env:USERPROFILE\OneDrive\Desktop\Heroes\src\main\resources\heroes"))
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"; $dir = "$A\textures\item\cake_munster\skins\rock"; New-Item -ItemType Directory -Force $dir | Out-Null
function Hex($h) { [Drawing.Color]::FromArgb(255, [Convert]::ToInt32($h.Substring(0, 2), 16), [Convert]::ToInt32($h.Substring(2, 2), 16), [Convert]::ToInt32($h.Substring(4, 2), 16)) }
$R = 7.0                                                           # disc radius in px, centred on (8, 8)
$b = New-Object Drawing.Bitmap 16, 16, ([Drawing.Imaging.PixelFormat]::Format32bppArgb)
for ($x = 0; $x -lt 16; $x++) { for ($y = 0; $y -lt 16; $y++) {
    $dx = $x + 0.5 - 8; $dy = $y + 0.5 - 8; $r = [Math]::Sqrt($dx * $dx + $dy * $dy)
    if ($r -gt $R) { continue }
    $ang = [Math]::Atan2($dy, $dx) * 180 / [Math]::PI              # -135 = top-left
    if ($r -le 0.8) { $c = '0A0A0C' }                              # spindle hole
    elseif ($r -le 3.2) {                                          # purple label, top-lit, a darker print ring
        $c = if ($dy -lt 0) { 'A54BD8' } else { '8433B8' }; if ($r -gt 2.6) { $c = '6A2898' }
    }
    else {
        $c = if (([int][Math]::Floor($r * 1.4)) % 2 -eq 0) { '111115' } else { '26262E' }   # grooves
        if ($r -gt 6.3) { $c = '2C2C34' }                          # raised rim
        $d = [Math]::Abs((($ang + 135 + 540) % 360) - 180)          # sheen: a band across the top-left and bottom-right
        $d2 = [Math]::Abs((($ang - 45 + 540) % 360) - 180)
        if (($d -gt 172 -or $d2 -gt 174) -and $r -gt 3.8 -and $r -le 6.3) { $c = '42424D' }
    }
    $b.SetPixel($x, $y, (Hex $c))
} }
$ms = New-Object IO.MemoryStream; $b.Save($ms, [Drawing.Imaging.ImageFormat]::Png); $b.Dispose(); [IO.File]::WriteAllBytes("$dir\vinyl.png", $ms.ToArray())

# one box per row of the disc; top/bottom faces sample that row, sides sample the rim colour
$els = @()
for ($z = 0; $z -lt 16; $z++) {
    $dz = $z + 0.5 - 8; if ([Math]::Abs($dz) -ge $R) { continue }
    $hw = [Math]::Sqrt($R * $R - $dz * $dz); $x0 = [Math]::Round(8 - $hw); $x1 = [Math]::Round(8 + $hw); if ($x1 -le $x0) { continue }
    $top = @($x0, $z, $x1, ($z + 1))
    $els += [ordered]@{ from = @($x0, 7.75, $z); to = @($x1, 8.25, ($z + 1)); faces = [ordered]@{
        up = @{ uv = $top; texture = '#vinyl' }; down = @{ uv = $top; texture = '#vinyl' }
        north = @{ uv = @(8, 1, 9, 2); texture = '#vinyl' }; south = @{ uv = @(8, 1, 9, 2); texture = '#vinyl' }
        east = @{ uv = @(8, 1, 9, 2); texture = '#vinyl' }; west = @{ uv = @(8, 1, 9, 2); texture = '#vinyl' } } }
}
$m = [ordered]@{
    textures = [ordered]@{ vinyl = 'item/cake_munster/skins/rock/vinyl'; particle = 'item/cake_munster/skins/rock/vinyl' }
    elements = $els
    # flies flat like a frisbee; a slight forward tilt so the label shows to whoever it's coming at
    display  = [ordered]@{ head = [ordered]@{ rotation = @(15, 0, 0); scale = @(1.2, 1.2, 1.2) }; fixed = [ordered]@{ rotation = @(15, 0, 0); scale = @(1.2, 1.2, 1.2) }
        gui = [ordered]@{ rotation = @(30, 45, 0); scale = @(0.8, 0.8, 0.8) } }
}
[IO.File]::WriteAllText("$A\models\cakemonster\skins\rock_vinyl.json", ($m | ConvertTo-Json -Depth 50 -Compress), $enc)

# item case cakemonster_vinyl_rock (cloned from the rock cake case)
$f = "$A\items\stone.json"; $j = Get-Content $f -Raw | ConvertFrom-Json
$src = $j.model.cases | ? { @($_.when) -contains 'cakemonster_cake_rock' } | select -First 1; if (-not $src) { throw 'no cakemonster_cake_rock' }
$copy = $src | ConvertTo-Json -Depth 60 | ConvertFrom-Json; $copy.when = 'cakemonster_vinyl_rock'
$copy.model = [pscustomobject]@{ type = 'model'; model = 'cakemonster/skins/rock_vinyl' }
$j.model.cases = @(@($j.model.cases | ? { @($_.when) -notcontains 'cakemonster_vinyl_rock' }) + $copy)
[IO.File]::WriteAllText($f, ($j | ConvertTo-Json -Depth 100 -Compress), $enc)

# Cake Storm draws the vinyl: add projectile_visual.model.texture under the rock skin's smash visuals
foreach ($d in $Yml) {
    $yf = "$d\cakemonster.yml"; $t = [IO.File]::ReadAllText($yf); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
    $ls = [System.Collections.ArrayList]@($t -split "`r?`n"); $at = $ls.IndexOf('  rock:'); if ($at -lt 0) { throw "no rock in $yf" }
    $stop = $at + 1; while ($stop -lt $ls.Count -and $ls[$stop] -match '^\s{4}') { $stop++ }
    $sm = -1; for ($i = $at + 1; $i -lt $stop; $i++) { if ($ls[$i] -eq '      smash:') { $sm = $i; break } }
    if ($sm -lt 0) { throw "rock has no smash visuals in $yf (run rock_bottle.ps1 first)" }
    for ($i = $stop - 1; $i -gt $sm; $i--) { if ($ls[$i] -match '^\s{10}projectile_visual:|^\s{12}model:|^\s{14}texture: vinyl') { $ls.RemoveAt($i); $stop-- } }
    $ls.InsertRange($sm + 2, [string[]]@('          projectile_visual:', '            model:', '              texture: vinyl'))
    [IO.File]::WriteAllText($yf, ($ls -join $nl), $enc)
}
'done'
