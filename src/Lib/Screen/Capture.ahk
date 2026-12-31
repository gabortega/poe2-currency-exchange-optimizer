; Capture.ahk  -  where to read, and the picture of the game window
; Part of the optional screen reader: Reader.ahk in this folder includes it.

#Requires AutoHotkey v2.0

; ================================================================ read positions

; Hand-calibrated boxes for this window size win; otherwise the built-in ones, scaled.
LoadBoxes(cw, ch) {
    boxes := Map()
    for name in BoxNames {
        parts := StrSplit(IniRead(IniPath, cw "x" ch, name, ""), ",")
        if (parts.Length = 4)
            boxes[name] := {x: Integer(parts[1]), y: Integer(parts[2]), w: Integer(parts[3]), h: Integer(parts[4])}
    }
    if (boxes.Count = BoxNames.Length)
        return boxes
    if (Abs(cw / ch - 16 / 9) > 0.01)
        return 0
    k := ch / 1080
    for name, b in RefBoxes
        boxes[name] := {x: Round(b[1] * k), y: Round(b[2] * k), w: Round(b[3] * k), h: Round(b[4] * k)}
    return boxes
}

; The keyboard-and-mouse layout's boxes for this window size: calibrated ones (Key... in the .ini, as Calibrate saves
; them) win; otherwise KeyboardBoxes scaled, or 0 unless it is 16:9.
KeyboardLayoutBoxes(cw, ch) {
    boxes := Map()
    for name in KeyboardBoxes {
        parts := StrSplit(IniRead(IniPath, cw "x" ch, "Key" name, ""), ",")
        if (parts.Length = 4)
            boxes[name] := {x: Integer(parts[1]), y: Integer(parts[2]), w: Integer(parts[3]), h: Integer(parts[4])}
    }
    if (boxes.Count = KeyboardBoxes.Count)
        return boxes
    if (Abs(cw / ch - 16 / 9) > 0.01)
        return 0
    k := ch / 1080, boxes := Map()
    for name, b in KeyboardBoxes
        boxes[name] := {x: Round(b[1] * k), y: Round(b[2] * k), w: Round(b[3] * k), h: Round(b[4] * k)}
    return boxes
}

; The item's picture that goes with a name box (IconOffsets), moved and sized with it, calibrated boxes included, and
; the tier badge in its corner (badge), with k to read it at its 1080p size.
IconBox(nameBox, offset, k) {
    x := nameBox.x + Round(offset[1] * k), y := nameBox.y + Round(offset[2] * k)
    return {x: x, y: y, w: Round(offset[3] * k), h: Round(offset[3] * k), k: k
        , badge: {x: x + Round(offset[4] * k), y: y + Round(offset[5] * k), w: Round(offset[6] * k), h: Round(offset[7] * k)}}
}

; ================================================================ capture

; Screen copy first. If that is black, asks Windows for the game window's own picture.
CaptureGame(hwnd, x, y, w, h) {
    frame := GrabScreen(x, y, w, h)
    if !IsBlack(frame, w, h)
        return frame
    DllCall("DeleteObject", "ptr", frame)
    frame := GrabWindow(hwnd, w, h)
    if !IsBlack(frame, w, h)
        return frame
    DllCall("DeleteObject", "ptr", frame)
    return 0
}

IsBlack(frame, w, h) {
    gray := GrayPixels(frame, {x: 0, y: 0, w: w, h: h}, 64, 36)
    Loop 64 * 36
        if (NumGet(gray, A_Index - 1, "uchar") > 12)
            return false
    return true
}

GrabWindow(hwnd, w, h) {
    screenDC := DllCall("GetDC", "ptr", 0, "ptr")
    memDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    bmp := DllCall("CreateCompatibleBitmap", "ptr", screenDC, "int", w, "int", h, "ptr")
    previous := DllCall("SelectObject", "ptr", memDC, "ptr", bmp, "ptr")
    DllCall("PrintWindow", "ptr", hwnd, "ptr", memDC, "uint", 3)      ; client area, full content
    DllCall("SelectObject", "ptr", memDC, "ptr", previous, "ptr")
    DllCall("DeleteDC", "ptr", memDC)
    DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
    return bmp
}

; Writes the last failed capture next to the script, replacing the previous one.
SaveDebug(frame) {
    lib := DllCall("LoadLibrary", "str", "gdiplus", "ptr")
    input := Buffer(24, 0)
    NumPut("uint", 1, input)
    if DllCall("gdiplus\GdiplusStartup", "ptr*", &token := 0, "ptr", input, "ptr", 0)
        return
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", frame, "ptr", 0, "ptr*", &image := 0)
    pngId := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", pngId)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", image, "wstr", A_ScriptDir "\PoE2-CX-Optimizer-Debug.png", "ptr", pngId, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    DllCall("gdiplus\GdiplusShutdown", "ptr", token)
    DllCall("FreeLibrary", "ptr", lib)
}

; Copies a screen area into a bitmap. The caller deletes it.
GrabScreen(x, y, w, h) {
    screenDC := DllCall("GetDC", "ptr", 0, "ptr")
    memDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    bmp := DllCall("CreateCompatibleBitmap", "ptr", screenDC, "int", w, "int", h, "ptr")
    previous := DllCall("SelectObject", "ptr", memDC, "ptr", bmp, "ptr")
    DllCall("BitBlt", "ptr", memDC, "int", 0, "int", 0, "int", w, "int", h
        , "ptr", screenDC, "int", x, "int", y, "uint", 0x00CC0020)
    DllCall("SelectObject", "ptr", memDC, "ptr", previous, "ptr")
    DllCall("DeleteDC", "ptr", memDC)
    DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
    return bmp
}
