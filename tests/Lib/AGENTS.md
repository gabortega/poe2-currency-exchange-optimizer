# Tests — The Test Files

**Module:** `src`
**Test package / directory:** `tests/Lib/`
**Source package / directory:** `src/Lib/` (see `src/Lib/AGENTS.md`, `src/Lib/UI/AGENTS.md`, `src/Lib/Screen/AGENTS.md`)

One test file per file or folder under test, named after it (`RoutingTests.ahk` for `Routing.ahk`; for `Screen/`, one per layout:
`ScreenReaderGamepadTests.ahk`, `ScreenReaderKeyboardTests.ahk`, sharing `ScreenShared.ahk`), in this folder, with the test kit `Assert.ahk`. A helper used by one test file stays in it; one shared by
several goes in `Assert.ahk`. Every bug fixed here has a regression test that fails without the fix. The runners
(`tests/RunCoreTests.ahk`, `tests/RunUITests.ahk`, see `tests/AGENTS.md`) include these files; each test file includes the
code under test by a path from itself (`%A_LineFile%\..\..\..\src\Lib\...`), so it doesn't depend on which runner
includes it.

## Test Files

### `Assert.ahk` (~90 lines)

The kit: `RunTests` (runs each `[name, function]`, catches what it throws, exits 0 or 1); progress while it runs, so a
long run doesn't look stuck: with a console (`| more`, CI) a first line with the number of tests and each result as
soon as it is known (`Say`), double-clicked a tooltip above the taskbar, "Test 3 of 11: ..." (`Progress`: screen
coordinates, `CoordMode`'s default is the active window; `Sleep -1` so it paints while a test keeps the thread busy; a
tooltip never takes the focus from the windows the UI tests drive); `Report` (the total to the console; double-clicked,
a message box), and the checks `Expect`, `ExpectNear`,
`ExpectTrue`, `ExpectFalse`, and `NotInTests(name)` for stand-ins of app functions a test file doesn't load (it throws). `Same` treats `""` and `0` as different, because Routing uses `""` for unknown; objects are
compared by identity.

### `RoutingTests.ahk` (~375 lines)

Tests `Routing.ahk`, 26 tests listed in `RoutingTests` (name and function):

- **Rates** — `FindRate`: stored direction; estimate from the opposite one (no stock); an empty direction not
  estimated; excluded rates neither used nor estimated. `InUse`: own rate first, then fresh fetched, then the newer.
  `UseAverage`: average or best row. `Summarise`: Available and Competing rows within `MaxRateGap`, no stock.
  `InOrder`.
- **Amounts and gold** — the Vaal loop from `src/Lib/AGENTS.md` (min 4, 2720 gold, ends with 4, profit from 11, max
  stock 1132.24); `MinStart` with too little stock; `EndAmount` rounding; unknown gold.
- **Finding routes** — order and direct trade; `MaxTrades`; loops need 3 trades; Max stock through the trades, unknown,
  or 0; `LimitingStep`; `SplitByStock`; `LimitGold` (over the limit hidden, the direct trade and unknown gold kept).
- **Judging routes** — `PickRoute` and `MinEdge`, excluded and stale routes, fetched rates never picked but suggested by
  `PickToCheck`; `IsFresh` per source; typed rates may lack stock; `SortList` (stable); `FindNextSwitch`.

**Style:** one `Test_…` function per behaviour, a label on every check (the failure message names it), hand-computed
values with the arithmetic in a comment where it isn't obvious.

**Pitfall:** a local named like a global (`excluded` hides `Excluded`) or a keyword (`loop`) breaks a test; AutoHotkey
names ignore case.

**Fixtures:**

- **`Reset()`** (`RoutingTests.ahk`) — gives every global `Routing.ahk` reads a fresh value: empty `RateBook`,
  `ApiBook`, `GoldCosts`, `ExcludedRates`, `Excluded`, and the main script's defaults for `UseAverage` (false),
  `MaxTrades` (3), `MaxRateGap` (5), `MinEdge` (1.0), `OwnFirst` (10), `StaleTyped` (60), `StaleApi` (120). Every test
  calls it first. The same globals are declared at the top of the file, so the functions of `Routing.ahk` resolve them
  as globals at load time.
- **`Own(give, get, v, cap := "", minutes := 0)`** — an own rate read from the screen, `minutes` old, into `RateBook`;
  returns it so a test can change `typed`, `none`, `avg` or `t`.
- **`Fetched(...)`** — the same for `ApiBook`, with `source: "api"`.
- **`PickSetup(direct)`** — A→B 2, B→C 3, A→C `direct`, all with stock; returns `FindRoutes("A", "C")`.
- **`RouteOf(routes, key)`**, **`Keys(routes)`** — find a route by `"A|B|C"`, list the routes in order.

### `CoreTests.ahk` (~130 lines)

Tests `Core.ahk`'s name matching (in `Match.dll`, which the runner needs: exit 2 without it), 8 tests: `AlphaNumeric` (accents, apostrophe, colon, brackets, hyphen); `EditDistance`,
exact and with a limit;
`FuzzyMatcher`'s letters-only run ("OISIN S OATN" is 0.75 as given, 0.917 letters only); exact names, the threshold, the first-word rule; `unclear` (BEXR/OX IDOM/level 1B unclear, exact and long names
not) and `ResolveName` returning "" for an unclear name without learning it;
a rival must differ from the match as AutoHotkey's `=` has it (`Test_FuzzyRivalCase`: the same name in capitals is no
rival);
the early stop (`Test_FuzzyWork`): 4 readings against 728 made-up names (`SpeedNames`; the item list is git-ignored)
work out under a quarter of the cells a full count needs, counted by `Match.dll` (`Work`: exact, the same on every
machine, unlike a time limit, which a busy CPU can fail). 247893 of 3965808 (6.25 %); with every limit removed, all
of them. Declares the main script's globals `Core.ahk` names with harmless
values, and stubs its calls into the `UI/` files and `Api.ahk` with `NotInTests`.

### The screen reader's tests and `tests/fixtures/exchange/`

`ScreenShared.ahk` (~90 lines: the app's files with their stand-ins, the crop constants, `LoadScreen`, `BoxAt`,
`KeyboardBoxAt`, and `UseContent`, `NameKey`, `InGroup` for the icon tests, `MissingGlyphs` for the glyph tables), `ScreenReaderGamepadTests.ahk` (~400 lines:
`Screens`, the numbers and names of the controller pictures, `NameFromLetters`, Item Not Set) and
`ScreenReaderKeyboardTests.ahk` (~290 lines: `KeyboardScreens`, the layout, Market Ratio or No Stock and the popup list of
the keyboard pictures, names in a group). Each runs with its own runner, `RunScreenReaderGamepadTests.ahk` and `RunScreenReaderKeyboardTests.ahk`.

Tests `Screen/` on pictures of the Currency Exchange cut from 1920x1080 screenshots the user took (all in the user's
Steam screenshot folder):

- **`gamepad/`**, the controller layout: 576 pictures (10 of them the Greater and Perfect orbs, 12 with a box over
  an icon or name), 606x658 cut at x 140, y 250 (`CropX`, `CropY`): the area the
  reader looks at, both lines of a two-line name, and the item pictures above the names. 300 of them
  (30 December) are pairs of the same kind side by side (runes, essences, liquids, omens, soul cores), most with No
  Stock. 312 MB.
- **`keyboard/`**, the keyboard-and-mouse layout: 433 pictures, 740x200 cut at x 260, y 180 (`KeyboardCropX`, `KeyboardCropY`):
  both name fields with their pictures, Market Ratio and the popup list. Most with the popup or with No Stock (287);
  four without the popup (`-no-list`: the order fields show there instead); some with the game still showing
  "Retrieving Info..." or a notice over the title; 44 of them (30 December) runes side by side. 97 MB.

The PNG files hold the picture only: no metadata (copied pixel by pixel into a new image; only the `IHDR`, `IDAT`,
`IEND` chunks kept; neutral file names). The user's local `tests/fixtures/Crop-Screenshot.ps1` (git-excluded) makes
them (`CROP_LAYOUT=keyboard` for the second set).

- **What is tested:** the reader's own recognition, on the boxes it uses (`RefBoxes`/`KeyboardBoxes`, `RowBox`, moved by
  the cut): `ReadNumbers` on Market Ratio and every row of the lists (ratio and stock), "No Stock" in Market Ratio
  (`NoStockPrint`) on every picture of both layouts (in the controller layout, exactly the pictures without a ratio,
  "Item Not Set" aside), `IsBlank` on the empty rows that
  end a list, `ReadRows` on the keyboard popup (no row from the order fields), and `ReadLetters` on both item names;
  `NameFromLetters` (what `ReadName` does with a reading of a name not seen before) on typed readings: a clear name is
  named, a level or a name one letter from another is asked about; in a group (the
  items sharing a picture): a group of one is the answer, a clear or clearly closest reading picks, a level is asked
  about offering the group; on the letters really read from the keyboard pictures: the Chaos Orb picked from its group,
  the two-line Zarokh key asked about among the keys. `ReadName` itself on the three "Item Not Set" pictures: no name,
  the side reported as not set, nothing learned or asked (the `.ini` of the tests
  doesn't exist, so only the built-in name prints are known). No icons here (`IconFolder` is empty): `IconGroup` finds
  none, so names are read by their letters alone, until a picture test loads the real ones (`UseContent`).
- **Expected values** (`Screens`, `KeyboardScreens`) are typed from the screenshots, never from a run of the reader.
- **Stubs:** `Core.ahk` is included (the real functions, tested by `CoreTests.ahk`); `SetStatus` throws if called, so
  no test passes on a stand-in. `AskName` is a recording fake (`Asked`, with the names it would offer): it answers ""
  as if the New item window were closed, so nothing is learned or written.
- **2047 tests:** per picture, one for the numbers (controller: Market Ratio and both lists, 576; keyboard: the "I
  Want" label (and a calibrated box around it fitted to it, one around a name refused), Market Ratio or "No
  Stock" and the popup list, 433) and one for the item pictures and names (575 and
  432: every picture with an item chosen; in the keyboard layout every drawn name must be named, never asked); and 31
  for the rules: the names letter by letter on all controller
  pictures (listing every misread), and again with the box 1 to 3 px higher and lower in both layouts
  (`Test_ShiftedNames`, `Test_KeyboardShiftedLetters`: `SearchBaselines`), the spaces and apostrophes of seven of them (`Test_NameGaps`: HESTRA's dim H,
  WILLPOWER, FEAR, ZAROKH'S, FENUMUS', TACATI'S, THIRD), `NameFromLetters`, "Item Not Set" and its empty slot, the tier badge in both
  layouts, `TierFilter`, the keyboard layout's calibrated boxes (`Test_KeyboardCalibration`), a two-line name's second line (`Test_KeyboardSecondLine`), `NameScore` and `NameFit` on made-up pictures (`Test_NameScore`, `Test_NameFit`), an item the drawings don't know: a look-alike that passes the lead refused for the ink it draws where the screen has none (`Test_KeyboardStrayRefuses`: Guilt for Greed, level 6 for 9, level 1 for 11, each with the right name left out, and named with it), the whole names drawn in Fontin on every group of several (`Test_KeyboardDrawings`), and in Fontin SmallCaps on the controller pictures' (`Test_PadDrawings`: the right name, never another and never none; Thane Myrk's Rune of Summer refused when drawn at 18.25), every item of the list, levels included, drawn in both pairs, the controller's in Fontin SmallCaps (`Test_GamepadNamesComplete`, on the committed pairs), an accented name's drawing under that very name (`Test_KeyboardDrawingAccents`: Oisín's Oath), every character of the item names in each glyph table (`Test_KeyboardGlyphsComplete`, `Test_GamepadGlyphsComplete`: a new league's new character fails here before the letters misread it), every word of four drawings where the game puts it, each fitted alone (`Test_KeyboardWordPlaces`: Twilight Reliquary Key; Temporalis, Against the Darkness and Isolation, drawn smaller), the drawings stepping aside while the item list is older than the league (`Test_KeyboardItemsBehindLeague`: `[Content] LeagueSeen` in a temporary `.ini`), `InkBox` on a made-up picture (`Test_InkBox`, the ink search of `Build-KeyNames`), `GrayLevels` on a made-up picture (`Test_GrayLevels`: the crop and the grey table of `Build-KeyNames`, values worked out by hand), `StrayInk` on a made-up band and drawing (`Test_StrayInk`: corner neighbours, a lit band pixel, a drawing partly outside, the ink cut-off; worked out by hand), the names in a group, the icon grid file and the coarse step. Gold isn't read (it comes from
  PoE2DB, a user decision).
- **What the pictures guard against** (each a misreading once found, then fixed): "Perfect" read as "FERFECT" (a
  second P shape); the shapes for Q, Z, J, the digits, brackets and the smaller font; apostrophe, hyphen and colon
  marks, accents, two-line names, the space of the smaller font; touching digits; the fewest-spaces rule; a letter's dim edge as a space, the
  apostrophe after FENUMUS. Keyboard
  layout: the stock box starts at x 624 (the stock is centred: 38.000 and 1.536.000 keep their first digit), and
  `ReadShapes` drops shapes before the first digit that are too short, too thin or hang from the box's top edge (the
  column line under the header, which made row 1's 59 read as nothing); a dot touching the top edge is dropped anywhere
  (a speck of the header's edge read 1:49498 as 1.:49498). Controller: the H of a long name broken into I-I (the
  fewest-breaks rule counts hyphens), the X and F of DEXTRAL and HEAD OF at one cut-off, and Revered Starlit Ore's tall
  icon, which matches itself only when it keeps its shape (`ImageGrid`).
- **`LoadScreen(name, folder)`** loads a picture through GDI+ into a bitmap like `CaptureGame`'s; **`BoxAt(name, n)`**
  and **`KeyboardBoxAt(name)`** give a reader box inside the cut picture; **`Numbers(frame, name, n)`** reads it.

### `ScreenReaderRobustnessTests.ahk` (~190 lines, optional)

The saved pictures under conditions they don't show, made from them: the name box shifted (`dx`, `dy`) or part of a
name painted over (`patches`, dark for text erased, bright for a cursor; relative to the box, line 1 at about -2 to 15,
line 2 at 15 to 34), or a part of the level's number erased (`erase`: `EraseLevelPart` paints the cells the full-size
font gives it, from column 53 by the advances in `KeyboardGlyphs.h`, since a digit and the ")" often touch). Three
lists: `KeyboardLevelConditions` (the 176 keyboard level sides, 38 conditions: also 6 px up or down, 7 px sideways,
both shifted, and a digit, the bracket or all digits erased),
`KeyboardNameShifts` (all 866 keyboard sides, 2 to 6 px sideways) and `GamepadNameShifts` (the 1,138 uncovered
controller sides, 2 to 6 px sideways, 4 px up and down). Two tests a condition: **never wrong** (`ReadName` as F6
calls it: the right item or "", never another) and **glyphs alone** (`ReadLetters` gives the name, or the level as
`ReadName` takes it, by itself), or, where a part of the number is erased, **glyphs never guess** (the right level or
none). `LevelFromGlyphs` recognises "(Level 13)", "?l 13)" or "?13)".
The last form requires the first line to confirm the inset and every digit and bracket to match at
its fixed position. The expected number always comes from the independently transcribed fixture.
`KeyboardLevelResults` reads each level side once a condition and keeps it for both tests. Run by
`tests/RunScreenReaderRobustnessTests.ahk` only. On 31 December, 108 tests: without `KeyboardLevel`, 104 passed; the 4
failing are "glyphs alone" beyond the reader's range (6 px up or down, 7 px sideways: no level, the app asks). With
`KeyboardLevel` put back as `ReadName`'s fallback for the comparison, it named those levels at 7 px sideways (352) and
6 px up (18), and wrong levels at 6 px down (40) and on every erasure but all digits (48 to 62 each, 260 in all): 5
"never wrong" tests failed.

### The item pictures (`Test_IconNames`, `Test_IconKeyboardNames`, the badges)

**Covered sides** (`blocked` in a controller entry: the cursor's square or an item's tooltip over the icon or name, the
negative cases): the letters test skips that side, and the picture test reads it with `ReadName`, as F6 does. Where the
box hides the picture (`hidden`, 5 sides) the reader must report it covered and name and ask nothing; elsewhere (only the
name or a corner covered, 9 sides) the picture still names the item, and the right name or a question passes, never
another item. `Covered(screen, side)` in `ScreenReaderGamepadTests.ahk`.

`Screen/IconMatch.ahk` and `ReadName`'s order with the item pictures, one test per picture in each layout's file
(`... : item pictures and names`), with the real item list and icons (`UseContent`): the screen runners need them
(exit code 2 without), and CI (`content-tests.yml`) builds them first. The tier badge (`BadgeStrokes`) on every tiered and base orb of both
layouts (`Test_Badges`, `Test_KeyboardBadges`: 2 on Greater, 3 on Perfect, 0 on the base orb), and `TierFilter` on typed
groups. In `ScreenReaderGamepadTests.ahk`, for both layouts: `Test_IconGridFile` (`Grids.bin` saved and loaded back,
grids and coarse grids byte for byte; another stamp, a short or a missing file ignored) and `Test_CoarseSameGroups`
(the two-step match gives the groups of comparing every full grid, on every 10th picture of each layout; it uses
`KeyboardScreens`, so it needs `ScreenReaderKeyboardTests.ahk` too, as `RunScreenReaderGamepadTests.ahk` includes it). A coarse error
made 3 times too large fails it. `Test_EmptySlotGroup`: an empty "Item Not Set" slot matches more than one icon (18 on the
saved pictures), since `ReadName` takes a group of one as the answer before reading the letters. `ScreenShared.ahk` includes `Routing.ahk` with its globals and `CoreTests.ahk` (`RoutingTests.ahk` can't come
along to `RunUITests.ahk`: `UITests.ahk` has a `Test_MaxTrades` too).

- **Controller layout:** every name whose picture isn't covered ("Item Not Set" aside) is in its picture's group, and
  with the letters read, named without asking, levels included.
- **Keyboard and mouse:** `Test_KeyboardLetters` calls `ReadKeyboardLetters` on every side before the icon tests.
  Exact mixed case, punctuation, accents, level digits and blank for Click to Select. Check `LevelFromGlyphs` on
  every level. `Test_CoveredLevel` hides the label, individual digits or the bracket in memory, then checks
  both the glyph reading and whether `ReadName` asks. `Test_KeyboardBaselineRange` checks five
  normalised rows and zero padding. `Test_KeyboardSideways` guards against false partial lines. The optional
  `RunScreenReaderRobustnessTests.ahk` checks both layouts across shifts and covered text. `Test_IconKeyboardNames` checks
  the whole of `ReadName`: every name in its picture's group, then named right, or asked about
  with the right name among those offered (long names whose group the letters can't decide: the reliquary keys, Gnawed
  Rib, a few runes, an omen, a liquid, a catalyst); never named wrongly; a level named from its digits (`LevelFromGlyphs`),
  never asked. The 0.6 in `NameInGroup` is needed: without it, Perfect Orb of Augmentation was named Orb of
  Augmentation.
- **Click to Select** (no item chosen, keyboard layout): no bright text in the box, checked on every keyboard picture;
  those sides have no picture test.
- The whole screen suite takes about a minute (57 s).

### `UITests.ahk` (~360 lines)

Tests the whole app, the way a user meets it: starts a copy, waits for its windows, presses buttons, reads what they
show. Run by `tests/RunUITests.ahk` (see `tests/AGENTS.md` for when and on CI).

- **Isolation:** `NewApp(ini, reader)` copies `src/` (main script, `Lib/`, `Content/`; never the user's data) to
  `%TEMP%\PoE2-CX-Optimizer-UITests\<n>` (`TEMP` as a long path, `LongPath`: an app restarted by `Reload` runs under
  its long path, and the folder checks must match it), optionally without `Screen/`, writes the `.ini` as UTF-16, and adds
  `ApiFixture(dir, divines)`: three fetched rates for the current hour (Chaos→Exalted 17.5, Chaos→Divine 0.05,
  Divine→Exalted 400, stock 100000, or `divines` Divine Orbs for the last one, to make it run short), so the start-up fetch finds the latest hour loaded and makes no request. Less than a minute before the next hour,
  `ApiFixture` waits for it: otherwise the app finds a newer hour at start-up and fetches GGG's real rates over the
  fixture. `UiTest` wraps every test so `StopApps` ends each
  app started from the test folder, pass or fail, and then checks that every copy (`UiDirs`) still holds the fixture
  (`Test League`); the runner removes the folder at exit.
- **Driving:** `WaitWindow(title, dir)` (exact title, `SetTitleMatchMode 3`, and only windows of apps started from that
  folder, so a copy the user runs is never touched); `WaitApp(dir)` for the main window, which also waits for the start
  text (see "Start-up order" below); `Button(hwnd, text)` by class and **exact** text, because a label
  that contains the button's words would match first otherwise; `Press` posts `BM_CLICK` (posted: a button that opens a
  dialog would block a sent message); `HasText`, `RouteRows`/`RouteColumn` (`ListViewGetContent` on the route table).
- **The 21 tests:** `Content\Build-KeyNames.ahk` without `Items.jsonl` or without `Lib\Screen\Pixels.dll` (its message, no font asked) and with a file that
  isn't Fontin (the OpenType download named; `KeyboardNames.png` unchanged, as the drawing goes to a temporary folder); F7 (`ToggleWindow`) toggles between the app and the game: from another app, the window comes to
  the front; again, it hides and the game gets the focus, not the other app; back again, with Edit Rates open, the main window and Edit
  Rates show what they show once drawn again, their pictures there at once (`Test_ToggleIcons`, the pixels compared). The game is a stand-in, a window of the runner whose title the copy's `GameTitle` is set to, so
  the test needs no game (CI) and never touches a real one; the copy toggles with Ctrl+Alt+F12 (an app the user runs
  takes F7) and the runner sends it at `SendLevel 1` (AutoHotkey hotkeys ignore another script's keys at level 0);
  route details (9 columns; the top route's result; the table of trades, one row each,
  8 columns, each trade's source, headers not sortable, the stock in the item received, the short trade marked and named; a row picked with
  the keys is shown); Max gold per trade (centred
  with Average the rows under the table, hides the route through Divine at a limit of 1,
  keeps the direct trade, the summary says why, tick and limit remembered); start-up (window, Help after Open history in one row, start text kept, button not left on Stop);
  every `[Settings]` default written, and not `MinEdge` (internal); `OutputCap` in Max stock; `MaxTrades` 1 / default / `abc`; the invalid-hotkey dialog (wrong key
  named, buttons at the right, Use default keys restarts with F6/F7, OK closes and leaves the file); without
  `Screen/` (title, Calibrate and Show boxes off, status text); without `Pixels.dll` (the reader off, the DLL named); without
  `Names.dll` and `Numbers.dll` (both named, "are missing (build them"); without `Match.dll` (a message names it and its build, OK closes the app); Edit Rates and Create Rate open and close; Create Rate's suggestion for an unlisted name (`NotListed`: "Chaos Orx" and "Divine Orx" get Chaos and Divine Orb, "Qqqq Wwww" none); the window
  shows only once the start-up is over (20000 extra fetched pairs slow `LoadApi` down; caught at the first moment it
  shows, by pid, the window already has its start text and filled table).
- **Not covered:** a press of Fetch Rates (network and the history download), the Help button's browser, F6 and
  calibration (need the game), the New item window (needs a screen read).
- **Start-up order:** the window is built hidden and shown at the end of the start-up, after `LoadApi`, `LoadRates`
  and the first `RenderTable`; `Test_ShownWhenReady` covers that order. `WaitApp` also waits for the start text, which
  is set last, as a guard for every test that reads or clicks the window.
- **Keyboard and mouse:** a key pressed during a run reaches the app's window when it has the focus (a letter picks
  another item in the Buy list, an arrow another route), so it can fail a test. They can't be blocked without admin
  rights; instead `RunUITests.ahk` installs the keyboard and mouse hooks, and `Isolated` adds a note to a failure when
  `A_TimeIdlePhysical` shows real input during that test.

## Untested Files

- **`Core.ahk`, `UI/`, `Icons.ahk`, `Api.ahk`, `History.ahk`** — no unit tests: they need a window, the screen,
  files or the network. `Screen/` is tested on saved pictures, except the capture itself and calibration. The UI suite covers parts of them through the running app.
  `FuzzyMatcher` and `AlphaNumeric` are tested (`CoreTests.ahk`); `ResolveName` is pure and could be next.
- **`src/Content/Build-Content.ahk`** — runs at load time; its parsers need moving to an includable file before they can
  be tested against saved pages.

## Running

The runners in `tests/` run these files; see `tests/AGENTS.md`, "Running". For a single test, comment out the other entries of the `RoutingTests` list for the run, and restore them after.
