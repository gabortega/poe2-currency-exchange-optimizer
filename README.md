# PoE2 Currency Exchange Optimizer

A Windows tool, written in AutoHotkey v2, for the Currency Exchange of Path of Exile 2. It collects exchange rates
(read from the screen, typed, or fetched from Grinding Gear Games) and compares the direct trade between two items with
routes through one or two other items. It also finds loops that end with more of an item than they started with.

The tool only reads the screen, and only when the user presses **F6**: there is no automatic or timed capture. It never
sends a key or a click to the game. Screen reading currently supports only the controller (gamepad) layout of the
Currency Exchange; the keyboard-and-mouse layout cannot be read yet.

The tool is offered in two versions: `PoE2-CX-Optimizer.exe` with screen capture, and
`PoE2-CX-Optimizer-no-screen-capture.exe` without it, which takes its rates only from GGG's API and from rates typed by
hand.

> Note: this repository's code and documentation were written with the help of AI assistants.

## Quick start

The compiled tool, which needs no AutoHotkey, is attached to each GitHub release: extract the zip and start
`PoE2-CX-Optimizer.exe`, or `PoE2-CX-Optimizer-no-screen-capture.exe` for the version without screen capture. To run
the scripts instead:

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on Windows.
2. Copy the `src/` folder to any location.
3. Start `PoE2-CX-Optimizer.ahk`. The first start downloads the item list and the item icons.
4. In the game (Windowed Fullscreen), open the Currency Exchange, pick a pair and press **F6**.

## Documentation

The full documentation is in `docs/`, as a MkDocs Material site for offline reading:

```bash
pip install --group docs
mkdocs build
```

The site is also published at <https://gabortega.github.io/poe2-currency-exchange-optimizer/>. Built locally,
`site/index.html` opens in any browser. The pages can also be read as Markdown in `docs/`, starting with
`docs/index.md`.

## Repository layout

| Path | Content |
|---|---|
| `src/` | The tool: `PoE2-CX-Optimizer.ahk`, `Lib/`, `content/` |
| `tests/` | Unit tests for the route logic |
| `docs/`, `mkdocs.yml` | The documentation site |
| `lint/`, `pyproject.toml` | Linting notes, and the pinned Python tools for the docs |
| `AGENTS.md` | Notes for maintainers and coding agents |

## Credits and license

- The code is released under the MIT license (see [LICENSE](LICENSE)).
- The item list is built on the computer of the user from [PoE2DB](https://poe2db.tw/us/Currency_Exchange), under
  CC BY-NC-SA 3.0: attribution is required, and commercial use is not permitted.
- The item icons and item identifiers come from [RePoE](https://repoe-fork.github.io/poe2). The artwork belongs to
  Grinding Gear Games.
