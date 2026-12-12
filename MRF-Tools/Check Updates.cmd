@echo off
cd /d "%~dp0"
echo Online checks contact GitHub for supported projects and CurseForge if a key is configured.
choice /C YN /M "Check online as well as local files"
if errorlevel 2 (python -B updates.py) else (python -B updates.py --online)
if errorlevel 1 pause
