; Numbers.ahk  -  reads ratios, stock, the amount and the gold cost
; Part of the optional screen reader: Reader.ahk in this folder includes it.
;
; Digits by shape, two of three brightness cut-offs must agree.

#Requires AutoHotkey v2.0

; Reads the amount being bought and the gold cost of the order.
LearnGold(frame, boxes, item, k) {
    amount := CleanNumber(ReadNumbers(frame, boxes["amount"], k, true))
    gold   := CleanNumber(ReadNumbers(frame, boxes["gold"], k, true))
    StoreGold(item, amount, gold)
}

; The best rows of one trade list: [{n: row, a: buying, b: selling, s: stock}, ...].
; Rows that are empty or unreadable are left out. Stock is 0 if it could not be read.
ReadRows(frame, ratioBox, stockBox, k) {
    rows := []
    Loop RowsUsed {
        ratio := ReadRatio(frame, RowBox(ratioBox, A_Index, k), k)
        if !ratio {
            if IsBlank(frame, RowBox(ratioBox, A_Index, k), k)
                break                               ; end of the list
            continue
        }
        stock := CleanNumber(ReadNumbers(frame, RowBox(stockBox, A_Index, k), k))
        rows.Push({n: A_Index, a: ratio.a, b: ratio.b, s: stock})
    }
    return rows
}

; True if nothing bright is in the box, so the list is empty rather than misread.
; In screenshots, empty rows peak at about 50 and rows with text at over 200.
IsBlank(frame, box, k) {
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h)
    Loop w * h
        if (NumGet(gray, A_Index - 1, "uchar") > 100)
            return false
    return true
}

RowBox(box, n, k) => {x: box.x, y: box.y + Round((n - 1) * RowStep * k), w: box.w, h: box.h}

; "1:23.75" -> {a: 1, b: 23.75}. Returns 0 if it is not a believable ratio.
ReadRatio(frame, box, k) {
    if !RegExMatch(ReadNumbers(frame, box, k), "^([\d.]+):([\d.]+)$", &m)
        return 0
    a := CleanNumber(m[1]), b := CleanNumber(m[2])
    ; The game always shows one side as 1, so anything else is a misread.
    if (a <= 0 || b <= 0 || (a != 1 && b != 1))
        return 0
    return {a: a, b: b}
}

; Reads digits, dots and colons by comparing shapes. General OCR is unreliable on this
; font because its digits hang at different heights. Two of three brightness cut-offs
; must agree, otherwise the result is empty. "colored" is for the gold cost, which can be
; yellow or red and has a coin icon in front.
ReadNumbers(frame, box, k, colored := false) {
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h, colored)
    votes := Map()
    for cutoff in (colored ? [135, 125, 110] : [135, 125, 145]) {
        text := ReadShapes(gray, w, h, cutoff, colored)
        if (text = "")
            continue
        votes[text] := votes.Has(text) ? votes[text] + 1 : 1
        if (votes[text] >= 2)
            return text
    }
    return ""
}

ReadShapes(gray, w, h, cutoff, skipIcon := false) {
    parts := FindShapes(gray, w, h, cutoff)
    if skipIcon
        parts := DropIcon(parts)
    text := "", i := 1
    while (i <= parts.Length) {
        p := parts[i]
        if IsDot(p) {
            if (i < parts.Length && IsDot(parts[i + 1]) && Abs(parts[i + 1].x1 - p.x1) <= 2)
                text .= ":", i += 2
            else
                text .= ".", i += 1
            continue
        }
        digit := MatchDigit(gray, w, p)
        if (digit = "" && p.x2 - p.x1 >= 10)        ; wider than one digit: two that touch, such as the 7 and 1 of 371
            digit := MatchPair(gray, w, p, cutoff)
        if (digit = "")
            return ""
        text .= digit, i += 1
    }
    return text
}

; Keeps the digits and dots at the right-hand end; the coins are the wrong height.
DropIcon(parts) {
    first := parts.Length + 1
    while (first > 1 && (IsDot(parts[first - 1]) || parts[first - 1].y2 - parts[first - 1].y1 >= 10))
        first -= 1
    while (first <= parts.Length && IsDot(parts[first]))
        first += 1
    kept := []
    while (first <= parts.Length)
        kept.Push(parts[first]), first += 1
    return kept
}

IsDot(p) => p.x2 - p.x1 <= 4 && p.y2 - p.y1 <= 4

; Groups of touching bright pixels, left to right. x2 and y2 are exclusive.
FindShapes(gray, w, h, cutoff) {
    seen := Buffer(w * h, 0), found := []
    Loop w {
        x := A_Index - 1
        Loop h {
            y := A_Index - 1, at := y * w + x
            if (NumGet(seen, at, "uchar") || NumGet(gray, at, "uchar") <= cutoff)
                continue
            NumPut("uchar", 1, seen, at)
            stack := [at], size := 0
            x1 := x, x2 := x, y1 := y, y2 := y
            while stack.Length {
                cell := stack.Pop(), size += 1
                px := Mod(cell, w), py := cell // w
                x1 := Min(x1, px), x2 := Max(x2, px), y1 := Min(y1, py), y2 := Max(y2, py)
                Loop 9 {
                    nx := px + Mod(A_Index - 1, 3) - 1
                    ny := py + (A_Index - 1) // 3 - 1
                    if (nx < 0 || ny < 0 || nx >= w || ny >= h)
                        continue
                    next := ny * w + nx
                    if (NumGet(seen, next, "uchar") || NumGet(gray, next, "uchar") <= cutoff)
                        continue
                    NumPut("uchar", 1, seen, next)
                    stack.Push(next)
                }
            }
            if (size >= 2)
                found.Push({x1: x1, y1: y1, x2: x2 + 1, y2: y2 + 1})
        }
    }
    return found
}

; Shrinks an area to a grid of brightness levels from 0 to 9, row by row.
ShrinkShape(gray, w, p, cols, rows) {
    pw := p.x2 - p.x1, ph := p.y2 - p.y1, grid := []
    Loop rows {
        j := A_Index - 1
        ya := p.y1 + j * ph // rows
        yb := Max(ya + 1, p.y1 + ((j + 1) * ph + rows - 1) // rows)
        Loop cols {
            i := A_Index - 1
            xa := p.x1 + i * pw // cols
            xb := Max(xa + 1, p.x1 + ((i + 1) * pw + cols - 1) // cols)
            sum := 0
            Loop yb - ya {
                line := (ya + A_Index - 1) * w
                Loop xb - xa
                    sum += NumGet(gray, line + xa + A_Index - 1, "uchar")
            }
            level := (sum // ((yb - ya) * (xb - xa)) - 50) * 10 // 160
            grid.Push(Min(9, Max(0, level)))
        }
    }
    return grid
}

; Returns the closest digit, or "" if none is close. bestError: how far it is.
MatchDigit(gray, w, p, &bestError := 0) {
    grid := ShrinkShape(gray, w, p, 8, 10)
    best := "", bestError := MaxShapeError
    for digit, shapes in DigitShapes
        for shape in StrSplit(shapes, "|") {
            err := 0
            Loop Parse, shape
                err += (grid[A_Index] - Integer(A_LoopField)) ** 2
            if (err < bestError)
                best := digit, bestError := err
        }
    return best
}

; Two digits that touch at this brightness cut-off: tries every column to cut at and keeps the cut where both halves
; are digits, closest in total. Each half is the bright part on its side of the cut. "" if no cut gives two digits.
MatchPair(gray, w, p, cutoff) {
    best := "", bestError := 2 * MaxShapeError
    cut := p.x1 + 3
    while (cut <= p.x2 - 3) {
        left := BrightPart(gray, w, p, p.x1, cut, cutoff), right := BrightPart(gray, w, p, cut, p.x2, cutoff)
        if (left && right) {
            a := MatchDigit(gray, w, left, &leftError), b := MatchDigit(gray, w, right, &rightError)
            if (a != "" && b != "" && leftError + rightError < bestError)
                best := a b, bestError := leftError + rightError
        }
        cut += 1
    }
    return best
}

; The box around the pixels brighter than cutoff in the columns from..to of a shape, or 0 if there are none.
BrightPart(gray, w, p, from, to, cutoff) {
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
    return x2 > x1 && y2 - y1 >= 8 ? {x1: x1, x2: x2, y1: y1, y2: y2} : 0
}

; One box of the capture as brightness values, resized to its 1080p size.
GrayPixels(frame, box, w, h, colored := false) {
    info := Buffer(40, 0)
    NumPut("uint", 40, "int", w, "int", -h, "ushort", 1, "ushort", 32, info)
    screenDC := DllCall("GetDC", "ptr", 0, "ptr")
    srcDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    dstDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    dib := DllCall("CreateDIBSection", "ptr", screenDC, "ptr", info, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
    oldSrc := DllCall("SelectObject", "ptr", srcDC, "ptr", frame, "ptr")
    oldDst := DllCall("SelectObject", "ptr", dstDC, "ptr", dib, "ptr")
    DllCall("SetStretchBltMode", "ptr", dstDC, "int", 4)              ; HALFTONE
    DllCall("SetBrushOrgEx", "ptr", dstDC, "int", 0, "int", 0, "ptr", 0)
    DllCall("StretchBlt", "ptr", dstDC, "int", 0, "int", 0, "int", w, "int", h
        , "ptr", srcDC, "int", box.x, "int", box.y, "int", box.w, "int", box.h, "uint", 0x00CC0020)
    DllCall("GdiFlush")
    gray := Buffer(w * h, 0)
    Loop w * h {
        c := NumGet(bits, (A_Index - 1) * 4, "uint")
        red := (c >> 16) & 255, green := (c >> 8) & 255, blue := c & 255
        level := colored ? Max(red, green, blue) : (red * 77 + green * 150 + blue * 29) >> 8
        NumPut("uchar", level, gray, A_Index - 1)
    }
    DllCall("SelectObject", "ptr", srcDC, "ptr", oldSrc, "ptr")
    DllCall("SelectObject", "ptr", dstDC, "ptr", oldDst, "ptr")
    DllCall("DeleteObject", "ptr", dib)
    DllCall("DeleteDC", "ptr", srcDC)
    DllCall("DeleteDC", "ptr", dstDC)
    DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
    return gray
}
