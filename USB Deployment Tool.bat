@echo off
setlocal EnableDelayedExpansion
rem 切到腳本所在目錄，避免 cwd 不同找不到核心組件
pushd "%~dp0"

rem =======================================================================
rem  Universal Software Bootstrap (USB) 萬用軟體前導程式
rem  ----------------------------------------------------------------------
rem  Component: [USP Deployment Tool / 部署工具]
rem  Function: Distribute core scripts and rename INI files automatically
rem            自動分發核心腳本並重命名 INI 檔案
rem  Copyright (c) 2026 Charles Nextime
rem  Licensed under the GNU General Public License v3.0
rem =======================================================================

:: [Config / 設定區]
:: Target root directory / 目標根目錄
set "DestRoot=D:\portable"
rem 可用第一個參數指定目標根目錄，例如: "USB Deployment Tool.bat" E:\portable
if not "%~1"=="" set "DestRoot=%~1"

:: Core components / 核心組件檔案
set "CoreVBS=0start.vbs"
set "CoreBAT=start.bat"
set "ConfigPath=config"

echo [%date% %time%] Starting deployment / 開始部署作業...
echo ----------------------------------------------------
echo Core Launcher  / 前導程式名 : %CoreBAT%
echo Target Root    / 目標根目錄 : %DestRoot%
echo Config Folder  / 設定檔目錄 : %ConfigPath%

:: 1. Check if core components exist / 檢查核心組件是否存在
if not exist "%CoreVBS%" (
    echo [Error] Cannot find %CoreVBS%
    echo [錯誤] 找不到 %CoreVBS%
    pause & popd & exit /b 1
)
if not exist "%CoreBAT%" (
    echo [Error] Cannot find %CoreBAT%
    echo [錯誤] 找不到 %CoreBAT%
    pause & popd & exit /b 1
)
if not exist "%ConfigPath%\" (
    echo [Error] Cannot find config directory
    echo [錯誤] 找不到 config 目錄
    pause & popd & exit /b 1
)

rem Scan for config files / 列出待處理清單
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
    echo [錯誤] config 目錄內沒有 .ini 檔案
    pause & popd & exit /b 1
)
echo Files found / 找到清單: !FullList!
echo ----------------------------------------------------------
echo Please confirm the data above / 請確認以上部署資料
echo.
pause
echo.

set "FailCount=0"
set "OkCount=0"

:: 2. Iterate through all .ini files in config folder / 遍歷 config 資料夾下所有 .ini
for %%F in (config\*.ini) do (
    set "ProgName=%%~nF"
    set "TargetDir=%DestRoot%\!ProgName!"
    
    echo Deploying / 正在部署: !ProgName!
    
    :: Create target directory if not exists / 建立目標目錄
    if not exist "!TargetDir!" (
        mkdir "!TargetDir!" 2>nul
        if errorlevel 1 (
            echo    - [FAIL] Cannot create directory / 無法建立目錄: !TargetDir!
            set /a FailCount+=1
        ) else (
            echo    - Directory created / 已建立目錄: !TargetDir!
        )
    )
    
    :: A. Copy and rename INI to start.ini / 複製並重命名 INI 為 start.ini（覆寫前備份 .bak）
    if exist "!TargetDir!\start.ini" copy /y "!TargetDir!\start.ini" "!TargetDir!\start.ini.bak" >nul
    copy /y "%%F" "!TargetDir!\start.ini" >nul
    if errorlevel 1 (
        echo    - [FAIL] Config / 設定檔: %%~nxF
        set /a FailCount+=1
    ) else (
        echo    - [OK] Config / 設定檔: %%~nxF -^> start.ini
        set /a OkCount+=1
    )

    :: B. Copy Core VBS / 複製核心 VBS（覆寫前備份 .bak）
    if exist "!TargetDir!\%CoreVBS%" copy /y "!TargetDir!\%CoreVBS%" "!TargetDir!\%CoreVBS%.bak" >nul
    copy /y "%CoreVBS%" "!TargetDir!\" >nul
    if errorlevel 1 (
        echo    - [FAIL] Core component / 核心組件: %CoreVBS%
        set /a FailCount+=1
    ) else (
        echo    - [OK] Core component / 核心組件: %CoreVBS%
        set /a OkCount+=1
    )

    :: C. Copy Core BAT / 複製核心 BAT（覆寫前備份 .bak）
    if exist "!TargetDir!\%CoreBAT%" copy /y "!TargetDir!\%CoreBAT%" "!TargetDir!\%CoreBAT%.bak" >nul
    copy /y "%CoreBAT%" "!TargetDir!\" >nul
    if errorlevel 1 (
        echo    - [FAIL] Core component / 核心組件: %CoreBAT%
        set /a FailCount+=1
    ) else (
        echo    - [OK] Core component / 核心組件: %CoreBAT%
        set /a OkCount+=1
    )
    
    echo ----------------------------------------------------
)

echo Deployment completed / 部署完成！成功 !OkCount! 項，失敗 !FailCount! 項。
if not "!FailCount!"=="0" echo [Warning] Some items failed, check messages above / 有項目失敗，請看上方訊息
pause
popd
if not "!FailCount!"=="0" exit /b 1
exit /b 0