# UI — The Windows

**Module:** `src`
**Package / Namespace:** `src/Lib/UI/` (the same global AutoHotkey namespace as the rest of `Lib/`)
**Files:** `MainWindow.ahk`, `RouteTable.ahk`, `RouteDetail.ahk`, `EditRates.ahk`, `CreateRate.ahk`, `AskName.ahk`

## Purpose

What the user sees and clicks: one file per window or view, named after it. Each shows what `Core.ahk` has stored and
what `Routing.ahk` works out, and passes clicks on. None runs code as it loads: the main script includes all six by
library name (`#Include <UI\MainWindow>` and so on) and calls `BuildWindow` at start-up.

Code that more than one of these files uses belongs in `Core.ahk` (the wording shared by the windows, `AddFrame`,
`ShowOverApp`, `TypedRow`), not in one of them.

## Files / Functions

**Concurrency:** AutoHotkey runs one thread, but a timer (`RefreshAges`, every 15 s) or a click can interrupt a
function halfway. Functions that fill or loop over a table use `Critical`; `RenderTable` and `FillRates` also run
inside a fetch, so they put the earlier state back.

### `MainWindow.ahk`

**Role:** the main window: the Buy and Sell lists, the settings row (rate gap, loops, Average, Max gold per trade),
the frames and resizing, the status line, and the invalid-hotkey message.

- **`BuildWindow()`** — creates the window and its controls; registers `TickInput` (`EditRates.ahk`) for the tickboxes.
- **`SetStatus(text)`** — the status line; called by Core, Api, History and the screen reader.
- **`StartText()`** — the first status message, which says why screen capture is off when `Reader` is 0.
- **`AskDefaultKeys(err)`** — the invalid-hotkey message: OK exits, Use default keys rewrites them and `Reload`s.
- **`AddItem`**, **`AddItems`**, **`ResetItems`**, **`SelectItems`** — the Buy and Sell lists, called by Core and Api.
- **`ToggleWindow`**, **`SavePosition`**, **`OpenHelp`** — the hotkey, the saved position, the Help button.
  `ToggleWindow` toggles between this window and the game: it brings the window forward (`WinActivate`: Windows keeps
  a background app from taking the focus with `Show` alone), and pressed again activates the game (`GameTitle`,
  restored if minimised), or without the game the window that had the focus before, and only then hides this window:
  the app in front can hand the focus on, a hidden one can't (`Test_ToggleFocus`). Brought forward, the windows
  repaint while the hotkey's thread runs, when the app's own drawing (`DrawCell`, `DrawComboLine`, `DrawRichText`)
  isn't called: the tables showed plain rows without pictures until a click. `RepaintWindows`, on a timer once the
  thread is over, paints every visible window of the app again (`Test_ToggleIcons`).

**Window widths belong together:** one constant, `W` in `BuildWindow` (1252, set by the row under the table: three
buttons, both tickboxes with their fields, the page buttons); the frames are `W + 20`, the page buttons at
`18 + W - 286`, the tickboxes centred at `18 + (W - 640) / 2`, the Buy and Sell lists `(W - 102) / 2` each.

### `RouteTable.ahk`

**Role:** the route table: filling, paging, sorting, the Age column.

- **`RenderTable()`** — finds the routes (`FindRoutes`, `SplitByStock`, `LimitGold`) and refills the table; called by
  Core, Api and the other windows whenever rates or choices change.
- **`RefreshAges()`** — every 15 s: the Age column, and the route details through `ShowSummary`.
- **`SortBy(column)`**, **`PickRow(...)`** — header clicks (the first puts the most useful end on top), the picked row.

**Columns are hard-coded by number:** titles (`ColumnTitles`), widths (`SizeColumns`), sort keys (`SortKey`), the Age
column in `RefreshAges`, and `RouteCell`. Change them together. The table has 9 columns, Route first.

### `RouteDetail.ahk`

**Role:** the route in detail, below the table.

- **`ShowSummary()`** — describes `PickedRoute` (set by `PickRow` on a click or arrow key, kept across refills by
  `RouteKey`) or the top row: `RouteHead` (result, then what to check: fetched, `?`, old, `~`) and the table of trades
  (`StepList`, a second ListView: `NoSort NoSortHdr`, so the trades keep their order and the headers are not buttons;
  8 columns Trade step, Sell, Buy, Ratio, In stock, Gold, Source, Note). `StepRows` builds the rows, `FillSteps` fills them
  only when they change, `StepCell` draws the icons of Sell, Buy and In stock.

**Every item in the route details has its picture before its name** (a user rule). The lines `TxtRoute`, `TxtMin`,
`TxtWarn` are owner-drawn (`+0xD`, `RichText`/`SetRich`/`DrawRichText` in Icons.ahk): their wording marks each item
with `Named(item)` (`RouteNamed` for a route), and the control's own text is `PlainText` of it, so the UI tests and
anything else reading the window see plain words. Lines are one picture high (24) and cut with "...", never wrapped.
Every amount of an item there carries an x, as in the Trades column: `20x Chaos`, and `Times` turns `1000+` into
`1000x+` (a user rule).

### `EditRates.ahk`

**Role:** the Edit Rates window: every saved rate, one line per direction, with search, paging, Exclude ticks,
editing, deleting and refreshing.

- **`ShowRates()`** — opens it. Edits, deletions, refreshes (`pending`) and Exclude ticks (`ticks`) wait until OK or
  Apply; Cancel drops them. Fetched rates can't be edited, deleted or refreshed, only excluded (`IsFetched`).
- **`TickInput(wParam, lParam, msg, hwnd)`** — the clicks on the tickboxes at the right of the Exclude? column, drawn
  by `DrawCell` (Icons.ahk); `ShowHeaderTick` draws the header's. Windows only supports tickboxes at the left.
- **`RateCell(row, column)`** — the icons of its Get and Give columns. Its columns are numbered too: change them with
  `SizeRateColumns` and `RateSortKey`.
- **Search** — `[Options] SearchIn` (`LoadSearchIn`, `ToggleSearchIn`): Buying, Selling, Group (buy), Group (sell).

### `CreateRate.ahk`

**Role:** the Create Rate dialog: a pair typed as the exchange shows it, in the same layout as the game. Stays open
after saving, so several pairs can be entered in a row.

- **`ManualEntry()`** — opens it, from Edit Rates. Names are validated strictly (`ListedName`, `NotListed`, which
  suggests the nearest name); rows through `TypedRow` (Core); saved through `StoreRead(..., typed := true)`.

### `AskName.ahk`

**Role:** the New item dialog, opened by the screen reader when a name is unclear.

- **`AskName(side, suggestion, warning := "")`** → the chosen name, or "" when closed. Not themed dark yet (an idea
  offered, see the root `AGENTS.md`).

## Dependencies

- **Consumed by:** `src/PoE2-CX-Optimizer.ahk` (start-up, hotkeys), `Core.ahk` (`SetStatus`, `AddItem`, `RenderTable`,
  `SelectItems`, `ResetItems`), `Api.ahk` and `History.ahk` (`SetStatus`, `AddItems`, `RenderTable`), `Screen/`
  (`SetStatus`, `AskName`); the UI tests (`tests/Lib/UITests.ahk`) drive the windows.
- **Depends on:** each other (the main window opens Edit Rates, which opens Create Rate), `Core.ahk`, `Routing.ahk`,
  `Icons.ahk` (icons, owner-drawn lines and cells), `Api.ahk` (`FetchRates`).
