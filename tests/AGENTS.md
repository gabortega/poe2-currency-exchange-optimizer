# Tests — Routing

**Module:** `src`
**Test directory:** `tests/`
**Source module:** `src/Lib/Routing.ahk` (see `src/Lib/AGENTS.md`, "Routing.ahk")

## General

- **Tests are largely agent-written** — keep modifications consistent with the existing style.
- **Do not weaken, delete, or skip any test** without explicit direction from the user.
- When adding a new source feature or field, add corresponding tests verifying its behaviour and defaults.
- **Every bug gets a regression test that fails without its fix.** Verify that by undoing the fix temporarily.
- **External programs are faked** (fake programs in the project's own languages); tests need no logins, keys or network.
- A test that can't run on an OS is skipped there with its reason, and only when the behaviour doesn't exist there. All
  tests need AutoHotkey, so they run on Windows only; nothing is skipped.
- No mocks: `Routing.ahk` works on globals, so each test sets them (`Reset`) and builds real rates.

**The tests haven't run yet.** They were written on 28 December 2026 without AutoHotkey; every expected value was
checked against a Python port of `Routing.ahk`, which wasn't kept. Until they have run on Windows once, a failure may be
a mistake in the test rather than in the app.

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

Tests `Routing.ahk`, 25 tests listed in `RoutingTests` (name and function):

- **Rates** — `FindRate`: stored direction; estimate from the opposite one (no stock); an empty direction not
  estimated; excluded rates neither used nor estimated. `InUse`: own rate first, then fresh fetched, then the newer.
  `UseAverage`: average or best row. `Summarise`: Available and Competing rows within `MaxRateGap`, no stock.
  `InOrder`.
- **Amounts and gold** — the Vaal loop from `src/Lib/AGENTS.md` (min 4, 2720 gold, ends with 4, profit from 11, max
  stock 1132.24); `MinStart` with too little stock; `EndAmount` rounding; unknown gold.
- **Finding routes** — order and direct trade; `MaxTrades`; loops need 3 trades; Max stock through the trades, unknown,
  or 0; `LimitingStep`; `SplitByStock`.
- **Judging routes** — `PickRoute` and `MinEdge`, excluded and stale routes, fetched rates never picked but suggested by
  `PickToCheck`; `IsFresh` per source; typed rates may lack stock; `SortList` (stable); `FindNextSwitch`.

**Style:** one `Test_…` function per behaviour, a label on every check (the failure message names it), hand-computed
values with the arithmetic in a comment where it isn't obvious.

**Pitfall:** a local named like a global (`excluded` hides `Excluded`) or a keyword (`loop`) breaks a test; AutoHotkey
names ignore case.

## Untested

- **`Core.ahk`, `UI.ahk`, `Icons.ahk`, `Api.ahk`, `History.ahk`, `ScreenReader.ahk`** — need a window, the screen,
  files or the network. `ResolveName` and `ClosestName` in `Core.ahk` are pure and could be tested next.
- **`src/content/Build-Content.ahk`** — runs at load time; its parsers need moving to an includable file before they can
  be tested against saved pages.

## Running

On Windows, from the repository root:

```bat
:: All tests (output needs a redirection: AutoHotkey is a windowed program)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\Run.ahk | more

:: Load check only
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate tests\Run.ahk
```

A single test: comment out the other entries of the `RoutingTests` list for the run, and restore them after.
