# Development

The repository holds the tool in `src/`, its unit tests in `tests/`, and this documentation in `docs/`. The maintainer
notes are the `AGENTS.md` files in the repository, and `CONTRIBUTING.md` covers how changes are made and reviewed.

## Unit tests

The unit tests cover two files, and a second set covers the screen reader:

- `src/Lib/Routing.ahk`, the part of the tool that decides which rate counts, finds routes and loops, and works out
  stock and gold. It's the part every number on screen comes from, and it has no window, screen or file access, which
  makes it easy to test.
- `src/Lib/Core.ahk`, its name matching: how a name read from the screen is matched with the item list, and when it's
  unclear. The matching itself is C, in `Match.dll`, so the unit tests need it built (`Build-DLLs.cmd`; without
  it the exit code is 2).
- `src/Lib/Screen/`, its recognition, on 665 saved pictures of the Currency Exchange, in both of the game's layouts (see
  [How the reader is tested](screen-reader.md#how-the-reader-is-tested)). Taking the picture and calibrating need the
  game, so they aren't tested.

The keyboard-and-mouse layout's item names are compared with pictures of them drawn in the game's font,
`src/Content/KeyboardNames.png` and its index `KeyboardNames.txt` (see
[The keyboard-and-mouse layout](screen-reader.md#the-keyboard-and-mouse-layout)). They're committed, and drawn again
after a league adds items, by `src/Content/Build-KeyNames.ahk` (see
[Item names for the screen reader](content.md#item-names-for-the-screen-reader)). That program asks for the Fontin
download, which isn't part of the repository, and draws with DirectWrite and Direct2D, the text and drawing
libraries of Windows. GDI+, which AutoHotkey scripts usually draw with, can't load the font's OpenType file.

The other files need a window, the screen, files or the network, and have no unit tests; the UI tests below cover
parts of them.

On Windows, from the repository root, the unit tests, then the screen reader's tests:

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunCoreTests.ahk | more
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenReaderGamepadTests.ahk | more
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunScreenReaderKeyboardTests.ahk | more
```

The screen reader's tests compare the item pictures with the icons, so they need the item list and icons (the first
start of the tool builds them), and the four DLLs (`Build-DLLs.cmd`); without any of them the exit code is 2. They take about half a minute.

AutoHotkey is a windowed program, so without `| more` or another redirection the output doesn't show up in the terminal.
The first line gives the number of tests, then each result shows as soon as that test is done. The *exit code* (the
number a program hands back to whoever started it) is 0 when every test passes and 1 otherwise. Started with a
double-click, `tests\RunCoreTests.ahk` shows which test is running in a small note above the taskbar, and the result in a
message box at the end.

## UI tests

Unit tests check one piece of code in isolation. *UI tests* check the program as a whole, the way a user meets it:
they start the real tool, wait for its windows, press its buttons and read what it shows. They're slower, need a
desktop and use the network, so they run on a developer's Windows machine before every commit, and on CI only for
`main` and releases (see [Continuous integration](#continuous-integration)):

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunUITests.ahk | more
```

Each test copies the tool to a folder of its own under `%TEMP%` (code, item list and icons, never the saved rates or
settings), starts it there, and closes it again. Windows appear for a moment, so the mouse and keyboard are best left
alone for the minute and a half it takes; a failed test says when they were used during it. The tests cover the start-up, the
settings in the `.ini`, the route table and its details, the invalid-hotkey message, the version without screen
reading, the start text when the screen reader's DLLs are missing, the message when `Match.dll` is missing, opening and closing Edit Rates and Create Rate, and the name Create Rate suggests for an item not in the list. The item list and icons must exist first (the first start of the tool builds them). The exit code is 0
when every test passes, 1 otherwise, and 2 without the item list or one of the DLLs.

Locally, the only network use is the league check at start-up, a request of a few hundred bytes to GGG: every copy
gets a fetched hour of its own, so the start-up fetch has nothing to download. On CI, the item list and the icons are
downloaded first, as at the tool's first start.

## Load check

The `/validate` switch of AutoHotkey loads a script without running it, which catches syntax errors (typos the
language can't make sense of) in every included file:

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate src\PoE2-CX-Optimizer.ahk
```

## Coverage

*Code coverage* measures how much of the code the tests actually run: code no test runs could break without any test
noticing. Here it's counted by function: a function is covered once some test has run it, at least once. The figure
covers the AutoHotkey code and the C code together, and is shown by the coverage badge at the top of the README.

```bash
python tests/coverage/measure_coverage.py
```

It takes about two minutes on Windows, with Visual Studio's C++ build tools, and includes the UI tests, so their windows
appear (`--skip-ui` leaves them out, in about half a minute). It never touches `src/`: it copies `src/` and `tests/` to
`build/coverage/tree/` and adds one statement at the start of every function of the copy, which writes the function's
name to a file the first time it runs. The copy's DLLs are built from its instrumented C files, then the three test
runners run on the copy. The result, `build/coverage/coverage.xml`, is in the Cobertura format, which many tools and
editors read: one package per folder and language, one entry per function.

Why functions and not lines: AutoHotkey has no coverage tool, and its debugger, the only way to watch which lines run,
slowed the tests down more than twofold even with few breakpoints. Adding a statement before every line isn't safe
either, since an `if` and its one-line body sit on separate lines. The start of a function is the one place a
statement can always go.

A function no test runs isn't always a gap: `src/Content/Build-Content.ahk` is a separate program the tests don't
start, and the screen reader's entry points need the game's window.

## Continuous integration

*Continuous integration* (CI) means a server runs the checks automatically on every change, so a mistake is caught
right away rather than by a user. Here, the server is GitHub Actions, and each *workflow* is a YAML file in
`.github/workflows/` that lists the steps to run.

The workflows run in a fixed order, each only after the ones before it passed: **C lint and the item list and icons side by side, then
Core tests and Screen tests side by side, then UI tests, with the coverage beside them, then the two builds side by side** (with and without
screen capture), controlled by `ci.yml`. A broken test therefore never reaches a release. The documentation site builds
and publishes beside them, on its own.

| Workflow | Runs on | Job | Steps |
|---|---|---|---|
| `c-lint.yml` | every push and pull request, first | C lint (Windows) | Installs the pinned clang-tidy, runs `python lint/clang_tidy.py` on the C files; the test jobs wait for it |
| `content-tests.yml` | every push and pull request, beside C lint | Item list and icons (Windows) | Builds the item list and icons (PoE2DB, RePoE) as the tool's first start does, or takes that week's from the cache, and hands them on to the screen tests, the UI tests and the coverage |
| `core-tests.yml` | every push and pull request, after C lint | Core tests (Windows) | Downloads AutoHotkey v2, checks that every script loads, checks that the tool loads with and without `Lib/Screen/` (no unset-variable warning, so no call into the missing file), builds the DLLs, runs the unit tests |
| `screen-tests.yml` | every push and pull request, after C lint and the item list and icons, beside the core tests | Screen tests (Windows) | Two jobs side by side, one a layout, each builds the DLLs and runs that layout's screen tests |
| `robustness-tests.yml` | every push and pull request, after the item list and icons, beside everything; nothing waits for it | Robustness report (Windows) | Runs the screen reader on the saved pictures with the name box shifted or part of a name covered, and writes a table of how each condition fared to the run's summary. A report, not a gate: it passes whenever the tests ran, and warns when a name or level was read wrongly |
| `ui-tests.yml` | after both test stages, on pushes to `main` (merged pull requests included) and tags `v*` | UI tests (Windows) | Takes the item list and icons `content-tests.yml` built in the same run, builds the DLLs, then runs the UI tests. Only there, because they ask GGG for the league list |
| `build.yml` | last: after the UI tests on `main` and tags `v*`, after the two test stages on pull requests | Compile to .exe (Windows) | Runs `Build-EXE.cmd`: compiles `PoE2-CX-Optimizer.exe` with Ahk2Exe, builds the DLLs beside it; uploads the folder as the `PoE2-CX-Optimizer` artifact |
| `build-no-screen-capture.yml` | the same, at the same time | Compile to .exe, without screen capture (Windows) | Runs `Build-EXE.cmd no-screen-capture`: compiles `PoE2-CX-Optimizer-no-screen-capture.exe` from a copy of `src/` without `Lib/Screen/`, puts `Match.dll` alone beside it (and fails if any of the screen reader's DLLs is there); uploads the folder as the `PoE2-CX-Optimizer-no-screen-capture` artifact |
| `build.yml`, `build-no-screen-capture.yml` | tags `v*` | Publish the release (Linux) | Each zips its folder and attaches it to the GitHub release named after the tag, creating the release when it does not exist yet |
| `docs.yml` | every push and pull request, in parallel with the rest | Lint and build the site (Linux) | Runs the Python linters on the Python scripts (the diagrams, `lint/clang_tidy.py`), generates the diagrams, builds this site with `--strict` |
| `docs.yml` | pushes to `main` | Publish on GitHub Pages (Linux) | Publishes the site at <https://gabortega.github.io/poe2-currency-exchange-optimizer/> |
| `coverage.yml` | beside the UI tests, on the same pushes; nothing waits for it | Coverage (Windows) | Takes the item list and icons `content-tests.yml` built, runs `measure_coverage.py` (all three test runners, on an instrumented copy), shows its table in the run's summary and keeps the report |
| `ci.yml` (`coverage-badge`) | pushes to `main`, after the coverage | Coverage badge (Linux) | Draws the badge from the report and pushes it to the `badges` branch, which holds nothing else; the README shows it from there |
| `codeql.yml` | every push and pull request, and weekly, in parallel with the rest | CodeQL (Windows, Linux) | GitHub's code scanning, one job per language: the C (built with `Build-DLLs.cmd`), the Python scripts, the workflows. Results in the repository's Security tab |

A *linter* is a tool that reads code without running it and flags likely mistakes and style problems. AutoHotkey v2
has none, which is why the load check and the unit tests stand in for one. The C files have one, clang-tidy, which
comes from pip and runs through Python; it reads Visual Studio's C headers, so it runs on Windows:

```bat
pip install --group c-lint
python lint/clang_tidy.py
```

Its checks are in `.clang-tidy`, and any finding fails it. The compiler's own warnings count too: `Build-DLLs.cmd`
builds at warning level 4 and must show none.

## Compiled version

Ahk2Exe, AutoHotkey's compiler, packs each script together with the AutoHotkey v2 interpreter into a standalone `.exe`.
Each compiled folder runs without AutoHotkey installed. There are two, one per version:

```text
PoE2-CX-Optimizer/
  PoE2-CX-Optimizer.exe        ← the tool, with every Lib file compiled in
  Match.dll                    ← the name matching, which the tool needs to start
  Pixels.dll, Names.dll, Numbers.dll   ← the screen reader's compiled code
  Content/                     App.ico, Build-Content.exe, Build-KeyNames.exe, the name drawings
  LICENSE

PoE2-CX-Optimizer-no-screen-capture/
  PoE2-CX-Optimizer-no-screen-capture.exe   ← the same, without Lib/Screen/
  Match.dll
  Content/                     App.ico, Build-Content.exe
  LICENSE
```

The compiled tool starts `Content/Build-Content.exe` where the script version starts `Content/Build-Content.ahk`.
`Build-EXE.cmd` at the repository's root makes either folder, on CI and locally alike (it needs AutoHotkey v2 with its
compiler, and the C build tools for the DLLs); without a folder given, it writes to `build/` (left out of git):

```bat
Build-EXE.cmd
Build-EXE.cmd no-screen-capture
```

It writes only the tool's own files, so a folder the tool already runs from keeps its saved data.

To publish a release, push a tag that starts with `v`:

```bash
git tag v1.0.0
git push origin v1.0.0
```

A *tag* is a name pinned to one commit, such as `v1.0.0`. Pushing it starts the pipeline for that exact commit: the
tests, the UI tests, then the two builds, which attach their zips to a GitHub release of the same name. A
failing test stops the release.

## Documentation

The site is built with MkDocs Material, a generator that turns the Markdown pages in `docs/` into a website, here for
offline use. From the repository root, in a Python virtual environment (a private folder of Python packages for this
project, so they don't clash with other projects):

```bash
pip install --group docs
python docs/diagrams/generate_all.py
mkdocs build --strict
```

The diagrams need the Graphviz `dot` program (`winget install Graphviz.Graphviz` on Windows, `brew install graphviz`
on macOS, `apt install graphviz` on Linux). The built
site lands in `site/`: opening `site/index.html` in a browser shows it without a server.

Every push to `main` also publishes the site on GitHub Pages, at
<https://gabortega.github.io/poe2-currency-exchange-optimizer/>.
