// Names.h - character readers called from Names.ahk.
#ifndef NAMES_H
#define NAMES_H

#include <wchar.h>

#include "Glyph.h"

#define EXPORT __declspec(dllexport)

// band: the name band with SIDE_PAD extra columns each side, and
// with equal padding above and below its 40 keyboard or 32 controller rows.
// Room for 192 wchar_t including the terminator. Returns 0 for no reading, 1 for a guess, 2 for a clear reading.
EXPORT int ReadKeyboardLetters(const Picture *band, wchar_t *text);
EXPORT int ReadGamepadLetters(const Picture *band, wchar_t *text);

#endif
