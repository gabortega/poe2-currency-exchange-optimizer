; History.ahk  -  keeps the hourly exchange data of your league for PoE2-CX-Optimizer.ahk
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it from the "Lib" folder, its local library.
;
; "Fetch Rates" downloads every hour since the league started that is not on disk yet,
; newest first. It can be stopped at any time and carries on where it was next time.
; Files, one folder per league in archived\api:
;   <yyyy-MM-dd>.csv Hour (UTC), Item A, Item B, Volume A, Volume B
;                    price of the hour: Volume A of item A changed hands for Volume B of item B
;   hours.txt        the hours already stored, Unix time
; Called by Api.ahk: FillHistory, KeepHour, and StopHistory, which its Stop sets.

#Requires AutoHotkey v2.0

global StopHistory := false

; Downloads what is missing. Returns the text for the status line.
FillHistory(league, latest) {
    have := StoredHours(league)
    start := LeagueStart(league, latest, have)
    if StopHistory
        return "Stopped while looking for the league start. Press Fetch Rates to carry on."
    missing := [], hour := latest
    while (hour >= start) {
        if !have.Has(hour)
            missing.Push(hour)
        hour -= 3600
    }
    since := FormatTime(HourStamp(start), "MMM d")
    failures := 0, added := 0
    for hour in missing {
        if StopHistory
            break
        SetStatus("History of " league ": " A_Index " of " missing.Length " missing hours (" FormatTime(HourStamp(hour), "MMM d, HH:mm")
            . " UTC). You can keep using the app, or press Stop.")
        try {
            GetHour(league, hour, latest)
            added += 1, failures := 0
        } catch as err {
            if StopHistory
                break
            failures += 1
            if (failures >= 3 || InStr(err.Message, "asked for a pause"))
                return "History paused: " err.Message ". Press Fetch Rates to carry on."
        }
    }
    left := missing.Length - added
    if left
        return (StopHistory ? "Stopped. " : "") "History: " added " hours added, " left " still missing. Press Fetch Rates to carry on."
    return "History complete since " since (added ? ", " added " hours added." : ".")
}

; Downloads and stores one hour. True if the league had trades in it.
GetHour(league, hour, latest) {
    text := HttpGet(ApiUrl(hour))
    if !InStr(text, '{"league":"' league '"') {
        if (text != "" || latest - hour > 6 * 3600)  ; empty for good, not just late
            MarkHour(league, hour)
        return false
    }
    leagues := ReadMarkets(text, &unknown, league)
    KeepHour(league, hour, leagues.Has(league) ? leagues[league] : [])
    return true
}

; Adds an hour to the file of its day, without pairs that hardly traded.
KeepHour(league, hour, pairs) {
    if StoredHours(league).Has(hour)
        return
    sep := RegRead("HKEY_CURRENT_USER\Control Panel\International", "sList", ",")
    stamp := HourStamp(hour), label := FormatTime(stamp, "yyyy-MM-dd HH:mm"), lines := ""
    for pair in pairs
        if (pair.x >= ApiMinUnits && pair.y >= ApiMinUnits)
            lines .= label sep pair.a sep pair.b sep pair.x sep pair.y "`n"
    file := LeagueFolder(league) "\" FormatTime(stamp, "yyyy-MM-dd") ".csv"
    if !FileExist(file)
        lines := "Hour (UTC)" sep "Item A" sep "Item B" sep "Volume A" sep "Volume B`n" lines
    FileAppend(lines, file, "UTF-8")
    MarkHour(league, hour)
}

; ---- which hours are on disk

StoredHours(league) {
    static cache := Map()
    if cache.Has(league)
        return cache[league]
    hours := Map()
    try
        content := FileRead(LeagueFolder(league) "\hours.txt")
    catch
        content := ""
    Loop Parse, content, "`n", "`r"
        if IsInteger(A_LoopField)
            hours[Integer(A_LoopField)] := true
    cache[league] := hours
    return hours
}

MarkHour(league, hour) {
    StoredHours(league)[hour] := true
    FileAppend(hour "`n", LeagueFolder(league) "\hours.txt")
}

LeagueFolder(league) {
    folder := ArchiveDir "\api\" RegExReplace(league, '[\\/:*?"<>|]', "_")
    DirCreate(folder)
    return folder
}

; ---- when the league started

; First hour with trades in the league, found once and then kept in the .ini. Goes back
; week by week until the league is gone, then narrows it down to the hour. Leagues that
; never end, such as Standard, are cut off at MaxHistoryDays.
LeagueStart(league, latest, have) {
    saved := IniRead(IniPath, "LeagueStart", league, "")
    if IsInteger(saved)
        return Max(Integer(saved), latest - MaxHistoryDays * 86400)
    SetStatus("Looking for the start of " league "...")
    with := latest, oldest := latest - MaxHistoryDays * 86400
    Loop {
        without := with - 7 * 86400
        if (without < oldest)
            return oldest
        if StopHistory
            return latest
        if !HourHasLeague(league, without, latest, have)
            break
        with := without
    }
    while (with - without > 3600) {
        if StopHistory
            return latest
        middle := without + (with - without) // 7200 * 3600
        if HourHasLeague(league, middle, latest, have)
            with := middle
        else
            without := middle
    }
    IniWrite(with, IniPath, "LeagueStart", league)
    return with
}

HourHasLeague(league, hour, latest, have) {
    if have.Has(hour)
        return true
    text := HttpGet(ApiUrl(hour))
    if !InStr(text, '{"league":"' league '"')
        return false
    leagues := ReadMarkets(text, &unknown, league)
    KeepHour(league, hour, leagues.Has(league) ? leagues[league] : [])
    return true
}

; AutoHotkey time (UTC) of a Unix hour.
HourStamp(hour) => DateAdd("19700101000000", hour, "Seconds")
