param([string]$Out = "C:\Users\pomal\AppData\Local\Temp\claude\aa322cc81bf14197\0c5be58b-6b77-4f1e-a19f-0a24fae9b7c5\scratchpad\merc_v1")
# Original masked-mercenary face, front view, Smash Heroes icon style (flat ramps, top light, shared palette)
$sp = "C:\Users\pomal\AppData\Local\Temp\claude\aa322cc81bf14197\0c5be58b-6b77-4f1e-a19f-0a24fae9b7c5\scratchpad"
Add-Type -AssemblyName PresentationCore, WindowsBase, System.Xaml
Add-Type -Path "$sp\Px.cs" -ReferencedAssemblies PresentationCore, WindowsBase, System.Xaml, System.Core

$pal = @{
  # hood: charcoal blue-grey, top-lit
  'a' = 0x1A1C34; 'b' = 0x2C3156; 'c' = 0x414A7A; 'd' = 0x5E6AA0
  # goggle strap leather
  's' = 0x4A2A1E; 't' = 0x6E4028
  # brass rims (Smash gold ramp): dark / mid / bright
  'r' = 0x8A5A1C; 'g' = 0xC88A2C; 'y' = 0xEDB54B
  # glowing teal lenses: dark / base / glint
  'l' = 0x0B5E5A; 'e' = 0x1FA597; 'w' = 0xBFF5E6
  # skin (Smash skin ramp): shadow / base / light
  'k' = 0xB85843; 'm' = 0xD89377; 'n' = 0xF1C2A0
  # stitches and mouth (Smash reds): deep / scar line
  'x' = 0x5F192C; 'v' = 0x912431
}

$rows = @(
  "........dddddddd........",
  "......ddccccccccdd......",
  ".....dcdddccccccccd.....",
  "....dcddcccccccccccd....",
  "...dccccccccccccccccd...",
  "...bccccccccccccccccb...",
  "..bbccccccccccccccccbb..",
  "..bbccyyyccccccyyyccbb..",
  "..abcgweegccccgweegcba..",
  "..ttgweeeerttgweeeertt..",
  "..ssgeeeeerssgeeeeerss..",
  "..abreeellrbbreeellrba..",
  "..abbrlllrbbbbrlllrbba..",
  "..abbbrrrkkkkkkrrrbbba..",
  "..abbmmvmnnnnnnmmmmbba..",
  "..abbmxvxnnnnnnnnnmbba..",
  "..abbmnvnnnnnnnnnnmbba..",
  "..abbmxvxnnmmnnnxnmbba..",
  "..abbmnvnxxxxxxnnnmbba..",
  "..abbbmnnnmmmmnnnmbbba..",
  "..abbbbkmmmmmmmmkbbbba..",
  "...aaaaakkkkkkkkaaaaa...",
  ".....aaaaaaaaaaaaaa....."
)
$bad = 0
for ($i = 0; $i -lt $rows.Count; $i++) { if ($rows[$i].Length -ne 24) { "row $i has length $($rows[$i].Length): $($rows[$i])"; $bad++ } }
if ($bad) { return }

$ox = 4; $oy = 5
$px = New-Object 'int[,]' 32, 32; $op = New-Object 'bool[,]' 32, 32
for ($y = 0; $y -lt $rows.Count; $y++) { for ($x = 0; $x -lt 24; $x++) {
  $ch = [string]$rows[$y][$x]
  if ($ch -ne '.') { if (-not $pal.ContainsKey($ch)) { "unknown key '$ch' at $x,$y"; return }; $px[($x+$ox),($y+$oy)] = $pal[$ch]; $op[($x+$ox),($y+$oy)] = $true } } }
[Px]::SavePng($px, $op, "$Out.png", 1)
[Px]::SavePng($px, $op, "${Out}_x16.png", 16)
"saved $Out.png"
