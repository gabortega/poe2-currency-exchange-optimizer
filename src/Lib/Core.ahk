; Core.ahk  -  data handling for PoE2-CX-Optimizer.ahk
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib" folder, its local library.
;
; Takes what the screen reader found (or what was typed by hand), checks it, keeps it,
; and saves it to the .ini and the history file. It does not look at the screen.
; Settings and shared data are globals set at the top of the main script.
;
; Main entry point: StoreRead(want, have, avail, comp, sure, noAvail, noComp, typed)
;   avail, comp   rows of the two trade lists: [{n: row, a: buying, b: selling, s: stock}, ...]
;   sure          false if the reader had doubts
;   noAvail, noComp   true if that list was empty
;   typed         true if entered by hand
; Other entry points: LoadItems, LoadRates, ClearRates, ResolveName, FuzzyMatcher, Setting;
; The UI files and Screen\Reader.ahk also use its smaller helpers (SetRate, Recount, CleanNumber and others).
; At the end: the wording and window helpers that several of the Lib\UI files share.

#Requires AutoHotkey v2.0

; ================================================================ storing a read

; Ratios are Buying : Selling, best row first.
; Available Trades is what you pay to buy now. Competing Trades is what others bid for
; the same item, so it is what you would get by selling it back now.
; noAvail and noComp: the list is empty, so that direction cannot be traded right now. oneSide: the screen shows no
; Competing Trades at all (keyboard-and-mouse layout), so the saved reverse rate is kept, not dropped as unreadable.
StoreRead(want, have, avail, comp, sure, noAvail := false, noComp := false, typed := false, oneSide := false) {
    again := ", press " KeyRead " again)"
    note := sure ? "" : "  (Market Ratio and first Available row differ" again
    if !InOrder(avail, -1) || !InOrder(comp, 1)
        sure := false, note := "  (rows are out of order" again

    hasAvail := !noAvail && HasFirst(avail), hasComp := !noComp && HasFirst(comp)
    if hasAvail {
        buy := Summarise(avail, true)               ; want per 1 have
        if (!typed && JumpedFar(have, want, UseAverage ? buy.avg : buy.best))
            sure := false, note := "  (over 3x away from the last read" again
    }
    if hasComp
        back := Summarise(comp, false)
    ; Bids are never better than the offers. Rare items can have a wide gap (70 against
    ; 240), but a lost decimal point makes it 100 times.
    if (!typed && hasAvail && hasComp && (back.best < buy.best * 0.9999 || back.best > buy.best * 10))
        sure := false, note := "  (the two trade lists do not fit together" again

    if hasAvail
        SetRate(have, want, {rows: avail, offers: true, t: A_TickCount, sure: sure, none: false, typed: typed})
    else if noAvail
        SetRate(have, want, {rows: [], offers: true, t: A_TickCount, sure: true, none: true, typed: typed})
    if hasComp
        SetRate(want, have, {rows: comp, offers: false, t: A_TickCount, sure: sure, none: false, typed: typed})
    else if noComp
        SetRate(want, have, {rows: [], offers: true, t: A_TickCount, sure: true, none: true, typed: typed})
    else if (!typed && !oneSide && RateBook.Has(want "|" have)) {
        RateBook.Delete(want "|" have)              ; unreadable: an old value would mislead
        try IniDelete(IniPath, "Rates", want "|" have)
    }

    if noAvail
        note .= "  (nobody is offering " ShortName(want) ")"
    if noComp
        note .= "  (nobody is buying " ShortName(want) " with " ShortName(have) ")"
    if !LogRead(want, have, avail, comp, sure)
        note .= "  (not added to the history file: close it in Excel)"
    SetStatus((typed ? "Saved" : "Read") ": buying " want " with " have note)
    AddItem(want)
    AddItem(have)
    RenderTable()
}

DeleteRate(key) {
    if !RateBook.Has(key)
        return
    RateBook.Delete(key)
    try IniDelete(IniPath, "Rates", key)
}

SetRate(give, get, rate) {
    Recount(rate)
    RateBook[give "|" get] := rate
    SaveRate(give "|" get)
}

; Works out price and stock from the rows of a rate, using the current percentage.
; A rate without rows keeps the values it came with.
Recount(rate) {
    if rate.none {
        rate.best := 0, rate.avg := 0, rate.cap := ""
        return
    }
    if !rate.rows.Length
        return
    result := Summarise(rate.rows, rate.offers)
    rate.best := rate.offers ? result.best : 1 / result.best
    rate.avg := rate.offers ? result.avg : 1 / result.avg
    rate.cap := result.cap
}

; Changes the percentage and recalculates every rate. False if the text is not usable.
SetRateGap(text) {
    global MaxRateGap
    text := StrReplace(Trim(text), ",", ".")
    if (!IsNumber(text) || text < 0 || text > 100)
        return false
    MaxRateGap := Number(text)
    IniWrite(MaxRateGap, IniPath, "Options", "Gap")
    for key, rate in RateBook
        Recount(rate)
    return true
}

LoadOwnMinutes() {
    global OwnFirst
    saved := StrReplace(Trim(IniRead(IniPath, "Settings", "OwnRatesExpiryInMinutes", "")), ",", ".")
    if (saved = "")                              ; put it in the file, so that it can be found there
        IniWrite(OwnFirst, IniPath, "Settings", "OwnRatesExpiryInMinutes")
    else if (IsNumber(saved) && saved >= 1 && saved <= 1440)
        OwnFirst := Number(saved)
}

; The limit typed in "Max gold per trade", or the default.
LoadGoldCap() {
    saved := IniRead(IniPath, "Options", "MaxGold", "")
    return IsInteger(saved) && saved > 0 ? Integer(saved) : DefaultGoldCap
}

LoadRateGap() {
    global MaxRateGap
    saved := IniRead(IniPath, "Options", "Gap", "")
    if (IsNumber(saved) && saved >= 0 && saved <= 100)
        MaxRateGap := Number(saved)
}

JumpedFar(give, get, v) {
    old := OwnRate(give, get)
    return old && IsFresh(old) && (v / old.v > 3 || old.v / v > 3)
}

HasFirst(rows) => rows.Length > 0 && rows[1].n = 1

; Runs a part of the optional screen reader: "read", "calibrate" or "showBoxes".
UseReader(part) {
    if (!Reader || StartUpLeft && part != "prepare")   ; nothing until the start-up is over: the status line says so
        return
    action := Reader.%part%
    action()
}

; What to do to refresh a rate, for messages.
HowToRead() => Reader ? "press " KeyRead : "use Edit Rates > Create"

; ================================================================ item list and gold costs

; Fills KnownNames and GoldCosts from Items.jsonl. Gold per item comes from there only (PoE2DB): the screen is not read
; for it, and an old [Gold] section in the .ini is ignored. Without the file only the preset items
; are known; others can still be read or typed.
LoadItems() {
    KnownNames.Length := 0, ItemIds.Clear(), ItemGroups.Clear(), GoldCosts.Clear()   ; also called again after an update
    try
        content := FileRead(ItemsPath, "UTF-8")
    catch
        content := ""
    Loop Parse, content, "`n", "`r" {
        if !RegExMatch(A_LoopField, '"name"\s*:\s*"((?:[^"\\]|\\.)+)"', &name)
            continue
        item := StrReplace(StrReplace(name[1], '\"', '"'), "\\", "\")
        KnownNames.Push(item)
        if RegExMatch(A_LoopField, '"id"\s*:\s*"([^"]+)"', &id)
            ItemIds[id[1]] := item
        if RegExMatch(A_LoopField, '"gold"\s*:\s*(\d+)', &gold)
            GoldCosts[item] := Integer(gold[1])
        category := RegExMatch(A_LoopField, '"category"\s*:\s*"([^"]+)"', &found) ? found[1] : ""
        group := RegExMatch(A_LoopField, '"group"\s*:\s*"([^"]+)"', &found) ? found[1] : category
        ItemGroups[item] := {group: group, search: category " " group}
    }
    if !KnownNames.Length
        for item in PresetItems
            KnownNames.Push(item)
}

; ================================================================ saved rates and choices

SaveRate(key) {
    rate := RateBook[key], rows := ""
    for r in rate.rows
        rows .= (rows = "" ? "" : ";") r.a ":" r.b ":" r.s
    IniWrite((rate.none ? "none" : rate.best) "," rate.avg "," (rate.sure ? 1 : 0) "," A_NowUTC "," rate.cap
        . "," (rate.typed ? "typed" : "read") "," (rate.offers ? "offers" : "bids") "," rows, IniPath, "Rates", key)
}

; Restores saved rates with their real age, then the last Buy and Sell choice.
LoadRates() {
    global BuyName, SellName
    Loop Parse, IniRead(IniPath, "Rates", , ""), "`n" {
        at := InStr(A_LoopField, "=")
        key := SubStr(A_LoopField, 1, at - 1), names := StrSplit(key, "|")
        parts := StrSplit(SubStr(A_LoopField, at + 1), ",")
        ; best, avg, sure, saved at (UTC), stock, typed or read, offers or bids, rows (as SaveRate writes them)
        if (!at || names.Length != 2 || parts.Length != 8 || (parts[1] != "none" && !IsNumber(parts[1])) || !IsNumber(parts[2]) || !IsTime(parts[4]))
            continue
        age := DateDiff(A_NowUTC, parts[4], "Seconds")
        none := parts[1] = "none"
        if ((!none && (parts[1] <= 0 || parts[2] <= 0)) || age > KeepDays * 86400) {
            try IniDelete(IniPath, "Rates", key)
            continue
        }
        rows := []
        for piece in StrSplit(parts[8], ";") {
            p := StrSplit(piece, ":")
            if (p.Length = 3 && IsNumber(p[1]) && IsNumber(p[2]) && IsNumber(p[3]) && p[1] > 0 && p[2] > 0)
                rows.Push({n: rows.Length + 1, a: Number(p[1]), b: Number(p[2]), s: Number(p[3])})
        }
        RateBook[key] := {cap: IsNumber(parts[5]) ? Number(parts[5]) : "", best: none ? 0 : Number(parts[1])
            , avg: none ? 0 : Number(parts[2]), t: A_TickCount - Max(0, age) * 1000, sure: parts[3] = "1", none: none
            , typed: parts[6] = "typed", rows: rows, offers: parts[7] = "offers"}
        Recount(RateBook[key])
        AddItem(names[1])
        AddItem(names[2])
    }
    buy := IniRead(IniPath, "Options", "Buy", ""), sell := IniRead(IniPath, "Options", "Sell", "")
    if (buy != sell && InList(Items, buy) && InList(Items, sell)) {
        BuyName := buy, SellName := sell
        SelectItems()
    }
}

SaveChoice() {
    IniWrite(BuyName, IniPath, "Options", "Buy")
    IniWrite(SellName, IniPath, "Options", "Sell")
}

; Excluded rates, one "give|get" per line.
LoadExcludedRates() {
    try
        content := FileRead(ExcludedPath, "UTF-8")
    catch
        return
    Loop Parse, content, "`n", "`r"
        if InStr(A_LoopField, "|")
            ExcludedRates[A_LoopField] := true
}

; Replaces the excluded rates by a new set and saves it.
SaveExcludedRates(ticks) {
    global ExcludedRates := ticks.Clone()
    lines := ""
    for key, unused in ticks
        lines .= key "`n"
    try {
        file := FileOpen(ExcludedPath, "w", "UTF-8")
        file.Write(lines)
        file.Close()
    } catch as err
        SetStatus("Could not save the excluded rates: " err.Message)
}

ClearRates(message) {
    RateBook.Clear()
    ClearApi()
    try IniDelete(IniPath, "Rates")                     ; the history file is kept
    ResetItems()
    RenderTable()
    SetStatus(message)
}

; ================================================================ history file

; Adds one line to the history. Prices are how much of the sold item one bought item costs.
; Uses the separators set in Windows, so Excel opens it in columns.
LogRead(want, have, avail, comp, sure) {
    region := "HKEY_CURRENT_USER\Control Panel\International"
    decimal := RegRead(region, "sDecimal", "."), sep := RegRead(region, "sList", ",")
    if (sep = decimal)
        sep := ";"
    header := "Time" sep "Buying" sep "Selling", line := FormatTime(, "yyyy-MM-dd HH:mm:ss") sep want sep have
    for name, rows in Map("Available", avail, "Competing", comp)
        Loop RowsUsed {
            n := A_Index, price := "", stock := ""
            for row in rows
                if (row.n = n)
                    price := StrReplace(Round(row.b / row.a, 6), ".", decimal), stock := row.s > 0 ? row.s : ""
            header .= sep name " " n " price" sep name " " n " stock"
            line .= sep price sep stock
        }
    header .= sep "Gold per item bought" sep "Reliable"
    line .= sep (GoldCosts.Has(want) ? GoldCosts[want] : "") sep (sure ? "yes" : "no")
    try {
        DirCreate(ArchiveDir)
        if FileExist(HistoryPath) {
            old := FileOpen(HistoryPath, "r", "UTF-8")
            firstLine := RTrim(old.ReadLine(), "`r`n")
            old.Close()
            if (firstLine != header)                ; different columns: start a new file
                FileMove(HistoryPath, StrReplace(HistoryPath, ".csv", "-Until-" A_Now ".csv"))
        }
        FileAppend((FileExist(HistoryPath) ? "" : header "`n") line "`n", HistoryPath, "UTF-8")
        return true
    }
    return false
}

; Opens the folder with the history files in Explorer.
OpenHistory() {
    try {
        DirCreate(ArchiveDir)
        Run('explorer.exe "' ArchiveDir '"')
    } catch
        SetStatus("Could not open " ArchiveDir)
}

; A setting meant for editing by hand, from [Settings] in the .ini. A missing one is written there with its default,
; so the file lists them all; an unusable value falls back to the default. A list is comma-separated.
Setting(name, default, lowest := 0) {
    missing := "`n"
    saved := IniRead(IniPath, "Settings", name, missing)
    if (saved = missing) {
        text := default
        if (default is Array) {
            text := ""
            for entry in default
                text .= (text = "" ? "" : ", ") entry
        }
        try IniWrite(text, IniPath, "Settings", name)
        return default
    }
    saved := Trim(saved)
    if (default is Array) {
        list := []
        for entry in StrSplit(saved, ",")
            if (Trim(entry) != "")
                list.Push(Trim(entry))
        return list.Length ? list : default
    }
    if IsNumber(default) {
        saved := StrReplace(saved, ",", ".")
        return IsNumber(saved) && saved >= lowest ? Number(saved) : default
    }
    return saved = "" ? default : saved
}

; ================================================================ item names and numbers

; Match.dll does the name matching (Match.c, built here by Build-DLLs.cmd at the repository's root, or by CI next
; to the exe). The app doesn't start without it (PoE2-CX-Optimizer.ahk).
global MatchMissing := !DllCall("LoadLibrary", "str", A_IsCompiled ? A_ScriptDir "\Match.dll" : A_LineFile "\..\Match.dll", "ptr")

ResolveName(raw) {
    ; An exact name wins, which also covers names with levels, accents and colons.
    exact := Trim(RegExReplace(StrReplace(raw, Chr(0x2019), "'"), "\s+", " "))
    for list in [KnownNames, LearnedNames]
        for name in list
            if (name = exact)
                return name
    t := StrReplace(raw, Chr(0x2019), "'")
    t := StrReplace(StrReplace(t, "1", "l"), "0", "o")
    t := RegExReplace(t, "[^A-Za-z' \-]", " ")
    t := Trim(RegExReplace(t, "\s+", " "))
    if (StrLen(t) < 4)
        return ""
    hit := FuzzyMatcher(t, KnownNames, 0.82, &unclear)
    if (HasLevel(hit) || unclear)                   ; a level must be given exactly, and a name one letter from another
        return ""
    if (hit != "")
        return hit
    ; Unlisted items need a stricter match, so Lesser/Greater versions stay separate.
    hit := FuzzyMatcher(t, LearnedNames, 0.92)
    if (hit != "")
        return hit
    LearnedNames.Push(t)
    return t
}

; Names that differ only by a number, such as "Uncut Skill Gem (Level 3)".
HasLevel(name) => RegExMatch(name, "\d") > 0

; The name in list closest to text, or "" if none reaches threshold (0 to 1). Runs twice and keeps the better score: on
; the text as given, then on both sides as letters, digits and spaces only (AlphaNumeric), so a misread apostrophe,
; colon, bracket or accent costs nothing. unclear: the match isn't exact and another name is at most one edit further
; ("BEXR IDOL": Bear Idol 1 edit, Boar Idol 2), so one misread letter could have chosen it; the caller asks.
; The matching is in Match.dll (FuzzyMatch, Match.c); here the names are only prepared (NameForms).
FuzzyMatcher(text, list, threshold, &unclear := false) {
    unclear := false
    if (AlphaNumeric(text) = "")                    ; nothing read, or only marks ("'"): no first word to compare
        return ""
    seen := NameRecord(Trim(text), StrLower(Trim(text)), StrLower(AlphaNumeric(text))), names := Buffer(8 * Max(1, list.Length))
    for i, name in list
        NumPut("ptr", NameForms(name).data.Ptr, names, (i - 1) * 8)
    isUnclear := 0
    if ((found := DllCall("Match\FuzzyMatch", "ptr", seen.data, "double", threshold, "ptr", names, "int", list.Length
        , "int*", &isUnclear, "int")) < -1)
        throw Error("Match.dll: " (found = -2 ? "out of memory" : "a negative length"))
    unclear := isUnclear = 1
    return found < 0 ? "" : list[found + 1]
}

; A name as Match.dll reads it: made once per name and kept (a name is a string, so a kept entry never goes stale; the
; lists hold the known and learned names, a few hundred).
NameForms(name) {
    static kept := Map()
    if !kept.Has(name)
        kept[name] := NameRecord(name, StrLower(name), StrLower(AlphaNumeric(name)))
    return kept[name]
}

; The Name of Match.c (48 bytes): the three texts as UTF-16 (kept with the record, which points to them), their lengths,
; and the lengths of the first words of the two lowercase ones.
NameRecord(texts*) {
    record := {data: Buffer(48, 0), texts: []}
    for i, text in texts {
        record.texts.Push(copy := Buffer(StrPut(text, "UTF-16")))
        StrPut(text, copy, "UTF-16")
        NumPut("ptr", copy.Ptr, record.data, (i - 1) * 8), NumPut("int", StrLen(text), record.data, 24 + (i - 1) * 4)
        if (i > 1)
            NumPut("int", StrLen(StrSplit(text, " ")[1]), record.data, 36 + (i - 2) * 4)
    }
    return record
}

; Letters, digits and single spaces: accents dropped, any other character a space ("Oisín's Oath" is "Oisin s Oath",
; as the reader gives a missed apostrophe).
AlphaNumeric(text) {
    Loop Parse, "ÁÉÍÓÚáéíóú"
        text := StrReplace(text, A_LoopField, SubStr("AEIOUaeiou", A_Index, 1), true)
    return Trim(RegExReplace(RegExReplace(text, "[^A-Za-z0-9]", " "), " +", " "))
}

Similarity(s, t) => 1 - EditDistance(StrLower(s), StrLower(t)) / Max(1, StrLen(s), StrLen(t))

; The fewest characters replaced, dropped or added to turn s into t, A-Z alike in either case (Match.dll). limit: more
; than that is not needed exactly; the answer is then limit + 1, found early. 0: no limit.
EditDistance(s, t, limit := 0) {
    s := "" s, t := "" t                            ; texts, also when given a number
    if ((edits := DllCall("Match\EditDistance", "ptr", TextPack(&s), "ptr", TextPack(&t), "int", limit, "int")) < 0)
        throw Error("Match.dll: " (edits = -1 ? "out of memory" : "a negative length"))
    return edits
}

; The Text of Match.h (16 bytes): the characters of the variable text (which must outlive the call) and their length.
TextPack(&text) {
    packed := Buffer(16, 0)
    NumPut("ptr", StrPtr(text), "int", StrLen(text), packed)
    return packed
}

; The game shows at most two decimals, so three digits after a dot or comma are
; thousands: "23.75" is 23.75, but "2.812" is 2812.
CleanNumber(t) {
    t := RTrim(t, ".,")
    if !RegExMatch(t, "^(\d{1,3}(?:[.,]\d{3})+|\d+)(?:[.,](\d{1,2}))?$", &m)
        return 0
    whole := RegExReplace(m[1], "[.,]")
    return Number(m[2] = "" ? whole : whole "." m[2])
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

; ================================================================ shared by the windows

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
