# Screen reading

Pressing **F6** in the game makes the tool read the pair the Currency Exchange shows: the two item names, the Market
Ratio, up to 5 rows of **Available Trades** and of **Competing Trades** (ratio and stock), the amount under Buying and
the gold cost. All of it lives in the `Lib/Screen/` folder, which is optional: without it, the tool works on fetched and
typed rates only (see [Working without screen reading](usage.md#working-without-screen-reading)).

This page explains how the reader works, what it checks, and where it can go wrong. The screenshot under
[What the Currency Exchange shows](usage.md#what-the-currency-exchange-shows) names every part of the window mentioned
here.

!!! note "Only reading, only on F6"
    The reader takes one picture of the game window per press of **F6**, and nothing else: no timer starts a reading,
    and the tool never sends a key or a click to the game. A press while a reading is still running is ignored. **F6**
    works only while the game window is active.

## Why not ordinary text recognition?

*OCR* (optical character recognition) is the general technique of turning a picture of text into text. General OCR
library was tried first and returned nothing for the game's text: its digits hang at different heights, its
names mix capitals and small capitals, and the text sits on a textured background. So the reader is written for this one
window and this one font. It compares each character with stored pictures of the game's own letters and digits, its
*glyph data*, and picks the closest.

## From key press to rates

1. **Find the window.** The reader looks for the window titled `Path of Exile 2` and measures its inner area.
2. **Pick the boxes.** Every part it reads has a *box*, a rectangle on the screen. The built-in boxes were measured at
   1920×1080 and are scaled for any 16:9 size. Boxes drawn with **Calibrate** for this exact window size win over the
   built-in ones (see [Calibration](usage.md#calibration)). Any other shape without calibration stops the reading with a
   message. **Show boxes** highlights them over the game for three seconds.
3. **Take one picture.** The reader copies the window's area from the screen. If that comes back black, it asks Windows
   for the window's own picture instead. If both are black, the status line asks for **Windowed Fullscreen**: in
   exclusive fullscreen, other programs can't see the game.
4. **Read everything from that picture**: the numbers, the rows of both lists, the names, the gold. One picture means
   every value comes from the same moment.
5. **Check and store.** The pair goes through the checks below, then into the saved rates, and the route table is
   worked out again.

The rows of each list are read from the top. An empty row ends the list: a row box with nothing bright in it means the
list has no more rows, and an empty first row means *No Available Trades* or *No Competing Trades*. A row that has text
but can't be read is skipped.

## Reading numbers

Each box is first scaled to its 1920×1080 size and turned into shades of grey. The reader then:

1. Applies a *cut-off*: pixels brighter than a set level count as text, the rest as background.
2. Collects each group of touching bright pixels as one *shape*. Tiny shapes are dots; two dots stacked are a colon, as
   in `1:17`.
3. Shrinks each shape to a grid of 8×10 brightness levels and compares it with the stored grid of every digit. The
   closest digit wins, unless even the closest is too different: then the shape counts as unreadable rather than
   guessed.
4. Splits a shape wider than a digit into two, at the column where both halves look most like digits. At some
   brightness levels, two digits touch (the 7 and 1 of `371`).

All of this runs at three cut-offs, and two of the three must give the same text. When they don't, the box reads as
empty: a doubtful number is dropped, never guessed. The gold cost and the amount under Buying are coloured (yellow or
red), so they're read by their brightest colour, and the coin picture before the gold is skipped.

The game writes thousands with a dot or a comma and shows at most two decimals, so three digits after a separator mean
thousands: `2.812` is 2812, `23.75` is 23.75.

## Reading item names

Names take two steps.

**A known picture first.** For a name seen before, the reader compares a small picture of the whole name (its width
and a 64×11 grid) with the ones it knows: four common orbs are built in, and every name confirmed in the New item
window is added. This is fast and exact. Two names of the same width that differ only in a level (`Level 13` and
`Level 18`) must match especially closely.

**Letter by letter otherwise.** The reader cuts the name into shapes, as for numbers, and compares each with the stored
letters. The game font makes this harder than digits:

- **Two sizes.** Long names use a smaller font, and the longest wrap onto two lines. The reader looks at a band a little
  taller than the name box and reads each line in it.
- **Touching letters.** A shape may hold up to four letters that touch; the reader tries every way to cut it.
- **Small marks.** Apostrophes, hyphens, colons and accents are too small to be letters. Their position decides what
  they are: high between two letters is an apostrophe, flat and half-way down a hyphen, two stacked dots a colon, a mark
  above a letter its accent (`Í`, `Ó`).
- **Digits only in a level.** Item names have digits only in `(Level n)`, so digits are tried only after `LEVEL`.
  Elsewhere a 1 would be mistaken for a T.
- **Spaces.** A gap of about half a small letter is a space.

Again three cut-offs are tried. The reading with the fewest spaces wins, then the one closest to the stored letters: a
higher cut-off can break a letter in two (the H of `THIRD` as `I I`), never join two words.

### Turning the letters into an item

The letters read are compared with the item list (`Content/Items.jsonl`, see [Item list and icons](content.md)) by
*similarity*: the share of letters that match after the fewest changes, from 0 to 1. A name needs a similarity of at
least 0.82, and its first word must be alike too, so a *Lesser* item is never taken for a *Greater* one. Punctuation and
accents don't count against a name.

| Reading | What happens |
|---|---|
| Clearly one item | That item, at once |
| Has a level | The New item window asks: a level is never guessed |
| One letter from two items (`BEXR IDOL`: Bear Idol or Boar Idol) | The New item window asks, with the best guess filled in |
| Clearly read, but not in the item list | Kept as a new item for this session |
| Unclear | The New item window asks |

A name confirmed in the [New item](usage.md#new-item) window is saved with its picture under `[Names]` in
`PoE2-CX-Optimizer.ini`, so the next reading recognises it at once. Closing the window leaves that side unread, and
the pair isn't stored.

## Checks on a reading

A reading that looks wrong is still stored, but marked with `?`, and the status line says why and asks for another
press of **F6**:

| Check | Why |
|---|---|
| The Market Ratio differs from the first Available row | The two always match in the game, so one of them was misread |
| A list's rows are out of order | Available Trades run from the best ratio down, Competing Trades the other way |
| The rate is over 3 times away from the own rate still fresh for that pair | A lost decimal point, most likely |
| The best bid is better than the best offer, or 10 times worse | Bids are never above offers; a factor of 10 is again a lost decimal |

Some readings change nothing or are refused:

- **No item chosen yet:** a side of the exchange that shows *Item Not Set* has nothing to read. The status line says
  which side to choose (Buying, Selling or both), and nothing is stored. *Item Not Set* is never taken for an item.
- **Both lists empty:** nothing is stored, since the lists may still have been loading.
- **No ratio at all, or an unknown pair:** nothing is stored, and the picture is saved as `PoE2-CX-Optimizer-Debug.png`
  next to the tool, to show what the reader saw.
- **Competing Trades unreadable:** a saved rate for that direction is deleted rather than kept, since an old value
  would mislead.
- **First Available row unreadable, Market Ratio read:** the Market Ratio stands in for that row, without stock.

## Gold costs

The gold cost of an order divided by the amount bought gives the gold per item, always a whole number in the game. When
the division gives a whole number, the cost is saved under `[Gold]` in the `.ini` and wins over the one in the item
list; a fraction means a misread, and the old cost stays.

## How the reader is tested

The tests read 115 pictures of the Currency Exchange, cut from screenshots taken at 1920×1080 with the controller
layout (`tests/fixtures/exchange/gamepad/`). For each picture, they check every number the reader takes from it, that
the empty rows read as empty, and both item names; the expected values are typed from the screenshots, never copied
from a run of the reader. Every misreading found so far became a new letter or digit shape, a rule above, or both, with
a picture that checks it (see [Development](development.md#unit-tests)).

## Limits

- **Controller layout only.** The keyboard-and-mouse layout of the Currency Exchange is arranged differently and isn't
  supported yet. With it, rates come from **Fetch Rates** or **Edit Rates > Create**.
- **16:9, or calibrated.** Other window shapes need [Calibration](usage.md#calibration).
- **Windowed Fullscreen.** In exclusive fullscreen, the picture comes back black.
- **The game's font and layout.** The glyph data matches the current font. After a game update changes the font or the
  window's layout, `Lib/Screen/Constants.ahk` needs new glyph data, checked against new screenshots.
