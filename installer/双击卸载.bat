@echo off
if not exist "%~dp0data\setup.ps1" goto unzip
set "PS=%SystemRoot%\System32\WindowsPowerShell\v1.0\powershell.exe"
if exist "%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe" set "PS=%SystemRoot%\Sysnative\WindowsPowerShell\v1.0\powershell.exe"
"%PS%" -NoProfile -ExecutionPolicy Bypass -File "%~dp0data\setup.ps1" -Remove
exit /b
:unzip
chcp 65001 >nul
echo.
echo   请先把压缩包全部解压出来，再双击这个文件。
echo   (Please unzip the whole archive first.)
echo.
pause
