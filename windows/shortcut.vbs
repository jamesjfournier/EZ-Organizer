Set shell = CreateObject("WScript.Shell")
Set fso = CreateObject("Scripting.FileSystemObject")
root = fso.GetParentFolderName(WScript.ScriptFullName)
programs = shell.SpecialFolders("Programs")
Set link = shell.CreateShortcut(programs & "\EZ Organizer.lnk")
link.TargetPath = root & "\launch.cmd"
link.WorkingDirectory = root
link.Description = "EZ Organizer"
link.Save
