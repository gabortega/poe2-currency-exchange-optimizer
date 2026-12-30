# Settings and saved data

## Settings in the `.ini` file

An `.ini` file is a simple settings file: `[Sections]` in square brackets, each followed by `Name=value` lines. It's
meant to be readable and editable in Notepad. Every setting meant for editing by hand is in the `[Settings]` section
of `PoE2-CX-Optimizer.ini`, next to the tool. The first start writes all of them there with their defaults, so the
file always lists every setting there is:

```ini
[Settings]
League=
OwnRatesExpiryInMinutes=10
KeyRead=F6
KeyToggle=F7
MaxTrades=3
StaleTyped=60
StaleApi=120
KeepDays=7
OutputCap=1000
PresetItems=Chaos Orb, Divine Orb, Exalted Orb
DefaultBuy=Exalted Orb
DefaultSell=Chaos Orb
```

Close the tool, change a value, save the file, and start the tool again for the change to take effect.

| Setting | Default | Meaning |
|---|---|---|
| `League` | empty | The league to fetch from GGG. Empty: the busiest league |
| `OwnRatesExpiryInMinutes` | `10` | How long an own rate takes precedence over a fetched one, in minutes (1 to 1440) |
| `KeyRead` / `KeyToggle` | `F6` / `F7` | The hotkeys that read the screen and show or hide the window, in [AutoHotkey's key names](https://www.autohotkey.com/docs/v2/KeyList.htm) |
| `MaxTrades` | `3` | The longest route considered. Every trade costs gold |
| `StaleTyped` / `StaleApi` | `60` / `120` | Minutes until a typed or a fetched rate counts as old |
| `KeepDays` | `7` | Saved rates older than this number of days are dropped at start |
| `OutputCap` | `1000` | Max stock from this number up is shown as `1000+` |
| `PresetItems` | Chaos Orb, Divine Orb, Exalted Orb | Always listed under Buy and Sell, separated by commas |
| `DefaultBuy` / `DefaultSell` | Exalted Orb / Chaos Orb | The items chosen at start-up, and when the chosen items leave the lists |

A value the tool can't use, such as a word where a number belongs, is ignored and the default applies instead. To go
back to a default, delete the line: the next start writes it again. Item names must be spelled as in the game.

Hotkeys are the exception: a key name AutoHotkey doesn't know, such as `F66`, stops the start-up with a message that
names the wrong key. **OK** closes the tool, so the file can be corrected; **Use default keys** sets `KeyRead` and
`KeyToggle` back to their defaults and starts the tool again.

A note on `MaxTrades`: every extra trade in a route adds its own gold cost and one more price that can move before the
trade is made, so longer routes need a bigger edge to be worth it. The number of routes to compare also grows quickly
with each extra step.

### The rest of the file

The tool writes every other section itself, so those are best left alone: `[Options]` holds the remembered choices of
the windows (such as the last Buy and Sell items, Loop, and the search columns of Edit Rates), `[Window]` the window
position, `[Content]` the league seen at the last start and when a new one was first seen, and `[Rates]`, `[Names]`,
`[LeagueStart]` and one section per screen size for calibration hold saved data. Section and key names are in
*PascalCase* (every word capitalised, no spaces), the usual style for AutoHotkey programs; the `.ini` itself ignores
case.

## Saved data

The tool writes these files next to `PoE2-CX-Optimizer.ahk`:

| File | Content |
|---|---|
| `PoE2-CX-Optimizer.ini` | Settings, own rates, options, window position, calibration, learned name pictures |
| `PoE2-CX-Optimizer-Excluded.txt` | Excluded rates, one direction per line |
| `PoE2-CX-Optimizer-API.txt` | The last fetched hour |
| `PoE2-CX-Optimizer-Debug.png` | The last screen area that could not be read |
| `Archived/PoE2-CX-Optimizer-History.csv` | One line for every pair read or typed |
| `Archived/API/<league>/` | The hourly GGG data, one CSV file per day, and `Hours.txt` with the hours already stored |
| `Content/Items.jsonl`, `Content/Icon/` | The item list and the icons (see [Item list and icons](content.md)) |
| `Content/Grids.bin` | The item pictures prepared for the screen reader, made at start-up from the icons; made again when the icons or the item list change |

The history files are CSV (*comma-separated values*): one row per line, with the columns separated by commas. Excel,
LibreOffice or a few lines of Python open them directly, which makes them handy for charting prices over a league.

**Clear** deletes the saved rates but keeps `Archived/`. **Open history** opens `Archived/`.
