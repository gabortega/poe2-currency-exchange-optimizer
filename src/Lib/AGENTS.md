# Lib — The App's Code

**Module:** `src`
**Package / Namespace:** `src/Lib/` (one global AutoHotkey namespace; included by `src/PoE2-CX-Optimizer.ahk`)
**Files:** `Core.ahk`, `Routing.ahk`, `UI/` (one file per window), `Icons.ahk`, `Api.ahk`, `History.ahk`,
`Screen/` (the optional screen reader)
**Sub-packages:** `UI/` (see `UI/AGENTS.md`), `Screen/` (see `Screen/AGENTS.md`)

## Purpose

Everything the app does once started. None of these files runs on its own: they define functions and globals that
the main script's start-up calls (`src/AGENTS.md`). `Routing.ahk` is the core and touches nothing but its globals;
the others read the screen, draw windows, talk to GGG or write files.

Each file's header comment lists its entry points; keep it in step when adding or removing one.

**Including.** `Lib/` is AutoHotkey's local library folder (`A_ScriptDir "\Lib"`), so the main script includes the
required files by library name: `#Include <Core>`, `#Include <UI\MainWindow>` for the window files. AutoHotkey searches the local library first, then the user library
(`Documents\AutoHotkey\Lib`) and the standard library (next to `AutoHotkey64.exe`); a file missing here could be taken
from one of those. `Screen/Reader.ahk` uses an explicit path, because `*i` would also hide a library name it did not
resolve (it includes the other `Screen/` files by `%A_LineFile%\..`). The test files in `tests/Lib/` include these
files by explicit paths from themselves (`%A_LineFile%\..\..\..\src\Lib\...`): the runners' own local library is
`tests\Lib`.

## Files

| File | Lines | Role | Entry points |
|---|---:|---|---|
| `Core.ahk` | ~565 | checks, stores and saves rates; item names; saved choices; the user settings; the wording shared by the windows (`RouteName`, `Ratio`, `ShortName`, `TradesText`, ...) and their shared helpers (`AddFrame`, `ShowOverApp`, `TypedRow`) | `StoreRead`, `LoadItems`, `LoadRates`, `ClearRates`, `ResolveName`, `Setting` |
| `Match.c` | ~175 | the item-name matching in C (exports declared in `Match.h`, with the records `Name`, `Text`, `WorkCount`), built into `Match.dll` (`Build-DLLs.cmd`), **required**: `Core.ahk` loads it (`MatchMissing`), the main script exits without it | `FuzzyMatch`, `EditDistance` (called by `FuzzyMatcher`, `EditDistance` in `Core.ahk`); `Work`, the cells worked out against a full count (`Test_FuzzyWork`) |
| `Routing.ahk` | ~400 | which rate counts, routes, loops, stock, gold, route picks (tested, not called by the window); **no screen, window or file** | `FindRoutes`, `SplitByStock`, `LimitGold`, `PickRoute`, `PickLoop`, `PickToCheck`, `LimitingStep` |
| `UI/MainWindow.ahk` | ~380 | the main window: Buy and Sell lists, the settings row, frames, resizing, the status line, the invalid-hotkey message | `BuildWindow`, `ToggleWindow`, `SetStatus`, `StartText`, `AskDefaultKeys`, `OpenHelp`, `AddItem`, `ResetItems`, `SelectItems` |
| `UI/RouteTable.ahk` | ~185 | the route table: filling, paging, sorting, the Age column | `RenderTable`, `RefreshAges` |
| `UI/RouteDetail.ahk` | ~145 | the route in detail below the table, its wording | `ShowSummary` |
| `UI/EditRates.ahk` | ~750 | Edit Rates: every saved rate, search, Exclude ticks, editing, pending changes | `ShowRates`, `TickInput` |
| `UI/CreateRate.ahk` | ~130 | Create Rate: a pair typed as the exchange shows it | `ManualEntry` |
| `UI/AskName.ahk` | ~35 | New item: asks for a name the reader is unsure of | `AskName` |
| `Icons.ahk` | ~360 | content check at start-up, item icons, the custom-drawn tables, lists and text lines | `RequireContent`, `IconsMissing`, `ItemIcon`, `IconTable`, `IconCombo`, `DrawCell`, `Named`, `RichText`, `SetRich` |
| `Api.ahk` | ~345 | GGG's exchange API, the league check, polite HTTP | `FetchRates`, `NewLeague`, `HttpGet`, `LoadApi`, `ClearApi` |
| `History.ahk` | ~155 | the hourly history since the league started, on disk | `FillHistory` |
| `Screen/Reader.ahk` | ~140 | **optional** screen reader, its entry: includes the other `Screen/` files, one read from key press to `StoreRead`, in either layout of the exchange (controller, keyboard and mouse) | the global `Reader` (`read`, `calibrate`, `showBoxes`) |
| `Screen/Constants.ahk` | ~235 | the built-in boxes of both layouts, digit shapes, name prints, the item-picture settings, the letters' search radius | globals (`RefBoxes`, `DigitShapes`, `NamePrints`, `BaselineSearch`, ...) |
| `Screen/Names.ahk` | ~435 | item names: name prints, the item's picture, whole names drawn in Fontin (keyboard-and-mouse layout, `KeyboardNames.png`), letter by letter, learned prints | `ReadName`, `NameByDrawing`, `NameFromLetters`, `NameInGroup` |
| `Screen/Numbers.ahk` | ~210 | ratios and stock | `ReadRows`, `ReadNumbers` |
| `Screen/Capture.ahk` | ~115 | where to read (`LoadBoxes`, `KeyboardLayoutBoxes`, `IconBox`), the picture of the game window | `CaptureGame` |
| `Screen/IconMatch.ahk` | ~90 | the item's picture as an index of the item list: the group of items whose icon looks like it | `IconGroup` |
| `Screen/Calibration.ahk` | ~195 | Show boxes (both layouts, blue and yellow) and Calibrate (either layout) | `ShowBoxes`, `Calibrate` |

### `Core.ahk`

- **`StoreRead(want, have, avail, comp, sure, noAvail, noComp, typed)`** — the one way a read or typed pair gets in:
  rows `[{n, a: buying, b: selling, s: stock}]`, checked (`InOrder`, `JumpedFar`), summarised (`Summarise` in
  Routing), stored in `RateBook` both directions, saved (`SaveRate`) and logged (`LogRead`).
- **`LoadItems()`** — fills `KnownNames`, `ItemIds`, `ItemGroups`, `GoldCosts` from `Content/Items.jsonl`; clears them
  first, so it can run again after an update. Without the file only the preset items are known.
- **`ResolveName(raw)`** / **`FuzzyMatcher(text, list, threshold, &unclear)`** — exact name first, then similarity (0.82) against
  the known names. `FuzzyMatcher` runs twice and keeps the better score: on the text as given, and on both sides as
  letters, digits and spaces only (`AlphaNumeric`: accents dropped, other characters a space), so a misread apostrophe,
  colon, bracket or accent costs nothing. `&unclear` (the ambiguity check): the match isn't exact and another name is
  at most one edit further (Bear/Boar Idol, Fox/Ox Idol, levels), counting every name, even those the first-word rule
  keeps from being picked. `ReadName` then asks (New item), `ResolveName` returns "" (asked, never learned as a new
  item). The matching runs in `Match.dll` (`Match.c`, `FuzzyMatch`): `FuzzyMatcher` only packs the names, each made
  once and kept (`NameForms`/`NameRecord`: the name, its lowercase and lowercase `AlphaNumeric` forms, their lengths and
  first words; 48 bytes, the `Name` struct of `Match.h`). The competitors are counted with `EditDistance(s, t, limit)`
  (also in `Match.dll`, each text packed by `TextPack`), which stops once a name is past the limit (by length, or a
  whole row over it) and works out only the cells within the limit of the diagonal (over it: always limit + 1); A-Z
  alike in either case, as
  AutoHotkey's `=` (`Fold`), and a rival is another name only if it differs from the match that way (`Same`,
  `Test_FuzzyRivalCase`). The scores use a limit too, one edit past what could still pass, so they are Similarity's
  exactly. About 1 ms a reading against the 728 names.
- **`Setting(name, default, lowest)`** — a user setting from `[Settings]`; a missing one is written with its default,
  an unusable one falls back to it.

### `Routing.ahk`

Works on globals only: `RateBook`, `ApiBook`, `GoldCosts`, `ExcludedRates`, `Excluded`, `UseAverage`, `MaxTrades`,
`MaxRateGap`, `MinEdge`, `OwnFirst`, `StaleTyped`, `StaleApi`.

- **A rate** in `RateBook`/`ApiBook`: `{best, avg, cap, t, sure, none, typed, rows, offers}`, `source: "api"` for
  fetched ones. `best`/`avg`: how many `get` one `give` buys; `cap`: how much of `give` the counted rows take, `""` if
  unknown; `t`: `A_TickCount` when stored.
- **A route**: `{path, steps, v, t, sure, gold, most, min}`; `v` final items per one started, `gold` `""` if a cost is
  unknown, `most` `""` if a stock is unknown and 0 if the stock can't deliver one.
- **`FindRate(give, get)`** → step `{v, t, sure, est, cap, typed, source}` or 0; estimates from the opposite direction
  (`est: true`, no `cap`) unless that direction is empty or excluded.
- **`FindRoutes(from, to)`** → routes best first (`IsBetter`: higher `v`, then fewer trades); a loop (`from = to`)
  closes after at least 3 trades.
- **`MinStart`**, **`EndAmount`**, **`GoldTotal`**, **`MinForProfit`** — whole items, rounded down after every trade,
  with a `0.0001` margin against float error.

### `UI/`

One file per window or view; see `UI/AGENTS.md` (functions, columns, widths, the route details, the
tickboxes in Edit Rates).

### `Icons.ahk`

- **`RequireContent()`** — the start-up contract with `Content/Build-Content.ahk`: runs `auto` when `Items.jsonl` or an
  icon is missing (mandatory: Cancel closes the app); offers `league` once per new league (optional), then, when it
  succeeded and the reader is there, `Content/Build-KeyNames` with `league` (it asks for Fontin; Cancel leaves new
  items to the letters). Reloads the items after either. A new league is first written as `[Content] LeagueSeen`
  (`A_Now` and the league), which `ItemsBehindLeague` (`Screen/Names.ahk`) compares with `Items.jsonl`'s time. Compiled (`A_IsCompiled`), it runs `Content/Build-Content.exe` directly instead: `A_AhkPath` is empty
  where AutoHotkey isn't installed.
- **`IconsMissing()`** — false when `Icon/Complete.txt` holds the current item count: the site has no picture for the
  rest.

### `Api.ahk`

- **Source:** `https://web.poecdn.com/api/currency-exchange/poe2/<hour>`, public, completed hours only; the answer
  holds `{"league":"..."}` markets per league.
- **`FetchRates(button, manual := true)`** — the button: the last completed hour, then `FillHistory`, with status
  messages. The start-up calls it with `manual` false: the last hour only, no history, no status message.
- **`HttpGet(url, timeout := 60000)`** — every request to GGG goes through it: `ApiPause` between requests,
  `Retry-After` on 429/403 stored as `[Options] ApiWaitUntil`, rate-limit headers via `LimitPause`.
- **`NewLeague()`** — reads `https://www.pathofexile.com/api/trade2/data/leagues` (10 s timeout); the challenge league is
  the first id that isn't Standard, Hardcore, `HC …`, SSF or Ruthless; stored under `[Content] League`. The first start
  only stores it; offline it returns "".
- **`KeepSoundPairs`** — drops pairs with fewer than `ApiMinUnits` traded or more than `ApiMaxGap` % from the items'
  usual price, which would create false profits.

### `History.ahk`

`FillHistory(league, latest)` downloads every missing hour since the league start, newest first, into
`Archived/API/<league>/<date>.csv` (`Hour (UTC), Item A, Item B, Volume A, Volume B`) and `Hours.txt`. Stoppable
(`StopHistory`); carries on next time.

### `Screen/`

The optional screen reader; see `Screen/AGENTS.md` (how it is included, the built-in data, names, numbers,
capture, calibration) and `docs/screen-reader.md`.

## Rules to Keep

**Game and API**

- Read the screen only when the user presses F6: one reading per press. No timer may trigger a reading.
- Never send keys or clicks to the game.
- Go easy on GGG's API: every request through `HttpGet`.
- The API has completed hours only, so its rates are averages of past trades, not current offers.

**Which rate counts** (`InUse`)

1. The user's own rate (typed or screen), while younger than `OwnRatesExpiryInMinutes` under `[Settings]` (10 by default).
2. After that the fetched rate, if it is under 2 hours old. If it is older, the newer of the two.
3. If only one of them exists, that one.

- The window names no best route: the table's order and the row clicked decide. A route that uses a fetched rate says
  so in its details (read those pairs in the game first), because fetched averages produce false profits. `PickRoute`,
  `PickLoop` and `PickToCheck` are in `Routing.ahk`, tested, but the window doesn't call them.
- Fetched rates can't be edited, deleted or refreshed. They can be excluded.
- Refreshing a rate resets its age and never changes its source.
- Excluding works per direction, and an excluded rate isn't estimated from the opposite one either.
- Gold costs aren't editable by the user, and come from `Items.jsonl` (PoE2DB) only: never read from the screen (a
  user decision).

**Route numbers** (whole items, rounded down after every trade)

- **Min stock:** the fewest starting items with which every trade gives at least one item (`MinStart`).
- **Max stock:** the most of the final item that the listed stock allows, shown as `1000+` from 1000 up (`OutputCap`).
- **Gold per trade:** total gold for all trades once, starting with the min stock (`GoldTotal`).
- **Trades, sell : buy:** the amount needed, the icon of the item given, and the ratio with the sold item first.
- Example at a min stock of 4 Vaal: `4x [Vaal] 1:24, 85x [Augmentation] 85:1, 1x [Chaos] 1:4.01`, 2720 gold, ends with
  4 Vaal (a test: `Test_VaalLoop`).
- Loops show **Start : end**. Normal routes show **Buy : sell**.

**Interface**

- `Items.jsonl` and the icons are mandatory: `RequireContent` runs before the window opens.
- The app must also work without `Screen/`. It then says explicitly that screen capture and the F6 hotkey are
  disabled. Other files reach it only through `Reader`: a direct call to one of its functions loads without error but
  fails when it runs; CI (`core-tests.yml`) loads the app without the file under `#Warn VarUnset` to catch that.
- Changes in Edit Rates wait for OK or Apply. Rates can be excluded, routes can't (a user decision): `Excluded`
  stays empty.
- Dark theme, with thin frames around sections. The bottom buttons (Calibrate and so on, OK/Cancel/Apply, Save/Close)
  are outside the frames.

**Tried and rejected by the user, don't bring back**

- Search-as-you-type in the Create Rate lists (clunky). Names are validated strictly instead.
- Typing rates in the main window instead of the Create Rate pop-up.
- An option for the route with the lowest gold cost. (**Max gold per trade** is something else, and wanted: a limit
  that hides dearer routes, `LimitGold`; the direct trade and unknown gold always stay.)
- An always-on-top window.
- Deciding a gem's level from a loose reading or a saved name picture: a misread digit gives another valid name (14
  as 4), which nothing else would catch. `NameFromLetters` names a level only when the letters spell it exactly, and
  asks otherwise; `MatchName` skips names with a level.
- The Available and Competing lines in the main window.

## AutoHotkey Pitfalls Met Here

- **Names ignore case.** A local variable named like a function hides it: `ratio` hides `Ratio()`. `Contains` is a
  reserved word, and so is `loop`.
- **Events of one control don't overlap.** A click is ignored while the handler of that control's previous click still
  runs. That is why `FetchRates` starts its work with `SetTimer(..., -1)`; otherwise Stop never arrives.
- **Timers interrupt functions halfway.** `RefreshAges` once ran while a page was being filled and failed with
  "Error: Failed" at `GetText`. Functions that fill or loop over a table use `Critical`. `RenderTable` and `FillRates`
  also run inside a fetch, so they put the earlier state back; otherwise Stop would be blocked.
- **A long `.ini` section gets cut off** when read whole with `IniRead` (about 65,000 characters). Large lists go in
  their own files (excluded rates: `PoE2-CX-Optimizer-Excluded.txt`).
- **A line that starts with `(`** may be taken as a continuation section.
- **Global initialisers run in order**, at the place they appear: a function they call may only use globals declared
  above it (why the `Setting(...)` lines come after `IniPath`).

## Dependencies

- **Consumed by:** `src/PoE2-CX-Optimizer.ahk` (includes all); `tests/Lib/RoutingTests.ahk` (`Routing.ahk`),
  `tests/Lib/CoreTests.ahk` (`Core.ahk`), `tests/Lib/ScreenReaderGamepadTests.ahk` and `ScreenReaderKeyboardTests.ahk` (`Core.ahk` and `Screen/`), each with
  stand-ins for the rest (`NotInTests`).
- **Depends on:** `Routing.ahk` on nothing; `Core.ahk` on Routing, UI (`SetStatus`, `AddItem`, `RenderTable`,
  `SelectItems`, `ResetItems`; `Win` in `ShowOverApp`) and Api (`ClearApi`); the `UI/` files on each other, Core,
  Routing, Icons, Api (`FetchRates`);
  `Icons.ahk` on Api (`NewLeague`, `MarkLeague`) and Core (`LoadItems`); `Api.ahk` on Core, History, UI; `History.ahk`
  on Api (`HttpGet`, `ReadMarkets`) and UI (`SetStatus`); `Screen/` on Core (`StoreRead`, `FuzzyMatcher`,
  `ResolveName`, `CleanNumber`) and UI (`SetStatus`, `AskName`).
