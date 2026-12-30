; IconMatch.ahk  -  names the group of items whose picture is shown beside a name (keyboard-and-mouse layout)
; Part of the optional screen reader: Reader.ahk in this folder includes it.
;
; That layout writes names in Fontin Regular, mixed case, 16 px at 1080p (its own letter shapes, KeyLetterShapes). Its
; picture is the item's icon, the same art as Content\Icon, so the icons are the index: the picture narrows the 728
; items down to the few that share it, and the letters read only have to pick among those (NameFromLetters in
; Names.ahk).

#Requires AutoHotkey v2.0

global IconPack := {grids: Buffer(1), coarse: Buffer(1)}   ; every icon's grid and coarse grid in a row (PackIconGrids)

; The names whose icon looks like the picture in box (within IconGroupGap of the best), [] if none is close enough,
; narrowed by the tier badge (TierFilter) when the box has one (IconBox).
IconGroup(frame, box) {
    StartGdiPlus()
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", frame, "ptr", 0, "ptr*", &image := 0)
    grid := ImageGrid(image, box.x, box.y, box.w, box.h)
    DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    ; Every icon's error in one call (Pixels.dll, IconErrors): the full grids only where the coarse ones can still be close.
    icons := IconGrids(), coarse := CoarseGrid(grid), errors := Buffer(8 * Max(1, icons.Length)), best := MaxIconError
    set := Buffer(48, 0)                            ; the IconSet of Pixels.h
    NumPut("ptr", IconPack.grids.Ptr, "ptr", IconPack.coarse.Ptr, "int", icons.Length, "int", grid.Size, "int", coarse.Size // 2, set)
    NumPut("double", MaxIconError, "double", IconGroupGap, set, 32)
    DllCall("Pixels\IconErrors", "ptr", grid, "ptr", coarse, "ptr", set, "ptr", errors)
    Loop icons.Length
        best := Min(best, NumGet(errors, (A_Index - 1) * 8, "double"))
    group := []
    if (best < MaxIconError)
        Loop icons.Length
            if (NumGet(errors, (A_Index - 1) * 8, "double") <= best + IconGroupGap)
                group.Push(icons[A_Index].name)
    return box.HasOwnProp("badge") ? TierFilter(group, BadgeStrokes(frame, box.badge, box.k)) : group
}

; The white strokes of a tier badge (II, III) in box: columns at least half of whose pixels are brighter than BadgeCut,
; counted in runs. 0 without a badge. On the saved pictures: 2 and 3 on every Greater and Perfect orb of both layouts,
; 0 on every base orb; a gem's level in the controller layout (XVII) gives 1 to 3 too.
BadgeStrokes(frame, box, k) {
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h)
    strokes := 0, inStroke := false
    Loop w {
        x := A_Index - 1, bright := 0
        Loop h
            bright += NumGet(gray, (A_Index - 1) * w + x, "uchar") > BadgeCut
        on := bright * 2 >= h
        strokes += on && !inStroke
        inStroke := on
    }
    return strokes
}

; The names of group that fit the badge: II keeps the Greater ones, III the Perfect ones, none drops a Greater or Perfect
; name whose base item is in the group too (same art: the game would have drawn the badge). Essences, runes and the
; jeweller's orbs have their own art for each tier and no badge; their base isn't in the group, so they stay. Any other
; count (a gem's level), or nothing left, keeps the group as it was.
TierFilter(group, strokes) {
    if (strokes != 0 && strokes != 2 && strokes != 3)
        return group
    tier := strokes = 2 ? "Greater " : strokes = 3 ? "Perfect " : ""
    names := Map()
    for name in group
        names[name] := true
    kept := []
    for name in group {
        prefix := InStr(name, "Greater ") = 1 ? "Greater " : InStr(name, "Perfect ") = 1 ? "Perfect " : ""
        if (tier ? prefix = tier : !(prefix && names.Has(SubStr(name, StrLen(prefix) + 1))))
            kept.Push(name)
    }
    return kept.Length ? kept : group
}

; Every known item with an icon: {name, grid}. Built once, at the first read in this layout (728 icons, 1.1 s), and
; saved in Content\Grids.bin, so later sessions load them instead; again when the item list changes.
IconGrids() {
    static grids := [], count := -1
    if (count = ItemIds.Count)
        return grids
    count := ItemIds.Count, stamp := IconGridStamp()
    if !(grids := LoadIconGrids(IconGridPath(), stamp)).Length
        if (grids := BuildIconGrids()).Length
            SaveIconGrids(IconGridPath(), stamp, grids)
    PackIconGrids(grids)
    return grids
}

; The grids and coarse grids one after the other (IconPack), as IconErrors in Pixels.dll reads them.
PackIconGrids(grids) {
    global IconPack
    size := IconGridSize * IconGridSize * 3, coarseSize := IconCoarseSize * IconCoarseSize * 3 * 2
    IconPack := {grids: Buffer(Max(1, grids.Length * size)), coarse: Buffer(Max(1, grids.Length * coarseSize))}
    for i, icon in grids {
        DllCall("RtlMoveMemory", "ptr", IconPack.grids.Ptr + (i - 1) * size, "ptr", icon.grid, "uptr", size)
        DllCall("RtlMoveMemory", "ptr", IconPack.coarse.Ptr + (i - 1) * coarseSize, "ptr", icon.coarse, "uptr", coarseSize)
    }
}

; Content\Grids.bin, beside the icon folder.
IconGridPath() => RegExReplace(IconFolder, "\\[^\\]*$") "\Grids.bin"

BuildIconGrids() {
    StartGdiPlus()
    grids := []
    for id, name in ItemIds {
        path := IconFolder "\" StrSplit(id, "/")[-1] ".png"
        if (!FileExist(path) || DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", path, "ptr*", &image := 0))
            continue
        DllCall("gdiplus\GdipGetImageWidth", "ptr", image, "uint*", &w := 0)
        DllCall("gdiplus\GdipGetImageHeight", "ptr", image, "uint*", &h := 0)
        grid := ImageGrid(image, 0, 0, w, h)
        grids.Push({name: name, grid: grid, coarse: CoarseGrid(grid)})
        DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    }
    return grids
}

; What the saved grids were made from: the grid code (IconGridVersion), its size, the item list and the icons (Complete.txt
; is rewritten whenever Build-Content.ahk finishes them). Saved grids with another stamp are made again.
IconGridStamp() {
    stamp := IconGridVersion "|" IconGridSize "|" ItemIds.Count
    for path in [ItemsPath, IconFolder "\Complete.txt"]
        stamp .= "|" (FileExist(path) ? FileGetTime(path) : "")
    return stamp
}

; Grids.bin: the length of its text, the text (the stamp, then the names, a line each, UTF-8), then each item's grid
; and coarse grid, one item after the other in the same order. [] when it's missing, damaged or made from something else.
LoadIconGrids(path, stamp) {
    try data := FileRead(path, "RAW")
    catch
        return []
    size := IconGridSize * IconGridSize * 3, coarseSize := IconCoarseSize * IconCoarseSize * 3 * 2
    if (data.Size < 4 || data.Size < 4 + (textLength := NumGet(data, 0, "uint")))
        return []
    names := StrSplit(StrGet(data.Ptr + 4, textLength, "UTF-8"), "`n")
    if (names.RemoveAt(1) !== stamp || data.Size != 4 + textLength + names.Length * (size + coarseSize))
        return []
    grids := []
    for i, name in names {
        at := data.Ptr + 4 + textLength + (i - 1) * (size + coarseSize), grid := Buffer(size), coarse := Buffer(coarseSize)
        DllCall("RtlMoveMemory", "ptr", grid, "ptr", at, "uptr", size)
        DllCall("RtlMoveMemory", "ptr", coarse, "ptr", at + size, "uptr", coarseSize)
        grids.Push({name: name, grid: grid, coarse: coarse})
    }
    return grids
}

SaveIconGrids(path, stamp, grids) {
    text := stamp
    for icon in grids
        text .= "`n" icon.name
    size := IconGridSize * IconGridSize * 3, coarseSize := IconCoarseSize * IconCoarseSize * 3 * 2
    textLength := StrPut(text, "UTF-8") - 1, data := Buffer(4 + textLength + grids.Length * (size + coarseSize))
    NumPut("uint", textLength, data)
    StrPut(text, data.Ptr + 4, "UTF-8")             ; its closing zero is overwritten by the first grid
    for i, icon in grids {
        at := data.Ptr + 4 + textLength + (i - 1) * (size + coarseSize)
        DllCall("RtlMoveMemory", "ptr", at, "ptr", icon.grid, "uptr", size)
        DllCall("RtlMoveMemory", "ptr", at + size, "ptr", icon.coarse, "uptr", coarseSize)
    }
    try {                                           ; a folder that can't be written only costs the next session 1.1 s
        stream := FileOpen(path, "w")
        stream.RawWrite(data), stream.Close()
    }
}

; A part of an image shrunk to IconGridSize x IconGridSize over the name field's dark colour (an icon is transparent
; around the art), as red, green, blue bytes. Smoothed (bicubic), so a picture a pixel off still compares closely. A
; tall or wide icon keeps its shape, centred, as the game draws it in its square slot: stretched, the 212x420 Revered
; Starlit Ore matched unrelated items better than itself.
ImageGrid(image, x, y, w, h) {
    StartGdiPlus()
    size := IconGridSize, fit := size / Max(w, h), fitW := Round(w * fit), fitH := Round(h * fit)
    DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", size, "int", size, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &small := 0)
    DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", small, "ptr*", &graphics := 0)
    DllCall("gdiplus\GdipGraphicsClear", "ptr", graphics, "uint", 0xFF141210)
    DllCall("gdiplus\GdipSetInterpolationMode", "ptr", graphics, "int", 7)       ; high-quality bicubic
    DllCall("gdiplus\GdipDrawImageRectRectI", "ptr", graphics, "ptr", image, "int", (size - fitW) // 2, "int", (size - fitH) // 2, "int", fitW, "int", fitH
        , "int", x, "int", y, "int", w, "int", h, "int", 2, "ptr", 0, "ptr", 0, "ptr", 0)
    DllCall("gdiplus\GdipDeleteGraphics", "ptr", graphics)
    grid := Buffer(size * size * 3)
    Loop size * size {
        DllCall("gdiplus\GdipBitmapGetPixel", "ptr", small, "int", Mod(A_Index - 1, size), "int", (A_Index - 1) // size, "uint*", &color := 0)
        NumPut("uchar", (color >> 16) & 255, "uchar", (color >> 8) & 255, "uchar", color & 255, grid, (A_Index - 1) * 3)
    }
    DllCall("gdiplus\GdipDisposeImage", "ptr", small)
    return grid
}

; A grid summed into IconCoarseSize x IconCoarseSize blocks, per colour (sums of up to 16 x 255, as ushort). The
; difference of two block sums is never more than the differences inside the block, so CoarseError is never more than
; GridError: an icon too far on the coarse grid is too far on the full one, and needs no full comparison. The groups
; are the same as without it, found faster. These three are in Pixels.dll (Coarse, CoarseDifference, Difference).
CoarseGrid(grid) {
    coarse := Buffer(IconCoarseSize * IconCoarseSize * 3 * 2)
    DllCall("Pixels\Coarse", "ptr", grid, "int", IconGridSize, "int", IconCoarseSize, "ptr", coarse)
    return coarse
}

; The lower bound of GridError from two coarse grids, on the same scale (per colour value of the full grid).
CoarseError(a, b) {
    sizes := Buffer(8)                              ; the IconSizes of Pixels.h: the full grid's values, the coarse sums
    NumPut("int", IconGridSize * IconGridSize * 3, "int", a.Size // 2, sizes)
    return DllCall("Pixels\CoarseDifference", "ptr", a, "ptr", b, "ptr", sizes, "double")
}

; The average difference of two grids per colour value, 0 to 255. Stops once it is past limit: most icons are far.
GridError(a, b, limit) => DllCall("Pixels\Difference", "ptr", a, "ptr", b, "int", a.Size, "double", limit, "double")

; GDI+ for the whole run: started once, at the first picture.
StartGdiPlus() {
    static token := 0
    if token
        return
    DllCall("LoadLibrary", "str", "gdiplus", "ptr")
    input := Buffer(24, 0)
    NumPut("uint", 1, input)
    DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", input, "ptr", 0)
}
