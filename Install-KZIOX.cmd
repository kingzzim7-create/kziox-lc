@echo off
rem Installs KZIOX LC: copies the launcher to %LOCALAPPDATA%\KZIOX LC and adds Desktop + Start menu shortcuts.
rem (Runs Install-KZIOX.ps1 next to this file; nothing is downloaded here.)
powershell -NoProfile -ExecutionPolicy Bypass -File "%~dp0Install-KZIOX.ps1"
if errorlevel 1 (echo. & echo Install failed - see the message above. & pause & exit /b 1)
echo.
echo KZIOX LC is installed. Open it from the Desktop icon.
timeout /t 5 >nul
