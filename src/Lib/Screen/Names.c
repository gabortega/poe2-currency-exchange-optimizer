// Names.c  -  the letter reading of Names.ahk (ReadPart, with SplitPart and MatchLetter inside), built into Names.dll
// by Build-DLLs.cmd at the repository's root (MSVC, x64)
// Part of the optional screen reader: Reader.ahk loads the DLL, and ReadPart in Names.ahk calls it.
//
// ReadPart gives exactly the values its AutoHotkey caller relies on; RunScreenTests.ahk reads every name of the saved
// pictures with it.

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <wchar.h>

#include "Glyph.h"
#include "Names.h"

#define NONE 999999                                 // the error of no letter
#define TEXT_ROOM 5                                 // up to 4 letters and the end of the text
#define MAX_LETTERS 4                               // a part is read as 1 to 4 letters that touch
#define CUT_MIN 3                                   // a letter in a part is 3 to 17 columns wide
#define CUT_MAX 17
#define WIDTH_PER_LETTER 6                          // a part narrower than 6 columns a letter isn't read as that many
#define EXTRA_LETTERS 60                            // added to a reading as 2 to 4 letters, so one letter wins a tie
#define CLEAR 120                                   // a reading under this error: no more letters tried
#define LETTER_HEIGHT 8                             // the fewest rows of a letter's bright pixels
#define ASPECT_SCALE 20                             // a shape's width in twentieths of its height, at most 60
#define ASPECT_TOP 60

// A reading of columns of a part: its error and its letters ("?" for none); known: already worked out.
typedef struct {
    int err, known;
    wchar_t text[TEXT_ROOM];
} Hit;

// One ReadPart: the picture, the part, the cut-off, whether digits count, the letter shapes; the letters already
// matched between two columns (MatchLetter's cache: cache[(from - x1) * (width + 1) + end - x1]) and the part's columns
// from a column to its end read as 1 to 4 letters (split[(letters - 1) * (width + 1) + from - x1]).
typedef struct {
    const Picture *picture;
    const ShapeTable *letters;
    Box part;
    int cutoff, digits, width;
    Hit *cache, *split;
} Reading;

static Hit Nothing(void) {
    Hit hit = {NONE, 1, L"?"};
    return hit;
}

static int Smallest(int a, int b) { return a < b ? a : b; }

// The columns from..end - 1 of the part against every letter shape: the bright pixels' box shrunk to 8 x 10, and the
// sum of squared differences, its width (in twentieths of its height) first; each shape dropped once past the best.
static Hit MatchLetter(Reading *reading, int from, int end) {
    Hit *kept = &reading->cache[((from - reading->part.x1) * (reading->width + 1)) + end - reading->part.x1];
    if (kept->known)
        return *kept;
    Hit best = Nothing();
    Box area = {from, reading->part.y1, end, reading->part.y2}, bright;
    BrightBox(reading->picture, &area, reading->cutoff, &bright);
    if (bright.x2 > bright.x1 && bright.y2 - bright.y1 >= LETTER_HEIGHT) {
        uint8_t levels[SHAPE_LEVELS];
        Grid grid = {SHAPE_COLUMNS, SHAPE_ROWS, levels};
        ShrinkGrid(reading->picture, &bright, &grid);
        int aspect = Smallest(ASPECT_TOP, (bright.x2 - bright.x1) * ASPECT_SCALE / (bright.y2 - bright.y1));
        for (int k = 0; k < reading->letters->count; k++) {
            const Shape *shape = &reading->letters->shapes[k];
            if (shape->letter >= L'0' && shape->letter <= L'9' && !reading->digits)
                continue;
            int err = (aspect - shape->aspect) * (aspect - shape->aspect);
            int i = 0;
            for (; i < SHAPE_LEVELS && err < best.err; i++)
                err += (levels[i] - shape->level[i]) * (levels[i] - shape->level[i]);
            if (err >= best.err)
                continue;
            best.err = err, best.text[0] = (wchar_t)shape->letter, best.text[1] = 0;
        }
    }
    *kept = best;
    return best;
}

// The part's columns from each of first..last to its end read as letters letters, where not known yet: every cut 3 to
// 17 columns on, the left part as one letter and the rest as letters - 1 (filled before), the cut with the lowest total
// kept, the first of a tie. SplitPart of Names.ahk, level by level instead of by recursion: the same readings.
static void FillSplit(Reading *reading, int letters, int first, int last) {
    for (int from = first; from <= last; from++) {
        Hit *slot = &reading->split[((letters - 1) * (reading->width + 1)) + from - reading->part.x1];
        if (slot->known)
            continue;
        Hit best = Nothing();
        if (letters == 1)
            best = MatchLetter(reading, from, reading->part.x2);
        int lastCut = Smallest(from + CUT_MAX, reading->part.x2 - (CUT_MIN * (letters - 1)));
        for (int x = from + CUT_MIN; letters > 1 && x <= lastCut; x++) {
            Hit left = MatchLetter(reading, from, x);
            if (left.err >= best.err)
                continue;
            const Hit *right = &reading->split[((letters - 2) * (reading->width + 1)) + x - reading->part.x1];
            if (left.err + right->err < best.err) {
                best.err = left.err + right->err;
                wcscpy_s(best.text, TEXT_ROOM, left.text);
                wcscat_s(best.text, TEXT_ROOM, right->text);
            }
        }
        *slot = best;
    }
}

// The part read as letters letters from its first column: the levels below it filled where a cut can reach (3 columns
// on and after), then its own.
static Hit SplitPart(Reading *reading, int letters) {
    for (int level = 1; level < letters; level++)
        FillSplit(reading, level, reading->part.x1 + CUT_MIN, reading->part.x2);
    FillSplit(reading, letters, reading->part.x1, reading->part.x1);
    return reading->split[(ptrdiff_t)(letters - 1) * (reading->width + 1)];
}

// ReadPart of Names.ahk: the part of picture read as one letter, or as 2 to 4 that touch (60 more per reading of
// several, so one letter wins a tie). digits: digits count too (only after "LEVEL"). letters: the letter shapes in
// LetterShapes' order (ShapePack). The letters go to text (room for 5); returns the error, or -1 when memory runs out.
EXPORT int ReadPart(const Picture *picture, const Box *part, const ShapeTable *letters, int cutoff, int digits,
                    wchar_t *text) {
    int width = part->x2 - part->x1;
    Reading reading = {picture, letters, *part, cutoff, digits, width, NULL, NULL};
    reading.cache = calloc((size_t)(width + 1) * (width + 1), sizeof(Hit));
    reading.split = calloc((size_t)MAX_LETTERS * (width + 1), sizeof(Hit));
    if (!reading.cache || !reading.split) {
        free(reading.cache), free(reading.split);
        return -1;
    }
    Hit best = Nothing();
    for (int count = 1; count <= MAX_LETTERS; count++) {
        if (count > 1 && (width < WIDTH_PER_LETTER * count || best.err < CLEAR))
            break;
        if (width > CUT_MAX * count)
            continue;
        Hit hit = SplitPart(&reading, count);
        int err = (hit.err / count) + (count > 1 ? EXTRA_LETTERS : 0);
        if (err < best.err) {
            best.err = err;
            wcscpy_s(best.text, TEXT_ROOM, hit.text);
        }
    }
    free(reading.cache), free(reading.split);
    wcscpy_s(text, TEXT_ROOM, best.text);
    return best.err;
}
