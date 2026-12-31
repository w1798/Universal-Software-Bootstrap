Dim objShell, list, i, cmd, style, wait
Set objShell = WScript.CreateObject("WScript.Shell")

' Run from the script folder so shortcuts work too
objShell.CurrentDirectory = Left(WScript.ScriptFullName, Len(WScript.ScriptFullName) - Len(WScript.ScriptName))

' Pass "s" to start.bat to disable debug mode.

' : Array(, , )
'   : True=  False=
' Each entry: Array(command to run, window style, wait flag)
'   Window style: 0=Hidden  1=Normal  6=Minimized
'   Wait flag: True=wait for it to finish before the next one  False=do not wait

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
