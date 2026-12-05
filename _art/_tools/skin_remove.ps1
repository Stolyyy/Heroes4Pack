param([string]$Pack, [string[]]$Yml, [object[]]$Skins, [switch]$DryRun)
# Removes skins made by skin_batch.ps1: their yml blocks (both copies), their item cases, and every generated model /
# texture folder. $Skins = @(@('hero','key','id'), ...). Extra cases: skullfire_grenade_<id> (Redpool borrows it).
$ErrorActionPreference = 'Stop'
$enc = New-Object Text.UTF8Encoding $false
$A = "$Pack\assets\minecraft"
$log = @()
# ---- ymls
foreach ($s in $Skins) {
    $hero, $key, $id = $s
    foreach ($dir in $Yml) {
        $f = "$dir\$hero.yml"; $t = [IO.File]::ReadAllText($f); $nl = if ($t.Contains("`r`n")) { "`r`n" } else { "`n" }
        $lines = [System.Collections.ArrayList]@($t -split "`r?`n")
        $at = $lines.IndexOf("  $($id):"); if ($at -lt 0) { continue }
        $stop = $at + 1
        while ($stop -lt $lines.Count -and ($lines[$stop] -match '^\s{4}' -or ($lines[$stop] -eq '' -and $stop + 1 -lt $lines.Count -and $lines[$stop + 1] -match '^\s{4}'))) { $stop++ }
        $log += "yml  $hero.$id  lines $($at + 1)-$stop  ($dir)"
        if (-not $DryRun) { $lines.RemoveRange($at, $stop - $at); [IO.File]::WriteAllText($f, ($lines -join $nl), $enc) }
    }
}
# ---- item cases
$whens = @(); foreach ($s in $Skins) { $whens += "^$([regex]::Escape($s[1]))_.+_$([regex]::Escape($s[2]))$"; $whens += "^skullfire_grenade_$([regex]::Escape($s[2]))$" }
$rx = [regex]($whens -join '|')
foreach ($f in Get-ChildItem "$A\items" -Filter *.json) {
    $j = Get-Content $f.FullName -Raw | ConvertFrom-Json
    if (-not $j.model.cases) { continue }
    $keep = @(); $gone = 0
    foreach ($c in $j.model.cases) { if (@(@($c.when) | ? { $rx.IsMatch("$_") }).Count) { $gone++ } else { $keep += $c } }
    if ($gone) { $log += "case $($f.Name): -$gone"; if (-not $DryRun) { $j.model.cases = $keep; [IO.File]::WriteAllText($f.FullName, ($j | ConvertTo-Json -Depth 100), $enc) } }
}
# ---- generated folders
$dirs = @()
foreach ($s in $Skins) {
    $key = $s[1]; $id = $s[2]
    foreach ($root in "$A\textures\item\skins", "$A\textures\block\skins") {
        foreach ($n in "$key`_$id", "$id-w") { if (Test-Path "$root\$n") { $dirs += "$root\$n" } }
    }
    $dirs += @(Get-ChildItem "$A\models" -Recurse -Directory | ? { $_.Parent.Name -eq 'skins' -and ($_.Name -eq "$key`_$id" -or $_.Name -eq "$id-w" -or ($_.Name -eq $id -and $_.Parent.Parent.Name -eq $key)) } | % FullName)
    $dirs += @(Get-ChildItem "$A\textures\item" -Recurse -Directory | ? { $_.Parent.Name -eq 'skins' -and $_.Name -eq $id -and $_.Parent.Parent.Name -eq $key } | % FullName)
}
foreach ($d in ($dirs | sort -Unique)) { if (-not (Test-Path $d)) { continue } $log += "dir  $($d.Substring($A.Length))  ($((Get-ChildItem $d -Recurse -File).Count) files)"; if (-not $DryRun) { Remove-Item $d -Recurse -Force } }
$log

