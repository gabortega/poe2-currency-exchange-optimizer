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
| `Core.ahk` | ~465 | checks, stores and saves rates; item names; saved choices; the user settings | `StoreRead`, `LoadItems`, `LoadRates`, `ClearRates`, `ResolveName`, `Setting` |
| `Routing.ahk` | ~400 | which rate counts, routes, loops, stock, gold, the recommendation (no longer shown); **no screen, window or file** | `FindRoutes`, `SplitByStock`, `LimitGold`, `PickRoute`, `PickLoop`, `PickToCheck`, `LimitingStep` |
| `UI.ahk` | ~1710 | main window, Edit Rates, Create Rate, the name prompt, **all wording** | `BuildWindow`, `RenderTable`, `RefreshAges`, `SetStatus`, `ShowRates`, `ManualEntry`, `AskName`, `AskDefaultKeys`, `OpenHelp` |
| `Icons.ahk` | ~360 | content check at start-up, item icons, the custom-drawn tables, lists and text lines | `RequireContent`, `IconsMissing`, `ItemIcon`, `IconTable`, `IconCombo`, `DrawCell`, `Named`, `RichText`, `SetRich` |
| `Api.ahk` | ~345 | GGG's exchange API, the league check, polite HTTP | `FetchRates`, `NewLeague`, `HttpGet`, `LoadApi`, `ClearApi` |
| `History.ahk` | ~155 | the hourly history since the league started, on disk | `FillHistory` |
| `ScreenReader.ahk` | ~1020 | **optional** screen reader: capture, glyph matching, calibration | the global `Reader` (`read`, `calibrate`, `showBoxes`) |

### `Core.ahk`

- **`StoreRead(want, have, avail, comp, sure, noAvail, noComp, typed)`** — the one way a read or typed pair gets in:
  rows `[{n, a: buying, b: selling, s: stock}]`, checked (`InOrder`, `JumpedFar`), summarised (`Summarise` in
  Routing), stored in `RateBook` both directions, saved (`SaveRate`) and logged (`LogRead`).
- **`LoadItems()`** — fills `KnownNames`, `ItemIds`, `ItemGroups`, `GoldCosts` from `content/items.jsonl`; clears them
  first, so it can run again after an update. Without the file only the preset items are known.
- **`ResolveName(raw)`** / **`FuzzyMatcher(text, list, threshold, &unclear)`** — exact name first, then similarity (0.82) against
  the known names. `FuzzyMatcher` runs twice and keeps the better score: on the text as given, and on both sides as
  letters, digits and spaces only (`AlphaNumeric`: accents dropped, other characters a space), so a misread apostrophe,
  colon, bracket or accent costs nothing. `&unclear` (the ambiguity check): the match isn't exact and another name is
  at most one edit further (Bear/Boar Idol, Fox/Ox Idol, levels), counting every name, even those the first-word rule
  keeps from being picked. `ReadName` then asks (New item), `ResolveName` returns "" (asked, never learned as a new
  item). The competitors are counted with `EditDistance(s, t, limit)`, which stops once a name is past the limit (by length,
  or a whole row over it): 47 to 125 ms against the 728 names, against 0.3 to 1.1 s computed in full.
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

### `UI.ahk`

- **Wording lives here**, in one place per message (`StartText`, `RouteHead`, `StepRows`, `OutputText`, ...).
- **Columns are hard-coded by number**: titles (`ColumnTitles`), widths (`SizeColumns`), sort keys (`SortKey`), the Age
  column in `RefreshAges`, and `RouteCell`/`RateCell`. Change them together.
- **Window widths belong together:** one constant, `W` in `BuildWindow` (1252, set by the row under the table:
  three buttons, both tickboxes with their fields, the page buttons); the frames are `W + 20`, the page buttons at
  `18 + W - 286`, the tickboxes centred at `18 + (W - 640) / 2`, the Buy and Sell lists `(W - 102) / 2` each.
- **The main table has 9 columns** (Route first) since its Exclude? column went; Edit Rates still has its own.
- **Route details** (section 3): `ShowSummary` describes `PickedRoute` (set by `PickRow` on a click or arrow key,
  kept across refills by `RouteKey`) or the top row: `RouteHead` (result, then what to check: fetched, `?`, old, `~`)
  and the table of trades (`StepList`, a second ListView: `NoSort NoSortHdr`, so the trades keep their order and the
  headers are not buttons; 7 columns Trade step, Sell, Buy, Ratio, In stock, Gold, Note). `StepRows` builds the rows,
  `FillSteps` fills them only when they change (`RefreshAges` calls `ShowSummary` every 15 s), `StepCell` draws the
  icons of Sell, Buy and In stock.
- **Every item in the route details has its picture before its name** (a user rule). The lines `TxtRoute`, `TxtMin`,
  `TxtWarn` are owner-drawn (`+0xD`, `RichText`/`SetRich`/`DrawRichText` in Icons.ahk): their wording marks each item
  with `Named(item)` (`RouteNamed` for a route), and the control's own text is `PlainText` of it, so the UI tests and
  anything else reading the window see plain words. Lines are one picture high (24) and cut with "...", never wrapped.
  Every amount of an item there carries an x, as in the Trades column: `20x Chaos`, and `Times` turns `1000+` into
  `1000x+` (a user rule).
- **Tickboxes at the right** of Edit Rates' Exclude? column are drawn by `DrawCell` (Icons.ahk); `TickInput` and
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
`archived/api/<league>/<date>.csv` (`Hour (UTC), Item A, Item B, Volume A, Volume B`) and `hours.txt`. Stoppable
(`StopHistory`); carries on next time.

### `ScreenReader.ahk`

Written for this app. It is **not** Descolada's OCR library, which was tried first
and returned nothing for the game's text.

- **One capture per F6** (`DoRead`), read through boxes measured at 1920x1080 (`RefBoxes`, scaled for 16:9) or
  calibrated per window size (`Calibrate`, 9 boxes, stored in the `.ini`).
- **Digits** by shape (`DigitShapes`, two of three brightness cut-offs must agree, `MaxShapeError`); **names** by
  letter shapes and name prints (`LetterShapes`, `NamePrints`, `MaxNameError`), learned prints saved for next time.
  Two digits that touch (the 71 of 371) are cut apart by `MatchPair`. Names: capitals, small capitals and the smaller
  fonts of long names; Q, Z, J, the digits and brackets of a gem's level; apostrophes, hyphens, colons and accents (Í, Ó)
  are marks found by position (`LetterParts`); digits are read only after "LEVEL" (`ReadPart`), the one place an item
  name has them. `ReadLetters` reads a band taller than the name box (6 pixels above, 4 below at 1080p), since a long
  name wraps onto two lines, and reads each line of text in it (`TextLines`, `ReadLine`); name prints still use the
  box itself. A space is half a small letter wide (4 or 5 pixels). Of the three cut-offs, the reading with the fewest
  spaces wins, then the lowest average error: a higher cut-off can break a letter in two (the H of THIRD), never join
  two words. A digit may have several shapes (`DigitShapes`, split by `|`): the gold's 1 has two.
- **"Item Not Set"** (F6 before an item is chosen): `ReadName` gives "" and sets `&notSet` when the letters read
  match it; `DoRead` then names the side to choose and stores nothing. It reads clearly, so without that check it
  passed as a new unlisted item.
- **`ReadName`**: a known name print, else `NameFromLetters` on the letters read: a clear known name, a clear unlisted
  one (`ResolveName`), or `AskName` for a level, a name one letter from another (`FuzzyMatcher`'s `unclear`) or an
  unclear reading. Split from `ReadName` so the tests can give it a reading without a capture.
- A failed read saves `PoE2-CX-Optimizer-debug.png`.
- The user's explanation of all this is `docs/screen-reader.md`: keep it in step when the reading or its checks change.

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
  `PickLoop` and `PickToCheck` stay in `Routing.ahk`, tested, but the window no longer calls them.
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
- Changes in Edit Rates wait for OK or Apply. Routes can no longer be excluded (the main table's Exclude? column was
  removed at the user's request): `Excluded` stays empty, and an old `[Excluded]` section in the `.ini` is ignored.
- Dark theme, with thin frames around sections. The bottom buttons (Calibrate and so on, OK/Cancel/Apply, Save/Close)
  are outside the frames.

**Tried and rejected by the user, don't bring back**

- Search-as-you-type in the Create Rate lists (clunky). Names are validated strictly instead.
- Typing rates in the main window instead of the Create Rate pop-up.
- An option for the route with the lowest gold cost. (**Max gold per trade** is something else, and was asked for: a
  limit that hides dearer routes, `LimitGold`; the direct trade and unknown gold always stay.)
- An always-on-top window.
- Trusting a gem's level read letter by letter. `NameFromLetters` keeps asking (`HasLevel`): a misread digit gives
  another valid name exactly (14 as 4), which nothing else would catch. Once confirmed, the name print matches.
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
  their own files (excluded rates: `PoE2-CX-Optimizer-excluded.txt`).
- **A line that starts with `(`** may be taken as a continuation section.
- **Global initialisers run in order**, at the place they appear: a function they call may only use globals declared
  above it (why the `Setting(...)` lines come after `IniPath`).

## Dependencies

- **Consumed by:** `src/PoE2-CX-Optimizer.ahk` (includes all); `tests/RoutingTests.ahk` (`Routing.ahk`),
  `tests/CoreTests.ahk` (`Core.ahk`), `tests/ScreenReaderTests.ahk` (`Core.ahk` and `ScreenReader.ahk`), each with
  stand-ins for the rest (`NotInTests`).
- **Depends on:** `Routing.ahk` on nothing; `Core.ahk` on Routing, UI (`SetStatus`, `AddItem`, `RenderTable`,
  `SelectItems`, `ResetItems`, `ShortName`) and Api (`ClearApi`); `UI.ahk` on Core, Routing, Icons, Api (`FetchRates`);
  `Icons.ahk` on Api (`NewLeague`, `MarkLeague`) and Core (`LoadItems`); `Api.ahk` on Core, History, UI; `History.ahk`
  on Api (`HttpGet`, `ReadMarkets`) and UI (`SetStatus`); `ScreenReader.ahk` on Core (`StoreRead`, `FuzzyMatcher`,
  `ResolveName`, `StoreGold`, `CleanNumber`) and UI (`SetStatus`, `AskName`).
