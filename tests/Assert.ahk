; Assert.ahk  -  a small test kit: checks that throw when they fail, and a runner
; Not a program of its own: tests\Run.ahk includes it.

#Requires AutoHotkey v2.0

global TestLog := []

; suites: Map of suite name -> array of [test name, function]. Runs every test, reports,
; and exits with 0 when all passed, 1 otherwise.
RunTests(suites) {
    passed := 0, failed := 0
    for suite, tests in suites
        for test in tests {
            try {
                test[2]()
                passed += 1
                TestLog.Push("  ok    " suite " > " test[1])
            } catch as err {
                failed += 1
                TestLog.Push("  FAIL  " suite " > " test[1] "`n          " err.Message
                    . (err.Extra != "" ? " " err.Extra : "") "  (line " err.Line ")")
            }
        }
    TestLog.Push("", passed " passed, " failed " failed")
    Report(failed)
    ExitApp(failed ? 1 : 0)
}

; To the console if there is one, as when run with "| more" or from a CI job. Double-clicked,
; there is none, so a message box shows the failures.
Report(failed) {
    text := ""
    for line in TestLog
        text .= line "`n"
    out := DllCall("GetStdHandle", "int", -11, "ptr")
    if (out != 0 && out != -1)
        try {
            FileAppend(text, "*", "UTF-8")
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
