# Item list and icons

The tool needs two kinds of content in `Content/`: a list of every item the Currency Exchange trades, and a picture of
each one. Neither is part of the repository: PoE2DB's data comes with license conditions (CC BY-NC-SA 3.0) and the
artwork belongs to GGG, so instead of shipping them, `Content/Build-Content.ahk` builds both on the user's own computer.

| Content | Source |
|---|---|
| `Items.jsonl`: names, categories, groups and gold costs | The [Currency Exchange page of PoE2DB](https://poe2db.tw/us/Currency_Exchange) |
| `Items.jsonl`: the item identifiers of the exchange API | The game data export of [RePoE](https://repoe-fork.github.io/poe2) |
| `Icon/`: one picture per item | RePoE |

PoE2DB is a fan-run database of the game's items. RePoE is a project that extracts the game's own data files and
publishes them as JSON. The tool needs both: PoE2DB knows how the exchange groups items and what they cost in gold, and
RePoE knows the internal *identifier* GGG's API uses for each item (for example `Currency/CurrencyModValues` for the
Divine Orb), which is how a fetched rate gets matched to the right name.

## When the content is built

- **Content missing:** at start-up, when `Items.jsonl` or any icon is missing, the tool asks to download it and builds
  it before the window opens.
- **New league:** at start-up, the tool reads GGG's league list. When the league has changed since the last start, the
  tool offers to update the item list and the icons, then to draw the names for the screen reader again (see
  [below](#item-names-for-the-screen-reader)), once per league. **No** skips the update for that league. Until the item
  list is built again, the screen reader doesn't compare whole names with the drawings: an item the league added would be
  missing from the list, and the drawing of a look-alike could be taken for it. It reads the names letter by letter
  instead. Starting `Content/Build-Content.ahk` by hand later counts too. Without a connection, the check is skipped.
- **Items added during a league:** starting `Content/Build-Content.ahk` by hand rebuilds `Items.jsonl`. The script
  lists the new, changed and removed items, and only replaces the file after confirmation. It then downloads the
  missing icons. The tool picks up the new list after a restart.

!!! note "Early in a league"
    At the start of a league, PoE2DB may not list the new items yet. An update accepted on the first day counts the
    league as done. Running `Content/Build-Content.ahk/.exe` by hand a few days later adds the items that were missing.

## Item names for the screen reader

The screen reader recognises item names in the keyboard-and-mouse layout by comparing them with drawings of every
name in the game's font, Fontin (see
[The keyboard-and-mouse layout](screen-reader.md#the-keyboard-and-mouse-layout)). The drawings, `KeyboardNames.png` and its
index `KeyboardNames.txt`, come with the tool, so nothing needs doing at first. The same names are also drawn as the
controller layout shows them (`GamepadNames.png` and `GamepadNames.txt`: in Fontin SmallCaps, centred, shrunk in steps
of 0.875 px), which the reader compares with that layout's names. An item added to the game later has no
drawing: the reader reads it letter by letter instead and may ask about it once. `Content/Build-KeyNames.ahk` (or
`.exe`) draws every name of the current item list again:

1. It first checks that the item list exists. After a new league, update the item list before running it. When the
   update is accepted at start-up, the tool starts it right after the item list and icons.
2. It asks for the font, which can't be shipped with the tool. **Yes** opens
   [exljbris's Fontin page](https://www.exljbris.com/fontin.html). There, under *Free download*, the **PC (OpenType)**
   download gives `fontin_pc.zip`.
3. In the file window that follows, choose the zip. It needn't be unpacked, and the font isn't installed. It holds
   both faces the drawings need, Fontin Regular and Fontin SmallCaps.
4. The drawing takes a few seconds. The files are replaced only when every name was drawn, and the tool uses them
   from its next start (started by the tool itself, as it opens).

Only the OpenType download is used: the game's layout was measured with it, and it reproduces the shipped drawings
exactly. The page's other downloads, *PC (TTF)* and *Mac (Type1)*, are refused.

## Safety

- When `Items.jsonl` is replaced, the previous file is kept as `Items.jsonl.bak`.
- When fewer than 100 items are found on PoE2DB, the page has most likely changed its layout, and the script writes
  nothing rather than a broken list.
- Icons already present are kept.

## The item list format

`Items.jsonl` is in *JSON Lines* format: one JSON object per line. JSON is a common text format for structured data,
with `"key": value` pairs inside curly braces. One object per line makes the file easy to read and to edit a line at a
time. The first line holds the source, the date and the license. Every other line is one item:

```json
{"name": "Divine Orb", "id": "Currency/CurrencyModValues", "category": "Currency", "group": "Currency", "gold": 800}
```

| Field | Content |
|---|---|
| `name` | The name in the game |
| `id` | The item identifier of the exchange API, without the leading `Metadata/Items/` |
| `category` | The section on the Currency Exchange, such as Essences |
| `group` | The subsection, such as Lesser Essences |
| `gold` | The gold charged per item bought |

The file can also be edited by hand. Its gold costs are the only ones the tool uses: the screen isn't read for gold.
