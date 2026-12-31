@echo off
setlocal EnableDelayedExpansion

rem =======================================================================
rem  This script enters the app directory and triggers the silent launcher.
rem  ----------------------------------------------------------------------
rem  Component: [Entry Loader
rem  Copyright (c) 2026 Charles Nextime
rem  Licensed under the GNU General Public License v3.0
rem =======================================================================

rem --- [Configuration
rem Target directory name
set "RunPath=SyncBackFree"
rem Silent launcher filename
set "RunVBS=0start.vbs"
rem ------------------------------

rem 1. Define drive letter for portable use (e.g., E:)
rem 1.
set "MyDrive=%~d0"
set "MY_DRIVE=%MyDrive%"
set "USB=%MyDrive%"

rem 2. Enter the target application directory
rem 2.
if exist "%~dp0%RunPath%" (
    cd /d "%~dp0%RunPath%"
) else (
    echo [Error] Target directory not found: %RunPath%
    echo [] : %RunPath%
    pause & exit /b 1
)

rem 3. Execute VBS via 'start' to ensure the CMD window closes instantly
rem 3.  start  VBS
if exist "%RunVBS%" (
    start "" "%RunVBS%"
) else (
    echo [Error] Cannot find silent launcher: %RunVBS%
    echo [] : %RunVBS%
    pause & exit /b 1
)

exit /b 0