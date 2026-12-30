# PoE2 Currency Exchange Optimizer

The PoE2 Currency Exchange Optimizer is a small Windows tool, written in AutoHotkey v2, for trading on the Currency
Exchange of Path of Exile 2 (PoE2). Pick the item to buy and the item to sell, and the tool works out the cheapest way
to get from one to the other.

Why isn't the cheapest way always the direct trade? Because the exchange is a market, and markets aren't perfectly
consistent. In the screenshot on the [Usage](usage.md#routes-view) page, swapping Chaos Orbs straight for Exalted Orbs
gives 19.12 Exalted per Chaos, while going Chaos → Origin Spark → Divine → Exalted gives 19.61, about 2.6 % more. The
tool compares the direct trade with every route through one or two other items, so those gaps stand out. It also looks
for *loops*: routes that start and end with the same item and finish with more of it than they started with. In
finance, making a profit from price differences like this is called **arbitrage**.

!!! note "A few words used everywhere"
    - **Exchange rate** (or just **rate**): how much of one item trades for another, such as "1 Divine Orb for
      19.52 Chaos Orbs".
    - **Pair**: two items that trade against each other, like Divine and Chaos. A pair has two **directions**: buying
      Divine with Chaos, and buying Chaos with Divine. Each direction has its own rate.
    - **Route**: a chain of trades, such as Chaos → Divine → Exalted.
    - **Stock**: how many items sellers offer at a given rate. A great rate with 3 items in stock won't fill a big
      order.

Rates come from three places:

- **The screen.** Pressing **F6** in the game reads the pair the Currency Exchange is showing.
- **Grinding Gear Games (GGG).** **Fetch Rates** downloads the last completed hour of trades from GGG's public
  exchange API. An API (application programming interface) is a web address that programs, rather than people, read
  data from.
- **Typing.** **Edit Rates > Create** saves a rate typed in by hand.

!!! note "Screen access"
    The tool only *reads* the screen, and only when **F6** is pressed: once per press, never on a timer. It never sends
    a key or a click to the game.

    Screen reading works with both layouts of the Currency Exchange, equally: the controller (gamepad) one and the
    keyboard-and-mouse one (see [The controller layout](screen-reader.md#the-controller-layout) and
    [The keyboard-and-mouse layout](screen-reader.md#the-keyboard-and-mouse-layout)).

The tool comes in two versions: `PoE2-CX-Optimizer.exe` with screen capture, and
`PoE2-CX-Optimizer-no-screen-capture.exe` without it. The second one has no **F6** hotkey and takes its rates only from
GGG and from typing (see [Installation](installation.md#compiled-version)).

## Quick start

1. Install [AutoHotkey v2](https://www.autohotkey.com/).
2. Copy the `src/` folder of the repository anywhere, after building its DLLs once with `Build-DLLs.cmd` at the
   repository's root: `Lib/Match.dll` (needed to start) and the three in `Lib/Screen/` (for screen reading; see
   [Installation](installation.md#requirements)). Or use the compiled version, which has them all.
3. Start `PoE2-CX-Optimizer.ahk`. The first start downloads the item list and the item icons. Every start then
   fetches GGG's rates for every pair as a baseline (see [Reading rates](usage.md#reading-rates) for why); the window
   stays greyed out, saying it's loading, until that's done.
4. In the game, open the Currency Exchange, pick a pair and press **F6**.
5. In the tool's window, pick what to buy and what to sell. Sort the routes by the column that matters, and click one
   to see its trades in detail.

The compiled `.exe` skips steps 1 and 2, since it runs without AutoHotkey and comes with its DLLs (two zips, one per
version). [Installation](installation.md) covers the
requirements and the first start in detail.

## Contents

| Page | Content |
|---|---|
| [Installation](installation.md) | Requirements, folder layout, first start |
| [Usage](usage.md) | Reading rates, the main window, Edit Rates, calibration |
| [Routes and rates](routes.md) | The route table, the route details, the rate that counts |
| [Item list and icons](content.md) | How the item list and the icons are built, new leagues |
| [Settings and saved data](configuration.md) | Settings, options in the `.ini` file, the files the tool writes |
| [Development](development.md) | Tests, coverage, continuous integration, the documentation build |
| [Screen reading](screen-reader.md) | How **F6** reads the Currency Exchange, step by step in both layouts, the checks on a reading, the limits |

!!! note "For developers and the curious"
    The last two pages, [Development](development.md) and [Screen reading](screen-reader.md), explain how the tool is
    built and tested and how it reads the screen. Using the tool doesn't require either of them: everything needed for
    everyday use is in the pages above them.

## Credits and license

- The code is released under the MIT license (see `LICENSE` in the repository).
- The item list is built on the user's own computer from [PoE2DB](https://poe2db.tw/us/Currency_Exchange), under
  CC BY-NC-SA 3.0: the source must be credited, and commercial use isn't allowed.
- The item icons and the item identifiers come from [RePoE](https://repoe-fork.github.io/poe2). The artwork belongs to
  Grinding Gear Games.
- The generated images `KeyboardNames.png` and `GamepadNames.png`, which the screen reader uses to recognise the game's
  items by their names (see [The keyboard-and-mouse layout](screen-reader.md#the-keyboard-and-mouse-layout)), are drawn
  in Fontin: a font by Jos
  Buivenga (exljbris) -> [www.exljbris.com](https://www.exljbris.com). The font itself isn't included.
