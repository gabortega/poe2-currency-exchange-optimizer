; ScreenReaderKeyboardTests.ahk  -  tests for src\Lib\Screen\ on saved pictures of the keyboard-and-mouse layout
; Not a program of its own: tests\RunCoreTests.ahk includes it. Each picture in tests\fixtures\exchange\keyboard is cut from a
; 1920x1080 screenshot at KeyCropX, KeyCropY (both name fields with their pictures, Market Ratio and the popup list); the
; PNG files hold the picture only, no metadata. The expected values are what the screenshot shows.

#Requires AutoHotkey v2.0

#Include "%A_LineFile%\..\ScreenShared.ahk"

; The keyboard-and-mouse layout (tests\fixtures\exchange\keyboard, cut at KeyCropX, KeyCropY): names as the game
; writes them, Market Ratio, and the rows of the popup list that shows while the mouse is over Market Ratio. Without the
; popup (the "-no-list" pictures) the order fields are there instead, and no row may be read from them.
global KeyScreens := [
    {file: "chaos-for-divine", want: "Chaos Orb", have: "Divine Orb", market: "19.30:1"
        , avail: [["19.30:1", "579"], ["19.20:1", "864"], ["19.17:1", "230"], ["19.15:1", "13.022"], ["19.15:1", "785"]]},
    {file: "divine-for-chaos", want: "Divine Orb", have: "Chaos Orb", market: "1:19.35"
        , avail: [["1:19.35", "100"], ["1:19.38", "100"], ["1:19.39", "100"], ["1:19.40", "2.675"], ["1:19.45", "118"]]},
    {file: "zarokh-key-for-divine", want: "Zarokh's Reliquary Key: Against the Darkness", have: "Divine Orb"
        , market: "1:62", avail: [["1:62", "1"]]},             ; one offer: the other rows are empty
    {file: "divine-for-zarokh-key", want: "Divine Orb", have: "Zarokh's Reliquary Key: Against the Darkness"
        , market: "59:1", avail: [["59:1", "59"], ["58:1", "58"], ["56:1", "56"], ["54:1", "54"], ["48:1", "48"]]},
    {file: "divine-for-zarokh-key-no-list", want: "Divine Orb", have: "Zarokh's Reliquary Key: Against the Darkness"
        , market: "56:1", avail: []},
    {file: "zarokh-key-for-divine-no-list", want: "Zarokh's Reliquary Key: Against the Darkness", have: "Divine Orb"
        , market: "1:60", avail: []},
    ; 57 more: one from the 27th (chaos-for-vaal), the rest taken together, each pair both ways. "No Stock": nobody
    ; offers, so Market Ratio says so and there is no list (noStock). Two-line names come in two sizes.
    {file: "chaos-for-vaal", want: "Chaos Orb", have: "Vaal Orb", market: "1:3.70"
        , avail: [["1:3.70", "50"], ["1:3.85", "420"], ["1:3.89", "9"], ["1:3.95", "300"], ["1:4", "2.596"]]},
    {file: "chaos-for-augmentation", want: "Chaos Orb", have: "Orb of Augmentation", market: "1:83"
        , avail: [["1:83", "3"], ["1:84", "46"], ["1:84.29", "21"], ["1:85.50", "10"], ["1:86", "8"]]},
    {file: "augmentation-for-chaos", want: "Orb of Augmentation", have: "Chaos Orb", market: "80:1"
        , avail: [["80:1", "160"], ["74:1", "740"], ["73.91:1", "6.529"], ["63.12:1", "505"], ["63:1", "5.355"]]},
    {file: "perfect-augmentation-for-gnawed-rib-no-stock", want: "Perfect Orb of Augmentation", have: "Gnawed Rib", market: "", avail: [], noStock: true},
    {file: "gnawed-rib-for-perfect-augmentation-no-stock", want: "Gnawed Rib", have: "Perfect Orb of Augmentation", market: "", avail: [], noStock: true},
    {file: "gnawed-rib-for-divine", want: "Gnawed Rib", have: "Divine Orb", market: "3:1"
        , avail: [["3:1", "18"], ["2:1", "4"], ["1:1", "1"], ["1:1.78", "27"]]},
    {file: "divine-for-gnawed-rib", want: "Divine Orb", have: "Gnawed Rib", market: "1:20"
        , avail: [["1:20", "1"], ["1:25", "1"], ["1:26", "1"], ["1:27", "1"], ["1:28", "1"]]},
    {file: "chaos-for-whetstone", want: "Chaos Orb", have: "Blacksmith's Whetstone", market: "1:8.40"
        , avail: [["1:8.40", "40"], ["1:12.90", "80"], ["1:12.97", "30"], ["1:13", "713"], ["1:13.25", "8"]]},
    {file: "whetstone-for-chaos", want: "Blacksmith's Whetstone", have: "Chaos Orb", market: "8.54:1"
        , avail: [["8.54:1", "111"], ["8:1", "160"], ["7:1", "112"], ["6.71:1", "188"], ["6.67:1", "200"]]},
    {file: "greater-seeking-for-chaos", want: "Greater Essence of Seeking", have: "Chaos Orb", market: "3.20:1"
        , avail: [["3.20:1", "16"], ["3.11:1", "56"], ["3:1", "45"], ["2.91:1", "32"], ["2.86:1", "20"]]},
    {file: "chaos-for-greater-seeking", want: "Chaos Orb", have: "Greater Essence of Seeking", market: "1:12"
        , avail: [["1:12", "10"], ["1:13", "3"], ["1:14", "12"], ["1:17", "1"], ["1:27", "4"]]},
    {file: "divine-for-greater-resolve", want: "Divine Orb", have: "Greater Resolve Rune", market: "1:500"
        , avail: [["1:500", "1"]]},
    {file: "greater-resolve-for-divine", want: "Greater Resolve Rune", have: "Divine Orb", market: "35:1"
        , avail: [["35:1", "35"], ["9:1", "9"], ["8:1", "8"], ["5:1", "10"], ["1:1", "14"]]},
    {file: "perfect-transmutation-for-divine", want: "Perfect Orb of Transmutation", have: "Divine Orb", market: "20:1"
        , avail: [["20:1", "280"], ["19:1", "1.140"], ["18:1", "3.402"], ["17.50:1", "1.019"], ["17:1", "374"]]},
    {file: "divine-for-perfect-transmutation", want: "Divine Orb", have: "Perfect Orb of Transmutation", market: "1:21.89"
        , avail: [["1:21.89", "9"], ["1:22", "27"], ["1:23", "1"], ["1:25", "5"], ["1:26", "194"]]},
    {file: "divine-for-sinistral-crystallisation", want: "Divine Orb", have: "Omen of Sinistral Crystallisation", market: "1:6.30"
        , avail: [["1:6.30", "10"], ["1:6.40", "30"], ["1:6.50", "42"], ["1:6.70", "20"], ["1:7", "214"]]},
    {file: "sinistral-crystallisation-for-divine", want: "Omen of Sinistral Crystallisation", have: "Divine Orb", market: "6:1"
        , avail: [["6:1", "114"], ["5:1", "2.510"], ["4.86:1", "34"], ["4.75:1", "19"], ["4.33:1", "507"]]},
    {file: "sanguar-for-divine", want: "Essence of the Sanguar", have: "Divine Orb", market: "3:1"
        , avail: [["3:1", "33"], ["2:1", "2"], ["1:1", "3"], ["1:2", "7"], ["1:3", "1"]]},
    {file: "divine-for-sanguar", want: "Divine Orb", have: "Essence of the Sanguar", market: "1:9"
        , avail: [["1:9", "1"]]},
    {file: "divine-for-rallying-no-stock", want: "Divine Orb", have: "Jiquani's Soul Core of Rallying", market: "", avail: [], noStock: true},
    {file: "rallying-for-divine", want: "Jiquani's Soul Core of Rallying", have: "Divine Orb", market: "4:1"
        , avail: [["4:1", "4"], ["3:1", "15"], ["2:1", "2"], ["1:1", "55"], ["1:2", "5"]]},
    {file: "mirror-for-divine", want: "Mirror of Kalandra", have: "Divine Orb", market: "1:3032"
        , avail: [["1:3032", "1"], ["1:3035", "1"], ["1:3040", "1"], ["1:3046", "1"], ["1:3048", "1"]]},
    {file: "divine-for-mirror", want: "Divine Orb", have: "Mirror of Kalandra", market: "3000:1"
        , avail: [["3000:1", "3.000"], ["2996:1", "2.996"], ["2965:1", "2.965"], ["2962:1", "2.962"], ["2960:1", "2.960"]]},
    {file: "divine-for-uul-netol-embrace", want: "Divine Orb", have: "Uul-Netol's Embrace", market: "206:1"
        , avail: [["206:1", "206"], ["205:1", "410"], ["204:1", "612"], ["203:1", "203"], ["202:1", "404"]]},
    {file: "uul-netol-embrace-for-divine", want: "Uul-Netol's Embrace", have: "Divine Orb", market: "1:210"
        , avail: [["1:210", "1"], ["1:214", "2"], ["1:215", "6"], ["1:220", "5"], ["1:235", "1"]]},
    {file: "seske-archery-for-divine", want: "Countess Seske's Rune of Archery", have: "Divine Orb", market: "10:1"
        , avail: [["10:1", "217"], ["8:1", "128"], ["7.50:1", "15"], ["7.25:1", "29"], ["1:1", "47"]]},
    {file: "divine-for-seske-archery", want: "Divine Orb", have: "Countess Seske's Rune of Archery", market: "1:30"
        , avail: [["1:30", "2"]]},
    {file: "divine-for-grannell-mastery-no-stock", want: "Divine Orb", have: "Thane Grannell's Rune of Mastery", market: "", avail: [], noStock: true},
    {file: "grannell-mastery-for-divine", want: "Thane Grannell's Rune of Mastery", have: "Divine Orb", market: "12:1"
        , avail: [["12:1", "12"], ["11:1", "55"], ["9:1", "9"], ["5:1", "10"], ["1.50:1", "15"]]},
    {file: "attenuation-for-divine", want: "Uromoti's Soul Core of Attenuation", have: "Divine Orb", market: "9:1"
        , avail: [["9:1", "9"], ["8:1", "48"], ["6:1", "6"], ["5:1", "5"], ["1:1", "14"]]},
    {file: "divine-for-attenuation-no-stock", want: "Divine Orb", have: "Uromoti's Soul Core of Attenuation", market: "", avail: [], noStock: true},
    {file: "divine-for-convalescence-no-stock", want: "Divine Orb", have: "Estazunti's Soul Core of Convalescence", market: "", avail: [], noStock: true},
    {file: "convalescence-for-divine", want: "Estazunti's Soul Core of Convalescence", have: "Divine Orb", market: "13:1"
        , avail: [["13:1", "26"], ["10:1", "10"], ["8:1", "8"], ["5:1", "5"], ["1:1", "14"]]},
    {file: "divine-for-sevira-first-signet", want: "Divine Orb", have: "Sevira's First Signet", market: "1.70:1"
        , avail: [["1.70:1", "187"], ["1.67:1", "770"], ["1.60:1", "16"], ["1.54:1", "20"], ["1.50:1", "2.733"]]},
    {file: "sevira-first-signet-for-divine", want: "Sevira's First Signet", have: "Divine Orb", market: "1:1.83"
        , avail: [["1:1.83", "30"], ["1:1.85", "13"], ["1:1.87", "23"], ["1:1.88", "121"], ["1:1.88", "17"]]},
    {file: "potent-melancholy-for-divine", want: "Potent Liquid Melancholy", have: "Divine Orb", market: "17:1"
        , avail: [["17:1", "187"], ["16:1", "160"], ["15:1", "60"], ["11:1", "11"], ["10:1", "20"]]},
    {file: "divine-for-potent-melancholy-no-stock", want: "Divine Orb", have: "Potent Liquid Melancholy", market: "", avail: [], noStock: true},
    {file: "divine-for-zarokh-sandstorm", want: "Divine Orb", have: "Zarokh's Reliquary Key: Sandstorm Visage", market: "2:1"
        , avail: [["2:1", "2"], ["1:1", "2"]]},
    {file: "zarokh-sandstorm-for-divine-no-stock", want: "Zarokh's Reliquary Key: Sandstorm Visage", have: "Divine Orb", market: "", avail: [], noStock: true},
    {file: "support-gem-1-for-2", want: "Uncut Support Gem (Level 1)", have: "Uncut Support Gem (Level 2)", market: "4:1"
        , avail: [["4:1", "16"], ["3:1", "3"], ["2:1", "92"], ["1.67:1", "5"], ["1.50:1", "6"]]},
    {file: "support-gem-2-for-1", want: "Uncut Support Gem (Level 2)", have: "Uncut Support Gem (Level 1)", market: "1:5"
        , avail: [["1:5", "1"]]},
    {file: "support-gem-3-for-4", want: "Uncut Support Gem (Level 3)", have: "Uncut Support Gem (Level 4)", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "support-gem-4-for-3", want: "Uncut Support Gem (Level 4)", have: "Uncut Support Gem (Level 3)", market: "1:5"
        , avail: [["1:5", "37"]]},
    {file: "support-gem-4-for-5-no-stock", want: "Uncut Support Gem (Level 4)", have: "Uncut Support Gem (Level 5)", market: "", avail: [], noStock: true},
    {file: "support-gem-5-for-4", want: "Uncut Support Gem (Level 5)", have: "Uncut Support Gem (Level 4)", market: "1:2"
        , avail: [["1:2", "45"], ["1:3", "1"], ["1:5", "1"]]},
    {file: "skill-gem-1-for-2-no-stock", want: "Uncut Skill Gem (Level 1)", have: "Uncut Skill Gem (Level 2)", market: "", avail: [], noStock: true},
    {file: "skill-gem-2-for-1-no-stock", want: "Uncut Skill Gem (Level 2)", have: "Uncut Skill Gem (Level 1)", market: "", avail: [], noStock: true},
    {file: "skill-gem-4-for-3-no-stock", want: "Uncut Skill Gem (Level 4)", have: "Uncut Skill Gem (Level 3)", market: "", avail: [], noStock: true},
    {file: "skill-gem-3-for-4-no-stock", want: "Uncut Skill Gem (Level 3)", have: "Uncut Skill Gem (Level 4)", market: "", avail: [], noStock: true},
    {file: "skill-gem-6-for-5-no-stock", want: "Uncut Skill Gem (Level 6)", have: "Uncut Skill Gem (Level 5)", market: "", avail: [], noStock: true},
    {file: "skill-gem-5-for-6-no-stock", want: "Uncut Skill Gem (Level 5)", have: "Uncut Skill Gem (Level 6)", market: "", avail: [], noStock: true},
    {file: "skill-gem-8-for-7", want: "Uncut Skill Gem (Level 8)", have: "Uncut Skill Gem (Level 7)", market: "1:2"
        , avail: [["1:2", "2"]]},
    {file: "skill-gem-7-for-8-no-stock", want: "Uncut Skill Gem (Level 7)", have: "Uncut Skill Gem (Level 8)", market: "", avail: [], noStock: true},
    {file: "skill-gem-10-for-9-no-stock", want: "Uncut Skill Gem (Level 10)", have: "Uncut Skill Gem (Level 9)", market: "", avail: [], noStock: true},
    {file: "skill-gem-9-for-10", want: "Uncut Skill Gem (Level 9)", have: "Uncut Skill Gem (Level 10)", market: "1:5"
        , avail: [["1:5", "1"]]},
    {file: "skill-gem-11-for-12-no-stock", want: "Uncut Skill Gem (Level 11)", have: "Uncut Skill Gem (Level 12)", market: "", avail: [], noStock: true},
    {file: "skill-gem-12-for-11-no-list", want: "Uncut Skill Gem (Level 12)", have: "Uncut Skill Gem (Level 11)", market: "1:1"
        , avail: []},
    ; 57 more: gem and flux levels (mostly No Stock), crests and soul cores, the Greater and Perfect orbs.
    {file: "skill-gem-12-for-11", want: "Uncut Skill Gem (Level 12)", have: "Uncut Skill Gem (Level 11)", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "skill-gem-11-for-12-no-stock-b", want: "Uncut Skill Gem (Level 11)", have: "Uncut Skill Gem (Level 12)", market: "", avail: [], noStock: true},
    {file: "skill-gem-13-for-14", want: "Uncut Skill Gem (Level 13)", have: "Uncut Skill Gem (Level 14)", market: "2:1"
        , avail: [["2:1", "2"], ["1.75:1", "7"]]},
    {file: "skill-gem-14-for-13-no-stock", want: "Uncut Skill Gem (Level 14)", have: "Uncut Skill Gem (Level 13)", market: "", avail: [], noStock: true},
    {file: "skill-gem-15-for-16-no-stock", want: "Uncut Skill Gem (Level 15)", have: "Uncut Skill Gem (Level 16)", market: "", avail: [], noStock: true},
    {file: "skill-gem-16-for-15-no-stock", want: "Uncut Skill Gem (Level 16)", have: "Uncut Skill Gem (Level 15)", market: "", avail: [], noStock: true},
    {file: "skill-gem-17-for-18", want: "Uncut Skill Gem (Level 17)", have: "Uncut Skill Gem (Level 18)", market: "1:1"
        , avail: [["1:1", "2"]]},
    {file: "skill-gem-18-for-17-no-stock", want: "Uncut Skill Gem (Level 18)", have: "Uncut Skill Gem (Level 17)", market: "", avail: [], noStock: true},
    {file: "skill-gem-20-for-19-no-stock", want: "Uncut Skill Gem (Level 20)", have: "Uncut Skill Gem (Level 19)", market: "", avail: [], noStock: true},
    {file: "skill-gem-19-for-20-no-stock", want: "Uncut Skill Gem (Level 19)", have: "Uncut Skill Gem (Level 20)", market: "", avail: [], noStock: true},
    {file: "flux-5-for-6-no-stock", want: "Thaumaturgic Flux (Level 5)", have: "Thaumaturgic Flux (Level 6)", market: "", avail: [], noStock: true},
    {file: "flux-6-for-5-no-stock", want: "Thaumaturgic Flux (Level 6)", have: "Thaumaturgic Flux (Level 5)", market: "", avail: [], noStock: true},
    {file: "flux-8-for-7-no-stock", want: "Thaumaturgic Flux (Level 8)", have: "Thaumaturgic Flux (Level 7)", market: "", avail: [], noStock: true},
    {file: "flux-7-for-8-no-stock", want: "Thaumaturgic Flux (Level 7)", have: "Thaumaturgic Flux (Level 8)", market: "", avail: [], noStock: true},
    {file: "flux-10-for-9-no-stock", want: "Thaumaturgic Flux (Level 10)", have: "Thaumaturgic Flux (Level 9)", market: "", avail: [], noStock: true},
    {file: "flux-9-for-10-no-stock", want: "Thaumaturgic Flux (Level 9)", have: "Thaumaturgic Flux (Level 10)", market: "", avail: [], noStock: true},
    {file: "flux-11-for-12-no-stock", want: "Thaumaturgic Flux (Level 11)", have: "Thaumaturgic Flux (Level 12)", market: "", avail: [], noStock: true},
    {file: "flux-12-for-11-no-stock", want: "Thaumaturgic Flux (Level 12)", have: "Thaumaturgic Flux (Level 11)", market: "", avail: [], noStock: true},
    {file: "flux-14-for-13-no-stock", want: "Thaumaturgic Flux (Level 14)", have: "Thaumaturgic Flux (Level 13)", market: "", avail: [], noStock: true},
    {file: "flux-13-for-14-no-stock", want: "Thaumaturgic Flux (Level 13)", have: "Thaumaturgic Flux (Level 14)", market: "", avail: [], noStock: true},
    {file: "flux-16-for-15-no-stock", want: "Thaumaturgic Flux (Level 16)", have: "Thaumaturgic Flux (Level 15)", market: "", avail: [], noStock: true},
    {file: "flux-15-for-16-no-stock", want: "Thaumaturgic Flux (Level 15)", have: "Thaumaturgic Flux (Level 16)", market: "", avail: [], noStock: true},
    {file: "flux-18-for-17-no-stock", want: "Thaumaturgic Flux (Level 18)", have: "Thaumaturgic Flux (Level 17)", market: "", avail: [], noStock: true},
    {file: "flux-17-for-18-no-stock", want: "Thaumaturgic Flux (Level 17)", have: "Thaumaturgic Flux (Level 18)", market: "", avail: [], noStock: true},
    {file: "flux-20-for-19-no-stock", want: "Thaumaturgic Flux (Level 20)", have: "Thaumaturgic Flux (Level 19)", market: "", avail: [], noStock: true},
    {file: "flux-19-for-20-no-stock", want: "Thaumaturgic Flux (Level 19)", have: "Thaumaturgic Flux (Level 20)", market: "", avail: [], noStock: true},
    {file: "vorana-scythe-for-uhtred-chalice", want: "Vorana's Crest of the Scythe", have: "Uhtred's Crest of the Chalice", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "uhtred-chalice-for-vorana-scythe-no-stock", want: "Uhtred's Crest of the Chalice", have: "Vorana's Crest of the Scythe", market: "", avail: [], noStock: true},
    {file: "starlit-ore-for-olroth-sun-no-stock", want: "Veridical Starlit Ore", have: "Olroth's Crest of the Sun", market: "", avail: [], noStock: true},
    {file: "olroth-sun-for-starlit-ore-no-stock", want: "Olroth's Crest of the Sun", have: "Veridical Starlit Ore", market: "", avail: [], noStock: true},
    {file: "insulation-for-dampening-no-stock", want: "Zalatl's Soul Core of Insulation", have: "Topotante's Soul Core of Dampening", market: "", avail: [], noStock: true},
    {file: "dampening-for-insulation-no-stock", want: "Topotante's Soul Core of Dampening", have: "Zalatl's Soul Core of Insulation", market: "", avail: [], noStock: true},
    {file: "vaal-for-augmentation", want: "Vaal Orb", have: "Orb of Augmentation", market: "1:40"
        , avail: [["1:40", "14"], ["1:60", "3"], ["1:75", "8"], ["1:99", "14"]]},
    {file: "augmentation-for-vaal", want: "Orb of Augmentation", have: "Vaal Orb", market: "7:1"
        , avail: [["7:1", "539"], ["6.80:1", "102"], ["6.40:1", "64"], ["5:1", "5"], ["3:1", "6"]]},
    {file: "annulment-for-vaal", want: "Orb of Annulment", have: "Vaal Orb", market: "1:48"
        , avail: [["1:48", "2"], ["1:49", "10"], ["1:51", "4"], ["1:52", "19"], ["1:53", "17"]]},
    {file: "vaal-for-annulment", want: "Vaal Orb", have: "Orb of Annulment", market: "35:1"
        , avail: [["35:1", "175"], ["34:1", "102"], ["33:1", "297"], ["32:1", "576"], ["31:1", "1.612"]]},
    {file: "vaal-for-alchemy", want: "Vaal Orb", have: "Orb of Alchemy", market: "1:7.50"
        , avail: [["1:7.50", "4"], ["1:7.90", "60"], ["1:8", "291"], ["1:8.93", "29"], ["1:9", "38"]]},
    {file: "alchemy-for-vaal", want: "Orb of Alchemy", have: "Vaal Orb", market: "4:1"
        , avail: [["4:1", "4"], ["3.80:1", "622"], ["3.75:1", "247"], ["3.23:1", "100"], ["3.20:1", "304"]]},
    {file: "exalted-for-vaal", want: "Exalted Orb", have: "Vaal Orb", market: "4.38:1"
        , avail: [["4.38:1", "140"], ["4:1", "1.124"], ["3.53:1", "106"], ["3.50:1", "476"], ["3.45:1", "663"]]},
    {file: "vaal-for-exalted", want: "Vaal Orb", have: "Exalted Orb", market: "1:4.40"
        , avail: [["1:4.40", "615"], ["1:4.47", "30"], ["1:4.49", "208"], ["1:4.50", "792"], ["1:4.51", "102"]]},
    {file: "regal-for-vaal", want: "Regal Orb", have: "Vaal Orb", market: "5:1"
        , avail: [["5:1", "405"], ["4.10:1", "1.013"], ["3:1", "573"], ["2.64:1", "66"], ["2:1", "2"]]},
    {file: "vaal-for-regal", want: "Vaal Orb", have: "Regal Orb", market: "1:9"
        , avail: [["1:9", "267"], ["1:10", "186"], ["1:11", "10"], ["1:14", "5"], ["1:15", "2"]]},
    {file: "vaal-for-chaos", want: "Vaal Orb", have: "Chaos Orb", market: "6:1"
        , avail: [["6:1", "12"], ["5.81:1", "180"], ["5.71:1", "97"], ["5.20:1", "2.158"], ["5.05:1", "192"]]},
    {file: "chaos-for-vaal-b", want: "Chaos Orb", have: "Vaal Orb", market: "1:6.50"
        , avail: [["1:6.50", "108"], ["1:6.75", "4"], ["1:7", "1.188"], ["1:7.14", "21"], ["1:7.15", "28"]]},
    {file: "divine-for-vaal", want: "Divine Orb", have: "Vaal Orb", market: "1:120"
        , avail: [["1:120", "1"], ["1:125", "6"], ["1:128", "6"], ["1:130", "52"], ["1:132", "1"]]},
    {file: "vaal-for-divine-106", want: "Vaal Orb", have: "Divine Orb", market: "106:1"
        , avail: [["106:1", "10.600"], ["105:1", "16.065"], ["104:1", "936"], ["103:1", "515"], ["102:1", "4.794"]]},
    {file: "vaal-for-divine-120", want: "Vaal Orb", have: "Divine Orb", market: "120:1"
        , avail: [["120:1", "120"], ["106:1", "10.282"], ["105:1", "16.065"], ["104:1", "936"], ["103:1", "515"]]},
    {file: "perfect-augmentation-for-greater-no-stock", want: "Perfect Orb of Augmentation", have: "Greater Orb of Augmentation", market: "", avail: [], noStock: true},
    {file: "greater-augmentation-for-perfect", want: "Greater Orb of Augmentation", have: "Perfect Orb of Augmentation", market: "70:1"
        , avail: [["70:1", "700"], ["69:1", "138"], ["61:1", "61"], ["60:1", "60"], ["41:1", "451"]]},
    {file: "perfect-transmutation-for-greater-no-stock", want: "Perfect Orb of Transmutation", have: "Greater Orb of Transmutation", market: "", avail: [], noStock: true},
    {file: "greater-transmutation-for-perfect", want: "Greater Orb of Transmutation", have: "Perfect Orb of Transmutation", market: "40.40:1"
        , avail: [["40.40:1", "408"], ["40:1", "320"], ["37.20:1", "930"], ["37:1", "74"], ["35:1", "105"]]},
    {file: "perfect-exalted-for-greater", want: "Perfect Exalted Orb", have: "Greater Exalted Orb", market: "1:160"
        , avail: [["1:160", "2"], ["1:161", "4"], ["1:162", "1"], ["1:164", "1"], ["1:169", "1"]]},
    {file: "greater-exalted-for-perfect", want: "Greater Exalted Orb", have: "Perfect Exalted Orb", market: "80:1"
        , avail: [["80:1", "400"], ["78:1", "156"], ["70:1", "140"], ["1:1", "1"]]},
    {file: "perfect-chaos-for-greater", want: "Perfect Chaos Orb", have: "Greater Chaos Orb", market: "1:26"
        , avail: [["1:26", "6"], ["1:29", "1"], ["1:30", "3"], ["1:34", "1"]]},
    {file: "greater-chaos-for-perfect", want: "Greater Chaos Orb", have: "Perfect Chaos Orb", market: "21:1"
        , avail: [["21:1", "63"], ["20:1", "20"], ["19.40:1", "97"], ["16:1", "96"], ["3:1", "3"]]},
    {file: "greater-regal-for-perfect", want: "Greater Regal Orb", have: "Perfect Regal Orb", market: "3.50:1"
        , avail: [["3.50:1", "22"], ["1:1", "1"]]},
    {file: "perfect-regal-for-greater-no-stock", want: "Perfect Regal Orb", have: "Greater Regal Orb", market: "", avail: [], noStock: true},
    ; 30 more: soul cores, omens, catalysts, liquids and keys (No Stock), jeweller's orbs, and "Click to Select": no item
    ; chosen on that side (dim text, Market Ratio "Select currency...").
    {file: "alacrity-for-inoculation-no-stock", want: "Atziri's Soul Core of Alacrity", have: "Atziri's Soul Core of Inoculation", market: "", avail: [], noStock: true},
    {file: "inoculation-for-alacrity-no-stock", want: "Atziri's Soul Core of Inoculation", have: "Atziri's Soul Core of Alacrity", market: "", avail: [], noStock: true},
    {file: "chaotic-effectiveness-for-whittling-no-stock", want: "Omen of Chaotic Effectiveness", have: "Omen of Whittling", market: "", avail: [], noStock: true},
    {file: "whittling-for-chaotic-effectiveness-no-stock", want: "Omen of Whittling", have: "Omen of Chaotic Effectiveness", market: "", avail: [], noStock: true},
    {file: "yaomac-for-yugul-sacrifice-no-stock", want: "Yaomac's Orb of Sacrifice", have: "Yugul's Orb of Sacrifice", market: "", avail: [], noStock: true},
    {file: "yugul-for-yaomac-sacrifice-no-stock", want: "Yugul's Orb of Sacrifice", have: "Yaomac's Orb of Sacrifice", market: "", avail: [], noStock: true},
    {file: "blackblooded-for-dextral-necromancy-no-stock", want: "Omen of the Blackblooded", have: "Omen of Dextral Necromancy", market: "", avail: [], noStock: true},
    {file: "dextral-necromancy-for-blackblooded-no-stock", want: "Omen of Dextral Necromancy", have: "Omen of the Blackblooded", market: "", avail: [], noStock: true},
    {file: "skittering-for-isolation-no-stock", want: "Refined Skittering Catalyst", have: "Ancient Concentrated Liquid Isolation", market: "", avail: [], noStock: true},
    {file: "isolation-for-skittering-no-stock", want: "Ancient Concentrated Liquid Isolation", have: "Refined Skittering Catalyst", market: "", avail: [], noStock: true},
    {file: "melancholy-for-suffering-no-stock", want: "Potent Liquid Melancholy", have: "Ancient Concentrated Liquid Suffering", market: "", avail: [], noStock: true},
    {file: "suffering-for-melancholy-no-stock", want: "Ancient Concentrated Liquid Suffering", have: "Potent Liquid Melancholy", market: "", avail: [], noStock: true},
    {file: "zarokh-darkness-for-sandstorm-no-stock", want: "Zarokh's Reliquary Key: Against the Darkness", have: "Zarokh's Reliquary Key: Sandstorm Visage", market: "", avail: [], noStock: true},
    {file: "zarokh-sandstorm-for-darkness-no-stock", want: "Zarokh's Reliquary Key: Sandstorm Visage", have: "Zarokh's Reliquary Key: Against the Darkness", market: "", avail: [], noStock: true},
    {file: "zarokh-sekhema-for-blessed-bonds-no-stock", want: "Zarokh's Reliquary Key: Sekhema's Resolve", have: "Zarokh's Reliquary Key: Blessed Bonds", market: "", avail: [], noStock: true},
    {file: "zarokh-blessed-bonds-for-sekhema-no-stock", want: "Zarokh's Reliquary Key: Blessed Bonds", have: "Zarokh's Reliquary Key: Sekhema's Resolve", market: "", avail: [], noStock: true},
    {file: "trialmaster-key-for-zarokh-temporalis-no-stock", want: "The Trialmaster's Reliquary Key", have: "Zarokh's Reliquary Key: Temporalis", market: "", avail: [], noStock: true},
    {file: "zarokh-temporalis-for-trialmaster-key-no-stock", want: "Zarokh's Reliquary Key: Temporalis", have: "The Trialmaster's Reliquary Key", market: "", avail: [], noStock: true},
    {file: "twilight-key-for-tangmazu-key-no-stock", want: "Twilight Reliquary Key", have: "Tangmazu's Reliquary Key", market: "", avail: [], noStock: true},
    {file: "tangmazu-key-for-twilight-key-no-stock", want: "Tangmazu's Reliquary Key", have: "Twilight Reliquary Key", market: "", avail: [], noStock: true},
    {file: "greater-regal-for-perfect-no-list", want: "Greater Regal Orb", have: "Perfect Regal Orb", market: "3.50:1"
        , avail: []},
    {file: "perfect-regal-for-greater-no-stock-b", want: "Perfect Regal Orb", have: "Greater Regal Orb", market: "", avail: [], noStock: true},
    {file: "greater-regal-for-perfect-b", want: "Greater Regal Orb", have: "Perfect Regal Orb", market: "3.50:1"
        , avail: [["3.50:1", "22"], ["1:1", "1"]]},
    {file: "not-set-for-not-set", want: "Click to Select", have: "Click to Select", market: "", avail: []},
    {file: "not-set-for-greater-jeweller", want: "Click to Select", have: "Greater Jeweller's Orb", market: ""
        , avail: []},
    {file: "greater-jeweller-for-not-set", want: "Greater Jeweller's Orb", have: "Click to Select", market: ""
        , avail: []},
    {file: "greater-jeweller-for-perfect", want: "Greater Jeweller's Orb", have: "Perfect Jeweller's Orb", market: "16:1"
        , avail: [["16:1", "224"], ["15:1", "15"], ["10:1", "40"], ["6:1", "18"], ["5:1", "5"]]},
    {file: "perfect-jeweller-for-greater-no-stock", want: "Perfect Jeweller's Orb", have: "Greater Jeweller's Orb", market: "", avail: [], noStock: true},
    {file: "perfect-jeweller-for-lesser-no-stock", want: "Perfect Jeweller's Orb", have: "Lesser Jeweller's Orb", market: "", avail: [], noStock: true},
    {file: "lesser-jeweller-for-perfect", want: "Lesser Jeweller's Orb", have: "Perfect Jeweller's Orb", market: "100:1"
        , avail: [["100:1", "400"], ["80:1", "80"], ["64:1", "64"], ["55:1", "110"], ["50:1", "150"]]},
    ; 32 more: Lesser, base and Greater runes, base Orb of Transmutation, accented names, spirit gems, Lesser, base and
    ; Perfect essences, ratios up to 1 : 5000.
    {file: "greater-inspiration-for-inspiration-no-stock", want: "Greater Inspiration Rune", have: "Inspiration Rune", market: "", avail: [], noStock: true},
    {file: "inspiration-for-greater-inspiration-no-stock", want: "Inspiration Rune", have: "Greater Inspiration Rune", market: "", avail: [], noStock: true},
    {file: "inspiration-for-lesser-inspiration-no-stock", want: "Inspiration Rune", have: "Lesser Inspiration Rune", market: "", avail: [], noStock: true},
    {file: "lesser-inspiration-for-inspiration-no-stock", want: "Lesser Inspiration Rune", have: "Inspiration Rune", market: "", avail: [], noStock: true},
    {file: "iron-rune-for-greater-iron-no-stock", want: "Iron Rune", have: "Greater Iron Rune", market: "", avail: [], noStock: true},
    {file: "greater-iron-for-iron-rune", want: "Greater Iron Rune", have: "Iron Rune", market: "1:6.67"
        , avail: [["1:6.67", "3"]]},
    {file: "greater-iron-for-lesser-iron-no-stock", want: "Greater Iron Rune", have: "Lesser Iron Rune", market: "", avail: [], noStock: true},
    {file: "lesser-iron-for-greater-iron", want: "Lesser Iron Rune", have: "Greater Iron Rune", market: "1:1"
        , avail: [["1:1", "2"]]},
    {file: "chaos-for-exalted", want: "Chaos Orb", have: "Exalted Orb", market: "1:19"
        , avail: [["1:19", "114"], ["1:19.14", "95"], ["1:19.20", "10"], ["1:19.25", "112"], ["1:19.30", "330"]]},
    {file: "exalted-for-chaos", want: "Exalted Orb", have: "Chaos Orb", market: "18.97:1"
        , avail: [["18.97:1", "1.101"], ["18.90:1", "492"], ["18.80:1", "3.196"], ["18.74:1", "787"], ["18.70:1", "187"]]},
    {file: "exalted-for-divine", want: "Exalted Orb", have: "Divine Orb", market: "369:1"
        , avail: [["369:1", "738"], ["366.67:1", "1.100"], ["365:1", "2.190"], ["364:1", "7.644"], ["363:1", "3.630"]]},
    {file: "divine-for-exalted", want: "Divine Orb", have: "Exalted Orb", market: "1:371"
        , avail: [["1:371", "15"], ["1:372", "6"], ["1:374", "4"], ["1:375", "21"], ["1:376", "77"]]},
    {file: "augmentation-for-transmutation", want: "Orb of Augmentation", have: "Orb of Transmutation", market: "1:2.50"
        , avail: [["1:2.50", "428"], ["1:2.90", "34"], ["1:5", "56"], ["1:6", "80"], ["1:7", "110"]]},
    {file: "transmutation-for-augmentation", want: "Orb of Transmutation", have: "Orb of Augmentation", market: "1:1.28"
        , avail: [["1:1.28", "75"], ["1:1.30", "26"], ["1:2", "1.521"], ["1:3", "386"], ["1:4.67", "66"]]},
    {file: "oisin-for-morrigan-no-stock", want: "Oisín's Oath", have: "Mórrigan's Insight", market: "", avail: [], noStock: true},
    {file: "morrigan-for-oisin-no-stock", want: "Mórrigan's Insight", have: "Oisín's Oath", market: "", avail: [], noStock: true},
    {file: "spirit-gem-4-for-20-no-stock", want: "Uncut Spirit Gem (Level 4)", have: "Uncut Spirit Gem (Level 20)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-20-for-4-no-stock", want: "Uncut Spirit Gem (Level 20)", have: "Uncut Spirit Gem (Level 4)", market: "", avail: [], noStock: true},
    {file: "augmentation-for-divine", want: "Orb of Augmentation", have: "Divine Orb", market: "1010:1"
        , avail: [["1010:1", "1.010"], ["1005:1", "8.040"], ["1000:1", "15.000"], ["952:1", "3.808"], ["950:1", "38.000"]]},
    {file: "divine-for-augmentation", want: "Divine Orb", have: "Orb of Augmentation", market: "1:1100"
        , avail: [["1:1100", "1"], ["1:1190", "1"], ["1:1200", "1"], ["1:1300", "2"], ["1:1390", "1"]]},
    {file: "chance-shard-for-divine", want: "Chance Shard", have: "Divine Orb", market: "23:1"
        , avail: [["23:1", "23"], ["22:1", "22"], ["21:1", "21"], ["20:1", "60"], ["18:1", "18"]]},
    {file: "divine-for-chance-shard-no-stock", want: "Divine Orb", have: "Chance Shard", market: "", avail: [], noStock: true},
    {file: "divine-for-transmutation", want: "Divine Orb", have: "Orb of Transmutation", market: "1:1450"
        , avail: [["1:1450", "1"], ["1:1799", "1"], ["1:1800", "1"], ["1:2000", "1"], ["1:5000", "1"]]},
    {file: "transmutation-for-divine", want: "Orb of Transmutation", have: "Divine Orb", market: "1000:1"
        , avail: [["1000:1", "30.000"], ["900:1", "5.400"], ["811:1", "2.433"], ["810:1", "2.430"], ["809.50:1", "1.619"]]},
    {file: "lesser-ice-for-lesser-body", want: "Lesser Essence of Ice", have: "Lesser Essence of the Body", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "lesser-body-for-lesser-ice-no-stock", want: "Lesser Essence of the Body", have: "Lesser Essence of Ice", market: "", avail: [], noStock: true},
    {file: "enhancement-for-grounding-no-stock", want: "Essence of Enhancement", have: "Essence of Grounding", market: "", avail: [], noStock: true},
    {file: "grounding-for-enhancement-no-stock", want: "Essence of Grounding", have: "Essence of Enhancement", market: "", avail: [], noStock: true},
    {file: "perfect-body-for-perfect-ice-no-stock", want: "Perfect Essence of the Body", have: "Perfect Essence of Ice", market: "", avail: [], noStock: true},
    {file: "perfect-ice-for-perfect-body-no-stock", want: "Perfect Essence of Ice", have: "Perfect Essence of the Body", market: "", avail: [], noStock: true},
    {file: "sanguar-for-perfect-thawing-no-stock", want: "Essence of the Sanguar", have: "Perfect Essence of Thawing", market: "", avail: [], noStock: true},
    {file: "perfect-thawing-for-sanguar-no-stock", want: "Perfect Essence of Thawing", have: "Essence of the Sanguar", market: "", avail: [], noStock: true},
    ; Bear and Boar Idol: one letter apart. Essences of all four tiers. Verisium: a stock of seven digits in row 3.
    {file: "bear-idol-for-boar-idol-no-stock", want: "Bear Idol", have: "Boar Idol", market: "", avail: [], noStock: true},
    {file: "boar-idol-for-bear-idol-no-stock", want: "Boar Idol", have: "Bear Idol", market: "", avail: [], noStock: true},
    ; The same pair (29 December): Market Ratio still "Retrieving Info...", neither a ratio nor No Stock, and no list;
    ; then No Stock with the game's notice over the title.
    {file: "bear-idol-for-boar-idol-retrieving", want: "Bear Idol", have: "Boar Idol", market: "", avail: []},
    {file: "boar-idol-for-bear-idol-retrieving", want: "Boar Idol", have: "Bear Idol", market: "", avail: []},
    {file: "bear-idol-for-boar-idol-no-stock-tooltip", want: "Bear Idol", have: "Boar Idol", market: "", avail: [], noStock: true},
    {file: "boar-idol-for-bear-idol-no-stock-tooltip", want: "Boar Idol", have: "Bear Idol", market: "", avail: [], noStock: true},
    {file: "alacrity-for-lesser-alacrity-no-stock", want: "Essence of Alacrity", have: "Lesser Essence of Alacrity", market: "", avail: [], noStock: true},
    {file: "lesser-alacrity-for-alacrity-no-stock", want: "Lesser Essence of Alacrity", have: "Essence of Alacrity", market: "", avail: [], noStock: true},
    {file: "greater-alacrity-for-alacrity-no-stock", want: "Greater Essence of Alacrity", have: "Essence of Alacrity", market: "", avail: [], noStock: true},
    {file: "perfect-sorcery-for-alacrity-no-stock", want: "Perfect Essence of Sorcery", have: "Essence of Alacrity", market: "", avail: [], noStock: true},
    {file: "perfect-sorcery-for-lesser-command-no-stock", want: "Perfect Essence of Sorcery", have: "Lesser Essence of Command", market: "", avail: [], noStock: true},
    {file: "lesser-command-for-perfect-sorcery-no-stock", want: "Lesser Essence of Command", have: "Perfect Essence of Sorcery", market: "", avail: [], noStock: true},
    {file: "command-for-lesser-command-no-stock", want: "Essence of Command", have: "Lesser Essence of Command", market: "", avail: [], noStock: true},
    {file: "lesser-command-for-command-no-stock", want: "Lesser Essence of Command", have: "Essence of Command", market: "", avail: [], noStock: true},
    {file: "lesser-command-for-perfect-command-no-stock", want: "Lesser Essence of Command", have: "Perfect Essence of Command", market: "", avail: [], noStock: true},
    {file: "perfect-command-for-lesser-command-no-stock", want: "Perfect Essence of Command", have: "Lesser Essence of Command", market: "", avail: [], noStock: true},
    {file: "perfect-command-for-verisium-no-stock", want: "Perfect Essence of Command", have: "Verisium", market: "", avail: [], noStock: true},
    {file: "verisium-for-chaos", want: "Verisium", have: "Chaos Orb", market: "625:1"
        , avail: [["625:1", "24.375"], ["615:1", "2.460"], ["600:1", "1.536.000"], ["593.50:1", "3.561"], ["590.91:1", "65.000"]]},
    {file: "chaos-for-verisium", want: "Chaos Orb", have: "Verisium", market: "1:750"
        , avail: [["1:750", "2"], ["1:900", "1"], ["1:950", "10"], ["1:999", "10"], ["1:1000", "1"]]},
    {file: "exalted-for-verisium", want: "Exalted Orb", have: "Verisium", market: "1:75"
        , avail: [["1:75", "169"], ["1:83", "1.400"], ["1:83.33", "75"], ["1:84", "3.018"], ["1:89", "130"]]},
    {file: "verisium-for-exalted", want: "Verisium", have: "Exalted Orb", market: "45.11:1"
        , avail: [["45.11:1", "10.965"], ["45.11:1", "6.380"], ["44:1", "4.312"], ["41.67:1", "1.000"], ["41:1", "32.800"]]},
    ; Items sharing a picture or close in name, both ways: quality currency, fragments, Abyssal Eyes, Ultimatum,
    ; Scroll of Wisdom (306.000 in row 1, ratios of five digits), Perfect and Ancient runes, omens, alloys, liquid
    ; emotions (the smaller font), crests, catalysts, infusers
    {file: "whetstone-for-armourer", want: "Blacksmith's Whetstone", have: "Armourer's Scrap", market: "1:1.80"
        , avail: [["1:1.80", "25"], ["1:2", "437"], ["1:2.49", "201"], ["1:2.50", "2"], ["1:2.73", "22"]]},
    {file: "armourer-for-whetstone", want: "Armourer's Scrap", have: "Blacksmith's Whetstone", market: "1:4"
        , avail: [["1:4", "868"], ["1:5", "15"], ["1:9", "1"]]},
    {file: "bauble-for-etcher-no-stock", want: "Glassblower's Bauble", have: "Arcanist's Etcher", market: "", avail: [], noStock: true},
    {file: "etcher-for-bauble-no-stock", want: "Arcanist's Etcher", have: "Glassblower's Bauble", market: "", avail: [], noStock: true},
    {file: "etcher-for-prism", want: "Arcanist's Etcher", have: "Gemcutter's Prism", market: "1:1"
        , avail: [["1:1", "24"]]},
    {file: "prism-for-etcher-no-stock", want: "Gemcutter's Prism", have: "Arcanist's Etcher", market: "", avail: [], noStock: true},
    {file: "weathered-crisis-for-ancient-crisis", want: "Weathered Crisis Fragment", have: "Ancient Crisis Fragment", market: "1:2"
        , avail: [["1:2", "1"]]},
    {file: "ancient-crisis-for-weathered-crisis", want: "Ancient Crisis Fragment", have: "Weathered Crisis Fragment", market: "1:2"
        , avail: [["1:2", "1"]]},
    {file: "origin-cradle-for-call-of-shadows-no-stock", want: "Origin Cradle", have: "Call of the Shadows", market: "", avail: [], noStock: true},
    {file: "call-of-shadows-for-origin-cradle-no-stock", want: "Call of the Shadows", have: "Origin Cradle", market: "", avail: [], noStock: true},
    {file: "amanamu-for-kurgal-no-stock", want: "Amanamu's Gaze", have: "Kurgal's Gaze", market: "", avail: [], noStock: true},
    {file: "kurgal-for-amanamu-no-stock", want: "Kurgal's Gaze", have: "Amanamu's Gaze", market: "", avail: [], noStock: true},
    {file: "kurgal-for-amanamu-b-no-stock", want: "Kurgal's Gaze", have: "Amanamu's Gaze", market: "", avail: [], noStock: true},
    {file: "amanamu-for-kurgal-b-no-stock", want: "Amanamu's Gaze", have: "Kurgal's Gaze", market: "", avail: [], noStock: true},
    {file: "ulaman-for-tecrod-no-stock", want: "Ulaman's Gaze", have: "Tecrod's Gaze", market: "", avail: [], noStock: true},
    {file: "tecrod-for-ulaman-no-stock", want: "Tecrod's Gaze", have: "Ulaman's Gaze", market: "", avail: [], noStock: true},
    {file: "wisdom-for-chaos", want: "Scroll of Wisdom", have: "Chaos Orb", market: "1000:1"
        , avail: [["1000:1", "306.000"], ["900:1", "5.400"], ["801:1", "4.806"], ["750:1", "750"], ["700:1", "12.600"]]},
    {file: "chaos-for-wisdom", want: "Chaos Orb", have: "Scroll of Wisdom", market: "1:2500"
        , avail: [["1:2500", "1"], ["1:2998", "37"], ["1:2999", "11"], ["1:3200", "1"], ["1:3226", "1"]]},
    {file: "divine-for-wisdom", want: "Divine Orb", have: "Scroll of Wisdom", market: "1:49498"
        , avail: [["1:49498", "1"], ["1:55555", "1"]]},
    {file: "wisdom-for-divine", want: "Scroll of Wisdom", have: "Divine Orb", market: "12001:1"
        , avail: [["12001:1", "12.001"], ["12000:1", "24.000"], ["11500:1", "23.000"], ["11007:1", "33.021"], ["11006:1", "22.012"]]},
    {file: "victorious-for-cowardly", want: "Victorious Fate", have: "Cowardly Fate", market: "1:1"
        , avail: [["1:1", "1"], ["1:4", "2"]]},
    {file: "cowardly-for-victorious", want: "Cowardly Fate", have: "Victorious Fate", market: "1:1.50"
        , avail: [["1:1.50", "4"], ["1:1.67", "3"], ["1:2", "4"], ["1:4", "4"]]},
    {file: "perfect-mind-for-perfect-inspiration-no-stock", want: "Perfect Mind Rune", have: "Perfect Inspiration Rune", market: "", avail: [], noStock: true},
    {file: "perfect-inspiration-for-perfect-mind-no-stock", want: "Perfect Inspiration Rune", have: "Perfect Mind Rune", market: "", avail: [], noStock: true},
    {file: "perfect-glacial-for-perfect-ward-no-stock", want: "Perfect Glacial Rune", have: "Perfect Ward Rune", market: "", avail: [], noStock: true},
    {file: "perfect-ward-for-perfect-glacial-no-stock", want: "Perfect Ward Rune", have: "Perfect Glacial Rune", market: "", avail: [], noStock: true},
    {file: "kamasa-sacrifice-for-crystallised-corruption-no-stock", want: "Kamasa's Orb of Sacrifice", have: "Crystallised Corruption", market: "", avail: [], noStock: true},
    {file: "crystallised-corruption-for-kamasa-sacrifice-no-stock", want: "Crystallised Corruption", have: "Kamasa's Orb of Sacrifice", market: "", avail: [], noStock: true},
    {file: "khatal-for-uul-netol-no-stock", want: "Khatal's Rejuvenation", have: "Uul-Netol's Embrace", market: "", avail: [], noStock: true},
    {file: "uul-netol-for-khatal-no-stock", want: "Uul-Netol's Embrace", have: "Khatal's Rejuvenation", market: "", avail: [], noStock: true},
    {file: "dextral-annulment-for-chance-no-stock", want: "Omen of Dextral Annulment", have: "Omen of Chance", market: "", avail: [], noStock: true},
    {file: "chance-for-dextral-annulment-no-stock", want: "Omen of Chance", have: "Omen of Dextral Annulment", market: "", avail: [], noStock: true},
    {file: "sanctification-for-refreshment-no-stock", want: "Omen of Sanctification", have: "Omen of Refreshment", market: "", avail: [], noStock: true},
    {file: "refreshment-for-sanctification-no-stock", want: "Omen of Refreshment", have: "Omen of Sanctification", market: "", avail: [], noStock: true},
    {file: "sinistral-erasure-for-sinistral-annulment", want: "Omen of Sinistral Erasure", have: "Omen of Sinistral Annulment", market: "1:1.50"
        , avail: [["1:1.50", "4"], ["1:2", "11"]]},
    {file: "sinistral-annulment-for-sinistral-erasure", want: "Omen of Sinistral Annulment", have: "Omen of Sinistral Erasure", market: "1:2"
        , avail: [["1:2", "7"]]},
    {file: "protective-alloy-for-runefather-alloy-no-stock", want: "Protective Alloy", have: "The Runefather's Alloy", market: "", avail: [], noStock: true},
    {file: "runefather-alloy-for-protective-alloy-no-stock", want: "The Runefather's Alloy", have: "Protective Alloy", market: "", avail: [], noStock: true},
    {file: "warding-reinforcement-for-ancient-extraction-no-stock", want: "Warding Rune of Reinforcement", have: "Ancient Rune of Extraction", market: "", avail: [], noStock: true},
    {file: "ancient-extraction-for-warding-reinforcement-no-stock", want: "Ancient Rune of Extraction", have: "Warding Rune of Reinforcement", market: "", avail: [], noStock: true},
    {file: "warding-nourishment-for-warding-obsession-no-stock", want: "Warding Rune of Nourishment", have: "Warding Rune of Obsession", market: "", avail: [], noStock: true},
    {file: "warding-obsession-for-warding-nourishment-no-stock", want: "Warding Rune of Obsession", have: "Warding Rune of Nourishment", market: "", avail: [], noStock: true},
    {file: "warding-obsession-for-warding-nourishment-b-no-stock", want: "Warding Rune of Obsession", have: "Warding Rune of Nourishment", market: "", avail: [], noStock: true},
    {file: "warding-nourishment-for-warding-obsession-b-no-stock", want: "Warding Rune of Nourishment", have: "Warding Rune of Obsession", market: "", avail: [], noStock: true},
    {file: "ancient-retaliation-for-warding-hollowing-no-stock", want: "Ancient Rune of Retaliation", have: "Warding Rune of Hollowing", market: "", avail: [], noStock: true},
    {file: "warding-hollowing-for-ancient-retaliation-no-stock", want: "Warding Rune of Hollowing", have: "Ancient Rune of Retaliation", market: "", avail: [], noStock: true},
    {file: "greatwolf-claws-for-seske-archery-no-stock", want: "The Greatwolf's Rune of Claws", have: "Countess Seske's Rune of Archery", market: "", avail: [], noStock: true},
    {file: "seske-archery-for-greatwolf-claws-no-stock", want: "Countess Seske's Rune of Archery", have: "The Greatwolf's Rune of Claws", market: "", avail: [], noStock: true},
    {file: "greater-alacrity-rune-for-farrul-grace-no-stock", want: "Greater Rune of Alacrity", have: "Farrul's Rune of Grace", market: "", avail: [], noStock: true},
    {file: "farrul-grace-for-greater-alacrity-rune-no-stock", want: "Farrul's Rune of Grace", have: "Greater Rune of Alacrity", market: "", avail: [], noStock: true},
    {file: "ancient-animosity-for-girt-wildness-no-stock", want: "Ancient Rune of Animosity", have: "Thane Girt's Rune of Wildness", market: "", avail: [], noStock: true},
    {file: "girt-wildness-for-ancient-animosity-no-stock", want: "Thane Girt's Rune of Wildness", have: "Ancient Rune of Animosity", market: "", avail: [], noStock: true},
    {file: "cadigan-for-emergent-protection-no-stock", want: "Cadigan's Epiphany", have: "Emergent Protection", market: "", avail: [], noStock: true},
    {file: "emergent-protection-for-cadigan-no-stock", want: "Emergent Protection", have: "Cadigan's Epiphany", market: "", avail: [], noStock: true},
    {file: "dextral-crystallisation-for-catalysing-exaltation-no-stock", want: "Omen of Dextral Crystallisation", have: "Omen of Catalysing Exaltation", market: "", avail: [], noStock: true},
    {file: "catalysing-exaltation-for-dextral-crystallisation-no-stock", want: "Omen of Catalysing Exaltation", have: "Omen of Dextral Crystallisation", market: "", avail: [], noStock: true},
    {file: "sinistral-erasure-for-bartering-no-stock", want: "Omen of Sinistral Erasure", have: "Omen of Bartering", market: "", avail: [], noStock: true},
    {file: "bartering-for-sinistral-erasure-no-stock", want: "Omen of Bartering", have: "Omen of Sinistral Erasure", market: "", avail: [], noStock: true},
    {file: "ancient-potent-melancholy-for-ancient-diluted-ire-no-stock", want: "Ancient Potent Liquid Melancholy", have: "Ancient Diluted Liquid Ire", market: "", avail: [], noStock: true},
    {file: "ancient-diluted-ire-for-ancient-potent-melancholy-no-stock", want: "Ancient Diluted Liquid Ire", have: "Ancient Potent Liquid Melancholy", market: "", avail: [], noStock: true},
    {file: "ancient-potent-contempt-for-potent-ferocity-no-stock", want: "Ancient Potent Liquid Contempt", have: "Potent Liquid Ferocity", market: "", avail: [], noStock: true},
    {file: "potent-ferocity-for-ancient-potent-contempt-no-stock", want: "Potent Liquid Ferocity", have: "Ancient Potent Liquid Contempt", market: "", avail: [], noStock: true},
    {file: "ancient-isolation-for-ancient-suffering-no-stock", want: "Ancient Concentrated Liquid Isolation", have: "Ancient Concentrated Liquid Suffering", market: "", avail: [], noStock: true},
    {file: "ancient-suffering-for-ancient-isolation-no-stock", want: "Ancient Concentrated Liquid Suffering", have: "Ancient Concentrated Liquid Isolation", market: "", avail: [], noStock: true},
    {file: "paranoia-for-ancient-diluted-guilt-no-stock", want: "Liquid Paranoia", have: "Ancient Diluted Liquid Guilt", market: "", avail: [], noStock: true},
    {file: "ancient-diluted-guilt-for-paranoia-no-stock", want: "Ancient Diluted Liquid Guilt", have: "Liquid Paranoia", market: "", avail: [], noStock: true},
    {file: "ancient-diluted-guilt-for-diluted-greed-no-stock", want: "Ancient Diluted Liquid Guilt", have: "Diluted Liquid Greed", market: "", avail: [], noStock: true},
    {file: "diluted-greed-for-ancient-diluted-guilt-no-stock", want: "Diluted Liquid Greed", have: "Ancient Diluted Liquid Guilt", market: "", avail: [], noStock: true},
    {file: "uhtred-chalice-for-medved-circle-no-stock", want: "Uhtred's Crest of the Chalice", have: "Medved's Crest of the Circle", market: "", avail: [], noStock: true},
    {file: "medved-circle-for-uhtred-chalice", want: "Medved's Crest of the Circle", have: "Uhtred's Crest of the Chalice", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "liquid-verisium-for-exceptional-verisium-no-stock", want: "Liquid Verisium", have: "Exceptional Verisium", market: "", avail: [], noStock: true},
    {file: "exceptional-verisium-for-liquid-verisium-no-stock", want: "Exceptional Verisium", have: "Liquid Verisium", market: "", avail: [], noStock: true},
    {file: "olroth-sun-for-medved-circle-no-stock", want: "Olroth's Crest of the Sun", have: "Medved's Crest of the Circle", market: "", avail: [], noStock: true},
    {file: "medved-circle-for-olroth-sun-no-stock", want: "Medved's Crest of the Circle", have: "Olroth's Crest of the Sun", market: "", avail: [], noStock: true},
    {file: "perfect-flux-for-blazing-flux-no-stock", want: "Perfect Flux", have: "Blazing Flux", market: "", avail: [], noStock: true},
    {file: "blazing-flux-for-perfect-flux", want: "Blazing Flux", have: "Perfect Flux", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "refined-chayula-for-refined-necrotic-no-stock", want: "Refined Chayula's Catalyst", have: "Refined Necrotic Catalyst", market: "", avail: [], noStock: true},
    {file: "refined-necrotic-for-refined-chayula-no-stock", want: "Refined Necrotic Catalyst", have: "Refined Chayula's Catalyst", market: "", avail: [], noStock: true},
    {file: "refined-carapace-for-refined-tul-no-stock", want: "Refined Carapace Catalyst", have: "Refined Tul's Catalyst", market: "", avail: [], noStock: true},
    {file: "refined-tul-for-refined-carapace-no-stock", want: "Refined Tul's Catalyst", have: "Refined Carapace Catalyst", market: "", avail: [], noStock: true},
    {file: "sibilant-for-refined-chayula-no-stock", want: "Sibilant Catalyst", have: "Refined Chayula's Catalyst", market: "", avail: [], noStock: true},
    {file: "refined-chayula-for-sibilant-no-stock", want: "Refined Chayula's Catalyst", have: "Sibilant Catalyst", market: "", avail: [], noStock: true},
    {file: "chayula-for-tul-catalyst", want: "Chayula's Catalyst", have: "Tul's Catalyst", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "tul-for-chayula-catalyst-no-stock", want: "Tul's Catalyst", have: "Chayula's Catalyst", market: "", avail: [], noStock: true},
    {file: "xoph-for-esh-catalyst-no-stock", want: "Xoph's Catalyst", have: "Esh's Catalyst", market: "", avail: [], noStock: true},
    {file: "esh-for-xoph-catalyst-no-stock", want: "Esh's Catalyst", have: "Xoph's Catalyst", market: "", avail: [], noStock: true},
    {file: "blackblooded-for-sinistral-necromancy-no-stock", want: "Omen of the Blackblooded", have: "Omen of Sinistral Necromancy", market: "", avail: [], noStock: true},
    {file: "sinistral-necromancy-for-blackblooded-no-stock", want: "Omen of Sinistral Necromancy", have: "Omen of the Blackblooded", market: "", avail: [], noStock: true},
    {file: "extraction-for-ancient-infuser-no-stock", want: "Orb of Extraction", have: "Ancient Infuser", market: "", avail: [], noStock: true},
    {file: "ancient-infuser-for-extraction-no-stock", want: "Ancient Infuser", have: "Orb of Extraction", market: "", avail: [], noStock: true},
    {file: "vaal-infuser-for-core-destabiliser-no-stock", want: "Vaal Catalysing Infuser", have: "Core Destabiliser", market: "", avail: [], noStock: true},
    {file: "core-destabiliser-for-vaal-infuser-no-stock", want: "Core Destabiliser", have: "Vaal Catalysing Infuser", market: "", avail: [], noStock: true},
    {file: "light-for-liege-no-stock", want: "Omen of Light", have: "Omen of the Liege", market: "", avail: [], noStock: true},
    {file: "liege-for-light", want: "Omen of the Liege", have: "Omen of Light", market: "3.33:1"
        , avail: [["3.33:1", "10"]]},
    {file: "sovereign-for-putrefaction-no-stock", want: "Omen of the Sovereign", have: "Omen of Putrefaction", market: "", avail: [], noStock: true},
    {file: "putrefaction-for-sovereign-no-stock", want: "Omen of Putrefaction", have: "Omen of the Sovereign", market: "", avail: [], noStock: true},
    ; Catalysts, liquid emotions, omens, the King's fragments, Ritual, Expedition, Breach and Delirium items
    {file: "necrotic-for-carapace-catalyst-no-stock", want: "Necrotic Catalyst", have: "Carapace Catalyst", market: "", avail: [], noStock: true},
    {file: "carapace-for-necrotic-catalyst-no-stock", want: "Carapace Catalyst", have: "Necrotic Catalyst", market: "", avail: [], noStock: true},
    {file: "ancient-fear-for-isolation", want: "Ancient Concentrated Liquid Fear", have: "Concentrated Liquid Isolation", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "isolation-for-ancient-fear-no-stock", want: "Concentrated Liquid Isolation", have: "Ancient Concentrated Liquid Fear", market: "", avail: [], noStock: true},
    {file: "ancient-diluted-greed-for-concentrated-fear-no-stock", want: "Ancient Diluted Liquid Greed", have: "Concentrated Liquid Fear", market: "", avail: [], noStock: true},
    {file: "concentrated-fear-for-ancient-diluted-greed-no-stock", want: "Concentrated Liquid Fear", have: "Ancient Diluted Liquid Greed", market: "", avail: [], noStock: true},
    {file: "potent-ferocity-for-envy-no-stock", want: "Potent Liquid Ferocity", have: "Liquid Envy", market: "", avail: [], noStock: true},
    {file: "envy-for-potent-ferocity-no-stock", want: "Liquid Envy", have: "Potent Liquid Ferocity", market: "", avail: [], noStock: true},
    {file: "ancient-potent-ferocity-for-ancient-diluted-greed-no-stock", want: "Ancient Potent Liquid Ferocity", have: "Ancient Diluted Liquid Greed", market: "", avail: [], noStock: true},
    {file: "ancient-diluted-greed-for-ancient-potent-ferocity-no-stock", want: "Ancient Diluted Liquid Greed", have: "Ancient Potent Liquid Ferocity", market: "", avail: [], noStock: true},
    {file: "dextral-annulment-for-sinistral-exaltation-no-stock", want: "Omen of Dextral Annulment", have: "Omen of Sinistral Exaltation", market: "", avail: [], noStock: true},
    {file: "sinistral-exaltation-for-dextral-annulment-no-stock", want: "Omen of Sinistral Exaltation", have: "Omen of Dextral Annulment", market: "", avail: [], noStock: true},
    {file: "hunt-for-answered-prayers-no-stock", want: "Omen of the Hunt", have: "Omen of Answered Prayers", market: "", avail: [], noStock: true},
    {file: "answered-prayers-for-hunt-no-stock", want: "Omen of Answered Prayers", have: "Omen of the Hunt", market: "", avail: [], noStock: true},
    {file: "reinforcements-for-secret-compartments-no-stock", want: "Omen of Reinforcements", have: "Omen of Secret Compartments", market: "", avail: [], noStock: true},
    {file: "secret-compartments-for-reinforcements-no-stock", want: "Omen of Secret Compartments", have: "Omen of Reinforcements", market: "", avail: [], noStock: true},
    {file: "head-of-king-for-audience-no-stock", want: "Head of the King", have: "An Audience with the King", market: "", avail: [], noStock: true},
    {file: "audience-for-head-of-king", want: "An Audience with the King", have: "Head of the King", market: "3:1"
        , avail: [["3:1", "3"], ["2:1", "2"], ["1.50:1", "6"], ["1:1", "28"]]},
    {file: "sacred-bloom-for-resurgence-no-stock", want: "Sacred Bloom", have: "Omen of Resurgence", market: "", avail: [], noStock: true},
    {file: "resurgence-for-sacred-bloom-no-stock", want: "Omen of Resurgence", have: "Sacred Bloom", market: "", avail: [], noStock: true},
    {file: "triskelion-reforged-for-logbook-no-stock", want: "The Triskelion Reforged", have: "Expedition Logbook", market: "", avail: [], noStock: true},
    {file: "logbook-for-triskelion-reforged-no-stock", want: "Expedition Logbook", have: "The Triskelion Reforged", market: "", avail: [], noStock: true},
    {file: "shattered-triskelion-for-triskelion-reforged-no-stock", want: "Shattered Triskelion", have: "The Triskelion Reforged", market: "", avail: [], noStock: true},
    {file: "triskelion-reforged-for-shattered-triskelion-no-stock", want: "The Triskelion Reforged", have: "Shattered Triskelion", market: "", avail: [], noStock: true},
    {file: "breachstone-for-breach-splinter-no-stock", want: "Breachstone", have: "Breach Splinter", market: "", avail: [], noStock: true},
    {file: "breach-splinter-for-breachstone", want: "Breach Splinter", have: "Breachstone", market: "10:1"
        , avail: [["10:1", "40"], ["2:1", "20"]]},
    {file: "simulacrum-splinter-for-simulacrum", want: "Simulacrum Splinter", have: "Simulacrum", market: "30:1"
        , avail: [["30:1", "90"], ["13:1", "13"], ["1:5", "1"]]},
    {file: "simulacrum-for-simulacrum-splinter-no-stock", want: "Simulacrum", have: "Simulacrum Splinter", market: "", avail: [], noStock: true},
    {file: "raven-reflection-for-raven-shard-no-stock", want: "Raven's Reflection", have: "Raven-Touched Shard", market: "", avail: [], noStock: true},
    {file: "raven-shard-for-raven-reflection-no-stock", want: "Raven-Touched Shard", have: "Raven's Reflection", market: "", avail: [], noStock: true},
    ; Every level of the Spirit (4 to 20), Support and Skill Gems, each pair both ways: the level's digits
    {file: "spirit-gem-4-for-5-no-stock", want: "Uncut Spirit Gem (Level 4)", have: "Uncut Spirit Gem (Level 5)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-5-for-4-no-stock", want: "Uncut Spirit Gem (Level 5)", have: "Uncut Spirit Gem (Level 4)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-6-for-7-no-stock", want: "Uncut Spirit Gem (Level 6)", have: "Uncut Spirit Gem (Level 7)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-7-for-6-no-stock", want: "Uncut Spirit Gem (Level 7)", have: "Uncut Spirit Gem (Level 6)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-8-for-9-no-stock", want: "Uncut Spirit Gem (Level 8)", have: "Uncut Spirit Gem (Level 9)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-9-for-8", want: "Uncut Spirit Gem (Level 9)", have: "Uncut Spirit Gem (Level 8)", market: "1:1"
        , avail: [["1:1", "2"]]},
    {file: "spirit-gem-10-for-11-no-stock", want: "Uncut Spirit Gem (Level 10)", have: "Uncut Spirit Gem (Level 11)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-11-for-10-no-stock", want: "Uncut Spirit Gem (Level 11)", have: "Uncut Spirit Gem (Level 10)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-12-for-13-no-stock", want: "Uncut Spirit Gem (Level 12)", have: "Uncut Spirit Gem (Level 13)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-13-for-12-no-stock", want: "Uncut Spirit Gem (Level 13)", have: "Uncut Spirit Gem (Level 12)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-14-for-15-no-stock", want: "Uncut Spirit Gem (Level 14)", have: "Uncut Spirit Gem (Level 15)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-15-for-14", want: "Uncut Spirit Gem (Level 15)", have: "Uncut Spirit Gem (Level 14)", market: "1:2"
        , avail: [["1:2", "3"]]},
    {file: "spirit-gem-16-for-17-no-stock", want: "Uncut Spirit Gem (Level 16)", have: "Uncut Spirit Gem (Level 17)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-17-for-16", want: "Uncut Spirit Gem (Level 17)", have: "Uncut Spirit Gem (Level 16)", market: "1:5"
        , avail: [["1:5", "8"]]},
    {file: "spirit-gem-18-for-19-no-stock", want: "Uncut Spirit Gem (Level 18)", have: "Uncut Spirit Gem (Level 19)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-19-for-18-no-stock", want: "Uncut Spirit Gem (Level 19)", have: "Uncut Spirit Gem (Level 18)", market: "", avail: [], noStock: true},
    {file: "spirit-gem-20-for-support-gem-1-no-stock", want: "Uncut Spirit Gem (Level 20)", have: "Uncut Support Gem (Level 1)", market: "", avail: [], noStock: true},
    {file: "support-gem-1-for-spirit-gem-20", want: "Uncut Support Gem (Level 1)", have: "Uncut Spirit Gem (Level 20)", market: "1:1"
        , avail: [["1:1", "1"]]},
    {file: "support-gem-2-for-3", want: "Uncut Support Gem (Level 2)", have: "Uncut Support Gem (Level 3)", market: "2:1"
        , avail: [["2:1", "6"], ["1:1", "6"], ["1:10", "1"]]},
    {file: "support-gem-3-for-2-no-stock", want: "Uncut Support Gem (Level 3)", have: "Uncut Support Gem (Level 2)", market: "", avail: [], noStock: true},
    {file: "support-gem-4-for-5-no-stock-b", want: "Uncut Support Gem (Level 4)", have: "Uncut Support Gem (Level 5)", market: "", avail: [], noStock: true},
    {file: "support-gem-5-for-4-b", want: "Uncut Support Gem (Level 5)", have: "Uncut Support Gem (Level 4)", market: "1:8"
        , avail: [["1:8", "2"]]},
    {file: "skill-gem-1-for-2-no-stock-b", want: "Uncut Skill Gem (Level 1)", have: "Uncut Skill Gem (Level 2)", market: "", avail: [], noStock: true},
    {file: "skill-gem-2-for-1-no-stock-b", want: "Uncut Skill Gem (Level 2)", have: "Uncut Skill Gem (Level 1)", market: "", avail: [], noStock: true},
    {file: "skill-gem-3-for-4-no-stock-b", want: "Uncut Skill Gem (Level 3)", have: "Uncut Skill Gem (Level 4)", market: "", avail: [], noStock: true},
    {file: "skill-gem-4-for-3-no-stock-b", want: "Uncut Skill Gem (Level 4)", have: "Uncut Skill Gem (Level 3)", market: "", avail: [], noStock: true},
    {file: "skill-gem-5-for-6-no-stock-b", want: "Uncut Skill Gem (Level 5)", have: "Uncut Skill Gem (Level 6)", market: "", avail: [], noStock: true},
    {file: "skill-gem-6-for-5-no-stock-b", want: "Uncut Skill Gem (Level 6)", have: "Uncut Skill Gem (Level 5)", market: "", avail: [], noStock: true},
    {file: "skill-gem-7-for-8-no-stock-b", want: "Uncut Skill Gem (Level 7)", have: "Uncut Skill Gem (Level 8)", market: "", avail: [], noStock: true},
    {file: "skill-gem-8-for-7-b", want: "Uncut Skill Gem (Level 8)", have: "Uncut Skill Gem (Level 7)", market: "1:2"
        , avail: [["1:2", "2"]]},
    {file: "skill-gem-9-for-10-b", want: "Uncut Skill Gem (Level 9)", have: "Uncut Skill Gem (Level 10)", market: "1:5"
        , avail: [["1:5", "1"]]},
    {file: "skill-gem-10-for-9-no-stock-b", want: "Uncut Skill Gem (Level 10)", have: "Uncut Skill Gem (Level 9)", market: "", avail: [], noStock: true},
    {file: "skill-gem-11-for-12-no-stock-c", want: "Uncut Skill Gem (Level 11)", have: "Uncut Skill Gem (Level 12)", market: "", avail: [], noStock: true},
    {file: "skill-gem-12-for-11-no-stock", want: "Uncut Skill Gem (Level 12)", have: "Uncut Skill Gem (Level 11)", market: "", avail: [], noStock: true},
    {file: "skill-gem-13-for-14-no-stock", want: "Uncut Skill Gem (Level 13)", have: "Uncut Skill Gem (Level 14)", market: "", avail: [], noStock: true},
    {file: "skill-gem-14-for-13-no-stock-b", want: "Uncut Skill Gem (Level 14)", have: "Uncut Skill Gem (Level 13)", market: "", avail: [], noStock: true},
    {file: "skill-gem-15-for-16", want: "Uncut Skill Gem (Level 15)", have: "Uncut Skill Gem (Level 16)", market: "5:1"
        , avail: [["5:1", "10"]]},
    {file: "skill-gem-16-for-15-no-stock-b", want: "Uncut Skill Gem (Level 16)", have: "Uncut Skill Gem (Level 15)", market: "", avail: [], noStock: true},
    {file: "skill-gem-17-for-18-no-stock", want: "Uncut Skill Gem (Level 17)", have: "Uncut Skill Gem (Level 18)", market: "", avail: [], noStock: true},
    {file: "skill-gem-18-for-17-no-stock-b", want: "Uncut Skill Gem (Level 18)", have: "Uncut Skill Gem (Level 17)", market: "", avail: [], noStock: true},
    {file: "skill-gem-19-for-20-no-stock-b", want: "Uncut Skill Gem (Level 19)", have: "Uncut Skill Gem (Level 20)", market: "", avail: [], noStock: true},
    {file: "skill-gem-20-for-19-no-stock-b", want: "Uncut Skill Gem (Level 20)", have: "Uncut Skill Gem (Level 19)", market: "", avail: [], noStock: true}
]

ScreenReaderKeyboardTests := [["NameFromLetters in a group of items sharing a picture", Test_NameInGroup],
    ["Keyboard and mouse: the letters pick in a group, or ask", Test_KeyNames],
    ["The tier badge: II on a Greater orb, III on a Perfect one, none on the base orb", Test_KeyBadges],
    ["TierFilter: the badge narrows a group to its tier, and leaves other groups alone", Test_TierFilter]]
for screen in KeyScreens
    ScreenReaderKeyboardTests.Push([screen.file ": the layout, Market Ratio and the popup list", Test_KeyNumbers.Bind(screen)])
for screen in KeyScreens
    if (screen.want != "Click to Select" || screen.have != "Click to Select")
        ScreenReaderKeyboardTests.Push([screen.file ": item pictures and names", Test_IconKeyNames.Bind(screen)])

; ================================================================ tests

; The layout told apart by its "I Want" label; Market Ratio, or "No Stock" in its place; each row of the popup list as
; ReadRows reads it (ratio and stock), none from the order fields. With "No Stock", ReadKeyLayout reads no rows.
Test_KeyNumbers(screen) {
    frame := LoadScreen(screen.file, KeyScreenFolder)
    try {
        ExpectTrue(LooksLike(frame, KeyBoxAt("label"), KeyLabelPrint, 1), "the I Want label: this layout")
        for side in ["want", "have"]                ; "Click to Select" is dim: no bright text, no item chosen
            Expect(!NamePrint(frame, KeyBoxAt(side), 1), screen.%side% = "Click to Select", side ": no item chosen")
        Expect(ReadNumbers(frame, KeyBoxAt("market"), 1), screen.market, "Market Ratio")
        noStock := screen.HasOwnProp("noStock")
        Expect(LooksLike(frame, KeyBoxAt("market"), NoStockPrint, 1), noStock, "No Stock")
        if noStock
            return
        rows := ReadRows(frame, KeyBoxAt("avail"), KeyBoxAt("availStock"), 1, KeyRowStep, KeyStockCuts)
        Expect(rows.Length, screen.avail.Length, "rows")
        for i, row in screen.avail {
            if (i > rows.Length)
                break
            ratio := StrSplit(row[1], ":")
            ExpectNear(rows[i].a, CleanNumber(ratio[1]), "row " i " ratio, left")
            ExpectNear(rows[i].b, CleanNumber(ratio[2]), "row " i " ratio, right")
            Expect(rows[i].s, CleanNumber(row[2]), "row " i " stock")
        }
    } finally
        DllCall("DeleteObject", "ptr", frame)
}

; A group (the items sharing a picture): one name is the answer; a clear reading picks in it; a level is named when the
; letters spell it exactly, else asked about, offering the group alone. Typed readings, as ReadLetters gives them.
Test_NameInGroup() {
    global KnownNames := ["Chaos Orb", "Greater Chaos Orb", "Perfect Chaos Orb", "Divine Orb"], Asked := []
    print := {name: "", width: 0, grid: ""}, chaos := ["Chaos Orb", "Greater Chaos Orb", "Perfect Chaos Orb"]
    Expect(NameFromLetters({text: "D?V?HO OFB", average: 90, worst: 300}, "I Have", print, 1080, ["Divine Orb"])
        , "Divine Orb", "a group of one is the answer")
    Expect(NameFromLetters({text: "GREATER CHAOS ORB", average: 10, worst: 20}, "Buying", print, 1080, chaos)
        , "Greater Chaos Orb", "a clear reading")
    Expect(NameFromLetters({text: "CHROS OFB", average: 90, worst: 300}, "I Want", print, 1080, chaos)
        , "Chaos Orb", "a poor reading, far closer to one name of the group")
    Expect(Asked.Length, 0, "nothing asked so far")
    flux := ["Thaumaturgic Flux (Level 7)", "Thaumaturgic Flux (Level 17)"]
    Expect(NameFromLetters({text: "THAUMATURGIC FLUX (LEVEL 17)", average: 10, worst: 20}, "Buying", print, 1080, flux)
        , "Thaumaturgic Flux (Level 17)", "a level spelled exactly: named")   ; not asked (a user decision)
    Expect(Asked.Length, 0, "not asked")
    Expect(NameFromLetters({text: "THAUMATURGIC FLUX (LEVEL 1T)", average: 90, worst: 300}, "Buying", print, 1080, flux)
        , "", "a level misread: asked")
    Expect(Asked.Length, 1, "asked once")
    Expect(Asked[1].names, flux, "offering the group alone")
    Expect(Asked[1].suggestion, "Thaumaturgic Flux (Level 17)", "best guess filled in")
    KnownNames := [], Asked := []
}

; The letters really read from the keyboard-and-mouse pictures, whose font the letter shapes fit poorly: the Chaos Orb
; group is still told apart; the two-line Zarokh key reads too poorly to pick among the keys, so the keys are offered.
Test_KeyNames() {
    global KnownNames := [], Asked := []
    print := {name: "", width: 0, grid: ""}, chaos := ["Chaos Orb", "Greater Chaos Orb", "Perfect Chaos Orb"]
    keys := ["Zarokh's Reliquary Key: Against the Darkness", "Zarokh's Reliquary Key: Temporalis"
        , "Zarokh's Reliquary Key: Blessed Bonds", "Zarokh's Reliquary Key: Sandstorm Visage"
        , "Zarokh's Reliquary Key: Sekhema's Resolve"]
    for screen in [["chaos-for-divine", "want"], ["divine-for-chaos", "have"]] {
        frame := LoadScreen(screen[1], KeyScreenFolder)
        try
            seen := ReadLetters(frame, KeyBoxAt(screen[2]), 1)
        finally
            DllCall("DeleteObject", "ptr", frame)
        Expect(NameFromLetters(seen, "I Want", print, 1080, chaos), "Chaos Orb", screen[1] ": " seen.text)
    }
    Expect(Asked.Length, 0, "nothing asked for the Chaos Orb")
    frame := LoadScreen("divine-for-zarokh-key-no-list", KeyScreenFolder)
    try
        seen := ReadLetters(frame, KeyBoxAt("have"), 1)
    finally
        DllCall("DeleteObject", "ptr", frame)
    Expect(NameFromLetters(seen, "I Have", print, 1080, keys), "", "the key: asked (" seen.text ")")
    Expect(Asked.Length, 1, "asked once")
    Expect(Asked[1].names, keys, "offering the keys alone")
    KnownNames := [], Asked := []
}

; The tiered and base orbs of the keyboard-and-mouse pictures (BadgeMisreads).
Test_KeyBadges() => Expect(BadgeMisreads(KeyScreens, "keyboard"), "", "badges")

; Groups as IconGroup finds them (from the saved pictures): an orb with its tiers, which share its art; runes of one tier,
; which have their own art and no badge.
Test_TierFilter() {
    regal := ["Regal Orb", "Greater Regal Orb", "Perfect Regal Orb"]
    runes := ["Greater Iron Rune", "Greater Resolve Rune", "Greater Stone Rune"]
    Expect(TierFilter(regal, 2)[1], "Greater Regal Orb", "II: Greater")
    Expect(TierFilter(regal, 2).Length, 1, "II: Greater alone")
    Expect(TierFilter(regal, 3)[1], "Perfect Regal Orb", "III: Perfect")
    Expect(TierFilter(regal, 0)[1], "Regal Orb", "no badge: the base orb")
    Expect(TierFilter(regal, 0).Length, 1, "no badge: the base orb alone")
    Expect(Joined(TierFilter(runes, 0)), Joined(runes), "runes: no badge, no base in the group, kept")
    Expect(Joined(TierFilter(regal, 1)), Joined(regal), "another count (a gem's level): kept")
    Expect(TierFilter(["Divine Orb"], 3)[1], "Divine Orb", "nothing of that tier: kept")
}

; The whole of ReadName with the real item list and icons (UseContent), on a font the letters fit poorly: each name is
; in its picture's group (with the tier badge), then named right, or asked about with the right name among those
; offered; never named wrongly. A level is named from its digits (KeyLevel), never asked about.
Test_IconKeyNames(screen) {
    UseContent()
    global Asked := []
    frame := LoadScreen(screen.file, KeyScreenFolder)
    try
        for side in [["want", screen.want], ["have", screen.have]] {
            if (side[2] = "Click to Select")
                continue
            box := KeyBoxAt(side[1]), icon := IconBox(box, IconOffsets["keyboard"], 1)
            group := IconGroup(frame, icon)
            ExpectTrue(InGroup(side[2], group), side[1] ": " side[2] " among the picture's " group.Length " names")
            name := ReadName(frame, box, icon, side[1], 1080, , , true)
            if HasLevel(side[2])                        ; read from its digits (KeyLevel), not asked (a user decision)
                ExpectTrue(name = side[2] && !Asked.Length, side[1] ": the level named " name ", expected " side[2])
            else if (name = "")
                ExpectTrue(Asked.Length && InGroup(side[2], Asked[-1].names), side[1] ": " side[2] " among the names offered")
            else
                ExpectTrue(name = side[2], side[1] ": named " name ", expected " side[2])
            Asked := []
        }
    finally
        DllCall("DeleteObject", "ptr", frame)
}
