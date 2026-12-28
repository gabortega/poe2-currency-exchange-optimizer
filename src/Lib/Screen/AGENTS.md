# Screen — The Optional Screen Reader

**Module:** `src`
**Package / Namespace:** `src/Lib/Screen/` (the same global AutoHotkey namespace as the rest of `Lib/`)
**Files:** `Reader.ahk`, `Constants.ahk`, `Names.ahk`, `Numbers.ahk`, `Capture.ahk`, `Calibration.ahk`

## Purpose

Reads the Currency Exchange from the screen when the user presses F6: both item names, the Market Ratio, the first
rows of Available and Competing Trades with their stock, the amount and the gold cost. Written for this app. It is
**not** Descolada's OCR library, which was tried first and returned nothing for the game's text.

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
- **`DoRead()`** — one capture (`CaptureGame`) through the boxes (`LoadBoxes`), then the names (`ReadName`), the rows
  (`ReadRows`), the Market Ratio and gold, and `StoreRead` (Core). **"Item Not Set"** (F6 before an item is chosen):
  `ReadName` gives "" and sets `&notSet` when the letters read match it; `DoRead` then names the side to choose and
  stores nothing. It reads clearly, so without that check it passed as a new unlisted item.

### `Constants.ahk`

**Role:** the built-in data, measured from screenshots; no functions.

| Global | Content |
|---|---|
| `RowStep`, `BoxNames`, `RefBoxes` | the 9 boxes as x, y, width, height on a 1920x1080 window, the distance between rows |
| `DigitShapes`, `MaxShapeError` | the game's digits as 8x10 brightness grids (several per digit, split by `\|`); the error above which a shape is rejected |
| `LetterShapes` | letter, 8x10 grid, width in twentieths of the height; capitals and small capitals, Q, Z, J, the digits and brackets of a gem's level. A shape taken from a picture is named in a comment above it |
| `NamePrints`, `MaxNameError` | the most common names as 64x11 pictures; learned ones are added from the `.ini` |

A game update that changes the font or the layout needs new data here, checked with the game open.

### `Names.ahk`

**Role:** the item names under Buying and Selling.

- **`ReadName(frame, box, side, ch, &notSet)`** — a known name print (`NamePrint`, `MatchName`), else the letters
  read (`ReadLetters`), checked for "Item Not Set", then `NameFromLetters`.
- **`NameFromLetters(seen, side, print, ch)`** — a clear known name, a clear unlisted one (`ResolveName`), or
  `AskName` for a level (`HasLevel`: a misread digit gives another valid name exactly), a name one letter from another
  (`FuzzyMatcher`'s `unclear`) or an unclear reading. Split from `ReadName` so the tests can give it a reading without
  a capture. A confirmed name is learned as a print (`LearnPrint`).
- **Letters:** `ReadLetters` reads a band taller than the name box (6 pixels above, 4 below at 1080p), since a long
  name wraps onto two lines, and reads each line of text in it (`TextLines`, `ReadLine`); name prints still use the
  box itself. Apostrophes, hyphens, colons and accents (Í, Ó) are marks found by position (`LetterParts`); digits are
  read only after "LEVEL" (`ReadPart`), the one place an item name has them. A space is half a small letter wide (4 or
  5 pixels). Of the three cut-offs, the reading with the fewest spaces wins, then the lowest average error: a higher
  cut-off can break a letter in two (the H of THIRD), never join two words.

### `Numbers.ahk`

**Role:** ratios, stock, the amount and the gold cost.

- **`ReadNumbers(frame, box, k, colored)`** — digits, dots and colons by shape (`FindShapes`, `MatchDigit`); two of
  three brightness cut-offs must agree, otherwise "". `colored` is for the gold cost, yellow or red, with a coin icon
  in front (`DropIcon`). Two digits that touch (the 71 of 371) are cut apart by `MatchPair`.
- **`ReadRows(frame, ratioBox, stockBox, k)`** → `[{n, a, b, s}]`: the first `RowsUsed` rows of a trade list
  (`RowBox`, `ReadRatio`, `IsBlank` for the empty rows that end it).
- **`LearnGold(frame, boxes, item, k)`** — the amount and gold cost, to `StoreGold` (Core).

### `Capture.ahk`

**Role:** where to read, and the picture of the game window.

- **`LoadBoxes(cw, ch)`** — boxes calibrated for this window size (from the `.ini`), else `RefBoxes` scaled for 16:9;
  0 for another shape.
- **`CaptureGame(hwnd, x, y, w, h)`** — a screen copy (`GrabScreen`), or the window's own picture (`GrabWindow`) when
  that is black. A failed read saves it as `PoE2-CX-Optimizer-Debug.png` (`SaveDebug`).

### `Calibration.ahk`

**Role:** Show boxes and Calibrate.

- **`ShowBoxes()`** → `Reader.showBoxes`: highlights the boxes for three seconds.
- **`Calibrate()`** → `Reader.calibrate`: the user drags the 9 boxes (`DragBox`); stored per window size in the `.ini`.

## Dependencies

- **Consumed by:** `src/PoE2-CX-Optimizer.ahk` (the F6 hotkey through `Reader`), `UI/MainWindow.ahk` (Calibrate and
  Show boxes through `Reader`), `tests/Lib/ScreenReaderTests.ahk` (recognition on saved pictures; not the capture or
  calibration).
- **Depends on:** `Core.ahk` (`StoreRead`, `FuzzyMatcher`, `ResolveName`, `StoreGold`, `CleanNumber`), `UI/`
  (`SetStatus`, `AskName`), the main script's globals (`GameTitle`, `IniPath`, `KeyRead`, `RowsUsed`).
