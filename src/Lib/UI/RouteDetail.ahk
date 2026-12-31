; RouteDetail.ahk  -  the route in detail, below the route table
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib\UI" folder.
; Settings and shared data are globals set at the top of the main script; the wording and the helpers
; shared by the windows are in Core.ahk.
; 
; Called by RouteTable.ahk: ShowSummary.

#Requires AutoHotkey v2.0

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
; ratio (sold : bought), the stock of the item received, the gold, where its rate comes from (as the route table's
; Source). The trade whose stock limits Max stock is marked.
StepRows(route) {
    limiter := route.most != "" && route.most < OutputCap ? LimitingStep(route) : 0
    rows := []
    for i, part in TradeParts(route) {
        step := route.steps[i], getting := route.path[i + 1]
        rows.Push({give: part.item, get: getting, cells: [i, part.count "x " ShortName(part.item)
            , part.bought "x " ShortName(getting), part.ratio
            , step.cap = "" ? "unknown" : CountText(step.cap * step.v) "x " ShortName(getting)
            , GoldCosts.Has(getting) ? GoldText(part.bought * GoldCosts[getting]) : "?", SourceName(step.source)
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
    StepList.ModifyCol(8, "AutoHdr")                ; the note takes the rest of the width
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
