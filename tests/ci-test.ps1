# Universal-Software-Bootstrap CI 自動測試（GitHub Actions windows runner 用）
# 無人值守：假程式 = ping.exe 複製改名的 USBFakeApp.exe，不開 GUI。
# 只碰假資料 USBTestApp（%AppData% 與 HKCU\Software）。
# 結束碼：全過 0，有 FAIL 1。

$ErrorActionPreference = 'Continue'
$RepoRoot = Split-Path -Parent (Split-Path -Parent $MyInvocation.MyCommand.Path)
$Kit = Join-Path $env:TEMP 'USB-CI-Test'
if (Test-Path $Kit) { Remove-Item $Kit -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path $Kit | Out-Null
Copy-Item (Join-Path $RepoRoot 'start.bat') $Kit -Force
Copy-Item "$env:SystemRoot\System32\ping.exe" (Join-Path $Kit 'USBFakeApp.exe') -Force
$AppData = $env:APPDATA
$HostDir = Join-Path $AppData 'USBTestApp'
$HostBak = "$HostDir.usb-hostbak"
$HostTmp = "$HostDir.usb-tmp"
$ParenDir = Join-Path $AppData 'USBTest (x86)\data'
$RegKey = 'HKCU:\Software\USBTestApp'
$Results = Join-Path $RepoRoot 'test-results'
$script:Pass = 0
$script:Fail = 0
$script:FailList = @()

function Assert($Name, $Cond) {
    if ($Cond) {
        Write-Host "  [PASS] $Name" -ForegroundColor Green
        $script:Pass++
    } else {
        Write-Host "  [FAIL] $Name" -ForegroundColor Red
        $script:Fail++
        $script:FailList += $Name
    }
}

function Wait-For($Desc, $Script, $TimeoutSec) {
    $deadline = (Get-Date).AddSeconds($TimeoutSec)
    while ((Get-Date) -lt $deadline) {
        if (& $Script) { return $true }
        Start-Sleep -Milliseconds 500
    }
    Write-Host "  [TIMEOUT] $Desc" -ForegroundColor Yellow
    return $false
}

function Write-Ini($MkLinkJ, $HostBackup, $SavePath) {
    $ini = @"
; USB 自動測試設定（由 test.ps1 產生）
[Config]
RunExe=USBFakeApp.exe
RunArgs=-n 120 127.0.0.1
ExeTaskName=USBFakeApp.exe
StartWait=0
MkLinkJ=$MkLinkJ
HostBackup=$HostBackup
UseOld=0
DeBug=0
Lang=TW
BakDataFolder=MyData
StartDelay=10
ErrorTimeout=1
MonitorInterval=1
StartLog=start_log.txt

[SaveList]
$SavePath

[RegList]
HKEY_CURRENT_USER\Software\USBTestApp

[KillList]

[BeforeCMDList]

[AfterCMDList]
"@
    $enc = New-Object System.Text.UTF8Encoding($true)
    [System.IO.File]::WriteAllText((Join-Path $Kit 'start.ini'), ($ini -replace "`n", "`r`n"), $enc)
}

function Get-SeedDir($SavePath) {
    # 與 start.bat get_full_path 相同規則：MyData\<磁碟>\<去掉磁碟的路徑>
    $abs = [System.Environment]::ExpandEnvironmentVariables($SavePath)
    $drive = $abs.Substring(0, 1)
    $remain = $abs.Substring(3)
    return Join-Path $Kit ("MyData\$drive\$remain")
}

function Reset-FakeData($SavePath) {
    # 清掉上一輪假資料（只限 USBTestApp 相關路徑）
    foreach ($p in @($HostDir, $HostBak, $HostTmp, $ParenDir)) {
        if (Test-Path $p) { cmd /c rd /s /q "$p" 2>$null | Out-Null }
        if (Test-Path $p) { Remove-Item $p -Recurse -Force -ErrorAction SilentlyContinue }
    }
    if (Test-Path $RegKey) { Remove-Item $RegKey -Recurse -Force -ErrorAction SilentlyContinue }
    $myData = Join-Path $Kit 'MyData'
    if (Test-Path $myData) { Remove-Item $myData -Recurse -Force -ErrorAction SilentlyContinue }
    # 主機假資料
    $abs = [System.Environment]::ExpandEnvironmentVariables($SavePath)
    New-Item -ItemType Directory -Force -Path $abs | Out-Null
    Set-Content -Path (Join-Path $abs 'host.txt') -Value 'host-data'
    # 登錄檔假鍵值
    New-Item -Path $RegKey -Force | Out-Null
    Set-ItemProperty -Path $RegKey -Name 'Marker' -Value 'host'
    # MyData 種子
    $seed = Get-SeedDir $SavePath
    New-Item -ItemType Directory -Force -Path $seed | Out-Null
    Set-Content -Path (Join-Path $seed 'portable.txt') -Value 'portable-data'
    return $seed
}

function Start-Launcher {
    # runner 預設 codepage 437 會把 CP950 中文字節拆開誤判（含 | 等符號），
    # 先切 950 模擬繁中 Windows 再跑 start.bat
    $p = Start-Process -FilePath 'cmd.exe' -ArgumentList '/c chcp 950 >nul & start.bat' -WorkingDirectory $Kit -PassThru
    return $p
}

function Wait-Launcher($Proc, $TimeoutSec) {
    $ok = Wait-For 'launcher exit' { $Proc.HasExited } $TimeoutSec
    if (-not $ok) {
        Write-Host '  啟動器逾時未結束，強制結束' -ForegroundColor Yellow
        Stop-Process -Id $Proc.Id -Force -ErrorAction SilentlyContinue
    }
    return $ok
}

function Stop-Notepad {
    taskkill /f /t /im USBFakeApp.exe 2>$null | Out-Null
    Get-Process -Name 'USBFakeApp' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
    Start-Sleep -Milliseconds 500
}

function Save-Log($Name) {
    $log = Join-Path $Kit 'start_log.txt'
    if (Test-Path $log) {
        Copy-Item $log (Join-Path $Results "$Name.log") -Force
    }
}

# ---------- 前置檢查 ----------
Write-Host '=== Universal-Software-Bootstrap CI 自動測試 ==='
if (-not (Test-Path (Join-Path $Kit 'start.bat'))) {
    Write-Host '找不到 start.bat（應在 repo 根目錄）。' -ForegroundColor Red
    exit 1
}
Stop-Notepad
New-Item -ItemType Directory -Force -Path $Results | Out-Null

# ---------- 測試 A：MkLinkJ + HostBackup ----------
Write-Host "`n--- 測試 A：MkLinkJ 掛載 + HostBackup ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
Write-Ini 1 1 '%AppData%\USBTestApp'
$proc = Start-Launcher
$mounted = Wait-For 'junction 建立' {
    (Test-Path (Join-Path $HostDir 'portable.txt')) -and
    -not (Test-Path (Join-Path $HostDir 'host.txt'))
} 30
Assert 'A1 掛載後看得到 portable.txt、看不到 host.txt' $mounted
Assert 'A2 host.txt 在 .usb-hostbak 裡' (Test-Path (Join-Path $HostBak 'host.txt'))
Set-Content -Path (Join-Path $HostDir 'new.txt') -Value 'new-data'
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Assert 'A3 主機資料還原（host.txt 回來）' (Test-Path (Join-Path $HostDir 'host.txt'))
Assert 'A4 .usb-hostbak 已消失' (-not (Test-Path $HostBak))
Assert 'A5 MyData 有 portable.txt 與 new.txt' ((Test-Path (Join-Path $seed 'portable.txt')) -and (Test-Path (Join-Path $seed 'new.txt')))
Assert 'A6 登錄檔鍵已刪除' (-not (Test-Path $RegKey))
$regFile = Get-ChildItem (Join-Path $Kit 'MyData') -Filter '*.reg' -Recurse -ErrorAction SilentlyContinue | Select-Object -First 1
if ($regFile) { Write-Host "  .reg 備份檔：$($regFile.FullName)" }
if (-not $regFile) { Write-Host '  MyData 內容：'; Get-ChildItem (Join-Path $Kit 'MyData') -Recurse -ErrorAction SilentlyContinue | ForEach-Object { Write-Host "    $($_.FullName)" } }
Assert 'A7 MyData 有 .reg 備份' ([bool]$regFile)
Save-Log 'A'

# ---------- 測試 B：登錄檔還原 ----------
Write-Host "`n--- 測試 B：登錄檔還原 ---"
$proc = Start-Launcher
$regBack = Wait-For '登錄檔還原' {
    (Test-Path $RegKey) -and ((Get-ItemProperty $RegKey -ErrorAction SilentlyContinue).Marker -eq 'host')
} 30
Assert 'B1 執行中登錄檔 Marker=host 已還原' $regBack
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Assert 'B2 結束後登錄檔鍵已刪除' (-not (Test-Path $RegKey))
Save-Log 'B'

# ---------- 測試 C：同步模式 ----------
Write-Host "`n--- 測試 C：同步模式 MkLinkJ=0 ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
Write-Ini 0 0 '%AppData%\USBTestApp'
$proc = Start-Launcher
$synced = Wait-For '同步還原' {
    (Test-Path (Join-Path $HostDir 'portable.txt')) -and
    -not (Test-Path (Join-Path $HostDir 'host.txt'))
} 30
Assert 'C1 乾淨替換（只有 portable.txt）' $synced
Set-Content -Path (Join-Path $HostDir 'sync-new.txt') -Value 'sync-data'
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Assert 'C2 結束後主機資料夾已刪除' (-not (Test-Path $HostDir))
Assert 'C3 MyData 有 sync-new.txt' (Test-Path (Join-Path $seed 'sync-new.txt'))
Save-Log 'C'

# ---------- 測試 D：.usb-tmp 保護 ----------
Write-Host "`n--- 測試 D：.usb-tmp 已存在保護 ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
Write-Ini 1 1 '%AppData%\USBTestApp'
New-Item -ItemType Directory -Force -Path $HostTmp | Out-Null
$proc = Start-Launcher
Wait-For '假程式開啟' { [bool](Get-Process -Name 'USBFakeApp' -ErrorAction SilentlyContinue) } 30 | Out-Null
Start-Sleep -Seconds 3
Assert 'D1 主機 host.txt 完好未被刪' (Test-Path (Join-Path $HostDir 'host.txt'))
$logText = Get-Content (Join-Path $Kit 'start_log.txt') -Raw -ErrorAction SilentlyContinue
Assert 'D2 log 有暫存警告' ($logText -match 'usb-tmp')
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Save-Log 'D'

# ---------- 測試 E：括號路徑 ----------
Write-Host "`n--- 測試 E：括號路徑 ---"
$seed = Reset-FakeData '%AppData%\USBTest (x86)\data'
Write-Ini 1 1 '%AppData%\USBTest (x86)\data'
$proc = Start-Launcher
$parenOk = Wait-For '括號路徑掛載' {
    (Test-Path (Join-Path $ParenDir 'portable.txt')) -and
    -not (Test-Path (Join-Path $ParenDir 'host.txt'))
} 30
Assert 'E1 括號路徑正常掛載' $parenOk
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Assert 'E2 結束後主機資料還原' (Test-Path (Join-Path $ParenDir 'host.txt'))
Save-Log 'E'

# ---------- 測試 F：程式已在執行 ----------
Write-Host "`n--- 測試 F：程式已在執行 ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
Write-Ini 1 1 '%AppData%\USBTestApp'
$np = Start-Process -FilePath (Join-Path $Kit 'USBFakeApp.exe') -ArgumentList '-n 120 127.0.0.1' -PassThru -WindowStyle Hidden
Start-Sleep -Seconds 2
$proc = Start-Launcher
# 錯誤彈窗是 mshta，等它出現後關掉，讓啟動器結束
Wait-For '錯誤彈窗出現' { [bool](Get-Process -Name 'mshta' -ErrorAction SilentlyContinue) } 30 | Out-Null
Get-Process -Name 'mshta' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Wait-Launcher $proc 60 | Out-Null
Assert 'F1 主機 host.txt 未被更動' (Test-Path (Join-Path $HostDir 'host.txt'))
Assert 'F2 沒有建立 .usb-hostbak' (-not (Test-Path $HostBak))
Stop-Notepad
Save-Log 'F'

# ---------- 測試 G：檔案型項目 MkLinkJ 第一次執行 ----------
Write-Host "`n--- 測試 G：檔案型項目第一次執行 ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
Remove-Item (Join-Path $Kit 'MyData') -Recurse -Force -ErrorAction SilentlyContinue
$hostFile = Join-Path $HostDir 'settings.ini'
Set-Content -Path $hostFile -Value 'host-setting'
Write-Ini 1 1 '%AppData%\USBTestApp\settings.ini'
$proc = Start-Launcher
$fileOk = Wait-For '檔案項目建立' { Test-Path $hostFile } 30
Start-Sleep -Seconds 2
Assert 'G1 主機 settings.ini 存在（檔案而非目錄）' ((Test-Path $hostFile) -and -not (Get-Item $hostFile).PSIsContainer)
Set-Content -Path $hostFile -Value 'portable-setting'
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
$dataFile = Join-Path (Get-SeedDir '%AppData%\USBTestApp') 'settings.ini'
Assert 'G2 MyData settings.ini 內容已備份' ((Test-Path $dataFile) -and ((Get-Content $dataFile -Raw) -match 'portable-setting'))
Assert 'G3 主機 settings.ini 還原為 host-setting' ((Get-Content $hostFile -Raw) -match 'host-setting')
Save-Log 'G'

# ---------- 測試 H：ini 空格容忍 ----------
Write-Host "`n--- 測試 H：ini 空格容忍 ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
$iniH = @"
; 測試 H
[ Config ]
RunExe = USBFakeApp.exe
RunArgs = -n 120 127.0.0.1
ExeTaskName = USBFakeApp.exe
StartWait = 0
MkLinkJ = 1
HostBackup = 1
Lang = TW
StartDelay = 5
ErrorTimeout = 1
MonitorInterval = 3
StartLog = start_log.txt

[SaveList]
%AppData%\USBTestApp

[RegList]
HKEY_CURRENT_USER\Software\USBTestApp
"@
$enc = New-Object System.Text.UTF8Encoding($true)
[System.IO.File]::WriteAllText((Join-Path $Kit 'start.ini'), ($iniH -replace "`n", "`r`n"), $enc)
$proc = Start-Launcher
$hOk = Wait-For '空格 ini 掛載' {
    (Test-Path (Join-Path $HostDir 'portable.txt')) -and
    -not (Test-Path (Join-Path $HostDir 'host.txt'))
} 30
Assert 'H1 key/區段有空格仍正常掛載' $hOk
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Save-Log 'H'

# ---------- 測試 I：單一實例鎖 ----------
Write-Host "`n--- 測試 I：單一實例鎖 ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
Write-Ini 1 1 '%AppData%\USBTestApp'
New-Item -ItemType Directory -Force -Path (Join-Path $Kit '.usb-lock') | Out-Null
$proc = Start-Launcher
Wait-For '鎖定錯誤彈窗' { [bool](Get-Process -Name 'mshta' -ErrorAction SilentlyContinue) } 30 | Out-Null
Get-Process -Name 'mshta' -ErrorAction SilentlyContinue | Stop-Process -Force -ErrorAction SilentlyContinue
Wait-Launcher $proc 60 | Out-Null
Assert 'I1 主機 host.txt 未被更動' (Test-Path (Join-Path $HostDir 'host.txt'))
Assert 'I2 鎖定資料夾未被誤刪' (Test-Path (Join-Path $Kit '.usb-lock'))
Remove-Item (Join-Path $Kit '.usb-lock') -Recurse -Force -ErrorAction SilentlyContinue
Save-Log 'I'

# ---------- 測試 J：部署工具 ----------
Write-Host "`n--- 測試 J：部署工具 ---"
$deploySrc = Join-Path $env:TEMP 'USB-Deploy-Src'
$deployDst = Join-Path $env:TEMP 'USB-Deploy-Dst'
foreach ($d in @($deploySrc, $deployDst)) {
    if (Test-Path $d) { Remove-Item $d -Recurse -Force -ErrorAction SilentlyContinue }
}
New-Item -ItemType Directory -Force -Path (Join-Path $deploySrc 'config') | Out-Null
Copy-Item (Join-Path $RepoRoot 'start.bat') $deploySrc -Force
Copy-Item (Join-Path $RepoRoot '0start.vbs') $deploySrc -Force
Copy-Item (Join-Path $RepoRoot 'USB Deployment Tool.bat') $deploySrc -Force
Set-Content -Path (Join-Path $deploySrc 'config\TestProg.ini') -Value '; test config'
Set-Content -Path (Join-Path $deploySrc 'config\NoSuchApp.ini') -Value '; no folder'
New-Item -ItemType Directory -Force -Path (Join-Path $deployDst 'TestProg') | Out-Null
$tool = Join-Path $deploySrc 'USB Deployment Tool.bat'
cmd /c "chcp 950 >nul & `"$tool`" `"$deployDst`" < nul" | Out-Null
Assert 'J1 部署產生 start.ini/start.bat/0start.vbs' (
    (Test-Path (Join-Path $deployDst 'TestProg\start.ini')) -and
    (Test-Path (Join-Path $deployDst 'TestProg\start.bat')) -and
    (Test-Path (Join-Path $deployDst 'TestProg\0start.vbs')))
cmd /c "chcp 950 >nul & `"$tool`" `"$deployDst`" < nul" | Out-Null
Assert 'J3 不存在的目錄不自動建立' (-not (Test-Path (Join-Path $deployDst 'NoSuchApp')))
Assert 'J2 再次部署前備份 .bak' (Test-Path (Join-Path $deployDst 'TestProg\start.ini.bak'))

# ---------- 測試 K：巢狀 SaveList 略過子項 ----------
Write-Host "`n--- 測試 K：巢狀 SaveList ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
$iniK = (Get-Content (Join-Path $Kit 'start.ini') -Raw)
Write-Ini 1 1 '%AppData%\USBTestApp'
$iniText = [System.IO.File]::ReadAllText((Join-Path $Kit 'start.ini'))
$iniText = $iniText -replace [regex]::Escape('%AppData%\USBTestApp'), "%AppData%\USBTestApp`r`n%AppData%\USBTestApp\sub"
[System.IO.File]::WriteAllText((Join-Path $Kit 'start.ini'), $iniText, (New-Object System.Text.UTF8Encoding($true)))
$proc = Start-Launcher
$kOk = Wait-For '巢狀清單仍正常掛載' { Test-Path (Join-Path $HostDir 'portable.txt') } 30
Assert 'K1 巢狀子項略過、父項正常掛載' $kOk
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Save-Log 'K'

# ---------- 測試 L：上層 junction 穿透阻擋 ----------
Write-Host "`n--- 測試 L：junction 穿透阻擋 ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
$outside = Join-Path $env:TEMP 'USB-Outside'
if (Test-Path $outside) { Remove-Item $outside -Recurse -Force -ErrorAction SilentlyContinue }
New-Item -ItemType Directory -Force -Path (Join-Path $outside 'data') | Out-Null
Set-Content -Path (Join-Path $outside 'data\outside.txt') -Value 'outside-data'
$linkPath = Join-Path $env:AppData 'USBLinkTest'
if (Test-Path $linkPath) { cmd /c rd "$linkPath" 2>$null | Out-Null }
cmd /c mklink /j "$linkPath" "$outside" | Out-Null
Write-Ini 1 1 '%AppData%\USBLinkTest\data'
$proc = Start-Launcher
Wait-For '假程式開啟' { [bool](Get-Process -Name 'USBFakeApp' -ErrorAction SilentlyContinue) } 30 | Out-Null
Start-Sleep -Seconds 3
Assert 'L1 junction 內資料未被動' (Test-Path (Join-Path $outside 'data\outside.txt'))
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Assert 'L2 結束後 junction 內資料仍在' (Test-Path (Join-Path $outside 'data\outside.txt'))
cmd /c rd "$linkPath" 2>$null | Out-Null
Save-Log 'L'

# ---------- 測試 M：當機殘留 hostbak 復原 ----------
Write-Host "`n--- 測試 M：當機殘留復原 ---"
$seed = Reset-FakeData '%AppData%\USBTestApp'
Write-Ini 1 1 '%AppData%\USBTestApp'
Move-Item $HostDir $HostBak -Force
$proc = Start-Launcher
$mOk = Wait-For '殘留 hostbak 處理後正常掛載' { Test-Path (Join-Path $HostDir 'portable.txt') } 30
Assert 'M1 殘留 hostbak 復原後正常掛載' $mOk
Stop-Notepad
Wait-Launcher $proc 60 | Out-Null
Assert 'M2 結束後主機資料還原' (Test-Path (Join-Path $HostDir 'host.txt'))
Save-Log 'M'

# ---------- 結果 ----------
Write-Host "`n=== 結果：PASS $script:Pass / FAIL $script:Fail ==="
if ($script:Fail -gt 0) {
    Write-Host '失敗項目：' -ForegroundColor Red
    $script:FailList | ForEach-Object { Write-Host "  - $_" -ForegroundColor Red }
    Write-Host "log 在 $Results，把失敗項目的 log 給呆鴨看。"
} else {
    Write-Host '全部通過。' -ForegroundColor Green
}
Stop-Notepad
if ($script:Fail -gt 0) {
    Write-Host "`n=== 失敗診斷：各項 start_log ==="
    Get-ChildItem $Results -Filter '*.log' -ErrorAction SilentlyContinue | ForEach-Object {
        Write-Host "`n----- $($_.Name) -----"
        Get-Content $_.FullName -ErrorAction SilentlyContinue | Select-Object -Last 40
    }
    exit 1
} else { exit 0 }
