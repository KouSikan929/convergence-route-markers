# 法魂职业路线地图标记：安装 / 卸载。由旁边的 bat 启动，只用 Windows 自带的 PowerShell 5.1。
# 从玩家自己的法魂里读取 6 个原文件，加上标记，写到 mod-class-routes 文件夹，再登记到法魂的 me3 配置。mod 文件夹不改动。
param([switch]$Remove, [string]$Dir, [string]$GameDir, [switch]$Yes)
$ErrorActionPreference = 'Stop'; $data = $PSScriptRoot; $VER = '3.0.4.0'; $NAME = 'mod-class-routes'
function Say($t, $c = 'Gray') { Write-Host $t -ForegroundColor $c }
function Stop-Setup($t) { throw [InvalidOperationException]::new($t) }
function Test-Conv($d) { [IO.File]::Exists("$d\me3\convergence.me3") -and [IO.File]::Exists("$d\mod\regulation.bin") }
function Get-Sub($d) { try { [IO.Directory]::GetDirectories($d) } catch { } }
function Get-SteamGame {
    $libs = @(); foreach ($k in 'HKCU:\Software\Valve\Steam', 'HKLM:\SOFTWARE\WOW6432Node\Valve\Steam') { $p = Get-ItemProperty $k -ErrorAction SilentlyContinue; foreach ($v in $p.SteamPath, $p.InstallPath) { if ($v) { $libs += $v.Replace('/', '\') } } }
    foreach ($l in @($libs)) { $f = "$l\steamapps\libraryfolders.vdf"; if ([IO.File]::Exists($f)) { foreach ($m in [regex]::Matches([IO.File]::ReadAllText($f), '"path"\s+"([^"]+)"')) { $libs += $m.Groups[1].Value.Replace('\\', '\') } } }
    $libs | ForEach-Object { "$_\steamapps\common\ELDEN RING\Game" } | Where-Object { [IO.File]::Exists("$_\eldenring.exe") } | Sort-Object -Unique
}
function Select-Dir($text) {
    Add-Type -AssemblyName System.Windows.Forms; $w = New-Object Windows.Forms.Form -Property @{ TopMost = $true }
    $q = New-Object Windows.Forms.FolderBrowserDialog -Property @{ Description = $text; ShowNewFolderButton = $false }
    if ($q.ShowDialog($w) -ne 'OK') { Stop-Setup '没有选择文件夹，已取消。' }; $q.SelectedPath
}
function Find-Conv($games) {
    $look = New-Object Collections.Generic.List[string]; $d = $data
    for ($i = 0; $i -lt 4 -and $d; $i++) { if (Test-Conv $d) { return $d }; $d = [IO.Path]::GetDirectoryName($d) }     # unpacked inside the Convergence: no need to look further
    foreach ($g in $games) { $look.Add($g); Get-Sub ([IO.Path]::GetDirectoryName([IO.Path]::GetDirectoryName($g))) | ForEach-Object { $look.Add($_) } }
    $tops = @([IO.DriveInfo]::GetDrives() | Where-Object { $_.DriveType -eq 'Fixed' -and $_.IsReady } | ForEach-Object { $_.RootDirectory.FullName }) + [Environment]::GetFolderPath('Desktop') + "$env:USERPROFILE\Downloads"
    foreach ($t in $tops) { foreach ($a in (Get-Sub $t)) { if ([IO.Path]::GetFileName($a) -match '^(Windows|Program Files.*|ProgramData|Users|\$.*)$') { continue }; $look.Add($a); Get-Sub $a | ForEach-Object { $look.Add($_) } } }
    $look | ForEach-Object { $_.TrimEnd('\') } | Where-Object { Test-Conv $_ } | Sort-Object -Unique
}
function Get-Profiles($conv) {
    $rx = '(?:\r?\n)*\[\[package\]\]\r?\nid = "class-routes"\r?\npath = "[^"]*"\r?\nload_after = [^\r\n]*(?:\r?\n)*'; $n = 0
    $block = "`r`n`r`n[[package]]`r`nid = `"class-routes`"`r`npath = `"./../$NAME`"`r`nload_after = [{ id = `"convergence-er`", optional = false }]`r`n"
    foreach ($f in 'convergence.me3', 'convergence - seamless.me3') {
        $p = "$conv\me3\$f"; if (![IO.File]::Exists($p)) { continue }
        $old = [IO.File]::ReadAllText($p); $t = [regex]::Replace($old, $rx, "`r`n`r`n"); if ($t -ne $old) { $t = $t.TrimEnd() + "`r`n" }
        if ($t -match 'class-routes') { Stop-Setup "启动配置里有看不懂的 class-routes 内容，没有改动：`n$p" }
        if (!$Remove) { if ($t -notmatch 'id\s*=\s*"convergence-er"') { Stop-Setup "启动配置和法魂 $VER 的不一样，没有改动：`n$p" }; $t = $t.TrimEnd() + $block }
        [pscustomobject]@{ Path = $p; Text = $t; Old = $old }
    }
}
function Invoke-Setup {
    Say ''; Say '  法魂职业路线地图标记' 'Cyan'; Say "  用于法魂（The Convergence）$VER，游戏语言为简体中文"; Say ''
    $games = @(if ($GameDir) { $GameDir } else { Get-SteamGame })
    if ($Dir) { $conv = $Dir } else {
        Say '正在查找法魂……'; $found = @(Find-Conv $games)
        if ($found.Count -eq 1) { $conv = $found[0] }
        elseif ($found.Count) {
            Say '找到好几个法魂：'; for ($i = 0; $i -lt $found.Count; $i++) { Say "  $($i + 1)  $($found[$i])" 'White' }
            do { $a = Read-Host '输入前面的数字，再按回车' } until ($a -match '^\d{1,3}$' -and [int]$a -ge 1 -and [int]$a -le $found.Count); $conv = $found[[int]$a - 1]
        } else { Say '没有自动找到。请在弹出的窗口里选择法魂的文件夹（里面有 Start_Convergence.bat）。' 'Yellow'; $conv = Select-Dir '选择法魂的文件夹（里面有 Start_Convergence.bat、mod 和 me3）' }
    }
    $conv = $conv.TrimEnd('\'); if (!(Test-Conv $conv)) { Stop-Setup "这个文件夹里没有法魂（缺少 me3 配置或 mod\regulation.bin）：`n$conv" }
    Say "法魂位置：$conv" 'White'; $dst = "$conv\$NAME"
    if (!$Yes) { [void](Read-Host $(if ($Remove) { '按回车开始卸载，不想继续就直接关掉窗口' } else { '按回车开始安装，不想继续就直接关掉窗口' })) }
    while (Get-Process eldenring -ErrorAction SilentlyContinue) { if ($Yes) { Stop-Setup '游戏正在运行，请先退出游戏。' }; Say '游戏正在运行，请先退出游戏。' 'Yellow'; [void](Read-Host '退出后按回车继续') }
    $prof = @(Get-Profiles $conv); $utf8 = New-Object Text.UTF8Encoding $false
    Add-Type -TypeDefinition ([IO.File]::ReadAllText("$data\patcher.cs")) -ReferencedAssemblies System.Core
    if ($Remove) {
        foreach ($p in $prof) {
            $b = "$($p.Path).before-routes.bak"; $same = [IO.File]::Exists($b) -and [IO.File]::ReadAllText($b).TrimEnd() -eq $p.Text.TrimEnd()      # nothing else was changed since: put the old file back
            if ($same) { $p.Text = [IO.File]::ReadAllText($b) }; if ($p.Text -ne $p.Old) { [IO.File]::WriteAllText($p.Path, $p.Text, $utf8) }; if ($same) { [IO.File]::Delete($b) }
        }
        foreach ($f in [Patcher]::Files) { if ([IO.File]::Exists("$dst\$f")) { [IO.File]::Delete("$dst\$f") } }
        foreach ($f in 'msg\zhocn', 'msg', 'script\talk', 'script', 'event', 'menu', '') { $x = "$dst\$f"; if ([IO.Directory]::Exists($x) -and !@([IO.Directory]::GetFileSystemEntries($x)).Count) { [IO.Directory]::Delete($x) } }
        Say ''; Say '卸载好了，法魂恢复原样。' 'Green'; return
    }
    $oodle = @($conv) + $games | ForEach-Object { "$_\oo2core_6_win64.dll" } | Where-Object { [IO.File]::Exists($_) } | Select-Object -First 1
    if (!$oodle) { if ($Yes) { Stop-Setup '没有找到艾尔登法环的安装位置。' }; $g = Select-Dir '选择艾尔登法环的 Game 文件夹（里面有 eldenring.exe）'; $oodle = "$g\oo2core_6_win64.dll"; if (![IO.File]::Exists($oodle)) { Stop-Setup "这个文件夹里没有 oo2core_6_win64.dll：`n$g" } }
    [Patcher]::Init("$data\markers.patch", "$data\libzstd.dll", $oodle)
    $out = @{}; $i = 0                                   # everything is made and checked in memory before the first file is written
    foreach ($f in [Patcher]::Files) {
        $i++; Say "  正在处理 $i / $([Patcher]::Files.Count)"; if (![IO.File]::Exists("$conv\mod\$f")) { Stop-Setup "法魂缺少这个文件，没有改动任何东西：`nmod\$f" }
        try { $out[$f] = [Patcher]::Make($f, [IO.File]::ReadAllBytes("$conv\mod\$f")) }
        catch {
            $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; if ($e -isnot [WrongFile]) { throw }
            $v = if ([IO.File]::Exists("$conv\version.txt")) { [IO.File]::ReadAllText("$conv\version.txt").Trim() } else { '未知' }
            Stop-Setup "这个文件和法魂 $VER 的原版不一样，所以没有安装，也没有改动任何东西：`nmod\$f`n你的法魂版本：$v。可能是版本不同，或者装过别的会改这个文件的 mod。"
        }
    }
    foreach ($f in [Patcher]::Files) { [void][IO.Directory]::CreateDirectory([IO.Path]::GetDirectoryName("$dst\$f")); [IO.File]::WriteAllBytes("$dst\$f", $out[$f]) }
    foreach ($p in $prof) { $b = "$($p.Path).before-routes.bak"; if (![IO.File]::Exists($b)) { [IO.File]::WriteAllText($b, $p.Old, $utf8) }; [IO.File]::WriteAllText($p.Path, $p.Text, $utf8) }
    Say ''; Say '安装好了！' 'Green'; Say '照常用 Start_Convergence.bat 启动。在赐福坐下，“升级”下面的“地图标记”可以选择显示什么。'
}
$code = 0
try { Invoke-Setup }
catch {
    $code = 1; $e = $_.Exception; while ($e.InnerException) { $e = $e.InnerException }; Say ''
    if ($e -is [InvalidOperationException] -and $_.InvocationInfo.Line -match 'Stop-Setup|throw \[Inv') { Say $e.Message 'Yellow' }
    elseif ($e -is [UnauthorizedAccessException]) { Say "没有权限写入这个位置。请右键点 bat，选“以管理员身份运行”。`n$($e.Message)" 'Yellow' }
    else { Say "出错了，请把这个窗口截图发给作者：`n$($e.GetType().Name): $($e.Message)`n$($_.ScriptStackTrace)" 'Red' }
}
if (!$Yes) { Say ''; [void](Read-Host '按回车关闭窗口') }
exit $code
