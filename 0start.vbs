Dim objShell, list, i, cmd, style, wait
Set objShell = WScript.CreateObject("WScript.Shell")

' 切到腳本所在資料夾，避免從捷徑啟動時找不到 start.bat
' Run from the script folder so shortcuts work too
objShell.CurrentDirectory = Left(WScript.ScriptFullName, Len(WScript.ScriptFullName) - Len(WScript.ScriptName))

' 傳參數 s 給 start.bat 關掉除錯模式。
' Pass "s" to start.bat to disable debug mode.

' 每筆: Array(要跑的指令, 視窗樣式, 是否等待)
'   視窗樣式: 0=隱藏  1=正常  6=最小化
'   是否等待: True=等它跑完才換下一個  False=不等
' Each entry: Array(command to run, window style, wait flag)
'   Window style: 0=Hidden  1=Normal  6=Minimized
'   Wait flag: True=wait for it to finish before the next one  False=do not wait

' 執行檔用 #開頭 = 暫時停用
' Commands starting with "#" are temporarily disabled
list = Array( _
    Array("#update.bat",  1, True),  _
    Array("start.bat s",  0, False)   _
)

For i = 0 To UBound(list)
    cmd   = list(i)(0)
    style = list(i)(1)
    wait  = list(i)(2)
    If Left(cmd, 1) <> "#" Then
        objShell.Run "cmd.exe /c " & cmd, style, wait
    End If
Next
