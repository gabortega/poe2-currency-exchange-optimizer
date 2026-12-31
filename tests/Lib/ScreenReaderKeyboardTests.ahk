; ScreenReaderKeyboardTests.ahk  -  tests for src\Lib\Screen\ on saved pictures of the keyboard-and-mouse layout
; Not a program of its own: tests\RunCoreTests.ahk includes it. Each picture in tests\fixtures\exchange\keyboard is cut from a
; 1920x1080 screenshot at KeyboardCropX, KeyboardCropY (both name fields with their pictures, Market Ratio and the popup list); the
; PNG files hold the picture only, no metadata. The expected values are what the screenshot shows.

#Requires AutoHotkey v2.0

#Include "%A_LineFile%\..\ScreenShared.ahk"

; The keyboard-and-mouse layout (tests\fixtures\exchange\keyboard, cut at KeyboardCropX, KeyboardCropY): names as the game
; writes them, Market Ratio, and the rows of the popup list that shows while the mouse is over Market Ratio. Without the
; popup (the "-no-list" pictures) the order fields are there instead, and no row may be read from them.
global KeyboardScreens := [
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
    ; The same pair: Market Ratio still "Retrieving Info...", neither a ratio nor No Stock, and no list;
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
    {file: "skill-gem-20-for-19-no-stock-b", want: "Uncut Skill Gem (Level 20)", have: "Uncut Skill Gem (Level 19)", market: "", avail: [], noStock: true},
    ; Reliquary keys: No Stock; read with the keyboard font's own letters (KeyboardGlyphs.h), none built from these
    {file: "weathered-crisis-for-azmeri-key-no-stock", want: "Weathered Crisis Fragment", have: "Azmeri Reliquary Key", market: "", avail: [], noStock: true},
    {file: "azmeri-key-for-weathered-crisis-no-stock", want: "Azmeri Reliquary Key", have: "Weathered Crisis Fragment", market: "", avail: [], noStock: true},
    {file: "xesht-key-for-twilight-key-no-stock", want: "Xesht's Reliquary Key", have: "Twilight Reliquary Key", market: "", avail: [], noStock: true},
    {file: "twilight-key-for-xesht-key-no-stock", want: "Twilight Reliquary Key", have: "Xesht's Reliquary Key", market: "", avail: [], noStock: true},
    {file: "ritualistic-key-for-trialmaster-key-no-stock", want: "Ritualistic Reliquary Key", have: "The Trialmaster's Reliquary Key", market: "", avail: [], noStock: true},
    {file: "trialmaster-key-for-ritualistic-key-no-stock", want: "The Trialmaster's Reliquary Key", have: "Ritualistic Reliquary Key", market: "", avail: [], noStock: true},
    {file: "tangmazu-key-for-olroth-key-no-stock", want: "Tangmazu's Reliquary Key", have: "Olroth's Reliquary Key", market: "", avail: [], noStock: true},
    {file: "olroth-key-for-tangmazu-key-no-stock", want: "Olroth's Reliquary Key", have: "Tangmazu's Reliquary Key", market: "", avail: [], noStock: true},
    {file: "zarokh-darkness-for-arbiter-key-no-stock", want: "Zarokh's Reliquary Key: Against the Darkness", have: "The Arbiter's Reliquary Key", market: "", avail: [], noStock: true},
    {file: "arbiter-key-for-zarokh-darkness-no-stock", want: "The Arbiter's Reliquary Key", have: "Zarokh's Reliquary Key: Against the Darkness", market: "", avail: [], noStock: true},
    {file: "zarokh-blessed-bonds-for-sandstorm-no-stock", want: "Zarokh's Reliquary Key: Blessed Bonds", have: "Zarokh's Reliquary Key: Sandstorm Visage", market: "", avail: [], noStock: true},
    {file: "zarokh-sandstorm-for-blessed-bonds-no-stock", want: "Zarokh's Reliquary Key: Sandstorm Visage", have: "Zarokh's Reliquary Key: Blessed Bonds", market: "", avail: [], noStock: true},
    {file: "zarokh-sekhema-for-temporalis-no-stock", want: "Zarokh's Reliquary Key: Sekhema's Resolve", have: "Zarokh's Reliquary Key: Temporalis", market: "", avail: [], noStock: true},
    {file: "zarokh-temporalis-for-sekhema-no-stock", want: "Zarokh's Reliquary Key: Temporalis", have: "Zarokh's Reliquary Key: Sekhema's Resolve", market: "", avail: [], noStock: true},
    ; Zarokh keys side by side: their names' sizes and offsets, which the drawings follow
    {file: "zarokh-sekhema-for-darkness-no-stock", want: "Zarokh's Reliquary Key: Sekhema's Resolve", have: "Zarokh's Reliquary Key: Against the Darkness", market: "", avail: [], noStock: true},
    {file: "zarokh-darkness-for-sekhema-no-stock", want: "Zarokh's Reliquary Key: Against the Darkness", have: "Zarokh's Reliquary Key: Sekhema's Resolve", market: "", avail: [], noStock: true},
    {file: "zarokh-sandstorm-for-sekhema-no-stock", want: "Zarokh's Reliquary Key: Sandstorm Visage", have: "Zarokh's Reliquary Key: Sekhema's Resolve", market: "", avail: [], noStock: true},
    {file: "zarokh-sekhema-for-sandstorm-no-stock", want: "Zarokh's Reliquary Key: Sekhema's Resolve", have: "Zarokh's Reliquary Key: Sandstorm Visage", market: "", avail: [], noStock: true},
    ; 30 December: runes side by side, most of them with no trades
    {file: "greater-leadership-for-greater-tithing-no-stock", want: "Greater Rune of Leadership", have: "Greater Rune of Tithing", market: "", avail: [], noStock: true},
    {file: "greater-tithing-for-greater-leadership-no-stock", want: "Greater Rune of Tithing", have: "Greater Rune of Leadership", market: "", avail: [], noStock: true},
    {file: "greater-nobility-for-greater-alacrity", want: "Greater Rune of Nobility", have: "Greater Rune of Alacrity", market: "1:1", avail: [["1:1", "1"]]},
    {file: "greater-alacrity-for-greater-nobility-no-stock", want: "Greater Rune of Alacrity", have: "Greater Rune of Nobility", market: "", avail: [], noStock: true},
    {file: "thane-myrk-summer-for-farrul-hunt-no-stock", want: "Thane Myrk's Rune of Summer", have: "Farrul's Rune of the Hunt", market: "", avail: [], noStock: true},
    {file: "farrul-hunt-for-thane-myrk-summer-no-stock", want: "Farrul's Rune of the Hunt", have: "Thane Myrk's Rune of Summer", market: "", avail: [], noStock: true},
    {file: "lady-hestra-winter-for-farrul-hunt-no-stock", want: "Lady Hestra's Rune of Winter", have: "Farrul's Rune of the Hunt", market: "", avail: [], noStock: true},
    {file: "farrul-hunt-for-lady-hestra-winter-no-stock", want: "Farrul's Rune of the Hunt", have: "Lady Hestra's Rune of Winter", market: "", avail: [], noStock: true},
    {file: "lady-hestra-winter-for-thane-leld-spring-no-stock", want: "Lady Hestra's Rune of Winter", have: "Thane Leld's Rune of Spring", market: "", avail: [], noStock: true},
    {file: "thane-leld-spring-for-lady-hestra-winter-no-stock", want: "Thane Leld's Rune of Spring", have: "Lady Hestra's Rune of Winter", market: "", avail: [], noStock: true},
    {file: "fenumus-agony-for-thane-girt-wildness-no-stock", want: "Fenumus' Rune of Agony", have: "Thane Girt's Rune of Wildness", market: "", avail: [], noStock: true},
    {file: "thane-girt-wildness-for-fenumus-agony-no-stock", want: "Thane Girt's Rune of Wildness", have: "Fenumus' Rune of Agony", market: "", avail: [], noStock: true},
    {file: "hedgewitch-assandra-wisdom-for-saqawal-sky-no-stock", want: "Hedgewitch Assandra's Rune of Wisdom", have: "Saqawal's Rune of the Sky", market: "", avail: [], noStock: true},
    {file: "saqawal-sky-for-hedgewitch-assandra-wisdom-no-stock", want: "Saqawal's Rune of the Sky", have: "Hedgewitch Assandra's Rune of Wisdom", market: "", avail: [], noStock: true},
    {file: "greatwolf-willpower-for-craiceann-recovery-no-stock", want: "The Greatwolf's Rune of Willpower", have: "Craiceann's Rune of Recovery", market: "", avail: [], noStock: true},
    {file: "craiceann-recovery-for-greatwolf-willpower-no-stock", want: "Craiceann's Rune of Recovery", have: "The Greatwolf's Rune of Willpower", market: "", avail: [], noStock: true},
    {file: "craiceann-warding-for-countess-seske-archery-no-stock", want: "Craiceann's Rune of Warding", have: "Countess Seske's Rune of Archery", market: "", avail: [], noStock: true},
    {file: "countess-seske-archery-for-craiceann-warding-no-stock", want: "Countess Seske's Rune of Archery", have: "Craiceann's Rune of Warding", market: "", avail: [], noStock: true},
    {file: "saqawal-erosion-for-saqawal-memory-no-stock", want: "Saqawal's Rune of Erosion", have: "Saqawal's Rune of Memory", market: "", avail: [], noStock: true},
    {file: "saqawal-memory-for-saqawal-erosion-no-stock", want: "Saqawal's Rune of Memory", have: "Saqawal's Rune of Erosion", market: "", avail: [], noStock: true},
    {file: "greatwolf-claws-for-courtesan-mannan-cruelty-no-stock", want: "The Greatwolf's Rune of Claws", have: "Courtesan Mannan's Rune of Cruelty", market: "", avail: [], noStock: true},
    {file: "courtesan-mannan-cruelty-for-greatwolf-claws-no-stock", want: "Courtesan Mannan's Rune of Cruelty", have: "The Greatwolf's Rune of Claws", market: "", avail: [], noStock: true},
    {file: "fenumus-spinning-for-thane-grannell-mastery-no-stock", want: "Fenumus' Rune of Spinning", have: "Thane Grannell's Rune of Mastery", market: "", avail: [], noStock: true},
    {file: "thane-grannell-mastery-for-fenumus-spinning-no-stock", want: "Thane Grannell's Rune of Mastery", have: "Fenumus' Rune of Spinning", market: "", avail: [], noStock: true},
    {file: "fenumus-draining-for-farrul-grace-no-stock", want: "Fenumus' Rune of Draining", have: "Farrul's Rune of Grace", market: "", avail: [], noStock: true},
    {file: "farrul-grace-for-fenumus-draining", want: "Farrul's Rune of Grace", have: "Fenumus' Rune of Draining", market: "1:1", avail: [["1:1", "1"]]},
    {file: "farrul-chase-for-ancient-splinters-no-stock", want: "Farrul's Rune of the Chase", have: "Ancient Rune of Splinters", market: "", avail: [], noStock: true},
    {file: "ancient-splinters-for-farrul-chase-no-stock", want: "Ancient Rune of Splinters", have: "Farrul's Rune of the Chase", market: "", avail: [], noStock: true},
    {file: "ancient-dueling-for-ancient-titan-no-stock", want: "Ancient Rune of Dueling", have: "Ancient Rune of the Titan", market: "", avail: [], noStock: true},
    {file: "ancient-titan-for-ancient-dueling-no-stock", want: "Ancient Rune of the Titan", have: "Ancient Rune of Dueling", market: "", avail: [], noStock: true},
    {file: "ancient-prowess-for-ancient-shattering-no-stock", want: "Ancient Rune of Prowess", have: "Ancient Rune of Shattering", market: "", avail: [], noStock: true},
    {file: "ancient-shattering-for-ancient-prowess-no-stock", want: "Ancient Rune of Shattering", have: "Ancient Rune of Prowess", market: "", avail: [], noStock: true},
    {file: "ancient-control-for-ancient-discovery-no-stock", want: "Ancient Rune of Control", have: "Ancient Rune of Discovery", market: "", avail: [], noStock: true},
    {file: "ancient-discovery-for-ancient-control-no-stock", want: "Ancient Rune of Discovery", have: "Ancient Rune of Control", market: "", avail: [], noStock: true},
    {file: "ancient-decay-for-ancient-witchcraft-no-stock", want: "Ancient Rune of Decay", have: "Ancient Rune of Witchcraft", market: "", avail: [], noStock: true},
    {file: "ancient-witchcraft-for-ancient-decay-no-stock", want: "Ancient Rune of Witchcraft", have: "Ancient Rune of Decay", market: "", avail: [], noStock: true},
    {file: "ancient-horde-for-ancient-animosity-no-stock", want: "Ancient Rune of the Horde", have: "Ancient Rune of Animosity", market: "", avail: [], noStock: true},
    {file: "ancient-animosity-for-ancient-horde-no-stock", want: "Ancient Rune of Animosity", have: "Ancient Rune of the Horde", market: "", avail: [], noStock: true},
    {file: "ancient-detonation-for-ancient-retaliation-no-stock", want: "Ancient Rune of Detonation", have: "Ancient Rune of Retaliation", market: "", avail: [], noStock: true},
    {file: "ancient-retaliation-for-ancient-detonation-no-stock", want: "Ancient Rune of Retaliation", have: "Ancient Rune of Detonation", market: "", avail: [], noStock: true},
    {file: "hayoxi-heatproofing-for-guatelitzi-endurance-no-stock", want: "Hayoxi's Soul Core of Heatproofing", have: "Guatelitzi's Soul Core of Endurance", market: "", avail: [], noStock: true},
    {file: "guatelitzi-endurance-for-hayoxi-heatproofing-no-stock", want: "Guatelitzi's Soul Core of Endurance", have: "Hayoxi's Soul Core of Heatproofing", market: "", avail: [], noStock: true},
    {file: "citaqualotl-for-citaqualotl-foulness-no-stock", want: "Soul Core of Citaqualotl", have: "Citaqualotl's Soul Core of Foulness", market: "", avail: [], noStock: true},
    {file: "citaqualotl-foulness-for-citaqualotl-no-stock", want: "Citaqualotl's Soul Core of Foulness", have: "Soul Core of Citaqualotl", market: "", avail: [], noStock: true}
]

ScreenReaderKeyboardTests := [["NameFromLetters in a group of items sharing a picture", Test_NameInGroup],
    ["Keyboard names with a box up to six columns off", Test_KeyboardSideways],
    ["Keyboard levels with the start of the line or a digit covered", Test_CoveredLevel],
    ["Keyboard names with a wider baseline search", Test_KeyboardBaselineRange],
    ["Keyboard and mouse: each name and level from the letters alone", Test_KeyboardLetters],
    ["Keyboard and mouse: the names with the box 1 to 3 px higher or lower, read as when aligned", Test_KeyboardShiftedLetters],
    ["Keyboard and mouse: the letters pick in a group, or ask", Test_KeyboardNames],
    ["The tier badge: II on a Greater orb, III on a Perfect one, none on the base orb", Test_KeyboardBadges],
    ["TierFilter: the badge narrows a group to its tier, and leaves other groups alone", Test_TierFilter],
    ["Calibration: boxes calibrated for a window size win, other shapes need them", Test_KeyboardCalibration],
    ["Keyboard: a name's second line reaching the band's last row is a line too", Test_KeyboardSecondLine],
    ["NameScore: a drawing on itself scores 1, on a flat band -2, at the offset it lies", Test_NameScore],
    ["NameFit: NameScore's score and the offset it was found at", Test_NameFit],
    ["An item the drawings don't know: a look-alike passing the lead but drawing ink the screen lacks isn't taken", Test_KeyboardStrayRefuses],
    ["An item list older than the league: the drawings step aside, the letters decide", Test_KeyboardItemsBehindLeague],
    ["A name with an accent (Oisín's Oath) has its drawing under that very name", Test_KeyboardDrawingAccents],
    ["Both pairs of drawings hold every item of the list, levels included; the controller's in Fontin SmallCaps", Test_GamepadNamesComplete],
    ["Every character of the item names has a glyph in KeyboardGlyphs.h", Test_KeyboardGlyphsComplete],
    ["Each word of a drawing sits where the game puts it: no kerning, long names smaller", Test_KeyboardWordPlaces],
    ["Whole names drawn in Fontin: every group the picture leaves, named right", Test_KeyboardDrawings],
    ["InkBox: the box around the pixels over the cut-off, x2 and y2 exclusive; none: x2 <= x1", Test_InkBox],
    ["GrayLevels: a drawing cropped, each pixel's blue through the grey table", Test_GrayLevels],
    ["StrayInk: the largest patch of drawing ink on dark band, 8 neighbours, the drawing where it is placed", Test_StrayInk]]
for screen in KeyboardScreens
    ScreenReaderKeyboardTests.Push([screen.file ": the layout, Market Ratio and the popup list", Test_KeyboardNumbers.Bind(screen)])
for screen in KeyboardScreens
    if (screen.want != "Click to Select" || screen.have != "Click to Select")
        ScreenReaderKeyboardTests.Push([screen.file ": item pictures and names", Test_IconKeyboardNames.Bind(screen)])

; ================================================================ tests

Test_KeyboardSideways() {
    frame := LoadScreen("chaos-for-divine", KeyboardScreenFolder)
    try {
        for side, expected in Map("want", "Chaos Orb", "have", "Divine Orb") {
            base := KeyboardBoxAt(side)
            for dx in [-6, -3, -2, 2, 3, 6] {
                box := {x: base.x + dx, y: base.y, w: base.w, h: base.h}
                Expect(ReadKeyboardLetters(frame, box, 1), expected, side " shifted " dx)
            }
        }
    } finally
        DllCall("DeleteObject", "ptr", frame)
}

Test_CoveredLevel() {
    global Asked
    UseContent()
    box := KeyboardBoxAt("want"), icon := IconBox(box, IconOffsets["keyboard"], 1)
    ; On this line the 1 occupies columns 53..56, the 3 columns 58..64. The closing parenthesis follows at 65.
    for mask in [[0, 15], [0, 22], [0, 40], [0, 42], [0, 44], [0, 46], [0, 53], [0, 58]
        , [53, 57], [58, 65], [53, 65], [65, 70], [0, 58, 5]] {
        frame := LoadScreen("skill-gem-13-for-14", KeyboardScreenFolder)
        try {
            dc := DllCall("CreateCompatibleDC", "ptr", 0, "ptr")
            old := DllCall("SelectObject", "ptr", dc, "ptr", frame, "ptr")
            DllCall("PatBlt", "ptr", dc, "int", box.x + mask[1], "int", box.y + 15
                , "int", mask[2] - mask[1], "int", 19, "uint", 0x42)   ; BLACKNESS
            ; Hide the frame and move the box so the surviving 3 sits exactly where the 1 should start.
            shifted := mask.Length = 3
            if shifted
                DllCall("PatBlt", "ptr", dc, "int", box.x - 2, "int", box.y - 11, "int", 10, "int", 50, "uint", 0x42)
            DllCall("SelectObject", "ptr", dc, "ptr", old)
            DllCall("DeleteDC", "ptr", dc)
            area := shifted ? {x: box.x + mask[3], y: box.y, w: box.w, h: box.h} : box
            seen := ReadLetters(frame, area, 1, true)
            ; At 46 and 53 the l is lost, but both digits still start in their own columns. At 58 the 1 is gone.
            expected := mask[2] <= 53 ? "13" : ""
            Expect(LevelFromGlyphs(seen.text), expected, "verified digits with mask at " mask[1])
            if !mask[1] {
                suffix := mask[2] <= 44 ? "?l 13)" : "?13)"
                Expect(seen.text, expected ? "Uncut Skill Gem " suffix : "", "covered columns " mask[2])
            } else
                ExpectFalse(RegExMatch(seen.text, "l \d+\)$"), "incomplete level " seen.text)
            Asked := []
            name := ReadName(frame, area, icon, "want", 1080, , , true)
            Expect(name, expected ? "Uncut Skill Gem (Level 13)" : "", "resolved level")
            Expect(Asked.Length, expected ? 0 : 1, "ask when the level is ambiguous")
            if !mask[1]
                Expect(seen.clear, false, "a partial line cannot name an unlisted item")
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
}

Test_KeyboardBaselineRange() {
    global BaselineSearch
    saved := BaselineSearch, frame := LoadScreen("skill-gem-13-for-14", KeyboardScreenFolder)
    try {
        Expect(BaselineSearch, 5, "default baseline search")
        for dy in [-5, 5]
            Expect(ReadKeyboardLetters(frame, ShiftedBox(KeyboardBoxAt("want"), dy), 1), "Uncut Skill Gem (Level 13)")
        BaselineSearch := 0
        Expect(ReadKeyboardLetters(frame, KeyboardBoxAt("want"), 1), "Uncut Skill Gem (Level 13)")
    } finally {
        BaselineSearch := saved
        DllCall("DeleteObject", "ptr", frame)
    }
}

; No content, icon group or drawing is passed to the reader. Include the punctuation, case, accents and level digits.
Test_KeyboardLetters() {
    wrong := ""
    for screen in KeyboardScreens {
        frame := LoadScreen(screen.file, KeyboardScreenFolder)
        try {
            for side in ["want", "have"] {
                expected := screen.%side% = "Click to Select" ? "" : screen.%side%
                box := KeyboardBoxAt(side), seen := ReadKeyboardLetters(frame, box, 1)
                if RegExMatch(expected, "\(Level (\d+)\)$", &level)
                    Expect(LevelFromGlyphs(seen), level[1], screen.file " " side ": glyph digits")
                if (seen !== expected)
                    wrong .= "`n            " screen.file " " side ": expected " expected ", got " seen
            }
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
    Expect(wrong, "", "keyboard names read wrongly")
}

; The same names and levels with the box 1 to 3 px higher and lower (SearchBaselines in Names.c): each read as when
; aligned. Before the search a 1 px shift could lose the whole name.
Test_KeyboardShiftedLetters() {
    wrong := "", sides := 0
    for screen in KeyboardScreens {
        frame := LoadScreen(screen.file, KeyboardScreenFolder)
        try {
            for side in ["want", "have"] {
                expected := screen.%side% = "Click to Select" ? "" : screen.%side%, sides++
                for dy in [-3, -2, -1, 1, 2, 3]
                    if ((seen := ReadKeyboardLetters(frame, ShiftedBox(KeyboardBoxAt(side), dy), 1)) !== expected)
                        wrong .= "`n            " screen.file " " side " " dy ": expected " expected ", got " seen
            }
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
    ExpectTrue(sides > 800, "the sides read (" sides ")")
    Expect(wrong, "", "shifted names read wrongly")
}

; Independently check the two fixtures still have ink through the band's last row.
FixtureLines(gray, w, h, gap := 3) {
    lines := [], first := -1, last := -1
    Loop h + gap + 1 {
        y := A_Index - 1, bright := false
        if (y < h)
            Loop w
                if (NumGet(gray, y * w + A_Index - 1, "uchar") > 110) {
                    bright := true
                    break
                }
        if bright {
            first := first < 0 ? y : first, last := y
        } else if (first >= 0 && y - last > gap) {
            if (last - first >= 5)
                lines.Push({y1: first, y2: last + 1})
            first := -1
        }
    }
    return lines.Length ? lines : [{y1: 0, y2: h}]
}

Test_KeyboardSecondLine() {
    for screen in [["lesser-ice-for-lesser-body", "have", "Lesser Essence of the Body"]
        , ["reinforcements-for-secret-compartments-no-stock", "have", "Omen of Secret Compartments"]] {
        frame := LoadScreen(screen[1], KeyboardScreenFolder), box := KeyboardBoxAt(screen[2])
        try {
            band := {x: box.x, y: box.y - 6, w: box.w, h: box.h + 10}   ; as ReadLetters
            Expect(ReadKeyboardLetters(frame, box, 1), screen[3], screen[1] ": complete second line")
            padded := {x: box.x, y: box.y - 2, w: box.w + 2, h: box.h + 4}
            Expect(ReadKeyboardLetters(frame, padded, 1), screen[3], screen[1] ": padding at the right and both ends")
            lines := FixtureLines(GrayPixels(frame, band, band.w, band.h), band.w, band.h)
            Expect(lines.Length, 2, screen[1] ": both lines")
            Expect(lines[2].y2, band.h, screen[1] ": the second to the band's last row")
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
}

; NameScore (Pixels.dll) on made-up pictures: a drawing laid on a band that is the drawing itself scores 1, the best
; offset is where it lies (a band holding it 3 pixels right and 2 down), and a flat band scores -2.
Test_NameScore() {
    drawing := Buffer(6 * 4), band := Buffer(12 * 9, 0), flat := Buffer(12 * 9, 100)
    Loop 24
        NumPut("uchar", Mod(A_Index * 37, 251), drawing, A_Index - 1)
    Loop 4 {
        row := A_Index - 1
        Loop 6
            NumPut("uchar", NumGet(drawing, row * 6 + A_Index - 1, "uchar"), band, (row + 2) * 12 + A_Index - 1 + 3)
    }
    Score(bandBuffer, w, h, offsets) {
        bandPack := PicturePack(bandBuffer, w, h), drawingPack := PicturePack(drawing, 6, 4), match := Buffer(32, 0)
        NumPut("ptr", bandPack.Ptr, "ptr", drawingPack.Ptr, match)
        NumPut("int", offsets[1], "int", offsets[2], "int", offsets[3], "int", offsets[4], match, 16)
        return DllCall("Pixels\NameScore", "ptr", match, "double")
    }
    ExpectNear(Score(drawing, 6, 4, [0, 0, 1, 1]), 1, "the drawing on itself")
    ExpectNear(Score(band, 12, 9, [3, 2, 4, 3]), 1, "at the offset where it lies")
    ExpectTrue(Score(band, 12, 9, [0, 0, 3, 2]) < 0.9, "elsewhere, less")
    ExpectNear(Score(band, 12, 9, [-2, -2, 6, 6]), 1, "found among the offsets")
    ExpectNear(Score(flat, 12, 9, [0, 0, 3, 3]), -2, "a flat band")
}

; The made-up drawing of Test_NameScore (6 x 4), and a band (12 x 9) holding it 3 pixels right and 2 down.
MadeUpBand(&drawing) {
    drawing := Buffer(6 * 4), band := Buffer(12 * 9, 0)
    Loop 24
        NumPut("uchar", Mod(A_Index * 37, 251), drawing, A_Index - 1)
    Loop 4 {
        row := A_Index - 1
        Loop 6
            NumPut("uchar", NumGet(drawing, row * 6 + A_Index - 1, "uchar"), band, (row + 2) * 12 + A_Index - 1 + 3)
    }
    return band
}

; NameFit (Pixels.dll): the score NameScore gives, and where: the offset the drawing lies at, among those tried.
Test_NameFit() {
    band := MadeUpBand(&drawing), bandPack := PicturePack(band, 12, 9), drawingPack := PicturePack(drawing, 6, 4)
    match := Buffer(32, 0), placed := Buffer(16, 0)
    NumPut("ptr", bandPack.Ptr, "ptr", drawingPack.Ptr, match), NumPut("int", -2, "int", -2, "int", 6, "int", 6, match, 16)
    score := DllCall("Pixels\NameFit", "ptr", match, "ptr", placed, "double")
    Expect(score, DllCall("Pixels\NameScore", "ptr", match, "double"), "NameScore's score")
    ExpectNear(score, 1, "the drawing where it lies")
    Expect(NumGet(placed, 0, "ptr") "," NumGet(placed, 8, "int") "," NumGet(placed, 12, "int"), drawingPack.Ptr ",3,2"
        , "the drawing and its offset")
}

; ReadKeyboardLetters (Names.c) reads only the characters KeyboardGlyphs.h has: a name with another one (a new league's
; item) would be misread, its letter taken for a look-alike. Rebuild the table with Build-KeyNames.ahk glyphs.
Test_KeyboardGlyphsComplete() {
    missing := MissingGlyphs("KeyboardGlyphs", &glyphs, &names)
    ExpectTrue(glyphs > 60 && names > 600, "the table and the item list read (" glyphs " glyphs, " names " names)")
    Expect(missing, "", "characters without a glyph")
}

; Build-KeyNames draws both pairs from one item list: every item of Items.jsonl, levels included (all characters written
; out: Fontin has the digits and brackets), has a drawing in KeyboardNames.txt; GamepadNames.txt names the same drawings,
; one each, in the same order; each header names its face, the controller layout's Fontin SmallCaps.
Test_GamepadNamesComplete() {
    UseContent()
    folder := A_LineFile "\..\..\..\src\Content\"
    Names(file, &header) {
        list := "", header := ""
        Loop Parse FileRead(folder file, "UTF-8"), "`n", "`r"
            if (SubStr(A_LoopField, 1, 1) = ";")
                header .= A_LoopField "`n"
            else if (A_LoopField != "")
                list .= StrSplit(A_LoopField, "`t")[2] "`n"
        return list
    }
    keyboard := Names("KeyboardNames.txt", &keyboardHeader), gamepad := Names("GamepadNames.txt", &gamepadHeader)
    drawn := Map(), missing := "", levels := 0, items := 0
    for name in StrSplit(RTrim(keyboard, "`n"), "`n")
        drawn[name] := true
    Loop Parse FileRead(ItemsPath, "UTF-8"), "`n", "`r"
        if RegExMatch(A_LoopField, '"name"\s*:\s*"((?:[^"\\]|\\.)+)"', &m)
            name := StrReplace(m[1], '\"', '"'), items++, drawn.Has(name) ? (levels += HasLevel(name)) : missing .= " [" name "]"
    ExpectTrue(items > 600, "the item list read (" items " items)")
    Expect(missing, "", "items without a drawing")
    ExpectTrue(levels > 50, "the level names drawn too (" levels ")")
    ExpectTrue(keyboard == gamepad, "the same names, in the same order")
    ExpectTrue(InStr(gamepadHeader, "in Fontin SmallCaps:") && InStr(keyboardHeader, "in Fontin Regular:")
        , "each header names its face")
}

; Every name of the item list with a letter beyond ASCII (levels aside) has a drawing under that very name: Build-KeyNames
; reads Items.jsonl as UTF-8, so Oisín's Oath and Mórrigan's Insight keep their accents.
Test_KeyboardDrawingAccents() {
    UseContent()
    drawings := KeyboardNameDrawings(), found := 0, missing := ""
    Loop Parse FileRead(A_LineFile "\..\..\..\src\Content\Items.jsonl", "UTF-8"), "`n", "`r"
        if (RegExMatch(A_LoopField, '"name"\s*:\s*"([^"]+)"', &m) && RegExMatch(m[1], "[^\x00-\x7F]") && !HasLevel(m[1]))
            found++, missing .= drawings.Has(m[1]) ? "" : " " m[1]
    ExpectTrue(found >= 2, "the item list has names with accents (" found ")")
    Expect(missing, "", "names without their drawing")
}

; Each word of a name's drawing (ink split at 3 empty columns), fitted alone within 3 px of where the whole drawing fits,
; sits where the drawing puts it: moved when another offset scores 0.02 more. The game draws each character on its own
; at whole-pixel steps, without kerning (Twilight Reliquary Key), and draws a long name smaller (Temporalis at 15.7,
; Against the Darkness at 12.1, Isolation at 13.92). Drawn so, all 826 words after a line's first on the 598 named
; sides sit where they are drawn.
Test_KeyboardWordPlaces() {
    UseContent()
    moved := ""
    Fit(bandPack, gray, w, h, offsets) {                ; NameFit with offsets [x1, y1, x2, y2], x2 and y2 exclusive
        pack := PicturePack(gray, w, h), match := Buffer(32, 0), placed := Buffer(16, 0)
        NumPut("ptr", bandPack.Ptr, "ptr", pack.Ptr, match)
        NumPut("int", offsets[1], "int", offsets[2], "int", offsets[3], "int", offsets[4], match, 16)
        return {score: DllCall("Pixels\NameFit", "ptr", match, "ptr", placed, "double"), x: NumGet(placed, 8, "int")
            , y: NumGet(placed, 12, "int")}
    }
    Runs(count, inked, gap) {                           ; [first, last + 1] of each run of inked(i), split at gap empty
        spans := [], start := -1, empty := 0
        Loop count
            if inked(A_Index - 1)
                start := start < 0 ? A_Index - 1 : start, empty := 0, last := A_Index - 1
            else if (start >= 0 && ++empty >= gap)
                spans.Push([start, last + 1]), start := -1
        if (start >= 0)
            spans.Push([start, last + 1])
        return spans
    }
    for side in [["twilight-key-for-tangmazu-key-no-stock", "want", "Twilight Reliquary Key"]
        , ["zarokh-temporalis-for-sekhema-no-stock", "want", "Zarokh's Reliquary Key: Temporalis"]
        , ["zarokh-darkness-for-arbiter-key-no-stock", "want", "Zarokh's Reliquary Key: Against the Darkness"]
        , ["skittering-for-isolation-no-stock", "have", "Ancient Concentrated Liquid Isolation"]] {
        frame := LoadScreen(side[1], KeyboardScreenFolder), box := KeyboardBoxAt(side[2])
        band := {x: box.x, y: box.y - 6, w: box.w, h: box.h + 10}, gray := GrayPixels(frame, band, band.w, band.h)
        DllCall("DeleteObject", "ptr", frame)
        bandPack := PicturePack(gray, band.w, band.h), d := KeyboardNameDrawings()[side[3]][1], words := 0
        whole := Fit(bandPack, d.gray, d.w, d.h, KeyboardNameOffsets)
        RowInked(y) {
            Loop d.w
                if (NumGet(d.gray, y * d.w + A_Index - 1, "uchar") > 40)
                    return true
            return false
        }
        for line in Runs(d.h, RowInked, 1) {
            top := Max(0, line[1] - 1), rows := Min(d.h, line[2] + 1) - top
            ColumnInked(x) {
                Loop rows
                    if (NumGet(d.gray, (top + A_Index - 1) * d.w + x, "uchar") > 40)
                        return true
                return false
            }
            for word in Runs(d.w, ColumnInked, 3) {
                w := word[2] - word[1], piece := Buffer(w * rows), words++
                Loop rows
                    DllCall("RtlMoveMemory", "ptr", piece.Ptr + (A_Index - 1) * w
                        , "ptr", d.gray.Ptr + (top + A_Index - 1) * d.w + word[1], "uptr", w)
                x := whole.x + word[1], y := whole.y + top
                at := Fit(bandPack, piece, w, rows, [x, y, x + 1, y + 1])
                best := Fit(bandPack, piece, w, rows, [x - 3, y - 3, x + 4, y + 4])
                if (best.score - at.score >= 0.02)
                    moved .= Format(" [{}, columns {}-{}: {:+d}, {:+d}]", side[3], word[1], word[2], best.x - x, best.y - y)
            }
        }
        ExpectTrue(words >= 3, side[3] ": " words " words found")
    }
    Expect(moved, "", "words not where drawn")
}

; Items the drawings don't know, as an item missing from the list would be (its name left out of the group), whose
; closest look-alike passed the lead: Ancient Diluted Liquid Guilt for Greed (0.033 on the whole band), a level 6 for
; 9 and a level 1 for 11 (0.024 and 0.022). Each drawing puts ink where the screen has none (Guilt's u, 6's
; tail, the bracket one digit early: StrayInk 6 or more, a right name's 1 at most), so none is taken; with the right
; name in the group, it is.
Test_KeyboardStrayRefuses() {
    UseContent()
    for trial in [["ancient-diluted-greed-for-concentrated-fear-no-stock", "want", "Ancient Diluted Liquid Greed"]
        , ["skill-gem-9-for-10", "want", "Uncut Skill Gem (Level 9)"]
        , ["skill-gem-12-for-11", "have", "Uncut Skill Gem (Level 11)"]] {
        frame := LoadScreen(trial[1], KeyboardScreenFolder)
        try {
            box := KeyboardBoxAt(trial[2]), group := IconGroup(frame, IconBox(box, IconOffsets["keyboard"], 1)), others := []
            for name in group
                if (name != trial[3])
                    others.Push(name)
            Expect(group.Length - others.Length, 1, trial[3] " in the picture's group")
            Expect(NameByDrawing(frame, box, group, 1), trial[3], trial[1] ": the right name, with its group")
            Expect(NameByDrawing(frame, box, others, 1), "", trial[1] ": without it, no name taken")
        } finally
            DllCall("DeleteObject", "ptr", frame)
    }
}

; An item list older than the league the app saw start ([Content] LeagueSeen, RequireContent) may miss the league's
; items, and the drawings could name such an item's closest look-alike (119 of 156 sides on the lead alone): the letters decide until the
; list is built again (ItemsBehindLeague). Without a LeagueSeen, or with the list newer than it, the drawings name it.
Test_KeyboardItemsBehindLeague() {
    global IniPath, ItemsPath
    UseContent()
    frame := LoadScreen("grounding-for-enhancement-no-stock", KeyboardScreenFolder), iniBefore := IniPath, itemsBefore := ItemsPath
    IniPath := A_Temp "\PoE2-CX-Optimizer-tests-league.ini", ItemsPath := A_Temp "\PoE2-CX-Optimizer-tests-league.jsonl"
    try {
        box := KeyboardBoxAt("have"), group := IconGroup(frame, IconBox(box, IconOffsets["keyboard"], 1))
        FileOpen(ItemsPath, "w", "UTF-8-RAW").Close(), FileSetTime("20260101120000", ItemsPath)
        try FileDelete(IniPath)
        Expect(NameByDrawing(frame, box, group, 1), "Essence of Enhancement", "no league seen: the drawings name it")
        IniWrite("20260102120000 Test League", IniPath, "Content", "LeagueSeen")
        Expect(NameByDrawing(frame, box, group, 1), "", "an item list older than the league: the letters decide")
        FileSetTime("20260102120001", ItemsPath)
        Expect(NameByDrawing(frame, box, group, 1), "Essence of Enhancement", "the list built again: the drawings name it")
    } finally {
        IniPath := iniBefore, ItemsPath := itemsBefore
        try FileDelete(A_Temp "\PoE2-CX-Optimizer-tests-league.*")
        DllCall("DeleteObject", "ptr", frame)
    }
}

; Every side of the saved pictures whose item picture leaves several names (a level's aside: its digits are read): the
; whole name compared with the group's names drawn in Fontin (NameByDrawing, KeyboardNames.png) names it right. A group with
; a name that has no drawing (an item newer than the drawings) is left to the letters.
Test_KeyboardDrawings() {
    UseContent()
    ExpectTrue(KeyboardNameDrawings().Count > 600, "the drawings loaded (" KeyboardNameDrawings().Count " names)")
    checked := 0, missed := ""
    for screen in KeyboardScreens {
        frame := LoadScreen(screen.file, KeyboardScreenFolder)
        try
            for side in ["want", "have"] {
                expected := screen.%side%
                if (expected = "Click to Select" || HasLevel(expected))
                    continue
                box := KeyboardBoxAt(side), group := IconGroup(frame, IconBox(box, IconOffsets["keyboard"], 1))
                if (group.Length < 2)
                    continue
                checked += 1
                if ((name := NameByDrawing(frame, box, group, 1)) != expected)
                    missed .= "`n            " screen.file " " side ": " expected " -> " (name = "" ? "not named" : name)
                if (checked = 1) {
                    unknown := group.Clone(), unknown.Push("An Item Newer Than The Drawings")
                    Expect(NameByDrawing(frame, box, unknown, 1), "", "a name without a drawing in the group")
                }
            }
        finally
            DllCall("DeleteObject", "ptr", frame)
    }
    ExpectTrue(checked > 150, checked " sides checked")
    Expect(missed, "", "named by the drawings")
}

; A box as a hand might draw it around another: a few pixels larger on every side.
Grown(box) => {x: box.x - 8, y: box.y - 6, w: box.w + 17, h: box.h + 12}

; Boxes calibrated for a window size (Key... under [<width>x<height>], as Calibrate saves them) are the layout's boxes
; there, whatever its shape; without them, a 16:9 window has the built-in ones scaled, any other shape none.
Test_KeyboardCalibration() {
    Expect(KeyboardLayoutBoxes(1600, 1200), 0, "4:3 without calibration: no boxes")
    Expect(KeyboardLayoutBoxes(1920, 1080)["market"].x, KeyboardBoxes["market"][1], "16:9: the built-in boxes")
    had := FileExist(IniPath)
    try {
        for name in KeyboardBoxes
            IniWrite(A_Index "," (A_Index + 10) ",50,20", IniPath, "1600x1200", "Key" StrUpper(SubStr(name, 1, 1)) SubStr(name, 2))
        boxes := KeyboardLayoutBoxes(1600, 1200)
        ExpectTrue(boxes, "4:3, calibrated: its boxes")
        for name in KeyboardBoxes
            Expect(boxes[name].x " " boxes[name].y, A_Index " " (A_Index + 10), name)
        IniDelete(IniPath, "1600x1200", "KeyMarket")
        Expect(KeyboardLayoutBoxes(1600, 1200), 0, "one box missing: no boxes")
    } finally {
        if had
            IniDelete(IniPath, "1600x1200")
        else
            try FileDelete(IniPath)
    }
}

; The layout told apart by its "I Want" label; Market Ratio, or "No Stock" in its place; each row of the popup list as
; ReadRows reads it (ratio and stock), none from the order fields. With "No Stock", ReadKeyboardLayout reads no rows.
Test_KeyboardNumbers(screen) {
    frame := LoadScreen(screen.file, KeyboardScreenFolder)
    try {
        ExpectTrue(LooksLike(frame, KeyboardBoxAt("label"), KeyboardLabelPrint, 1), "the I Want label: this layout")
        ; Calibrate: a loose box drawn around the label is fitted to the label's own box; around a name, it is refused
        label := KeyboardBoxAt("label"), fitted := FitKeyboardLabel(frame, Grown(label), 1)
        ExpectTrue(fitted && fitted.x = label.x && fitted.y = label.y && fitted.w = label.w && fitted.h = label.h
            , "a box drawn around the label fitted to it")
        if (screen.want != "Click to Select")
            Expect(FitKeyboardLabel(frame, Grown(KeyboardBoxAt("want")), 1), 0, "a box drawn around the name: not the label")
        for side in ["want", "have"]                ; "Click to Select" is dim: no bright text, no item chosen
            Expect(!NamePrint(frame, KeyboardBoxAt(side), 1), screen.%side% = "Click to Select", side ": no item chosen")
        Expect(ReadNumbers(frame, KeyboardBoxAt("market"), 1), screen.market, "Market Ratio")
        noStock := screen.HasOwnProp("noStock")
        Expect(LooksLike(frame, KeyboardBoxAt("market"), NoStockPrint, 1), noStock, "No Stock")
        if noStock
            return
        rows := ReadRows(frame, KeyboardBoxAt("avail"), KeyboardBoxAt("availStock"), 1, KeyboardRowStep, KeyboardStockCuts)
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

; Check the old ambiguous reading still prompts. Both two-line keys now resolve on the first reading.
Test_KeyboardNames() {
    global KnownNames := [], Asked := []
    print := {name: "", width: 0, grid: ""}, chaos := ["Chaos Orb", "Greater Chaos Orb", "Perfect Chaos Orb"]
    keys := ["Zarokh's Reliquary Key: Against the Darkness", "Zarokh's Reliquary Key: Temporalis"
        , "Zarokh's Reliquary Key: Blessed Bonds", "Zarokh's Reliquary Key: Sandstorm Visage"
        , "Zarokh's Reliquary Key: Sekhema's Resolve"]
    for screen in [["chaos-for-divine", "want"], ["divine-for-chaos", "have"]] {
        frame := LoadScreen(screen[1], KeyboardScreenFolder)
        try
            seen := ReadLetters(frame, KeyboardBoxAt(screen[2]), 1, true)
        finally
            DllCall("DeleteObject", "ptr", frame)
        Expect(seen.text, "Chaos Orb", screen[1] ": the letters")
        Expect(NameFromLetters(seen, "I Want", print, 1080, chaos), "Chaos Orb", screen[1] ": " seen.text)
    }
    Expect(Asked.Length, 0, "nothing asked for the Chaos Orb")
    poor := {text: "CIP??K?G'GHLGGVVLV?KFR:", clear: false}  ; previous 1080p reading of Against the Darkness
    Expect(NameFromLetters(poor, "I Have", print, 1080, keys), "", "unreadable key: asked")
    Expect(Asked.Length, 1, "asked once")
    Expect(Asked[1].names, keys, "offering the keys alone")
    Asked := []
    for screen in [["divine-for-zarokh-key-no-list", keys[1]], ["divine-for-zarokh-sandstorm", keys[4]]] {
        frame := LoadScreen(screen[1], KeyboardScreenFolder)
        try
            seen := ReadLetters(frame, KeyboardBoxAt("have"), 1, true)
        finally
            DllCall("DeleteObject", "ptr", frame)
        Expect(seen.text, screen[2], screen[1] ": both lines at 1080p")
        Expect(NameFromLetters(seen, "I Have", print, 1080, keys), screen[2], screen[1] ": named directly")
        Expect(Asked.Length, 0, "nothing asked")
    }
    KnownNames := [], Asked := []
}

; The tiered and base orbs of the keyboard-and-mouse pictures (BadgeMisreads).
Test_KeyboardBadges() => Expect(BadgeMisreads(KeyboardScreens, "keyboard"), "", "badges")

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

; The whole of ReadName with the real item list and icons (UseContent), with the names drawn in Fontin (NameByDrawing)
; and its letters (KeyboardGlyphs.h): each name is in its picture's group (with the tier badge), then named right, never
; asked about and never named wrongly; only a name without a drawing may be asked about, the right one among those
; offered. A level is named from its digits, never asked about.
Test_IconKeyboardNames(screen) {
    UseContent()
    global Asked := []
    frame := LoadScreen(screen.file, KeyboardScreenFolder)
    try
        for side in [["want", screen.want], ["have", screen.have]] {
            if (side[2] = "Click to Select")
                continue
            box := KeyboardBoxAt(side[1]), icon := IconBox(box, IconOffsets["keyboard"], 1)
            group := IconGroup(frame, icon)
            ExpectTrue(InGroup(side[2], group), side[1] ": " side[2] " among the picture's " group.Length " names")
            name := ReadName(frame, box, icon, side[1], 1080, , , true)
            if HasLevel(side[2])                        ; a level is named without asking
                ExpectTrue(name = side[2] && !Asked.Length, side[1] ": the level named " name ", expected " side[2])
            else if (name = "" && !KeyboardNameDrawings().Has(side[2]))   ; no drawing of it (none today): asked
                ExpectTrue(Asked.Length && InGroup(side[2], Asked[-1].names), side[1] ": " side[2] " among the names offered")
            else
                ExpectTrue(name = side[2], side[1] ": named " name ", expected " side[2])
            Asked := []
        }
    finally
        DllCall("DeleteObject", "ptr", frame)
}

; Pixels.dll's InkBox, which Content\Build-KeyNames.ahk crops each drawing with: the box around the pixels brighter than
; the cut-off (not equal to it), on a made-up 7 x 5 picture, x2 and y2 exclusive; with none, an empty box (x2 <= x1).
Test_InkBox() {
    gray := Buffer(7 * 5, 0)
    NumPut("uchar", 41, gray, 1 * 7 + 2), NumPut("uchar", 200, gray, 3 * 7 + 5), NumPut("uchar", 40, gray, 4 * 7 + 6)
    Ink(cutoff) {
        picture := PicturePack(gray, 7, 5), box := Buffer(16)
        DllCall("Pixels\InkBox", "ptr", picture, "int", cutoff, "ptr", box)
        return NumGet(box, 0, "int") "," NumGet(box, 4, "int") "," NumGet(box, 8, "int") "," NumGet(box, 12, "int")
    }
    Expect(Ink(40), "2,1,6,4", "41 and 200 count, 40 doesn't")
    Expect(Ink(100), "5,3,6,4", "only 200 over 100")
    box := StrSplit(Ink(200), ",")
    ExpectTrue(box[3] <= box[1] && box[4] <= box[2], "nothing over 200: an empty box")
}

; Pixels.dll's GrayLevels, which Content\Build-KeyNames.ahk saves each drawing's pixels with: a made-up 4 x 3 BGRA
; picture (blue 10 x index + 1, red 0xAB everywhere), cropped to x 1 to 3, y 1 to 3 (exclusive), each blue through a
; table of twice the coverage; red and green don't count.
Test_GrayLevels() {
    bits := Buffer(4 * 3 * 4), levels := Buffer(256 * 4), rows := Buffer(2 * 2 * 4, 0), map := Buffer(48, 0)   ; LevelMap
    Loop 12
        NumPut("uint", 0xFFAB0000 | (10 * (A_Index - 1) + 1), bits, (A_Index - 1) * 4)
    Loop 256
        NumPut("uint", 0xFF000000 | Mod(2 * (A_Index - 1), 256), levels, (A_Index - 1) * 4)
    NumPut("ptr", bits.Ptr, "int", 4, "int", 1, "int", 1, "int", 3, "int", 3, map)
    NumPut("ptr", levels.Ptr, "ptr", rows.Ptr, map, 32)
    DllCall("Pixels\GrayLevels", "ptr", map)
    got := ""
    Loop 4
        got .= Format("{:08X} ", NumGet(rows, (A_Index - 1) * 4, "uint"))
    Expect(Trim(got), "FF000066 FF00007A FF0000B6 FF0000CA", "pixels 5, 6, 9, 10: blue 51, 61, 91, 101, doubled")
}

; Pixels.dll's StrayInk on a made-up 5 x 4 band, dark but for (1, 1), and a 5 x 2 drawing whose lit pixels are (0, 0),
; (1, 0), (4, 0) and (1, 1). Placed at (0, 1): (0, 1) and (1, 2) are drawn on dark band and touch corner to corner, (1, 1)
; is lit on the band too, (4, 1) stands alone: 2. Placed at (-1, 1), partly outside the band: (0, 1) and (0, 2) touch, (3,
; 1) alone: 2 again. With ink counted only over 200: none, 0.
Test_StrayInk() {
    band := Buffer(5 * 4, 0), drawing := Buffer(5 * 2, 0), match := Buffer(32, 0)          ; StrayMatch
    NumPut("uchar", 200, band, 1 * 5 + 1)
    for at in [0, 1, 4, 5 + 1]
        NumPut("uchar", 200, drawing, at)
    bandPack := PicturePack(band, 5, 4), drawingPack := PicturePack(drawing, 5, 2)
    Patch(x, y, inked) {
        NumPut("ptr", bandPack.Ptr, "ptr", drawingPack.Ptr, "int", x, "int", y, "int", inked, "int", 40, match)
        return DllCall("Pixels\StrayInk", "ptr", match, "int")
    }
    Expect(Patch(0, 1, 160), 2, "two corner to corner, the lit band pixel not counted, one alone")
    Expect(Patch(-1, 1, 160), 2, "partly outside the band")
    Expect(Patch(0, 1, 200), 0, "no ink over 200")
}
