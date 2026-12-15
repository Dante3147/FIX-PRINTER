@echo off
title FIX-PRINTER GUI
powershell -NoProfile -ExecutionPolicy Bypass -WindowStyle Hidden -File "%~dp0FIX-PRINTER-GUI.ps1"
if %errorlevel% neq 0 pause
