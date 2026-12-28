; Calibration.ahk  -  Show boxes and Calibrate
; Part of the optional screen reader: Reader.ahk in this folder includes it.

#Requires AutoHotkey v2.0

; ================================================================ calibration and box preview

; Highlights the areas being read for three seconds.
ShowBoxes() {
    hwnd := WinExist(GameTitle)
    if !hwnd {
        SetStatus("Game window not found.")
        return
    }
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    boxes := LoadBoxes(cw, ch)
    if !boxes {
        SetStatus("No positions for " cw "x" ch " yet. Click Calibrate.")
        return
    }
    WinActivate hwnd                                ; the boxes belong over the game
    areas := []
    for name, b in boxes
        Loop (InStr(name, "avail") || InStr(name, "comp")) ? RowsUsed : 1
            areas.Push(RowBox(b, A_Index, ch / 1080))
    marks := []
    for b in areas {
        mark := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
        mark.BackColor := "E8C46A"
        mark.Show("NA x" (cx + b.x) " y" (cy + b.y) " w" b.w " h" b.h)
        WinSetTransparent 110, mark.Hwnd
        marks.Push(mark)
    }
    SetStatus("Each box should cover its text: two names, Market Ratio, and " RowsUsed " rows of ratio and stock in both lists, amount bought, gold cost.")
    Sleep 3000
    for mark in marks
        mark.Destroy()
}

Calibrate() {
    hwnd := WinExist(GameTitle)
    if !hwnd {
        SetStatus("Start the game and open the Currency Exchange first.")
        return
    }
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    steps := [
        ["want",       "1/9  Drag a box around the item name under Buying"],
        ["have",       "2/9  Drag a box around the item name under Selling"],
        ["market",     "3/9  Drag a box around the Market Ratio numbers, with room for longer ones"],
        ["avail",      "4/9  Drag a box around the FIRST ratio in Available Trades, one row high"],
        ["availStock", "5/9  Drag a box around the FIRST stock in Available Trades, one row high"],
        ["comp",       "6/9  Drag a box around the FIRST ratio in Competing Trades, one row high"],
        ["compStock",  "7/9  Drag a box around the FIRST stock in Competing Trades, one row high"],
        ["amount",     "8/9  Drag a box around the amount under Buying, between the arrow buttons"],
        ["gold",       "9/9  Drag a box around the gold cost, with room for longer numbers"]
    ]
    WinActivate hwnd
    WinWaitActive hwnd, , 1
    ; A dim sheet over the game catches the drags, so nothing is clicked in the game.
    sheet := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
    sheet.BackColor := "000000"
    sheet.Show("x" cx " y" cy " w" cw " h" ch)
    WinSetTransparent 70, sheet.Hwnd
    picked := Map()
    for step in steps {
        box := DragBox(step[2], cx, cy)
        if !box
            break
        picked[step[1]] := box
    }
    ToolTip
    sheet.Destroy()
    if (picked.Count = BoxNames.Length) {
        for name, box in picked                     ; PascalCase in the .ini, which ignores case when reading
            IniWrite(box.x "," box.y "," box.w "," box.h, IniPath, cw "x" ch, StrUpper(SubStr(name, 1, 1)) SubStr(name, 2))
        SetStatus("Calibrated for " cw "x" ch ". Press " KeyRead " to read this pair.")
    } else
        SetStatus("Calibration cancelled.")
    try WinActivate hwnd
}

; Waits for a drag and returns it relative to the game window. Esc returns 0.
DragBox(prompt, cx, cy) {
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
        frameGui.BackColor := "E8C46A"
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
