# Universal Software Bootstrap (USB) 萬用軟體前導程式

<p align="right">
  <b>English</b> | <a href="README_TW.md">繁體中文</a>
</p>

A professional, batch-driven Universal Software Bootstrap (USB) for Windows. It ensures true portability by automating registry handling, file synchronization, and directory junctions, leaving zero traces on the host system.
---

## 💡 Development Philosophy (Why USB?)
In the Windows environment, re-installing software and re-configuring personal settings after a system restoration or OS re-installation is often the most time-consuming task. H was created to achieve a "Painless Restoration" experience:

System Partition Slimming: By keeping software binaries and data on a non-system partition (e.g., D: drive), the system backup image remains compact, saving significant storage space.

Instant Recovery: After a system restoration, there is no need for re-installation. Simply run the launcher to restore all personalized settings instantly.

Maintain System Purity: Data generated during software execution is automatically retracted to the storage area upon closing, ensuring the C: drive remains clean and clutter-free.

## 🛠️ Portabilization Workflow (Best Practice)
This suite is best used in conjunction with virtualization or monitoring tools (such as VMware, Sandboxie-Plus, or Total Uninstall) to achieve the best portabilization results:

Isolated Installation: Install the target software within a Virtual Machine or a Sandbox.

Change Tracking: Use Total Uninstall or the file monitoring features of Sandboxie-Plus to identify exactly which files, directories, and Registry keys the software creates on the C:\ drive.

Deployment: Copy the installed software folder to your portable directory (e.g., D:\Portable\App).

Configuration: Enter the file paths and Registry keys identified in Step 2 into the start.ini file.

One-Click Launch: Use the USB launcher to automate the restoration of settings, execute the software, and back up all changes back to MyData upon exit.

## 🚀 Key Features

* **Dual Storage Modes**: Supports both "Physical File Sync" and **MkLinkJ (Junction)** mounting modes, providing high-performance solutions for data-heavy applications.
* **Flexible Launch Options**: Optional `RunArgs` (command-line arguments, with `%RANDOM%` re-expanded on every launch) and `RunDir` (working directory) let you launch apps that require specific parameters or a specific working directory without extra helper scripts. Both are optional, so existing configurations remain unchanged.
* **Optional Host Data Preservation**: `HostBackup=1` renames any existing host data listed in `[SaveList]` in place to `<path>.usb-hostbak` on the same drive (instant rename, no file copy) before launch, then renames it back after cleanup; `HostBackup=0` (default) keeps the original behavior of removing host data directly.
* **Registry Portability**: Automatically backs up, restores, and cleans up Windows Registry keys upon exit.
* **Dynamic Command Chains**: Supports multiple custom commands before and after the main program execution (separated by the `|` symbol).
* **Robust Process Monitoring**: Actively monitors program status to ensure all background "zombie processes" are terminated before final backup.
* **Safe Cleanup Mechanism**: Built-in 5-retry logic for forced deletion to resolve file-lock issues and protect privacy.
* **Transparent Logging**: Detailed execution logs (`start_log.txt`) including system error messages for easy troubleshooting.

---

## 📂 Project Structure

```text
.
├── 0start.vbs                 # Silent Launcher (Prevents CMD window pop-ups)
├── start.bat                  # Core Launcher Engine (Batch script)
├── start.ini                  # Core Configuration File
├── USB Deployment Tool.bat    # [Deployment] Rapid distribution tool
├── USB-Profile-Tool.bat       # Profile tool: back up / switch user profiles
├── lang.ini                   # Traditional Chinese messages (loaded when Lang=TW)
├── config/                    # [Deployment] App-specific config files (*.ini)
├── SyncBackFree4USB.bat       # Entry loader for USB root (Example for SyncBackFree)
└── MyData/                    # Portable Data Storage (Auto-generated)
    ├── C/                     # Simulated C: Drive file paths
    └── *.reg                     # One .reg backup per registry key



💡 USB Entry Loader (e.g., SyncBackFree4USB.bat)
Specifically designed for software placed at the root of a USB drive:

Environment Variable Support: Automatically detects the current drive letter and defines %MyDrive%, %MY_DRIVE%, and %USB%.

Cross-Path Referencing: Regardless of the drive letter assigned (e.g., Z:), you can use %MyDrive%\Doc in settings to accurately locate folders on the USB drive.

```

## 🏗️ Deployment Guide
To manage multiple software packages efficiently, USB provides an automated deployment solution:

USB Rapid Distribution
Use the USB Deployment Tool.bat to install the USB core into multiple app directories:

Configuration: Place your app-specific settings (e.g., GitHubDesktop.ini) into the config directory.

Automated Distribution: The tool deploys only to existing app folders under the target path (e.g., D:\Portable); missing folders are skipped (SKIP), never auto-created. It distributes the core scripts, lang.ini, the profile tool, and the renamed start.ini, backing up overwritten files as .bak.


## 👤 Profile Tool (USB-Profile-Tool.bat)

Run it in the app folder (next to start.bat and start.ini). It backs up and switches user profiles based on SaveList/RegList in start.ini, like browser user switching:

- **Mode A (portable)**: copies data into `MyData-<name>` in this folder; switching renames it with `MyData`, and start.bat uses that data. Data travels with the app.
- **Mode B (in place)**: renames host items with a `.<name>` suffix; switching renames them back. No copying, instant, data stays on this computer. Registry exports go to `RegBackup-<name>`.
- Menu: back up current data, switch profile, list profiles, clear current host data, restore an A profile to the host, delete a profile.
- Duplicate profile names are blocked; switching with unnamed current data asks for a save name first (blank = cancel), so data is never lost or mixed.
- Backup, switch, clear and delete are blocked while the app is running (.usb-lock present).
- Bilingual UI: follows Lang in start.ini; Lang=TW with lang.ini present shows Chinese, otherwise English.

## ⚙️ Configuration (start.ini)
```text
The launcher is entirely driven by the start.ini file.
[Config]
; Main executable path (relative to this folder or absolute)
RunExe=App\Software.exe
; Optional: working directory (default: folder containing start.bat)
RunDir=App
; Optional: launch arguments (%RANDOM% is re-expanded on each launch)
RunArgs=run -t %RANDOM%
; Process name for monitoring
ExeTaskName=Software.exe
; Use MkLink Junction (1) or Physical Sync (0)
MkLinkJ=1
; Mode: Passive (1: start /wait) or Active (0: loop monitor)
StartWait=0
; Optional: preserve existing host data from SaveList (1) or delete it directly (0, default)
; Recommended with MkLinkJ=1
HostBackup=0
; Enable debug pause (1: On, 0: Off)
DeBug=0

[SaveList]
; Folders or files to persist
%AppData%\SoftwareName
%LocalAppData%\SoftwareName\settings.xml

[RegList]
; Registry keys to persist
HKEY_CURRENT_USER\Software\SoftwareVendor

[KillList]
; Background processes to terminate after closing
SoftwareUpdater.exe

[BeforeCMDList]
; Commands to run before launch (use | to separate)
md temp_work | del /f /q old_cache.tmp

[AfterCMDList]
; Commands to run after closing
rd /s /q temp_work
```

### Optional settings in detail

| Setting | Default | Description |
| --- | --- | --- |
| `RunDir` | `start.bat` folder | Working directory for `RunExe`, relative to `start.bat`. `RunExe` is resolved before switching directories, so relative executable paths still work. Ignored if the folder does not exist. |
| `RunArgs` | empty | Arguments appended to the launch command. `%RANDOM%` (or other dynamic variables) is expanded each time `start.bat` runs. |
| `HostBackup` | `0` | Controls host data found at `[SaveList]` paths. `0` deletes it (original behavior). `1` renames it in place to `<path>.usb-hostbak` on the same drive before mounting and renames it back after cleanup — an instant metadata operation with **no file copying** and no extra disk space. Recommended with **MkLinkJ=1**; registry keys in `[RegList]` are always backed up and restored regardless of this setting. |

`RunDir`, `RunArgs`, and `HostBackup` are all optional; leaving them out produces exactly the same behavior as older `start.ini` files.

## 🛠️ Getting Started
Place 0start.vbs, start.bat, and your start.ini in the application's root directory.

Configure your paths and registry keys in start.ini.

Run 0start.vbs to launch your application silently.

Check start_log.txt if any issues occur during the process.

## 🛡️ Safety & Security
System Root Protection: Built-in protection prevents writing to or cleaning critical directories like Windows, Program Files, or Users.

Atomic Operations: Uses temporary batch execution techniques to avoid file occupancy conflicts during runtime.

Encoding Note: Save `start.ini` as **UTF-8 with BOM + Windows (CRLF)** and keep the first line as a `;` comment (the BOM is consumed by that comment line; LF-only line endings can cause `for /f` to skip lines in `start.bat`). Save `.bat` files as **ANSI (CP950 on Traditional Chinese Windows) + CRLF without BOM**, matching the classic CMD default code page for the most stable behavior; UTF-8 requires `chcp 65001` and can fail to display Chinese messages with unsupported console fonts, and a UTF-8 BOM breaks `cmd.exe` at `@echo off`.

## 🤝 Community Contributions
To make software portabilization even easier for everyone, I sincerely invite you to share your fine-tuned start.ini configurations!

How to Contribute: You can post your configuration in the Discussions area.

Why Share?: Verified configurations will be added to the config/ directory. Future users can then use the "USB Deployment Tool" to set up their portable apps instantly without having to re-analyze file paths or registry keys.

## 🛡️ Safety & Testing
SaveList paths are restricted to a whitelist (user profile, AppData, LocalAppData, ProgramData, Public, plus custom `[AllowList]` roots); paths passing through a junction are blocked; nested SaveList entries are skipped; a single-instance lock (`.usb-lock`) prevents concurrent runs; leftover `.usb-hostbak` from a crash is restored on startup; failed copies never delete the source. The deployment tool backs up existing files to `.bak` before overwriting. GitHub Actions runs automated tests A-M on Windows for every change.

## ⚠️ Known Limitations
- Use environment-variable paths in `start.ini` (e.g. `%AppData%\Software`); literal non-ASCII paths may hit encoding issues.
- Paths over 240 characters warn; 260+ cannot be fully handled by batch.
- KillList kills by image name, including same-named unrelated processes.
- For fork-style apps, set `ExeTaskName` to the long-lived process.
- Before/After commands are separated by `|` and cannot contain pipes; they run in a subshell.

## Changelog

### 1.0.4 (unreleased)
- Added USB-Profile-Tool.bat: Mode A portable / Mode B in-place profile backup, switch, restore and delete; bilingual UI sharing lang.ini.
- start.bat, 0start.vbs, SyncBackFree4USB.bat and the deployment tool are now pure English ASCII; Chinese messages moved to lang.ini (loaded when Lang=TW, English fallback when absent).
- SaveList paths ending with \ or / are forced as folders; variable-support notes moved into the SaveList section of start.ini.
- Deployment tool also copies lang.ini and USB-Profile-Tool.bat.

### 1.0.3
- Safety: SaveList whitelist, junction traversal block, nested list skip, single-instance lock, crash leftover recovery, failed copies keep source.
- Deployment tool: only deploys to existing folders, .bak backup before overwrite, success/fail/skip summary.
- 0start.vbs finds start.bat when launched from a shortcut.
- GitHub Actions automated tests A-M.

## 📜 License
This project is licensed under the GPLv3 License - see the LICENSE file for details.

✍️ Author
Charles Nextime – Passionate about software portability and automation script development.

## 💬 Feedback & Discussion
If you have any suggestions or would like to share your thoughts, feel free to join the discussion:

[![Giscus Discussions](https://img.shields.io/badge/💬-Giscus%20Discussions-blue?style=for-the-badge)](https://github.com/w1798/my-comments/discussions)

![Visitors](https://api.visitorbadge.io/api/visitors?path=w1798.USB&label=VIEWS&countColor=%2379c83d&style=flat-square)


<p align="center">Copyright (c) 2026 Charles Nextime</p>
