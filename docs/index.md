# PoE2 Currency Exchange Optimizer

The PoE2 Currency Exchange Optimizer is a Windows tool, written in AutoHotkey v2, for the Currency Exchange of Path of
Exile 2. It collects exchange rates and compares the direct trade between two items with routes through one or two other
items. It also finds loops: routes that start and end with the same item and end with more of it.

Rates come from three sources:

- **The screen.** Pressing **F6** in the game reads the pair that the Currency Exchange shows.
- **Grinding Gear Games (GGG).** **Fetch Rates** downloads the last completed hour of trades from the public exchange
  API.
- **Typing.** **Edit Rates > Create** stores a rate entered by hand.

!!! note "Screen access"
    The tool only reads the screen, and only on a manual press of **F6**: it reads once per press, and no timer reads
    the screen. It never sends a key or a click to the game.

    Screen reading currently supports only the controller (gamepad) layout of the Currency Exchange. The
    keyboard-and-mouse layout cannot be read yet; its rates can be typed in or fetched from GGG.

The tool is offered in two versions: `PoE2-CX-Optimizer.exe` with screen capture, and
`PoE2-CX-Optimizer-no-screen-capture.exe` without it, which has no **F6** hotkey and takes its rates from GGG and from
typing only (see [Installation](installation.md#compiled-version)).

## Quick start

1. Install [AutoHotkey v2](https://www.autohotkey.com/).
2. Copy the `src/` folder of the repository to any location.
3. Start `PoE2-CX-Optimizer.ahk`. The first start downloads the item list and the item icons.
4. In the game, open the Currency Exchange, pick a pair and press **F6**.
5. Choose the items to buy and to sell in the window of the tool. The best route appears above the table.

[Installation](installation.md) lists the requirements and the first start in detail.

## Contents

| Page | Content |
|---|---|
| [Installation](installation.md) | Requirements, folder layout, first start |
| [Usage](usage.md) | Reading rates, the main window, Edit Rates, calibration |
| [Routes and rates](routes.md) | The route table, the rate that counts, recommendations |
| [Item list and icons](content.md) | How the item list and the icons are built, new leagues |
| [Settings and saved data](configuration.md) | Settings, options in the `.ini` file, the files the tool writes |
| [Development](development.md) | Tests, continuous integration, the documentation build |

## Credits and license

- The code is released under the MIT license (see `LICENSE` in the repository).
- The item list is built on the computer of the user from [PoE2DB](https://poe2db.tw/us/Currency_Exchange), under
  CC BY-NC-SA 3.0: attribution is required, and commercial use is not permitted.
- The item icons and the item identifiers come from [RePoE](https://repoe-fork.github.io/poe2). The artwork belongs to
  Grinding Gear Games.
