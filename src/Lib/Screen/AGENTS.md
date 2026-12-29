# Screen — The Optional Screen Reader

**Module:** `src`
**Package / Namespace:** `src/Lib/Screen/` (the same global AutoHotkey namespace as the rest of `Lib/`)
**Files:** `Reader.ahk`, `Constants.ahk`, `Names.ahk`, `Numbers.ahk`, `Capture.ahk`, `IconMatch.ahk`, `Calibration.ahk`;
`Pixels.c`, `Names.c`, `Numbers.c`, each with its header (`Pixels.h`, `Names.h`, `Numbers.h`: its exports), and the
header they share, `Glyph.h`; `Build-DLLs.cmd` at the repository's root builds `Pixels.dll`, `Names.dll` and
`Numbers.dll` (git-ignored); `lint/clang_tidy.py` lints them

**The three DLLs** — the reader's loops in C, all required: `Reader.ahk` loads them (beside their `.c`, or beside the
exe when compiled) and leaves `Reader` at 0 if any is missing (`ScreenDllMissing` holds their names; the start text
names them, `Test_NoPixels`, `Test_NoLetterDigitDlls`). MSVC with `/MT`: each needs only `KERNEL32.dll`; x64, so 64-bit
AutoHotkey. `Glyph.h` holds what they share, one copy: `ShrinkGrid` (Pixels.dll's `Shrink`), `BrightBox`, the
records the AutoHotkey code packs for them, and the constants of a shape (8 x 10 levels). The records, each made by
one AutoHotkey function: `Picture` (brightness values, width, height; `PicturePack`, `Numbers.ahk`), `Box` (x1, y1, x2,
y2; `BoxPack`), `Grid` (columns, rows, levels; in `ShrinkShape`), `Shape` (88 bytes: 80 levels, width, character;
`ShapePack`, `Names.ahk`) and `ShapeTable` (the shapes, their count, the error limit; `ShapeTablePack`). `Reader.ahk`
packs the shapes once: `LetterPack` and `LetterTable`, `DigitPack` and `DigitTable`. `Pixels.h` adds `IconSizes` and
`IconSet` (`CoarseError`, `IconGroup` in `IconMatch.ahk`). Related arguments travel in these records so that no two
neighbouring parameters can be swapped (clang-tidy).

- **Pixels.dll** — called by `GrayPixels`, `FindShapes`, `ShrinkShape`, `CoarseGrid`, `CoarseError` and
  `GridError`; `IconGroup` scores every icon in one call (`IconErrors`, on `IconPack`). `Shapes`' flood fill is in two
  helpers (`Flood`, `PushNeighbours`).
- **Names.dll** — `ReadPart` (`SplitPart`, `MatchLetter` inside): a letter part read as 1 to 4 letters against
  `LetterShapes`, with every cut. `SplitPart` fills a table, one level of letters at a time (`FillSplit`), rather than
  recursing: each reading of n letters is the first best cut of one letter and n - 1 after it, so the readings are
  those of the recursion. The letters of a read take 2.9 ms on average (controller) and 1.3 to 1.4 ms (keyboard).
- **Numbers.dll** — `MatchDigit` and `MatchPair` (`BrightPart` inside) against `DigitShapes`. The numbers of a read take
  5.0 to 6.6 ms on average (controller) and 1.7 to 2.0 ms (keyboard).

A whole read of a saved picture (no capture) takes 13.8 to 15.9 ms on average on the controller layout and 8.2 to
9.8 ms on the keyboard one (two runs), measured with no learned name prints, so every name the picture leaves open is read
by its letters. A change to a `.c` file must keep every value its caller gets: the screen tests check them on all 633
saved pictures; a rewrite is also compared with the code it rewrites, value for value, part by part.

## Purpose

Reads the Currency Exchange from the screen when the user presses F6: both item names, the Market Ratio, the first
rows of Available and Competing Trades with their stock. Two layouts of the exchange: the controller one (`DoRead`)
and the keyboard-and-mouse one (`ReadKeyLayout`: one popup list, shown while the mouse is over Market Ratio, no
Competing Trades). Gold is never read: it comes from `Items.jsonl` (PoE2DB) only (a user decision). Written for this app:
general OCR libraries (Descolada's among them) return nothing for the game's text.

**Optional:** the main script includes `Reader.ahk` with `#Include "*i %A_ScriptDir%\Lib\Screen\Reader.ahk"`, and
`Reader.ahk` includes the other files by `%A_LineFile%\..`. Without the folder, `Reader` stays 0 and the app says that
screen capture and F6 are off. The rest of the app reaches this folder only through `Reader`; a direct call loads
without error but fails when it runs, so CI loads the app without the folder under `#Warn VarUnset`. The build makes
`PoE2-CX-Optimizer-no-screen-capture.exe` without it.

**Rules:** read the screen only when the user presses F6, one capture per press, never on a timer; never send a key or
click to the game.

The user's explanation of all this is `docs/screen-reader.md`: keep it in step when the reading or its checks change.

## Files / Functions

**Concurrency:** `ReadExchange` ignores a second F6 while a read is running (`busy`).

### `Reader.ahk`

**Role:** the entry point, and the only file that runs code as it loads, in this order: the `Reader` global
(`{read, calibrate, showBoxes}`), the `Constants.ahk` include first (the rest reads its globals), the other includes,
the letter shapes split into lists, then `LoadNamePrints` (the learned prints from `[Names]` in the `.ini`, which is why
the tests set `IniPath` before including it).

- **`ReadExchange()`** → `Reader.read`: runs `DoRead`, reports a failure in the status line.
- **`DoRead()`** — one capture (`CaptureGame`); the "I Want" label (`LooksLike` with `KeyLabelPrint`) means the
  keyboard-and-mouse layout (`ReadKeyLayout`; 0 to 1 from it on 71 such screenshots, no text there in 126 of 128
  controller ones). Otherwise the boxes
  (`LoadBoxes`), the names (`ReadName`), the rows (`ReadRows`), the Market Ratio, and `StoreRead` (Core). **"Item Not Set"** (F6 before an item is chosen):
  `ReadName` gives "" and sets `&notSet` when the letters read match it; `DoRead` then names the side to choose and
  stores nothing. It reads clearly, so without that check it passed as a new unlisted item. **A covered picture** (a
  tooltip or the cursor over it): `ReadName` gives "" and sets `&covered` when no icon matches; `DoRead` then says
  which side's picture to clear (`CoveredText`), stores nothing and asks nothing. **Both lists empty:** stored as no
  trades in both directions (`StoreRead` with `noAvail` and `noComp`) only when Market Ratio says "No Stock"
  (`LooksLike` with `NoStockPrint`, the keyboard layout's picture, which fits this layout too: all 183 saved controller
  pictures without a ratio matched it at 48, every one with a ratio failed it); otherwise the lists may still be
  loading, and nothing is stored.
- **`ReadKeyLayout(frame, boxes, cw, ch)`** — the keyboard-and-mouse layout: the popup's rows (`KeyRowStep`,
  `KeyStockCuts`); "No Stock" in place of Market Ratio (`NoStockPrint`) is stored as nobody offering (`noAvail`);
  a ratio without the popup: the status asks to hover Market Ratio and nothing is stored. The names as in `DoRead`,
  with the keyboard icon offsets. `StoreRead(..., oneSide := true)`: the saved reverse rate is kept, not dropped.

### `Constants.ahk`

**Role:** the built-in data, measured from screenshots; no functions.

| Global | Content |
|---|---|
| `RowStep`, `BoxNames`, `RefBoxes` | the controller layout's 7 boxes (names, Market Ratio, first row of each list) as x, y, width, height on a 1920x1080 window, the distance between rows; calibratable |
| `KeyRowStep`, `KeyBoxes`, `KeyStockCuts` | the keyboard-and-mouse layout's boxes (16:9 only, not calibrated), the popup's row distance, the cut-offs for its darker stock digits |
| `IconGridSize`, `IconCoarseSize`, `MaxIconError`, `IconGroupGap`, `IconOffsets` | item pictures: grid size, the error above which no icon matches, the gap within which icons count as one picture, and where the picture is from each layout's name box |
| `DigitShapes`, `MaxShapeError` | the game's digits as 8x10 brightness grids (several per digit, split by `\|`); the error above which a shape is rejected |
| `LetterShapes` | letter, 8x10 grid, width in twentieths of the height; capitals and small capitals, Q, Z, J, the digits and brackets of a gem's level. A shape taken from a picture is named in a comment above it |
| `NamePrints`, `MaxNameError` | the most common names as 64x11 pictures; learned ones are added from the `.ini` |
| `KeyDigitShapes`, `MaxKeyDigitError` | the ten digits of a level in the keyboard-and-mouse font, as `LetterShapes`, each from the saved picture named beside it; 600: the 142 saved digits matched their own within 379, another at 909 or more |

A game update that changes the font or the layout needs new data here, checked with the game open.

### `Names.ahk`

**Role:** the item names under Buying and Selling.

- **`ReadName(frame, box, iconBox, side, ch, &notSet, &covered, levelDigits)`** — both layouts, in this order: a known name print
  (`NamePrint`, `MatchName`); the item's picture (`IconGroup`), whose group of one is the answer without the letters
  (227 of 502 named controller sides; the letters, in `Names.dll`, take a few ms); else the letters (`ReadLetters`, not in
  the keyboard-and-mouse layout, where the digits come first), checked for "Item Not Set" (an empty slot looks like a
  dark icon and matched 18 items, never one: `Test_EmptySlotGroup`), then `NameFromLetters` in that group. No icon matching is a covered picture (`&covered`, ""): every clear picture saved matched one (worst 22.8
  against `MaxIconError` 23), the hidden ones 26.8 and over. Without icons at all, the letters among all names. With
  `levelDigits` (the keyboard-and-mouse layout) and a group of levels, `KeyLevel` reads the digits of the name's second
  line, `(Level 13)`, against `KeyDigitShapes`, and the group's name with that level is the answer. `MatchName` skips
  names with a level: the same name read twice differed by up to 4, two levels of a gem by as little as 3.
- **`NameFromLetters(seen, side, print, ch, group := 0)`** — a group of one is the answer; else a clear name in the
  group (or the list), then, in a group, the closest by edits if 3 clear of the next (`NameInGroup`, for the
  keyboard-and-mouse font); a clear unlisted name (`ResolveName`, only without a group); or `AskName`, offering the
  group, for a level not spelled exactly (a level spelled letter for letter is named: 94 of 94 in the controller layout,
  a user decision), a name one letter from another (`FuzzyMatcher`'s `unclear`) or an
  unclear reading. Split from `ReadName` so the tests can give it a reading without a capture. A confirmed name is
  learned as a print (`LearnPrint`).
- **Letters:** `ReadLetters` reads a band taller than the name box (6 pixels above, 4 below at 1080p), since a long
  name wraps onto two lines, and reads each line of text in it (`TextLines`, `ReadLine`); name prints use the
  box itself. Apostrophes, hyphens, colons and accents (Í, Ó) are marks found by position (`LetterParts`); digits are
  read only after "LEVEL" (`ReadPart`), the one place an item name has them. A space is half a small letter wide (4 or
  5 pixels). Of the three cut-offs, the reading with the fewest spaces and hyphens wins, then the lowest average
  error: a higher cut-off can break a letter in two (the H of THIRD, or of WEATHERED as I-I, its crossbar a hyphen),
  never join two words; a real hyphen is there at every cut-off.

### `Numbers.ahk`

**Role:** ratios and stock.

- **`ReadNumbers(frame, box, k, cutoffs)`** — digits, dots and colons by shape (`FindShapes`, `MatchDigit`); two of
  three brightness cut-offs must agree, otherwise "". `cutoffs`: other ones, for darker digits (`KeyStockCuts`). Two
  digits that touch (the 71 of 371) are cut apart by `MatchPair`.
- **`ReadRows(frame, ratioBox, stockBox, k, step, stockCuts)`** → `[{n, a, b, s}]`: the first `RowsUsed` rows of a
  trade list (`RowBox`, `ReadRatio`, `IsBlank` for the empty rows that end it).

### `Capture.ahk`

**Role:** where to read, and the picture of the game window.

- **`LoadBoxes(cw, ch)`** — boxes calibrated for this window size (from the `.ini`), else `RefBoxes` scaled for 16:9;
  0 for another shape.
- **`KeyLayoutBoxes(cw, ch)`** — `KeyBoxes` scaled, 0 unless 16:9. **`IconBox(nameBox, offset, k)`** — the item's
  picture for a name box (`IconOffsets`), calibrated boxes included.
- **`CaptureGame(hwnd, x, y, w, h)`** — a screen copy (`GrabScreen`), or the window's own picture (`GrabWindow`) when
  that is black. A failed read saves it as `PoE2-CX-Optimizer-Debug.png` (`SaveDebug`).

### `IconMatch.ahk`

**Role:** the item's picture as an index of the item list. The icons in `Content\Icon` (the same art as in the game)
and the picture on screen, shrunk to `IconGridSize`² colours over the name field's dark colour (GDI+ bicubic), compared
by the average colour difference. A tall or wide icon (4 of 728: 212x420, 212x316, 316x212) keeps its shape,
centred, as the game draws it in its square slot (`ImageGrid`); stretched to a square, Revered Starlit Ore's matched
27 unrelated items better than itself (26.3 against 18.9; fitted, 8.9).

- **`IconGroup(frame, box)`** → the names whose icon is within `IconGroupGap` of the best, [] when none is under
  `MaxIconError`. Measured: the right item 13 to 19, the nearest other 25.7 or more; on the pictures of both layouts
  every name not covered by a box is in its group; groups of up to 20 (gem and flux levels). Two steps: each icon's coarse
  grid first (`CoarseGrid`, `IconCoarseSize`² block sums), and its full grid only when the coarse one can still be
  close. `CoarseError` is a lower bound of `GridError` (a block sum's difference is never more than the differences
  inside the block), so the groups are exactly those of comparing every full grid (`Test_CoarseSameGroups`). The item
  pictures of a read take 3.8 ms on average (controller) and 2.9 to 3.5 ms (keyboard).
- **`IconGrids()`** — every icon of the item list as a grid, made at start-up (`PrepareReader`; `BuildIconGrids`, 728
  icons in 1.2 s) and saved as `Content\Grids.bin` (`SaveIconGrids`), which later sessions load in 3 to 4 ms
  (`LoadIconGrids`); again when `ItemIds` changes. The file holds a stamp (`IconGridStamp`: `IconGridVersion`,
  `IconGridSize`, the item count, the times of `Items.jsonl` and `Icon\Complete.txt`); one made from anything else, or
  damaged, is made again. It holds each icon's grid and coarse grid. **Raise `IconGridVersion` whenever `ImageGrid` or
  the file's layout changes.** **`GridError`** stops early once an icon is clearly worse.

### `Calibration.ahk`

**Role:** Show boxes and Calibrate.

- **`ShowBoxes()`** → `Reader.showBoxes`: highlights the boxes for three seconds.
- **`Calibrate()`** → `Reader.calibrate`: the user drags the 7 boxes of the controller layout (`DragBox`); stored per
  window size in the `.ini`.

## Dependencies

- **Consumed by:** `src/PoE2-CX-Optimizer.ahk` (the F6 hotkey through `Reader`), `UI/MainWindow.ahk` (Calibrate and
  Show boxes through `Reader`), `tests/Lib/ScreenReaderGamepadTests.ahk` and `ScreenReaderKeyboardTests.ahk` (recognition on
  saved pictures of each layout; not the capture or calibration), both with the item pictures against the icons
  (they need the item list and icons).
- **Depends on:** `Core.ahk` (`StoreRead`, `FuzzyMatcher`, `ResolveName`, `NameInGroup`'s `EditDistance` and
  `AlphaNumeric`, `CleanNumber`, `ItemIds`), `UI/` (`SetStatus`, `AskName`), `Icons.ahk` (`IconFolder`), the main
  script's globals (`GameTitle`, `IniPath`, `KeyRead`, `RowsUsed`).
