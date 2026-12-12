@echo off
rem Put in Spyro's Steam launch options:  "PATH\Spyro_Auto.bat" %command%
rem 1) starts the fix in the background (no window); it exits with the game
rem 2) starts the game normally with the command given by Steam (%*)
start "" powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0SpyroUltrawide_Launcher.ps1" -Auto
start "" %*
exit
