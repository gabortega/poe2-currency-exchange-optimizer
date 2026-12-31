; RunScreenReaderGamepadTests.ahk  -  runs the screen reader's tests (src\Lib\Screen\) on the saved pictures of the
; controller layout: the numbers, the names letter by letter, and the item pictures against the icons; the keyboard
; layout's are RunScreenReaderKeyboardTests.ahk (CI runs the two side by side, screen-tests.yml)
; From a terminal, to see every result and get an exit code (0: all passed, 1: failures, 2: no item list, or a DLL missing):
;   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenReaderGamepadTests.ahk | more
; The item list and icons must exist (src\Content, built at the first start of the app, or by Build-Content.ahk); on
; CI, content-tests.yml builds them.

#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon

#Include "%A_ScriptDir%\Lib\Assert.ahk"
#Include "%A_ScriptDir%\Lib\ScreenReaderGamepadTests.ahk"
#Include "%A_ScriptDir%\Lib\ScreenReaderKeyboardTests.ahk"   ; KeyboardScreens, which a test of both layouts reads

if !FileExist(A_ScriptDir "\..\src\Lib\Match.dll") {
    FileAppend("No src\Lib\Match.dll, the item-name matching: run Build-DLLs.cmd at the repository's root.`n", "*")
    ExitApp(2)
}
for dll in ["Pixels", "Names", "Numbers"]
    if !FileExist(A_ScriptDir "\..\src\Lib\Screen\" dll ".dll") {
        FileAppend("No src\Lib\Screen\" dll ".dll, the screen reader's compiled code: run Build-DLLs.cmd at the repository's root.`n", "*")
        ExitApp(2)
    }
if !FileExist(A_ScriptDir "\..\src\Content\Items.jsonl") {
    FileAppend("No src\Content\Items.jsonl: start the app once, or run src\Content\Build-Content.ahk.`n", "*")
    ExitApp(2)
}
RunTests(Map("ScreenReader gamepad", ScreenReaderGamepadTests))
