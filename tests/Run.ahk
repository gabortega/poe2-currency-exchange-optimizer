; Run.ahk  -  runs the unit tests of Routing.ahk, Core.ahk and ScreenReader.ahk (the UI tests: RunUI.ahk)
; From a terminal, to see every result and get an exit code (0: all passed, 1: failures):
;   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\Run.ahk | more
; AutoHotkey is a windowed program, so without "| more" (or another redirection) the
; output is not shown. Double-clicked, a message box shows the summary.
;
; To add a suite: write tests\<Name>Tests.ahk like RoutingTests.ahk, include it here and
; add it to the Map.

#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon

#Include "%A_ScriptDir%\Assert.ahk"
#Include "%A_ScriptDir%\RoutingTests.ahk"
#Include "%A_ScriptDir%\CoreTests.ahk"
#Include "%A_ScriptDir%\ScreenReaderTests.ahk"

RunTests(Map("Routing", RoutingTests, "Core", CoreTests, "ScreenReader", ScreenReaderTests))
