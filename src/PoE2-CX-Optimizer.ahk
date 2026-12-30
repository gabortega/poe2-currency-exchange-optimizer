; PoE2-CX-Optimizer.ahk
; Collects Currency Exchange rates (read from the screen with F6, typed in, or fetched hourly
; from GGG), and compares the direct trade with routes through up to two other items.
;
; Setup
;   1. Install AutoHotkey v2.
;   2. Keep the "Lib" folder, with Core.ahk, Api.ahk, History.ahk, Routing.ahk, Icons.ahk and
;      the "UI" folder, and the "Content" folder, with Build-Content.ahk, next to this file. The first
;      start builds Content\Items.jsonl (all exchange items) and Content\Icon\ with it.
;      The Lib\Screen folder is optional. Without it, screen capture and the F6 hotkey are both
;      disabled, and rates come from Fetch Rates or Edit Rates > Create.
;   3. Run the game in Windowed Fullscreen, open the Currency Exchange, pick a pair.
;   4. Press F6. Positions are built in for 16:9 screens (measured at 1920x1080).
;      "Show boxes" shows where it reads, both layouts; "Calibrate" is for other window shapes, either layout.
;
; The script only looks at the screen. It never sends a key or click to the game,
; and it reads once per press of F6 (no timer-driven reading).
;
; This file: settings and start-up. Core.ahk keeps and saves the data, Routing.ahk finds
; and compares the routes, UI\ holds one file per window, Icons.ahk the content check and pictures,
; Api.ahk and History.ahk fetch from GGG, Screen\ reads the screen.

#Requires AutoHotkey v2.0
#SingleInstance Force
#Include <Core>                                   ; checks, keeps and saves what was read
#Include <Api>                                    ; fetches hourly rates from GGG
#Include <History>                                ; keeps the hourly data since the league start
#Include <Routing>                                ; finds and compares routes
#Include <UI\MainWindow>                          ; the main window
#Include <UI\RouteTable>                          ; its route table
#Include <UI\RouteDetail>                         ; and the route in detail
#Include <UI\EditRates>                           ; Edit Rates window
#Include <UI\CreateRate>                          ; Create Rate dialog
#Include <UI\AskName>                             ; New item dialog (unclear names)
#Include <Icons>                                  ; item pictures in the lists and tables

; ---------------------------------------------------------------- settings
global GameTitle  := "Path of Exile 2"   ; exact window title
global ApiPause   := 1000                ; milliseconds between two requests to GGG
global MaxHistoryDays := 150              ; history limit for leagues without an end, such as Standard
global ApiMinUnits := 10                 ; fetched pairs need at least this many of both items traded
global ApiMaxGap  := 10                  ; fetched pairs may differ this % from the usual price of their items
global RowsUsed   := 5                   ; rows read from each trade list (the game shows up to 5)
global DefaultRateGap := 5               ; rows priced more than this % worse than the best are not counted (changeable in the window)
global MinEdge    := 1.0                 ; % a route must beat the direct trade by for PickRoute (Routing.ahk), which the
                                         ; window no longer uses: the table's order decides
global DefaultGoldCap := 100000          ; "Max gold per trade" in the window until another number is typed there
global ArchiveDir  := A_ScriptDir "\Archived"     ; history files go here
global HistoryPath := ArchiveDir "\PoE2-CX-Optimizer-History.csv"   ; every read, one line each
global ApiPath    := A_ScriptDir "\PoE2-CX-Optimizer-API.txt"
global ExcludedPath := A_ScriptDir "\PoE2-CX-Optimizer-Excluded.txt"  ; excluded rates, too many for the .ini
global IniPath    := A_ScriptDir "\PoE2-CX-Optimizer.ini"

; The settings meant for editing by hand, under [Settings] in the .ini (Setting, Core.ahk). These are the defaults,
; written there when missing; the last number is the lowest value accepted.
global KeyRead    := Setting("KeyRead", "F6")
global KeyToggle  := Setting("KeyToggle", "F7")
global MaxTrades  := Setting("MaxTrades", 3, 1)          ; longest route to consider (each trade costs gold)
global StaleTyped := Setting("StaleTyped", 60, 1)        ; minutes until a rate typed by hand is "old"
global StaleApi   := Setting("StaleApi", 120, 1)         ; minutes until a fetched rate is "old"
global KeepDays   := Setting("KeepDays", 7, 1)           ; saved rates older than this are dropped at start
global OutputCap  := Setting("OutputCap", 1000, 1)       ; maximum outputs from here up are shown as "1000+"
; Always in the Buy and Sell lists. Other items appear once you have read them.
global PresetItems := Setting("PresetItems", ["Chaos Orb", "Divine Orb", "Exalted Orb"])
global DefaultBuy  := Setting("DefaultBuy", "Exalted Orb")
global DefaultSell := Setting("DefaultSell", "Chaos Orb")
global OwnFirst   := 10                  ; minutes a rate of your own counts before the fetched one, and one read from
                                         ; the screen is not "old". OwnRatesExpiryInMinutes under [Settings] replaces it

; Every item on the Currency Exchange with its gold cost, one JSON object per line.
; Add or correct lines there when a new league brings new items.
global ItemsPath   := A_ScriptDir "\Content\Items.jsonl"
global ItemIds     := Map()               ; id used by the exchange API -> item name
global KnownNames  := []                  ; filled from that file
global ItemGroups  := Map()               ; item -> {group, search}: its group, and that with its category
global GoldCosts   := Map()               ; from that file, then corrected by your own reads

; ---------------------------------------------------------------- state
global RateBook     := Map()   ; "give|get" -> rate, see Routing.ahk
global ApiBook      := Map()   ; the same for rates fetched from the API
global LearnedNames := []      ; unlisted items seen this session
global Items        := PresetItems.Clone()   ; presets plus items read so far
global BuyName      := DefaultBuy
global SellName     := DefaultSell
global Shown        := {rows: [], routes: [], direct: 0, hidden: 0, overGold: 0, blocked: 0}   ; what the table shows now
global Excluded     := Map()                 ; excluded routes, which Routing.ahk skips: empty since the main table lost
                                             ; its Exclude? column (rates are still excluded in Edit Rates)
global ExcludedRates := Map()                ; rates ticked in Edit Rates, "give|get"
global Rendering    := false
global RoutePage    := 1                     ; page of the route table
global NextSwitch   := 0                     ; when a rate of your own next gives way to a fetched one, 0: never
global RatesUi      := 0                     ; the "Saved rates" window while it is open
global SortColumn   := 3                     ; table order: vs direct, highest first
global PickedRoute  := ""                    ; the route clicked in the table, by RouteKey: shown in detail below it
global StepRowsShown := []                   ; the trades of that route, as the table of trades shows them
global SortDown     := true
global ApiLeague    := LoadLeague()          ; League under [Settings] in the .ini; empty: the busiest
global LoopMode     := IniRead(IniPath, "Options", "Loop", "0") = "1"
global MaxRateGap   := DefaultRateGap        ; replaced by the saved percentage, if any
global UseAverage   := IniRead(IniPath, "Options", "Average", "1") = "1"
global GoldCapOn    := IniRead(IniPath, "Options", "MaxGoldOn", "0") = "1"   ; "Max gold per trade" ticked
global GoldCap      := LoadGoldCap()         ; its limit: routes costing more leave the table

; The screen reader is optional. Screen\Reader.ahk fills in Reader; without it, Reader stays 0.
global Reader       := 0
global ScreenDllMissing := ""                 ; Screen\Reader.ahk names its missing DLLs here (Pixels, Names, Numbers)
global StartUpLeft  := 0                       ; start-up tasks still running; the window is greyed out until 0
; An explicit path, not <Screen\Reader>: *i would also hide a library name it did not resolve, and the
; screen reader would then be off without an error.
#Include "*i %A_ScriptDir%\Lib\Screen\Reader.ahk"

SetTitleMatchMode 3
CoordMode "Mouse", "Screen"
CoordMode "ToolTip", "Screen"
; Per-monitor DPI awareness, so coordinates are real pixels on every display.
try DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")

try TraySetIcon(A_ScriptDir "\Content\App.ico")  ; tray, and the windows opened after this
if MatchMissing {                             ; Match.dll matches item names (Core.ahk): nothing could be named without it
    MsgBox("Match.dll, the item-name matching, is missing" (A_IsCompiled ? " from the program's folder. Use a release, which includes it."
        : " from the Lib folder. Build it with Build-DLLs.cmd, at the root of the repository, or use a release."), "PoE2 CX Optimizer", "Iconx")
    ExitApp
}
LoadItems()
RequireContent()                              ; builds a missing item list or icons, offers an update in a new league
LoadRateGap()
LoadOwnMinutes()
LoadExcludedRates()
BuildWindow()
LoadApi()
LoadRates()
; A key name in [Settings] that AutoHotkey doesn't know would stop the app with AutoHotkey's own error. Instead, the
; user may close the app (OK) or go back to the default keys: the two lines are removed, and the restart writes them.
try {
    if Reader {
        HotIfWinActive GameTitle
        Hotkey "*" KeyRead, (*) => UseReader("read")  ; the * lets it work while Alt is held
        HotIfWinActive
    }
    Hotkey "*" KeyToggle, (*) => ToggleWindow()
} catch as err {
    if !AskDefaultKeys(err)
        ExitApp
    try IniDelete(IniPath, "Settings", "KeyRead")
    try IniDelete(IniPath, "Settings", "KeyToggle")
    Reload
}
OnExit SavePosition
SetTimer RefreshAges, 15000                   ; updates ages only, the table is not redrawn
RenderTable()
; Greyed out until the start-up tasks are done, each counting down StartUpLeft (StartUpDone): the screen reader's icon
; grids, ready before the first F6, and GGG's last hour as the baseline, quietly (no history). Then the start text.
StartUpLeft := Reader ? 2 : 1
SetStatus(LoadingText())
Win.Show()                                    ; only now: shown earlier, a click found the rates and the table not loaded
FreezeWindow(true)                            ; after Show: its repaint must reach the screen before the grids hold the thread
if Reader
    SetTimer(() => (UseReader("prepare"), StartUpDone()), -1)
FetchRates(BtnFetch, false, StartUpDone)
