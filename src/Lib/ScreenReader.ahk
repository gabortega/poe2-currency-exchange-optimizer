; ScreenReader.ahk  -  optional screen reader for PoE2-CX-Optimizer.ahk
; Written for this script; it is not the general OCR library.
; Not a program of its own: PoE2-CX-Optimizer.ahk includes it if it is in the "Lib" folder.
; Delete or rename this file to work without it. The read hotkey, Calibrate and Show
; boxes are then switched off, and rates are typed in with Edit Rates > Create.
;
; Only looks at the screen, once per press of the hotkey. Results go to StoreRead in
; Core.ahk. The rest of the script reaches this file only through "Reader" below.

#Requires AutoHotkey v2.0

global Reader := {read: ReadExchange, calibrate: Calibrate, showBoxes: ShowBoxes}

; ---------------------------------------------------------------- where to read

; Boxes as x, y, width, height on a 1920x1080 game window.
global RowStep  := 32.25                 ; distance between rows at 1080p
global BoxNames := ["want", "have", "market", "avail", "availStock", "comp", "compStock", "amount", "gold"]
global RefBoxes := Map(
    "want",   [142, 344, 270, 22],    ; name under Buying
    "amount", [236, 394, 80, 27],     ; amount being bought
    "gold",   [400, 559, 100, 25],    ; gold cost of the order, coin icon included
    "have",   [473, 344, 270, 22],    ; name under Selling
    "market", [466, 532, 134, 24],    ; Market Ratio numbers
    "avail",  [160, 748, 130, 27],    ; Available Trades, first ratio
    "availStock", [300, 748, 90, 27], ; ...and its stock
    "compStock",  [630, 748, 90, 27], ; Competing Trades, first stock
    "comp",   [490, 748, 130, 27]     ; Competing Trades, first ratio
)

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

; Letters of the game font (capitals and small capitals look alike once resized):
; letter, 8x10 brightness grid, width as twentieths of the height. The digits are those of a gem's level, the one place
; a name has them (old-style figures, some reaching above or below the line). Apostrophes, hyphens, colons and accents
; are too small to be shapes: LetterParts keeps them as marks.
global LetterShapes := [
    ["A", "00025000000671000025720000527600015057100563582016655760260005725200017461000066", 20],
    ["A", "00016400000565000014461000411640014004510342246104544465140000364100001650000005", 18],
    ["A", "01661000356640006446610051156400400176102222661033445543000003650000016600000056", 12],
    ["A", "00028500000686100025582000521760015005710563358316655576250000475200002761000006", 18],
    ["A", "00015100001682000026660000522720015017400220057116776772250001755200004761000027", 18],
    ["B", "56877710256105653561026625610410358887103560047725610058357100583561016725877610", 14],
    ["B", "44555000566457205650055256500520567774004663476457500277565001685750026546777610", 14],
    ["C", "00356663046313663740002375000000820000008400000076000000674000003773000304773453", 15],
    ["C", "00157640048534773840004468000000860000008700000088000000585000001884001502788773", 16],
    ["D", "66555300841167408200267382000276820000678200005782000066820003738200264085226400", 15],
    ["D", "87677620860037737600028676000077760000477600005786000068760000757600166087777500", 16],
    ["E", "36876788027600040276000002770000027755550277553202770000027600000277000002888887", 12],
    ["E", "88777788877200048772000087720000877655548876553287720000877200008761000088888887", 10],
    ["E", "77767777765100037761000087610000777544447776443276610000776100007761000077777777", 10],
    ["E", "66655566884111358820000088200000885222218875553188300000882000008840000088755555", 9],
    ["E", "55555544876444568651000097510000876423228777664286510000865100008651000088888887", 10],
    ["F", "77776777776100037761000077610000777544437775443276610000776100007661000076610000", 10],
    ["F", "55555444876445568651000086510000876433228877664186510000865100008651000087510000", 10],
    ["G", "00356653046312663730002375000000830000008400000076000026684000283773003803772367", 15],
    ["H", "82000028710000177100002772000027865555687532335771000027720000277100001782000017", 18],
    ["I", "88887777888877778888666688886666888877778888666688886666888866668888666688887777", 4],
    ["I", "77777777888888888888888888888888888888888888888888888888888888888888888888888888", 3],
    ["I", "77776666777766667777666677776666777766667777666688885555888866667777666677776666", 4],
    ["I", "77776666666655556666666666665555777755556666555566665555777755556666555566665555", 4],
    ["I", "66665555888866668888555588885555888855558888555588885555888855558888555588885555", 4],
    ["K", "66100056761003426610450066344000766510006656400076116400661046106610056576100167", 14],
    ["L", "87200000871000008720000087100000871000008720000087200000872000008710001588888876", 12],
    ["M", "76000066670000766700017656100456442015565361245650715246406640564047205620170056", 24],
    ["M", "52000015640000366500004645200156345004363260042641521206402420064005200640042006", 20],
    ["M", "63000034860000778700028777200277454002462230022720511227204440162038602720282017", 22],
    ["N", "71000006871000058860000566860005525850055005852550005866500006885000006850000016", 18],
    ["N", "20000015720000268720002666710026217710162017712620027656200027862000028620000046", 18],
    ["O", "00456510044115613710028475000077820000588200005885000067671000743740026004642310", 16],
    ["O", "01678710175027716600028572000177820000568200005785000166771001724860065004777400", 20],
    ["O", "00566660054001655500001661000005610000046100000463000005550000163750004403665530", 18],
    ["O", "03546740264004745600016773000047720000278200002784000027771000464740026304743530", 16],
    ["O", "00366500066447725600017672000047710000277200002772000027760000465850027205877610", 18],
    ["P", "28725651086001860870006808600058086000660875541008611000086000000870000008700000", 13],
    ; The capital P that starts a name, stem in the first column: without it, "Perfect" read as "Ferfect" (the F
    ; above scored 476, the P before it 823). Taken from tests\fixtures\exchange\gamepad\transmutation-for-perfect.png.
    ["P", "87535631871004768720017787100168871001668865530087410000872000008720000088200000", 11],
    ; Q and the level of a gem, from the second set of screenshots (gamepad\liquid-suffering-for-hysteria,
    ; spirit-gem-14-for-divine and spirit-gem-20-for-divine); the other pictures with them check these.
    ["Q", "02555640363004746400006772000037720000277400003746410242014663000002640000003654", 13],
    ["R", "87787300850068108500385085002840850058007777720085487000850486008700586086000684", 16],
    ["R", "68778500561017405610056056100561571016205777740057567200561067105710067157200176", 18],
    ["R", "66555300841157308200166082000560820016408522440085357300820067308200266183000375", 13],
    ["R", "77677500761016408600056476100564760016207766640076467200860056107610056577200167", 14],
    ["R", "66666400650016416500045365000453650005107655530065356100750055106610055476100166", 14],
    ["R", "63132000610040006100500061005000710030006565000263360004610520146101503363006451", 20],
    ["R", "35454100486268402850077038500480385006703875562037667300285077203840078128500177", 16],
    ["S", "25777864760000558610000078750000258885000016886500003689000001685100016767878741", 12],
    ["S", "01566500664335537500002187410000578751000068872000006776000002774000026577888710", 12],
    ["T", "78888887001661000005610000056100000571000005610000056100000561000005610000056100", 18],
    ["T", "56766776000550000004500000045000000450000004500000045000000450000004500000045000", 18],
    ["T", "45455455743685460005830000058200000583000005810000058000000580000005810000058200", 16],
    ["T", "65566555000440010002200000022000000220000002100000021000000210000002200000022000", 16],
    ["U", "67100005571000025720000257200002472000032720000227100002272000041760004602788871", 18],
    ["U", "55000015661000165610001656100016561000055610001656100005561000152740005505877750", 18],
    ["U", "66000017750000066500000665000006750000076500000675000007750000165730015505676750", 16],
    ["V", "67100017272000161760002505710052028402610066052000271610001764000005710000025000", 20],
    ["V", "57000056370000560510006202400040007101200075050000672600002752000005400000001000", 17],
    ["W", "60070006700500055202100543024022230450200514700004346420035256200260270000400500", 28],
    ["X", "88100484486005700772371003877400006860000058700003858600084078106600387080000685", 16],
    ["Y", "65000036562000461660006302640420004654000006600000056000000560000005700000057100", 12],
    ; The smaller font of a long name (letters 9 pixels high), from gamepad\tzamoto-core-for-divine, where each matched
    ; at 200 to 570; gamepad\grannell-rune-for-divine and guatelitzi-core-for-divine check them. The small D, from the
    ; SHARD of gamepad\raven-shard-for-perfect-grounding (it read as O at 437); sevira-signet checks it.
    ["S", "45768720642124208400000077410000247742000046872000005653000025634322553077777600", 13],
    ["S", "00355300453135108600000087300000567400000014761000004740000006631000064055324610", 11],
    ["U", "68200018482000083820000738300008383000083830000838300008074000170672226204787770", 17],
    ["L", "46650000366500003565000035640000355200002553000025530000355300003565223535876777", 13],
    ["R", "68777500585256003830084028300750283017102855620028457100283057103830066038300584", 17],
    ["E", "56876764466512332553000025530000356522003565220025530000355300003575221035888864", 13],
    ["F", "56776764467612332563000035520000356522002575220025530000355200003553000025630000", 13],
    ["F", "25742343037100000261000002620000027554000274210002610000026100000261000002710000", 12],
    ["C", "01677772046222723710004077000000870000008700000077000000584000000675224004787760", 17],
    ["I", "44688655335886552258864433588633225885332258853333588533335885223358864433588655", 6],
    ["Y", "68300284184003800670065000751600004861000007700000077000000760000007700000067000", 17],
    ; H and N of that font occur only in gamepad\grannell-rune-for-divine (H read as U at 534): taken from its THANE
    ; and first N of GRANNELL, so that picture checks only the second N. Another long name with H or N would check them.
    ["H", "45100035372000373830003828200038385212583851215828200038283000283820002838200038", 17],
    ["N", "50000053610000638600007377600063617600637027507270027572700028737000048360000182", 17],
    ["D","68778740271005852720006827200027271000162720001627200017271000272710047228887610", 18],
    ; More of the smaller font, from the left name of gamepad\zarokh-temporalis-for-sekhema, where they matched at 170
    ; to 370 (and the H broke into "IJ" in Blessed Bonds); the Blessed Bonds pictures check them.
    ["R", "44554000455453005640361056200520562006205652430056547300562046205620046456200277", 15],
    ["O", "00255400014456201710167166000086850000778500006786000076670000711662254005877710", 17],
    ["K", "35300045354001543550033035523300257630002577400035656300355246203550046425500277", 15],
    ["K", "37400075385005603840460038325000285730002868400038358100282077003830185038400584", 14],
    ["H", "63000056740000578500005885000058863223688632136885000058850000588500005885000058", 15],
    ["E", "34555455456544554685101125830000258522112586553135840000358200003585222236888888", 11],
    ["U", "46100054470000555800005658000055580000555800005538000055281000640662225004777840", 17],
    ["A", "00026000000470000007850000446700007038300371386006411670070000845500007764000067", 17],
    ["P", "44555400555445315640036746200068562000575652233156521100562000005630000056510000", 13],
    ["Q", "01445620171016716600007685000077850000686700007117622540012661000001721000002552", 13],
    ["S", "01455531234455437400012385210000567631000246774100004777000015674322465577777742", 11],
    ; The H of the smallest font, that of a name on two lines (8 pixels high), from the ZAROKH of the left name of
    ; gamepad\zarokh-sekhema-for-temporalis (it matched at 300 to 320 and broke into "FI" at cut-off 130); the other
    ; two-line pictures check it.
    ["H", "68000077580000775800007658101176585455765733237558000075580000755800007658000076", 20],
    ; Z touches its neighbours; cut from the TZ of gamepad\atziri-devotion-for-divine.
    ["Z", "45555554565557820000275000016610000572000027500001660000057100002740000378888886", 18],
    ["0", "05627710371017707600068285000484850003858500038585000384870004806810066017624600", 14],
    ["1", "24667864542468650000586500005865000058650000586500005865000058650000586500005865", 9],
    ["2", "46524730440016750000057600000653000017300000440000035100002520000254100046755555", 12],
    ["4", "00005720000377100015561001302720051026203620373023325752000027100000272000001610", 13],
    ; The other digits of a level, each from one gem picture of the fourth set (gamepad\spirit-gem-7-for-17, -8-for-18,
    ; -6-for-16, -5-for-15, skill-gem-3-for-13, -9-for-19, the left name); the others with that digit check it. J from
    ; the JEWELLER of gamepad\lesser-jeweller-for-perfect-jeweller (it read as ")"); Jawbone, Jiquani, Majesty check it.
    ["3", "46524730440006640000065300015610000147410000057700000487000016640001462034453000", 10],
    ["5", "87666631841110008200000042233200000177530000467600003676000067400035760034551000", 9],
    ["6", "00266550047211100750000068100000883467508700068387000485780003834840057006722610", 12],
    ["7", "57777784011126700000076000005700000083000005700000272000007600000180000005500000", 12],
    ["8", "02545510181006606800057027620520017874000266771036002672850003857600048347422640", 12],
    ["9", "06426710570007707700068087000584781005842762368300000770000018502001670045565100", 12],
    ["J", "00007777000088880000888800008888000088880000888800008888000088770033662255440000", 4],
    ["(", "00003520003541001486100067830000678200006782000046840000037610000014420000003520", 5],
    [")", "44220000006633000011884400007777000077880000668800007766004488111177220055110000", 4]
]
for shape in LetterShapes
    shape[2] := StrSplit(shape[2])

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

LoadNamePrints()

; ================================================================ reading

ReadExchange() {
    static busy := false
    if busy
        return
    busy := true
    try {
        DoRead()
    } catch as err {
        SetStatus("Read failed: " err.Message)
    }
    busy := false
}

DoRead() {
    hwnd := WinExist(GameTitle)
    if !hwnd {
        SetStatus("Game window not found.")
        return
    }
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    boxes := LoadBoxes(cw, ch)
    if !boxes {
        SetStatus("No calibration for " cw "x" ch ". Click Calibrate.")
        return
    }

    ; One capture per key press. Everything below works on this same picture.
    frame := CaptureGame(hwnd, cx, cy, cw, ch)
    if !frame {
        SetStatus("The game picture came back black (" cw "x" ch "). In the game's Graphics settings, set Mode to Windowed Fullscreen.")
        return
    }
    try {
        market := ReadRatio(frame, boxes["market"], ch / 1080)
        avail  := ReadRows(frame, boxes["avail"], boxes["availStock"], ch / 1080)
        comp   := ReadRows(frame, boxes["comp"], boxes["compStock"], ch / 1080)
        noAvail := IsBlank(frame, boxes["avail"], ch / 1080)     ; "No Available Trades"
        noComp  := IsBlank(frame, boxes["comp"], ch / 1080)      ; "No Competing Trades"
        if (!market && !HasFirst(avail) && !noAvail) {
            SetStatus("No ratio found (" cw "x" ch "). Saved what I saw as PoE2-CX-Optimizer-debug.png next to the script.")
            SaveDebug(frame)
            return
        }
        wantUnset := haveUnset := false
        want := ReadName(frame, boxes["want"], "Buying", ch, &wantUnset)
        have := (want = "" && !wantUnset) ? "" : ReadName(frame, boxes["have"], "Selling", ch, &haveUnset)
        if (wantUnset || haveUnset) {               ; "Item Not Set": nothing to read yet, and not an item
            SetStatus("Choose the item under " (wantUnset && haveUnset ? "Buying and Selling" : wantUnset ? "Buying" : "Selling")
                . " in the Currency Exchange first, then press " KeyRead " again.")
            return
        }
        if (want != "")
            LearnGold(frame, boxes, want, ch / 1080)
        if (want = "" || have = "" || want = have) {
            SetStatus("Could not identify the pair (" cw "x" ch "). Saved what I saw as PoE2-CX-Optimizer-debug.png next to the script.")
            SaveDebug(frame)
            return
        }
    } finally {
        DllCall("DeleteObject", "ptr", frame)
    }

    if (noAvail && noComp) {
        SetStatus("No trades listed for " want " and " have ". Nothing changed. If the lists were still loading, press " KeyRead " again.")
        return
    }
    ; Market Ratio equals the first Available row, so the two confirm each other.
    sure := noAvail || (market && HasFirst(avail) && market.a = avail[1].a && market.b = avail[1].b)
    if (!noAvail && !HasFirst(avail))
        avail.InsertAt(1, {n: 1, a: market.a, b: market.b, s: 0})
    StoreRead(want, have, avail, comp, sure, noAvail, noComp)
}

; Known picture first, then letter by letter. You are asked only if that is unclear.
; notSet: the box shows "Item Not Set" (no item chosen on that side); the name is then "".
ReadName(frame, box, side, ch, &notSet := false) {
    notSet := false
    print := NamePrint(frame, box, ch / 1080)
    if !print
        return ""                                   ; nothing bright in the box
    name := MatchName(print)
    if (name != "")
        return name
    ; Not seen before: read it letter by letter. "Item Not Set" reads clearly and would pass as a new item.
    seen := ReadLetters(frame, box, ch / 1080)
    if (notSet := FuzzyMatcher(seen.text, ["Item Not Set"], 0.82) != "")
        return ""
    return NameFromLetters(seen, side, print, ch)
}

; What a letter-by-letter reading {text, average, worst} names: a known item, an unlisted one read clearly, or what the
; user says (AskName) when it is a level, one letter from another item, or unclear; the answer is learned (LearnPrint).
; Apart from ReadName so it can be tested without a screen.
NameFromLetters(seen, side, print, ch) {
    name := FuzzyMatcher(seen.text, KnownNames, 0.82, &unclear)
    near := name != "" ? name : FuzzyMatcher(seen.text, KnownNames, 0.65)
    if (HasLevel(near) || unclear) {                ; a level, or a name one letter from another: ask once
        name := AskName(side, near, HasLevel(near) ? "Check the level: I cannot read it. "
            : "Check the name: another item is one letter away. ")
        return name = "" ? "" : LearnPrint(print, name, ch)
    }
    if (name != "")
        return name
    tidy := StrReplace(StrReplace(StrTitle(seen.text), " Of ", " of "), " The ", " the ")
    if (StrLen(tidy) >= 4 && seen.average < 130 && seen.worst < 400)
        return ResolveName(tidy)                    ; clear reading of an unlisted item
    name := AskName(side, tidy)
    return name = "" ? "" : LearnPrint(print, name, ch)
}

; Remembers how a name looks, so it is recognised at once next time.
LearnPrint(print, name, ch) {
    print.name := name
    NamePrints.Push(print)
    IniWrite(name "," print.width "," print.grid, IniPath, "Names", ch "-" print.width "-" A_Now A_MSec)
    return name
}

; Reads a name in the game font. Lower average and worst errors mean a clearer reading. The name box is one line high,
; but a long name wraps onto two lines, above and below it (rows 339-352 and 358-368 at 1080p, the frame at 335): the
; band read is taller, 338 to 370, and each line of text in it is read on its own.
ReadLetters(frame, box, k) {
    box := {x: box.x, y: box.y - Round(6 * k), w: box.w, h: box.h + Round(10 * k)}
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h)
    seen := {average: 0, worst: 0, text: "", count: 0}, total := 0
    for line in TextLines(gray, w, h) {
        part := Buffer(w * (line.y2 - line.y1))
        DllCall("RtlMoveMemory", "ptr", part, "ptr", gray.Ptr + line.y1 * w, "uptr", part.Size)
        hit := ReadLine(part, w, line.y2 - line.y1)
        seen.text .= (seen.text = "" ? "" : " ") hit.text, seen.worst := Max(seen.worst, hit.worst)
        total += hit.average * hit.count, seen.count += hit.count
    }
    seen.average := seen.count ? total // seen.count : 999999
    return seen
}

; The rows of text in a band: runs of rows with a bright pixel, apart by 3 empty rows or more, at least 6 rows high.
TextLines(gray, w, h) {
    lines := [], first := -1, last := -1
    Loop h + 3 {
        y := A_Index - 1, bright := false
        if (y < h)
            Loop w
                if (NumGet(gray, y * w + A_Index - 1, "uchar") > 110) {
                    bright := true
                    break
                }
        if bright {
            first := first < 0 ? y : first, last := y
        } else if (first >= 0 && y - last > 3) {
            if (last - first >= 5)
                lines.Push({y1: first, y2: last + 1})
            first := -1
        }
    }
    return lines.Length ? lines : [{y1: 0, y2: h}]
}

; Reads one line of a name: the best of three brightness cut-offs.
ReadLine(gray, w, h) {
    best := {average: 999999, worst: 999999, text: "", spaces: 999, count: 0}
    for cutoff in [110, 130, 120] {
        text := "", total := 0, count := 0, worst := 0, lastX := -1, parts := LetterParts(gray, w, h, cutoff)
        ; A space is half a small letter wide: 5 pixels in the usual font, 4 in the smaller one of long names.
        low := 99
        for p in parts
            if !p.HasOwnProp("mark")
                low := Min(low, p.y2 - p.y1)
        for p in parts {
            if (lastX >= 0 && p.x1 - lastX >= Max(4, low // 2))
                text .= " "
            if p.HasOwnProp("mark") {
                text .= p.mark, lastX := p.x2
                continue
            }
            hit := ReadPart(gray, w, p, cutoff, RegExMatch(text, "LEVEL \d*$"))
            if (p.HasOwnProp("accent") && vowel := InStr("AEIOU", SubStr(hit.text, -1), true))
                hit.text := SubStr(hit.text, 1, -1) SubStr("ÁÉÍÓÚ", vowel, 1)
            text .= hit.text
            total += hit.err * StrLen(hit.text), count += StrLen(hit.text)
            worst := Max(worst, hit.err), lastX := p.x2
        }
        ; Fewest spaces first: a higher cut-off can open a gap inside a letter (the H of THIRD as "I I"), never close one.
        spaces := StrLen(text) - StrLen(StrReplace(text, " "))
        if (count && (spaces < best.spaces || spaces = best.spaces && total // count < best.average))
            best := {average: total // count, worst: worst, text: text, spaces: spaces, count: count}
        if (best.average < 40)
            break
    }
    return best
}

; Bright shapes tall enough to be letters, with pieces of a broken letter joined up. A small mark close between two
; letters is kept as an apostrophe (as high as their tops) or a hyphen (flat, half-way down): {mark: "'"} or "-";
; two dots stacked after a letter as a colon; a mark over a letter as its accent ({accent: true} on the letter).
LetterParts(gray, w, h, cutoff) {
    parts := [], marks := []
    for p in FindShapes(gray, w, h, cutoff) {
        if (p.y2 - p.y1 < 6) {
            marks.Push(p)
            continue
        }
        if parts.Length {
            last := parts[parts.Length]
            if (p.x1 < last.x2 - 2 && p.x2 <= last.x2 + 1) {
                last.y1 := Min(last.y1, p.y1), last.x2 := Max(last.x2, p.x2), last.y2 := Max(last.y2, p.y2)
                continue
            }
        }
        parts.Push(p)
    }
    for n, p in marks {
        if p.HasOwnProp("mark")                     ; the lower dot of a colon, already taken
            continue
        for left in parts
            if (left.x1 <= p.x1 && p.x2 <= left.x2 + 1 && p.y2 <= left.y1 + 1) {
                left.accent := true                 ; over a letter: the accent of Í, Ó
                continue 2
            }
        for i, left in parts {
            if (left.x2 > p.x1 || p.x1 - left.x2 > 4)
                continue
            below := n < marks.Length ? marks[n + 1] : 0
            if (below && Abs(below.x1 - p.x1) <= 1 && below.y1 > p.y2 && p.x2 - p.x1 <= 3 && below.x2 - below.x1 <= 3) {
                p.mark := ":", below.mark := ""     ; two dots stacked after a letter, a space usually after them
                parts.InsertAt(i + 1, p)
                break
            }
            if (i = parts.Length)
                break
            right := parts[i + 1], top := Max(left.y1, right.y1), bottom := Min(left.y2, right.y2)
            if (right.x1 < p.x2 || right.x1 - p.x2 > 4)
                break
            if (p.x2 - p.x1 <= 4 && p.y2 <= top + 2)
                p.mark := "'"
            else if (p.y2 - p.y1 <= 2 && p.x2 - p.x1 >= 3 && p.y1 > top + 2 && p.y2 < bottom - 2)
                p.mark := "-"
            if p.HasOwnProp("mark")
                parts.InsertAt(i + 1, p)
            break
        }
    }
    return parts
}

; Reads one shape as a single letter, or as two to four letters that touch. Digits only when digits is true: an item
; name has them in its level alone ("(Level 20)", 58 of the 728 items), and the 1 otherwise took the T of MASTERY.
ReadPart(gray, w, p, cutoff, digits := false) {
    width := p.x2 - p.x1, cache := Map("digits", digits), best := {err: 999999, text: "?"}
    Loop 4 {
        n := A_Index
        if (n > 1 && (width < 6 * n || best.err < 120))
            break
        if (width > 17 * n)
            continue
        hit := SplitPart(gray, w, p, p.x1, n, cutoff, cache)
        err := hit.err // n + (n > 1 ? 60 : 0)
        if (err < best.err)
            best := {err: err, text: hit.text}
    }
    return best
}

SplitPart(gray, w, p, from, n, cutoff, cache) {
    if (n = 1)
        return MatchLetter(gray, w, p, from, p.x2, cutoff, cache)
    best := {err: 999999, text: "?"}
    x := from + 3, lastCut := Min(from + 17, p.x2 - 3 * (n - 1))
    while (x <= lastCut) {
        left := MatchLetter(gray, w, p, from, x, cutoff, cache)
        if (left.err < best.err) {
            right := SplitPart(gray, w, p, x, n - 1, cutoff, cache)
            if (left.err + right.err < best.err)
                best := {err: left.err + right.err, text: left.text right.text}
        }
        x += 1
    }
    return best
}

; Compares the part of a shape between two columns with every known letter.
MatchLetter(gray, w, p, from, to, cutoff, cache) {
    key := from "-" to
    if cache.Has(key)
        return cache[key]
    x1 := to, x2 := from, y1 := p.y2, y2 := p.y1
    y := p.y1
    while (y < p.y2) {
        x := from
        while (x < to) {
            if (NumGet(gray, y * w + x, "uchar") > cutoff)
                x1 := Min(x1, x), x2 := Max(x2, x + 1), y1 := Min(y1, y), y2 := Max(y2, y + 1)
            x += 1
        }
        y += 1
    }
    best := {err: 999999, text: "?"}
    if (x2 > x1 && y2 - y1 >= 8) {
        grid := ShrinkShape(gray, w, {x1: x1, x2: x2, y1: y1, y2: y2}, 8, 10)
        aspect := Min(60, (x2 - x1) * 20 // (y2 - y1))
        for shape in LetterShapes {
            if (IsDigit(shape[1]) && !cache.Get("digits", true))
                continue
            err := (aspect - shape[3]) ** 2
            if (err >= best.err)
                continue
            for i, level in shape[2] {
                err += (grid[i] - level) ** 2
                if (err >= best.err)
                    continue 2
            }
            best := {err: err, text: shape[1]}
        }
    }
    cache[key] := best
    return best
}

; Reads the amount being bought and the gold cost of the order.
LearnGold(frame, boxes, item, k) {
    amount := CleanNumber(ReadNumbers(frame, boxes["amount"], k, true))
    gold   := CleanNumber(ReadNumbers(frame, boxes["gold"], k, true))
    StoreGold(item, amount, gold)
}

LoadNamePrints() {
    Loop Parse, IniRead(IniPath, "Names", , ""), "`n" {
        parts := StrSplit(SubStr(A_LoopField, InStr(A_LoopField, "=") + 1), ",")
        if (parts.Length = 3 && IsInteger(parts[2]) && StrLen(parts[3]) = 704)
            NamePrints.Push({name: parts[1], width: Integer(parts[2]), grid: parts[3]})
    }
}

NamePrint(frame, box, k) {
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h)
    x1 := w, x2 := 0
    for p in FindShapes(gray, w, h, 110)
        if (p.y2 - p.y1 >= 6)
            x1 := Min(x1, p.x1), x2 := Max(x2, p.x2)
    if (x2 - x1 < 20)
        return 0
    grid := ""
    for level in ShrinkShape(gray, w, {x1: x1, x2: x2, y1: 0, y2: h}, 64, 11)
        grid .= level
    return {width: x2 - x1, grid: grid}
}

MatchName(print) {
    best := "", bestError := MaxNameError
    for known in NamePrints {
        if (Abs(known.width - print.width) > 2)
            continue
        err := NameError(known.grid, print.grid)
        if (HasLevel(known.name) && err > 40)       ; one digit is a small difference
            continue
        if (err < bestError)
            best := known.name, bestError := err
    }
    return best
}

; Judged by the worst eighth of the name, so one different word is enough to reject it.
; Allows the text to sit one row higher or lower.
NameError(a, b) {
    best := 1000000
    for shift in [0, -1, 1] {
        parts := [0, 0, 0, 0, 0, 0, 0, 0]
        Loop 9 {
            row := A_Index
            Loop 64 {
                d := Integer(SubStr(a, row * 64 + A_Index, 1)) - Integer(SubStr(b, (row + shift) * 64 + A_Index, 1))
                parts[(A_Index - 1) // 8 + 1] += d * d
            }
        }
        best := Min(best, Max(parts*))
    }
    return best
}

; The best rows of one trade list: [{n: row, a: buying, b: selling, s: stock}, ...].
; Rows that are empty or unreadable are left out. Stock is 0 if it could not be read.
ReadRows(frame, ratioBox, stockBox, k) {
    rows := []
    Loop RowsUsed {
        ratio := ReadRatio(frame, RowBox(ratioBox, A_Index, k), k)
        if !ratio {
            if IsBlank(frame, RowBox(ratioBox, A_Index, k), k)
                break                               ; end of the list
            continue
        }
        stock := CleanNumber(ReadNumbers(frame, RowBox(stockBox, A_Index, k), k))
        rows.Push({n: A_Index, a: ratio.a, b: ratio.b, s: stock})
    }
    return rows
}

; True if nothing bright is in the box, so the list is empty rather than misread.
; In screenshots, empty rows peak at about 50 and rows with text at over 200.
IsBlank(frame, box, k) {
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h)
    Loop w * h
        if (NumGet(gray, A_Index - 1, "uchar") > 100)
            return false
    return true
}

RowBox(box, n, k) => {x: box.x, y: box.y + Round((n - 1) * RowStep * k), w: box.w, h: box.h}

; "1:23.75" -> {a: 1, b: 23.75}. Returns 0 if it is not a believable ratio.
ReadRatio(frame, box, k) {
    if !RegExMatch(ReadNumbers(frame, box, k), "^([\d.]+):([\d.]+)$", &m)
        return 0
    a := CleanNumber(m[1]), b := CleanNumber(m[2])
    ; The game always shows one side as 1, so anything else is a misread.
    if (a <= 0 || b <= 0 || (a != 1 && b != 1))
        return 0
    return {a: a, b: b}
}

; ================================================================ read positions

; Hand-calibrated boxes for this window size win; otherwise the built-in ones, scaled.
LoadBoxes(cw, ch) {
    boxes := Map()
    for name in BoxNames {
        parts := StrSplit(IniRead(IniPath, cw "x" ch, name, ""), ",")
        if (parts.Length = 4)
            boxes[name] := {x: Integer(parts[1]), y: Integer(parts[2]), w: Integer(parts[3]), h: Integer(parts[4])}
    }
    if (boxes.Count = BoxNames.Length)
        return boxes
    if (Abs(cw / ch - 16 / 9) > 0.01)
        return 0
    k := ch / 1080
    for name, b in RefBoxes
        boxes[name] := {x: Round(b[1] * k), y: Round(b[2] * k), w: Round(b[3] * k), h: Round(b[4] * k)}
    return boxes
}

; ================================================================ capture

; Screen copy first. If that is black, asks Windows for the game window's own picture.
CaptureGame(hwnd, x, y, w, h) {
    frame := GrabScreen(x, y, w, h)
    if !IsBlack(frame, w, h)
        return frame
    DllCall("DeleteObject", "ptr", frame)
    frame := GrabWindow(hwnd, w, h)
    if !IsBlack(frame, w, h)
        return frame
    DllCall("DeleteObject", "ptr", frame)
    return 0
}

IsBlack(frame, w, h) {
    gray := GrayPixels(frame, {x: 0, y: 0, w: w, h: h}, 64, 36)
    Loop 64 * 36
        if (NumGet(gray, A_Index - 1, "uchar") > 12)
            return false
    return true
}

GrabWindow(hwnd, w, h) {
    screenDC := DllCall("GetDC", "ptr", 0, "ptr")
    memDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    bmp := DllCall("CreateCompatibleBitmap", "ptr", screenDC, "int", w, "int", h, "ptr")
    previous := DllCall("SelectObject", "ptr", memDC, "ptr", bmp, "ptr")
    DllCall("PrintWindow", "ptr", hwnd, "ptr", memDC, "uint", 3)      ; client area, full content
    DllCall("SelectObject", "ptr", memDC, "ptr", previous, "ptr")
    DllCall("DeleteDC", "ptr", memDC)
    DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
    return bmp
}

; Writes the last failed capture next to the script, replacing the previous one.
SaveDebug(frame) {
    lib := DllCall("LoadLibrary", "str", "gdiplus", "ptr")
    input := Buffer(24, 0)
    NumPut("uint", 1, input)
    if DllCall("gdiplus\GdiplusStartup", "ptr*", &token := 0, "ptr", input, "ptr", 0)
        return
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", frame, "ptr", 0, "ptr*", &image := 0)
    pngId := Buffer(16)
    DllCall("ole32\CLSIDFromString", "wstr", "{557CF406-1A04-11D3-9A73-0000F81EF32E}", "ptr", pngId)
    DllCall("gdiplus\GdipSaveImageToFile", "ptr", image, "wstr", A_ScriptDir "\PoE2-CX-Optimizer-debug.png", "ptr", pngId, "ptr", 0)
    DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    DllCall("gdiplus\GdiplusShutdown", "ptr", token)
    DllCall("FreeLibrary", "ptr", lib)
}

; Copies a screen area into a bitmap. The caller deletes it.
GrabScreen(x, y, w, h) {
    screenDC := DllCall("GetDC", "ptr", 0, "ptr")
    memDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    bmp := DllCall("CreateCompatibleBitmap", "ptr", screenDC, "int", w, "int", h, "ptr")
    previous := DllCall("SelectObject", "ptr", memDC, "ptr", bmp, "ptr")
    DllCall("BitBlt", "ptr", memDC, "int", 0, "int", 0, "int", w, "int", h
        , "ptr", screenDC, "int", x, "int", y, "uint", 0x00CC0020)
    DllCall("SelectObject", "ptr", memDC, "ptr", previous, "ptr")
    DllCall("DeleteDC", "ptr", memDC)
    DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
    return bmp
}

; Reads digits, dots and colons by comparing shapes. General OCR is unreliable on this
; font because its digits hang at different heights. Two of three brightness cut-offs
; must agree, otherwise the result is empty. "colored" is for the gold cost, which can be
; yellow or red and has a coin icon in front.
ReadNumbers(frame, box, k, colored := false) {
    w := Max(1, Round(box.w / k)), h := Max(1, Round(box.h / k))
    gray := GrayPixels(frame, box, w, h, colored)
    votes := Map()
    for cutoff in (colored ? [135, 125, 110] : [135, 125, 145]) {
        text := ReadShapes(gray, w, h, cutoff, colored)
        if (text = "")
            continue
        votes[text] := votes.Has(text) ? votes[text] + 1 : 1
        if (votes[text] >= 2)
            return text
    }
    return ""
}

ReadShapes(gray, w, h, cutoff, skipIcon := false) {
    parts := FindShapes(gray, w, h, cutoff)
    if skipIcon
        parts := DropIcon(parts)
    text := "", i := 1
    while (i <= parts.Length) {
        p := parts[i]
        if IsDot(p) {
            if (i < parts.Length && IsDot(parts[i + 1]) && Abs(parts[i + 1].x1 - p.x1) <= 2)
                text .= ":", i += 2
            else
                text .= ".", i += 1
            continue
        }
        digit := MatchDigit(gray, w, p)
        if (digit = "" && p.x2 - p.x1 >= 10)        ; wider than one digit: two that touch, such as the 7 and 1 of 371
            digit := MatchPair(gray, w, p, cutoff)
        if (digit = "")
            return ""
        text .= digit, i += 1
    }
    return text
}

; Keeps the digits and dots at the right-hand end; the coins are the wrong height.
DropIcon(parts) {
    first := parts.Length + 1
    while (first > 1 && (IsDot(parts[first - 1]) || parts[first - 1].y2 - parts[first - 1].y1 >= 10))
        first -= 1
    while (first <= parts.Length && IsDot(parts[first]))
        first += 1
    kept := []
    while (first <= parts.Length)
        kept.Push(parts[first]), first += 1
    return kept
}

IsDot(p) => p.x2 - p.x1 <= 4 && p.y2 - p.y1 <= 4

; Groups of touching bright pixels, left to right. x2 and y2 are exclusive.
FindShapes(gray, w, h, cutoff) {
    seen := Buffer(w * h, 0), found := []
    Loop w {
        x := A_Index - 1
        Loop h {
            y := A_Index - 1, at := y * w + x
            if (NumGet(seen, at, "uchar") || NumGet(gray, at, "uchar") <= cutoff)
                continue
            NumPut("uchar", 1, seen, at)
            stack := [at], size := 0
            x1 := x, x2 := x, y1 := y, y2 := y
            while stack.Length {
                cell := stack.Pop(), size += 1
                px := Mod(cell, w), py := cell // w
                x1 := Min(x1, px), x2 := Max(x2, px), y1 := Min(y1, py), y2 := Max(y2, py)
                Loop 9 {
                    nx := px + Mod(A_Index - 1, 3) - 1
                    ny := py + (A_Index - 1) // 3 - 1
                    if (nx < 0 || ny < 0 || nx >= w || ny >= h)
                        continue
                    next := ny * w + nx
                    if (NumGet(seen, next, "uchar") || NumGet(gray, next, "uchar") <= cutoff)
                        continue
                    NumPut("uchar", 1, seen, next)
                    stack.Push(next)
                }
            }
            if (size >= 2)
                found.Push({x1: x1, y1: y1, x2: x2 + 1, y2: y2 + 1})
        }
    }
    return found
}

; Shrinks an area to a grid of brightness levels from 0 to 9, row by row.
ShrinkShape(gray, w, p, cols, rows) {
    pw := p.x2 - p.x1, ph := p.y2 - p.y1, grid := []
    Loop rows {
        j := A_Index - 1
        ya := p.y1 + j * ph // rows
        yb := Max(ya + 1, p.y1 + ((j + 1) * ph + rows - 1) // rows)
        Loop cols {
            i := A_Index - 1
            xa := p.x1 + i * pw // cols
            xb := Max(xa + 1, p.x1 + ((i + 1) * pw + cols - 1) // cols)
            sum := 0
            Loop yb - ya {
                line := (ya + A_Index - 1) * w
                Loop xb - xa
                    sum += NumGet(gray, line + xa + A_Index - 1, "uchar")
            }
            level := (sum // ((yb - ya) * (xb - xa)) - 50) * 10 // 160
            grid.Push(Min(9, Max(0, level)))
        }
    }
    return grid
}

; Returns the closest digit, or "" if none is close. bestError: how far it is.
MatchDigit(gray, w, p, &bestError := 0) {
    grid := ShrinkShape(gray, w, p, 8, 10)
    best := "", bestError := MaxShapeError
    for digit, shapes in DigitShapes
        for shape in StrSplit(shapes, "|") {
            err := 0
            Loop Parse, shape
                err += (grid[A_Index] - Integer(A_LoopField)) ** 2
            if (err < bestError)
                best := digit, bestError := err
        }
    return best
}

; Two digits that touch at this brightness cut-off: tries every column to cut at and keeps the cut where both halves
; are digits, closest in total. Each half is the bright part on its side of the cut. "" if no cut gives two digits.
MatchPair(gray, w, p, cutoff) {
    best := "", bestError := 2 * MaxShapeError
    cut := p.x1 + 3
    while (cut <= p.x2 - 3) {
        left := BrightPart(gray, w, p, p.x1, cut, cutoff), right := BrightPart(gray, w, p, cut, p.x2, cutoff)
        if (left && right) {
            a := MatchDigit(gray, w, left, &leftError), b := MatchDigit(gray, w, right, &rightError)
            if (a != "" && b != "" && leftError + rightError < bestError)
                best := a b, bestError := leftError + rightError
        }
        cut += 1
    }
    return best
}

; The box around the pixels brighter than cutoff in the columns from..to of a shape, or 0 if there are none.
BrightPart(gray, w, p, from, to, cutoff) {
    x1 := to, x2 := from, y1 := p.y2, y2 := p.y1
    y := p.y1
    while (y < p.y2) {
        x := from
        while (x < to) {
            if (NumGet(gray, y * w + x, "uchar") > cutoff)
                x1 := Min(x1, x), x2 := Max(x2, x + 1), y1 := Min(y1, y), y2 := Max(y2, y + 1)
            x += 1
        }
        y += 1
    }
    return x2 > x1 && y2 - y1 >= 8 ? {x1: x1, x2: x2, y1: y1, y2: y2} : 0
}

; One box of the capture as brightness values, resized to its 1080p size.
GrayPixels(frame, box, w, h, colored := false) {
    info := Buffer(40, 0)
    NumPut("uint", 40, "int", w, "int", -h, "ushort", 1, "ushort", 32, info)
    screenDC := DllCall("GetDC", "ptr", 0, "ptr")
    srcDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    dstDC := DllCall("CreateCompatibleDC", "ptr", screenDC, "ptr")
    dib := DllCall("CreateDIBSection", "ptr", screenDC, "ptr", info, "uint", 0, "ptr*", &bits := 0, "ptr", 0, "uint", 0, "ptr")
    oldSrc := DllCall("SelectObject", "ptr", srcDC, "ptr", frame, "ptr")
    oldDst := DllCall("SelectObject", "ptr", dstDC, "ptr", dib, "ptr")
    DllCall("SetStretchBltMode", "ptr", dstDC, "int", 4)              ; HALFTONE
    DllCall("SetBrushOrgEx", "ptr", dstDC, "int", 0, "int", 0, "ptr", 0)
    DllCall("StretchBlt", "ptr", dstDC, "int", 0, "int", 0, "int", w, "int", h
        , "ptr", srcDC, "int", box.x, "int", box.y, "int", box.w, "int", box.h, "uint", 0x00CC0020)
    DllCall("GdiFlush")
    gray := Buffer(w * h, 0)
    Loop w * h {
        c := NumGet(bits, (A_Index - 1) * 4, "uint")
        red := (c >> 16) & 255, green := (c >> 8) & 255, blue := c & 255
        level := colored ? Max(red, green, blue) : (red * 77 + green * 150 + blue * 29) >> 8
        NumPut("uchar", level, gray, A_Index - 1)
    }
    DllCall("SelectObject", "ptr", srcDC, "ptr", oldSrc, "ptr")
    DllCall("SelectObject", "ptr", dstDC, "ptr", oldDst, "ptr")
    DllCall("DeleteObject", "ptr", dib)
    DllCall("DeleteDC", "ptr", srcDC)
    DllCall("DeleteDC", "ptr", dstDC)
    DllCall("ReleaseDC", "ptr", 0, "ptr", screenDC)
    return gray
}

; ================================================================ calibration and box preview

; Highlights the areas being read for three seconds.
ShowBoxes() {
    hwnd := WinExist(GameTitle)
    if !hwnd {
        SetStatus("Game window not found.")
        return
    }
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    boxes := LoadBoxes(cw, ch)
    if !boxes {
        SetStatus("No positions for " cw "x" ch " yet. Click Calibrate.")
        return
    }
    WinActivate hwnd                                ; the boxes belong over the game
    areas := []
    for name, b in boxes
        Loop (InStr(name, "avail") || InStr(name, "comp")) ? RowsUsed : 1
            areas.Push(RowBox(b, A_Index, ch / 1080))
    marks := []
    for b in areas {
        mark := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x08000020")
        mark.BackColor := "E8C46A"
        mark.Show("NA x" (cx + b.x) " y" (cy + b.y) " w" b.w " h" b.h)
        WinSetTransparent 110, mark.Hwnd
        marks.Push(mark)
    }
    SetStatus("Each box should cover its text: two names, Market Ratio, and " RowsUsed " rows of ratio and stock in both lists, amount bought, gold cost.")
    Sleep 3000
    for mark in marks
        mark.Destroy()
}

Calibrate() {
    hwnd := WinExist(GameTitle)
    if !hwnd {
        SetStatus("Start the game and open the Currency Exchange first.")
        return
    }
    WinGetClientPos &cx, &cy, &cw, &ch, hwnd
    steps := [
        ["want",       "1/9  Drag a box around the item name under Buying"],
        ["have",       "2/9  Drag a box around the item name under Selling"],
        ["market",     "3/9  Drag a box around the Market Ratio numbers, with room for longer ones"],
        ["avail",      "4/9  Drag a box around the FIRST ratio in Available Trades, one row high"],
        ["availStock", "5/9  Drag a box around the FIRST stock in Available Trades, one row high"],
        ["comp",       "6/9  Drag a box around the FIRST ratio in Competing Trades, one row high"],
        ["compStock",  "7/9  Drag a box around the FIRST stock in Competing Trades, one row high"],
        ["amount",     "8/9  Drag a box around the amount under Buying, between the arrow buttons"],
        ["gold",       "9/9  Drag a box around the gold cost, with room for longer numbers"]
    ]
    WinActivate hwnd
    WinWaitActive hwnd, , 1
    ; A dim sheet over the game catches the drags, so nothing is clicked in the game.
    sheet := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale")
    sheet.BackColor := "000000"
    sheet.Show("x" cx " y" cy " w" cw " h" ch)
    WinSetTransparent 70, sheet.Hwnd
    picked := Map()
    for step in steps {
        box := DragBox(step[2], cx, cy)
        if !box
            break
        picked[step[1]] := box
    }
    ToolTip
    sheet.Destroy()
    if (picked.Count = BoxNames.Length) {
        for name, box in picked                     ; PascalCase in the .ini, which ignores case when reading
            IniWrite(box.x "," box.y "," box.w "," box.h, IniPath, cw "x" ch, StrUpper(SubStr(name, 1, 1)) SubStr(name, 2))
        SetStatus("Calibrated for " cw "x" ch ". Press " KeyRead " to read this pair.")
    } else
        SetStatus("Calibration cancelled.")
    try WinActivate hwnd
}

; Waits for a drag and returns it relative to the game window. Esc returns 0.
DragBox(prompt, cx, cy) {
    KeyWait "LButton"
    Loop {
        while !GetKeyState("LButton", "P") {
            if GetKeyState("Escape", "P")
                return 0
            ToolTip prompt "`nEsc cancels", cx + 20, cy + 20
            Sleep 15
        }
        MouseGetPos &x1, &y1
        frameGui := Gui("+AlwaysOnTop -Caption +ToolWindow -DPIScale +E0x20")
        frameGui.BackColor := "E8C46A"
        while GetKeyState("LButton", "P") {
            MouseGetPos &x2, &y2
            frameGui.Show("NA x" Min(x1, x2) " y" Min(y1, y2) " w" Max(1, Abs(x2 - x1)) " h" Max(1, Abs(y2 - y1)))
            WinSetTransparent 110, frameGui.Hwnd
            Sleep 15
        }
        frameGui.Destroy()
        MouseGetPos &x2, &y2
        w := Abs(x2 - x1), h := Abs(y2 - y1)
        if (w >= 10 && h >= 8)
            return {x: Min(x1, x2) - cx, y: Min(y1, y2) - cy, w: w, h: h}
    }
}
