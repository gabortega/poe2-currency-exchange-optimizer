// Numbers.h  -  what Numbers.dll exports (Numbers.c). AutoHotkey calls them by name (MatchDigit, MatchPair in
// Numbers.ahk); the declarations here are the DLL's interface.
#ifndef NUMBERS_H
#define NUMBERS_H

#include <wchar.h>

#include "Glyph.h"

#define EXPORT __declspec(dllexport)

EXPORT int MatchDigit(const Picture *picture, const Box *box, const ShapeTable *digits, int *bestError);
EXPORT int MatchPair(const Picture *picture, const Box *box, int cutoff, const ShapeTable *digits, wchar_t *pair);

#endif
