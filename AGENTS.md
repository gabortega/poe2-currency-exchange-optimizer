# AGENTS.md — PoE2 Currency Exchange Optimizer

## Repository Overview

**PoE2 Currency Exchange Optimizer** — a Windows tool in **AutoHotkey v2** for the Path of Exile 2 Currency Exchange.
It collects exchange rates (read from the screen with F6, typed in, or fetched hourly from GGG's public exchange API),
compares the direct trade with routes through up to two other items, and finds loops that end with more than they
started with. The entry point is `src/PoE2-CX-Optimizer.ahk` (settings, globals, start-up order); state is saved in
`PoE2-CX-Optimizer.ini` and a few text and CSV files next to it. The user documentation is a MkDocs Material site
(`docs/`); the only Python is its diagram scripts.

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
  `LoadItems`, `RequireContent`, the window, the saved rates, the hotkeys, then, the window greyed out until
  both are done, the reader's icon grids and a first `FetchRates`).
- **`src/Lib/`** — `Core.ahk` (rates in and out, saving), `Routing.ahk` (route logic), `UI/` (one file per window),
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
| Change the item list or icon download | `src/Content/AGENTS.md` |
| Change a setting, a saved file or start-up | `src/AGENTS.md` |
| Add or fix a test | `tests/AGENTS.md` (runners, rules), `tests/Lib/AGENTS.md` (the test files) |
| Change the docs site or a diagram | `docs/AGENTS.md` |
| Change CI or the .exe build | `.github/workflows/ci.yml` (order and triggers), `core-tests.yml`, `screen-tests.yml`, `ui-tests.yml`, `build.yml`; "How to Build & Run" ("Compile to .exe") |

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
  also the recommendation, which the window no longer shows). **Exercise extra caution** before making any changes — verify thoroughly against the test suite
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
  global `Reader`.
- **`src/Content/`** — `Build-Content.ahk` is a separate program the app runs with `RunWait`; its modes and exit codes
  are a contract with `RequireContent` in `src/Lib/Icons.ahk`.

## Code Style

- **AutoHotkey v2** follows the style of the existing files; there is no formatter or linter for AutoHotkey v2 (see
  `lint/AGENTS.md`). The load check (`/validate`) and the unit tests run in CI.
- **Python** (the diagram scripts only) follows PEP 8 at 120 columns, enforced by ruff (`pyproject.toml`).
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
  `API`). Dated files keep the date (`2026-12-28.csv`); `src/`, `tests/` and the repository's own files (`AGENTS.md`,
  `docs/`, `.github/`) keep their names.
- **AutoHotkey specifics:** 4-space indentation; `global` declarations at file top for shared state; `try` around file
  and network calls whose failure must not stop the app; `Critical` in functions that fill or loop over a table.

## Linting & Static Analysis

See **`lint/AGENTS.md`** for the tools, their settings and the commands.

- **AutoHotkey:** no linter exists for v2; `/validate` (every script loads, CI) and the unit tests stand in for it.
- **Python:** ruff, deadcode, pylint (duplicates only) and Pyrefly, pinned in `pyproject.toml`, run in CI.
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
   `mkdocs build --strict`.

## Generated Artifacts

| Generated file(s) | Produced by | From |
|---|---|---|
| `src/Content/Items.jsonl` (git-ignored) | `src/Content/Build-Content.ahk` | PoE2DB's Currency Exchange page, RePoE's `base_items.min.json` |
| `src/Content/Icon/*.png` (git-ignored) | `src/Content/Build-Content.ahk` | RePoE's item art |
| `docs/assets/diagrams/*.gv.png` (committed) | `python docs/diagrams/generate_all.py` | `docs/diagrams/*.py` |
| `site/` (git-ignored; published on GitHub Pages by `.github/workflows/docs.yml`) | `mkdocs build` | `mkdocs.yml`, `docs/` |
| `PoE2-CX-Optimizer.exe`, `PoE2-CX-Optimizer-no-screen-capture.exe`, `Content/Build-Content.exe` (CI artifact, release zip) | `.github/workflows/build.yml` (Ahk2Exe) | `src/PoE2-CX-Optimizer.ahk` with `src/Lib/` (without `Screen/` for the second), `src/Content/Build-Content.ahk` |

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
  nothing. The screen reader's tests (`RunScreenTests.ahk`) need the item list and icons, as they compare the item
  pictures with them (a user decision): locally the ones the app built, on CI `screen-tests.yml` builds them first with
  `Build-Content.ahk auto` (PoE2DB's page, RePoE's icons), on every push and pull request; no logins or keys. **Any
  other test that queries an outside API goes with the UI tests** (GGG's league list): on CI they run only on `main`
  and release tags (`ui-tests.yml`).
- Run the tests (unit and UI), then the full check, before reporting work as done or committing; report failures as
  they are.
- `Routing.ahk` is unit-tested, `Core.ahk`'s name matching, and `Screen/`'s recognition on saved screenshots
  (`tests/fixtures/exchange/gamepad/`, no metadata); the other files need a window, the screen, files or the network. The UI suite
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
| **AutoHotkey** | v2 (CI uses the latest v2 release) |
| **Python** | 3.12 or later, pip 25.1 or later (docs and lint only) |
| **Graphviz** | the `dot` program, for the diagrams |

### Dependencies

The app has none beyond AutoHotkey. The Python tools are pinned in `pyproject.toml` as dependency groups:
`pip install --group docs` (mkdocs, mkdocs-material, graphviz) and `pip install --group lint` (ruff, deadcode,
pyrefly, pylint).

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

Nothing to build: AutoHotkey runs the scripts as they are. Check that every script loads (Windows):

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

The screen reader's tests (about 7 minutes, most of it the item pictures against the 728 icons; they need the item list
and icons, exit code 2 without them):

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenTests.ahk | more
```

The UI tests (about 1.5 minutes; windows appear, so leave mouse and keyboard alone; required before every commit, and run
by `ui-tests.yml` on `main` and release tags):

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUITests.ahk | more
```

### Run a single test

The runner has no filter: comment out the other entries of the suite's list (`RoutingTests`, `CoreTests` or
`ScreenReaderGamepadTests`, `ScreenReaderKeyboardTests`) and the other suites in the runner's `Map` (`tests/RunCoreTests.ahk`, `tests/RunScreenTests.ahk`) for the run, and restore them after.

### Lint

```bash
pip install --group lint
ruff check && deadcode . && pyrefly check && pylint .
```

### Run the full check

```bash
pip install --group docs --group lint
ruff check && deadcode . && pyrefly check && pylint . && python docs/diagrams/generate_all.py && mkdocs build --strict
```

then, on Windows, the load check and the three test runners above. CI (`.github/workflows/ci.yml`) runs **Core
tests and Screen tests side by side, then UI tests, then Compile and publish .exe**, each stage only after the ones before
passed. Core tests (`core-tests.yml`, every push and pull request, Windows): the load checks and the Routing and Core tests.
Screen tests (`screen-tests.yml`, the same, at the same time): the item list and icons (built with
`Build-Content.ahk auto`, cached for the week, kept as the run's `content` artifact) and the screen reader's tests. UI tests
(`ui-tests.yml`, `main` and `v*` tags only): takes that artifact, runs the UI tests. Build (`build.yml`): see below; on
pull requests it follows the two test stages directly. In parallel and
independent of it, `docs.yml` (every push and pull request, Linux) runs the Python linters, the diagrams and the strict
site build, and publishes the site from `main`: a docs problem fails that workflow, never the app's pipeline.

### Compile to .exe

`.github/workflows/build.yml` compiles both scripts (the app and `Build-Content.ahk`) with Ahk2Exe (latest release of `AutoHotkey/Ahk2Exe`, on the
latest AutoHotkey v2 as base) on pushes to `main`, pull requests and `v*` tags, as the last stage of `ci.yml` (after
the tests, and on `main` and tags after the UI tests), and uploads the folder as the
`PoE2-CX-Optimizer` artifact, with a second app exe built without `Screen/`
(`PoE2-CX-Optimizer-no-screen-capture.exe`, same folder and data files); a `v*` tag also attaches the folder as a
release zip (to the release made on GitHub, or a new one). Locally, on Windows, with Ahk2Exe
installed:

```bat
"C:\Program Files\AutoHotkey\Compiler\Ahk2Exe.exe" /in src\PoE2-CX-Optimizer.ahk /out PoE2-CX-Optimizer.exe /base "C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /icon src\Content\App.ico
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
├── .github/workflows/ci.yml          ← The pipeline: triggers and order, Core tests + Screen tests -> UI tests -> Build
├── .github/workflows/core-tests.yml       ← Stage 1: load checks, Routing and Core tests (Windows)
├── .github/workflows/screen-tests.yml ← Stage 1, beside it: item list and icons, the screen reader's tests
├── .github/workflows/ui-tests.yml    ← Stage 2: UI tests with the screen tests' content artifact; main and v* tags only
├── .github/workflows/build.yml       ← Stage 3: compile to .exe with Ahk2Exe; release zip on v* tags
├── .github/workflows/docs.yml        ← In parallel: Python linters and strict site build on every push and PR; publishes (main)
├── lint/
│   └── AGENTS.md                     ← Linting & static analysis guidelines
├── docs/
│   └── AGENTS.md                     ← Documentation guidelines
├── tests/
│   ├── AGENTS.md                     ← The runners, test rules, running the tests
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

Run on Windows: the load check, the core tests (33 passed), the screen tests (1262 passed) and the UI suite (12 passed; see
`tests/Lib/AGENTS.md` for what it covers); `Build-Content.ahk` had built the item list and icons (728 each). The user's
screenshots show that the icons, paging, sorting and loops work. No confirmation yet for:

1. The fix for the error when paging quickly through Edit Rates.
2. The Stop button during the history download.
3. Tickboxes at the right of Edit Rates: a click on a row's box, on the rest of the cell, and on the header box.
4. Space, Ctrl+A and multiple selection in both tables.
5. The Trades column with icons, and Gold per trade.
6. The dark Create Rate window, especially the background of the two item fields.
7. The first-start download (rename `src\Content\Icon` or `src\Content\Items.jsonl` for a moment to test it).
8. The layout after the Available and Competing lines were removed.
9. Hide API rates, and the search filter menu.
10. The new-league check: set `[Content] League` in the `.ini` to an old name, then start the app. Also try it offline.
11. `Build-Content.ahk`'s other modes: `league`, and a run by hand that asks before replacing `Items.jsonl`.
12. The order in `ci.yml` (stages as reusable workflows) on GitHub. The UI tests have run there once, as their own
    workflow: content built, 9 of 10 passed; the restart test's failure (an 8.3 short `TEMP`) is fixed and checked
    locally, not yet on the runner.
13. The build workflow and the compiled exe: the Ahk2Exe command line, the first-start download through
    `Build-Content.exe`, and a release from a `v*` tag.
14. The Pages workflow (`docs.yml`) and the published site.
15. The keyboard-and-mouse layout in the game: tested on 367 screenshots, not yet with F6 (the layout detection on a live
    window, the hover popup, the first read's 1.2 s to build the icon grids (later sessions load `Grids.bin` in 4 ms), the New item window offering a group).
16. The item pictures in the controller layout with F6, and Calibrate with 7 boxes (amount and gold no longer asked).
17. `StoreRead`'s `oneSide` (the keyboard layout keeps the saved reverse rate): no test, since `StoreRead` calls the
    window and the stand-ins of `CoreTests.ahk` throw; read in the code only.

## Known Limits

- Without internet at the first start, the app can't open, because the item list and icons are mandatory.
- `[Options] SearchIn` and other remembered choices are written by the app; there is no settings window (`[Settings]` is edited in Notepad).
- Twice, `UI.ahk` (now split into `Lib/UI/`) turned out to contain a small change that Claude had not knowingly made (button order and pending
  edits in Edit Rates; the split Group filter). Both were reviewed and kept. The cause is unknown.

## Ideas Offered, Not Requested

- Dark theme for the window that asks for an unclear item name (`AskName`).
- Price chart from the stored history.
- Turning the Buy : sell column of normal routes around, to match the Trades column.
