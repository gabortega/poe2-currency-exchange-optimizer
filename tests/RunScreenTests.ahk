; RunScreenTests.ahk  -  runs the screen reader's tests (src\Lib\Screen\) on the saved pictures of both layouts: the
; numbers, the names letter by letter, and the item pictures against the icons
; From a terminal, to see every result and get an exit code (0: all passed, 1: failures, 2: no item list):
;   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenTests.ahk | more
; About 7 minutes, most of it the item pictures against the 728 icons. The item list and icons must exist
; (src\Content, built at the first start of the app, or by Build-Content.ahk); on CI, screen-tests.yml builds them.

#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon

#Include "%A_ScriptDir%\Lib\Assert.ahk"
#Include "%A_ScriptDir%\Lib\ScreenReaderGamepadTests.ahk"
#Include "%A_ScriptDir%\Lib\ScreenReaderKeyboardTests.ahk"

if !FileExist(A_ScriptDir "\..\src\Content\Items.jsonl") {
    FileAppend("No src\Content\Items.jsonl: start the app once, or run src\Content\Build-Content.ahk.`n", "*")
    ExitApp(2)
}
RunTests(Map("ScreenReader gamepad", ScreenReaderGamepadTests, "ScreenReader keyboard", ScreenReaderKeyboardTests))
