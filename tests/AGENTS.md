# Tests — Routing, Core, the screen reader, and UI

**Module:** `src`
**Test directory:** `tests/`
**Source module:** `src/Lib/Routing.ahk`, `Core.ahk` (name matching) and `Screen/` (recognition), see
`src/Lib/AGENTS.md`; the UI suite runs the whole app

Three runners: **`RunCoreTests.ahk`** runs the unit tests of `Routing.ahk` and `Core.ahk` (name matching; CI, every push);
**`RunScreenReaderGamepadTests.ahk`** and **`RunScreenReaderKeyboardTests.ahk`** the screen reader's tests, one layout each (`Screen/`, on saved pictures, with the item list and icons; CI,
every push, beside the unit tests); **`RunUITests.ahk`** runs the UI tests, which start the real app and drive its windows (locally before every commit, and on
CI on `main` and release tags only; see "UI tests" below). One more, optional: **`RunScreenReaderRobustnessTests.ahk`**,
the screen reader on the saved pictures with the box shifted or part of a name covered: by hand, and on CI as a report
that nothing waits for (`robustness-tests.yml`); not in the coverage. The runners are in `tests/`; the test
files (`RoutingTests.ahk`, `CoreTests.ahk`, `ScreenReaderGamepadTests.ahk`, `ScreenReaderKeyboardTests.ahk`,
`ScreenReaderRobustnessTests.ahk`, `UITests.ahk`), `ScreenShared.ahk` and `Assert.ahk` in `tests/Lib/`, and they include
the code under test by paths from themselves (`%A_LineFile%\..\..\..\src\Lib\...`).

## General

- **Tests are largely agent-written** — keep modifications consistent with the existing style.
- **Do not weaken, delete, or skip any test** without explicit direction from the user.
- When adding a new source feature or field, add corresponding tests verifying its behaviour and defaults.
- **Every bug gets a regression test that fails without its fix.** Verify that by undoing the fix temporarily.
- **External programs are faked** (fake programs in the project's own languages); the unit tests need no logins or
  keys. The screen reader's tests need the item list and icons (the item pictures, a user decision):
  The screen runners exit with 2 without them, and on CI `content-tests.yml` builds them, beside the C lint (PoE2DB, RePoE). Any
  other test that queries an outside API goes with the UI tests, never in `RunCoreTests.ahk` or the screen runners.
- A test that can't run on an OS is skipped there with its reason, and only when the behaviour doesn't exist there. All
  tests need AutoHotkey, so they run on Windows only; nothing is skipped.
- No mocks: `Routing.ahk` works on globals, so each test sets them (`Reset`) and builds real rates.

Last run (30 December): `RunCoreTests.ahk` 34 passed (26 Routing, 8 Core);
`RunScreenReaderGamepadTests.ahk` 1162 passed (576 pictures), in 64 s; `RunScreenReaderKeyboardTests.ahk` 887 passed
(433 pictures), in 67 s; the UI runner: 21 passed; the optional `RunScreenReaderRobustnessTests.ahk` 60 passed, 26
failed (its "glyphs alone" tests, expected), in 321 s.

## Test Files

The test files, their fixtures and the test kit are in `tests/Lib/`, documented in `tests/Lib/AGENTS.md`. Here: the three
runners.

### `RunCoreTests.ahk` (~20 lines)

The unit-test runner: includes `Lib/Assert.ahk` and the test files in `Lib/`, calls `RunTests(Map("Routing", RoutingTests,
"Core", CoreTests))`. Needs no item list or network. To add a suite, write `Lib/<Name>Tests.ahk`, include it and add it
to the Map.

### `RunScreenReaderGamepadTests.ahk` and `RunScreenReaderKeyboardTests.ahk` (~30 lines each)

The screen reader's runners, one layout each: `Lib/Assert.ahk` and the layout's test file (the controller runner
`Lib/ScreenReaderKeyboardTests.ahk` too, for `KeyboardScreens`, which a test of both layouts reads), then
`RunTests(Map("ScreenReader gamepad", ...))` or `RunTests(Map("ScreenReader keyboard", ...))`. Exit 2 without a DLL
or `src/Content/Items.jsonl`. The controller's in 45 s, the keyboard's in 18 s. On CI:
`.github/workflows/screen-tests.yml`, beside `core-tests.yml`: the two runners side by side, with the item list and icons
`content-tests.yml` built beside the C lint.

### `RunScreenReaderRobustnessTests.ahk` (~30 lines, optional)

As the keyboard runner, with `Lib/ScreenReaderRobustnessTests.ahk` (which includes both layouts' test files for their
pictures): `RunTests(Map("ScreenReader robustness", ...))`, about 5 minutes. For work on the glyph reader; not in the
coverage (`tests/coverage/measure_coverage.py` lists its runners without it). Its "glyphs alone" tests are expected to
fail until the reader covers their condition (4 of them on 31 December: 6 px up or down, 7 px sideways); its "never
wrong" tests (54) must pass. **On CI** (`.github/workflows/robustness-tests.yml`, a user decision): a report, not a
gate. Every push and pull request, once `content-tests.yml` has the item list and icons; no job waits for it. It passes
whenever the suite ran (exit 0 or 1), writes a table of every condition to the run's summary, flags a "never wrong"
failure with a warning, and keeps the output as the `robustness-report` artifact; it fails only when the suite can't
run.

### `RunUITests.ahk` (~20 lines)

The UI runner: includes `Lib/Assert.ahk` and `Lib/UITests.ahk`, exits 2 without the item list.

The UI tests start the real app and show its windows for a moment, and the league check at start-up asks GGG for the league
list (their one network use, besides the content). **Run them before every commit**, with the unit tests, and tell the
user to run them too. Needs `src/Content/Items.jsonl` and the icons (exit code 2 without them).

**On CI:** `.github/workflows/ui-tests.yml`, the second stage of `ci.yml` (after both test stages, before the two builds), on
pushes to `main` (a merged pull request is one) and `v*` tags only, never on other branches or open pull requests,
since the app asks GGG for the league list. It takes the item list and icons `content-tests.yml` built in the same run (the
`content` artifact: `Build-Content.ahk auto` downloads them from PoE2DB and RePoE as the app's first start does), then
runs `RunUITests.ahk`. Rehearsed locally on a clean copy of `src/` and `tests/`: content built
in 140 s (728 items, 728 icons), 10 UI tests passed in 56 s. On GitHub's runner (Windows Server 2025): the windows work
and PoE2DB answers (content in about a minute, 728 items and icons); the restart test failed and the job hung, because
the runner's `TEMP` is an 8.3 short path (`RUNNER~1`): fixed with `LongPath` (below), reproduced and checked locally
with `TEMP` set to a short path.

## Coverage

**`coverage/measure_coverage.py`** (Python, standard library only; Windows, with MSVC): the share of the functions of
`src/` that the three runners run, AutoHotkey and C together. A function counts once it has run once; function level,
not line level, a user decision:
- AutoHotkey's debugger (`/Debug`, DBGp) slowed the screen tests from 25 s to 65 s with breakpoints on function starts
  only, and OpenCppCoverage (C lines) to 99 s, 139 s together.
- A statement can't be inserted before every AutoHotkey line: an `if` whose body is on the next line, and
  continuation lines, would change meaning.

How: `src/` and `tests/` are copied to `build/coverage/tree/` (without DLLs or the app's data files). In the copy,
every function of `src/` gets a first statement writing `<file>:<line>` (its definition in the original) the first
time it runs:
- **AutoHotkey:** `static CoverageSeen := CoverageHit(...)` on a new line after the `{` (a static initializer runs at
  the first call only), or `=> CoverageHit(...) ||` before a fat-arrow function's expression (`CoverageHit` returns
  `""`, so the value is the expression's). `CoverageHit.ahk` is included at the end of every instrumented file;
  AutoHotkey loads it once per process.
- **C:** `COVERAGE_HIT(...)` after the body's `{`, from `coverage.h`, which the copy's `Build-DLLs.cmd` force-includes
  through MSVC's `CL` variable (`/FI`).

Each process writes a hit file of its own (`build/coverage/hits/`, `ahk-<pid>.txt` and `c-<pid>.txt`): the runners,
the copies of the app the UI tests start from the tree, and the DLLs inside them. A function is found by its
definition's line (`AHK_FUNCTION`, `C_FUNCTION`); a call whose arguments hold a fat-arrow function isn't one. The
report: `build/coverage/coverage.xml`, Cobertura, a package per folder and language, a method per function.
`.github/scripts/coverage_summary.py` prints its table and `coverage_badge.py` draws the README's badge (shields.io's
flat style, after SchemBench's). Exit code 1 when a runner failed.

Last run: 248 of 344 functions run (72.1 %): C 31 of 31, `Lib` 102 of 134, `Lib/Screen` 47 of 63, `Lib/UI` 68 of 104,
`Content/Build-Content.ahk` 0 of 12 (a separate program the tests don't start); 132 s, of which the UI tests 103 s.
`--skip-ui`: 120 of 344, in 29 s. On CI: `.github/workflows/coverage.yml`, on `main` and `v*` tags beside the UI
tests, and the `coverage-badge` job of `ci.yml` (`CONTRIBUTING.md`, "CI").

## Running

On Windows, from the repository root:

```bat
:: The unit tests (output needs a redirection: AutoHotkey is a windowed program)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunCoreTests.ahk | more

:: The screen reader's tests, a runner a layout (45 s and 18 s); they need the item list and icons, and the DLLs
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenReaderGamepadTests.ahk | more
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenReaderKeyboardTests.ahk | more

:: Load check only
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate tests\RunCoreTests.ahk

:: The coverage, about 2 minutes (the UI tests' windows appear; --skip-ui leaves them out); Python, from the venv
python tests\coverage\measure_coverage.py

:: UI tests, before every commit (about 1.5 minutes; windows appear, leave mouse and keyboard alone)
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUITests.ahk | more
```

A single test: comment out the other entries of the `RoutingTests` list for the run, and restore them after.
