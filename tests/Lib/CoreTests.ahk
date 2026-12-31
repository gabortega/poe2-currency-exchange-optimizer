; CoreTests.ahk  -  unit tests for src\Lib\Core.ahk (the name matching so far: AlphaNumeric, EditDistance, FuzzyMatcher,
; ResolveName)
; Not a program of its own: tests\RunCoreTests.ahk includes it. The expected names are worked out by hand: Similarity is
; 1 - edit distance / the longer length, after both sides are lowercased.

#Requires AutoHotkey v2.0
; An explicit path from this file (A_LineFile), so it works whichever script includes it.
#Include "%A_LineFile%\..\..\..\src\Lib\Core.ahk"

; What Core.ahk names from the rest of the app. The globals of the main script get harmless values (paths in the
; temporary folder, empty lists); the functions of the UI files and Api.ahk throw if a test reaches them (NotInTests).
global ArchiveDir := A_Temp "\PoE2-CX-Optimizer-tests-archived", ExcludedPath := A_Temp "\PoE2-CX-Optimizer-tests-excluded.txt"
global HistoryPath := A_Temp "\PoE2-CX-Optimizer-tests-history.csv", ItemsPath := A_Temp "\PoE2-CX-Optimizer-tests-items.jsonl"
global DefaultGoldCap := 100000, KeepDays := 7, PresetItems := [], Items := [], LearnedNames := []
global ItemGroups := Map(), ItemIds := Map(), OutputCap := 1000, Win := 0   ; StockText, ShowOverApp
; No .ini (nothing saved or learned), the screen reader absent (it sets Reader when ScreenShared.ahk includes it).
global IniPath := A_Temp "\PoE2-CX-Optimizer-tests-none.ini", KeyRead := "F6", RowsUsed := 5, KnownNames := [], Reader := 0, StartUpLeft := 0
AddItem(*) => NotInTests("AddItem")
SetStatus(*) => NotInTests("SetStatus")
ClearApi(*) => NotInTests("ClearApi")
RenderTable(*) => NotInTests("RenderTable")
ResetItems(*) => NotInTests("ResetItems")
SelectItems(*) => NotInTests("SelectItems")

CoreTests := [
    ["AlphaNumeric keeps letters, digits and single spaces", Test_AlphaNumeric],
    ["EditDistance, exact or stopped at a limit", Test_EditDistance],
    ["FuzzyMatcher: the letters-only run rescues a name with punctuation", Test_FuzzyPunctuation],
    ["FuzzyMatcher: exact names, the threshold and the first word", Test_FuzzyLimits],
    ["FuzzyMatcher: unclear when another name is one edit further", Test_FuzzyUnclear],
    ["FuzzyMatcher (Match.dll): a rival must differ from the match as AutoHotkey's = has it", Test_FuzzyRivalCase],
    ["ResolveName asks for an unclear name, never learns it", Test_ResolveUnclear],
    ["FuzzyMatcher stops early: a fraction of the work in full, against 728 names", Test_FuzzyWork]
]

Test_AlphaNumeric() {
    Expect(AlphaNumeric("Oisín's Oath"), "Oisin s Oath", "accent dropped, apostrophe a space")
    Expect(AlphaNumeric("MÓRRIGAN'S INSIGHT"), "MORRIGAN S INSIGHT", "capital accent")
    Expect(AlphaNumeric("Zarokh's Reliquary Key: Blessed Bonds"), "Zarokh s Reliquary Key Blessed Bonds", "colon")
    Expect(AlphaNumeric("Uncut Spirit Gem (Level 14)"), "Uncut Spirit Gem Level 14", "brackets, digits kept")
    Expect(AlphaNumeric(" Raven-Touched  Shard "), "Raven Touched Shard", "hyphen, spaces")
}

; "bexr idol" to "boar idol": 2 substitutions (e to o, x to a). With a limit, anything over it comes back as limit + 1,
; from the lengths alone when they differ by more (9 and 31 letters).
Test_EditDistance() {
    Expect(EditDistance("bexr idol", "boar idol"), 2, "exact")
    Expect(EditDistance("bexr idol", "boar idol", 2), 2, "at the limit: exact")
    Expect(EditDistance("bexr idol", "boar idol", 1), 2, "over the limit: limit + 1")
    Expect(EditDistance("bexr idol", "jiquani's soul core of rallying", 3), 4, "lengths too far apart")
    Expect(EditDistance("", "abc"), 3, "empty")
    ; "xyab" to "abzw": 4 (drop x and y, add z and w). Every row keeps a cell at 2, so no row stops it; over a limit of 2
    ; it is still limit + 1, as promised (it was 4 before the band); at a limit of 4 or none, exact.
    Expect(EditDistance("xyab", "abzw", 2), 3, "over the limit with no row all over it: limit + 1")
    Expect(EditDistance("xyab", "abzw", 4), 4, "within a wider band: exact")
    Expect(EditDistance("xyab", "abzw"), 4, "no limit: exact")
}

; "OISIN S OATN" (a missed accent and apostrophe, H read as N) against "Oisín's Oath": as given, 3 edits in 12
; (í, the apostrophe, N), 0.75, under 0.82; letters only, "oisin s oatn" against "oisin s oath", 1 edit, 0.917.
Test_FuzzyPunctuation() {
    names := ["Oisín's Oath", "Mórrigan's Insight"]
    ExpectNear(Similarity("OISIN S OATN", "Oisín's Oath"), 0.75, "as given")
    ExpectNear(Similarity(AlphaNumeric("OISIN S OATN"), AlphaNumeric("Oisín's Oath")), 11 / 12, "letters only")
    Expect(FuzzyMatcher("OISIN S OATN", names, 0.82), "Oisín's Oath", "the better of the two runs")
    Expect(FuzzyMatcher("MORRIGANS INSIGHT", names, 0.82), "Mórrigan's Insight", "accent and apostrophe missed")
}

Test_FuzzyLimits() {
    idols := ["Boar Idol", "Bear Idol"]
    Expect(FuzzyMatcher("BEAR IDOL", idols, 0.82), "Bear Idol", "exact, whatever the case")
    Expect(FuzzyMatcher("", idols, 0.82), "", "nothing read")
    ; A lone apostrophe (the reader on a cursor-covered side): no letters or digits, so no first word to compare.
    Expect(FuzzyMatcher("'", idols, 0.82), "", "punctuation only")
    ; "BXXR IDOL": 2 edits in 9 from both idols, 0.78, under 0.82.
    Expect(FuzzyMatcher("BXXR IDOL", idols, 0.82), "", "under the threshold")
    ; "lesser" and "greater" are 4 edits apart in 7, 0.43: the first words differ, so no match, though the whole
    ; names are 0.82 alike (4 edits in 22).
    Expect(FuzzyMatcher("Lesser Jeweller's Orb", ["Greater Jeweller's Orb"], 0.6), "", "first word differs")
}

; Edits, lowercased: "bexr idol" is 1 from bear idol, 2 from boar idol; "ox idom" 1 from ox idol, 2 from fox idol
; ("ox" and "fox" pass the first-word rule, 0.67); "rallyin" is 1 from rallying and far from radiance; "1b" is 1 from
; both 13 and 18.
Test_FuzzyUnclear() {
    idols := ["Boar Idol", "Bear Idol", "Fox Idol", "Ox Idol"]
    Expect(FuzzyMatcher("BEAR IDOL", idols, 0.82, &unclear), "Bear Idol", "exact")
    ExpectFalse(unclear, "exact is never unclear")
    Expect(FuzzyMatcher("BEXR IDOL", idols, 0.82, &unclear), "Bear Idol", "best guess still given")
    ExpectTrue(unclear, "Boar Idol one edit further")
    Expect(FuzzyMatcher("OX IDOM", idols, 0.82, &unclear), "Ox Idol", "short name")
    ExpectTrue(unclear, "Fox Idol one edit further")
    cores := ["Jiquani's Soul Core of Rallying", "Jiquani's Soul Core of Radiance"]
    Expect(FuzzyMatcher("JIQUANI S SOUL CORE OF RALLYIN", cores, 0.82, &unclear), "Jiquani's Soul Core of Rallying", "long")
    ExpectFalse(unclear, "Radiance is far")
    gems := ["Uncut Skill Gem (Level 13)", "Uncut Skill Gem (Level 18)"]
    FuzzyMatcher("UNCUT SKILL GEM (LEVEL 1B)", gems, 0.82, &unclear)
    ExpectTrue(unclear, "13 and 18 equally near")
}

; An unclear name is left to the user ("" makes the caller ask), and isn't learned as a new item.
Test_ResolveUnclear() {
    global KnownNames := ["Boar Idol", "Bear Idol"], LearnedNames := []
    Expect(ResolveName("Bexr Idol"), "", "unclear")
    Expect(LearnedNames.Length, 0, "not learned")
    Expect(ResolveName("Bear Idol"), "Bear Idol", "exact")
    Expect(ResolveName("Bear Idoll"), "", "one letter more: Bear 1, Boar 2")
    KnownNames := [], LearnedNames := []
}

; 728 made-up names, as many as the item list (git-ignored, so not on CI), 15 to 34 letters like the real ones.
SpeedNames() {
    names := []
    for prefix in ["Lesser", "Greater", "Perfect", "Ancient", "Refined", "Potent", "Diluted", "Concentrated"]
        for noun in ["Orb", "Rune", "Essence", "Catalyst", "Idol", "Core", "Omen", "Shard", "Flux", "Tablet", "Key", "Splinter", "Fragment"]
            for suffix in ["of Augmentation", "of Battle", "of Haste", "of the Body", "of Ire", "of Greed", "of Winter", "of Summer"]
                if (names.Length < 728)
                    names.Push(prefix " " noun " " suffix)
    return names
}

; Two names alike as AutoHotkey's = has them (A-Z alike in either case) are one name: the second is no rival, and the
; match isn't unclear. "BEXR IDOL" is 1 edit from both; the first in the list wins, as with every tie. A name that
; differs, Boar Idol at 2 edits, is a rival (the AutoHotkey matcher compared with name != best; Match.c with Same).
Test_FuzzyRivalCase() {
    Expect(FuzzyMatcher("BEXR IDOL", ["Bear Idol", "BEAR IDOL"], 0.82, &unclear), "Bear Idol", "the first of a tie")
    ExpectFalse(unclear, "the same name in capitals is no rival")
    Expect(FuzzyMatcher("BEXR IDOL", ["Bear Idol", "BEAR IDOL", "Boar Idol"], 0.82, &unclear), "Bear Idol", "and with a rival")
    ExpectTrue(unclear, "Boar Idol one edit further")
}

; Four readings, each one letter off, so the check for a name one letter further runs every time (the names are the
; first 7 prefixes x 13 nouns x 8 endings: Concentrated isn't among them). The work is counted, not timed (Work in
; Match.c): the cells worked out, against the cells a full count of the same distances needs. Exact and the same on
; every machine, so a busy CPU can't fail it. Counted:
; 247893 of 3965808 cells (6.25 %); with every limit removed, all of them (100 %).
; A quarter leaves room for other names or rules, and is far from the 100 % of a lost early stop.
Test_FuzzyWork() {
    names := SpeedNames(), found := [], count := Buffer(16, 0)   ; the WorkCount of Match.h: worked, full
    DllCall("Match\Work", "ptr", 0)                 ; start counting
    for reading in ["GREATER RUNX OF HASTE", "PERFECT ESSENCE OF WINTEX", "ANCIENT CATALYST OF THE BODX", "REFINED IDOL OF GREEX"]
        found.Push(FuzzyMatcher(reading, names, 0.82))
    DllCall("Match\Work", "ptr", count)
    worked := NumGet(count, 0, "int64"), full := NumGet(count, 8, "int64")
    Expect(found[1], "Greater Rune of Haste", "first")
    Expect(found[4], "Refined Idol of Greed", "last")
    ExpectTrue(full > 0 && worked < full / 4, worked " of " full " cells worked out, under a quarter")
}
