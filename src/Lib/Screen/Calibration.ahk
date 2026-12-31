; Calibration.ahk  -  Show boxes and Calibrate
; Part of the optional screen reader: Reader.ahk in this folder includes it.

#Requires AutoHotkey v2.0

; ================================================================ calibration and box preview

; Highlights the areas read for three seconds, both layouts at once, each in its colour (BoxColors): the controller
; layout's boxes and the keyboard-and-mouse layout's, whichever this window size has.
ShowBoxes() {
    hwnd := WinExist(GameTitle)
    if !hwnd {
        SetStatus("Game window not found.")
        return
    }
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    layouts := [["gamepad", LoadBoxes(cw, ch), RowStep], ["keyboard", KeyboardLayoutBoxes(cw, ch), KeyboardRowStep]]
    if (!layouts[1][2] && !layouts[2][2]) {
        SetStatus("No positions for " cw "x" ch " yet. Click Calibrate.")
        return
    }
    WinActivate hwnd                                ; the boxes belong over the game
    marks := []
    for layout in layouts {
        if !layout[2]
            continue
        for name, b in layout[2]
            Loop (InStr(name, "avail") || InStr(name, "comp")) ? RowsUsed : 1 {
                area := RowBox(b, A_Index, ch / 1080, layout[3])
                mark := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
                mark.BackColor := BoxColors[layout[1]]
                mark.Show("NA x" (cx + area.x) " y" (cy + area.y) " w" area.w " h" area.h)
                WinSetTransparent 110, mark.Hwnd
                marks.Push(mark)
            }
    }
    none := " (none for " cw "x" ch ": Calibrate makes them)"
    SetStatus("Blue: the controller layout's boxes" (layouts[1][2] ? "" : none) "; yellow: the keyboard-and-mouse layout's"
        . (layouts[2][2] ? "" : none) ". In the layout on screen, each box should cover its text.")
    Sleep 3000
    for mark in marks
        mark.Destroy()
}

; Asks which layout to calibrate, then for its boxes, dragged in the layout's colour (DragBox), and saves them for this
; window size: the controller layout's 7 under their names, the keyboard-and-mouse layout's 6 as Key... Its list of
; offers shows only while the mouse is over Market Ratio, so that layout's boxes are dragged over one picture of the
; game, taken while the mouse rests there.
Calibrate() {
    hwnd := WinExist(GameTitle)
    if !hwnd {
        SetStatus("Start the game and open the Currency Exchange first.")
        return
    }
    layout := AskLayout()
    if (layout = "") {
        SetStatus("Calibration cancelled.")
        return
    }
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    steps := layout = "gamepad" ? [
        ["want",       "1/7  Drag a box around the item name under Buying"],
        ["have",       "2/7  Drag a box around the item name under Selling"],
        ["market",     "3/7  Drag a box around the Market Ratio numbers, with room for longer ones"],
        ["avail",      "4/7  Drag a box around the FIRST ratio in Available Trades, one row high"],
        ["availStock", "5/7  Drag a box around the FIRST stock in Available Trades, one row high"],
        ["comp",       "6/7  Drag a box around the FIRST ratio in Competing Trades, one row high"],
        ["compStock",  "7/7  Drag a box around the FIRST stock in Competing Trades, one row high"]
    ] : [
        ["label",      "1/6  Drag a box around the I Want label"],
        ["want",       "2/6  Drag a box around the item name under I Want, both lines of a long name"],
        ["have",       "3/6  Drag a box around the item name under I Have, up to the star"],
        ["market",     "4/6  Drag a box around the Market Ratio numbers, with room for longer ones"],
        ["avail",      "5/6  Drag a box around the FIRST ratio in the list of offers, one row high"],
        ["availStock", "6/6  Drag a box around the FIRST stock in the list of offers, one row high"]
    ]
    WinActivate hwnd
    WinWaitActive hwnd, , 1
    frame := 0
    if (layout = "keyboard") {
        Loop 3 {
            ToolTip "Rest the mouse on the Market Ratio, so its list of offers shows.`nPicture in " (4 - A_Index) " s"
                , cx + 20, cy + 20
            Sleep 1000
        }
        ToolTip
        if !(frame := CaptureGame(hwnd, cx, cy, cw, ch)) {
            SetStatus("The game picture came back black (" cw "x" ch "). In the game's Graphics settings, set Mode to Windowed Fullscreen.")
            return
        }
    }
    ; A sheet over the game catches the drags, so nothing is clicked in the game: dim for the controller layout, the
    ; picture just taken for the keyboard-and-mouse one.
    sheet := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
    sheet.BackColor := "000000"
    if frame
        sheet.MarginX := 0, sheet.MarginY := 0, sheet.AddPicture("x0 y0 w" cw " h" ch, "HBITMAP:*" frame)
    sheet.Show("x" cx " y" cy " w" cw " h" ch)
    if !frame
        WinSetTransparent 70, sheet.Hwnd
    picked := Map()
    for step in steps {
        box := DragBox(step[2], cx, cy, BoxColors[layout])
        if !box
            break
        picked[step[1]] := box
    }
    ToolTip
    sheet.Destroy()
    try {
        if (picked.Count < steps.Length) {
            SetStatus("Calibration cancelled.")
            return
        }
        if (layout = "keyboard" && !(picked["label"] := FitKeyboardLabel(frame, picked["label"], ch / 1080))) {
            SetStatus("The I Want label wasn't found in its box. Click Calibrate again, with the box around the label alone.")
            return
        }
        for name, box in picked                     ; PascalCase in the .ini, which ignores case when reading
            IniWrite(box.x "," box.y "," box.w "," box.h, IniPath, cw "x" ch
                , (layout = "keyboard" ? "Key" : "") StrUpper(SubStr(name, 1, 1)) SubStr(name, 2))
        SetStatus("Calibrated the " (layout = "gamepad" ? "controller" : "keyboard-and-mouse") " layout for " cw "x" ch
            . ". Press " KeyRead " to read this pair.")
    } finally {
        if frame
            DllCall("DeleteObject", "ptr", frame)
        try WinActivate hwnd
    }
}

; Which layout to calibrate: "gamepad", "keyboard", or "" when the window is closed.
AskLayout() {
    answer := ""
    dlg := Gui("+AlwaysOnTop +ToolWindow", "Calibrate")
    dlg.SetFont("s10", "Segoe UI")
    dlg.AddText("w330", "Which layout of the Currency Exchange is open in the game? Its boxes are calibrated for this"
        . " window size; the other layout's stay as they are.")
    pad := dlg.AddButton("w160 Default", "Controller")
    pad.OnEvent("Click", Pick)
    key := dlg.AddButton("x+10 w160", "Keyboard and mouse")
    key.OnEvent("Click", Pick)
    dlg.OnEvent("Close", (*) => dlg.Destroy())
    dlg.OnEvent("Escape", (*) => dlg.Destroy())
    dlg.Show()
    WinWaitClose dlg.Hwnd
    return answer

    Pick(button, *) {
        answer := button = pad ? "gamepad" : "keyboard"
        dlg.Destroy()
    }
}

; The "I Want" label's box as KeyboardBoxes has it, around the label found in a box drawn around it: the text as
; NamePrint finds it (cut-off 110, shapes 6 rows tall or more), placed KeyboardLabelText from the box's corner, so the
; label's print reads as it was measured. 0 when the text found isn't the label (LooksLike with KeyboardLabelPrint).
FitKeyboardLabel(frame, drawn, k) {
    w := Max(1, Round(drawn.w / k)), h := Max(1, Round(drawn.h / k))
    gray := GrayPixels(frame, drawn, w, h), left := w, top := h
    for p in FindShapes(gray, w, h, 110)
        if (p.y2 - p.y1 >= 6)
            left := Min(left, p.x1), top := Min(top, p.y1)
    if (left = w)
        return 0
    size := KeyboardBoxes["label"]
    box := {x: drawn.x + Round((left - KeyboardLabelText[1]) * k), y: drawn.y + Round((top - KeyboardLabelText[2]) * k)
        , w: Round(size[3] * k), h: Round(size[4] * k)}
    return LooksLike(frame, box, KeyboardLabelPrint, k) ? box : 0
}

; Waits for a drag, drawn in color, and returns it relative to the game window. Esc returns 0.
DragBox(prompt, cx, cy, color) {
    KeyWait "LButton"
    Loop {
        while !GetKeyState("LButton", "P") {
            if GetKeyState("Escape", "P")
                return 0
            ToolTip prompt "`nEsc cancels", cx + 20, cy + 20
            Sleep 15
        }
        MouseGetPos &x1, &y1
        frameGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20")
        frameGui.BackColor := color
        while GetKeyState("LButton", "P") {
            MouseGetPos &x2, &y2
            frameGui.Show("NA x" Min(x1, x2) " y" Min(y1, y2) " w" Max(1, Abs(x2 - x1)) " h" Max(1, Abs(y2 - y1)))
            WinSetTransparent 110, frameGui.Hwnd
            Sleep 15
        }
        frameGui.Destroy()
        MouseGetPos &x2, &y2
        w := Abs(x2 - x1), h := Abs(y2 - y1)
        if (w >= 10 && h >= 8)
            return {x: Min(x1, x2) - cx, y: Min(y1, y2) - cy, w: w, h: h}
    }
}
