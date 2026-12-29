// Pixels.h  -  what Pixels.dll exports (Pixels.c), and the types only its icon matching uses. AutoHotkey calls these
// by name (Numbers.ahk, IconMatch.ahk); the declarations here are the DLL's interface.
#ifndef PIXELS_H
#define PIXELS_H

#include <stdint.h>

#include "Glyph.h"

#define EXPORT __declspec(dllexport)

// How many colour values a full icon grid holds, and how many block sums its coarse grid (IconMatch.ahk: IconGridSize²
// x 3, IconCoarseSize² x 3). 8 bytes: CoarseError packs it.
typedef struct {
    int values, coarseValues;
} IconSizes;

// count icons in a row, as IconPack holds them: every full grid one after the other, every coarse grid likewise; the
// error above which no icon matches, and the gap within which icons count as one picture. 48 bytes: IconGroup packs it.
typedef struct {
    const uint8_t *grids;
    const uint16_t *coarses;
    int count;
    IconSizes sizes;
    double maxError, gap;
} IconSet;

EXPORT void Gray(const uint32_t *bits, uint8_t *gray, int count);
EXPORT int Shapes(const Picture *picture, int cutoff, int32_t *shapes, int max);
EXPORT void Shrink(const Picture *picture, const Box *box, const Grid *grid);
EXPORT void Coarse(const uint8_t *grid, int size, int blocks, uint16_t *coarse);
EXPORT double Difference(const uint8_t *a, const uint8_t *b, int size, double limit);
EXPORT double CoarseDifference(const uint16_t *a, const uint16_t *b, const IconSizes *sizes);
EXPORT void IconErrors(const uint8_t *grid, const uint16_t *coarse, const IconSet *icons, double *errors);

#endif
