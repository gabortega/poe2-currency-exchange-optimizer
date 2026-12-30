# PoE2 Currency Exchange Optimizer

[![CI](https://github.com/gabortega/poe2-currency-exchange-optimizer/actions/workflows/ci.yml/badge.svg)](https://github.com/gabortega/poe2-currency-exchange-optimizer/actions/workflows/ci.yml)
[![CodeQL](https://github.com/gabortega/poe2-currency-exchange-optimizer/actions/workflows/github-code-scanning/codeql/badge.svg)](https://github.com/gabortega/poe2-currency-exchange-optimizer/actions/workflows/github-code-scanning/codeql)
[![Coverage](https://github.com/gabortega/poe2-currency-exchange-optimizer/raw/badges/coverage.svg)](https://github.com/gabortega/poe2-currency-exchange-optimizer/actions/workflows/ci.yml)

A Windows tool, written in AutoHotkey v2, for the Currency Exchange of Path of Exile 2. It collects exchange rates
(read from the screen, typed, or fetched from Grinding Gear Games) and compares the direct trade between two items with
routes through one or two other items. It also finds loops that end with more of an item than they started with.

The tool only reads the screen, and only when the user presses **F6**: there is no automatic or timed capture. It never
sends a key or a click to the game. Screen reading supports both layouts of the Currency Exchange: the controller
(gamepad) one and the keyboard-and-mouse one.

The tool is offered in two versions: `PoE2-CX-Optimizer.exe` with screen capture, and
`PoE2-CX-Optimizer-no-screen-capture.exe` without it, which takes its rates only from GGG's API and from rates typed by
hand.

> Note: this repository's code and documentation were written with the help of AI assistants.

## Quick start

The compiled tool, which needs no AutoHotkey, is attached to each GitHub release as two zips, one per version: extract
`PoE2-CX-Optimizer-<version>.zip` and start `PoE2-CX-Optimizer.exe`, or extract
`PoE2-CX-Optimizer-no-screen-capture-<version>.zip` and start `PoE2-CX-Optimizer-no-screen-capture.exe` for the version
without screen capture. To run the scripts instead:

1. Install [AutoHotkey v2](https://www.autohotkey.com/) on Windows.
2. Build the DLLs once with `Build-DLLs.cmd`, at the repository's root (it needs Visual Studio's free C++ build tools):
   `Match.dll`, which the tool needs to start, and the screen reader's three. The
   [installation page](https://gabortega.github.io/poe2-currency-exchange-optimizer/installation.html) explains why.
3. Copy the `src/` folder to any location.
4. Start `PoE2-CX-Optimizer.ahk`. The first start downloads the item list and the item icons, and every start fetches
   GGG's rates for every pair: the baseline every comparison starts from.
5. In the game (Windowed Fullscreen), open the Currency Exchange, pick a pair and press **F6** to check it against
   live prices.

## Hotkeys

| Key | What it does |
|---|---|
| **F6** | Reads the pair the Currency Exchange shows: both item names, the Market Ratio, and the first rows of the trade lists with their stock. Works only while the game window is active, once per press. In the controller layout of the exchange, the window is read as it is, both directions at once; in the keyboard-and-mouse layout, the mouse rests on the Market Ratio while F6 is pressed, so the list of offers shows, one direction per press. Not present in the version without screen capture |
| **F7** | Toggles between the tool and the game: brings the tool's window to the front, and pressed again hides it and puts the game back in front (or, when the game isn't running, the app that was in use). Works from any window |

Both keys also work with Shift, Ctrl or Alt held. They can be changed under `[Settings]` in `PoE2-CX-Optimizer.ini`
(`KeyRead` for F6, `KeyToggle` for F7), with [AutoHotkey's key names](https://www.autohotkey.com/docs/v2/KeyList.htm);
a name AutoHotkey doesn't know stops the start-up with a message offering to go back to the defaults. The
[settings page](https://gabortega.github.io/poe2-currency-exchange-optimizer/configuration.html) lists every setting.

## See it in action

**Stop leaving currency on the table.** Pick what to buy and what to sell, and the app ranks every route of up
to three trades against the direct one, with the gain, the gold cost, the stock needed and each trade to make. Sort
by what matters, click a route, and its trades are spelled out one by one, down to the trade whose stock runs short.
Here, going from Chaos to Exalted through Origin Spark and Divine returns 2.6 % more than the direct trade.

![Main window: routes from Chaos to Exalted, ranked against the direct trade](docs/assets/screenshots/main-window.png)

**Every rate in one place.** The app keeps each rate read, typed or fetched, with its age, stock and source. Search
it, correct it, or exclude a doubtful rate from every route with one tick.

![Edit Rates: the stored rates, filtered to Divine Orb pairs](docs/assets/screenshots/edit-rates.png)

> The rates shown were fetched from GGG's public exchange API. Every window is described in the [documentation](https://gabortega.github.io/poe2-currency-exchange-optimizer/usage.html).

## Contributing

The repository layout, the documentation build, CI and how to contribute are described in
[CONTRIBUTING.md](CONTRIBUTING.md).

## Credits and license

- The code is released under the MIT license (see [LICENSE](LICENSE)).
- The item list is built on the computer of the user from [PoE2DB](https://poe2db.tw/us/Currency_Exchange), under
  CC BY-NC-SA 3.0: attribution is required, and commercial use is not permitted.
- The item icons and item identifiers come from [RePoE](https://repoe-fork.github.io/poe2). The artwork belongs to
  Grinding Gear Games.
- The generated images `src/Content/KeyboardNames.png` and `GamepadNames.png`, which the screen reader uses to
  recognise the game's items by their names, are drawn in Fontin: a font by Jos Buivenga (exljbris) -> [www.exljbris.com](https://www.exljbris.com).
  The font itself isn't included.
