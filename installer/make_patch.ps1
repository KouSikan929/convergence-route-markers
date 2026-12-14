# built files (..\game) + the Convergence's own files -> markers.patch, which holds only what we add
. "$PSScriptRoot\..\env.ps1"
$h = Split-Path $PSScriptRoot; $tmp = "$h\build\patch"; New-Item -ItemType Directory -Force $tmp | Out-Null
function Open-Dcx($p) { , [byte[]][SoulsFormats.DCX]::Decompress([IO.File]::ReadAllBytes($p)) }
foreach ($s in @('a', "$game\mod"), @('b', "$h\game")) { $k, $r = $s
    [IO.File]::WriteAllBytes("$tmp\$k.param", ((Open-Regulation "$r\regulation.bin").Files | Where-Object Name -Like '*\WorldMapPointParam.param').Bytes)
    [IO.File]::WriteAllBytes("$tmp\$k.event", (Open-Dcx "$r\event\common.emevd.dcx"))
    [IO.File]::WriteAllBytes("$tmp\$k.talk", ([SoulsFormats.BND4]::Read((Open-Dcx "$r\script\talk\m00_00_00_00.talkesdbnd.dcx")).Files | Where-Object Name -Like '*\t000001000.esd').Bytes)
    Copy-Item "$r\menu\02_120_worldmap.gfx" "$tmp\$k.map" }
& $py "$PSScriptRoot\make_patch.py" $tmp "$h\build\points.json" "$h\build\menu.json" "$h\build\markers.patch"; if ($LASTEXITCODE) { throw 'make_patch.py failed' }
