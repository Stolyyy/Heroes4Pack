# Builds Broly's green ki / Kame textures for Karakot's "broly" skin from the default blue/gold ones.
# Exact hand-picked hex maps (nearest source key per pixel), near-white pixels and alpha kept.
param([string]$Pack = (Resolve-Path "$PSScriptRoot\..\..").Path)
$ErrorActionPreference = 'Stop'
Add-Type -AssemblyName System.Drawing
$Src = "$Pack\assets\minecraft\textures\item\kakarot"
$Dst = "$Src\skins\broly"
New-Item -ItemType Directory -Force $Dst | Out-Null

function ConvertFrom-Hex($s) { [Drawing.Color]::FromArgb([Convert]::ToInt32($s.Substring(0, 2), 16), [Convert]::ToInt32($s.Substring(2, 2), 16), [Convert]::ToInt32($s.Substring(4, 2), 16)) }

function Set-Green($from, $to, $map) {
    $in = New-Object Drawing.Bitmap "$Src\$from.png"
    $res = New-Object Drawing.Bitmap $in.Width, $in.Height
    $pairs = @($map.Keys | % { @{ k = (ConvertFrom-Hex $_); v = (ConvertFrom-Hex $map[$_]) } })
    $far = 0
    for ($x = 0; $x -lt $in.Width; $x++) { for ($y = 0; $y -lt $in.Height; $y++) {
        $c = $in.GetPixel($x, $y)
        if ($c.A -eq 0) { continue }
        if ($c.R -ge 235 -and $c.G -ge 235 -and $c.B -ge 235) { $res.SetPixel($x, $y, $c); continue }
        $best = $null; $bd = [double]::MaxValue
        foreach ($p in $pairs) { $d = [math]::Pow($c.R - $p.k.R, 2) + [math]::Pow($c.G - $p.k.G, 2) + [math]::Pow($c.B - $p.k.B, 2); if ($d -lt $bd) { $bd = $d; $best = $p } }
        if ($bd -gt 300) { $far++ }
        $res.SetPixel($x, $y, [Drawing.Color]::FromArgb($c.A, $best.v.R, $best.v.G, $best.v.B))
    } }
    $in.Dispose()
    $res.Save("$Dst\$to.png", [Drawing.Imaging.ImageFormat]::Png); $res.Dispose()
    if (Test-Path "$Src\$from.png.mcmeta") { Copy-Item "$Src\$from.png.mcmeta" "$Dst\$to.png.mcmeta" -Force }
    "$to  (pixels far from any key: $far)"
}

# Base ki: cyan -> emerald/lime ramp
Set-Green 'ki_blast' 'broly_ki' @{ '54D7DD' = '3FCF4C'; '55D7DD' = '3FCF4C'; '66DCE1' = '5AD955'; '92F2F8' = '9AF46A'; '98E6EA' = 'A2EC7A'; 'B9EFF1' = 'C8F7A2'; 'DCF7F8' = 'E6FBD0' }
# Ult ki (Legendary Super Saiyan): gold -> brighter yellow-lime
Set-Green 'ki_blast_saiyan' 'broly_ki_ult' @{ 'EFC840' = '7AD82C'; 'F9E95F' = 'B6F65A'; 'EFDD41' = '90E336'; 'FBEF87' = 'D2FA94'; 'F4E350' = 'A4EC46'; 'F4D950' = '98E440'; 'FEFAD7' = 'F2FEDC'; 'EFD341' = '88DE33'; 'FCF4AF' = 'E0FCB8' }
Set-Green 'ki_blast_trail' 'broly_ki_trail' @{ '0098FF' = '2FCB46'; '038DEA' = '2ABD40'; '0382D7' = '23AC39'; '000000' = '000000' }
Set-Green 'kame_do_anim' 'broly_kame_anim' @{ '227DFF' = '1C9A3A'; '7E9DFF' = '6ED458'; '2BD6F3' = '3CD24A'; '2BF3EA' = '86F25C' }
Set-Green 'kame_do_trail' 'broly_kame_trail' @{ '54E2C6' = '44D650'; '79E9D5' = '74E86A'; 'A0F0E2' = 'A5F28A'; 'C6F6F1' = 'CDF8B8'; '87EBD9' = '86EC74'; 'B9F3ED' = 'C0F5A8' }
