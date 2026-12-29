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

Tests `Core.ahk`'s name matching, 7 tests: `AlphaNumeric` (accents, apostrophe, colon, brackets, hyphen); `EditDistance`,
exact and with a limit;
`FuzzyMatcher`'s letters-only run ("OISIN S OATN" is 0.75 as given, 0.917 letters only; seen failing without that
run); exact names, the threshold, the first-word rule; `unclear` (BEXR/OX IDOM/level 1B unclear, exact and long names
not) and `ResolveName` returning "" for an unclear name without learning it (both seen failing without the check);
speed: 4 readings against 728 made-up names (`SpeedNames`; the item list is git-ignored) under 2000 ms, measured at
940 to 1060 ms with `EditDistance`'s early stop and 2980 to 3560 ms without (seen failing without it). Time-based: raise
the limit, with a note, if CI is that slow. Declares the main script's globals `Core.ahk` names with harmless
values, and stubs its calls into the `UI/` files and `Api.ahk` with `NotInTests`.

### The screen reader's tests and `tests/fixtures/exchange/`

`ScreenShared.ahk` (~90 lines: the app's files with their stand-ins, the crop constants, `LoadScreen`, `BoxAt`,
`KeyBoxAt`, and `UseContent`, `NameKey`, `InGroup` for the icon tests), `ScreenReaderGamepadTests.ahk` (~400 lines:
`Screens`, the numbers and names of the controller pictures, `NameFromLetters`, Item Not Set) and
`ScreenReaderKeyboardTests.ahk` (~290 lines: `KeyScreens`, the layout, Market Ratio or No Stock and the popup list of
the keyboard pictures, names in a group). Both run with `RunScreenTests.ahk`.

Tests `Screen/` on pictures of the Currency Exchange cut from 1920x1080 screenshots the user took (all in the user's
Steam screenshot folder):

- **`gamepad/`**, the controller layout: 260 pictures (10 of them the Greater and Perfect orbs, 12 with a box over
  an icon or name), 606x658 cut at x 140, y 250 (`CropX`, `CropY`): the area the
  reader looks at, both lines of a two-line name, and the item pictures above the names. Re-cut from the original
  screenshots when the pictures were added (they were 606x578 from y 330 before; the same pixels, 80 rows more on
  top). 62.6 MB.
- **`keyboard/`**, the keyboard-and-mouse layout: 367 pictures, 740x200 cut at x 260, y 180 (`KeyCropX`, `KeyCropY`):
  both name fields with their pictures, Market Ratio and the popup list. Four with the popup (one with a single offer),
  two without it (`-no-list`: the order fields show there instead).

The PNG files hold the picture only: no metadata (copied pixel by pixel into a new image; only the `IHDR`, `IDAT`,
`IEND` chunks kept; neutral file names). The user's local `tests/fixtures/Crop-Screenshot.ps1` (git-excluded) makes
them (`CROP_LAYOUT=keyboard` for the second set).

- **What is tested:** the reader's own recognition, on the boxes it uses (`RefBoxes`/`KeyBoxes`, `RowBox`, moved by
  the cut): `ReadNumbers` on Market Ratio and every row of the lists (ratio and stock), `IsBlank` on the empty rows that
  end a list, `ReadRows` on the keyboard popup (no row from the order fields), and `ReadLetters` on both item names;
  `NameFromLetters` (what `ReadName` does with a reading of a name not seen before) on typed readings: a clear name is
  named, a level or a name one letter from another is asked about (seen failing without the check); in a group (the
  items sharing a picture): a group of one is the answer, a clear or clearly closest reading picks, a level is asked
  about offering the group; on the letters really read from the keyboard pictures: the Chaos Orb picked from its group,
  the two-line Zarokh key asked about among the keys. `ReadName` itself on the three "Item Not Set" pictures: no name,
  the side reported as not set, nothing learned or asked (seen failing without the check; the `.ini` of the tests
  doesn't exist, so only the built-in name prints are known). No icons here (`IconFolder` is empty): `IconGroup` finds
  none, so names are read by their letters alone, until a picture test loads the real ones (`UseContent`).
- **Expected values** (`Screens`, `KeyScreens`) are typed from the screenshots, never from a run of the reader.
- **Stubs:** `Core.ahk` is included (the real functions, tested by `CoreTests.ahk`); `SetStatus` throws if called, so
  no test passes on a stand-in. `AskName` is a recording fake (`Asked`, with the names it would offer): it answers ""
  as if the New item window were closed, so nothing is learned or written.
- **250 tests:** one per controller picture for the numbers and both lists, one per keyboard picture for the layout's
  "I Want" label, Market Ratio or "No Stock"
  and the popup list, one for all 230 names, which lists every misread, one for `NameFromLetters`, two for names in a
  group, and one for "Item Not Set" (`Test_ItemNotSet`). The amount and the gold are no longer read, so no longer
  tested (a user decision: gold comes from PoE2DB).
- **Regressions caught:** "Perfect" read as "FERFECT" (a second P, checked on four other names); with the
  second set, 21 names and 2 ratios (shapes for Q, Z, a few digits, brackets and the smaller font, apostrophe and
  hyphen marks, touching digits, the fewest-spaces rule); with the fourth set, J, the other
  digits, colons, accents, two-line names, the space of the smaller font and the gold font's 1. Keyboard layout: the
  stock box caught the column line under the header (row 1's 59 read as nothing), then cut the first digit of
  38.000 and 1.536.000: the stock is centred, so the box now starts at x 624 and `ReadShapes` drops shapes before
  the first digit that are too short, too thin or hang from the box's top edge (the line). With the seventh set, a speck of the header's edge
  inside row 1's ratio (1:49498 read as 1.:49498 at one cut-off): a dot touching the top edge is dropped anywhere.
  With the eighth and ninth sets (controller): the H of a long name broken into I-I (its crossbar kept as a hyphen;
  the fewest-breaks rule now counts hyphens), the X and F of DEXTRAL and HEAD OF at one cut-off (shapes added), and
  Revered Starlit Ore's tall icon, stretched to a square, matching other items better than itself (`ImageGrid` now
  keeps an icon's shape).
- **Shapes taken from a picture** are named in a comment above them in `LetterShapes`; a picture checks a shape only if
  the shape wasn't taken from it. The small-font H and N come from `grannell-rune-for-divine`; the seven `*-for-grannell-rune` pictures check them
  in the right box, `grannell-rune-for-myrk-rune` in the left.
- **`LoadScreen(name, folder)`** loads a picture through GDI+ into a bitmap like `CaptureGame`'s; **`BoxAt(name, n)`**
  and **`KeyBoxAt(name)`** give a reader box inside the cut picture; **`Numbers(frame, name, n)`** reads it.

### The item pictures (`Test_IconNames`, `Test_IconKeyNames`, the badges)

**Covered sides** (`blocked` in a controller entry: the cursor's square or an item's tooltip over the icon or name, the
negative cases): the letters test skips that side, and the picture test reads it with `ReadName`, as F6 does. Where the
box hides the picture (`hidden`, 5 sides) the reader must report it covered and name and ask nothing; elsewhere (only the
name or a corner covered, 9 sides) the picture still names the item, and the right name or a question passes, never
another item. `Covered(screen, side)` in `ScreenReaderGamepadTests.ahk`. Checked by disabling the covered check: the
hidden pictures fail.

`Screen/IconMatch.ahk` and `ReadName`'s order with the item pictures, one test per picture in each layout's file
(`... : item pictures and names`), with the real item list and icons (`UseContent`): `RunScreenTests.ahk` needs them
(exit code 2 without), and CI (`screen-tests.yml`) builds them first. The tier badge (`BadgeStrokes`) on every tiered and base orb of both
layouts (`Test_Badges`, `Test_KeyBadges`: 2 on Greater, 3 on Perfect, 0 on the base orb), and `TierFilter` on typed
groups. In `ScreenReaderGamepadTests.ahk`, for both layouts: `Test_IconGridFile` (`Grids.bin` saved and loaded back,
grids and coarse grids byte for byte; another stamp, a short or a missing file ignored) and `Test_CoarseSameGroups`
(the two-step match gives the groups of comparing every full grid, on every 10th picture of each layout; it uses
`KeyScreens`, so it needs `ScreenReaderKeyboardTests.ahk` too, as `RunScreenTests.ahk` includes it). A coarse error
made 3 times too large fails it. `Test_EmptySlotGroup`: an empty "Item Not Set" slot matches more than one icon (18 on the
saved pictures), since `ReadName` takes a group of one as the answer before reading the letters. `ScreenShared.ahk` includes `Routing.ahk` with its globals and `CoreTests.ahk` (`RoutingTests.ahk` can't come
along to `RunUITests.ahk`: `UITests.ahk` has a `Test_MaxTrades` too).

- **Controller layout:** every one of the 246 names (the "Item Not Set" ones aside) is in its picture's group; with
  the letters read, every name is named without asking, except those with a level, which are asked about among their
  group.
- **Keyboard and mouse:** the whole of `ReadName`: every name in its picture's group, then named right, or asked about
  with the right name among those offered; never named wrongly, and a level never named.
- **Keyboard and mouse, last run:** of 294 names ("Click to Select" aside), 168 named at once, 88 asked about for a
  level, 38 asked otherwise (long names whose group the letters can't decide: the reliquary keys, Gnawed Rib, a few
  runes, an omen, a liquid, a catalyst), none named wrongly. Before the tier badge, 49 of 240 were asked otherwise,
  mostly the Greater and Perfect orbs; with it, none of them. Seen naming wrongly before the 0.6 in `NameInGroup` (Perfect Orb of Augmentation as Orb of
  Augmentation).
- **Click to Select** (no item chosen, keyboard layout): no bright text in the box, checked on every keyboard picture;
  those sides have no picture test.
- About 6 minutes of the unit run (130 ms per name against 728 icons).

### `UITests.ahk` (~360 lines)

Tests the whole app, the way a user meets it: starts a copy, waits for its windows, presses buttons, reads what they
show. Run by `tests/RunUITests.ahk` (see `tests/AGENTS.md` for when and on CI).

- **Isolation:** `NewApp(ini, reader)` copies `src/` (main script, `Lib/`, `Content/`; never the user's data) to
  `%TEMP%\PoE2-CX-Optimizer-UITests\<n>` (`TEMP` as a long path, `LongPath`: an app restarted by `Reload` runs under
  its long path, and the folder checks must match it), optionally without `Screen/`, writes the `.ini` as UTF-16, and adds
  `ApiFixture(dir, divines)`: three fetched rates for the current hour (Chaos→Exalted 17.5, Chaos→Divine 0.05,
  Divine→Exalted 400, stock 100000, or `divines` Divine Orbs for the last one, to make it run short), so the start-up fetch finds the latest hour loaded and makes no request. Less than a minute before the next hour,
  `ApiFixture` waits for it: otherwise the app finds a newer hour at start-up and fetches GGG's real rates over the
  fixture (it happened once: Max stock showed `?` in the OutputCap test). `UiTest` wraps every test so `StopApps` ends each
  app started from the test folder, pass or fail, and then checks that every copy (`UiDirs`) still holds the fixture
  (`Test League`); the runner removes the folder at exit.
- **Driving:** `WaitWindow(title, dir)` (exact title, `SetTitleMatchMode 3`, and only windows of apps started from that
  folder, so a copy the user runs is never touched); `WaitApp(dir)` for the main window, which also waits for the start
  text (see "Start-up race" below); `Button(hwnd, text)` by class and **exact** text, because a label
  that contains the button's words would match first otherwise; `Press` posts `BM_CLICK` (posted: a button that opens a
  dialog would block a sent message); `HasText`, `RouteRows`/`RouteColumn` (`ListViewGetContent` on the route table).
- **The 11 tests:** route details (9 columns, no Exclude?; the top route's result; the table of trades, one row each,
  7 columns, headers not sortable, the stock in the item received, the short trade marked and named; a row picked with
  the keys is shown); Max gold per trade (centred
  with Average the rows under the table, hides the route through Divine at a limit of 1,
  keeps the direct trade, the summary says why, tick and limit remembered); start-up (window, Help after Open history in one row, start text kept, button not left on Stop);
  every `[Settings]` default written (and `MinEdge` no longer); `OutputCap` in Max stock; `MaxTrades` 1 / default / `abc`; the invalid-hotkey dialog (wrong key
  named, buttons at the right, Use default keys restarts with F6/F7, OK closes and leaves the file); without
  `Screen/` (title, Calibrate and Show boxes off, status text); Edit Rates and Create Rate open and close; the window
  shows only once the start-up is over (20000 extra fetched pairs slow `LoadApi` down; caught at the first moment it
  shows, by pid, the window already has its start text and filled table; seen failing without the fix).
- **Not covered:** a press of Fetch Rates (network and the history download), the Help button's browser, F6 and
  calibration (need the game), the New item window (needs a screen read).
- **Checked once that it catches a fault:** with the start-up fetch made to report (`FetchRates(BtnFetch)`), the
  start-up and no-reader tests failed; restored after.
- **Start-up race (fixed in the app):** `BuildWindow` showed the main window before `LoadApi`, `LoadRates` and the
  first `RenderTable` ran, and the start text was set last; it is now built hidden and shown at the end of the start-up. Tests that read or clicked the window as soon as it appeared
  failed now and then (the route rows in `Test_MaxTrades`; Edit Rates' "3 of 3 rates" once). A probe that read the
  table at the first sight of the window got 0 rows once in 8 starts, and 2 rows every time once the start text was
  there. `WaitApp` still waits for it, as a guard; `Test_ShownWhenReady` covers the app's order.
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
