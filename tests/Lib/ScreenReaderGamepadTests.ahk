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
    ; Bear and Boar Idol: one letter apart, the same picture; No Stock and No Competing Trades.
    {file: "bear-idol-for-boar-idol-no-stock", want: "BEAR IDOL", have: "BOAR IDOL", market: "", avail: [], comp: []},
    {file: "boar-idol-for-bear-idol-no-stock", want: "BOAR IDOL", have: "BEAR IDOL", market: "", avail: [], comp: []},
    ; Reliquary keys: No Stock and No Competing Trades.
    {file: "weathered-crisis-for-azmeri-key-no-stock", want: "WEATHERED CRISIS FRAGMENT", have: "AZMERI RELIQUARY KEY", market: "", avail: [], comp: []},
    {file: "azmeri-key-for-weathered-crisis-no-stock", want: "AZMERI RELIQUARY KEY", have: "WEATHERED CRISIS FRAGMENT", market: "", avail: [], comp: []},
    {file: "xesht-key-for-twilight-key-no-stock", want: "XESHT'S RELIQUARY KEY", have: "TWILIGHT RELIQUARY KEY", market: "", avail: [], comp: []},
    {file: "twilight-key-for-xesht-key-no-stock", want: "TWILIGHT RELIQUARY KEY", have: "XESHT'S RELIQUARY KEY", market: "", avail: [], comp: []},
    {file: "ritualistic-key-for-trialmaster-key-no-stock", want: "RITUALISTIC RELIQUARY KEY", have: "THE TRIALMASTER'S RELIQUARY KEY", market: "", avail: [], comp: []},
    {file: "trialmaster-key-for-ritualistic-key-no-stock", want: "THE TRIALMASTER'S RELIQUARY KEY", have: "RITUALISTIC RELIQUARY KEY", market: "", avail: [], comp: []},
    {file: "tangmazu-key-for-olroth-key-no-stock", want: "TANGMAZU'S RELIQUARY KEY", have: "OLROTH'S RELIQUARY KEY", market: "", avail: [], comp: []},
    {file: "olroth-key-for-tangmazu-key-no-stock", want: "OLROTH'S RELIQUARY KEY", have: "TANGMAZU'S RELIQUARY KEY", market: "", avail: [], comp: []},
    {file: "zarokh-darkness-for-arbiter-key-no-stock", want: "ZAROKH'S RELIQUARY KEY: AGAINST THE DARKNESS", have: "THE ARBITER'S RELIQUARY KEY", market: "", avail: [], comp: []},
    {file: "arbiter-key-for-zarokh-darkness-no-stock", want: "THE ARBITER'S RELIQUARY KEY", have: "ZAROKH'S RELIQUARY KEY: AGAINST THE DARKNESS", market: "", avail: [], comp: []},
    {file: "zarokh-blessed-bonds-for-sandstorm-no-stock", want: "ZAROKH'S RELIQUARY KEY: BLESSED BONDS", have: "ZAROKH'S RELIQUARY KEY: SANDSTORM VISAGE", market: "", avail: [], comp: []},
    {file: "zarokh-sandstorm-for-blessed-bonds-no-stock", want: "ZAROKH'S RELIQUARY KEY: SANDSTORM VISAGE", have: "ZAROKH'S RELIQUARY KEY: BLESSED BONDS", market: "", avail: [], comp: []},
    {file: "zarokh-sekhema-for-temporalis-no-stock", want: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE", have: "ZAROKH'S RELIQUARY KEY: TEMPORALIS", market: "", avail: [], comp: []},
    {file: "zarokh-temporalis-for-sekhema-no-stock", want: "ZAROKH'S RELIQUARY KEY: TEMPORALIS", have: "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE", market: "", avail: [], comp: []},
    ; 30 December: pairs of the same kind (runes, essences, liquids, omens, soul cores...), most of them with no trades
    {file: "greater-leadership-for-greater-tithing-no-stock", want: "GREATER RUNE OF LEADERSHIP", have: "GREATER RUNE OF TITHING", market: "", avail: [], comp: []},
    {file: "greater-tithing-for-greater-leadership-no-stock", want: "GREATER RUNE OF TITHING", have: "GREATER RUNE OF LEADERSHIP", market: "", avail: [], comp: []},
    {file: "greater-nobility-for-greater-alacrity", want: "GREATER RUNE OF NOBILITY", have: "GREATER RUNE OF ALACRITY", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "greater-alacrity-for-greater-nobility-no-stock", want: "GREATER RUNE OF ALACRITY", have: "GREATER RUNE OF NOBILITY", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "thane-myrk-summer-for-farrul-hunt-no-stock", want: "THANE MYRK'S RUNE OF SUMMER", have: "FARRUL'S RUNE OF THE HUNT", market: "", avail: [], comp: []},
    {file: "farrul-hunt-for-thane-myrk-summer-no-stock", want: "FARRUL'S RUNE OF THE HUNT", have: "THANE MYRK'S RUNE OF SUMMER", market: "", avail: [], comp: []},
    {file: "lady-hestra-winter-for-thane-leld-spring-no-stock", want: "LADY HESTRA'S RUNE OF WINTER", have: "THANE LELD'S RUNE OF SPRING", market: "", avail: [], comp: []},
    {file: "thane-leld-spring-for-lady-hestra-winter-no-stock", want: "THANE LELD'S RUNE OF SPRING", have: "LADY HESTRA'S RUNE OF WINTER", market: "", avail: [], comp: []},
    {file: "fenumus-agony-for-thane-girt-wildness-no-stock", want: "FENUMUS' RUNE OF AGONY", have: "THANE GIRT'S RUNE OF WILDNESS", market: "", avail: [], comp: []},
    {file: "thane-girt-wildness-for-fenumus-agony-no-stock", want: "THANE GIRT'S RUNE OF WILDNESS", have: "FENUMUS' RUNE OF AGONY", market: "", avail: [], comp: []},
    {file: "hedgewitch-assandra-wisdom-for-saqawal-sky-no-stock", want: "HEDGEWITCH ASSANDRA'S RUNE OF WISDOM", have: "SAQAWAL'S RUNE OF THE SKY", market: "", avail: [], comp: []},
    {file: "saqawal-sky-for-hedgewitch-assandra-wisdom-no-stock", want: "SAQAWAL'S RUNE OF THE SKY", have: "HEDGEWITCH ASSANDRA'S RUNE OF WISDOM", market: "", avail: [], comp: []},
    {file: "greatwolf-willpower-for-craiceann-recovery-no-stock", want: "THE GREATWOLF'S RUNE OF WILLPOWER", have: "CRAICEANN'S RUNE OF RECOVERY", market: "", avail: [], comp: []},
    {file: "craiceann-recovery-for-greatwolf-willpower-no-stock", want: "CRAICEANN'S RUNE OF RECOVERY", have: "THE GREATWOLF'S RUNE OF WILLPOWER", market: "", avail: [], comp: []},
    {file: "craiceann-warding-for-countess-seske-archery-no-stock", want: "CRAICEANN'S RUNE OF WARDING", have: "COUNTESS SESKE'S RUNE OF ARCHERY", market: "", avail: [], comp: []},
    {file: "countess-seske-archery-for-craiceann-warding-no-stock", want: "COUNTESS SESKE'S RUNE OF ARCHERY", have: "CRAICEANN'S RUNE OF WARDING", market: "", avail: [], comp: []},
    {file: "saqawal-erosion-for-countess-seske-archery-no-stock", want: "SAQAWAL'S RUNE OF EROSION", have: "COUNTESS SESKE'S RUNE OF ARCHERY", market: "", avail: [], comp: []},
    {file: "countess-seske-archery-for-saqawal-erosion-no-stock", want: "COUNTESS SESKE'S RUNE OF ARCHERY", have: "SAQAWAL'S RUNE OF EROSION", market: "", avail: [], comp: []},
    {file: "saqawal-memory-for-greatwolf-claws-no-stock", want: "SAQAWAL'S RUNE OF MEMORY", have: "THE GREATWOLF'S RUNE OF CLAWS", market: "", avail: [], comp: []},
    {file: "greatwolf-claws-for-saqawal-memory-no-stock", want: "THE GREATWOLF'S RUNE OF CLAWS", have: "SAQAWAL'S RUNE OF MEMORY", market: "", avail: [], comp: []},
    {file: "thane-grannell-mastery-for-courtesan-mannan-cruelty-no-stock", want: "THANE GRANNELL'S RUNE OF MASTERY", have: "COURTESAN MANNAN'S RUNE OF CRUELTY", market: "", avail: [], comp: []},
    {file: "courtesan-mannan-cruelty-for-thane-grannell-mastery-no-stock", want: "COURTESAN MANNAN'S RUNE OF CRUELTY", have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    {file: "thane-grannell-mastery-for-fenumus-spinning-no-stock", want: "THANE GRANNELL'S RUNE OF MASTERY", have: "FENUMUS' RUNE OF SPINNING", market: "", avail: [], comp: []},
    {file: "fenumus-spinning-for-thane-grannell-mastery-no-stock", want: "FENUMUS' RUNE OF SPINNING", have: "THANE GRANNELL'S RUNE OF MASTERY", market: "", avail: [], comp: []},
    {file: "fenumus-draining-for-farrul-grace-no-stock", want: "FENUMUS' RUNE OF DRAINING", have: "FARRUL'S RUNE OF GRACE", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "farrul-grace-for-fenumus-draining", want: "FARRUL'S RUNE OF GRACE", have: "FENUMUS' RUNE OF DRAINING", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "ancient-splinters-for-farrul-chase-no-stock", want: "ANCIENT RUNE OF SPLINTERS", have: "FARRUL'S RUNE OF THE CHASE", market: "", avail: [], comp: []},
    {file: "farrul-chase-for-ancient-splinters-no-stock", want: "FARRUL'S RUNE OF THE CHASE", have: "ANCIENT RUNE OF SPLINTERS", market: "", avail: [], comp: []},
    {file: "ancient-titan-for-ancient-dueling-no-stock", want: "ANCIENT RUNE OF THE TITAN", have: "ANCIENT RUNE OF DUELING", market: "", avail: [], comp: []},
    {file: "ancient-dueling-for-ancient-titan-no-stock", want: "ANCIENT RUNE OF DUELING", have: "ANCIENT RUNE OF THE TITAN", market: "", avail: [], comp: []},
    {file: "ancient-prowess-for-ancient-shattering-no-stock", want: "ANCIENT RUNE OF PROWESS", have: "ANCIENT RUNE OF SHATTERING", market: "", avail: [], comp: []},
    {file: "ancient-shattering-for-ancient-prowess-no-stock", want: "ANCIENT RUNE OF SHATTERING", have: "ANCIENT RUNE OF PROWESS", market: "", avail: [], comp: []},
    {file: "ancient-control-for-ancient-discovery-no-stock", want: "ANCIENT RUNE OF CONTROL", have: "ANCIENT RUNE OF DISCOVERY", market: "", avail: [], comp: []},
    {file: "ancient-discovery-for-ancient-control-no-stock", want: "ANCIENT RUNE OF DISCOVERY", have: "ANCIENT RUNE OF CONTROL", market: "", avail: [], comp: []},
    {file: "ancient-decay-for-ancient-witchcraft-no-stock", want: "ANCIENT RUNE OF DECAY", have: "ANCIENT RUNE OF WITCHCRAFT", market: "", avail: [], comp: []},
    {file: "ancient-witchcraft-for-ancient-decay-no-stock", want: "ANCIENT RUNE OF WITCHCRAFT", have: "ANCIENT RUNE OF DECAY", market: "", avail: [], comp: []},
    {file: "ancient-animosity-for-ancient-horde-no-stock", want: "ANCIENT RUNE OF ANIMOSITY", have: "ANCIENT RUNE OF THE HORDE", market: "", avail: [], comp: []},
    {file: "ancient-horde-for-ancient-animosity-no-stock", want: "ANCIENT RUNE OF THE HORDE", have: "ANCIENT RUNE OF ANIMOSITY", market: "", avail: [], comp: []},
    {file: "ancient-detonation-for-ancient-retaliation-no-stock", want: "ANCIENT RUNE OF DETONATION", have: "ANCIENT RUNE OF RETALIATION", market: "", avail: [], comp: []},
    {file: "ancient-retaliation-for-ancient-detonation-no-stock", want: "ANCIENT RUNE OF RETALIATION", have: "ANCIENT RUNE OF DETONATION", market: "", avail: [], comp: []},
    {file: "mind-for-body", want: "ESSENCE OF THE MIND", have: "ESSENCE OF THE BODY", market: "1:1", avail: [["1:1", "5"]], comp: []},
    {file: "body-for-mind-no-stock", want: "ESSENCE OF THE BODY", have: "ESSENCE OF THE MIND", market: "", avail: [], comp: [["1:1", "5"]]},
    {file: "enhancement-for-abrasion-no-stock", want: "ESSENCE OF ENHANCEMENT", have: "ESSENCE OF ABRASION", market: "", avail: [], comp: []},
    {file: "abrasion-for-enhancement-no-stock", want: "ESSENCE OF ABRASION", have: "ESSENCE OF ENHANCEMENT", market: "", avail: [], comp: []},
    {file: "flames-for-insulation-no-stock", want: "ESSENCE OF FLAMES", have: "ESSENCE OF INSULATION", market: "", avail: [], comp: []},
    {file: "insulation-for-flames-no-stock", want: "ESSENCE OF INSULATION", have: "ESSENCE OF FLAMES", market: "", avail: [], comp: []},
    {file: "ice-for-thawing", want: "ESSENCE OF ICE", have: "ESSENCE OF THAWING", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "thawing-for-ice-no-stock", want: "ESSENCE OF THAWING", have: "ESSENCE OF ICE", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "electricity-for-grounding", want: "ESSENCE OF ELECTRICITY", have: "ESSENCE OF GROUNDING", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "grounding-for-electricity-no-stock", want: "ESSENCE OF GROUNDING", have: "ESSENCE OF ELECTRICITY", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "ruin-for-command-no-stock", want: "ESSENCE OF RUIN", have: "ESSENCE OF COMMAND", market: "", avail: [], comp: []},
    {file: "command-for-ruin-no-stock", want: "ESSENCE OF COMMAND", have: "ESSENCE OF RUIN", market: "", avail: [], comp: []},
    {file: "battle-for-sorcery", want: "ESSENCE OF BATTLE", have: "ESSENCE OF SORCERY", market: "1:1", avail: [["1:1", "2"]], comp: []},
    {file: "sorcery-for-battle-no-stock", want: "ESSENCE OF SORCERY", have: "ESSENCE OF BATTLE", market: "", avail: [], comp: [["1:1", "2"]]},
    {file: "haste-for-alacrity-no-stock", want: "ESSENCE OF HASTE", have: "ESSENCE OF ALACRITY", market: "", avail: [], comp: []},
    {file: "alacrity-for-haste-no-stock", want: "ESSENCE OF ALACRITY", have: "ESSENCE OF HASTE", market: "", avail: [], comp: []},
    {file: "infinite-for-seeking-no-stock", want: "ESSENCE OF THE INFINITE", have: "ESSENCE OF SEEKING", market: "", avail: [], comp: []},
    {file: "seeking-for-infinite-no-stock", want: "ESSENCE OF SEEKING", have: "ESSENCE OF THE INFINITE", market: "", avail: [], comp: []},
    {file: "opulence-for-infinite-no-stock", want: "ESSENCE OF OPULENCE", have: "ESSENCE OF THE INFINITE", market: "", avail: [], comp: []},
    {file: "infinite-for-opulence-no-stock", want: "ESSENCE OF THE INFINITE", have: "ESSENCE OF OPULENCE", market: "", avail: [], comp: []},
    {file: "lesser-body-for-lesser-mind", want: "LESSER ESSENCE OF THE BODY", have: "LESSER ESSENCE OF THE MIND", market: "1:4", avail: [["1:4", "1"]], comp: []},
    {file: "lesser-mind-for-lesser-body-no-stock", want: "LESSER ESSENCE OF THE MIND", have: "LESSER ESSENCE OF THE BODY", market: "", avail: [], comp: [["4:1", "1"]]},
    {file: "lesser-enhancement-for-lesser-abrasion", want: "LESSER ESSENCE OF ENHANCEMENT", have: "LESSER ESSENCE OF ABRASION", market: "1:1", avail: [["1:1", "3"]], comp: []},
    {file: "lesser-abrasion-for-lesser-enhancement-no-stock", want: "LESSER ESSENCE OF ABRASION", have: "LESSER ESSENCE OF ENHANCEMENT", market: "", avail: [], comp: [["1:1", "3"]]},
    {file: "lesser-flames-for-lesser-insulation-no-stock", want: "LESSER ESSENCE OF FLAMES", have: "LESSER ESSENCE OF INSULATION", market: "", avail: [], comp: []},
    {file: "lesser-insulation-for-lesser-flames-no-stock", want: "LESSER ESSENCE OF INSULATION", have: "LESSER ESSENCE OF FLAMES", market: "", avail: [], comp: []},
    {file: "lesser-insulation-item-not-set", want: "LESSER ESSENCE OF INSULATION", have: "ITEM NOT SET", market: "", avail: [], comp: []},
    {file: "lesser-ice-for-lesser-thawing-no-stock", want: "LESSER ESSENCE OF ICE", have: "LESSER ESSENCE OF THAWING", market: "", avail: [], comp: []},
    {file: "lesser-thawing-for-lesser-ice-no-stock", want: "LESSER ESSENCE OF THAWING", have: "LESSER ESSENCE OF ICE", market: "", avail: [], comp: []},
    {file: "lesser-electricity-for-lesser-grounding", want: "LESSER ESSENCE OF ELECTRICITY", have: "LESSER ESSENCE OF GROUNDING", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "lesser-grounding-for-lesser-electricity-no-stock", want: "LESSER ESSENCE OF GROUNDING", have: "LESSER ESSENCE OF ELECTRICITY", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "lesser-command-for-lesser-ruin-no-stock", want: "LESSER ESSENCE OF COMMAND", have: "LESSER ESSENCE OF RUIN", market: "", avail: [], comp: []},
    {file: "lesser-ruin-for-lesser-command-no-stock", want: "LESSER ESSENCE OF RUIN", have: "LESSER ESSENCE OF COMMAND", market: "", avail: [], comp: []},
    {file: "lesser-battle-for-lesser-sorcery-no-stock", want: "LESSER ESSENCE OF BATTLE", have: "LESSER ESSENCE OF SORCERY", market: "", avail: [], comp: []},
    {file: "lesser-sorcery-for-lesser-battle-no-stock", want: "LESSER ESSENCE OF SORCERY", have: "LESSER ESSENCE OF BATTLE", market: "", avail: [], comp: []},
    {file: "lesser-haste-for-lesser-alacrity-no-stock", want: "LESSER ESSENCE OF HASTE", have: "LESSER ESSENCE OF ALACRITY", market: "", avail: [], comp: []},
    {file: "lesser-alacrity-for-lesser-haste-no-stock", want: "LESSER ESSENCE OF ALACRITY", have: "LESSER ESSENCE OF HASTE", market: "", avail: [], comp: []},
    {file: "lesser-infinite-for-lesser-seeking-no-stock", want: "LESSER ESSENCE OF THE INFINITE", have: "LESSER ESSENCE OF SEEKING", market: "", avail: [], comp: []},
    {file: "lesser-seeking-for-lesser-infinite-no-stock", want: "LESSER ESSENCE OF SEEKING", have: "LESSER ESSENCE OF THE INFINITE", market: "", avail: [], comp: []},
    {file: "lesser-opulence-for-lesser-infinite-no-stock", want: "LESSER ESSENCE OF OPULENCE", have: "LESSER ESSENCE OF THE INFINITE", market: "", avail: [], comp: []},
    {file: "lesser-infinite-for-lesser-opulence-no-stock", want: "LESSER ESSENCE OF THE INFINITE", have: "LESSER ESSENCE OF OPULENCE", market: "", avail: [], comp: []},
    {file: "mind-for-greater-body-no-stock", want: "ESSENCE OF THE MIND", have: "GREATER ESSENCE OF THE BODY", market: "", avail: [], comp: []},
    {file: "greater-mind-for-greater-body", want: "GREATER ESSENCE OF THE MIND", have: "GREATER ESSENCE OF THE BODY", market: "1:1", avail: [["1:1", "6"]], comp: []},
    {file: "greater-body-for-greater-mind-no-stock", want: "GREATER ESSENCE OF THE BODY", have: "GREATER ESSENCE OF THE MIND", market: "", avail: [], comp: [["1:1", "6"]]},
    {file: "greater-enhancement-for-greater-infinite-no-stock", want: "GREATER ESSENCE OF ENHANCEMENT", have: "GREATER ESSENCE OF THE INFINITE", market: "", avail: [], comp: []},
    {file: "greater-infinite-for-greater-enhancement-no-stock", want: "GREATER ESSENCE OF THE INFINITE", have: "GREATER ESSENCE OF ENHANCEMENT", market: "", avail: [], comp: []},
    {file: "greater-flames-for-greater-insulation-no-stock", want: "GREATER ESSENCE OF FLAMES", have: "GREATER ESSENCE OF INSULATION", market: "", avail: [], comp: []},
    {file: "greater-insulation-for-greater-flames-no-stock", want: "GREATER ESSENCE OF INSULATION", have: "GREATER ESSENCE OF FLAMES", market: "", avail: [], comp: []},
    {file: "greater-ice-for-greater-thawing-no-stock", want: "GREATER ESSENCE OF ICE", have: "GREATER ESSENCE OF THAWING", market: "", avail: [], comp: []},
    {file: "greater-thawing-for-greater-ice-no-stock", want: "GREATER ESSENCE OF THAWING", have: "GREATER ESSENCE OF ICE", market: "", avail: [], comp: []},
    {file: "greater-electricity-for-greater-grounding-no-stock", want: "GREATER ESSENCE OF ELECTRICITY", have: "GREATER ESSENCE OF GROUNDING", market: "", avail: [], comp: []},
    {file: "greater-grounding-for-greater-electricity-no-stock", want: "GREATER ESSENCE OF GROUNDING", have: "GREATER ESSENCE OF ELECTRICITY", market: "", avail: [], comp: []},
    {file: "greater-abrasion-for-greater-battle-no-stock", want: "GREATER ESSENCE OF ABRASION", have: "GREATER ESSENCE OF BATTLE", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "greater-battle-for-greater-abrasion", want: "GREATER ESSENCE OF BATTLE", have: "GREATER ESSENCE OF ABRASION", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "greater-sorcery-for-greater-ruin-no-stock", want: "GREATER ESSENCE OF SORCERY", have: "GREATER ESSENCE OF RUIN", market: "", avail: [], comp: []},
    {file: "greater-ruin-for-greater-sorcery-no-stock", want: "GREATER ESSENCE OF RUIN", have: "GREATER ESSENCE OF SORCERY", market: "", avail: [], comp: []},
    {file: "greater-command-for-greater-haste-no-stock", want: "GREATER ESSENCE OF COMMAND", have: "GREATER ESSENCE OF HASTE", market: "", avail: [], comp: []},
    {file: "greater-haste-for-greater-command-no-stock", want: "GREATER ESSENCE OF HASTE", have: "GREATER ESSENCE OF COMMAND", market: "", avail: [], comp: []},
    {file: "greater-alacrity-for-greater-seeking-no-stock", want: "GREATER ESSENCE OF ALACRITY", have: "GREATER ESSENCE OF SEEKING", market: "", avail: [], comp: []},
    {file: "greater-seeking-for-greater-alacrity-no-stock", want: "GREATER ESSENCE OF SEEKING", have: "GREATER ESSENCE OF ALACRITY", market: "", avail: [], comp: []},
    {file: "greater-opulence-for-greater-alacrity-no-stock", want: "GREATER ESSENCE OF OPULENCE", have: "GREATER ESSENCE OF ALACRITY", market: "", avail: [], comp: []},
    {file: "greater-alacrity-for-greater-opulence-no-stock", want: "GREATER ESSENCE OF ALACRITY", have: "GREATER ESSENCE OF OPULENCE", market: "", avail: [], comp: []},
    {file: "perfect-body-for-perfect-mind-no-stock", want: "PERFECT ESSENCE OF THE BODY", have: "PERFECT ESSENCE OF THE MIND", market: "", avail: [], comp: []},
    {file: "perfect-mind-for-perfect-body-no-stock", want: "PERFECT ESSENCE OF THE MIND", have: "PERFECT ESSENCE OF THE BODY", market: "", avail: [], comp: []},
    {file: "perfect-enhancement-for-perfect-abrasion-no-stock", want: "PERFECT ESSENCE OF ENHANCEMENT", have: "PERFECT ESSENCE OF ABRASION", market: "", avail: [], comp: []},
    {file: "perfect-abrasion-for-perfect-enhancement-no-stock", want: "PERFECT ESSENCE OF ABRASION", have: "PERFECT ESSENCE OF ENHANCEMENT", market: "", avail: [], comp: []},
    {file: "perfect-insulation-for-perfect-flames-no-stock", want: "PERFECT ESSENCE OF INSULATION", have: "PERFECT ESSENCE OF FLAMES", market: "", avail: [], comp: []},
    {file: "perfect-flames-for-perfect-insulation-no-stock", want: "PERFECT ESSENCE OF FLAMES", have: "PERFECT ESSENCE OF INSULATION", market: "", avail: [], comp: []},
    {file: "perfect-ice-for-perfect-thawing-no-stock", want: "PERFECT ESSENCE OF ICE", have: "PERFECT ESSENCE OF THAWING", market: "", avail: [], comp: []},
    {file: "perfect-thawing-for-perfect-ice-no-stock", want: "PERFECT ESSENCE OF THAWING", have: "PERFECT ESSENCE OF ICE", market: "", avail: [], comp: []},
    {file: "perfect-electricity-for-perfect-grounding-no-stock", want: "PERFECT ESSENCE OF ELECTRICITY", have: "PERFECT ESSENCE OF GROUNDING", market: "", avail: [], comp: []},
    {file: "perfect-grounding-for-perfect-electricity-no-stock", want: "PERFECT ESSENCE OF GROUNDING", have: "PERFECT ESSENCE OF ELECTRICITY", market: "", avail: [], comp: []},
    {file: "perfect-ruin-for-perfect-command-no-stock", want: "PERFECT ESSENCE OF RUIN", have: "PERFECT ESSENCE OF COMMAND", market: "", avail: [], comp: []},
    {file: "perfect-command-for-perfect-ruin-no-stock", want: "PERFECT ESSENCE OF COMMAND", have: "PERFECT ESSENCE OF RUIN", market: "", avail: [], comp: []},
    {file: "perfect-battle-for-perfect-sorcery-no-stock", want: "PERFECT ESSENCE OF BATTLE", have: "PERFECT ESSENCE OF SORCERY", market: "", avail: [], comp: [["1:1", "7"]]},
    {file: "perfect-sorcery-for-perfect-battle", want: "PERFECT ESSENCE OF SORCERY", have: "PERFECT ESSENCE OF BATTLE", market: "1:1", avail: [["1:1", "7"]], comp: []},
    {file: "perfect-haste-for-perfect-alacrity-no-stock", want: "PERFECT ESSENCE OF HASTE", have: "PERFECT ESSENCE OF ALACRITY", market: "", avail: [], comp: []},
    {file: "perfect-alacrity-for-perfect-haste-no-stock", want: "PERFECT ESSENCE OF ALACRITY", have: "PERFECT ESSENCE OF HASTE", market: "", avail: [], comp: []},
    {file: "perfect-infinite-for-perfect-seeking-no-stock", want: "PERFECT ESSENCE OF THE INFINITE", have: "PERFECT ESSENCE OF SEEKING", market: "", avail: [], comp: []},
    {file: "perfect-seeking-for-perfect-infinite-no-stock", want: "PERFECT ESSENCE OF SEEKING", have: "PERFECT ESSENCE OF THE INFINITE", market: "", avail: [], comp: []},
    {file: "perfect-opulence-for-perfect-infinite-no-stock", want: "PERFECT ESSENCE OF OPULENCE", have: "PERFECT ESSENCE OF THE INFINITE", market: "", avail: [], comp: []},
    {file: "perfect-infinite-for-perfect-opulence-no-stock", want: "PERFECT ESSENCE OF THE INFINITE", have: "PERFECT ESSENCE OF OPULENCE", market: "", avail: [], comp: []},
    {file: "hysteria-for-delirium-no-stock", want: "ESSENCE OF HYSTERIA", have: "ESSENCE OF DELIRIUM", market: "", avail: [], comp: []},
    {file: "delirium-for-hysteria-no-stock", want: "ESSENCE OF DELIRIUM", have: "ESSENCE OF HYSTERIA", market: "", avail: [], comp: []},
    {file: "horror-for-insanity-no-stock", want: "ESSENCE OF HORROR", have: "ESSENCE OF INSANITY", market: "", avail: [], comp: []},
    {file: "insanity-for-horror-no-stock", want: "ESSENCE OF INSANITY", have: "ESSENCE OF HORROR", market: "", avail: [], comp: []},
    {file: "breach-for-abyss-no-stock", want: "ESSENCE OF THE BREACH", have: "ESSENCE OF THE ABYSS", market: "", avail: [], comp: []},
    {file: "abyss-for-breach-no-stock", want: "ESSENCE OF THE ABYSS", have: "ESSENCE OF THE BREACH", market: "", avail: [], comp: []},
    {file: "sanguar-for-bloodbound-no-stock", want: "ESSENCE OF THE SANGUAR", have: "BLOODBOUND ESSENCE", market: "", avail: [], comp: []},
    {file: "bloodbound-for-sanguar-no-stock", want: "BLOODBOUND ESSENCE", have: "ESSENCE OF THE SANGUAR", market: "", avail: [], comp: []},
    {file: "simulacrum-splinter-for-simulacrum-b", want: "SIMULACRUM SPLINTER", have: "SIMULACRUM", market: "30:1", avail: [["30:1", "60"], ["13:1", "13"], ["1:5", "1"]], comp: []},
    {file: "simulacrum-for-simulacrum-splinter-no-stock", want: "SIMULACRUM", have: "SIMULACRUM SPLINTER", market: "", avail: [], comp: [["1:30", "60"], ["1:13", "13"], ["5:1", "1"]]},
    {file: "raven-reflection-for-raven-touched-shard-no-stock", want: "RAVEN'S REFLECTION", have: "RAVEN-TOUCHED SHARD", market: "", avail: [], comp: []},
    {file: "raven-touched-shard-for-raven-reflection-no-stock", want: "RAVEN-TOUCHED SHARD", have: "RAVEN'S REFLECTION", market: "", avail: [], comp: []},
    {file: "diluted-ire-for-diluted-guilt", want: "DILUTED LIQUID IRE", have: "DILUTED LIQUID GUILT", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "diluted-guilt-for-diluted-ire-no-stock", want: "DILUTED LIQUID GUILT", have: "DILUTED LIQUID IRE", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "diluted-greed-for-paranoia-no-stock", want: "DILUTED LIQUID GREED", have: "LIQUID PARANOIA", market: "", avail: [], comp: []},
    {file: "paranoia-for-diluted-greed-no-stock", want: "LIQUID PARANOIA", have: "DILUTED LIQUID GREED", market: "", avail: [], comp: []},
    {file: "envy-for-disgust-no-stock", want: "LIQUID ENVY", have: "LIQUID DISGUST", market: "", avail: [], comp: []},
    {file: "disgust-for-envy-no-stock", want: "LIQUID DISGUST", have: "LIQUID ENVY", market: "", avail: [], comp: []},
    {file: "despair-for-concentrated-fear", want: "LIQUID DESPAIR", have: "CONCENTRATED LIQUID FEAR", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "concentrated-fear-for-despair-no-stock", want: "CONCENTRATED LIQUID FEAR", have: "LIQUID DESPAIR", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "concentrated-suffering-for-concentrated-isolation-no-stock", want: "CONCENTRATED LIQUID SUFFERING", have: "CONCENTRATED LIQUID ISOLATION", market: "", avail: [], comp: []},
    {file: "concentrated-isolation-for-concentrated-suffering-no-stock", want: "CONCENTRATED LIQUID ISOLATION", have: "CONCENTRATED LIQUID SUFFERING", market: "", avail: [], comp: []},
    {file: "ancient-diluted-ire-for-ancient-diluted-guilt-no-stock", want: "ANCIENT DILUTED LIQUID IRE", have: "ANCIENT DILUTED LIQUID GUILT", market: "", avail: [], comp: []},
    {file: "ancient-diluted-guilt-for-ancient-diluted-ire-no-stock", want: "ANCIENT DILUTED LIQUID GUILT", have: "ANCIENT DILUTED LIQUID IRE", market: "", avail: [], comp: []},
    {file: "ancient-diluted-greed-for-ancient-paranoia-no-stock", want: "ANCIENT DILUTED LIQUID GREED", have: "ANCIENT LIQUID PARANOIA", market: "", avail: [], comp: []},
    {file: "ancient-paranoia-for-ancient-diluted-greed-no-stock", want: "ANCIENT LIQUID PARANOIA", have: "ANCIENT DILUTED LIQUID GREED", market: "", avail: [], comp: []},
    {file: "ancient-envy-for-ancient-disgust-no-stock", want: "ANCIENT LIQUID ENVY", have: "ANCIENT LIQUID DISGUST", market: "", avail: [], comp: []},
    {file: "ancient-disgust-for-ancient-envy-no-stock", want: "ANCIENT LIQUID DISGUST", have: "ANCIENT LIQUID ENVY", market: "", avail: [], comp: []},
    {file: "ancient-despair-for-ancient-concentrated-fear-no-stock", want: "ANCIENT LIQUID DESPAIR", have: "ANCIENT CONCENTRATED LIQUID FEAR", market: "", avail: [], comp: []},
    {file: "ancient-concentrated-fear-for-ancient-despair-no-stock", want: "ANCIENT CONCENTRATED LIQUID FEAR", have: "ANCIENT LIQUID DESPAIR", market: "", avail: [], comp: []},
    {file: "ancient-concentrated-suffering-for-ancient-concentrated-isolation-no-stock", want: "ANCIENT CONCENTRATED LIQUID SUFFERING", have: "ANCIENT CONCENTRATED LIQUID ISOLATION", market: "", avail: [], comp: []},
    {file: "ancient-concentrated-isolation-for-ancient-concentrated-suffering-no-stock", want: "ANCIENT CONCENTRATED LIQUID ISOLATION", have: "ANCIENT CONCENTRATED LIQUID SUFFERING", market: "", avail: [], comp: []},
    {file: "potent-melancholy-for-potent-ferocity-no-stock", want: "POTENT LIQUID MELANCHOLY", have: "POTENT LIQUID FEROCITY", market: "", avail: [], comp: []},
    {file: "potent-ferocity-for-potent-melancholy-no-stock", want: "POTENT LIQUID FEROCITY", have: "POTENT LIQUID MELANCHOLY", market: "", avail: [], comp: []},
    {file: "potent-contempt-for-ancient-potent-melancholy-no-stock", want: "POTENT LIQUID CONTEMPT", have: "ANCIENT POTENT LIQUID MELANCHOLY", market: "", avail: [], comp: []},
    {file: "ancient-potent-melancholy-for-potent-contempt-no-stock", want: "ANCIENT POTENT LIQUID MELANCHOLY", have: "POTENT LIQUID CONTEMPT", market: "", avail: [], comp: []},
    {file: "ancient-potent-ferocity-for-ancient-potent-contempt-no-stock", want: "ANCIENT POTENT LIQUID FEROCITY", have: "ANCIENT POTENT LIQUID CONTEMPT", market: "", avail: [], comp: []},
    {file: "ancient-potent-contempt-for-ancient-potent-ferocity-no-stock", want: "ANCIENT POTENT LIQUID CONTEMPT", have: "ANCIENT POTENT LIQUID FEROCITY", market: "", avail: [], comp: []},
    {file: "sacred-bloom-for-divine-no-stock", want: "SACRED BLOOM", have: "DIVINE ORB", market: "", avail: [], comp: [["1:7", "7"], ["1:6", "6"], ["1:4", "4"], ["1:3", "3"], ["1:1", "8"]]},
    {file: "divine-for-sacred-bloom", want: "DIVINE ORB", have: "SACRED BLOOM", market: "7:1", avail: [["7:1", "7"], ["6:1", "6"], ["4:1", "4"], ["3:1", "3"], ["1:1", "8"]], comp: []},
    {file: "head-king-for-an-audience-with-no-stock", want: "HEAD OF THE KING", have: "AN AUDIENCE WITH THE KING", market: "", avail: [], comp: [["1:1.25", "5"], ["1:1", "32"]]},
    {file: "an-audience-with-for-head-king", want: "AN AUDIENCE WITH THE KING", have: "HEAD OF THE KING", market: "1.25:1", avail: [["1.25:1", "5"], ["1:1", "32"]], comp: []},
    {file: "answered-prayers-for-hunt-no-stock", want: "OMEN OF ANSWERED PRAYERS", have: "OMEN OF THE HUNT", market: "", avail: [], comp: []},
    {file: "hunt-for-answered-prayers-no-stock", want: "OMEN OF THE HUNT", have: "OMEN OF ANSWERED PRAYERS", market: "", avail: [], comp: []},
    {file: "reinforcements-for-secret-compartments-no-stock", want: "OMEN OF REINFORCEMENTS", have: "OMEN OF SECRET COMPARTMENTS", market: "", avail: [], comp: []},
    {file: "secret-compartments-for-reinforcements-no-stock", want: "OMEN OF SECRET COMPARTMENTS", have: "OMEN OF REINFORCEMENTS", market: "", avail: [], comp: []},
    {file: "refreshment-for-resurgence", want: "OMEN OF REFRESHMENT", have: "OMEN OF RESURGENCE", market: "10:1", avail: [["10:1", "10"]], comp: []},
    {file: "resurgence-for-refreshment-no-stock", want: "OMEN OF RESURGENCE", have: "OMEN OF REFRESHMENT", market: "", avail: [], comp: [["1:10", "10"]]},
    {file: "amelioration-for-sinistral-exaltation-no-stock", want: "OMEN OF AMELIORATION", have: "OMEN OF SINISTRAL EXALTATION", market: "", avail: [], comp: []},
    {file: "sinistral-exaltation-for-amelioration-no-stock", want: "OMEN OF SINISTRAL EXALTATION", have: "OMEN OF AMELIORATION", market: "", avail: [], comp: []},
    {file: "dextral-exaltation-for-catalysing-exaltation-no-stock", want: "OMEN OF DEXTRAL EXALTATION", have: "OMEN OF CATALYSING EXALTATION", market: "", avail: [], comp: []},
    {file: "catalysing-exaltation-for-dextral-exaltation-no-stock", want: "OMEN OF CATALYSING EXALTATION", have: "OMEN OF DEXTRAL EXALTATION", market: "", avail: [], comp: []},
    {file: "whittling-for-sinistral-erasure-no-stock", want: "OMEN OF WHITTLING", have: "OMEN OF SINISTRAL ERASURE", market: "", avail: [], comp: []},
    {file: "sinistral-erasure-for-whittling-no-stock", want: "OMEN OF SINISTRAL ERASURE", have: "OMEN OF WHITTLING", market: "", avail: [], comp: []},
    {file: "dextral-erasure-for-chaotic-rarity-no-stock", want: "OMEN OF DEXTRAL ERASURE", have: "OMEN OF CHAOTIC RARITY", market: "", avail: [], comp: []},
    {file: "chaotic-rarity-for-dextral-erasure-no-stock", want: "OMEN OF CHAOTIC RARITY", have: "OMEN OF DEXTRAL ERASURE", market: "", avail: [], comp: []},
    {file: "chaotic-quantity-for-chaotic-monsters-no-stock", want: "OMEN OF CHAOTIC QUANTITY", have: "OMEN OF CHAOTIC MONSTERS", market: "", avail: [], comp: []},
    {file: "chaotic-monsters-for-chaotic-quantity-no-stock", want: "OMEN OF CHAOTIC MONSTERS", have: "OMEN OF CHAOTIC QUANTITY", market: "", avail: [], comp: []},
    {file: "chaotic-effectiveness-for-sinistral-annulment-no-stock", want: "OMEN OF CHAOTIC EFFECTIVENESS", have: "OMEN OF SINISTRAL ANNULMENT", market: "", avail: [], comp: []},
    {file: "sinistral-annulment-for-chaotic-effectiveness-no-stock", want: "OMEN OF SINISTRAL ANNULMENT", have: "OMEN OF CHAOTIC EFFECTIVENESS", market: "", avail: [], comp: []},
    {file: "dextral-annulment-for-chance-no-stock", want: "OMEN OF DEXTRAL ANNULMENT", have: "OMEN OF CHANCE", market: "", avail: [], comp: []},
    {file: "chance-for-dextral-annulment-no-stock", want: "OMEN OF CHANCE", have: "OMEN OF DEXTRAL ANNULMENT", market: "", avail: [], comp: []},
    {file: "ancients-for-dextral-crystallisation-no-stock", want: "OMEN OF THE ANCIENTS", have: "OMEN OF DEXTRAL CRYSTALLISATION", market: "", avail: [], comp: []},
    {file: "dextral-crystallisation-for-ancients-no-stock", want: "OMEN OF DEXTRAL CRYSTALLISATION", have: "OMEN OF THE ANCIENTS", market: "", avail: [], comp: []},
    {file: "sinistral-crystallisation-for-greater-exaltation-no-stock", want: "OMEN OF SINISTRAL CRYSTALLISATION", have: "OMEN OF GREATER EXALTATION", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "greater-exaltation-for-sinistral-crystallisation", want: "OMEN OF GREATER EXALTATION", have: "OMEN OF SINISTRAL CRYSTALLISATION", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "blessed-for-sanctification-no-stock", want: "OMEN OF THE BLESSED", have: "OMEN OF SANCTIFICATION", market: "", avail: [], comp: []},
    {file: "sanctification-for-blessed-no-stock", want: "OMEN OF SANCTIFICATION", have: "OMEN OF THE BLESSED", market: "", avail: [], comp: []},
    {file: "gambling-for-bartering-no-stock", want: "OMEN OF GAMBLING", have: "OMEN OF BARTERING", market: "", avail: [], comp: []},
    {file: "bartering-for-gambling-no-stock", want: "OMEN OF BARTERING", have: "OMEN OF GAMBLING", market: "", avail: [], comp: []},
    {file: "ancient-extraction-for-ancient-blades-no-stock", want: "ANCIENT RUNE OF EXTRACTION", have: "ANCIENT RUNE OF BLADES", market: "", avail: [], comp: []},
    {file: "ancient-blades-for-ancient-extraction-no-stock", want: "ANCIENT RUNE OF BLADES", have: "ANCIENT RUNE OF EXTRACTION", market: "", avail: [], comp: []},
    {file: "ancient-mechanism-for-ancient-extraction-no-stock", want: "ANCIENT RUNE OF MECHANISM", have: "ANCIENT RUNE OF EXTRACTION", market: "", avail: [], comp: []},
    {file: "ancient-extraction-for-ancient-mechanism-no-stock", want: "ANCIENT RUNE OF EXTRACTION", have: "ANCIENT RUNE OF MECHANISM", market: "", avail: [], comp: []},
    {file: "warding-reinforcement-for-warding-protection-no-stock", want: "WARDING RUNE OF REINFORCEMENT", have: "WARDING RUNE OF PROTECTION", market: "", avail: [], comp: []},
    {file: "warding-protection-for-warding-reinforcement-no-stock", want: "WARDING RUNE OF PROTECTION", have: "WARDING RUNE OF REINFORCEMENT", market: "", avail: [], comp: []},
    {file: "warding-disintegration-for-warding-desperation-no-stock", want: "WARDING RUNE OF DISINTEGRATION", have: "WARDING RUNE OF DESPERATION", market: "", avail: [], comp: []},
    {file: "warding-desperation-for-warding-disintegration-no-stock", want: "WARDING RUNE OF DESPERATION", have: "WARDING RUNE OF DISINTEGRATION", market: "", avail: [], comp: []},
    {file: "warding-symbiosis-for-warding-courage-no-stock", want: "WARDING RUNE OF SYMBIOSIS", have: "WARDING RUNE OF COURAGE", market: "", avail: [], comp: []},
    {file: "warding-courage-for-warding-symbiosis-no-stock", want: "WARDING RUNE OF COURAGE", have: "WARDING RUNE OF SYMBIOSIS", market: "", avail: [], comp: []},
    {file: "warding-stability-for-warding-glancing-no-stock", want: "WARDING RUNE OF STABILITY", have: "WARDING RUNE OF GLANCING", market: "", avail: [], comp: []},
    {file: "warding-glancing-for-warding-stability-no-stock", want: "WARDING RUNE OF GLANCING", have: "WARDING RUNE OF STABILITY", market: "", avail: [], comp: []},
    {file: "warding-heart-for-warding-nourishment-no-stock", want: "WARDING RUNE OF HEART", have: "WARDING RUNE OF NOURISHMENT", market: "", avail: [], comp: []},
    {file: "warding-nourishment-for-warding-heart-no-stock", want: "WARDING RUNE OF NOURISHMENT", have: "WARDING RUNE OF HEART", market: "", avail: [], comp: []},
    {file: "warding-annihilation-for-warding-armature-no-stock", want: "WARDING RUNE OF ANNIHILATION", have: "WARDING RUNE OF ARMATURE", market: "", avail: [], comp: []},
    {file: "warding-armature-for-warding-annihilation-no-stock", want: "WARDING RUNE OF ARMATURE", have: "WARDING RUNE OF ANNIHILATION", market: "", avail: [], comp: []},
    {file: "warding-obsession-for-warding-equinox-no-stock", want: "WARDING RUNE OF OBSESSION", have: "WARDING RUNE OF EQUINOX", market: "", avail: [], comp: []},
    {file: "warding-equinox-for-warding-obsession-no-stock", want: "WARDING RUNE OF EQUINOX", have: "WARDING RUNE OF OBSESSION", market: "", avail: [], comp: []},
    {file: "warding-salvaging-for-warding-bodyguards-no-stock", want: "WARDING RUNE OF SALVAGING", have: "WARDING RUNE OF BODYGUARDS", market: "", avail: [], comp: []},
    {file: "warding-bodyguards-for-warding-salvaging-no-stock", want: "WARDING RUNE OF BODYGUARDS", have: "WARDING RUNE OF SALVAGING", market: "", avail: [], comp: []},
    {file: "warding-hollowing-for-serle-triumph-no-stock", want: "WARDING RUNE OF HOLLOWING", have: "SERLE'S TRIUMPH", market: "", avail: [], comp: []},
    {file: "serle-triumph-for-warding-hollowing-no-stock", want: "SERLE'S TRIUMPH", have: "WARDING RUNE OF HOLLOWING", market: "", avail: [], comp: []},
    {file: "cadigan-epiphany-for-astrid-creativity-no-stock", want: "CADIGAN'S EPIPHANY", have: "ASTRID'S CREATIVITY", market: "", avail: [], comp: []},
    {file: "astrid-creativity-for-cadigan-epiphany-no-stock", want: "ASTRID'S CREATIVITY", have: "CADIGAN'S EPIPHANY", market: "", avail: [], comp: []},
    {file: "emergent-vigour-for-emergent-possibility-no-stock", want: "EMERGENT VIGOUR", have: "EMERGENT POSSIBILITY", market: "", avail: [], comp: []},
    {file: "emergent-possibility-for-emergent-vigour-no-stock", want: "EMERGENT POSSIBILITY", have: "EMERGENT VIGOUR", market: "", avail: [], comp: []},
    {file: "emergent-protection-for-emergent-instinct-no-stock", want: "EMERGENT PROTECTION", have: "EMERGENT INSTINCT", market: "", avail: [], comp: []},
    {file: "emergent-instinct-for-emergent-protection-no-stock", want: "EMERGENT INSTINCT", have: "EMERGENT PROTECTION", market: "", avail: [], comp: []},
    {file: "uhtred-sidereus-for-kolr-hunt-no-stock", want: "UHTRED'S SIDEREUS", have: "KOLR'S HUNT", market: "", avail: [], comp: []},
    {file: "kolr-hunt-for-uhtred-sidereus-no-stock", want: "KOLR'S HUNT", have: "UHTRED'S SIDEREUS", market: "", avail: [], comp: []},
    {file: "vorana-carnage-for-thrud-might-no-stock", want: "VORANA'S CARNAGE", have: "THRUD'S MIGHT", market: "", avail: [], comp: []},
    {file: "thrud-might-for-vorana-carnage-no-stock", want: "THRUD'S MIGHT", have: "VORANA'S CARNAGE", market: "", avail: [], comp: []},
    {file: "medved-tending-for-katla-gloom-no-stock", want: "MEDVED'S TENDING", have: "KATLA'S GLOOM", market: "", avail: [], comp: []},
    {file: "katla-gloom-for-medved-tending-no-stock", want: "KATLA'S GLOOM", have: "MEDVED'S TENDING", market: "", avail: [], comp: []},
    {file: "aldur-legacy-for-passion-aldur-no-stock", want: "ALDUR'S LEGACY", have: "PASSION OF ALDUR", market: "", avail: [], comp: []},
    {file: "passion-aldur-for-aldur-legacy-no-stock", want: "PASSION OF ALDUR", have: "ALDUR'S LEGACY", market: "", avail: [], comp: []},
    {file: "breath-aldur-for-ire-aldur-no-stock", want: "BREATH OF ALDUR", have: "IRE OF ALDUR", market: "", avail: [], comp: []},
    {file: "ire-aldur-for-breath-aldur-no-stock", want: "IRE OF ALDUR", have: "BREATH OF ALDUR", market: "", avail: [], comp: []},
    {file: "betrayal-aldur-for-breath-aldur-no-stock", want: "BETRAYAL OF ALDUR", have: "BREATH OF ALDUR", market: "", avail: [], comp: []},
    {file: "breath-aldur-for-betrayal-aldur-no-stock", want: "BREATH OF ALDUR", have: "BETRAYAL OF ALDUR", market: "", avail: [], comp: []},
    {file: "topotante-for-tacati", want: "SOUL CORE OF TOPOTANTE", have: "SOUL CORE OF TACATI", market: "1:1", avail: [["1:1", "12"], ["1:1.50", "2"]], comp: []},
    {file: "tacati-for-topotante-no-stock", want: "SOUL CORE OF TACATI", have: "SOUL CORE OF TOPOTANTE", market: "", avail: [], comp: [["1:1", "12"], ["1.50:1", "2"]]},
    {file: "opiloti-for-jiquani", want: "SOUL CORE OF OPILOTI", have: "SOUL CORE OF JIQUANI", market: "1:1", avail: [["1:1", "3"]], comp: []},
    {file: "jiquani-for-opiloti-no-stock", want: "SOUL CORE OF JIQUANI", have: "SOUL CORE OF OPILOTI", market: "", avail: [], comp: [["1:1", "3"]]},
    {file: "zalatl-for-citaqualotl-no-stock", want: "SOUL CORE OF ZALATL", have: "SOUL CORE OF CITAQUALOTL", market: "", avail: [], comp: [["1:1", "1"]]},
    {file: "citaqualotl-for-zalatl", want: "SOUL CORE OF CITAQUALOTL", have: "SOUL CORE OF ZALATL", market: "1:1", avail: [["1:1", "1"]], comp: []},
    {file: "puhuarte-for-tzamoto-no-stock", want: "SOUL CORE OF PUHUARTE", have: "SOUL CORE OF TZAMOTO", market: "", avail: [], comp: []},
    {file: "tzamoto-for-puhuarte-no-stock", want: "SOUL CORE OF TZAMOTO", have: "SOUL CORE OF PUHUARTE", market: "", avail: [], comp: []},
    {file: "xopec-for-quipolatl-no-stock", want: "SOUL CORE OF XOPEC", have: "SOUL CORE OF QUIPOLATL", market: "", avail: [], comp: []},
    {file: "quipolatl-for-xopec-no-stock", want: "SOUL CORE OF QUIPOLATL", have: "SOUL CORE OF XOPEC", market: "", avail: [], comp: []},
    {file: "ticaba-for-atmohua-no-stock", want: "SOUL CORE OF TICABA", have: "SOUL CORE OF ATMOHUA", market: "", avail: [], comp: []},
    {file: "atmohua-for-ticaba-no-stock", want: "SOUL CORE OF ATMOHUA", have: "SOUL CORE OF TICABA", market: "", avail: [], comp: []},
    {file: "cholotl-for-zantipi-no-stock", want: "SOUL CORE OF CHOLOTL", have: "SOUL CORE OF ZANTIPI", market: "", avail: [], comp: []},
    {file: "zantipi-for-cholotl-no-stock", want: "SOUL CORE OF ZANTIPI", have: "SOUL CORE OF CHOLOTL", market: "", avail: [], comp: []},
    {file: "azcapa-for-vizoma-no-stock", want: "SOUL CORE OF AZCAPA", have: "SOUL CORE OF VIZOMA", market: "", avail: [], comp: []},
    {file: "vizoma-for-azcapa-no-stock", want: "SOUL CORE OF VIZOMA", have: "SOUL CORE OF AZCAPA", market: "", avail: [], comp: []},
    {file: "atmohua-retreat-for-hayoxi-heatproofing-no-stock", want: "ATMOHUA'S SOUL CORE OF RETREAT", have: "HAYOXI'S SOUL CORE OF HEATPROOFING", market: "", avail: [], comp: []},
    {file: "hayoxi-heatproofing-for-atmohua-retreat-no-stock", want: "HAYOXI'S SOUL CORE OF HEATPROOFING", have: "ATMOHUA'S SOUL CORE OF RETREAT", market: "", avail: [], comp: []},
    {file: "zalatl-insulation-for-topotante-dampening-no-stock", want: "ZALATL'S SOUL CORE OF INSULATION", have: "TOPOTANTE'S SOUL CORE OF DAMPENING", market: "", avail: [], comp: []},
    {file: "topotante-dampening-for-zalatl-insulation-no-stock", want: "TOPOTANTE'S SOUL CORE OF DAMPENING", have: "ZALATL'S SOUL CORE OF INSULATION", market: "", avail: [], comp: []},
    {file: "opiloti-assault-for-guatelitzi-endurance-no-stock", want: "OPILOTI'S SOUL CORE OF ASSAULT", have: "GUATELITZI'S SOUL CORE OF ENDURANCE", market: "", avail: [], comp: []},
    {file: "guatelitzi-endurance-for-opiloti-assault-no-stock", want: "GUATELITZI'S SOUL CORE OF ENDURANCE", have: "OPILOTI'S SOUL CORE OF ASSAULT", market: "", avail: [], comp: []},
    {file: "xopec-power-for-xipocado-dominion-no-stock", want: "XOPEC'S SOUL CORE OF POWER", have: "XIPOCADO'S SOUL CORE OF DOMINION", market: "", avail: [], comp: []},
    {file: "xipocado-dominion-for-xopec-power-no-stock", want: "XIPOCADO'S SOUL CORE OF DOMINION", have: "XOPEC'S SOUL CORE OF POWER", market: "", avail: [], comp: []},
    {file: "citaqualotl-foulness-for-cholotl-war-no-stock", want: "CITAQUALOTL'S SOUL CORE OF FOULNESS", have: "CHOLOTL'S SOUL CORE OF WAR", market: "", avail: [], comp: []},
    {file: "cholotl-war-for-citaqualotl-foulness-no-stock", want: "CHOLOTL'S SOUL CORE OF WAR", have: "CITAQUALOTL'S SOUL CORE OF FOULNESS", market: "", avail: [], comp: []},
    {file: "tacati-affliction-for-quipolatl-flow-no-stock", want: "TACATI'S SOUL CORE OF AFFLICTION", have: "QUIPOLATL'S SOUL CORE OF FLOW", market: "", avail: [], comp: []},
    {file: "quipolatl-flow-for-tacati-affliction-no-stock", want: "QUIPOLATL'S SOUL CORE OF FLOW", have: "TACATI'S SOUL CORE OF AFFLICTION", market: "", avail: [], comp: []},
    {file: "tzamoto-ferocity-for-uromoti-attenuation-no-stock", want: "TZAMOTO'S SOUL CORE OF FEROCITY", have: "UROMOTI'S SOUL CORE OF ATTENUATION", market: "", avail: [], comp: []},
    {file: "uromoti-attenuation-for-tzamoto-ferocity-no-stock", want: "UROMOTI'S SOUL CORE OF ATTENUATION", have: "TZAMOTO'S SOUL CORE OF FEROCITY", market: "", avail: [], comp: []},
    {file: "jiquani-automation-for-estazunti-convalescence-no-stock", want: "JIQUANI'S SOUL CORE OF AUTOMATION", have: "ESTAZUNTI'S SOUL CORE OF CONVALESCENCE", market: "", avail: [], comp: []},
    {file: "estazunti-convalescence-for-jiquani-automation-no-stock", want: "ESTAZUNTI'S SOUL CORE OF CONVALESCENCE", have: "JIQUANI'S SOUL CORE OF AUTOMATION", market: "", avail: [], comp: []},
    {file: "jiquani-malediction-for-jiquani-targeting-no-stock", want: "JIQUANI'S SOUL CORE OF MALEDICTION", have: "JIQUANI'S SOUL CORE OF TARGETING", market: "", avail: [], comp: []},
    {file: "jiquani-targeting-for-jiquani-malediction-no-stock", want: "JIQUANI'S SOUL CORE OF TARGETING", have: "JIQUANI'S SOUL CORE OF MALEDICTION", market: "", avail: [], comp: []},
    {file: "jiquani-rallying-for-jiquani-radiance-no-stock", want: "JIQUANI'S SOUL CORE OF RALLYING", have: "JIQUANI'S SOUL CORE OF RADIANCE", market: "", avail: [], comp: []},
    {file: "jiquani-radiance-for-jiquani-rallying-no-stock", want: "JIQUANI'S SOUL CORE OF RADIANCE", have: "JIQUANI'S SOUL CORE OF RALLYING", market: "", avail: [], comp: []},
    {file: "jiquani-severing-for-jiquani-rippling-no-stock", want: "JIQUANI'S SOUL CORE OF SEVERING", have: "JIQUANI'S SOUL CORE OF RIPPLING", market: "", avail: [], comp: []},
    {file: "jiquani-rippling-for-jiquani-severing-no-stock", want: "JIQUANI'S SOUL CORE OF RIPPLING", have: "JIQUANI'S SOUL CORE OF SEVERING", market: "", avail: [], comp: []},
    {file: "jiquani-quaking-for-jiquani-munitions-no-stock", want: "JIQUANI'S SOUL CORE OF QUAKING", have: "JIQUANI'S SOUL CORE OF MUNITIONS", market: "", avail: [], comp: []},
    {file: "jiquani-munitions-for-jiquani-quaking-no-stock", want: "JIQUANI'S SOUL CORE OF MUNITIONS", have: "JIQUANI'S SOUL CORE OF QUAKING", market: "", avail: [], comp: []},
    {file: "jiquani-snares-for-jiquani-abundance-no-stock", want: "JIQUANI'S SOUL CORE OF SNARES", have: "JIQUANI'S SOUL CORE OF ABUNDANCE", market: "", avail: [], comp: []},
    {file: "jiquani-abundance-for-jiquani-snares-no-stock", want: "JIQUANI'S SOUL CORE OF ABUNDANCE", have: "JIQUANI'S SOUL CORE OF SNARES", market: "", avail: [], comp: []},
    {file: "jiquani-squalls-for-jiquani-thundering-no-stock", want: "JIQUANI'S SOUL CORE OF SQUALLS", have: "JIQUANI'S SOUL CORE OF THUNDERING", market: "", avail: [], comp: []},
    {file: "jiquani-thundering-for-jiquani-squalls-no-stock", want: "JIQUANI'S SOUL CORE OF THUNDERING", have: "JIQUANI'S SOUL CORE OF SQUALLS", market: "", avail: [], comp: []},
    {file: "atziri-devotion-for-atziri-vitality-no-stock", want: "ATZIRI'S SOUL CORE OF DEVOTION", have: "ATZIRI'S SOUL CORE OF VITALITY", market: "", avail: [], comp: []},
    {file: "atziri-vitality-for-atziri-devotion-no-stock", want: "ATZIRI'S SOUL CORE OF VITALITY", have: "ATZIRI'S SOUL CORE OF DEVOTION", market: "", avail: [], comp: []},
    {file: "atziri-alacrity-for-atziri-inoculation-no-stock", want: "ATZIRI'S SOUL CORE OF ALACRITY", have: "ATZIRI'S SOUL CORE OF INOCULATION", market: "", avail: [], comp: []},
    {file: "atziri-inoculation-for-atziri-alacrity-no-stock", want: "ATZIRI'S SOUL CORE OF INOCULATION", have: "ATZIRI'S SOUL CORE OF ALACRITY", market: "", avail: [], comp: []},
    {file: "architect-for-crystallised-corruption-no-stock", want: "ARCHITECT'S ORB", have: "CRYSTALLISED CORRUPTION", market: "", avail: [], comp: []},
    {file: "crystallised-corruption-for-architect-no-stock", want: "CRYSTALLISED CORRUPTION", have: "ARCHITECT'S ORB", market: "", avail: [], comp: []},
    {file: "destabiliser-for-ancient-infuser-no-stock", want: "CORE DESTABILISER", have: "ANCIENT INFUSER", market: "", avail: [], comp: []},
    {file: "ancient-infuser-for-destabiliser-no-stock", want: "ANCIENT INFUSER", have: "CORE DESTABILISER", market: "", avail: [], comp: []},
    {file: "vaal-cultivation-for-yaomac-sacrifice-no-stock", want: "VAAL CULTIVATION ORB", have: "YAOMAC'S ORB OF SACRIFICE", market: "", avail: [], comp: []},
    {file: "yaomac-sacrifice-for-vaal-cultivation-no-stock", want: "YAOMAC'S ORB OF SACRIFICE", have: "VAAL CULTIVATION ORB", market: "", avail: [], comp: []},
    {file: "kopec-sacrifice-for-kamasa-sacrifice-no-stock", want: "KOPEC'S ORB OF SACRIFICE", have: "KAMASA'S ORB OF SACRIFICE", market: "", avail: [], comp: []},
    {file: "kamasa-sacrifice-for-kopec-sacrifice-no-stock", want: "KAMASA'S ORB OF SACRIFICE", have: "KOPEC'S ORB OF SACRIFICE", market: "", avail: [], comp: []},
    {file: "yugul-sacrifice-for-vaal-armourer-infuser-no-stock", want: "YUGUL'S ORB OF SACRIFICE", have: "VAAL ARMOURER'S INFUSER", market: "", avail: [], comp: []},
    {file: "vaal-armourer-infuser-for-yugul-sacrifice-no-stock", want: "VAAL ARMOURER'S INFUSER", have: "YUGUL'S ORB OF SACRIFICE", market: "", avail: [], comp: []},
    {file: "vaal-blacksmith-infuser-for-vaal-arcanist-infuser-no-stock", want: "VAAL BLACKSMITH'S INFUSER", have: "VAAL ARCANIST'S INFUSER", market: "", avail: [], comp: [["1:1", "15"]]},
    {file: "vaal-arcanist-infuser-for-vaal-blacksmith-infuser", want: "VAAL ARCANIST'S INFUSER", have: "VAAL BLACKSMITH'S INFUSER", market: "1:1", avail: [["1:1", "15"]], comp: []},
    {file: "vaal-catalysing-infuser-for-extraction-no-stock", want: "VAAL CATALYSING INFUSER", have: "ORB OF EXTRACTION", market: "", avail: [], comp: []},
    {file: "extraction-for-vaal-catalysing-infuser-no-stock", want: "ORB OF EXTRACTION", have: "VAAL CATALYSING INFUSER", market: "", avail: [], comp: []},
    {file: "vaal-siphoner-for-vaal-catalysing-infuser-no-stock", want: "VAAL SIPHONER", have: "VAAL CATALYSING INFUSER", market: "", avail: [], comp: []},
    {file: "vaal-catalysing-infuser-for-vaal-siphoner-no-stock", want: "VAAL CATALYSING INFUSER", have: "VAAL SIPHONER", market: "", avail: [], comp: []},
    {file: "guatelitzi-thesis-for-citaqualotl-thesis-no-stock", want: "GUATELITZI'S THESIS", have: "CITAQUALOTL'S THESIS", market: "", avail: [], comp: []},
    {file: "citaqualotl-thesis-for-guatelitzi-thesis-no-stock", want: "CITAQUALOTL'S THESIS", have: "GUATELITZI'S THESIS", market: "", avail: [], comp: []},
    {file: "jiquani-thesis-for-quipolatl-thesis-no-stock", want: "JIQUANI'S THESIS", have: "QUIPOLATL'S THESIS", market: "", avail: [], comp: []},
    {file: "quipolatl-thesis-for-jiquani-thesis-no-stock", want: "QUIPOLATL'S THESIS", have: "JIQUANI'S THESIS", market: "", avail: [], comp: []}
]

ScreenReaderGamepadTests := [["Item names, letter by letter, on all pictures", Test_Names],
    ["Item names with the box 1 to 3 px higher or lower: read as when aligned", Test_ShiftedNames],
    ["Spaces and apostrophes between letters: a dim letter edge, small fonts, a word's last apostrophe", Test_NameGaps],
    ["NameFromLetters asks for a level or a name one letter from another", Test_NameFromLetters],
    ["ReadName: Item Not Set is no item, neither learned nor asked about", Test_ItemNotSet],
    ["An empty Item Not Set slot never matches one icon alone, so ReadName goes on to its letters", Test_EmptySlotGroup],
    ["The tier badge: II on a Greater orb, III on a Perfect one, none on the base orb", Test_Badges],
    ["Icon grids saved to a file and loaded back: the same grids; another stamp or a damaged file is ignored", Test_IconGridFile],
    ["IconGroup's coarse step changes no group: the same as comparing every full grid, in both layouts", Test_CoarseSameGroups],
    ["Whole names drawn in Fontin SmallCaps: every group the picture leaves, named right or left to the letters", Test_PadDrawings],
    ["Every character of the item names has a glyph in GamepadGlyphs.h", Test_GamepadGlyphsComplete]]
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

; The same names with the box 1 to 3 px higher and lower (SearchBaselines in Names.c): each read as when aligned. The
; glyphs sit at fixed baselines, so before the search a 1 px shift left no reading (and 170 of 180 levels asked).
Test_ShiftedNames() {
    wrong := "", sides := 0
    for screen in Screens {
        frame := LoadScreen(screen.file)
        try {
            for side in [["want", screen.want], ["have", screen.have]] {
                if Covered(screen, side[1])
                    continue
                sides++
                for dy in [-3, -2, -1, 1, 2, 3]
                    if ((seen := ReadLetters(frame, ShiftedBox(BoxAt(side[1]), dy), 1).text) !== side[2])
                        wrong .= "`n            " screen.file " " side[1] " " dy ": expected " side[2] ", got " seen
            }
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
    ExpectTrue(sides > 1000, "the uncovered sides read (" sides ")")
    Expect(wrong, "", "shifted names read wrongly")
}

; Word boundaries and punctuation on small capitals, including a dim H and a trailing apostrophe.
Test_NameGaps() {
    for side in [["thane-leld-spring-for-lady-hestra-winter-no-stock", "have", "LADY HESTRA'S RUNE OF WINTER"]
        , ["greatwolf-willpower-for-craiceann-recovery-no-stock", "want", "THE GREATWOLF'S RUNE OF WILLPOWER"]
        , ["zarokh-sekhema-for-temporalis", "want", "ZAROKH'S RELIQUARY KEY: SEKHEMA'S RESOLVE"]
        , ["fenumus-agony-for-thane-girt-wildness-no-stock", "want", "FENUMUS' RUNE OF AGONY"]
        , ["tacati-affliction-for-quipolatl-flow-no-stock", "want", "TACATI'S SOUL CORE OF AFFLICTION"]
        , ["divine-for-sevira-signet", "have", "SEVIRA'S THIRD SIGNET"]
        , ["ancient-despair-for-ancient-concentrated-fear-no-stock", "have", "x x x x"]] {
        frame := LoadScreen(side[1])
        try {
            box := BoxAt(side[2]), seen := ReadLetters(frame, box, 1).text
            padded := {x: box.x - 1, y: box.y - 2, w: box.w + 2, h: box.h + 4}
            Expect(ReadLetters(frame, padded, 1).text, seen, side[1] ": padding around the calibrated centre")
            Expect(InStr(side[3], "x") ? RegExReplace(seen, "[A-Z0-9]+", "x") : seen, side[3], side[1] " " side[2])
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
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

; F6 before an item is chosen: "ITEM NOT SET" reads clearly, so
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
; spell the name exactly (a user decision: they read all 180 levels right). "Item Not Set" is left out: its empty slot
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

; ReadGamepadLetters (Names.c) reads only the characters GamepadGlyphs.h has (small capitals for the lower case): a
; name with another one (a new league's item) would be misread. Rebuild the table with Build-KeyNames.ahk glyphs.
Test_GamepadGlyphsComplete() {
    missing := MissingGlyphs("GamepadGlyphs", &glyphs, &names)
    ExpectTrue(glyphs > 60 && names > 600, "the table and the item list read (" glyphs " glyphs, " names " names)")
    Expect(missing, "", "characters without a glyph")
}

; Every side of the controller pictures whose item picture leaves several names (levels aside: the letters read them; not
; covered, not Item Not Set): the whole name compared with the group's names drawn as this layout shows them
; (NameByDrawing with pad, GamepadNames.png) is the right name, or none, never another; and none is refused. Thane
; Myrk's Rune of Summer needs its band drawn at 18.375, not 18.25 (its M and Y one pixel wider there): drawn at 18.25,
; it was refused on all 4 of its sides.
Test_PadDrawings() {
    UseContent()
    wrong := "", missed := "", named := 0
    for screen in Screens {
        frame := LoadScreen(screen.file)
        try
            for side in [["want", screen.want], ["have", screen.have]] {
                if (side[2] = "ITEM NOT SET" || Covered(screen, side[1]))
                    continue
                box := BoxAt(side[1]), group := IconGroup(frame, IconBox(box, IconOffsets["gamepad"], 1)), right := ""
                for name in group
                    if (NameKey(name) = NameKey(side[2]))
                        right := name
                if (group.Length < 2 || HasLevel(right))
                    continue
                name := NameByDrawing(frame, box, group, 1, true)
                if (name != "" && name != right)
                    wrong .= " [" screen.file " " side[1] ": " name "]"
                else if (name = "")
                    missed .= " [" screen.file " " side[1] ": " right "]"
                named += name = right
            }
        finally
            DllCall("DeleteObject", "ptr", frame)
    }
    Expect(wrong, "", "named wrongly")
    Expect(missed, "", "right names refused")
    ExpectTrue(named > 100, "named by the drawings (" named ")")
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
        for i, screen in (layout = "gamepad" ? Screens : KeyboardScreens) {
            if Mod(i, 10)
                continue
            frame := layout = "gamepad" ? LoadScreen(screen.file) : LoadScreen(screen.file, KeyboardScreenFolder)
            try
                for side in ["want", "have"] {
                    box := IconBox(layout = "gamepad" ? BoxAt(side) : KeyboardBoxAt(side), IconOffsets[layout], 1)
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
