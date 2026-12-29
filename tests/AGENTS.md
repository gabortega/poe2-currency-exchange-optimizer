# Tests — Routing, Core, the screen reader, and UI

**Module:** `src`
**Test directory:** `tests/`
**Source module:** `src/Lib/Routing.ahk`, `Core.ahk` (name matching) and `Screen/` (recognition), see
`src/Lib/AGENTS.md`; the UI suite runs the whole app

Three runners: **`RunCoreTests.ahk`** runs the unit tests of `Routing.ahk` and `Core.ahk` (name matching; CI, every push);
**`RunScreenTests.ahk`** the screen reader's tests (`Screen/`, on saved pictures, with the item list and icons; CI,
every push, beside the unit tests); **`RunUITests.ahk`** runs the UI tests, which start the real app and drive its windows (locally before every commit, and on
CI on `main` and release tags only; see "UI tests" below). The runners are in `tests/`; the test
files (`RoutingTests.ahk`, `CoreTests.ahk`, `ScreenReaderGamepadTests.ahk`, `ScreenReaderKeyboardTests.ahk`,
`UITests.ahk`), `ScreenShared.ahk` and `Assert.ahk` in `tests/Lib/`, and they include
the code under test by paths from themselves (`%A_LineFile%\..\..\..\src\Lib\...`).

## General

- **Tests are largely agent-written** — keep modifications consistent with the existing style.
- **Do not weaken, delete, or skip any test** without explicit direction from the user.
- When adding a new source feature or field, add corresponding tests verifying its behaviour and defaults.
- **Every bug gets a regression test that fails without its fix.** Verify that by undoing the fix temporarily.
- **External programs are faked** (fake programs in the project's own languages); the unit tests need no logins or
  keys. The screen reader's tests need the item list and icons (the item pictures, a user decision):
  `RunScreenTests.ahk` exits with 2 without them, and on CI `screen-tests.yml` builds them first (PoE2DB, RePoE). Any
  other test that queries an outside API goes with the UI tests, never in `RunCoreTests.ahk` or `RunScreenTests.ahk`.
- A test that can't run on an OS is skipped there with its reason, and only when the behaviour doesn't exist there. All
  tests need AutoHotkey, so they run on Windows only; nothing is skipped.
- No mocks: `Routing.ahk` works on globals, so each test sets them (`Reset`) and builds real rates.

The Routing tests were written without AutoHotkey (expected values checked against a Python port of `Routing.ahk`, not
kept) and have since run on Windows. Last run: `RunCoreTests.ahk` 33 passed (26 Routing, 7 Core);
`RunScreenTests.ahk` 1262 passed (260 controller and 367 keyboard pictures), in 15 minutes; the UI runner: 12 passed,
in 69 s.

## Test Files

The test files, their fixtures and the test kit are in `tests/Lib/`, documented in `tests/Lib/AGENTS.md`. Here: the three
runners.

### `RunCoreTests.ahk` (~20 lines)

The unit-test runner: includes `Lib/Assert.ahk` and the test files in `Lib/`, calls `RunTests(Map("Routing", RoutingTests,
"Core", CoreTests))`. Needs no item list or network. To add a suite, write `Lib/<Name>Tests.ahk`, include it and add it
to the Map.

### `RunScreenTests.ahk` (~20 lines)

The screen reader's runner: includes `Lib/Assert.ahk`, `Lib/ScreenReaderGamepadTests.ahk` and
`Lib/ScreenReaderKeyboardTests.ahk`, calls `RunTests(Map("ScreenReader gamepad", ..., "ScreenReader keyboard", ...))`.
Exits 2 without `src/Content/Items.jsonl`. About 7 minutes, most of it the item pictures against the 728 icons. On
CI: `.github/workflows/screen-tests.yml`, beside `core-tests.yml`, after building the item list and icons.

### `RunUITests.ahk` (~20 lines)

The UI runner: includes `Lib/Assert.ahk` and `Lib/UITests.ahk`, exits 2 without the item list.

The UI tests start the real app and show its windows for a moment, and the league check at start-up asks GGG for the league
list (their one network use, besides the content). **Run them before every commit**, with the unit tests, and tell the
user to run them too. Needs `src/Content/Items.jsonl` and the icons (exit code 2 without them).

**On CI:** `.github/workflows/ui-tests.yml`, the second stage of `ci.yml` (after both test stages, before the build), on
pushes to `main` (a merged pull request is one) and `v*` tags only, never on other branches or open pull requests,
since the app asks GGG for the league list. It takes the item list and icons `screen-tests.yml` built in the same run (the
`content` artifact: `Build-Content.ahk auto` downloads them from PoE2DB and RePoE as the app's first start does), then
runs `RunUITests.ahk`. Rehearsed locally on a clean copy of `src/` and `tests/`: content built
in 140 s (728 items, 728 icons), 10 UI tests passed in 56 s. On GitHub's runner (Windows Server 2025): the windows work
and PoE2DB answers (content in about a minute, 728 items and icons); the restart test failed and the job hung, because
the runner's `TEMP` is an 8.3 short path (`RUNNER~1`): fixed with `LongPath` (below), reproduced and checked locally
with `TEMP` set to a short path.

## Running

On Windows, from the repository root:

```bat
:: The unit tests (output needs a redirection: AutoHotkey is a windowed program)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunCoreTests.ahk | more

:: The screen reader's tests, about 7 minutes; they need the item list and icons
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenTests.ahk | more

:: Load check only
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate tests\RunCoreTests.ahk

:: UI tests, before every commit (about 1.5 minutes; windows appear, leave mouse and keyboard alone)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUITests.ahk | more
```

A single test: comment out the other entries of the `RoutingTests` list for the run, and restore them after.
