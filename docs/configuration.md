# Settings and saved data

## Settings in the script

The settings are at the top of `PoE2-CX-Optimizer.ahk`. A change takes effect at the next start.

| Setting | Default | Meaning |
|---|---|---|
| `KeyRead` / `KeyToggle` | `F6` / `F7` | The hotkeys that read the screen and show or hide the window |
| `MaxTrades` | `3` | The longest route considered. Every trade costs gold |
| `MinEdge` | `1.0` | The percentage by which a route must beat the direct trade to be named best |
| `StaleTyped` / `StaleApi` | `60` / `120` | Minutes until a typed or a fetched rate counts as old |
| `KeepDays` | `7` | Saved rates older than this number of days are dropped at start |
| `OutputCap` | `1000` | Max stock from this number up is shown as `1000+` |
| `PresetItems` | Chaos Orb, Divine Orb, Exalted Orb | Always listed under Buy and Sell |
| `DefaultBuy` / `DefaultSell` | Exalted Orb / Chaos Orb | The items chosen at start-up, and when the chosen items leave the lists |

## Options in the `.ini` file

`PoE2-CX-Optimizer.ini` holds two options for editing by hand, under `[options]`:

| Option | Meaning |
|---|---|
| `league=` | The league to fetch from GGG. Empty: the busiest league |
| `own rate minutes=` | How long an own rate takes precedence over a fetched one. Default: 10 |

The tool writes every other entry itself, such as the remembered choices of the windows. The league seen at the last
start is stored under `[content] league`.

## Saved data

The tool writes these files next to `PoE2-CX-Optimizer.ahk`:

| File | Content |
|---|---|
| `PoE2-CX-Optimizer.ini` | Own rates, options, window position, excluded routes, calibration, gold costs read from the game |
| `PoE2-CX-Optimizer-excluded.txt` | Excluded rates, one direction per line |
| `PoE2-CX-Optimizer-api.txt` | The last fetched hour |
| `PoE2-CX-Optimizer-debug.png` | The last screen area that could not be read |
| `archived/PoE2-CX-Optimizer-history.csv` | One line for every pair read or typed |
| `archived/api/<league>/` | The hourly GGG data, one CSV file per day, and `hours.txt` with the hours already stored |
| `content/items.jsonl`, `content/icon/` | The item list and the icons (see [Item list and icons](content.md)) |

**Clear** deletes the saved rates but keeps `archived/`. **Open history** opens `archived/`.
