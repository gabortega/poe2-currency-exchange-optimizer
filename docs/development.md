# Development

The repository holds the tool in `src/`, its unit tests in `tests/`, and this documentation in `docs/`. The maintainer
notes are the `AGENTS.md` files in the repository.

## Unit tests

The unit tests cover `src/Lib/Routing.ahk`, the part of the tool that decides which rate counts, finds routes and loops,
and computes stock and gold. The other files work with the window, the screen or files, and have no unit tests.

On Windows, from the repository root:

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut tests\Run.ahk | more
```

AutoHotkey is a windowed program: without `| more` or another redirection, the output does not appear. The exit code is
0 when every test passes and 1 otherwise. Started by double-click, `tests\Run.ahk` shows the result in a message box.

## Load check

The `/validate` switch of AutoHotkey loads a script without running it, and so finds syntax errors in every included
file:

```bat
"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" /ErrorStdOut /validate src\PoE2-CX-Optimizer.ahk
```

## Continuous integration

| Workflow | Runs on | Job | Steps |
|---|---|---|---|
| `tests.yml` | every push and pull request | AutoHotkey (Windows) | Downloads AutoHotkey v2, checks that every script loads, checks that the tool loads with and without `Lib/ScreenReader.ahk` (no unset-variable warning, so no call into the missing file), runs the unit tests |
| `tests.yml` | every push and pull request | Python and documentation (Linux) | Runs the Python linters on the diagram scripts, generates the diagrams, builds this site |
| `build.yml` | pushes to `main`, pull requests, tags `v*` | Compile to .exe (Windows) | Compiles the tool with Ahk2Exe twice, `PoE2-CX-Optimizer.exe` and, without `Lib/ScreenReader.ahk`, `PoE2-CX-Optimizer-no-screen-capture.exe`, and uploads the folder as the `PoE2-CX-Optimizer` artifact |
| `build.yml` | tags `v*` | Publish the release (Linux) | Zips the compiled folder and attaches it to the GitHub release named after the tag, creating the release when it does not exist |
| `docs.yml` | pushes to `main` | Build the site, publish on GitHub Pages (Linux) | Builds this site as `tests.yml` does, and publishes it at <https://gabortega.github.io/poe2-currency-exchange-optimizer/> |

## Compiled version

Ahk2Exe, the compiler of AutoHotkey, turns each script into a standalone `.exe` built on the AutoHotkey v2
interpreter. The compiled folder runs without AutoHotkey installed:

```text
PoE2-CX-Optimizer.exe   ← the tool, with every Lib file compiled in
content/                app.ico, Build-Content.exe
LICENSE
```

The compiled tool starts `content/Build-Content.exe` where the script version starts `content/Build-Content.ahk`. To
publish a release, push a tag that starts with `v`:

```bash
git tag v1.0.0
git push origin v1.0.0
```

## Documentation

The site is built with MkDocs Material, for offline use. From the repository root, in a Python virtual environment:

```bash
pip install --group docs
python docs/diagrams/generate_all.py
mkdocs build --strict
```

The diagrams need the Graphviz `dot` program (for example `brew install graphviz` or `apt install graphviz`). The built
site is in `site/`: opening `site/index.html` in a browser shows it without a server.

Every push to `main` also publishes the site on GitHub Pages, at
<https://gabortega.github.io/poe2-currency-exchange-optimizer/>.
