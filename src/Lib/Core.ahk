; Core.ahk  -  data handling for PoE2-CX-Optimizer.ahk
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib" folder, its local library.
;
; Takes what the screen reader found (or what was typed by hand), checks it, keeps it,
; and saves it to the .ini and the history file. It does not look at the screen.
; Settings and shared data are globals set at the top of the main script.
;
; Main entry point: StoreRead(want, have, avail, comp, sure, noAvail, noComp)
;   avail, comp   rows of the two trade lists: [{n: row, a: buying, b: selling, s: stock}, ...]
;   sure          false if the reader had doubts
;   noAvail, noComp   true if that list was empty
;   typed         true if entered by hand

#Requires AutoHotkey v2.0

; ================================================================ storing a read

; Ratios are Buying : Selling, best row first.
; Available Trades is what you pay to buy now. Competing Trades is what others bid for
; the same item, so it is what you would get by selling it back now.
; noAvail and noComp: the list is empty, so that direction cannot be traded right now.
StoreRead(want, have, avail, comp, sure, noAvail := false, noComp := false, typed := false) {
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
    else if (!typed && RateBook.Has(want "|" have)) {
        RateBook.Delete(want "|" have)              ; unreadable: an old value would mislead
        try IniDelete(IniPath, "rates", want "|" have)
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
    try IniDelete(IniPath, "rates", key)
}

SetRate(give, get, rate) {
    Recount(rate)
    RateBook[give "|" get] := rate
    SaveRate(give "|" get)
}

; Works out price and stock from the rows of a rate, using the current percentage.
; Rates saved by older versions have no rows and keep the values they came with.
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
    IniWrite(MaxRateGap, IniPath, "options", "gap")
    for key, rate in RateBook
        Recount(rate)
    return true
}

LoadOwnMinutes() {
    global OwnFirst
    saved := StrReplace(Trim(IniRead(IniPath, "options", "own rate minutes", "")), ",", ".")
    if (saved = "")                              ; put it in the file, so that it can be found there
        IniWrite(OwnFirst, IniPath, "options", "own rate minutes")
    else if (IsNumber(saved) && saved >= 1 && saved <= 1440)
        OwnFirst := Number(saved)
}

LoadRateGap() {
    global MaxRateGap
    saved := IniRead(IniPath, "options", "gap", "")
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
    if !Reader
        return
    action := Reader.%part%
    action()
}

; What to do to refresh a rate, for messages.
HowToRead() => Reader ? "press " KeyRead : "use Edit Rates > Create"

; ================================================================ gold costs

; Gold per item = order cost / amount bought. It is always a whole number, so a
; fraction means one of the two was misread and the old value is kept.
StoreGold(item, amount, gold) {
    if (amount < 1 || gold < 1)
        return
    each := gold / amount
    if (Abs(each - Round(each)) > 0.001)
        return
    each := Round(each)
    if (GoldCosts.Has(item) && GoldCosts[item] = each)
        return
    GoldCosts[item] := each
    IniWrite(each, IniPath, "gold", item)
}

; Fills KnownNames and GoldCosts from items.jsonl. Without the file only the preset items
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

LoadGoldCosts() {
    Loop Parse, IniRead(IniPath, "gold", , ""), "`n" {
        at := InStr(A_LoopField, "=")
        if (at && IsInteger(SubStr(A_LoopField, at + 1)))
            GoldCosts[SubStr(A_LoopField, 1, at - 1)] := Integer(SubStr(A_LoopField, at + 1))
    }
}

; ================================================================ saved rates and choices

SaveRate(key) {
    rate := RateBook[key], rows := ""
    for r in rate.rows
        rows .= (rows = "" ? "" : ";") r.a ":" r.b ":" r.s
    IniWrite((rate.none ? "none" : rate.best) "," rate.avg "," (rate.sure ? 1 : 0) "," A_NowUTC "," rate.cap
        . "," (rate.typed ? "typed" : "read") "," (rate.offers ? "offers" : "bids") "," rows, IniPath, "rates", key)
}

; Restores saved rates with their real age, then the last Buy and Sell choice.
LoadRates() {
    global BuyName, SellName
    Loop Parse, IniRead(IniPath, "rates", , ""), "`n" {
        at := InStr(A_LoopField, "=")
        key := SubStr(A_LoopField, 1, at - 1), names := StrSplit(key, "|")
        parts := StrSplit(SubStr(A_LoopField, at + 1), ",")
        if (!at || names.Length != 2 || parts.Length < 4 || (parts[1] != "none" && !IsNumber(parts[1])) || !IsNumber(parts[2]) || !IsTime(parts[4]))
            continue
        age := DateDiff(A_NowUTC, parts[4], "Seconds")
        none := parts[1] = "none"
        if ((!none && (parts[1] <= 0 || parts[2] <= 0)) || age > KeepDays * 86400) {
            try IniDelete(IniPath, "rates", key)
            continue
        }
        ; Older versions saved no stock, or counted it differently: unknown until read again.
        typed := parts.Length >= 6 && parts[6] = "typed"
        current := parts.Length = 5 || parts.Length = 8 || typed
        rows := []
        if (parts.Length = 8)
            for piece in StrSplit(parts[8], ";") {
                p := StrSplit(piece, ":")
                if (p.Length = 3 && IsNumber(p[1]) && IsNumber(p[2]) && IsNumber(p[3]) && p[1] > 0 && p[2] > 0)
                    rows.Push({n: rows.Length + 1, a: Number(p[1]), b: Number(p[2]), s: Number(p[3])})
            }
        cap := current && IsNumber(parts[5]) ? Number(parts[5]) : ""
        RateBook[key] := {cap: cap, best: none ? 0 : Number(parts[1]), avg: none ? 0 : Number(parts[current ? 2 : 1]), t: A_TickCount - Max(0, age) * 1000, sure: parts[3] = "1", none: none, typed: typed
            , rows: rows, offers: parts.Length < 8 || parts[7] = "offers"}
        Recount(RateBook[key])
        AddItem(names[1])
        AddItem(names[2])
    }
    buy := IniRead(IniPath, "options", "buy", ""), sell := IniRead(IniPath, "options", "sell", "")
    if (buy != sell && InList(Items, buy) && InList(Items, sell)) {
        BuyName := buy, SellName := sell
        SelectItems()
    }
}

SaveChoice() {
    IniWrite(BuyName, IniPath, "options", "buy")
    IniWrite(SellName, IniPath, "options", "sell")
}

LoadExcluded() {
    Loop Parse, IniRead(IniPath, "excluded", , ""), "`n" {
        at := InStr(A_LoopField, "=")
        if at
            Excluded[SubStr(A_LoopField, 1, at - 1)] := true
    }
}

; Excluded rates, one "give|get" per line. The version before kept them in the .ini.
LoadExcludedRates() {
    try
        content := FileRead(ExcludedPath, "UTF-8")
    catch
        content := StrReplace(IniRead(IniPath, "excluded rates", , ""), "=1")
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
        try IniDelete(IniPath, "excluded rates")
    } catch as err
        SetStatus("Could not save the excluded rates: " err.Message)
}

ClearRates(message) {
    RateBook.Clear()
    ClearApi()
    try IniDelete(IniPath, "rates")                     ; the history file is kept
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
                FileMove(HistoryPath, StrReplace(HistoryPath, ".csv", "-until-" A_Now ".csv"))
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

; The app used to be called PoE2-Rates, and so were its files. Gives them the new name,
; never overwriting a file that already has it. Runs before anything reads the .ini.
RenameOldFiles() {
    old := A_ScriptDir "\PoE2-Rates"
    for from, to in Map(old ".ini", IniPath, old "-api.txt", ApiPath, old "-excluded.txt", ExcludedPath)
        if (FileExist(from) && !FileExist(to))
            try FileMove(from, to)
    Loop Files, ArchiveDir "\PoE2-Rates-history*.csv" {
        target := ArchiveDir "\" StrReplace(A_LoopFileName, "PoE2-Rates", "PoE2-CX-Optimizer", , , 1)
        if !FileExist(target)
            try FileMove(A_LoopFilePath, target)
    }
}

; Earlier versions kept the history next to the script. Moves those files to the archive
; folder without overwriting anything. A file open in Excel is moved at the next start.
MoveOldHistory() {
    try DirCreate(ArchiveDir)
    for prefix in ["PoE2-Rates", "PoE2-CX-Optimizer"]
        Loop Files, A_ScriptDir "\" prefix "-history*.csv" {
            target := ArchiveDir "\" StrReplace(A_LoopFileName, "PoE2-Rates", "PoE2-CX-Optimizer", , , 1)
            if FileExist(target)
                target := StrReplace(target, ".csv", "-moved-" A_Now ".csv")
            try FileMove(A_LoopFilePath, target)
        }
}

; ================================================================ item names and numbers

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
    hit := ClosestName(t, KnownNames, 0.82)
    if HasLevel(hit)                                ; a level must be given exactly
        return ""
    if (hit != "")
        return hit
    ; Unlisted items need a stricter match, so Lesser/Greater versions stay separate.
    hit := ClosestName(t, LearnedNames, 0.92)
    if (hit != "")
        return hit
    LearnedNames.Push(t)
    return t
}

; Names that differ only by a number, such as "Uncut Skill Gem (Level 3)".
HasLevel(name) => RegExMatch(name, "\d") > 0

ClosestName(text, list, threshold) {
    best := "", bestScore := 0
    if (Trim(text) = "")
        return ""
    text := Trim(text)
    for name in list {
        ; The first words must be alike too, so Lesser, Greater and Perfect are not mixed up.
        if (Similarity(StrSplit(text, " ")[1], StrSplit(name, " ")[1]) < 0.6)
            continue
        score := Similarity(text, name)
        if (score > bestScore)
            best := name, bestScore := score
    }
    return bestScore >= threshold ? best : ""
}

Similarity(s, t) => 1 - EditDistance(StrLower(s), StrLower(t)) / Max(1, StrLen(s), StrLen(t))

EditDistance(s, t) {
    prev := []
    Loop StrLen(t) + 1
        prev.Push(A_Index - 1)
    Loop Parse, s {
        i := A_Index, ch := A_LoopField
        cur := [i]
        Loop Parse, t {
            cost := (ch = A_LoopField) ? 0 : 1
            cur.Push(Min(cur[A_Index] + 1, prev[A_Index + 1] + 1, prev[A_Index] + cost))
        }
        prev := cur
    }
    return prev[prev.Length]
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
