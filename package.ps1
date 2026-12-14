# Make the player's download: a small installer that patches their own copy of the Convergence. Run after build.ps1.
. "$PSScriptRoot\settings.ps1"; $ErrorActionPreference = 'Stop'; $h = $PSScriptRoot; $i = "$h\installer"
& $pw -NoProfile -File "$i\make_patch.ps1"; if ($LASTEXITCODE) { throw 'make_patch.ps1 failed' }
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem; New-Item -ItemType Directory -Force "$h\download" | Out-Null
$content = [ordered]@{ '双击安装.bat' = "$i\双击安装.bat"; '双击卸载.bat' = "$i\双击卸载.bat"; '使用说明.txt' = "$i\使用说明.txt"; 'data/setup.ps1' = "$i\setup.ps1"; 'data/patcher.cs' = "$i\patcher.cs"
    'data/LICENSE-zstd.txt' = "$i\LICENSE-zstd.txt"; 'data/markers.patch' = "$h\build\markers.patch"; 'data/libzstd.dll' = "$sf\x64\libzstd.dll" }
$out = "$h\download\ConvergenceRouteMarkers.zip"; $s = [IO.File]::Create($out); $z = [IO.Compression.ZipArchive]::new($s, 'Create')
foreach ($k in $content.Keys) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $content[$k], $k, 'Optimal') }
$z.Dispose(); $s.Dispose(); "$out  $([math]::Round((Get-Item $out).Length / 1KB)) KB"
