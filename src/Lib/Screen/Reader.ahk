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
; Calibration.ahk (Show boxes, Calibrate).

#Requires AutoHotkey v2.0

global Reader := {read: ReadExchange, calibrate: Calibrate, showBoxes: ShowBoxes}

#Include "%A_LineFile%\..\Constants.ahk"
#Include "%A_LineFile%\..\Names.ahk"
#Include "%A_LineFile%\..\Numbers.ahk"
#Include "%A_LineFile%\..\Capture.ahk"
#Include "%A_LineFile%\..\Calibration.ahk"

; The shapes as lists of digits, compared one by one.
for shape in LetterShapes
    shape[2] := StrSplit(shape[2])

LoadNamePrints()

; ================================================================ reading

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
    boxes := LoadBoxes(cw, ch)
    if !boxes {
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
        market := ReadRatio(frame, boxes["market"], ch / 1080)
        avail  := ReadRows(frame, boxes["avail"], boxes["availStock"], ch / 1080)
        comp   := ReadRows(frame, boxes["comp"], boxes["compStock"], ch / 1080)
        noAvail := IsBlank(frame, boxes["avail"], ch / 1080)     ; "No Available Trades"
        noComp  := IsBlank(frame, boxes["comp"], ch / 1080)      ; "No Competing Trades"
        if (!market && !HasFirst(avail) && !noAvail) {
            SetStatus("No ratio found (" cw "x" ch "). Saved what I saw as PoE2-CX-Optimizer-Debug.png next to the script.")
            SaveDebug(frame)
            return
        }
        wantUnset := haveUnset := false
        want := ReadName(frame, boxes["want"], "Buying", ch, &wantUnset)
        have := (want = "" && !wantUnset) ? "" : ReadName(frame, boxes["have"], "Selling", ch, &haveUnset)
        if (wantUnset || haveUnset) {               ; "Item Not Set": nothing to read yet, and not an item
            SetStatus("Choose the item under " (wantUnset && haveUnset ? "Buying and Selling" : wantUnset ? "Buying" : "Selling")
                . " in the Currency Exchange first, then press " KeyRead " again.")
            return
        }
        if (want != "")
            LearnGold(frame, boxes, want, ch / 1080)
        if (want = "" || have = "" || want = have) {
            SetStatus("Could not identify the pair (" cw "x" ch "). Saved what I saw as PoE2-CX-Optimizer-Debug.png next to the script.")
            SaveDebug(frame)
            return
        }
    } finally {
        DllCall("DeleteObject", "ptr", frame)
    }

    if (noAvail && noComp) {
        SetStatus("No trades listed for " want " and " have ". Nothing changed. If the lists were still loading, press " KeyRead " again.")
        return
    }
    ; Market Ratio equals the first Available row, so the two confirm each other.
    sure := noAvail || (market && HasFirst(avail) && market.a = avail[1].a && market.b = avail[1].b)
    if (!noAvail && !HasFirst(avail))
        avail.InsertAt(1, {n: 1, a: market.a, b: market.b, s: 0})
    StoreRead(want, have, avail, comp, sure, noAvail, noComp)
}
