; Routing.ahk  -  route logic for PoE2-CX-Optimizer.ahk
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib" folder, its local library.
;
; Nothing here touches the screen, the window or any file. It works on these globals,
; which the main script and Core.ahk fill:
;   RateBook    "give|get" -> {best, avg, cap, t, sure, none, typed, rows, offers}
;               offers: true if rows are from Available Trades, false for Competing
;   ApiBook     the same for rates fetched from the API, with source: "api"
;   GoldCosts   item -> gold charged per item bought
;   ExcludedRates   "give|get" of rates that no calculation may use
;   Excluded    route keys ("A|B|C") to skip; always empty in the app since its table lost
;               the Exclude? column, still honoured here and tested
;   UseAverage  true: averaged price, false: best row only
;   MaxTrades, MaxRateGap, MinEdge, OwnFirst, StaleTyped, StaleApi   settings, see the main script
;
; A route is {path, steps, v, t, sure, gold, most, min}:
;   path   item names in order          steps  one rate per trade
;   v      final items per 1 started    gold   for all trades once, "" if unknown
;   most   maximum output, 0 if the stock cannot deliver one, "" if unknown
;
;   min    whole items to start with so that every trade gives at least one item
;
; Main entry points: FindRoutes, SplitByStock, LimitGold, LimitingStep. PickRoute, PickLoop
; and PickToCheck recommend a route; tested, but the window no longer calls them (the table's
; order decides).

#Requires AutoHotkey v2.0

; ================================================================ rates

; How many "get" one "give" buys, or 0 if unknown. Uses the opposite direction if only
; that is known, but never when this direction was seen to be empty or is excluded.
FindRate(give, get) {
    if IsRateExcluded(give, get)
        return 0
    rate := InUse(give "|" get)
    if rate
        return rate.none ? 0 : AsRate(rate, false)
    rate := InUse(get "|" give)
    return !rate || rate.none ? 0 : AsRate(rate, true)
}

; True if this direction is excluded, or could only be estimated from an excluded one.
IsRateExcluded(give, get) => ExcludedRates.Has(give "|" get) || (ExcludedRates.Has(get "|" give) && !InUse(give "|" get))

; The rate of your own for a direction, without rates fetched from the API.
OwnRate(give, get) {
    if RateBook.Has(give "|" get)
        return RateBook[give "|" get].none ? 0 : AsRate(RateBook[give "|" get], false)
    if (RateBook.Has(get "|" give) && !RateBook[get "|" give].none)
        return AsRate(RateBook[get "|" give], true)
    return 0
}

; The stored rate that counts for a direction. Your own, read or typed, is used while it is
; less than OwnFirst minutes old. After that the fetched one is used, unless it is out of
; date itself; then the newer of the two.
InUse(key) {
    own := RateBook.Has(key) ? RateBook[key] : 0
    api := ApiBook.Has(key) ? ApiBook[key] : 0
    if (!own || !api)
        return own ? own : api
    if (A_TickCount - own.t < OwnFirst * 60000)
        return own
    return IsFresh(api) || api.t > own.t ? api : own
}

; When the next rate of your own gives way to a fetched one, 0 if none will.
FindNextSwitch() {
    next := 0
    for key, own in RateBook {
        at := own.t + OwnFirst * 60000
        if (at > A_TickCount && ApiBook.Has(key) && (!next || at < next))
            next := at
    }
    return next
}

AsRate(rate, inverse) {
    v := UseAverage ? rate.avg : rate.best
    return {v: inverse ? 1 / v : v, t: rate.t, sure: rate.sure, est: inverse
        , cap: inverse ? "" : rate.cap, typed: rate.typed, source: SourceOf(rate)}
}

; Where a rate comes from: "screen", "typed" or "api".
SourceOf(rate) {
    if rate.HasOwnProp("source")
        return rate.source
    return rate.typed ? "typed" : "screen"
}

; Every stored direction with the rate that counts for it.
AllRates() {
    all := Map()
    for book in [ApiBook, RateBook]
        for key, unused in book
            all[key] := InUse(key)
    return all
}

; True if the last read showed nobody trading in this direction.
IsClosed(give, get) {
    rate := InUse(give "|" get)
    return rate ? rate.none : false
}

; Best price, the average price over the counted rows, and their stock added up.
; Stock is counted in the item being bought for Available, in the item being sold for Competing.
Summarise(rows, stockIsWant) {
    wantSum := 0, haveSum := 0
    for r in rows {
        if (r.s <= 0 || !IsCounted(rows, r, stockIsWant))
            continue
        wantSum += stockIsWant ? r.s : r.s * r.a / r.b
        haveSum += stockIsWant ? r.s * r.b / r.a : r.s
    }
    best := rows[1].a / rows[1].b
    ; cap: how much of the item handed over the counted rows can take, "" if unknown.
    cap := stockIsWant ? haveSum : wantSum
    return {best: best, avg: haveSum > 0 ? wantSum / haveSum : best, cap: cap > 0 ? cap : ""}
}

; True if a row pays no more than MaxRateGap % less than the first row of its list.
IsCounted(rows, r, stockIsWant) {
    pays := stockIsWant ? r.a / r.b : r.b / r.a
    bestPays := stockIsWant ? rows[1].a / rows[1].b : rows[1].b / rows[1].a
    return pays >= bestPays * (1 - MaxRateGap / 100) - 0.000000001
}

; Each list runs from best to worst: Available falls (-1), Competing rises (1).
InOrder(rows, direction) {
    Loop rows.Length - 1
        if ((rows[A_Index + 1].a / rows[A_Index + 1].b - rows[A_Index].a / rows[A_Index].b) * direction < 0)
            return false
    return true
}

; ================================================================ finding routes

; Every way to turn "from" into "to" in up to MaxTrades trades, best first.
; v is how many "to" one "from" ends up buying. gold is the gold for going through all
; trades once, starting with the min stock, or "" if an item on the way has no known cost.
; most is how many "to" the listed stock allows, following the amounts through every
; trade. It is 0 if some step cannot reach one whole item, "" if a stock is unknown.
FindRoutes(from, to) {
    routes := [], partners := Links()
    if partners.Has(from)
        Walk(from, [from], [], 1, A_TickCount, true, 1000000000, 1, false)
    return SortList(routes, IsBetter)

    Walk(at, path, steps, v, oldest, sure, limit, least, unknown) {
        ; The last trade allowed can only go to the target.
        for item in path.Length >= MaxTrades ? [to] : partners[at] {
            ; When from and to are the same item, a loop closes after at least 3 trades.
            closing := from = to && item = to && path.Length >= 3
            if (InList(path, item) && !closing)
                continue
            rate := FindRate(at, item)
            if !rate
                continue
            newPath := path.Clone(), newPath.Push(item)
            newSteps := steps.Clone(), newSteps.Push(rate)
            newV := v * rate.v, newT := Min(oldest, rate.t), newSure := sure && rate.sure
            ; limit: the largest starting amount. least: the smallest amount held per 1 started.
            newLimit := rate.cap = "" ? limit : Min(limit, rate.cap / v)
            newUnknown := unknown || rate.cap = ""
            newLeast := Min(least, newV)
            ; Too little known stock rules a route out, even if another stock is unknown.
            most := newLimit * newLeast < 0.9999 ? 0 : newUnknown ? "" : newLimit * newV
            start := item = to ? MinStart(newSteps, &enough) : 0
            if (item = to && !enough)
                most := 0
            if (item = to)
                routes.Push({min: start, path: newPath, steps: newSteps, v: newV, t: newT, sure: newSure, gold: GoldTotal(newPath, newSteps, start), most: most})
            else
                Walk(item, newPath, newSteps, newV, newT, newSure, newLimit, newLeast, newUnknown)
        }
    }
}

; The smallest number of whole items to start with that still ends with one, when every
; trade is rounded down to whole items. Worked out from the last trade back to the first.
; enough: false if the stock of a trade is too small for the amount needed there.
MinStart(steps, &enough) {
    need := 1, enough := true
    Loop steps.Length {
        step := steps[steps.Length + 1 - A_Index]
        need := Max(1, Ceil(need / step.v - 0.0001))
        if (step.cap != "" && need > step.cap + 0.0001)
            enough := false
    }
    while (EndAmount(steps, need) < 1)              ; tiny rounding differences at large ratios
        need += 1
    return need
}

; What a number of starting items ends as, with every trade rounded down to whole items.
EndAmount(steps, amount) {
    for step in steps
        amount := Floor(amount * step.v + 0.0001)
    return amount
}

; Gold for all trades of a route from a starting amount, in whole items: the game charges
; for every item bought, also on the way. "" if the cost of an item is unknown.
GoldTotal(path, steps, amount) {
    total := 0
    for i, step in steps {
        item := path[i + 1]
        if !GoldCosts.Has(item)
            return ""
        amount := Floor(amount * step.v + 0.0001)
        total += amount * GoldCosts[item]
    }
    return total
}

; For a loop: the smallest start that ends with more than it began with, 0 if there is none
; up to 10000.
MinForProfit(route) {
    if (route.v <= 1)
        return 0
    amount := route.min
    while (amount <= 10000) {
        if (EndAmount(route.steps, amount) > amount)
            return amount
        amount += 1
    }
    return 0
}

; For every item, the items it can be traded with.
Links() {
    seen := Map(), result := Map()
    for book in [ApiBook, RateBook]
        for key, unused in book {
            names := StrSplit(key, "|")
            for pair in [names, [names[2], names[1]]] {
                if seen.Has(pair[1] "|" pair[2])
                    continue
                seen[pair[1] "|" pair[2]] := true
                if !result.Has(pair[1])
                    result[pair[1]] := []
                result[pair[1]].Push(pair[2])
            }
        }
    return result
}

; Sorted copy of a list. goesFirst(a, b) says whether a belongs before b.
SortList(list, goesFirst) {
    width := 1, count := list.Length
    while (width < count) {
        merged := [], start := 1
        while (start <= count) {
            a := start, endA := Min(start + width, count + 1)
            b := endA, endB := Min(start + 2 * width, count + 1)
            while (a < endA || b < endB) {
                if (b >= endB || (a < endA && !goesFirst(list[b], list[a])))
                    merged.Push(list[a]), a += 1
                else
                    merged.Push(list[b]), b += 1
            }
            start += 2 * width
        }
        list := merged, width *= 2
    }
    return list
}

; Best ratio first; for equal ratios, fewer trades.
IsBetter(a, b) => a.v != b.v ? a.v > b.v : a.path.Length < b.path.Length

InList(list, value) {
    for entry in list
        if (entry = value)
            return true
    return false
}

; ================================================================ judging routes

; Works for a single rate and for a route, where every rate has to be fresh.
IsFresh(r) {
    if r.HasOwnProp("steps") {
        for step in r.steps
            if !IsFresh(step)
                return false
        return true
    }
    source := SourceOf(r)
    return (A_TickCount - r.t) < (source = "typed" ? Max(StaleTyped, OwnFirst) : source = "api" ? StaleApi : OwnFirst) * 60000
}

Trusted(r) => (r.sure && IsFresh(r)) ? 1 : 0

; Not excluded, reliable, recent, and with enough stock to complete. Fetched rates are
; averages of past trades, so a route that uses one is never usable as it is.
Usable(route) {
    if (IsExcluded(route) || !Trusted(route) || UsesApi(route))
        return false
    return route.most != "" ? route.most > 0 : OnlyTypedStockMissing(route)
}

; Stock is optional when typing a rate, so a typed rate may be used without it.
; Rates estimated from the opposite direction are never enough.
OnlyTypedStockMissing(route) {
    for step in route.steps
        if (step.cap = "" && (!step.typed || step.est))
            return false
    return true
}

IsExcluded(route) => Excluded.Has(RouteKey(route))

RouteKey(route) {
    key := ""
    for item in route.path
        key .= (key = "" ? "" : "|") item
    return key
}

; Splits routes into those the stock can complete and those it cannot. The direct trade
; is always kept. blocked is the best-rated of the rest, or 0.
SplitByStock(all) {
    result := {routes: [], hidden: 0, blocked: 0}
    for route in all
        if (route.path.Length > 2 && route.most != "" && route.most = 0) {
            result.hidden += 1
            if (!result.blocked && !IsExcluded(route))
                result.blocked := route
        } else
            result.routes.Push(route)
    return result
}

; The routes whose Gold per trade is at most cap, and how many were left out. The direct trade
; is always kept, and so is a route whose gold is unknown: it cannot be judged.
LimitGold(all, cap) {
    result := {routes: [], hidden: 0}
    for route in all
        if (route.path.Length > 2 && route.gold != "" && route.gold > cap)
            result.hidden += 1
        else
            result.routes.Push(route)
    return result
}

; The loop to recommend: the best-rated usable one, or 0.
PickLoop(routes) {
    for route in routes
        if Usable(route)
            return route
    return 0
}

; The route to recommend, or 0. A longer route has to beat the direct trade by MinEdge %,
; unless the direct trade is excluded or its rate is not reliable.
PickRoute(routes, direct) {
    if !PickLoop(routes)
        return 0                                    ; nothing usable at all
    directRoute := 0
    for route in routes
        if (route.path.Length = 2)
            directRoute := route
    useDirect := direct && Trusted(direct) && directRoute && !IsExcluded(directRoute) && !UsesApi(directRoute)
    for route in routes {
        if (!Usable(route) || route.path.Length = 2)
            continue
        if (useDirect && (route.v / direct.v - 1) * 100 < MinEdge)
            continue
        return route
    }
    return useDirect ? directRoute : 0
}

UsesApi(route) {
    for step in route.steps
        if (step.source = "api")
            return true
    return false
}

; The most promising route that still rests on fetched rates, or 0. "than" is the ratio to
; beat: the direct rate, or 1 for a loop.
PickToCheck(routes, than) {
    for route in routes
        if (route.path.Length > 2 && UsesApi(route) && Trusted(route) && !IsExcluded(route) && route.most != "" && route.most > 0)
            return than && (route.v / than - 1) * 100 >= MinEdge ? route : 0
    return 0
}

; Number of the trade in a route whose stock runs out first.
LimitingStep(route) {
    held := 1, lowest := "", limiter := 1           ; held: amount per 1 started
    for i, step in route.steps {
        if (step.cap != "" && (lowest = "" || step.cap / held < lowest))
            lowest := step.cap / held, limiter := i
        held *= step.v
    }
    return limiter
}
