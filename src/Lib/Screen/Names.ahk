; Names.ahk  -  reads the item names under Buying and Selling (I Want and I Have)
; Part of the optional screen reader: Reader.ahk in this folder includes it.
;
; The same order in both layouts: a known name print first; then the item's picture names a group (IconGroup), a group
; of one being the answer, and the letters pick in it; asks (AskName, offering that group) when unsure.

#Requires AutoHotkey v2.0

; Known picture first, then the item's picture and the letters. You are asked only if that is unclear.
; iconBox: where the item's picture is (IconBox). notSet: the box shows "Item Not Set" (no item chosen on that side);
; covered: the picture matches no icon, so a tooltip or the cursor covers it (every clear picture saved matched one,
; worst 22.8 against MaxIconError 23; the covered ones 26.8 and over). The name is then "", and nothing is asked.
; levelDigits: the keyboard-and-mouse layout, its letters Fontin's (KeyLetterTable); a level's digits are read alone
; (KeyLevel).
ReadName(frame, box, iconBox, side, ch, &notSet := false, &covered := false, levelDigits := false) {
    notSet := covered := false
    print := NamePrint(frame, box, ch / 1080)
    if !print
        return ""                                   ; nothing bright in the box
    name := MatchName(print)
    if (name != "")
        return name
    ; Not seen before. The item's picture first: a group of one is the answer, as NameFromLetters would give it, without
    ; the letters (227 of 502 named sides of the controller pictures). "Item Not Set" reads
    ; clearly and would pass as a new item; its empty slot looks like a dark icon (18 items matched it, never one), so
    ; it is caught from the letters below. The keyboard-and-mouse layout (levelDigits) shows "Click to Select" instead,
    ; caught before ReadName; there a level's digits come before the letters (KeyLevel).
    group := IconGroup(frame, iconBox)              ; [] when covered, without icons, or for an item not listed yet
    if (group.Length = 1)
        return group[1]
    seen := levelDigits ? 0 : ReadLetters(frame, box, ch / 1080)
    if (seen && (notSet := FuzzyMatcher(seen.text, ["Item Not Set"], 0.82) != ""))
        return ""
    if (covered := !group.Length && IconGrids().Length)
        return ""
    if (levelDigits && group.Length && HasLevel(group[1]) && (level := KeyLevel(frame, box, ch / 1080)) != "")
        for name in group                           ; the picture names the item, the digits its level
            if RegExMatch(name, "\(Level " level "\)$")
                return name
    ; The whole name compared with each of the group's names drawn as the layout shows them
    if (group.Length > 1 && (name := NameByDrawing(frame, box, group, ch / 1080, !levelDigits)) != "")
        return name
    ; In the keyboard-and-mouse layout, a name not read clearly enough is read again at twice the size before anything
    ; is asked: the smallest font's letters (two-line names) are then over the 8 rows a letter needs, and its two
    ; lines, 2 rows apart at 1080p, are told apart (TextLines needs 3)
    again := levelDigits ? () => ReadLetters(frame, box, ch / 1080, KeyLetterTable, 2) : 0
    return NameFromLetters(seen || ReadLetters(frame, box, ch / 1080, levelDigits ? KeyLetterTable : LetterTable), side
        , print, ch, group.Length ? group : 0, again)
}

; The item names drawn as each layout shows them (KeyboardNames.png in Fontin Regular, GamepadNames.png in Fontin
; SmallCaps, each .txt saying where each is; Content\Build-KeyNames.ahk makes them beside the item list, in Content):
; name -> its drawings, each {gray, w, h} at 1080p. Loaded once (PrepareReader); empty without the files.
KeyNameDrawings() => NameDrawings("KeyboardNames")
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
; box (NameFit, in Pixels.dll), when it leads the next by KeyNameMargin and its drawing puts no ink where the screen
; shows none (StrayInk, under KeyStrayLimit); "" otherwise, or when a name of the group has no drawing (an item newer
; than KeyboardNames.png: the letters decide then), or when the item list is older than the league (ItemsBehindLeague).
; The best of a name's drawings counts. Every drawing is fitted near where the text starts on screen (KeyTextStart), at
; every height. pad: the controller layout (GamepadNames, its band, offsets and window: PadName...), else the keyboard
; and mouse (KeyboardNames).
NameByDrawing(frame, box, group, k, pad := false) {
    if ItemsBehindLeague()
        return ""
    drawings := pad ? PadNameDrawings() : KeyNameDrawings(), grow := pad ? PadNameBand : KeyNameBand
    offsets := pad ? PadNameOffsets : KeyNameOffsets, near := pad ? PadTextNear : KeyTextNear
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
        Loop Min(w, KeyTextStart[2])
            NumPut("uchar", 0, text, row + A_Index - 1)
    }
    DllCall("Pixels\InkBox", "ptr", PicturePack(text, w, h), "int", KeyTextStart[1], "ptr", ink)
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
    if (bestScore - second < KeyNameMargin)
        return ""
    ; Then the best alone against the screen (StrayMatch, 32 bytes): the lead compares it with the other names only, so
    ; a wrong name whose words mostly match passed it when the right one was missing (Guilt for Greed, a level 6 for 9).
    stray := Buffer(32, 0)
    NumPut("ptr", bandPack.Ptr, "ptr", bestFit.pack.Ptr, "int", bestFit.x, "int", bestFit.y, "int", KeyStrayCuts[1]
        , "int", KeyStrayCuts[2], stray)
    return (patch := DllCall("Pixels\StrayInk", "ptr", stray, "int")) >= 0 && patch < KeyStrayLimit ? best : ""   ; -1: no memory
}

; True while Items.jsonl is older than the moment the app first saw the running league ([Content] LeagueSeen, written
; by RequireContent): an item the league added is then missing from the list and its picture's group, and the drawings
; could name its closest look-alike (119 of 156 sides with the right name left out on the lead alone, none with
; StrayInk on the saved pictures; one they don't show could still pass).
ItemsBehindLeague() {
    seen := SubStr(IniRead(IniPath, "Content", "LeagueSeen", ""), 1, 14)
    return seen != "" && FileExist(ItemsPath) && FileGetTime(ItemsPath) < seen
}

; What a letter-by-letter reading {text, average, worst} names among group (the items sharing the picture), or among
; every known item without one: a known item, an unlisted one read clearly (only without a group), or what the user
; says (AskName, offering the same names) when it is a level, one letter from another item, or unclear; the answer is
; learned (LearnPrint). A group of one is the answer. Apart from ReadName so it can be tested without a screen. again: a
; second reading (a function returning one) tried before anything is asked, once.
NameFromLetters(seen, side, print, ch, group := 0, again := 0) {
    if (group && group.Length = 1)
        return group[1]                             ; the picture alone names it
    names := group ? group : KnownNames
    name := FuzzyMatcher(seen.text, names, 0.82, &unclear)
    if (group && name = "")                         ; too poor for that: the clearly closest
        name := NameInGroup(seen.text, group), unclear := false
    if (name != "" && !unclear && HasLevel(name) && StrUpper(name) == seen.text)
        return name                                 ; a level spelled out letter for letter (94 of 94 in the controller layout)
    near := name != "" ? name : FuzzyMatcher(seen.text, names, 0.65) || (group ? group[1] : "")
    if (HasLevel(near) || unclear) {                ; a level, or a name one letter from another: ask once
        if again
            return NameFromLetters(again(), side, print, ch, group)
        name := AskName(side, near, HasLevel(near) ? "Check the level: it cannot be read. "
            : "Check the name: another item is one letter away. ", group)
        return name = "" ? "" : LearnPrint(print, name, ch)
    }
    if (name != "")
        return name
    tidy := StrReplace(StrReplace(StrTitle(seen.text), " Of ", " of "), " The ", " the ")
    if (!group && StrLen(tidy) >= 4 && seen.average < 130 && seen.worst < 400)
        return ResolveName(tidy)                    ; clear reading of an unlisted item
    if again
        return NameFromLetters(again(), side, print, ch, group)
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

; Reads a name in the layout's font. Lower average and worst errors mean a clearer reading. letters: the layout's letter
; shapes (KeyLetterTable: Fontin Regular, 16 px at 1080p), LetterTable when 0. The name box is one line high,
; but a long name wraps onto two lines, above and below it (rows 339-352 and 358-368 at 1080p, the frame at 335): the
; band read is taller, 338 to 370, and each line of text in it is read on its own. scale: the band read that many
; times larger than at 1080p (2 for the keyboard-and-mouse layout's second reading).
ReadLetters(frame, box, k, letters := 0, scale := 1) {
    box := {x: box.x, y: box.y - Round(6 * k), w: box.w, h: box.h + Round(10 * k)}
    w := Max(1, Round(box.w / k * scale)), h := Max(1, Round(box.h / k * scale))
    gray := GrayPixels(frame, box, w, h)
    seen := {average: 0, worst: 0, text: "", count: 0}, total := 0
    ; read larger, lines apart by 2 empty rows (1 at 1080p) count as two: the smallest font's lines are that close
    for line in TextLines(gray, w, h, scale > 1 ? 1 : 3) {
        part := Buffer(w * (line.y2 - line.y1))
        DllCall("RtlMoveMemory", "ptr", part, "ptr", gray.Ptr + line.y1 * w, "uptr", part.Size)
        hit := ReadLine(part, w, line.y2 - line.y1, letters)
        seen.text .= (seen.text = "" ? "" : " ") hit.text, seen.worst := Max(seen.worst, hit.worst)
        total += hit.average * hit.count, seen.count += hit.count
    }
    seen.average := seen.count ? total // seen.count : 999999
    return seen
}

; The rows of text in a band: runs of rows with a bright pixel, apart by more than gap empty rows, at least 6 rows high.
; The rows past the band count as empty, gap + 1 of them, so a line that runs to its last row is closed too (the second
; line of a keyboard-and-mouse name, its descenders on that row: Test_KeySecondLine).
TextLines(gray, w, h, gap := 3) {
    lines := [], first := -1, last := -1
    Loop h + gap + 1 {
        y := A_Index - 1, bright := false
        if (y < h)
            Loop w
                if (NumGet(gray, y * w + A_Index - 1, "uchar") > 110) {
                    bright := true
                    break
                }
        if bright {
            first := first < 0 ? y : first, last := y
        } else if (first >= 0 && y - last > gap) {
            if (last - first >= 5)
                lines.Push({y1: first, y2: last + 1})
            first := -1
        }
    }
    return lines.Length ? lines : [{y1: 0, y2: h}]
}

; Reads one line of a name: the best of three brightness cut-offs.
ReadLine(gray, w, h, letters := 0) {
    best := {average: 999999, worst: 999999, text: "", spaces: 999, count: 0}
    for cutoff in [110, 130, 120] {
        text := "", total := 0, count := 0, worst := 0, lastX := -1, parts := LetterParts(gray, w, h, cutoff), gaps := 0
        ; A space is half a small letter wide (5 pixels in the usual font, 4 in the smaller one of long names), and all
        ; but one of its columns empty (no pixel over 70): a letter's dim edge under the cut-off isn't gap (the H of
        ; HESTRA, 5 wide, 3 empty), nor is the I of WILLPOWER's (4, 2 empty) where words are 4 apart (FEAR, 3 empty).
        ; On the 692 controller sides that split into their letters, every gap in a word fails it, every one between
        ; words passes. A gap that wide counts against the cut-off below even when it isn't a space.
        low := 99
        for p in parts
            if !p.HasOwnProp("mark")
                low := Min(low, p.y2 - p.y1)
        for p in parts {
            space := Max(4, low // 2)
            if (lastX >= 0 && p.x1 - lastX >= space && (++gaps, EmptyColumns(gray, w, h, lastX, p.x1) >= space - 1))
                text .= " "
            if p.HasOwnProp("mark") {
                text .= p.mark, lastX := p.x2
                continue
            }
            hit := ReadPart(gray, w, p, cutoff, RegExMatch(text, "LEVEL \d*$"), letters)
            if (p.HasOwnProp("accent") && vowel := InStr("AEIOU", SubStr(hit.text, -1), true))
                hit.text := SubStr(hit.text, 1, -1) SubStr("ÁÉÍÓÚ", vowel, 1)
            text .= hit.text
            total += hit.err * StrLen(hit.text), count += StrLen(hit.text)
            worst := Max(worst, hit.err), lastX := p.x2
        }
        ; Fewest wide gaps and hyphens first: a higher cut-off can open a gap inside a letter (the H of THIRD as "I I",
        ; of WEATHERED as "I-I", its crossbar left as a hyphen), never close one. A real hyphen is there at every
        ; cut-off.
        spaces := gaps + StrLen(text) - StrLen(StrReplace(text, "-"))
        if (count && (spaces < best.spaces || spaces = best.spaces && total // count < best.average))
            best := {average: total // count, worst: worst, text: text, spaces: spaces, count: count}
        if (best.average < 40)
            break
    }
    return best
}

; The columns x1 to x2 - 1 of a line with no pixel over 70.
EmptyColumns(gray, w, h, x1, x2) {
    count := 0
    Loop x2 - x1 {
        x := x1 + A_Index - 1
        Loop h
            if (NumGet(gray, (A_Index - 1) * w + x, "uchar") > 70)
                continue 2
        count++
    }
    return count
}

; Bright shapes tall enough to be letters, with pieces of a broken letter joined up. A small mark close between two
; letters is kept as an apostrophe (as high as their tops) or a hyphen (flat, half-way down): {mark: "'"} or "-", and one
; at the top right of a word's last letter, taller than wide, as an apostrophe;
; two dots stacked after a letter as a colon; a mark over a letter as its accent ({accent: true} on the letter).
LetterParts(gray, w, h, cutoff) {
    parts := [], marks := []
    for p in FindShapes(gray, w, h, cutoff) {
        if (p.y2 - p.y1 < 6) {
            marks.Push(p)
            continue
        }
        if parts.Length {
            last := parts[parts.Length]
            if (p.x1 < last.x2 - 2 && p.x2 <= last.x2 + 1) {
                last.y1 := Min(last.y1, p.y1), last.x2 := Max(last.x2, p.x2), last.y2 := Max(last.y2, p.y2)
                continue
            }
        }
        parts.Push(p)
    }
    for n, p in marks {
        if p.HasOwnProp("mark")                     ; the lower dot of a colon, already taken
            continue
        for left in parts
            if (left.x1 <= p.x1 && p.x2 <= left.x2 + 1 && p.y2 <= left.y1 + 1) {
                left.accent := true                 ; over a letter: the accent of Í, Ó
                continue 2
            }
        for i, left in parts {
            if (left.x2 > p.x1 || p.x1 - left.x2 > 4)
                continue
            below := n < marks.Length ? marks[n + 1] : 0
            if (below && Abs(below.x1 - p.x1) <= 1 && below.y1 > p.y2 && p.x2 - p.x1 <= 3 && below.x2 - below.x1 <= 3) {
                p.mark := ":", below.mark := ""     ; two dots stacked after a letter, a space usually after them
                parts.InsertAt(i + 1, p)
                break
            }
            if (i = parts.Length || parts[i + 1].x1 - p.x2 > 4) {   ; a word's last letter: only an apostrophe (FENUMUS')
                if (p.x2 - p.x1 <= 4 && p.y2 - p.y1 >= Max(3, p.x2 - p.x1) && p.y2 <= left.y1 + 2)
                    p.mark := "'", parts.InsertAt(i + 1, p)
                break
            }
            right := parts[i + 1], top := Max(left.y1, right.y1), bottom := Min(left.y2, right.y2)
            if (right.x1 < p.x2)
                break
            if (p.x2 - p.x1 <= 4 && p.y2 <= top + 2)
                p.mark := "'"
            else if (p.y2 - p.y1 <= 2 && p.x2 - p.x1 >= 3 && p.y1 > top + 2 && p.y2 < bottom - 2)
                p.mark := "-"
            if p.HasOwnProp("mark")
                parts.InsertAt(i + 1, p)
            break
        }
    }
    return parts
}

; Reads one shape as a single letter, or as two to four letters that touch. Digits only when digits is true: an item
; name has them in its level alone ("(Level 20)", 58 of the 728 items), and the 1 otherwise took the T of MASTERY.
; In Names.dll (ReadPart, with SplitPart and MatchLetter: every cut, every letter shape; Names.c). letters: the shapes
; to compare with (KeyLetterTable), LetterTable when 0.
ReadPart(gray, w, p, cutoff, digits := false, letters := 0) {
    text := Buffer(10, 0)
    if ((err := DllCall("Names\ReadPart", "ptr", PicturePack(gray, w), "ptr", BoxPack(p), "ptr", letters || LetterTable
        , "int", cutoff, "int", digits ? 1 : 0, "ptr", text, "int")) < 0)
        throw Error("Names.dll: out of memory")
    return {err: err, text: StrGet(text, "UTF-16")}
}

; Shapes as Names.dll and Numbers.dll read them, one after the other in the given order: the Shape of Glyph.h (88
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

; True if the text in box looks like print, a fixed text of the game (KeyLabelPrint, NoStockPrint): the same width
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

; The level of a two-line name in the keyboard-and-mouse layout, "(Level 13)" on its second line: the shapes between
; that line's last space and its ")", each matched with KeyDigitShapes, the ten digits of that font (Fontin's letter
; shapes, KeyLetterShapes, have none). "" when a shape is no clear digit (above MaxKeyDigitError).
KeyLevel(frame, box, k) {
    box := {x: box.x, y: box.y - Round(6 * k), w: box.w, h: box.h + Round(10 * k)}   ; as ReadLetters
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h), low := []
    for p in FindShapes(gray, w, h, 110)
        if (p.y1 >= 20 && p.y2 - p.y1 >= 6)         ; the second line (the first ends by 21, the second starts at 23)
            low.Push(p)
    last := 0
    Loop low.Length - 2
        if (low[A_Index + 1].x1 - low[A_Index].x2 >= 4)
            last := A_Index + 1                     ; the first digit, after the space
    level := ""
    Loop (last ? low.Length - last : 0) {
        p := low[last + A_Index - 1], grid := ShrinkShape(gray, w, p, 8, 10)
        aspect := Min(60, (p.x2 - p.x1) * 20 // (p.y2 - p.y1)), best := "", bestError := MaxKeyDigitError
        for shape in KeyDigitShapes {
            err := (aspect - shape[3]) ** 2
            for i, value in shape[2]
                err += (grid[i] - value) ** 2
            if (err < bestError)
                best := shape[1], bestError := err
        }
        if (best = "")
            return ""
        level .= best
    }
    return level
}
