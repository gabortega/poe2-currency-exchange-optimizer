# Contributing to PoE2 Currency Exchange Optimizer

How to contribute, who does what, and how the repository is maintained: the trunk-based workflow, the repository
layout, the outside sources the tool depends on, what the build does beyond the commands in `AGENTS.md` ("How to Build
& Run"), the documentation, and CI. Using the tool does not require this file: the starting points are `README.md` and
the [documentation site](https://gabortega.github.io/poe2-currency-exchange-optimizer/).

## Roles and responsibilities

The PoE2 Currency Exchange Optimizer is built by people working with AI assistants, and most of its code, tests and
documentation are agent-written. The two have different roles. The person decides, approves and answers for the
repository; the assistant does the work it is asked to, within the rules in `AGENTS.md`, and reports what it found.

> **Each contributor is responsible for everything their assistant produces.** Every contribution (a code change, a
> test, documentation, a screenshot, an issue report, a pull request, a review comment) is the contributor's own work,
> whoever or whatever wrote it. "The AI did it", "the assistant wrote that" or "it was the AI's fault" is never accepted
> as an explanation or an excuse, for a bug, a wrong number, a broken build, a security problem or a misleading report.
> Before anything is submitted, the contributor reads it, understands it, runs it and stands behind it, as for code
> typed by hand. A change that the contributor cannot explain, or a reviewer's question about it that the contributor
> cannot answer, means it is not ready to submit.

In practice, as in any open-source project, the contributor answers for:

- **Code changes:** what the change does, that it was tested (the unit tests, the UI tests and the load check, then the
  full check in `AGENTS.md`, "Run the full check"), and that it stays within what was meant; reverting or fixing it if
  it breaks something. CI runs the UI tests only once a change is on `main`, so they run locally before every commit;
  an AI assistant runs them before committing and reminds its user to.
- **Issue reports:** that the problem is real and reproduced, with the rates, the screenshot or the GGG answer that
  shows it; an assistant's draft is checked, not forwarded unread.
- **Pull requests:** their description, their scope, and every line in them; answering review comments in person.
- **Numbers:** that a route, a gain, a stock or a gold figure stated anywhere comes from running the code
  (`tests/Lib/RoutingTests.ahk` holds the verified ones), not from arithmetic alone.
- **What the assistant was allowed to do:** the permissions it was given, the commands it ran, and anything it sent
  outside the machine.

| Area | The person | The AI assistant |
|---|---|---|
| Goals | Decides what to build and which trade-offs to accept | Follows the request; asks when a decision is the person's to make; states trade-offs |
| Numbers and claims | Judges results and reviews reports | Takes every number from a run of the code or from the outside source (PoE2DB, RePoE, GGG's API), never from memory; traces anything unexpected to the source and cites it (`AGENTS.md`, Core Principles); never fits a test to a result |
| Code flaws | Reviews the reports, decides what gets fixed and in what order | Records each flaw it spots once (`issues/`) and goes back to the task; confirms a reported bug by running the code before changing it; fixes it with a regression test that fails without the fix |
| Commits, pushes, pull requests | Asks for commits and pushes, opens and merges pull requests | Commits or pushes only when asked; never commits secrets, build output, `venv/` or the app's data files |
| Scope | Asks for features and refactors | Keeps changes minimal and in scope, one file where possible; does not refactor, reorganise or add features nobody asked for |
| Shared resources | Decides when the tool may contact GGG, PoE2DB or RePoE | Never sends input to the game; reads the screen only on **F6**; keeps every request to GGG behind `HttpGet`, with its pauses and rate limits |
| Secrets and accounts | Holds the logins and tokens, decides the repository's visibility | Uses what the environment gives it; never echoes, stores or commits a secret, and never sends the person's details to an outside service |
| What CI cannot show | Checks on Windows, with the game open, what CI cannot: screen reading, calibration, how the windows look | Says when something can only be checked with the game, instead of claiming it works |

When the two disagree, the person decides; the assistant says what the code, the tests and the source show. Either way
the result is the person's.

## Contributing: the trunk-based workflow

The repository uses trunk-based development: `main` is the trunk and its only long-lived branch. Every change reaches
it in small steps, and `main` is kept releasable at all times.

1. Start from an up-to-date `main` (`git pull --rebase`).
2. Make one small, complete change: code with its test, and the documentation it affects ("Documentation" below). A
   larger piece of work is split into steps that each leave `main` working.
3. Run the unit tests, the UI tests and the load check, then the full check (`AGENTS.md`, "Run the full check").
4. Commit to `main` and push, or, for a change that needs review, push a short-lived branch and open a pull request
   into `main`. Such a branch lives for a day or two at most, is rebased on `main` before it is merged, and is deleted
   after.
5. CI checks every push and pull request. A red `main` is fixed or reverted at once, before any other change lands.

Unfinished work is never kept on a branch for long: it lands on `main` in pieces that are complete in themselves.

`ci.yml` runs its stages in order, each only when the ones before it passed: **C lint and the item list and icons side
by side, then Core tests and Screen tests side by side, then UI tests, then the two builds side by side**, with the
coverage beside the UI tests. `docs.yml` and `codeql.yml` run beside it, on their own.

| Stage (workflow) | Runs on |
|---|---|
| C lint (`c-lint.yml`) | every push and pull request, and by hand, first: clang-tidy on the C files (`python lint/clang_tidy.py`), on Windows. Every test job waits for it |
| Item list and icons (`content-tests.yml`) | the same, at the same time; builds the item list and icons (PoE2DB, RePoE) with `Build-Content.ahk auto`, or takes that week's from the cache, and hands them on as the run's `content` artifact. The screen tests, the UI tests and the coverage wait for it |
| Core tests (`core-tests.yml`) | after C lint; the load checks, then the DLLs (`Build-DLLs.cmd`) and the Routing and Core tests, on Windows |
| Screen tests (`screen-tests.yml`) | the same, at the same time; the DLLs and the screen reader's tests in two jobs side by side (one layout each), with the item list and icons of the `content` artifact |
| Robustness report (`robustness-tests.yml`) | every push and pull request, once the item list and icons are ready, beside everything; nothing waits for it. The screen reader with shifted or covered names (`tests/RunScreenReaderRobustnessTests.ahk`), as a table in the run's summary; it passes whenever the suite ran |
| UI tests (`ui-tests.yml`) | after both test stages, on pushes to `main` (a merged pull request is one) and `v*` tags only; takes the item list and icons (the run's `content` artifact), then runs the UI tests. Never on other branches or open pull requests: the app asks GGG for the league list |
| Coverage (`coverage.yml`) | beside the UI tests, where they run (`main`, `v*` tags); measures the share of functions the tests run (`tests/coverage/measure_coverage.py`), puts its table in the run's summary and keeps the report as the `coverage-report` artifact. Nothing waits for it. On a push to `main`, the `coverage-badge` job then draws the README's badge and pushes it to the `badges` branch |
| Compile and publish .exe (`build.yml` and `build-no-screen-capture.yml`, side by side) | after the UI tests on `main` and `v*` tags, after the two test stages on pull requests and runs by hand; each compiles one package and uploads it as an artifact, `PoE2-CX-Optimizer` and `PoE2-CX-Optimizer-no-screen-capture`. A `v*` tag also attaches each zip to the release of that name, creating it when it does not exist |
| Docs (`docs.yml`, its own workflow) | every push and pull request, and by hand; the Python linters, the diagrams and a strict build of the site, on Linux. On `main` it also publishes the site on GitHub Pages (Settings > Pages > Source: GitHub Actions, once) |
| CodeQL (`codeql.yml`, its own workflow) | every push and pull request, weekly and by hand; GitHub's code scanning of the C (built with `Build-DLLs.cmd`), the Python and the workflows. Its alerts appear in the repository's Security tab, and never stop the pipeline |

A release is made by a maintainer: publish a release on GitHub with a new `v*` tag on `main` (or push the tag), and
once the tests and UI tests pass, the two builds attach `PoE2-CX-Optimizer-<tag>.zip` and
`PoE2-CX-Optimizer-no-screen-capture-<tag>.zip`. A draft creates no tag, so it starts no build.

## Repository layout

| Path | Content |
|---|---|
| `src/` | The tool: `PoE2-CX-Optimizer.ahk`, `Lib/`, `Content/`. Its layout is the layout of the folder the tool runs from |
| `Build-DLLs.cmd` | Builds the four DLLs from their C files beside them: `src/Lib/Match.c` and `src/Lib/Screen/Pixels.c`, `Names.c`, `Numbers.c` |
| `Build-EXE.cmd` | Compiles a package to run, with screen capture or `no-screen-capture`, into `build/<package>/` or a given folder; the build workflows run it |
| `tests/` | Unit tests for `src/Lib/Routing.ahk`, `Core.ahk` (name matching) and `Screen/` (on saved pictures), the local UI tests, and the coverage script (`tests/coverage/`) |
| `docs/`, `mkdocs.yml` | The documentation site |
| `lint/`, `pyproject.toml` | Linting notes, and the pinned Python tools for the docs and the linters |
| `.github/workflows/`, `.github/scripts/` | CI, the exe build and the release, the site; the coverage badge's and table's scripts |
| `AGENTS.md` | Notes for maintainers and coding agents, with one `AGENTS.md` per folder |

## Ground rules

- **Upgrading a dependency:** follow `AGENTS.md`, "Dependency Upgrades": change it, update every place it is written,
  run the full check, and trace every failure to the changed source.
- **Data and build output are never committed:** the item list and icons (`src/Content/Items.jsonl`,
  `src/Content/Icon/`, `src/Content/Grids.bin`), the app's own files (`PoE2-CX-Optimizer*.ini`, `Archived/`, and the
  other data files listed in `src/AGENTS.md`, "Saved Data"), the DLLs, the exes and zips, `venv/` and `site/`.
- **The tool works without the screen reader:** `src/Lib/Screen/` is optional, and no other file calls it
  except through the global `Reader`. CI checks this on every push. The screen reader is off when one of its DLLs is
  missing; the tool itself does not start without `src/Lib/Match.dll`.
- **Workflow:** small changes straight to `main`, or through short-lived branches and pull requests into it
  ("Contributing: the trunk-based workflow" above). Releases are tagged from `main`.

## Outside sources

None of them is in the repository. The tool and CI fetch them when they need them, apart from Fontin, which the user downloads when `Build-KeyNames` asks for it.

| Source | Used for | Notes |
|---|---|---|
| [AutoHotkey v2](https://github.com/AutoHotkey/AutoHotkey/releases) | Runs the tool and the tests | CI downloads the latest stable v2 from GitHub: autohotkey.com answers runners with a Cloudflare challenge |
| [Ahk2Exe](https://github.com/AutoHotkey/Ahk2Exe/releases) | Compiles the exes | `build.yml` and `build-no-screen-capture.yml` download the latest release |
| Visual Studio's C++ build tools (MSVC) | Build the DLLs (`Build-DLLs.cmd`), and give clang-tidy the C headers | On GitHub's Windows runners already; locally a free download ("Desktop development with C++") |
| [clang-tidy](https://clang.llvm.org/extra/clang-tidy/) | Lints the C files (`python lint/clang_tidy.py`, `.clang-tidy`) | pip, pinned in `pyproject.toml` (`c-lint`) |
| [PoE2DB](https://poe2db.tw/us/Currency_Exchange) | The item list | Read by `src/Content/Build-Content.ahk` on the user's computer, never committed (CC BY-NC-SA 3.0) |
| [RePoE](https://repoe-fork.github.io/poe2) | Item identifiers and icons | `base_items.min.json` and the item art, downloaded on the user's computer; the artwork belongs to Grinding Gear Games |
| [Fontin](https://www.exljbris.com) (a font by Jos Buivenga, exljbris) | Drawing the item names the screen reader compares with the keyboard-and-mouse layout's | The PC (OpenType) download, `fontin_pc.zip`, chosen by the user when `src/Content/Build-KeyNames.ahk` asks for it, never committed; `KeyboardNames.png`, drawn with it, is committed and credited (README) |
| GGG's public exchange API | Hourly rates and history | Formats in `src/Lib/AGENTS.md` ("Api.ahk"); every request goes through `HttpGet` |

- **Never patch around a changed source.** When PoE2DB, RePoE or the API changes its format, compare it with the
  patterns in `src/Content/AGENTS.md` or `src/Lib/AGENTS.md`, update the parser, and check it against a saved answer
  before the code changes (`AGENTS.md`, "Dependency Upgrades").
- **Screen reading depends on the game:** its fonts and the two layouts of the Currency Exchange (controller, and
  keyboard and mouse). A game update that changes them needs new glyph data or boxes in
  `src/Lib/Screen/Constants.ahk`, checked against new screenshots and with the game open.

## Build details

AutoHotkey runs the scripts as they are; only their DLLs are built (`Build-DLLs.cmd`, MSVC, once). `Build-EXE.cmd`
compiles the programs with Ahk2Exe, with `src/Content/App.ico` as their icon; the two build workflows run it, on the
latest AutoHotkey v2 as base:

| Exe | From |
|---|---|
| `PoE2-CX-Optimizer.exe` | `src/PoE2-CX-Optimizer.ahk` with `src/Lib/` |
| `PoE2-CX-Optimizer-no-screen-capture.exe` | the same, compiled from a copy of `src/` without `Lib/Screen/`: the screen reader's code is not in it at all |
| `Content/Build-Content.exe` | `src/Content/Build-Content.ahk` |

Each app exe has a package of its own: `build.yml` makes `PoE2-CX-Optimizer` (its exe, `Content/Build-Content.exe`,
`Match.dll` and the screen reader's `Pixels.dll`, `Names.dll` and `Numbers.dll`), and `build-no-screen-capture.yml`
makes `PoE2-CX-Optimizer-no-screen-capture` (its exe, `Content/Build-Content.exe` and `Match.dll`, nothing of the screen
reader). The data file names are fixed in the main script, not taken from the exe's name, so the data files of one
package work in the other. Compiled, `A_ScriptDir` is the exe's folder and `A_AhkPath` may be empty:
code that starts another script checks `A_IsCompiled` (see `RequireContent` in `src/Lib/Icons.ahk`). Locally, the same
command: `Build-EXE.cmd` or `Build-EXE.cmd no-screen-capture` (`AGENTS.md`, "Compile to .exe").

## Documentation

Three layers, kept in step: a change that affects behaviour updates all three in the same change.

- **`AGENTS.md` files** (agents): the [root guide](AGENTS.md) links to one per folder (`src/`, `src/Lib/`,
  `src/Lib/UI/`, `src/Lib/Screen/`, `src/Content/`, `tests/`, `tests/Lib/`, `docs/`, `lint/`). When a file, an option, a saved file or a window is added, renamed or
  removed, update the nearest `AGENTS.md`.
- **`README.md`** (people): what the tool does, how to start it, and a look at it; screenshots are in
  `docs/assets/screenshots/`.
- **The documentation site** (`docs/`, MkDocs Material, readable offline): rules, page index and diagram conventions are
  in `docs/AGENTS.md`. It is published at <https://gabortega.github.io/poe2-currency-exchange-optimizer/>; built
  locally, `site/index.html` opens in any browser, and the pages can also be read as Markdown in `docs/`, starting with
  `docs/index.md`. Rebuild after a change:

  ```sh
  source venv/bin/activate               # python3 -m venv venv && pip install --group docs, once (Windows: venv/Scripts/activate)
  python docs/diagrams/generate_all.py   # Graphviz `dot` on the PATH (sudo apt install graphviz; macOS: brew install graphviz; Windows: winget install Graphviz.Graphviz)
  mkdocs build --strict                  # no warnings allowed; open site/index.html
  ```

  The diagram PNGs and the screenshots are committed; the built site is not.
- **Every OS:** the tool is Windows-only, but the repository is also worked on from macOS and Linux, where the docs,
  the diagrams and the Python linters run. A change to a documented command keeps working on all of them (root
  `AGENTS.md`, "Cross-platform"). A contributor says in the pull request which OS they ran the checks on, and whether
  the AutoHotkey tests ran (they need Windows).

## CI

`ci.yml` holds the triggers and the order (C lint and the item list and icons side by side → Core tests
and Screen tests side by side → UI tests, with the coverage beside them → the two builds side by side); `c-lint.yml`, `content-tests.yml`, `core-tests.yml`, `screen-tests.yml`,
`ui-tests.yml`, `coverage.yml`, `build.yml` and `build-no-screen-capture.yml` are its stages, reusable workflows
(`workflow_call`) that do not start on their own. A stage runs only when the stages before it passed; where the UI
tests do not run (pull requests, other branches), the builds follow the two test stages directly. `robustness-tests.yml`
runs beside them once the item list and icons are ready, and no stage waits for it. `docs.yml` and `codeql.yml` are separate and run in parallel.

`c-lint.yml` runs first, on `windows-latest`: it installs the pinned clang-tidy (`pip install --group c-lint`) and runs
`python lint/clang_tidy.py` on the C files; a finding stops the pipeline before any test runs.
`content-tests.yml` runs beside it, also on `windows-latest`: it builds the item list and icons with
`src/Content/Build-Content.ahk auto` (the screen reader's tests compare the item pictures with the icons), or takes
that week's from the Actions cache (the first run of a week downloads them again), and keeps them as the run's
`content` artifact (one day).

`core-tests.yml` has one job. The `core-tests` job, on `windows-latest`, downloads AutoHotkey v2, checks that every script
loads (`/validate`), checks that the tool loads with and without `src/Lib/Screen/` under `#Warn VarUnset` (a
call into the missing file is reported there, though AutoHotkey would only fail when the line runs), builds the DLLs
(the name matching is in `Match.dll`), and runs the Routing and Core tests (`tests/RunCoreTests.ahk`).

`screen-tests.yml`, at the same time (and after `content-tests.yml`), takes the `content` artifact, builds the DLLs, and
runs the screen reader's tests, the two layouts side by side (`tests/RunScreenReaderGamepadTests.ahk`, `tests/RunScreenReaderKeyboardTests.ahk`).

`robustness-tests.yml`, also after `content-tests.yml`, runs `tests/RunScreenReaderRobustnessTests.ahk` as a report: its
"glyphs alone" tests show where the glyph reader doesn't reach yet, so the job passes whenever the suite ran, writes the
table of conditions to the run's summary, and warns on a "never wrong" failure. Nothing waits for it.

`ui-tests.yml` runs on `windows-latest` for pushes to `main` and `v*` tags, after both test stages. It takes the item list and
icons `content-tests.yml` built in the same run (the `content` artifact), builds the DLLs, and runs the UI tests
(`tests/RunUITests.ahk`).
Any other test that queries an outside API belongs there, not in `core-tests.yml` or `screen-tests.yml`.

`coverage.yml` runs beside it, on the same pushes and with the same `content` artifact, and nothing waits for it. On
`windows-latest`, `python tests/coverage/measure_coverage.py` copies `src/` and `tests/` to `build/coverage/tree/`,
makes every function of the copy (AutoHotkey and C) note its name the first time it runs, builds the copy's DLLs, and
runs the three test runners there; the report is `build/coverage/coverage.xml` (Cobertura). The job puts its table in
the run's summary (`.github/scripts/coverage_summary.py`) and keeps the report as the `coverage-report` artifact. On a
push to `main` (not in a fork), `ci.yml`'s `coverage-badge` job, on `ubuntu-latest`, draws the badge
(`.github/scripts/coverage_badge.py`) and force-pushes it to the orphan `badges` branch, which holds `coverage.svg`
alone, so `main`'s history holds no generated file; it pushes nothing when the badge has not changed. README.md shows
the badge from there. Coverage is by function, not by line: see `tests/AGENTS.md` ("Coverage").

`build.yml` and `build-no-screen-capture.yml`, last and side by side, each compile one package on `windows-latest` and
upload its folder as an artifact; on a `v*` tag, each `release` job zips its folder on `ubuntu-latest` and attaches it
to the release, keeping the notes of a release made by hand. The two may reach the release at the same moment: the one
that cannot create it attaches its zip to the one the other created.

`docs.yml` runs on its own, on every push and pull request, so a documentation problem fails it without holding up the
tests or the build. Its job, on `ubuntu-latest`, installs Graphviz and the pinned tools, runs ruff, deadcode, Pyrefly
and pylint (its duplicate code checker only; `pyproject.toml`'s settings), generates the diagrams and builds the site
with `--strict`. On `main`, a second job publishes the site on GitHub Pages.

`codeql.yml` runs on its own too, on every push and pull request and every Monday: CodeQL, GitHub's code scanning, in
three jobs, one per language it supports here. C on `windows-latest`, watching `Build-DLLs.cmd` build the DLLs; Python
(`lint/clang_tidy.py`, the diagram scripts) and the workflows themselves on `ubuntu-latest`, without a build. Its
results go to the repository's Security tab (Code scanning): an alert is fixed, or dismissed there with its reason.
AutoHotkey is not among CodeQL's languages; the load check and the tests cover it.
