# src — The App Folder

**Module:** `src`
**Files:** `PoE2-CX-Optimizer.ahk`

## Purpose

The folder the user copies to Windows and runs. Every path is built from `A_ScriptDir`, so its layout is fixed: the
main script, `Lib/` and `content/` side by side, and the data files written next to the main script. Moving a file
inside `src/` changes the user's folder too.

`Lib/Routing.ahk` is the core and depends on nothing else here; see `Lib/AGENTS.md` for the rest.

## Sub-packages

- **`Lib/`** — the app's code, file by file (see `Lib/AGENTS.md`).
- **`content/`** — `Build-Content.ahk`, the app icon, and the git-ignored item list and icons it builds (see
  `content/AGENTS.md`).

## `PoE2-CX-Optimizer.ahk`

**Role:** settings, shared globals and start-up order. Includes `Lib/Core.ahk`, `Api.ahk`, `History.ahk`,
`Routing.ahk`, `UI.ahk`, `Icons.ahk`, then `ScreenReader.ahk` with `#Include "*i ..."` (optional).

**Start-up order** (each step needs the one before):

1. Global settings and paths; `RenameOldFiles()` right after `IniPath`, **before** any global initialiser reads the
   `.ini` (`LoadLeague`, `LoopMode`, `UseAverage`).
2. `LoadItems()`, then `RequireContent()`: builds a missing item list or icons, and offers an update in a new league.
3. The saved settings (`LoadRateGap`, `LoadOwnMinutes`, `LoadGoldCosts`, exclusions), `MoveOldHistory`, the window,
   `LoadApi`, `LoadRates`.
4. The hotkeys (F6 only when `Reader` exists, and only while the game is active), `RefreshAges` every 15 s, the first
   table and status.

### Settings

| Setting | Default | Meaning |
|---|---|---|
| `GameTitle` | `Path of Exile 2` | exact window title |
| `KeyRead` / `KeyToggle` | `F6` / `F7` | read the screen / show or hide the window |
| `StaleTyped` | 60 | minutes until a typed rate is old |
| `OwnFirst` | 10 | minutes an own rate counts before a fetched one; the `.ini`'s `own rate minutes` replaces it |
| `StaleApi` | 120 | minutes until a fetched rate is old |
| `ApiPause` | 1000 | ms between two requests to GGG |
| `MaxHistoryDays` | 150 | history limit for leagues without an end (Standard) |
| `ApiMinUnits` / `ApiMaxGap` | 10 / 10 | fetched pairs: least units traded of both items / % from the items' usual price |
| `MinEdge` | 1.0 | % a route must beat the direct trade by to be named best |
| `KeepDays` | 7 | saved rates older than this are dropped at start |
| `RowsUsed` | 5 | rows read from each trade list |
| `DefaultRateGap` | 5 | % worse than the best row that still counts (changeable in the window) |
| `OutputCap` | 1000 | Max stock from here up shows as `1000+` |
| `PresetItems` | Chaos, Divine, Exalted | always in the Buy and Sell lists |
| `DefaultBuy` / `DefaultSell` | Exalted / Chaos | the items chosen at start-up and after a reset |
| `MaxTrades` | 3 | longest route considered |

### Shared state

`RateBook` and `ApiBook` (`"give|get"` → rate, see `Lib/AGENTS.md`, "Routing.ahk"), `GoldCosts`, `ItemIds`,
`KnownNames`, `ItemGroups`, `LearnedNames`, `Items`, `BuyName`/`SellName`, `Shown` (what the table shows),
`Excluded` (routes), `ExcludedRates`, `Reader` (0 without the screen reader).

## Saved Data

Written next to the main script; git-ignored under `/src/` in `.gitignore`.

| File | Content |
|---|---|
| `PoE2-CX-Optimizer.ini` | own rates, options, window position, excluded routes, calibration per window size, gold costs read from the game, `[content] league` |
| `PoE2-CX-Optimizer-excluded.txt` | excluded rates, one `give\|get` per line (too many for the `.ini`) |
| `PoE2-CX-Optimizer-api.txt` | the last fetched hour |
| `PoE2-CX-Optimizer-debug.png` | the last capture that could not be read |
| `archived/PoE2-CX-Optimizer-history.csv` | one line for every read or typed pair |
| `archived/api/<league>/` | one CSV per day, and `hours.txt` with the hours already stored |

Options the user edits by hand: `league` (empty means the busiest) and `own rate minutes`, both under `[options]`.

Until 28 December 2026 the app was called PoE2-Rates. `RenameOldFiles` (`Lib/Core.ahk`) renames the old `PoE2-Rates*`
files at start-up and never overwrites a file that already has the new name; `MoveOldHistory` renames history files
from still older versions while moving them into `archived/`.

## Dependencies

- **Consumed by:** the user (started directly), `tests/` (includes `Lib/Routing.ahk` only), CI (`/validate`).
- **Depends on:** AutoHotkey v2; at runtime the network for GGG, PoE2DB and RePoE.
