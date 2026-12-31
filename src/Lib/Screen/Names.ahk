; Names.ahk  -  reads the item names under Buying and Selling (I Want and I Have)
; Part of the optional screen reader: Reader.ahk in this folder includes it.
;
; A known print first, then the layout's glyphs. The icon group and drawings help resolve uncertain names.

#Requires AutoHotkey v2.0

; A known print takes precedence over any reading.
; iconBox: where the item's picture is (IconBox). notSet: the box shows "Item Not Set" (no item chosen on that side);
; covered: the picture matches no icon, so a tooltip or the cursor covers it (every clear picture saved matched one,
; worst 22.8 against MaxIconError 23; the covered ones 26.8 and over). The name is then "", and nothing is asked.
; levelDigits: keyboard layout. A verified partial suffix can distinguish items in a group of levels.
ReadName(frame, box, iconBox, side, ch, &notSet := false, &covered := false, levelDigits := false) {
    notSet := covered := false
    print := NamePrint(frame, box, ch / 1080)
    if !print
        return ""                                   ; nothing bright in the box
    name := MatchName(print)
    if (name != "")
        return name
    seen := ReadLetters(frame, box, ch / 1080, levelDigits)
    if (levelDigits && ItemGroups.Has(seen.text))
        return seen.text
    if (!levelDigits && (notSet := FuzzyMatcher(seen.text, ["Item Not Set"], 0.82) != ""))
        return ""
    ; Keep the controller's hidden-icon check even when all its letters are readable.
    group := IconGroup(frame, iconBox)
    if (covered := !group.Length && IconGrids().Length)
        return ""
    if (group.Length = 1)
        return group[1]
    for item in group
        if (item = seen.text)
            return item                             ; restore mixed case for the controller's small capitals
    if (levelDigits && group.Length && HasLevel(group[1])) {
        ; A whole-name drawing must never supply a missing digit.
        level := LevelFromGlyphs(seen.text)
        if (level != "")
            for name in group
                if RegExMatch(name, "\(Level " level "\)$")
                    return name
        return NameFromLetters(seen, side, print, ch, group)
    }
    ; The whole name compared with each of the group's names drawn as the layout shows them
    if (group.Length > 1 && (name := NameByDrawing(frame, box, group, ch / 1080, !levelDigits)) != "")
        return name
    return NameFromLetters(seen, side, print, ch, group.Length ? group : 0)
}

; The item names drawn as each layout shows them (KeyboardNames.png in Fontin Regular, GamepadNames.png in Fontin
; SmallCaps, each .txt saying where each is; Content\Build-KeyNames.ahk makes them beside the item list, in Content):
; name -> its drawings, each {gray, w, h} at 1080p. Loaded once (PrepareReader); empty without the files.
KeyboardNameDrawings() => NameDrawings("KeyboardNames")
PadNameDrawings() => NameDrawings("GamepadNames")
NameDrawings(base) {
    static loaded := Map()
    if loaded.Has(base)
        return loaded[base]
    drawings := loaded[base] := Map(), path := (A_IsCompiled ? A_ScriptDir : A_LineFile "\..\..\..") "\Content\" base
    if (!FileExist(path ".png") || !FileExist(path ".txt"))
        return drawings
    StartGdiPlus()
    if DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", path ".png", "ptr*", &image := 0)
        return drawings
    DllCall("gdiplus\GdipGetImageWidth", "ptr", image, "uint*", &w := 0)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", image, "uint*", &h := 0)
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", image, "ptr*", &bitmap := 0, "uint", 0xFF000000)
    DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    all := GrayPixels(bitmap, {x: 0, y: 0, w: w, h: h}, w, h)
    DllCall("DeleteObject", "ptr", bitmap)
    Loop Parse, FileRead(path ".txt", "UTF-8"), "`n", "`r" {
        if (A_LoopField = "" || SubStr(A_LoopField, 1, 1) = ";")
            continue
        fields := StrSplit(A_LoopField, "`t"), at := StrSplit(fields[1], ",")
        x := Integer(at[1]), y := Integer(at[2]), dw := Integer(at[3]), dh := Integer(at[4]), gray := Buffer(dw * dh)
        Loop dh
            DllCall("RtlMoveMemory", "ptr", gray.Ptr + (A_Index - 1) * dw, "ptr", all.Ptr + (y + A_Index - 1) * w + x
                , "uptr", dw)
        if !drawings.Has(fields[2])
            drawings[fields[2]] := []
        drawings[fields[2]].Push({gray: gray, w: dw, h: dh})
    }
    return drawings
}

; Among group (the items sharing the picture), the name whose drawing looks most like the band ReadLetters reads around
; box (NameFit, in Pixels.dll), when it leads the next by KeyboardNameMargin and its drawing puts no ink where the
; screen shows none (StrayInk, under KeyboardStrayLimit); "" otherwise, or when a name of the group has no drawing (an
; item newer than KeyboardNames.png: the letters decide then), or when the item list is older than the league
; (ItemsBehindLeague). The best of a name's drawings counts. Every drawing is fitted near where the text starts on
; screen (KeyboardTextStart), at every height. pad: the controller layout (GamepadNames, its band, offsets and window:
; PadName...), else the keyboard and mouse (KeyboardNames).
NameByDrawing(frame, box, group, k, pad := false) {
    if ItemsBehindLeague()
        return ""
    drawings := pad ? PadNameDrawings() : KeyboardNameDrawings(), grow := pad ? PadNameBand : KeyboardNameBand
    offsets := pad ? PadNameOffsets : KeyboardNameOffsets, near := pad ? PadTextNear : KeyboardTextNear
    for name in group
        if !drawings.Has(name)
            return ""
    band := {x: box.x + Round(grow[1] * k), y: box.y + Round(grow[2] * k), w: box.w + Round(grow[3] * k)
        , h: box.h + Round(grow[4] * k)}
    w := Max(1, Round(band.w / k)), h := Max(1, Round(band.h / k))
    gray := GrayPixels(frame, band, w, h), bandPack := PicturePack(gray, w, h), match := Buffer(32, 0)   ; NameMatch
    NumPut("ptr", bandPack.Ptr, match, 0)
    NumPut("int", offsets[1], "int", offsets[2], "int", offsets[3], "int", offsets[4], match, 16)
    ; Where the text starts: the band's bright pixels (InkBox) right of the box's frame. Without any, the whole width.
    text := Buffer(w * h), ink := Buffer(16), DllCall("RtlMoveMemory", "ptr", text, "ptr", gray, "uptr", w * h)
    Loop h {
        row := (A_Index - 1) * w
        Loop Min(w, KeyboardTextStart[2])
            NumPut("uchar", 0, text, row + A_Index - 1)
    }
    DllCall("Pixels\InkBox", "ptr", PicturePack(text, w, h), "int", KeyboardTextStart[1], "ptr", ink)
    if (NumGet(ink, 8, "int") > (start := NumGet(ink, 0, "int")))
        NumPut("int", Max(offsets[1], start - near[1]), match, 16), NumPut("int", Min(offsets[3], start + near[2] + 1), match, 24)
    best := "", bestScore := -9.0, second := -9.0, bestFit := 0, placed := Buffer(16, 0)   ; Placed
    for name in group {
        score := -9.0, fit := 0
        for drawing in drawings[name] {
            drawingPack := PicturePack(drawing.gray, drawing.w, drawing.h)
            NumPut("ptr", drawingPack.Ptr, match, 8)
            if ((s := DllCall("Pixels\NameFit", "ptr", match, "ptr", placed, "double")) > score)
                score := s, fit := {pack: drawingPack, x: NumGet(placed, 8, "int"), y: NumGet(placed, 12, "int")}
        }
        if (score > bestScore)
            second := bestScore, best := name, bestScore := score, bestFit := fit
        else if (score > second)
            second := score
    }
    if (bestScore - second < KeyboardNameMargin)
        return ""
    ; Then the best alone against the screen (StrayMatch, 32 bytes): the lead compares it with the other names only, so
    ; a wrong name whose words mostly match passed it when the right one was missing (Guilt for Greed, a level 6 for 9).
    stray := Buffer(32, 0)
    NumPut("ptr", bandPack.Ptr, "ptr", bestFit.pack.Ptr, "int", bestFit.x, "int", bestFit.y, "int", KeyboardStrayCuts[1]
        , "int", KeyboardStrayCuts[2], stray)
    return (patch := DllCall("Pixels\StrayInk", "ptr", stray, "int")) >= 0 && patch < KeyboardStrayLimit ? best : ""   ; -1: no memory
}

; True while Items.jsonl is older than the moment the app first saw the running league ([Content] LeagueSeen, written
; by RequireContent): an item the league added is then missing from the list and its picture's group, and the drawings
; could name its closest look-alike (119 of 156 sides with the right name left out on the lead alone, none with
; StrayInk on the saved pictures; one they don't show could still pass).
ItemsBehindLeague() {
    seen := SubStr(IniRead(IniPath, "Content", "LeagueSeen", ""), 1, 14)
    return seen != "" && FileExist(ItemsPath) && FileGetTime(ItemsPath) < seen
}

; What a letter-by-letter reading {text, clear} names among group (the items sharing the picture), or among
; every known item without one: a known item, an unlisted one read clearly (only without a group), or what the user
; says (AskName, offering the same names) when it is a level, one letter from another item, or unclear; the answer is
; learned (LearnPrint). A group of one is the answer. Apart from ReadName so it can be tested without a screen.
NameFromLetters(seen, side, print, ch, group := 0) {
    if (group && group.Length = 1)
        return group[1]                             ; the picture alone names it
    names := group ? group : KnownNames
    name := FuzzyMatcher(seen.text, names, 0.82, &unclear)
    if (group && name = "")                         ; too poor for that: the clearly closest
        name := NameInGroup(seen.text, group), unclear := false
    if (name != "" && !unclear && HasLevel(name) && name = seen.text)
        return name                                 ; the level must match exactly
    near := name != "" ? name : FuzzyMatcher(seen.text, names, 0.65) || (group ? group[1] : "")
    if (HasLevel(near) || unclear) {                ; a level, or a name one letter from another: ask once
        name := AskName(side, near, HasLevel(near) ? "Check the level: it cannot be read. "
            : "Check the name: another item is one letter away. ", group)
        return name = "" ? "" : LearnPrint(print, name, ch)
    }
    if (name != "")
        return name
    tidy := StrReplace(StrReplace(StrTitle(seen.text), " Of ", " of "), " The ", " the ")
    if (!group && StrLen(tidy) >= 4 && seen.clear)
        return ResolveName(tidy)                    ; clear reading of an unlisted item
    name := AskName(side, group ? near : tidy, "", group)
    return name = "" ? "" : LearnPrint(print, name, ch)
}

; The name in group closest to the letters read, counted in edits on letters and digits only, for a reading too poor
; for FuzzyMatcher (the controller's letters read Fontin's "Chaos Orb" as "CHROS OFB"). "" unless it is at least 3
; edits closer than the next one and at least 0.6 alike (Similarity), or when it has a level: a misread digit gives
; another valid level. Without the 0.6, a two-line name read only in part ("PBFIKE'OFU OF" for Perfect Orb of
; Augmentation) was nearest to the shortest name of its group, Orb of Augmentation, and named wrongly.
NameInGroup(text, group) {
    seen := StrUpper(AlphaNumeric(text)), best := "", bestEdits := 999, second := 999
    for name in group {
        edits := EditDistance(seen, StrUpper(AlphaNumeric(name)))
        if (edits < bestEdits)
            second := bestEdits, best := name, bestEdits := edits
        else
            second := Min(second, edits)
    }
    return (second - bestEdits >= 3 && Similarity(seen, AlphaNumeric(best)) >= 0.6 && !HasLevel(best)) ? best : ""
}

; Remembers how a name looks, so it is recognised at once next time.
LearnPrint(print, name, ch) {
    print.name := name
    NamePrints.Push(print)
    IniWrite(name "," print.width "," print.grid, IniPath, "Names", ch "-" print.width "-" A_Now A_MSec)
    return name
}

; Normalise the name band to 1080p. I Have gains ten columns under the favourite star.
; The DLL compares individual glyphs at their original baselines, including spaces, marks and digits. The band has
; BaselineSearch more rows above and below, where the DLL looks when the box doesn't sit on the text to the pixel.
ReadLetters(frame, box, k, keyboard := false) {
    ; A hand-drawn box can have extra padding. Centre the controller band, keep the keyboard's left edge.
    width := keyboard ? KeyboardBoxes["want"][3] : RefBoxes["want"][3]
    height := keyboard ? KeyboardBoxes["want"][4] : RefBoxes["want"][4]
    if (keyboard && Abs(box.w / k - KeyboardBoxes["have"][3]) < Abs(box.w / k - width))
        width := KeyboardBoxes["have"][3] + 10
    x := keyboard ? box.x : box.x + Round((box.w - width * k) / 2)
    y := box.y + Round((box.h - height * k) / 2) - Round((6 + BaselineSearch) * k), rows := height + 10 + 2 * BaselineSearch
    margin := 7   ; SIDE_PAD in Names.c: six columns either way and the first pixel of the frame
    width += 2 * margin
    band := {x: x - Round(margin * k), y: y, w: Round(width * k), h: Round(rows * k)}
    gray := GrayPixels(frame, band, width, rows), text := Buffer(192 * 2, 0)
    readerName := keyboard ? "Names\ReadKeyboardLetters" : "Names\ReadGamepadLetters"
    quality := DllCall(readerName, "ptr", PicturePack(gray, width, rows), "ptr", text, "int")
    value := quality ? StrGet(text, "UTF-16") : ""
    return {text: keyboard ? value : StrUpper(value), clear: quality = 2}
}

ReadKeyboardLetters(frame, box, k) => ReadLetters(frame, box, k, true).text

; Digit shapes as Numbers.dll reads them, one after the other in the given order: the Shape of Glyph.h (88
; bytes), its 80 levels, its width in twentieths of its height, its character. shapes: [character, levels, width]
; (the levels a list or a string of digits).
ShapePack(shapes) {
    pack := Buffer(88 * Max(1, shapes.Length), 0)
    for i, shape in shapes {
        levels := shape[2] is Array ? shape[2] : StrSplit(shape[2])
        for j, level in levels
            NumPut("uchar", Integer(level), pack, (i - 1) * 88 + j - 1)
        NumPut("int", shape.Length >= 3 ? shape[3] : 0, pack, (i - 1) * 88 + 80)
        NumPut("ushort", Ord(shape[1]), pack, (i - 1) * 88 + 84)
    }
    return pack
}

; The ShapeTable of Glyph.h (16 bytes): count shapes packed by ShapePack (kept by the caller), and the error above
; which none counts (digits only).
ShapeTablePack(pack, count, maxError := 0) {
    table := Buffer(16, 0)
    NumPut("ptr", pack.Ptr, "int", count, "int", maxError, table)
    return table
}

LoadNamePrints() {
    Loop Parse, IniRead(IniPath, "Names", , ""), "`n" {
        parts := StrSplit(SubStr(A_LoopField, InStr(A_LoopField, "=") + 1), ",")
        if (parts.Length = 3 && IsInteger(parts[2]) && StrLen(parts[3]) = 704)
            NamePrints.Push({name: parts[1], width: Integer(parts[2]), grid: parts[3]})
    }
}

NamePrint(frame, box, k) {
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h)
    x1 := w, x2 := 0
    for p in FindShapes(gray, w, h, 110)
        if (p.y2 - p.y1 >= 6)
            x1 := Min(x1, p.x1), x2 := Max(x2, p.x2)
    if (x2 - x1 < 20)
        return 0
    grid := ""
    for level in ShrinkShape(gray, w, {x1: x1, x2: x2, y1: 0, y2: h}, 64, 11)
        grid .= level
    return {width: x2 - x1, grid: grid}
}

; True if the text in box looks like print, a fixed text of the game (KeyboardLabelPrint, NoStockPrint): the same width
; within 2, and a NameError under MaxNameError.
LooksLike(frame, box, print, k) {
    seen := NamePrint(frame, box, k)
    return seen && Abs(seen.width - print.width) <= 2 && NameError(seen.grid, print.grid) < MaxNameError
}

MatchName(print) {
    best := "", bestError := MaxNameError
    for known in NamePrints {
        if (Abs(known.width - print.width) > 2)
            continue
        err := NameError(known.grid, print.grid)
        if HasLevel(known.name)                     ; a print can't tell levels apart: the same name read twice differed by
            continue                                ; up to 4, two levels of a gem by as little as 3
        if (err < bestError)
            best := known.name, bestError := err
    }
    return best
}

; Judged by the worst eighth of the name, so one different word is enough to reject it.
; Allows the text to sit one row higher or lower.
NameError(a, b) {
    best := 1000000
    for shift in [0, -1, 1] {
        parts := [0, 0, 0, 0, 0, 0, 0, 0]
        Loop 9 {
            row := A_Index
            Loop 64 {
                d := Integer(SubStr(a, row * 64 + A_Index, 1)) - Integer(SubStr(b, (row + shift) * 64 + A_Index, 1))
                parts[(A_Index - 1) // 8 + 1] += d * d
            }
        }
        best := Min(best, Max(parts*))
    }
    return best
}

; MatchSecond checks the start column and ink before returning a partial level. Never infer a missing digit.
LevelFromGlyphs(text) => RegExMatch(text, " (?:\(Level |\?l |\?)(\d+)\)$", &ending) ? ending[1] : ""
