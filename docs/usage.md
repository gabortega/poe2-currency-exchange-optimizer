# Usage

## Reading rates

1. In the game, open the Currency Exchange and pick a pair.
2. Press **F6**. The tool reads the pair, its ratios, the stock and the gold cost, and saves them.
3. Repeat the steps for related pairs, or press **Fetch Rates** to fill in the other pairs from GGG.
4. In the window of the tool, choose the items to **Buy** and to **Sell**. **Swap** exchanges the two.
5. The table lists the direct trade and every route of up to 3 trades. The best route appears above the table.

**F7** shows or hides the window. **F6** works only while the game window is active.

The screen is read only when **F6** is pressed; nothing reads it automatically. The reader recognises only the
controller (gamepad) layout of the Currency Exchange. The keyboard-and-mouse layout is not supported yet: with it, rates
come from **Fetch Rates** or **Edit Rates > Create**.

## Main window

| Control | Effect |
|---|---|
| **Buy / Sell** | The items to compare routes for |
| **Swap** | Exchanges the Buy and Sell items |
| **Loop** | Looks for routes that start and end with the Buy item. The table then shows *Start : end* and *Profit* |
| **Fetch Rates** | Downloads the last completed hour from the GGG exchange API, then the missing hours since the start of the league. A second press stops the download |
| **Edit Rates** | Opens the list of saved rates |
| **Clear** | Deletes every saved rate. The history in `archived/` is kept |
| **Exclude?** (table column) | Keeps a route from being recommended. The change applies at once |
| **Average the rows within X %** | Averages the trade rows within X % of the best row, weighted by stock. Unticked, only the best row counts |
| **Calibrate** | Teaches the reader where to read (see [Calibration](#calibration)) |
| **Show boxes** | Shows where the reader looks on the game screen |
| **Open history** | Opens the `archived/` folder |
| **<< < > >>** | Pages through the route table |

[Routes and rates](routes.md) explains the columns of the route table.

## Edit Rates

The Edit Rates window lists every saved rate, with search, a filter menu and paging.

| Button | Effect |
|---|---|
| **Create** | Opens Create Rate, which stores a rate entered by hand |
| **Edit** | Changes the ratio or the stock of the selected rate |
| **Delete** | Deletes the selected rates |
| **Refresh** / **Refresh All** | Resets the age of the selected rates, or of all rates. The source of a rate never changes |
| **Exclude All** / **Include All** | Ticks or unticks **Exclude?** for every rate |
| **Hide API rates** | Hides the rates fetched from GGG |

Changes take effect with **OK** or **Apply**. **Exclude?** works per direction: an excluded direction is not estimated
from the opposite direction either.

Rates fetched from GGG cannot be edited, deleted or refreshed. They can be excluded. To use a rate of its own for such a
pair, create one with **Create**.

### Create Rate

Create Rate takes the two items, the first row of **Available Trades** (ratio and stock), and optionally the first row of
**Competing Trades**. Item names are checked strictly against the item list. The stock is optional. Without Competing
Trades, selling back is only estimated, and such an estimate is never named best.

## Calibration

The built-in positions fit 16:9 screens. For other layouts, **Calibrate** asks for 9 boxes, drawn with the mouse over the
Currency Exchange:

1. The item name under Buying.
2. The item name under Selling.
3. The Market Ratio numbers, with room for longer numbers.
4. The first ratio in Available Trades, one row high.
5. The first stock in Available Trades, one row high.
6. The first ratio in Competing Trades, one row high.
7. The first stock in Competing Trades, one row high.
8. The amount under Buying, between the arrow buttons.
9. The gold cost, with room for longer numbers.

A dim sheet covers the game during calibration, so no click reaches the game. The boxes are stored per window size in
`PoE2-CX-Optimizer.ini`.

## Working without screen reading

`Lib/ScreenReader.ahk` is optional. Without it, **F6**, **Calibrate** and **Show boxes** are disabled, the title of the
window says so, and rates come from **Fetch Rates** or **Edit Rates > Create**.

The tool is therefore offered in two versions. Each release holds `PoE2-CX-Optimizer.exe` with screen capture, and
`PoE2-CX-Optimizer-no-screen-capture.exe`, compiled without `Lib/ScreenReader.ahk`, which never reads the screen (see
[Installation](installation.md#compiled-version)). For the script version, deleting `Lib/ScreenReader.ahk` gives the
same result.

!!! warning "Game font and layout"
    Screen reading depends on the current font and layout of the game. After a change to either, the glyph data in
    `Lib/ScreenReader.ahk` needs an update.
