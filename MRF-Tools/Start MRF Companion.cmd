@echo off
cd /d "%~dp0"
python -B companion.py
if errorlevel 1 pause
