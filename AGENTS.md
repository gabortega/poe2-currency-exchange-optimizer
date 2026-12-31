# AGENTS.md — PoE2 Currency Exchange Optimizer

## Repository Overview

**PoE2 Currency Exchange Optimizer** — a Windows tool in **AutoHotkey v2** for the Path of Exile 2 Currency Exchange.
It collects exchange rates (read from the screen with F6, typed in, or fetched hourly from GGG's public exchange API),
compares the direct trade with routes through up to two other items, and finds loops that end with more than they
started with. The entry point is `src/PoE2-CX-Optimizer.ahk` (settings, globals, start-up order); state is saved in
`PoE2-CX-Optimizer.ini` and a few text and CSV files next to it. The user documentation is a MkDocs Material site
(`docs/`); the only Python is its diagram scripts and the C linter's runner (`lint/clang_tidy.py`).

### Module Structure

One module, the app folder **`src/`**, which is what the user copies to Windows and runs. AutoHotkey has one global
namespace: every included file sees every function and global, so the "packages" below are files with a role, not
import boundaries.

- **`src/`** — the main script, and the folders the app expects next to it (see `src/AGENTS.md`).
  - **`src/Lib/`** — the app's code, `#Include`d by the main script (see `src/Lib/AGENTS.md`).
  - **`src/Content/`** — `Build-Content.ahk`, which builds the item list and icons, and the app icon (see
    `src/Content/AGENTS.md`).
- **`tests/`** — unit tests for `src/Lib/Routing.ahk`, `Core.ahk` (name matching) and `Screen/` (on saved
  pictures), and a local UI suite that runs the app (see `tests/AGENTS.md`).
- **`docs/`** — the user documentation site (see `docs/AGENTS.md`); `mkdocs.yml` at the root.
- **`lint/`** — the linting notes (see `lint/AGENTS.md`); the Python tool settings are in `pyproject.toml`.

> **Principle:** `src/Lib/Routing.ahk` is the core: it must not touch the screen, a window or a file, and must not call
> functions of the other `Lib` files. Everything else may call it. The other files do call each other both ways (UI
> calls Core, Core calls `SetStatus` in UI): don't add new cycles, and don't refactor the existing ones unasked.

### Key Files

- **`src/PoE2-CX-Optimizer.ahk`** — settings and shared globals, start-up order (the user settings first, then
  the `Match.dll` check, `LoadItems`, `RequireContent`, the window, the saved rates, the hotkeys, then, the window greyed out until
  both are done, the reader's icon grids and a first `FetchRates`).
- **`src/Lib/`** — `Core.ahk` (rates in and out, saving), `Match.c` (item-name matching, built into the required
  `Match.dll`), `Routing.ahk` (route logic), `UI/` (one file per window),
  `Icons.ahk` (content check, icons, custom drawing), `Api.ahk` (GGG API, league check), `History.ahk` (hourly
  history), `Screen/` (optional screen reader).
- **`src/Content/Build-Content.ahk`** — a separate script: builds `Items.jsonl` and downloads the icons.

### Resources

- **`src/Content/Items.jsonl`** and **`src/Content/Icon/`** — built on the user's machine by `Build-Content.ahk`;
  git-ignored, never committed (PoE2DB data is CC BY-NC-SA 3.0, the artwork is GGG's).
- **`src/Content/App.ico`** — the app icon (Exalted > Vaal > Divine).
- **`PoE2-CX-Optimizer.ini`** — written next to the main script; the user edits its `[Settings]` section (`League`,
  `OwnRatesExpiryInMinutes`, the hotkeys, `MaxTrades` and the rest; see `src/AGENTS.md`, "Settings").

## Start Here: What to Read for Your Task

| Task | Read |
|---|---|
| Change how routes, rates, stock or gold are worked out | `src/Lib/AGENTS.md` ("Routing.ahk", "Rules to keep"), `tests/Lib/AGENTS.md` |
| Change a window, a column or wording | `src/Lib/UI/AGENTS.md`, `src/Lib/AGENTS.md` ("AutoHotkey pitfalls") |
| Change screen reading or calibration | `src/Lib/Screen/AGENTS.md`, `tests/Lib/AGENTS.md` ("The screen reader's tests"), `docs/screen-reader.md` |
| Change fetching from GGG or the league check | `src/Lib/AGENTS.md` ("Api.ahk", "History.ahk", "Game and API") |
| Change the item list or icon download, or the name drawings (`KeyboardNames.png`) | `src/Content/AGENTS.md` |
| Change a C file (a DLL) | "Package-Specific Source Notes" (`src/Lib/`) and "Code Style" below, `lint/AGENTS.md` ("C"), `src/Lib/AGENTS.md` (`Match.c`) or `src/Lib/Screen/AGENTS.md` ("The three DLLs"); build with `Build-DLLs.cmd` |
| Change a setting, a saved file or start-up | `src/AGENTS.md` |
| Add or fix a test | `tests/AGENTS.md` (runners, rules), `tests/Lib/AGENTS.md` (the test files) |
| Change the coverage or its badge | `tests/AGENTS.md` ("Coverage"), `tests/coverage/measure_coverage.py`, `.github/scripts/`, `coverage.yml` |
| Change the docs site or a diagram | `docs/AGENTS.md` |
| Change CI or the .exe build | `.github/workflows/ci.yml` (order and triggers), `c-lint.yml`, `content-tests.yml`, `core-tests.yml`, `screen-tests.yml`, `robustness-tests.yml`, `ui-tests.yml`, `build.yml`, `build-no-screen-capture.yml`, `codeql.yml`, `coverage.yml`; "How to Build & Run" ("Compile to .exe") |

## Core Principles

1. **Start from the project's verified references** (`tests/Lib/RoutingTests.ahk` for route numbers, the "Rules to keep" in
   `src/Lib/AGENTS.md` for behaviour), not from memory or outside sources. When a task needs something they don't
   cover, add it there with a test.
2. **Trace every unexpected result to the source of truth before explaining it.** The source of truth is the code that
   decides the behaviour: this repository's, or an outside source's (PoE2DB's page, RePoE's `base_items.min.json`,
   GGG's API answers). Read it, cite the file and the function, then decide which of these it is:
    - the behaviour is real: change the design or the expectation, and record the lesson where it belongs;
    - the tool is wrong: fix it with a regression test;
    - the reference is wrong: correct it through its own workflow.

   Never guess a cause, tune a tolerance until a test passes, or report a number nobody ran.
3. **Report only what was run.** Numbers come from running the code, not from arithmetic alone; failures and skipped
   steps are reported as they are. AutoHotkey runs only on Windows: on another machine, say that nothing was run, and
   what was checked instead (a port, CI).
4. **Never fit the test to the result.** Don't widen a tolerance, reword a claim or weaken an assertion until it passes.
   When a fix legitimately changes an expected value, say why in a comment next to the new value.

## Scope & Guidelines for Agents

- **This source code is agent-written.** Any modifications must keep logic condensed and follow the original
  programming style as closely as possible without compromising function. Do not expand, verbose-ify, or restructure
  existing patterns.
- **When proposing source code changes**, agents must always advise the human user to **consult with a domain expert
  before committing**.
- **Do not modify source code** unless the user has explicitly asked for it, or a run exposes a bug in the code
  (Core Principle 2). Every such fix comes with a regression test that fails without it, where the code is testable.
- **`src/Lib/Routing.ahk`** houses every number the user acts on (which rate counts, routes, min and max stock, gold;
  also `PickRoute`, `PickLoop` and `PickToCheck`, tested but not used by the window). **Exercise extra caution** before making any changes — verify thoroughly against the test suite
  before proposing edits.
- **The game and GGG's servers are shared resources.** Read the screen only on F6, never send input to the game, and
  keep every request to GGG behind `HttpGet` (pause between requests, `Retry-After`, rate-limit headers).
- **Never block the app's single thread** with a long wait: AutoHotkey runs one thread, and a click is ignored while
  the same control's previous handler runs. Long work starts from `SetTimer(..., -1)`, as `FetchRates` does.
- **`src/Lib/Routing.ahk` must not depend on the other `Lib` files** or touch the screen, a window or a file.
- **Plan changes on a per-file basis.** During planning, favour the smallest possible change first — fix or extend
  within a single file before considering changes that span several. Do not attempt cross-file refactorings eagerly;
  only propose them when there is no viable single-file alternative and the user has explicitly agreed.
- Focus assistance on **running the tool**, **running tests**, and **explaining behaviour**. Do not refactor,
  reorganise, or add features unless the user asks.
- If a user has identified a bug, **confirm it by running the code** and question them thoroughly to ensure that what
  they have verified is indeed a bug and not a feature.
- When requested to add a feature, **loop through all the existing logic** to assess whether the feature can be derived
  from existing logic (an option, a probe, a script).
- **`../repository-template` is the reference this layout follows, and is read-only.** Never edit it.
- **Code flaws are noted, not chased.** A flaw spotted outside the task is recorded once (`issues/`, created when
  needed: a short report of what went wrong, what was expected, the command that showed it, the cause when known, and a
  copy of the input that showed it), then the task goes on.

### Working Conduct

- The person you work for answers for everything you produce: make it reviewable. Say what you changed, what you ran
  and its result, and what you couldn't verify; never present a draft (an issue, a pull request text) as finished work
  to forward unread.
- **Act instead of narrating.** When a tool call fails, re-read the error and change the approach; never retry it
  unchanged.
- **When the goal is met and validated, stop.** Don't invent follow-up verification.
- **Stop long-running checks before editing the code they test**, and rerun them after.
- **Commit or push only when asked, in that message.** The user resets commits made on an agent's own initiative.
  Never commit secrets, build output, virtual environments, or the app's data files.
- **Run the UI tests before every commit** (`tests\RunUITests.ahk`, on Windows), with the unit tests and the load check,
  and report the result. Advise the user to run the tests too before committing or merging: CI runs the UI tests only
  on `main` and release tags, after the change has landed.

### Working with the User

- Plain, short answers. Say which files changed and what to check.
- Requests come as many small steps. Change only what is asked, and mention side effects.
- Say honestly what was and wasn't tested.
- The app runs on Windows, at 1920x1080, with PoE2 in Windowed Fullscreen and the controller UI.
- The user runs the app from a folder of their own on Windows, separate from this repository. That folder also holds
  the user's data (see `src/AGENTS.md`, "Saved data"): don't delete or overwrite it.

### Package-Specific Source Notes

- **`src/`** — every path is built from `A_ScriptDir`; the data files are written next to the main script, so the
  layout of `src/` is the layout the user's folder must keep.
- **`src/Lib/`** — the app must also work without `Screen/` (`#Include "*i ..."`); reach it only through the
  global `Reader`. It needs `Match.dll` (`Match.c`) to start; the screen reader needs `Screen/`'s three DLLs
  (`Pixels.c`, `Names.c`, `Numbers.c`, sharing `Glyph.h`). A C function gives exactly the values its AutoHotkey caller
  relies on: keep a `.c` file, its header and its caller in step. The records AutoHotkey packs for them: `Name` and
  `Text` of `Match.h` (`NameRecord`, `TextPack` in `Core.ahk`; 48 and 16 bytes), `WorkCount` (`CoreTests.ahk`);
  `Picture`, `Box`, `Grid`, `ShapeTable`, `Shape` of `Glyph.h` (`PicturePack`, `BoxPack` in `Screen/Numbers.ahk`,
  `ShapeTablePack`, `ShapePack` in `Screen/Names.ahk`); `IconSizes`, `IconSet` of `Pixels.h` (`IconMatch.ahk`), `LevelMap` (`Content/Build-KeyNames.ahk`, 48 bytes), `StrayMatch` (`Screen/Names.ahk`, 32 bytes). And
  check a change to either against the screen tests (all saved pictures) and, for a rewrite, against the code it
  rewrites, value for value, before it goes.
- **`src/Content/`** — `Build-Content.ahk` is a separate program the app runs with `RunWait`; its modes and exit codes
  are a contract with `RequireContent` in `src/Lib/Icons.ahk`.

## Code Style

- **AutoHotkey v2** follows the style of the existing files; there is no formatter or linter for AutoHotkey v2 (see
  `lint/AGENTS.md`). The load check (`/validate`) and the unit tests run in CI.
- **Python** (the diagram scripts and `lint/clang_tidy.py` only) follows PEP 8 at 120 columns, enforced by ruff (`pyproject.toml`).
- **C** (the DLLs only: `src/Lib/Match.c`, `src/Lib/Screen/*.c`, their headers) follows the C files' style at 120
  columns, with no clang-tidy finding (`.clang-tidy`) and no MSVC `/W4` warning (`Build-DLLs.cmd`), x64, `/MT` (only
  `KERNEL32.dll` at run time); each exported function is declared in its file's header and named after the AutoHotkey
  function that calls it; related arguments travel in a struct, numbers are named constants.
- **Full words for names**: `rate`, `route`, `stock`, not `r`, `s`. Existing short names in the AutoHotkey files
  (`m` for a match, `c` for a candidate, `a`/`b` for the two sides of a ratio) stay as they are; new code uses full
  words. AutoHotkey names ignore case: a new local must not share its name with a global, a function or a keyword
  (`loop`), whatever the case.
- **Comments explain why, briefly**, one or two lines above a function or at the end of a line, as the files do now.
- **One fact, one place.** User settings live in the `.ini`'s `[Settings]`, with their defaults at the top of the main script (`Setting`), and are referenced, not copied; wording lives
  in the window that shows it (`src/Lib/UI/`), or in `Core.ahk` when several windows share it.
- **Keep it condensed:** match the surrounding code's density and naming; no restructuring nobody asked for.
- **PascalCase for folder and file names inside the app folder** (`Lib/UI/EditRates.ahk`, `Content/Icon/`,
  `Items.jsonl`, `Archived/API/<league>/Hours.txt`, `PoE2-CX-Optimizer-Excluded.txt`); acronyms stay capitals (`UI`,
  `API`). Dated files keep the date (`YYYY-MM-DD.csv`); `src/`, `tests/` and the repository's own files (`AGENTS.md`,
  `docs/`, `.github/`) keep their names.
- **AutoHotkey specifics:** 4-space indentation; `global` declarations at file top for shared state; `try` around file
  and network calls whose failure must not stop the app; `Critical` in functions that fill or loop over a table.

## Linting & Static Analysis

See **`lint/AGENTS.md`** for the tools, their settings and the commands.

- **AutoHotkey:** no linter exists for v2; `/validate` (every script loads, CI) and the unit tests stand in for it.
- **Python:** ruff, deadcode, pylint (duplicates only) and Pyrefly, pinned in `pyproject.toml`, run in CI.
- **C:** clang-tidy (`python lint/clang_tidy.py`: pinned in `pyproject.toml`'s `c-lint` group, settings in
  `.clang-tidy`; Windows, with Visual Studio's C++ build tools), on CI as its own workflow, `c-lint.yml`, before every test job; and MSVC's `/W4`, with
  which `Build-DLLs.cmd` must build without a warning.
- **Findings are fixed, not silenced.** A finding the code can't avoid is suppressed at its line, with the reason in a
  comment, and **only with the person's approval**; never by turning a rule off or widening an exclusion list.
- Run every tool before reporting work as done; CI runs them too.

## Cross-platform

The app is Windows-only (AutoHotkey). The repository is also worked on from macOS: the docs, the diagrams and the
Python linters run there and on Linux CI; the AutoHotkey checks run on Windows CI.

- **Paths:** in AutoHotkey, built from `A_ScriptDir` with `\`; in Python, with `pathlib`. A path written in the docs
  uses `/` unless it is a Windows command.
- **Text encoding:** UTF-8, said explicitly (`FileRead(path, "UTF-8")`, `FileOpen(path, "w", "UTF-8-RAW")`,
  `encoding="utf-8"`).
- **Line endings:** `.gitattributes` keeps text files LF in every working tree (`* text=auto eol=lf`; `.bat`/`.cmd`
  CRLF). AutoHotkey reads LF files without trouble.
- **Processes:** AutoHotkey starts `Build-Content.ahk` with `RunWait` and the quoted interpreter path (`A_AhkPath`);
  Python starts scripts with `sys.executable`.
- **Documented commands** use POSIX shell form, except the AutoHotkey ones, which are Windows commands.

## Dependency Upgrades

1. **AutoHotkey:** CI downloads the latest stable v2 zip from the `AutoHotkey/AutoHotkey` GitHub releases
   (autohotkey.com answers runners with a Cloudflare challenge); when a new v2 release changes behaviour, read its
   changelog for the functions the app uses (`Gui`, `ListView`, `IniRead`, `Download`, `ComObject`, `RegExMatch`),
   rerun the tests and the load check, and update "Software Requirements".
2. **PoE2DB and RePoE:** when `Build-Content.ahk` finds fewer than 100 items or more items without an id, compare the
   page or `base_items.min.json` with the patterns in `src/Content/AGENTS.md`, update the parser, and rebuild.
3. **GGG's API:** the formats the app relies on are described in `src/Lib/AGENTS.md` ("Api.ahk"); a change there is
   checked against a saved answer before the code changes.
4. **Python tools:** bump the pins in `pyproject.toml`, reinstall the groups, run the linters, the diagram scripts and
   `mkdocs build --strict`; for clang-tidy (`c-lint`), `python lint/clang_tidy.py` on Windows, and read the release
   notes for new checks in the families `.clang-tidy` turns on.

## Generated Artifacts

| Generated file(s) | Produced by | From |
|---|---|---|
| `src/Content/Items.jsonl` (git-ignored) | `src/Content/Build-Content.ahk` | PoE2DB's Currency Exchange page, RePoE's `base_items.min.json` |
| `src/Content/Icon/*.png` (git-ignored) | `src/Content/Build-Content.ahk` | RePoE's item art |
| `docs/assets/diagrams/*.gv.png` (committed) | `python docs/diagrams/generate_all.py` | `docs/diagrams/*.py` |
| `site/` (git-ignored; published on GitHub Pages by `.github/workflows/docs.yml`) | `mkdocs build` | `mkdocs.yml`, `docs/` |
| `src/Content/KeyboardNames.png`, `KeyboardNames.txt`; `GamepadNames.png`, `GamepadNames.txt` (the controller layout's) (committed; in the release's `Content` folder) | `src/Content/Build-KeyNames.ahk` (asks for the Fontin download, never shipped; draws with DirectWrite and Direct2D) | `src/Content/Items.jsonl`, Fontin Regular |
| `src/Lib/Screen/Pixels.dll`, `Names.dll`, `Numbers.dll` (git-ignored; beside the exe in the release; the reader is off without any of them) | `Build-DLLs.cmd` (MSVC, `/MT`: needs only `KERNEL32.dll`) | `src/Lib/Screen/Pixels.c`, `Names.c`, `Numbers.c`, sharing `Glyph.h` |
| `src/Lib/Match.dll` (git-ignored; beside the exes in the release; the app doesn't start without it) | `Build-DLLs.cmd` (the same) | `src/Lib/Match.c` |
| `build/coverage/coverage.xml`, `build/coverage/tree/` (git-ignored) | `python tests/coverage/measure_coverage.py` | `src/`, `tests/` (an instrumented copy and its test runs) |
| `coverage.svg` (on the `badges` branch, never on `main`) | `ci.yml`'s `coverage-badge` job (`.github/scripts/coverage_badge.py`) | `coverage.xml` of the run on `main` |
| `src/Content/Grids.bin` (git-ignored) | the app, at start-up (`IconGrids`) | `src/Content/Icon/`, `Items.jsonl` |
| `PoE2-CX-Optimizer.exe`, `PoE2-CX-Optimizer-no-screen-capture.exe`, `Content/Build-Content.exe` (CI artifacts, release zips: two packages; locally in `build/<package>/`, git-ignored) | `Build-EXE.cmd` (Ahk2Exe), run by `.github/workflows/build.yml` and `build-no-screen-capture.yml` | `src/PoE2-CX-Optimizer.ahk` with `src/Lib/` (without `Screen/` for the second), `src/Content/Build-Content.ahk` |

## Documentation

See **`docs/AGENTS.md`** for the page index, build commands, and agent guidelines (`mkdocs.yml` at the repository
root, pages in `docs/`, the site built to `site/`). `README.md` is a short entry point that links to the site.

### Key Rules (summary)

- **When a source code change affects behaviour** (an option, a column, a default, a file), the nearest `AGENTS.md`,
  `README.md` when it is affected, and the corresponding documentation page(s) **must be updated in the same change**.
- **Documentation language is informal but impersonal**, for a junior in computer science and in finance: plain words,
  contractions allowed, concepts explained where they first matter, never "you" (`docs/AGENTS.md`, "Language & Tone").
  `CONTRIBUTING.md` is impersonal without contractions. The `AGENTS.md` files keep a terse working register.
- **Do not restructure, reorder, or reorganise documentation** unless the user explicitly requests it.
- **One fact, one place; cite the code** (file and function). Indexes go stale; the code wins.

## Test Guidelines

### General

- **Tests are largely agent-written** — keep modifications consistent with the existing style.
- **Do not weaken, delete, or skip any test** without explicit direction from the user.
- **Tests mirror the source:** one test file per file under test, named after it (`RoutingTests.ahk` for
  `Routing.ahk`), in `tests/Lib/`; the runners (`RunCoreTests.ahk`, `RunUITests.ahk`) in `tests/`. A helper used by one test file stays in it; one shared by several goes in
  `tests/Lib/Assert.ahk`.
- When adding a new source feature, option or field, add tests verifying its behaviour and defaults, with
  hand-computed expected values where possible.
- **Every bug gets a regression test that fails without its fix.** Verify that by undoing the fix temporarily.
- **External programs and sites are not called** by the tests themselves. The unit tests (`RunCoreTests.ahk`) need
  only `Match.dll`, built from `src/Lib/Match.c`. The screen reader's tests (`RunScreenReaderGamepadTests.ahk`, `RunScreenReaderKeyboardTests.ahk`) need the four DLLs, and the item list and icons, as they compare the
  item pictures with them (a user decision): locally the ones the app built, on CI `content-tests.yml` builds them first, beside the C lint, with
  `Build-Content.ahk auto` (PoE2DB's page, RePoE's icons), on every push and pull request; no logins or keys. **Any
  other test that queries an outside API goes with the UI tests** (GGG's league list): on CI they run only on `main`
  and release tags (`ui-tests.yml`).
- Run the tests (unit and UI), then the full check, before reporting work as done or committing; report failures as
  they are.
- `Routing.ahk` is unit-tested, `Core.ahk`'s name matching, and `Screen/`'s recognition on saved screenshots
  (`tests/fixtures/exchange/gamepad/` and `keyboard/`, no metadata); the other files need a window, the screen, files or the network. The UI suite
  (`tests/RunUITests.ahk`, locally and in `ui-tests.yml`) runs the real app from a copy and drives its windows. Parsing in
  `Build-Content.ahk` could be tested against saved pages once its functions move to an includable file.

### Package-Specific Notes

- **`tests/`** — `RoutingTests.ahk` is the safety net for `Routing.ahk`. Always run it before and after a change there;
  likewise `CoreTests.ahk` for the name matching and `ScreenReaderGamepadTests.ahk` and
  `ScreenReaderKeyboardTests.ahk` for the reader.
  `UITests.ahk` (through `RunUITests.ahk`) is the one for the start-up, the `.ini` and the windows, on Windows only, and
  runs before every commit.

## Software Requirements

| Requirement | Version |
|---|---|
| **Windows** | 10 or later (to run the app and the AutoHotkey tests) |
| **AutoHotkey** | v2, 64-bit (`AutoHotkey64.exe`: the four DLLs are x64); CI uses the latest v2 release |
| **MSVC** | Visual Studio 2022 or its Build Tools, "Desktop development with C++" (to build the four DLLs; GitHub's runners have it) |
| **Python** | 3.12 or later, pip 25.1 or later (docs and linters only) |
| **Graphviz** | the `dot` program, for the diagrams |

### Dependencies

The app has none beyond AutoHotkey. The Python tools are pinned in `pyproject.toml` as dependency groups:
`pip install --group docs` (mkdocs, mkdocs-material, graphviz), `pip install --group lint` (ruff, deadcode,
pyrefly, pylint) and, on Windows, `pip install --group c-lint` (clang-tidy).

## How to Build & Run

### Virtual Environment

> **Directive:** Before executing **any** Python command (`pip install`, `python`, `mkdocs`, etc.), scan the repository
> root for an existing virtual environment (`venv/`, `.venv/`, `env/`). If one exists, activate it first. If none
> exists, create and activate one before proceeding.

```bash
# Scan for an existing venv at the repository root (venv/, .venv/, env/); Scripts/ is Windows (Git Bash)
VENV_DIR=""
for d in venv .venv env; do
  for a in bin/activate Scripts/activate; do
    if [ -z "$VENV_DIR" ] && [ -f "$d/$a" ]; then VENV_DIR="$d"; ACT="$d/$a"; fi
  done
done
PY=python3; python3 -c '' 2>/dev/null || PY=python            # Windows often has no python3
if [ -z "$VENV_DIR" ]; then $PY -m venv venv && ACT=venv/bin/activate && [ -f "$ACT" ] || ACT=venv/Scripts/activate; fi
source "$ACT"
```

### Build the project

AutoHotkey runs the scripts as they are. The loops that took the time are C, each file built once into a DLL beside
its source: the item-name matching (`src/Lib/Match.c` → `Match.dll`; the app doesn't start without it) and the screen
reader's pixel loops, letters and digits (`src/Lib/Screen/Pixels.c`, `Names.c`, `Numbers.c` → `Pixels.dll`,
`Names.dll`, `Numbers.dll`; the screen reader is off without any of them). Without them the test runners exit 2
(`RunCoreTests.ahk` needs `Match.dll`, the other two all four):

```bat
Build-DLLs.cmd
```

Check that every script loads (Windows):

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate src\PoE2-CX-Optimizer.ahk
```

### Run the tool

Copy `src/` to a folder of its own and start `PoE2-CX-Optimizer.ahk` there (double-click, or):

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" PoE2-CX-Optimizer.ahk
```

### Run all tests

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunCoreTests.ahk | more
```

The screen reader's tests, one runner a layout (the controller's 45 s, the keyboard's 18 s; they need the item list
and icons and the DLLs, exit code 2 without them; CI runs the two side by side):

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenReaderGamepadTests.ahk | more
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenReaderKeyboardTests.ahk | more
```

The UI tests (about 1.5 minutes; windows appear, so leave mouse and keyboard alone; required before every commit, and run
by `ui-tests.yml` on `main` and release tags):

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUITests.ahk | more
```

### Measure the coverage

The share of functions (AutoHotkey and C) the tests run, on Windows with MSVC (about 2 minutes; the UI tests' windows
appear; `--skip-ui` leaves them out). It instruments a copy (`build/coverage/tree/`), never `src/`; see
`tests/AGENTS.md` ("Coverage"):

```bash
python tests/coverage/measure_coverage.py
```

### Run a single test

The runner has no filter: comment out the other entries of the suite's list (`RoutingTests`, `CoreTests` or
`ScreenReaderGamepadTests`, `ScreenReaderKeyboardTests`) and the other suites in the runner's `Map` (`tests/RunCoreTests.ahk`, `tests/RunScreenReaderGamepadTests.ahk`, `tests/RunScreenReaderKeyboardTests.ahk`) for the run, and restore them after.

### Lint

```bash
pip install --group lint
ruff check && deadcode . && pyrefly check && pylint .
```

The C linter, on Windows with Visual Studio's C++ build tools:

```bat
pip install --group c-lint
python lint/clang_tidy.py
```

### Run the full check

```bash
pip install --group docs --group lint
ruff check && deadcode . && pyrefly check && pylint . && python docs/diagrams/generate_all.py && mkdocs build --strict
```

then, on Windows, the C linter (`python lint/clang_tidy.py`), the load check and the three test runners above. CI (`.github/workflows/ci.yml`) runs **C lint and the item list and icons side by side, then Core
tests and Screen tests side by side, then UI tests, then the two builds side by side** (with and without screen capture), each stage only after the ones before
passed. C lint (`c-lint.yml`, every push and pull request, Windows, first): clang-tidy on the C files. Item list and icons
(`content-tests.yml`, beside it): built with `Build-Content.ahk auto`, cached for the week, kept as the run's `content` artifact. Core tests
(`core-tests.yml`, after C lint, Windows): the load checks and the Routing and Core tests.
Screen tests (`screen-tests.yml`, the same, at the same time, also after the item list and icons): the screen reader's tests, the two layouts side by side (a matrix:
`RunScreenReaderGamepadTests.ahk`, `RunScreenReaderKeyboardTests.ahk`). Robustness report (`robustness-tests.yml`,
every push and pull request, after the item list and icons, beside everything; nothing waits for it):
`RunScreenReaderRobustnessTests.ahk`, its table in the run's summary; it passes whenever the suite ran. UI tests
(`ui-tests.yml`, `main` and `v*` tags only): takes that artifact, runs the UI tests. Builds (`build.yml` and `build-no-screen-capture.yml`, side by side): see below; on
pull requests they follow the two test stages directly. In parallel and
independent of it, `docs.yml` (every push and pull request, Linux) runs the Python linters, the diagrams and the strict
site build, and publishes the site from `main`: a docs problem fails that workflow, never the app's pipeline. Coverage
(`coverage.yml`, `main` and `v*` tags, beside the UI tests, nothing waits for it): `measure_coverage.py`, its table in the
run's summary, the report as the `coverage-report` artifact; on a push to `main`, `ci.yml`'s `coverage-badge` job
draws `coverage.svg` and force-pushes it to the orphan `badges` branch, which README.md's badge shows. Also
on its own, `codeql.yml` (every push and pull request, and weekly): CodeQL's code scanning of the C (built with
`Build-DLLs.cmd` on Windows), the Python and the workflows, its alerts in the Security tab (AutoHotkey isn't among
CodeQL's languages).

### Compile to .exe

`Build-EXE.cmd` compiles a package, locally and on CI alike: the app and `Build-Content.ahk` (and `Build-KeyNames.ahk`
with screen capture) with Ahk2Exe, the DLLs (`Build-DLLs.cmd`) and the package's other files, into a folder to run it
from. With screen capture: `PoE2-CX-Optimizer.exe` and the four DLLs; `no-screen-capture`:
`PoE2-CX-Optimizer-no-screen-capture.exe`, compiled from a copy of `src` without `Lib\Screen` (`src` itself untouched),
and `Match.dll` alone (none of the reader's DLLs, which it checks). It writes only those files, so the folder the app
runs from, data and all, can be rebuilt in place (with the app closed: it says so when the exe is in use). AutoHotkey
and Ahk2Exe come from `AHK_DIR` (`AutoHotkey64.exe`, `Compiler\Ahk2Exe.exe`) when set, else from the installer's
folders. Two workflows run it side by side, as the last stage of `ci.yml` (on pushes to `main`, pull requests and `v*`
tags, after the tests, and on `main` and tags after the UI tests), on the latest AutoHotkey v2 and Ahk2Exe releases:
`.github/workflows/build.yml` the `PoE2-CX-Optimizer` artifact, `build-no-screen-capture.yml` the
`PoE2-CX-Optimizer-no-screen-capture` one. A `v*` tag also attaches each folder as a release zip (to the release made on
GitHub, or a new one; whichever workflow comes second attaches to the release the first made). Locally, on Windows, with
AutoHotkey v2 and its compiler installed, and MSVC:

```bat
Build-EXE.cmd                        :: build\PoE2-CX-Optimizer
Build-EXE.cmd no-screen-capture      :: build\PoE2-CX-Optimizer-no-screen-capture
Build-EXE.cmd no-screen-capture D:\PoE2    :: or any folder
```

Compiled, `A_ScriptDir` is the exe's folder and `A_AhkPath` may be empty: code that starts another script checks
`A_IsCompiled` (see `RequireContent`).

---

## Hierarchical AGENTS.md Structure

```
poe2-currency-exchange-optimizer/
├── AGENTS.md                         ← THIS FILE (repo-level)
├── README.md                         ← Short entry point, links to the docs site
├── CONTRIBUTING.md                   ← Roles, trunk-based workflow, repository layout, outside sources, build, docs, CI
├── .gitattributes                    ← LF line endings everywhere
├── pyproject.toml                    ← Python tool pins and settings (docs and lint groups)
├── mkdocs.yml                        ← Documentation site config (docs_dir: docs)
├── Build-DLLs.cmd                    ← Builds the four DLLs from their C files (MSVC): Match, and Screen's Pixels, Names, Numbers
├── Build-EXE.cmd                     ← Compiles a package (Ahk2Exe): with screen capture, or no-screen-capture; CI's builds run it
├── .clang-tidy                       ← The C linter's checks (clang-tidy), run by lint/clang_tidy.py
├── .github/workflows/ci.yml          ← The pipeline: triggers and order, C lint + content -> Core + Screen tests -> UI tests -> the two builds
├── .github/workflows/c-lint.yml      ← Stage 1: clang-tidy on the C files (Windows); every test job waits for it
├── .github/workflows/content-tests.yml ← Stage 1, beside it: item list and icons (cached for the week), the content artifact
├── .github/workflows/core-tests.yml       ← Stage 2: load checks, Routing and Core tests (Windows)
├── .github/workflows/screen-tests.yml ← Stage 2, beside it: the screen reader's tests, two layouts side by side
├── .github/workflows/robustness-tests.yml ← Beside everything, after content: the reader's robustness report; holds nothing up
├── .github/workflows/ui-tests.yml    ← Stage 3: UI tests with content-tests.yml's artifact; main and v* tags only
├── .github/workflows/build.yml       ← Stage 4: compile the package with screen capture; its release zip on v* tags
├── .github/workflows/build-no-screen-capture.yml ← Stage 4, beside it: the package without Lib/Screen or its DLLs
├── .github/workflows/docs.yml        ← In parallel: Python linters and strict site build on every push and PR; publishes (main)
├── .github/workflows/codeql.yml      ← In parallel: CodeQL code scanning of the C, Python and workflows; also weekly
├── .github/workflows/coverage.yml    ← Beside the UI tests (main, v* tags): function coverage; ci.yml's coverage-badge job
├── .github/scripts/                  ← coverage_badge.py (the README's badge), coverage_summary.py (the run's table)
├── lint/
│   ├── AGENTS.md                     ← Linting & static analysis guidelines
│   └── clang_tidy.py                 ← Runs clang-tidy on the C files in Visual Studio's environment
├── docs/
│   └── AGENTS.md                     ← Documentation guidelines
├── tests/
│   ├── AGENTS.md                     ← The runners, test rules, running the tests, the coverage
│   ├── coverage/measure_coverage.py  ← Function coverage of the AutoHotkey and C code, on an instrumented copy
│   └── Lib/
│       └── AGENTS.md                 ← The test files: Routing, Core, ScreenReader, UI, and the test kit
└── src/
    ├── AGENTS.md                     ← The app folder: main script, settings, saved data
    ├── Lib/
    │   ├── AGENTS.md                 ← The app's code, file by file
    │   ├── UI/
    │   │   └── AGENTS.md             ← The windows, one file each
    │   └── Screen/
    │       └── AGENTS.md             ← The optional screen reader
    └── Content/
        └── AGENTS.md                 ← Build-Content.ahk and the item list
```

## Not Tested

Run on Windows: the load check, the core tests (34 passed), the screen tests (2041 passed, 1 failed: `Test_Names`, 27 sides, `issues/letters-30-december.md`) and the UI suite (21 passed; see
`tests/Lib/AGENTS.md` for what it covers); `Build-Content.ahk` had built the item list and icons (728 each). The user's
screenshots show that the icons, paging, sorting and loops work. No confirmation yet for:

1. The fix for the error when paging quickly through Edit Rates.
2. The Stop button during the history download.
3. Tickboxes at the right of Edit Rates: a click on a row's box, on the rest of the cell, and on the header box.
4. Space, Ctrl+A and multiple selection in both tables.
5. The Trades column with icons, and Gold per trade.
6. The dark Create Rate window, especially the background of the two item fields.
7. The first-start download (rename `src\Content\Icon` or `src\Content\Items.jsonl` for a moment to test it).
8. The main window's layout.
9. Hide API rates, and the search filter menu.
10. The new-league check: set `[Content] League` in the `.ini` to an old name, then start the app. Also try it offline. Since then:
    the prompt also starts `Build-KeyNames` after a successful update, and writes `[Content] LeagueSeen`, which keeps
    the reader's name drawings off while `Items.jsonl` is older (`ItemsBehindLeague`; tested on a saved picture with a
    temporary `.ini`, the prompt itself not run).
11. `Build-Content.ahk`'s other modes: `league`, and a run by hand that asks before replacing `Items.jsonl`.
12. The order in `ci.yml` (stages as reusable workflows) on GitHub, and the UI tests on the runner, whose `TEMP` is an
    8.3 short path (`LongPath` in `UITests.ahk`, checked locally with a short `TEMP`).
13. The two build workflows (`build.yml`, `build-no-screen-capture.yml`, side by side) and the compiled exes: the
    Ahk2Exe command line, each package's DLLs (`Match.dll` alone without screen capture), the first-start download
    through `Build-Content.exe`, and a release from a `v*` tag, both zips attached (the two release jobs may race to
    create it: the loser attaches to it).
14. The Pages workflow (`docs.yml`) and the published site; the CodeQL workflow (`codeql.yml`) and its first results;
    the coverage workflow (`coverage.yml`) on the runner, the `coverage-badge` job's push to `badges` and the badge in
    README.md (locally: 248 of 344 functions run, 72.1 %).
15. The keyboard-and-mouse layout in the game: tested on 433 screenshots, not yet with F6 (the layout detection on a live
    window, the hover popup, the first read's 1.2 s to build the icon grids (later sessions load `Grids.bin` in 4 ms), the New item window offering a group).
16. The item pictures in the controller layout with F6, and Calibrate in the game, in either layout: the layout
    question, the 7 controller boxes, and the keyboard layout's countdown, the picture to draw on and its 6 boxes (the
    label's fitting is tested on 433 saved pictures, the rest only read); Show boxes with both layouts in blue and
    yellow.
17. The controller layout's "No Stock" pairs stored as no trades in the game (the recognition is tested on 459 saved
    pictures, the storing path of `DoRead` only read).
18. `StoreRead`'s `oneSide` (the keyboard layout keeps the saved reverse rate): no test, since `StoreRead` calls the
    window and the stand-ins of `CoreTests.ahk` throw; read in the code only.
19. Whole names in the keyboard-and-mouse layout with F6 in the game (`NameByDrawing`, `KeyboardNames.png`): every named
    side of the 433 saved pictures is named by it or before it, none wrongly. F6 in the game works (the user, with the
    script version, the drawings anti-aliased by hand); not yet the compiled package's copy of `KeyboardNames.png` and `KeyboardNames.txt` in its `Content` folder. At 1600x900 it fails: see Known Limits.
20. `Build-KeyNames.exe` from CI's build: the script draws both committed pairs byte for byte (`GamepadNames` checked
    against the saved controller pictures, `Test_PadDrawings`); the exe hasn't been
    compiled and run since, nor the artifact CI builds. Its page link (Yes)
    opens the browser, not done by the tests; nor a Windows older than 10 1703 (`IDWriteFactory5`).

## Known Limits

- The keyboard-and-mouse layout isn't read at 1600x900 (one screenshot): the layout check fails, and the names are
  weak or asked, because the game's text at that size isn't 1080p text scaled down. Parked until more 900p screenshots
  exist: `issues/keyboard-layout-900p.md`.
- Items newer than `src/Content/KeyboardNames.png` are read by their letters in the keyboard-and-mouse layout, and may be
  asked about once, until `Content/Build-KeyNames.ahk` draws them again (it asks for the free Fontin download; the
  new-league prompt starts it after the item list). While `Items.jsonl` is older than the league (the update declined
  or failed), no name is taken from the drawings at all (`ItemsBehindLeague`): the letters read every name of that
  layout.
- Without internet at the first start, the app can't open, because the item list and icons are mandatory.
- Without `Lib/Match.dll` (beside the exe when compiled) the app doesn't start (a user decision): run from a copy of
  `src/`, it needs `Build-DLLs.cmd` and MSVC once. Under 32-bit AutoHotkey the 64-bit DLL can't load, and the
  message says it is missing.
- `[Options] SearchIn` and other remembered choices are written by the app; there is no settings window (`[Settings]` is edited in Notepad).
- Twice, the window code (`Lib/UI/`) turned out to contain a small change that Claude had not knowingly made (button
  order and pending edits in Edit Rates; the split Group filter). Both were reviewed and kept. The cause is unknown.

## Ideas Offered, Not Requested

- Dark theme for the window that asks for an unclear item name (`AskName`).
- Price chart from the stored history.
- Turning the Buy : sell column of normal routes around, to match the Trades column.
