# Screen reading

Pressing **F6** in the game makes the tool read the pair the Currency Exchange shows: the two item names, the Market
Ratio, and the first rows of the market's lists, each row a ratio and its stock. The game has two layouts of the
exchange, one for a controller and one for keyboard and mouse, and the reader supports both equally: the steps below
are the same in both, and what differs is described in [The controller layout](#the-controller-layout) and
[The keyboard-and-mouse layout](#the-keyboard-and-mouse-layout). Gold costs aren't read: they come from the item list
(see [Gold costs](#gold-costs)). All of it lives in the `Lib/Screen/` folder, which is optional: without it, the tool
works on fetched and typed rates only (see [Working without screen reading](usage.md#working-without-screen-reading)).

This page explains how the reader works, what it checks, and where it can go wrong. The two screenshots under
[What the Currency Exchange shows](usage.md#what-the-currency-exchange-shows), one per layout, name every part of the
window mentioned here.

!!! note "Only reading, only on F6"
    The reader takes one picture of the game window per press of **F6**, and nothing else: no timer starts a reading,
    and the tool never sends a key or a click to the game. A press while a reading is still running is ignored. **F6**
    works only while the game window is active.

## Why not ordinary text recognition?

*OCR* (optical character recognition) is the general technique of turning a picture of text into text. A general OCR
library returns nothing for the game's text: its digits hang at different heights, its names are in the game's own
fonts, and the text sits on a textured background. So the reader is written for this one
window and this one font. It compares each character with stored pictures of the game's own letters and digits, its
*glyph data*, and picks the closest.

Three DLLs in `Lib/Screen/` do the comparisons (see [Installation](installation.md#requirements)).
`Names.dll` includes the letters and digits of both fonts. No font installation is needed for reading.

## From key press to rates

![One press of F6, from the key to a stored pair or to a message](assets/diagrams/screen-reading-flow.gv.png)

1. **Find the window.** The reader looks for the window titled `Path of Exile 2` and measures its inner area.
2. **Pick the boxes.** Every part it reads has a *box*, a rectangle on the screen. The built-in boxes were measured at
   1920×1080 and are scaled for any 16:9 size. Boxes drawn with **Calibrate** for this exact window size win over the
   built-in ones, each layout calibrated on its own (see [Calibration](usage.md#calibration)). Any other shape without
   calibration stops the reading with a message. **Show boxes** highlights both layouts' boxes over the game for three
   seconds, the controller layout's in blue and the keyboard-and-mouse layout's in yellow.
3. **Take one picture.** The reader copies the window's area from the screen. If that comes back black, it asks Windows
   for the window's own picture instead. If both are black, the status line asks for **Windowed Fullscreen**: in
   exclusive fullscreen, other programs can't see the game.
4. **Tell the layout apart.** One spot holds the keyboard-and-mouse layout's "I Want" label and no text in the
   controller layout; the reader compares that spot with a stored picture of the label, then reads with that layout's
   boxes.
5. **Read everything from that picture**: the numbers, the rows of the lists, the names. One picture means every value
   comes from the same moment.
6. **Check and store.** The pair goes through the checks below, then into the saved rates, and the route table is
   worked out again.

The rows of each list are read from the top. An empty row ends the list: a row box with nothing bright in it means the
list has no more rows, and an empty first row means the list is empty. A row that has text but can't be read is
skipped.

## Reading numbers

Each box is first scaled to its 1920×1080 size and turned into shades of grey, from 0 (black) to 255 (white). The
reader then:

1. Applies a *cut-off*: pixels brighter than a set level count as text, the rest as background.
2. Collects each group of touching bright pixels as one *shape*. Tiny shapes are dots; two dots stacked are a colon, as
   in `1:17`, and a single dot is a decimal point.
3. Shrinks each shape to a grid of 8×10 brightness levels, from 0 to 9, taken from the grey picture inside the shape's
   outline, and compares it with the stored grid of every digit. The *error* of a comparison is the sum of the squared
   differences of the 80 levels, and the closest digit wins, unless even the closest is over 700: then the shape counts
   as unreadable rather than guessed.
4. Splits a shape wider than a digit that matches none into two, at the column where both halves look most like
   digits. At some brightness levels, two digits touch (the 7 and 1 of `371`).

All of this runs at three cut-offs (135, 125 and 145, or lower ones where a layout writes darker digits), and two of
the three must give the same text. When they don't, the box reads as empty: a doubtful number is dropped, never
guessed.

The two figures below run these steps on the first ratio of the list of offers, one per layout, with the values the
reader works with, taken from two saved pictures of the same pair (`divine-for-exalted.png` in
`tests/fixtures/exchange/gamepad/` and `keyboard/`).

**Controller layout.** Every shape is one character: the grids of `1`, `3`, `7` and `0` are within 16 to 91 of a
stored digit, and the reading is `1:370` at all three cut-offs.

![The reader's steps on the controller layout's first offer, 1 : 370: the box, its grey pixels, the shapes at cut-off 135, each shape's 8×10 grid beside the stored digit it matches, and the vote of the three cut-offs](assets/reader/reading-numbers-controller.png)

**Keyboard-and-mouse layout.** The popup's digits are smaller (100×20 pixels for the box, against 130×27), and
here the 7 and 1 of `371` touch: one shape too wide for a digit. Cut at the dashed line, its halves match a 7 (error 332) and a 1 (error 344), and the
reading is `1:371` at all three cut-offs.

![The reader's steps on the keyboard-and-mouse layout's first offer, 1 : 371: the box, its grey pixels, the shapes at cut-off 135 with the 7 and 1 cut apart, each shape's 8×10 grid beside the stored digit it matches, and the vote of the three cut-offs](assets/reader/reading-numbers-keyboard.png)

The game writes thousands with a dot or a comma and shows at most two decimals, so three digits after a separator mean
thousands: `2.812` is 2812, `23.75` is 23.75.

## Reading item names

Both layouts check for a known name picture and then read the letters and digits in the name box.
The controller also checks that the item picture is visible.

![How one item name is found: name picture, item picture, letters, then the New item window](assets/diagrams/name-reading.gv.png)

**A known picture of the name first.** For a name seen before, the reader compares a small picture of the whole name (its width
and a 64×11 grid) with the ones it knows: four common orbs are built in, and every name confirmed in the New item
window is added. This is fast and exact. Two names of the same width that differ only in a level (`Level 13` and
`Level 18`) must match especially closely.

**Reading letters and digits.** `ReadLetters` in `Lib/Screen/Names.ahk` reads a band around the item name.
Each layout has its own table of characters. Each character has a width and a picture of its strokes at six
font sizes. The pictures include the position of each stroke relative to the line the letters sit on.
That helps tell a dotted *i*, an accented *í* and a lower-case *l* apart.

For each column the reader keeps the best spelling that ends there. It tries the next character at that
position, even if the letters touch. A space advances by its own width. The score rewards bright pixels
explained by the character and counts missing or extra strokes against it. A small cost per character
discourages reading one wide letter as several narrow ones.

In the keyboard layout, an exact spelling in the item list is enough. On the controller, *ITEM NOT SET*
means the slot is empty. Otherwise the reader checks the icon and restores the item's usual capitalisation
from the names that share it.

**Then the item's own picture.** Every item has an icon beside or above its name: the same art as the icons in
`Content/Icon/` (see [Item list and icons](content.md)). The reader shrinks the one on screen and every stored icon to
16×16 colours and compares them. The icon on screen points to a *group*: the items whose icon looks the same. Most
items are alone in their group; items that share their art fall together (Chaos, Greater and Perfect Chaos Orb; every
level of a gem; the Zarokh's Reliquary Keys). On the saved pictures of both layouts, the right item is in its group
for every name whose picture isn't covered. A group of one names the item at once. Without icons, or for an item the list
doesn't have yet, no group is found, and the letters choose among every known item, as below.

**The tier badge.** Greater and Perfect orbs have the same art as the base orb; the game tells them apart by a small
*II* or *III* in the icon's corner. The reader counts its white strokes: 2 keeps the group's Greater items, 3 its
Perfect ones, none drops the Greater and Perfect items whose base is in the group. Essences, runes and jeweller's orbs
have their own art for each tier and no badge, so they're left as they are. On the saved pictures, every Greater and
Perfect orb read as 2 and 3, and every base orb as none.

**If several items share a picture**, an exact reading among them settles the name, including any
level. In the keyboard layout a level whose start is hidden can still be read from the digits left, at the places
the font puts them (see [The keyboard-and-mouse layout](#the-keyboard-and-mouse-layout)). For a group still undecided,
the reader compares the whole name with drawings of the candidates in that layout's font. In the keyboard layout a
group of levels skips the drawings: two levels differ by a digit or two, too little for a drawing to tell apart. If
there's no clear winner, it uses the letters already read.

**Controller layout.** `GamepadGlyphs.h` holds the capitals and small capitals. The reader locates each
centred line separately. It checks which rows hold the bottoms of the letters to narrow down the font
size. For example, *Omen of the Hunt* reads as `OMEN OF THE HUNT`.

**Keyboard-and-mouse layout.** `KeyboardGlyphs.h` holds the mixed-case letters. A single line uses the
full size. Two lines share a size, so the reader picks the size that best explains both lines together.
The same example reads as `Omen of the Hunt`.

**A box a little off, both layouts.** The glyphs sit at fixed heights in the band, and a box drawn by hand
in Calibrate is rarely placed to the pixel: one pixel too high or low, and the letters no longer line up. So the
reader first lines the band up sideways on the name field's own frame (up to 6 pixels either way), then reads it
as if the box were 1 to 5 pixels higher and lower, and keeps the reading whose letters explain the screen best. The
first reading that looks clear isn't enough: one pixel off, *Chaos Orb* on the controller layout read clearly as
`GNAO5 QRB`. On the saved pictures moved so, every name reads as it does in place; before, the controller layout
asked about 170 of its 180 gem levels. Further off than that, the reader gives up and the app asks, rather than
guess a level.

### The three methods on one name

The three diagrams below follow one name through each method: the I Want side of `whittling-for-chaotic-effectiveness-no-stock.png`
(`tests/fixtures/exchange/keyboard/`), *Omen of Whittling*, whose picture five omens share. Every picture in them
and every number comes from the reader's own functions run on that saved picture (`docs/diagrams/reader_panels.ahk`),
not typed by hand. In the keyboard layout, the letters of this name already spell an item of the list, so
**F6** names it at the first step; the item picture and the drawings are run on the same side to show what they do
when the letters don't settle a name. The controller layout uses the same three methods with its own font, its own
picture boxes and its own drawings.

**Glyphs: reading the letters.** The band around the name box is cut out at its 1080p size and turned grey. Each
pixel then counts as ink at up to three brightness cut-offs. The stored characters of the layout's font
(`KeyboardGlyphs.h`) hold the same three levels for every column of every character, so a character can be slid
along the band and scored where it stands: the bright pixels it explains count for it, the strokes it has and the
screen hasn't (or the other way round) count against it. The best spelling is built column by column, and the whole
reading is tried at several heights, the best score winning.

![The glyph method on Omen of Whittling: the name box on the saved picture, the grey band around it, each pixel by the cut-offs it passes, and the characters read, each with its stored strokes and width](assets/diagrams/glyph-reading.gv.png)

**The item picture: narrowing the list.** The picture beside the name and every stored icon are shrunk to the same
grid of 16×16 colours, and compared colour by colour. The icons closest to the picture form a *group*: every icon
within 3 of the best. Most items have art of their own, and the group names them at once. Here the five omens share
their art (recoloured), so the picture narrows 728 items to 5, and the name must be read to pick one. A tier badge
(*II*, *III*) in the corner narrows a group of orbs further; omens have none.

![Icon matching on Omen of Whittling: the item picture, its 16×16 grid, the closest stored icons with their errors, the five omens within 3 of the best forming the group, and the tier badge check](assets/diagrams/icon-matching.gv.png)

**Whole-name drawings: picking among look-alikes.** Every item name is drawn ahead of time as the layout draws it
(`KeyboardNames.png`, see [Item names for the screen reader](content.md#item-names-for-the-screen-reader)). Each
name of the group is fitted onto the band near where the text starts, and scored by how alike the two are over the
whole band, so text a name doesn't explain counts against it. The best name must lead the next by 0.02; here it leads
by far more. Then the best name alone is laid over the screen: a stroke it draws where the screen is dark would mean
a look-alike of an item the drawings don't know, and the name is refused.

![The drawing method on Omen of Whittling: the band, the five omens' drawings with their scores, the best one placed over the screen in amber with no stray ink, and the name it gives](assets/diagrams/name-drawing.gv.png)

### Turning the letters into an item

The letters read are compared with the names of the group (or of the whole item list, `Content/Items.jsonl`) by *fuzzy
matching*: finding the closest name even when a few letters are wrong. `FuzzyMatcher` in `Lib/Core.ahk` prepares the
names; the matching itself is C, in `Lib/Match.dll` (from `Lib/Match.c`), which the tool needs to start (see
[Installation](installation.md#requirements)).

![How fuzzy matching turns the letters read into an item, or into a question](assets/diagrams/fuzzy-matching.gv.png)

- **Edit distance.** The *edit distance* between two texts is the fewest single-letter changes (a letter replaced,
  dropped or added) that turn one into the other, ignoring capitals. `BEXR IDOL` is 1 edit from *Bear Idol* (X for A)
  and 2 from *Boar Idol* (X for A, E for O).
- **Similarity** turns that into a share from 0 to 1: 1 minus the edits divided by the longer text's length. `BEXR
  IDOL` against *Bear Idol* is 1 − 1/9 = 0.89; against *Boar Idol*, 1 − 2/9 = 0.78.
- **Two passes.** Each name is compared twice: as given, and with both sides reduced to letters, digits and spaces
  (accents dropped, any other mark a space). The better score counts, so a misread apostrophe, colon, bracket or accent
  costs nothing.
- **The first word must be alike too** (a similarity of at least 0.6), so a *Lesser* item is never taken for a
  *Greater* one.
- **A name needs a similarity of at least 0.82**, and the best one wins.
- **Unclear when another name is close.** If the best name isn't an exact match and another name is at most one edit
  further, one misread letter could have chosen either: the match is *unclear*, and the New item window asks.
  `BEXR IDOL` is unclear (Bear Idol 1 edit, Boar Idol 2), even though Bear Idol scores higher. Every name counts here,
  whatever its first word.

Within a group, a poor reading is still enough when it's clearly closer to one name than to the others: at least 3
changes closer, and at least 0.6 alike.

Why does speed matter? Without a group, a reading is compared with all 728 names, each up to twice, and working out
every edit distance in full is slow. Two shortcuts give the same answers in a fraction of the time:

- **Stop early.** A name can only win while its edit distance stays under the bar it must beat, so the count stops as
  soon as a name can't get there. Only the letters close to the matching position in the other name are compared: a
  letter many places away would already cost too many edits.
- **Prepare each name once.** The lowercase and letters-only forms of each name, and its first word, are made the
  first time the name is seen and kept for later readings.

Both shortcuts run in C. Against the 728 names, a misreading takes about 1 ms on average (153 made-up misreadings of
real names).

| Reading | What happens |
|---|---|
| Clearly one item | That item, at once |
| Has a level, read | That item, at once (how each layout reads a level: see its section) |
| Has a level, misread | The New item window asks, offering the item's levels |
| One letter from two items (`BEXR IDOL`: Bear Idol or Boar Idol) | The New item window asks, with the best guess filled in |
| Clearly read, but not in the item list | Kept as a new item for this session |
| Unclear | The New item window asks |

When the item's picture found a group, the New item window offers that group alone, and an unlisted item can't come up.

A level changes one or two digits of a long name, so a saved name picture can't tell two levels apart: the same name
read twice differs by up to 4, two levels of a gem by as little as 3. A level is therefore never taken from a saved
picture, only from what's written on screen, each layout in its own way (see its section).

A name confirmed in the [New item](usage.md#new-item) window is saved with its picture under `[Names]` in
`PoE2-CX-Optimizer.ini`, so the next reading recognises it at once. Closing the window leaves that side unread, and
the pair isn't stored.

## Checks on a reading

A reading that looks wrong is still stored, but marked with `?`, and the status line says why and asks for another
press of **F6**:

| Check | Why |
|---|---|
| The Market Ratio differs from the best offer (the first row of the offers) | The two always match in the game, so one of them was misread |
| A list's rows are out of order | Offers run from the best ratio down, bids the other way |
| The rate is over 3 times away from the own rate still fresh for that pair | A lost decimal point, most likely |
| The best bid is better than the best offer, or 10 times worse (where the layout shows bids) | Bids are never above offers; a factor of 10 is again a lost decimal |

Some readings change nothing or are refused:

- **No item chosen yet:** a side of the exchange with no item has nothing to read. Each layout says so in its own
  words (see its section); the status line says which side to choose, and nothing is stored. Those words are never
  taken for an item.
- **An item picture covered:** when a tooltip or the cursor hides the picture beside a name, it matches no known icon.
  The status line says which side's picture is covered and that the reader needs to see both pictures clearly; nothing
  is stored and nothing is asked. Moving the cursor or the tooltip away and pressing F6 again reads the pair. Every
  clear picture saved matched an icon; an item the item list doesn't have yet would get the same message.
- **No Stock:** when the Market Ratio says *No Stock*, nobody offers the item, and that's stored as no trades for
  every direction the layout shows (see its section). Empty lists without *No Stock* may still be loading: nothing is
  stored, and the status line asks for another press of **F6**.
- **No ratio at all, or an unknown pair:** nothing is stored, and the picture is saved as `PoE2-CX-Optimizer-Debug.png`
  next to the tool, to show what the reader saw.
- **Best offer unreadable, Market Ratio read:** the Market Ratio stands in for that row, without stock.

## The controller layout

The controller layout puts **Buying** and **Selling** at the top, each item's picture above its name, then the order
being prepared (**Your Ratio**, **Market Ratio**, its gold cost), and below them two lists: **Available Trades**, the
offers, and **Competing Trades**, the bids, 5 rows each. So, in that layout:

- **Press F6 with the window as it is.** Both lists are always on screen; nothing needs to be opened first.
- **The layout is told apart by the empty spot** where the keyboard-and-mouse layout has its "I Want" label.
- **No item chosen yet:** a side that says *Item Not Set* has nothing to read; the status line says which side to
  choose (Buying, Selling or both), and nothing is stored.
- **Both directions per press.** The offers give the rate for buying the Buying item, the bids the rate for the way
  back. A list of bids that can't be read deletes the saved rate of that direction rather than keeping it, since an
  old value would mislead. With both lists empty, *No Available Trades* and *No Competing Trades*, the pair is stored
  as no trades both ways only when the Market Ratio says *No Stock*.
- **The bids are checked against the offers** (the best bid never above the best offer, nor 10 times below it), a
  check only this layout allows.
- **Names use capitals and small capitals.** The text is centred. A long name shrinks and can wrap onto two lines.
- **A level is part of the name.** All 180 uncovered level names in the saved controller pictures matched
  exactly, including the brackets and digits, as in `UNCUT SKILL GEM (LEVEL 13)`.
- **Names are compared whole too,** with every name drawn as this layout shows it (`GamepadNames.png`): Fontin SmallCaps
  at 19.25 px, centred in the box; a longer name is drawn smaller, at a size set by how wide it is at full size (264.6
  px or less: full size; up to 272.8: 18.375 px; then 17.5, 16.5, 15.75 and 14.75 px), and the longest break onto two
  lines at 14.75 px. The same checks
  as in the other layout decide: the best name must lead the next by 0.02, and its drawing must not put ink where the
  screen shows none. On the saved pictures, every group of several names was named right by the drawings but one rune
  whose drawing doesn't match the game's, left to the letters, and levels are mostly left to the letters too (two
  levels differ by a digit). The drawings are skipped when the letters already identify the item.
- **Any window shape, with Calibrate.** Its boxes are scaled from 1920×1080 for 16:9 sizes; for any other shape,
  **Calibrate** asks for this layout's 7 boxes, drawn in blue over the game, dimmed (see
  [Calibration](usage.md#calibration)).

## The keyboard-and-mouse layout

The keyboard-and-mouse layout puts **I Want** and **I Have** at the top, each item's picture beside its name, with the
Market Ratio between them. Its offers show in a small popup list (**Ratio**, **Stock**) while the mouse is over the
Market Ratio, and it has no list of bids. So, in that layout:

- **Hold the mouse over the Market Ratio, then press F6.** Without the popup, the status line asks for it, and nothing
  is stored. While the game still shows *Retrieving Info...* there, the reader finds neither a ratio nor *No Stock*:
  nothing is stored, and the picture is saved as `PoE2-CX-Optimizer-Debug.png`. Pressing **F6** again once the ratio
  shows reads the pair.
- **The layout is told apart by its "I Want" label**, compared with a stored picture of it.
- **No item chosen yet:** a side that says *Click to Select* (in dim text, which no item name uses) has nothing to
  read; the status line says which side to choose, and nothing is stored.
- **One direction per press.** The popup lists the offers for the pair as shown; for the other direction, swap the two
  items and press **F6** again. The saved rate of the other direction is kept, since the screen doesn't show it. When
  nobody offers the item, the Market Ratio says *No Stock* and no popup shows: that's stored as no trades for that
  direction.
- **The popup's stock is written in darker digits**, so the reader tries lower cut-offs there.
- **The letters come before the icon.** `ReadLetters` in `Lib/Screen/Names.ahk` reads a band around the
  name. On the right it includes ten more pixels at 1080p, since the favourite star can overlap the last letter.
  `Names.c` ignores the covered pixels and brightens the dim edges. It compares columns at three brightness
  cut-offs with individual characters stored in `KeyboardGlyphs.h`. One line uses the full size. For two lines it
  tries all six sizes and keeps the best fit across both lines. At 1080p, both layouts use the frame beside
  the name to correct a sideways offset of up to six pixels, then search up to five rows above and below the box centre.
  This keeps a slightly misplaced box from making the reader treat the start of a line as hidden.
  Moving the baseline corrects a vertical offset. Different character widths can still cause errors at other resolutions.
- **Whole names as a fallback.** The names are set in Fontin Regular, and the game's drawing of them was measured from
  the saved pictures: 16.6 px in a 1080p window, with no extra spacing between letters. The game measures a line by
  adding up each letter's width rounded to a whole pixel, and places each letter at those whole-pixel steps, one by
  one: it doesn't kern (move pairs such as *Tw* or *Va* closer, as a text layout normally does) or join letters into
  ligatures. A longer name is drawn smaller, at a size set by how wide it is on one line at full size (251 px or less:
  full size; up to 266: 15.7 px; then 14.8, 13.92, 13.0 and, for the longest Zarokh key, 12.1 px). A line breaks before the word that would make it reach 168 px,
  and the lines are 1.155 times the size apart at every size, with the first line a pixel lower at the smallest size. Drawn so, every word of the saved names sits where the game puts it. The edges are smoothed as the game
  smooths them: each name is drawn 6 times wider and 4 times taller without any smoothing, then each block of pixels is
  averaged into one, and the share of a pixel the letter covers is brightened (raised to the power 0.6). Fewer samples
  up and down than across leave the faint rows above and below a line dark, as on screen, which keeps the two lines
  of the smallest names apart. The layout is the same in I Want and I Have, the text starting 6 pixels into the box. Every
  item name is drawn that way once, ahead of time (`KeyboardNames.png`, which ships with the tool; the font doesn't, see
  [Item names for the screen reader](content.md#item-names-for-the-screen-reader)). The band of the screen is compared with
  each drawing of the group within 2 pixels of where the text starts, at every height, as a correlation of the whole band (so text a
  name doesn't explain counts against it). The best name must lead the next by 0.02. On the saved pictures, every one
  of the 598 sides with a name (levels aside) was named, none wrongly, none asked; on the 197 the item's picture leaves
  to more than one name, the right one led by 0.082 at least. That lead compares names with each other only, so a
  second check compares the best one with the screen alone: its drawing must not put ink where the screen shows none,
  in a patch of 4 pixels or more. It guards against an item the drawings don't know, whose look-alike may lead the
  others: with the right name left out of each group, the lead alone took the closest of the others on 119 of 156
  sides, and on 18 of 176 level sides another level. Such a wrong name has a stroke the screen lacks (*Guilt*'s letters
  for *Greed*, the tail of a 6 for a 9, a bracket one digit early); a right one differs only along the edges of its
  strokes, a pixel wide. With the check, none of those was taken, and every right name is still
  named. An item the saved pictures don't show could still slip through, so while the item list is older than the
  league (see [Item list and icons](content.md)), the drawings aren't used, and the letters decide.
- **If no drawing wins**, the letters already read are compared with the candidate names. If the match is
  unclear, the New item window asks which item was meant.
- **If the start of a level is hidden**, the first line can still show where the digits should start on
  the second line. The reader checks the strokes of each digit and the closing bracket at their expected
  positions. It asks for confirmation if the number is incomplete. For example, covering the 1 in 13
  leaves the 3 too far right to count as level 3. A whole-name drawing can't decide between levels.
- **Any window shape, with Calibrate.** Its boxes are scaled from 1920×1080 for 16:9 sizes; for any other shape,
  **Calibrate** asks for this layout's 6 boxes, drawn in yellow over one picture of the game, taken while the mouse
  rests on the Market Ratio so the list of offers shows. The box of the I Want label, which tells the layout apart, is
  fitted around the label found in it, or refused when it holds none (see [Calibration](usage.md#calibration)).

## Gold costs

Gold costs come from the item list, which takes them from PoE2DB (see [Item list and icons](content.md)): every item
listed has one. The screen isn't read for them.

## How the reader is tested

The tests read 576 pictures of the Currency Exchange, cut from screenshots taken at 1920×1080 with the controller
layout (`tests/fixtures/exchange/gamepad/`), and 433 with the keyboard-and-mouse layout
(`tests/fixtures/exchange/keyboard/`). For each picture, they check every number the reader takes from it, that the
empty rows read as empty, and both item names; the expected values are typed from the screenshots, never copied from a
run of the reader. `Test_KeyboardLetters` also checks every keyboard name and level directly from the text, with no
item picture or drawing. A further set of tests moves the name box a few pixels or covers part of a name, on the same
pictures, to show how far the reading holds (`tests/RunScreenReaderRobustnessTests.ahk`); the CI runs it as a report
beside the other tests. The tests of the item pictures need the item list and icons, built on the user's computer; the
CI builds them before the tests. Every misreading found so far became a new letter or digit shape, a rule above, or both, with
a picture that checks it (see [Development](development.md#unit-tests)).

## Limits

- **Per layout.** The controller layout reads both directions at once; the keyboard-and-mouse layout needs the mouse
  on the Market Ratio and reads one direction per press.
  See [The controller layout](#the-controller-layout) and
  [The keyboard-and-mouse layout](#the-keyboard-and-mouse-layout).
- **16:9, or calibrated.** Other window shapes need [Calibration](usage.md#calibration), in either layout.
- **Items newer than the drawings.** An item added to the game after `KeyboardNames.png` was drawn is read by its letters
  in the keyboard-and-mouse layout, and may be asked about once; drawing the names again
  (`Content/Build-KeyNames.ahk`, see [Item names for the screen reader](content.md#item-names-for-the-screen-reader))
  adds it. The tool offers both, the item list first, when a new league starts. While the item list is older than the
  league, no name is taken from the drawings at all: an item missing from the list could be named as its closest
  look-alike.
- **Windowed Fullscreen.** In exclusive fullscreen, the picture comes back black.
- **The game's font and layout.** The glyph data matches the current font. After a game update changes the font or the
  window's layout, the shapes in `Lib/Screen/Constants.ahk`, `Lib/Screen/GamepadGlyphs.h` and `Lib/Screen/KeyboardGlyphs.h` need checking against new screenshots.
