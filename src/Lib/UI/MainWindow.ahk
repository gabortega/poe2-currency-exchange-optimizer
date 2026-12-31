; MainWindow.ahk  -  the main window: Buy and Sell lists, settings row, status line
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib\UI" folder.
; Settings and shared data are globals set at the top of the main script; the wording and the helpers
; shared by the windows are in Core.ahk.
; 
; Critical: a timer or a click can normally interrupt a function halfway. Functions that fill
; or read a table are protected from that, or the table and its data would not match.
; 
; Called by the main script, Core.ahk, Api.ahk and Screen\Reader.ahk: BuildWindow, ToggleWindow, SavePosition,
; SetStatus, StartText, AskDefaultKeys, AddItem, AddItems, ResetItems, SelectItems.

#Requires AutoHotkey v2.0

; ================================================================ window

BuildWindow() {
    global Layout := []
    global Win, LV, DdlBuy, DdlSell, BtnSwap, BtnFetch, TxtDirect, TxtRoute, StepList, TxtMin, TxtWarn, TxtStatus
    global RoutePager := {}                         ; page buttons of the route table
    ; Content width, wide enough for the row under the table: the three buttons (286), both tickboxes with their
    ; fields (229 + 20 + 391) and the page buttons (286), 20 apart. The frames are 20 wider, the Buy and Sell lists
    ; share what the labels leave.
    static W := 1252
    half := (W - 102) // 2
    Win := Gui("+Resize", Reader ? "PoE2 CX Optimizer" : "PoE2 CX Optimizer - screen capture and " KeyRead " hotkey disabled")
    Win.BackColor := "1B1B1F"
    Win.SetFont("s10 cE8E6E3", "Segoe UI")
    Win.MarginX := 18, Win.MarginY := 16            ; room for the frames around the sections

    ; ---- section 1: what to buy and sell, and the direct rate

    Win.AddText("xm ym+4", "Buy")
    DdlBuy := Win.AddDropDownList("x+8 yp-4 w" half " Background2A2A30" ComboStyle(), ItemLabels())
    IconCombo(DdlBuy, ItemAt, 0x302A2A, 0xE3E6E8)
    DdlBuy.OnEvent("Change", (ctrl, *) => ChooseItem("buy", ctrl.Value))
    lblSell := Win.AddText("x+16 yp+4", "Sell")
    DdlSell := Win.AddDropDownList("x+8 yp-4 w" half " Background2A2A30" ComboStyle(), ItemLabels())
    IconCombo(DdlSell, ItemAt, 0x302A2A, 0xE3E6E8)
    DdlSell.OnEvent("Change", (ctrl, *) => ChooseItem("sell", ctrl.Value))
    SelectItems()
    BtnSwap := Win.AddButton("xm y+8 w70", "Swap")
    BtnSwap.OnEvent("Click", (*) => SwapItems())
    chkLoop := Win.AddCheckbox("x+12 yp+5 w400 " (LoopMode ? "Checked" : ""), "Loop: buy and sell the same item (uses the Buy list)")
    chkLoop.OnEvent("Click", ChangeLoop)

    TxtDirect := Win.AddText("xm y+12 w" W, "")

    ; ---- section 2: the routes. A click on a row shows that route in detail below.
    LV := Win.AddListView("xm y+24 w" W " r8 NoSort Background24242A cE8E6E3", ColumnTitles())
    IconTable(LV, RouteCell)
    for msg in [0x100, 0x201, 0x203]                ; key down, click, double-click
        OnMessage(msg, TickInput)                   ; for the tickboxes in Edit Rates
    LV.OnEvent("ColClick", (ctrl, column) => SortBy(column))
    LV.OnEvent("ItemSelect", PickRow)
    BtnFetch := Win.AddButton("xm y+8 w100", "Fetch Rates")  ; global: the start-up presses it too
    BtnFetch.OnEvent("Click", (ctrl, *) => FetchRates(ctrl))
    btnRates := Win.AddButton("x+8 w100", "Edit Rates")
    btnRates.OnEvent("Click", (*) => ShowRates())
    btnClr := Win.AddButton("x+8 w70", "Clear")
    btnClr.OnEvent("Click", (*) => ConfirmClear())
    ; Both tickboxes in the middle of the row, x = 18 + (W - 640) / 2; they stay there when the window grows.
    chkGold := Win.AddCheckbox("x" (18 + (W - 640) // 2) " yp+5 w150 " (GoldCapOn ? "Checked" : ""), "Max gold per trade:")
    chkGold.OnEvent("Click", ChangeGoldCap)
    edGold := Win.AddEdit("x+4 yp-4 w75 Limit9 Number Center Background2A2A30", GoldCap)
    edGold.OnEvent("Change", (ctrl, *) => ChangeGoldLimit(ctrl.Value))
    edGold.OnEvent("LoseFocus", (ctrl, *) => ctrl.Value := GoldCap)
    chk := Win.AddCheckbox("x+20 yp+4 w170 " (UseAverage ? "Checked" : ""), "Average the rows within")
    chk.OnEvent("Click", ChangeAverage)
    EdGap := Win.AddEdit("x+4 yp-4 w48 Limit5 Center Background2A2A30", MaxRateGap)
    EdGap.OnEvent("Change", (ctrl, *) => ChangeRateGap(ctrl.Value))
    EdGap.OnEvent("LoseFocus", (ctrl, *) => ctrl.Value := MaxRateGap)
    lblGap := Win.AddText("x+4 yp+4 w165", "% of the best row, by stock")
    RoutePager.first := Win.AddButton("x" (18 + W - 286) " yp-5 w36", "<<")
    RoutePager.first.OnEvent("Click", (*) => TurnRoutes(1))
    RoutePager.back := Win.AddButton("x+8 w36", "<")
    RoutePager.back.OnEvent("Click", (*) => TurnRoutes(RoutePage - 1))
    RoutePager.text := Win.AddText("x+8 yp+5 w110 Center", "")
    RoutePager.next := Win.AddButton("x+8 yp-5 w36", ">")
    RoutePager.next.OnEvent("Click", (*) => TurnRoutes(RoutePage + 1))
    RoutePager.last := Win.AddButton("x+8 w36", ">>")
    RoutePager.last.OnEvent("Click", (*) => TurnRoutes(Shown.pages))

    ; ---- section 3: the route picked in the table (or the top one), trade by trade, and where its stock runs short
    ; The lines here are drawn by RichText (Icons.ahk), with each item's picture before its name: one row of pictures
    ; high each (24), cut with "..." rather than wrapped. Colors are BGR there.
    TxtRoute  := Win.AddText("xm y+24 w" W " h48 +0xD", "")
    RichText(TxtRoute, 0x6AC4E8, 0x1F1B1B)
    ; The trades of that route, one row each, in the order they are made: no sorting, the headers are not buttons.
    ; Three rows of icons and the header fit in 104 (the rows are IconSize + 4 high).
    StepList := Win.AddListView("xm y+6 w" W " h104 NoSort NoSortHdr -Multi Background24242A cE8E6E3"
        , ["Trade step", "Sell", "Buy", "Ratio, sell : buy", "In stock", "Gold", "Source", "Note"])
    IconTable(StepList, StepCell)
    for i, width in [80, 230, 230, 120, 250, 80, 70]
        StepList.ModifyCol(i, width)
    TxtMin    := Win.AddText("xm y+4 w" W " h24 +0xD", "")
    RichText(TxtMin, 0xA3A7A9, 0x1F1B1B)
    TxtWarn   := Win.AddText("xm y+0 w" W " h24 +0xD", "")
    RichText(TxtWarn, 0x6B6BFF, 0x1F1B1B)

    ; ---- section 4: messages
    TxtStatus := Win.AddText("xm y+27 w" W " r2 cA9A7A3", "")

    ; ---- below the sections, in line with the left edge of the frames
    btnCal := Win.AddButton("x8 y+18 w90", "Calibrate")
    btnCal.OnEvent("Click", (*) => UseReader("calibrate"))
    btnBox := Win.AddButton("x+8 w95", "Show boxes")
    btnBox.OnEvent("Click", (*) => UseReader("showBoxes"))
    btnHist := Win.AddButton("x+8 w110", "Open history")
    btnHist.OnEvent("Click", (*) => OpenHistory())
    btnHelp := Win.AddButton("x+8 w70", "Help")
    btnHelp.OnEvent("Click", (*) => OpenHelp())
    btnCal.Enabled := btnBox.Enabled := Reader ? true : false
    DdlSell.Enabled := !LoopMode, BtnSwap.Enabled := !LoopMode

    Win.OnEvent("Close", (*) => ExitApp())
    ; How each control follows the window: share of the extra width/height added to
    ; its x, y, width and height. The route table takes all the extra height.
    rules := [
        [DdlBuy, 0, 0, 0.5, 0], [lblSell, 0.5, 0, 0, 0], [DdlSell, 0.5, 0, 0.5, 0], [BtnSwap, 0, 0, 0, 0],
        [TxtDirect, 0, 0, 1, 0], [LV, 0, 0, 1, 1],
        [TxtRoute, 0, 1, 1, 0], [TxtMin, 0, 1, 1, 0], [TxtWarn, 0, 1, 1, 0], [TxtStatus, 0, 1, 1, 0],
        [StepList, 0, 1, 1, 0],
        [btnCal, 0, 1, 0, 0], [btnClr, 0, 1, 0, 0], [btnRates, 0, 1, 0, 0], [BtnFetch, 0, 1, 0, 0], [btnBox, 0, 1, 0, 0],
        [chkLoop, 0, 0, 0, 0], [btnHist, 0, 1, 0, 0], [btnHelp, 0, 1, 0, 0], [chkGold, 0.5, 1, 0, 0], [edGold, 0.5, 1, 0, 0],
        [chk, 0.5, 1, 0, 0], [EdGap, 0.5, 1, 0, 0], [lblGap, 0.5, 1, 0, 0]
    ]
    for name, ctrl in RoutePager.OwnProps()
        rules.Push([ctrl, 1, 1, 0, 0])
    ; First and last control of each section, whether it moves down, and whether it grows.
    for part in [[DdlBuy, TxtDirect, 0, 0], [LV, BtnFetch, 0, 1], [TxtRoute, TxtWarn, 1, 0], [TxtStatus, TxtStatus, 1, 0]]
        rules.Push(AddFrame(Win, W + 20, part*)*)
    Win.MarginX := 8, Win.MarginY := 8              ; from the frames to the edge of the window
    Win.Show("Hide AutoSize")
    Win.GetClientPos(, , &baseW, &baseH)
    for rule in rules {
        rule[1].GetPos(&x, &y, &w, &h)
        Layout.Push({ctrl: rule[1], x: x, y: y, w: w, h: h, fx: rule[2], fy: rule[3], fw: rule[4], fh: rule[5]})
    }
    Win.Opt("+MinSize" baseW "x" (baseH - 80))
    Win.OnEvent("Size", (g, state, w, h) => ResizeWindow(state, w - baseW, h - baseH))

    ; Default spot: over the equipment panel, clear of the exchange and inventory grid.
    x := Round(A_ScreenWidth * 0.594), y := Round(A_ScreenHeight * 0.145), w := baseW, h := baseH
    x := Max(0, Min(x, A_ScreenWidth - w - 16))
    saved := StrSplit(IniRead(IniPath, "Window", "Pos", ""), ",")
    for value in saved
        if !IsInteger(value)
            saved := []
    if (saved.Length >= 2)
        x := Integer(saved[1]), y := Integer(saved[2])
    if (saved.Length = 4 && saved[3] < baseW)       ; saved when the window was narrower
        x -= baseW - Integer(saved[3])
    if (saved.Length = 4)
        w := Max(baseW, Integer(saved[3])), h := Max(baseH - 80, Integer(saved[4]))
    Win.Show("Hide x" x " y" y " w" w " h" h)     ; shown by the main script once the start-up is over
}

; extraW and extraH: how much larger the window is than its original size.
ResizeWindow(state, extraW, extraH) {
    if (state = -1)                                 ; minimised
        return
    for item in Layout {
        x := item.x + Round(extraW * item.fx), y := item.y + Round(extraH * item.fy)
        w := item.w + Round(extraW * item.fw)
        if item.fh
            item.ctrl.Move(x, y, w, item.h + Round(extraH * item.fh))
        else
            item.ctrl.Move(x, y, w)                 ; a height would shorten the lists' menus
        item.ctrl.Redraw()
    }
    SizeColumns()
}

; First status message: what to do next, depending on whether there are rates and whether
; the screen reader is there. Set at the end of the start-up, when the saved rates are loaded.
StartText() {
    toggle := " " KeyToggle " shows or hides this window."
    if !Reader {
        why := ScreenDllMissing != "" ? ScreenDllMissing ", the screen reader's compiled code, "
            . (InStr(ScreenDllMissing, ",") ? "are missing (build them" : "is missing (build it")
            . " with Build-DLLs.cmd, at the root of the repository, or use a release)"
            : FileExist(A_ScriptDir "\Lib\Screen\Reader.ahk") ? "the Lib\Screen folder is not the one for this script"
            : "Lib\Screen\Reader.ahk not found"
        return "Screen capture is disabled, and so is the " KeyRead " hotkey: " why ". Add rates with Fetch Rates, or with Edit Rates > Create." toggle
    }
    if (RateBook.Count || ApiBook.Count)
        return "Choose what to buy and sell to compare routes. Press " KeyRead " in the game to read the pair on screen. Click a route to see its trades in detail." toggle
    return "No rates yet. Open the Currency Exchange in the game and press " KeyRead ", or use Fetch Rates." toggle
}

; Brings the window to the front, or hides it if it is already in front.
; KeyToggle (F7) toggles between this window and the game: it brings the window to the front, and pressed again hides
; it and gives the focus to the game (GameTitle), or, without the game, back to the app that had it (Test_ToggleFocus).
; WinActivate, not Show alone: Windows keeps a background app from taking the focus, and WinActivate works around it.
ToggleWindow() {
    static inUse := 0
    if WinActive(Win.Hwnd) {
        ; The game first, while this window still has the focus: Windows lets the app in front hand it on, and a hidden
        ; window has nothing to hand on. Then hide this one.
        target := WinExist(GameTitle) || (inUse && WinExist(inUse))
        if target {
            if (WinGetMinMax(target) = -1)
                try WinRestore(target)
            try WinActivate(target)
        }
        Win.Hide()
        return
    }
    inUse := WinExist("A")
    if (WinGetMinMax(Win.Hwnd) = -1)
        Win.Restore()
    Win.Show()
    try WinActivate(Win.Hwnd)
    ; The windows repaint while this hotkey's thread runs (Edit Rates and Create Rate come back with this one, which
    ; owns them), when the app's own drawing (DrawCell, DrawComboLine, DrawRichText) doesn't run: the tables showed
    ; Windows' plain rows, without pictures, until a click. Painted again once the thread is over.
    SetTimer(RepaintWindows, -1)
}

; Every visible window of the app painted again, all its controls with it.
RepaintWindows() {
    for hwnd in WinGetList("ahk_pid " ProcessExist())
        DllCall("RedrawWindow", "ptr", hwnd, "ptr", 0, "ptr", 0, "uint", 0x485)  ; INVALIDATE ERASE ALLCHILDREN FRAME
}

; A hotkey in [Settings] that AutoHotkey doesn't know (err from Hotkey). True: put back the default keys.
; OK, the window's close button and Escape mean: close the app, so the file can be corrected.
AskDefaultKeys(err) {
    answer := false
    dlg := Gui("+AlwaysOnTop -MinimizeBox -MaximizeBox", "PoE2 CX Optimizer - hotkeys not valid")
    dlg.SetFont("s10", "Segoe UI")
    dlg.AddText("w420", 'The hotkeys set in PoE2-CX-Optimizer.ini are not valid: "' (err.Extra != "" ? err.Extra : err.Message)
        . '" is not a key name the app knows.`n`nUnder [Settings], KeyRead=' KeyRead " and KeyToggle=" KeyToggle
        . ". Key names such as F6, F7, Numpad5 or PgUp work.`n`nOK closes the app, so the file can be corrected. "
        . "Use default keys sets both hotkeys back to their defaults and starts the app again.")
    btnOk := dlg.AddButton("x" (dlg.MarginX + 420 - 248) " w90 Default", "OK")  ; both buttons at the right of the text
    btnOk.OnEvent("Click", (*) => dlg.Destroy())
    btnDefault := dlg.AddButton("x+8 w150", "Use default keys")
    btnDefault.OnEvent("Click", UseDefaults)
    dlg.OnEvent("Close", (*) => dlg.Destroy())
    dlg.OnEvent("Escape", (*) => dlg.Destroy())
    dlg.Show()
    WinWaitClose dlg.Hwnd
    return answer

    UseDefaults(*) {
        answer := true
        dlg.Destroy()
    }
}

; Button "Help": the documentation site, in the default browser.
OpenHelp() {
    static url := "https://gabortega.github.io/poe2-currency-exchange-optimizer/"
    try
        Run(url)
    catch
        SetStatus("Could not open the documentation. It is at " url)
}

SavePosition(*) {
    try {
        if (DllCall("IsWindowVisible", "ptr", Win.Hwnd) && WinGetMinMax(Win.Hwnd) = 0) {
            Win.GetPos(&x, &y)
            Win.GetClientPos(, , &w, &h)
            IniWrite(x "," y "," w "," h, IniPath, "Window", "Pos")
        }
    }
}

SetStatus(text) {
    TxtStatus.Value := text
}

; The status line while the start-up tasks run (StartUpLeft), the window greyed out.
LoadingText() => "Loading: " (Reader ? "preparing the item pictures for the screen reader, and " : "")
    . "fetching GGG's last hour of rates. The window is ready in a moment."

; One start-up task is done; after the last, the window comes back with the start text.
StartUpDone() {
    global StartUpLeft
    if (StartUpLeft > 0 && --StartUpLeft = 0)
        FreezeWindow(false), SetStatus(StartText())
}

; Greys out every control but the status line while the start-up tasks run, and gives each its state back after.
; Repainted at once: building the icon grids, the first task, lets nothing else run.
FreezeWindow(frozen) {
    static was := Map()
    if frozen {
        was := Map()
        for hwnd, control in Win
            if (control != TxtStatus)
                was[hwnd] := control.Enabled, control.Enabled := false
        DllCall("RedrawWindow", "ptr", Win.Hwnd, "ptr", 0, "ptr", 0, "uint", 0x185)   ; invalidate, erase, children, now
    } else
        for hwnd, enabled in was
            Win[hwnd].Enabled := enabled
}

; ================================================================ Buy and Sell lists, tickboxes

; Full name behind a line of the Buy and Sell lists, which show short names.
ItemAt(line, text) => line <= Items.Length ? Items[line] : text

ChooseItem(side, index) {
    global BuyName, SellName
    picked := Items[index]
    if (side = "buy") {
        if (picked = SellName)
            SellName := BuyName                     ; same item on both sides: trade places
        BuyName := picked
    } else {
        if (picked = BuyName)
            BuyName := SellName
        SellName := picked
    }
    SaveChoice()
    SelectItems()
    global RoutePage := 1
    RenderTable()
}

SwapItems() {
    global BuyName, SellName
    old := BuyName, BuyName := SellName, SellName := old
    SaveChoice()
    SelectItems()
    global RoutePage := 1
    RenderTable()
}

; Shows the current choice in both lists.
SelectItems() {
    for i, item in Items {
        if (item = BuyName)
            DdlBuy.Choose(i)
        if (item = SellName)
            DdlSell.Choose(i)
    }
}

ItemLabels() {
    labels := []
    for item in Items
        labels.Push(ShortName(item))
    return labels
}

; Adds a newly read item to both lists. The current choice stays as it is.
AddItem(name) {
    if InList(Items, name)
        return
    Items.Push(name)
    DdlBuy.Add([ShortName(name)])
    DdlSell.Add([ShortName(name)])
}

; Adds many items at once, after a fetch.
AddItems(names) {
    known := Map(), labels := []
    for name in Items
        known[name] := true
    for name in names
        if !known.Has(name) {
            Items.Push(name)
            labels.Push(ShortName(name))
        }
    if labels.Length {
        DdlBuy.Add(labels)
        DdlSell.Add(labels)
    }
}

; Back to the preset items only.
ResetItems() {
    global Items, BuyName, SellName
    Items := PresetItems.Clone()
    if (!InList(Items, BuyName) || !InList(Items, SellName))
        BuyName := DefaultBuy, SellName := DefaultSell
    for ddl in [DdlBuy, DdlSell] {
        ddl.Delete()
        ddl.Add(ItemLabels())
    }
    SelectItems()
}

; Clear button. No is the default, so Enter or Space cannot clear by accident.
ConfirmClear() {
    if (MsgBox("Clear all rates? This deletes the rates you typed, read from the screen and fetched, and cannot be undone.`n`n"
        . "The history in the Archived folder is kept.", "Clear rates", "YesNo Icon! Default2 Owner" Win.Hwnd) = "Yes")
        ClearRates("Rates cleared.")
}

; Applies a new percentage as soon as it is a valid number from 0 to 100.
ChangeRateGap(text) {
    if (StrReplace(Trim(text), ",", ".") = MaxRateGap || !SetRateGap(text))
        return
    RenderTable()
}

ChangeLoop(ctrl, *) {
    global LoopMode := ctrl.Value = 1
    IniWrite(LoopMode ? "1" : "0", IniPath, "Options", "Loop")
    DdlSell.Enabled := !LoopMode, BtnSwap.Enabled := !LoopMode
    global RoutePage := 1
    RenderTable()
}

; Tickbox "Max gold per trade": routes costing more for one round of trades leave the table.
ChangeGoldCap(ctrl, *) {
    global GoldCapOn := ctrl.Value = 1
    IniWrite(GoldCapOn ? "1" : "0", IniPath, "Options", "MaxGoldOn")
    global RoutePage := 1
    RenderTable()
}

; Its number field: a whole number of gold, above 0. Anything else waits for a usable number.
ChangeGoldLimit(text) {
    global GoldCap
    if (!IsInteger(text) || text <= 0 || text = GoldCap)
        return
    GoldCap := Integer(text)
    IniWrite(GoldCap, IniPath, "Options", "MaxGold")
    if GoldCapOn
        RenderTable()
}

; Switches between the averaged price and the single best row. No new read is needed.
ChangeAverage(ctrl, *) {
    global UseAverage := ctrl.Value = 1
    IniWrite(UseAverage ? "1" : "0", IniPath, "Options", "Average")
    RenderTable()
}
