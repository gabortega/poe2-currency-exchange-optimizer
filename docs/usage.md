# Usage

## Reading rates

1. Start the tool. It fetches GGG's rates for every pair by itself, as a baseline (the status line says so). Press
   **Fetch Rates** again later to load a newer hour.
2. In the game, open the Currency Exchange and pick a pair.
3. Press **F6**. The tool reads the pair, its ratios and the stock, and saves them. In the controller layout of the
   exchange, the window is read as it is, both directions at once; in the keyboard-and-mouse layout, hold the mouse
   over the Market Ratio first, so its list of offers shows, and each press reads one direction (see
   [The controller layout](screen-reader.md#the-controller-layout) and
   [The keyboard-and-mouse layout](screen-reader.md#the-keyboard-and-mouse-layout)).
4. Repeat for the pairs of the route worth checking.
5. In the tool's window, choose the items to **Buy** and to **Sell**. **Swap** flips the two.
6. The table lists the direct trade and every route of up to 3 trades. Sort it by any column, such as *vs direct* or
   *Gold per trade*, and click a route to see its trades in detail below the table.

!!! tip "GGG's rates are the baseline"
    Reading every pair by hand would take hours: the exchange has hundreds of items. GGG's hourly figures fill in all of
    them at once, so the route table covers every pair right away and shows which routes look promising. That's the
    *baseline*: a rough picture of the whole market, good for spotting where to look, not for trading on.

    The fetched rates are averages of the past hour, so a route built on them carries a warning in its details. Read the
    pairs of a promising route with **F6** (or type them with **Edit Rates > Create**), and those fresh own rates take
    over for the next 10 minutes.

    That's why the tool fetches GGG's latest hour on every start, the latest hour alone, never the missing history:
    the window stays greyed out, with the status line saying it's loading, until that hour is in (see
    [First start](installation.md#first-start)), then shows the start-up help. When the latest hour is already loaded,
    nothing is downloaded, and
    without a connection the tool just starts with the rates it saved last time.

    GGG publishes a new hour each hour, so for a long session, press **Fetch Rates** every hour or so to keep the
    baseline current. A press of the button also downloads the hours of the league's history that are still missing
    (the start-up fetch never does), which takes a while the first time: the button reads **Stop** meanwhile, and
    pressing it stops that download while keeping the rates already fetched.

**F7** toggles between the tool and the game: it brings the tool's window to the front, and pressed again hides it
and puts the game back in front (or, when the game isn't running, the app that was in use). **F6** only works while the game window is active, so pressing it anywhere else does
nothing. A *hotkey* like these is a key the tool listens for even while another program has the focus.

The screen is read only when **F6** is pressed; nothing reads it in the background. The reader understands both
layouts of the Currency Exchange, the controller (gamepad) one and the keyboard-and-mouse one, both shown below.

### What the Currency Exchange shows

The Currency Exchange works like a stock exchange's *order book*: a list of standing orders from other players, each
waiting for someone to take the other side. Orders to sell an item are the *offers* (in finance, the *ask* side);
orders to buy it are the *bids*. A ratio such as `1 : 345` reads "1 of the item bought for 345 of the item sold". Each row also shows its *stock*: how many items are left at that ratio.

The game draws the exchange in one of two layouts: one for a controller, one for keyboard and mouse. Both screenshots
below show the same pair, buying a Divine Orb with Exalted Orbs.

#### Controller layout

![The in-game Currency Exchange, controller layout, buying a Divine Orb with Exalted Orbs](assets/screenshots/currency-exchange.jpg)

From top to bottom:

- **Buying** and **Selling**: the two items of the pair, with the amounts of the order being prepared below them
  (1 Divine Orb for 345 Exalted Orbs).
- **Your Ratio** and **Market Ratio**: the ratio of that order, and the ratio the market is trading at right now, both
  `1 : 345` here.
- The **gold** cost of the order (800 for one Divine Orb), charged on top of the trade itself.
- **Available Trades**: the offers, players selling Divine Orbs for Exalted Orbs, best ratio first, 5 rows here. Buying
  takes from these rows, top row first. Notice that the best row, `1 : 345`, has a stock of just 1: a second Divine Orb
  already costs 346, then 347, and so on.
- **Competing Trades**: the bids, other players who also want Divine Orbs and are waiting for a seller, at `1 : 342`
  and below, 5 rows here. They show roughly what a Divine Orb would fetch if sold back for Exalted Orbs. The gap between the
  best offer (345) and the best bid (342) is the *spread*, here about 0.9 % (3 ÷ 345). A wide spread means trading back
  and forth costs a lot; a narrow one, like this, is typical of a busy pair.

**What the tool reads:** both item names, the Market Ratio, and up to 5 rows of each table. That's both directions of
the pair in one press, and how deep the market is near the best rate. **F6** works with the window as it is.

#### Keyboard-and-mouse layout

![The in-game Currency Exchange, keyboard-and-mouse layout, buying a Divine Orb with Exalted Orbs, the list of offers open](assets/screenshots/currency-exchange-keyboard.jpg)

From top to bottom:

- **I Want** and **I Have**: the two items of the pair, the item bought on the left and the item paid with on the
  right, each with the box for its amount beside it (here partly hidden by the list).
- **Market Ratio**: the ratio the market is trading at right now, `1 : 371` here, between the two items. This layout
  shows neither an order's own ratio nor its gold cost.
- The **list of offers** (**Ratio**, **Stock**): players selling Divine Orbs for Exalted Orbs, best ratio first. It
  appears only while the mouse rests on the Market Ratio, and covers part of the window. Its first 5 rows are single
  ratios: the best, `1 : 371`, has a stock of 15, then 6 at `1 : 372`, 4 at `1 : 374`, and so on. The sixth row,
  `< 1 : 376` with 1.242, adds up everything offered beyond the fifth ratio.
- **No bids.** The layout has no list of players waiting to buy, so the spread can't be seen here. The other direction
  of the pair (selling Divine Orbs for Exalted Orbs) shows its own offers once the two items are swapped.

**What the tool reads:** both item names, the Market Ratio, and the first 5 rows of the list (here 15, 6, 4, 21 and 77
from `1 : 371` to `1 : 376`); the sixth, summed row is left out. That's one direction per press, and how deep the
market is near the best rate. The mouse has to rest on the Market Ratio while **F6** is pressed, so the list is open;
[The keyboard-and-mouse layout](screen-reader.md#the-keyboard-and-mouse-layout) explains the rest.

#### In both layouts

The Market Ratio is checked against the best row: when the two differ, the rate is stored as doubtful and the status
line says so ([Screen reading](screen-reader.md) explains how the reading works and its other checks). The gold cost comes from the item list, not from the screen (see
[Item list and icons](content.md)). The **Average the rows** option (see [Routes view](#routes-view)) exists because of
rows like the controller layout's `1 : 345` with a stock of 1: one item at the best ratio says little about the price
of fifty.

## Routes view

![Main window](assets/screenshots/main-window.png)

The routes view answers one question: what's the cheapest way to turn the **Sell** item into the **Buy** item? The top
section shows the direct trade between the two. The table below compares it with every route through one or two other
items, in the order of the column clicked (vs direct, highest first, to start with): what each route returns (*Buy : sell*), how much better or worse it does than the direct trade
(*vs direct*), the gold it costs, the stock it needs, and each trade to make in the game.

The section under the table describes one route in detail: the one clicked in the table, or the top row until a row is
clicked. Sorting does the choosing: click *vs direct* (or *Profit* in Loop mode) for the biggest gain, *Gold per trade*
for the cheapest, *Max stock* for the deepest. Every item mentioned there comes with its icon in front of its name, as
in the game. The details show:

- the route and what it gives, against the direct trade, with its gold per trade;
- what to check before trading on it. GGG's numbers are *averages over the past hour*, not prices on offer right now,
  and acting on an old average is a classic way to lose money, so a route that uses them says so. Old rates, rates read
  with doubts (`?`) and rates estimated from the opposite trade (`~`) are named too;
- a table of the route's trades, one row each, in the order they're made (its columns can't be sorted): what to *Sell*
  and what that *Buys* when starting with the min stock, the ratio (sold : bought), the stock of the item bought, the
  gold for that trade, where its rate comes from (screen, typed or API, as in the route table's *Source*), and a note
  on the trade that runs short;
- the min stock to start with and the most the route can deliver. When the stock of one trade limits that, the trade
  is marked "runs short first" and named on the Max stock line. That's where the shortage is.

With **Loop** ticked, the window looks for routes that start and end with the same item and finish with more of it,
which is arbitrage in its purest form. The status line at the bottom reports what the tool did last, such as a read, a
fetch or an error.

| Control | Effect |
|---|---|
| **Buy / Sell** | The items to compare routes for |
| **Swap** | Exchanges the Buy and Sell items |
| **Loop** | Looks for routes that start and end with the Buy item. The table then shows *Start : end* and *Profit* |
| **Fetch Rates** | Downloads the last completed hour from the GGG exchange API, then the missing hours since the start of the league. A second press stops the download. At every start, the last hour is also fetched by itself, without the history and without a status message |
| **Edit Rates** | Opens the list of saved rates |
| **Clear** | Deletes every saved rate. The history in `Archived/` is kept |
| **Max gold per trade** | Ticked: routes whose *Gold per trade* is above the number are left out of the table. The direct trade always stays, and so does a route whose gold cost is unknown. The details below the table say how many were left out. Both the tick and the number are remembered |
| **Average the rows within X %** | Next to Max gold per trade. Averages the trade rows within X % of the best row, weighted by stock. Unticked, only the best row counts |
| **Calibrate** | Teaches the reader where to read (see [Calibration](#calibration)) |
| **Show boxes** | Shows where the reader looks on the game screen |
| **Open history** | Opens the `Archived/` folder |
| **Help** | Opens this documentation site in the default browser |
| **<< < > >>** | Pages through the route table |

**Why average the rows?** The best row of the order book is often a single seller with a handful of items. A bigger
trade eats through it and fills the rest at worse ratios. Averaging the rows within X % of the best one, weighted by
stock (rows with more items count more), gives a more honest rate for a real-sized trade. In finance, this is the idea
of *market depth*: the price for 5 items isn't the price for 500.

[Routes and rates](routes.md) explains the columns of the route table.

## Rates view

![Edit Rates](assets/screenshots/edit-rates.png)

The rates view holds every rate the tool knows, whether read from the screen, typed or fetched from GGG. Each row is one
direction of one pair: the item bought, the item sold, the best and the averaged ratio, the stock, the gold per unit,
the group of the item bought, the age and the source. It's the place to check where a number came from, fix or remove a wrong rate, or keep a doubtful
one out of every route with **Exclude?**. The search box narrows the list (the example shows the 366 rates that involve
Divine Orbs), and the filter button next to it picks which columns are searched.

| Button | Effect |
|---|---|
| **Create** | Opens Create Rate, which stores a rate entered by hand |
| **Edit** | Changes the ratio or the stock of the selected rate |
| **Delete** | Deletes the selected rates |
| **Refresh** / **Refresh All** | Resets the age of the selected rates, or of all rates. The source of a rate never changes |
| **Exclude All** / **Include All** | Ticks or unticks **Exclude?** for every rate |
| **Hide API rates** | Hides the rates fetched from GGG |

Changes only take effect with **OK** or **Apply**. **Exclude?** works per direction: an excluded direction isn't
estimated from the opposite direction either.

Rates fetched from GGG can't be edited, deleted or refreshed, because they belong to GGG's data, but they can be
excluded. To use a rate of one's own for such a pair, create one with **Create**.

### Create rate view

![Create Rate](assets/screenshots/create-rate.png)

The create rate view is the manual version of the screen reader: it stores what the Currency Exchange shows for a pair, typed in by hand.
It comes in handy when screen reading isn't available (the version without screen capture, or a window shape the
reader doesn't cover), or to enter a rate worked out elsewhere, such as one seen on a trade site or calculated by hand. A typed
rate counts as an own rate, so a route built on it carries no warning about GGG's averages in its details.

The create rate view takes the two items, the first row of **Available Trades** (ratio and stock), and optionally the first row of
**Competing Trades**. Item names must match the item list exactly. The stock is optional. Without Competing Trades,
selling back is only estimated: an estimate has no stock, and the route details mark it with `~`. The example shows one Divine Orb bought for 19.52
Chaos Orbs, with 426,869 Divine Orbs in stock.

The tool also runs a sanity check: the best bid can't be higher than the best offer (nobody waits to buy at a price
above one that's already on sale), so a Competing ratio above the Available one is rejected as a typo.

## New item

![New item](assets/screenshots/new-item.png)

The New item window pops up during an **F6** read when the reader isn't sure which item is on one side of the pair
(**Buying** or **Selling** in the controller layout, **I Want** or **I Have** in the keyboard-and-mouse one): a name it sees for the first time and can't read clearly, an item whose level it can't read, or a
reading one letter away from two items. Bear Idol and Boar Idol differ by one letter, so a misread "BEXR IDOL" could
be either: rather than guess, the reader asks. The box holds its best guess, ready to be corrected, and lists every known
item name.

**Save** stores the chosen name together with what the name looks like on the screen (`[Names]` in
`PoE2-CX-Optimizer.ini`), so the same item is recognised instantly on every later read. Closing the window instead
leaves that side unread. The window belongs to the screen reader, so it never appears in the version without screen
capture. [Turning the letters into an item](screen-reader.md#turning-the-letters-into-an-item) lists when it asks.

## Calibration

The built-in positions fit 16:9 screens, in both layouts of the exchange. For other window shapes, **Calibrate** asks
which layout is open in the game, **Controller** or **Keyboard and mouse**, then for that layout's boxes, drawn with the
mouse over the Currency Exchange. Each layout is calibrated on its own, with its own boxes: calibrating one leaves the
other's as they are. Every part named below is visible in that layout's screenshot under
[What the Currency Exchange shows](#what-the-currency-exchange-shows).

| Controller layout (7 boxes, drawn in blue) | Keyboard-and-mouse layout (6 boxes, drawn in yellow) |
|---|---|
| 1. The item name under Buying | 1. The I Want label |
| 2. The item name under Selling | 2. The item name under I Want, both lines of a long name |
| 3. The Market Ratio numbers, with room for longer numbers | 3. The item name under I Have, up to the star |
| 4. The first ratio in Available Trades, one row high | 4. The Market Ratio numbers, with room for longer numbers |
| 5. The first stock in Available Trades, one row high | 5. The first ratio in the list of offers, one row high |
| 6. The first ratio in Competing Trades, one row high | 6. The first stock in the list of offers, one row high |
| 7. The first stock in Competing Trades, one row high | |

**Controller layout:** a dim sheet covers the game while the boxes are drawn, so no click reaches the game.

**Keyboard-and-mouse layout:** the list of offers shows only while the mouse rests on the Market Ratio, which can't
happen while boxes are being drawn elsewhere. So the tool first counts down three seconds, with the mouse resting on
the Market Ratio, and takes one picture of the game; the boxes are then drawn over that picture, which also keeps
clicks from the game. The I Want label tells this layout apart from the other, so its box is fitted around the label
the tool finds in it, and refused (nothing is saved) when the box holds no label.

The blue and the yellow differ in lightness as well as in colour, so the two layouts' boxes stay apart for colour-blind
eyes too. **Show boxes** shows both layouts' boxes at once, in the same colours, for three seconds. The boxes are saved
per window size in `PoE2-CX-Optimizer.ini`.

## Working without screen reading

The `Lib/Screen/` folder (the screen reading logic) is optional. Without it, **F6**, **Calibrate** and **Show boxes** are switched off, the window's
title says so, and rates come from **Fetch Rates** or **Edit Rates > Create**.

That's why the tool comes in two versions, a zip each in every release: `PoE2-CX-Optimizer.exe` with screen capture,
and `PoE2-CX-Optimizer-no-screen-capture.exe`, built without `Lib/Screen/` or its DLLs, which never reads the screen at all
(see [Installation](installation.md#compiled-version)). For the script version, deleting or renaming `Lib/Screen/` does the
same.

Screen reading depends on the game's current font and layout: [Screen reading](screen-reader.md#limits) covers this and
the other limits.
