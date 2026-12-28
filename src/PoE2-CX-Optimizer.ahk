; PoE2-CX-Optimizer.ahk  -  DRAFT
; Reads the Currency Exchange pair on screen when you press F6, remembers every pair
; you have looked at, and compares direct rates with routes through a third currency.
;
; Setup
;   1. Install AutoHotkey v2.
;   2. Keep the "Lib" folder, with Core.ahk, Api.ahk, History.ahk, Routing.ahk, UI.ahk and
;      Icons.ahk, and the "content" folder, with items.jsonl (all exchange items), next to this file.
;      Lib\ScreenReader.ahk is optional. Without it, screen capture and the F6 hotkey are both
;      disabled, and you type the rates in with Edit Rates > Create.
;   3. Run the game in Windowed Fullscreen, open the Currency Exchange, pick a pair.
;   4. Press F6. Positions are built in for 16:9 screens (measured at 1920x1080).
;      "Show boxes" shows where it reads; "Calibrate" is only for other layouts.
;
; The script only looks at the screen. It never sends a key or click to the game,
; and it reads once per press of F6 (no timer-driven reading).
;
; This file: settings and start-up. Core.ahk keeps and saves the data, Routing.ahk finds
; the best route, UI.ahk is the window, ScreenReader.ahk reads the screen.

#Requires AutoHotkey v2.0
#SingleInstance Force
#Include <Core>                                   ; checks, keeps and saves what was read
#Include <Api>                                    ; fetches hourly rates from GGG
#Include <History>                                ; keeps the hourly data since the league start
#Include <Routing>                                ; finds and compares routes
#Include <UI>                                     ; window, dialogs and wording
#Include <Icons>                                  ; item pictures in the lists and tables

; ---------------------------------------------------------------- settings
global GameTitle  := "Path of Exile 2"   ; exact window title
global KeyRead    := "F6"
global KeyToggle  := "F7"
global StaleTyped := 60                  ; minutes until a rate typed by hand is "old"
global OwnFirst   := 10                  ; minutes a rate of your own counts before the fetched one, and one read from
                                         ; the screen is not "old". Default: "own rate minutes" in the .ini is used
global StaleApi   := 120                 ; minutes until a fetched rate is "old"
global ApiPause   := 1000                ; milliseconds between two requests to GGG
global MaxHistoryDays := 150              ; history limit for leagues without an end, such as Standard
global ApiMinUnits := 10                 ; fetched pairs need at least this many of both items traded
global ApiMaxGap  := 10                  ; fetched pairs may differ this % from the usual price of their items
global MinEdge    := 1.0                 ; a route must beat the direct trade by this % to be called best
global KeepDays   := 7                   ; saved rates older than this are dropped at start
global ArchiveDir  := A_ScriptDir "\archived"     ; history files go here
global HistoryPath := ArchiveDir "\PoE2-CX-Optimizer-history.csv"   ; every read, one line each
global ApiPath    := A_ScriptDir "\PoE2-CX-Optimizer-api.txt"
global ExcludedPath := A_ScriptDir "\PoE2-CX-Optimizer-excluded.txt"  ; excluded rates, too many for the .ini
global IniPath    := A_ScriptDir "\PoE2-CX-Optimizer.ini"
RenameOldFiles()                         ; PoE2-Rates* files from before the rename; before anything reads the .ini

global RowsUsed   := 5                   ; rows read from each trade list (the game shows up to 5)
global DefaultRateGap := 5               ; rows priced more than this % worse than the best are not counted (changeable in the window)
global OutputCap  := 1000                ; maximum outputs from here up are shown as "1000+"
; Always in the Buy and Sell lists. Other items appear once you have read them.
global PresetItems := ["Chaos Orb", "Divine Orb", "Exalted Orb"]
global DefaultBuy  := "Exalted Orb"
global DefaultSell := "Chaos Orb"
global MaxTrades   := 3                   ; longest route to consider (each trade costs gold)

; Every item on the Currency Exchange with its gold cost, one JSON object per line.
; Add or correct lines there when a new league brings new items.
global ItemsPath   := A_ScriptDir "\content\items.jsonl"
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
global Shown        := {rows: [], routes: [], direct: 0, hidden: 0, blocked: 0}   ; what the table shows now
global Excluded     := Map()                 ; routes ticked in the first column
global ExcludedRates := Map()                ; rates ticked in Edit Rates, "give|get"
global Rendering    := false
global RoutePage    := 1                     ; page of the route table
global NextSwitch   := 0                     ; when a rate of your own next gives way to a fetched one, 0: never
global RatesUi      := 0                     ; the "Saved rates" window while it is open
global SortColumn   := 4                     ; table order: vs direct, highest first
global SortDown     := true
global ApiLeague    := LoadLeague()          ; "league" under [options] in the .ini; empty: the busiest
global LoopMode     := IniRead(IniPath, "options", "loop", "0") = "1"
global MaxRateGap   := DefaultRateGap        ; replaced by the saved percentage, if any
global UseAverage   := IniRead(IniPath, "options", "average", "1") = "1"

; The screen reader is optional. ScreenReader.ahk fills in Reader; without it, Reader stays 0.
global Reader       := 0
; An explicit path, not <ScreenReader>: *i would also hide a library name it did not resolve, and the
; screen reader would then be off without an error.
#Include "*i %A_ScriptDir%\Lib\ScreenReader.ahk"

SetTitleMatchMode 3
CoordMode "Mouse", "Screen"
CoordMode "ToolTip", "Screen"
; Per-monitor DPI awareness, so coordinates are real pixels on every display.
try DllCall("SetThreadDpiAwarenessContext", "ptr", -4, "ptr")

try TraySetIcon(A_ScriptDir "\content\app.ico")  ; tray, and the windows opened after this
LoadItems()
RequireContent()                              ; builds a missing item list or icons, offers an update in a new league
LoadRateGap()
LoadOwnMinutes()
LoadGoldCosts()
LoadExcluded()
LoadExcludedRates()
MoveOldHistory()
BuildWindow()
LoadApi()
LoadRates()
if Reader {
    HotIfWinActive GameTitle
    Hotkey "*" KeyRead, (*) => UseReader("read")  ; the * lets it work while Alt is held
    HotIfWinActive
}
Hotkey "*" KeyToggle, (*) => ToggleWindow()
OnExit SavePosition
SetTimer RefreshAges, 15000                   ; updates ages only, the table is not redrawn
RenderTable()
SetStatus(StartText())
