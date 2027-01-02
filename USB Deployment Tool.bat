@echo off
setlocal EnableDelayedExpansion
rem  cwd
pushd "%~dp0"

rem =======================================================================
rem  Universal Software Bootstrap (USB)
rem  ----------------------------------------------------------------------
rem  Component: [USP Deployment Tool
rem  Function: Distribute core scripts and rename INI files automatically
rem             INI
rem  Copyright (c) 2026 Charles Nextime
rem  Licensed under the GNU General Public License v3.0
rem =======================================================================

:: [Config
:: Target root directory
set "DestRoot=D:\portable"
rem : "USB Deployment Tool.bat" E:\portable
if not "%~1"=="" set "DestRoot=%~1"

:: Core components
set "CoreVBS=0start.vbs"
set "CoreBAT=start.bat"
set "ConfigPath=config"

echo [%date% %time%] Starting deployment
echo ----------------------------------------------------
echo Core Launcher  : %CoreBAT%
echo Target Root    : %DestRoot%
echo Config Folder  : %ConfigPath%

:: 1. Check if core components exist
if not exist "%CoreVBS%" (
    echo [Error] Cannot find %CoreVBS%
    echo []  %CoreVBS%
    pause & popd & exit /b 1
)
if not exist "%CoreBAT%" (
    echo [Error] Cannot find %CoreBAT%
    echo []  %CoreBAT%
    pause & popd & exit /b 1
)
if not exist "%ConfigPath%\" (
    echo [Error] Cannot find config directory
    echo []  config
    pause & popd & exit /b 1
)

rem Scan for config files
set "FullList="
for %%F in (%ConfigPath%\*.ini) do (
    if "!FullList!"=="" (
        set "FullList=%%~nxF"
    ) else (
        set "FullList=!FullList! %%~nxF"
    )
)

if "!FullList!"=="" (
    echo [Error] No .ini files in config directory
    echo [] config  .ini
    pause & popd & exit /b 1
)
echo Files found    : !FullList!
echo ----------------------------------------------------------
echo Please confirm the data above
echo.
pause
echo.

set "FailCount=0"
set "OkCount=0"
set "SkipCount=0"

:: 2. Iterate through all .ini files in config folder
for %%F in (config\*.ini) do (
    set "ProgName=%%~nF"
    set "TargetDir=%DestRoot%\!ProgName!"
    
    echo Deploying
    
    ::  / Only deploy to existing folders
    if not exist "!TargetDir!\" (
        echo    - [SKIP] Folder not found, skipped
        set /a SkipCount+=1
    ) else (

    :: A. Copy and rename INI to start.ini
    if exist "!TargetDir!\start.ini" copy /y "!TargetDir!\start.ini" "!TargetDir!\start.ini.bak" >nul
    copy /y "%%F" "!TargetDir!\start.ini" >nul
    if errorlevel 1 (
        echo    - [FAIL] Config
        set /a FailCount+=1
    ) else (
        echo    - [OK] Config
        set /a OkCount+=1
    )

    :: B. Copy Core VBS
    if exist "!TargetDir!\%CoreVBS%" copy /y "!TargetDir!\%CoreVBS%" "!TargetDir!\%CoreVBS%.bak" >nul
    copy /y "%CoreVBS%" "!TargetDir!\" >nul
    if errorlevel 1 (
        echo    - [FAIL] Core component
        set /a FailCount+=1
    ) else (
        echo    - [OK] Core component
        set /a OkCount+=1
    )

    :: C. Copy Core BAT
    if exist "!TargetDir!\%CoreBAT%" copy /y "!TargetDir!\%CoreBAT%" "!TargetDir!\%CoreBAT%.bak" >nul
    copy /y "%CoreBAT%" "!TargetDir!\" >nul
    if errorlevel 1 (
        echo    - [FAIL] Core component
        set /a FailCount+=1
    ) else (
        echo    - [OK] Core component
        set /a OkCount+=1
    )
    
    :: D. Copy profile tool if present (optional)
    if exist "USB-Profile-Tool.bat" (
        if exist "!TargetDir!\USB-Profile-Tool.bat" copy /y "!TargetDir!\USB-Profile-Tool.bat" "!TargetDir!\USB-Profile-Tool.bat.bak" >nul
        copy /y "USB-Profile-Tool.bat" "!TargetDir!\" >nul
        if errorlevel 1 (
            echo    - [FAIL] USB-Profile-Tool.bat
            set /a FailCount+=1
        ) else (
            echo    - [OK] USB-Profile-Tool.bat
            set /a OkCount+=1
        )
    )
    :: E. Copy lang.ini if present / Chinese messages (optional)
    if exist "lang.ini" (
        if exist "!TargetDir!\lang.ini" copy /y "!TargetDir!\lang.ini" "!TargetDir!\lang.ini.bak" >nul
        copy /y "lang.ini" "!TargetDir!\" >nul
        if errorlevel 1 (
            echo    - [FAIL] lang.ini
            set /a FailCount+=1
        ) else (
            echo    - [OK] lang.ini
            set /a OkCount+=1
        )
    )
    )
    echo ----------------------------------------------------
)

echo Deployment completed. OK !OkCount!, FAIL !FailCount!, SKIP !SkipCount!.
if not "!FailCount!"=="0" echo [Warning] Some items failed, check messages above
pause
popd
if not "!FailCount!"=="0" exit /b 1
exit /b 0