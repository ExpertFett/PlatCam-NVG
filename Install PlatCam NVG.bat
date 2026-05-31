@echo off
REM Launches the PlatCam NVG installer (a small window with Install/Uninstall).
REM It self-elevates (UAC) because DCS lives under Program Files.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0PlatCamNVG-Installer.ps1"
