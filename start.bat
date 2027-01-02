@echo off
setlocal EnableDelayedExpansion

rem =======================================================================
rem  Universal Software Bootstrap (USB)
rem  ----------------------------------------------------------------------
rem  Component: [
rem  Copyright (c) 2026 Charles Nextime
rem  Licensed under the GNU General Public License v3.0
rem  Revised 2026-12-28: high-risk fixes (checked copy/export before delete,
rem  mount-failure protection, RunExe absolute path, list parsing).
rem  Revised 2026-12-29: medium-risk fixes.
rem =======================================================================

rem (see README)
set "IniFile=start.ini"

rem (see README)
pushd "%~dp0"

rem (see README)
set "ActiveLog=%~dp0start_log.txt"
set "BakDataFolder=MyData"
set "StartDelay=5"
set "ErrorTimeout=5"
set "MonitorInterval=3"
set "RunArgs="
set "RunDir="
set "HostBackup=0"

rem ---
call :InitLanguage

rem ---
if exist "!IniFile!" (
    for /f "usebackq delims=" %%l in ("!IniFile!") do (
        for /f "tokens=1* delims==" %%a in ("%%l") do (
            set "preK=%%a" & set "preV=%%b"
            set "preK=!preK: =!"
            for /f "tokens=* delims= " %%y in ("!preV!") do set "preV=%%y"
            call :rtrim preV
            if /i "!preK!"=="Lang" set "Lang=!preV!"
            if /i "!preK!"=="StartLog" set "StartLogPre=!preV!"
        )
    )
)

rem ---
rem Lang=TW
if /i "!Lang!"=="TW" if exist "%~dp0lang.ini" call :load_lang "%~dp0lang.ini"
if defined StartLogPre set "ActiveLog=%~dp0!StartLogPre!"

call :log "============================================" "new"
call :log " !msg_log_header!: %date% %time%"
call :log " !msg_log_path!: %CD%"
call :log "============================================"

if not exist "!IniFile!" (
    set "msgContent=!msg_err_noini!"
    call :log "!msgContent!"    
    call :POPUP_MSG "!msgContent!" "!msg_title_err!" "1"
)
if defined FatalExit goto :fatal_exit

rem ---
call :log "!msg_step1!"
set "section="
set "SaveList=" & set "RegKeyList=" & set "DelList=" & set "KillList="
set "BeforeCMDList=" & set "AfterCMDList=" & set "AllowList="

for /f "usebackq delims=" %%l in ("%IniFile%") do (
    set "line=%%l"
    for /f "tokens=* delims= " %%z in ("!line!") do set "line=%%z"
    call :rtrim line
    set "firstChar=!line:~0,1!"
    
    if "!firstChar!"=="[" (
        set "section=!line:~1,-1!"
        set "section=!section: =!"
    ) else if not "!firstChar!"==";" if not "!firstChar!"=="#" if not "!line!"=="" (
        if /i "!section!"=="Config" (
            for /f "tokens=1* delims==" %%a in ("!line!") do (
                set "k=%%a" & set "v=%%b"
                set "k=!k: =!"
                for /f "tokens=* delims= " %%y in ("!v!") do set "v=%%y"
                call :rtrim v
                set "blocked=0"
                for %%b in (IniFile ActiveLog BakFolderName FullExe SaveList RegKeyList DelList KillList BeforeCMDList AfterCMDList AllowList section line PATH CD) do if /i "!k!"=="%%b" set "blocked=1"
                if "!blocked!"=="0" (
                    call set "v=!v!"
                    set "!k!=!v!"
                )
            )
        ) else (
            set "val=%%l"
            call set "val=!line!"
            if not "!val!"=="" if /i "!section!"=="SaveList"      set "SaveList=!SaveList! "!val!""
            if not "!val!"=="" if /i "!section!"=="RegList"       set "RegKeyList=!RegKeyList! "!val!""
            if not "!val!"=="" if /i "!section!"=="DelList"       set "DelList=!DelList! "!val!""
            if not "!val!"=="" if /i "!section!"=="KillList"      set "KillList=!KillList! "!val!""
            if /i "!section!"=="BeforeCMDList" set "BeforeCMDList=!BeforeCMDList!^|!line!"
            if /i "!section!"=="AfterCMDList"  set "AfterCMDList=!AfterCMDList!^|!line!"
            if not "!val!"=="" if /i "!section!"=="AllowList"     set "AllowList=!AllowList! "!val!""
        )
    )
)

call :dedupe_list SaveList
call :check_nested SaveList
for %%i in (!SaveList!) do (
    set "lp=%%~i"
    if not "!lp:~240!"=="" call :log "  - !msg_long_path! %%~i"
)

rem ---
if "!BakDataFolder!"=="" set "BakDataFolder=MyData"
if not "!BakDataFolder:\=!"=="!BakDataFolder!" set "BakDataFolder=MyData"
if not "!BakDataFolder:/=!"=="!BakDataFolder!" set "BakDataFolder=MyData"
if not "!BakDataFolder::=!"=="!BakDataFolder!" set "BakDataFolder=MyData"
call :check_num StartDelay 5
call :check_num ErrorTimeout 5
call :check_num MonitorInterval 3

rem ---
set "CheckError=0"
set "errorMsg="

rem RunExe
set "FullExe=%CD%\%RunExe%"
if "%RunExe:~1,1%"==":" set "FullExe=%RunExe%"
if "%RunExe:~0,2%"=="\\" set "FullExe=%RunExe%"
if "%RunExe%"=="" (
    set "CheckError=1"
    set "msg=!msg_err_norunexe!"
    call :log "!msg!"
    set "errorMsg=!errorMsg!!msg! ; "
) else if not exist "%FullExe%" (
    set "CheckError=1"
    set "msg=!msg_err_missingexe! %RunExe%"
    call :log "!msg!"
    set "errorMsg=!errorMsg!!msg! ; "
) else (
    if "%ExeTaskName%"=="" (
        for %%f in ("%RunExe%") do set "ExeTaskName=%%~nxf"
        call :log "!msg_warn_notaskname! !RunExe!
    )
)

if "%CheckError%"=="1" (
    set "finalMsg=!errorMsg!!msg_err_checkini!"
    call :POPUP_MSG "!finalMsg!" "!msg_title_err!" "1"
)
if defined FatalExit goto :fatal_exit

if /i "%~1"=="s" (
    set "Debug=0"
    set "ErrorTimeout=0"
    call :log "!msg_info_quiet!"
)

if "%MkLinkJ%"=="1" (
    set "UseOld=0"
    call :log "!msg_info_mklink!"
)

title Portable %ExeTaskName% !msg_title_launcher!
set "BakFolderName=%~dp0%BakDataFolder%"

rem ---
md "%~dp0.usb-lock" 2>nul
if errorlevel 1 (
    call :log "!msg_lock_exists!"
    call :POPUP_MSG "!msg_lock_exists!" "!msg_title_err!" "1"
)
if defined FatalExit goto :fatal_exit
set "LockHeld=1"

rem ---
if defined SaveList (
    for %%i in (!SaveList!) do (
        if exist "%%~i.usb-hostbak" if not exist "%%~i" (
            call :log "  - !msg_residue! %%~i.usb-hostbak"
            move "%%~i.usb-hostbak" "%%~i" >nul 2>&1
        )
        if exist "%%~i.usb-tmp" call :log "  - !msg_residue! %%~i.usb-tmp"
    )
)

rem ---
call :process_manager "%ExeTaskName%" "none"

if "!isFound!"=="1" (
    set "msgContent=!msg_err_running! !ExeTaskName!"
    call :log "!msgContent!"
    call :POPUP_MSG "!msgContent!" "!msg_title_err!" "1"
)
if defined FatalExit goto :fatal_exit

rem ---
if defined KillList (
    for %%k in (!KillList!) do (
        set "killed=0"
        for /L %%i in (1,1,5) do (
            if "!killed!"=="0" (
                call :process_manager "%%~k" "kill"
                tasklist /fi "IMAGENAME eq %%~k" /fo csv /nh | findstr /i /b /c:"\"%%~k\"" >nul
                if errorlevel 1 (
                    set "killed=1"
                ) else (
                    call :log "  - [!msg_wait!]: !msg_trying_kill! %%~k (%%i)..."
                    timeout /t %MonitorInterval% /nobreak >nul
                )
            )
        )
        if "!killed!"=="0" (
            set "msgContent=!msg_err_kill_failed! %%~k"
            call :log "!msgContent!"
            call :POPUP_MSG "!msgContent!" "!msg_title_warn!" "0"
        )
    )
)

rem ---
if defined BeforeCMDList (
    call :log "!msg_step3!"
    call :run_cmds "!BeforeCMDList!" "Before Launcher"
    if errorlevel 1 (
        set "msgContent=!msg_err_cmd_abort!"
        call :log "!msgContent!"
        call :POPUP_MSG "!msgContent!" "!msg_title_err!" "1"
    )
    if defined FatalExit goto :fatal_exit
) else (
    call :log "!msg_step3_skip!"
)

rem ---
call :host_backup_all
call :log "!msg_step2!"

if "%MkLinkJ%"=="1" (
    if defined SaveList (
        if not exist "%BakFolderName%" md "%BakFolderName%"
        for %%i in (!SaveList!) do (
            call :is_path_safe "%%~i"
            if errorlevel 1 (
                if not "%%~i"=="" call :log "  - [!msg_title_warn!] !msg_unsafe_path!: %%~i"
            ) else (
                call :link_engine "%%~i" "restore"
            )
        )
    )
) else (
    if defined SaveList (
        for %%i in (!SaveList!) do (
            call :is_path_safe "%%~i"
            if errorlevel 1 (
                if not "%%~i"=="" call :log "  - [!msg_title_warn!] !msg_unsafe_path!: %%~i"
            ) else (
                call :sync_engine "%%~i" "restore"
            )
        )
    )
)

if defined RegKeyList (
    call :log "!msg_reg_restore!"
    for %%r in (!RegKeyList!) do (
        set "rKey=%%~r"
        set "rKeyEsc=!rKey:_=__!"
        set "rFileName=%BakFolderName%\!rKeyEsc:\=_!.reg"
        if not exist "!rFileName!" if exist "%BakFolderName%\!rKey:\=_!.reg" set "rFileName=%BakFolderName%\!rKey:\=_!.reg"
        if exist "!rFileName!" (
            call :log "  - [!msg_restore_item!]: %%~r"
            call :reg_engine "%%~r" "restore"
            if !errorlevel!==0 (
                call :log "    => [!msg_success!]: !msg_reg_imported!
            ) else (
                call :log "    [!msg_title_warn!] !msg_err_code! !errorlevel!
            )
        ) else (
            call :log "  - [!msg_skip_item!]: %%~r (!msg_no_bak!)
        )
    )
)

rem ---
call :log "!msg_step4! %ExeTaskName%"

set "PushedDir="
if defined RunDir if exist "%RunDir%" (
    pushd "%RunDir%"
    set "PushedDir=1"
)
if "%StartWait%"=="1" (
    call :log "!msg_mode_wait!"
    start /wait "" "%FullExe%" %RunArgs%
) else (
    call :log "!msg_mode_loop!"
    start "" "%FullExe%" %RunArgs%
    call :log "!msg_info_waiting!"
    call :monitor_loop
)
if defined PushedDir popd

call :log "!msg_info_closed!"
timeout /t %MonitorInterval% /nobreak >nul

rem ---
call :log "!msg_step5!"

if defined KillList (
    call :log "!msg_info_killing!"
    for %%k in (!KillList!) do (
        set "postKilled=0"
        call :log "  - [!msg_check_proc!]: %%~k"
        for /L %%i in (1,1,5) do (
            if "!postKilled!"=="0" (
                call :process_manager "%%~k" "kill"
                tasklist /fi "IMAGENAME eq %%~k" /fo csv /nh | findstr /i /b /c:"\"%%~k\"" >nul
                if errorlevel 1 (
                    if %%i GTR 1 call :log "    => [!msg_success!]: %%~k !msg_info_ended! (%%i)
                    set "postKilled=1"
                ) else (
                    call :log "    [!] %%~k !msg_info_still_run! %%i..."
                    timeout /t %MonitorInterval% /nobreak >nul
                )
            )
        )
        if "!postKilled!"=="0" (
            set "msgContent=!msg_err_kill_final! %%~k"
            call :log "!msgContent!"
            call :POPUP_MSG "!msgContent!" "!msg_title_warn!" "0"
        )
    )
)

if "%UseOld%"=="1" (
    call :log "!msg_info_useold! %BakDataFolder%_old..."
    set "BakFolderNameOld=%BakFolderName%_old"
    if exist "!BakFolderNameOld!" rd /s /q "!BakFolderNameOld!"
    if exist "%BakFolderName%" rename "%BakFolderName%" "%BakDataFolder%_old"
)

if "%MkLinkJ%"=="1" (
    if defined SaveList (
        for %%i in (!SaveList!) do (
            call :is_path_safe "%%~i"
            if errorlevel 1 (
                if not "%%~i"=="" call :log "  - [!msg_title_warn!] !msg_unsafe_path!: %%~i"
            ) else (
                call :link_engine "%%~i" "backup"
            )
        )
    )
) else (
    if defined SaveList (
        if not exist "%BakFolderName%" md "%BakFolderName%"
        for %%i in (!SaveList!) do (
            call :is_path_safe "%%~i"
            if errorlevel 1 (
                if not "%%~i"=="" call :log "  - [!msg_title_warn!] !msg_unsafe_path!: %%~i"
            ) else (
                call :sync_engine "%%~i" "backup"
            )
        )
    )
)

if defined RegKeyList (
    if not exist "%BakFolderName%" md "%BakFolderName%"
    call :log "!msg_reg_cleanup!"
    for %%r in (!RegKeyList!) do (
        call :log "  - [!msg_bak_path!]: %%~r"
        call :reg_engine "%%~r" "backup"
        if errorlevel 1 (
            call :log "    !msg_export_fail_keep! %%~r"
        ) else (
        reg delete "%%~r" /f >nul 2>&1
        if !errorlevel!==0 (
            call :log "    => [!msg_success!]: !msg_reg_cleaned!
        ) else (
            reg query "%%~r" >nul 2>&1
            if !errorlevel!==0 (
                call :log "    [!msg_fail!]: !msg_err_reg_perm!
            ) else (
                call :log "    => [!msg_skip!]: !msg_no_reg_path!
            )
        )
        )
    )
)

call :log "!msg_info_cleaning!"
if defined DelList (
    for %%d in (!DelList!) do (
        set "target=%%~d"
        call :is_path_safe "!target!" && call :item_remover "!target!" "Item"
    )
)

call :host_restore_all

if defined AfterCMDList (
    call :log "  - [!msg_ext!]: !msg_step5_aftercmd!..."
    call :run_cmds "!AfterCMDList!" "After Launcher"
    if errorlevel 1 (
        set "msgContent=!msg_err_cmd_abort!"
        call :log "!msgContent!"
        call :POPUP_MSG "!msgContent!" "!msg_title_err!" "1"
    )
    if defined FatalExit goto :fatal_exit
)

call :log "!msg_finished!"
if defined LockHeld rd "%~dp0.usb-lock" 2>nul
if not defined StartLog if exist "!ActiveLog!" del /f /q "!ActiveLog!"

timeout /t %ErrorTimeout% /nobreak
goto :eof

rem (see README)
:fatal_exit
if defined LockHeld rd "%~dp0.usb-lock" 2>nul
timeout /t %ErrorTimeout% /nobreak >nul 2>&1
exit /b 1

rem ================================================================
rem (see README)
rem ================================================================

rem ---------------------------------------------------------------
rem  :load_lang <lang.ini>  Load message overrides (msg_ keys only)
rem ---------------------------------------------------------------
:load_lang
    for /f "usebackq tokens=1* delims==" %%a in ("%~1") do (
        set "lk=%%a"
        if /i "!lk:~0,4!"=="msg_" set "!lk!=%%b"
    )
goto :eof

:InitLanguage
        set "msg_log_header=Launch Log"
        set "msg_log_path=Directory"
        set "msg_title_err=Launcher Error"
        set "msg_title_warn=Launcher Warning"
        set "msg_title_launcher=Launcher"
        set "msg_err_noini=Error: Config file !IniFile! not found."
        set "msg_err_norunexe=[Error] RunExe parameter not set in INI."
        set "msg_err_missingexe=[Error] Executable not found:"
        set "msg_err_checkini=Please check "!IniFile!" content."
        set "msg_warn_notaskname=[Warning] ExeTaskName not set, using"
        set "msg_info_quiet=[Info] Quiet mode enabled, Debug disabled."
        set "msg_info_mklink=[Info] MkLinkJ enabled, UseOld disabled."
        set "msg_err_running=[Error] Program already running:"
        set "msg_step1=[1/5] Preparing environment and settings..."
        set "msg_step2=[3/5] Restoring settings and mounting..."
        set "msg_step3=[2/5] Executing BeforeCMDList..."
        set "msg_step3_skip=[2/5] No custom commands, skipping."
        set "msg_err_cmd_abort=[Abort] A command failed; execution cancelled."
        set "msg_step4=[4/5] Launching:"
        set "msg_step5=[5/5] Syncing back and cleaning up..."
        set "msg_wait=Wait"
        set "msg_trying_kill=Trying to terminate"
        set "msg_err_kill_failed=[Critical Error] Failed to kill process:"
        set "msg_err_kill_final=[Critical Warning] Could not kill process:"
        set "msg_reg_restore=[Registry] Restoring registry settings..."
        set "msg_restore_item=Restore Item"
        set "msg_skip_item=Skip Item"
        set "msg_no_bak=No backup found"
        set "msg_success=Success"
        set "msg_fail=Fail"
        set "msg_skip=Skip"
        set "msg_ext=Ext"
        set "msg_reg_imported=Settings imported"
        set "msg_err_code=Import failed with code"
        set "msg_mode_wait=[Monitor] Using start /wait (Passive)..."
        set "msg_mode_loop=[Monitor] Using tasklist loop (Active)..."
        set "msg_info_waiting=[Info] Monitoring, waiting for exit..."
        set "msg_info_closed=[End] Program terminated."
        set "msg_info_killing=[Info] Cleaning up background processes..."
        set "msg_check_proc=Check Proc"
        set "msg_info_ended=Terminated"
        set "msg_info_still_run=Still running, retrying kill"
        set "msg_info_useold=[Safety] Moving old backup to"
        set "msg_reg_cleanup=[Registry] Backing up and cleaning..."
        set "msg_bak_path=Backup Path"
        set "msg_reg_cleaned=Registry cleaned"
        set "msg_err_reg_perm=Failed to delete reg key, check permissions"
        set "msg_no_reg_path=Path not found, skip cleaning"
        set "msg_info_cleaning=[Info] Cleaning traces on host..."
        set "msg_step5_aftercmd=Executing AfterCMDList"
        set "msg_unsafe_path=Path not in whitelist, skipped"
        set "msg_finished=[Finished] Task completed."
        set "msg_debug_wait=[DEBUG WAIT] Check messages above, press any key..."
        set "msg_mount_ok=Mount Success"
        set "msg_mount_fail=Mount Failed"
        set "msg_dir_restore=Dir Restored"
        set "msg_file_restore=File Restored"
        set "msg_unmount_ok=Unmount Success"
        set "msg_dir_clean=Dir Cleaned"
        set "msg_file_bak=File Backed up"
        set "msg_copy_fail_keep=[Warning] Copy failed, source kept:"
        set "msg_export_fail_keep=[Warning] Registry export failed, host key kept:"
        set "msg_restore_fail_back=[Warning] Restore failed, host data moved back:"
        set "msg_tmp_exists=[Warning] Temp item already exists, skipped:"
        set "msg_first_run_host=[Note] No backup yet, host data will be used and moved into backup at exit:"
        set "msg_hostbak_stranded=[Warning] Host backup not restored (original path still occupied), handle manually:"
        set "msg_lock_exists=[Error] Another launcher is running (or stale lock). Delete the .usb-lock folder and retry."
        set "msg_nested_skip=[Warning] Nested SaveList item skipped (covered by parent):"
        set "msg_junction_ancestor=[Warning] Ancestor is a junction, skipped for safety:"
        set "msg_long_path=[Warning] Path longer than 240 chars, may fail:"
        set "msg_residue=[Warning] Leftover from previous abnormal exit:"
goto :eof

:link_engine
    set "item=%~1"
    set "action=%~2"
    set "forceDir="
    if "!item:~-1!"=="\" set "forceDir=1" & set "item=!item:~0,-1!"
    if "!item:~-1!"=="/" set "forceDir=1" & set "item=!item:~0,-1!"
    call :get_full_path "!item!" "srcPath" "dataPath"
    if /i "!action!"=="restore" goto :link_restore
    if /i "!action!"=="backup" goto :link_backup
goto :eof

rem (see README)
:link_restore
    set "tmpPath=!srcPath!.usb-tmp"
    if exist "!tmpPath!" (
        call :log "  - !msg_tmp_exists! !tmpPath!"
        if not exist "!srcPath!" if exist "!srcPath!.usb-hostbak" move "!srcPath!.usb-hostbak" "!srcPath!" >nul 2>&1
        goto :eof
    )
    if exist "!srcPath!" (
        move "!srcPath!" "!tmpPath!" >nul 2>&1
        if errorlevel 1 (
            call :log "  - !msg_restore_fail_back! !item!"
            goto :eof
        )
    )
    call :make_parent_dir "!srcPath!"
    if not "%MkLinkJ%"=="1" goto :link_restore_copy
    if exist "!dataPath!" if not exist "!dataPath!\" goto :link_restore_copy
    if not exist "!dataPath!" (
        for %%f in ("!srcPath!") do set "srcExt=%%~xf"
        if defined srcExt if not defined forceDir (
            call :make_parent_dir "!dataPath!"
            type nul > "!dataPath!"
            goto :link_restore_copy
        )
    )
    if not exist "!dataPath!\" md "!dataPath!" >nul 2>&1
    mklink /j "!srcPath!" "!dataPath!" >nul 2>&1
    if errorlevel 1 goto :link_restore_fail
    call :log "  - [!msg_mount_ok!]: !item!"
    goto :link_restore_done
:link_restore_copy
    if exist "!dataPath!\" (
        xcopy "!dataPath!" "!srcPath!\" /I /E /Y /C /Q >nul 2>&1
        if errorlevel 1 goto :link_restore_fail
        call :log "  - [!msg_dir_restore!]: !item!"
    ) else if exist "!dataPath!" (
        copy /y "!dataPath!" "!srcPath!" >nul 2>&1
        if errorlevel 1 goto :link_restore_fail
        call :log "  - [!msg_file_restore!]: !item!"
    )
:link_restore_done
    if exist "!tmpPath!" call :item_remover "!tmpPath!" "Item"
goto :eof
:link_restore_fail
    call :log "  - [!msg_mount_fail!]: !item!"
    if exist "!srcPath!" call :item_remover "!srcPath!" "Item"
    if exist "!tmpPath!" (
        move "!tmpPath!" "!srcPath!" >nul 2>&1
        call :log "  - !msg_restore_fail_back! !item!"
    )
goto :eof

rem (see README)
:link_backup
    if not exist "!srcPath!" goto :eof
    rd "!srcPath!" >nul 2>&1
    if not exist "!srcPath!" (
        call :log "  - [!msg_unmount_ok!]: !item!"
        goto :eof
    )
    if exist "!srcPath!\" (
        xcopy "!srcPath!" "!dataPath!\" /I /E /Y /C /Q >nul 2>&1
        if errorlevel 1 (
            call :log "  - !msg_copy_fail_keep! !item!"
            goto :eof
        )
        call :item_remover "!srcPath!" "Item"
        call :log "  - [!msg_dir_clean!]: !item!"
    ) else (
        call :make_parent_dir "!dataPath!"
        copy /y "!srcPath!" "!dataPath!" >nul 2>&1
        if errorlevel 1 (
            call :log "  - !msg_copy_fail_keep! !item!"
            goto :eof
        )
        del /f /q "!srcPath!" >nul 2>&1
        call :log "  - [!msg_file_bak!]: !item!"
    )
goto :eof

:make_parent_dir
    set "p_path=%~dp1"
    if not exist "!p_path!" md "!p_path!" >nul 2>&1
goto :eof

:sync_engine
    set "item=%~1"
    set "action=%~2"
    call :get_full_path "!item!" "srcPath" "dataPath"
    if /i "!action!"=="restore" goto :sync_restore
    if /i "!action!"=="backup" goto :sync_backup
goto :eof

rem (see README)
:sync_restore
    if not exist "!dataPath!" (
        if exist "!srcPath!" call :log "  - !msg_first_run_host! !item!"
        goto :eof
    )
    set "tmpPath=!srcPath!.usb-tmp"
    if exist "!tmpPath!" (
        call :log "  - !msg_tmp_exists! !tmpPath!"
        if not exist "!srcPath!" if exist "!srcPath!.usb-hostbak" move "!srcPath!.usb-hostbak" "!srcPath!" >nul 2>&1
        goto :eof
    )
    if exist "!srcPath!" (
        move "!srcPath!" "!tmpPath!" >nul 2>&1
        if errorlevel 1 (
            call :log "  - !msg_restore_fail_back! !item!"
            goto :eof
        )
    )
    call :log "  - !msg_file_restore!: !item!"
    call :copy_file "!dataPath!" "!srcPath!"
    if errorlevel 1 (
        call :log "  - !msg_copy_fail_keep! !item!"
        if exist "!srcPath!" call :item_remover "!srcPath!" "Item"
        if exist "!tmpPath!" move "!tmpPath!" "!srcPath!" >nul 2>&1
        goto :eof
    )
    if exist "!tmpPath!" call :item_remover "!tmpPath!" "Item"
goto :eof

rem (see README)
:sync_backup
    if not exist "!srcPath!" goto :eof
    call :log "  - !msg_file_bak!: !item!"
    call :copy_file "!srcPath!" "!dataPath!"
    if errorlevel 1 (
        call :log "  - !msg_copy_fail_keep! !item!"
        goto :eof
    )
    call :item_remover "!srcPath!" "Item"
goto :eof

:get_full_path
    set "rawPath=%~1"
    for /f "delims=" %%i in ("!rawPath!") do set "absPath=%%~fi"
    set "%~2=!absPath!"
    set "driveLetter=!absPath:~0,1!"
    set "remainPath=!absPath:~3!"
    set "%~3=%BakFolderName%\!driveLetter!\!remainPath!"
goto :eof

rem ---------------------------------------------------------------
rem  :is_path_safe  <
rem (see README)
rem (see README)
rem ---------------------------------------------------------------
:is_path_safe
    set "p=%~1"
    if "!p!"=="" exit /b 1
rem (see README)
    if not "!p:~3!"=="" if "!p:~-1!"=="\" set "p=!p:~0,-1!"
rem (see README)
    if not "!p:~1,2!"==":\" exit /b 1
rem (see README)
    if "!p:~3!"=="" exit /b 1
rem (see README)
    set "pNoDot=!p:\..=!"
    if not "!pNoDot!"=="!p!" exit /b 1
rem (see README)
    set "anc=!p!"
    :anc_loop
    for %%f in ("!anc!") do set "ancParent=%%~dpf"
    if "!ancParent!"=="" goto :anc_done
    if "!ancParent:~-1!"=="\" set "ancParent=!ancParent:~0,-1!"
    if "!ancParent:~2!"=="" goto :anc_done
    fsutil reparsepoint query "!ancParent!" >nul 2>&1
    if !errorlevel!==0 exit /b 1
    set "anc=!ancParent!"
    goto :anc_loop
    :anc_done
rem (see README)
    set "pSafe=0"
    for %%g in ("%UserProfile%" "%AppData%" "%LocalAppData%" "%ProgramData%" "%Public%") do (
        if "!pSafe!"=="0" (
            call :str_starts_with "!p!" "%%~g\"
            if not errorlevel 1 set "pSafe=1"
        )
    )
    if "!pSafe!"=="0" if defined AllowList (
        for %%g in (!AllowList!) do (
            if "!pSafe!"=="0" (
                set "allowRoot=%%~g"
                if not "!allowRoot:~-1!"=="\" set "allowRoot=!allowRoot!\"
                call :str_starts_with "!p!" "!allowRoot!"
                if not errorlevel 1 set "pSafe=1"
            )
        )
    )
    if not "!pSafe!"=="1" exit /b 1
rem (see README)
    for %%g in ("%UserProfile%\AppData" "%AppData%" "%LocalAppData%" "%Temp%" "%UserProfile%\Desktop" "%UserProfile%\Documents" "%UserProfile%\Downloads" "%UserProfile%\Pictures" "%UserProfile%\OneDrive" "%UserProfile%\Music" "%UserProfile%\Videos") do (
        if /i "!p!"=="%%~g" exit /b 1
    )
exit /b 0

rem ---------------------------------------------------------------
rem  :str_starts_with  <
rem (see README)
rem ---------------------------------------------------------------
:str_starts_with
    set "swHay=%~1"
    set "swNeedle=%~2"
    if "!swNeedle!"=="" exit /b 1
rem (see README)
    set "swLen=0"
    set "swTmp=!swNeedle!"
    for %%n in (128 64 32 16 8 4 2 1) do (
        if not "!swTmp:~%%n!"=="" (
            set /a swLen+=%%n
            set "swTmp=!swTmp:~%%n!"
        )
    )
    set /a swLen+=1
    if /i "!swHay:~0,%swLen%!"=="!swNeedle!" exit /b 0
exit /b 1

:reg_engine
    set "rKey=%~1" & set "action=%~2"
    set "rKeyEsc=!rKey:_=__!"
        set "rFileName=%BakFolderName%\!rKeyEsc:\=_!.reg"
    if "!action!"=="restore" (
        if not exist "!rFileName!" if exist "%BakFolderName%\!rKey:\=_!.reg" set "rFileName=%BakFolderName%\!rKey:\=_!.reg"
        if exist "!rFileName!" (
            reg delete "!rKey!" /f >nul 2>&1
            reg import "!rFileName!" >nul 2>&1
        )
    ) else (
        reg export "!rKey!" "!rFileName!" /y >nul 2>&1
    )
    set "rc=!errorlevel!"
exit /b %rc%

:item_remover
    set "targetPath=%~1" & set "displayName=%~2"
    if not exist "!targetPath!" goto :eof
    call :log "  - [!msg_check_proc!]: !targetPath!"
    for /L %%I in (1,1,5) do (
        if exist "!targetPath!" (
            rd "!targetPath!" >nul 2>&1
            if exist "!targetPath!" (
                if exist "!targetPath!\" (
                    rd /s /q "!targetPath!" >> "!ActiveLog!" 2>&1
                ) else (
                    del /f /q "!targetPath!" >> "!ActiveLog!" 2>&1
                )
                if exist "!targetPath!" (
                    call :log "    [!] !msg_info_still_run! %%I..."
                    timeout /t 2 /nobreak >nul
                )
            )
        )
    )
    if not exist "!targetPath!" (
        call :log "    => [!msg_success!]: !msg_info_ended!
    ) else (
        call :log "    => [!msg_fail!]: !msg_err_kill_final!
    )
goto :eof

:monitor_loop
rem (see README)
    set "waited=0"
    :monitor_wait_appear
    tasklist /fi "IMAGENAME eq %ExeTaskName%" /fo csv /nh | findstr /i /b /c:"\"%ExeTaskName%\"" >nul
    if !errorlevel!==0 goto :monitor_wait_exit
    if !waited! GEQ %StartDelay% goto :eof
    timeout /t 1 /nobreak >nul 2>&1
    set /a waited+=1
    goto :monitor_wait_appear
    :monitor_wait_exit
    tasklist /fi "IMAGENAME eq %ExeTaskName%" /fo csv /nh | findstr /i /b /c:"\"%ExeTaskName%\"" >nul
    if !errorlevel!==0 (
        timeout /t %MonitorInterval% /nobreak >nul 2>&1
        goto :monitor_wait_exit
    )
    rem fork
    timeout /t 3 /nobreak >nul 2>&1
    tasklist /fi "IMAGENAME eq %ExeTaskName%" /fo csv /nh | findstr /i /b /c:"\"%ExeTaskName%\"" >nul
    if !errorlevel!==0 goto :monitor_wait_exit
goto :eof

:process_manager
    set "targetName=%~1" & set "mode=%~2" & set "isFound=0"
    tasklist /fi "IMAGENAME eq !targetName!" /fo csv /nh | findstr /i /b /c:"\"!targetName!\"" >nul
    if !errorlevel!==0 (
        set "isFound=1"
        if "!mode!"=="kill" (
            taskkill /f /t /im "!targetName!" >nul 2>&1
            timeout /t %MonitorInterval% /nobreak >nul
        )
    )
goto :eof

:run_cmds
    set "cmdStr=%~1" & set "cmdType=%~2"
    if not defined cmdStr exit /b 0
    set "workStr=!cmdStr!"
    :loop_cmds
    for /f "tokens=1* delims=|" %%a in ("!workStr!") do (
        set "thisCmd=%%a"
        call :log "[!cmdType!] !msg_wait!: !thisCmd!"
        cmd /c "!thisCmd!" >> "!ActiveLog!" 2>&1
        set "cmdErr=!errorlevel!"
        if !cmdErr! GEQ 1 (
            call :log "  => [!msg_fail!]: !msg_err_code! !cmdErr!"
            for %%t in (!thisCmd!) do if /i "%%~t"=="strict" exit /b 1
        ) else (
            call :log "  => [!msg_success!]"
        )
        set "workStr=%%b"
        if defined workStr goto :loop_cmds
    )
exit /b 0

:copy_file
    set "cn1=%~1" & set "cn2=%~2"
    for %%f in ("%cn2%") do if not exist "%%~dpf" md "%%~dpf"
    if exist "%cn1%\" ( xcopy "%cn1%" "%cn2%\" /I /E /Y /C /Q >nul ) else ( copy /Y "%cn1%" "%cn2%" >nul )
    set "rc=!errorlevel!"
exit /b %rc%

:POPUP_MSG
set "tmpContent=%~1"
set "tmpTitle=%~2"
set "isExit=%~3"
if "%isExit%"=="1" ( set "msgType=4112" ) else ( set "msgType=4144" )
mshta vbscript:Execute("msgbox ""%tmpContent%"",%msgType%,""%tmpTitle%"":close")
if "%isExit%"=="1" set "FatalExit=1"
goto :eof

:log
    set "msg=%~1"
    echo(!msg!
    if /i "%~2"=="new" ( echo(!msg! > "!ActiveLog!" ) else ( echo(!msg! >> "!ActiveLog!" )
    if "%Debug%"=="1" (
        echo    !msg_debug_wait!
        pause >nul
    )
goto :eof

rem ---------------------------------------------------------------
rem ---------------------------------------------------------------
rem  :host_backup_all / :host_restore_all  (HostBackup=1)
rem  Rename existing SaveList items in place to "<path>.usb-hostbak" on the SAME
rem  drive (instant rename, zero file copy), then rename back after cleanup.
rem  HostBackup=0 skips this (SaveList deletes host data directly).
rem ---------------------------------------------------------------
:host_backup_all
    if /i not "%HostBackup%"=="1" goto :eof
    if not defined SaveList goto :eof
    for %%i in (!SaveList!) do (
        call :is_path_safe "%%~i"
        if not errorlevel 1 (
            call :get_full_path "%%~i" "hbSrc" "hbData"
            set "hbDst=!hbSrc!.usb-hostbak"
            if exist "!hbDst!" (
                call :log "  - [!msg_title_warn!] Host backup already exists, skipped: !hbDst!"
            ) else if exist "!hbSrc!" (
                move "!hbSrc!" "!hbDst!" >nul 2>&1
                if errorlevel 1 (
                    call :log "  - [!msg_title_warn!] Cannot rename host item: !hbSrc!"
                ) else (
                    call :log "  - [!msg_file_bak!]: !hbSrc! -> !hbDst!"
                )
            )
        )
    )
goto :eof

:host_restore_all
    if /i not "%HostBackup%"=="1" goto :eof
    if not defined SaveList goto :eof
    for %%i in (!SaveList!) do (
        call :is_path_safe "%%~i"
        if not errorlevel 1 (
            call :get_full_path "%%~i" "hbSrc" "hbData"
            set "hbDst=!hbSrc!.usb-hostbak"
            if exist "!hbDst!" if not exist "!hbSrc!" (
                move "!hbDst!" "!hbSrc!" >nul 2>&1
                if errorlevel 1 (
                    call :log "  - [!msg_title_warn!] Cannot restore host item: !hbDst!"
                ) else (
                    call :log "  - [!msg_dir_restore!]: !hbSrc!"
                )
            ) else if exist "!hbDst!" (
                call :log "  - !msg_hostbak_stranded! !hbDst!"
            )
        )
    )
goto :eof

rem ---------------------------------------------------------------
rem  :rtrim <
rem ---------------------------------------------------------------
:rtrim
    set "rt=!%~1!"
    :rtrim_loop
    if "!rt:~-1!"==" " (
        set "rt=!rt:~0,-1!"
        goto :rtrim_loop
    )
    set "%~1=!rt!"
goto :eof

rem ---------------------------------------------------------------
rem  :check_num <
rem ---------------------------------------------------------------
:check_num
    set "cnVal=!%~1!"
    if "!cnVal!"=="" set "cnVal=%~2"
    for /f "delims=0123456789" %%x in ("!cnVal!") do set "cnVal=%~2"
    set "%~1=!cnVal!"
goto :eof

rem ---------------------------------------------------------------
rem  :dedupe_list <
rem ---------------------------------------------------------------
rem ---------------------------------------------------------------
rem  :check_nested <
rem ---------------------------------------------------------------
:check_nested
    set "srcList=!%~1!"
    if not defined srcList goto :eof
    set "dstList="
    for %%i in (!srcList!) do (
        set "nested=0"
        for %%j in (!srcList!) do (
            if /i not "%%~i"=="%%~j" (
                call :str_starts_with "%%~i" "%%~j\"
                if not errorlevel 1 set "nested=1"
            )
        )
        if "!nested!"=="1" (
            call :log "  - !msg_nested_skip! %%~i"
        ) else (
            set "dstList=!dstList! "%%~i""
        )
    )
    set "%~1=!dstList!"
goto :eof

:dedupe_list
    set "srcList=!%~1!"
    if not defined srcList goto :eof
    set "dstList="
    for %%i in (!srcList!) do (
        set "dup=0"
        for %%j in (!dstList!) do if /i "%%~i"=="%%~j" set "dup=1"
        if "!dup!"=="0" set "dstList=!dstList! "%%~i""
    )
    set "%~1=!dstList!"
goto :eof
