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
packs the digit shapes once: `DigitPack` and `DigitTable`. `Pixels.h` adds `IconSizes` and
`IconSet` (`CoarseError`, `IconGroup` in `IconMatch.ahk`), `NameMatch` (a band, a drawing, the offsets to try, 32
bytes), `Placed` (a drawing and its top-left on the band, 16 bytes) and `StrayMatch` (a band, a placed drawing, the
two grey cut-offs, 32 bytes), all three packed by `NameByDrawing` in `Names.ahk`. Related arguments travel in these records so that no two
neighbouring parameters can be swapped (clang-tidy).

- **Pixels.dll** — called by `GrayPixels`, `FindShapes`, `ShrinkShape`, `CoarseGrid`, `CoarseError` and
  `GridError`; `IconGroup` scores every icon in one call (`IconErrors`, on `IconPack`). `Shapes`' flood fill is in two
  helpers (`Flood`, `PushNeighbours`). `NameScore` (`NameByDrawing`): a name's drawing against the band, the best
  normalized correlation over the offsets of the whole band with a canvas holding the drawing (black elsewhere); the
  sums per offset in `OverlapAt`; `OverlapWithin` takes the drawing's own sums, added up once per call, wherever it lies wholly inside the band, and adds only the products (the same values). `NameFit`: the same score, and the offset it was found at (`Placed`; `NameScore` is
  `NameFit` without it, value for value). `StrayInk`: the largest 8-connected patch where a placed drawing's canvas
  (`CanvasAt`: the drawing where it lies, black elsewhere) is over the first cut-off and the band under the second
  (`Stray`, a flood fill like `Shapes`'), -1 without memory; checked value for
  value against the probe's measure on 705 fits. `InkBox` (`Content\Build-KeyNames.ahk`'s `InkBox`): `BrightBox` over a whole
  picture, the box each name drawing is cropped to. `GrayLevels` (`Build-KeyNames.ahk`'s `GrayLevels`, `LevelMap`, 48
  bytes): a drawing cropped to that box, each pixel's coverage (blue) through the 256-entry grey table, as saved.
- **Names.dll** — `ReadGamepadLetters` and `ReadKeyboardLetters`, called by `ReadLetters`: a name read glyph by glyph
  (`MatchLine`, `ReadLayouts`) against each layout's own table (`GamepadGlyphs.h`, `KeyboardGlyphs.h`), with each
  layout's sizes and size choice (`GamepadBand`, `KeyboardBand`). Before reading either layout, `BandLeft` checks the
  frame across 12 central rows, up to 6 columns either way. The keyboard's left edge has plain and highlighted
  variants. The controller's right edge goes from dark to light. Keep `SIDE_PAD` (7) and the extra columns in
  `ReadLetters` in sync. `SearchBaselines` tries `BaselineSearch` (5, `Constants.ahk`, inferred from height)
  rows higher and lower, nearest first, the whole reading at each
  height (the size rows and the star move with it), the best score winning, the nearest on a tie. Taking the first
  clear reading wasn't enough: a pixel off, the controller's CHAOS ORB read clearly as GNAO5 QRB. The leader's score
  bounds the rest (`ReadLayouts`, `Line.need` in `MatchLine`): no reading scores more than the ink of its lines, so a
  layout, or a pen position, whose ink left can't beat the leader is dropped; checked against the search without it
  on 10,090 bands (every saved side, 0 to 2 px off), the same text and quality on all, 30 % faster. On the saved
  pictures with the box 1 to 3 px off, every name reads as aligned (`Test_ShiftedNames`,
  `Test_KeyboardShiftedLetters`). Check the wider range, cursor and covered starts with
  `tests/RunScreenReaderRobustnessTests.ahk`. Never manufacture the l when the delimiter is gone.
- **Numbers.dll** — `MatchDigit` and `MatchPair` (`BrightPart` inside) against `DigitShapes`. The numbers of a read take
  5.0 to 6.6 ms on average (controller) and 1.7 to 2.0 ms (keyboard).

A whole read of a saved picture (no capture) takes 13.8 to 15.9 ms on average on the controller layout and 8.2 to
9.8 ms on the keyboard one (two runs), measured with no learned name prints, so every name the picture leaves open is read
by its letters. A change to a `.c` file must keep every value its caller gets: the screen tests check them on all 665
saved pictures; a rewrite is also compared with the code it rewrites, value for value, part by part.

## Purpose

Reads the Currency Exchange from the screen when the user presses F6: both item names, the Market Ratio, the first
rows of Available and Competing Trades with their stock. Two layouts of the exchange: the controller one (`DoRead`)
and the keyboard-and-mouse one (`ReadKeyboardLayout`: one popup list, shown while the mouse is over Market Ratio, no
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
- **`DoRead()`** — one capture (`CaptureGame`); the "I Want" label (`LooksLike` with `KeyboardLabelPrint`) means the
  keyboard-and-mouse layout (`ReadKeyboardLayout`; 0 to 1 from it on 71 such screenshots, no text there in 126 of 128
  controller ones). Otherwise the boxes
  (`LoadBoxes`), the names (`ReadName`), the rows (`ReadRows`), the Market Ratio, and `StoreRead` (Core). **"Item Not Set"** (F6 before an item is chosen):
  `ReadName` gives "" and sets `&notSet` when the letters read match it; `DoRead` then names the side to choose and
  stores nothing. It reads clearly, so without that check it passed as a new unlisted item. **A covered picture** (a
  tooltip or the cursor over it): `ReadName` gives "" and sets `&covered` when no icon matches; `DoRead` then says
  which side's picture to clear (`CoveredText`), stores nothing and asks nothing. **Both lists empty:** stored as no
  trades in both directions (`StoreRead` with `noAvail` and `noComp`) only when Market Ratio says "No Stock"
  (`LooksLike` with `NoStockPrint`, the keyboard layout's picture, which fits this layout too: all 459 saved controller
  pictures without a ratio matched it at 48, every one with a ratio failed it); otherwise the lists may still be
  loading, and nothing is stored.
- **`ReadKeyboardLayout(frame, boxes, cw, ch)`** — the keyboard-and-mouse layout: the popup's rows (`KeyboardRowStep`,
  `KeyboardStockCuts`); "No Stock" in place of Market Ratio (`NoStockPrint`) is stored as nobody offering (`noAvail`);
  a ratio without the popup: the status asks to hover Market Ratio and nothing is stored. The names as in `DoRead`,
  with the keyboard icon offsets. `StoreRead(..., oneSide := true)`: the saved reverse rate is kept, not dropped.

### `Constants.ahk`

**Role:** the built-in data, measured from screenshots; no functions.

| Global | Content |
|---|---|
| `RowStep`, `BoxNames`, `RefBoxes` | the controller layout's 7 boxes (names, Market Ratio, first row of each list) as x, y, width, height on a 1920x1080 window, the distance between rows; calibratable |
| `KeyboardRowStep`, `KeyboardBoxes`, `KeyboardStockCuts` | the keyboard-and-mouse layout's boxes (scaled for 16:9, or calibrated as `Key...`), the popup's row distance, the cut-offs for its darker stock digits |
| `KeyboardLabelText`, `BoxColors` | where the "I Want" label's text starts in its box (10, 4 at 1080p, on all 433 keyboard pictures), to fit a calibrated label box; each layout's colour in Show boxes and Calibrate (Okabe-Ito dark blue `0072B2`, light yellow `F0E442`: apart in hue and lightness, for colour blindness) |
| `IconGridSize`, `IconCoarseSize`, `MaxIconError`, `IconGroupGap`, `IconOffsets` | item pictures: grid size, the error above which no icon matches, the gap within which icons count as one picture, and where the picture is from each layout's name box |
| `DigitShapes`, `MaxShapeError` | the game's digits as 8x10 brightness grids (several per digit, split by `\|`); the error above which a shape is rejected |
| `NamePrints`, `MaxNameError` | the most common names as 64x11 pictures; learned ones are added from the `.ini` |
| `KeyboardNameOffsets`, `KeyboardNameMargin` | whole names (`NameByDrawing`): where a drawing's top-left may lie in the band `ReadLetters` reads (x -2 to 14, y -6 to 16), and the lead the best name's `NameScore` needs over the next (0.02: on the saved pictures, the right name led all 197 groups of several by 0.082 or more) |
| `KeyboardNameBand`, `KeyboardTextNear`, `KeyboardTextStart` | the band around the name box (x, y, width, height added); every drawing is fitted only near where the text starts: the band's first pixel over 160, the box's frame (its first 4 columns) left out; its top-left from 4 px before that edge to the edge, at every height, since one line sits lower in the box than two. 115 offsets instead of 391; on the saved pictures the right name fitted 0 to 3 px before that edge, and every decision is the same as over the whole window |
| `PadNameBand`, `PadNameOffsets`, `PadTextNear` | the same for the controller layout (`NameByDrawing` with `pad`): its band 2 px wider each side and 10 px higher and lower than the box, the offsets when no text start is found, and the window from 7 px before the text's edge (the right name fitted 1 to 6 px before it: a faint first capital, T or J, starts the text later). The keyboard's margins and stray check: every group of several named right by the drawings, never another name, with the right name present or left out (`Test_PadDrawings`) |
| `KeyboardStrayLimit`, `KeyboardStrayCuts` | then the best name alone against the screen (`StrayInk`): its drawing's largest patch of ink (over 160) on dark band (under 40) must be under 4 pixels. A right name's was 1 at most on all 373 sides whose picture leaves several names; with the right name left out of each group (an item the drawings don't know), the lead alone took a wrong name on 119 of 156 sides (and a wrong level on 18 of 176: 6 for 9, 1 for 11, 5 for 7), and those left 6 or more; none is taken now (`Test_KeyboardStrayRefuses`) |

A game update that changes the font or the layout needs new data here, checked with the game open.

### `Names.ahk`

**Role:** the item names under Buying and Selling.

- **Keyboard characters** — `ReadKeyboardLetters` in `Names.ahk` and `Names.c` reads a 182×40 or 174×40 band
  (I Have extended ten columns under the star). `LetterLight` masks the star and restores the dim edge.
  `MatchLine` keeps the best path to each column, scoring visible ink against the three bit planes of each
  character in `KeyboardGlyphs.h` (generated by `Build-KeyNames.ahk glyphs`, see `src/Content/AGENTS.md`).
  One full-size line or both lines at each of six sizes, at eleven heights (`SearchBaselines`, both layouts; the band
  `BaselineSearch` rows taller above and below). The caller supplies 192 UTF-16 units. Test with
  `Test_KeyboardLetters` and `Test_KeyboardShiftedLetters`.

- **Whole names, both layouts** — `NameDrawings(base)` loads a pair once: `KeyboardNameDrawings()` `KeyboardNames.png` and
  `.txt`, `PadNameDrawings()` `GamepadNames.png` and `.txt` (`PrepareReader`; about 65 ms each, most of it `GrayPixels`' HALFTONE `StretchBlt`, which at 1:1 lowers some bright edge
  pixels, 255 to about 200 to 230). They are in `Content`, beside the item list, in `src` and in the package alike,
  where `build.yml` copies them: name -> its drawings at 1080p.
  Made by `Content/Build-KeyNames.ahk` from Fontin Regular and `Items.jsonl`, with the layout measured from the saved
  pictures: 16.6 px, no extra letter spacing; characters at whole-pixel steps, widths their sums (rounded advances),
  each drawn on its own (no kerning or ligatures); a longer name smaller, by its one-line width at full size (`Layouts`: 15.7 over 251 px, down to 12.1); a line breaks
  where it would reach 168; lines round(size x 1.155) px apart; anti-aliased by hand (drawn 6 x 4 times larger without any, averaged down, coverage ^ 0.6); one drawing a name; levels drawn too, but read from their glyphs (`VerifiedLevel`): the drawings put the right level first on all 176 level sides, yet lead on the whole band by only 0.007 to 0.067 (85 over `KeyboardNameMargin`), and with the right level left out a wrong one passed the lead on 18 (none with `StrayInk`), against the digits' 176 of 176.
  `NameByDrawing(frame, box, group, k, pad)`: each group name's best `NameFit` on the band around the box (within `KeyboardTextNear`, or `PadTextNear`, of where the text starts, `KeyboardTextStart`), the best
  name when it leads the next by `KeyboardNameMargin` and its drawing puts no patch of ink where the screen is dark
  (`StrayInk`, under `KeyboardStrayLimit`);
  "" when it doesn't, or when a group name has no drawing (an item
  newer than the drawings: the letters decide), or while `ItemsBehindLeague()`: `Items.jsonl` older than
  `[Content] LeagueSeen` (`RequireContent`), when a league's item missing from the list would be named as its closest
  look-alike (119 of 156 sides with the right name left out on the lead alone, none with `StrayInk`; `Test_KeyboardItemsBehindLeague`). `ReadName` calls it in both layouts before `NameFromLetters` (in the keyboard layout after
  the level digits); on the saved keyboard pictures every named side is named (598, levels aside), none asked, none
  wrongly. In the controller layout it adds about 19 ms to a side whose picture leaves several names (up to about 40
  ms in a group of 20 levels, most of which it leaves to the letters); the letters are read there anyway, for "Item
  Not Set".

- **`ReadName(frame, box, iconBox, side, ch, &notSet, &covered, levelDigits)`** — both layouts, in this order: a known name print
  (`NamePrint`, `MatchName`); exact `ReadKeyboardLetters` match in `ItemGroups` on keyboard; otherwise the item's picture (`IconGroup`), whose group of one is the answer without the letters
  (227 of 502 named controller sides; the letters, in `Names.dll`, take a few ms); else the letters (`ReadLetters`, not in
  the keyboard-and-mouse layout, where the digits come first), checked for "Item Not Set" (an empty slot looks like a
  dark icon and matched 18 items, never one: `Test_EmptySlotGroup`), then the whole name against the group's drawings
  (`NameByDrawing`, both layouts), then `NameFromLetters` in that group. No icon matching is a covered picture (`&covered`, ""): every clear picture saved matched one (worst 22.8
  against `MaxIconError` 23), the hidden ones 26.8 and over. Without icons at all, the letters among all names. With
  `levelDigits` and a group of levels, `LevelFromGlyphs` accepts a complete reading or a partial suffix.
  `MatchSecond` resumes at the l (column 43) or at the first digit (53) if the first line confirms the
  six-column inset. `VerifiedLevel` checks each digit and the closing bracket independently. Never search
  farther right for a surviving digit. Ask if the level is ambiguous and skip whole-name drawings. `MatchName` skips
  names with a level: the same name read twice differed by up to 4, two levels of a gem by as little as 3.
- **`NameFromLetters(seen, side, print, ch, group := 0)`** — a group of one is the answer; else a clear name in the
  group (or the list), then, in a group, the closest by edits if 3 clear of the next (`NameInGroup`, for the
  keyboard-and-mouse font); a clear unlisted name (`ResolveName`, only without a group); or `AskName`, offering the
  group, for a level not spelled exactly (a level spelled letter for letter is named: 94 of 94 in the controller layout,
  a user decision), a name one letter from another (`FuzzyMatcher`'s `unclear`) or an
  unclear reading. Split from `ReadName` so the tests can give it a reading without a capture. A confirmed name is
  learned as a print (`LearnPrint`).
- **Letters:** `ReadLetters(frame, box, k, keyboard)` cuts a band taller than the name box (6 pixels above, 4 below
  at 1080p, since a long name wraps onto two lines, plus `BaselineSearch` rows each way for the search), centred on
  the box up and down, and sideways too on the controller; the keyboard's starts at the box's left edge, I Have's ten
  columns wider for the star. It turns the band grey at 1080p (`GrayPixels`) and hands it to `Names.dll`
  (`ReadGamepadLetters`, `ReadKeyboardLetters`: see the DLLs above), and gives `{text, clear}`, the controller's text
  in capitals. Spaces, apostrophes, hyphens, colons, accents and digits are characters of the glyph tables like the
  letters (`Test_NameGaps`: HESTRA's dim H, WILLPOWER, FEAR, ZAROKH'S, FENUMUS', TACATI'S, THIRD). Name prints use the
  box itself.

### `Numbers.ahk`

**Role:** ratios and stock.

- **`ReadNumbers(frame, box, k, cutoffs)`** — digits, dots and colons by shape (`FindShapes`, `MatchDigit`); two of
  three brightness cut-offs must agree, otherwise "". `cutoffs`: other ones, for darker digits (`KeyboardStockCuts`). Two
  digits that touch (the 71 of 371) are cut apart by `MatchPair`.
- **`ReadRows(frame, ratioBox, stockBox, k, step, stockCuts)`** → `[{n, a, b, s}]`: the first `RowsUsed` rows of a
  trade list (`RowBox`, `ReadRatio`, `IsBlank` for the empty rows that end it).

### `Capture.ahk`

**Role:** where to read, and the picture of the game window.

- **`LoadBoxes(cw, ch)`** — boxes calibrated for this window size (from the `.ini`), else `RefBoxes` scaled for 16:9;
  0 for another shape.
- **`KeyboardLayoutBoxes(cw, ch)`** — the keyboard-and-mouse boxes calibrated for this window size (`Key...` under
  `[<width>x<height>]`, all 6), else `KeyboardBoxes` scaled for 16:9; 0 for another shape. **`IconBox(nameBox, offset, k)`** — the item's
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

- **`ShowBoxes()`** → `Reader.showBoxes`: highlights both layouts' boxes for three seconds, each in its colour
  (`BoxColors`), with the popup's rows at `KeyboardRowStep`; the status line names a layout with no boxes for the size.
- **`Calibrate()`** → `Reader.calibrate`: asks the layout (`AskLayout`: Controller, Keyboard and mouse; closed:
  cancelled), then the user drags its boxes in its colour (`DragBox`): the controller layout's 7 over the game, dimmed,
  saved under their names; the keyboard-and-mouse layout's 6 (label, names, Market Ratio, the popup's first ratio and
  stock) over one picture (`CaptureGame`), taken after a 3 s countdown with the mouse on Market Ratio, since the popup
  shows only then, saved as `Key...`. Per window size in the `.ini`; the other layout's boxes stay.
- **`FitKeyboardLabel(frame, drawn, k)`** — the label's box as `KeyboardBoxes` has it, around the text `NamePrint` would find in
  the box drawn (placed `KeyboardLabelText` from its corner), so `LooksLike` reads it as measured; 0, and nothing saved,
  when that isn't the label. `Test_KeyboardNumbers` checks the fit on all 433 keyboard pictures, and that a box around a
  name is refused.

## Dependencies

- **Consumed by:** `src/PoE2-CX-Optimizer.ahk` (the F6 hotkey through `Reader`), `UI/MainWindow.ahk` (Calibrate and
  Show boxes through `Reader`), `tests/Lib/ScreenReaderGamepadTests.ahk` and `ScreenReaderKeyboardTests.ahk` (recognition on
  saved pictures of each layout; not the capture or calibration), both with the item pictures against the icons
  (they need the item list and icons).
- **Depends on:** `Core.ahk` (`StoreRead`, `FuzzyMatcher`, `ResolveName`, `NameInGroup`'s `EditDistance` and
  `AlphaNumeric`, `CleanNumber`, `ItemIds`), `UI/` (`SetStatus`, `AskName`), `Icons.ahk` (`IconFolder`), the main
  script's globals (`GameTitle`, `IniPath`, `KeyRead`, `RowsUsed`).
