; Constants.ahk  -  the screen reader's built-in data
; Part of the optional screen reader: Reader.ahk in this folder includes it.
;
; Where to read on a 1920x1080 window, and the shapes of the game's digits, letters and most common names,
; measured from screenshots. Reader.ahk includes it first: the rest reads these globals.

#Requires AutoHotkey v2.0

; ---------------------------------------------------------------- where to read

; Boxes as x, y, width, height on a 1920x1080 game window.
global RowStep  := 32.25                 ; distance between rows at 1080p
global BoxNames := ["want", "have", "market", "avail", "availStock", "comp", "compStock"]
global RefBoxes := Map(
    "want",   [142, 344, 270, 22],    ; name under Buying
    "have",   [473, 344, 270, 22],    ; name under Selling
    "market", [466, 532, 134, 24],    ; Market Ratio numbers
    "avail",  [160, 748, 130, 27],    ; Available Trades, first ratio
    "availStock", [300, 748, 90, 27], ; ...and its stock
    "compStock",  [630, 748, 90, 27], ; Competing Trades, first stock
    "comp",   [490, 748, 130, 27]     ; Competing Trades, first ratio
)

; The keyboard-and-mouse layout of the exchange (the game's other UI): I Want and I Have at the top, Market Ratio
; between them, one list (Ratio, Stock) in a popup shown only while the mouse is over Market Ratio, no Competing
; Trades. Measured on 1920x1080 screenshots; scaled for other 16:9 sizes, or calibrated (Key... in the .ini). Its Market
; Ratio box reads nothing in the controller layout (40 screenshots checked); the layout is told apart by its "I Want"
; label.
global KeyboardRowStep := 23.33               ; distance between the popup's rows at 1080p
; Both layouts' letters (ReadLetters): rows a name may sit above or below where its box puts it, a hand-drawn box being
; rarely placed to the pixel. SearchBaselines infers this radius from the extra rows after normalisation to 1080p.
global BaselineSearch := 5
; Whole names of that layout, drawn in its font (KeyboardNames.png; NameByDrawing): where a drawing's top-left may lie
; in the band ReadLetters reads (x -2 to 14, y -6 to 16 at 1080p: the text starts 6 pixels into the box, both boxes
; alike), and how far the best name's NameScore must lead the next. On the saved pictures, the right name led every
; group, by 0.082 at least (197 groups of several names on 598 named sides; levels excepted, their digits are read).
global KeyboardNameBand := [0, -6, 0, 10], KeyboardNameOffsets := [-2, -6, 15, 17], KeyboardNameMargin := 0.02
; Every drawing is fitted only near where the text starts on screen (NameByDrawing): the band's first pixel over
; KeyboardTextStart[1], its first KeyboardTextStart[2] columns (the box's frame) left out; a drawing's top-left from
; KeyboardTextNear[1] before that edge to KeyboardTextNear[2] after it (a drawing starts 2 px before its ink), at every
; height: one line sits lower in the box than two. The right name fitted 0 to 3 px before that edge (371 of 373 sides 2
; or 3): 115 offsets instead of the 391 of KeyboardNameOffsets, the same decisions.
global KeyboardTextNear := [4, 0], KeyboardTextStart := [160, 4]
; The controller layout's names, drawn in Fontin SmallCaps and centred (GamepadNames.png; NameByDrawing with pad): the
; band around the name box (PadNameBand: x, y, width, height added), where a drawing's top-left may lie (PadNameOffsets,
; when no text start is found), and how far before the text's edge (PadTextNear): the right name fitted 1 to 6 px
; before it (260 of 301 sides 3; a faint first capital, T or J, starts the text later). With the keyboard's margins,
; every group of several is named right but Thane Myrk's Rune of Summer (its drawing fits at 0.74 at best: refused, the
; letters read it); with the right name left out, none is taken.
global PadNameBand := [-2, -10, 4, 20], PadNameOffsets := [-4, -8, 264, 24], PadTextNear := [7, 0]
; Then the best name's drawing where it fits must not put ink where the screen shows none: its largest patch of drawing
; over KeyboardStrayCuts[1] on band under KeyboardStrayCuts[2] (StrayInk) must stay under KeyboardStrayLimit. The lead
; measures a difference against the other names only, so a wrong name whose words mostly match passed it: with the right
; name left out, as for an item the drawings don't know, 119 of 156 sides took another (and 18 of 176 level sides
; another level: 6 for 9, 1 for 11, 5 for 7). Their drawings left a patch of 6 pixels or more (6's tail, a bracket one
; digit early, another word); a right name's, 1 at most, on every one of the 373 sides whose picture leaves several
; names. 4 is between; with it, none of those is taken, and every right name still is.
global KeyboardStrayLimit := 4, KeyboardStrayCuts := [160, 40]
global KeyboardBoxes := Map(
    "label",    [338, 186, 76, 22],   ; the "I Want" label, which tells the layout apart (KeyboardLabelPrint)
    "want",     [305, 226, 182, 30],  ; name under I Want (Fontin Regular, 16 px): one line, or two in a smaller size
    "have",     [805, 226, 164, 30],  ; name under I Have, up to the favourite star at 971 (read as "J"): Orb of
                                      ; Augmentation ends at 967
    "market",   [585, 187, 85, 20],   ; Market Ratio numbers
    "avail",    [526, 237, 100, 20],  ; the popup's first ratio
    "availStock", [624, 237, 88, 20]  ; ...and its stock, in darker digits, centred on x 664: the 1 of 1.536.000 starts
                                      ; at 628, ratios end by 622. Row 1 has the column line at 626-631, too thin or
                                      ; short for a digit, which ReadShapes drops before the number
)
global KeyboardStockCuts := [125, 110, 100]   ; brightness cut-offs for those darker digits (the usual 135 loses them)
global KeyboardLabelText := [10, 4]           ; where the label's text starts in its box, at 1080p: the same on all 371
                                         ; keyboard-and-mouse pictures (to 69, 17); a calibrated box is fitted to it
; Show boxes and Calibrate: a dark blue and a light yellow (Okabe-Ito, a palette for colour blindness), apart in hue
; and in lightness, so they stay apart for every kind of colour blindness.
global BoxColors := Map("gamepad", "0072B2", "keyboard", "F0E442")
; Two fixed texts of that layout as name prints (NamePrint): the "I Want" label, which tells the layout apart (0 to 1
; from it on 71 keyboard-and-mouse screenshots; 126 of 128 controller ones have no text there, the other 2 were 1, a
; keyboard-and-mouse one filed among them, and 441), and "No Stock", which stands for Market Ratio when nobody offers
; (0 to 2 from it on 24 screenshots; every ratio 605 or more).
global KeyboardLabelPrint := {width: 59, grid: ""
    . "2333222222111111111111122222222222222222222222222222222222222211"
    . "0001222210000001000001111000001111121111221111111111111111111111"
    . "5510222222355100025300220004300111001111110011111101011011111100"
    . "6510111110045400002510110004001100210021001200010013100211111122"
    . "5510111111015520001540000242001004451011101552000036200000440000"
    . "6610111222000251003552002520010030044000201424520036101200340011"
    . "6610111122200044122025113200200342235300001300144246101100340011"
    . "6610111111200025530005540001102200002552001300002555101100340000"
    . "1100111111112001300100210001110001100010000000100001000000010000"
    . "1111111111111100001100000111111111111111111111111111100000000000"
    . "1111111111111110001111000000000000000000000000000000000000000000"}
global NoStockPrint := {width: 70, grid: ""
    . "0000000000000000000000000000000000000000000000000000000000120000"
    . "0000000010000000000000000000011000000000000000000000000000140000"
    . "4200000030000000000000000130000100010000000000000000000000230000"
    . "2330000120000001310000000241000000420000010131000011021000410013"
    . "0023100200022000140000000023320000300000220014000220000001410000"
    . "0003410200040000140000000000242001300001400014001300000003333000"
    . "0000333200140000320000000000033003200002400032002300000003103200"
    . "0000024000041002100000001000220003311000410110000331000014001320"
    . "0000000000000000000000000000000000000000000000000000000000000000"
    . "0000000000000000000000000000000000000000000000000000000000000000"
    . "0000000000000000000000000000000000000000000000000000000000000000"}

; ---------------------------------------------------------------- what to recognise

; The game's digits as 8x10 brightness grids, averaged from real screenshots; a digit may have several, split by |.
global DigitShapes := Map(
    "0", "01445620043126623610028666000067750000587500003876000057671000642740026004732420",
    ; The second 1: the gold cost's at cut-off 110, 4 pixels wide, which read as 4 (915 as 945). From the gold of
    ; gamepad\spirit-gem-8-for-18; flux-17-for-7 (17.532 read as 47.532) checks it.
    "1", "23447777555588881100788800007788000078880000788800007888000078880000788800007788"
        . "|55667722225588330033882200338822003388330033883300338833003388330033883300227733",
    "2", "36545740671128732100068600000684000008700000670000056100005300001761111178777776",
    "3", "36556630660028831000088300004620000476300000078700000588000007860001573035665200",
    "4", "00006710000277100025671001526710152067104400671066557864111167300000671000006720",
    "5", "58666652570000006700000057654200000048740000188700001687000028750013771025664100",
    "6", "01564246147400014630000065200000762115867410016874100028652000283651006415652450",
    "7", "68888897022226940000096000006900000494000007800000681000019600000770000047200000",
    "8", "15534740463004715840036138732530027884001354884054100587640002776620047437534750",
    "9", "23335630442115736410017764000068761000585763237800110277000003841000464056567400"
)
global MaxShapeError := 700              ; above this a shape is rejected, not guessed

; Item pictures (keyboard-and-mouse layout): the picture left of a name, and each icon in Content\Icon, shrunk to
; IconGridSize x IconGridSize over the field's dark colour, are compared by their average colour difference (0-255).
; The right picture scored 13 to 19 on four screenshots; the nearest other item 25.7 or more. Items that share their
; art (Chaos, Greater and Perfect Chaos Orb) score the same, so a picture names a group; the name's letters pick in it.
global IconGridSize := 16
global IconCoarseSize := 4               ; the coarse grid that comes first (CoarseGrid), in blocks of 4x4 cells
global IconGridVersion := 3              ; raise it whenever ImageGrid or Grids.bin changes, so the file is made again
                                         ; (2: tall and wide icons keep their shape; 3: the coarse grids are saved too)
; Where the picture is, from its name box at 1080p: x and y offsets, and its size. Controller layout: above the name,
; 52x52 (250, 260 for Buying); keyboard and mouse: left of it, 40x40 (268, 221 for I Want). Fitted on screenshots.
; Then the tier badge in the picture's corner: x, y, width and height from the picture's top left. The game draws II or
; III there on a Greater or Perfect orb, whose art is the base orb's: white strokes on black (BadgeCut).
global IconOffsets := Map("gamepad", [108, -84, 52, 36, 32, 16, 15], "keyboard", [-37, -5, 40, 23, 22, 16, 15])
global BadgeCut := 200                   ; brighter than this is a badge's stroke
global MaxIconError := 23                ; above this no icon matches
global IconGroupGap := 3                 ; icons within this of the best one count as the same picture

; Item names as pictures: width in pixels, then a 64x11 brightness grid (1080p).
; Names you teach the script are added from the .ini file.
global NamePrints := [
    {name: "Divine Orb", width: 92, grid: ""
        . "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
        . "0000000000000000000000000000000000000000665640000000000000000000000000000000000000000456"
        . "4100000000000000820047100300410000301500020000320012210000017100481002221000222082000740"
        . "0420250001300700047100530041000000044000064026006202603682000540042005301600070003463052"
        . "0044100000042000054026006202745182000630041001715200070002007562004400000004600006302767"
        . "3002602682004400041000673000070002000582004200000001740056002713720260062222000000000004"
        . "0000020000000010000221000000035400000200010022200000000000000000000000000000000000000000"
        . "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"},
    {name: "Vaal Orb", width: 76, grid: ""
        . "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
        . "0000000000000000000000000000000000000000573000005600000000000000000000000000000003566410"
        . "0000000000000000166100016300004200000042000025000000000373000584001222100002222002740004"
        . "4000156700000267200027100000002740000167005610650026103600473035000051061000020661002710"
        . "0000002820000058005610640027436200067360000564454000554574002720000000286100006700576730"
        . "0026102600017710001400007304400037102720000000037600056000571174002610060000010000000000"
        . "1111000001000222200000000244200000120002100222100000000000000000000000000000000000000000"
        . "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"},
    {name: "Chaos Orb", width: 90, grid: ""
        . "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
        . "0000000000000000000000000000000000000000004666300000000000000000000000000000000000001567"
        . "4000000000000000371002300310002100004200000353000025300000034000550012220000222074000000"
        . "0420004200026700036002730230000000271000062056005002603684000000044111520002063008200066"
        . "0164000000280000062056004002746277000000043000520055455008300066000372000027300005105767"
        . "1002602637500030042000420140004306710161000033000003620053005713500260060025410000000000"
        . "0000000100044200004520000000044200001200010022100000000000000000000000000000000000000000"
        . "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"},
    {name: "Exalted Orb", width: 101, grid: ""
        . "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"
        . "0000000000000000000000000000000000000000655400000000000000000000000000000000000000000015"
        . "6620000000000000800000300310012000220012222101220002331000000340006100222000222080000053"
        . "2500067000240000330004100007004300000710003402600500511686510017500022630024000023000441"
        . "0017000600000800002402600400544280000017500054550024000023000440001700050000073000330276"
        . "7100510682000030360410043024000023000420000700220000036200500271350051062221000002110000"
        . "1002220000000022000222000000000442000020000012200000000000000000000000000000000000000000"
        . "0000000000000000000000000000000000000000000000000000000000000000000000000000000000000000"}
]
global MaxNameError := 150
