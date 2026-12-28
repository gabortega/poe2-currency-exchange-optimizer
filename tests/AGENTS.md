# Tests — Routing and UI

**Module:** `src`
**Test directory:** `tests/`
**Source module:** `src/Lib/Routing.ahk`, `Core.ahk` (name matching) and `Screen/` (recognition), see
`src/Lib/AGENTS.md`; the UI suite runs the whole app

Two suites: **`RunTests.ahk`** runs the unit tests of `Routing.ahk`, `Core.ahk` (name matching) and `Screen/` (CI, every push);
**`RunUITests.ahk`** runs the UI tests, which start the real app and drive its windows (locally before every commit, and on
CI on `main` and release tags only; see "UI tests" below). The runners are in `tests/`; the test
files (`RoutingTests.ahk`, `CoreTests.ahk`, `ScreenReaderTests.ahk`, `UITests.ahk`) and `Assert.ahk` in `tests/Lib/`, and they include
the code under test by paths from themselves (`%A_LineFile%\..\..\..\src\Lib\...`).

## General

- **Tests are largely agent-written** — keep modifications consistent with the existing style.
- **Do not weaken, delete, or skip any test** without explicit direction from the user.
- When adding a new source feature or field, add corresponding tests verifying its behaviour and defaults.
- **Every bug gets a regression test that fails without its fix.** Verify that by undoing the fix temporarily.
- **External programs are faked** (fake programs in the project's own languages); the unit tests need no logins, keys
  or network. Only the UI tests use the network; a test that queries an outside API goes with them, never in `RunTests.ahk`.
- A test that can't run on an OS is skipped there with its reason, and only when the behaviour doesn't exist there. All
  tests need AutoHotkey, so they run on Windows only; nothing is skipped.
- No mocks: `Routing.ahk` works on globals, so each test sets them (`Reset`) and builds real rates.

The Routing tests were written without AutoHotkey (expected values checked against a Python port of `Routing.ahk`, not
kept) and have since run on Windows. Last run: 151 passed, 0 failed (26 Routing, 7 Core,
118 ScreenReader); the UI suite: 11 passed, 0 failed.

## Test Files

The test files, their fixtures and the test kit are in `tests/Lib/`, documented in `tests/Lib/AGENTS.md`. Here: the two
runners.

### `RunTests.ahk` (~20 lines)

The unit-test runner: includes `Lib/Assert.ahk` and the test files in `Lib/`, calls `RunTests(Map("Routing", RoutingTests, "Core", CoreTests,
"ScreenReader", ScreenReaderTests))`. To add a suite,
write `Lib/<Name>Tests.ahk`, include it and add it to the Map.

### `RunUITests.ahk` (~20 lines)

The UI runner: includes `Lib/Assert.ahk` and `Lib/UITests.ahk`, exits 2 without the item list.

The UI tests start the real app and show its windows for a moment, and the league check at start-up asks GGG for the league
list (their one network use, besides the content). **Run them before every commit**, with the unit tests, and tell the
user to run them too. Needs `src/Content/Items.jsonl` and the icons (exit code 2 without them).

**On CI:** `.github/workflows/ui-tests.yml`, the second stage of `ci.yml` (after the unit tests, before the build), on
pushes to `main` (a merged pull request is one) and `v*` tags only, never on other branches or open pull requests,
since it uses the network. It runs
`src/Content/Build-Content.ahk auto` on the checkout first, which downloads the item list (PoE2DB) and icons (RePoE)
as the app's first start does, then `RunUITests.ahk`. Rehearsed locally on a clean copy of `src/` and `tests/`: content built
in 140 s (728 items, 728 icons), 10 UI tests passed in 56 s. On GitHub's runner (Windows Server 2025): the windows work
and PoE2DB answers (content in about a minute, 728 items and icons); the restart test failed and the job hung, because
the runner's `TEMP` is an 8.3 short path (`RUNNER~1`): fixed with `LongPath` (below), reproduced and checked locally
with `TEMP` set to a short path.

## Running

On Windows, from the repository root:

```bat
:: All tests (output needs a redirection: AutoHotkey is a windowed program)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunTests.ahk | more

:: Load check only
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate tests\RunTests.ahk

:: UI tests, before every commit (about a minute; windows appear, leave mouse and keyboard alone)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUITests.ahk | more
```

A single test: comment out the other entries of the `RoutingTests` list for the run, and restore them after.
