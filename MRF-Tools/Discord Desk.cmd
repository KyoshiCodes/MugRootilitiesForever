@echo off
cd /d "%~dp0"
python -B discord_desk.py
if errorlevel 1 pause
