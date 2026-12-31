; Numbers.ahk  -  reads ratios, stock, the amount and the gold cost
; Part of the optional screen reader: Reader.ahk in this folder includes it.
;
; Digits by shape, two of three brightness cut-offs must agree.

#Requires AutoHotkey v2.0

; The best rows of one trade list: [{n: row, a: buying, b: selling, s: stock}, ...].
; Rows that are empty or unreadable are left out. Stock is 0 if it could not be read. step and stockCuts: the
; keyboard-and-mouse layout's popup (KeyboardRowStep, KeyboardStockCuts).
ReadRows(frame, ratioBox, stockBox, k, step := RowStep, stockCuts := 0) {
    rows := []
    Loop RowsUsed {
        ratio := ReadRatio(frame, RowBox(ratioBox, A_Index, k, step), k)
        if !ratio {
            if IsBlank(frame, RowBox(ratioBox, A_Index, k, step), k)
                break                               ; end of the list
            continue
        }
        stock := CleanNumber(ReadNumbers(frame, RowBox(stockBox, A_Index, k, step), k, stockCuts))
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

RowBox(box, n, k, step := RowStep) => {x: box.x, y: box.y + Round((n - 1) * step * k), w: box.w, h: box.h}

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
; must agree, otherwise the result is empty. cutoffs: other cut-offs, for darker digits.
ReadNumbers(frame, box, k, cutoffs := 0) {
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h)
    votes := Map()
    for cutoff in (cutoffs ? cutoffs : [135, 125, 145]) {
        text := ReadShapes(gray, w, h, cutoff)
        if (text = "")
            continue
        votes[text] := votes.Has(text) ? votes[text] + 1 : 1
        if (votes[text] >= 2)
            return text
    }
    return ""
}

ReadShapes(gray, w, h, cutoff) {
    parts := FindShapes(gray, w, h, cutoff)
    text := "", i := 1
    ; A number starts with a digit: shapes before it too short or too thin for one, or hanging from the box's top edge
    ; (digits start 2 px lower), are specks or the popup's column line under its header
    while (i <= parts.Length && (parts[i].y1 = 0 || parts[i].y2 - parts[i].y1 < 8 || parts[i].x2 - parts[i].x1 <= 2))
        i += 1
    while (i <= parts.Length) {
        p := parts[i]
        if (IsDot(p) && p.y1 = 0) {                 ; the popup header's edge above row 1: decimal points and colons
            i += 1                                  ; sit lower (1:49498 read as 1.:49498)
            continue
        }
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

IsDot(p) => p.x2 - p.x1 <= 4 && p.y2 - p.y1 <= 4

; Groups of touching bright pixels, left to right. x2 and y2 are exclusive. In Pixels.dll (Shapes).
FindShapes(gray, w, h, cutoff) {
    most := w * h // 2 + 1, shapes := Buffer(16 * most), found := []
    Loop DllCall("Pixels\Shapes", "ptr", PicturePack(gray, w, h), "int", cutoff, "ptr", shapes, "int", most, "int") {
        at := (A_Index - 1) * 16
        found.Push({x1: NumGet(shapes, at, "int"), y1: NumGet(shapes, at + 4, "int"), x2: NumGet(shapes, at + 8, "int")
            , y2: NumGet(shapes, at + 12, "int")})
    }
    return found
}

; Shrinks an area to a grid of brightness levels from 0 to 9, row by row. In Pixels.dll (Shrink).
ShrinkShape(gray, w, p, cols, rows) {
    levels := Buffer(cols * rows), grid := [], layout := Buffer(16, 0)   ; the Grid of Glyph.h: cols, rows, levels
    NumPut("int", cols, "int", rows, "ptr", levels.Ptr, layout)
    DllCall("Pixels\Shrink", "ptr", PicturePack(gray, w), "ptr", BoxPack(p), "ptr", layout)
    Loop cols * rows
        grid.Push(NumGet(levels, A_Index - 1, "uchar"))
    return grid
}

; Returns the closest digit, or "" if none is close. bestError: how far it is. In Numbers.dll (MatchDigit, Numbers.c).
MatchDigit(gray, w, p, &bestError := 0) {
    bestError := 0
    digit := DllCall("Numbers\MatchDigit", "ptr", PicturePack(gray, w), "ptr", BoxPack(p), "ptr", DigitTable
        , "int*", &bestError, "int")
    return digit ? Chr(digit) : ""
}

; Two digits that touch at this brightness cut-off: tries every column to cut at and keeps the cut where both halves
; are digits, closest in total. Each half is the bright part on its side of the cut. "" if no cut gives two digits.
; In Numbers.dll (MatchPair, with BrightPart; Numbers.c).
MatchPair(gray, w, p, cutoff) {
    pair := Buffer(6, 0)
    return DllCall("Numbers\MatchPair", "ptr", PicturePack(gray, w), "ptr", BoxPack(p), "int", cutoff, "ptr", DigitTable
        , "ptr", pair, "int") ? StrGet(pair, "UTF-16") : ""
}

; DigitShapes as Numbers.dll reads them (ShapePack): in MatchDigit's order, digit by digit, each digit's shapes in their
; order (split by |).
DigitShapePack() {
    shapes := []
    for digit, grids in DigitShapes
        for grid in StrSplit(grids, "|")
            shapes.Push([digit, grid])
    return ShapePack(shapes)
}

; The Picture of Glyph.h (16 bytes) that the DLLs read: the brightness values in gray (a Buffer), w wide and h high (0
; where only a part is read).
PicturePack(gray, w, h := 0) {
    picture := Buffer(16, 0)
    NumPut("ptr", gray.Ptr, "int", w, "int", h, picture)
    return picture
}

; The Box of Glyph.h (16 bytes) from a box {x1, y1, x2, y2}.
BoxPack(p) {
    packed := Buffer(16)
    NumPut("int", p.x1, "int", p.y1, "int", p.x2, "int", p.y2, packed)
    return packed
}

; One box of the capture as brightness values, resized to its 1080p size.
GrayPixels(frame, box, w, h) {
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
    DllCall("Pixels\Gray", "ptr", bits, "ptr", gray, "int", w * h)       ; (red * 77 + green * 150 + blue * 29) >> 8
    DllCall("SelectObject", "ptr", srcDC, "ptr", oldSrc, "ptr")
    DllCall("SelectObject", "ptr", dstDC, "ptr", oldDst, "ptr")
    DllCall("DeleteObject", "ptr", dib)
    DllCall("DeleteDC", "ptr", srcDC)
    DllCall("DeleteDC", "ptr", dstDC)
    DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
    return gray
}
