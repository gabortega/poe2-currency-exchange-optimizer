// Pixels.c  -  the screen reader's pixel loops, built into Pixels.dll by Build-DLLs.cmd at the
// repository's root (MSVC, x64)
// Part of the optional screen reader: Reader.ahk loads the DLL, and Numbers.ahk and IconMatch.ahk call it.
//
// Each function gives exactly the values its AutoHotkey caller relies on (GrayPixels, FindShapes, ShrinkShape,
// CoarseGrid, CoarseError, GridError, the scores of IconGroup); RunScreenTests.ahk checks them on every saved picture.

#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>

#include "Glyph.h"
#include "Pixels.h"

#define GRAY_RED 77U                                // brightness: (red x 77 + green x 150 + blue x 29) >> 8
#define GRAY_GREEN 150U
#define GRAY_BLUE 29U
#define GRAY_SHIFT 8U
#define CHANNEL 255U                                // one colour channel of a BGRA pixel
#define RED_SHIFT 16U
#define GREEN_SHIFT 8U
#define COLOURS 3                                   // red, green, blue in an icon grid
#define SHAPE_FIELDS 4                              // a shape found: x1, y1, x2, y2
#define SHAPE_PIXELS 2                              // the fewest pixels a shape has

// Brightness of BGRA pixels, as a DIB section holds them: (red * 77 + green * 150 + blue * 29) >> 8.
EXPORT void Gray(const uint32_t *bits, uint8_t *gray, int count) {
    for (int i = 0; i < count; i++) {
        uint32_t c = bits[i];
        gray[i] = (uint8_t)(((((c >> RED_SHIFT) & CHANNEL) * GRAY_RED) + (((c >> GREEN_SHIFT) & CHANNEL) * GRAY_GREEN)
                             + ((c & CHANNEL) * GRAY_BLUE)) >> GRAY_SHIFT);
    }
}

// The unseen neighbours of cell (8 around it) brighter than cutoff, marked seen and pushed on stack from top. Returns
// the new top.
static int PushNeighbours(const Picture *picture, int cutoff, uint8_t *seen, int cell, int32_t *stack, int top) {
    int cellX = cell % picture->w, cellY = cell / picture->w;
    for (int y = cellY - 1; y <= cellY + 1; y++)
        for (int x = cellX - 1; x <= cellX + 1; x++) {
            if (x < 0 || y < 0 || x >= picture->w || y >= picture->h)
                continue;
            int next = (y * picture->w) + x;
            if (seen[next] || picture->gray[next] <= cutoff)
                continue;
            seen[next] = 1;
            stack[top++] = next;
        }
    return top;
}

// The group of touching pixels brighter than cutoff that start (already seen) belongs to: its box into extent (x2, y2
// exclusive). Returns its size in pixels.
static int Flood(const Picture *picture, int cutoff, uint8_t *seen, int32_t *stack, int start, Box *extent) {
    int top = 0, size = 0;
    extent->x1 = extent->x2 = start % picture->w, extent->y1 = extent->y2 = start / picture->w;
    stack[top++] = start;
    while (top) {
        int cell = stack[--top], cellX = cell % picture->w, cellY = cell / picture->w;
        size++;
        if (cellX < extent->x1)
            extent->x1 = cellX;
        if (cellX > extent->x2)
            extent->x2 = cellX;
        if (cellY < extent->y1)
            extent->y1 = cellY;
        if (cellY > extent->y2)
            extent->y2 = cellY;
        top = PushNeighbours(picture, cutoff, seen, cell, stack, top);
    }
    extent->x2++, extent->y2++;
    return size;
}

// Groups of touching pixels brighter than cutoff (8 neighbours), found column by column from the left, each of at
// least 2 pixels: x1, y1, x2, y2 (x2 and y2 exclusive) into shapes, at most max of them. Returns how many, or -1 when
// memory runs out.
EXPORT int Shapes(const Picture *picture, int cutoff, int32_t *shapes, int max) {
    uint8_t *seen = calloc((size_t)picture->w * picture->h, 1);
    int32_t *stack = malloc((size_t)picture->w * picture->h * sizeof(int32_t));
    int found = 0;
    if (!seen || !stack) {
        free(seen), free(stack);
        return -1;
    }
    for (int x = 0; x < picture->w; x++)
        for (int y = 0; y < picture->h; y++) {
            int start = (y * picture->w) + x;
            if (seen[start] || picture->gray[start] <= cutoff)
                continue;
            seen[start] = 1;
            Box extent;
            if (Flood(picture, cutoff, seen, stack, start, &extent) >= SHAPE_PIXELS && found < max) {
                int32_t *shape = shapes + ((ptrdiff_t)found * SHAPE_FIELDS);
                shape[0] = extent.x1, shape[1] = extent.y1, shape[2] = extent.x2, shape[3] = extent.y2;
                found++;
            }
        }
    free(seen), free(stack);
    return found;
}

// An area shrunk to cols x rows levels of brightness, 0 to 9, row by row: each cell the average of its pixels
// (ShrinkGrid in Glyph.h, which Names.c and Numbers.c use too).
EXPORT void Shrink(const Picture *picture, const Box *box, const Grid *grid) {
    ShrinkGrid(picture, box, grid);
}

// A size x size grid of colours (red, green, blue bytes) summed into blocks x blocks block sums, per colour.
EXPORT void Coarse(const uint8_t *grid, int size, int blocks, uint16_t *coarse) {
    int cells = size / blocks;
    for (int k = 0; k < blocks * blocks * COLOURS; k++)
        coarse[k] = 0;
    for (int y = 0; y < size; y++)
        for (int x = 0; x < size; x++)
            for (int c = 0; c < COLOURS; c++)
                coarse[((((y / cells) * blocks) + (x / cells)) * COLOURS) + c] += grid[(((y * size) + x) * COLOURS) + c];
}

// The average difference of two grids per colour value; past limit, limit + 1 (it stops there: most icons are far).
EXPORT double Difference(const uint8_t *a, const uint8_t *b, int size, double limit) {
    double stop = limit * size;
    long total = 0;
    for (int k = 0; k < size; k++) {
        total += abs(a[k] - b[k]);
        if (total > stop)
            return limit + 1;
    }
    return (double)total / size;
}

// The coarse grids' difference on the scale of Difference, which it never exceeds: sizes->values is the full grid's.
EXPORT double CoarseDifference(const uint16_t *a, const uint16_t *b, const IconSizes *sizes) {
    long total = 0;
    for (int k = 0; k < sizes->coarseValues; k++)
        total += abs(a[k] - b[k]);
    return (double)total / sizes->values;
}

// IconGroup's scores for the icons of icons against the picture's grid and coarse grid: each icon's error, its full grid
// compared only when its coarse grid can still come within icons->gap of the best so far.
EXPORT void IconErrors(const uint8_t *grid, const uint16_t *coarse, const IconSet *icons, double *errors) {
    double best = icons->maxError;
    for (int i = 0; i < icons->count; i++) {
        double limit = best + icons->gap;
        double err = CoarseDifference(coarse, icons->coarses + ((size_t)i * icons->sizes.coarseValues), &icons->sizes)
                         > limit
            ? limit + 1 : Difference(grid, icons->grids + ((size_t)i * icons->sizes.values), icons->sizes.values, limit);
        errors[i] = err;
        if (err < best)
            best = err;
    }
}
