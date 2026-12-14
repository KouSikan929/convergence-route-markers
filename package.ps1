# Make the two zips for "unpack into the game folder": the markers, and the Convergence's own files to undo it. Run after build.ps1.
$ErrorActionPreference = 'Stop'; $h = $PSScriptRoot; . "$h\settings.ps1"; $dst = "$h\发布"
$ver = [IO.File]::ReadAllText("$game\version.txt").Trim(); $files = Get-ChildItem "$h\game" -Recurse -File | ForEach-Object { $_.FullName.Substring("$h\game\".Length) }
if ($files.Count -ne 6) { throw "expected 6 files, found $($files.Count)" }
foreach ($f in $files) { if (!(Test-Path "$game\mod\$f")) { throw "the Convergence has no $f" }
    if ((Get-FileHash "$game\mod\$f").Hash -eq (Get-FileHash "$h\game\$f").Hash) { throw "$f in the game's mod folder is already ours: unpack the 还原 zip first" } }
Add-Type -AssemblyName System.IO.Compression, System.IO.Compression.FileSystem; New-Item -ItemType Directory -Force $dst | Out-Null
function New-Zip([string]$path, [hashtable]$content) {
    $s = [IO.File]::Create($path); $z = [IO.Compression.ZipArchive]::new($s, 'Create')
    foreach ($k in ($content.Keys | Sort-Object)) { [void][IO.Compression.ZipFileExtensions]::CreateEntryFromFile($z, $content[$k], $k.Replace('\', '/'), 'Optimal') }
    $z.Dispose(); $s.Dispose(); "$path  $([math]::Round((Get-Item $path).Length / 1MB, 1)) MB"
}
$a = @{ '地图标记-使用说明.txt' = "$h\地图标记-使用说明.txt" }; $b = @{}; foreach ($f in $files) { $a["mod\$f"] = "$h\game\$f"; $b["mod\$f"] = "$game\mod\$f" }
New-Zip "$dst\法魂地图标记_$ver.zip" $a; New-Zip "$dst\法魂地图标记_还原_$ver.zip" $b
