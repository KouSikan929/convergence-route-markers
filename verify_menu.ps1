# reads the built files back, lists every difference from the Convergence's own files and dumps the new parts for verify_menu.py
param([string]$Game, [string]$Out, [string]$Dump)
. "$PSScriptRoot\env.ps1"
$hex = { param($x) [Convert]::ToHexString([byte[]]$x) }
function Read-Dcx($p) { $t = $null; , [byte[]][SoulsFormats.DCX]::Decompress([IO.File]::ReadAllBytes($p), [ref]$t) }
function Get-Cmd2($c) { "$($c.CommandBank):$($c.CommandID)(" + (($c.Arguments | ForEach-Object { & $hex $_ }) -join ',') + ')' }
function Get-Cond2($c) { @{ eval = (& $hex $c.Evaluator); to = $c.TargetState; pass = @($c.PassCommands | ForEach-Object { Get-Cmd2 $_ }); sub = $c.Subconditions.Count } }
function Get-State2($s) { @{ entry = @($s.EntryCommands | ForEach-Object { Get-Cmd2 $_ }); exit = @($s.ExitCommands | ForEach-Object { Get-Cmd2 $_ }); while = @($s.WhileCommands | ForEach-Object { Get-Cmd2 $_ }); cond = @($s.Conditions | ForEach-Object { Get-Cond2 $_ }) } }
function Get-Ev($v) { "$($v.RestBehavior)|$($v.Parameters.Count)|" + (($v.Instructions | ForEach-Object { "$($_.Bank)[$($_.ID)]$(& $hex $_.ArgData)$($_.Layer)" }) -join ';') }
$res = @{}
$n = 'script\talk\m00_00_00_00.talkesdbnd.dcx'; $a = [SoulsFormats.BND4]::Read((Read-Dcx "$Game\mod\$n")); $b = [SoulsFormats.BND4]::Read((Read-Dcx "$Out\$n"))
"talk files $($a.Files.Count)/$($b.Files.Count); differ: " + ((0..($a.Files.Count - 1) | Where-Object { $a.Files[$_].Name -ne $b.Files[$_].Name -or (& $hex $a.Files[$_].Bytes) -cne (& $hex $b.Files[$_].Bytes) } | ForEach-Object { [IO.Path]::GetFileName($a.Files[$_].Name) }) -join ',')
$p = [SoulsFormats.ESD]::Read(($a.Files | Where-Object Name -Like '*t000001000.esd').Bytes); $q = [SoulsFormats.ESD]::Read(($b.Files | Where-Object Name -Like '*t000001000.esd').Bytes)
$res.groups = @{}; $chg = @()
foreach ($g in $q.StateGroups.Keys) { if (!$p.StateGroups.ContainsKey($g)) { $res.groups["$g"] = @{}; foreach ($s in $q.StateGroups[$g].Keys) { $res.groups["$g"]["$s"] = Get-State2 $q.StateGroups[$g][$s] } ; continue }
    foreach ($s in $q.StateGroups[$g].Keys) { $new = ConvertTo-Json (Get-State2 $q.StateGroups[$g][$s]) -Depth 9 -Compress; $old = if ($p.StateGroups[$g].ContainsKey($s)) { ConvertTo-Json (Get-State2 $p.StateGroups[$g][$s]) -Depth 9 -Compress } else { 'NEW' }; if ($new -cne $old) { $chg += "$g/$s$(if($old -eq 'NEW'){' (new)'})"; $res["main$s"] = Get-State2 $q.StateGroups[$g][$s]; if ($old -ne 'NEW') { $res["old$s"] = Get-State2 $p.StateGroups[$g][$s] } } } }
"old menus lost: $(@($p.StateGroups.Keys | Where-Object { !$q.StateGroups.ContainsKey($_) }).Count); changed states: $($chg -join ', '); new menus: $($res.groups.Count)"
$n = 'event\common.emevd.dcx'; $p = [SoulsFormats.EMEVD]::Read((Read-Dcx "$Game\mod\$n")); $q = [SoulsFormats.EMEVD]::Read((Read-Dcx "$Out\$n")); $old = @{}; foreach ($v in $p.Events) { $old[$v.ID] = Get-Ev $v }
$res.events = @{}; $chg = @(); foreach ($v in $q.Events) { if (!$old.ContainsKey($v.ID)) { $res.events["$($v.ID)"] = @($v.Instructions | ForEach-Object { , @($_.Bank, $_.ID, (& $hex $_.ArgData)) }) } elseif ((Get-Ev $v) -cne $old[$v.ID]) { $chg += $v.ID; $res.startOk = (Get-Ev $v).StartsWith($old[$v.ID]); $res.starts = @($v.Instructions | Select-Object -Skip ($p.Events | Where-Object ID -EQ $v.ID).Instructions.Count | ForEach-Object { & $hex $_.ArgData }) } }
"event scripts $($p.Events.Count)/$($q.Events.Count); old ones changed: $($chg -join ',') (only appended: $($res.startOk), $($res.starts.Count) lines)"
$n = 'msg\zhocn\menu_dlc02.msgbnd.dcx'; $a = [SoulsFormats.BND4]::Read((Read-Dcx "$Game\mod\$n")); $b = [SoulsFormats.BND4]::Read((Read-Dcx "$Out\$n"))
$d = @(0..($a.Files.Count - 1) | Where-Object { (& $hex $a.Files[$_].Bytes) -cne (& $hex $b.Files[$_].Bytes) }); "text files $($a.Files.Count)/$($b.Files.Count); differ: " + (($d | ForEach-Object { [IO.Path]::GetFileName($a.Files[$_].Name) }) -join ',')
$o = @{}; foreach ($x in [SoulsFormats.FMG]::Read($a.Files[$d[0]].Bytes).Entries) { $o[$x.ID] = $x.Text }; $res.texts = @{}; $bad = 0; $m = @{}; foreach ($x in [SoulsFormats.FMG]::Read($b.Files[$d[0]].Bytes).Entries) { $m[$x.ID] = 1; if ($o.ContainsKey($x.ID)) { if ($o[$x.ID] -cne $x.Text) { $bad++ } } else { $res.texts["$($x.ID)"] = $x.Text } }
"old texts changed or lost: $($bad + @($o.Keys | Where-Object { !$m[$_] }).Count); new: $($res.texts.Count)"
[IO.File]::WriteAllText($Dump, (ConvertTo-Json $res -Depth 12 -Compress))
