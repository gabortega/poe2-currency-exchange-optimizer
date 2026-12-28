; RunUI.ahk  -  runs the UI tests (tests\UITests.ahk) on Windows: before every commit, and on CI by ui-tests.yml (main
; and release tags only, since the tests use the network)
; From a terminal, to see every result and get an exit code (0: all passed, 1: failures, 2: no content):
;   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUI.ahk | more
; Each test starts the real app from a copy under %TEMP% and closes it again: windows appear for a moment. Leave the
; mouse and keyboard alone while it runs. The item list and icons must exist (src\content, built at the first start).

#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
SetTitleMatchMode 3                                 ; exact window titles

#Include "%A_ScriptDir%\Assert.ahk"
#Include "%A_ScriptDir%\UITests.ahk"

if !FileExist(A_ScriptDir "\..\src\content\items.jsonl") {
    FileAppend("No src\content\items.jsonl: start the app once, or run src\content\Build-Content.ahk.`n", "*")
    ExitApp(2)
}
OnExit((*) => (StopApps(), DirExist(UiRoot) ? DirDelete(UiRoot, true) : 0, 0))
RunTests(Map("UI", UITests))
