; RunUITests.ahk  -  runs the UI tests (tests\Lib\UITests.ahk) on Windows: before every commit, and on CI by ui-tests.yml (main
; and release tags only, since the tests use the network)
; From a terminal, to see every result and get an exit code (0: all passed, 1: failures, 2: no content):
;   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUITests.ahk | more
; Each test starts the real app from a copy under %TEMP% and closes it again: windows appear for a moment. Leave the
; mouse and keyboard alone while it runs: a failed test says when they were used during it. The item list and icons must
; exist (src\Content, built at the first start).

#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon
SetTitleMatchMode 3                                 ; exact window titles
InstallKeybdHook(), InstallMouseHook()              ; so A_TimeIdlePhysical sees real input only (Isolated)

#Include "%A_ScriptDir%\Lib\Assert.ahk"
#Include "%A_ScriptDir%\Lib\UITests.ahk"

if !FileExist(A_ScriptDir "\..\src\Content\Items.jsonl") {
    FileAppend("No src\Content\Items.jsonl: start the app once, or run src\Content\Build-Content.ahk.`n", "*")
    ExitApp(2)
}
OnExit((*) => (StopApps(), DirExist(UiRoot) ? DirDelete(UiRoot, true) : 0, 0))
RunTests(Map("UI", UITests))
