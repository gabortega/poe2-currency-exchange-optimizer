; UITests.ahk  -  UI tests: start-up, the .ini settings, the hotkey dialog, the windows and the route details
; Not a program of its own: tests\RunUITests.ahk includes it. Locally, and on CI on main and release tags (ui-tests.yml):
; every test starts the real app from a
; copy of src\ in a folder of its own under %TEMP% (code, item list and icons; never the user's data) and drives its
; windows through their own controls. The copy gets a fetched hour for the current hour (ApiFixture), so the start-up
; fetch makes no request; the league check at start-up still asks GGG for the league list, a few hundred bytes.

#Requires AutoHotkey v2.0

global UiRoot   := LongPath(A_Temp) "\PoE2-CX-Optimizer-UITests"
global AppTitle := "PoE2 CX Optimizer"
global StartPattern := "^(Choose what to buy|No rates yet|Screen capture is disabled)"   ; StartText, set last
global KeyTitle := "PoE2 CX Optimizer - hotkeys not valid"
global KeyNamesTitle := "Build key names ahk_class #32770"   ; Content\Build-KeyNames.ahk's messages
global UiDirs   := []                           ; the copies the running test made (NewApp), checked after it

UITests := [
    UiTest("Start-up: the window, Help after Open history, the start text kept", Test_StartUp),
    UiTest("A new .ini gets every setting with its default", Test_SettingsWritten),
    UiTest("OutputCap changes Max stock in the table", Test_OutputCap),
    UiTest("MaxTrades limits the routes; an unusable value falls back to the default", Test_MaxTrades),
    UiTest("Invalid hotkey: Use default keys resets them and restarts", Test_KeysDefault),
    UiTest("Invalid hotkey: OK closes the app", Test_KeysOk),
    UiTest("Without Lib\Screen: the title says so, Calibrate and Show boxes are off", Test_NoReader),
    UiTest("Without Lib\Screen\Pixels.dll: the reader is off and the status line names the DLL", Test_NoPixels),
    UiTest("Without Lib\Screen\Names.dll and Numbers.dll: the reader is off and the status line names both", Test_NoLetterDigitDlls),
    UiTest("Without Lib\Match.dll: a message names the DLL and its build, and the app doesn't start", Test_NoMatch),
    UiTest("F7 toggles between the app and the game: front, then hidden with the focus on the game", Test_ToggleFocus),
    UiTest("F7 back to the app: its tables draw their item pictures at once, not after a click", Test_ToggleIcons),
    UiTest("Edit Rates and Create Rate open and close", Test_EditRates),
    UiTest("Create Rate: an unlisted name gets the closest one suggested, or none (FuzzyMatcher, 0.6)", Test_CreateSuggestion),
    UiTest("Max gold per trade: centred with Average, hides dearer routes, keeps the direct trade, is remembered", Test_MaxGold),
    UiTest("No Exclude column; the picked route in detail, its trades lined up, the trade that runs short", Test_RouteDetails),
    UiTest("The window shows only once the start-up is over: table filled, start text set", Test_ShownWhenReady),
    UiTest("The screen reader's icon grids are made at start-up, before any F6 (Grids.bin)", Test_GridsAtStartUp),
    UiTest("Build-KeyNames without Items.jsonl: a message names it, the Fontin page isn't offered", Test_KeyNamesNoItems),
    UiTest("Build-KeyNames with a file that isn't Fontin: the OpenType download named, KeyboardNames kept", Test_KeyNamesNoFont),
    UiTest("Build-KeyNames without Lib\Screen\Pixels.dll (its ink search): a message names the DLL", Test_KeyNamesNoPixels)
]

; ================================================================ helpers

; A path without 8.3 short names. GitHub's runners give TEMP as C:\Users\RUNNER~1\...; an app restarted by Reload runs
; under its long path, so FromFolder and StopApps would miss it: the restart test failed, and the app left running kept
; the job waiting. Seen on CI, then reproduced locally with TEMP set to a short path.
LongPath(path) {
    size := DllCall("GetLongPathNameW", "str", path, "ptr", 0, "uint", 0, "uint")
    if !size
        return path
    long := Buffer(size * 2)
    DllCall("GetLongPathNameW", "str", path, "ptr", long, "uint", size, "uint")
    return StrGet(long)
}

; A test that stops every app it started, whether it passed or not. Then every copy it made must still hold the
; fixture's rates: a start-up fetch that found a newer hour would have replaced them with GGG's (and asked GGG), and the
; test would have run on real data. That happened once, on an hour boundary (Max stock showed "?" in Test_OutputCap).
UiTest(name, test) => [name, () => Isolated(test)]

Isolated(test) {
    global UiDirs := []
    started := A_TickCount
    try
        test()
    catch as err {
        ; A key pressed or the mouse used during a test reaches the app's window when it has the focus (a letter picks
        ; another item in the Buy list, an arrow another route), so a failure then may be the input, not the app.
        ; A_TimeIdlePhysical counts only real input, through the hooks RunUITests.ahk installs.
        if (A_TimeIdlePhysical < A_TickCount - started)
            err.Message .= "  [keyboard or mouse used during this test: run again without touching them]"
        throw err
    } finally
        StopApps()
    for dir in UiDirs
        if (FileExist(dir "\PoE2-CX-Optimizer-API.txt") && InStr(FileRead(dir "\PoE2-CX-Optimizer-API.txt", "UTF-8"), "Test League`t") != 1)
            throw Error("the app replaced the fixture with GGG's rates in " dir)
}

; A copy of src\ to run: code and content, never the user's data. ini: the .ini to start with, "" for none.
NewApp(ini := "", reader := true) {
    static count := 0
    dir := UiRoot "\" (++count)
    if DirExist(dir)
        DirDelete(dir, true)
    DirCreate(dir)
    source := A_ScriptDir "\..\src"
    FileCopy(source "\PoE2-CX-Optimizer.ahk", dir)
    DirCopy(source "\Lib", dir "\Lib")
    DirCopy(source "\Content", dir "\Content")
    if !reader
        DirDelete(dir "\Lib\Screen", true)
    ApiFixture(dir)
    if (ini != "")
        WriteIni(dir, ini)
    UiDirs.Push(dir)
    return dir
}

; Three fetched rates for the current hour, so the start-up fetch finds the latest hour loaded and asks nothing:
; Chaos to Exalted directly at 17.5, or through Divine at 0.05 x 400 = 20 (14 % better). Stock 100000 each, except
; divines: the Divine to Exalted trade, in Divine Orbs given.
; The app works out the latest hour again when it starts (DoFetch, Api.ahk), within about 20 s: closer than a minute to
; the next hour, this waits for it, or the app would find a newer hour than the fixture's and fetch GGG's rates.
ApiFixture(dir, divines := 100000) {
    left := 3600 - Mod(DateDiff(A_NowUTC, "19700101", "Seconds"), 3600)
    if (left < 60)
        Sleep (left + 2) * 1000
    hour := DateDiff(A_NowUTC, "19700101", "Seconds") // 3600 * 3600 - 3600
    handle := FileOpen(dir "\PoE2-CX-Optimizer-API.txt", "w", "UTF-8")
    handle.Write("Test League`t" hour "`nChaos Orb|Exalted Orb`t17.5`t100000`nChaos Orb|Divine Orb`t0.05`t100000`n"
        . "Divine Orb|Exalted Orb`t400`t" divines "`n")
    handle.Close()
}

; The .ini as the app writes it (UTF-16), from lines separated by `n.
WriteIni(dir, text) {
    handle := FileOpen(dir "\PoE2-CX-Optimizer.ini", "w", "UTF-16")
    handle.Write(StrReplace(text, "`n", "`r`n"))
    handle.Close()
}

IniText(dir) => FileRead(dir "\PoE2-CX-Optimizer.ini")
IniValue(dir, section, key) => IniRead(dir "\PoE2-CX-Optimizer.ini", section, key, "<missing>")

Start(dir) {
    Run('"' A_AhkPath '" "' dir '\PoE2-CX-Optimizer.ahk"', dir, , &pid)
    return pid
}

; The window with this exact title of an app started from dir. The start-up waits for GGG's league list (10 s at most).
WaitWindow(title, dir, seconds := 30) {
    stop := A_TickCount + seconds * 1000
    while (A_TickCount < stop) {
        for hwnd in WinGetList(title)
            if FromFolder(WinGetPID(hwnd), dir)
                return hwnd
        Sleep 250
    }
    throw Error('no window "' title '" within ' seconds " s")
}

; The main window once the start-up is over: its start text, which is set last. The window used to show before the
; rates and the table were loaded, and a test that read it at once failed now and then (Test_MaxTrades: 0 rows); the
; app now shows it last (Test_ShownWhenReady), and this check stays as a guard.
WaitApp(dir, title := AppTitle, seconds := 30) {
    win := WaitWindow(title, dir, seconds)
    stop := A_TickCount + seconds * 1000
    while (A_TickCount < stop) {
        if HasText(win, StartPattern)
            return win
        Sleep 50
    }
    throw Error("no start text within " seconds " s")
}

FromFolder(pid, dir) {
    for process in ComObjGet("winmgmts:").ExecQuery("Select CommandLine from Win32_Process where ProcessId=" pid)
        return InStr(process.CommandLine, dir "\") > 0
    return false
}

; Every app started from a test folder.
StopApps() {
    for process in ComObjGet("winmgmts:").ExecQuery("Select ProcessId, CommandLine from Win32_Process where Name like 'AutoHotkey%'")
        if InStr(process.CommandLine, UiRoot "\")
            try ProcessClose(process.ProcessId)
}

; A button by its exact text: matching by part of the text could hit a label that contains the same words.
Button(hwnd, text) {
    for control in WinGetControlsHwnd(hwnd)
        if (WinGetClass(control) = "Button" && ControlGetText(control) == text)
            return control
    throw Error('no button "' text '"')
}

; Posted, not sent: a button that opens a dialog would otherwise keep the test waiting.
Press(hwnd, text) => PostMessage(0xF5, 0, 0, Button(hwnd, text))   ; BM_CLICK

HasText(hwnd, pattern) {
    for control in WinGetControlsHwnd(hwnd)
        if RegExMatch(ControlGetText(control), pattern)
            return true
    return false
}

WaitGone(hwnd, seconds := 10) {
    if !WinWaitClose(hwnd, , seconds)
        throw Error("the window is still open after " seconds " s")
}

; The route table: the number of rows, or one column's text.
RouteRows(hwnd) => ListViewGetContent("Count", "SysListView321", hwnd)
RouteColumn(hwnd, column) => ListViewGetContent("Col" column, "SysListView321", hwnd)

; ================================================================ tests

Test_StartUp() {
    dir := NewApp()
    Start(dir)
    win := WaitApp(dir)
    Sleep 1500                                      ; the quiet start-up fetch runs on a timer
    ExpectTrue(HasText(win, "^Choose what to buy and sell"), "start text still in the status line")
    ExpectFalse(HasText(win, "already have the latest hour|^Fetched |^Fetching"), "no fetch message")
    names := ["Calibrate", "Show boxes", "Open history", "Help"]
    ControlGetPos(&lastX, &rowY, , , Button(win, names[1]))
    for name in names {
        if (A_Index = 1)
            continue
        ControlGetPos(&x, &y, , , Button(win, name))
        ExpectTrue(x > lastX, name " to the right of " names[A_Index - 1])
        Expect(y, rowY, name " in the same row")
        lastX := x
    }
    Expect(ControlGetText(Button(win, "Fetch Rates")), "Fetch Rates", "the fetch button is not left on Stop")
}

Test_SettingsWritten() {
    dir := NewApp()
    Start(dir)
    WaitApp(dir)
    defaults := [["League", ""], ["OwnRatesExpiryInMinutes", "10"], ["KeyRead", "F6"], ["KeyToggle", "F7"]
        , ["MaxTrades", "3"], ["StaleTyped", "60"], ["StaleApi", "120"], ["KeepDays", "7"]
        , ["OutputCap", "1000"], ["PresetItems", "Chaos Orb, Divine Orb, Exalted Orb"], ["DefaultBuy", "Exalted Orb"]
        , ["DefaultSell", "Chaos Orb"]]
    for setting in defaults
        Expect(IniValue(dir, "Settings", setting[1]), setting[2], setting[1])
    ; MinEdge is internal (PickRoute's margin, which the window doesn't use): the table's order picks the route.
    Expect(IniValue(dir, "Settings", "MinEdge"), "<missing>", "MinEdge is not a user setting")
    ExpectTrue(InStr(IniText(dir), "[Settings]", true), "section spelled [Settings]")
}

Test_OutputCap() {
    dir := NewApp()
    Start(dir)
    win := WaitApp(dir)
    ExpectTrue(InStr(RouteColumn(win, 6), "1000+"), "default: 1000+")
    StopApps()
    dir := NewApp("[Settings]`nOutputCap=500`n")
    Start(dir)
    win := WaitApp(dir)
    column := RouteColumn(win, 6)
    ExpectTrue(InStr(column, "500+") && !InStr(column, "1000+"), "OutputCap=500: 500+, got " column)
}

; The fixture has the direct trade and one route through Divine: MaxTrades=1 leaves the direct trade alone.
Test_MaxTrades() {
    counts := Map()
    for value in ["", "1", "abc"] {
        dir := NewApp(value = "" ? "" : "[Settings]`nMaxTrades=" value "`n")
        Start(dir)
        counts[value] := RouteRows(WaitApp(dir))
        StopApps()
    }
    ExpectTrue(counts[""] >= 2, "default: the direct trade and the route through Divine")
    Expect(counts["1"], 1, "MaxTrades=1: the direct trade only")
    Expect(counts["abc"], counts[""], "MaxTrades=abc: as the default")
}

Test_KeysDefault() {
    dir := NewApp("[Settings]`nKeyRead=F66`nKeyToggle=F7`n")
    first := Start(dir)
    dlg := WaitWindow(KeyTitle, dir)
    ExpectTrue(HasText(dlg, '"F66" is not a key name'), "names the wrong key")
    ControlGetPos(&okX, , &okW, , Button(dlg, "OK"))
    ControlGetPos(&defaultX, , , , Button(dlg, "Use default keys"))
    ExpectTrue(okX > 100 && defaultX > okX + okW, "buttons at the right, OK first")
    Press(dlg, "Use default keys")
    ; The first app is still running behind the dialog: wait for it to end before looking.
    ExpectTrue(ProcessWaitClose(first, 10) = 0 && !ProcessExist(first), "the first app has ended")
    win := WaitApp(dir)
    ExpectTrue(WinGetPID(win) != first, "started again")
    Expect(IniValue(dir, "Settings", "KeyRead"), "F6", "KeyRead back to the default")
    Expect(IniValue(dir, "Settings", "KeyToggle"), "F7", "KeyToggle back to the default")
}

Test_KeysOk() {
    dir := NewApp("[Settings]`nKeyRead=F6`nKeyToggle=Foo`n")
    pid := Start(dir)
    dlg := WaitWindow(KeyTitle, dir)
    Press(dlg, "OK")
    ExpectTrue(ProcessWaitClose(pid, 10) = 0 && !ProcessExist(pid), "the app has closed")
    Expect(IniValue(dir, "Settings", "KeyToggle"), "Foo", "the file is left to correct")
}

Test_NoReader() {
    dir := NewApp(, false)
    try FileDelete(dir "\Content\Grids.bin")
    Start(dir)
    win := WaitApp(dir, AppTitle " - screen capture and F6 hotkey disabled")
    ExpectFalse(ControlGetEnabled(Button(win, "Calibrate")), "Calibrate off")
    ExpectFalse(ControlGetEnabled(Button(win, "Show boxes")), "Show boxes off")
    ExpectTrue(ControlGetEnabled(Button(win, "Help")), "Help on")
    ExpectTrue(HasText(win, "^Screen capture is disabled"), "the status line says why")
    Sleep 2000
    ExpectFalse(FileExist(dir "\Content\Grids.bin"), "no icon grids made without the reader")
}

; The screen reader needs Pixels.dll (its pixel loops, built from Pixels.c): without it, the app starts as without
; Lib\Screen, and the start text says which file is missing and how to build it.
Test_NoPixels() {
    dir := NewApp()
    FileDelete(dir "\Lib\Screen\Pixels.dll")
    Start(dir)
    win := WaitApp(dir, AppTitle " - screen capture and F6 hotkey disabled")
    ExpectFalse(ControlGetEnabled(Button(win, "Calibrate")), "Calibrate off")
    ExpectTrue(HasText(win, "^Screen capture is disabled.*Pixels\.dll.*Build-DLLs\.cmd"), "the status line names the DLL and its build")
}

; The reader's other two DLLs (Names.dll for letters, Numbers.dll for digits) count as Pixels.dll does: without them the
; app starts as without Lib\Screen, and the start text names every missing one ("are", "them" for two).
Test_NoLetterDigitDlls() {
    dir := NewApp()
    FileDelete(dir "\Lib\Screen\Names.dll")
    FileDelete(dir "\Lib\Screen\Numbers.dll")
    Start(dir)
    win := WaitApp(dir, AppTitle " - screen capture and F6 hotkey disabled")
    ExpectFalse(ControlGetEnabled(Button(win, "Calibrate")), "Calibrate off")
    ExpectTrue(HasText(win, "^Screen capture is disabled.*: Names\.dll, Numbers\.dll, the screen reader's compiled code, are "
        . "missing \(build them with Build-DLLs\.cmd"), "the status line names both DLLs and their build")
}

; Match.dll matches the item names (Core.ahk, Match.c) and is required: without it, the app says which file is missing
; and how to build it, then closes on OK, before its window or anything else.
Test_NoMatch() {
    dir := NewApp()
    FileDelete(dir "\Lib\Match.dll")
    pid := Start(dir)
    message := WaitWindow(AppTitle " ahk_class #32770", dir)
    ExpectTrue(HasText(message, "^Match\.dll, the item-name matching, is missing from the Lib folder\. Build it with Build-DLLs\.cmd")
        , "the message names the DLL and its build")
    Press(message, "OK")
    ExpectTrue(ProcessWaitClose(pid, 10) = 0, "the app closes")
}

; The route through Divine costs gold (Items.jsonl), so a limit of 1 leaves the direct trade alone.
Test_MaxGold() {
    dir := NewApp()
    Start(dir)
    win := WaitApp(dir)
    tick := Button(win, "Max gold per trade:")
    ExpectFalse(ControlGetChecked(tick), "off at first")
    ExpectTrue(RouteRows(win) >= 2, "off: the direct trade and the route through Divine")
    ; Max gold, then Average the rows with its field and label: together in the middle, under the table.
    ControlGetPos(&tickX, &tickY, , , tick)
    field := ControlGetHwnd("Edit" GoldField(win), win)
    ControlGetPos(&fieldX, , &fieldW, , field)
    ControlGetPos(&averageX, &averageY, , , Button(win, "Average the rows within"))
    ControlGetPos(&labelX, , &labelW, , FindControl(win, "% of the best row, by stock"))
    ControlGetPos(&tableX, , &tableW, , "SysListView321", win)
    ExpectTrue(averageX > fieldX + fieldW && averageY = tickY, "Average the rows to the right, in the same row")
    ExpectTrue(Abs((tickX + labelX + labelW) / 2 - (tableX + tableW / 2)) <= 3, "both centred under the table")
    ControlSetText("1", field)
    Press(win, "Max gold per trade:")
    Sleep 1000
    Expect(RouteRows(win), 1, "on, limit 1: the direct trade only")
    ExpectTrue(HasText(win, "left out: over 1 gold per trade"), "the summary says why")
    Expect(IniValue(dir, "Options", "MaxGoldOn"), "1", "tick remembered")
    Expect(IniValue(dir, "Options", "MaxGold"), "1", "limit remembered")
}

; The fixture's top route goes through Divine (+14 % against the direct trade). With 2 Divine Orbs for sale to Exalted
; (800 Exalted in stock, under OutputCap), that second trade is the one that runs short.
Test_RouteDetails() {
    dir := NewApp()
    ApiFixture(dir, 2)
    Start(dir)
    win := WaitApp(dir)
    Expect(ListViewGetContent("Count Col", "SysListView321", win), 9, "nine columns, no Exclude?")
    ExpectTrue(HasText(win, "^Chaos > Divine > Exalted:  20\.00 : 1 \(Exalted : Chaos\), \+14\.3% against the direct trade"),
        "the top route, in detail")
    ; The table of trades, under the route table: one row per trade, columns Trade step, Sell, Buy, Ratio, In stock, Gold, Source, Note.
    ; Amounts carry an x, as in the Trades column of the route table (asked for by the user): 5000x Divine.
    steps := StrSplit(ListViewGetContent("", "SysListView322", win), "`n")
    Expect(steps.Length, 2, "one row per trade")
    Expect(ListViewGetContent("Count Col", "SysListView322", win), 8, "eight columns")
    first := StrSplit(steps[1], "`t"), second := StrSplit(steps[2], "`t")
    ExpectTrue(RegExMatch(first[2], "^\d+x Chaos$") && RegExMatch(first[3], "^\d+x Divine$"), "sell and buy, trade 1")
    ExpectTrue(RegExMatch(second[2], "^\d+x Divine$") && RegExMatch(second[3], "^\d+x Exalted$"), "sell and buy, trade 2")
    Expect(first[5], "5000x Divine", "stock in the item received: 100000 Chaos x 0.05")
    Expect(second[5], "800x Exalted", "stock in the item received: 2 Divine x 400")
    Expect(first[7] " " second[7], "API API", "each trade's source: the fixture's rates are fetched")
    Expect(first[8], "", "trade 1 is not short")
    Expect(second[8], "runs short first: limits Max stock", "trade 2 is marked")
    ExpectTrue(HasText(win, "Limited by Divine > Exalted, with 800x Exalted in stock"), "and named on the Max stock line")
    ; The summary lines draw each item's picture before its name (owner-drawn, SS_OWNERDRAW 0xD); their text, which
    ; the checks above read, is the plain one, without the marks around the items (Chr(1), Chr(2)).
    for pattern in ["^Chaos > Divine > Exalted:", "^Min stock:", "^Max stock:"] {
        line := FindControl(win, pattern)
        Expect(ControlGetStyle(line) & 0x1F, 0xD, pattern " is owner-drawn")
        ExpectFalse(InStr(ControlGetText(line), Chr(1)), pattern " has no marks left in its text")
    }
    ; Its headers are not buttons: a click on one does not sort (LVS_NOSORTHEADER, 0x8000).
    ExpectTrue(ControlGetStyle("SysListView322", win) & 0x8000, "columns cannot be sorted")
    ControlFocus("SysListView321", win)
    ControlSend("{Home}{Down}", "SysListView321", win)  ; the second row: the direct trade
    Sleep 500
    ExpectTrue(HasText(win, "^Chaos > Exalted:  17\.50 : 1 \(Exalted : Chaos\), the direct trade"), "a picked row is shown")
}

; A control by a pattern for its text (a regular expression), as for HasText.
FindControl(hwnd, pattern) {
    for control in WinGetControlsHwnd(hwnd)
        if RegExMatch(ControlGetText(control), pattern)
            return control
    throw Error('no control with text "' pattern '"')
}

; The number of the Edit control right after the tickbox (Edit1 is in the Buy list), found by position.
GoldField(win) {
    ControlGetPos(&tickX, &tickY, &tickW, , Button(win, "Max gold per trade:"))
    Loop 20 {
        try ControlGetPos(&x, &y, , , "Edit" A_Index, win)
        catch
            break
        if (x > tickX + tickW - 10 && x < tickX + tickW + 20 && Abs(y - tickY) < 10)
            return A_Index
    }
    throw Error("no number field after the tickbox")
}

Test_EditRates() {
    dir := NewApp()
    Start(dir)
    win := WaitApp(dir)
    Press(win, "Edit Rates")
    rates := WaitWindow("Edit Rates", dir)
    ExpectTrue(HasText(rates, "^3 of 3 rates$"), "the three fetched rates are listed")
    Press(rates, "Create")
    create := WaitWindow("Create Rate", dir)
    Press(create, "Close")
    WaitGone(create)
    Press(rates, "Cancel")
    WaitGone(rates)
    ExpectTrue(WinExist(win), "the main window stays")
}

; F7 (KeyToggle, ToggleWindow in UI\MainWindow.ahk) toggles between the app and the game: from another app, it brings
; the window to the front; pressed again, it hides the window and gives the focus to the game, not back to that app.
; The game and the other app are windows of this runner: the copy's GameTitle is set to the stand-in's title, so the
; test needs no game (CI has none) and never touches a real one. The copy toggles with Ctrl+Alt+F12: a copy of the app
; the user runs would take F7 first.
Test_ToggleFocus() {
    dir := NewApp("[Settings]`nKeyToggle=^!F12`n"), standIn := "UI test - the game"
    script := dir "\PoE2-CX-Optimizer.ahk", text := FileRead(script, "UTF-8")
    patched := StrReplace(text, 'global GameTitle  := "Path of Exile 2"', 'global GameTitle  := "' standIn '"')
    ExpectTrue(patched != text, "the copy's GameTitle set to the stand-in's title")
    FileOpen(script, "w", "UTF-8-RAW").Write(patched)
    Start(dir)
    win := WaitApp(dir)
    game := Gui("-MinimizeBox", standIn), other := Gui("-MinimizeBox", "UI test - another app")
    game.Show("w300 h120"), other.Show("w300 h120")
    SendLevel 1                                     ; an AutoHotkey hotkey ignores keys another script sends at level 0
    try {
        WinActivate(other.Hwnd)
        ExpectTrue(WinWaitActive(other.Hwnd, , 5), "another app has the focus")
        Send("^!{F12}")
        ExpectTrue(WinWaitActive(win, , 5), "F7: the window comes to the front")
        ; The hotkey's thread still runs a moment after the window is active (WinActivate's SetWinDelay, 100 ms by
        ; default), and a press of the same hotkey meanwhile is dropped (one thread a hotkey): wait, as a person would.
        Sleep 500
        Send("^!{F12}")
        ExpectTrue(WinWaitActive(game.Hwnd, , 5), "F7 again: the focus goes to the game, not back to the other app")
        ExpectTrue(WinWaitClose(win, , 5), "F7 again: the window hides")   ; after the game is active (ToggleWindow)
    } finally
        game.Destroy(), other.Destroy()
}

; F7 back to the app (ToggleWindow): the tables showed Windows' plain rows, without the item pictures, until a click,
; since they repainted while the hotkey's thread ran (DrawCell not called). With Edit Rates open (it comes back with the
; main window, which owns it), each window's pixels just after are those of the window drawn again from here: the
; route table, the trades under it, the Buy and Sell lists, the summary lines and Edit Rates' table. The set-up of
; Test_ToggleFocus; the fixture's routes and rates have pictures.
Test_ToggleIcons() {
    dir := NewApp("[Settings]`nKeyToggle=^!F12`n"), standIn := "UI test - the game"
    script := dir "\PoE2-CX-Optimizer.ahk", text := FileRead(script, "UTF-8")
    FileOpen(script, "w", "UTF-8-RAW").Write(StrReplace(text, 'global GameTitle  := "Path of Exile 2"', 'global GameTitle  := "' standIn '"'))
    Start(dir)
    win := WaitApp(dir)
    Press(win, "Edit Rates")
    rates := WaitWindow("Edit Rates", dir)
    WinMove(0, 0, , , rates)                        ; apart from the main window's tables, as far as the screen allows
    game := Gui("-MinimizeBox", standIn), game.Show("w300 h120")
    SendLevel 1
    try {
        WinActivate(win), WinWaitActive(win, , 5), Sleep(500)
        Send("^!{F12}")
        ExpectTrue(WinWaitClose(win, , 5), "F7: the window hides")
        WinActivate(game.Hwnd), Sleep(500)         ; the game in front of Edit Rates too
        Send("^!{F12}")
        ExpectTrue(WinWaitActive(win, , 5), "F7 again: the window is back")
        Sleep 1000
        for name, hwnd in Map("the main window", win, "Edit Rates", rates) {
            shown := TablePixels(hwnd)
            DllCall("RedrawWindow", "ptr", hwnd, "ptr", 0, "ptr", 0, "uint", 0x485), DllCall("UpdateWindow", "ptr", hwnd)
            Sleep 500
            drawn := TablePixels(hwnd)
            ExpectTrue(shown.Size = drawn.Size && DllCall("ntdll\RtlCompareMemory", "ptr", shown, "ptr", drawn
                , "uptr", shown.Size, "uptr") = shown.Size, name " as drawn again: its pictures there at once")
        }
    } finally
        game.Destroy()
}

; The pixels of a window or control as on screen (one grab), row by row, 4 bytes each.
TablePixels(hwnd) {
    WinGetPos(&x, &y, &w, &h, hwnd)
    screen := DllCall("GetDC", "ptr", 0, "ptr"), mem := DllCall("CreateCompatibleDC", "ptr", screen, "ptr")
    info := Buffer(40, 0), NumPut("uint", 40, "int", w, "int", -h, "ushort", 1, "ushort", 32, info)
    bitmap := DllCall("CreateDIBSection", "ptr", mem, "ptr", info, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
    old := DllCall("SelectObject", "ptr", mem, "ptr", bitmap, "ptr")
    DllCall("BitBlt", "ptr", mem, "int", 0, "int", 0, "int", w, "int", h, "ptr", screen, "int", x, "int", y, "uint", 0xCC0020)
    pixels := Buffer(w * h * 4), DllCall("RtlMoveMemory", "ptr", pixels, "ptr", bits, "uptr", pixels.Size)
    DllCall("SelectObject", "ptr", mem, "ptr", old), DllCall("DeleteObject", "ptr", bitmap)
    DllCall("DeleteDC", "ptr", mem), DllCall("ReleaseDC", "ptr", 0, "ptr", screen)
    return pixels
}

; Save with a name not in the list: NotListed (UI\CreateRate.ahk) names the closest item, at a similarity of 0.6 or
; more. Worked out by hand: "Chaos Orx" is 1 edit in 9 from Chaos Orb (0.89), "Divine Orx" 1 in 10 from Divine Orb
; (0.9); "Qqqq Wwww" is near nothing, and its first word like no item's. The only use of FuzzyMatcher outside the
; screen reader, so it also runs in the version without Lib\Screen.
Test_CreateSuggestion() {
    dir := NewApp()
    Start(dir)
    win := WaitApp(dir)
    Press(win, "Edit Rates")
    rates := WaitWindow("Edit Rates", dir)
    Press(rates, "Create")
    create := WaitWindow("Create Rate", dir)
    for check in [["Chaos Orx", "", 'There is no item called "Chaos Orx" \(Buying\)\. Did you mean "Chaos Orb"\?$'],
                  ["Qqqq Wwww", "", 'There is no item called "Qqqq Wwww" \(Buying\)\. Choose one from the list\.$'],
                  ["Chaos Orb", "Divine Orx", 'There is no item called "Divine Orx" \(Selling\)\. Did you mean "Divine Orb"\?$']] {
        ControlSetText(check[1], "ComboBox1", create)
        ControlSetText(check[2], "ComboBox2", create)
        Press(create, "Save")
        message := WaitWindow(AppTitle " ahk_class #32770", dir, 10)   ; the MsgBox over Create Rate
        ExpectTrue(HasText(message, check[3]), check[1] " / " check[2] ": " check[3])
        Press(message, "OK")
        WaitGone(message)
    }
    Press(create, "Close")
    WaitGone(create)
    Press(rates, "Cancel")
    WaitGone(rates)
}

; The main window used to show before the start-up had loaded the rates and filled the table, so a click there (the
; user's or a test's) found it empty. 20000 extra fetched pairs, between items no route uses, make LoadApi slow enough
; that the window, caught at the first moment it shows, would be empty if it showed too early (it showed at 0.2 s,
; the start text came at 5 s).
Test_ShownWhenReady() {
    dir := NewApp()
    pairs := ""
    Loop 20000
        pairs .= "Test Item " A_Index "|Test Item " (A_Index + 1) "`t2`t100`n"
    FileAppend(pairs, dir "\PoE2-CX-Optimizer-API.txt", "UTF-8")
    pid := Start(dir)
    stop := A_TickCount + 60000, win := 0
    while (!win && A_TickCount < stop)              ; no Sleep, and by pid: FromFolder's first query takes seconds
        for hwnd in WinGetList(AppTitle)
            if (WinGetPID(hwnd) = pid)
                win := hwnd
    ExpectTrue(win, "the window shows")
    ; The start text came with the window before; now the window shows greyed out, saying it is loading, until the
    ; start-up tasks are done (a user decision): then the start text.
    ExpectTrue(HasText(win, "^Loading: "), "the loading text is set when the window first shows")
    ExpectTrue(RouteRows(win) >= 2, "the table is filled when the window first shows")
    WaitApp(dir)
    ExpectTrue(ControlGetEnabled(Button(win, "Fetch Rates")), "the window back once the start-up is over")
}

; F6 used to make the icon grids at its first press (1.2 s); the app now prepares them at start-up (Reader.prepare):
; without Grids.bin in the copy, it is written within seconds, no key pressed. Until that and the first fetch are done,
; the window is greyed out and says it is loading (FreezeWindow, StartUpDone); then its controls and the start text.
Test_GridsAtStartUp() {
    dir := NewApp(), grids := dir "\Content\Grids.bin"
    try FileDelete(grids)
    pid := Start(dir), stop := A_TickCount + 60000, win := 0
    while (!win && A_TickCount < stop)              ; by pid, at once: WaitWindow's FromFolder takes seconds at first
        for hwnd in WinGetList(AppTitle)
            if (WinGetPID(hwnd) = pid)
                win := hwnd
    ExpectTrue(win, "the window shows")
    ; Only what Windows answers without the app: the child windows, their class and whether they are enabled. A caption or
    ; a text (WM_GETTEXT, as Button and HasText read them) waits for the app's one thread, busy building the grids, so the
    ; window was seen only once it was back. Test_ShownWhenReady checks the loading text, set before the build.
    ; The freeze lasts until both start-up tasks are done: a button back before Grids.bin is written means one task gave
    ; it back early. The quiet fetch re-enabled Fetch Rates as it ended (RunFetch), 50 to 100 ms into a 1.2 s freeze
    ; when it finished before the grids: a 50 ms poll caught that locally, never on GitHub's runner.
    frozen := false, early := false, stop := A_TickCount + 30000
    while (A_TickCount < stop) {
        buttons := 0, enabled := 0
        for control in WinGetControlsHwnd(win)
            if (WinGetClass(control) = "Button")
                buttons += 1, enabled += ControlGetEnabled(control)
        if (buttons && !enabled)
            frozen := true
        else if (frozen && enabled) {
            early := !FileExist(grids)
            break
        }
        Sleep 50
    }
    ExpectTrue(frozen, "every button greyed out meanwhile")
    ExpectFalse(early, "no button back before the icon grids are made")
    WaitApp(dir)
    fetch := Button(win, "Fetch Rates")
    ExpectTrue(FileExist(grids), "Grids.bin written at start-up, without F6")
    ExpectTrue(HasText(win, StartPattern), "the start text once ready")
    ExpectTrue(ControlGetEnabled(fetch) && ControlGetEnabled(Button(win, "Edit Rates")), "the buttons back once ready")
}

; ================================================================ Build-KeyNames

; Content\Build-KeyNames.ahk of a copy; its windows are found by the copy's folder in their command line, as the app's.
StartKeyNames(dir) {
    Run('"' A_AhkPath '" "' dir '\Content\Build-KeyNames.ahk"', dir "\Content", , &pid)
    return pid
}

Test_KeyNamesNoItems() {
    dir := NewApp()
    FileDelete(dir "\Content\Items.jsonl")
    pid := StartKeyNames(dir)
    message := WaitWindow(KeyNamesTitle, dir)
    ExpectTrue(HasText(message, "^There's no item list yet") && !HasText(message, "exljbris"), "the item list named, no font asked")
    Press(message, "OK")
    ExpectTrue(ProcessWaitClose(pid, 10) = 0, "it closes")
}

; DirectWrite finds no Fontin Regular in the item list chosen instead of the font; the
; committed drawings beside the reader are left as they were (the new ones go to a temporary folder first).
Test_KeyNamesNoFont() {
    dir := NewApp(), drawings := dir "\Content\KeyboardNames.png", before := FileGetTime(drawings) FileGetSize(drawings)
    pid := StartKeyNames(dir)
    ask := WaitWindow(KeyNamesTitle, dir)
    ExpectTrue(HasText(ask, "www\.exljbris\.com/fontin\.html") && HasText(ask, "PC \(OpenType\): fontin_pc\.zip")
        , "the page and the OpenType download named")
    Press(ask, "&No")
    choose := WaitWindow("Choose the Fontin download (fontin_pc.zip)", dir)   ; FileSelect's title (Regular alone no longer does)
    ControlSetText(dir "\Content\Items.jsonl", "Edit1", choose)
    ControlSend("{Enter}", "Edit1", choose)
    WaitGone(choose)
    message := WaitWindow(KeyNamesTitle, dir, 120)
    ExpectTrue(HasText(message, "^There's no Fontin Regular in .*Items\.jsonl") && HasText(message, "fontin_pc\.zip")
        , "no Fontin found, the OpenType zip asked for")
    Press(message, "OK")
    ExpectTrue(ProcessWaitClose(pid, 10) = 0, "it closes")
    Expect(FileGetTime(drawings) FileGetSize(drawings), before, "KeyboardNames.png unchanged")
}

; The ink search is Pixels.dll's (InkBox): without it, the program says so before asking for the font.
Test_KeyNamesNoPixels() {
    dir := NewApp()
    FileDelete(dir "\Lib\Screen\Pixels.dll")
    pid := StartKeyNames(dir)
    message := WaitWindow(KeyNamesTitle, dir)
    ExpectTrue(HasText(message, "^Pixels\.dll, the screen reader's pixel loops, is missing") && !HasText(message, "exljbris")
        , "the DLL named, no font asked")
    Press(message, "OK")
    ExpectTrue(ProcessWaitClose(pid, 10) = 0, "it closes")
}
