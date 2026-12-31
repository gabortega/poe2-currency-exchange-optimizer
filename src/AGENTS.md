# src — The App Folder

**Module:** `src`
**Files:** `PoE2-CX-Optimizer.ahk`

## Purpose

The folder the user copies to Windows and runs. Every path is built from `A_ScriptDir`, so its layout is fixed: the
main script, `Lib/` and `Content/` side by side, and the data files written next to the main script. Moving a file
inside `src/` changes the user's folder too.

`Lib/Routing.ahk` is the core and depends on nothing else here; see `Lib/AGENTS.md` for the rest.

## Sub-packages

- **`Lib/`** — the app's code, file by file (see `Lib/AGENTS.md`).
- **`Content/`** — `Build-Content.ahk`, the app icon, and the git-ignored item list and icons it builds;
  `Build-KeyNames.ahk`, which draws the item names for the screen reader again (see `Content/AGENTS.md`).

## `PoE2-CX-Optimizer.ahk`

**Role:** settings, shared globals and start-up order. Includes `Lib/Core.ahk`, `Api.ahk`, `History.ahk`,
`Routing.ahk`, the `UI/` files, `Icons.ahk`, then `Screen/` with `#Include "*i ..."` (optional).

**Start-up order** (each step needs the one before):

1. Internal settings and paths (`IniPath` before any global initialiser reads the `.ini`); then the user settings
   from `[Settings]` (`Setting`, `Lib/Core.ahk`), then the state (`LoadLeague`, `LoopMode`, `UseAverage`).
2. `MatchMissing` (`Lib/Core.ahk`): without `Lib/Match.dll` (beside the exe when compiled), a message names it and the
   app exits (`Test_NoMatch`). Then `LoadItems()`, then `RequireContent()`: builds a missing item list or icons, and offers an update in a new league.
3. The saved settings (`LoadRateGap`, `LoadOwnMinutes`, excluded rates), the window (built hidden),
   `LoadApi`, `LoadRates`.
4. The hotkeys (F6 only when `Reader` exists, and only while the game is active), in a `try`: a key name AutoHotkey
   doesn't know opens `AskDefaultKeys` (`Lib/UI/MainWindow.ahk`); OK exits, Use default keys deletes `KeyRead`/`KeyToggle` from
   `[Settings]` and `Reload`s, so `Setting` writes the defaults again. Then `RefreshAges` every 15 s, the first table and
   status, and only then `Win.Show()`, so a click (Edit Rates, the table) always finds the rates and the table loaded
   (`Test_ShownWhenReady`). It shows greyed out (`FreezeWindow`), the status line saying it is loading
   (`LoadingText`), until the start-up tasks are done: `StartUpLeft` counts them, each calls `StartUpDone`, and the
   last gives the controls back and sets the start text (`Test_GridsAtStartUp`: no button back before `Grids.bin` is
   written). No task gives a control back itself: the quiet fetch's `RunFetch` leaves Fetch Rates to `FreezeWindow`
   while `StartUpLeft` isn't 0 (it used to re-enable it as it ended, 50 to 100 ms into the freeze, and the test
   failed on GitHub's runner). F6 does nothing meanwhile (`UseReader`).
5. The start-up tasks, each on a timer: `UseReader("prepare")` (with the reader), the icon grids loaded from
   `Content/Grids.bin` or made once and saved, so the first F6 finds them ready; then `FetchRates(BtnFetch, false,
   StartUpDone)`, GGG's last hour as the baseline, last so the saved rates and the window exist. Quiet (`manual`
   false): no history download and no status message; no request when the latest hour is already loaded. A press of
   the button (`manual` true) also fills the history.

### Settings

**User settings** are in the `.ini`, `[Settings]`, read by `Setting(name, default, lowest)` (`Lib/Core.ahk`): a missing
key is written with its default (so the file lists them all), an unusable value falls back to the default, a list is
comma-separated. The defaults are in the main script, one line each; the docs list them in `docs/configuration.md`.

| `.ini` key (global) | Default | Meaning |
|---|---|---|
| `League` (`ApiLeague`, via `LoadLeague`) | empty | league to fetch; empty: the busiest |
| `OwnRatesExpiryInMinutes` (`OwnFirst`, via `LoadOwnMinutes`) | 10 | minutes an own rate counts before a fetched one (1 to 1440) |
| `KeyRead` / `KeyToggle` | `F6` / `F7` | read the screen / show or hide the window |
| `MaxTrades` | 3 | longest route considered (at least 1) |
| `StaleTyped` / `StaleApi` | 60 / 120 | minutes until a typed / fetched rate is old |
| `KeepDays` | 7 | saved rates older than this are dropped at start |
| `OutputCap` | 1000 | Max stock from here up shows as `1000+` |
| `PresetItems` | Chaos, Divine, Exalted Orb | always in the Buy and Sell lists |
| `DefaultBuy` / `DefaultSell` | Exalted / Chaos Orb | the items chosen at start-up and after a reset |

**Internal settings** stay at the top of the main script (not for users: they follow the game or protect GGG's API):

| Setting | Default | Meaning |
|---|---|---|
| `GameTitle` | `Path of Exile 2` | exact window title |
| `ApiPause` | 1000 | ms between two requests to GGG |
| `MaxHistoryDays` | 150 | history limit for leagues without an end (Standard) |
| `ApiMinUnits` / `ApiMaxGap` | 10 / 10 | fetched pairs: least units traded of both items / % from the items' usual price |
| `RowsUsed` | 5 | rows read from each trade list |
| `DefaultRateGap` | 5 | % worse than the best row that still counts (changeable in the window, saved as `[Options] Gap`) |
| `MinEdge` | 1.0 | % a route must beat the direct trade by for `PickRoute`, which the window doesn't call; internal, not in `[Settings]` |
| `DefaultGoldCap` | 100000 | "Max gold per trade" until another number is typed (saved as `[Options] MaxGold`, the tick as `MaxGoldOn`) |

### Shared state

`RateBook` and `ApiBook` (`"give|get"` → rate, see `Lib/AGENTS.md`, "Routing.ahk"), `GoldCosts`, `ItemIds`,
`KnownNames`, `ItemGroups`, `LearnedNames`, `Items`, `BuyName`/`SellName`, `Shown` (what the table shows),
`Excluded` (routes: always empty; routes can't be excluded), `ExcludedRates`, `Reader` (0 without the screen reader).

## Saved Data

Written next to the main script; git-ignored under `/src/` in `.gitignore`.

| File | Content |
|---|---|
| `PoE2-CX-Optimizer.ini` | `[Settings]` (by hand), `[Options]` (remembered choices), `[Window] Pos`, `[Content] League`, `[Rates]` (8 fields each, as `SaveRate` writes them; other lines are skipped), `[Names]`, `[LeagueStart]`, calibration per window size (`[1920x1080]` …: the controller layout's boxes under their names, the keyboard-and-mouse layout's as `Key…`); PascalCase names |
| `PoE2-CX-Optimizer-Excluded.txt` | excluded rates, one `give\|get` per line (too many for the `.ini`) |
| `PoE2-CX-Optimizer-API.txt` | the last fetched hour |
| `PoE2-CX-Optimizer-Debug.png` | the last capture that could not be read |
| `Archived/PoE2-CX-Optimizer-History.csv` | one line for every read or typed pair |
| `Archived/API/<league>/` | one CSV per day, and `Hours.txt` with the hours already stored |
| `Content/Grids.bin` | the icons as grids for the screen reader (`IconGrids`, `Lib/Screen/IconMatch.ahk`), made at start-up, made again when its stamp changes |

The user edits `[Settings]` only (see "Settings" above). Section and key names are PascalCase; the `.ini` ignores case
when reading. The app reads only its current file names and formats, with no migration (a user decision). `Archived/` is created by whatever writes into it (`LogRead`, `OpenHistory`,
`LeagueFolder`).

## Dependencies

- **Consumed by:** the user (started directly), `tests/` (the unit tests include `Lib/Routing.ahk`, `Lib/Core.ahk` and
  `Lib/Screen/`; the UI tests run a copy of the whole folder), CI (`/validate`).
- **Depends on:** AutoHotkey v2; at runtime the network for GGG, PoE2DB and RePoE.
