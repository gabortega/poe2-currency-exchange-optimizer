; RunCoreTests.ahk  -  runs the unit tests of Routing.ahk and Core.ahk (the screen reader's:
; RunScreenReaderGamepadTests.ahk and RunScreenReaderKeyboardTests.ahk; the UI tests: RunUITests.ahk)
; From a terminal, to see every result and get an exit code (0: all passed, 1: failures, 2: no Match.dll):
;   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunCoreTests.ahk | more
; AutoHotkey is a windowed program, so without "| more" (or another redirection) the
; output is not shown. Double-clicked, a message box shows the summary.
;
; To add a suite: write tests\Lib\<Name>Tests.ahk like RoutingTests.ahk, include it here and
; add it to the Map.

#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon

#Include "%A_ScriptDir%\Lib\Assert.ahk"
#Include "%A_ScriptDir%\Lib\RoutingTests.ahk"
#Include "%A_ScriptDir%\Lib\CoreTests.ahk"

if !FileExist(A_ScriptDir "\..\src\Lib\Match.dll") {
    FileAppend("No src\Lib\Match.dll, the item-name matching: run Build-DLLs.cmd at the repository's root.`n", "*")
    ExitApp(2)
}
RunTests(Map("Routing", RoutingTests, "Core", CoreTests))
