; reader_panels.ahk  -  the pictures inside the three diagrams of the screen reader's methods (glyph_reading.py,
; icon_matching.py, name_drawing.py), drawn from one saved picture by the reader's own functions: the I Want side of
; tests\fixtures\exchange\keyboard\whittling-for-chaotic-effectiveness-no-stock.png (Omen of Whittling, whose icon five
; omens share). Writes docs\assets\reader\method-*.png and method-values.json (the reading, the icon errors, the drawing
; scores), which the diagram scripts read for their captions: no number in them is typed by hand.
; Windows only (AutoHotkey, the DLLs, the item list and icons, as the screen tests need); the diagram scripts then run
; anywhere. Run from the repository root, then python docs/diagrams/generate_all.py:
;   "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut docs\diagrams\reader_panels.ahk | more

#Requires AutoHotkey v2.0
#NoTrayIcon
; The app's screen reader with the stand-ins the screen tests use (LoadScreen, KeyboardBoxAt, UseContent).
#Include "%A_LineFile%\..\..\..\tests\Lib\Assert.ahk"
#Include "%A_LineFile%\..\..\..\tests\Lib\ScreenShared.ahk"

global PanelRoot := RegExReplace(A_LineFile, "\\docs\\diagrams\\[^\\]*$"), PanelOut := PanelRoot "\docs\assets\reader"
global Indigo := 0xFF3F51B5, Amber := 0xFFFFB300, PanelBackground := 0xFF141210
picture := "whittling-for-chaotic-effectiveness-no-stock", side := "want", expected := "Omen of Whittling"

UseContent()
frame := LoadScreen(picture, KeyboardScreenFolder), box := KeyboardBoxAt(side)
pictureBox := IconBox(box, IconOffsets["keyboard"], 1)
values := Map("picture", picture ".png", "side", "I Want", "expected", expected)

; ---------------------------------------------------------------- the screen: the name box and the item picture
left := pictureBox.x - 6, top := Min(pictureBox.y, box.y - 6) - 6
right := box.x + box.w + 6, bottom := Max(pictureBox.y + pictureBox.h, box.y + box.h + 4) + 6
screen := ColorPixels(frame, left, top, right - left, bottom - top)
Outline(screen, right - left, box.x - left, box.y - top, box.w, box.h, Indigo)
Outline(screen, right - left, pictureBox.x - left, pictureBox.y - top, pictureBox.w, pictureBox.h, Amber)
SavePng(screen, right - left, bottom - top, "method-screen.png", 3)

; ---------------------------------------------------------------- glyphs: the band, its cut-offs, the characters read
seen := ReadLetters(frame, box, 1, true), values["reading"] := seen.text, values["clear"] := seen.clear
width := KeyboardBoxes["want"][3], height := KeyboardBoxes["want"][4] + 10   ; ReadLetters' band, in place
band := GrayPixels(frame, {x: box.x, y: box.y + Round((box.h - KeyboardBoxes["want"][4]) / 2) - 6, w: width, h: height}, width, height)
SavePng(GrayToArgb(band, width, height), width, height, "method-glyph-band.png", 4)
; Names.c's ReadColumn: a pixel lifted by SCREEN_LIFT (20) counts as ink at each cut-off it passes (75, 135, 195).
levels := Buffer(width * height * 4)
Loop width * height {
    value := NumGet(band, A_Index - 1, "uchar") + 20, passed := (value > 75) + (value > 135) + (value > 195)
    NumPut("uint", [PanelBackground, 0xFF283593, 0xFF7986CB, 0xFFFFFFFF][passed + 1], levels, (A_Index - 1) * 4)
}
SavePng(levels, width, height, "method-glyph-cutoffs.png", 4)
glyphs := KeyboardGlyphTable(), characters := []
Loop Parse, seen.text {
    if (A_LoopField = " " || !glyphs.Has(A_LoopField))
        continue
    g := glyphs[A_LoopField], fileName := "method-glyph-" Ord(A_LoopField) ".png"
    if !FileExist(PanelOut "\" fileName)
        SavePng(GlyphImage(g), g.width, 17, fileName, 6)
    characters.Push(Map("character", A_LoopField, "file", fileName, "advance", g.width))
}
values["characters"] := characters
values["bandWidth"] := width, values["bandHeight"] := height, values["baselineSearch"] := BaselineSearch

; ---------------------------------------------------------------- icons: the picture, its grid, the closest icons
StartGdiPlus()
DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", frame, "ptr", 0, "ptr*", &image := 0)
grid := ImageGrid(image, pictureBox.x, pictureBox.y, pictureBox.w, pictureBox.h)
DllCall("gdiplus\GdipDisposeImage", "ptr", image)
SavePng(ColorPixels(frame, pictureBox.x, pictureBox.y, pictureBox.w, pictureBox.h), pictureBox.w, pictureBox.h, "method-icon-screen.png", 4)
SavePng(GridToArgb(grid), IconGridSize, IconGridSize, "method-icon-grid.png", 10)
; As IconGroup: every icon's error in one call; the group is every icon within IconGroupGap of the best.
icons := IconGrids(), coarse := CoarseGrid(grid), errors := Buffer(8 * icons.Length), set := Buffer(48, 0)
NumPut("ptr", IconPack.grids.Ptr, "ptr", IconPack.coarse.Ptr, "int", icons.Length, "int", grid.Size, "int", coarse.Size // 2, set)
NumPut("double", MaxIconError, "double", IconGroupGap, set, 32)
DllCall("Pixels\IconErrors", "ptr", grid, "ptr", coarse, "ptr", set, "ptr", errors)
ranked := []
Loop icons.Length
    ranked.Push({name: icons[A_Index].name, error: NumGet(errors, (A_Index - 1) * 8, "double"), grid: icons[A_Index].grid})
ranked := SortBy(ranked, "error")
group := IconGroup(frame, pictureBox), closest := []
Loop Min(7, ranked.Length) {
    icon := ranked[A_Index], fileName := "method-icon-candidate-" A_Index ".png"
    SavePng(GridToArgb(icon.grid), IconGridSize, IconGridSize, fileName, 5)
    closest.Push(Map("name", icon.name, "error", Round(icon.error, 1), "file", fileName, "inGroup", InList(group, icon.name)))
}
values["icons"] := icons.Length, values["closest"] := closest, values["group"] := group
values["badgeStrokes"] := BadgeStrokes(frame, pictureBox.badge, 1), values["maxIconError"] := MaxIconError, values["iconGroupGap"] := IconGroupGap, values["gridSize"] := IconGridSize

; ---------------------------------------------------------------- drawings: each name of the group on the band
; As NameByDrawing: the band around the box, every drawing of each group name fitted near where the text starts
; (NameFit), the best name's lead over the next, then its stray ink (StrayInk).
drawings := KeyboardNameDrawings(), grow := KeyboardNameBand, offsets := KeyboardNameOffsets, near := KeyboardTextNear
dband := {x: box.x + grow[1], y: box.y + grow[2], w: box.w + grow[3], h: box.h + grow[4]}
gray := GrayPixels(frame, dband, dband.w, dband.h), bandPack := PicturePack(gray, dband.w, dband.h), match := Buffer(32, 0)
SavePng(GrayToArgb(gray, dband.w, dband.h), dband.w, dband.h, "method-drawing-band.png", 3)
NumPut("ptr", bandPack.Ptr, match, 0)
NumPut("int", offsets[1], "int", offsets[2], "int", offsets[3], "int", offsets[4], match, 16)
text := Buffer(gray.Size), ink := Buffer(16), DllCall("RtlMoveMemory", "ptr", text, "ptr", gray, "uptr", gray.Size)
Loop dband.h {
    row := (A_Index - 1) * dband.w
    Loop Min(dband.w, KeyboardTextStart[2])
        NumPut("uchar", 0, text, row + A_Index - 1)
}
DllCall("Pixels\InkBox", "ptr", PicturePack(text, dband.w, dband.h), "int", KeyboardTextStart[1], "ptr", ink)
if (NumGet(ink, 8, "int") > (textStart := NumGet(ink, 0, "int")))
    NumPut("int", Max(offsets[1], textStart - near[1]), match, 16), NumPut("int", Min(offsets[3], textStart + near[2] + 1), match, 24)
scored := [], placed := Buffer(16, 0)
for name in group {
    best := {score: -9.0}
    for drawing in drawings[name] {
        pack := PicturePack(drawing.gray, drawing.w, drawing.h)
        NumPut("ptr", pack.Ptr, match, 8)
        if ((s := DllCall("Pixels\NameFit", "ptr", match, "ptr", placed, "double")) > best.score)
            best := {score: s, drawing: drawing, pack: pack, x: NumGet(placed, 8, "int"), y: NumGet(placed, 12, "int")}
    }
    best.name := name, scored.Push(best)
}
scored := SortBy(scored, "score", true)
for i, s in scored {
    fileName := "method-drawing-candidate-" i ".png"
    SavePng(GrayToArgb(s.drawing.gray, s.drawing.w, s.drawing.h), s.drawing.w, s.drawing.h, fileName, 3)
    scored[i] := Map("name", s.name, "score", Round(s.score, 3), "file", fileName, "x", s.x, "y", s.y, "pack", s.pack
        , "drawing", s.drawing)
}
winner := scored[1], stray := Buffer(32, 0)
NumPut("ptr", bandPack.Ptr, "ptr", winner["pack"].Ptr, "int", winner["x"], "int", winner["y"], "int", KeyboardStrayCuts[1]
    , "int", KeyboardStrayCuts[2], stray)
patch := DllCall("Pixels\StrayInk", "ptr", stray, "int")
; The winner placed on the band: the screen in grey, the drawing's ink (over the first stray cut-off) in amber.
overlay := GrayToArgb(gray, dband.w, dband.h), d := winner["drawing"]
Loop d.h {
    y := winner["y"] + A_Index - 1, row := A_Index - 1
    Loop d.w {
        x := winner["x"] + A_Index - 1
        if (x >= 0 && y >= 0 && x < dband.w && y < dband.h && NumGet(d.gray, row * d.w + A_Index - 1, "uchar") > KeyboardStrayCuts[1])
            NumPut("uint", Amber, overlay, (y * dband.w + x) * 4)
    }
}
SavePng(overlay, dband.w, dband.h, "method-drawing-placed.png", 3)
for s in scored
    s.Delete("pack"), s.Delete("drawing")
values["drawings"] := scored, values["lead"] := Round(scored[1]["score"] - scored[2]["score"], 3)
values["margin"] := KeyboardNameMargin, values["strayPatch"] := patch, values["strayLimit"] := KeyboardStrayLimit
values["named"] := NameByDrawing(frame, box, group, 1)
values["readName"] := ReadName(frame, box, pictureBox, "I Want", 1080, , , true)
DllCall("DeleteObject", "ptr", frame)

FileOpen(PanelOut "\method-values.json", "w", "UTF-8-RAW").Write(Json(values) "`n")
FileAppend("Read [" values["reading"] "], group of " group.Length ", drawings named [" values["named"] "], ReadName ["
    . values["readName"] "]. Written to " PanelOut "`n", "*")
ExitApp

; ================================================================ helpers

; The keyboard's characters at full size (the first table of KeyboardGlyphs.h): character -> {width, columns}, each
; column three 17-row bit planes, as Names.c reads them.
KeyboardGlyphTable() {
    text := FileRead(PanelRoot "\src\Lib\Screen\KeyboardGlyphs.h", "UTF-8")
    first := InStr(text, "{ //"), second := InStr(text, "{ //", , first + 1)
    block := SubStr(text, first, (second ? second : StrLen(text)) - first), glyphs := Map(), at := 1
    while (at := RegExMatch(block, "\{(\d+), (\d+), \{([^}]*)\}", &m, at)) {
        columns := []
        for value in StrSplit(m[3], ",", " `t`r`n")
            if (value != "")
                columns.Push(Integer(value))
        glyphs[Chr(m[1])] := {width: Integer(m[2]), columns: columns}, at += StrLen(m[0])
    }
    return glyphs
}

; A glyph as a picture: each pixel shaded by how many of its three planes are set (as the band's cut-offs).
GlyphImage(g) {
    pixels := Buffer(g.width * 17 * 4)
    Loop 17 {
        row := A_Index - 1
        Loop g.width {
            column := A_Index <= g.columns.Length ? g.columns[A_Index] : 0, count := 0
            Loop 3
                count += (column >> (row + (A_Index - 1) * 17)) & 1
            NumPut("uint", [PanelBackground, 0xFF283593, 0xFF7986CB, 0xFFFFFFFF][count + 1], pixels, (row * g.width + A_Index - 1) * 4)
        }
    }
    return pixels
}

; The colours of a part of a bitmap, as 32-bit pixels, row by row.
ColorPixels(frame, x, y, w, h) {
    dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr"), src := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
    info := Buffer(40, 0), NumPut("uint", 40, "int", w, "int", -h, "ushort", 1, "ushort", 32, info)
    dib := DllCall("CreateDIBSection", "ptr", dc, "ptr", info, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
    oldDst := DllCall("SelectObject", "ptr", dc, "ptr", dib, "ptr"), oldSrc := DllCall("SelectObject", "ptr", src, "ptr", frame, "ptr")
    DllCall("BitBlt", "ptr", dc, "int", 0, "int", 0, "int", w, "int", h, "ptr", src, "int", x, "int", y, "uint", 0xCC0020)
    pixels := Buffer(w * h * 4), DllCall("RtlMoveMemory", "ptr", pixels, "ptr", bits, "uptr", pixels.Size)
    Loop w * h
        NumPut("uint", NumGet(pixels, (A_Index - 1) * 4, "uint") | 0xFF000000, pixels, (A_Index - 1) * 4)
    DllCall("SelectObject", "ptr", dc, "ptr", oldDst), DllCall("SelectObject", "ptr", src, "ptr", oldSrc)
    DllCall("DeleteObject", "ptr", dib), DllCall("DeleteDC", "ptr", dc), DllCall("DeleteDC", "ptr", src)
    return pixels
}

GrayToArgb(gray, w, h) {
    pixels := Buffer(w * h * 4)
    Loop w * h
        v := NumGet(gray, A_Index - 1, "uchar"), NumPut("uint", 0xFF000000 | (v << 16) | (v << 8) | v, pixels, (A_Index - 1) * 4)
    return pixels
}

GridToArgb(grid) {
    pixels := Buffer(grid.Size // 3 * 4)
    Loop grid.Size // 3
        NumPut("uint", 0xFF000000 | (NumGet(grid, (A_Index - 1) * 3, "uchar") << 16)
            | (NumGet(grid, (A_Index - 1) * 3 + 1, "uchar") << 8) | NumGet(grid, (A_Index - 1) * 3 + 2, "uchar"), pixels, (A_Index - 1) * 4)
    return pixels
}

; A one-pixel frame drawn into 32-bit pixels.
Outline(pixels, stride, x, y, w, h, color) {
    Loop w
        NumPut("uint", color, pixels, (y * stride + x + A_Index - 1) * 4), NumPut("uint", color, pixels, ((y + h - 1) * stride + x + A_Index - 1) * 4)
    Loop h
        NumPut("uint", color, pixels, ((y + A_Index - 1) * stride + x) * 4), NumPut("uint", color, pixels, ((y + A_Index - 1) * stride + x + w - 1) * 4)
}

; 32-bit pixels saved as a PNG in PanelOut, each pixel scale x scale (no smoothing, so the pixels stay visible).
SavePng(pixels, w, h, fileName, scale) {
    big := Buffer(w * scale * h * scale * 4)
    Loop h * scale {
        y := A_Index - 1, row := (y // scale) * w
        Loop w * scale
            NumPut("uint", NumGet(pixels, (row + (A_Index - 1) // scale) * 4, "uint"), big, (y * w * scale + A_Index - 1) * 4)
    }
    StartGdiPlus()
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", w * scale, "int", h * scale, "int", w * scale * 4, "int", 0x26200A
        , "ptr", big, "ptr*", &bitmap := 0)
    encoder := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", encoder)
    status := DllCall("gdiplus\GdipSaveImageToFile", "ptr", bitmap, "wstr", PanelOut "\" fileName, "ptr", encoder, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", bitmap)
    if status
        throw Error(fileName " wasn't saved (GDI+ status " status ")")
}

SortBy(list, key, descending := false) {
    sorted := list.Clone()
    Loop sorted.Length - 1 {                        ; insertion sort: the lists are short
        i := A_Index + 1, item := sorted[i]
        while (i > 1 && (descending ? sorted[i - 1].%key% < item.%key% : sorted[i - 1].%key% > item.%key%))
            sorted[i] := sorted[i - 1], i--
        sorted[i] := item
    }
    return sorted
}

; Maps, arrays, strings and numbers as JSON.
Json(value) {
    if (value is Map) {
        text := ""
        for key, item in value
            text .= (text = "" ? "" : ", ") Json(String(key)) ": " Json(item)
        return "{" text "}"
    }
    if (value is Array) {
        text := ""
        for item in value
            text .= (text = "" ? "" : ", ") Json(item)
        return "[" text "]"
    }
    if (value is Number)
        return String(value)
    return '"' StrReplace(StrReplace(StrReplace(value, "\", "\\"), '"', '\"'), "`n", "\n") '"'
}
