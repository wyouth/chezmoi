' Managed by chezmoi. Starts the default WSL distribution and keeps it alive.
Dim shell
Set shell = CreateObject("WScript.Shell")
shell.Run "wsl.exe --exec /bin/sh -lc ""exec sleep infinity""", 0, False
