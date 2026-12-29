// Names.h  -  what Names.dll exports (Names.c). AutoHotkey calls it by name (ReadPart in Names.ahk); the declaration
// here is the DLL's interface.
#ifndef NAMES_H
#define NAMES_H

#include <wchar.h>

#include "Glyph.h"

#define EXPORT __declspec(dllexport)

EXPORT int ReadPart(const Picture *picture, const Box *part, const ShapeTable *letters, int cutoff, int digits,
                    wchar_t *text);

#endif
