# Content — Item List, Icons and Their Builder

**Module:** `src`
**Package / Namespace:** `src/Content/`
**Files:** `Build-Content.ahk`, `Build-KeyNames.ahk`, `App.ico`, `KeyboardNames.png` and `KeyboardNames.txt`, `GamepadNames.png` and `GamepadNames.txt` (drawn by `Build-KeyNames.ahk`, committed); built and git-ignored: `Items.jsonl`, `Items.jsonl.bak`, `Icon/`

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

Up to date, `Items.jsonl` is left as it is but gets the current time (`FileSetTime`): the app compares it with
`[Content] LeagueSeen` (`ItemsBehindLeague`, `src/Lib/Screen/Names.ahk`), and would otherwise keep the reader's name
drawings off for the league. `Build-KeyNames` takes `league` too (started by `RequireContent` after a successful
update): only its last message changes (the drawings are used as the app opens).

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

On the development machine the script builds `Items.jsonl` with 728 items, 728 icons and `Icon/Complete.txt` at 728;
CI builds them the same way (`content-tests.yml`, `Build-Content.ahk auto`), cached for the week.

## `Build-KeyNames.ahk`

- Developer mode on Windows, from the repository root, with the usual content and DLLs present:
  `"C:\Program Files\AutoHotkey\v2\AutoHotkey64.exe" src\Content\Build-KeyNames.ahk glyphs "path\to\fontin_pc.zip"`.
  `SaveGlyphs` writes only `src/Lib/Screen/KeyboardGlyphs.h` (Fontin Regular, the six `KeyboardSizes`) and
  `GamepadGlyphs.h` (Fontin SmallCaps, the six `GamepadSizes`), both committed. `Draw` and `GlyphColumns` pack each
  character at each size with its rounded advance and three 17-row bit planes per column.
  Keep the sizes, cut-offs and baseline positions in sync with `Names.c`. Rebuild with `Build-DLLs.cmd`
  and run both screen suites. The normal league update doesn't regenerate this header: after one,
  `Test_KeyboardGlyphsComplete` and `Test_GamepadGlyphsComplete` name any character of `Items.jsonl` the tables lack.

**Role:** draws every item name of `Items.jsonl`, levels included (728, every character in both faces;
`Test_GamepadNamesComplete`), as the keyboard-and-mouse layout shows it, into `KeyboardNames.png` and
`KeyboardNames.txt`, and as the controller layout shows it, into `GamepadNames.png` and `GamepadNames.txt`. Both pairs are here in `Content`, beside the item
list, in `src` and in the package alike; `Pixels.dll` is loaded from `Lib\Screen` (the package's root when compiled).
The pairs are committed and made again after a league adds items: by the new-league prompt (`RequireContent`), or by
the user (`docs/content.md`). Compiled by `build.yml` to `Content\Build-KeyNames.exe`.

- **Flow:** checks `Items.jsonl` (exit 3) and `Pixels.dll` (exit 1), then asks for Fontin. The prompt links to
  https://www.exljbris.com/fontin.html and the **PC (OpenType)** download, `fontin_pc.zip`. Then `FileSelect` for the
  zip (or a folder of `.otf` files; OpenType only, a user decision), and the drawing of both sets, about 2.9 s. Exit
  codes: 0 drawn, 1 cancelled or failed, 2 no Fontin Regular or SmallCaps in the file chosen, 3 no item list. Nothing
  is written before every name is drawn; the same input gives the same files, byte for byte.
- **`OpenFontin`, `Face`:** a zip is unpacked by `Shell.Application` into `A_Temp`, kept until exit (DirectWrite reads
  the files as it draws; `OnExit` deletes it). The font files go in a font set of their own (`IDWriteFactory5`, nothing
  installed). `Face(fontin, family)` takes a face from it: Fontin for the keyboard layout, Fontin SmallCaps for the
  controller layout; each upright, weight under 600 (both say Medium, 500), not simulated. Calls are `ComCall` by vtable
  index, each named in a comment; `dwrite` and `d2d1` are loaded with `LoadLibrary` first, as `DllCall` would otherwise
  free them after the call.
- **`Draw`:** one DirectWrite text layout per character, at whole-pixel steps (rounded advances), each at its own
  fractional bearing, as the game places them (no kerning or ligatures). Drawn by Direct2D on a WIC bitmap 6 times
  wider and 4 times taller than at 1080p with no anti-aliasing (outline rendering, no grid fitting, aliased; a fixed
  `SetTransform` keeps 4 of 6 rows), averaged down by WIC's Fant scaler, grey = 255 x coverage ^ 0.6. The game smooths
  up and down as well as across but leaves the faint rows above and below a line dark, as fewer samples up and down
  than across do. The first baseline on a whole pixel, the next lines round(size x 1.155) below. Each drawing is
  cropped to its ink (grey over 40) and 2 px (`Pixels.dll`'s `InkBox`); the grey table and the crop are applied in C
  (`GrayLevels`). `centred` centres every line on the widest (Floor), for the controller layout.
- **`Layouts`** (keyboard and mouse), measured on the 389 keyboard pictures: Fontin Regular, 16.6 px. Widths are sums
  of rounded advances (`LineWidth`). A line breaks where it would reach 168 (`Wrapped`: on all 596 clearly split sides
  167 fits and 168 doesn't). The size follows from the one-line width at full size: up to 251, 16.6; up to 266, 15.7;
  280, 14.8; 304, 13.92; 324, 13.0; wider, 12.1. Measured on the 71 names over 200 wide in the saved pictures and the
  screenshots of 30 December (17 shrunk), each drawn at 12.00 to 16.80 and cut into runs of the same rounded advances
  and line breaks: the bands by width don't overlap, and each size lies in the best-fitting run of every name of its
  band. 13.92, not 13.9: Hedgewitch Assandra's Rune of Wisdom's advances change at 13.91, and it fits from there; at
  13.92 its width is 252, so no limit on the width at each size (the earlier rule, over 251 shrink 0.9 more) holds. Two-line baselines are round(size x 1.155) apart at every size (the 263 sides
  of two lines). Every word after a line's first, on the 598 named sides, sits where it is drawn (`Test_KeyboardWordPlaces`);
  the right name leads every group of several by 0.082 at least (`Test_KeyboardDrawings`).
- **`GamepadLayouts`** (controller): Fontin SmallCaps, every line centred. The size follows from the one-line width at
  full size, 19.25 (fractional advances): up to 264.6, 19.25; up to 272.8, 18.375; 288.4, 17.5; 299.8, 16.5; 322.4,
  15.75; 347.2, 14.75; wider, 14.75 broken where a line would pass 263 (the long Zarokh's keys). The sizes come from the
  letters whose rounded advance changes between neighbouring sizes: M, Q and Y put 18.375, not 18.25 (Thane Myrk's,
  Quipolatl's, otherwise 1 px off from that letter on); U puts 14.75, not 14.875 (Uromoti's); 16.5 or 16.625 moves no
  letter of the names measured. Measured on the 126
  one-line names over 240 wide in the saved controller pictures and the screenshots of 30 December, each name's size by
  its best fit: the bands don't overlap, the widths taken halfway between the widest of one and the narrowest of the
  next; no single limit on the width at each size explains them. On those screenshots the drawings name every
  controller side whose picture leaves several names, and no letter of any of the 963 named sides sits a pixel off its
  neighbours; on the saved pictures every group of several is named right, never another name.
- **Speed** (5 runs, median): 2.9 s in all: the font 0.32 s (the zip unpacked), drawing 2.49 s (728 names in both
  layouts), saving 0.14 s.
- **`SaveDrawings`:** shelf-packed rows 1024 px wide, saved by GDI+ as a 24-bit PNG (no alpha); the index in UTF-8,
  its header naming the layout and the face.
- **`ItemNames`:** reads `Items.jsonl` with `FileRead(path, "UTF-8")`, so accented names keep their accents
  (`Test_KeyboardDrawingAccents`).
- **Tests:** the UI suite (`Test_KeyNamesNoItems`, `Test_KeyNamesNoFont`, `Test_KeyNamesNoPixels`), the screen suite
  (`Test_InkBox`, `Test_GrayLevels`, `Test_KeyboardDrawingAccents` and `Test_GamepadNamesComplete` on the committed pairs),
  with no font and no network. A real drawing needs Fontin, which no runner has.
- **Credit:** Fontin is "a font by Jos Buivenga (exljbris) -> www.exljbris.com", in both indexes' headers, README.md
  and `docs/index.md`, as the EULA asks.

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
key names. Its `gold` is the only gold cost the app uses (the screen isn't read for it).

## Dependencies

- **Consumed by:** `RequireContent` (`src/Lib/Icons.ahk`) runs the script; `LoadItems` (`src/Lib/Core.ahk`) reads
  `Items.jsonl`; `ItemIcon` (`src/Lib/Icons.ahk`) reads `Icon/`; `TraySetIcon` uses `App.ico`.
- **Depends on:** `https://poe2db.tw/us/Currency_Exchange`, `https://repoe-fork.github.io/poe2/base_items.min.json` and
  the art under `https://repoe-fork.github.io/poe2/`.
