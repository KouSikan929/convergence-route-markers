# Rebuild everything the game loads. Run again after the Convergence is updated:  pwsh -File build.ps1
param([switch]$Test)
$ErrorActionPreference = 'Stop'; $h = $PSScriptRoot; . "$h\settings.ps1"
function Invoke-Step { & $args[0] @($args[1..($args.Count - 1)]); if ($LASTEXITCODE) { throw "failed: $args" } }
New-Item -ItemType Directory -Force "$h\build", "$h\game" | Out-Null
Invoke-Step $py "$h\gfx_icons.py" "$game\mod\menu\02_120_worldmap.gfx" "$h\build\02_120_worldmap.gfx" "$h\routes.json" "$h\build\icons.json"
$o = "$h\game"
Invoke-Step $py "$h\points.py" "$h\routes.json" "$h\build\icons.json" "$h\native.json" "$h\build\points.json" $(if ($Test) { 'test' })
Invoke-Step $pw -NoProfile -File "$h\pack.ps1" $game "$h\build\points.json" "$h\WorldMapPointParam.xml" $o
Copy-Item "$h\build\02_120_worldmap.gfx" "$o\menu\"
Invoke-Step $py "$h\menu.py" "$h\routes.json" "$h\build\menu.json"
Invoke-Step $pw -NoProfile -File "$h\pack_menu.ps1" $game "$h\build\menu.json" $o
Invoke-Step $pw -NoProfile -File "$h\verify.ps1" $game $o "$h\build\points.json" "$h\WorldMapPointParam.xml"
Invoke-Step $pw -NoProfile -File "$h\verify_menu.ps1" $game $o "$h\build\menu_dump.json"
Invoke-Step $py "$h\verify_menu.py" "$h\routes.json" "$h\build\menu_dump.json" "$h\build\points.json"
"built; now run install.ps1 (or 安装.bat)"
