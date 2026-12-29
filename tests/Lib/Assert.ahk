; Assert.ahk  -  a small test kit: checks that throw when they fail, and a runner
; Not a program of its own: tests\RunCoreTests.ahk and tests\RunUITests.ahk include it.

#Requires AutoHotkey v2.0

global TestLog := []

; suites: Map of suite name -> array of [test name, function]. Runs every test, reports,
; and exits with 0 when all passed, 1 otherwise.
RunTests(suites) {
    passed := 0, failed := 0, total := 0, count := 0
    for suite, tests in suites
        total += tests.Length
    Say("Running " total " tests" (A_ScriptName = "RunUITests.ahk" ? " (windows appear; leave the mouse and keyboard alone)" : "") "...")
    for suite, tests in suites
        for test in tests {
            Progress(++count, total, suite " > " test[1])
            try {
                test[2]()
                passed += 1
                line := "  ok    " suite " > " test[1]
            } catch as err {
                failed += 1
                line := "  FAIL  " suite " > " test[1] "`n          " err.Message
                    . (err.Extra != "" ? " " err.Extra : "") "  (line " err.Line ")"
            }
            TestLog.Push(line)
            Say(line)
        }
    ToolTip()
    TestLog.Push("", passed " passed, " failed " failed")
    Report(failed)
    ExitApp(failed ? 1 : 0)
}

; True when there is a console, as when run with "| more" or from a CI job; double-clicked, there is none.
HasConsole() {
    out := DllCall("GetStdHandle", "int", -11, "ptr")
    return out != 0 && out != -1
}

; A line to the console as soon as it is known, so a long run shows it is moving. Nothing when double-clicked.
Say(line) {
    if HasConsole()
        try FileAppend(line "`n", "*", "UTF-8")
}

; Double-clicked, a tooltip in the corner shows which test runs (a tooltip never takes the focus from the app's
; windows the UI tests drive). With a console, the lines Say writes do that.
Progress(count, total, name) {
    if HasConsole()
        return
    MonitorGetWorkArea(, , , &right, &bottom)       ; above the taskbar
    CoordMode("ToolTip", "Screen")                  ; not relative to the active window, the default
    ToolTip("Test " count " of " total ": " name, right - 560, bottom - 60)
    Sleep -1                                        ; lets it paint: a test that keeps the thread busy would not
}

; Every result was written as it came when there is a console, so only the total is left. Double-clicked, a message
; box shows the failures.
Report(failed) {
    if HasConsole()
        try {
            FileAppend("`n" TestLog[TestLog.Length] "`n", "*", "UTF-8")
            return
        }
    if !failed
        return MsgBox(TestLog[TestLog.Length], "Tests", "Iconi")
    shown := ""
    for line in TestLog
        if (InStr(line, "  FAIL") = 1 || A_Index = TestLog.Length)
            shown .= line "`n"
    MsgBox(shown, "Tests", "Iconx")
}

; ---------------------------------------------------------------- checks

Expect(actual, expected, what := "") {
    if !Same(actual, expected)
        throw Error(Label(what) "expected " Show(expected) ", got " Show(actual), -1)
}

ExpectNear(actual, expected, what := "", tolerance := 0.0001) {
    if !(IsNumber(actual) && actual != "" && Abs(actual - expected) <= tolerance)
        throw Error(Label(what) "expected " Show(expected) " (within " tolerance "), got " Show(actual), -1)
}

ExpectTrue(value, what := "") {
    if !value
        throw Error(Label(what) "expected true, got " Show(value), -1)
}

ExpectFalse(value, what := "") {
    if value
        throw Error(Label(what) "expected false, got " Show(value), -1)
}

; Objects: the same object. Numbers: the same value. Text: the same text, case included.
; "" and 0 are different: Routing.ahk uses "" for unknown.
Same(a, b) {
    if (IsObject(a) || IsObject(b))
        return IsObject(a) && IsObject(b) && ObjPtr(a) = ObjPtr(b)
    if (a != "" && b != "" && IsNumber(a) && IsNumber(b))
        return a = b
    return a == b
}

Show(value) {
    if IsObject(value)
        return "<" Type(value) ">"
    return Type(value) = "String" ? '"' value '"' : value
}

Label(what) => what != "" ? what ": " : ""

; A stand-in for an app function a test file does not load: throws, so a test that reached one fails instead of
; passing on a stand-in.
NotInTests(name) {
    throw Error(name " belongs to the app, not to the tests")
}
