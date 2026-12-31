; Build-KeyNames.ahk  -  draws every item name as each layout of the Currency Exchange shows it, for the screen reader
; to compare whole names with: KeyboardNames.png (the drawings, packed in rows 1024 px wide) and KeyboardNames.txt (x,y,w,h
; of each, then the name) for the keyboard-and-mouse layout (Layouts), GamepadNames.png and GamepadNames.txt for the
; controller layout (GamepadLayouts), here in Content, beside the item list. Run it after a new league has added items
; (the app runs it so, with "league", after updating the item list); the app uses the drawings from its next start,
; or, started by the app, as it opens.
; The game's font, Fontin (a font by Jos Buivenga (exljbris) -> www.exljbris.com), isn't shipped: this asks for its free
; download and draws with it through DirectWrite and Direct2D. Nothing is written unless every name was drawn. Needs
; Items.jsonl (Build-Content.ahk) and the screen reader's Pixels.dll (its ink search and grey levels: Lib\Screen, or
; the exe's folder when compiled). Names with a level are drawn too.
; Exit codes: 0 drawn; 1 cancelled or failed; 2 no Fontin Regular or SmallCaps in the file chosen; 3 no item list.

#Requires AutoHotkey v2.0
#SingleInstance Force

title := "Build key names"
page := "https://www.exljbris.com/fontin.html"
items := A_ScriptDir "\Items.jsonl"
target := A_ScriptDir                                  ; the drawings, beside the item list
dlls := A_IsCompiled ? A_ScriptDir "\.." : A_ScriptDir "\..\Lib\Screen"
try TraySetIcon(A_ScriptDir "\App.ico")          ; same icon as the app

if !FileExist(items)
    Quit("There's no item list yet (" items ").`n`nStart the app once, or run Build-Content, then try again.", 3)
if !DllCall("LoadLibrary", "str", dlls "\Pixels.dll", "ptr")                      ; the screen reader's
    Quit("Pixels.dll, the screen reader's pixel loops, is missing from " dlls ".`n`nBuild it with Build-DLLs.cmd.", 1)
if (A_Args.Length = 2 && A_Args[1] = "glyphs") {
    fontin := OpenFontin(A_Args[2])
    if (!fontin || !(smallCaps := Face(fontin, "Fontin SmallCaps")))
        Quit("The glyph headers need both Fontin Regular and SmallCaps.", 2)
    SaveGlyphs(fontin, KeyboardSizes(), "KeyboardGlyphs", dlls)
    SaveGlyphs(smallCaps, GamepadSizes(), "GamepadGlyphs", dlls)
    ExitApp()
}
answer := MsgBox("The screen reader compares the item names on screen with drawings of them in the game's font, Fontin, "
    . "a font by Jos Buivenga (exljbris). The font isn't included, but it's a free download:`n`n"
    . "1. Yes opens " page ".`n"
    . "2. Under Free download, download PC (OpenType): fontin_pc.zip. The drawings were measured with it; "
    . "the other downloads (TTF, Mac) aren't used.`n"
    . "3. Choose the downloaded zip in the next window. It needn't be unpacked or installed.`n`n"
    . "Open the page now? (No: the zip is already downloaded.)", title, "YesNoCancel Iconi")
if (answer = "Cancel")
    ExitApp(1)
if (answer = "Yes")
    Run(page)
font := FileSelect(1, EnvGet("USERPROFILE") "\Downloads\fontin_pc.zip",
    "Choose the Fontin download (fontin_pc.zip)", "Fontin OpenType (*.zip; *.otf)")
if (font = "")
    ExitApp(1)

try fontin := OpenFontin(font)
catch
    fontin := 0                                         ; not a font file DirectWrite can read
if !fontin
    Quit("There's no Fontin Regular in " font ".`n`nChoose the zip of the PC (OpenType) download, fontin_pc.zip.", 2)
if !(smallCaps := Face(fontin, "Fontin SmallCaps"))          ; the controller layout's names
    Quit("There's no Fontin SmallCaps in " font ".`n`nChoose the zip of the PC (OpenType) download, fontin_pc.zip.", 2)
names := ItemNames(items)
if !names.Length
    Quit("There are no item names in " items ".`n`nRun Build-Content, then try again.", 3)
progress := Gui("+AlwaysOnTop -MinimizeBox -SysMenu", title)
progress.AddText("w320", "Drawing the item names in Fontin...`nThis takes a few seconds.")
progress.Show()
try {
    drawings := [], gamepad := []
    for name in names {
        for drawing in Layouts(fontin, name)
            drawing.name := name, drawings.Push(drawing)
        for drawing in GamepadLayouts(smallCaps, name)
            drawing.name := name, gamepad.Push(drawing)
        if !Mod(A_Index, 20)
            Sleep(-1)                                   ; keeps the window answering
    }
    pictureHeight := SaveDrawings(drawings, target, "KeyboardNames", "the keyboard-and-mouse layout", "Fontin Regular")
    gamepadHeight := SaveDrawings(gamepad, target, "GamepadNames", "the controller layout", "Fontin SmallCaps")
} catch as problem {
    progress.Destroy()
    Quit("The item names couldn't be drawn or saved in " target ".`n`n" problem.Message, 1)
}
progress.Destroy()
MsgBox(names.Length " names, " drawings.Length " drawings, picture 1024 x " pictureHeight
    . "`nController layout: " gamepad.Length " drawings, picture 1024 x " gamepadHeight
    . "`n`nThe app uses them " (A_Args.Length && A_Args[1] = "league" ? "as it opens." : "from its next start."), title, "Iconi")
ExitApp(0)

Quit(message, code) {
    MsgBox(message, title, "Iconx")
    ExitApp(code)
}

; The item names of Items.jsonl, levels included, each once, read as UTF-8 (accents kept: Test_KeyboardDrawingAccents).
ItemNames(path) {
    list := ""
    Loop Parse FileRead(path, "UTF-8"), "`n", "`r"
        if RegExMatch(A_LoopField, '"name"\s*:\s*"((?:[^"\\]|\\.)+)"', &m)
            list .= StrReplace(m[1], '\"', '"') "`n"
    return list = "" ? [] : StrSplit(Sort(RTrim(list, "`n"), "C U"), "`n")
}

; ================================================================ Fontin, through DirectWrite

; Fontin Regular from the OpenType download: its zip (unpacked to a temporary folder, kept until the program ends:
; DirectWrite reads the files as it draws), an .otf file or a folder; .otf files only, the layout was measured with
; them. They go in a font set of their own (nothing is installed); the face is Face's. 0 without one.
OpenFontin(path) {
    static loaded := (DllCall("LoadLibrary", "str", "dwrite", "ptr"), DllCall("LoadLibrary", "str", "d2d1", "ptr"))
    folder := path
    if (path ~= "i)\.zip$") {
        folder := A_Temp "\Fontin-" A_TickCount
        DirCreate(folder), OnExit((*) => (DirExist(folder) && DirDelete(folder, 1), 0))
        shell := ComObject("Shell.Application")
        shell.Namespace(folder).CopyHere(shell.Namespace(path).Items, 4 | 16 | 1024)   ; no progress, yes to all, no UI
    }
    files := []
    if !InStr(FileExist(folder), "D")
        (path ~= "i)\.otf$") && files.Push(path)
    else
        Loop Files folder "\*.otf", "R"
            files.Push(A_LoopFileFullPath)
    DllCall("dwrite\DWriteCreateFactory", "int", 1, "ptr", Guid("{958DB99A-BE2A-4F09-AF7D-65189803D1D3}")
        , "ptr*", &factory := 0, "hresult")                                             ; isolated, IDWriteFactory5
    ComCall(43, factory, "ptr*", &builder := 0)                                         ; CreateFontSetBuilder (1)
    for file in files {
        try {
            ComCall(7, factory, "wstr", file, "ptr", 0, "ptr*", &fontFile := 0)        ; CreateFontFileReference
            ComCall(7, builder, "ptr", fontFile)                                        ; AddFontFile
            ObjRelease(fontFile)
        }
    }
    ComCall(6, builder, "ptr*", &set := 0), ObjRelease(builder)                         ; CreateFontSet
    ComCall(37, factory, "ptr", set, "ptr*", &collection := 0), ObjRelease(set)        ; CreateFontCollectionFromFontSet
    return Face({factory: factory, collection: collection, canvas: Canvas(factory)}, "Fontin")
}

; From fontin's font set, the face of family taken: upright, lighter than SemiBold (Fontin Regular and SmallCaps say
; Medium, 500), not simulated; with its own advances. 0 without one.
Face(fontin, family) {
    ComCall(5, fontin.collection, "wstr", family, "uint*", &index := 0, "int*", &found := 0)   ; FindFamilyName
    if !found
        return 0
    ComCall(4, fontin.collection, "uint", index, "ptr*", &fontFamily := 0)             ; GetFontFamily
    ComCall(7, fontFamily, "uint", 400, "uint", 5, "uint", 0, "ptr*", &face := 0)      ; GetFirstMatchingFont: normal
    weight := ComCall(4, face, "uint"), style := ComCall(6, face, "uint"), simulated := ComCall(10, face, "uint")
    ObjRelease(face), ObjRelease(fontFamily)
    if (weight >= 600 || style || simulated)
        return 0
    return {factory: fontin.factory, collection: fontin.collection, canvas: fontin.canvas, family: family, weight: weight
        , advances: Map()}
}

; The surface every name is drawn on: a WIC bitmap and its Direct2D target, white on black, scale times the 1080p size
; across and samples times down (width x height at 1080p: the widest name is 251 + 16). The anti-aliasing is done by
; hand (Draw): drawn without any (outline rendering, no grid fitting, aliased), averaged down, grey = 255 x coverage ^
; 0.6. The game smooths up and down as well as across, and leaves the faint rows above and below a line dark, as fewer
; samples up and down than across do.
Canvas(factory) {
    static width := 288, height := 72, scale := 6, samples := 4
    DllCall("d2d1\D2D1CreateFactory", "int", 0, "ptr", Guid("{06152247-6f50-465a-9245-118bfd3b6007}"), "ptr", 0
        , "ptr*", &d2d := 0, "hresult")
    wic := ComObject("{CACAF262-9370-4615-A13B-9F5539DA4C0A}", "{ec5ec8a9-c395-4314-9c77-54d7a935ff70}")
    ComCall(17, wic, "uint", width * scale, "uint", height * samples, "ptr", Guid("{6fddc324-4e03-4bfe-b185-3d77768dc910}")
        , "int", 2, "ptr*", &bitmap := 0)                                                ; CreateBitmap, 32bppPBGRA
    properties := Buffer(28, 0)                                                          ; software, BGRA premultiplied
    NumPut("int", 1, "uint", 87, "uint", 1, "float", 96, "float", 96, properties)
    ComCall(13, d2d, "ptr", bitmap, "ptr", properties, "ptr*", &target := 0)           ; CreateWicBitmapRenderTarget
    white := Buffer(16), NumPut("float", 1, "float", 1, "float", 1, "float", 1, white)
    ComCall(8, target, "ptr", white, "ptr", 0, "ptr*", &brush := 0)                    ; CreateSolidColorBrush
    ComCall(32, target, "int", 1, "int"), ComCall(34, target, "int", 3, "int")          ; SetAntialiasMode, SetTextAntialiasMode: aliased
    ComCall(29, factory, "float", 1, "float", 0, "float", 0, "float", 0, "int", 0, "int", 6, "int", 1, "ptr*", &params := 0)
    ComCall(36, target, "ptr", params, "int"), ObjRelease(params)                       ; outline rendering, no grid fitting
    squeeze := Buffer(24, 0), NumPut("float", 1, "float", 0, "float", 0, "float", samples / scale, squeeze)
    ComCall(30, target, "ptr", squeeze, "int")                                          ; SetTransform: drawn at scale, kept samples high
    black := Buffer(16, 0), NumPut("float", 1, black, 12)
    return {wic: wic, d2d: d2d, bitmap: bitmap, target: target, brush: brush, black: black, width: width, height: height
        , scale: scale}
}

; A name drawn white on black at size, wrapped to wrap (0: as it is, its lines split at `n), each line centred on the
; widest when centred (Floor), cropped to its ink and 2 pixels around: {w, h, rows}, rows its 32-bit pixels. Each
; character is a layout of its own, at whole-pixel steps (rounded advances, as for the line breaks), its outline at its
; fractional bearing, as the game draws them: no kerning or ligatures.
Draw(fontin, name, size, wrap, centred := false, glyph := false) {
    static ink := 40, spacing := 1.155, exponent := 0.6, levels := 0
    if !levels {                                        ; coverage -> the 32-bit grey pixel saved
        levels := Buffer(1024)
        Loop 256
            NumPut("uint", 0xFF000000 | Round(255 * ((A_Index - 1) / 255) ** exponent) * 0x010101, levels, (A_Index - 1) * 4)
    }
    canvas := fontin.canvas, scale := canvas.scale, gap := Round(size * spacing)
    lines := StrSplit(wrap ? Wrapped(fontin, name, size, wrap) : name, "`n"), w := 0
    for line in lines
        w := Max(w, LineWidth(fontin, line, size) + 16)
    h := lines.Length * gap + 8, widest := w - 16
    if (w > canvas.width || h > canvas.height)
        throw Error('"' name '" is too big to draw')
    ComCall(15, fontin.factory, "wstr", fontin.family, "ptr", fontin.collection, "uint", fontin.weight, "uint", 0, "uint", 5
        , "float", size * scale, "wstr", "en-us", "ptr*", &format := 0)                 ; CreateTextFormat
    ; The first baseline on a whole pixel, the next lines round(size x 1.155) below, as the game puts them at every size.
    ComCall(10, format, "int", 1, "float", size * spacing * scale, "float", Round(size * spacing * 0.8) * scale)
    ComCall(48, canvas.target, "int")                                                    ; BeginDraw
    ComCall(47, canvas.target, "ptr", canvas.black, "int")                               ; Clear
    origin := Buffer(8)
    for index, line in lines {
        x := centred ? Floor((widest - LineWidth(fontin, line, size)) / 2) : 0
        Loop Parse line {
            if (A_LoopField != " ") {
                ComCall(18, fontin.factory, "wstr", A_LoopField, "uint", 1, "ptr", format, "float", 40000, "float", 10000
                    , "ptr*", &layout := 0)                                              ; CreateTextLayout
                NumPut("float", (4 + x) * scale, "float", (4 + (index - 1) * gap) * scale, origin)
                ComCall(28, canvas.target, "int64", NumGet(origin, "int64"), "ptr", layout, "ptr", canvas.brush, "int", 0
                    , "int"), ObjRelease(layout)                                         ; DrawTextLayout
            }
            x += Round(Advance(fontin, A_LoopField, size))
        }
    }
    ComCall(49, canvas.target, "ptr", 0, "ptr", 0), ObjRelease(format)                  ; EndDraw
    ComCall(11, canvas.wic, "ptr*", &scaler := 0)                                       ; CreateBitmapScaler
    ComCall(8, scaler, "ptr", canvas.bitmap, "uint", canvas.width, "uint", canvas.height, "int", 3)   ; Fant: the average
    rect := Buffer(16), NumPut("int", 0, "int", 0, "int", w, "int", h, rect)
    raw := Buffer(w * h * 4), ComCall(7, scaler, "ptr", rect, "uint", w * 4, "uint", w * h * 4, "ptr", raw)
    ObjRelease(scaler)
    if glyph
        return GlyphColumns(raw, w, widest, 4 + Round(size * spacing * 0.8), levels)
    box := InkBox(raw, w, h, ink)
    x1 := Max(0, box.x1 - 2), y1 := Max(0, box.y1 - 2), x2 := Min(w - 1, box.x2 + 1), y2 := Min(h - 1, box.y2 + 1)
    return {w: x2 - x1 + 1, h: y2 - y1 + 1, rows: GrayLevels(raw, w, {x1: x1, y1: y1, x2: x2 + 1, y2: y2 + 1}, levels)}
}

; The pixels saved for a drawing: raw (w pixels a row, 32-bit) cropped to box (x2 and y2 exclusive), each coverage
; through levels (256 32-bit pixels), in C (Pixels.dll).
GrayLevels(raw, w, box, levels) {
    rows := Buffer((box.x2 - box.x1) * (box.y2 - box.y1) * 4), map := Buffer(48, 0)   ; LevelMap
    NumPut("ptr", raw.Ptr, "int", w, "int", box.x1, "int", box.y1, "int", box.x2, "int", box.y2, map)
    NumPut("ptr", levels.Ptr, "ptr", rows.Ptr, map, 32)
    DllCall("Pixels\GrayLevels", "ptr", map)
    return rows
}

; The box around the pixels of raw (w x h, 32-bit) brighter than cutoff, x2 and y2 exclusive, in C (Pixels.dll): Gray
; first, which for the grey text, red = green = blue, gives the level itself.
InkBox(raw, w, h, cutoff) {
    gray := Buffer(w * h), DllCall("Pixels\Gray", "ptr", raw, "ptr", gray, "int", w * h)
    picture := Buffer(16), NumPut("ptr", gray.Ptr, "int", w, "int", h, picture), box := Buffer(16)
    DllCall("Pixels\InkBox", "ptr", picture, "int", cutoff, "ptr", box)
    return {x1: NumGet(box, 0, "int"), y1: NumGet(box, 4, "int"), x2: NumGet(box, 8, "int"), y2: NumGet(box, 12, "int")}
}

; name with the game's line breaks: a word goes to the next line when the line's width would reach wrap, the width
; being the sum of each character's advance rounded to a whole pixel. Derived from the saved pictures: on all 596
; clearly split sides a rounded total of 167 fits and 168 doesn't.
Wrapped(fontin, name, size, wrap) {
    text := "", line := ""
    for word in StrSplit(name, " ")
        if (line != "" && LineWidth(fontin, line " " word, size) >= wrap)
            text .= line "`n", line := word
        else
            line .= (line = "" ? "" : " ") word
    return text line
}

LineWidth(fontin, text, size) {
    total := 0
    Loop Parse text
        total += Round(Advance(fontin, A_LoopField, size))
    return total
}

; One character's advance at size, fractional, a space's included (widthIncludingTrailingWhitespace).
Advance(fontin, character, size) {
    key := character "|" size
    if !fontin.advances.Has(key) {
        ComCall(15, fontin.factory, "wstr", fontin.family, "ptr", fontin.collection, "uint", fontin.weight, "uint", 0
            , "uint", 5, "float", size, "wstr", "en-us", "ptr*", &format := 0)
        ComCall(18, fontin.factory, "wstr", character, "uint", 1, "ptr", format, "float", 4000, "float", 1000
            , "ptr*", &layout := 0)
        metrics := Buffer(36), ComCall(60, layout, "ptr", metrics), ObjRelease(layout), ObjRelease(format)
        fontin.advances[key] := NumGet(metrics, 12, "float")
    }
    return fontin.advances[key]
}

; Build-time only: each column holds 17 rows at three brightness cut-offs, aligned at the baseline.
; Include spaces and digits so the reader can follow the pen without a list of words.
SaveGlyphs(fontin, sizes, table, folder) {
    text := "// Generated by Build-KeyNames.ahk glyphs from " fontin.family ". See Names.c.`n"
        . "static const FontGlyph " table "[][73] = {`n"
    for size in sizes {
        text .= "    { // " Format("{:.2f}", size) " px`n"
        Loop Parse " ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789()-':íóáéú" {
            character := A_LoopField, width := Round(Advance(fontin, character, size))
            if (width < 3 || width > 18)
                throw Error("Unexpected glyph width",, character)
            columns := character = " " ? "0" : Draw(fontin, character, size, 0, false, true)
            text .= "        {" Ord(character) ", " width ", {" columns (InStr(columns, "`n") ? ",},}," : "}},")
                . " // " (character = " " ? "space" : Ord(character) > 127 ? Format("U+{:04X}", Ord(character)) : character) "`n"
        }
        text .= "    },`n"
    }
    FileOpen(folder "\" table ".h", "w", "UTF-8-RAW").Write(text "};`n")
}

GlyphColumns(raw, stride, width, baseline, levels) {
    columns := ""
    Loop width {
        x := 4 + A_Index - 1, column := 0
        Loop 17 {
            row := A_Index - 1, y := baseline - 13 + row
            if (y < 0)
                continue
            value := NumGet(levels, NumGet(raw, (y * stride + x) * 4, "uchar") * 4, "uchar")
            for cutoff in [75, 135, 195]
                if (value > cutoff)
                    column |= 1 << (row + (A_Index - 1) * 17)
        }
        columns .= (x = 4 ? "" : Mod(x - 4, 5) ? ", " : ",`n            ") Format("0x{:X}", column)
    }
    return columns
}

GamepadSizes() => [19.25, 18.375, 17.5, 16.5, 15.75, 14.75]
KeyboardSizes() => [16.6, 15.7, 14.8, 13.92, 13.0, 12.1]

; The drawing of a name, in the game's layout, wrapped where a line would reach 168. Its size follows from its one-line
; width at full size, 16.6 (rounded advances, as for the line breaks): up to each of widths, the size beside it in
; sizes; wider than the last, 12.1. Measured on the 71 names over 200 wide in the saved keyboard pictures and the
; screenshots of 30 December, each name's size by its best fit: the bands don't overlap (251 and 252, 262 and 270, 280
; and 281, 299 and 309, 315 and 334: the widths halfway, rounded down; no one limit on the width at each size, rounded
; or not, explains them). Each size lies in the runs of sizes drawn alike that fit its names best: 13.92 for 13.91 to
; 13.94 (Hedgewitch Assandra's Rune of Wisdom and the three others of its band), 12.1 the best of Against the
; Darkness's 12.09 to 12.40 on its 10 sides; no even step gives both.
Layouts(fontin, name) {
    static widths := [251, 266, 280, 304, 324], sizes := KeyboardSizes(), wrapWidth := 168
    full := LineWidth(fontin, name, sizes[1]), size := sizes[-1]
    for limit in widths
        if (full <= limit) {
            size := sizes[A_Index]
            break
        }
    return [Draw(fontin, name, size, wrapWidth)]
}

; The drawing of a name as the controller layout shows it, in Fontin SmallCaps, every line centred. Its size follows
; from its one-line width at full size, 19.25 (fractional advances): up to each of widths, the size beside it in sizes;
; wider than the last, 14.75, broken where a line would pass 263. The sizes are set by the letters whose rounded advance
; changes between neighbouring sizes: M, Q and Y move at 18.375, not 18.25 (Thane Myrk's, Quipolatl's), U stays at 14.75,
; not 14.875 (Uromoti's); nothing measured tells 16.5 from 16.625 (H and N, in no name of that band).
; Measured on the 126 one-line names over 240 wide in the saved controller pictures and the screenshots of 30 December,
; each name's size by its best fit: every one sits in its band, the widest of a band narrower than the narrowest of the
; next (263.96 and 265.34, 272.3 and 273.2, 287.4 and 289.3, 298.4 and 301.1, 321.1 and 323.6, 338.9 and 355.5: the
; widths halfway). No one limit on the width at each size explains them. Lines round(size x 1.155) apart.
GamepadLayouts(fontin, name) {
    static widths := [264.6, 272.8, 288.4, 299.8, 322.4, 347.2], sizes := GamepadSizes()
    static wrapWidth := 263
    full := 0, size := sizes[-1]
    Loop Parse name
        full += Advance(fontin, A_LoopField, sizes[1])
    for limit in widths
        if (full <= limit) {
            size := sizes[A_Index]
            break
        }
    text := "", line := "", wrap := full > widths[-1]
    for word in StrSplit(name, " ")
        if (wrap && line != "" && LineWidth(fontin, line " " word, size) > wrapWidth)
            text .= line "`n", line := word
        else
            line .= (line = "" ? "" : " ") word
    return [Draw(fontin, text line, size, 0, true)]
}

; Shelf packing, left to right, a new row when the next drawing doesn't fit; base.png (GDI+) and base.txt, whose header
; says which layout and face they are.
SaveDrawings(drawings, folder, base, layout, face) {
    static width := 1024
    x := 0, y := 0, rowHeight := 0
    for drawing in drawings {
        if (x + drawing.w > width)
            x := 0, y += rowHeight, rowHeight := 0
        drawing.x := x, drawing.y := y, x += drawing.w, rowHeight := Max(rowHeight, drawing.h)
    }
    height := y + rowHeight, picture := Buffer(width * height * 4, 0)
    index := "; " base ".png: item names drawn as " layout " shows them (Content\Build-KeyNames.ahk),`n"
        . "; in " face ": a font by Jos Buivenga (exljbris) -> www.exljbris.com.`n"
        . "; One line a drawing: x,y,w,h in the picture, then the name.`n"
    for drawing in drawings {
        Loop drawing.h
            DllCall("RtlMoveMemory", "ptr", picture.Ptr + ((drawing.y + A_Index - 1) * width + drawing.x) * 4
                , "ptr", drawing.rows.Ptr + (A_Index - 1) * drawing.w * 4, "uptr", drawing.w * 4)
        index .= drawing.x "," drawing.y "," drawing.w "," drawing.h "`t" drawing.name "`n"
    }
    DllCall("LoadLibrary", "str", "gdiplus", "ptr")
    startup := Buffer(24, 0), NumPut("uint", 1, startup)
    DllCall("gdiplus\GdiplusStartup", "ptr*", &token := 0, "ptr", startup, "ptr", 0)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", width, "int", height, "int", width * 4, "int", 0x22009
        , "ptr", picture, "ptr*", &image := 0)                                           ; 32bppRGB
    DllCall("gdiplus\GdipCloneBitmapAreaI", "int", 0, "int", 0, "int", width, "int", height, "int", 0x21808
        , "ptr", image, "ptr*", &opaque := 0)           ; 24bppRGB: saved without alpha, the gaps black
    status := DllCall("gdiplus\GdipSaveImageToFile", "ptr", opaque, "wstr", folder "\" base ".png"
        , "ptr", Guid("{557CF406-1A04-11D3-9A73-0000F81EF32E}"), "ptr", 0)               ; the PNG encoder
    DllCall("gdiplus\GdipDisposeImage", "ptr", opaque), DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    DllCall("gdiplus\GdiplusShutdown", "ptr", token)
    if status
        throw Error(base ".png wasn't saved (GDI+ status " status ")")
    handle := FileOpen(folder "\" base ".txt", "w", "UTF-8-RAW"), handle.Write(index), handle.Close()
    return height
}

Guid(text) {
    guid := Buffer(16), DllCall("ole32\CLSIDFromString", "wstr", text, "ptr", guid, "hresult")
    return guid
}
