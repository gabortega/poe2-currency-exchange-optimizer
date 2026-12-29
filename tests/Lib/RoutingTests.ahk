; RoutingTests.ahk  -  unit tests for src\Lib\Routing.ahk
; Not a program of its own: tests\RunCoreTests.ahk includes it. Each test starts with Reset(), builds
; the rates it needs with Own() and Fetched(), and checks what Routing.ahk makes of them.
; Ages are in minutes and count back from now, as A_TickCount does in the app.

#Requires AutoHotkey v2.0
; An explicit path: <Routing> would look in tests\Lib, the local library of tests\RunCoreTests.ahk.
#Include "%A_LineFile%\..\..\..\src\Lib\Routing.ahk"

; The globals Routing.ahk works on, as the main script declares them.
global RateBook := Map(), ApiBook := Map(), GoldCosts := Map(), ExcludedRates := Map(), Excluded := Map()
global UseAverage := false, MaxTrades := 3, MaxRateGap := 5, MinEdge := 1.0
global OwnFirst := 10, StaleTyped := 60, StaleApi := 120

RoutingTests := [
    ["FindRate uses the stored direction", Test_FindRateDirect],
    ["FindRate estimates from the opposite direction", Test_FindRateInverse],
    ["FindRate: an empty direction is not estimated", Test_FindRateNone],
    ["FindRate: excluded rates are not used or estimated", Test_FindRateExcluded],
    ["InUse: own rate first, then the fetched one", Test_InUse],
    ["UseAverage switches between average and best row", Test_UseAverage],
    ["Summarise: Available rows within MaxRateGap", Test_SummariseAvailable],
    ["Summarise: Competing rows, and no stock", Test_SummariseCompeting],
    ["InOrder checks the direction of a list", Test_InOrder],
    ["The Vaal loop from AGENTS.md", Test_VaalLoop],
    ["MinStart reports stock that is too small", Test_MinStartNotEnough],
    ["EndAmount rounds down after every trade", Test_EndAmount],
    ["FindRoutes: best first, direct included", Test_RoutesSorted],
    ["FindRoutes keeps to MaxTrades", Test_MaxTrades],
    ["A loop needs at least 3 trades", Test_LoopNeedsThreeTrades],
    ["Max stock follows the amounts", Test_MaxStock],
    ["Max stock: unknown, or 0 if known stock is too small", Test_MaxStockUnknownOrZero],
    ["SplitByStock hides routes the stock cannot complete", Test_SplitByStock],
    ["LimitGold hides routes over the gold limit, never the direct trade", Test_LimitGold],
    ["PickRoute: a route must beat the direct trade by MinEdge", Test_PickRouteEdge],
    ["PickRoute skips excluded and stale routes", Test_PickRouteSkips],
    ["PickRoute never picks a route with a fetched rate", Test_PickRouteApi],
    ["IsFresh: limits per source", Test_IsFresh],
    ["Typed rates may lack stock, others not", Test_TypedWithoutStock],
    ["SortList: best first, fewer trades on a tie, stable", Test_SortList],
    ["FindNextSwitch: the next own rate to give way", Test_FindNextSwitch]
]

; ================================================================ helpers

Reset() {
    global RateBook := Map(), ApiBook := Map(), GoldCosts := Map(), ExcludedRates := Map(), Excluded := Map()
    global UseAverage := false, MaxTrades := 3, MaxRateGap := 5, MinEdge := 1.0
    global OwnFirst := 10, StaleTyped := 60, StaleApi := 120
}

; A rate of your own, read from the screen: one give buys v get. cap is in the item given.
Own(give, get, v, cap := "", minutes := 0) {
    rate := {best: v, avg: v, cap: cap, t: A_TickCount - minutes * 60000, sure: true, none: false
        , typed: false, rows: [], offers: true}
    RateBook[give "|" get] := rate
    return rate
}

; A rate fetched from GGG.
Fetched(give, get, v, cap := "", minutes := 0) {
    rate := {best: v, avg: v, cap: cap, t: A_TickCount - minutes * 60000, sure: true, none: false
        , typed: false, rows: [], offers: true, source: "api"}
    ApiBook[give "|" get] := rate
    return rate
}

; The route with this path, such as "A|B|C", or 0.
RouteOf(routes, key) {
    for route in routes
        if (RouteKey(route) == key)
            return route
    return 0
}

Keys(routes) {
    text := ""
    for route in routes
        text .= (text = "" ? "" : ", ") RouteKey(route)
    return text
}

; ================================================================ rates

Test_FindRateDirect() {
    Reset()
    Own("A", "B", 2, 10)
    r := FindRate("A", "B")
    ExpectNear(r.v, 2, "v")
    Expect(r.est, false, "estimated")
    Expect(r.cap, 10, "cap")
    Expect(r.source, "screen", "source")
    Expect(FindRate("A", "X"), 0, "unknown pair")
}

Test_FindRateInverse() {
    Reset()
    Own("A", "B", 4, 10)
    r := FindRate("B", "A")
    ExpectNear(r.v, 0.25, "v")
    Expect(r.est, true, "estimated")
    Expect(r.cap, "", "an estimate has no stock")
}

Test_FindRateNone() {
    Reset()
    Own("A", "B", 2).none := true
    Own("B", "A", 0.4)
    Expect(FindRate("A", "B"), 0, "empty direction")
    ExpectNear(FindRate("B", "A").v, 0.4, "other direction")
}

Test_FindRateExcluded() {
    Reset()
    Own("A", "B", 2)
    ExcludedRates["A|B"] := true
    Expect(FindRate("A", "B"), 0, "excluded direction")
    Expect(FindRate("B", "A"), 0, "estimate from an excluded direction")
    Own("B", "A", 0.4)
    ExpectNear(FindRate("B", "A").v, 0.4, "own rate for the other direction")
}

Test_InUse() {
    Reset()
    ownEntry := Own("A", "B", 2, "", 5), api := Fetched("A", "B", 3, "", 30)  ; not "own": names ignore case, it would hide Own()
    Expect(InUse("A|B"), ownEntry, "own rate younger than OwnFirst")
    ownEntry.t := A_TickCount - 20 * 60000
    Expect(InUse("A|B"), api, "fresh fetched rate once OwnFirst has passed")
    api.t := A_TickCount - 180 * 60000
    Expect(InUse("A|B"), ownEntry, "own rate when the fetched one is stale and older")
    ownEntry.t := A_TickCount - 300 * 60000
    Expect(InUse("A|B"), api, "stale fetched rate that is newer")
    Fetched("C", "D", 1)
    Expect(InUse("C|D"), ApiBook["C|D"], "only a fetched rate")
    Expect(InUse("X|Y"), 0, "no rate")
}

Test_UseAverage() {
    global UseAverage
    Reset()
    Own("A", "B", 2).avg := 1.8
    ExpectNear(FindRate("A", "B").v, 2, "best row")
    UseAverage := true
    ExpectNear(FindRate("A", "B").v, 1.8, "average")
}

Test_SummariseAvailable() {
    Reset()
    ; 23 is within 5 % of 24 and counts, 20 does not.
    rows := [{a: 24, b: 1, s: 100}, {a: 23, b: 1, s: 50}, {a: 20, b: 1, s: 1000}]
    s := Summarise(rows, true)
    ExpectNear(s.best, 24, "best")
    ExpectNear(s.avg, 23.657142857, "average weighted by stock")
    ExpectNear(s.cap, 6.340579710, "cap in the item given")
}

Test_SummariseCompeting() {
    Reset()
    s := Summarise([{a: 20, b: 1, s: 5}, {a: 21, b: 1, s: 5}], false)
    ExpectNear(s.best, 20, "best")
    ExpectNear(s.avg, 20.5, "average")
    ExpectNear(s.cap, 205, "cap")
    s := Summarise([{a: 2, b: 1, s: 0}], true)
    ExpectNear(s.avg, 2, "average without stock is the best row")
    Expect(s.cap, "", "cap without stock")
}

Test_InOrder() {
    Reset()
    ExpectTrue(InOrder([{a: 24, b: 1}, {a: 23, b: 1}, {a: 20, b: 1}], -1), "Available falls")
    ExpectFalse(InOrder([{a: 24, b: 1}, {a: 25, b: 1}], -1), "Available rising")
    ExpectTrue(InOrder([{a: 20, b: 1}, {a: 21, b: 1}], 1), "Competing rises")
    ExpectTrue(InOrder([{a: 5, b: 1}], -1), "one row")
}

; ================================================================ amounts and gold

; AGENTS.md: at a min stock of 4 Vaal, 4x [Vaal] 1:24, 85x [Augmentation] 85:1,
; 1x [Chaos] 1:4.01, 2720 gold, ends with 4 Vaal.
Test_VaalLoop() {
    Reset()
    GoldCosts["Orb of Augmentation"] := 20, GoldCosts["Chaos Orb"] := 160, GoldCosts["Vaal Orb"] := 160
    Own("Vaal Orb", "Orb of Augmentation", 24, 1000)
    Own("Orb of Augmentation", "Chaos Orb", 1 / 85, 100000)
    Own("Chaos Orb", "Vaal Orb", 4.01, 1000)
    routes := FindRoutes("Vaal Orb", "Vaal Orb")
    Expect(routes.Length, 2, "loops, one each way round (" Keys(routes) ")")
    best := routes[1]
    Expect(RouteKey(best), "Vaal Orb|Orb of Augmentation|Chaos Orb|Vaal Orb", "best loop")
    ExpectNear(best.v, 1.132235294, "v")
    Expect(best.min, 4, "min stock")
    Expect(best.gold, 2720, "gold")
    Expect(EndAmount(best.steps, 4), 4, "ends with")
    Expect(MinForProfit(best), 11, "smallest start that ends with more")
    ExpectNear(best.most, 1132.235294, "max stock")
    Expect(MinForProfit(routes[2]), 0, "the loop the other way round loses")
}

Test_MinStartNotEnough() {
    Reset()
    Expect(MinStart([{v: 0.1, cap: 5}], &enough), 10, "need")
    ExpectFalse(enough, "10 needed, 5 in stock")
    Expect(MinStart([{v: 0.1, cap: ""}], &enough), 10, "need with unknown stock")
    ExpectTrue(enough, "unknown stock is not too small")
}

Test_EndAmount() {
    Reset()
    Expect(EndAmount([{v: 1 / 3}, {v: 3}], 3), 3, "1/3 then 3")
    Expect(EndAmount([{v: 1 / 3}, {v: 3}], 5), 3, "5 becomes 1, then 3")
    Expect(GoldTotal(["A", "B"], [{v: 2}], 3), "", "gold of an item without a cost")
}

; ================================================================ finding routes

Test_RoutesSorted() {
    Reset()
    Own("A", "B", 2), Own("B", "C", 3), Own("A", "C", 5)
    routes := FindRoutes("A", "C")
    Expect(Keys(routes), "A|B|C, A|C", "routes in order")
    ExpectNear(routes[1].v, 6, "v of A|B|C")
}

Test_MaxTrades() {
    global MaxTrades
    Reset()
    Own("A", "B", 2), Own("B", "C", 2), Own("C", "D", 2), Own("A", "D", 1)
    Expect(Keys(FindRoutes("A", "D")), "A|B|C|D, A|D", "up to 3 trades")
    MaxTrades := 2
    Expect(Keys(FindRoutes("A", "D")), "A|D", "up to 2 trades")
}

Test_LoopNeedsThreeTrades() {
    Reset()
    Own("A", "B", 2), Own("B", "A", 0.6)
    Expect(FindRoutes("A", "A").Length, 0, "A|B|A is only 2 trades")
}

Test_MaxStock() {
    Reset()
    ; 10 A buy 20 B, but B to C takes only 12 B: that is 6 A, which end as 36 C.
    Own("A", "B", 2, 10), Own("B", "C", 3, 12)
    route := RouteOf(FindRoutes("A", "C"), "A|B|C")
    ExpectTrue(route, "route found")
    ExpectNear(route.most, 36, "max stock")
    Expect(LimitingStep(route), 2, "limited by the second trade")
}

Test_MaxStockUnknownOrZero() {
    Reset()
    Own("A", "B", 2, 10), Own("B", "C", 3)
    Expect(RouteOf(FindRoutes("A", "C"), "A|B|C").most, "", "a stock is unknown")
    Reset()
    ; 50 A make 0.5 B: known stock rules the route out, even with the next stock unknown.
    Own("A", "B", 0.01, 50), Own("B", "C", 1000)
    Expect(RouteOf(FindRoutes("A", "C"), "A|B|C").most, 0, "known stock too small")
}

Test_SplitByStock() {
    Reset()
    direct := {path: ["A", "B"], most: 0}
    skipped := {path: ["A", "X", "B"], most: 0}
    unknown := {path: ["A", "Y", "B"], most: ""}
    blocked := {path: ["A", "Z", "B"], most: 0}
    Excluded["A|X|B"] := true
    result := SplitByStock([direct, skipped, unknown, blocked])
    Expect(result.routes.Length, 2, "kept")
    Expect(result.routes[1], direct, "the direct trade is always kept")
    Expect(result.routes[2], unknown, "unknown stock is kept")
    Expect(result.hidden, 2, "hidden")
    Expect(result.blocked, blocked, "best hidden route that is not excluded")
}

Test_LimitGold() {
    Reset()
    direct := {path: ["A", "B"], gold: 900}
    cheap := {path: ["A", "X", "B"], gold: 500}
    limit := {path: ["A", "Y", "B"], gold: 600}
    dear := {path: ["A", "Z", "B"], gold: 601}
    unknown := {path: ["A", "W", "B"], gold: ""}
    result := LimitGold([direct, cheap, limit, dear, unknown], 600)
    Expect(Keys(result.routes), "A|B, A|X|B, A|Y|B, A|W|B", "kept, in order")
    Expect(result.hidden, 1, "hidden: only the route over the limit")
}

; ================================================================ judging routes

; A|B|C gives 6 C per A. A|C gives direct, with enough stock everywhere.
PickSetup(direct) {
    Reset()
    Own("A", "B", 2, 100), Own("B", "C", 3, 1000), Own("A", "C", direct, 100)
    return FindRoutes("A", "C")
}

Test_PickRouteEdge() {
    routes := PickSetup(5.97)                       ; 0.5 % better than direct
    Expect(RouteKey(PickRoute(routes, FindRate("A", "C"))), "A|C", "below MinEdge")
    routes := PickSetup(5.9)                        ; 1.7 % better
    Expect(RouteKey(PickRoute(routes, FindRate("A", "C"))), "A|B|C", "above MinEdge")
    routes := PickSetup(5.97)
    Excluded["A|C"] := true
    Expect(RouteKey(PickRoute(routes, FindRate("A", "C"))), "A|B|C", "direct excluded: no edge needed")
}

Test_PickRouteSkips() {
    routes := PickSetup(5.9)
    Excluded["A|B|C"] := true
    Expect(RouteKey(PickRoute(routes, FindRate("A", "C"))), "A|C", "excluded route")
    PickSetup(5.9)
    RateBook["B|C"].t := A_TickCount - 20 * 60000   ; older than OwnFirst
    routes := FindRoutes("A", "C")
    Expect(RouteKey(PickRoute(routes, FindRate("A", "C"))), "A|C", "stale route")
    for key, rate in RateBook
        rate.t := A_TickCount - 20 * 60000
    routes := FindRoutes("A", "C")
    Expect(PickRoute(routes, FindRate("A", "C")), 0, "nothing fresh")
}

Test_PickRouteApi() {
    Reset()
    Own("A", "B", 2, 100), Fetched("B", "C", 3, 1000), Own("A", "C", 5.9, 100)
    routes := FindRoutes("A", "C")
    direct := FindRate("A", "C")
    Expect(RouteKey(PickRoute(routes, direct)), "A|C", "fetched route not picked")
    Expect(RouteKey(PickToCheck(routes, direct.v)), "A|B|C", "but suggested to check")
    Own("A", "C", 5.97, 100)
    routes := FindRoutes("A", "C")
    Expect(PickToCheck(routes, FindRate("A", "C").v), 0, "not worth checking below MinEdge")
}

Test_IsFresh() {
    Reset()
    typed := Own("A", "B", 1, "", 30), typed.typed := true
    ExpectTrue(IsFresh(typed), "typed, 30 minutes")
    ExpectFalse(IsFresh(Own("A", "C", 1, "", 30)), "screen, 30 minutes")
    ExpectTrue(IsFresh(Own("A", "D", 1, "", 5)), "screen, 5 minutes")
    ExpectTrue(IsFresh(Fetched("A", "E", 1, "", 100)), "fetched, 100 minutes")
    ExpectFalse(IsFresh(Fetched("A", "F", 1, "", 130)), "fetched, 130 minutes")
}

Test_TypedWithoutStock() {
    Reset()
    Own("A", "B", 2).typed := true, Own("B", "C", 3).typed := true
    route := RouteOf(FindRoutes("A", "C"), "A|B|C")
    ExpectTrue(Usable(route), "typed without stock")
    RateBook["B|C"].typed := false
    route := RouteOf(FindRoutes("A", "C"), "A|B|C")
    ExpectFalse(Usable(route), "read from the screen without stock")
    Reset()
    Own("A", "B", 2).typed := true, Own("C", "B", 1 / 3).typed := true
    route := RouteOf(FindRoutes("A", "C"), "A|B|C")
    ExpectFalse(Usable(route), "estimated from the opposite direction")
}

Test_SortList() {
    Reset()
    a := {v: 1, path: [1, 2, 3]}, b := {v: 2, path: [1, 2]}, c := {v: 1, path: [1, 2]}, d := {v: 1, path: [1, 2, 3]}
    sorted := SortList([a, b, c, d], IsBetter)
    Expect(sorted[1], b, "best ratio")
    Expect(sorted[2], c, "fewer trades on a tie")
    Expect(sorted[3], a, "stable: a before d")
    Expect(sorted[4], d, "last")
    Expect(SortList([], IsBetter).Length, 0, "empty list")
}

Test_FindNextSwitch() {
    Reset()
    Own("A", "B", 1, "", 4), Fetched("A", "B", 1)  ; gives way in 6 minutes
    Own("C", "D", 1, "", 8), Fetched("C", "D", 1)  ; in 2 minutes
    Own("E", "F", 1, "", 9)                         ; nothing to give way to
    ExpectNear((FindNextSwitch() - A_TickCount) / 60000, 2, "minutes to the next switch", 0.05)
    Reset()
    Own("A", "B", 1, "", 4)
    Expect(FindNextSwitch(), 0, "no fetched rates")
}
