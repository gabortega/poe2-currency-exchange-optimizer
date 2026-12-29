// Numbers.c  -  the digit matching of Numbers.ahk (MatchDigit, MatchPair, with BrightPart inside), built into
// Numbers.dll by Build-DLLs.cmd at the repository's root (MSVC, x64)
// Part of the optional screen reader: Reader.ahk loads the DLL, and MatchDigit and MatchPair in Numbers.ahk call it.
//
// Each function gives exactly the values its AutoHotkey caller relies on; RunScreenTests.ahk reads every number of
// the saved pictures with it. Numbers.ahk's other loops (GrayPixels, FindShapes, ShrinkShape) are in Pixels.dll.

#include <stdint.h>
#include <wchar.h>

#include "Glyph.h"
#include "Numbers.h"

#define CUT_MIN 3                                   // a digit of a pair is at least 3 columns wide
#define DIGIT_HEIGHT 8                              // the fewest rows of a digit's bright pixels

// The digit closest to the area box (shrunk to 8 x 10) among the digit shapes, in DigitShapes' order (DigitPack), as
// its character; 0 if none is under digits->maxError. *bestError: its error, or digits->maxError.
EXPORT int MatchDigit(const Picture *picture, const Box *box, const ShapeTable *digits, int *bestError) {
    uint8_t levels[SHAPE_LEVELS];
    Grid grid = {SHAPE_COLUMNS, SHAPE_ROWS, levels};
    ShrinkGrid(picture, box, &grid);
    int best = 0;
    *bestError = digits->maxError;
    for (int k = 0; k < digits->count; k++) {
        int err = 0;
        for (int i = 0; i < SHAPE_LEVELS; i++)
            err += (levels[i] - digits->shapes[k].level[i]) * (levels[i] - digits->shapes[k].level[i]);
        if (err < *bestError)
            best = digits->shapes[k].letter, *bestError = err;
    }
    return best;
}

// Two digits that touch at this cut-off: every column from x1 + 3 to x2 - 3 tried as the cut, each side's bright part
// (BrightPart of Numbers.ahk: none without a column, or under 8 rows) matched as a digit, the cut with both digits and
// the lowest total kept (under 2 x digits->maxError). The two characters go to pair; returns 1, or 0 when no cut gives
// two digits.
EXPORT int MatchPair(const Picture *picture, const Box *box, int cutoff, const ShapeTable *digits, wchar_t *pair) {
    int found = 0, bestError = 2 * digits->maxError;
    for (int cut = box->x1 + CUT_MIN; cut <= box->x2 - CUT_MIN; cut++) {
        Box leftArea = {box->x1, box->y1, cut, box->y2}, rightArea = {cut, box->y1, box->x2, box->y2}, left, right;
        BrightBox(picture, &leftArea, cutoff, &left);
        BrightBox(picture, &rightArea, cutoff, &right);
        if (left.x2 <= left.x1 || left.y2 - left.y1 < DIGIT_HEIGHT || right.x2 <= right.x1
            || right.y2 - right.y1 < DIGIT_HEIGHT)
            continue;
        int leftError = 0, rightError = 0;
        int a = MatchDigit(picture, &left, digits, &leftError), b = MatchDigit(picture, &right, digits, &rightError);
        if (a && b && leftError + rightError < bestError)
            pair[0] = (wchar_t)a, pair[1] = (wchar_t)b, pair[2] = 0, bestError = leftError + rightError, found = 1;
    }
    return found;
}
