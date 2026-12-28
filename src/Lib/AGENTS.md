# Lib — The App's Code

**Module:** `src`
**Package / Namespace:** `src/Lib/` (one global AutoHotkey namespace; included by `src/PoE2-CX-Optimizer.ahk`)
**Files:** `Core.ahk`, `Routing.ahk`, `UI.ahk`, `Icons.ahk`, `Api.ahk`, `History.ahk`, `ScreenReader.ahk`

## Purpose

Everything the app does once started. None of these files runs on its own: they define functions and globals that
the main script's start-up calls (`src/AGENTS.md`). `Routing.ahk` is the core and touches nothing but its globals;
the others read the screen, draw windows, talk to GGG or write files.

Each file's header comment lists its entry points; keep it in step when adding or removing one.

**Including.** `Lib/` is AutoHotkey's local library folder (`A_ScriptDir "\Lib"`), so the main script includes the
required files by library name: `#Include <Core>`. AutoHotkey searches the local library first, then the user library
(`Documents\AutoHotkey\Lib`) and the standard library (next to `AutoHotkey64.exe`); a file missing here could be taken
from one of those. Two exceptions use explicit paths: `ScreenReader.ahk`, because `*i` would also hide a library name
it did not resolve, and `tests/RoutingTests.ahk`, whose own local library would be `tests\Lib`.

## Files

| File | Lines | Role | Entry points |
|---|---:|---|---|
| `Core.ahk` | ~430 | checks, stores and saves rates; item names; saved choices; file migration | `StoreRead`, `LoadItems`, `LoadRates`, `ClearRates`, `ResolveName`, `RenameOldFiles`, `MoveOldHistory` |
| `Routing.ahk` | ~390 | which rate counts, routes, loops, stock, gold, the recommendation; **no screen, window or file** | `FindRoutes`, `SplitByStock`, `PickRoute`, `PickLoop`, `PickToCheck`, `LimitingStep` |
| `UI.ahk` | ~1620 | main window, Edit Rates, Create Rate, the name prompt, **all wording** | `BuildWindow`, `RenderTable`, `RefreshAges`, `SetStatus`, `ShowRates`, `ManualEntry`, `AskName` |
| `Icons.ahk` | ~290 | content check at start-up, item icons, the custom-drawn tables and lists | `RequireContent`, `IconsMissing`, `ItemIcon`, `IconTable`, `IconCombo`, `DrawCell` |
| `Api.ahk` | ~340 | GGG's exchange API, the league check, polite HTTP | `FetchRates`, `NewLeague`, `HttpGet`, `LoadApi`, `ClearApi` |
| `History.ahk` | ~155 | the hourly history since the league started, on disk | `FillHistory` |
| `ScreenReader.ahk` | ~820 | **optional** screen reader: capture, glyph matching, calibration | the global `Reader` (`read`, `calibrate`, `showBoxes`) |

### `Core.ahk`

- **`StoreRead(want, have, avail, comp, sure, noAvail, noComp, typed)`** — the one way a read or typed pair gets in:
  rows `[{n, a: buying, b: selling, s: stock}]`, checked (`InOrder`, `JumpedFar`), summarised (`Summarise` in
  Routing), stored in `RateBook` both directions, saved (`SaveRate`) and logged (`LogRead`).
- **`LoadItems()`** — fills `KnownNames`, `ItemIds`, `ItemGroups`, `GoldCosts` from `content/items.jsonl`; clears them
  first, so it can run again after an update. Without the file only the preset items are known.
- **`ResolveName(raw)`** / **`ClosestName`** — exact name first, then similarity (0.82) against the known names.
- **`RenameOldFiles()`** — `PoE2-Rates*` → `PoE2-CX-Optimizer*`, before the first `IniRead`; never overwrites.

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

### `UI.ahk`

- **Wording lives here**, in one place per message (`StartText`, `BestText`, `LoopText`, `OutputText`, ...).
- **Columns are hard-coded by number**: titles (`ColumnTitles`), widths (`SizeColumns`), sort keys (`SortKey`), the Age
  column in `RefreshAges`, and `RouteCell`/`RateCell`. Change them together.
- **Window widths belong together:** the content width, the frame width (content + 20) and the x of the page buttons.
- **Tickboxes at the right** of the Exclude? column are drawn by `DrawCell` (Icons.ahk); `TickInput` and
  `ShowHeaderTick` handle the clicks and the header, since Windows only supports tickboxes at the left.

### `Icons.ahk`

- **`RequireContent()`** — the start-up contract with `content/Build-Content.ahk`: runs `auto` when `items.jsonl` or an
  icon is missing (mandatory: Cancel closes the app); offers `league` once per new league (optional). Reloads the items
  after either. Compiled (`A_IsCompiled`), it runs `content/Build-Content.exe` directly instead: `A_AhkPath` is empty
  where AutoHotkey isn't installed.
- **`IconsMissing()`** — false when `icon/complete.txt` holds the current item count: the site has no picture for the
  rest.

### `Api.ahk`

- **Source:** `https://web.poecdn.com/api/currency-exchange/poe2/<hour>`, public, completed hours only; the answer
  holds `{"league":"..."}` markets per league.
- **`HttpGet(url, timeout := 60000)`** — every request to GGG goes through it: `ApiPause` between requests,
  `Retry-After` on 429/403 stored as `[options] api wait until`, rate-limit headers via `LimitPause`.
- **`NewLeague()`** — reads `https://www.pathofexile.com/api/trade2/data/leagues` (10 s timeout); the challenge league is
  the first id that isn't Standard, Hardcore, `HC …`, SSF or Ruthless; stored under `[content] league`. The first start
  only stores it; offline it returns "".
- **`KeepSoundPairs`** — drops pairs with fewer than `ApiMinUnits` traded or more than `ApiMaxGap` % from the items'
  usual price, which would create false profits.

### `History.ahk`

`FillHistory(league, latest)` downloads every missing hour since the league start, newest first, into
`archived/api/<league>/<date>.csv` (`Hour (UTC), Item A, Item B, Volume A, Volume B`) and `hours.txt`. Stoppable
(`StopHistory`); carries on next time.

### `ScreenReader.ahk`

Written for this app. It used to be called `OCR.ahk`, but it is **not** Descolada's OCR library, which was tried first
and returned nothing for the game's text.

- **One capture per F6** (`DoRead`), read through boxes measured at 1920x1080 (`RefBoxes`, scaled for 16:9) or
  calibrated per window size (`Calibrate`, 9 boxes, stored in the `.ini`).
- **Digits** by shape (`DigitShapes`, two of three brightness cut-offs must agree, `MaxShapeError`); **names** by
  letter shapes and name prints (`LetterShapes`, `NamePrints`, `MaxNameError`), learned prints saved for next time.
- A failed read saves `PoE2-CX-Optimizer-debug.png`.

## Rules to Keep

**Game and API**

- Read the screen only when the user presses F6: one reading per press. No timer may trigger a reading.
- Never send keys or clicks to the game.
- Go easy on GGG's API: every request through `HttpGet`.
- The API has completed hours only, so its rates are averages of past trades, not current offers.

**Which rate counts** (`InUse`)

1. The user's own rate (typed or screen), while younger than `own rate minutes` (10 by default).
2. After that the fetched rate, if it is under 2 hours old. If it is older, the newer of the two.
3. If only one of them exists, that one.

- A route that uses a fetched rate is never named best. It can only be suggested "to check with in-game rates", because
  fetched averages produce false profits.
- Fetched rates can't be edited, deleted or refreshed. They can be excluded.
- Refreshing a rate resets its age and never changes its source.
- Excluding works per direction, and an excluded rate isn't estimated from the opposite one either.
- Gold costs aren't editable by the user.

**Route numbers** (whole items, rounded down after every trade)

- **Min stock:** the fewest starting items with which every trade gives at least one item (`MinStart`).
- **Max stock:** the most of the final item that the listed stock allows, shown as `1000+` from 1000 up (`OutputCap`).
- **Gold per trade:** total gold for all trades once, starting with the min stock (`GoldTotal`).
- **Trades, sell : buy:** the amount needed, the icon of the item given, and the ratio with the sold item first.
- Example at a min stock of 4 Vaal: `4x [Vaal] 1:24, 85x [Augmentation] 85:1, 1x [Chaos] 1:4.01`, 2720 gold, ends with
  4 Vaal (a test: `Test_VaalLoop`).
- Loops show **Start : end**. Normal routes show **Buy : sell**.

**Interface**

- `items.jsonl` and the icons are mandatory: `RequireContent` runs before the window opens.
- The app must also work without `ScreenReader.ahk`. It then says explicitly that screen capture and the F6 hotkey are
  disabled. Other files reach it only through `Reader`: a direct call to one of its functions loads without error but
  fails when it runs; CI (`tests.yml`) loads the app without the file under `#Warn VarUnset` to catch that.
- Changes in Edit Rates wait for OK or Apply. In the main table, Exclude? takes effect at once.
- Dark theme, with thin frames around sections. The bottom buttons (Calibrate and so on, OK/Cancel/Apply, Save/Close)
  are outside the frames.

**Tried and rejected by the user, don't bring back**

- Search-as-you-type in the Create Rate lists (clunky). Names are validated strictly instead.
- Typing rates in the main window instead of the Create Rate pop-up.
- An option for the route with the lowest gold cost.
- An always-on-top window.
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
  their own files. Excluded **routes** are still in the `.ini`.
- **A line that starts with `(`** may be taken as a continuation section.
- **Global initialisers run in order**, at the place they appear: a function they call may only use globals declared
  above it (why `RenameOldFiles` sits right after `IniPath`).

## Dependencies

- **Consumed by:** `src/PoE2-CX-Optimizer.ahk` (includes all), `tests/RoutingTests.ahk` (includes `Routing.ahk` only).
- **Depends on:** `Routing.ahk` on nothing; `Core.ahk` on Routing and UI (`SetStatus`, `AddItem`); `UI.ahk` on Core,
  Routing, Icons; `Icons.ahk` on Api (`NewLeague`) and Core (`LoadItems`); `Api.ahk` on Core, History, UI;
  `ScreenReader.ahk` on Core (`StoreRead`) and UI (`SetStatus`).
