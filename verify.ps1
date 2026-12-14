# compare a built package with the Convergence's own files: only the intended additions may differ
param([string]$Game, [string]$Pkg, [string]$Json, [string]$Def)
. "$PSScriptRoot\env.ps1"
function Get-Hash1([byte[]]$b) { [Convert]::ToHexString([Security.Cryptography.SHA256]::HashData($b)) }
$d = [IO.File]::ReadAllText($Json) | ConvertFrom-Json -AsHashtable
$a = Open-Regulation "$Game\mod\regulation.bin"; $b = Open-Regulation "$Pkg\regulation.bin"
"version $($a.Version) / $($b.Version), params $($a.Files.Count) / $($b.Files.Count)"
$diff = for ($i = 0; $i -lt $a.Files.Count; $i++) { if ($a.Files[$i].Name -ne $b.Files[$i].Name -or (Get-Hash1 $a.Files[$i].Bytes) -ne (Get-Hash1 $b.Files[$i].Bytes)) { [IO.Path]::GetFileName($a.Files[$i].Name) } }
"params that differ: $($diff -join ', ')"
$xd = [SoulsFormats.PARAMDEF]::XmlDeserialize($Def)
$read = { param($r) $f = $r.Files | Where-Object { [IO.Path]::GetFileNameWithoutExtension($_.Name) -eq 'WorldMapPointParam' }; $p = [SoulsFormats.PARAM]::Read($f.Bytes); $p.ApplyParamdef($xd); $h = [ordered]@{}; foreach ($w in $p.Rows) { $o = [ordered]@{}; foreach ($c in $w.Cells) { $o[$c.Def.InternalName] = if ($c.Value -is [Array]) { $c.Value -join ' ' } else { $c.Value } }; $h["$($w.ID)"] = $o }; $h }
$A1 = & $read $a; $B1 = & $read $b; $bad = 0
foreach ($k in $A1.Keys) { foreach ($n in $A1[$k].Keys) { if ("$($A1[$k][$n])" -cne "$($B1[$k][$n])") { $bad++ } } }
"old rows changed: $bad; new rows: $($B1.Count - $A1.Count)"
$bad = 0; foreach ($q in $d.rows) { $r = $B1["$($q.id)"]; foreach ($k in $q.Keys) { if ($k -ne 'id' -and [math]::Abs([double]$r[$k] - [double]$q[$k]) -gt .01) { $bad++ } } }; "new rows differing from the plan: $bad"
"fields where every old row has one and the same value, but ours does not:"
$new = @($d.rows | ForEach-Object { $B1["$($_.id)"] })
foreach ($n in $A1[0].Keys) { $o = @($A1.Values | ForEach-Object { "$($_[$n])" } | Sort-Object -Unique); $w = @($new | ForEach-Object { "$($_[$n])" } | Sort-Object -Unique)
  if ($o.Count -le 6 -and $w.Count -le 6) { $miss = @($w | Where-Object { $_ -notin $o }); $top = ($A1.Values | Group-Object { "$($_[$n])" } | Sort-Object Count -Descending | Select-Object -First 3 | ForEach-Object { "$($_.Name)x$($_.Count)" }) -join ' '; if ($miss -or ($top -notlike "$($w[0])x*")) { "   $n old[$top] new[$($w -join ' ')]" } } }
$ta = [SoulsFormats.BND4]::Read("$Game\mod\msg\zhocn\item_dlc02.msgbnd.dcx"); $tb = [SoulsFormats.BND4]::Read("$Pkg\msg\zhocn\item_dlc02.msgbnd.dcx")
$diff = for ($i = 0; $i -lt $ta.Files.Count; $i++) { if ($ta.Files[$i].ID -ne $tb.Files[$i].ID -or (Get-Hash1 $ta.Files[$i].Bytes) -ne (Get-Hash1 $tb.Files[$i].Bytes)) { [IO.Path]::GetFileName($ta.Files[$i].Name) } }
"texts that differ: $($diff -join ', ')"
$g = { param($x) $h = @{}; foreach ($e in [SoulsFormats.FMG]::Read(($x.Files | Where-Object { $_.Name -like '*\PlaceName.fmg' }).Bytes).Entries) { $h[$e.ID] = $e.Text }; $h }; $fa = & $g $ta; $fb = & $g $tb
"old texts changed: $(@($fa.Keys | Where-Object { $fa[$_] -cne $fb[$_] }).Count); new texts wrong: $(@($d.texts.Keys | Where-Object { $fb[[int]$_] -cne $d.texts[$_] }).Count)"
$miss = 0; foreach ($r in $new) { foreach ($j in 1..8) { $t = [int]$r["textId$j"]; if ($t -gt 0 -and !$fb.ContainsKey($t)) { $miss++ } } }; "rows with a missing text: $miss"
"markup in the Convergence's own map texts: $(@($fa.Values | Where-Object { $_ -like '*<*' }).Count)  e.g. $(($fa.Values | Where-Object { $_ -like '*<*' } | Select-Object -First 3) -join ' | ')"
