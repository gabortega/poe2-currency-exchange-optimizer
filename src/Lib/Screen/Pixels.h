// Pixels.h  -  what Pixels.dll exports (Pixels.c), and the types only its icon and name matching use. AutoHotkey calls
// these by name (Numbers.ahk, IconMatch.ahk, Names.ahk, and Content\Build-KeyNames.ahk); the declarations here are the
// DLL's interface.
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

// A name's drawing (KeyboardNames.png) laid on a band of the screen where a name may be: the drawing's top-left tried
// at every offset of offsets (x1 to x2 - 1, y1 to y2 - 1). 32 bytes: NameByDrawing (Names.ahk) packs it.
typedef struct {
    const Picture *band, *drawing;
    Box offsets;
} NameMatch;

// A drawing where it lies on a band, its top-left at (x, y). 16 bytes: NameFit writes it, NameByDrawing reads it.
typedef struct {
    const Picture *drawing;
    int x, y;
} Placed;

// A drawing where it fits on the band, checked for ink the band doesn't show: the drawing over inked where the band is
// under dark. 32 bytes: NameByDrawing (Names.ahk) packs it.
typedef struct {
    const Picture *band;
    Placed drawing;
    int inked, dark;
} StrayMatch;

// A drawing as Content\Build-KeyNames.ahk saves it: the area crop of bits (width pixels a row, BGRA, white on black, so
// blue is the coverage), each pixel through levels (256 BGRA pixels, one a coverage) into out, the crop's width a row.
// 48 bytes: GrayLevels (Build-KeyNames.ahk) packs it.
typedef struct {
    const uint32_t *bits;
    int width;
    Box crop;
    const uint32_t *levels;
    uint32_t *out;
} LevelMap;

EXPORT void Gray(const uint32_t *bits, uint8_t *gray, int count);
EXPORT int Shapes(const Picture *picture, int cutoff, int32_t *shapes, int max);
EXPORT void Shrink(const Picture *picture, const Box *box, const Grid *grid);
EXPORT void Coarse(const uint8_t *grid, int size, int blocks, uint16_t *coarse);
EXPORT double Difference(const uint8_t *a, const uint8_t *b, int size, double limit);
EXPORT double CoarseDifference(const uint16_t *a, const uint16_t *b, const IconSizes *sizes);
EXPORT void IconErrors(const uint8_t *grid, const uint16_t *coarse, const IconSet *icons, double *errors);
EXPORT double NameScore(const NameMatch *match);
EXPORT double NameFit(const NameMatch *match, Placed *placed);
EXPORT int StrayInk(const StrayMatch *match);
EXPORT void InkBox(const Picture *picture, int cutoff, Box *ink);
EXPORT void GrayLevels(const LevelMap *map);

#endif
