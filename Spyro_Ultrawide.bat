@echo off
rem Opens the launcher / settings window. -ExecutionPolicy Bypass only applies to this run.
start "" powershell -NoProfile -STA -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0SpyroUltrawide_Launcher.ps1"
