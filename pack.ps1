# points json -> regulation.bin and item_dlc02.msgbnd.dcx, both based on the Convergence's own files
param([string]$Game, [string]$Json, [string]$Def, [string]$Out)
. "$PSScriptRoot\env.ps1"
$d = [IO.File]::ReadAllText($Json) | ConvertFrom-Json -AsHashtable
$reg = Open-Regulation "$Game\mod\regulation.bin"
$f = $reg.Files | Where-Object { [IO.Path]::GetFileNameWithoutExtension($_.Name) -eq 'WorldMapPointParam' }
$p = [SoulsFormats.PARAM]::Read($f.Bytes); $p.ApplyParamdef([SoulsFormats.PARAMDEF]::XmlDeserialize($Def))
"untouched param writes back identical: $([Convert]::ToBase64String($p.Write()) -ceq [Convert]::ToBase64String($f.Bytes))"
$ids = [Collections.Generic.HashSet[int]]::new(); foreach ($r in $p.Rows) { [void]$ids.Add($r.ID) }
$ix = @{}; $i = 0; foreach ($c in $p.Rows[0].Cells) { $ix[$c.Def.InternalName] = $i++ }
foreach ($q in $d.rows) {
    if (!$ids.Add([int]$q.id)) { throw "row id $($q.id) exists" }
    $n = [SoulsFormats.PARAM+Row]::new([int]$q.id, '', $p.AppliedParamdef)
    foreach ($k in $ix.Keys) {                         # neutral values
        $c = $n.Cells[$ix[$k]]; if ($c.Value -is [Array]) { continue }
        $v = if ($k -match '^textId\d$|^distViewId') { -1 } else { 0 }
        $c.Value = [Convert]::ChangeType($v, $c.Value.GetType())
    }
    foreach ($k in $q.Keys) { if ($k -eq 'id') { continue }; if (!$ix.ContainsKey($k)) { throw "no field $k" }
        $c = $n.Cells[$ix[$k]]; $c.Value = [Convert]::ChangeType($q[$k], $c.Value.GetType()) }
    $p.Rows.Add($n)
}
$p.Rows.Sort([Comparison[SoulsFormats.PARAM+Row]] { param($a, $b) $a.ID.CompareTo($b.ID) })
$f.Bytes = $p.Write(); New-Item -ItemType Directory -Force "$Out\msg\zhocn", "$Out\menu" | Out-Null
[SoulsFormats.Cryptography.RegulationDecryptor]::EncryptERRegulation("$Out\regulation.bin", $reg)
"rows now $($p.Rows.Count)"
$raw = [IO.File]::ReadAllBytes("$Game\mod\msg\zhocn\item_dlc02.msgbnd.dcx"); $type = $null
$b = [SoulsFormats.BND4]::Read([SoulsFormats.DCX]::Decompress($raw, [ref]$type)); "msgbnd compression: $type"
$m = @($b.Files | Where-Object { [IO.Path]::GetFileName($_.Name) -eq 'PlaceName.fmg' }); if ($m.Count -ne 1) { throw 'PlaceName.fmg not unique' }
$g = [SoulsFormats.FMG]::Read($m[0].Bytes); $have = [Collections.Generic.HashSet[int]]::new(); foreach ($e in $g.Entries) { [void]$have.Add($e.ID) }
foreach ($k in $d.texts.Keys) { if (!$have.Add([int]$k)) { throw "text id $k exists" }; $g.Entries.Add([SoulsFormats.FMG+Entry]::new([int]$k, $d.texts[$k])) }
$g.Entries.Sort([Comparison[SoulsFormats.FMG+Entry]] { param($a, $b) $a.ID.CompareTo($b.ID) })
$m[0].Bytes = $g.Write(); $b.Write("$Out\msg\zhocn\item_dlc02.msgbnd.dcx", $type); "texts now $($g.Entries.Count)"
