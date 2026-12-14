# Put the route markers next to the Convergence in the game folder and add them to its two me3 profiles.
# install.ps1   /   install.ps1 -Remove
param([switch]$Remove)
$ErrorActionPreference = 'Stop'; $h = $PSScriptRoot; . "$h\settings.ps1"; $dst = "$game\mod-class-routes"
if (Get-Process eldenring -ErrorAction SilentlyContinue) { throw '游戏正在运行，请先退出游戏 (Elden Ring is running)' }
$profiles = 'convergence', 'convergence - seamless' | ForEach-Object { "$game\me3\$_.me3" }
$block = "`r`n`r`n[[package]]`r`nid = `"class-routes`"`r`npath = `"./../mod-class-routes`"`r`nload_after = [{ id = `"convergence-er`", optional = false }]`r`n"
$rx = '(?:\r?\n)*\[\[package\]\]\r?\nid = "class-routes"\r?\npath = "[^"]*"\r?\nload_after = [^\r\n]*(?:\r?\n)*'
# 1. profiles (checked first, written only when both are fine)
$new = @{}
foreach ($p in $profiles) {
    $t = [regex]::Replace([IO.File]::ReadAllText($p), $rx, ''); if ($t -match 'class-routes') { throw "unexpected class-routes entry in $p" }
    if (!$Remove) { if ($t -notmatch 'id = "convergence-er"') { throw "no convergence-er package in $p" }; $t = $t.TrimEnd() + $block }
    $new[$p] = $t
}
# 2. files
$files = 'regulation.bin', 'menu\02_120_worldmap.gfx', 'msg\zhocn\item_dlc02.msgbnd.dcx', 'msg\zhocn\menu_dlc02.msgbnd.dcx', 'event\common.emevd.dcx', 'script\talk\m00_00_00_00.talkesdbnd.dcx'
if (!$Remove) {
    foreach ($f in $files) { New-Item -ItemType Directory -Force (Split-Path "$dst\$f") | Out-Null; Copy-Item "$h\game\$f" "$dst\$f" -Force
        if ((Get-FileHash "$h\game\$f").Hash -ne (Get-FileHash "$dst\$f").Hash) { throw "copy differs: $f" } }
}
foreach ($p in $profiles) {
    $b = "$p.before-routes.bak"; if (!$Remove -and !(Test-Path $b)) { Copy-Item $p $b }
    [IO.File]::WriteAllText($p, $new[$p])
}
if ($Remove -and (Test-Path $dst)) {
    Add-Type -AssemblyName Microsoft.VisualBasic
    [Microsoft.VisualBasic.FileIO.FileSystem]::DeleteDirectory($dst, 'OnlyErrorDialogs', 'SendToRecycleBin')
}
if ($Remove) { '已卸载，法魂恢复原样。' } else { "已安装。用 Start_Convergence.bat 启动即可。" }
