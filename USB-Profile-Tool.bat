@echo off
setlocal EnableDelayedExpansion
rem =======================================================================
rem  Universal Software Bootstrap (USB) - Profile Tool
rem  Backup current host data into a profile and switch profiles.
rem  Mode A (portable): copy into MyData-<name> next to this tool;
rem                     switching renames it with MyData.
rem  Mode B (in place): rename SaveList items on the host drive with a
rem                     .<name> suffix; switching renames them back.
rem  Reads SaveList / RegList / BakDataFolder from start.ini.
rem =======================================================================
pushd "%~dp0"
set "IniFile=start.ini"
set "BakDataFolder=MyData"
set "SaveList="
set "RegList="
set "CurA="
set "CurB="
if exist "profile.txt" for /f "usebackq tokens=1* delims==" %%a in ("profile.txt") do set "%%a=%%b"
if not exist "%IniFile%" (
    echo !msg_prof_err_noini!
    pause
    exit /b 1
)
call :read_ini

rem --- Default language: English (overridden by lang.ini when Lang=TW) ---
set "msg_prof_title=USB Profile Tool"
set "msg_prof_mode_a=Mode A: portable profiles in this folder, for start.bat"
set "msg_prof_mode_b=Mode B: in-place profiles on host drive (items renamed with suffix)"
set "msg_prof_m1=1. Backup current data to a profile"
set "msg_prof_m2=2. Switch profile"
set "msg_prof_m3=3. List profiles"
set "msg_prof_m4=4. Clear current host data (Mode B, fresh start)"
set "msg_prof_m5=5. Restore A profile to host drive (B)"
set "msg_prof_m6=6. Delete a profile"
set "msg_prof_m0=0. Exit"
set "msg_prof_select=Select: "
set "msg_prof_backup_mode=Backup mode:"
set "msg_prof_switch_mode=Switch mode:"
set "msg_prof_delete_mode=Delete mode:"
set "msg_prof_mode_a_opt=A. Portable - copy into data folder profile"
set "msg_prof_mode_b_opt=B. In place - rename items on the host drive"
set "msg_prof_select_ab=Select A or B: "
set "msg_prof_existing=Existing profiles:"
set "msg_prof_available=Available profiles:"
set "msg_prof_name=Profile name: "
set "msg_prof_switch_to=Profile name to switch to: "
set "msg_prof_delete_name=Profile name to delete: "
set "msg_prof_restore_name=Profile name to restore to host: "
set "msg_prof_current=current"
set "msg_prof_already=Profile already exists. Use a new profile name."
set "msg_prof_notfound=Profile does not exist. Back up current data first to create it."
set "msg_prof_done=Done."

set "msg_prof_data_folder=Data folder"
set "msg_prof_list_a=-- Mode A profiles (portable, in this folder) --"
set "msg_prof_list_b=-- Mode B profiles (renamed on host drive) --"
set "msg_prof_host_noname=[current host data] (no profile name yet)"
set "msg_prof_host_empty=[current host data] (empty)"
set "msg_prof_a_opt=A. Portable - copy into profile folder in this folder"
set "msg_prof_b_opt=B. In place - rename items on the host drive with suffix"
set "msg_prof_continue=Continue? (Y/N): "
set "msg_prof_b_warn1=Mode B moves current data aside by renaming. The program will"
set "msg_prof_b_warn2=start with empty data until you switch this profile back."
set "msg_prof_b_warn3=Items whose backup already exists are skipped, not overwritten."
set "msg_prof_already_on=Already on this profile."
set "msg_prof_save_as=Current data folder has no profile name. Save it as? (blank = cancel): "
set "msg_prof_save_host=Save current host data as a profile first? Name (blank = cancel): "
set "msg_prof_clear_warn=This deletes current host data in SaveList and RegList keys. Back up first if you need it."
set "msg_prof_clear_q=Clear current data? (Y/N): "
set "msg_prof_a_profiles=A profiles:"
set "msg_prof_restore_blocked=B profile already exists on host drive. Restore blocked."
set "msg_prof_host_exists=Current host data exists. Choose what to do with it first:"
set "msg_prof_restore_1= 1. Back up current data as a B profile, then restore"
set "msg_prof_restore_2= 2. Delete current data, then restore"
set "msg_prof_cancel= 0. Cancel"
set "msg_prof_backup_name=Backup profile name: "
set "msg_prof_nothing=Profile already exists. Nothing was changed."
set "msg_prof_type_delete=Type DELETE to confirm deleting current data: "
set "msg_prof_delete_q=Delete this profile permanently? (Y/N): "
set "msg_prof_cannot_delete=Cannot delete the current profile."

set "msg_prof_err_noini=[Error] start.ini not found in this folder."
set "msg_prof_err_empty=[Error] SaveList and RegList are both empty in start.ini."
set "msg_prof_err_lock=[Error] start.bat is running (.usb-lock exists). Close the program first."
set "msg_prof_ok_backup=[OK] Backed up to"
set "msg_prof_ok_renamed_profile=[OK] Renamed current data to profile"
set "msg_prof_err_notfound=[Error] Profile folder not found:"
set "msg_prof_err_exists_manual=[Error] already exists. Resolve manually:"
set "msg_prof_ok_switched_a=[OK] Switched to profile. start.bat will use this data:"
set "msg_prof_ok_switched_b=[OK] Switched to profile on host drive:"
set "msg_prof_skip_notfound=[SKIP] Not found:"
set "msg_prof_ok_folder=[OK] Folder:"
set "msg_prof_ok_file=[OK] File:"
set "msg_prof_skip_exists=[SKIP] already exists:"
set "msg_prof_ok_renamed=[OK] Renamed:"
set "msg_prof_warn_exists=[WARN] still exists, left as is:"
set "msg_prof_ok_restored=[OK] Restored:"
set "msg_prof_skip_nodata=[SKIP] No profile data for:"
set "msg_prof_skip_reg=[SKIP] Registry key not found:"
set "msg_prof_ok_reg=[OK] Registry:"
set "msg_prof_ok_rmfolder=[OK] Removed folder:"
set "msg_prof_ok_rmfile=[OK] Removed file:"
set "msg_prof_ok_rmreg=[OK] Registry removed:"
set "msg_prof_ok_cleared=[OK] Current data cleared. Next launch starts fresh."
set "msg_prof_ok_restored_profile=[OK] Restored profile to host drive:"
set "msg_prof_skip_notin=[SKIP] Not in profile:"
set "msg_prof_ok_deleted=[OK] Deleted profile:"
set "msg_prof_ok_deleted_a=[OK] Deleted."
set "msg_prof_cancelled=Cancelled. Nothing was changed."
set "msg_prof_no_data=No current data to back up."
set "msg_prof_err_name=[Error] Invalid profile name. Do not use \ / : * ? < > | in the name."
if /i "!Lang!"=="TW" if exist "lang.ini" call :load_lang "lang.ini"
if "!SaveList!"=="" if "!RegList!"=="" (
    echo !msg_prof_err_empty!
    pause
    exit /b 1
)

:menu
cls
echo ============================================================
echo  !msg_prof_title!
echo  !msg_prof_data_folder! : !BakDataFolder!   !msg_prof_current! A: !CurA!   !msg_prof_current! B: !CurB!
echo  !msg_prof_mode_a!
echo  !msg_prof_mode_b!
echo ============================================================
echo  !msg_prof_m1!
echo  !msg_prof_m2!
echo  !msg_prof_m3!
echo  !msg_prof_m4!
echo  !msg_prof_m5!
echo  !msg_prof_m6!
echo  !msg_prof_m0!
echo.
set "choice="
set /p "choice=!msg_prof_select!"
if "!choice!"=="1" call :do_backup
if "!choice!"=="2" call :do_switch
if "!choice!"=="3" call :do_list
if "!choice!"=="4" call :do_clear
if "!choice!"=="5" call :do_restore_a
if "!choice!"=="6" call :do_delete
if "!choice!"=="0" goto :end
goto :menu

:end
popd
exit /b 0

rem ---------------------------------------------------------------
:check_lock
if exist ".usb-lock" (
    echo !msg_prof_err_lock!
    pause
    exit /b 1
)
exit /b 0

:save_profile_txt
>profile.txt echo CurA=!CurA!
>>profile.txt echo CurB=!CurB!
goto :eof

rem ---------------------------------------------------------------
:do_list
echo.
echo !msg_prof_list_a!
if exist "!BakDataFolder!" echo    [!BakDataFolder!]  !msg_prof_current!: !CurA!
for /f "delims=" %%d in ('dir /b /ad "!BakDataFolder!-*" 2^>nul') do echo    %%d
echo !msg_prof_list_b!
call :check_hasdata
if defined hasdata (
    if "!CurB!"=="" (
        echo    !msg_prof_host_noname!
    ) else (
        echo    !CurB! ^(!msg_prof_current!^)
    )
) else (
    echo    !msg_prof_host_empty!
)
call :list_b
echo.
pause
goto :eof

:list_b
set "seenB="
for %%i in (!SaveList!) do (
    set "item=%%~i"
    call set "item=!item!"
    for %%f in ("!item!") do set "base=%%~nxf" & set "dirp=%%~dpf"
    for /f "delims=" %%g in ('dir /b "!dirp!!base!.*" 2^>nul') do (
        set "gname=%%g"
        call :strlen "!base!"
        set /a blen+=1
        call :get_suffix "!gname!" !blen!
        if not "!suffix!"=="" if not "!suffix!"=="!gname!" if not "!suffix!"=="usb-hostbak" if not "!suffix!"=="usb-tmp" (
            echo(!seenB! | findstr /i /c:"[!suffix!]" >nul || (
                echo    !suffix!
                set "seenB=!seenB![!suffix!]"
            )
        )
    )
)
goto :eof

rem ---------------------------------------------------------------
:get_suffix
set "gstr=%~1"
call set "suffix=%%gstr:~%~2%%"
goto :eof

:strlen
set "tmp=%~1"
set /a blen=0
:strlen_loop
if "!tmp!"=="" goto :eof
set "tmp=!tmp:~1!"
set /a blen+=1
goto :strlen_loop

rem ---------------------------------------------------------------
:do_backup
call :check_lock || goto :eof
echo.
echo !msg_prof_backup_mode!
echo  !msg_prof_a_opt!
echo  !msg_prof_b_opt!
set "mode="
set /p "mode=!msg_prof_select_ab!"
echo !msg_prof_existing!
if /i "!mode!"=="A" (
    if exist "!BakDataFolder!" echo    !CurA! ^(!msg_prof_current!^)
    for /f "delims=" %%d in ('dir /b /ad "!BakDataFolder!-*" 2^>nul') do (
        set "dn=%%d"
        call :strlen "!BakDataFolder!"
        set /a blen+=1
        call :get_suffix "!dn!" !blen!
        echo    !suffix!
    )
)
if /i "!mode!"=="B" call :list_b
set "pname="
set /p "pname=!msg_prof_name!"
if "!pname!"=="" goto :eof
call :valid_name "!pname!" || goto :eof
if /i "!mode!"=="A" call :backup_a "!pname!"
if /i "!mode!"=="B" call :backup_b "!pname!"
pause
goto :eof

:backup_a
call :check_hasdata
if not defined hasdata (
    echo !msg_prof_no_data!
    goto :eof
)
set "target=!BakDataFolder!-%~1"
if /i "%~1"=="!CurA!" (
    echo !msg_prof_already!
    goto :eof
)
if exist "!target!" (
    echo !msg_prof_already!
    goto :eof
)
md "!target!"
for %%i in (!SaveList!) do call :copy_item "%%~i" "!target!"
for %%k in (!RegList!) do call :export_reg "%%~k" "!target!"
echo !msg_prof_ok_backup! !target!
goto :eof

:backup_b
call :check_hasdata
if not defined hasdata (
    echo !msg_prof_no_data!
    goto :eof
)
set "dupB="
for %%i in (!SaveList!) do (
    set "item=%%~i"
    call set "item=!item!"
    if exist "!item!.%~1" set "dupB=1"
)
if exist "RegBackup-%~1" set "dupB=1"
if defined dupB (
    echo !msg_prof_already!
    goto :eof
)
echo.
echo !msg_prof_b_warn1!
echo !msg_prof_b_warn2!
echo !msg_prof_b_warn3!
set "yn="
set /p "yn=!msg_prof_continue!"
if /i not "!yn!"=="Y" goto :eof
for %%i in (!SaveList!) do call :rename_item "%%~i" "%~1"
if not "!RegList!"=="" (
    if not exist "RegBackup-%~1" md "RegBackup-%~1"
    for %%k in (!RegList!) do call :export_reg "%%~k" "RegBackup-%~1"
    rd "RegBackup-%~1" 2>nul
)
set "CurB="
call :save_profile_txt
echo !msg_prof_ok_renamed_profile! %~1
goto :eof

rem ---------------------------------------------------------------
:do_switch
call :check_lock || goto :eof
echo.
echo !msg_prof_switch_mode!
echo  !msg_prof_a_opt!
echo  !msg_prof_b_opt!
set "mode="
set /p "mode=!msg_prof_select_ab!"
echo !msg_prof_available!
if /i "!mode!"=="A" (
    if exist "!BakDataFolder!" echo    !CurA! ^(!msg_prof_current!^)
    for /f "delims=" %%d in ('dir /b /ad "!BakDataFolder!-*" 2^>nul') do (
        set "dn=%%d"
        call :strlen "!BakDataFolder!"
        set /a blen+=1
        call :get_suffix "!dn!" !blen!
        if /i not "!suffix!"=="!CurA!" echo    !suffix!
    )
)
if /i "!mode!"=="B" call :list_b
set "pname="
set /p "pname=!msg_prof_switch_to!"
if "!pname!"=="" goto :eof
call :valid_name "!pname!" || goto :eof
if /i "!mode!"=="A" call :switch_a "!pname!"
if /i "!mode!"=="B" call :switch_b "!pname!"
pause
goto :eof

:switch_a
if /i "%~1"=="!CurA!" (
    echo !msg_prof_already_on!
    goto :eof
)
if not exist "!BakDataFolder!-%~1" (
    echo !msg_prof_err_notfound! !BakDataFolder!-%~1
    goto :eof
)
if exist "!BakDataFolder!" (
    if "!CurA!"=="" (
        set "yn="
        set /p "yn=!msg_prof_save_as!"
        if "!yn!"=="" echo !msg_prof_cancelled! & goto :eof
        call :valid_name "!yn!" || goto :eof
        if /i "!yn!"=="%~1" echo !msg_prof_already! & goto :eof
        if exist "!BakDataFolder!-!yn!" echo !msg_prof_already! & goto :eof
        set "CurA=!yn!"
    )
    if exist "!BakDataFolder!-!CurA!" (
        echo !msg_prof_err_exists_manual! !BakDataFolder!-!CurA!
        goto :eof
    )
    ren "!BakDataFolder!" "!BakDataFolder!-!CurA!"
)
ren "!BakDataFolder!-%~1" "!BakDataFolder!"
set "CurA=%~1"
call :save_profile_txt
echo !msg_prof_ok_switched_a! %~1
goto :eof

:switch_b
if /i "%~1"=="!CurB!" (
    echo !msg_prof_already_on!
    goto :eof
)
set "foundB="
for %%i in (!SaveList!) do (
    set "item=%%~i"
    call set "item=!item!"
    if exist "!item!.%~1" set "foundB=1"
)
if exist "RegBackup-%~1" set "foundB=1"
if not defined foundB (
    echo [Error] !msg_prof_notfound!
    goto :eof
)
if not "!CurB!"=="" (
    set "dupB="
    for %%i in (!SaveList!) do (
        set "item=%%~i"
        call set "item=!item!"
        if exist "!item!.!CurB!" set "dupB=1"
    )
    if defined dupB (
        echo !msg_prof_err_exists_manual! .!CurB!
        goto :eof
    )
    for %%i in (!SaveList!) do call :rename_item "%%~i" "!CurB!"
    if not "!RegList!"=="" (
        if not exist "RegBackup-!CurB!" md "RegBackup-!CurB!"
        for %%k in (!RegList!) do call :export_reg "%%~k" "RegBackup-!CurB!"
        rd "RegBackup-!CurB!" 2>nul
    )
) else (
    call :check_hasdata
    if defined hasdata (
        set "yn="
        set /p "yn=!msg_prof_save_host!"
        if "!yn!"=="" echo !msg_prof_cancelled! & goto :eof
        call :valid_name "!yn!" || goto :eof
        set "dupB="
        for %%i in (!SaveList!) do (
            set "item=%%~i"
            call set "item=!item!"
            if exist "!item!.!yn!" set "dupB=1"
        )
        if exist "RegBackup-!yn!" set "dupB=1"
        if defined dupB (
            echo !msg_prof_already!
            goto :eof
        )
        for %%i in (!SaveList!) do call :rename_item "%%~i" "!yn!"
        if not "!RegList!"=="" (
            if not exist "RegBackup-!yn!" md "RegBackup-!yn!"
            for %%k in (!RegList!) do call :export_reg "%%~k" "RegBackup-!yn!"
            rd "RegBackup-!yn!" 2>nul
        )
    )
)
for %%i in (!SaveList!) do call :unrename_item "%%~i" "%~1"
if exist "RegBackup-%~1" (
    for %%r in ("RegBackup-%~1\*.reg") do reg import "%%~r" >nul 2>&1
)
set "CurB=%~1"
call :save_profile_txt
echo !msg_prof_ok_switched_b! %~1
goto :eof

rem ---------------------------------------------------------------
:copy_item
set "src=%~1"
call set "src=!src!"
for %%f in ("!src!") do set "abs=%%~ff"
set "drive=!abs:~0,1!"
set "remain=!abs:~3!"
set "dst=%~2\!drive!\!remain!"
if not exist "!src!" (
    echo    !msg_prof_skip_notfound! !src!
    goto :eof
)
for %%f in ("!dst!") do if not exist "%%~dpf" md "%%~dpf"
if exist "!src!\" (
    robocopy "!src!" "!dst!" /E /NFL /NDL /NJH /NJS >nul
    echo    !msg_prof_ok_folder! !src!
) else (
    copy /y "!src!" "!dst!" >nul
    echo    !msg_prof_ok_file! !src!
)
goto :eof

:rename_item
set "src=%~1"
call set "src=!src!"
if not exist "!src!" goto :eof
for %%f in ("!src!") do (
    if exist "%%~dpf%%~nxf.%~2" (
        echo    !msg_prof_skip_exists! %%~nxf.%~2
    ) else (
        ren "!src!" "%%~nxf.%~2"
        echo    !msg_prof_ok_renamed! !src! -^> .%~2
    )
)
goto :eof

:unrename_item
set "src=%~1"
call set "src=!src!"
if exist "!src!" (
    echo    !msg_prof_warn_exists! !src!
    goto :eof
)
for %%f in ("!src!") do (
    if exist "%%~dpf%%~nxf.%~2" (
        ren "%%~dpf%%~nxf.%~2" "%%~nxf"
        echo    !msg_prof_ok_restored! !src!
    ) else (
        echo    !msg_prof_skip_nodata! !src!
    )
)
goto :eof

:export_reg
set "key=%~1"
set "esc=!key:_=__!"
set "esc=!esc:\=_!"
reg export "!key!" "%~2\!esc!.reg" /y >nul 2>&1
if errorlevel 1 (
    echo    !msg_prof_skip_reg! !key!
) else (
    echo    !msg_prof_ok_reg! !key!
)
goto :eof


rem ---------------------------------------------------------------
:do_clear
call :check_lock || goto :eof
echo.
echo !msg_prof_clear_warn!

set "yn="
set /p "yn=!msg_prof_clear_q!"
if /i not "!yn!"=="Y" goto :eof
for %%i in (!SaveList!) do (
    set "item=%%~i"
    call set "item=!item!"
    if exist "!item!\" (
        rd /s /q "!item!"
        echo    !msg_prof_ok_rmfolder! !item!
    ) else if exist "!item!" (
        del /f /q "!item!"
        echo    !msg_prof_ok_rmfile! !item!
    )
)
for %%k in (!RegList!) do (
    reg delete "%%~k" /f >nul 2>&1
    echo    !msg_prof_ok_rmreg! %%~k
)
set "CurB="
call :save_profile_txt
echo !msg_prof_ok_cleared!
pause
goto :eof


rem ---------------------------------------------------------------
:do_restore_a
call :check_lock || goto :eof
echo.
echo !msg_prof_a_profiles!
if exist "!BakDataFolder!" echo    !CurA! ^(!msg_prof_current!^)
for /f "delims=" %%d in ('dir /b /ad "!BakDataFolder!-*" 2^>nul') do (
    set "dn=%%d"
    call :strlen "!BakDataFolder!"
    set /a blen+=1
    call :get_suffix "!dn!" !blen!
    echo    !suffix!
)
set "pname="
set /p "pname=!msg_prof_restore_name!"
if "!pname!"=="" goto :eof
call :valid_name "!pname!" || goto :eof
if /i "!pname!"=="!CurA!" (
    set "srcdir=!BakDataFolder!"
) else (
    set "srcdir=!BakDataFolder!-!pname!"
)
if not exist "!srcdir!" (
    echo !msg_prof_err_notfound! !srcdir!
    pause
    goto :eof
)
set "dupB="
for %%i in (!SaveList!) do (
    set "item=%%~i"
    call set "item=!item!"
    if exist "!item!.!pname!" set "dupB=1"
)
if exist "RegBackup-!pname!" set "dupB=1"
if defined dupB (
    echo !msg_prof_restore_blocked!
    pause
    goto :eof
)
call :check_hasdata
if defined hasdata (
    echo !msg_prof_host_exists!
    echo !msg_prof_restore_1!
    echo !msg_prof_restore_2!
    echo !msg_prof_cancel!
    set "rc="
    set /p "rc=!msg_prof_select!"
    if "!rc!"=="0" goto :eof
    if "!rc!"=="1" (
        set "bname="
        set /p "bname=!msg_prof_backup_name!"
        if "!bname!"=="" goto :eof
        call :valid_name "!bname!" || goto :eof
        set "dupB="
        for %%i in (!SaveList!) do (
            set "item=%%~i"
            call set "item=!item!"
            if exist "!item!.!bname!" set "dupB=1"
        )
        if exist "RegBackup-!bname!" set "dupB=1"
        if defined dupB (
            echo !msg_prof_nothing!
            pause
            goto :eof
        )
        for %%i in (!SaveList!) do call :rename_item "%%~i" "!bname!"
        if not "!RegList!"=="" (
            if not exist "RegBackup-!bname!" md "RegBackup-!bname!"
            for %%k in (!RegList!) do call :export_reg "%%~k" "RegBackup-!bname!"
            rd "RegBackup-!bname!" 2>nul
        )
    ) else if "!rc!"=="2" (
        set "yn="
        set /p "yn=!msg_prof_type_delete!"
        if not "!yn!"=="DELETE" goto :eof
        for %%i in (!SaveList!) do (
            set "item=%%~i"
            call set "item=!item!"
            if exist "!item!\" rd /s /q "!item!"
            if exist "!item!" del /f /q "!item!"
        )
        for %%k in (!RegList!) do reg delete "%%~k" /f >nul 2>&1
    ) else (
        goto :eof
    )
)
for %%i in (!SaveList!) do call :restore_item "%%~i" "!srcdir!"
for %%r in ("!srcdir!\*.reg") do reg import "%%~r" >nul 2>&1
set "CurB="
call :save_profile_txt
echo !msg_prof_ok_restored_profile! !pname!
pause
goto :eof

:restore_item
set "dst=%~1"
call set "dst=!dst!"
for %%f in ("!dst!") do set "abs=%%~ff"
set "drive=!abs:~0,1!"
set "remain=!abs:~3!"
set "src=%~2\!drive!\!remain!"
if not exist "!src!" (
    echo    !msg_prof_skip_notin! !dst!
    goto :eof
)
for %%f in ("!dst!") do if not exist "%%~dpf" md "%%~dpf"
if exist "!src!\" (
    robocopy "!src!" "!dst!" /E /NFL /NDL /NJH /NJS >nul
    echo    !msg_prof_ok_folder! !dst!
) else (
    copy /y "!src!" "!dst!" >nul
    echo    !msg_prof_ok_file! !dst!
)
goto :eof

rem ---------------------------------------------------------------
:do_delete
call :check_lock || goto :eof
echo.
echo !msg_prof_delete_mode!
echo  !msg_prof_a_opt!
echo  !msg_prof_b_opt!
set "mode="
set /p "mode=!msg_prof_select_ab!"
echo !msg_prof_existing!
if /i "!mode!"=="A" (
    for /f "delims=" %%d in ('dir /b /ad "!BakDataFolder!-*" 2^>nul') do (
        set "dn=%%d"
        call :strlen "!BakDataFolder!"
        set /a blen+=1
        call :get_suffix "!dn!" !blen!
        echo    !suffix!
    )
)
if /i "!mode!"=="B" call :list_b
set "pname="
set /p "pname=!msg_prof_delete_name!"
if "!pname!"=="" goto :eof
call :valid_name "!pname!" || goto :eof
if /i "!mode!"=="A" (
    if not exist "!BakDataFolder!-!pname!" (
        echo !msg_prof_err_notfound! !BakDataFolder!-!pname!
        pause
        goto :eof
    )
    set "yn="
    set /p "yn=!msg_prof_delete_q!"
    if /i "!yn!"=="Y" (
        rd /s /q "!BakDataFolder!-!pname!"
        if not exist "!BakDataFolder!-!pname!" echo !msg_prof_ok_deleted_a!
    )
)
if /i "!mode!"=="B" (
    if /i "!pname!"=="!CurB!" (
        echo [Error] !msg_prof_cannot_delete!
        pause
        goto :eof
    )
    set "foundB="
    for %%i in (!SaveList!) do (
        set "item=%%~i"
        call set "item=!item!"
        if exist "!item!.!pname!" set "foundB=1"
    )
    if exist "RegBackup-!pname!" set "foundB=1"
    if not defined foundB (
        echo [Error] !msg_prof_notfound!
        pause
        goto :eof
    )
    set "yn="
    set /p "yn=!msg_prof_delete_q!"
    if /i not "!yn!"=="Y" goto :eof
    for %%i in (!SaveList!) do (
        set "item=%%~i"
        call set "item=!item!"
        if exist "!item!.!pname!\" (
            rd /s /q "!item!.!pname!"
            echo    !msg_prof_ok_rmfolder! !item!.!pname!
        ) else if exist "!item!.!pname!" (
            del /f /q "!item!.!pname!"
            echo    !msg_prof_ok_rmfile! !item!.!pname!
        )
    )
    if exist "RegBackup-!pname!" rd /s /q "RegBackup-!pname!"
    echo !msg_prof_ok_deleted! !pname!
)
pause
goto :eof

rem ---------------------------------------------------------------
:check_hasdata
set "hasdata="
for %%i in (!SaveList!) do (
    set "item=%%~i"
    call set "item=!item!"
    if exist "!item!" set "hasdata=1"
)
for %%k in (!RegList!) do (
    reg query "%%~k" >nul 2>&1
    if not errorlevel 1 set "hasdata=1"
)
goto :eof

:valid_name
set "chk=%~1"
echo(!chk!| findstr /r "[\\/:*?<>|]" >nul
if not errorlevel 1 (
    echo !msg_prof_err_name!
    exit /b 1
)
exit /b 0

:load_lang
for /f "usebackq tokens=1* delims==" %%a in ("%~1") do (
    set "lk=%%a"
    if /i "!lk:~0,4!"=="msg_" set "!lk!=%%b"
)
goto :eof

:read_ini
set "section="
for /f "usebackq delims=" %%l in ("!IniFile!") do (
    set "line=%%l"
    call :parse_line
)
goto :eof

:parse_line
set "t=!line: =!"
if "!t!"=="" goto :eof
if "!t:~0,1!"==";" goto :eof
if "!t:~0,1!"=="#" goto :eof
if "!t:~0,1!"=="[" (
    set "section=!t:~1,-1!"
    goto :eof
)
if /i "!section!"=="Config" (
    for /f "tokens=1* delims==" %%a in ("!line!") do (
        if /i "%%a"=="BakDataFolder" set "BakDataFolder=%%b"
        if /i "%%a"=="Lang" set "Lang=%%b"
    )
    goto :eof
)
if /i "!section!"=="SaveList" set "SaveList=!SaveList! "!line!""
if /i "!section!"=="RegList" set "RegList=!RegList! "!line!""
goto :eof
