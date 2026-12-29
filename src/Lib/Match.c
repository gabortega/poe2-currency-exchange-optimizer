// Match.c  -  the item-name matching of Core.ahk (FuzzyMatcher, EditDistance), built into Match.dll by
// Build-DLLs.cmd at the repository's root (MSVC, x64)
// Required: the app doesn't start without it (PoE2-CX-Optimizer.ahk). Core.ahk prepares each name once (NameForms:
// lowercase, letters only, first word) and calls FuzzyMatch and EditDistance.
//
// Each function gives exactly the values its AutoHotkey caller relies on, AutoHotkey's = included (A-Z alike in either
// case). CoreTests.ahk tests them.

#include <math.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#include "Match.h"

#define CASE_OFFSET (L'a' - L'A')                   // A-Z to a-z
#define FIRST_WORD_SIMILARITY 0.6                   // the first words of a match are at least this alike
#define FIRST_WORD_EDITS 0.4                        // 1 - FIRST_WORD_SIMILARITY: the edits a first word may need
#define NO_MATCH (-1)                               // FuzzyMatch: no name reaches the threshold
#define NO_MEMORY (-2)                              // FuzzyMatch: memory ran out
#define BAD_LENGTH (-3)                             // FuzzyMatch: a negative length (EditDistance: -2)

static int Smallest(int a, int b) { return a < b ? a : b; }
static int Largest(int a, int b) { return a > b ? a : b; }
static wchar_t Fold(wchar_t c) { return c >= L'A' && c <= L'Z' ? (wchar_t)(c + CASE_OFFSET) : c; }

// Text number index of a name (0 the name, 1 lowercase, 2 letters only), or its first word (first: 1 or 2).
static Text TextOf(const Name *name, int index) {
    Text text = {name->text[index], name->length[index]};
    return text;
}

static Text FirstWord(const Name *name, int index) {
    Text text = {name->text[index], name->first[index - 1]};
    return text;
}

// Two texts alike as AutoHotkey's = has them: A-Z alike in either case, any other character only itself.
static int Same(const Text *one, const Text *other) {
    if (one->length != other->length)
        return 0;
    for (int i = 0; i < one->length; i++)
        if (Fold(one->chars[i]) != Fold(other->chars[i]))
            return 0;
    return 1;
}

// The work done since the last call of Work: the cells worked out, and the cells a full count of the same distances
// would need (one length x the other, each). Exact, unlike a time: CoreTests.ahk checks the early stop with it
// (Test_FuzzyWork).
static long long Worked, Full;

// Hands over the work done into count (if not 0) and starts counting again.
EXPORT void Work(WorkCount *count) {
    if (count)
        count->worked = Worked, count->full = Full;
    Worked = Full = 0;
}

// The fewest characters replaced, dropped or added to turn source into target. limit: more than that is not needed
// exactly, and comes back as limit + 1, found early: only the cells within limit of the diagonal are worked out (any
// other is over it anyway), and a row all over the limit stops. 0: no limit. scratch: room for 2 x (target length + 1)
// ints. Both lengths are 0 or more.
static int Distance(const Text *source, const Text *target, int limit, int *scratch) {
    int rows = source->length, columns = target->length;
    Full += (long long)rows * columns;
    if (limit && abs(rows - columns) > limit)
        return limit + 1;
    int band = limit ? limit : Largest(rows, columns), far = band + 1;
    int *prev = scratch, *cur = scratch + columns + 1;
    size_t rowSize = sizeof(int) * ((size_t)columns + 1);
    for (int c = 0; c <= columns; c++)              // prev[c]: column c
        prev[c] = Smallest(c, far);
    for (int i = 1; i <= rows; i++) {
        int low = Largest(1, i - band), high = Smallest(columns, i + band);
        Worked += Largest(0, high - low + 1);
        memcpy_s(cur, rowSize, prev, rowSize);
        cur[0] = Smallest(i, far);
        int least = cur[0];
        if (low > 1 && low - 1 <= columns)
            cur[low - 1] = far;                     // left of the band
        for (int c = low; c <= high; c++) {
            int cost = Fold(source->chars[i - 1]) == Fold(target->chars[c - 1]) ? 0 : 1;
            cur[c] = Smallest(Smallest(cur[c - 1] + 1, prev[c] + 1), prev[c - 1] + cost);
            least = Smallest(least, cur[c]);
        }
        if (high < columns)
            cur[high + 1] = far;                    // right of the band, read by the next row
        if (limit && least > limit)
            return limit + 1;
        int *done = prev;
        prev = cur, cur = done;
    }
    return limit && prev[columns] > limit ? limit + 1 : prev[columns];
}

// EditDistance(s, t, limit) of Core.ahk. -1 when memory runs out, -2 for a negative length.
EXPORT int EditDistance(const Text *source, const Text *target, int limit) {
    if (source->length < 0 || target->length < 0)
        return -2;
    int *scratch = malloc(sizeof(int) * 2 * ((size_t)target->length + 1));
    if (!scratch)
        return -1;
    int edits = Distance(source, target, limit, scratch);
    free(scratch);
    return edits;
}

// The score of a known name against the reading seen in one pass (1 as given, 2 letters only), or -1 when its first
// word is too far: Similarity of Core.ahk, each distance stopped one edit past what could still pass (bar: the score
// to beat), so a name stopped there scores below the bar by more than float error.
static double Score(const Name *seen, int pass, const Name *known, double bar, int *scratch) {
    Text seenFirst = FirstWord(seen, pass), knownFirst = FirstWord(known, pass);
    int most = Largest(1, Largest(seenFirst.length, knownFirst.length));
    int edits = Distance(&seenFirst, &knownFirst, (int)floor(FIRST_WORD_EDITS * most) + 1, scratch);
    if (1 - ((double)edits / most) < FIRST_WORD_SIMILARITY)
        return -1;
    Text seenText = TextOf(seen, pass), knownText = TextOf(known, pass);
    most = Largest(1, Largest(seenText.length, knownText.length));
    edits = Distance(&seenText, &knownText, (int)floor((1 - bar) * most) + 1, scratch);
    return 1 - ((double)edits / most);
}

// True if another name than found, whatever its first word, is at most one edit further from seen than found is: one
// misread letter could have chosen it.
static int Unclear(const Name *seen, const Name *found, const Name *const *names, int count, int *scratch) {
    Text seenGiven = TextOf(seen, 1), seenLetters = TextOf(seen, 2);
    Text foundGiven = TextOf(found, 1), foundLetters = TextOf(found, 2), foundName = TextOf(found, 0);
    int edits = Smallest(Distance(&seenGiven, &foundGiven, 0, scratch), Distance(&seenLetters, &foundLetters, 0, scratch));
    if (!edits)
        return 0;
    for (int i = 0; i < count; i++) {
        Text otherName = TextOf(names[i], 0), otherGiven = TextOf(names[i], 1), otherLetters = TextOf(names[i], 2);
        if (Same(&otherName, &foundName))
            continue;
        if (Distance(&seenGiven, &otherGiven, edits + 1, scratch) <= edits + 1
            || Distance(&seenLetters, &otherLetters, edits + 1, scratch) <= edits + 1)
            return 1;
    }
    return 0;
}

// FuzzyMatcher of Core.ahk on prepared names: the index (from 0) of the name closest to the reading seen (texts 1 and
// 2: the reading as given and as letters only, lowercase), or -1 if none reaches threshold; -2 when memory runs out,
// -3 for a negative length. Two passes, as given then letters only, keeping the better score; the first words must be
// alike too (0.6), so Lesser, Greater and Perfect are not mixed up. Only names reaching threshold can be best.
// *unclear: the match isn't exact and another name is at most one edit further ("bexr idol": Bear Idol 1 edit, Boar
// Idol 2).
EXPORT int FuzzyMatch(const Name *seen, double threshold, const Name *const *names, int count, int *unclear) {
    int longest = 0, best = NO_MATCH;
    double bestScore = 0;
    *unclear = 0;
    for (int i = -1; i < count; i++) {              // -1: the reading itself
        const Name *name = i < 0 ? seen : names[i];
        for (int k = 0; k < 3; k++) {
            if (name->length[k] < 0 || (k < 2 && name->first[k] < 0))
                return BAD_LENGTH;
            longest = Largest(longest, name->length[k]);
        }
    }
    int *scratch = malloc(sizeof(int) * 2 * ((size_t)longest + 1));
    if (!scratch)
        return NO_MEMORY;
    for (int pass = 1; pass <= 2; pass++)
        for (int i = 0; i < count; i++) {
            double score = Score(seen, pass, names[i], fmax(bestScore, threshold), scratch);
            if (score > bestScore && score >= threshold)
                best = i, bestScore = score;
        }
    if (best != NO_MATCH && bestScore >= threshold)
        *unclear = Unclear(seen, names[best], names, count, scratch);
    else
        best = NO_MATCH;
    free(scratch);
    return best;
}
