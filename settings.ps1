# Paths. To change them, put the same lines with your own values in local.ps1 (not in git).
$game = 'C:\Program Files (x86)\Steam\steamapps\common\ELDEN RING\Game'     # folder with Start_Convergence.bat, mod and oo2core_6_win64.dll
$sf = "$PSScriptRoot\lib"          # SoulsFormats.dll with BouncyCastle.Cryptography.dll, ZstdNet.dll, SoulsOodleLib.dll and x64\libzstd.dll
$py = 'python'; $pw = 'pwsh'       # Python 3.10+ and PowerShell 7
if (Test-Path "$PSScriptRoot\local.ps1") { . "$PSScriptRoot\local.ps1" }
