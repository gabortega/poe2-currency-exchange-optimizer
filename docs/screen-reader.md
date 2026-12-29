# Screen reading

Pressing **F6** in the game makes the tool read the pair the Currency Exchange shows: the two item names, the Market
Ratio, and up to 5 rows of **Available Trades** and of **Competing Trades** (ratio and stock). The game has two layouts
of the exchange, one for a controller and one for keyboard and mouse, and the reader knows both (see
[The keyboard-and-mouse layout](#the-keyboard-and-mouse-layout)). Gold costs aren't read: they come from the item list
(see [Gold costs](#gold-costs)). All of it lives in the `Lib/Screen/` folder, which is optional: without it, the tool
works on fetched and typed rates only (see [Working without screen reading](usage.md#working-without-screen-reading)).

This page explains how the reader works, what it checks, and where it can go wrong. The screenshot under
[What the Currency Exchange shows](usage.md#what-the-currency-exchange-shows) names every part of the window mentioned
here.

!!! note "Only reading, only on F6"
    The reader takes one picture of the game window per press of **F6**, and nothing else: no timer starts a reading,
    and the tool never sends a key or a click to the game. A press while a reading is still running is ignored. **F6**
    works only while the game window is active.

## Why not ordinary text recognition?

*OCR* (optical character recognition) is the general technique of turning a picture of text into text. A general OCR
library returns nothing for the game's text: its digits hang at different heights, its names mix capitals and small
capitals, and the text sits on a textured background. So the reader is written for this one
window and this one font. It compares each character with stored pictures of the game's own letters and digits, its
*glyph data*, and picks the closest.

The comparing is done by compiled C code, three DLLs in `Lib/Screen/` (see
[Installation](installation.md#requirements)): on the saved pictures, a whole read takes about 8 to 10 ms on average
in the keyboard-and-mouse layout and 14 to 16 ms in the controller one.

## From key press to rates

![One press of F6, from the key to a stored pair or to a message](assets/diagrams/screen-reading-flow.gv.png)

1. **Find the window.** The reader looks for the window titled `Path of Exile 2` and measures its inner area.
2. **Pick the boxes.** Every part it reads has a *box*, a rectangle on the screen. The built-in boxes were measured at
   1920×1080 and are scaled for any 16:9 size. Boxes drawn with **Calibrate** for this exact window size win over the
   built-in ones (see [Calibration](usage.md#calibration)). Any other shape without calibration stops the reading with a
   message. **Show boxes** highlights them over the game for three seconds.
3. **Take one picture.** The reader copies the window's area from the screen. If that comes back black, it asks Windows
   for the window's own picture instead. If both are black, the status line asks for **Windowed Fullscreen**: in
   exclusive fullscreen, other programs can't see the game.
4. **Tell the layout apart.** The keyboard-and-mouse layout has an "I Want" label where the controller layout has no
   text; the reader compares that spot with a stored picture of the label.
5. **Read everything from that picture**: the numbers, the rows of the lists, the names. One picture means every value
   comes from the same moment.
6. **Check and store.** The pair goes through the checks below, then into the saved rates, and the route table is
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
empty: a doubtful number is dropped, never guessed.

The game writes thousands with a dot or a comma and shows at most two decimals, so three digits after a separator mean
thousands: `2.812` is 2812, `23.75` is 23.75.

## Reading item names

Names take three steps, in both layouts.

![How one item name is found: name picture, item picture, letters, then the New item window](assets/diagrams/name-reading.gv.png)

**A known picture of the name first.** For a name seen before, the reader compares a small picture of the whole name (its width
and a 64×11 grid) with the ones it knows: four common orbs are built in, and every name confirmed in the New item
window is added. This is fast and exact. Two names of the same width that differ only in a level (`Level 13` and
`Level 18`) must match especially closely.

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

**Then the letters, within the group.** The reader cuts the name into shapes, as for numbers, and compares each with the stored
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

Again three cut-offs are tried. The reading with the fewest spaces and hyphens wins, then the one closest to the
stored letters: a higher cut-off can break a letter in two (the H of `THIRD` as `I I`, or of `WEATHERED` as `I-I`, its
crossbar left as a hyphen), never join two words. A real hyphen, as in `RAVEN-TOUCHED`, is there at every cut-off.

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
changes closer (`CHROS OFB` picks Chaos Orb over Greater and Perfect Chaos Orb).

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
| Has a level, spelled exactly (controller layout) | That item, at once |
| Has a level, keyboard-and-mouse layout | The picture names the item, and the digits of its second line, `(Level 13)`, read on their own, the level |
| Has a level, misread | The New item window asks, offering the item's levels |
| One letter from two items (`BEXR IDOL`: Bear Idol or Boar Idol) | The New item window asks, with the best guess filled in |
| Clearly read, but not in the item list | Kept as a new item for this session |
| Unclear | The New item window asks |

When the item's picture found a group, the New item window offers that group alone, and an unlisted item can't come up.

A level changes one or two digits of a long name, so a saved name picture can't tell two levels apart: the same name
read twice differs by up to 4, two levels of a gem by as little as 3. A level is therefore never taken from a saved
picture, only from the letters or, in the keyboard-and-mouse layout, from its digits. The keyboard-and-mouse font's
letters aren't known, but its ten digits are (`KeyDigitShapes`, each taken from one saved picture): on the 92 sides with
a level saved, all 142 digits matched their own shape, and so did those of the Spirit Gem levels 5 to 19 added after
the shapes were taken. A digit that matches none closely is left unread, and the level
is asked.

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
- **An item picture covered:** when a tooltip or the cursor hides the picture beside a name, it matches no known icon.
  The status line says which side's picture is covered and that the reader needs to see both pictures clearly; nothing
  is stored and nothing is asked. Moving the cursor or the tooltip away and pressing F6 again reads the pair. Every
  clear picture saved matched an icon; an item the item list doesn't have yet would get the same message.
- **Both lists empty:** when the Market Ratio says *No Stock*, nobody trades the pair either way, and that's stored
  for both directions (the status line says nobody is offering or buying). Otherwise the lists may still be loading:
  nothing is stored, and the status line asks for another press of **F6**.
- **No ratio at all, or an unknown pair:** nothing is stored, and the picture is saved as `PoE2-CX-Optimizer-Debug.png`
  next to the tool, to show what the reader saw.
- **Competing Trades unreadable:** a saved rate for that direction is deleted rather than kept, since an old value
  would mislead.
- **First Available row unreadable, Market Ratio read:** the Market Ratio stands in for that row, without stock.

## The keyboard-and-mouse layout

The game's other layout of the exchange puts **I Want** and **I Have** at the top, with the Market Ratio between them,
and has no Available or Competing Trades lists. Instead, the offers show in a small popup list (**Ratio**, **Stock**)
while the mouse is over the Market Ratio. So, in that layout:

- **Hold the mouse over the Market Ratio, then press F6.** Without the popup, the status line asks for it, and nothing
  is stored. When nobody offers the item, the Market Ratio says *No Stock* and no popup shows: that's stored as
  nobody offering, as in the controller layout. While the game still shows *Retrieving Info...* there, the reader
  finds neither a ratio nor *No Stock*: nothing is stored, and the picture is saved as `PoE2-CX-Optimizer-Debug.png`.
  Pressing **F6** again once the ratio shows reads the pair.
- **The layout is told apart by its "I Want" label**, compared with a stored picture of it.
- **No item chosen yet:** a side that says *Click to Select* (in dim text, which no item name uses) has nothing to
  read; the status line says which side to choose, and nothing is stored.
- **One direction per press.** The popup lists the offers for the pair as shown; for the other direction, swap the two
  items and press **F6** again. The saved rate of the other direction is kept, since the screen doesn't show it.
- **The popup's stock is written in darker digits**, so the reader tries lower cut-offs there.
- **Names are in a mixed-case font** the stored letters don't cover (`Chaos Orb` reads as `CHROS OFB`), so the item's
  picture does most of the work: the letters only need to pick within its group. The long two-line names in a smaller
  font read too poorly for that, so for them the New item window asks once, offering the group, and the name's picture
  is remembered from then on.
- **Only 16:9 sizes.** This layout's boxes are scaled from 1920×1080; **Calibrate** covers the controller layout only.

## Gold costs

Gold costs come from the item list, which takes them from PoE2DB (see [Item list and icons](content.md)): every item
listed has one. The screen isn't read for them.

## How the reader is tested

The tests read 262 pictures of the Currency Exchange, cut from screenshots taken at 1920×1080 with the controller
layout (`tests/fixtures/exchange/gamepad/`), and 371 with the keyboard-and-mouse layout
(`tests/fixtures/exchange/keyboard/`). For each picture, they check every number the reader takes from it, that the
empty rows read as empty, and both item names; the expected values are typed from the screenshots, never copied from a
run of the reader. The tests of the item pictures need the item list and icons, built on the user's computer; the
CI builds them before the tests. Every misreading found so far became a new letter or digit shape, a rule above, or both, with
a picture that checks it (see [Development](development.md#unit-tests)).

## Limits

- **Keyboard and mouse: hover, one direction, 16:9.** See [The keyboard-and-mouse layout](#the-keyboard-and-mouse-layout).
- **16:9, or calibrated.** Other window shapes need [Calibration](usage.md#calibration).
- **Windowed Fullscreen.** In exclusive fullscreen, the picture comes back black.
- **The game's font and layout.** The glyph data matches the current font. After a game update changes the font or the
  window's layout, `Lib/Screen/Constants.ahk` needs new glyph data, checked against new screenshots.
