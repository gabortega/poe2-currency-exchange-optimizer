; ScreenReaderRobustnessTests.ahk  -  optional: the screen reader under conditions the saved pictures don't show, made
; from them: the name box shifted (as a hand-drawn calibration box may sit) or part of a name covered (the cursor, a
; tooltip). Run by tests\RunScreenReaderRobustnessTests.ahk (about 5 minutes), and on CI as a report that holds nothing
; up (robustness-tests.yml); not by the coverage.
; Two kinds of test per condition:
; - "never wrong": ReadName, as F6 calls it, gives the right item or "" (asked, or the picture reported covered), never
;   another item. These pass: a failure is a reader that would store a wrong pair.
; - "glyphs alone": ReadLetters must supply the name or the exact level without drawings or icon lookup. Where a part
;   of the number is erased (erase), it can't, and must not try: "glyphs never guess", the level read is the right one
;   or none, never another.
; Not a program of its own: tests\RunScreenReaderRobustnessTests.ahk includes it.

#Requires AutoHotkey v2.0
; Both layouts' saved pictures and expectations (Screens, KeyboardScreens), with ScreenShared.ahk; their own test
; lists come along unused.
#Include "%A_LineFile%\..\ScreenReaderGamepadTests.ahk"
#Include "%A_LineFile%\..\ScreenReaderKeyboardTests.ahk"

; A keyboard name box's two lines, relative to the box at 1080p: line 1 from about -2 to 15, line 2 from 15 to 34 (the
; level, "(Level 13)", on line 2). Patches: [x1, x2, y, height, colour], dark (text erased) or bright (a cursor).
; erase: a part of the number painted over, the cells the font gives it (EraseLevelPart): the first or last digit, the
; closing bracket, or all the digits. Beyond the reader's range (BaselineSearch rows, 6 columns sideways)
; the box 6 or 7 px off. On 31 December, KeyboardLevel (the digit shapes, since removed) put back as the fallback
; named 370 more levels here (7 px sideways, 6 px up) and 270 wrong ones (6 px down, every erasure), none of them
; asked; without it, none is wrong.
global RobustDark := 0x141414, RobustBright := 0xE6E6E6
global KeyboardLevelConditions := [
    {name: "aligned", dx: 0, dy: 0, patches: []},
    {name: "box 1 px up", dx: 0, dy: -1, patches: []}, {name: "box 1 px down", dx: 0, dy: 1, patches: []},
    {name: "box 3 px up", dx: 0, dy: -3, patches: []}, {name: "box 3 px down", dx: 0, dy: 3, patches: []},
    {name: "box 4 px up", dx: 0, dy: -4, patches: []}, {name: "box 4 px down", dx: 0, dy: 4, patches: []},
    {name: "box 5 px up", dx: 0, dy: -5, patches: []}, {name: "box 5 px down", dx: 0, dy: 5, patches: []},
    {name: "box 2 px left", dx: -2, dy: 0, patches: []}, {name: "box 2 px right", dx: 2, dy: 0, patches: []},
    {name: "box 4 px left", dx: -4, dy: 0, patches: []}, {name: "box 4 px right", dx: 4, dy: 0, patches: []},
    {name: "box 6 px left", dx: -6, dy: 0, patches: []}, {name: "box 6 px right", dx: 6, dy: 0, patches: []},
    {name: "line 1 covered to column 15", dx: 0, dy: 0, patches: [[0, 15, -2, 17, RobustDark]]},
    {name: "line 1 covered to column 45", dx: 0, dy: 0, patches: [[0, 45, -2, 17, RobustDark]]},
    {name: "line 2 covered to column 22", dx: 0, dy: 0, patches: [[0, 22, 15, 19, RobustDark]]},
    {name: "line 2 covered to column 44", dx: 0, dy: 0, patches: [[0, 44, 15, 19, RobustDark]]},
    {name: "line 2 covered to column 46", dx: 0, dy: 0, patches: [[0, 46, 15, 19, RobustDark]]},
    {name: "line 2 covered to column 53", dx: 0, dy: 0, patches: [[0, 53, 15, 19, RobustDark]]},
    {name: "a cursor at line 1's start", dx: 0, dy: 0, patches: [[0, 14, -2, 18, RobustBright]]},
    {name: "a cursor at line 2's start", dx: 0, dy: 0, patches: [[0, 14, 15, 18, RobustBright]]},
    {name: "a cursor on line 2 at column 30", dx: 0, dy: 0, patches: [[30, 44, 15, 18, RobustBright]]},
    {name: "box 2 px down, line 2 covered to column 40", dx: 0, dy: 2, patches: [[0, 40, 15, 19, RobustDark]]},
    {name: "box 4 px right, line 2 covered to column 40", dx: 4, dy: 0, patches: [[0, 40, 15, 19, RobustDark]]},
    {name: "box 3 px up, line 1 covered to column 30", dx: 0, dy: -3, patches: [[0, 30, -2, 17, RobustDark]]},
    {name: "box 6 px up", dx: 0, dy: -6, patches: []}, {name: "box 6 px down", dx: 0, dy: 6, patches: []},
    {name: "box 7 px left", dx: -7, dy: 0, patches: []}, {name: "box 7 px right", dx: 7, dy: 0, patches: []},
    {name: "box 5 px up, 6 px right", dx: 6, dy: -5, patches: []},
    {name: "box 5 px down, 6 px left", dx: -6, dy: 5, patches: []},
    {name: "first digit erased", dx: 0, dy: 0, patches: [], erase: "first"},
    {name: "last digit erased", dx: 0, dy: 0, patches: [], erase: "last"},
    {name: "closing bracket erased", dx: 0, dy: 0, patches: [], erase: "bracket"},
    {name: "all digits erased", dx: 0, dy: 0, patches: [], erase: "digits"},
    {name: "first digit erased, box 3 px right", dx: 3, dy: 0, patches: [], erase: "first"}]
; Every name, the box shifted sideways (the vertical shifts within the search are Test_ShiftedNames and
; Test_KeyboardShiftedLetters, run by CI); and the controller's names beyond the search.
global KeyboardNameShifts := [[-2, 0], [-3, 0], [-4, 0], [-6, 0], [2, 0], [3, 0], [4, 0], [6, 0]]
global GamepadNameShifts := [[-2, 0], [-4, 0], [-6, 0], [2, 0], [4, 0], [6, 0], [0, -4], [0, 4]]

ScreenReaderRobustnessTests := []
for c in KeyboardLevelConditions {
    ScreenReaderRobustnessTests.Push(["Keyboard levels, " c.name ": never wrong", Test_KeyboardLevelNeverWrong.Bind(c)])
    ScreenReaderRobustnessTests.Push(c.HasOwnProp("erase")
        ? ["Keyboard levels, " c.name ": glyphs never guess", Test_KeyboardLevelNoGuess.Bind(c)]
        : ["Keyboard levels, " c.name ": glyphs alone", Test_KeyboardLevelFromGlyphs.Bind(c)])
}
for shift in KeyboardNameShifts {
    c := ShiftCondition(shift)
    ScreenReaderRobustnessTests.Push(["Keyboard names, " c.name ": never wrong", Test_KeyboardNamesNeverWrong.Bind(c)])
    ScreenReaderRobustnessTests.Push(["Keyboard names, " c.name ": glyphs alone", Test_KeyboardNamesFromGlyphs.Bind(c)])
}
for shift in GamepadNameShifts {
    c := ShiftCondition(shift)
    ScreenReaderRobustnessTests.Push(["Controller names, " c.name ": never wrong", Test_GamepadNamesNeverWrong.Bind(c)])
    ScreenReaderRobustnessTests.Push(["Controller names, " c.name ": glyphs alone", Test_GamepadNamesFromGlyphs.Bind(c)])
}

; ================================================================ tests

Test_KeyboardLevelNeverWrong(c) {
    wrong := Misses()
    for result in KeyboardLevelResults(c)
        if (result.name != "" && result.name != result.expected)
            wrong.Add(result.where ": " result.name)
    Expect(wrong.Text(), "", "levels named wrongly")
}

; A hidden label can leave "?l 13)" or "?13)". In either case all the digits must match.
Test_KeyboardLevelFromGlyphs(c) {
    missing := Misses()
    for result in KeyboardLevelResults(c)
        if (result.glyphLevel != result.level)
            missing.Add(result.where ": read [" result.text "]")
    Expect(missing.Text(), "", "levels the glyphs don't give")
}

; A part of the number erased: the glyphs give the right level (the picture may still show it all, as "13" with its
; bracket gone) or none, never another.
Test_KeyboardLevelNoGuess(c) {
    wrong := Misses()
    for result in KeyboardLevelResults(c)
        if (result.glyphLevel != "" && result.glyphLevel != result.level)
            wrong.Add(result.where ": read [" result.text "]")
    Expect(wrong.Text(), "", "levels the glyphs guessed")
}

Test_KeyboardNamesNeverWrong(c) {
    UseContent()
    wrong := Misses()
    for screen in KeyboardScreens
        ForSide(screen, KeyboardScreenFolder, c, true, (frame, base, box, side, expected, where) =>
            (expected = "" || (name := ReadName(frame, box, IconBox(base, IconOffsets["keyboard"], 1), side, 1080, , , true)) = ""
                || name = expected) ? 0 : wrong.Add(where ": " name))
    Expect(wrong.Text(), "", "names named wrongly")
}

Test_KeyboardNamesFromGlyphs(c) {
    missing := Misses()
    for screen in KeyboardScreens
        ForSide(screen, KeyboardScreenFolder, c, true, (frame, base, box, side, expected, where) =>
            (seen := ReadKeyboardLetters(frame, box, 1)) == expected ? 0 : missing.Add(where ": [" seen "]"))
    Expect(missing.Text(), "", "names the glyphs don't read")
}

Test_GamepadNamesNeverWrong(c) {
    UseContent()
    wrong := Misses()
    for screen in Screens
        ForSide(screen, ScreenFolder, c, false, (frame, base, box, side, expected, where) =>
            (expected = "ITEM NOT SET" || (name := ReadName(frame, box, IconBox(base, IconOffsets["gamepad"], 1), side, 1080)) = ""
                || NameKey(name) = NameKey(expected)) ? 0 : wrong.Add(where ": " name))
    Expect(wrong.Text(), "", "names named wrongly")
}

Test_GamepadNamesFromGlyphs(c) {
    missing := Misses()
    for screen in Screens
        ForSide(screen, ScreenFolder, c, false, (frame, base, box, side, expected, where) =>
            (seen := ReadLetters(frame, box, 1).text) == expected ? 0 : missing.Add(where ": [" seen "]"))
    Expect(missing.Text(), "", "names the glyphs don't read")
}

; ================================================================ helpers

ShiftCondition(shift) => {name: "box " (shift[1] ? Abs(shift[1]) " px " (shift[1] < 0 ? "left" : "right")
    : Abs(shift[2]) " px " (shift[2] < 0 ? "up" : "down")), dx: shift[1], dy: shift[2], patches: []}

; Every keyboard level side under the condition, read once and kept for both of its tests: the glyph reading, the level
; ReadName takes from it, and ReadName's answer.
KeyboardLevelResults(c) {
    static kept := Map()
    if kept.Has(c.name)
        return kept[c.name]
    UseContent()
    results := []
    for screen in KeyboardScreens
        for side in ["want", "have"] {
            if !RegExMatch(screen.%side%, "\(Level (\d+)\)$", &level)
                continue
            frame := LoadScreen(screen.file, KeyboardScreenFolder), base := KeyboardBoxAt(side)
            try {
                box := ApplyCondition(frame, base, c, level[1])
                seen := ReadLetters(frame, box, 1, true)
                global Asked := []
                results.Push({where: screen.file " " side, expected: screen.%side%, level: level[1], text: seen.text
                    , glyphLevel: LevelFromGlyphs(seen.text)
                    , name: ReadName(frame, box, IconBox(base, IconOffsets["keyboard"], 1), side, 1080, , , true)})
            } finally
                DllCall("DeleteObject", "ptr", frame)
        }
    ExpectTrue(results.Length > 150, "the level sides read (" results.Length ")")
    return kept[c.name] := results
}

; Each side of a picture under the condition (the controller's covered sides left out): check(frame, base box, shifted
; box, side, expected name ("" for an empty slot in the keyboard layout), the picture and side for a message).
ForSide(screen, folder, c, keyboard, check) {
    frame := LoadScreen(screen.file, folder)
    try
        for side in ["want", "have"] {
            if (!keyboard && Covered(screen, side))
                continue
            base := keyboard ? KeyboardBoxAt(side) : BoxAt(side)
            global Asked := []
            check(frame, base, ApplyCondition(frame, base, c), side, keyboard && screen.%side% = "Click to Select" ? ""
                : screen.%side%, screen.file " " side)
        }
    finally
        DllCall("DeleteObject", "ptr", frame)
}

; The condition applied to a picture: a part of the level erased (level: its number), its patches painted relative to
; the box, and the box shifted.
ApplyCondition(frame, base, c, level := "") {
    if c.HasOwnProp("erase")
        EraseLevelPart(frame, base, c.erase, level)
    for p in c.patches {
        dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr"), old := DllCall("SelectObject", "ptr", dc, "ptr", frame, "ptr")
        rect := Buffer(16), NumPut("int", base.x + p[1], "int", base.y + p[3], "int", base.x + p[2], "int", base.y + p[3] + p[4], rect)
        brush := DllCall("CreateSolidBrush", "uint", p[5], "ptr")
        DllCall("FillRect", "ptr", dc, "ptr", rect, "ptr", brush)
        DllCall("DeleteObject", "ptr", brush), DllCall("SelectObject", "ptr", dc, "ptr", old), DllCall("DeleteDC", "ptr", dc)
    }
    return {x: base.x + c.dx, y: base.y + c.dy, w: base.w, h: base.h}
}

; Paints over a part of a keyboard level: the cells the full-size font gives each character, the first digit's at
; column 53 of the box (LEVEL_FIRST in Names.c), each as wide as its advance in KeyboardGlyphs.h (13: the 1 in columns
; 53 to 57, the 3 in 58 to 64, the ")" in 65 to 69). The ink alone can't tell them apart: a digit and the ")" often touch.
EraseLevelPart(frame, base, part, level) {
    static advance := LevelAdvances()
    cells := [], x := 53
    Loop Parse level
        cells.Push([x, x + advance[A_LoopField]]), x += advance[A_LoopField]
    span := part = "first" ? cells[1] : part = "last" ? cells[-1] : part = "bracket" ? [x, x + advance[")"]]
        : [cells[1][1], cells[-1][2]]
    ApplyCondition(frame, base, {dx: 0, dy: 0, patches: [[span[1], span[2], 15, 19, RobustDark]]})
}

; The advances of the digits and ")" at the keyboard's full size: the first table of KeyboardGlyphs.h.
LevelAdvances() {
    advance := Map(), tables := 0
    Loop Parse FileRead(A_LineFile "\..\..\..\src\Lib\Screen\KeyboardGlyphs.h", "UTF-8"), "`n", "`r" {
        if RegExMatch(A_LoopField, "^\s*\{ //")
            tables++
        if (tables = 1 && RegExMatch(A_LoopField, "^\s*\{(\d+), (\d+), \{", &m) && InStr("0123456789)", Chr(m[1])))
            advance[Chr(m[1])] := Integer(m[2])
    }
    ExpectTrue(advance.Count = 11, "the advances of the digits and the bracket read (" advance.Count ")")
    return advance
}

; A list of misses, shown as their count and the first 10.
Misses() => {list: [], Add: (this, text) => this.list.Push(text)
    , Text: (this) => this.list.Length ? this.list.Length " sides:" Join(this.list, 10) : ""}

Join(list, most) {
    text := ""
    for item in list
        if (A_Index <= most)
            text .= "`n            " item
    return text (list.Length > most ? "`n            ..." : "")
}
