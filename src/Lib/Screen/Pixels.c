// Pixels.c  -  the screen reader's pixel loops, built into Pixels.dll by Build-DLLs.cmd at the
// repository's root (MSVC, x64)
// Part of the optional screen reader: Reader.ahk loads the DLL, and Numbers.ahk, IconMatch.ahk and Names.ahk call it.
//
// Each function gives exactly the values its AutoHotkey caller relies on (GrayPixels, FindShapes, ShrinkShape,
// CoarseGrid, CoarseError, GridError, the scores of IconGroup, NameByDrawing's (NameFit, StrayInk),
// Build-KeyNames' InkBox and GrayLevels); RunScreenTests.ahk checks them on every saved picture.

#include <math.h>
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
#define NO_SCORE (-2.0)                             // NameScore of a flat band or drawing: below any correlation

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

// The drawing's sums where it lies on the band with its top-left at (offsetX, offsetY): of its values, of their squares,
// and of each times the band's value under it.
typedef struct {
    double sum, squares, products;
} Overlap;

static Overlap OverlapAt(const Picture *band, const Picture *drawing, int offsetX, int offsetY) {
    Overlap overlap = {0, 0, 0};
    int firstY = offsetY < 0 ? -offsetY : 0, lastY = band->h - offsetY < drawing->h ? band->h - offsetY : drawing->h;
    int firstX = offsetX < 0 ? -offsetX : 0, lastX = band->w - offsetX < drawing->w ? band->w - offsetX : drawing->w;
    for (int y = firstY; y < lastY; y++)
        for (int x = firstX; x < lastX; x++) {
            double value = drawing->gray[(y * drawing->w) + x];
            overlap.sum += value;
            overlap.squares += value * value;
            overlap.products += value * band->gray[((y + offsetY) * band->w) + x + offsetX];
        }
    return overlap;
}

// OverlapAt with the drawing's own sums given (whole: OverlapAt at 0, 0 on a band it fits in): where the drawing lies
// wholly inside the band only the products are added up, in the same order, so the values are OverlapAt's exactly.
static Overlap OverlapWithin(const Picture *band, const Picture *drawing, const Overlap *whole, int offsetX, int offsetY) {
    if (offsetX < 0 || offsetY < 0 || offsetX + drawing->w > band->w || offsetY + drawing->h > band->h)
        return OverlapAt(band, drawing, offsetX, offsetY);
    Overlap overlap = {whole->sum, whole->squares, 0};
    for (int y = 0; y < drawing->h; y++) {
        const uint8_t *row = drawing->gray + ((ptrdiff_t)y * drawing->w);
        const uint8_t *under = band->gray + ((ptrdiff_t)(y + offsetY) * band->w) + offsetX;
        for (int x = 0; x < drawing->w; x++)
            overlap.products += (double)row[x] * under[x];
    }
    return overlap;
}

// How alike a name's drawing is to the band: the best normalized correlation, over the offsets, of the whole band with a
// canvas of its size holding the drawing there and black elsewhere, so the band's text the drawing doesn't explain
// counts against it. From -1 to 1; NO_SCORE when the band, or the drawing within it, is one flat grey. The offset of the
// best into placed (the first of equal scores; the drawing and offsets.x1, y1 when none scores).
EXPORT double NameFit(const NameMatch *match, Placed *placed) {
    const Picture *band = match->band;
    double count = (double)band->w * band->h, bandSum = 0, bandSquares = 0, best = NO_SCORE;
    placed->drawing = match->drawing, placed->x = match->offsets.x1, placed->y = match->offsets.y1;
    for (int i = 0; i < band->w * band->h; i++) {
        bandSum += band->gray[i];
        bandSquares += (double)band->gray[i] * band->gray[i];
    }
    double bandSpread = bandSquares - (bandSum * bandSum / count);
    if (bandSpread <= 0)
        return NO_SCORE;
    const Picture *drawing = match->drawing;
    Overlap whole = {0, 0, 0};                      // the drawing's own sums, the same at every offset inside the band
    for (int i = 0; i < drawing->w * drawing->h; i++) {
        double value = drawing->gray[i];
        whole.sum += value;
        whole.squares += value * value;
    }
    for (int offsetY = match->offsets.y1; offsetY < match->offsets.y2; offsetY++)
        for (int offsetX = match->offsets.x1; offsetX < match->offsets.x2; offsetX++) {
            Overlap overlap = OverlapWithin(band, drawing, &whole, offsetX, offsetY);
            double spread = overlap.squares - (overlap.sum * overlap.sum / count);
            double score = spread > 0 ? (overlap.products - (overlap.sum * bandSum / count)) / sqrt(spread * bandSpread)
                                      : NO_SCORE;
            if (score > best)
                best = score, placed->x = offsetX, placed->y = offsetY;
        }
    return best;
}

// NameFit's score alone.
EXPORT double NameScore(const NameMatch *match) {
    Placed placed;
    return NameFit(match, &placed);
}

// The value of a placed drawing's canvas at (bandX, bandY): the drawing's there, black elsewhere.
static int CanvasAt(const Placed *placed, int bandX, int bandY) {
    const Picture *drawing = placed->drawing;
    int column = bandX - placed->x, row = bandY - placed->y;
    return column >= 0 && row >= 0 && column < drawing->w && row < drawing->h ? drawing->gray[(row * drawing->w) + column]
                                                                              : 0;
}

// True where the placed drawing's canvas has ink (over match->inked) and the band is dark (under match->dark).
static int Stray(const StrayMatch *match, int x, int y) {
    return CanvasAt(&match->drawing, x, y) > match->inked && match->band->gray[(y * match->band->w) + x] < match->dark;
}

// The largest patch of touching pixels (8 neighbours) where a placed drawing has ink and the band hasn't: a stroke of
// the name drawn that the screen doesn't show. A right name's drawing differs only along its strokes' edges, a pixel
// wide (at most 1 on the saved keyboard pictures); a wrong one has a stroke of its own (6 at least: 6's tail for 9, a
// bracket one digit early, a word of another name). -1 when memory runs out.
EXPORT int StrayInk(const StrayMatch *match) {
    const Picture *band = match->band;
    int count = band->w * band->h, largest = 0;
    uint8_t *seen = calloc((size_t)count, 1);
    int32_t *stack = malloc((size_t)count * sizeof(int32_t));
    if (!seen || !stack) {
        free(seen), free(stack);
        return -1;
    }
    for (int start = 0; start < count; start++) {
        if (seen[start] || !Stray(match, start % band->w, start / band->w))
            continue;
        int top = 0, size = 0;
        seen[start] = 1, stack[top++] = start;
        while (top > 0) {
            int cell = stack[--top], x = cell % band->w, y = cell / band->w;
            size++;
            for (int nextY = y - 1; nextY <= y + 1; nextY++)
                for (int nextX = x - 1; nextX <= x + 1; nextX++) {
                    int next = (nextY * band->w) + nextX;
                    if (nextX >= 0 && nextY >= 0 && nextX < band->w && nextY < band->h && !seen[next]
                        && Stray(match, nextX, nextY))
                        seen[next] = 1, stack[top++] = next;
                }
        }
        if (size > largest)
            largest = size;
    }
    free(seen), free(stack);
    return largest;
}

// The box around a drawing's ink, its pixels brighter than cutoff (x2 and y2 exclusive): InkBox of
// Content\Build-KeyNames.ahk, which crops each item name it draws to it.
EXPORT void InkBox(const Picture *picture, int cutoff, Box *ink) {
    const Box whole = {0, 0, picture->w, picture->h};
    BrightBox(picture, &whole, cutoff, ink);
}

// The pixels Content\Build-KeyNames.ahk saves for a name (its GrayLevels): the drawing cropped to map->crop, each
// pixel's coverage (blue) turned into its grey by map->levels.
EXPORT void GrayLevels(const LevelMap *map) {
    const int w = map->crop.x2 - map->crop.x1;
    for (int y = map->crop.y1; y < map->crop.y2; y++) {
        const uint32_t *from = map->bits + ((ptrdiff_t)y * map->width) + map->crop.x1;
        uint32_t *into = map->out + ((ptrdiff_t)(y - map->crop.y1) * w);
        for (int x = 0; x < w; x++)
            into[x] = map->levels[from[x] & CHANNEL];
    }
}
