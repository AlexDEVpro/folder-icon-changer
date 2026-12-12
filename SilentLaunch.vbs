Set fso = CreateObject("Scripting.FileSystemObject")
batPath = fso.BuildPath(fso.GetParentFolderName(WScript.ScriptFullName), "FolderIconChanger.bat")
arg = ""
If WScript.Arguments.Count > 0 Then arg = " """ & WScript.Arguments(0) & """"
CreateObject("WScript.Shell").Run """" & batPath & """" & arg, 0, False
