# loads SoulsFormats into PowerShell 7; dot-sourced by the pack and verify scripts
. "$PSScriptRoot\settings.ps1"
$ErrorActionPreference = 'Stop'
foreach ($lib in 'BouncyCastle.Cryptography.dll', 'ZstdNet.dll', 'SoulsOodleLib.dll', 'SoulsFormats.dll') { [void][Reflection.Assembly]::LoadFrom("$sf\$lib") }
[void][Runtime.InteropServices.NativeLibrary]::Load("$sf\x64\libzstd.dll")
[void][Runtime.InteropServices.NativeLibrary]::Load("$game\oo2core_6_win64.dll")      # the game's own compressor
function Open-Regulation([string]$path) { [SoulsFormats.Cryptography.RegulationDecryptor]::DecryptERRegulation($path) }
