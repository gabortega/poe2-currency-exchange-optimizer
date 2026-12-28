; UI.ahk  -  window, dialogs and wording for PoE2-CX-Optimizer.ahk
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib" folder, its local library. ScreenReader.ahk is optional.
;
; Shows what Core.ahk has stored and what Routing.ahk works out, and passes clicks
; on. Settings and shared data are globals set at the top of the main script.
;
; Critical: a timer or a click can normally interrupt a function halfway. Functions that fill
; or read a table are protected from that, or the table and its data would not match.
;
; Called by the main script, Core.ahk and Api.ahk: BuildWindow, RenderTable, RefreshAges, ToggleWindow,
; SavePosition, SetStatus, StartText, AskDefaultKeys, AddItem, AddItems, ResetItems, SelectItems, ShortName.
; Called by ScreenReader.ahk: SetStatus, AskName.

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
        , ["Trade step", "Sell", "Buy", "Ratio, sell : buy", "In stock", "Gold", "Note"])
    IconTable(StepList, StepCell)
    for i, width in [80, 230, 230, 120, 250, 80]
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
    Win.Show("x" x " y" y " w" w " h" h)
}

; Draws a thin frame around a section, from its first to its last control. Returns the
; four lines with their resize rules, see BuildWindow. w is the width of the frame.
AddFrame(target, w, first, last, moves, grows) {
    first.GetPos(, &top), last.GetPos(, &lastY, , &lastH)
    x := 8, y := top - 8, h := lastY + lastH + 8 - y
    line := (spot) => target.AddText(spot " Background4A4A54")
    return [
        [line("x" x " y" y " w" w " h1"), 0, moves, 1, 0],
        [line("x" x " y" (y + h - 1) " w" w " h1"), 0, moves + grows, 1, 0],
        [line("x" x " y" y " w1 h" h), 0, moves, 0, grows],
        [line("x" (x + w - 1) " y" y " w1 h" h), 1, moves, 0, grows]
    ]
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
; ScreenReader.ahk is there. Set at the end of the start-up, when the saved rates are loaded.
StartText() {
    toggle := " " KeyToggle " shows or hides this window."
    if !Reader {
        why := FileExist(A_ScriptDir "\Lib\ScreenReader.ahk") ? "the ScreenReader.ahk in the Lib folder is not the one for this script"
            : "Lib\ScreenReader.ahk not found"
        return "Screen capture is disabled, and so is the " KeyRead " hotkey: " why ". Add rates with Fetch Rates, or with Edit Rates > Create." toggle
    }
    if (RateBook.Count || ApiBook.Count)
        return "Choose what to buy and sell to compare routes. Press " KeyRead " in the game to read the pair on screen. Click a route to see its trades in detail." toggle
    return "No rates yet. Open the Currency Exchange in the game and press " KeyRead ", or use Fetch Rates." toggle
}

; Brings the window to the front, or hides it if it is already in front.
ToggleWindow() {
    if WinActive(Win.Hwnd) {
        Win.Hide()
        return
    }
    if (WinGetMinMax(Win.Hwnd) = -1)
        Win.Restore()
    Win.Show()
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

; ================================================================ route table

RenderTable() {
    before := Critical("On")                        ; see the note at the top
    sell := ShortName(SellName), buy := ShortName(BuyName)
    ; A loop is compared with doing nothing: 1 of the item stays 1.
    direct := LoopMode ? {v: 1, t: A_TickCount, sure: true, est: false, typed: false} : FindRate(SellName, BuyName)
    if LoopMode
        TxtDirect.Value := "Loop: start and finish with " buy ". Ratio is what you finish with : what you started with."
    else
        TxtDirect.Value := "Direct: " (direct
        ? Ratio(direct.v) "  (" buy " : " sell ")" (direct.est ? "  ~ estimated from the opposite trade" : "") (direct.source = "api" ? "  average of the last hour, from the API" : "") (direct.sure ? "" : "  ?")
        : IsRateExcluded(SellName, BuyName) ? "excluded in Edit Rates."
        : IsClosed(SellName, BuyName) ? "nobody is offering " buy " for " sell " at the moment."
        : "not read yet. Open Buying " buy ", Selling " sell ", then " HowToRead() ".")

    ; Routes that cannot deliver even one item are left out, and with "Max gold per trade" those that cost more; the
    ; direct trade is always shown. The route details say how many were left out, and why.
    found := SplitByStock(FindRoutes(LoopMode ? BuyName : SellName, BuyName))
    capped := GoldCapOn ? LimitGold(found.routes, GoldCap) : {routes: found.routes, hidden: 0}
    routes := capped.routes
    global Shown := {rows: [], pages: 1, sorted: SortRoutes(routes), routes: routes, direct: direct, hidden: found.hidden
        , overGold: capped.hidden, blocked: found.blocked}
    global NextSwitch := FindNextSwitch()
    FillRoutes()
    ShowSummary()
    if RatesUi
        FillRates()
    Critical(before)
}

; Shows another page of the route table. FillRoutes keeps the number within range.
TurnRoutes(page) {
    Critical
    global RoutePage := page
    FillRoutes()
    ShowSummary()                                   ; the top route of the new page, unless the picked one is on it
}

; Fills the route table with the current page of the sorted routes.
FillRoutes() {
    static PageSize := 50                           ; long lists are slow to fill
    global RoutePage, Rendering := true
    direct := Shown.direct, count := Shown.sorted.Length
    Shown.pages := Max(1, Ceil(count / PageSize))
    RoutePage := Max(1, Min(RoutePage, Shown.pages))
    skip := (RoutePage - 1) * PageSize
    Shown.rows := []
    LV.Opt("-Redraw")
    LV.Delete()
    Loop Min(PageSize, count - skip) {
        route := Shown.sorted[skip + A_Index]
        Shown.rows.Push(route)
        edge := direct && route.path.Length > 2 ? Format("{:+.1f}%", (route.v / direct.v - 1) * 100) : "-"
        LV.Add(RouteKey(route) == PickedRoute ? "Select Focus" : "", RouteName(route), Ratio(LoopMode ? 1 / route.v : route.v) (route.sure ? "" : " ?"), route.path.Length = 2 ? "direct" : edge, GoldText(route.gold), route.min, StockText(route.most), TradesText(route), ShowAge(route), RouteSources(route))
    }
    for i, title in ColumnTitles()
        LV.ModifyCol(i, , title)
    SizeColumns()
    LV.Opt("+Redraw")
    if (at := LV.GetNext(0))
        LV.Modify(at, "Vis")                        ; the picked route stays in sight
    RoutePager.text.Value := "Page " RoutePage " of " Shown.pages
    RoutePager.first.Enabled := RoutePager.back.Enabled := RoutePage > 1
    RoutePager.next.Enabled := RoutePager.last.Enabled := RoutePage < Shown.pages
    Rendering := false
}

; Changes only the ages that differ. The route details are drawn again when an age changed,
; because a rate that has become old is flagged there.
RefreshAges() {
    Critical
    if (Rendering || (RatesUi && RatesUi.filling))
        return
    if (NextSwitch && A_TickCount >= NextSwitch) {  ; other rates count from now on
        RenderTable()
        return
    }
    if RatesUi
        for i, row in RatesUi.rows
            if (RatesUi.list.GetText(i, 9) != ShowAge(row.rate))
                RatesUi.list.Modify(i, "Col9", ShowAge(row.rate))
    changed := false
    for i, route in Shown.rows {
        age := ShowAge(route)
        if (LV.GetText(i, 8) != age) {
            LV.Modify(i, "Col8", age)
            changed := true
        }
    }
    if changed
        ShowSummary()
}

ColumnTitles() {
    titles := ["Route", LoopMode ? "Start : end" : "Buy : sell", LoopMode ? "Profit" : "vs direct", "Gold per trade", "Min stock", "Max stock", "Trades, sell : buy", "Age", "Source"]
    titles[SortColumn] .= SortDown ? " " Chr(0x25BC) : " " Chr(0x25B2)
    return titles
}

; The short columns keep their width. A wider table gives its space to Route and Trades.
SizeColumns() {
    LV.GetPos(, , &listW)
    widths := [202, 76, 84, 100, 72, 72, 120, 44, 60], extra := listW - 14
    for width in widths
        extra -= width
    if (extra > 0) {
        widths[1] += Round(extra * 0.5)
        widths[7] += Round(extra * 0.5)
    }
    for i, width in widths
        LV.ModifyCol(i, width)
}

; Items whose pictures belong in a cell of the route table, 0 for the other columns.
RouteCell(row, column) {
    if (row > Shown.rows.Length || (column != 1 && column != 7))
        return 0
    if (column = 1)
        return Shown.rows[row].path
    pieces := []
    for part in TradeParts(Shown.rows[row])
        pieces.Push({before: (A_Index = 1 ? "" : ",   ") part.count "x ", item: part.item, after: part.ratio})
    return pieces
}

; The same for the table in Edit Rates.
RateCell(row, column) {
    if (!RatesUi || (column != 2 && column != 3) || row > RatesUi.rows.Length)
        return 0
    return [column = 2 ? RatesUi.rows[row].get : RatesUi.rows[row].give]
}

; Full name behind a line of the Buy and Sell lists, which show short names.
ItemAt(line, text) => line <= Items.Length ? Items[line] : text

; First click on a header puts the most useful end on top; clicking again reverses it.
SortBy(column) {
    global SortColumn, SortDown
    if (column < 1 || column > 9)
        return
    SortDown := column = SortColumn ? !SortDown : (column = 2 || column = 3 || column = 6 || column = 7)
    SortColumn := column
    global RoutePage := 1
    RenderTable()
}

; Sorts by the real numbers behind the column, not by the text shown.
; Routes with an unknown gold cost stay at the bottom when sorting by gold.
SortRoutes(routes) => SortList(routes, GoesBefore)

GoesBefore(a, b) {
    if (SortColumn = 1) {
        order := StrCompare(RouteName(a), RouteName(b))
        return SortDown ? order > 0 : order < 0
    }
    x := SortKey(a), y := SortKey(b)
    if (x = "" || y = "")
        return x != "" && y = ""
    if (SortColumn = 9) {
        order := StrCompare(x, y)
        return SortDown ? order > 0 : order < 0
    }
    return SortDown ? x > y : x < y
}

SortKey(route) {
    switch SortColumn {
        case 4: return route.gold
        case 5: return route.min
        case 6: return route.most
        case 7: return route.steps[1].v
        case 8: return -route.t                     ; age: larger means older
        case 9: return RouteSources(route)
        default: return route.v                     ; ratio and vs direct share one order
    }
}

; A click on a row (or the arrow keys): that route is shown in detail, also after the table is filled again.
PickRow(list, row, selected) {
    global PickedRoute
    if Rendering
        return
    at := list.GetNext(0)
    PickedRoute := at && at <= Shown.rows.Length ? RouteKey(Shown.rows[at]) : ""
    ShowSummary()
}

; ================================================================ the route in detail

; The route clicked in the table, or the top one: what it gives, each trade with its stock and gold, the stock it
; needs and allows, and the trade that runs short. The table's order decides which route is on top.
ShowSummary() {
    route := 0
    for row in Shown.rows
        if (RouteKey(row) == PickedRoute)
            route := row
    if (!route && Shown.rows.Length)
        route := Shown.rows[1]
    head := route ? RouteHead(route) : LoopMode ? "No loop from " Named(BuyName) " yet. It needs three linked pairs, such as "
        . Named(BuyName) " with two other items, and those two with each other."
        : "No route from " Named(SellName) " to " Named(BuyName) " yet. Read more pairs that involve either of them."
    if Shown.hidden
        head .= "  (" Shown.hidden " left out: too little stock)"
    if Shown.overGold
        head .= "  (" Shown.overGold " left out: over " GoldCap " gold per trade)"
    SetRich(TxtRoute, head)
    SetRich(TxtMin, StartNeeded(route))
    FillSteps(route ? StepRows(route) : [])
    ; Red when stock limits the route, grey when there is plenty.
    SetRich(TxtWarn, OutputText(route), route && route.most != "" && route.most >= OutputCap ? 0xA3A7A9 : 0x6B6BFF)
}

; First line: the route and what it gives; second line: what to check before trading on it.
RouteHead(route) {
    direct := Shown.direct, buy := Named(BuyName), sell := Named(SellName)
    text := RouteNamed(route) ":  "
    if LoopMode
        text .= Format("{:+.1f}%", (route.v - 1) * 100) " (start : end " Ratio(1 / route.v) ")"  ; as the table's column
    else {
        text .= Ratio(route.v) " (" buy " : " sell ")"
        text .= route.path.Length = 2 ? ", the direct trade"
            : direct ? ", " Format("{:+.1f}%", (route.v / direct.v - 1) * 100) " against the direct trade" : ", direct rate unknown"
    }
    if (route.gold != "")
        text .= ", " GoldText(route.gold) " gold per trade"
    notes := ""
    if UsesApi(route)
        notes .= "  Prices from GGG are last hour's averages, not offers: " HowToRead() " for these pairs in the game before trading."
    if !route.sure
        notes .= "  A rate marked ? was read with doubts: " HowToRead() " again."
    if !IsFresh(route)
        notes .= "  A rate is old: " HowToRead() " again."
    for step in route.steps
        if step.est {
            notes .= "  ~ marks a rate estimated from the opposite trade, without stock."
            break
        }
    return text "." (notes = "" ? "" : "`n" Trim(notes))
}

; One row per trade of a route, starting with the min stock: what to sell and buy (with the items, for the icons), the
; ratio (sold : bought), the stock of the item received, the gold. The trade whose stock limits Max stock is marked.
StepRows(route) {
    limiter := route.most != "" && route.most < OutputCap ? LimitingStep(route) : 0
    rows := []
    for i, part in TradeParts(route) {
        step := route.steps[i], getting := route.path[i + 1]
        rows.Push({give: part.item, get: getting, cells: [i, part.count "x " ShortName(part.item)
            , part.bought "x " ShortName(getting), part.ratio
            , step.cap = "" ? "unknown" : CountText(step.cap * step.v) "x " ShortName(getting)
            , GoldCosts.Has(getting) ? GoldText(part.bought * GoldCosts[getting]) : "?"
            , i = limiter ? "runs short first: limits Max stock" : ""]})
    }
    return rows
}

; Fills the table of trades, unless it already shows these rows (RefreshAges calls ShowSummary every 15 s).
FillSteps(rows) {
    static shown := ""
    global StepRowsShown := rows
    text := ""
    for row in rows
        for cell in row.cells
            text .= cell "`t"
    if (text == shown)
        return
    shown := text
    StepList.Opt("-Redraw")
    StepList.Delete()
    for row in rows
        StepList.Add("", row.cells*)
    StepList.ModifyCol(7, "AutoHdr")                ; the note takes the rest of the width
    StepList.Opt("+Redraw")
}

; Icons in the table of trades: the item given and the item received, after their amount.
StepCell(row, column) {
    if (row > StepRowsShown.Length || (column != 2 && column != 3 && column != 5) || StepRowsShown[row].cells[column] = "unknown")
        return 0
    item := column = 2 ? StepRowsShown[row].give : StepRowsShown[row].get   ; Get and In stock: the item received
    amount := StrSplit(StepRowsShown[row].cells[column], " ")[1]
    return [{before: amount "  ", item: item, after: ItemIcon(item) ? ShortName(item) : ""}]
}

; How many items to have before starting a route, so that every trade can be completed.
; Trades are in whole items, so with less, one of them would give nothing.
StartNeeded(route) {
    if !route
        return ""
    text := "Min stock: have at least " route.min "x " Named(route.path[1]) " to complete every trade, which gives "
        . EndAmount(route.steps, route.min) "x " Named(route.path[route.path.Length])
    text .= route.gold = "" ? "." : " for " GoldText(route.gold) " gold in total."
    if (LoopMode && route.v > 1) {
        profit := MinForProfit(route)
        text .= profit ? " For a profit in whole items, start with " profit "." : " Rounding to whole items leaves no profit up to 10000."
    }
    return text
}

; The most of the final item a route can deliver with the counted stock, and the trade
; that limits it. Stock is in the item received, like the Stock column in the game.
OutputText(route) {
    if !route
        return ""
    final := Named(route.path[route.path.Length])
    if (route.most = "")
        return "Max stock: unknown, because the stock of some pairs is missing. To add it, " HowToRead() " again."
    if (route.most >= OutputCap)
        return "Max stock: " Times(StockText(route.most)) " " final
    limiter := LimitingStep(route)
    step := route.steps[limiter]
    getting := Named(route.path[limiter + 1])
    return "Max stock: " Times(StockText(route.most)) " " final ". Limited by " Named(route.path[limiter])  ; the route is named above
        . " > " getting ", with " CountText(step.cap * step.v) "x " getting " in stock."
}

; RouteName with each item's picture, for the route details (Named, Icons.ahk).
RouteNamed(route) {
    text := ""
    for item in route.path
        text .= (text = "" ? "" : " > ") Named(item)
    return text
}

; ================================================================ Buy and Sell lists, tickboxes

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
        . "The history in the archived folder is kept.", "Clear rates", "YesNo Icon! Default2 Owner" Win.Hwnd) = "Yes")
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

; ================================================================ saved rates window

; Lists every stored rate, one line per direction. The buttons below it work on
; the list. Edits, deletions, refreshes ("pending") and Exclude ticks ("ticks") wait until OK or
; Apply, and Cancel drops them.
ShowRates() {
    global RatesUi
    if RatesUi {
        RatesUi.dlg.Show()
        return
    }
    dlg := Gui("+Resize +Owner" Win.Hwnd, "Edit Rates")
    dlg.BackColor := "1B1B1F"
    dlg.SetFont("s10 cE8E6E3", "Segoe UI")
    dlg.MarginX := 18, dlg.MarginY := 16            ; room for the frames around the sections
    field := " Background2A2A30"
    view := {dlg: dlg, rows: [], key: "", column: 2, down: false, editing: false, loaded: "", pending: Map()
        , ticks: ExcludedRates.Clone(), found: "", matches: [], filling: false
        , page: 1, pages: 1, searchIn: LoadSearchIn()
        , hideApi: IniRead(IniPath, "Options", "HideApiRates", "0") = "1"}

    ; ---- section 1: search, table and what can be done with it
    dlg.AddText("xm ym+4", "Search")
    view.search := dlg.AddEdit("x+8 yp-4 w320" field)
    view.search.OnEvent("Change", (*) => TurnPage(1))
    dlg.SetFont(, "Segoe MDL2 Assets")              ; the icon font of Windows, E71C is a funnel
    btnFilter := dlg.AddButton("x+6 yp-1 w32 h27", Chr(0xE71C))
    btnFilter.OnEvent("Click", (ctrl, *) => ShowSearchMenu(ctrl))
    dlg.SetFont(, "Segoe UI")
    ShowSearchHint(view)
    chkApi := dlg.AddCheckbox("x+12 yp+5 " (view.hideApi ? "Checked" : ""), "Hide API rates")
    chkApi.OnEvent("Click", HideApiRates)
    view.count := dlg.AddText("x+16 yp w330 cA9A7A3")
    view.list := dlg.AddListView("xm y+12 w1414 r16 NoSort Checked Background24242A cE8E6E3"
        , ["Exclude?", "Buying", "Selling", "Best row", "Average", "Stock", "Gold per unit", "Group (buy)", "Age", "Source"])
    IconTable(view.list, RateCell, 1)
    AddHeaderTick(view.list)
    view.list.OnEvent("ItemCheck", (*) => TickRates())
    view.list.OnEvent("ItemSelect", (*) => (Critical("On"), PickRate()))
    view.list.OnEvent("DoubleClick", (*) => EditRate())
    view.list.OnEvent("ColClick", (ctrl, column) => SortRates(column))

    btnCreate := dlg.AddButton("xm y+8 w80", "Create")
    btnCreate.OnEvent("Click", (*) => ManualEntry())
    view.edit := dlg.AddButton("x+8 w80", "Edit")
    view.edit.OnEvent("Click", (*) => EditRate())
    view.remove := dlg.AddButton("x+8 w80", "Delete")
    view.remove.OnEvent("Click", (*) => DeleteRates())
    view.refresh := dlg.AddButton("x+8 w80", "Refresh")
    view.refresh.OnEvent("Click", (*) => RefreshRates(false))
    view.refreshAll := dlg.AddButton("x+8 w90", "Refresh All")
    view.refreshAll.OnEvent("Click", (*) => RefreshRates(true))
    btnNone := dlg.AddButton("x+8 w90", "Exclude All")
    btnNone.OnEvent("Click", (*) => TickAll(true))
    btnAll := dlg.AddButton("x+8 w90", "Include All")
    btnAll.OnEvent("Click", (*) => TickAll(false))
    view.first := dlg.AddButton("x1146 yp w36", "<<")
    view.first.OnEvent("Click", (*) => TurnPage(1))
    view.back := dlg.AddButton("x+8 w36", "<")
    view.back.OnEvent("Click", (*) => TurnPage(RatesUi.page - 1))
    view.pageText := dlg.AddText("x+8 yp+5 w110 Center", "")
    view.next := dlg.AddButton("x+8 yp-5 w36", ">")
    view.next.OnEvent("Click", (*) => TurnPage(RatesUi.page + 1))
    view.last := dlg.AddButton("x+8 w36", ">>")
    view.last.OnEvent("Click", (*) => TurnPage(RatesUi.pages))

    ; ---- section 2: the selected rate
    view.title := dlg.AddText("xm y+24 w1414 cE8C46A")
    lblRatio := dlg.AddText("xm y+12", "Ratio (Buying : Selling)")
    view.a := dlg.AddEdit("x+8 yp-4 w80" field)
    lblColon := dlg.AddText("x+6 yp+4", ":")
    view.b := dlg.AddEdit("x+6 yp-4 w80" field)
    lblStock := dlg.AddText("x+16 yp+4", "Stock")
    view.stock := dlg.AddEdit("x+8 yp-4 w90" field)
    for box in [view.a, view.b, view.stock]
        box.OnEvent("Change", (*) => (Critical("On"), UpdateRateButtons()))

    ; ---- section 3: messages
    view.note := dlg.AddText("xm y+24 w1414 r2 cA9A7A3")

    btnOk := dlg.AddButton("x1186 y+18 w80 Default", "OK")
    btnOk.OnEvent("Click", (*) => ConfirmRates())
    btnCancel := dlg.AddButton("x+8 w80", "Cancel")
    btnCancel.OnEvent("Click", CloseRates)
    view.apply := dlg.AddButton("x+8 w80", "Apply")
    view.apply.OnEvent("Click", (*) => ApplyRates())
    dlg.OnEvent("Close", CloseRates)
    dlg.OnEvent("Escape", CloseRates)

    ; Share of the extra width and height added to x, y, width and height of each control.
    ; The table takes the extra space. Everything below it moves down, and the page
    ; buttons, OK, Cancel and Apply also stay at the right edge.
    rules := [[view.list, 0, 0, 1, 1], [view.title, 0, 1, 1, 0], [view.note, 0, 1, 1, 0]]
    for ctrl in [btnCreate, view.edit, view.remove, view.refresh, view.refreshAll, btnNone, btnAll, lblRatio, view.a, lblColon, view.b, lblStock, view.stock]
        rules.Push([ctrl, 0, 1, 0, 0])
    for ctrl in [view.first, view.back, view.pageText, view.next, view.last, btnOk, btnCancel, view.apply]
        rules.Push([ctrl, 1, 1, 0, 0])
    for part in [[view.search, btnCreate, 0, 1], [view.title, view.a, 1, 0], [view.note, view.note, 1, 0]]
        rules.Push(AddFrame(dlg, 1434, part*)*)
    dlg.MarginX := 8, dlg.MarginY := 8              ; from the frames to the edge of the window
    dlg.Show("Hide AutoSize")
    dlg.GetClientPos(, , &baseW, &baseH)
    places := []
    for rule in rules {
        rule[1].GetPos(&x, &y, &w, &h)
        places.Push({ctrl: rule[1], x: x, y: y, w: w, h: h, fx: rule[2], fy: rule[3], fw: rule[4], fh: rule[5]})
    }
    dlg.Opt("+MinSize" (baseW - 470) "x" (baseH - 160))
    dlg.OnEvent("Size", ResizeRates)

    RatesUi := view
    FillRates()
    if (RateBook.Count || ApiBook.Count)
        TellRates("Select a rate to edit, refresh or delete it. Tick Exclude? to keep a rate out of all routes. Changes are saved when you press OK or Apply.")
    else
        TellRates("No rates yet. Add one with Create, or close this window and " (Reader ? "press " KeyRead " in the game or " : "") "use Fetch Rates.")
    ShowOverApp(dlg)
    view.search.Focus()

    ResizeRates(g, state, w, h) {
        if (state = -1 || !RatesUi)
            return
        moreW := w - baseW, moreH := h - baseH
        for item in places {
            item.ctrl.Move(item.x + moreW * item.fx, item.y + moreH * item.fy, item.w + moreW * item.fw, item.h + moreH * item.fh)
            item.ctrl.Redraw()
        }
        SizeRateColumns()
    }
}

; Cancel, Esc and the X: closes, dropping anything not applied.
CloseRates(*) {
    global RatesUi
    dlg := RatesUi.dlg
    RatesUi := 0
    dlg.Destroy()
}

; OK: apply, then close. Enter in the search box must not close the window.
ConfirmRates() {
    if (RatesUi.dlg.FocusedCtrl = RatesUi.search)
        return
    if ApplyRates()
        CloseRates()
}

; Fills the table with the rates that match the search, keeping the selection.
; Every word has to appear in one of the places ticked in the filter menu, normally the two
; names: "vaal div" finds Vaal / Divine.
FillRates() {
    before := Critical("On")                        ; see the note at the top
    static PageSize := 100                          ; long lists are slow to fill
    words := StrSplit(Trim(RegExReplace(RatesUi.search.Value, "\s+", " ")), " ")
    rows := []
    all := AllRates()
    for key, rate in all {
        waiting := RatesUi.pending.Has(key) ? RatesUi.pending[key] : 0, gone := false
        if waiting {
            if !waiting.deleted
                rate := waiting.rate                ; shown as it will be
            else if ApiBook.Has(key)
                rate := ApiBook[key], waiting := 0, gone := true  ; the fetched one takes its place
            else
                continue
        }
        if (RatesUi.hideApi && SourceOf(rate) = "api") {
            if (gone || !RateBook.Has(key))
                continue
            rate := RateBook[key]                   ; your own, even if the fetched one counts now
        }
        names := StrSplit(key, "|")
        places := (RatesUi.searchIn["Buying"] ? names[2] "`n" : "") (RatesUi.searchIn["Selling"] ? names[1] "`n" : "")
        places .= (RatesUi.searchIn["Group (buy)"] ? GroupOf(names[2]).search "`n" : "")
            . (RatesUi.searchIn["Group (sell)"] ? GroupOf(names[1]).search : "")
        fits := true
        for word in words
            if (word != "" && !InStr(places, word))
                fits := false
        if fits
            rows.Push({key: key, give: names[1], get: names[2], rate: rate, change: waiting && !waiting.refresh ? "edited" : "", gold: GoldCosts.Has(names[2]) ? GoldCosts[names[2]] : ""
                , stock: rate.cap = "" ? "" : Round(rate.cap * rate.avg)})
    }
    found := rows.Length, RatesUi.matches := []     ; every match, also on other pages
    for row in rows
        RatesUi.matches.Push(row.key)
    rows := SortList(rows, RateGoesBefore)
    RatesUi.pages := Max(1, Ceil(found / PageSize))
    RatesUi.page := Max(1, Min(RatesUi.page, RatesUi.pages))
    sorted := rows, rows := [], skip := (RatesUi.page - 1) * PageSize
    Loop Min(PageSize, found - skip)
        rows.Push(sorted[skip + A_Index])
    list := RatesUi.list
    selected := Map(), at := 0                      ; kept when the list is rebuilt
    while (at := list.GetNext(at))
        selected[RatesUi.rows[at].key] := true
    RatesUi.filling := true, RatesUi.rows := rows
    list.Opt("-Redraw")
    list.Delete()
    for i, row in rows {
        rate := row.rate
        list.Add((selected.Has(row.key) || row.key = RatesUi.key ? "Select" : "") (RatesUi.ticks.Has(row.key) ? " Check" : ""), "", ShortName(row.get), ShortName(row.give)
            , rate.none ? "no trades" : Ratio(rate.best), rate.none ? "-" : Ratio(rate.avg)
            , row.stock = "" ? (rate.none ? "-" : "?") : row.stock
            , row.gold = "" ? "?" : row.gold
            , GroupOf(row.get).group
            , ShowAge(rate), (row.change != "" ? row.change : SourceName(SourceOf(rate))) (rate.sure ? "" : " ?"))
    }
    SizeRateColumns()
    list.Opt("+Redraw")
    RatesUi.filling := false
    RatesUi.found := found " of " all.Count " rates"
    RatesUi.pageText.Value := "Page " RatesUi.page " of " RatesUi.pages
    RatesUi.first.Enabled := RatesUi.back.Enabled := RatesUi.page > 1
    RatesUi.next.Enabled := RatesUi.last.Enabled := RatesUi.page < RatesUi.pages
    ShowWaiting()
    PickRate()
    Critical(before)
}

; Group of an item, such as Runes; empty texts for an item that is not in items.jsonl.
GroupOf(name) => ItemGroups.Has(name) ? ItemGroups[name] : {group: "", search: ""}

; ---- where the search looks: a Map with these names, each true or false

; The groups are those of the item being bought (buy) and of the item being sold (sell).
PlaceNames() => ["Buying", "Selling", "Group (buy)", "Group (sell)"]

LoadSearchIn() {
    saved := IniRead(IniPath, "Options", "SearchIn", "Buying,Selling")
    places := Map(), any := false
    for place in PlaceNames() {
        places[place] := InStr("," saved ",", "," place ",") > 0
        any := any || places[place]
    }
    if !any
        places["Buying"] := places["Selling"] := true
    return places
}

; The ticked places, such as "Buying, Selling".
SearchPlaces(searchIn, separator := ", ") {
    text := ""
    for place in PlaceNames()
        if searchIn[place]
            text .= (text = "" ? "" : separator) place
    return text
}

; Grey text in the empty search box.
ShowSearchHint(view) {
    hint := "Search in: " SearchPlaces(view.searchIn)
    Tell(view.search.Hwnd, 0x1501, 1, StrPtr(hint)) ; EM_SETCUEBANNER
}

; Filter button: a menu below it with a tick for every place.
ShowSearchMenu(ctrl) {
    choices := Menu()
    for place in PlaceNames() {
        choices.Add(place, (item, *) => ToggleSearchIn(item))
        if RatesUi.searchIn[place]
            choices.Check(place)
    }
    CoordMode "Menu", "Screen"
    WinGetPos(&x, &y, , &h, ctrl.Hwnd)
    choices.Show(x, y + h)
}

ToggleSearchIn(place) {
    if !RatesUi
        return
    RatesUi.searchIn[place] := !RatesUi.searchIn[place]
    if (SearchPlaces(RatesUi.searchIn) = "") {
        RatesUi.searchIn[place] := true
        TellRates("The search needs at least one ticked place.")
        return
    }
    IniWrite(SearchPlaces(RatesUi.searchIn, ","), IniPath, "Options", "SearchIn")
    ShowSearchHint(RatesUi)
    TellRates("The search now looks in: " SearchPlaces(RatesUi.searchIn) ".")
    TurnPage(1)
}

; Shows another page of the table. FillRates keeps the number within range.
TurnPage(page) {
    Critical
    if (KeepEdit() = -1)                            ; the edit needs correcting first
        return
    RatesUi.page := page
    FillRates()
}

; The numbers keep their width, the two names share the rest. At the width the window opens
; with, the longest item name fits.
SizeRateColumns() {
    RatesUi.list.GetPos(, , &w)
    widths := [98, 0, 0, 94, 94, 76, 106, 150, 72, 88], rest := w - 24  ; 24: scroll bar and border
    for width in widths
        rest -= width
    widths[2] := widths[3] := Max(rest // 2, 60)
    for i, width in widths
        RatesUi.list.ModifyCol(i, width)
    ShowHeaderTick(RatesUi.list)
}

; Order of the list, by number where the column has numbers.
RateGoesBefore(a, b) {
    x := RateSortKey(a), y := RateSortKey(b)
    if (x = "" || y = "")                           ; unknown values stay at the bottom
        return x != "" && y = ""
    order := IsNumber(x) && IsNumber(y) ? (x < y ? -1 : x > y ? 1 : 0) : StrCompare(x, y)
    return RatesUi.down ? order > 0 : order < 0
}

RateSortKey(row) {
    switch RatesUi.column {
        case 1: return (RatesUi.ticks.Has(row.key) ? "a|" : "b|") row.get "|" row.give  ; ticked first
        case 2: return row.get "|" row.give
        case 3: return row.give "|" row.get
        case 4: return row.rate.none ? "" : row.rate.best
        case 5: return row.rate.none ? "" : row.rate.avg
        case 6: return row.stock
        case 7: return row.gold
        case 8: return GroupOf(row.get).group = "" ? "" : GroupOf(row.get).group "|" row.get "|" row.give
        case 9: return A_TickCount - row.rate.t
        default: return SourceName(SourceOf(row.rate))
    }
}

SortRates(column) {
    RatesUi.down := column = RatesUi.column ? !RatesUi.down : false
    RatesUi.column := column
    TurnPage(1)
}

; Compares the ticks in the list with those known. They count from OK or Apply on.
TickRates() {
    Critical
    if (!RatesUi || RatesUi.filling)
        return
    for i, row in RatesUi.rows {
        ticked := RatesUi.list.GetNext(i - 1, "Checked") = i
        if (ticked = RatesUi.ticks.Has(row.key))
            continue
        if ticked
            RatesUi.ticks[row.key] := true
        else
            RatesUi.ticks.Delete(row.key)
    }
    ShowWaiting()
    UpdateRateButtons()
}

; Works in both tables. Space, or a click on the tickbox of one of several selected rows,
; changes all of them. The tickbox in the header changes the whole page. Ctrl+A selects the
; whole page. Everything else is left to Windows.
TickInput(wParam, lParam, msg, hwnd) {
    parent := DllCall("GetParent", "ptr", hwnd, "ptr")  ; the table, if this is its header
    if (RatesUi && (hwnd = RatesUi.list.Hwnd || parent = RatesUi.list.Hwnd) && !RatesUi.filling)
        list := RatesUi.list
    else
        return
    if (hwnd != list.Hwnd) {
        if (msg = 0x100 || hwnd != HeaderOf(list) || !OnHeaderTick(hwnd, lParam) || !list.GetCount())
            return                                  ; other clicks sort or resize
        TickRows(list, !IsPageTicked(list), true)
        return 0
    }
    if (msg = 0x100) {
        if (wParam = 0x41 && GetKeyState("Ctrl") && !GetKeyState("Alt")) {  ; Ctrl+A
            list.Modify(0, "Select")                ; 0: every row
            return 0
        }
        if (wParam != 0x20 || !list.GetCount("Selected"))
            return
        if !(lParam & 0x40000000)                   ; not again while the key is held down
            TickRows(list, !AllSelectedTicked(list))
        return 0
    }
    ; A click. Where is it: row, column, and the right edge of the first column?
    x := lParam << 48 >> 48, y := lParam << 32 >> 48
    hit := Buffer(24, 0), NumPut("int", x, "int", y, hit)
    Tell(list.Hwnd, 0x1039, 0, hit.Ptr)             ; LVM_SUBITEMHITTEST
    row := NumGet(hit, 12, "int") + 1
    if (row < 1 || row > list.GetCount() || NumGet(hit, 16, "int") != 0)
        return                                      ; not in the Exclude column
    area := Buffer(16, 0)
    Tell(list.Hwnd, 0x1038, row - 1, area.Ptr)      ; LVM_GETSUBITEMRECT
    left := NumGet(area, 0, "int"), right := left + Tell(list.Hwnd, 0x101D, 0, 0)  ; LVM_GETCOLUMNWIDTH
    if (x >= right - Scaled(26)) {                  ; on the tickbox
        list.Focus()
        exclude := !IsTicked(list, row)
        if (list.GetNext(row - 1) = row && list.GetCount("Selected") > 1)
            TickRows(list, exclude)
        else
            list.Modify(row, exclude ? "Check" : "-Check")  ; the ItemCheck event does the rest
        return 0
    }
    if (x < left + Scaled(24)) {
        ; Windows still has its own, unseen tickbox here. Pass the click on beside it, so
        ; that it selects the row as anywhere else.
        DllCall("SendMessageW", "ptr", hwnd, "uint", msg, "ptr", wParam, "ptr", ((left + Scaled(36)) & 0xFFFF) | ((y & 0xFFFF) << 16))
        return 0
    }
}

; Pixels at the Windows scaling in use.
Scaled(size) => Round(size * A_ScreenDPI / 96)

IsTicked(list, row) => list.GetNext(row - 1, "Checked") = row

AllSelectedTicked(list) {
    at := 0
    while (at := list.GetNext(at))
        if !IsTicked(list, at)
            return false
    return true
}

; ---- tickbox in the header of the Exclude column

HeaderOf(list) => Tell(list.Hwnd, 0x101F, 0, 0)     ; LVM_GETHEADER

; The header gets the pictures of the tickboxes, as Windows has its own only at the left.
AddHeaderTick(list) {
    boxes := Tell(list.Hwnd, 0x1002, 2, 0)          ; LVM_GETIMAGELIST: 0 is empty, 1 is ticked
    Tell(HeaderOf(list), 0x1208, 0, boxes)          ; HDM_SETIMAGELIST
}

; Shows the tickbox to the right of the title, ticked when every row of the page is.
ShowHeaderTick(list) {
    wide := A_PtrSize = 8
    column := Buffer(wide ? 72 : 48, 0)             ; HDITEM, only its format and picture are used
    NumPut("uint", 0x24, column)
    if !Tell(HeaderOf(list), 0x120B, 0, column.Ptr) ; HDM_GETITEM
        return
    at := wide ? 28 : 20, style := NumGet(column, at, "int")
    pic := wide ? 40 : 28, picture := NumGet(column, pic, "int")
    newStyle := (style & ~3) | 1 | 0x800 | 0x1000 ; to the right, with a picture, after the text
    newPicture := IsPageTicked(list) ? 1 : 0
    if (newStyle != style || newPicture != picture) {
        NumPut("int", newStyle, column, at), NumPut("int", newPicture, column, pic)
        Tell(HeaderOf(list), 0x120C, 0, column.Ptr) ; HDM_SETITEM
    }
}

IsPageTicked(list) {
    Loop list.GetCount()
        if !IsTicked(list, A_Index)
            return false
    return list.GetCount() > 0
}

; True if a click on the header, at the position in lParam, is on its tickbox.
OnHeaderTick(head, lParam) {
    area := Buffer(16, 0)
    Tell(head, 0x1207, 0, area.Ptr)                 ; HDM_GETITEMRECT of the first column
    x := lParam << 48 >> 48, right := NumGet(area, 8, "int")
    return x >= right - Scaled(28) && x < right - Scaled(5)  ; the edge itself resizes the column
}

; Changes the selected rows, or with "whole" every row of the page. Only Edit Rates has tickboxes now.
TickRows(list, exclude, whole := false) => TickSelected(exclude, whole)

NextRow(list, at, whole) => !whole ? list.GetNext(at) : at < list.GetCount() ? at + 1 : 0

; The same for rates in Edit Rates, where OK or Apply is still needed.
TickSelected(exclude, whole) {
    Critical
    changed := 0, at := 0
    RatesUi.filling := true
    while (at := NextRow(RatesUi.list, at, whole)) {
        key := RatesUi.rows[at].key
        if (RatesUi.ticks.Has(key) = exclude)
            continue
        changed += 1
        if exclude
            RatesUi.ticks[key] := true
        else
            RatesUi.ticks.Delete(key)
        RatesUi.list.Modify(at, exclude ? "Check" : "-Check")
    }
    RatesUi.filling := false
    ShowWaiting()
    UpdateRateButtons()
    TellRates((changed = 1 ? "1 rate" : changed " rates") " will be " (exclude ? "excluded" : "included again") " when you press OK or Apply.")
}

; Tickbox "Hide API rates": the table shows only rates of your own.
HideApiRates(ctrl, *) {
    Critical
    if (KeepEdit() = -1) {                          ; the edit needs correcting first
        ctrl.Value := !ctrl.Value
        return
    }
    RatesUi.hideApi := ctrl.Value = 1
    IniWrite(RatesUi.hideApi ? "1" : "0", IniPath, "Options", "HideApiRates")
    LoadRate(0)                                     ; the selected pair may show another rate now
    TurnPage(1)
}

; Exclude All and Include All: for every rate, or for those left by the search and by
; "Hide API rates".
TickAll(exclude) {
    Critical
    filtered := Trim(RatesUi.search.Value) != "" || RatesUi.hideApi
    changed := 0
    for key in RatesUi.matches {
        if (RatesUi.ticks.Has(key) = exclude)
            continue
        changed += 1
        if exclude
            RatesUi.ticks[key] := true
        else
            RatesUi.ticks.Delete(key)
    }
    if (!exclude && !filtered)                     ; also ticks of rates that were deleted since
        RatesUi.ticks.Clear()
    FillRates()
    UpdateRateButtons()
    TellRates((changed = 1 ? "1 rate" : changed " rates") (filtered ? " in this view" : "")
        . " will be " (exclude ? "excluded" : "included again") " when you press OK or Apply.")
}

; Exclude ticks that differ from what is saved.
CountTicks() {
    count := 0
    for key, unused in RatesUi.ticks
        count += !ExcludedRates.Has(key)
    for key, unused in ExcludedRates
        count += !RatesUi.ticks.Has(key)
    return count
}

CountWaiting() => RatesUi.pending.Count + CountTicks()

ShowWaiting() {
    waiting := CountWaiting()
    RatesUi.count.Value := RatesUi.found (waiting ? ", " waiting " not applied yet" : "")
    ShowHeaderTick(RatesUi.list)
}

; Shows the selected rate in the fields. An edit in progress is kept as pending when
; another rate is selected.
PickRate() {
    if !RatesUi
        return
    count := RatesUi.list.GetCount("Selected")
    row := count = 1 ? RatesUi.rows[RatesUi.list.GetNext(0)] : 0
    key := row ? row.key : ""
    if (key != "" && key = RatesUi.key) {
        UpdateRateButtons()
        return
    }
    kept := KeepEdit()
    LoadRate(row)
    RatesUi.title.Value := row ? "Buying " row.get " with " row.give (IsFetched(row) ? "  (fetched from GGG, cannot be edited or deleted)" : "") : count ? count " rates selected" : "Select a rate to edit it, or several to delete them."
    UpdateRateButtons()
    if (kept = 1)
        FillRates()                                 ; show the kept edit in the list
}

; Puts a rate into the fields, or empties them. Fields stay locked until Edit.
LoadRate(row) {
    best := row ? row.rate.best : 0
    RatesUi.key := row ? row.key : "", RatesUi.editing := false
    RatesUi.a.Value := !best ? "" : best >= 1 ? Plain(best) : 1
    RatesUi.b.Value := !best ? "" : best >= 1 ? 1 : Plain(1 / best)
    RatesUi.stock.Value := row ? row.stock : ""
    RatesUi.loaded := RateFields()
}

RateFields() => RatesUi.a.Value "|" RatesUi.b.Value "|" RatesUi.stock.Value

IsEdited() => RatesUi.editing && RateFields() != RatesUi.loaded

HasRateChanges() => CountWaiting() > 0 || IsEdited()

UpdateRateButtons() {
    if !RatesUi
        return
    count := RatesUi.list.GetCount("Selected")
    RatesUi.edit.Enabled := count = 1 && !IsFetched(RatesUi.rows[RatesUi.list.GetNext(0)])
    own := false, removable := false, at := 0       ; fetched rates can be neither refreshed nor deleted
    while (at := RatesUi.list.GetNext(at)) {
        own := own || RateBook.Has(RatesUi.rows[at].key)
        removable := removable || !IsFetched(RatesUi.rows[at])
    }
    RatesUi.remove.Enabled := removable
    RatesUi.refresh.Enabled := own
    RatesUi.refreshAll.Enabled := RateBook.Count > 0
    RatesUi.apply.Enabled := HasRateChanges()
    for box in [RatesUi.a, RatesUi.b, RatesUi.stock]
        box.Enabled := RatesUi.editing
}

; True if the rate shown in a row of the list came from GGG.
IsFetched(row) => SourceOf(row.rate) = "api"

; Edit button or double-click: unlocks the fields for the selected rate. Fetched rates
; stay as GGG published them.
EditRate() {
    Critical
    if (RatesUi.key = "" || RatesUi.list.GetCount("Selected") != 1)
        return
    if IsFetched(RatesUi.rows[RatesUi.list.GetNext(0)]) {
        TellRates("Rates fetched from GGG cannot be edited. To use your own rate for this pair, add it with Create.")
        return
    }
    RatesUi.editing := true
    UpdateRateButtons()
    TellRates("Change the ratio or stock, then press OK or Apply. Stock is in the item you are buying, and optional.")
    RatesUi.a.Focus()
}

; Moves the edit in the fields to pending. Returns 1 if kept, 0 if there was none,
; -1 if the numbers are not valid.
KeepEdit() {
    if !IsEdited()
        return 0
    row := TypedRow(RatesUi.a.Value, RatesUi.b.Value, RatesUi.stock.Value)
    if !row {
        TellRates("That edit was not accepted. Fill in both numbers, such as 24 : 1, with at most 2 decimals and a whole number for stock.", true)
        return -1
    }
    ; Counts as typed by hand, from now.
    rate := {rows: [row], offers: true, t: A_TickCount, sure: true, none: false, typed: true}
    Recount(rate)
    RatesUi.pending[RatesUi.key] := {deleted: false, refresh: false, rate: rate}
    RatesUi.loaded := RateFields()
    return 1
}

; Marks the selected rates for deletion. They leave the list now, the data on OK or Apply.
; Rates fetched from GGG are skipped.
DeleteRates() {
    Critical
    keys := [], skipped := 0, at := 0
    while (at := RatesUi.list.GetNext(at)) {
        if IsFetched(RatesUi.rows[at])
            skipped += 1
        else
            keys.Push(RatesUi.rows[at].key)
    }
    if !keys.Length
        return
    for key in keys
        RatesUi.pending[key] := {deleted: true, refresh: false}
    LoadRate(0)
    FillRates()
    TellRates((keys.Length = 1 ? "1 rate" : keys.Length " rates") " will be deleted when you press OK or Apply."
        . (skipped ? " " skipped " fetched from GGG left as they are." : ""))
}

; Confirms that rates of your own, read or typed, still hold: their age starts again at 0.
; Takes the selected rates, or all of them, also those the search hides. Rates fetched
; from GGG are left alone.
RefreshRates(everything) {
    Critical
    if (KeepEdit() = -1)
        return
    keys := []
    if everything {
        for key, unused in RateBook
            keys.Push(key)
    } else {
        at := 0
        while (at := RatesUi.list.GetNext(at))
            keys.Push(RatesUi.rows[at].key)
    }
    done := 0, skipped := 0
    for key in keys {
        if !RateBook.Has(key) {
            skipped += 1
            continue
        }
        if RatesUi.pending.Has(key) {               ; about to be deleted, or just edited
            if RatesUi.pending[key].deleted
                continue
            rate := RatesUi.pending[key].rate
            rate.t := A_TickCount
        } else {
            rate := RateBook[key].Clone()
            rate.t := A_TickCount
            RatesUi.pending[key] := {deleted: false, refresh: true, rate: rate}
        }
        done += 1
    }
    FillRates()
    if (RatesUi.list.GetCount("Selected") = 1)      ; a fetched rate may have given way to your own
        LoadRate(RatesUi.rows[RatesUi.list.GetNext(0)])
    UpdateRateButtons()
    TellRates((done = 1 ? "1 rate" : done " rates") " will count as read just now when you press OK or Apply."
        . (skipped ? " " skipped " fetched from GGG left as they are." : ""))
}

; Writes all pending changes. False if the edit in the fields is not valid.
ApplyRates() {
    Critical
    if (KeepEdit() = -1)
        return false
    if !CountWaiting()
        return true
    changes := RatesUi.pending, done := CountTicks(), doubtful := ""
    SaveExcludedRates(RatesUi.ticks)
    RatesUi.pending := Map()
    for key, change in changes {
        if (!RateBook.Has(key) && !ApiBook.Has(key)) ; cleared in the meantime
            continue
        if (change.refresh && RateBook.Has(key) && RateBook[key].t > change.rate.t)
            continue                                ; read again in the meantime: keep the new values
        names := StrSplit(key, "|"), done += 1
        if change.deleted
            DeleteRate(key)
        else
            SetRate(names[1], names[2], change.rate)
    }
    for key, change in changes {
        names := StrSplit(key, "|")
        there := FindRate(names[1], names[2]), back := FindRate(names[2], names[1])
        if (!change.deleted && there && back && !back.est && there.v * back.v > 1.0001)
            doubtful := ShortName(names[2]) " / " ShortName(names[1])
    }
    RatesUi.editing := false
    RenderTable()                                   ; also refreshes this window
    if (doubtful != "")
        TellRates("Applied. Check " doubtful ": with the opposite rate, trading back and forth would make a profit.", true)
    else
        TellRates(done = 1 ? "1 change applied." : done " changes applied.")
    return true
}

TellRates(text, problem := false) {
    RatesUi.note.SetFont(problem ? "cFF6B6B" : "cA9A7A3")
    RatesUi.note.Value := text
}

; ================================================================ dialogs

; Adds a pair by typing what the exchange shows, in the same layout as the game.
; Stays open after saving, so several pairs can be entered in a row.
ManualEntry() {
    static dlg := 0
    if dlg {                                        ; already open
        dlg.Show()
        return
    }
    names := KnownNames.Clone()
    for list in [Items, LearnedNames]
        for name in list
            if !InList(names, name)
                names.Push(name)

    dlg := Gui("-MinimizeBox -MaximizeBox +Owner" Win.Hwnd, "Create Rate")
    dlg.BackColor := "1B1B1F"
    dlg.SetFont("s10 cE8E6E3", "Segoe UI")
    dlg.MarginX := 18, dlg.MarginY := 16            ; room for the frames around the sections
    field := " Background2A2A30"

    ; ---- section 1: the two items
    lblWant := dlg.AddText("xm w290", "Buying")
    dlg.AddText("x+10 w280", "Selling")
    picWant := dlg.AddPicture("xm y+8 w20 h20")
    cbWant := dlg.AddComboBox("x+6 yp-3 w259 r15 Sort" field ComboStyle(), names)
    picHave := dlg.AddPicture("x+15 yp+3 w20 h20")
    cbHave := dlg.AddComboBox("x+6 yp-3 w254 r15 Sort" field ComboStyle(), names)
    for box in [cbWant, cbHave]
        IconCombo(box, (line, text) => text, 0x302A2A, 0xE3E6E8)
    cbWant.OnEvent("Change", (*) => ShowPicture(picWant, cbWant))
    cbHave.OnEvent("Change", (*) => ShowPicture(picHave, cbHave))

    ; ---- section 2: the trades and messages
    lblAvail := dlg.AddText("xm y+24 w580", "Available Trades, first row:  ratio (Buying : Selling) and stock")
    avA := dlg.AddEdit("xm y+6 w80" field), dlg.AddText("x+6 yp+4", ":")
    avB := dlg.AddEdit("x+6 yp-4 w80" field), avS := dlg.AddEdit("x+30 w110" field)
    dlg.AddText("xm y+12 w580", "Competing Trades, first row (optional):  ratio and stock")
    coA := dlg.AddEdit("xm y+6 w80" field), dlg.AddText("x+6 yp+4", ":")
    coB := dlg.AddEdit("x+6 yp-4 w80" field), coS := dlg.AddEdit("x+30 w110" field)
    note := dlg.AddText("xm y+14 w580 r2 cA9A7A3", "Stock is optional. Without Competing Trades, selling back is only estimated, without stock.")
    btnSave := dlg.AddButton("x420 y+18 w90 Default", "Save")
    btnSave.OnEvent("Click", SaveEntry)
    btnClose := dlg.AddButton("x+8 w90", "Close")
    btnClose.OnEvent("Click", CloseEntry)
    for part in [[lblWant, cbHave], [lblAvail, note]]
        AddFrame(dlg, 600, part[1], part[2], 0, 0)  ; this window has a fixed size
    dlg.MarginX := 8, dlg.MarginY := 8              ; from the frames to the edge of the window
    dlg.OnEvent("Close", CloseEntry)
    dlg.OnEvent("Escape", CloseEntry)
    ShowOverApp(dlg, RatesUi ? RatesUi.dlg : Win)

    SaveEntry(*) {
        want := ListedName(cbWant.Text, names), have := ListedName(cbHave.Text, names)
        if (want = "")
            return Complain(NotListed("Buying", cbWant.Text, names))
        if (have = "")
            return Complain(NotListed("Selling", cbHave.Text, names))
        if (want = have)
            return Complain("Pick two different items.")
        avail := TypedRow(avA.Value, avB.Value, avS.Value)
        if !avail
            return Complain("Fill in both Available numbers, such as 24 : 1. Use at most 2 decimals, and only whole numbers for stock.")
        comp := 0
        if (Trim(coA.Value coB.Value coS.Value) != "") {
            comp := TypedRow(coA.Value, coB.Value, coS.Value)
            if !comp
                return Complain("Fill in both Competing numbers, or leave all three empty.")
            if (comp.a / comp.b < avail.a / avail.b * 0.9999)
                return Complain("These two do not fit: nobody bids more than the best offer asks. Check both ratios.")
        }
        if RatesUi                                  ; newer than any edit still waiting
            for key in [want "|" have, have "|" want]
                if RatesUi.pending.Has(key)
                    RatesUi.pending.Delete(key)
        StoreRead(want, have, [avail], comp ? [comp] : [], true, false, false, true)
        for box in [avA, avB, avS, coA, coB, coS]
            box.Value := ""
        note.Value := "Saved " ShortName(want) " / " ShortName(have) ". Enter the next pair, or close."
        cbWant.Focus()
    }

    ; Picture of the chosen item beside the field; none while the name is incomplete.
    ShowPicture(pic, box) {
        icon := ItemIcon(ListedName(box.Text, names))
        if icon
            pic.Value := "HICON:*" icon
        pic.Visible := icon != 0
    }

    Complain(text) {
        MsgBox text, "PoE2 CX Optimizer", "Owner" dlg.Hwnd
    }

    CloseEntry(*) {
        for box in [cbWant, cbHave]
            if IconCombos.Has(box.Hwnd)
                IconCombos.Delete(box.Hwnd)
        dlg.Destroy()
        dlg := 0
    }
}

; The item as it is spelled in the list, or "" if it is not there. Case does not matter.
ListedName(text, names) {
    text := Trim(RegExReplace(StrReplace(text, Chr(0x2019), "'"), "\s+", " "))
    for name in names
        if (name = text)
            return name
    return ""
}

; Message for an item that is not in the list, with the closest name if there is one.
NotListed(side, text, names) {
    text := Trim(text)
    if (text = "")
        return "Choose the item under " side "."
    near := FuzzyMatcher(text, names, 0.6)
    return 'There is no item called "' text '" (' side ')'
        . (near = "" ? ". Choose one from the list." : '. Did you mean "' near '"?')
}

; Opens a dialog in the middle of another window, normally the app itself, so it is
; always on the same screen.
ShowOverApp(dlg, parent := 0) {
    if !parent
        parent := Win
    dlg.Show("Hide AutoSize")
    WinGetPos(&appX, &appY, &appW, &appH, parent.Hwnd)
    WinGetPos(, , &w, &h, dlg.Hwnd)
    x := appX + (appW - w) // 2, y := appY + (appH - h) // 2
    Loop MonitorGetCount() {                        ; not past the edge of the app's screen
        MonitorGetWorkArea(A_Index, &left, &top, &right, &bottom)
        midX := appX + appW // 2, midY := appY + appH // 2
        if (midX >= left && midX < right && midY >= top && midY < bottom) {
            x := Max(left, Min(x, right - w)), y := Max(top, Min(y, bottom - h))
            break
        }
    }
    dlg.Show("x" x " y" y)
}

; One typed row, or 0 if it is not valid. One side of a ratio is normally 1.
TypedRow(a, b, stock) {
    a := CleanNumber(Trim(a)), b := CleanNumber(Trim(b)), stock := Trim(stock)
    count := stock = "" ? 0 : CleanNumber(stock)
    if (a <= 0 || b <= 0 || (stock != "" && (count <= 0 || count != Round(count))))
        return 0
    return {n: 1, a: a, b: b, s: count}
}

AskName(side, suggestion, warning := "") {
    answer := ""
    choices := [suggestion]                         ; my best reading, ready to correct
    for name in KnownNames
        choices.Push(name)
    dlg := Gui("+AlwaysOnTop +ToolWindow", "New item")
    dlg.SetFont("s10", "Segoe UI")
    dlg.AddText("w300", warning "I am not sure about the item under " side ". Correct it if needed and I will remember it.")
    combo := dlg.AddComboBox("w300 Choose1", choices)
    btn := dlg.AddButton("w90 Default", "Save")
    btn.OnEvent("Click", Accept)
    dlg.OnEvent("Close", (*) => dlg.Destroy())
    dlg.OnEvent("Escape", (*) => dlg.Destroy())
    dlg.Show()
    WinWaitClose dlg.Hwnd
    return answer

    Accept(*) {
        answer := ResolveName(combo.Text)
        dlg.Destroy()
    }
}

; ================================================================ wording

RouteName(route) {
    name := ""
    for item in route.path
        name .= (name = "" ? "" : " > ") ShortName(item)
    return name
}

; Sources used by a route, such as "screen, api".
RouteSources(route) {
    seen := Map(), text := ""
    for step in route.steps {
        if seen.Has(step.source)
            continue
        seen[step.source] := true
        text .= (text = "" ? "" : ", ") SourceName(step.source)
    }
    return text
}

SourceName(source) => source = "api" ? "API" : source

ShortName(name) => Trim(StrReplace(StrReplace(name, "Orb of ", ""), " Orb", ""))

; Written like the game: bought amount : sold amount, with one side as 1.
Ratio(v) => v >= 1 ? Amount(v) " : 1" : "1 : " Amount(1 / v)

Amount(v) => Format(v >= 1000 ? "{:.0f}" : "{:.2f}", v)

; The trades of a route when starting with the min stock: how many of which item each trade
; needs, and its ratio with the sold item first, such as 85 Augmentation at 85:1.
TradeParts(route) {
    parts := [], have := route.min
    for i, step in route.steps {
        bought := Floor(have * step.v + 0.0001)     ; whole items, as in MinStart
        price := step.v >= 1 ? "1:" Short(step.v) : Short(1 / step.v) ":1"
        parts.Push({count: Ceil(bought / step.v - 0.0001), item: route.path[i], bought: bought
            , ratio: (step.est ? "~" : "") price (step.sure ? "" : "?")})
        have := bought
    }
    return parts
}

; The same as text. The table shows pictures in place of the names.
TradesText(route) {
    text := ""
    for part in TradeParts(route)
        text .= (text = "" ? "" : ", ") part.count "x " ShortName(part.item) " " part.ratio
    return text
}

; Like Amount, without zeros at the end: 24 instead of 24.00.
Short(v) {
    text := Amount(v)
    return InStr(text, ".") ? RegExReplace(text, "\.?0+$") : text
}

ShowAge(route) {
    minutes := (A_TickCount - route.t) // 60000
    age := minutes < 60 ? minutes "m" : minutes < 1440 ? minutes // 60 "h" : minutes // 1440 "d"
    return age (IsFresh(route) ? "" : " old")
}

GoldText(gold) => gold = "" ? "?" : Format(gold < 10 ? "{:.1f}" : "{:.0f}", gold)

StockText(most) => most = "" ? "?" : most >= OutputCap ? OutputCap "+" : Floor(most + 0.0001)

; An amount of an item, as in the Trades column: 20x, and 1000x+ for 1000+.
Times(amount) => RegExReplace(amount, "^[\d.]+", "$0x")

CountText(v) => v < 10 ? Format("{:.1f}", v) : Format("{:.0f}", v)

Plain(v) => v = Round(v) ? Round(v) : Format("{:.2f}", v)
