# Item list and icons

The tool needs two kinds of content in `content/`: a list of every item the Currency Exchange trades, and a picture of
each one. Neither is part of the repository: PoE2DB's data comes with license conditions (CC BY-NC-SA 3.0) and the
artwork belongs to GGG, so instead of shipping them, `content/Build-Content.ahk` builds both on the user's own computer.

| Content | Source |
|---|---|
| `items.jsonl`: names, categories, groups and gold costs | The [Currency Exchange page of PoE2DB](https://poe2db.tw/us/Currency_Exchange) |
| `items.jsonl`: the item identifiers of the exchange API | The game data export of [RePoE](https://repoe-fork.github.io/poe2) |
| `icon/`: one picture per item | RePoE |

PoE2DB is a fan-run database of the game's items. RePoE is a project that extracts the game's own data files and
publishes them as JSON. The tool needs both: PoE2DB knows how the exchange groups items and what they cost in gold, and
RePoE knows the internal *identifier* GGG's API uses for each item (for example `Currency/CurrencyModValues` for the
Divine Orb), which is how a fetched rate gets matched to the right name.

## When the content is built

- **Content missing:** at start-up, when `items.jsonl` or any icon is missing, the tool asks to download it and builds
  it before the window opens.
- **New league:** at start-up, the tool reads GGG's league list. When the league has changed since the last start, the
  tool offers to update the item list and the icons, once per league. **No** skips the update for that league. Without
  a connection, the check is skipped.
- **Items added during a league:** starting `content/Build-Content.ahk` by hand rebuilds `items.jsonl`. The script
  lists the new, changed and removed items, and only replaces the file after confirmation. It then downloads the
  missing icons. The tool picks up the new list after a restart.

!!! note "Early in a league"
    At the start of a league, PoE2DB may not list the new items yet. An update accepted on the first day counts the
    league as done. Running `content/Build-Content.ahk/.exe` by hand a few days later adds the items that were missing.

## Safety

- When `items.jsonl` is replaced, the previous file is kept as `items.jsonl.bak`.
- When fewer than 100 items are found on PoE2DB, the page has most likely changed its layout, and the script writes
  nothing rather than a broken list.
- Icons already present are kept.

## The item list format

`items.jsonl` is in *JSON Lines* format: one JSON object per line. JSON is a common text format for structured data,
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

The file can also be edited by hand. Gold costs read from the game win over the ones in the file.
