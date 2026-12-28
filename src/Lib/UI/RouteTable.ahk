; RouteTable.ahk  -  the route table of the main window
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib\UI" folder.
; Settings and shared data are globals set at the top of the main script; the wording and the helpers
; shared by the windows are in Core.ahk.
; 
; Called by the main script, Core.ahk, Api.ahk and the other windows: RenderTable, RefreshAges.

#Requires AutoHotkey v2.0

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
