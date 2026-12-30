# lint/ — Linting & Static Analysis

The checks for every language in the repository, and why each is set as it is. The Python tool settings live in the
root `pyproject.toml` (one file for the pins and the settings), and clang-tidy's in `.clang-tidy` at the root; this
folder holds no configuration of its own, because AutoHotkey has no linter to configure.

## Policy

- **A finding fails the build or CI.** Style checks run before the code compiles, bug finders right after; linters run
  in CI next to the tests. Nothing is advisory unless this file says so.
- **Findings are fixed, not silenced.** A finding the code can't avoid is suppressed at its line, with the reason in a
  comment above it (`@SuppressWarnings("rule")`, `# noqa: RULE`, `# NOSONAR`), and **only with the person's approval**:
  ask first, saying why the rule is wrong there.
- **Never turn a rule off or widen an exclusion list to make a finding go away.** A project-wide exclusion names
  something the code style or the design does on purpose, with the reason next to it; a real bug is fixed.
- **One list of exclusions for all tools.** Generated code, build output, virtual environments, vendored dependencies
  and submodules are excluded the same way everywhere; one file holds the list and the others read it where they can.
- **Pin every tool's version** in the build file or dependency group, so every machine and CI run the same checks; let a
  dependency bot propose updates.
- **Run every tool before reporting work as done**, in the order below; read each finding before fixing it.

## AutoHotkey

| Tool | Checks | When | Config |
|---|---|---|---|
| **`AutoHotkey64.exe /validate`** | every script loads: syntax, `#Include`s, duplicate or missing definitions found at load time | CI, before the tests; locally on Windows | none |
| **`tests/RunCoreTests.ahk`** | the behaviour of `src/Lib/Routing.ahk` and `Core.ahk`'s name matching | CI, after the load check | `tests/` |
| **`tests/RunScreenReaderGamepadTests.ahk`**, **`RunScreenReaderKeyboardTests.ahk`** | `Screen/`'s recognition on saved pictures, one layout each, with the item pictures | CI (`screen-tests.yml`) | `tests/` |

- **No linter, type checker, dead code finder or duplicate finder exists for AutoHotkey v2**, so the stack the template
  asks for can't be built for it. The load check and the unit tests stand in; the review rules in the root `AGENTS.md`
  ("Code Style") and the pitfalls in `src/Lib/AGENTS.md` cover the rest. When a v2 linter appears, add it here.
- **`/validate` loads without running**, so it finds what breaks loading (a typo in a function name used at load
  time, a missing `#Include`), not what breaks at run time (an unset variable inside a function that hasn't run).
- The load check covers `src/PoE2-CX-Optimizer.ahk` (and through it every `src/Lib/` file),
  `src/Content/Build-Content.ahk` and the three test runners.

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate src\PoE2-CX-Optimizer.ahk
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\RunCoreTests.ahk | more
```

## Python

The only Python is the documentation's diagram scripts (`docs/diagrams/`) and the C linter's runner
(`lint/clang_tidy.py`, see "C" below).

| Tool | Checks | Config |
|---|---|---|
| **ruff** | PEP 8, pyflakes, bugbear, pyupgrade, simplify, import order, pathlib, naming, and more | `pyproject.toml` (`[tool.ruff]`) |
| **deadcode** | code nothing uses | `[tool.deadcode]` |
| **pylint** | **duplicate code only** (4+ similar lines in two files), which ruff doesn't have | `[tool.pylint]` |
| **Pyrefly** | types | `[tool.pyrefly]` |

- **Style:** PEP 8 at 120 columns; full-word names (never a single letter but loop indices, coordinates, a caught
  exception and `_`); a docstring on every module, class and function; f-strings that stay valid before Python 3.12 (no
  backslash, reused quote or line break inside a `{}` field); explicit imports, no `*`; `with` for files and processes;
  `encoding='utf-8'` on every open and subprocess call; `newline='\n'` when writing generated files.
- **ruff's `ignore` and `unfixable` lists are a mandatory baseline:** keep them as they are and add nothing else.
  `unfixable` keeps an unused import or variable (`F401`, `F841`) from being deleted by `--fix`: remove it by hand.
  Every other finding is fixed, not silenced.
- **deadcode** names only the entry points it can't see called, never real dead code. None are named today.
- **pylint** runs with every check disabled but `similarities`: shared code goes to one module rather than being copied.
- **Types:** `graphviz.Digraph.subgraph()` has two overloads; used as a context manager its type is `None` to Pyrefly,
  so clusters are built as their own `Digraph` and added with `graph.subgraph(cluster)`.
- **No Python tests**, so no pytest or coverage: the scripts are checked by running them (CI regenerates every
  diagram and builds the site with `--strict`; `c-lint.yml` runs `lint/clang_tidy.py`).

```bash
pip install --group lint                          # in the virtual environment (pip 25.1 or later)
ruff check && deadcode . && pyrefly check && pylint .
```

Checked on macOS and Windows: all four pass on `docs/diagrams/`.

## C

The DLLs' sources: `src/Lib/Match.c` and `Match.h`; `src/Lib/Screen/Pixels.c`, `Names.c`, `Numbers.c`, their headers,
and `Glyph.h`, which they share.

| Tool | Checks | When | Config |
|---|---|---|---|
| **clang-tidy** (`lint/clang_tidy.py`) | the families `bugprone`, `cert`, `clang-analyzer`, `misc`, `performance`, `portability`, `readability`; every finding an error | CI (`c-lint.yml`, the first stage: every test job waits for it); locally on Windows | `.clang-tidy`; pinned in `pyproject.toml` (`c-lint`) |
| **MSVC `cl /W4`** | the compiler's warnings, level 4 | every build: `Build-DLLs.cmd`, locally and in CI | `Build-DLLs.cmd` |
| **`tests/RunScreenReaderGamepadTests.ahk`**, **`RunScreenReaderKeyboardTests.ahk`**, **`RunCoreTests.ahk`** | every value the DLLs give the AutoHotkey code, on the saved pictures and the name tests | CI and locally | `tests/` |

- **Two checks are off, and only these** (a user decision, the reason in `.clang-tidy`): braces around a single
  statement (`readability-braces-around-statements`) and one declaration per variable
  (`readability-isolate-declaration`), the repository's condensed style. Short names allowed:
  `x, y, w, h, i, j, c, k, a, b` (`readability-identifier-length`); any other name under 3 characters is a finding.
- **Nothing is suppressed in the code**, no `NOLINT` (a user decision). The findings that shaped the code: the DLLs'
  exports are declared in a header per file (`Match.h`, `Pixels.h`, `Names.h`, `Numbers.h`); related arguments travel
  in structs (`Picture`, `Box`, `Grid`, `ShapeTable` in `Glyph.h`; `Text`, `WorkCount` in `Match.h`; `IconSizes`,
  `IconSet` in `Pixels.h`), so no two neighbouring parameters can be swapped by mistake; numbers are named constants;
  `SplitPart` fills a table level by level rather than recursing; `Shapes`' flood fill is split into helpers.
- **clang-tidy comes from pip and runs through Python**, like the Python linters: `lint/clang_tidy.py` finds it in
  the same environment. It reads MSVC's headers (the code uses `wcscpy_s` and `memcpy_s`), so the script takes the
  environment `vcvars64.bat` sets (Visual Studio found with vswhere, as `Build-DLLs.cmd` finds it): Windows only, with
  Visual Studio's C++ build tools; elsewhere it says so and exits 1. The script itself is Python, checked by ruff,
  deadcode, pylint and Pyrefly.
- **The build must show no warning:** a warning is fixed, never silenced with a `#pragma` or a lower level.
- **Style:** as the C files are: 120 columns, 4-space indentation, full-word names (but the short ones above), a
  comment above every function saying what it does and which AutoHotkey function calls it; `static` for what isn't
  exported, `static __inline` for the helpers in `Glyph.h` (an unused `static` function is a `/W4` warning).

```bat
pip install --group c-lint
python lint/clang_tidy.py
Build-DLLs.cmd
```

## CodeQL

GitHub's code scanning, `.github/workflows/codeql.yml`: on every push and pull request, weekly and by hand, beside the
pipeline (it never holds it up). One job per language CodeQL supports here, with its default queries:

| Language | What | How |
|---|---|---|
| `c-cpp` | the DLLs' sources | `Build-DLLs.cmd` on `windows-latest`, which CodeQL watches (`build-mode: manual`) |
| `python` | `lint/clang_tidy.py`, the diagram scripts | no build |
| `actions` | the workflows | no build |

- **Alerts are in the repository's Security tab** (Code scanning), not in the job's log: the job passes when the
  analysis ran. An alert is fixed, or dismissed there with its reason (a false positive, used in tests), never by
  narrowing the queries or the paths.
- **AutoHotkey isn't among CodeQL's languages**: the load check and the tests stand in, as above.
- Code scanning is free for public repositories; a private one needs GitHub Advanced Security.

## Other files

- **Markdown** (`README.md`, `docs/`, the `AGENTS.md` files): no linter; `mkdocs build --strict` catches broken links
  and pages missing from `nav` in `docs/`.
- **GitHub Actions** (`.github/workflows/*.yml`): no linter is wired in. A YAML error shows as a failed workflow on
  GitHub.
