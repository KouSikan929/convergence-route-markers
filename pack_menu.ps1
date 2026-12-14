# menu json -> talk script, event script and menu texts, based on the Convergence's own files
param([string]$Game, [string]$Json, [string]$Out)
. "$PSScriptRoot\env.ps1"
$d = [IO.File]::ReadAllText($Json) | ConvertFrom-Json -AsHashtable
New-Item -ItemType Directory -Force "$Out\msg\zhocn", "$Out\event", "$Out\script\talk" | Out-Null
function Read-Dcx($p, [ref]$t) { , [byte[]][SoulsFormats.DCX]::Decompress([IO.File]::ReadAllBytes($p), $t) }
function New-Cmd($c) { [SoulsFormats.ESD+CommandCall]::new([int]$c[0], [int]$c[1], [byte[][]]@(foreach ($a in $c[2]) { , [Convert]::FromHexString($a) })) }
function New-Cond($c) { $x = [SoulsFormats.ESD+Condition]::new(); $x.Evaluator = [Convert]::FromHexString($c[0]); if ($null -ne $c[1]) { $x.TargetState = [long]$c[1] }; foreach ($p in $c[2]) { $x.PassCommands.Add((New-Cmd $p)) }; $x }
# 1. talk script: new menus + one line in the grace menu
$t = $null; $n = 'script\talk\m00_00_00_00.talkesdbnd.dcx'; $b = [SoulsFormats.BND4]::Read((Read-Dcx "$Game\mod\$n" ([ref]$t)))
$f = $b.Files | Where-Object { $_.Name -like '*t000001000.esd' }; $e = [SoulsFormats.ESD]::Read($f.Bytes)
foreach ($g in $d.groups.Keys) {
    if ($e.StateGroups.ContainsKey([long]$g)) { throw "group $g exists" }
    $G1 = [Collections.Generic.Dictionary[long, SoulsFormats.ESD+State]]::new()
    foreach ($s in ($d.groups[$g].Keys | Sort-Object { [int]$_ })) { $q = [SoulsFormats.ESD+State]::new(); foreach ($c in $d.groups[$g][$s][0]) { $q.EntryCommands.Add((New-Cmd $c)) }; foreach ($c in $d.groups[$g][$s][1]) { $q.Conditions.Add((New-Cond $c)) }; $G1.Add([long]$s, $q) }
    $e.StateGroups.Add([long]$g, $G1)
}
$m = $e.StateGroups[[long]$d.main]; $hex = { param($x) [Convert]::ToHexString($x) }; $v = { param($x) [BitConverter]::ToString([byte[]](0x82) + [BitConverter]::GetBytes([int]$x) + [byte[]](0xA1)) -replace '-' }
$list = @($m.Values | Where-Object { $_.EntryCommands | Where-Object { $_.CommandBank -eq 1 -and $_.CommandID -eq 19 -and (& $hex $_.Arguments[1]) -eq (& $v 15000540) } }); if ($list.Count -ne 1) { throw 'grace menu list not found' }
$pick = @($m.Values | Where-Object { $_.Conditions.Count -gt 10 }); if ($pick.Count -ne 1) { throw 'grace menu choice not found' }
if ($pick[0].Conditions | Where-Object { (& $hex $_.Evaluator) -like "5784$([Convert]::ToHexString([byte[]](64 + $d.item)))95A1" -or (& $hex $_.Evaluator) -like "578482$([Convert]::ToHexString([BitConverter]::GetBytes([int]$d.item)))95A1" }) { throw 'menu number in use' }
$back = ($m.Keys | Where-Object { $m[$_].EntryCommands | Where-Object { $_.CommandBank -eq 6 -and $_.CommandID -eq 2147483557 } }); $ret = $m[$back].Conditions[0].TargetState
$new = [long](($m.Keys | Measure-Object -Maximum).Maximum + 1); $q = [SoulsFormats.ESD+State]::new(); $q.EntryCommands.Add((New-Cmd @(6, $d.top, @()))); $q.Conditions.Add((New-Cond @('b9ba96a1', $ret, @()))); $m.Add($new, $q)
# right below 升级: a grace list shows 12 lines at most and the Convergence fills them all
$list[0].EntryCommands.Add((New-Cmd @(1, 19, @((& $v $d.item), (& $v $d.title), (& $v -1)))))
$last = $pick[0].Conditions.Count - 1; if ((& $hex $pick[0].Conditions[$last].Evaluator) -ne '41A1') { throw 'unexpected last choice' }
$pick[0].Conditions.Insert($last, (New-Cond @(("5784" + (& $v $d.item).Substring(0, 10) + '95A1'), $new, @())))
$sorted = [Collections.Generic.Dictionary[long, Collections.Generic.Dictionary[long, SoulsFormats.ESD+State]]]::new(); foreach ($k in ($e.StateGroups.Keys | Sort-Object)) { $sorted.Add($k, $e.StateGroups[$k]) }; $e.StateGroups = $sorted
$f.Bytes = $e.Write(); $b.Write("$Out\$n", $t); "grace menu: state $new returns to $ret, groups $($e.StateGroups.Count)"
# 2. event script
$n = 'event\common.emevd.dcx'; $e = [SoulsFormats.EMEVD]::Read((Read-Dcx "$Game\mod\$n" ([ref]$t))); $z = $e.Events | Where-Object ID -EQ 0
foreach ($id in ($d.events.Keys | Sort-Object { [int]$_ })) {
    if ($e.Events | Where-Object ID -EQ ([long]$id)) { throw "event $id exists" }
    $x = [SoulsFormats.EMEVD+Event]::new([long]$id, [SoulsFormats.EMEVD+Event+RestBehaviorType]::Restart)
    foreach ($i in $d.events[$id]) { $x.Instructions.Add([SoulsFormats.EMEVD+Instruction]::new([int]$i[0], [int]$i[1], [byte[]][Convert]::FromHexString($i[2]))) }
    $e.Events.Add($x); $z.Instructions.Add([SoulsFormats.EMEVD+Instruction]::new(2000, 0, [byte[]]([BitConverter]::GetBytes(0) + [BitConverter]::GetBytes([int]$id) + [BitConverter]::GetBytes(0))))
}
$e.Write("$Out\$n", $t); "events $($e.Events.Count)"
# 3. texts
$n = 'msg\zhocn\menu_dlc02.msgbnd.dcx'; $b = [SoulsFormats.BND4]::Read((Read-Dcx "$Game\mod\$n" ([ref]$t))); $f = @($b.Files | Where-Object { [IO.Path]::GetFileName($_.Name) -eq 'EventTextForTalk.fmg' }); if ($f.Count -ne 1) { throw 'EventTextForTalk.fmg not unique' }
$g = [SoulsFormats.FMG]::Read($f[0].Bytes); $have = [Collections.Generic.HashSet[int]]::new(); foreach ($x in $g.Entries) { [void]$have.Add($x.ID) }
foreach ($k in $d.texts.Keys) { if (!$have.Add([int]$k)) { throw "text $k exists" }; $g.Entries.Add([SoulsFormats.FMG+Entry]::new([int]$k, $d.texts[$k])) }
$g.Entries.Sort([Comparison[SoulsFormats.FMG+Entry]] { param($a, $b) $a.ID.CompareTo($b.ID) }); $f[0].Bytes = $g.Write(); $b.Write("$Out\$n", $t); "menu texts $($g.Entries.Count)"
