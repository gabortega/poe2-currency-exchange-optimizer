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
; levelDigits: the keyboard-and-mouse layout, whose letters can't spell a level: its digits are read alone (KeyLevel).
ReadName(frame, box, iconBox, side, ch, &notSet := false, &covered := false, levelDigits := false) {
    notSet := covered := false
    print := NamePrint(frame, box, ch / 1080)
    if !print
        return ""                                   ; nothing bright in the box
    name := MatchName(print)
    if (name != "")
        return name
    ; Not seen before. The item's picture first: a group of one is the answer, as NameFromLetters would give it, without
    ; the letters (20 ms to 1.2 s a name; 227 of 502 named sides of the controller pictures). "Item Not Set" reads
    ; clearly and would pass as a new item; its empty slot looks like a dark icon (18 items matched it, never one), so
    ; it is caught from the letters below. The keyboard-and-mouse layout (levelDigits) shows "Click to Select" instead,
    ; caught before ReadName, and its letters fit poorly: there the digits come before them.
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
    return NameFromLetters(seen || ReadLetters(frame, box, ch / 1080), side, print, ch, group.Length ? group : 0)
}

; What a letter-by-letter reading {text, average, worst} names among group (the items sharing the picture), or among
; every known item without one: a known item, an unlisted one read clearly (only without a group), or what the user
; says (AskName, offering the same names) when it is a level, one letter from another item, or unclear; the answer is
; learned (LearnPrint). A group of one is the answer. Apart from ReadName so it can be tested without a screen.
NameFromLetters(seen, side, print, ch, group := 0) {
    if (group && group.Length = 1)
        return group[1]                             ; the picture alone names it
    names := group ? group : KnownNames
    name := FuzzyMatcher(seen.text, names, 0.82, &unclear)
    if (group && name = "")                         ; a font the letters fit poorly (keyboard-and-mouse layout)
        name := NameInGroup(seen.text, group), unclear := false
    if (name != "" && !unclear && HasLevel(name) && StrUpper(name) == seen.text)
        return name                                 ; a level spelled out letter for letter (94 of 94 in the controller layout)
    near := name != "" ? name : FuzzyMatcher(seen.text, names, 0.65) || (group ? group[1] : "")
    if (HasLevel(near) || unclear) {                ; a level, or a name one letter from another: ask once
        name := AskName(side, near, HasLevel(near) ? "Check the level: it cannot be read. "
            : "Check the name: another item is one letter away. ", group)
        return name = "" ? "" : LearnPrint(print, name, ch)
    }
    if (name != "")
        return name
    tidy := StrReplace(StrReplace(StrTitle(seen.text), " Of ", " of "), " The ", " the ")
    if (!group && StrLen(tidy) >= 4 && seen.average < 130 && seen.worst < 400)
        return ResolveName(tidy)                    ; clear reading of an unlisted item
    name := AskName(side, group ? near : tidy, "", group)
    return name = "" ? "" : LearnPrint(print, name, ch)
}

; The name in group closest to the letters read, counted in edits on letters and digits only, for a font the letter
; shapes fit poorly ("Chaos Orb" reads as "CHROS OFB" in the keyboard-and-mouse layout). "" unless it is at least 3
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

; Reads a name in the game font. Lower average and worst errors mean a clearer reading. The name box is one line high,
; but a long name wraps onto two lines, above and below it (rows 339-352 and 358-368 at 1080p, the frame at 335): the
; band read is taller, 338 to 370, and each line of text in it is read on its own.
ReadLetters(frame, box, k) {
    box := {x: box.x, y: box.y - Round(6 * k), w: box.w, h: box.h + Round(10 * k)}
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h)
    seen := {average: 0, worst: 0, text: "", count: 0}, total := 0
    for line in TextLines(gray, w, h) {
        part := Buffer(w * (line.y2 - line.y1))
        DllCall("RtlMoveMemory", "ptr", part, "ptr", gray.Ptr + line.y1 * w, "uptr", part.Size)
        hit := ReadLine(part, w, line.y2 - line.y1)
        seen.text .= (seen.text = "" ? "" : " ") hit.text, seen.worst := Max(seen.worst, hit.worst)
        total += hit.average * hit.count, seen.count += hit.count
    }
    seen.average := seen.count ? total // seen.count : 999999
    return seen
}

; The rows of text in a band: runs of rows with a bright pixel, apart by 3 empty rows or more, at least 6 rows high.
TextLines(gray, w, h) {
    lines := [], first := -1, last := -1
    Loop h + 3 {
        y := A_Index - 1, bright := false
        if (y < h)
            Loop w
                if (NumGet(gray, y * w + A_Index - 1, "uchar") > 110) {
                    bright := true
                    break
                }
        if bright {
            first := first < 0 ? y : first, last := y
        } else if (first >= 0 && y - last > 3) {
            if (last - first >= 5)
                lines.Push({y1: first, y2: last + 1})
            first := -1
        }
    }
    return lines.Length ? lines : [{y1: 0, y2: h}]
}

; Reads one line of a name: the best of three brightness cut-offs.
ReadLine(gray, w, h) {
    best := {average: 999999, worst: 999999, text: "", spaces: 999, count: 0}
    for cutoff in [110, 130, 120] {
        text := "", total := 0, count := 0, worst := 0, lastX := -1, parts := LetterParts(gray, w, h, cutoff)
        ; A space is half a small letter wide: 5 pixels in the usual font, 4 in the smaller one of long names.
        low := 99
        for p in parts
            if !p.HasOwnProp("mark")
                low := Min(low, p.y2 - p.y1)
        for p in parts {
            if (lastX >= 0 && p.x1 - lastX >= Max(4, low // 2))
                text .= " "
            if p.HasOwnProp("mark") {
                text .= p.mark, lastX := p.x2
                continue
            }
            hit := ReadPart(gray, w, p, cutoff, RegExMatch(text, "LEVEL \d*$"))
            if (p.HasOwnProp("accent") && vowel := InStr("AEIOU", SubStr(hit.text, -1), true))
                hit.text := SubStr(hit.text, 1, -1) SubStr("ÁÉÍÓÚ", vowel, 1)
            text .= hit.text
            total += hit.err * StrLen(hit.text), count += StrLen(hit.text)
            worst := Max(worst, hit.err), lastX := p.x2
        }
        ; Fewest spaces and hyphens first: a higher cut-off can open a gap inside a letter (the H of THIRD as "I I", of
        ; WEATHERED as "I-I", its crossbar left as a hyphen), never close one. A real hyphen is there at every cut-off.
        spaces := StrLen(text) - StrLen(StrReplace(StrReplace(text, " "), "-"))
        if (count && (spaces < best.spaces || spaces = best.spaces && total // count < best.average))
            best := {average: total // count, worst: worst, text: text, spaces: spaces, count: count}
        if (best.average < 40)
            break
    }
    return best
}

; Bright shapes tall enough to be letters, with pieces of a broken letter joined up. A small mark close between two
; letters is kept as an apostrophe (as high as their tops) or a hyphen (flat, half-way down): {mark: "'"} or "-";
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
            if (i = parts.Length)
                break
            right := parts[i + 1], top := Max(left.y1, right.y1), bottom := Min(left.y2, right.y2)
            if (right.x1 < p.x2 || right.x1 - p.x2 > 4)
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
ReadPart(gray, w, p, cutoff, digits := false) {
    width := p.x2 - p.x1, cache := Map("digits", digits), best := {err: 999999, text: "?"}
    Loop 4 {
        n := A_Index
        if (n > 1 && (width < 6 * n || best.err < 120))
            break
        if (width > 17 * n)
            continue
        hit := SplitPart(gray, w, p, p.x1, n, cutoff, cache)
        err := hit.err // n + (n > 1 ? 60 : 0)
        if (err < best.err)
            best := {err: err, text: hit.text}
    }
    return best
}

SplitPart(gray, w, p, from, n, cutoff, cache) {
    if (n = 1)
        return MatchLetter(gray, w, p, from, p.x2, cutoff, cache)
    best := {err: 999999, text: "?"}
    x := from + 3, lastCut := Min(from + 17, p.x2 - 3 * (n - 1))
    while (x <= lastCut) {
        left := MatchLetter(gray, w, p, from, x, cutoff, cache)
        if (left.err < best.err) {
            right := SplitPart(gray, w, p, x, n - 1, cutoff, cache)
            if (left.err + right.err < best.err)
                best := {err: left.err + right.err, text: left.text right.text}
        }
        x += 1
    }
    return best
}

; Compares the part of a shape between two columns with every known letter.
MatchLetter(gray, w, p, from, to, cutoff, cache) {
    key := from "-" to
    if cache.Has(key)
        return cache[key]
    x1 := to, x2 := from, y1 := p.y2, y2 := p.y1
    y := p.y1
    while (y < p.y2) {
        x := from
        while (x < to) {
            if (NumGet(gray, y * w + x, "uchar") > cutoff)
                x1 := Min(x1, x), x2 := Max(x2, x + 1), y1 := Min(y1, y), y2 := Max(y2, y + 1)
            x += 1
        }
        y += 1
    }
    best := {err: 999999, text: "?"}
    if (x2 > x1 && y2 - y1 >= 8) {
        grid := ShrinkShape(gray, w, {x1: x1, x2: x2, y1: y1, y2: y2}, 8, 10)
        aspect := Min(60, (x2 - x1) * 20 // (y2 - y1))
        for shape in LetterShapes {
            if (IsDigit(shape[1]) && !cache.Get("digits", true))
                continue
            err := (aspect - shape[3]) ** 2
            if (err >= best.err)
                continue
            for i, level in shape[2] {
                err += (grid[i] - level) ** 2
                if (err >= best.err)
                    continue 2
            }
            best := {err: err, text: shape[1]}
        }
    }
    cache[key] := best
    return best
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
; that line's last space and its ")", each matched with KeyDigitShapes (that font's letters aren't known; its ten digits
; are). "" when a shape is no clear digit (above MaxKeyDigitError).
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
