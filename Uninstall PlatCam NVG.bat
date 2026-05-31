@echo off
REM One-click uninstall: removes the PlatCam NVG shader patch and restores DCS.
REM Self-elevates (UAC). Asks to confirm, then clears the shader cache.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0PlatCamNVG-Installer.ps1" -Uninstall
