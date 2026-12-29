# Content — Item List, Icons and Their Builder

**Module:** `src`
**Package / Namespace:** `src/Content/`
**Files:** `Build-Content.ahk`, `App.ico`; built and git-ignored: `Items.jsonl`, `Items.jsonl.bak`, `Icon/`

## Purpose

What the app needs besides code. Only `Build-Content.ahk` and `App.ico` are in the repository: the item list and the
icons are built on the user's machine (PoE2DB data is CC BY-NC-SA 3.0, the artwork is GGG's), so they are never
committed.

## `Build-Content.ahk`

**Role:** a program of its own (not `#Include`d). Builds `Items.jsonl`, then downloads the missing icons. The build
workflow also compiles it to `Build-Content.exe`, which the compiled app runs; everything it reads and writes is
relative to its own folder, so both forms behave the same.

**Modes** (`A_Args[1]`), a contract with `RequireContent` in `src/Lib/Icons.ahk`:

| Mode | Started by | `Items.jsonl` | Messages | Failure |
|---|---|---|---|---|
| (none) | the user, by double-click | rebuilt; asks before replacing an existing file | a summary at the end | a message box |
| `auto` | the app, content missing | built only if missing | progress only | exit code 1 |
| `league` | the app, new league, user said Yes | rebuilt without asking | progress only | exit code 1 |

**Steps:**

1. Downloads RePoE's `base_items.min.json` (needed for ids and for icon art).
2. **`BuildItems`**: reads PoE2DB's Currency Exchange page (`ReadPage`), matches each name to its ids (`ReadIds`,
   `ChooseId`), compares with the current file (`ReadOld`), and writes `Items.jsonl.new` → `Items.jsonl`, keeping
   `Items.jsonl.bak`. Fewer than 100 items found: stops without writing.
3. **`DownloadIcons`**: one PNG per id, named after the id's last part (`Icon\CurrencyModValues.png` for the Divine
   Orb), from the item's `dds_file` art; items sharing art get a copy; 30 ms between downloads; five failures in a row
   stop it. Writes `Icon\Complete.txt` with the item count when done. The app adds `Grids.bin` beside `Items.jsonl`, the icons as the
   screen reader compares them (`IconGrids` in `src/Lib/Screen/IconMatch.ahk`); it is made again when `Complete.txt`
   or `Items.jsonl` changes, so it never needs deleting.

**What the parser relies on** (a PoE2DB redesign breaks it):

- The item section runs from the first `<h5>` to the footer's first `<h5 class=`.
- `<h5>Category</h5>`, then `<div class="currency-exchange-subtitle">Group</div>`, then items as a link followed by
  `<span>gold</span>`. An item without a group takes its category as group.

**`ChooseId`** — several base items can share a name. It drops `QuestItem` classes, ids containing `Quest`, classes
ending `_OLD`; then prefers items that stack in the currency tab (`stack_size_currency_tab` > 0); then ids without
`Bench`; then the id the current file already has. A tie left over is reported as "several ids possible".

Checked with a Python port against the PoE2DB page and RePoE export of the time: it reproduced all 728
lines of the previous file exactly, and every id even without the previous file. The AutoHotkey script has since run on
the development machine: `Items.jsonl` with 728 items, 728 icons, `Icon/Complete.txt` at 728.

## `Items.jsonl`

One JSON object per line. The first line is metadata (`source`, `fetched`, `license`, `items`, `id`); every other line:

| Field | Type | Description |
|---|---|---|
| `name` | string | the name in the game, unique |
| `id` | string | the exchange API's item id without `Metadata/Items/`; also names the icon |
| `category` | string | the Currency Exchange section, such as `Essences` |
| `group` | string | the subsection, such as `Lesser Essences` |
| `gold` | integer | gold charged per item bought |

Read by `LoadItems` (`src/Lib/Core.ahk`) with regular expressions, line by line: keep one item per line and these exact
key names. Its `gold` is the only gold cost the app uses (the screen isn't read for it; an old `[Gold]` in the `.ini` is
ignored).

## Dependencies

- **Consumed by:** `RequireContent` (`src/Lib/Icons.ahk`) runs the script; `LoadItems` (`src/Lib/Core.ahk`) reads
  `Items.jsonl`; `ItemIcon` (`src/Lib/Icons.ahk`) reads `Icon/`; `TraySetIcon` uses `App.ico`.
- **Depends on:** `https://poe2db.tw/us/Currency_Exchange`, `https://repoe-fork.github.io/poe2/base_items.min.json` and
  the art under `https://repoe-fork.github.io/poe2/`.
