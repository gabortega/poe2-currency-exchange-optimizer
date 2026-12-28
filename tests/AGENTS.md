# Tests — Routing and UI

**Module:** `src`
**Test directory:** `tests/`
**Source module:** `src/Lib/Routing.ahk`, `Core.ahk` (name matching) and `ScreenReader.ahk` (recognition), see
`src/Lib/AGENTS.md`; the UI suite runs the whole app

Two suites: **`Run.ahk`** runs the unit tests of `Routing.ahk`, `Core.ahk` (name matching) and `ScreenReader.ahk` (CI, every push);
**`RunUI.ahk`** runs the UI tests, which start the real app and drive its windows (locally before every commit, and on
CI on `main` and release tags only; see "UI tests" below).

## General

- **Tests are largely agent-written** — keep modifications consistent with the existing style.
- **Do not weaken, delete, or skip any test** without explicit direction from the user.
- When adding a new source feature or field, add corresponding tests verifying its behaviour and defaults.
- **Every bug gets a regression test that fails without its fix.** Verify that by undoing the fix temporarily.
- **External programs are faked** (fake programs in the project's own languages); the unit tests need no logins, keys
  or network. Only the UI tests use the network; a test that queries an outside API goes with them, never in `Run.ahk`.
- A test that can't run on an OS is skipped there with its reason, and only when the behaviour doesn't exist there. All
  tests need AutoHotkey, so they run on Windows only; nothing is skipped.
- No mocks: `Routing.ahk` works on globals, so each test sets them (`Reset`) and builds real rates.

The Routing tests were written without AutoHotkey (expected values checked against a Python port of `Routing.ahk`, not
kept) and have since run on Windows. Last run: 151 passed, 0 failed (26 Routing, 7 Core,
118 ScreenReader); the UI suite: 10 passed, 0 failed.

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

The runner: includes `Assert.ahk` and the test files, calls `RunTests(Map("Routing", RoutingTests, "Core", CoreTests,
"ScreenReader", ScreenReaderTests))`. To add a suite,
include `<Name>Tests.ahk` and add it to the Map.

### `Assert.ahk` (~90 lines)

The kit: `RunTests` (runs each `[name, function]`, catches what it throws, exits 0 or 1), `Report` (to standard output
when there is one, as with `| more` or on CI; otherwise a message box), and the checks `Expect`, `ExpectNear`,
`ExpectTrue`, `ExpectFalse`, and `NotInTests(name)` for stand-ins of app functions a test file doesn't load (it throws). `Same` treats `""` and `0` as different, because Routing uses `""` for unknown; objects are
compared by identity.

### `RoutingTests.ahk` (~375 lines)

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

### `CoreTests.ahk` (~130 lines)

Tests `Core.ahk`'s name matching, 7 tests: `AlphaNumeric` (accents, apostrophe, colon, brackets, hyphen); `EditDistance`,
exact and with a limit;
`FuzzyMatcher`'s letters-only run ("OISIN S OATN" is 0.75 as given, 0.917 letters only; seen failing without that
run); exact names, the threshold, the first-word rule; `unclear` (BEXR/OX IDOM/level 1B unclear, exact and long names
not) and `ResolveName` returning "" for an unclear name without learning it (both seen failing without the check);
speed: 4 readings against 728 made-up names (`SpeedNames`; the item list is git-ignored) under 2000 ms, measured at
940 to 1060 ms with `EditDistance`'s early stop and 2980 to 3560 ms without (seen failing without it). Time-based: raise
the limit, with a note, if CI is that slow. Declares the main script's globals `Core.ahk` names with harmless
values, and stubs its `UI.ahk`/`Api.ahk` calls with `NotInTests`.

### `ScreenReaderTests.ahk` (~420 lines) and `fixtures/exchange/gamepad/`

Tests `ScreenReader.ahk` on 115 pictures of the Currency Exchange (controller layout, hence `gamepad/`; a keyboard-and-mouse
set would get its own folder), 606x578 cut at x 140, y 330 (the area the reader looks at, with both lines of a two-line name) from
1920x1080 screenshots the user took. The PNG files hold the picture only: no metadata (copied pixel
by pixel into a new image; only the `IHDR`, `IDAT`, `IEND` chunks kept; neutral file names). 54 MB in all. The user's local `tests/fixtures/Crop-Screenshot.ps1` (git-excluded) makes them.

- **What is tested:** the reader's own recognition, on the boxes it uses (`RefBoxes`, `RowBox`, moved by the cut):
  `ReadNumbers` on Market Ratio, the amount, the gold and every row of both lists (ratio and stock), `IsBlank` on the
  empty rows that end a list, and `ReadLetters` on both item names; `NameFromLetters` (what `ReadName` does with a
  reading of a name not seen before) on typed readings: a clear name is named, a level or a name one letter from another
  is asked about (seen failing without the check). `ReadName` itself on the three "Item Not Set" pictures: no name, the
  side reported as not set, nothing learned or asked (seen failing without the check; the `.ini` of the tests doesn't
  exist, so only the built-in name prints are known). `ReadRows` and `ReadRatio` are not called: they need a capture.
- **Expected values** (`Screens`) are typed from the screenshots, never from a run of the reader.
- **Stubs:** `Core.ahk` is included (the real functions, tested by `CoreTests.ahk`); `SetStatus` throws if called, so
  no test passes on a stand-in. `AskName` is a recording fake (`Asked`): it answers "" as if the New item window were
  closed, so nothing is learned or written.
- **118 tests:** one per picture for the numbers and both lists, one for all 230 names, which lists every misread, one
  for `NameFromLetters`, and one for "Item Not Set" (`Test_ItemNotSet`).
- **Regressions caught:** "Perfect" read as "FERFECT" (a second P, checked on four other names); with the
  second set, 21 names and 2 ratios (shapes for Q, Z, a few digits, brackets and the smaller font, apostrophe and
  hyphen marks, touching digits, the fewest-spaces rule); with the fourth set, J, the other
  digits, colons, accents, two-line names, the space of the smaller font and the gold font's 1.
- **Shapes taken from a picture** are named in a comment above them in `LetterShapes`; a picture checks a shape only if
  the shape wasn't taken from it. The small-font H and N come from `grannell-rune-for-divine`; the seven `*-for-grannell-rune` pictures check them
  in the right box, `grannell-rune-for-myrk-rune` in the left.
- **`LoadScreen(name)`** loads a picture through GDI+ into a bitmap like `CaptureGame`'s; **`BoxAt(name, n)`** gives row
  `n` of a reader box inside the cut picture; **`Numbers(frame, name, n)`** reads it (coloured for gold and amount).

## UI tests

### `RunUI.ahk` (~20 lines) and `UITests.ahk` (~350 lines)

They start the real app and show its windows for a moment, and the league check at start-up asks GGG for the league
list (their one network use, besides the content). **Run them before every commit**, with the unit tests, and tell the
user to run them too. Needs `src/content/items.jsonl` and the icons (exit code 2 without them).

**On CI:** `.github/workflows/ui-tests.yml`, the second stage of `ci.yml` (after the unit tests, before the build), on
pushes to `main` (a merged pull request is one) and `v*` tags only, never on other branches or open pull requests,
since it uses the network. It runs
`src/content/Build-Content.ahk auto` on the checkout first, which downloads the item list (PoE2DB) and icons (RePoE)
as the app's first start does, then `RunUI.ahk`. Rehearsed locally on a clean copy of `src/` and `tests/`: content built
in 140 s (728 items, 728 icons), 10 UI tests passed in 56 s. On GitHub's runner (Windows Server 2025): the windows work
and PoE2DB answers (content in about a minute, 728 items and icons); the restart test failed and the job hung, because
the runner's `TEMP` is an 8.3 short path (`RUNNER~1`): fixed with `LongPath` (below), reproduced and checked locally
with `TEMP` set to a short path.

- **Isolation:** `NewApp(ini, reader)` copies `src/` (main script, `Lib/`, `content/`; never the user's data) to
  `%TEMP%\PoE2-CX-Optimizer-UITests\<n>` (`TEMP` as a long path, `LongPath`: an app restarted by `Reload` runs under
  its long path, and the folder checks must match it), optionally without `ScreenReader.ahk`, writes the `.ini` as UTF-16, and adds
  `ApiFixture(dir, divines)`: three fetched rates for the current hour (Chaos→Exalted 17.5, Chaos→Divine 0.05,
  Divine→Exalted 400, stock 100000, or `divines` Divine Orbs for the last one, to make it run short), so the start-up fetch finds the latest hour loaded and makes no request. Less than a minute before the next hour,
  `ApiFixture` waits for it: otherwise the app finds a newer hour at start-up and fetches GGG's real rates over the
  fixture (it happened once: Max stock showed `?` in the OutputCap test). `UiTest` wraps every test so `StopApps` ends each
  app started from the test folder, pass or fail, and then checks that every copy (`UiDirs`) still holds the fixture
  (`Test League`); the runner removes the folder at exit.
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

- **`Core.ahk`, `UI.ahk`, `Icons.ahk`, `Api.ahk`, `History.ahk`** — no unit tests: they need a window, the screen,
  files or the network. `ScreenReader.ahk` is tested on saved pictures, except the capture itself and calibration. The UI suite covers parts of them through the running app.
  `FuzzyMatcher` and `AlphaNumeric` are tested (`CoreTests.ahk`); `ResolveName` is pure and could be next.
- **`src/content/Build-Content.ahk`** — runs at load time; its parsers need moving to an includable file before they can
  be tested against saved pages.

## Running

On Windows, from the repository root:

```bat
:: All tests (output needs a redirection: AutoHotkey is a windowed program)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\Run.ahk | more

:: Load check only
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate tests\Run.ahk

:: UI tests, before every commit (about a minute; windows appear, leave mouse and keyboard alone)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUI.ahk | more
```

A single test: comment out the other entries of the `RoutingTests` list for the run, and restore them after.
