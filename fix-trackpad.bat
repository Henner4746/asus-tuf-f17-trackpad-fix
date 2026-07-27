@echo off
title ASUS TUF F17 Trackpad Fix
cd /d "%~dp0"

net session >nul 2>&1
if %errorlevel% neq 0 (
    echo Requesting administrator privileges...
    powershell.exe -NoProfile -ExecutionPolicy Bypass -Command "Start-Process -FilePath '%~f0' -Verb RunAs"
    exit /b
)

echo ========================================
echo  ASUS TUF Gaming F17 Trackpad Fix
echo ========================================
echo.
echo Running with administrator privileges.
echo.
powershell.exe -NoProfile -ExecutionPolicy Bypass -File "%~dp0fix-trackpad.ps1"
echo.
pause
