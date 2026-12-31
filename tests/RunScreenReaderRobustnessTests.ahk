; RunScreenReaderRobustnessTests.ahk  -  optional: runs tests\Lib\ScreenReaderRobustnessTests.ahk, the screen reader on
; the saved pictures with the name box shifted or part of a name covered. For further work on the glyph reader. CI runs
; it as a report, beside everything and holding nothing up (.github\workflows\robustness-tests.yml: a table in the
; run's summary); the coverage doesn't (tests\coverage\measure_coverage.py lists its runners). Both the glyph reading
; and the final answer are checked against the saved expectations.
; From a terminal, to see every result and get an exit code (0: all passed, 1: failures, 2: no item list, or a DLL missing):
;   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenReaderRobustnessTests.ahk | more
; About 5 minutes. The item list and icons must exist (src\Content, built at the first start of the app, or by
; Build-Content.ahk).

#Requires AutoHotkey v2.0
#SingleInstance Off
#NoTrayIcon

#Include "%A_ScriptDir%\Lib\Assert.ahk"
#Include "%A_ScriptDir%\Lib\ScreenReaderRobustnessTests.ahk"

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
RunTests(Map("ScreenReader robustness", ScreenReaderRobustnessTests))
