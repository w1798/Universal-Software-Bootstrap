# Universal Software Bootstrap (USB) 萬用軟體前導程式

<p align="right">
  <a href="README.md">English</a> | <b>繁體中文</b>
</p>
   
這是一個專業、輕量且基於 Batch 腳本驅動的 Windows 軟體引導工具。USB 的核心使命是實現真正的「軟體可攜化」。透過自動化管理登錄檔 (Registry)、檔案同步 (File Sync) 以及目錄掛載 (Junctions)，USB 能在不影響宿主系統的前提下，為綠色軟體建立完美的執行環境，確保不留任何痕跡。

## 💡 開發理念 (Why USB?)
在 Windows 環境中，系統重灌或還原後，重新安裝軟體與調整設定往往是最耗時的過程。USB 的存在就是為了實現「重灌無痛化」：

系統碟瘦身：將軟體本體與資料保存在非系統碟（如 D 碟），縮小系統備份檔體積，節省空間。

快速恢復：系統還原後，無需重新安裝，直接執行啟動器即可恢復所有個人化設定。

保持系統純潔：軟體執行時產生的資料會在關閉後自動撤回儲存區，確保 C 碟不殘留垃圾。

## 🛠️ 綠色化標準作業流程 (Best Practice)
本工具建議搭配虛擬化軟體（如 VMware 或 Sandboxie-Plus）使用，以獲取最佳的可攜化效果：

環境隔離：在虛擬機或沙盒中安裝目標軟體。

變動追蹤：利用 Total Uninstall 或 Sandboxie-Plus 的檔案監視功能，找出軟體在 C:\ 產生的檔案、目錄及登錄檔（Registry）。

封裝佈署：將安裝後的軟體資料夾複製到存放目錄（如 D:\Portable\App）。

參數設定：將步驟 2 取得的檔案路徑與登錄檔鍵值寫入 start.ini。

一鍵啟動：透過 USB 啟動器，實現自動化還原設定、執行軟體、並在關閉後自動備份回 MyData。


## 🚀 核心特色

* **雙重儲存模式**：支援「實體檔案同步」與 **MkLinkJ (目錄連接點)** 掛載模式，針對大量資料讀取提供高效能解決方案。
* **彈性啟動選項**：選填的 `RunArgs`（啟動參數，每次啟動都會重新展開 `%RANDOM%`）與 `RunDir`（工作目錄），讓需要特定參數或特定工作目錄的軟體也能直接由 `start.ini` 啟動，不必額外寫 helper 批次檔。兩項皆為選填，不影響既有設定。
* **主機資料保留開關**：`HostBackup=1` 會先將 `[SaveList]` 中主機既有的資料**原地更名**為 `<原路徑>.usb-hostbak`（同磁碟更名、不複製檔案、瞬間完成），結束清理後再改回來；`HostBackup=0`（預設）維持原本直接刪除主機資料的行為。
* **登錄檔可攜化**：自動備份、還原並在關閉時清理 Windows 登錄檔鍵值。
* **動態指令鏈**：支援在主程式啟動前後執行多組自定義指令（使用 `|` 符號分隔）。
* **強健的進程監控**：主動監控程式狀態，確保所有背景「殭屍進程」在備份前皆已關閉。
* **安全清理機制**：內建 5 次強制刪除重試邏輯，解決檔案被鎖定導致的清理失敗，保護隱私。
* **透明化日誌**：詳細記錄執行過程 (`start_log.txt`)，包含系統錯誤訊息，方便排查問題。

## 📂 專案結構

```text
.
├── 0start.vbs                    # 靜默啟動器 (防止彈出黑色的 CMD 視窗)
├── start.bat                     # 啟動器核心引擎 (批次檔)
├── start.ini                     # 核心設定檔
├── USB Deployment Tool.bat       # [佈署用] USB 快速分發工具
├── config/                       # [佈署用] 存放各軟體的專屬設定檔 (*.ini)
├── SyncBackFree4USB.bat          # SyncBackFree 隨身碟專用，放在根目錄
└── MyData/                       # 可攜式資料儲存區 (自動產生)
    ├── C/                        # 模擬 C 槽的檔案路徑
    └── Registry.reg              # 登錄檔備份
```

ps. SyncBackFree4USB.bat
使用 SyncBackFree 時，放在隨身碟根目錄的軟體：

環境變數支援：引導器會自動偵測當前隨身碟代號並定義為 %MyDrive% / %MY_DRIVE% / %USB%。

跨路徑調用：無論隨身碟在哪一槽(如 Z 槽)，您皆可在指令或設定中使用 %MyDrive%\Doc 來精確定位隨身碟內的資料夾(Z:\Doc)。

## 🏗️ 部署說明 (Deployment)
為了方便大量管理不同軟體，本套件提供了自動化部署方案：

USB 快速分發
如果您有多個軟體需要安裝 USB 核心，可以使用 USB Deployment Tool.bat：

設定方式：將各個軟體的設定檔（如 GitHubDesktop.ini）放入 config 目錄中。

自動分發：執行部署工具後，系統會自動在目標路徑（如 D:\Portable）依據檔名建立對應資料夾，並將核心腳本與重新命名後的 start.ini 一併分發到位。


## ⚙️ 設定說明 (start.ini)
啟動器的所有行為皆由 start.ini 控制，以下為設定範例：
```text
[Config]
; 執行檔路徑（相對於本資料夾或絕對路徑）
RunExe=App\Software.exe
; 選填：工作目錄（預設為 start.bat 所在資料夾）
RunDir=App
; 選填：啟動參數（每次啟動都會重新展開 %RANDOM%）
RunArgs=run -t %RANDOM%
; 監控的進程名稱
ExeTaskName=Software.exe
; 使用掛載模式 (1) 或 實體同步 (0)
MkLinkJ=1
; 啟動模式: 被動等待 (1: start /wait) 或 主動監控 (0: loop monitor)
StartWait=0
; 選填：保留主機原有 SaveList 資料 (1) 或直接刪除 (0，預設)；建議搭配 MkLinkJ=1
HostBackup=0
; 開啟除錯模式 (1: 開啟, 0: 關閉)
DeBug=0

[SaveList]
; 需要持久化的資料夾或檔案
%AppData%\SoftwareName
%LocalAppData%\SoftwareName\settings.xml

[RegList]
; 需要持久化的登錄檔鍵值
HKEY_CURRENT_USER\Software\SoftwareVendor

[KillList]
; 關閉軟體後需強制結束的背景程序
SoftwareUpdater.exe

[BeforeCMDList]
; 啟動前執行的指令 (使用 | 分隔)
md temp_work | del /f /q old_cache.tmp

[AfterCMDList]
; 關閉後執行的指令
rd /s /q temp_work
```

### 選填設定說明

| 設定 | 預設值 | 說明 |
| --- | --- | --- |
| `RunDir` | `start.bat` 所在資料夾 | `RunExe` 的工作目錄，可填相對於 `start.bat` 的路徑。`RunExe` 會先解析完成再切換目錄，因此相對執行檔路徑仍可用；若目錄不存在則略過。 |
| `RunArgs` | 空白 | 附加在啟動指令後的參數。每次執行 `start.bat` 都會重新展開 `%RANDOM%` 等動態變數。 |
| `HostBackup` | `0` | 控制 `[SaveList]` 路徑上「主機原有資料」的處理方式：`0` 直接刪除（原行為）；`1` 先原地更名為`<原路徑>.usb-hostbak`（同磁碟更名，完全不複製檔案、不額外佔用空間），結束清理後再改回來。建議搭配 **MkLinkJ=1**；`[RegList]` 的登錄檔則不受此設定影響，一律備份並還原。 |

以上三項皆為選填，不填寫時的行為與舊版 `start.ini` 完全相同。

## 🛠️ 開始使用
將 0start.vbs、start.bat 與 start.ini 放置於軟體根目錄。

根據需求設定 start.ini 中的路徑與登錄檔鍵值。

執行 0start.vbs 即可靜默啟動您的軟體。

若遇到問題，請查看 start_log.txt 取得詳細錯誤資訊。

## 🛡️ 安全性建議
系統根目錄保護：內建防誤刪機制，禁止對 Windows、Program Files、Users 等核心目錄進行寫入或清理動作。

原子化操作：使用臨時批次檔執行技術，避免執行期間發生檔案佔用衝突。

編碼提醒：`start.ini` 請存為 **UTF-8 with BOM + Windows (CRLF)**，並保留第一行 `;` 註解（BOM 會被該行註解吸收；若存成 LF-only，`start.bat` 的 `for /f` 可能漏讀部分設定行）。`start.bat` 請存為 **UTF-8 無 BOM + CRLF**（開頭會自動 `chcp 65001` 切換主控台編碼，結束時還原；UTF-8 BOM 會在 `@echo off` 前多出亂碼字元而無法執行）。注意 Windows 7 的 `chcp 65001` 有已知問題，UTF-8 版建議在 Windows 10/11 使用。

## 🤝 徵求設定檔分享 (Community Contributions)
為了讓更多人能立即享受軟體綠色化的便利，誠摯邀請您分享已調校完成的 start.ini！

如何分享：您可以透過 Discussions 貼上您的設定內容。

分享好處：我會將經過驗證的設定檔收錄至 config/ 目錄中。未來其他使用者只需透過「USB Deployment Tool.bat」，即可一鍵完成該軟體的可攜化配置，無需重新分析路徑。


## 📜 授權條款
本專案採用 GPLv3 License 授權 - 詳情請參閱 LICENSE 檔案。

## ✍️ 作者
Charles Nextime 熱衷於軟體綠色化與自動化腳本開發。


## 💬 留言與交流
如果你有任何建議或想說的話，歡迎點擊下方連結參與討論：

[![Giscus Discussions](https://img.shields.io/badge/💬-Giscus%20Discussions-blue?style=for-the-badge)](https://github.com/w1798/my-comments/discussions)

![Visitors](https://api.visitorbadge.io/api/visitors?path=w1798.USB&label=VIEWS&countColor=%2379c83d&style=flat-square)

<p align="center">Copyright (c) 2026 Charles Nextime</p>
