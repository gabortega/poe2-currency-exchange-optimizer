# Tests — Routing and UI

**Module:** `src`
**Test directory:** `tests/`
**Source module:** `src/Lib/Routing.ahk` (see `src/Lib/AGENTS.md`, "Routing.ahk"); the UI suite runs the whole app

Two suites: **`Run.ahk`** runs the unit tests of `Routing.ahk` (CI, every push); **`RunUI.ahk`** runs the UI tests,
which start the real app and drive its windows (local only, see "UI tests" below).

## General

- **Tests are largely agent-written** — keep modifications consistent with the existing style.
- **Do not weaken, delete, or skip any test** without explicit direction from the user.
- When adding a new source feature or field, add corresponding tests verifying its behaviour and defaults.
- **Every bug gets a regression test that fails without its fix.** Verify that by undoing the fix temporarily.
- **External programs are faked** (fake programs in the project's own languages); tests need no logins, keys or network.
- A test that can't run on an OS is skipped there with its reason, and only when the behaviour doesn't exist there. All
  tests need AutoHotkey, so they run on Windows only; nothing is skipped.
- No mocks: `Routing.ahk` works on globals, so each test sets them (`Reset`) and builds real rates.

The unit tests were written without AutoHotkey (expected values checked against a Python port of `Routing.ahk`, not
kept) and have since run on Windows: 25 passed on 28 December 2026, after `Test_InUse` was fixed (a local `own` hid
`Own()`).

## Fixtures

- **`Reset()`** (`RoutingTests.ahk`) — gives every global `Routing.ahk` reads a fresh value: empty `RateBook`,
  `ApiBook`, `GoldCosts`, `ExcludedRates`, `Excluded`, and the main script's defaults for `UseAverage` (false),
  `MaxTrades` (3), `MaxRateGap` (5), `MinEdge` (1.0), `OwnFirst` (10), `StaleTyped` (60), `StaleApi` (120). Every test
  calls it first. The same globals are declared at the top of the file, so the functions of `Routing.ahk` resolve them
  as globals at load time.
- **`Own(give, get, v, cap := "", minutes := 0)`** — an own rate read from the screen, `minutes` old, into `RateBook`;
  returns it so a test can change `typed`, `none`, `avg` or `t`.
- **`Fetched(...)`** — the same for `ApiBook`, with `source: "api"`.
- **`PickSetup(direct)`** — A→B 2, B→C 3, A→C `direct`, all with stock; returns `FindRoutes("A", "C")`.
- **`RouteOf(routes, key)`**, **`Keys(routes)`** — find a route by `"A|B|C"`, list the routes in order.

## Test Files

### `Run.ahk` (~20 lines)

The runner: includes `Assert.ahk` and the test files, calls `RunTests(Map("Routing", RoutingTests))`. To add a suite,
include `<Name>Tests.ahk` and add it to the Map.

### `Assert.ahk` (~90 lines)

The kit: `RunTests` (runs each `[name, function]`, catches what it throws, exits 0 or 1), `Report` (to standard output
when there is one, as with `| more` or on CI; otherwise a message box), and the checks `Expect`, `ExpectNear`,
`ExpectTrue`, `ExpectFalse`. `Same` treats `""` and `0` as different, because Routing uses `""` for unknown; objects are
compared by identity.

### `RoutingTests.ahk` (~360 lines)

Tests `Routing.ahk`, 26 tests listed in `RoutingTests` (name and function):

- **Rates** — `FindRate`: stored direction; estimate from the opposite one (no stock); an empty direction not
  estimated; excluded rates neither used nor estimated. `InUse`: own rate first, then fresh fetched, then the newer.
  `UseAverage`: average or best row. `Summarise`: Available and Competing rows within `MaxRateGap`, no stock.
  `InOrder`.
- **Amounts and gold** — the Vaal loop from `src/Lib/AGENTS.md` (min 4, 2720 gold, ends with 4, profit from 11, max
  stock 1132.24); `MinStart` with too little stock; `EndAmount` rounding; unknown gold.
- **Finding routes** — order and direct trade; `MaxTrades`; loops need 3 trades; Max stock through the trades, unknown,
  or 0; `LimitingStep`; `SplitByStock`; `LimitGold` (over the limit hidden, the direct trade and unknown gold kept).
- **Judging routes** — `PickRoute` and `MinEdge`, excluded and stale routes, fetched rates never picked but suggested by
  `PickToCheck`; `IsFresh` per source; typed rates may lack stock; `SortList` (stable); `FindNextSwitch`.

**Style:** one `Test_…` function per behaviour, a label on every check (the failure message names it), hand-computed
values with the arithmetic in a comment where it isn't obvious.

**Pitfall:** a local named like a global (`excluded` hides `Excluded`) or a keyword (`loop`) breaks a test; AutoHotkey
names ignore case.

## UI tests

### `RunUI.ahk` (~20 lines) and `UITests.ahk` (~280 lines)

Local only, never on CI: they start the real app, show its windows for a moment, and the league check at start-up asks
GGG for the league list (the one network use; an exception to "no network", accepted because the suite is local). Run
them after a change to the start-up, the `.ini`, a window or a dialog. Needs `src/content/items.jsonl` and the icons
(exit code 2 without them).

- **Isolation:** `NewApp(ini, reader)` copies `src/` (main script, `Lib/`, `content/`; never the user's data) to
  `%TEMP%\PoE2-CX-Optimizer-UITests\<n>`, optionally without `ScreenReader.ahk`, writes the `.ini` as UTF-16, and adds
  `ApiFixture(dir, divines)`: three fetched rates for the current hour (Chaos→Exalted 17.5, Chaos→Divine 0.05,
  Divine→Exalted 400, stock 100000, or `divines` Divine Orbs for the last one, to make it run short), so the start-up fetch finds the latest hour loaded and makes no request. `UiTest` wraps every test so
  `StopApps` ends each app started from the test folder, pass or fail; the runner removes the folder at exit.
- **Driving:** `WaitWindow(title, dir)` (exact title, `SetTitleMatchMode 3`, and only windows of apps started from that
  folder, so a copy the user runs is never touched); `Button(hwnd, text)` by class and **exact** text, because a label
  that contains the button's words would match first otherwise; `Press` posts `BM_CLICK` (posted: a button that opens a
  dialog would block a sent message); `HasText`, `RouteRows`/`RouteColumn` (`ListViewGetContent` on the route table).
- **The 10 tests:** route details (9 columns, no Exclude?; the top route's result; the table of trades, one row each,
  7 columns, headers not sortable, the stock in the item received, the short trade marked and named; a row picked with
  the keys is shown); Max gold per trade (centred
  with Average the rows under the table, hides the route through Divine at a limit of 1,
  keeps the direct trade, the summary says why, tick and limit remembered); start-up (window, Help after Open history in one row, start text kept, button not left on Stop);
  every `[Settings]` default written (and `MinEdge` no longer); `OutputCap` in Max stock; `MaxTrades` 1 / default / `abc`; the invalid-hotkey dialog (wrong key
  named, buttons at the right, Use default keys restarts with F6/F7, OK closes and leaves the file); without
  `ScreenReader.ahk` (title, Calibrate and Show boxes off, status text); Edit Rates and Create Rate open and close.
- **Not covered:** a press of Fetch Rates (network and the history download), the Help button's browser, F6 and
  calibration (need the game), the New item window (needs a screen read).
- **Checked once that it catches a fault:** with the start-up fetch made to report (`FetchRates(BtnFetch)`), the
  start-up and no-reader tests failed; restored after.

## Untested

- **`Core.ahk`, `UI.ahk`, `Icons.ahk`, `Api.ahk`, `History.ahk`, `ScreenReader.ahk`** — no unit tests: they need a
  window, the screen, files or the network. The UI suite covers parts of them through the running app.
  `ResolveName` and `ClosestName` in `Core.ahk` are pure and could be unit-tested next.
- **`src/content/Build-Content.ahk`** — runs at load time; its parsers need moving to an includable file before they can
  be tested against saved pages.

## Running

On Windows, from the repository root:

```bat
:: All tests (output needs a redirection: AutoHotkey is a windowed program)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\Run.ahk | more

:: Load check only
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate tests\Run.ahk

:: UI tests, local only (about a minute; windows appear, leave mouse and keyboard alone)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUI.ahk | more
```

A single test: comment out the other entries of the `RoutingTests` list for the run, and restore them after.
