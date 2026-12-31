; ScreenShared.ahk  -  what the screen reader's tests share: the app's files with their stand-ins, the saved pictures
; and the boxes in them, and the real item list and icons for the item-picture tests
; Not a program of its own: the four Screen*Tests.ahk files include it.

#Requires AutoHotkey v2.0

; Routing.ahk with its globals (as RoutingTests.ahk declares them; that file can't come along to tests\RunUITests.ahk,
; UITests.ahk has a Test_MaxTrades too) and CoreTests.ahk come first, for the globals and stand-ins Core.ahk names.
#Include "%A_LineFile%\..\..\..\src\Lib\Routing.ahk"
global RateBook := Map(), ApiBook := Map(), GoldCosts := Map(), ExcludedRates := Map(), Excluded := Map()
global UseAverage := false, MaxTrades := 3, MaxRateGap := 5, MinEdge := 1.0
global OwnFirst := 10, StaleTyped := 60, StaleApi := 120
#Include "%A_LineFile%\..\CoreTests.ahk"

; What Screen\Reader.ahk needs from the rest of the app to load. The globals have harmless values (no .ini: no learned
; name prints); they come before the #Include, because Screen\Reader.ahk reads IniPath as it loads (LoadNamePrints).
; The Core.ahk functions it calls are the real ones (CoreTests.ahk tests them); the UI files' ones throw: the reading
; tested here calls none of them, so a test that reached one fails instead of passing on a stand-in.
global GameTitle := ""                          ; IniPath, KeyRead, RowsUsed: CoreTests.ahk's
; No icons here (Content\Icon is built on the user's machine, not on CI): IconGroup finds none, so names are read by
; their letters alone. The item-picture tests (UseContent) load the real item list and icons for their run.
global ItemIds := Map(), IconFolder := A_Temp "\PoE2-CX-Optimizer-tests-no-icons"

; Explicit paths from this file (A_LineFile), so it works whichever script includes it; a file included twice loads once.
#Include "%A_LineFile%\..\..\..\src\Lib\Core.ahk"
#Include "%A_LineFile%\..\..\..\src\Lib\Screen\Reader.ahk"
; AskName is a recording fake instead (NameFromLetters is tested on what it asks): it answers "" as if the user closed
; the New item window, so nothing is learned or written.
global Asked := []
AskName(side, suggestion, warning := "", names := 0) {
    Asked.Push({side: side, suggestion: suggestion, warning: warning, names: names})
    return ""
}

global CropX := 140, CropY := 250                 ; where the pictures (606x658, item icons included) were cut from the 1920x1080 screenshots
global ScreenFolder := RegExReplace(A_LineFile, "\\[^\\]*$") "\..\fixtures\exchange\gamepad"   ; controller layout
global KeyboardCropX := 260, KeyboardCropY := 180           ; the keyboard-and-mouse pictures (740x200)
global KeyboardScreenFolder := RegExReplace(A_LineFile, "\\[^\\]*$") "\..\fixtures\exchange\keyboard"

; ================================================================ helpers

; A picture of tests\fixtures\exchange as a bitmap, as CaptureGame returns one. The caller deletes it.
LoadScreen(name, folder := "") {
    static token := 0
    if !token {
        DllCall("LoadLibrary", "str", "gdiplus", "ptr")
        input := Buffer(24, 0), NumPut("uint", 1, input)
        DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", input, "ptr", 0)
    }
    path := (folder = "" ? ScreenFolder : folder) "\" name ".png"
    if DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", path, "ptr*", &image := 0)
        throw Error("cannot load " path)
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", image, "ptr*", &frame := 0, "uint", 0xFF000000)
    DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    return frame
}

; A box of the reader (RefBoxes, 1080p), row n of a list as RowBox gives it, moved into the cut-out picture.
BoxAt(name, n := 1) {
    b := RefBoxes[name]
    row := RowBox({x: b[1], y: b[2], w: b[3], h: b[4]}, n, 1)
    return {x: row.x - CropX, y: row.y - CropY, w: row.w, h: row.h}
}

; The same for the keyboard-and-mouse layout (KeyboardBoxes).
KeyboardBoxAt(name) {
    b := KeyboardBoxes[name]
    return {x: b[1] - KeyboardCropX, y: b[2] - KeyboardCropY, w: b[3], h: b[4]}
}

; The text of a box as ReadNumbers reads it: digits, dots and colons, or "" if unsure.
Numbers(frame, name, n := 1) => ReadNumbers(frame, BoxAt(name, n), 1)

; The real item list and icons, instead of the empty stand-ins of the unit tests.
UseContent() {
    global ItemsPath := RegExReplace(A_LineFile, "\\[^\\]*$") "\..\..\src\Content\Items.jsonl"
    global IconFolder := RegExReplace(A_LineFile, "\\[^\\]*$") "\..\..\src\Content\Icon"
    if !ItemIds.Count
        LoadItems()
}

; A box moved up (dy < 0) or down by whole pixels, as a hand-drawn calibration box may sit (BaselineSearch).
ShiftedBox(box, dy) => {x: box.x, y: box.y + dy, w: box.w, h: box.h}

; The characters of the item list's names that a glyph table of Names.c (table: KeyboardGlyphs or GamepadGlyphs, written
; by Build-KeyNames.ahk glyphs) has no glyph for, each with the first name using it: a new league's new character, which
; the letters would read as its nearest look-alike. Also the counts of glyphs and names read, so an empty read can't pass.
MissingGlyphs(table, &glyphCount, &nameCount) {
    UseContent()
    glyphs := Map(), missing := Map(), report := "", nameCount := 0
    Loop Parse FileRead(A_LineFile "\..\..\..\src\Lib\Screen\" table ".h", "UTF-8"), "`n", "`r"
        if RegExMatch(A_LoopField, "^\s*\{(\d+), \d+, \{", &m)     ; {letter, width, {columns}}, every size alike
            glyphs[Chr(m[1])] := true
    glyphCount := glyphs.Count
    Loop Parse FileRead(ItemsPath, "UTF-8"), "`n", "`r"
        if RegExMatch(A_LoopField, '"name"\s*:\s*"((?:[^"\\]|\\.)+)"', &m) {
            nameCount++, name := StrReplace(m[1], '\"', '"')
            Loop Parse name
                if !glyphs.Has(A_LoopField) && !missing.Has(A_LoopField)
                    missing[A_LoopField] := name, report .= Format(' "{}" U+{:04X} ({})', A_LoopField, Ord(A_LoopField), name)
        }
    return report
}

; Names compared as the letter reader gives them: capitals, letters and digits only.
NameKey(name) => StrUpper(AlphaNumeric(name))

InGroup(name, group) {
    for known in group
        if (NameKey(known) = NameKey(name))
            return true
    return false
}

; The strokes of the tier badge a name's picture must show (BadgeStrokes): 2 on a Greater orb, 3 on a Perfect one, 0
; on the base orb; -1 for any other name, which these tests leave alone (essences and runes have no badge, a gem's
; level in the controller layout gives strokes of its own).
ExpectedStrokes(name) {
    if !RegExMatch(name, "i)^(greater |perfect )?(exalted orb|chaos orb|regal orb|orb of augmentation|orb of transmutation)$", &m)
        return -1
    return m[1] = "" ? 0 : InStr(m[1], "g") = 1 || InStr(m[1], "G") = 1 ? 2 : 3
}

; Every tiered and base orb of a set of pictures: its badge read as ExpectedStrokes says. Returns the misreads.
BadgeMisreads(list, layout) {
    wrong := ""
    for screen in list {
        frame := layout = "gamepad" ? LoadScreen(screen.file) : LoadScreen(screen.file, KeyboardScreenFolder)
        try
            for side in ["want", "have"] {
                expected := ExpectedStrokes(screen.%side%)
                if (expected < 0)
                    continue
                icon := IconBox(layout = "gamepad" ? BoxAt(side) : KeyboardBoxAt(side), IconOffsets[layout], 1)
                if ((got := BadgeStrokes(frame, icon.badge, 1)) != expected)
                    wrong .= "`n            " screen.file " " side ": " screen.%side% " expected " expected ", got " got
            }
        finally
            DllCall("DeleteObject", "ptr", frame)
    }
    return wrong
}

; A list as one line, to compare lists by their names (Expect compares objects by identity).
Joined(list) {
    text := ""
    for item in list
        text .= (A_Index > 1 ? " | " : "") item
    return text
}
