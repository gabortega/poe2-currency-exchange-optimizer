; ScreenReaderTests.ahk  -  tests for src\Lib\Screen\, on saved pictures of the Currency Exchange
; Not a program of its own: tests\RunTests.ahk includes it. Each picture in tests\fixtures\exchange\gamepad is the Currency Exchange
; window cut from a 1920x1080 screenshot (controller layout), at CropX, CropY; the PNG files hold the picture only, no
; metadata. A test loads one into a bitmap, as a capture of the game would be, and reads it through the boxes the
; reader uses (RefBoxes, RowBox). The expected values are what the screenshot shows.

#Requires AutoHotkey v2.0

; What Screen\Reader.ahk needs from the rest of the app to load. The globals have harmless values (no .ini: no learned
; name prints); they come before the #Include, because Screen\Reader.ahk reads IniPath as it loads (LoadNamePrints).
; The Core.ahk functions it calls are the real ones (CoreTests.ahk tests them); the UI files' ones throw: the reading
; tested here calls none of them, so a test that reached one fails instead of passing on a stand-in.
global IniPath := A_Temp "\PoE2-CX-Optimizer-tests-none.ini", GameTitle := "", KeyRead := "F6", RowsUsed := 5, KnownNames := []

; Explicit paths from this file (A_LineFile), so it works whichever script includes it; a file included twice loads once.
#Include "%A_LineFile%\..\..\..\src\Lib\Core.ahk"
#Include "%A_LineFile%\..\..\..\src\Lib\Screen\Reader.ahk"
; AskName is a recording fake instead (NameFromLetters is tested on what it asks): it answers "" as if the user closed
; the New item window, so nothing is learned or written.
global Asked := []
AskName(side, suggestion, warning := "") {
    Asked.Push({side: side, suggestion: suggestion, warning: warning})
    return ""
}
SetStatus(*) => NotInTests("SetStatus")

; What each picture shows, typed from the screenshot: the item names (the letter reader gives capitals), Market Ratio,
; the amount under Buying, the gold cost, and the rows of Available and Competing Trades as [ratio, stock]. The game
; writes thousands with a dot (13.920) and a ratio as "1 : 17", which the reader gives without spaces. A list that is
; empty ("No Stock", "No Competing Trades") has no rows, and Market Ratio "No Stock" gives no numbers ("").
global Screens := [
    {file: "chaos-for-regal", want: "CHAOS ORB", have: "REGAL ORB", market: "1:17", amount: "1", gold: "160"
        , avail: [["1:17", "11"], ["1:20", "5"], ["1:25", "37"], ["1:26", "6"], ["1:26.50", "10"]]
        , comp: [["1:16", "64"], ["1:15.38", "123"], ["1:15.26", "519"], ["1:15.06", "256"], ["1:15", "13.920"]]},
    {file: "vaal-for-divine", want: "VAAL ORB", have: "DIVINE ORB", market: "122:1", amount: "122", gold: "19.520"
        , avail: [["122:1", "122"], ["96:1", "12.960"], ["91:1", "910"], ["90:1", "4.050"], ["89:1", "890"]]
        , comp: [["123:1", "2"], ["124:1", "14"], ["125:1", "110"], ["129:1", "29"], ["130:1", "142"]]},
    {file: "chance-for-augmentation", want: "ORB OF CHANCE", have: "ORB OF AUGMENTATION", market: "1:150", amount: "1"
        , gold: "1.000", avail: [["1:150", "1"], ["1:350", "2"]]
        , comp: [["1:75", "150"], ["1:40", "40"], ["1:35", "35"], ["1:30", "660"], ["1:29.50", "59"]]},
    {file: "iron-rune-no-stock", want: "GREATER IRON RUNE", have: "ORB OF AUGMENTATION", market: "", amount: "1"
        , gold: "750", avail: []
        , comp: [["1:31", "155"], ["1:30.25", "121"], ["1:30", "90"], ["1:26", "104"], ["1:25", "125"]]},
    {file: "regal-shard-no-trades", want: "REGAL SHARD", have: "ORB OF AUGMENTATION", market: "", amount: "1", gold: "12"
        , avail: [], comp: []},
    {file: "augmentation-for-fracturing", want: "ORB OF AUGMENTATION", have: "FRACTURING ORB", market: "142:1"
        , amount: "142", gold: "2.840"
        , avail: [["142:1", "142"], ["16.40:1", "82"], ["10:1", "110"], ["1.60:1", "32"], ["1:1", "16"]], comp: []},
    {file: "transmutation-for-perfect", want: "ORB OF TRANSMUTATION", have: "PERFECT ORB OF TRANSMUTATION", market: "54:1"
        , amount: "54", gold: "2.700"
        , avail: [["54:1", "702"], ["52.86:1", "370"], ["51.40:1", "257"], ["51:1", "102"], ["50.50:1", "1.515"]]
        , comp: [["292:1", "2"], ["293:1", "1"], ["294:1", "1"], ["295:1", "2"], ["299:1", "2"]]},
    ; 40 more, from the second set of screenshots.
    {file: "mirror-for-thawing-essence", want: "MIRROR OF KALANDRA", have: "GREATER ESSENCE OF THAWING", market: ""
        , amount: "1", gold: "25.000", avail: [], comp: []},
    {file: "divine-for-perfect-electricity", want: "DIVINE ORB", have: "PERFECT ESSENCE OF ELECTRICITY", market: ""
        , amount: "1", gold: "800", avail: []
        , comp: [["1:13", "65"], ["1:5", "305"], ["1:1", "28"], ["2:1", "1"], ["3:1", "1"]]},
    {file: "liquid-suffering-for-hysteria", want: "CONCENTRATED LIQUID SUFFERING", have: "ESSENCE OF HYSTERIA", market: ""
        , amount: "1", gold: "920", avail: [], comp: []},
    {file: "raven-shard-for-perfect-grounding", want: "RAVEN-TOUCHED SHARD", have: "PERFECT ESSENCE OF GROUNDING"
        , market: "", amount: "1", gold: "1.500", avail: [], comp: []},
    {file: "breachstone-for-abrasion", want: "BREACHSTONE", have: "GREATER ESSENCE OF ABRASION", market: "", amount: "1"
        , gold: "1.500", avail: [], comp: []},
    {file: "divine-for-perfect-battle", want: "DIVINE ORB", have: "PERFECT ESSENCE OF BATTLE", market: "1:11", amount: "1"
        , gold: "800", avail: [["1:11", "18"], ["1:12", "5"], ["1:13", "2"], ["1:13.50", "2"], ["1:14", "2"]]
        , comp: [["1:8", "2.968"], ["1:7.50", "75"], ["1:7", "140"], ["1:6", "420"], ["1:5", "10"]]},
    {file: "divine-for-exalted", want: "DIVINE ORB", have: "EXALTED ORB", market: "1:370", amount: "1", gold: "800"
        , avail: [["1:370", "220"], ["1:371", "2"], ["1:372", "2"], ["1:373.33", "6"], ["1:374", "21"]]
        , comp: [["1:369", "369"], ["1:368", "368"], ["1:367", "367"], ["1:364", "1.092"], ["1:363", "3.993"]]},
    {file: "divine-for-chaos", want: "DIVINE ORB", have: "CHAOS ORB", market: "1:20.60", amount: "1", gold: "800"
        , avail: [["1:20.60", "175"], ["1:20.62", "17"], ["1:20.67", "903"], ["1:20.70", "630"], ["1:20.71", "17"]]
        , comp: [["1:20.57", "617"], ["1:20.50", "33.661"], ["1:20.47", "348"], ["1:20.44", "3.926"], ["1:20.44", "327"]]},
    {file: "divine-for-vaal", want: "DIVINE ORB", have: "VAAL ORB", market: "1:95", amount: "1", gold: "800"
        , avail: [["1:95", "4"], ["1:106", "6"], ["1:108", "1"], ["1:109", "17"], ["1:110", "23"]]
        , comp: [["1:92.08", "1.105"], ["1:92", "1.380"], ["1:91", "5.187"], ["1:90", "11.880"], ["1:89", "890"]]},
    {file: "augmentation-for-divine", want: "ORB OF AUGMENTATION", have: "DIVINE ORB", market: "1055:1", amount: "1055"
        , gold: "21.100", avail: [["1055:1", "12.660"], ["1053:1", "5.265"], ["1050:1", "17.850"], ["1045:1", "2.090"]
        , ["1040:1", "7.280"]], comp: [["1299:1", "1"], ["1300:1", "1"], ["1333:1", "2"], ["1400:1", "2"], ["1450:1", "1"]]},
    {file: "transmutation-for-divine", want: "ORB OF TRANSMUTATION", have: "DIVINE ORB", market: "1000:1", amount: "1000"
        , gold: "50.000", avail: [["1000:1", "29.000"], ["850:1", "850"], ["811:1", "2.433"], ["810:1", "2.430"]
        , ["809.50:1", "1.619"]], comp: [["1500:1", "1"], ["1699:1", "1"], ["1700:1", "3"], ["1799:1", "1"], ["1800:1", "1"]]},
    {file: "regal-for-divine", want: "REGAL ORB", have: "DIVINE ORB", market: "270:1", amount: "270", gold: "32.400"
        , avail: [["270:1", "540"], ["268:1", "1.340"], ["267:1", "267"], ["266:1", "532"], ["265:1", "530"]]
        , comp: [["350:1", "1"], ["429:1", "4"], ["430:1", "5"], ["440:1", "2"], ["450:1", "6"]]},
    {file: "liquid-contempt-for-divine", want: "POTENT LIQUID CONTEMPT", have: "DIVINE ORB", market: "5.30:1", amount: "5"
        , gold: "7.500", avail: [["5.30:1", "53"], ["5.20:1", "26"], ["5:1", "265"], ["4.10:1", "82"], ["4:1", "64"]]
        , comp: [["8:1", "10"], ["10:1", "4"]]},
    {file: "carapace-catalyst-for-divine", want: "REFINED CARAPACE CATALYST", have: "DIVINE ORB", market: "18:1", amount: "18"
        , gold: "9.000", avail: [["18:1", "18"], ["17:1", "306"], ["16.50:1", "99"], ["16:1", "208"], ["15:1", "150"]]
        , comp: [["20:1", "1"], ["23:1", "1"], ["24:1", "7"], ["26:1", "1"], ["28:1", "2"]]},
    {file: "yugul-orb-for-divine", want: "YUGUL'S ORB OF SACRIFICE", have: "DIVINE ORB", market: "11:1", amount: "11"
        , gold: "2.750", avail: [["11:1", "99"], ["10:1", "10"], ["8:1", "16"], ["7:1", "147"], ["6:1", "12"]]
        , comp: [["18:1", "1"], ["19:1", "3"], ["20:1", "1"], ["34:1", "1"], ["40:1", "1"]]},
    {file: "perfect-adept-rune-for-divine", want: "PERFECT ADEPT RUNE", have: "DIVINE ORB", market: "1:2", amount: "1"
        , gold: "1.500", avail: [["1:2", "124"]], comp: [["1:1", "88"]]},
    {file: "grannell-rune-for-divine", want: "THANE GRANNELL'S RUNE OF MASTERY", have: "DIVINE ORB", market: "12:1"
        , amount: "12", gold: "12.000", avail: [["12:1", "24"], ["11:1", "55"], ["9:1", "9"], ["5:1", "10"], ["1.50:1", "15"]]
        , comp: []},
    {file: "greatwolf-rune-for-divine", want: "THE GREATWOLF'S RUNE OF CLAWS", have: "DIVINE ORB", market: "16:1"
        , amount: "16", gold: "16.000", avail: [["16:1", "48"], ["15:1", "15"], ["13:1", "26"], ["12:1", "60"], ["11:1", "11"]]
        , comp: []},
    {file: "saqawal-rune-for-divine", want: "SAQAWAL'S RUNE OF EROSION", have: "DIVINE ORB", market: "6:1", amount: "6"
        , gold: "6.000", avail: [["6:1", "18"], ["5:1", "10"], ["3.10:1", "62"], ["1:1", "43"], ["1:2", "2"]], comp: []},
    {file: "extraction-rune-for-divine", want: "ANCIENT RUNE OF EXTRACTION", have: "DIVINE ORB", market: "3:1", amount: "3"
        , gold: "3.000", avail: [["3:1", "18"], ["2:1", "6"], ["1:1", "62"], ["1:2", "5"], ["1:4", "1"]], comp: []},
    {file: "warding-rune-for-divine", want: "WARDING RUNE OF ARMATURE", have: "DIVINE ORB", market: "2:1", amount: "2"
        , gold: "2.000", avail: [["2:1", "6"], ["1:1", "33"], ["1:2", "2"], ["1:5", "1"], ["1:10", "1"]], comp: []},
    {file: "sinistral-exaltation-for-divine", want: "OMEN OF SINISTRAL EXALTATION", have: "DIVINE ORB", market: "13:1"
        , amount: "13", gold: "5.850", avail: [["13:1", "195"], ["12:1", "516"], ["11.67:1", "70"], ["11.17:1", "67"]
        , ["11:1", "1.859"]], comp: [["15:1", "6"], ["17.50:1", "28"], ["18:1", "27"], ["18.90:1", "10"], ["19:1", "18"]]},
    {file: "dextral-crystallisation-for-divine", want: "OMEN OF DEXTRAL CRYSTALLISATION", have: "DIVINE ORB"
        , market: "3.14:1", amount: "22", gold: "17.600"
        , avail: [["3.14:1", "110"], ["3.10:1", "465"], ["3:1", "231"], ["2.50:1", "160"], ["2.22:1", "20"]]
        , comp: [["3.30:1", "10"], ["3.67:1", "3"], ["3.70:1", "20"], ["3.80:1", "25"], ["3.83:1", "12"]]},
    {file: "secret-compartments-for-divine", want: "OMEN OF SECRET COMPARTMENTS", have: "DIVINE ORB", market: "1:11"
        , amount: "1", gold: "500", avail: [["1:11", "53"], ["1:12.91", "11"], ["1:13", "13"], ["1:14", "21"], ["1:16", "1"]]
        , comp: [["1:9", "18"], ["1:8", "8"], ["1:6", "36"], ["1:3", "6"], ["1:2.50", "5"]]},
    {file: "guatelitzi-core-for-divine", want: "GUATELITZI'S SOUL CORE OF ENDURANCE", have: "DIVINE ORB", market: "5:1"
        , amount: "11", gold: "11.000", avail: [["5:1", "55"], ["1:1", "8"], ["1:2", "1"], ["1:5", "1"]], comp: []},
    {file: "tzamoto-core-for-divine", want: "TZAMOTO'S SOUL CORE OF FEROCITY", have: "DIVINE ORB", market: "1:4.80"
        , amount: "11", gold: "11.000", avail: [["1:4.70", "10"], ["1:4.80", "5"], ["1:5", "716"], ["1:5.80", "5"], ["1:6", "6"]]
        , comp: [["1:4", "564"], ["1:3.70", "37"], ["1:3.50", "35"], ["1:3", "711"], ["1:2.50", "5"]]},
    {file: "atziri-devotion-for-divine", want: "ATZIRI'S SOUL CORE OF DEVOTION", have: "DIVINE ORB", market: "1:1.43"
        , amount: "11", gold: "11.000", avail: [["1:1.20", "5"], ["1:1.43", "7"], ["1:1.50", "12"], ["1:2", "33"], ["1:4", "1"]]
        , comp: [["1.67:1", "30"], ["9:1", "1"]]},
    {file: "atziri-inoculation-for-divine", want: "ATZIRI'S SOUL CORE OF INOCULATION", have: "DIVINE ORB", market: "5:1"
        , amount: "11", gold: "11.000", avail: [["5:1", "35"], ["4:1", "136"], ["3:1", "36"], ["1:1", "64"], ["1:2", "5"]]
        , comp: []},
    {file: "spirit-gem-14-for-divine", want: "UNCUT SPIRIT GEM (LEVEL 14)", have: "DIVINE ORB", market: "3:1", amount: "11"
        , gold: "20.603", avail: [["3:1", "132"], ["2.60:1", "13"], ["2:1", "70"], ["1.67:1", "5"], ["1:1", "43"]]
        , comp: [["9:1", "2"], ["10:1", "1"], ["16:1", "1"]]},
    {file: "spirit-gem-20-for-divine", want: "UNCUT SPIRIT GEM (LEVEL 20)", have: "DIVINE ORB", market: "1:3.75", amount: "11"
        , gold: "177.177", avail: [["1:3.75", "24"], ["1:3.80", "185"], ["1:3.90", "230"], ["1:3.96", "27"], ["1:4", "974"]]
        , comp: [["1:3.60", "36"], ["1:3.57", "25"], ["1:3.50", "812"], ["1:3.33", "160"], ["1:3.30", "66"]]},
    {file: "spirit-gem-for-flux", want: "UNCUT SPIRIT GEM (LEVEL 20)", have: "THAUMATURGIC FLUX (LEVEL 20)", market: ""
        , amount: "11", gold: "177.177", avail: [], comp: [["1:1", "5"]]},
    {file: "divine-for-flux-20", want: "DIVINE ORB", have: "THAUMATURGIC FLUX (LEVEL 20)", market: "", amount: "11"
        , gold: "8.800", avail: [], comp: [["1:5", "5"], ["1:4.50", "9"], ["1:4", "32"], ["1:3.56", "64"], ["1:3.50", "28"]]},
    {file: "divine-for-flux-14", want: "DIVINE ORB", have: "THAUMATURGIC FLUX (LEVEL 14)", market: "", amount: "11"
        , gold: "8.800", avail: [], comp: []},
    {file: "divine-for-sins-lament", want: "DIVINE ORB", have: "SIN'S LAMENT", market: "", amount: "11", gold: "8.800"
        , avail: [], comp: [["1:5", "10"], ["1:4", "4"], ["1:3", "6"], ["1:1", "112"], ["2:1", "4"]]},
    {file: "divine-for-triskelion", want: "DIVINE ORB", have: "THE TRISKELION REFORGED", market: "1:12", amount: "11"
        , gold: "8.800", avail: [["1:4", "1"], ["1:10", "6"], ["1:12", "12"], ["1:20", "1"]]
        , comp: [["1:3", "81"], ["1:2.50", "15"], ["1:2", "32"], ["1:1", "15"], ["4:1", "1"]]},
    {file: "divine-for-uhtred-crest", want: "DIVINE ORB", have: "UHTRED'S CREST OF THE CHALICE", market: "", amount: "11"
        , gold: "8.800", avail: [], comp: [["1:42", "84"], ["1:41", "41"], ["1:40", "120"], ["1:27", "810"], ["1:25", "225"]]},
    {file: "divine-for-runefather-alloy", want: "DIVINE ORB", have: "THE RUNEFATHER'S ALLOY", market: "1:8", amount: "11"
        , gold: "8.800", avail: [["1:7", "1"], ["1:8", "1"]]
        , comp: [["1:4.09", "45"], ["1:4", "156"], ["1:3", "9"], ["1:1", "17"], ["2:1", "1"]]},
    {file: "divine-for-adaptive-alloy", want: "DIVINE ORB", have: "ADAPTIVE ALLOY", market: "", amount: "11", gold: "8.800"
        , avail: [], comp: [["1:8", "104"], ["1:1", "12"], ["2:1", "1"], ["7:1", "1"], ["45:1", "1"]]},
    {file: "divine-for-bloodvial", want: "DIVINE ORB", have: "BLOODVIAL OF SEVIRA", market: "1:3.90", amount: "11"
        , gold: "8.800", avail: [["1:3.90", "20"], ["1:4", "71"], ["1:5", "38"], ["1:6", "65"], ["1:15", "1"]]
        , comp: [["1:3", "1.686"], ["1:2.50", "80"], ["1:2", "120"], ["1:1.33", "12"], ["1:1", "112"]]},
    {file: "divine-for-sevira-signet", want: "DIVINE ORB", have: "SEVIRA'S THIRD SIGNET", market: "3.40:1", amount: "11"
        , gold: "8.800", avail: [["3.40:1", "187"], ["3.33:1", "1.080"], ["3.30:1", "33"], ["3:1", "9.843"], ["2.60:1", "26"]]
        , comp: [["3.60:1", "10"], ["3.62:1", "13"], ["3.67:1", "177"], ["3.70:1", "30"], ["3.71:1", "7"]]},
    ; 7 more: long rune names, all against Thane Grannell's in the other box, which checks the small-font H and
    ; N taken from grannell-rune-for-divine. Nothing on offer.
    {file: "mannan-rune-for-grannell-rune", want: "COURTESAN MANNAN'S RUNE OF CRUELTY"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "seske-rune-for-grannell-rune", want: "COUNTESS SESKE'S RUNE OF ARCHERY"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "craiceann-rune-for-grannell-rune", want: "CRAICEANN'S RUNE OF RECOVERY"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "leld-rune-for-grannell-rune", want: "THANE LELD'S RUNE OF SPRING"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "hestra-rune-for-grannell-rune", want: "LADY HESTRA'S RUNE OF WINTER"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "girt-rune-for-grannell-rune", want: "THANE GIRT'S RUNE OF WILDNESS"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "myrk-rune-for-grannell-rune", want: "THANE MYRK'S RUNE OF SUMMER"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    ; 3 more: Grannell's in the left box, which checks the small-font H and N there too; Leld and Girt both ways.
    {file: "grannell-rune-for-myrk-rune", want: "THANE GRANNELL'S RUNE OF MASTERY"
        , have: "THANE MYRK'S RUNE OF SUMMER", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "leld-rune-for-girt-rune", want: "THANE LELD'S RUNE OF SPRING"
        , have: "THANE GIRT'S RUNE OF WILDNESS", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "girt-rune-for-leld-rune", want: "THANE GIRT'S RUNE OF WILDNESS"
        , have: "THANE LELD'S RUNE OF SPRING", market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    ; 55 more: J, the levels 1 to 20, colons, accents and two-line names (the long Zarokh's keys).
    {file: "lesser-jeweller-for-perfect-jeweller", want: "LESSER JEWELLER'S ORB", have: "PERFECT JEWELLER'S ORB"
        , market: "100:1", amount: "100", gold: "20.000", avail: [["100:1", "400"], ["80:1", "80"], ["64:1", "64"], ["59:1", "59"], ["55:1", "110"]], comp: []},
    {file: "perfect-jeweller-for-lesser-jeweller", want: "PERFECT JEWELLER'S ORB", have: "LESSER JEWELLER'S ORB"
        , market: "", amount: "1", gold: "1.000", avail: [], comp: [["1:100", "400"], ["1:80", "80"], ["1:64", "64"], ["1:59", "59"], ["1:55", "110"]]},
    {file: "preserved-jawbone-for-gnawed-jawbone", want: "PRESERVED JAWBONE", have: "GNAWED JAWBONE"
        , market: "", amount: "1", gold: "540", avail: [], comp: []},
    {file: "jiquani-automation-for-rallying", want: "JIQUANI'S SOUL CORE OF AUTOMATION", have: "JIQUANI'S SOUL CORE OF RALLYING"
        , market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "jiquani-rallying-for-automation", want: "JIQUANI'S SOUL CORE OF RALLYING", have: "JIQUANI'S SOUL CORE OF AUTOMATION"
        , market: "", amount: "100", gold: "100.000", avail: [], comp: []},
    {file: "jiquani-quaking-for-rallying", want: "JIQUANI'S SOUL CORE OF QUAKING", have: "JIQUANI'S SOUL CORE OF RALLYING"
        , market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "jiquani-rallying-for-quaking", want: "JIQUANI'S SOUL CORE OF RALLYING", have: "JIQUANI'S SOUL CORE OF QUAKING"
        , market: "", amount: "100", gold: "100.000", avail: [], comp: []},
    {file: "carved-majesty-for-hawk-idol", want: "CARVED MAJESTY", have: "HAWK IDOL"
        , market: "", amount: "100", gold: "150.000", avail: [], comp: [["1:1", "1"]]},
    {file: "hawk-idol-for-carved-majesty", want: "HAWK IDOL", have: "CARVED MAJESTY"
        , market: "1:1", amount: "1", gold: "1.000", avail: [["1:1", "1"]], comp: []},
    {file: "spirit-gem-17-for-7", want: "UNCUT SPIRIT GEM (LEVEL 17)", have: "UNCUT SPIRIT GEM (LEVEL 7)"
        , market: "", amount: "1", gold: "2.922", avail: [], comp: []},
    {file: "spirit-gem-7-for-17", want: "UNCUT SPIRIT GEM (LEVEL 7)", have: "UNCUT SPIRIT GEM (LEVEL 17)"
        , market: "", amount: "1", gold: "830", avail: [], comp: []},
    {file: "spirit-gem-8-for-18", want: "UNCUT SPIRIT GEM (LEVEL 8)", have: "UNCUT SPIRIT GEM (LEVEL 18)"
        , market: "", amount: "1", gold: "915", avail: [], comp: [["1:2", "2"]]},
    {file: "spirit-gem-18-for-8", want: "UNCUT SPIRIT GEM (LEVEL 18)", have: "UNCUT SPIRIT GEM (LEVEL 8)"
        , market: "2:1", amount: "2", gold: "6.618", avail: [["2:1", "2"]], comp: []},
    {file: "spirit-gem-6-for-16", want: "UNCUT SPIRIT GEM (LEVEL 6)", have: "UNCUT SPIRIT GEM (LEVEL 16)"
        , market: "", amount: "1", gold: "746", avail: [], comp: []},
    {file: "spirit-gem-16-for-6", want: "UNCUT SPIRIT GEM (LEVEL 16)", have: "UNCUT SPIRIT GEM (LEVEL 6)"
        , market: "", amount: "2", gold: "5.158", avail: [], comp: []},
    {file: "spirit-gem-15-for-5", want: "UNCUT SPIRIT GEM (LEVEL 15)", have: "UNCUT SPIRIT GEM (LEVEL 5)"
        , market: "", amount: "2", gold: "4.634", avail: [], comp: []},
    {file: "spirit-gem-5-for-15", want: "UNCUT SPIRIT GEM (LEVEL 5)", have: "UNCUT SPIRIT GEM (LEVEL 15)"
        , market: "", amount: "1", gold: "654", avail: [], comp: []},
    {file: "spirit-gem-4-for-14", want: "UNCUT SPIRIT GEM (LEVEL 4)", have: "UNCUT SPIRIT GEM (LEVEL 14)"
        , market: "", amount: "1", gold: "576", avail: [], comp: []},
    {file: "spirit-gem-14-for-4", want: "UNCUT SPIRIT GEM (LEVEL 14)", have: "UNCUT SPIRIT GEM (LEVEL 4)"
        , market: "", amount: "2", gold: "3.746", avail: [], comp: []},
    {file: "skill-gem-13-for-3", want: "UNCUT SKILL GEM (LEVEL 13)", have: "UNCUT SKILL GEM (LEVEL 3)"
        , market: "", amount: "2", gold: "3.308", avail: [], comp: [["1:1", "1"]]},
    {file: "skill-gem-3-for-13", want: "UNCUT SKILL GEM (LEVEL 3)", have: "UNCUT SKILL GEM (LEVEL 13)"
        , market: "1:1", amount: "1", gold: "498", avail: [["1:1", "1"]], comp: []},
    {file: "skill-gem-2-for-12", want: "UNCUT SKILL GEM (LEVEL 2)", have: "UNCUT SKILL GEM (LEVEL 12)"
        , market: "", amount: "1", gold: "421", avail: [], comp: [["1:2.67", "8"]]},
    {file: "skill-gem-12-for-2", want: "UNCUT SKILL GEM (LEVEL 12)", have: "UNCUT SKILL GEM (LEVEL 2)"
        , market: "2.67:1", amount: "8", gold: "12.192", avail: [["2.67:1", "8"]], comp: []},
    {file: "skill-gem-11-for-1", want: "UNCUT SKILL GEM (LEVEL 11)", have: "UNCUT SKILL GEM (LEVEL 1)"
        , market: "", amount: "8", gold: "10.824", avail: [], comp: []},
    {file: "skill-gem-1-for-11", want: "UNCUT SKILL GEM (LEVEL 1)", have: "UNCUT SKILL GEM (LEVEL 11)"
        , market: "", amount: "3", gold: "810", avail: [], comp: []},
    {file: "skill-gem-20-for-10", want: "UNCUT SKILL GEM (LEVEL 20)", have: "UNCUT SKILL GEM (LEVEL 10)"
        , market: "", amount: "3", gold: "48.321", avail: [], comp: [["1:6", "12"], ["1:1", "6"]]},
    {file: "skill-gem-10-for-20", want: "UNCUT SKILL GEM (LEVEL 10)", have: "UNCUT SKILL GEM (LEVEL 20)"
        , market: "6:1", amount: "6", gold: "7.458", avail: [["6:1", "12"], ["1:1", "6"]], comp: []},
    {file: "skill-gem-9-for-19", want: "UNCUT SKILL GEM (LEVEL 9)", have: "UNCUT SKILL GEM (LEVEL 19)"
        , market: "", amount: "6", gold: "6.024", avail: [], comp: []},
    {file: "skill-gem-19-for-9", want: "UNCUT SKILL GEM (LEVEL 19)", have: "UNCUT SKILL GEM (LEVEL 9)"
        , market: "", amount: "1", gold: "4.010", avail: [], comp: []},
    {file: "skill-gem-18-for-8", want: "UNCUT SKILL GEM (LEVEL 18)", have: "UNCUT SKILL GEM (LEVEL 8)"
        , market: "", amount: "1", gold: "3.309", avail: [], comp: []},
    {file: "skill-gem-8-for-18", want: "UNCUT SKILL GEM (LEVEL 8)", have: "UNCUT SKILL GEM (LEVEL 18)"
        , market: "", amount: "6", gold: "5.490", avail: [], comp: []},
    {file: "flux-15-for-5", want: "THAUMATURGIC FLUX (LEVEL 15)", have: "THAUMATURGIC FLUX (LEVEL 5)"
        , market: "", amount: "6", gold: "13.902", avail: [], comp: []},
    {file: "flux-5-for-15", want: "THAUMATURGIC FLUX (LEVEL 5)", have: "THAUMATURGIC FLUX (LEVEL 15)"
        , market: "", amount: "1", gold: "654", avail: [], comp: []},
    {file: "flux-6-for-16", want: "THAUMATURGIC FLUX (LEVEL 6)", have: "THAUMATURGIC FLUX (LEVEL 16)"
        , market: "", amount: "1", gold: "746", avail: [], comp: []},
    {file: "flux-16-for-6", want: "THAUMATURGIC FLUX (LEVEL 16)", have: "THAUMATURGIC FLUX (LEVEL 6)"
        , market: "", amount: "6", gold: "15.474", avail: [], comp: []},
    {file: "flux-17-for-7", want: "THAUMATURGIC FLUX (LEVEL 17)", have: "THAUMATURGIC FLUX (LEVEL 7)"
        , market: "", amount: "6", gold: "17.532", avail: [], comp: []},
    {file: "flux-7-for-17", want: "THAUMATURGIC FLUX (LEVEL 7)", have: "THAUMATURGIC FLUX (LEVEL 17)"
        , market: "", amount: "1", gold: "830", avail: [], comp: []},
    {file: "flux-8-for-18", want: "THAUMATURGIC FLUX (LEVEL 8)", have: "THAUMATURGIC FLUX (LEVEL 18)"
        , market: "", amount: "1", gold: "915", avail: [], comp: []},
    {file: "flux-18-for-8", want: "THAUMATURGIC FLUX (LEVEL 18)", have: "THAUMATURGIC FLUX (LEVEL 8)"
        , market: "", amount: "6", gold: "19.854", avail: [], comp: []},
    {file: "flux-19-for-9", want: "THAUMATURGIC FLUX (LEVEL 19)", have: "THAUMATURGIC FLUX (LEVEL 9)"
        , market: "", amount: "6", gold: "24.060", avail: [], comp: []},
    {file: "flux-9-for-19", want: "THAUMATURGIC FLUX (LEVEL 9)", have: "THAUMATURGIC FLUX (LEVEL 19)"
        , market: "", amount: "1", gold: "1.004", avail: [], comp: []},
    {file: "flux-10-for-20", want: "THAUMATURGIC FLUX (LEVEL 10)", have: "THAUMATURGIC FLUX (LEVEL 20)"
        , market: "", amount: "1", gold: "1.243", avail: [], comp: []},
    {file: "flux-20-for-10", want: "THAUMATURGIC FLUX (LEVEL 20)", have: "THAUMATURGIC FLUX (LEVEL 10)"
        , market: "", amount: "6", gold: "96.642", avail: [], comp: []},
    {file: "flux-12-for-11", want: "THAUMATURGIC FLUX (LEVEL 12)", have: "THAUMATURGIC FLUX (LEVEL 11)"
        , market: "", amount: "6", gold: "9.144", avail: [], comp: []},
    {file: "flux-11-for-12", want: "THAUMATURGIC FLUX (LEVEL 11)", have: "THAUMATURGIC FLUX (LEVEL 12)"
        , market: "", amount: "1", gold: "1.353", avail: [], comp: []},
    {file: "flux-13-for-14", want: "THAUMATURGIC FLUX (LEVEL 13)", have: "THAUMATURGIC FLUX (LEVEL 14)"
        , market: "", amount: "1", gold: "1.654", avail: [], comp: []},
    {file: "flux-14-for-13", want: "THAUMATURGIC FLUX (LEVEL 14)", have: "THAUMATURGIC FLUX (LEVEL 13)"
        , market: "", amount: "6", gold: "11.238", avail: [], comp: []},
    {file: "zarokh-darkness-for-sandstorm", want: "ZAROKH'S RELIQUARY KEY: AGAINST THE DARKNESS", have: "ZAROKH'S RELIQUARY KEY: SANDSTORM VISAGE"
        , market: "", amount: "6", gold: "6.000", avail: [], comp: []},
    {file: "zarokh-sandstorm-for-darkness", want: "ZAROKH'S RELIQUARY KEY: SANDSTORM VISAGE", have: "ZAROKH'S RELIQUARY KEY: AGAINST THE DARKNESS"
        , market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "zarokh-blessed-bonds-for-sekhema", want: "ZAROKH'S RELIQUARY KEY: BLESSED BONDS", have: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE"
        , market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "zarokh-sekhema-for-blessed-bonds", want: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE", have: "ZAROKH'S RELIQUARY KEY: BLESSED BONDS"
        , market: "", amount: "6", gold: "6.000", avail: [], comp: []},
    {file: "zarokh-temporalis-for-sekhema", want: "ZAROKH'S RELIQUARY KEY: TEMPORALIS", have: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE"
        , market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "zarokh-sekhema-for-temporalis", want: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE", have: "ZAROKH'S RELIQUARY KEY: TEMPORALIS"
        , market: "", amount: "6", gold: "6.000", avail: [], comp: []},
    {file: "oisin-oath-for-morrigan-insight", want: "OISÍN'S OATH", have: "MÓRRIGAN'S INSIGHT"
        , market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    {file: "morrigan-insight-for-oisin-oath", want: "MÓRRIGAN'S INSIGHT", have: "OISÍN'S OATH"
        , market: "", amount: "1", gold: "1.000", avail: [], comp: []},
    ; 3 more: F6 before an item is chosen, on one side or both. The box says "Item Not Set", and nothing else is shown.
    {file: "not-set-for-divine", want: "ITEM NOT SET", have: "DIVINE ORB", market: "", amount: "", gold: "", avail: [], comp: []},
    {file: "divine-for-not-set", want: "DIVINE ORB", have: "ITEM NOT SET", market: "", amount: "", gold: "", avail: [], comp: []},
    {file: "not-set-for-not-set", want: "ITEM NOT SET", have: "ITEM NOT SET", market: "", amount: "", gold: "", avail: [], comp: []}
]

ScreenReaderTests := [["Item names, letter by letter, on all pictures", Test_Names],
    ["NameFromLetters asks for a level or a name one letter from another", Test_NameFromLetters],
    ["ReadName: Item Not Set is no item, neither learned nor asked about", Test_ItemNotSet]]
for screen in Screens
    ScreenReaderTests.Push([screen.file ": numbers and both lists", Test_Numbers.Bind(screen)])

global CropX := 140, CropY := 330                 ; where the pictures (606x578) were cut from the 1920x1080 screenshots
global ScreenFolder := RegExReplace(A_LineFile, "\\[^\\]*$") "\..\fixtures\exchange\gamepad"   ; controller layout only

; ================================================================ helpers

; A picture of tests\fixtures\exchange as a bitmap, as CaptureGame returns one. The caller deletes it.
LoadScreen(name) {
    static token := 0
    if !token {
        DllCall("LoadLibrary", "str", "gdiplus", "ptr")
        input := Buffer(24, 0), NumPut("uint", 1, input)
        DllCall("gdiplus\GdiplusStartup", "ptr*", &token, "ptr", input, "ptr", 0)
    }
    path := ScreenFolder "\" name ".png"
    if DllCall("gdiplus\GdipCreateBitmapFromFile", "wstr", path, "ptr*", &image := 0)
        throw Error("cannot load " path)
    DllCall("gdiplus\GdipCreateHBITMAPFromBitmap", "ptr", image, "ptr*", &frame := 0, "uint", 0xFF000000)
    DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    return frame
}

; A box of the reader (RefBoxes, 1080p), row n of a list as RowBox gives it, moved into the cut-out picture.
BoxAt(name, n := 1) {
    b := RefBoxes[name]
    row := RowBox({x: b[1], y: b[2], w: b[3], h: b[4]}, n, 1)
    return {x: row.x - CropX, y: row.y - CropY, w: row.w, h: row.h}
}

; The text of a box as ReadNumbers reads it: digits, dots and colons, or "" if unsure.
Numbers(frame, name, n := 1) => ReadNumbers(frame, BoxAt(name, n), 1, name = "gold" || name = "amount")

; ================================================================ tests

; Market Ratio, the amount and the gold, then each row of both lists: its ratio and stock, and after the last row, the
; empty rows that end the list (IsBlank), as ReadRows uses them.
Test_Numbers(screen) {
    frame := LoadScreen(screen.file)
    try {
        Expect(Numbers(frame, "market"), screen.market, "Market Ratio")
        Expect(Numbers(frame, "amount"), screen.amount, "amount under Buying")
        Expect(Numbers(frame, "gold"), screen.gold, "gold cost")
        for list in [["avail", "availStock", screen.avail, "Available"], ["comp", "compStock", screen.comp, "Competing"]]
            Loop RowsUsed {
                n := A_Index, what := list[4] " row " n
                if (n <= list[3].Length) {
                    Expect(Numbers(frame, list[1], n), list[3][n][1], what " ratio")
                    Expect(Numbers(frame, list[2], n), list[3][n][2], what " stock")
                    ExpectFalse(IsBlank(frame, BoxAt(list[1], n), 1), what " has text")
                } else
                    ExpectTrue(IsBlank(frame, BoxAt(list[1], n), 1), what " is empty")
            }
    } finally
        DllCall("DeleteObject", "ptr", frame)
}

; Both names of every picture, read letter by letter (ReadLetters, as ReadName does for a name not seen before).
; All misreads are listed at once.
Test_Names() {
    wrong := ""
    for screen in Screens {
        frame := LoadScreen(screen.file)
        try {
            for side in [["want", screen.want], ["have", screen.have]] {
                seen := ReadLetters(frame, BoxAt(side[1]), 1).text
                if (seen !== side[2])
                    wrong .= "`n            " screen.file " " side[1] ": expected " side[2] ", got " seen
            }
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
    Expect(wrong, "", "names read wrongly")
}

; What ReadName does with a reading of a name it has never seen (no print matched). The readings are typed, so no
; picture is needed; the threshold is FuzzyMatcher's 0.82. A clear reading is named at once; a level or a reading one
; letter from two items is asked about, with the best guess filled in, and a closed window gives "" (nothing learned).
Test_NameFromLetters() {
    global KnownNames := ["Boar Idol", "Bear Idol", "Uncut Skill Gem (Level 13)", "Uncut Skill Gem (Level 18)"]
    global Asked := []
    print := {name: "", width: 0, grid: ""}
    Expect(NameFromLetters({text: "BEAR IDOL", average: 10, worst: 20}, "Buying", print, 1080), "Bear Idol", "clear")
    Expect(Asked.Length, 0, "nothing asked for a clear name")
    Expect(NameFromLetters({text: "BEXR IDOL", average: 90, worst: 300}, "Buying", print, 1080), "", "unclear: asked")
    Expect(Asked.Length, 1, "asked once")
    Expect(Asked[1].suggestion, "Bear Idol", "best guess filled in")
    ExpectTrue(InStr(Asked[1].warning, "one letter away"), "says why")
    Expect(NameFromLetters({text: "UNCUT SKILL GEM (LEVEL 1B)", average: 90, worst: 300}, "Selling", print, 1080), ""
        , "level: asked")
    Expect(Asked.Length, 2, "asked again")
    ExpectTrue(InStr(Asked[2].warning, "Check the level"), "the level message")
    Expect(Asked[2].side, "Selling", "the side named")
    KnownNames := [], Asked := []
}

; F6 before an item is chosen: "ITEM NOT SET" reads clearly (average error 77 against the 130 a new item needs), so
; without the check it became an unlisted item, learned for the session and offered in Create Rate. ReadName itself runs
; here: the .ini of these tests doesn't exist, so only the built-in name prints are known.
Test_ItemNotSet() {
    global KnownNames := ["Divine Orb", "Chaos Orb"], LearnedNames := [], Asked := []
    for screen in [["not-set-for-divine", true, false], ["divine-for-not-set", false, true], ["not-set-for-not-set", true, true]] {
        frame := LoadScreen(screen[1])
        try {
            for i, side in [["want", "Buying"], ["have", "Selling"]] {
                name := ReadName(frame, BoxAt(side[1]), side[2], 1080, &notSet)
                Expect(notSet, screen[i + 1], screen[1] " " side[1] ": not set")
                Expect(name, screen[i + 1] ? "" : "Divine Orb", screen[1] " " side[1] ": name")
            }
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
    Expect(LearnedNames.Length, 0, "nothing learned")
    Expect(Asked.Length, 0, "nothing asked")
    KnownNames := []
}
