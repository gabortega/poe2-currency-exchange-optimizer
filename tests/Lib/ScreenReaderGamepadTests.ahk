; ScreenReaderGamepadTests.ahk  -  tests for src\Lib\Screen\ on saved pictures of the controller layout
; Not a program of its own: tests\RunCoreTests.ahk includes it. Each picture in tests\fixtures\exchange\gamepad is the Currency
; Exchange window cut from a 1920x1080 screenshot, at CropX, CropY; the PNG files hold the picture only, no metadata. A
; test loads one into a bitmap, as a capture of the game would be, and reads it through the boxes the reader uses
; (RefBoxes, RowBox). The expected values are what the screenshot shows.

#Requires AutoHotkey v2.0

#Include "%A_LineFile%\..\ScreenShared.ahk"

; What each picture shows, typed from the screenshot: the item names (the letter reader gives capitals), Market Ratio,
; and the rows of Available and Competing Trades as [ratio, stock]. The game
; writes thousands with a dot (13.920) and a ratio as "1 : 17", which the reader gives without spaces. A list that is
; empty ("No Stock", "No Competing Trades") has no rows, and Market Ratio "No Stock" gives no numbers ("").
global Screens := [
    {file: "chaos-for-regal", want: "CHAOS ORB", have: "REGAL ORB", market: "1:17"
        , avail: [["1:17", "11"], ["1:20", "5"], ["1:25", "37"], ["1:26", "6"], ["1:26.50", "10"]]
        , comp: [["1:16", "64"], ["1:15.38", "123"], ["1:15.26", "519"], ["1:15.06", "256"], ["1:15", "13.920"]]},
    {file: "vaal-for-divine", want: "VAAL ORB", have: "DIVINE ORB", market: "122:1"
        , avail: [["122:1", "122"], ["96:1", "12.960"], ["91:1", "910"], ["90:1", "4.050"], ["89:1", "890"]]
        , comp: [["123:1", "2"], ["124:1", "14"], ["125:1", "110"], ["129:1", "29"], ["130:1", "142"]]},
    {file: "chance-for-augmentation", want: "ORB OF CHANCE", have: "ORB OF AUGMENTATION", market: "1:150"
        , avail: [["1:150", "1"], ["1:350", "2"]]
        , comp: [["1:75", "150"], ["1:40", "40"], ["1:35", "35"], ["1:30", "660"], ["1:29.50", "59"]]},
    {file: "iron-rune-no-stock", want: "GREATER IRON RUNE", have: "ORB OF AUGMENTATION", market: ""
        , avail: []
        , comp: [["1:31", "155"], ["1:30.25", "121"], ["1:30", "90"], ["1:26", "104"], ["1:25", "125"]]},
    {file: "regal-shard-no-trades", want: "REGAL SHARD", have: "ORB OF AUGMENTATION", market: ""
        , avail: [], comp: []},
    {file: "augmentation-for-fracturing", want: "ORB OF AUGMENTATION", have: "FRACTURING ORB", market: "142:1"
        
        , avail: [["142:1", "142"], ["16.40:1", "82"], ["10:1", "110"], ["1.60:1", "32"], ["1:1", "16"]], comp: []},
    {file: "transmutation-for-perfect", want: "ORB OF TRANSMUTATION", have: "PERFECT ORB OF TRANSMUTATION", market: "54:1"
        
        , avail: [["54:1", "702"], ["52.86:1", "370"], ["51.40:1", "257"], ["51:1", "102"], ["50.50:1", "1.515"]]
        , comp: [["292:1", "2"], ["293:1", "1"], ["294:1", "1"], ["295:1", "2"], ["299:1", "2"]]},
    ; 40 more, from the second set of screenshots.
    {file: "mirror-for-thawing-essence", want: "MIRROR OF KALANDRA", have: "GREATER ESSENCE OF THAWING", market: ""
        , avail: [], comp: []},
    {file: "divine-for-perfect-electricity", want: "DIVINE ORB", have: "PERFECT ESSENCE OF ELECTRICITY", market: ""
        , avail: []
        , comp: [["1:13", "65"], ["1:5", "305"], ["1:1", "28"], ["2:1", "1"], ["3:1", "1"]]},
    {file: "liquid-suffering-for-hysteria", want: "CONCENTRATED LIQUID SUFFERING", have: "ESSENCE OF HYSTERIA", market: ""
        , avail: [], comp: []},
    {file: "raven-shard-for-perfect-grounding", want: "RAVEN-TOUCHED SHARD", have: "PERFECT ESSENCE OF GROUNDING"
        , market: "", avail: [], comp: []},
    {file: "breachstone-for-abrasion", want: "BREACHSTONE", have: "GREATER ESSENCE OF ABRASION", market: ""
        , avail: [], comp: []},
    {file: "divine-for-perfect-battle", want: "DIVINE ORB", have: "PERFECT ESSENCE OF BATTLE", market: "1:11"
        , avail: [["1:11", "18"], ["1:12", "5"], ["1:13", "2"], ["1:13.50", "2"], ["1:14", "2"]]
        , comp: [["1:8", "2.968"], ["1:7.50", "75"], ["1:7", "140"], ["1:6", "420"], ["1:5", "10"]]},
    {file: "divine-for-exalted", want: "DIVINE ORB", have: "EXALTED ORB", market: "1:370"
        , avail: [["1:370", "220"], ["1:371", "2"], ["1:372", "2"], ["1:373.33", "6"], ["1:374", "21"]]
        , comp: [["1:369", "369"], ["1:368", "368"], ["1:367", "367"], ["1:364", "1.092"], ["1:363", "3.993"]]},
    {file: "divine-for-chaos", want: "DIVINE ORB", have: "CHAOS ORB", market: "1:20.60"
        , avail: [["1:20.60", "175"], ["1:20.62", "17"], ["1:20.67", "903"], ["1:20.70", "630"], ["1:20.71", "17"]]
        , comp: [["1:20.57", "617"], ["1:20.50", "33.661"], ["1:20.47", "348"], ["1:20.44", "3.926"], ["1:20.44", "327"]]},
    {file: "divine-for-vaal", want: "DIVINE ORB", have: "VAAL ORB", market: "1:95"
        , avail: [["1:95", "4"], ["1:106", "6"], ["1:108", "1"], ["1:109", "17"], ["1:110", "23"]]
        , comp: [["1:92.08", "1.105"], ["1:92", "1.380"], ["1:91", "5.187"], ["1:90", "11.880"], ["1:89", "890"]]},
    {file: "augmentation-for-divine", want: "ORB OF AUGMENTATION", have: "DIVINE ORB", market: "1055:1"
        , avail: [["1055:1", "12.660"], ["1053:1", "5.265"], ["1050:1", "17.850"], ["1045:1", "2.090"]
        , ["1040:1", "7.280"]], comp: [["1299:1", "1"], ["1300:1", "1"], ["1333:1", "2"], ["1400:1", "2"], ["1450:1", "1"]]},
    {file: "transmutation-for-divine", want: "ORB OF TRANSMUTATION", have: "DIVINE ORB", market: "1000:1"
        , avail: [["1000:1", "29.000"], ["850:1", "850"], ["811:1", "2.433"], ["810:1", "2.430"]
        , ["809.50:1", "1.619"]], comp: [["1500:1", "1"], ["1699:1", "1"], ["1700:1", "3"], ["1799:1", "1"], ["1800:1", "1"]]},
    {file: "regal-for-divine", want: "REGAL ORB", have: "DIVINE ORB", market: "270:1"
        , avail: [["270:1", "540"], ["268:1", "1.340"], ["267:1", "267"], ["266:1", "532"], ["265:1", "530"]]
        , comp: [["350:1", "1"], ["429:1", "4"], ["430:1", "5"], ["440:1", "2"], ["450:1", "6"]]},
    {file: "liquid-contempt-for-divine", want: "POTENT LIQUID CONTEMPT", have: "DIVINE ORB", market: "5.30:1"
        , avail: [["5.30:1", "53"], ["5.20:1", "26"], ["5:1", "265"], ["4.10:1", "82"], ["4:1", "64"]]
        , comp: [["8:1", "10"], ["10:1", "4"]]},
    {file: "carapace-catalyst-for-divine", want: "REFINED CARAPACE CATALYST", have: "DIVINE ORB", market: "18:1"
        , avail: [["18:1", "18"], ["17:1", "306"], ["16.50:1", "99"], ["16:1", "208"], ["15:1", "150"]]
        , comp: [["20:1", "1"], ["23:1", "1"], ["24:1", "7"], ["26:1", "1"], ["28:1", "2"]]},
    {file: "yugul-orb-for-divine", want: "YUGUL'S ORB OF SACRIFICE", have: "DIVINE ORB", market: "11:1"
        , avail: [["11:1", "99"], ["10:1", "10"], ["8:1", "16"], ["7:1", "147"], ["6:1", "12"]]
        , comp: [["18:1", "1"], ["19:1", "3"], ["20:1", "1"], ["34:1", "1"], ["40:1", "1"]]},
    {file: "perfect-adept-rune-for-divine", want: "PERFECT ADEPT RUNE", have: "DIVINE ORB", market: "1:2"
        , avail: [["1:2", "124"]], comp: [["1:1", "88"]]},
    {file: "grannell-rune-for-divine", want: "THANE GRANNELL'S RUNE OF MASTERY", have: "DIVINE ORB", market: "12:1"
        , avail: [["12:1", "24"], ["11:1", "55"], ["9:1", "9"], ["5:1", "10"], ["1.50:1", "15"]]
        , comp: []},
    {file: "greatwolf-rune-for-divine", want: "THE GREATWOLF'S RUNE OF CLAWS", have: "DIVINE ORB", market: "16:1"
        , avail: [["16:1", "48"], ["15:1", "15"], ["13:1", "26"], ["12:1", "60"], ["11:1", "11"]]
        , comp: []},
    {file: "saqawal-rune-for-divine", want: "SAQAWAL'S RUNE OF EROSION", have: "DIVINE ORB", market: "6:1"
        , avail: [["6:1", "18"], ["5:1", "10"], ["3.10:1", "62"], ["1:1", "43"], ["1:2", "2"]], comp: []},
    {file: "extraction-rune-for-divine", want: "ANCIENT RUNE OF EXTRACTION", have: "DIVINE ORB", market: "3:1"
        , avail: [["3:1", "18"], ["2:1", "6"], ["1:1", "62"], ["1:2", "5"], ["1:4", "1"]], comp: []},
    {file: "warding-rune-for-divine", want: "WARDING RUNE OF ARMATURE", have: "DIVINE ORB", market: "2:1"
        , avail: [["2:1", "6"], ["1:1", "33"], ["1:2", "2"], ["1:5", "1"], ["1:10", "1"]], comp: []},
    {file: "sinistral-exaltation-for-divine", want: "OMEN OF SINISTRAL EXALTATION", have: "DIVINE ORB", market: "13:1"
        , avail: [["13:1", "195"], ["12:1", "516"], ["11.67:1", "70"], ["11.17:1", "67"]
        , ["11:1", "1.859"]], comp: [["15:1", "6"], ["17.50:1", "28"], ["18:1", "27"], ["18.90:1", "10"], ["19:1", "18"]]},
    {file: "dextral-crystallisation-for-divine", want: "OMEN OF DEXTRAL CRYSTALLISATION", have: "DIVINE ORB"
        , market: "3.14:1"
        , avail: [["3.14:1", "110"], ["3.10:1", "465"], ["3:1", "231"], ["2.50:1", "160"], ["2.22:1", "20"]]
        , comp: [["3.30:1", "10"], ["3.67:1", "3"], ["3.70:1", "20"], ["3.80:1", "25"], ["3.83:1", "12"]]},
    {file: "secret-compartments-for-divine", want: "OMEN OF SECRET COMPARTMENTS", have: "DIVINE ORB", market: "1:11"
        , avail: [["1:11", "53"], ["1:12.91", "11"], ["1:13", "13"], ["1:14", "21"], ["1:16", "1"]]
        , comp: [["1:9", "18"], ["1:8", "8"], ["1:6", "36"], ["1:3", "6"], ["1:2.50", "5"]]},
    {file: "guatelitzi-core-for-divine", want: "GUATELITZI'S SOUL CORE OF ENDURANCE", have: "DIVINE ORB", market: "5:1"
        , avail: [["5:1", "55"], ["1:1", "8"], ["1:2", "1"], ["1:5", "1"]], comp: []},
    {file: "tzamoto-core-for-divine", want: "TZAMOTO'S SOUL CORE OF FEROCITY", have: "DIVINE ORB", market: "1:4.80"
        , avail: [["1:4.70", "10"], ["1:4.80", "5"], ["1:5", "716"], ["1:5.80", "5"], ["1:6", "6"]]
        , comp: [["1:4", "564"], ["1:3.70", "37"], ["1:3.50", "35"], ["1:3", "711"], ["1:2.50", "5"]]},
    {file: "atziri-devotion-for-divine", want: "ATZIRI'S SOUL CORE OF DEVOTION", have: "DIVINE ORB", market: "1:1.43"
        , avail: [["1:1.20", "5"], ["1:1.43", "7"], ["1:1.50", "12"], ["1:2", "33"], ["1:4", "1"]]
        , comp: [["1.67:1", "30"], ["9:1", "1"]]},
    {file: "atziri-inoculation-for-divine", want: "ATZIRI'S SOUL CORE OF INOCULATION", have: "DIVINE ORB", market: "5:1"
        , avail: [["5:1", "35"], ["4:1", "136"], ["3:1", "36"], ["1:1", "64"], ["1:2", "5"]]
        , comp: []},
    {file: "spirit-gem-14-for-divine", want: "UNCUT SPIRIT GEM (LEVEL 14)", have: "DIVINE ORB", market: "3:1"
        , avail: [["3:1", "132"], ["2.60:1", "13"], ["2:1", "70"], ["1.67:1", "5"], ["1:1", "43"]]
        , comp: [["9:1", "2"], ["10:1", "1"], ["16:1", "1"]]},
    {file: "spirit-gem-20-for-divine", want: "UNCUT SPIRIT GEM (LEVEL 20)", have: "DIVINE ORB", market: "1:3.75"
        , avail: [["1:3.75", "24"], ["1:3.80", "185"], ["1:3.90", "230"], ["1:3.96", "27"], ["1:4", "974"]]
        , comp: [["1:3.60", "36"], ["1:3.57", "25"], ["1:3.50", "812"], ["1:3.33", "160"], ["1:3.30", "66"]]},
    {file: "spirit-gem-for-flux", want: "UNCUT SPIRIT GEM (LEVEL 20)", have: "THAUMATURGIC FLUX (LEVEL 20)", market: ""
        , avail: [], comp: [["1:1", "5"]]},
    {file: "divine-for-flux-20", want: "DIVINE ORB", have: "THAUMATURGIC FLUX (LEVEL 20)", market: ""
        , avail: [], comp: [["1:5", "5"], ["1:4.50", "9"], ["1:4", "32"], ["1:3.56", "64"], ["1:3.50", "28"]]},
    {file: "divine-for-flux-14", want: "DIVINE ORB", have: "THAUMATURGIC FLUX (LEVEL 14)", market: ""
        , avail: [], comp: []},
    {file: "divine-for-sins-lament", want: "DIVINE ORB", have: "SIN'S LAMENT", market: ""
        , avail: [], comp: [["1:5", "10"], ["1:4", "4"], ["1:3", "6"], ["1:1", "112"], ["2:1", "4"]]},
    {file: "divine-for-triskelion", want: "DIVINE ORB", have: "THE TRISKELION REFORGED", market: "1:12"
        , avail: [["1:4", "1"], ["1:10", "6"], ["1:12", "12"], ["1:20", "1"]]
        , comp: [["1:3", "81"], ["1:2.50", "15"], ["1:2", "32"], ["1:1", "15"], ["4:1", "1"]]},
    {file: "divine-for-uhtred-crest", want: "DIVINE ORB", have: "UHTRED'S CREST OF THE CHALICE", market: ""
        , avail: [], comp: [["1:42", "84"], ["1:41", "41"], ["1:40", "120"], ["1:27", "810"], ["1:25", "225"]]},
    {file: "divine-for-runefather-alloy", want: "DIVINE ORB", have: "THE RUNEFATHER'S ALLOY", market: "1:8"
        , avail: [["1:7", "1"], ["1:8", "1"]]
        , comp: [["1:4.09", "45"], ["1:4", "156"], ["1:3", "9"], ["1:1", "17"], ["2:1", "1"]]},
    {file: "divine-for-adaptive-alloy", want: "DIVINE ORB", have: "ADAPTIVE ALLOY", market: ""
        , avail: [], comp: [["1:8", "104"], ["1:1", "12"], ["2:1", "1"], ["7:1", "1"], ["45:1", "1"]]},
    {file: "divine-for-bloodvial", want: "DIVINE ORB", have: "BLOODVIAL OF SEVIRA", market: "1:3.90"
        , avail: [["1:3.90", "20"], ["1:4", "71"], ["1:5", "38"], ["1:6", "65"], ["1:15", "1"]]
        , comp: [["1:3", "1.686"], ["1:2.50", "80"], ["1:2", "120"], ["1:1.33", "12"], ["1:1", "112"]]},
    {file: "divine-for-sevira-signet", want: "DIVINE ORB", have: "SEVIRA'S THIRD SIGNET", market: "3.40:1"
        , avail: [["3.40:1", "187"], ["3.33:1", "1.080"], ["3.30:1", "33"], ["3:1", "9.843"], ["2.60:1", "26"]]
        , comp: [["3.60:1", "10"], ["3.62:1", "13"], ["3.67:1", "177"], ["3.70:1", "30"], ["3.71:1", "7"]]},
    ; 7 more: long rune names, all against Thane Grannell's in the other box, which checks the small-font H and
    ; N taken from grannell-rune-for-divine. Nothing on offer.
    {file: "mannan-rune-for-grannell-rune", want: "COURTESAN MANNAN'S RUNE OF CRUELTY"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    {file: "seske-rune-for-grannell-rune", want: "COUNTESS SESKE'S RUNE OF ARCHERY"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    {file: "craiceann-rune-for-grannell-rune", want: "CRAICEANN'S RUNE OF RECOVERY"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    {file: "leld-rune-for-grannell-rune", want: "THANE LELD'S RUNE OF SPRING"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    {file: "hestra-rune-for-grannell-rune", want: "LADY HESTRA'S RUNE OF WINTER"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    {file: "girt-rune-for-grannell-rune", want: "THANE GIRT'S RUNE OF WILDNESS"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    {file: "myrk-rune-for-grannell-rune", want: "THANE MYRK'S RUNE OF SUMMER"
        , have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    ; 3 more: Grannell's in the left box, which checks the small-font H and N there too; Leld and Girt both ways.
    {file: "grannell-rune-for-myrk-rune", want: "THANE GRANNELL'S RUNE OF MASTERY"
        , have: "THANE MYRK'S RUNE OF SUMMER", market: "", avail: [], comp: []},
    {file: "leld-rune-for-girt-rune", want: "THANE LELD'S RUNE OF SPRING"
        , have: "THANE GIRT'S RUNE OF WILDNESS", market: "", avail: [], comp: []},
    {file: "girt-rune-for-leld-rune", want: "THANE GIRT'S RUNE OF WILDNESS"
        , have: "THANE LELD'S RUNE OF SPRING", market: "", avail: [], comp: []},
    ; 55 more: J, the levels 1 to 20, colons, accents and two-line names (the long Zarokh's keys).
    {file: "lesser-jeweller-for-perfect-jeweller", want: "LESSER JEWELLER'S ORB", have: "PERFECT JEWELLER'S ORB"
        , market: "100:1", avail: [["100:1", "400"], ["80:1", "80"], ["64:1", "64"], ["59:1", "59"], ["55:1", "110"]], comp: []},
    {file: "perfect-jeweller-for-lesser-jeweller", want: "PERFECT JEWELLER'S ORB", have: "LESSER JEWELLER'S ORB"
        , market: "", avail: [], comp: [["1:100", "400"], ["1:80", "80"], ["1:64", "64"], ["1:59", "59"], ["1:55", "110"]]},
    {file: "preserved-jawbone-for-gnawed-jawbone", want: "PRESERVED JAWBONE", have: "GNAWED JAWBONE"
        , market: "", avail: [], comp: []},
    {file: "jiquani-automation-for-rallying", want: "JIQUANI'S SOUL CORE OF AUTOMATION", have: "JIQUANI'S SOUL CORE OF RALLYING"
        , market: "", avail: [], comp: []},
    {file: "jiquani-rallying-for-automation", want: "JIQUANI'S SOUL CORE OF RALLYING", have: "JIQUANI'S SOUL CORE OF AUTOMATION"
        , market: "", avail: [], comp: []},
    {file: "jiquani-quaking-for-rallying", want: "JIQUANI'S SOUL CORE OF QUAKING", have: "JIQUANI'S SOUL CORE OF RALLYING"
        , market: "", avail: [], comp: []},
    {file: "jiquani-rallying-for-quaking", want: "JIQUANI'S SOUL CORE OF RALLYING", have: "JIQUANI'S SOUL CORE OF QUAKING"
        , market: "", avail: [], comp: []},
    {file: "carved-majesty-for-hawk-idol", want: "CARVED MAJESTY", have: "HAWK IDOL"
        , market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "hawk-idol-for-carved-majesty", want: "HAWK IDOL", have: "CARVED MAJESTY"
        , market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "spirit-gem-17-for-7", want: "UNCUT SPIRIT GEM (LEVEL 17)", have: "UNCUT SPIRIT GEM (LEVEL 7)"
        , market: "", avail: [], comp: []},
    {file: "spirit-gem-7-for-17", want: "UNCUT SPIRIT GEM (LEVEL 7)", have: "UNCUT SPIRIT GEM (LEVEL 17)"
        , market: "", avail: [], comp: []},
    {file: "spirit-gem-8-for-18", want: "UNCUT SPIRIT GEM (LEVEL 8)", have: "UNCUT SPIRIT GEM (LEVEL 18)"
        , market: "", avail: [], comp: [["1:2", "2"]]},
    {file: "spirit-gem-18-for-8", want: "UNCUT SPIRIT GEM (LEVEL 18)", have: "UNCUT SPIRIT GEM (LEVEL 8)"
        , market: "2:1", avail: [["2:1", "2"]], comp: []},
    {file: "spirit-gem-6-for-16", want: "UNCUT SPIRIT GEM (LEVEL 6)", have: "UNCUT SPIRIT GEM (LEVEL 16)"
        , market: "", avail: [], comp: []},
    {file: "spirit-gem-16-for-6", want: "UNCUT SPIRIT GEM (LEVEL 16)", have: "UNCUT SPIRIT GEM (LEVEL 6)"
        , market: "", avail: [], comp: []},
    {file: "spirit-gem-15-for-5", want: "UNCUT SPIRIT GEM (LEVEL 15)", have: "UNCUT SPIRIT GEM (LEVEL 5)"
        , market: "", avail: [], comp: []},
    {file: "spirit-gem-5-for-15", want: "UNCUT SPIRIT GEM (LEVEL 5)", have: "UNCUT SPIRIT GEM (LEVEL 15)"
        , market: "", avail: [], comp: []},
    {file: "spirit-gem-4-for-14", want: "UNCUT SPIRIT GEM (LEVEL 4)", have: "UNCUT SPIRIT GEM (LEVEL 14)"
        , market: "", avail: [], comp: []},
    {file: "spirit-gem-14-for-4", want: "UNCUT SPIRIT GEM (LEVEL 14)", have: "UNCUT SPIRIT GEM (LEVEL 4)"
        , market: "", avail: [], comp: []},
    {file: "skill-gem-13-for-3", want: "UNCUT SKILL GEM (LEVEL 13)", have: "UNCUT SKILL GEM (LEVEL 3)"
        , market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "skill-gem-3-for-13", want: "UNCUT SKILL GEM (LEVEL 3)", have: "UNCUT SKILL GEM (LEVEL 13)"
        , market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "skill-gem-2-for-12", want: "UNCUT SKILL GEM (LEVEL 2)", have: "UNCUT SKILL GEM (LEVEL 12)"
        , market: "", avail: [], comp: [["1:2.67", "8"]]},
    {file: "skill-gem-12-for-2", want: "UNCUT SKILL GEM (LEVEL 12)", have: "UNCUT SKILL GEM (LEVEL 2)"
        , market: "2.67:1", avail: [["2.67:1", "8"]], comp: []},
    {file: "skill-gem-11-for-1", want: "UNCUT SKILL GEM (LEVEL 11)", have: "UNCUT SKILL GEM (LEVEL 1)"
        , market: "", avail: [], comp: []},
    {file: "skill-gem-1-for-11", want: "UNCUT SKILL GEM (LEVEL 1)", have: "UNCUT SKILL GEM (LEVEL 11)"
        , market: "", avail: [], comp: []},
    {file: "skill-gem-20-for-10", want: "UNCUT SKILL GEM (LEVEL 20)", have: "UNCUT SKILL GEM (LEVEL 10)"
        , market: "", avail: [], comp: [["1:6", "12"], ["1:1", "6"]]},
    {file: "skill-gem-10-for-20", want: "UNCUT SKILL GEM (LEVEL 10)", have: "UNCUT SKILL GEM (LEVEL 20)"
        , market: "6:1", avail: [["6:1", "12"], ["1:1", "6"]], comp: []},
    {file: "skill-gem-9-for-19", want: "UNCUT SKILL GEM (LEVEL 9)", have: "UNCUT SKILL GEM (LEVEL 19)"
        , market: "", avail: [], comp: []},
    {file: "skill-gem-19-for-9", want: "UNCUT SKILL GEM (LEVEL 19)", have: "UNCUT SKILL GEM (LEVEL 9)"
        , market: "", avail: [], comp: []},
    {file: "skill-gem-18-for-8", want: "UNCUT SKILL GEM (LEVEL 18)", have: "UNCUT SKILL GEM (LEVEL 8)"
        , market: "", avail: [], comp: []},
    {file: "skill-gem-8-for-18", want: "UNCUT SKILL GEM (LEVEL 8)", have: "UNCUT SKILL GEM (LEVEL 18)"
        , market: "", avail: [], comp: []},
    {file: "flux-15-for-5", want: "THAUMATURGIC FLUX (LEVEL 15)", have: "THAUMATURGIC FLUX (LEVEL 5)"
        , market: "", avail: [], comp: []},
    {file: "flux-5-for-15", want: "THAUMATURGIC FLUX (LEVEL 5)", have: "THAUMATURGIC FLUX (LEVEL 15)"
        , market: "", avail: [], comp: []},
    {file: "flux-6-for-16", want: "THAUMATURGIC FLUX (LEVEL 6)", have: "THAUMATURGIC FLUX (LEVEL 16)"
        , market: "", avail: [], comp: []},
    {file: "flux-16-for-6", want: "THAUMATURGIC FLUX (LEVEL 16)", have: "THAUMATURGIC FLUX (LEVEL 6)"
        , market: "", avail: [], comp: []},
    {file: "flux-17-for-7", want: "THAUMATURGIC FLUX (LEVEL 17)", have: "THAUMATURGIC FLUX (LEVEL 7)"
        , market: "", avail: [], comp: []},
    {file: "flux-7-for-17", want: "THAUMATURGIC FLUX (LEVEL 7)", have: "THAUMATURGIC FLUX (LEVEL 17)"
        , market: "", avail: [], comp: []},
    {file: "flux-8-for-18", want: "THAUMATURGIC FLUX (LEVEL 8)", have: "THAUMATURGIC FLUX (LEVEL 18)"
        , market: "", avail: [], comp: []},
    {file: "flux-18-for-8", want: "THAUMATURGIC FLUX (LEVEL 18)", have: "THAUMATURGIC FLUX (LEVEL 8)"
        , market: "", avail: [], comp: []},
    {file: "flux-19-for-9", want: "THAUMATURGIC FLUX (LEVEL 19)", have: "THAUMATURGIC FLUX (LEVEL 9)"
        , market: "", avail: [], comp: []},
    {file: "flux-9-for-19", want: "THAUMATURGIC FLUX (LEVEL 9)", have: "THAUMATURGIC FLUX (LEVEL 19)"
        , market: "", avail: [], comp: []},
    {file: "flux-10-for-20", want: "THAUMATURGIC FLUX (LEVEL 10)", have: "THAUMATURGIC FLUX (LEVEL 20)"
        , market: "", avail: [], comp: []},
    {file: "flux-20-for-10", want: "THAUMATURGIC FLUX (LEVEL 20)", have: "THAUMATURGIC FLUX (LEVEL 10)"
        , market: "", avail: [], comp: []},
    {file: "flux-12-for-11", want: "THAUMATURGIC FLUX (LEVEL 12)", have: "THAUMATURGIC FLUX (LEVEL 11)"
        , market: "", avail: [], comp: []},
    {file: "flux-11-for-12", want: "THAUMATURGIC FLUX (LEVEL 11)", have: "THAUMATURGIC FLUX (LEVEL 12)"
        , market: "", avail: [], comp: []},
    {file: "flux-13-for-14", want: "THAUMATURGIC FLUX (LEVEL 13)", have: "THAUMATURGIC FLUX (LEVEL 14)"
        , market: "", avail: [], comp: []},
    {file: "flux-14-for-13", want: "THAUMATURGIC FLUX (LEVEL 14)", have: "THAUMATURGIC FLUX (LEVEL 13)"
        , market: "", avail: [], comp: []},
    {file: "zarokh-darkness-for-sandstorm", want: "ZAROKH'S RELIQUARY KEY: AGAINST THE DARKNESS", have: "ZAROKH'S RELIQUARY KEY: SANDSTORM VISAGE"
        , market: "", avail: [], comp: []},
    {file: "zarokh-sandstorm-for-darkness", want: "ZAROKH'S RELIQUARY KEY: SANDSTORM VISAGE", have: "ZAROKH'S RELIQUARY KEY: AGAINST THE DARKNESS"
        , market: "", avail: [], comp: []},
    {file: "zarokh-blessed-bonds-for-sekhema", want: "ZAROKH'S RELIQUARY KEY: BLESSED BONDS", have: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE"
        , market: "", avail: [], comp: []},
    {file: "zarokh-sekhema-for-blessed-bonds", want: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE", have: "ZAROKH'S RELIQUARY KEY: BLESSED BONDS"
        , market: "", avail: [], comp: []},
    {file: "zarokh-temporalis-for-sekhema", want: "ZAROKH'S RELIQUARY KEY: TEMPORALIS", have: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE"
        , market: "", avail: [], comp: []},
    {file: "zarokh-sekhema-for-temporalis", want: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE", have: "ZAROKH'S RELIQUARY KEY: TEMPORALIS"
        , market: "", avail: [], comp: []},
    {file: "oisin-oath-for-morrigan-insight", want: "OISÍN'S OATH", have: "MÓRRIGAN'S INSIGHT"
        , market: "", avail: [], comp: []},
    {file: "morrigan-insight-for-oisin-oath", want: "MÓRRIGAN'S INSIGHT", have: "OISÍN'S OATH"
        , market: "", avail: [], comp: []},
    ; 3 more: F6 before an item is chosen, on one side or both. The box says "Item Not Set", and nothing else is shown.
    {file: "not-set-for-divine", want: "ITEM NOT SET", have: "DIVINE ORB", market: "", avail: [], comp: []},
    {file: "divine-for-not-set", want: "DIVINE ORB", have: "ITEM NOT SET", market: "", avail: [], comp: []},
    {file: "not-set-for-not-set", want: "ITEM NOT SET", have: "ITEM NOT SET", market: "", avail: [], comp: []},
    ; 10 more: the Greater and Perfect orbs, whose pictures differ only by the II or III in the corner.
    {file: "perfect-exalted-for-greater", want: "PERFECT EXALTED ORB", have: "GREATER EXALTED ORB", market: "1:160"
        , avail: [["1:160", "2"], ["1:161", "4"], ["1:162", "1"], ["1:164", "1"], ["1:169", "1"]]
        , comp: [["1:80", "400"], ["1:78", "156"], ["1:70", "140"], ["1:1", "1"]]},
    {file: "greater-exalted-for-perfect", want: "GREATER EXALTED ORB", have: "PERFECT EXALTED ORB", market: "80:1"
        , avail: [["80:1", "400"], ["78:1", "156"], ["70:1", "140"], ["1:1", "1"]]
        , comp: [["160:1", "2"], ["161:1", "4"], ["162:1", "1"], ["164:1", "1"], ["169:1", "1"]]},
    {file: "perfect-chaos-for-greater", want: "PERFECT CHAOS ORB", have: "GREATER CHAOS ORB", market: "1:26"
        , avail: [["1:26", "6"], ["1:29", "1"], ["1:30", "3"], ["1:34", "1"]]
        , comp: [["1:21", "63"], ["1:20", "20"], ["1:19.40", "97"], ["1:16", "96"], ["1:3", "3"]]},
    {file: "greater-chaos-for-perfect", want: "GREATER CHAOS ORB", have: "PERFECT CHAOS ORB", market: "21:1"
        , avail: [["21:1", "63"], ["20:1", "20"], ["19.40:1", "97"], ["16:1", "96"], ["3:1", "3"]]
        , comp: [["26:1", "6"], ["29:1", "1"], ["30:1", "3"], ["34:1", "1"]]},
    {file: "perfect-regal-for-greater", want: "PERFECT REGAL ORB", have: "GREATER REGAL ORB", market: ""
        , avail: []
        , comp: [["1:3.50", "22"], ["1:1", "1"]]},
    {file: "greater-regal-for-perfect", want: "GREATER REGAL ORB", have: "PERFECT REGAL ORB", market: "3.50:1"
        , avail: [["3.50:1", "22"], ["1:1", "1"]]
        , comp: []},
    {file: "perfect-augmentation-for-greater", want: "PERFECT ORB OF AUGMENTATION", have: "GREATER ORB OF AUGMENTATION", market: ""
        , avail: []
        , comp: [["1:70", "700"], ["1:69", "138"], ["1:61", "61"], ["1:60", "60"], ["1:41", "451"]]},
    {file: "greater-augmentation-for-perfect", want: "GREATER ORB OF AUGMENTATION", have: "PERFECT ORB OF AUGMENTATION", market: "70:1"
        , avail: [["70:1", "700"], ["69:1", "138"], ["61:1", "61"], ["60:1", "60"], ["41:1", "451"]]
        , comp: []},
    {file: "perfect-transmutation-for-greater", want: "PERFECT ORB OF TRANSMUTATION", have: "GREATER ORB OF TRANSMUTATION", market: ""
        , avail: []
        , comp: [["1:40.40", "408"], ["1:40", "320"], ["1:37.20", "930"], ["1:37", "74"], ["1:35", "105"]]},
    {file: "greater-transmutation-for-perfect", want: "GREATER ORB OF TRANSMUTATION", have: "PERFECT ORB OF TRANSMUTATION", market: "40.40:1"
        , avail: [["40.40:1", "408"], ["40:1", "320"], ["37.20:1", "930"], ["37:1", "74"], ["35:1", "105"]]
        , comp: []},
    ; 60 more: essences of the lower tiers, quality currency, Uncut Support Gems, Starlit Ore, fragments, Abyssal Eyes,
    ; Ultimatum; stack counts on the icons. blocked: the side whose icon or name a box covers (the cursor's square,
    ; an item's tooltip): its letters aren't checked, and it must be named right or asked about, never another item.
    ; hidden: the side whose picture the box hides (most of it): the reader says so (covered), and names nothing.
    {file: "lesser-body-for-lesser-infinite", want: "LESSER ESSENCE OF THE BODY", have: "LESSER ESSENCE OF THE INFINITE", market: ""
        , avail: [], comp: []},
    {file: "lesser-infinite-for-lesser-body", want: "LESSER ESSENCE OF THE INFINITE", have: "LESSER ESSENCE OF THE BODY", market: ""
        , avail: [], comp: []},
    {file: "lesser-haste-for-lesser-opulence", want: "LESSER ESSENCE OF HASTE", have: "LESSER ESSENCE OF OPULENCE", market: ""
        , avail: [], comp: []},
    {file: "lesser-opulence-for-lesser-haste", want: "LESSER ESSENCE OF OPULENCE", have: "LESSER ESSENCE OF HASTE", market: ""
        , avail: [], comp: []},
    {file: "infinite-for-mind", want: "ESSENCE OF THE INFINITE", have: "ESSENCE OF THE MIND", market: ""
        , avail: [], comp: []},
    {file: "mind-for-infinite", want: "ESSENCE OF THE MIND", have: "ESSENCE OF THE INFINITE", market: ""
        , avail: [], comp: []},
    {file: "command-for-alacrity", want: "ESSENCE OF COMMAND", have: "ESSENCE OF ALACRITY", market: ""
        , avail: [], comp: [["1:1", "1"]]},
    {file: "alacrity-for-command", want: "ESSENCE OF ALACRITY", have: "ESSENCE OF COMMAND", market: "1:1"
        , avail: [["1:1", "1"]], comp: []},
    {file: "insulation-for-sorcery", want: "ESSENCE OF INSULATION", have: "ESSENCE OF SORCERY", market: ""
        , avail: [], comp: []},
    {file: "sorcery-for-insulation", want: "ESSENCE OF SORCERY", have: "ESSENCE OF INSULATION", market: ""
        , avail: [], comp: []},
    {file: "lesser-enhancement-for-lesser-seeking", want: "LESSER ESSENCE OF ENHANCEMENT", have: "LESSER ESSENCE OF SEEKING", market: ""
        , avail: [], comp: [["1:1", "1"]]},
    {file: "lesser-seeking-for-lesser-enhancement", want: "LESSER ESSENCE OF SEEKING", have: "LESSER ESSENCE OF ENHANCEMENT", market: "1:1"
        , avail: [["1:1", "1"]], comp: []},
    {file: "lesser-sorcery-for-lesser-command", want: "LESSER ESSENCE OF SORCERY", have: "LESSER ESSENCE OF COMMAND", market: ""
        , avail: [], comp: []},
    {file: "lesser-sorcery-for-lesser-command-tooltip", want: "LESSER ESSENCE OF SORCERY", have: "LESSER ESSENCE OF COMMAND", market: ""
        , avail: [], comp: []},
    {file: "lesser-command-for-lesser-sorcery", want: "LESSER ESSENCE OF COMMAND", have: "LESSER ESSENCE OF SORCERY", market: ""
        , avail: [], comp: []},
    {file: "lesser-command-for-lesser-sorcery-tooltip", want: "LESSER ESSENCE OF COMMAND", have: "LESSER ESSENCE OF SORCERY", market: ""
        , avail: [], comp: []},
    {file: "lesser-command-for-lesser-sorcery-recent-orders", want: "LESSER ESSENCE OF COMMAND", have: "LESSER ESSENCE OF SORCERY", market: ""
        , avail: [], comp: []},
    {file: "lesser-sorcery-for-lesser-command-recent-orders", want: "LESSER ESSENCE OF SORCERY", have: "LESSER ESSENCE OF COMMAND", market: ""
        , avail: [], comp: []},
    {file: "seeking-for-lesser-electricity", want: "ESSENCE OF SEEKING", have: "LESSER ESSENCE OF ELECTRICITY", market: ""
        , avail: [], comp: []},
    {file: "lesser-electricity-for-seeking", want: "LESSER ESSENCE OF ELECTRICITY", have: "ESSENCE OF SEEKING", market: ""
        , avail: [], comp: []},
    {file: "armourer-for-bauble", want: "ARMOURER'S SCRAP", have: "GLASSBLOWER'S BAUBLE", market: ""
        , avail: [], comp: [["1:1", "1"]]},
    {file: "bauble-for-armourer", want: "GLASSBLOWER'S BAUBLE", have: "ARMOURER'S SCRAP", market: "1:1"
        , avail: [["1:1", "1"]], comp: []},
    {file: "prism-for-whetstone", want: "GEMCUTTER'S PRISM", have: "BLACKSMITH'S WHETSTONE", market: ""
        , avail: [], comp: [["1:1", "150"], ["1.40:1", "5"], ["2:1", "7"], ["3:1", "31"], ["3.50:1", "2"]]},
    {file: "whetstone-for-prism", want: "BLACKSMITH'S WHETSTONE", have: "GEMCUTTER'S PRISM", market: "1:1"
        , avail: [["1:1", "150"], ["1:1.40", "5"], ["1:2", "7"], ["1:3", "31"], ["1:3.50", "2"]], comp: []},
    {file: "prism-for-whetstone-default-trade", want: "GEMCUTTER'S PRISM", have: "BLACKSMITH'S WHETSTONE", market: ""
        , avail: [], comp: [["1:1", "150"], ["1.40:1", "5"], ["2:1", "7"], ["3:1", "31"], ["3.50:1", "2"]]},
    {file: "etcher-for-bauble", want: "ARCANIST'S ETCHER", have: "GLASSBLOWER'S BAUBLE", market: ""
        , avail: [], comp: []},
    {file: "bauble-for-etcher", want: "GLASSBLOWER'S BAUBLE", have: "ARCANIST'S ETCHER", market: ""
        , avail: [], comp: []},
    {file: "support-gem-1-for-5", want: "UNCUT SUPPORT GEM (LEVEL 1)", have: "UNCUT SUPPORT GEM (LEVEL 5)", market: "19:1"
        , avail: [["19:1", "19"], ["5:1", "30"], ["4.50:1", "9"], ["4:1", "8"], ["3:1", "3"]], comp: []},
    {file: "support-gem-5-for-1", want: "UNCUT SUPPORT GEM (LEVEL 5)", have: "UNCUT SUPPORT GEM (LEVEL 1)", market: ""
        , avail: [], comp: [["1:19", "19"], ["1:5", "30"], ["1:4.50", "9"], ["1:4", "8"], ["1:3", "3"]]},
    {file: "support-gem-4-for-2", want: "UNCUT SUPPORT GEM (LEVEL 4)", have: "UNCUT SUPPORT GEM (LEVEL 2)", market: ""
        , avail: [], comp: [["1:1", "5"]]},
    {file: "support-gem-2-for-4", want: "UNCUT SUPPORT GEM (LEVEL 2)", have: "UNCUT SUPPORT GEM (LEVEL 4)", market: "1:1"
        , avail: [["1:1", "5"]], comp: []},
    {file: "support-gem-2-for-3", want: "UNCUT SUPPORT GEM (LEVEL 2)", have: "UNCUT SUPPORT GEM (LEVEL 3)", market: "3:1"
        , avail: [["3:1", "3"], ["2:1", "8"], ["1:1", "6"], ["1:10", "1"]], comp: []},
    {file: "support-gem-3-for-2", want: "UNCUT SUPPORT GEM (LEVEL 3)", have: "UNCUT SUPPORT GEM (LEVEL 2)", market: ""
        , avail: [], comp: [["1:3", "3"], ["1:2", "8"], ["1:1", "6"], ["10:1", "1"]]},
    {file: "venerable-ore-for-starlit-ore", want: "VENERABLE STARLIT ORE", have: "STARLIT ORE", market: ""
        , avail: [], comp: []},
    {file: "starlit-ore-for-venerable-ore", want: "STARLIT ORE", have: "VENERABLE STARLIT ORE", market: ""
        , avail: [], comp: []},
    {file: "venerable-ore-for-veridical-ore", want: "VENERABLE STARLIT ORE", have: "VERIDICAL STARLIT ORE", market: ""
        , avail: [], comp: []},
    {file: "veridical-ore-for-venerable-ore", want: "VERIDICAL STARLIT ORE", have: "VENERABLE STARLIT ORE", market: ""
        , avail: [], comp: []},
    {file: "veridical-ore-for-revered-ore", want: "VERIDICAL STARLIT ORE", have: "REVERED STARLIT ORE", market: ""
        , avail: [], comp: []},
    {file: "revered-ore-for-veridical-ore", want: "REVERED STARLIT ORE", have: "VERIDICAL STARLIT ORE", market: ""
        , avail: [], comp: []},
    {file: "exalted-for-wisdom", want: "EXALTED ORB", have: "SCROLL OF WISDOM", market: "1:140"
        , avail: [["1:140", "1"], ["1:150", "375"], ["1:170", "100"], ["1:173", "100"], ["1:174", "3"]], comp: [["1:118.50", "237"], ["1:118.18", "1.776"], ["1:100", "72.101"], ["1:90", "900"], ["1:85", "2.465"]]},
    {file: "wisdom-for-exalted", want: "SCROLL OF WISDOM", have: "EXALTED ORB", market: "118.50:1"
        , avail: [["118.50:1", "237"], ["118.18:1", "1.776"], ["100:1", "72.101"], ["90:1", "900"], ["85:1", "2.465"]], comp: [["140:1", "1"], ["150:1", "375"], ["170:1", "100"], ["173:1", "100"], ["174:1", "3"]]},
    {file: "ancient-crisis-for-weathered-crisis-cursor", want: "ANCIENT CRISIS FRAGMENT", have: "WEATHERED CRISIS FRAGMENT", market: "1:2"
        , avail: [["1:2", "1"]], comp: [["2:1", "1"]], blocked: ["have"]},
    {file: "weathered-crisis-for-ancient-crisis", want: "WEATHERED CRISIS FRAGMENT", have: "ANCIENT CRISIS FRAGMENT", market: "1:2"
        , avail: [["1:2", "1"]], comp: [["2:1", "1"]]},
    {file: "origin-spark-for-origin-cradle", want: "ORIGIN SPARK", have: "ORIGIN CRADLE", market: "1:2"
        , avail: [["1:2", "1"]], comp: [["2:1", "22"]]},
    {file: "origin-cradle-for-origin-spark-cursor", want: "ORIGIN CRADLE", have: "ORIGIN SPARK", market: "1:2"
        , avail: [["1:2", "22"]], comp: [["2:1", "1"]], blocked: ["want"]},
    {file: "call-of-shadows-for-weathered-crisis", want: "CALL OF THE SHADOWS", have: "WEATHERED CRISIS FRAGMENT", market: ""
        , avail: [], comp: []},
    {file: "weathered-crisis-for-call-of-shadows", want: "WEATHERED CRISIS FRAGMENT", have: "CALL OF THE SHADOWS", market: ""
        , avail: [], comp: []},
    {file: "amanamu-for-tecrod", want: "AMANAMU'S GAZE", have: "TECROD'S GAZE", market: ""
        , avail: [], comp: []},
    {file: "tecrod-for-amanamu-tooltip", want: "TECROD'S GAZE", have: "AMANAMU'S GAZE", market: ""
        , avail: [], comp: [], blocked: ["have"]},
    {file: "tecrod-for-amanamu-tooltip-b", want: "TECROD'S GAZE", have: "AMANAMU'S GAZE", market: ""
        , avail: [], comp: [], blocked: ["have"]},
    {file: "tecrod-for-amanamu", want: "TECROD'S GAZE", have: "AMANAMU'S GAZE", market: ""
        , avail: [], comp: []},
    {file: "amanamu-for-tecrod-tooltip", want: "AMANAMU'S GAZE", have: "TECROD'S GAZE", market: ""
        , avail: [], comp: [], blocked: ["want", "have"], hidden: "have"},
    {file: "kurgal-for-ulaman-tooltip", want: "KURGAL'S GAZE", have: "ULAMAN'S GAZE", market: ""
        , avail: [], comp: [], blocked: ["have"], hidden: "have"},
    {file: "ulaman-for-kurgal-tooltip", want: "ULAMAN'S GAZE", have: "KURGAL'S GAZE", market: ""
        , avail: [], comp: [], blocked: ["have"], hidden: "have"},
    {file: "ulaman-for-kurgal", want: "ULAMAN'S GAZE", have: "KURGAL'S GAZE", market: ""
        , avail: [], comp: []},
    {file: "kurgal-for-ulaman", want: "KURGAL'S GAZE", have: "ULAMAN'S GAZE", market: ""
        , avail: [], comp: []},
    {file: "cowardly-for-deadly", want: "COWARDLY FATE", have: "DEADLY FATE", market: "1:1"
        , avail: [["1:1", "1"], ["1:1.50", "4"], ["1:1.67", "3"], ["1:2", "67"]], comp: [["2:1", "2"], ["4:1", "3"]]},
    {file: "deadly-for-cowardly", want: "DEADLY FATE", have: "COWARDLY FATE", market: "1:2"
        , avail: [["1:2", "2"], ["1:4", "3"]], comp: [["1:1", "1"], ["1.50:1", "4"], ["1.67:1", "3"], ["2:1", "67"]]},
    {file: "victorious-for-cowardly", want: "VICTORIOUS FATE", have: "COWARDLY FATE", market: "1:4"
        , avail: [["1:4", "2"]], comp: [["1.50:1", "4"], ["1.67:1", "3"], ["2:1", "4"], ["4:1", "4"]]},
    {file: "cowardly-for-victorious", want: "COWARDLY FATE", have: "VICTORIOUS FATE", market: "1:1.50"
        , avail: [["1:1.50", "4"], ["1:1.67", "3"], ["1:2", "4"], ["1:4", "4"]], comp: [["4:1", "2"]]},
    ; 32 more: Delirium and Breach items, omens, the Vaal theses, runes, the King's fragments, soul cores; tooltips
    {file: "simulacrum-splinter-for-simulacrum", want: "SIMULACRUM SPLINTER", have: "SIMULACRUM", market: "30:1"
        , avail: [["30:1", "90"], ["13:1", "13"], ["1:5", "1"]], comp: []},
    {file: "simulacrum-for-simulacrum-splinter", want: "SIMULACRUM", have: "SIMULACRUM SPLINTER", market: ""
        , avail: [], comp: [["1:30", "90"], ["1:13", "13"], ["5:1", "1"]]},
    {file: "raven-shard-for-raven-reflection", want: "RAVEN-TOUCHED SHARD", have: "RAVEN'S REFLECTION", market: ""
        , avail: [], comp: []},
    {file: "raven-reflection-for-raven-shard", want: "RAVEN'S REFLECTION", have: "RAVEN-TOUCHED SHARD", market: ""
        , avail: [], comp: []},
    {file: "raven-reflection-for-raven-shard-tooltip", want: "RAVEN'S REFLECTION", have: "RAVEN-TOUCHED SHARD", market: ""
        , avail: [], comp: [], blocked: ["want"]},
    {file: "raven-shard-for-raven-reflection-tooltip", want: "RAVEN-TOUCHED SHARD", have: "RAVEN'S REFLECTION", market: ""
        , avail: [], comp: [], blocked: ["have"]},
    {file: "breach-splinter-for-breachstone", want: "BREACH SPLINTER", have: "BREACHSTONE", market: "10:1"
        , avail: [["10:1", "40"], ["2:1", "20"]], comp: []},
    {file: "breachstone-for-breach-splinter", want: "BREACHSTONE", have: "BREACH SPLINTER", market: ""
        , avail: [], comp: [["1:10", "40"], ["1:2", "20"]]},
    {file: "dextral-necromancy-for-kulemak", want: "OMEN OF DEXTRAL NECROMANCY", have: "KULEMAK'S INVITATION", market: ""
        , avail: [], comp: []},
    {file: "kulemak-for-dextral-necromancy", want: "KULEMAK'S INVITATION", have: "OMEN OF DEXTRAL NECROMANCY", market: ""
        , avail: [], comp: []},
    {file: "sinistral-necromancy-for-blackblooded", want: "OMEN OF SINISTRAL NECROMANCY", have: "OMEN OF THE BLACKBLOODED", market: ""
        , avail: [], comp: []},
    {file: "blackblooded-for-sinistral-necromancy", want: "OMEN OF THE BLACKBLOODED", have: "OMEN OF SINISTRAL NECROMANCY", market: ""
        , avail: [], comp: []},
    {file: "guatelitzi-for-citaqualotl-thesis", want: "GUATELITZI'S THESIS", have: "CITAQUALOTL'S THESIS", market: ""
        , avail: [], comp: []},
    {file: "guatelitzi-for-citaqualotl-thesis-tooltip", want: "GUATELITZI'S THESIS", have: "CITAQUALOTL'S THESIS", market: ""
        , avail: [], comp: [], blocked: ["want", "have"], hidden: "have"},
    {file: "citaqualotl-for-guatelitzi-thesis-tooltip", want: "CITAQUALOTL'S THESIS", have: "GUATELITZI'S THESIS", market: ""
        , avail: [], comp: [], blocked: ["have"]},
    {file: "citaqualotl-for-guatelitzi-thesis-tooltip-b", want: "CITAQUALOTL'S THESIS", have: "GUATELITZI'S THESIS", market: ""
        , avail: [], comp: [], blocked: ["have"], hidden: "have"},
    {file: "quipolatl-for-jiquani-thesis", want: "QUIPOLATL'S THESIS", have: "JIQUANI'S THESIS", market: ""
        , avail: [], comp: []},
    {file: "jiquani-for-quipolatl-thesis", want: "JIQUANI'S THESIS", have: "QUIPOLATL'S THESIS", market: ""
        , avail: [], comp: []},
    {file: "aldur-for-greater-nobility", want: "BETRAYAL OF ALDUR", have: "GREATER RUNE OF NOBILITY", market: ""
        , avail: [], comp: []},
    {file: "greater-nobility-for-aldur", want: "GREATER RUNE OF NOBILITY", have: "BETRAYAL OF ALDUR", market: ""
        , avail: [], comp: []},
    {file: "hunt-for-answered-prayers", want: "OMEN OF THE HUNT", have: "OMEN OF ANSWERED PRAYERS", market: ""
        , avail: [], comp: []},
    {file: "answered-prayers-for-hunt", want: "OMEN OF ANSWERED PRAYERS", have: "OMEN OF THE HUNT", market: ""
        , avail: [], comp: []},
    {file: "reinforcements-for-secret-compartments", want: "OMEN OF REINFORCEMENTS", have: "OMEN OF SECRET COMPARTMENTS", market: ""
        , avail: [], comp: []},
    {file: "secret-compartments-for-reinforcements", want: "OMEN OF SECRET COMPARTMENTS", have: "OMEN OF REINFORCEMENTS", market: ""
        , avail: [], comp: []},
    {file: "head-of-king-for-audience", want: "HEAD OF THE KING", have: "AN AUDIENCE WITH THE KING", market: ""
        , avail: [], comp: [["1:3", "3"], ["1:2", "2"], ["1:1.50", "6"], ["1:1", "28"]]},
    {file: "audience-for-head-of-king", want: "AN AUDIENCE WITH THE KING", have: "HEAD OF THE KING", market: "3:1"
        , avail: [["3:1", "3"], ["2:1", "2"], ["1.50:1", "6"], ["1:1", "28"]], comp: []},
    {file: "jiquani-snares-for-zalatl-insulation", want: "JIQUANI'S SOUL CORE OF SNARES", have: "ZALATL'S SOUL CORE OF INSULATION", market: ""
        , avail: [], comp: []},
    {file: "zalatl-insulation-for-jiquani-snares", want: "ZALATL'S SOUL CORE OF INSULATION", have: "JIQUANI'S SOUL CORE OF SNARES", market: ""
        , avail: [], comp: []},
    {file: "zalatl-insulation-for-jiquani-snares-b", want: "ZALATL'S SOUL CORE OF INSULATION", have: "JIQUANI'S SOUL CORE OF SNARES", market: ""
        , avail: [], comp: []},
    {file: "jiquani-snares-for-zalatl-insulation-b", want: "JIQUANI'S SOUL CORE OF SNARES", have: "ZALATL'S SOUL CORE OF INSULATION", market: ""
        , avail: [], comp: []},
    {file: "jiquani-snares-for-zalatl-insulation-c", want: "JIQUANI'S SOUL CORE OF SNARES", have: "ZALATL'S SOUL CORE OF INSULATION", market: ""
        , avail: [], comp: []},
    {file: "zalatl-insulation-for-jiquani-snares-c", want: "ZALATL'S SOUL CORE OF INSULATION", have: "JIQUANI'S SOUL CORE OF SNARES", market: ""
        , avail: [], comp: []},
    ; 43 more: every level of the Spirit (4 to 20), Support and Skill Gems, each pair both ways
    {file: "spirit-gem-4-for-5", want: "UNCUT SPIRIT GEM (LEVEL 4)", have: "UNCUT SPIRIT GEM (LEVEL 5)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-5-for-4", want: "UNCUT SPIRIT GEM (LEVEL 5)", have: "UNCUT SPIRIT GEM (LEVEL 4)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-6-for-7", want: "UNCUT SPIRIT GEM (LEVEL 6)", have: "UNCUT SPIRIT GEM (LEVEL 7)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-7-for-6", want: "UNCUT SPIRIT GEM (LEVEL 7)", have: "UNCUT SPIRIT GEM (LEVEL 6)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-8-for-9", want: "UNCUT SPIRIT GEM (LEVEL 8)", have: "UNCUT SPIRIT GEM (LEVEL 9)", market: ""
        , avail: [], comp: [["1:1", "2"]]},
    {file: "spirit-gem-9-for-8", want: "UNCUT SPIRIT GEM (LEVEL 9)", have: "UNCUT SPIRIT GEM (LEVEL 8)", market: "1:1"
        , avail: [["1:1", "2"]], comp: []},
    {file: "spirit-gem-11-for-10", want: "UNCUT SPIRIT GEM (LEVEL 11)", have: "UNCUT SPIRIT GEM (LEVEL 10)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-10-for-11", want: "UNCUT SPIRIT GEM (LEVEL 10)", have: "UNCUT SPIRIT GEM (LEVEL 11)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-12-for-13", want: "UNCUT SPIRIT GEM (LEVEL 12)", have: "UNCUT SPIRIT GEM (LEVEL 13)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-13-for-12", want: "UNCUT SPIRIT GEM (LEVEL 13)", have: "UNCUT SPIRIT GEM (LEVEL 12)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-15-for-14", want: "UNCUT SPIRIT GEM (LEVEL 15)", have: "UNCUT SPIRIT GEM (LEVEL 14)", market: "1:2"
        , avail: [["1:2", "3"]], comp: []},
    {file: "spirit-gem-14-for-15", want: "UNCUT SPIRIT GEM (LEVEL 14)", have: "UNCUT SPIRIT GEM (LEVEL 15)", market: ""
        , avail: [], comp: [["2:1", "3"]]},
    {file: "spirit-gem-16-for-17", want: "UNCUT SPIRIT GEM (LEVEL 16)", have: "UNCUT SPIRIT GEM (LEVEL 17)", market: ""
        , avail: [], comp: [["5:1", "8"]]},
    {file: "spirit-gem-17-for-16", want: "UNCUT SPIRIT GEM (LEVEL 17)", have: "UNCUT SPIRIT GEM (LEVEL 16)", market: "1:5"
        , avail: [["1:5", "8"]], comp: []},
    {file: "spirit-gem-18-for-19", want: "UNCUT SPIRIT GEM (LEVEL 18)", have: "UNCUT SPIRIT GEM (LEVEL 19)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-19-for-18", want: "UNCUT SPIRIT GEM (LEVEL 19)", have: "UNCUT SPIRIT GEM (LEVEL 18)", market: ""
        , avail: [], comp: []},
    {file: "spirit-gem-20-for-support-gem-1", want: "UNCUT SPIRIT GEM (LEVEL 20)", have: "UNCUT SUPPORT GEM (LEVEL 1)", market: ""
        , avail: [], comp: [["1:1", "1"]]},
    {file: "support-gem-1-for-spirit-gem-20", want: "UNCUT SUPPORT GEM (LEVEL 1)", have: "UNCUT SPIRIT GEM (LEVEL 20)", market: "1:1"
        , avail: [["1:1", "1"]], comp: []},
    {file: "support-gem-2-for-3-b", want: "UNCUT SUPPORT GEM (LEVEL 2)", have: "UNCUT SUPPORT GEM (LEVEL 3)", market: "2:1"
        , avail: [["2:1", "6"], ["1:1", "6"], ["1:10", "1"]], comp: []},
    {file: "support-gem-3-for-2-b", want: "UNCUT SUPPORT GEM (LEVEL 3)", have: "UNCUT SUPPORT GEM (LEVEL 2)", market: ""
        , avail: [], comp: [["1:2", "6"], ["1:1", "6"], ["10:1", "1"]]},
    {file: "support-gem-4-for-5", want: "UNCUT SUPPORT GEM (LEVEL 4)", have: "UNCUT SUPPORT GEM (LEVEL 5)", market: ""
        , avail: [], comp: [["8:1", "2"]]},
    {file: "support-gem-5-for-4", want: "UNCUT SUPPORT GEM (LEVEL 5)", have: "UNCUT SUPPORT GEM (LEVEL 4)", market: "1:8"
        , avail: [["1:8", "2"]], comp: []},
    {file: "skill-gem-1-for-2", want: "UNCUT SKILL GEM (LEVEL 1)", have: "UNCUT SKILL GEM (LEVEL 2)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-3-for-4", want: "UNCUT SKILL GEM (LEVEL 3)", have: "UNCUT SKILL GEM (LEVEL 4)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-4-for-3", want: "UNCUT SKILL GEM (LEVEL 4)", have: "UNCUT SKILL GEM (LEVEL 3)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-1-for-2-b", want: "UNCUT SKILL GEM (LEVEL 1)", have: "UNCUT SKILL GEM (LEVEL 2)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-2-for-1", want: "UNCUT SKILL GEM (LEVEL 2)", have: "UNCUT SKILL GEM (LEVEL 1)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-5-for-6", want: "UNCUT SKILL GEM (LEVEL 5)", have: "UNCUT SKILL GEM (LEVEL 6)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-6-for-5", want: "UNCUT SKILL GEM (LEVEL 6)", have: "UNCUT SKILL GEM (LEVEL 5)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-7-for-8", want: "UNCUT SKILL GEM (LEVEL 7)", have: "UNCUT SKILL GEM (LEVEL 8)", market: ""
        , avail: [], comp: [["2:1", "2"]]},
    {file: "skill-gem-8-for-7", want: "UNCUT SKILL GEM (LEVEL 8)", have: "UNCUT SKILL GEM (LEVEL 7)", market: "1:2"
        , avail: [["1:2", "2"]], comp: []},
    {file: "skill-gem-9-for-10", want: "UNCUT SKILL GEM (LEVEL 9)", have: "UNCUT SKILL GEM (LEVEL 10)", market: "1:5"
        , avail: [["1:5", "1"]], comp: []},
    {file: "skill-gem-10-for-9", want: "UNCUT SKILL GEM (LEVEL 10)", have: "UNCUT SKILL GEM (LEVEL 9)", market: ""
        , avail: [], comp: [["5:1", "1"]]},
    {file: "skill-gem-11-for-12", want: "UNCUT SKILL GEM (LEVEL 11)", have: "UNCUT SKILL GEM (LEVEL 12)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-12-for-11", want: "UNCUT SKILL GEM (LEVEL 12)", have: "UNCUT SKILL GEM (LEVEL 11)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-13-for-14", want: "UNCUT SKILL GEM (LEVEL 13)", have: "UNCUT SKILL GEM (LEVEL 14)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-14-for-13", want: "UNCUT SKILL GEM (LEVEL 14)", have: "UNCUT SKILL GEM (LEVEL 13)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-15-for-16", want: "UNCUT SKILL GEM (LEVEL 15)", have: "UNCUT SKILL GEM (LEVEL 16)", market: "5:1"
        , avail: [["5:1", "10"]], comp: []},
    {file: "skill-gem-16-for-15", want: "UNCUT SKILL GEM (LEVEL 16)", have: "UNCUT SKILL GEM (LEVEL 15)", market: ""
        , avail: [], comp: [["1:5", "10"]]},
    {file: "skill-gem-17-for-18", want: "UNCUT SKILL GEM (LEVEL 17)", have: "UNCUT SKILL GEM (LEVEL 18)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-18-for-17", want: "UNCUT SKILL GEM (LEVEL 18)", have: "UNCUT SKILL GEM (LEVEL 17)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-20-for-19", want: "UNCUT SKILL GEM (LEVEL 20)", have: "UNCUT SKILL GEM (LEVEL 19)", market: ""
        , avail: [], comp: []},
    {file: "skill-gem-19-for-20", want: "UNCUT SKILL GEM (LEVEL 19)", have: "UNCUT SKILL GEM (LEVEL 20)", market: ""
        , avail: [], comp: []},
    ; Bear and Boar Idol (29 December): one letter apart, the same picture; No Stock and No Competing Trades.
    {file: "bear-idol-for-boar-idol-no-stock", want: "BEAR IDOL", have: "BOAR IDOL", market: "", avail: [], comp: []},
    {file: "boar-idol-for-bear-idol-no-stock", want: "BOAR IDOL", have: "BEAR IDOL", market: "", avail: [], comp: []}
]

ScreenReaderGamepadTests := [["Item names, letter by letter, on all pictures", Test_Names],
    ["NameFromLetters asks for a level or a name one letter from another", Test_NameFromLetters],
    ["ReadName: Item Not Set is no item, neither learned nor asked about", Test_ItemNotSet],
    ["An empty Item Not Set slot never matches one icon alone, so ReadName goes on to its letters", Test_EmptySlotGroup],
    ["The tier badge: II on a Greater orb, III on a Perfect one, none on the base orb", Test_Badges],
    ["Icon grids saved to a file and loaded back: the same grids; another stamp or a damaged file is ignored", Test_IconGridFile],
    ["IconGroup's coarse step changes no group: the same as comparing every full grid, in both layouts", Test_CoarseSameGroups]]
for screen in Screens
    ScreenReaderGamepadTests.Push([screen.file ": numbers and both lists", Test_Numbers.Bind(screen)])
for screen in Screens
    if (screen.want != "ITEM NOT SET" || screen.have != "ITEM NOT SET")
        ScreenReaderGamepadTests.Push([screen.file ": item pictures and names", Test_IconNames.Bind(screen)])

; ================================================================ tests

; Market Ratio, the amount and the gold, then each row of both lists: its ratio and stock, and after the last row, the
; empty rows that end the list (IsBlank), as ReadRows uses them.
Test_Numbers(screen) {
    frame := LoadScreen(screen.file)
    try {
        Expect(Numbers(frame, "market"), screen.market, "Market Ratio")
        ; Without a ratio, the game writes "No Stock" there ("Item Not Set" aside: no text); DoRead then stores both
        ; directions as no trades when both lists are empty.
        noStock := screen.market = "" && screen.want != "ITEM NOT SET" && screen.have != "ITEM NOT SET"
        Expect(LooksLike(frame, BoxAt("market"), NoStockPrint, 1), noStock, "Market Ratio says No Stock")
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
                if Covered(screen, side[1])
                    continue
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
    Expect(NameFromLetters({text: "UNCUT SKILL GEM (LEVEL 18)", average: 20, worst: 60}, "Selling", print, 1080), "Uncut Skill Gem (Level 18)"
        , "a level spelled exactly: named")
    Expect(Asked.Length, 2, "not asked")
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
                name := ReadName(frame, BoxAt(side[1]), IconBox(BoxAt(side[1]), IconOffsets["gamepad"], 1), side[2], 1080, &notSet)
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

; 20 tiered orbs and the base orbs of the controller pictures (BadgeMisreads).
Test_Badges() => Expect(BadgeMisreads(Screens, "gamepad"), "", "badges")

; With the real item list and icons (UseContent): each name is in its picture's group (IconGroup, with the tier badge),
; and NameFromLetters, given the letters read and that group, names it without asking, a level too when the letters
; spell the name exactly (a user decision: they read all 94 levels right). "Item Not Set" is left out: its empty slot
; looks like a dark icon.
Test_IconNames(screen) {
    UseContent()
    global Asked := []
    print := {name: "", width: 0, grid: ""}
    frame := LoadScreen(screen.file)
    try
        for side in [["want", screen.want, "Buying"], ["have", screen.have, "Selling"]] {
            if (side[2] = "ITEM NOT SET")
                continue
            icon := IconBox(BoxAt(side[1]), IconOffsets["gamepad"], 1)
            if Covered(screen, side[1]) {               ; a box over it, read as F6 does (ReadName)
                name := ReadName(frame, BoxAt(side[1]), icon, side[3], 1080, , &hidden)
                if (screen.HasOwnProp("hidden") && screen.hidden = side[1])
                    ExpectTrue(hidden && name = "" && !Asked.Length, side[1] ": the hidden picture reported, named " name)
                else                                    ; the picture still shows: right, or asked, never another item
                    ExpectTrue(!hidden && (name = "" || NameKey(name) = NameKey(side[2])), side[1] ": covered, read as " name)
                Asked := []
                continue
            }
            group := IconGroup(frame, icon)
            ExpectTrue(InGroup(side[2], group), side[1] ": " side[2] " among the picture's " group.Length " names")
            name := NameFromLetters(ReadLetters(frame, BoxAt(side[1]), 1), side[3], print, 1080, group.Length ? group : 0)
            Expect(NameKey(name), NameKey(side[2]), side[1] ": named")   ; levels too, when spelled exactly (a user decision)
            Expect(Asked.Length, 0, side[1] ": nothing asked")
            Asked := []
        }
    finally
        DllCall("DeleteObject", "ptr", frame)
}

; True if a box covers this side's icon or name in the picture (its blocked list).
Covered(screen, side) {
    if screen.HasOwnProp("blocked")
        for name in screen.blocked
            if (name = side)
                return true
    return false
}

; IconGrids keeps the grids in Content\Grids.bin between sessions: loaded back, they are the grids built, byte for
; byte, in the same order; a file made from other icons, items or grid code (another stamp), or cut short, is ignored.
Test_IconGridFile() {
    UseContent()
    built := BuildIconGrids(), path := A_Temp "\PoE2-CX-Optimizer-tests-Grids.bin", size := IconGridSize * IconGridSize * 3
    coarseSize := IconCoarseSize * IconCoarseSize * 3 * 2
    try {
        SaveIconGrids(path, "stamp", built)
        loaded := LoadIconGrids(path, "stamp")
        Expect(loaded.Length, built.Length, "as many grids")
        differ := 0
        for i, icon in built
            differ += loaded[i].name !== icon.name || DllCall("ntdll\RtlCompareMemory", "ptr", loaded[i].grid, "ptr", icon.grid, "uptr", size, "uptr") != size
                || DllCall("ntdll\RtlCompareMemory", "ptr", loaded[i].coarse, "ptr", icon.coarse, "uptr", coarseSize, "uptr") != coarseSize
        Expect(differ, 0, "grids that differ")
        Expect(LoadIconGrids(path, "another stamp").Length, 0, "another stamp: made again")
        data := FileRead(path, "RAW"), cut := FileOpen(path, "w")
        cut.RawWrite(data, data.Size - 1), cut.Close()
        Expect(LoadIconGrids(path, "stamp").Length, 0, "cut short: made again")
        Expect(LoadIconGrids(path "-missing", "stamp").Length, 0, "missing: made again")
        ExpectTrue(InStr(IconGridStamp(), IconGridVersion "|" IconGridSize "|" ItemIds.Count "|") = 1, "the stamp holds the grid code's version")
    } finally
        try FileDelete(path)
}

; IconGroup compares an icon's full grid only when its coarse grid can still be close (CoarseError, a lower bound of
; GridError). On every 10th picture of both layouts, both sides, the groups must be those of comparing every full grid,
; as IconGroup did before (92 ms a name against 42).
Test_CoarseSameGroups() {
    UseContent()
    differ := ""
    for layout in ["gamepad", "keyboard"]
        for i, screen in (layout = "gamepad" ? Screens : KeyScreens) {
            if Mod(i, 10)
                continue
            frame := layout = "gamepad" ? LoadScreen(screen.file) : LoadScreen(screen.file, KeyScreenFolder)
            try
                for side in ["want", "have"] {
                    box := IconBox(layout = "gamepad" ? BoxAt(side) : KeyBoxAt(side), IconOffsets[layout], 1)
                    if (Joined(IconGroup(frame, box)) !== Joined(FullGridGroup(frame, box)))
                        differ .= "`n            " screen.file " " side
                }
            finally
                DllCall("DeleteObject", "ptr", frame)
        }
    Expect(differ, "", "groups that differ")
}

; IconGroup without the coarse step: every icon's full grid.
FullGridGroup(frame, box) {
    DllCall("gdiplus\GdipCreateBitmapFromHBITMAP", "ptr", frame, "ptr", 0, "ptr*", &image := 0)
    grid := ImageGrid(image, box.x, box.y, box.w, box.h)
    DllCall("gdiplus\GdipDisposeImage", "ptr", image)
    scores := [], best := MaxIconError
    for icon in IconGrids() {
        err := GridError(grid, icon.grid, best + IconGroupGap)
        scores.Push({name: icon.name, err: err}), best := Min(best, err)
    }
    group := []
    if (best < MaxIconError)
        for score in scores
            if (score.err <= best + IconGroupGap)
                group.Push(score.name)
    return box.HasOwnProp("badge") ? TierFilter(group, BadgeStrokes(frame, box.badge, box.k)) : group
}

; ReadName takes a group of one as the answer before reading the letters, so an empty "Item Not Set" slot must never
; match a single icon: it would be named as that item. On the saved pictures it matches 18.
Test_EmptySlotGroup() {
    UseContent()
    for screen in [["not-set-for-divine", "want"], ["divine-for-not-set", "have"], ["not-set-for-not-set", "want"], ["not-set-for-not-set", "have"]] {
        frame := LoadScreen(screen[1])
        try
            ExpectTrue(IconGroup(frame, IconBox(BoxAt(screen[2]), IconOffsets["gamepad"], 1)).Length > 1, screen[1] " " screen[2] ": more than one icon")
        finally
            DllCall("DeleteObject", "ptr", frame)
    }
}
