; Icons.ahk  -  item pictures in the lists and tables of PoE2-CX-Optimizer.ahk
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib" folder, its local library.
;
; The pictures are the PNG files in Content\Icon, put there by Content\Build-Content.ahk.
; They are loaded when first needed and scaled to IconSize. RequireContent makes sure
; they and Items.jsonl are there before the window opens.
;
; Called by the UI files: ComboStyle, IconCombo, IconTable, ItemIcon, Named, RichText, SetRich, Tell.
; Called by the main script: RequireContent.

#Requires AutoHotkey v2.0

global IconFolder := A_ScriptDir "\Content\Icon"
global UseIcons   := FileExist(IconFolder "\*.png") != ""
global IconSize   := Round(20 * A_ScreenDPI / 96)   ; pixels, follows the Windows scaling
global IconCombos := Map()                          ; lists drawn here, by window handle
global RichTexts  := Map()                          ; text lines with pictures drawn here, by window handle

; ---- download

; The app needs Items.jsonl and the pictures. If either is missing, this has them built
; before the window opens, and closes the app if the user cancels. After a new league has
; started it offers to update both, and the reader's name drawings (Build-KeyNames), which the user may skip.
RequireContent() {
    global UseIcons
    title := "PoE2 CX Optimizer"
    ; Compiled, the app ships Build-Content.exe: A_AhkPath is empty where AutoHotkey isn't installed.
    name := "Content\Build-Content" (A_IsCompiled ? ".exe" : ".ahk"), tool := A_ScriptDir "\" name
    usable := FileExist(tool) && (A_IsCompiled || A_AhkPath != "")
    command := A_IsCompiled ? '"' tool '"' : '"' A_AhkPath '" "' tool '"'
    drawer := StrReplace(name, "Build-Content", "Build-KeyNames"), drawing := Reader && usable && FileExist(A_ScriptDir "\" drawer)
    league := NewLeague()
    if (league != "" && SubStr(IniRead(IniPath, "Content", "LeagueSeen", ""), 16) != league)
        IniWrite(A_Now " " league, IniPath, "Content", "LeagueSeen")   ; an item list older than this: ItemsBehindLeague
    if (league != "" && FileExist(ItemsPath) && usable) {
        if (MsgBox("A new league has started: " league ". It may bring new items.`n`n"
            . "Update the item list and icons" (drawing ? ", then the screen reader's name drawings" : "") " now? About 4 MB, plus the icons of new items, from poe2db.tw and repoe-fork.github.io"
            . (drawing ? "; the drawings ask for the free Fontin font download." : ".") "`n`n"
            . (Reader ? "Until the item list is updated, the screen reader reads item names in the keyboard-and-mouse layout by their letters only.`n`n" : "")
            . "You can also do it later by double-clicking " name (drawing ? ", then " drawer : "") ".", title, "YesNo Iconi") = "Yes") {
            try code := RunWait(command " league")
            catch
                code := 1
            LoadItems()                             ; the item list may be new even if the icons failed
            if code
                MsgBox("The update did not finish. The app asks again at the next start.", title, "Icon!")
            else {
                MarkLeague(league)
                if drawing                          ; asks for Fontin itself; cancelled, new items are read by their letters
                    try RunWait(StrReplace(command, "Build-Content", "Build-KeyNames") " league")
            }
        } else
            MarkLeague(league)                      ; asked once per league
    }
    if (FileExist(ItemsPath) && !IconsMissing())
        return
    if !usable {
        MsgBox("The item list or icons are missing, and so is " name ", which downloads them. Extract the full zip again.", title, "Iconx")
        ExitApp()
    }
    if (MsgBox("This app needs " (FileExist(ItemsPath) ? "the item icons" : "the item list and icons") ", and some or all are missing. Press OK to download them.`n`n"
        . "At most 18 MB, from poe2db.tw and repoe-fork.github.io. It can take a few minutes. The app opens when it is done."
        , title, "OKCancel Iconi") != "OK")
        ExitApp()
    Loop {
        hadItems := FileExist(ItemsPath)
        try RunWait(command " auto")
        if (!hadItems && FileExist(ItemsPath))
            LoadItems()
        if (FileExist(ItemsPath) && !IconsMissing())
            break
        if (MsgBox("The download did not finish. Check your internet connection and try again.`n`n"
            . "What was already downloaded is kept. Cancel closes the app.", title, "RetryCancel Icon!") != "Retry")
            ExitApp()
    }
    UseIcons := true
}

; True if an item has no picture, unless the download was completed for this item list:
; then the site has none for it.
IconsMissing() {
    try
        if (Trim(FileRead(IconFolder "\Complete.txt"), " `r`n") = ItemIds.Count)
            return false
    for id, unused in ItemIds
        if !FileExist(IconFolder "\" StrSplit(id, "/")[-1] ".png")
            return true
    return false
}

; ---- pictures

; Picture of an item, 0 if there is none. Each is loaded once and then kept.
ItemIcon(name) {
    static loaded := Map(), files := 0
    if !UseIcons
        return 0
    if loaded.Has(name)
        return loaded[name]
    if !files {
        files := Map()
        for id, item in ItemIds
            files[item] := IconFolder "\" StrSplit(id, "/")[-1] ".png"
    }
    loaded[name] := files.Has(name) && FileExist(files[name]) ? ScaledIcon(files[name]) : 0
    return loaded[name]
}

; Loads a PNG, shrinks it to IconSize and keeps its proportions and transparency.
ScaledIcon(file) {
    static token := 0
    if !token {
        DllCall("LoadLibrary", "str", "gdiplus")
        start := Buffer(24, 0), NumPut("uint", 1, start)
        DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", start, "ptr", 0)
    }
    picture := 0, canvas := 0, pen := 0, handle := 0, w := 0, h := 0
    if DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", file, "ptr*", &picture)
        return 0
    DllCall("gdiplus\GdipGetImageWidth", "ptr", picture, "uint*", &w)
    DllCall("gdiplus\GdipGetImageHeight", "ptr", picture, "uint*", &h)
    if (w && h) {
        scale := IconSize / Max(w, h)
        newW := Max(1, Round(w * scale)), newH := Max(1, Round(h * scale))
        DllCall("gdiplus\GdipCreateBitmapFromScan0", "int", IconSize, "int", IconSize, "int", 0, "int", 0x26200A, "ptr", 0, "ptr*", &canvas)
        DllCall("gdiplus\GdipGetImageGraphicsContext", "ptr", canvas, "ptr*", &pen)
        DllCall("gdiplus\GdipSetInterpolationMode", "ptr", pen, "int", 7)   ; smooth
        DllCall("gdiplus\GdipSetPixelOffsetMode", "ptr", pen, "int", 2)
        DllCall("gdiplus\GdipDrawImageRectI", "ptr", pen, "ptr", picture
            , "int", (IconSize - newW) // 2, "int", (IconSize - newH) // 2, "int", newW, "int", newH)
        DllCall("gdiplus\GdipCreateHICONFromBitmap", "ptr", canvas, "ptr*", &handle)
        DllCall("gdiplus\GdipDeleteGraphics", "ptr", pen)
        DllCall("gdiplus\GdipDisposeImage", "ptr", canvas)
    }
    DllCall("gdiplus\GdipDisposeImage", "ptr", picture)
    return handle
}

; ---- drop-down lists

; Option for AddDropDownList and AddComboBox: the script draws the lines itself.
ComboStyle() => UseIcons ? " +0x210" : ""

; Draws a list with pictures. nameAt gives the full item name of a line; colors are BGR.
IconCombo(ctrl, nameAt, back, ink) {
    if !UseIcons
        return
    if !IconCombos.Count
        OnMessage(0x2B, DrawComboLine)              ; WM_DRAWITEM
    IconCombos[ctrl.Hwnd] := {nameAt: nameAt, back: back, ink: ink}
    Tell(ctrl.Hwnd, 0x153, -1, IconSize)          ; CB_SETITEMHEIGHT: the closed list
    Tell(ctrl.Hwnd, 0x153, 0, IconSize + 4)       ; and the lines in the open one
    Tell(ctrl.Hwnd, 0x1701, 15, 0)                ; CB_SETMINVISIBLE: lines shown when open
}

DrawComboLine(wParam, lParam, msg, hwnd) {
    Critical
    at := A_PtrSize = 8 ? 24 : 20                   ; where the handles start
    ctrlHwnd := NumGet(lParam, at, "ptr")
    if (NumGet(lParam, 0, "uint") != 3 || !IconCombos.Has(ctrlHwnd))
        return                                      ; not one of these lists
    look := IconCombos[ctrlHwnd]
    line := NumGet(lParam, 8, "int"), state := NumGet(lParam, 16, "uint")
    dc := NumGet(lParam, at + A_PtrSize, "ptr"), box := at + 2 * A_PtrSize
    left := NumGet(lParam, box, "int"), top := NumGet(lParam, box + 4, "int")
    right := NumGet(lParam, box + 8, "int"), bottom := NumGet(lParam, box + 12, "int")
    FillBox(dc, left, top, right, bottom, state & 1 ? 0x7A5033 : look.back)
    if (line >= 0) {
        length := Tell(ctrlHwnd, 0x149, line, 0)       ; CB_GETLBTEXTLEN
        text := ""
        if (length > 0 && length < 1000) {
            content := Buffer((length + 1) * 2, 0)
            Tell(ctrlHwnd, 0x148, line, content.Ptr)   ; CB_GETLBTEXT
            text := StrGet(content, "UTF-16")
        }
        SetInk(dc, state & 4 ? 0x808080 : state & 1 ? 0xFFFFFF : look.ink)
        x := left + 4
        DrawPicture(dc, look.nameAt.Call(line + 1, text), &x, right, top, bottom)
        DrawPiece(dc, text, &x, right, top, bottom)
    }
    return true
}

; ---- tables

; Draws a table with pictures. namesAt(row, column) gives the full names of the items in a
; cell, or {before, item, after} for a picture between two texts, or 0 for plain text.
; The column "ticks" shows the tickboxes, 0: none.
IconTable(ctrl, namesAt, ticks := 0) {
    if !UseIcons
        return
    ; An empty image list of this height is what makes the rows high enough.
    ctrl.SetImageList(DllCall("comctl32\ImageList_Create", "int", 1, "int", IconSize + 4, "uint", 0x20, "int", 1, "int", 1, "ptr"), 1)
    ctrl.Opt("+LV0x10000")                          ; no flicker
    ctrl.OnNotify(-12, (list, lParam) => DrawCell(list, lParam, namesAt, ticks))  ; NM_CUSTOMDRAW
}

DrawCell(list, lParam, namesAt, ticks) {
    Critical
    wide := A_PtrSize = 8
    stage := NumGet(lParam, wide ? 24 : 12, "uint")
    if (stage = 1)                                  ; the table: ask for its rows
        return 0x20
    if (stage = 0x10001) {                          ; a row: ask for its cells
        ; Without "selected" and "focused" Windows adds no colors or lines of its own.
        at := wide ? 64 : 40
        NumPut("uint", NumGet(lParam, at, "uint") & ~0x11, lParam, at)
        return 0x20
    }
    if (stage != 0x30001)
        return 0
    row := NumGet(lParam, wide ? 56 : 36, "uptr") + 1
    column := NumGet(lParam, wide ? 88 : 56, "int") + 1
    dc := NumGet(lParam, wide ? 32 : 16, "ptr")
    area := Buffer(16, 0), NumPut("int", column - 1, area, 4)
    if !Tell(list.Hwnd, 0x1038, row - 1, area.Ptr)          ; LVM_GETSUBITEMRECT
        return 0
    left := NumGet(area, 0, "int"), top := NumGet(area, 4, "int"), bottom := NumGet(area, 12, "int")
    right := left + Tell(list.Hwnd, 0x101D, column - 1, 0)  ; LVM_GETCOLUMNWIDTH
    selected := Tell(list.Hwnd, 0x102C, row - 1, 2) & 2     ; LVM_GETITEMSTATE
    FillBox(dc, left, top, right, bottom, selected ? 0x7A5033 : 0x2A2424)
    if (column = ticks) {
        DrawTick(dc, list, row, right, top, bottom)
        return 4
    }
    SetInk(dc, selected ? 0xFFFFFF : 0xE3E6E8)
    x := left + 6, right -= 4
    names := namesAt.Call(row, column)
    if !names
        DrawPiece(dc, list.GetText(row, column), &x, right, top, bottom)
    else
        for i, name in names {
            if IsObject(name) {                     ; text, a picture and text again
                DrawPiece(dc, name.before, &x, right, top, bottom)
                if ItemIcon(name.item)
                    DrawPicture(dc, name.item, &x, right, top, bottom)
                else
                    DrawPiece(dc, ShortName(name.item) " ", &x, right, top, bottom)
                DrawPiece(dc, name.after, &x, right, top, bottom)
                continue
            }
            if (i > 1)
                DrawPiece(dc, "  >  ", &x, right, top, bottom)
            DrawPicture(dc, name, &x, right, top, bottom)
            DrawPiece(dc, ShortName(name), &x, right, top, bottom)
        }
    return 4                                        ; done, Windows draws nothing here
}

; The tickbox of a row, at the right of its cell. Windows only has it at the left, so clicks
; on it are handled by TickInput in UI/EditRates.ahk.
DrawTick(dc, list, row, right, top, bottom) {
    boxes := Tell(list.Hwnd, 0x1002, 2, 0)          ; LVM_GETIMAGELIST: 0 is empty, 1 is ticked
    if !boxes
        return
    w := 0, h := 0
    DllCall("comctl32\ImageList_GetIconSize", "ptr", boxes, "int*", &w, "int*", &h)
    DllCall("comctl32\ImageList_Draw", "ptr", boxes, "int", list.GetNext(row - 1, "Checked") = row ? 1 : 0
        , "ptr", dc, "int", right - w - 6, "int", top + (bottom - top - h) // 2, "uint", 1)
}

; ---- text lines with pictures: an item's picture before its name, inside a line of text

; Marks an item in a text: a rich line draws its picture and short name, PlainText gives the short name alone.
Named(item) => Chr(1) item Chr(2)

PlainText(markup) {
    text := ""
    for i, part in StrSplit(markup, Chr(1)) {
        at := InStr(part, Chr(2))
        text .= i = 1 || !at ? part : ShortName(SubStr(part, 1, at - 1)) SubStr(part, at + 1)
    }
    return text
}

; A Text control added with +0xD (owner-drawn) that draws its lines here; colors are BGR. Lines are `n apart, each
; as high as a picture, and are cut with "..." instead of wrapping.
RichText(ctrl, ink, back) {
    if !RichTexts.Count
        OnMessage(0x2B, DrawRichText)              ; WM_DRAWITEM, as for the lists
    RichTexts[ctrl.Hwnd] := {markup: "", ink: ink, back: back}
}

; New text (with Named items) and, if given, a new ink. The control's own text is the plain one, so what reads the
; window (the UI tests, a screen reader of Windows) gets the same words.
SetRich(ctrl, markup, ink := "") {
    look := RichTexts[ctrl.Hwnd]
    if (markup == look.markup && (ink = "" || ink = look.ink))
        return
    look.markup := markup
    if (ink != "")
        look.ink := ink
    ctrl.Value := PlainText(markup)
    DllCall("InvalidateRect", "ptr", ctrl.Hwnd, "ptr", 0, "int", true)
}

DrawRichText(wParam, lParam, msg, hwnd) {
    Critical
    at := A_PtrSize = 8 ? 24 : 20                   ; where the handles start
    ctrlHwnd := NumGet(lParam, at, "ptr")
    if (NumGet(lParam, 0, "uint") != 5 || !RichTexts.Has(ctrlHwnd))
        return                                      ; not one of these texts (5: a static control)
    look := RichTexts[ctrlHwnd]
    dc := NumGet(lParam, at + A_PtrSize, "ptr"), box := at + 2 * A_PtrSize
    left := NumGet(lParam, box, "int"), top := NumGet(lParam, box + 4, "int")
    right := NumGet(lParam, box + 8, "int"), bottom := NumGet(lParam, box + 12, "int")
    FillBox(dc, left, top, right, bottom, look.back)
    font := DllCall("gdi32\SelectObject", "ptr", dc, "ptr", Tell(ctrlHwnd, 0x31, 0, 0), "ptr")  ; WM_GETFONT
    SetInk(dc, look.ink)
    high := IconSize + 4, y := top
    Loop Parse, look.markup, "`n" {
        x := left
        for i, part in StrSplit(A_LoopField, Chr(1)) {
            end := InStr(part, Chr(2))
            if (i = 1 || !end) {
                DrawPiece(dc, part, &x, right, y, y + high)
                continue
            }
            item := SubStr(part, 1, end - 1)
            if ItemIcon(item)
                DrawPicture(dc, item, &x, right, y, y + high)
            DrawPiece(dc, ShortName(item) SubStr(part, end + 1), &x, right, y, y + high)
        }
        y += high
    }
    DllCall("gdi32\SelectObject", "ptr", dc, "ptr", font)
    return true
}

; ---- drawing. x moves on to where the next piece goes.

DrawPicture(dc, name, &x, right, top, bottom) {
    if (x + IconSize <= right) {
        picture := ItemIcon(name)
        if picture
            DllCall("DrawIconEx", "ptr", dc, "int", x, "int", top + (bottom - top - IconSize) // 2, "ptr", picture
                , "int", IconSize, "int", IconSize, "uint", 0, "ptr", 0, "uint", 3)
    }
    x += IconSize + 5                               ; also without a picture, so names line up
}

; Text that does not fit ends in "...".
DrawPiece(dc, text, &x, right, top, bottom) {
    if (text = "" || x >= right)
        return
    extent := Buffer(8, 0)
    DllCall("gdi32\GetTextExtentPoint32W", "ptr", dc, "wstr", text, "int", StrLen(text), "ptr", extent)
    area := Buffer(16)
    NumPut("int", x, "int", top, "int", right, "int", bottom, area)
    DllCall("DrawTextW", "ptr", dc, "wstr", text, "int", -1, "ptr", area, "uint", 0x8824)
    x += NumGet(extent, 0, "int")
}

FillBox(dc, left, top, right, bottom, color) {
    static brushes := Map()
    if !brushes.Has(color)
        brushes[color] := DllCall("gdi32\CreateSolidBrush", "uint", color, "ptr")
    area := Buffer(16)
    NumPut("int", left, "int", top, "int", right, "int", bottom, area)
    DllCall("FillRect", "ptr", dc, "ptr", area, "ptr", brushes[color])
}

SetInk(dc, color) {
    DllCall("gdi32\SetBkMode", "ptr", dc, "int", 1)
    DllCall("gdi32\SetTextColor", "ptr", dc, "uint", color)
}

; Sends a message to a list or table of this script, also while its window is hidden.
Tell(target, msg, w, l) => DllCall("SendMessageW", "ptr", target, "uint", msg, "ptr", w, "ptr", l, "ptr")
