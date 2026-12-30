; Reader.ahk  -  optional screen reader for PoE2-CX-Optimizer.ahk
; Written for this script; it is not the general OCR library.
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it if it is in the "Lib\Screen" folder.
; Delete or rename the folder to work without it. The read hotkey, Calibrate and Show
; boxes are then switched off, and rates are typed in with Edit Rates > Create.
;
; Only looks at the screen, once per press of the hotkey. Results go to StoreRead in
; Core.ahk. The rest of the script reaches this folder only through "Reader" below.
;
; Files: this one (one read, start to end), Constants.ahk (boxes, digit and letter shapes, name prints),
; Names.ahk (item names), Numbers.ahk (ratios, stock, gold), Capture.ahk (where to read, taking the picture),
; IconMatch.ahk (the item's picture, in the keyboard-and-mouse layout), Calibration.ahk (Show boxes, Calibrate).
; Two layouts of the exchange: the controller one (DoRead) and the keyboard-and-mouse one (ReadKeyLayout).

#Requires AutoHotkey v2.0

; Three DLLs run the reader's loops: Pixels.dll the pixels, Names.dll the letters, Numbers.dll the digits (Pixels.c,
; Names.c, Numbers.c, built here by Build-DLLs.cmd at the repository's root, or by CI next to the exe). Without any of
; them the reader is off, as without this folder, and the start text names the missing ones (ScreenDllMissing).
global ScreenDllMissing := ""
for dll in ["Pixels", "Names", "Numbers"]
    if !DllCall("LoadLibrary", "str", (A_IsCompiled ? A_ScriptDir : A_LineFile "\..") "\" dll ".dll", "ptr")
        ScreenDllMissing .= (ScreenDllMissing = "" ? "" : ", ") dll ".dll"
global Reader := ScreenDllMissing != "" ? 0 : {read: ReadExchange, calibrate: Calibrate, showBoxes: ShowBoxes, prepare: PrepareReader}

#Include "%A_LineFile%\..\Constants.ahk"
#Include "%A_LineFile%\..\Names.ahk"
#Include "%A_LineFile%\..\Numbers.ahk"
#Include "%A_LineFile%\..\Capture.ahk"
#Include "%A_LineFile%\..\IconMatch.ahk"
#Include "%A_LineFile%\..\Calibration.ahk"

; The shapes as lists of digits, compared one by one.
for shape in LetterShapes
    shape[2] := StrSplit(shape[2])
for shape in KeyDigitShapes
    shape[2] := StrSplit(shape[2])
; And packed for Names.dll and Numbers.dll, once.
global LetterPack := ShapePack(LetterShapes), DigitPack := DigitShapePack()
global LetterTable := ShapeTablePack(LetterPack, LetterShapes.Length), DigitTable := ShapeTablePack(DigitPack, DigitPack.Size // 88, MaxShapeError)
global KeyLetterPack := ShapePack(KeyLetterShapes), KeyLetterTable := ShapeTablePack(KeyLetterPack, KeyLetterShapes.Length)

LoadNamePrints()

; ================================================================ reading

; At start-up, from a timer: what the first read would otherwise make, so F6 finds it ready. The icon grids load from
; Content\Grids.bin in a few ms, or are built once (1.2 s) and saved.
; The window is greyed out meanwhile, as for the whole start-up (StartUpDone).
PrepareReader() {
    StartGdiPlus()
    try IconGrids()
    try KeyNameDrawings(), PadNameDrawings()
}

ReadExchange() {
    static busy := false
    if busy
        return
    busy := true
    try {
        DoRead()
    } catch as err {
        SetStatus("Read failed: " err.Message)
    }
    busy := false
}

DoRead() {
    hwnd := WinExist(GameTitle)
    if !hwnd {
        SetStatus("Game window not found.")
        return
    }
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    boxes := LoadBoxes(cw, ch), keyBoxes := KeyLayoutBoxes(cw, ch)
    if (!boxes && !keyBoxes) {
        SetStatus("No calibration for " cw "x" ch ". Click Calibrate.")
        return
    }

    ; One capture per key press. Everything below works on this same picture.
    frame := CaptureGame(hwnd, cx, cy, cw, ch)
    if !frame {
        SetStatus("The game picture came back black (" cw "x" ch "). In the game's Graphics settings, set Mode to Windowed Fullscreen.")
        return
    }
    try {
        ; The keyboard-and-mouse layout has its "I Want" label where the controller layout has no text.
        if (keyBoxes && LooksLike(frame, keyBoxes["label"], KeyLabelPrint, ch / 1080))
            return ReadKeyLayout(frame, keyBoxes, cw, ch)
        if !boxes {
            SetStatus("No calibration for " cw "x" ch ". Click Calibrate.")
            return
        }
        market := ReadRatio(frame, boxes["market"], ch / 1080)
        avail  := ReadRows(frame, boxes["avail"], boxes["availStock"], ch / 1080)
        comp   := ReadRows(frame, boxes["comp"], boxes["compStock"], ch / 1080)
        noAvail := IsBlank(frame, boxes["avail"], ch / 1080)     ; "No Available Trades"
        noComp  := IsBlank(frame, boxes["comp"], ch / 1080)      ; "No Competing Trades"
        ; Market Ratio says "No Stock" (the keyboard layout's picture of it fits this layout too: all 183 saved pictures
        ; without a ratio matched it, none with one): the lists are loaded, not still loading.
        noStock := !market && LooksLike(frame, boxes["market"], NoStockPrint, ch / 1080)
        if (!market && !HasFirst(avail) && !noAvail) {
            SetStatus("No ratio found (" cw "x" ch "). Saved what I saw as PoE2-CX-Optimizer-Debug.png next to the script.")
            SaveDebug(frame)
            return
        }
        wantUnset := haveUnset := wantCovered := haveCovered := false
        icons := IconOffsets["gamepad"], k := ch / 1080
        want := ReadName(frame, boxes["want"], IconBox(boxes["want"], icons, k), "Buying", ch, &wantUnset, &wantCovered)
        have := (want = "" && !wantUnset && !wantCovered) ? ""
            : ReadName(frame, boxes["have"], IconBox(boxes["have"], icons, k), "Selling", ch, &haveUnset, &haveCovered)
        if (wantUnset || haveUnset) {               ; "Item Not Set": nothing to read yet, and not an item
            SetStatus("Choose the item under " (wantUnset && haveUnset ? "Buying and Selling" : wantUnset ? "Buying" : "Selling")
                . " in the Currency Exchange first, then press " KeyRead " again.")
            return
        }
        if (wantCovered || haveCovered) {
            SetStatus(CoveredText(wantCovered && haveCovered ? "Buying and Selling" : wantCovered ? "Buying" : "Selling"))
            return
        }
        if (want = "" || have = "" || want = have) {
            SetStatus("Could not identify the pair (" cw "x" ch "). Saved what I saw as PoE2-CX-Optimizer-Debug.png next to the script.")
            SaveDebug(frame)
            return
        }
    } finally {
        DllCall("DeleteObject", "ptr", frame)
    }

    ; Both lists empty: stored as no trades either way only when Market Ratio says "No Stock"; otherwise the lists may
    ; still be loading, and storing no trades would hide the pair's routes.
    if (noAvail && noComp && !noStock) {
        SetStatus("No trades listed for " want " and " have ". Nothing changed. If the lists were still loading, press " KeyRead " again.")
        return
    }
    ; Market Ratio equals the first Available row, so the two confirm each other.
    sure := noAvail || (market && HasFirst(avail) && market.a = avail[1].a && market.b = avail[1].b)
    if (!noAvail && !HasFirst(avail))
        avail.InsertAt(1, {n: 1, a: market.a, b: market.b, s: 0})
    StoreRead(want, have, avail, comp, sure, noAvail, noComp)
}

; The keyboard-and-mouse layout: the direction shown, from the popup list that Market Ratio shows while the mouse is
; over it. No Competing Trades and no gold here: the other direction is read after swapping I Want and I Have.
ReadKeyLayout(frame, boxes, cw, ch) {
    k := ch / 1080
    ; No item chosen: the box says "Click to Select" in dim text, which NamePrint doesn't count as text (an item's name
    ; always is: every one in 150 pictures), and Market Ratio "Select currency...".
    wantUnset := !NamePrint(frame, boxes["want"], k), haveUnset := !NamePrint(frame, boxes["have"], k)
    if (wantUnset || haveUnset) {
        SetStatus("Choose the item under " (wantUnset && haveUnset ? "I Want and I Have" : wantUnset ? "I Want" : "I Have")
            . " in the Currency Exchange first, then press " KeyRead " again.")
        return
    }
    market := ReadRatio(frame, boxes["market"], k)
    noStock := !market && LooksLike(frame, boxes["market"], NoStockPrint, k)     ; nobody offers: no list to show
    avail := noStock ? [] : ReadRows(frame, boxes["avail"], boxes["availStock"], k, KeyRowStep, KeyStockCuts)
    if (!noStock && !HasFirst(avail)) {
        if market
            SetStatus("Hold the mouse over Market Ratio in the Currency Exchange, so its list of offers shows, then press "
                . KeyRead " again.")
        else {
            SetStatus("No ratio found (" cw "x" ch "). Saved what I saw as PoE2-CX-Optimizer-Debug.png next to the script.")
            SaveDebug(frame)
        }
        return
    }
    wantUnset := haveUnset := wantCovered := haveCovered := false
    icons := IconOffsets["keyboard"]
    want := ReadName(frame, boxes["want"], IconBox(boxes["want"], icons, k), "I Want", ch, &wantUnset, &wantCovered, true)
    have := (want = "" && !wantUnset && !wantCovered) ? ""
        : ReadName(frame, boxes["have"], IconBox(boxes["have"], icons, k), "I Have", ch, &haveUnset, &haveCovered, true)
    if (wantUnset || haveUnset) {
        SetStatus("Choose the item under " (wantUnset && haveUnset ? "I Want and I Have" : wantUnset ? "I Want" : "I Have")
            . " in the Currency Exchange first, then press " KeyRead " again.")
        return
    }
    if (wantCovered || haveCovered) {
        SetStatus(CoveredText(wantCovered && haveCovered ? "I Want and I Have" : wantCovered ? "I Want" : "I Have"))
        return
    }
    if (want = "" || have = "" || want = have) {
        SetStatus("Could not identify the pair (" cw "x" ch "). Saved what I saw as PoE2-CX-Optimizer-Debug.png next to the script.")
        SaveDebug(frame)
        return
    }
    sure := noStock || (market && market.a = avail[1].a && market.b = avail[1].b)
    StoreRead(want, have, avail, [], sure, noStock, false, false, true)
}

; The status when the picture beside a name matches no icon (ReadName's covered): a tooltip or the cursor is over it.
CoveredText(sides) => "The item picture under " sides " is covered or unclear. The reader needs to see both item "
    . "pictures clearly: move the cursor or any tooltip away from them, then press " KeyRead " again."
