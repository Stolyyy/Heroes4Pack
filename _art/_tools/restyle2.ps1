param([int]$Passes = 1, [string]$Tag = "b", [switch]$Rim)
$sp = $PSScriptRoot  # outputs rs_<tag>_*.png and compare_<tag>.png here
$img = Join-Path $PSScriptRoot "refs"  # Smash Heroes reference icons 7..11.png
$art = "C:\Users\pomal\AppData\Roaming\PrismLauncher\instances\MapEditor\minecraft\resourcepacks\Hero4Pack\_art"
Add-Type -AssemblyName PresentationCore, WindowsBase, System.Xaml, System.Drawing
Add-Type -Path "$sp\Px.cs" -ReferencedAssemblies PresentationCore, WindowsBase, System.Xaml, System.Core
Add-Type -Path "$sp\Restyle.cs" -ReferencedAssemblies PresentationCore, WindowsBase, System.Xaml, System.Core

[Restyle]::Rim = [bool]$Rim
# material specs: name:src colours (dark->light, @level) = ramp (dark->light)
$specs = [ordered]@{
  "octo_captain_32" = @((
    "hat:0A0910@0,151724@1,2E3037@2=0F0D1B,1E2036,3A3E56;" +
    "skin:32290B@0,453B12@0,695519@1,776625@1,877934@2,8C7523@2,9F8838@2,B29D4F@3,AFA979@3,C2AF63@3=2E2219,5E5020,8E7F38,C4B666;" +
    "spots:5F5C48@0,898662@1=5E5B4C,8C8975;" +
    "eye!:E4E4E4@0=F0F0F0"), "", 0)
  "cyborg" = @((
    "hair:20110C@0,3F2119@1,633828@2,7E4933@3=2E1520,512623,7A3B2A,A35A3A;" +
    "skin:B37051@0,E0976F@1,F8B585@2,FCC698@3=B85843,D89377,F1C2A0,F6D5A7;" +
    "black:000000@0=060505;" +
    "lens:303036@0,555560@1=2E2C38,504E60;" +
    "metal:7A8092@0,8A92A4@1,A1AAB9@2,C0C7D3@3=5E6378,8A93A8,B6BFCE,E0E5EC;" +
    "blood:661413@0,82221E@1=5F192C,912431;" +
    "eye!:FD0613@0=FF3B30"), "hair>skin:6")
  "cyborg_v2" = @((
    "hair:200806@0,2B0E09@0,5B2C1F@1,753D28@2,85482F@2,955238@3=2E1520,512623,7A3B2A,A35A3A;" +
    "skin:AE6241@0,CC774F@1,DE8859@1,EE9965@2,F5AA74@2,FBBE85@3,FECFA1@3=B85843,D89377,F1C2A0,F6D5A7;" +
    "black:000000@0=060505;" +
    "lens:343434@0,474747@1=2E2C38,504E60;" +
    "eye!:C50C13@0,F31317@1=C42430,FF4A3A"), "skin>hair:4,hair>skin:6")
  "hunter_mask" = @((
    "black:050505@0,161618@1=0A090E,1A1922;" +
    "dread:27272C@0,333339@1=2A2934,3D3C4A;" +
    "metal:454347@0,525053@1,676668@1,817D81@2,A3A1A1@3=3F3E4C,5E5D6E,8C8B9C,B8B7C6;" +
    "gold:A37F20@0,AA8B43@0,C09731@1,DEB242@2=8A5A1C,C88A2C,EDB54B;" +
    "eye!:9A0F0F@0,F81113@1,FA3E41@2=912431,DA3030,F26A50"), "")
  "longhair" = @((
    "hair:1A0D02@0,3C2009@0,593411@1,6A4116@1,7C4C1A@2,9C6121@2,B07229@3,C1892D@3,D0A032@4=3A1C17,64381A,935B20,C48A2E,E8B848;" +
    "skin:C78F54@0,DAA268@1,E4AD73@1,EFB97F@2,FBCD99@3=C47C4E,DDA071,F1C29A,F8D9AE;" +
    "white!:FAFDFC@0=FFFFFF;" +
    "teal!:095A4A@0,149581@1=0B5E5A,1FA597;" +
    "black!:000000@0=060505"), "hair>skin:2")
  "deadpool_head" = @((
    "red:360000@0,4F0001@0,6D0001@1,6F0C13@1,9B0003@1,B80005@2,CF0007@2,E2030B@2,F81118@3=5F192C,912431,DA3030,F0604C;" +
    "black:070708@0,151819@1=060505,201C1D;" +
    "white!:BFBFBF@0,D0CED0@0,E6E6E6@0,FDFDFD@1=D2D2D3,FFFFFF"), "")
}

$outFiles = @()
foreach ($n in $specs.Keys) {
  $op = $null
  $px = [Restyle]::Load("$art\_original\$n.png", [ref]$op)  # specs use the pre-restyle palettes
  $np = if ($specs[$n].Count -gt 2) { [int]$specs[$n][2] } else { $Passes }
  $a = [Restyle]::ApplySpec($px, $op, $specs[$n][0], $specs[$n][1], $np)
  "{0}: {1} colors | {2}" -f $n, ([Restyle]::CountColors($a, $op)), [Restyle]::LastLog
  $f = "$sp\rs_${Tag}_$n.png"
  [Px]::SavePng($a, $op, $f, 1)
  $outFiles += $f
}
$s = 8; $cell = 34 * $s
$sheet = New-Object System.Drawing.Bitmap ($cell * 6), ($cell * 3)
$gr = [System.Drawing.Graphics]::FromImage($sheet)
$gr.Clear([System.Drawing.Color]::FromArgb(255, 60, 60, 70))
$gr.InterpolationMode = [System.Drawing.Drawing2D.InterpolationMode]::NearestNeighbor
$gr.PixelOffsetMode = [System.Drawing.Drawing2D.PixelOffsetMode]::Half
function Draw-Sprite($path, $col, $row) {
  $b = [System.Drawing.Bitmap]::FromFile($path)
  $ox = $col * $cell + $s + [int][math]::Floor((32 - $b.Width) / 2) * $s
  $oy = $row * $cell + $s + [int][math]::Floor((32 - $b.Height) / 2) * $s
  $gr.DrawImage($b, (New-Object System.Drawing.Rectangle $ox, $oy, ($b.Width * $s), ($b.Height * $s)))
  $b.Dispose()
}
$i = 0; foreach ($n in 7..11) { Draw-Sprite "$img\$n.png" $i 0; $i++ }
$i = 0; foreach ($n in $specs.Keys) { Draw-Sprite "$art\_original\$n.png" $i 1; $i++ }
$i = 0; foreach ($f in $outFiles) { Draw-Sprite $f $i 2; $i++ }
$sheet.Save("$sp\compare_$Tag.png", [System.Drawing.Imaging.ImageFormat]::Png)
$gr.Dispose(); $sheet.Dispose()
"sheet: compare_$Tag.png"
