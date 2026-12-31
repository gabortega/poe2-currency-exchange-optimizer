; Api.ahk  -  fetches exchange rates from GGG for PoE2-CX-Optimizer.ahk
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib" folder, its local library.
;
; Source: https://web.poecdn.com/api/currency-exchange/poe2/<hour>, public, no login.
; GGG publishes completed hours only, so these are average prices of past trades, not
; offers you can take now. They go to ApiBook, apart from the rates read or typed by you.
; Pairs that hardly traded, or at an odd price, are left out: they create false profits.
; Called by the other files: FetchRates, LoadApi, ClearApi, LoadLeague, NewLeague, MarkLeague;
; by History.ahk also HttpGet, ApiUrl, ReadMarkets.

#Requires AutoHotkey v2.0

global ApiHour := 0                              ; start of the loaded hour, Unix time
global ApiLeagueName := ""
global Fetching := false                         ; a fetch is running

; Button "Fetch Rates": loads the last completed hour, then any hours missing from the
; history. The button says Stop while the history is being filled.
; The work runs on a timer of its own: AutoHotkey ignores clicks on a button while the
; function started by its last click is still running, so Stop would never arrive.
; manual: false at start-up, which loads the last hour only, quietly: no history, and the
; status line keeps its text. done: called when the fetch is over, whatever its outcome (StartUpDone).
FetchRates(button, manual := true, done := 0) {
    global StopHistory, Fetching
    if Fetching {
        StopHistory := true
        button.Text := "Stopping...", button.Enabled := false
        SetStatus("Stopping...")
        return
    }
    Fetching := true, StopHistory := false
    button.Enabled := false
    if manual
        SetStatus("Fetching rates from GGG...")
    SetTimer(() => RunFetch(button, manual, done), -1)
}

RunFetch(button, manual, done := 0) {
    global Fetching
    try {
        result := DoFetch()
        if manual
            SetStatus(result)
        if (ApiHour && manual) {
            button.Text := "Stop", button.Enabled := true
            SetStatus(result " " FillHistory(ApiLeagueName, ApiHour))
        }
    } catch as err {
        if manual
            SetStatus(StopHistory ? "Stopped. Press Fetch Rates to carry on." : "Could not fetch rates: " err.Message)
    }
    Fetching := false
    ; During the start-up the window stays greyed out until every task is done: FreezeWindow gives the button back.
    button.Text := "Fetch Rates", button.Enabled := !StartUpLeft
    if done
        done()
}

; Returns the text for the status line.
DoFetch() {
    global ApiHour, ApiLeagueName
    static notYet := 0, askedAt := 0             ; the newest hour that was missing, and when
    global ApiLeague
    before := ApiLeague, ApiLeague := LoadLeague()  ; picks up a change without a restart
    hour := UnixNow() // 3600 * 3600 - 3600
    text := ""
    Loop 3 {                                     ; the newest hour can take some minutes to appear
        if (hour = ApiHour && ApiLeague = before && (ApiLeague = "" || ApiLeague = ApiLeagueName))
            return "You already have the latest hour (" HourText(hour) "). GGG adds a new one every hour."
        if (hour != notYet || A_TickCount - askedAt > 120000) {
            text := HttpGet(ApiUrl(hour))
            if InStr(text, '{"league":"')
                break
            notYet := hour, askedAt := A_TickCount
        }
        text := "", hour -= 3600
    }
    if (text = "")
        return "GGG has no data for the last hours. Try again later."

    leagues := ReadMarkets(text, &unknown)
    league := ChooseLeague(leagues)
    if (league = "")
        return "No trades found in the data."
    try KeepHour(league, hour, leagues[league])  ; a history file open in Excel must not block the rates
    kept := KeepSoundPairs(leagues[league])
    if !kept.Length
        return "No usable pairs for " league "."
    ApiBook.Clear()
    for pair in kept {
        StoreApi(pair.a, pair.b, pair.y / pair.x, pair.x, hour)
        StoreApi(pair.b, pair.a, pair.x / pair.y, pair.y, hour)
    }
    ApiHour := hour, ApiLeagueName := league
    SaveApi()
    AddItems(ApiItems())
    RenderTable()
    return "Fetched " kept.Length " pairs for " league ", trades up to " HourText(hour) "."
        . (ApiLeague != "" && ApiLeague != league ? " No trades for '" ApiLeague "', so this is the busiest league." : "")
        . (unknown ? " " unknown " items are not in Items.jsonl." : "")
}

; The challenge league now running, if it differs from the one stored at the last start, or
; "". Also "" when GGG cannot be reached, so the app still starts offline. The first start
; only stores the league. Source: the league list of the PoE2 trade site, a few hundred bytes.
NewLeague() {
    try text := HttpGet("https://www.pathofexile.com/api/trade2/data/leagues", 10000)
    catch
        return ""
    current := "", pos := 1
    while (pos := RegExMatch(text, '"id"\s*:\s*"((?:[^"\\]|\\.)+)"', &m, pos)) {
        pos += m.Len
        id := m[1]
        if !(id = "Standard" || id = "Hardcore" || SubStr(id, 1, 3) = "HC " || InStr(id, "SSF") || InStr(id, "Ruthless")) {
            current := id
            break
        }
    }
    if (current = "")
        return ""
    known := IniRead(IniPath, "Content", "League", "")
    if (known = "")
        MarkLeague(current)
    return known != "" && known != current ? current : ""
}

MarkLeague(league) => IniWrite(league, IniPath, "Content", "League")

ApiUrl(hour) => "https://web.poecdn.com/api/currency-exchange/poe2/" hour

; Reads a page without freezing the window. "" if the page does not exist. This component
; asks for compressed data, which makes the downloads about 20 times smaller.
; Requests are at least ApiPause apart, and any limit GGG announces is obeyed.
; timeout: milliseconds to wait for an answer.
HttpGet(url, timeout := 60000) {
    static nextRequest := 0
    left := Integer(IniRead(IniPath, "Options", "ApiWaitUntil", "0")) - UnixNow()
    if (left > 0)
        throw Error("GGG asked for a pause. Try again in " left " seconds")
    while (A_TickCount < nextRequest) {
        if StopHistory
            throw Error("stopped")
        Sleep 50
    }
    nextRequest := A_TickCount + ApiPause

    http := ComObject("Msxml2.XMLHTTP.6.0")
    http.open("GET", url, true)
    try http.setRequestHeader("User-Agent", "PoE2-CX-Optimizer/1.0 (personal AutoHotkey tool)")
    http.send()
    started := A_TickCount
    while (http.readyState != 4) {
        if StopHistory {                         ; do not wait for the rest of this download
            http.abort()
            throw Error("stopped")
        }
        if (A_TickCount - started > timeout) {
            http.abort()
            throw Error("no answer from GGG")
        }
        Sleep 30
    }
    status := http.status
    if (status = 429 || status = 403) {          ; too many requests, or refused: stop at once
        wait := Header(http, "Retry-After")
        wait := IsInteger(wait) && wait > 0 ? Integer(wait) : 600
        IniWrite(UnixNow() + wait, IniPath, "Options", "ApiWaitUntil")
        throw Error("GGG asked for a pause. Try again in " wait " seconds")
    }
    nextRequest := Max(nextRequest, A_TickCount + LimitPause(http))
    if (status = 404)
        return ""
    if (status != 200)
        throw Error(status < 1000 ? "GGG answered with status " status : "no connection")
    return http.responseText
}

; Milliseconds to wait according to GGG's rate limit headers, 0 if there are none.
; Limits look like "60:10:120" (hits:period:penalty), several separated by commas; the
; state has the hits used and the penalty still running in the same places.
LimitPause(http) {
    pause := 0
    for rule in StrSplit(Header(http, "X-Rate-Limit-Rules"), ",", " ") {
        limits := StrSplit(Header(http, "X-Rate-Limit-" rule), ",", " ")
        states := StrSplit(Header(http, "X-Rate-Limit-" rule "-State"), ",", " ")
        for i, limit in limits {
            l := StrSplit(limit, ":"), s := StrSplit(i <= states.Length ? states[i] : "", ":")
            if (l.Length != 3 || s.Length != 3)
                continue
            if (s[3] > 0)
                pause := Max(pause, s[3] * 1000)
            else if (s[1] >= l[1] - 1)           ; one more would reach the limit
                pause := Max(pause, l[2] * 1000)
            else if (s[1] >= l[1] / 2)           ; past half: spread the rest evenly
                pause := Max(pause, Ceil(l[2] * 1000 / l[1]))
        }
    }
    return pause
}

Header(http, name) {
    try
        return http.getResponseHeader(name) ""
    return ""
}

; All traded pairs by league: {a, b, x, y}, where x of a changed hands for y of b.
; "only" limits it to one league, which is much faster.
ReadMarkets(text, &unknown, only := "") {
    static pattern := '^([^"]+)".*?"market_pair":\["Metadata/Items/([^"]+)","Metadata/Items/([^"]+)"\],"volume_traded":\{"Metadata/Items/\2":(\d+),"Metadata/Items/\3":(\d+)\}'
    leagues := Map(), missing := Map()
    for part in StrSplit(text, '{"league":"') {
        if (A_Index = 1 || (only != "" && SubStr(part, 1, StrLen(only) + 1) != only '"'))
            continue
        if !RegExMatch(part, pattern, &m)
            continue
        if (m[4] = 0 || m[5] = 0)
            continue
        for id in [m[2], m[3]]
            if !ItemIds.Has(id)
                missing[id] := true
        if (!ItemIds.Has(m[2]) || !ItemIds.Has(m[3]))
            continue
        if !leagues.Has(m[1])
            leagues[m[1]] := []
        leagues[m[1]].Push({a: ItemIds[m[2]], b: ItemIds[m[3]], x: Integer(m[4]), y: Integer(m[5])})
    }
    unknown := missing.Count
    return leagues
}

; League to fetch, from League under [Settings] in the .ini. Adds an empty line there
; the first time, so it is easy to find.
LoadLeague() {
    missing := "`n"                              ; cannot be a real value
    league := IniRead(IniPath, "Settings", "League", missing)
    if (league != missing)
        return Trim(league)
    IniWrite("", IniPath, "Settings", "League")
    return ""
}

; The league named in the .ini if it had trades, otherwise the busiest one.
ChooseLeague(leagues) {
    if leagues.Has(ApiLeague)
        return ApiLeague
    busiest := "", most := 0
    for league, pairs in leagues
        if (pairs.Length > most)
            busiest := league, most := pairs.Length
    return busiest
}

; Drops pairs with few units traded, and pairs whose price is more than ApiMaxGap % away
; from what the two items are worth in their busiest market against Divine, Chaos or Exalted.
KeepSoundPairs(pairs) {
    busy := []
    for pair in pairs
        if (pair.x >= ApiMinUnits && pair.y >= ApiMinUnits)
            busy.Push(pair)

    worth := Map("Divine Orb", 1.0)              ; value of each item in Divine
    for pair in busy
        for hub in ["Chaos Orb", "Exalted Orb"] {
            if (pair.a = hub && pair.b = "Divine Orb")
                worth[hub] := pair.y / pair.x
            else if (pair.b = hub && pair.a = "Divine Orb")
                worth[hub] := pair.x / pair.y
        }
    hubs := worth.Clone(), turnover := Map()
    for pair in busy
        for side in [[pair.a, pair.b, pair.x, pair.y], [pair.b, pair.a, pair.y, pair.x]] {
            if (hubs.Has(side[1]) || !hubs.Has(side[2]))
                continue
            value := side[4] * hubs[side[2]]
            if (!turnover.Has(side[1]) || value > turnover[side[1]])
                turnover[side[1]] := value, worth[side[1]] := value / side[3]
        }

    kept := [], limit := Ln(1 + ApiMaxGap / 100)
    for pair in busy
        if (worth.Has(pair.a) && worth.Has(pair.b)
            && Abs(Ln(pair.x * worth[pair.a] / (pair.y * worth[pair.b]))) <= limit)
            kept.Push(pair)
    return kept
}

; v: how many "get" one "give" bought on average. cap: how many "give" were traded.
StoreApi(give, get, v, cap, hour) {
    ApiBook[give "|" get] := {best: v, avg: v, cap: cap, t: A_TickCount - (UnixNow() - hour - 3600) * 1000
        , sure: true, none: false, typed: false, source: "api", rows: [], offers: true}
}

; Names of all fetched items, alphabetical.
ApiItems() {
    seen := Map()
    for key, unused in ApiBook
        seen[StrSplit(key, "|")[1]] := true
    names := []
    for name, unused in seen
        names.Push(name)
    return names
}

; ---- the last fetch is kept in a file, so it survives a restart

SaveApi() {
    lines := ApiLeagueName "`t" ApiHour "`n"
    for key, rate in ApiBook
        lines .= key "`t" rate.best "`t" rate.cap "`n"
    try {
        file := FileOpen(ApiPath, "w", "UTF-8")
        file.Write(lines)
        file.Close()
    }
}

LoadApi() {
    global ApiHour, ApiLeagueName
    try
        content := FileRead(ApiPath, "UTF-8")
    catch
        return
    Loop Parse, content, "`n", "`r" {
        parts := StrSplit(A_LoopField, "`t")
        if (A_Index = 1) {
            if (parts.Length != 2 || !IsInteger(parts[2]) || UnixNow() - parts[2] > 86400)
                return                           ; too old to be useful
            ApiLeagueName := parts[1], ApiHour := Integer(parts[2])
            continue
        }
        names := StrSplit(parts.Length = 3 ? parts[1] : "", "|")
        if (names.Length = 2 && IsNumber(parts[2]) && IsNumber(parts[3]) && parts[2] > 0)
            StoreApi(names[1], names[2], Number(parts[2]), Number(parts[3]), ApiHour)
    }
    AddItems(ApiItems())
}

ClearApi() {
    global ApiHour := 0
    ApiBook.Clear()
    try FileDelete(ApiPath)
}

UnixNow() => DateDiff(A_NowUTC, "19700101000000", "Seconds")

; End of an hour in your local time.
HourText(hour) => FormatTime(DateAdd(A_Now, hour + 3600 - UnixNow(), "Seconds"), "HH:mm")
