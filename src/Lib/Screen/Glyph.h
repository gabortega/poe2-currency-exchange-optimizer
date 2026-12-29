// Glyph.h  -  what Pixels.c, Names.c and Numbers.c share: the types their callers pack (a picture, a box, a grid, a
// table of shapes), a shape shrunk to a grid of brightness levels, and the box around a shape's bright pixels. One copy,
// so the three DLLs measure shapes alike.
#ifndef GLYPH_H
#define GLYPH_H

#include <stdint.h>

#define SHAPE_COLUMNS 8                             // a letter or digit shape: 8 x 10 brightness levels
#define SHAPE_ROWS 10
#define SHAPE_LEVELS (SHAPE_COLUMNS * SHAPE_ROWS)
#define LEVEL_FLOOR 50                              // a cell's level: (average - 50) x 10 / 160, from 0 to 9
#define LEVEL_SCALE 10
#define LEVEL_SPAN 160
#define LEVEL_TOP 9

// Brightness values (0 to 255), row by row, w wide and h high (h unused where only a part is read). The Picture that
// Numbers.ahk's PicturePack packs (16 bytes).
typedef struct {
    const uint8_t *gray;
    int w, h;
} Picture;

// An area of a picture, x2 and y2 exclusive (16 bytes: BoxPack).
typedef struct {
    int x1, y1, x2, y2;
} Box;

// A grid of cols x rows levels, row by row, into levels (16 bytes: ShrinkShape packs it).
typedef struct {
    int cols, rows;
    uint8_t *levels;
} Grid;

// A letter or digit shape as Names.ahk's ShapePack packs it (88 bytes): its 8 x 10 brightness levels (0 to 9, row by
// row), its width in twentieths of its height (letters only), and its character.
typedef struct {
    uint8_t level[SHAPE_LEVELS];
    int32_t aspect;
    uint16_t letter;
    uint16_t unused;
} Shape;

// count shapes in their table's order, and the error above which none counts (digits only); 16 bytes: ShapeTablePack.
typedef struct {
    const Shape *shapes;
    int count, maxError;
} ShapeTable;

// The area box of picture shrunk to grid->cols x grid->rows levels: each cell's average brightness, (average - 50) x 10
// / 160, between 0 and 9. ShrinkShape of Numbers.ahk calls it through Pixels.dll.
static __inline void ShrinkGrid(const Picture *picture, const Box *box, const Grid *grid) {
    int areaWidth = box->x2 - box->x1, areaHeight = box->y2 - box->y1;
    for (int j = 0; j < grid->rows; j++) {
        int top = box->y1 + (j * areaHeight / grid->rows);
        int bottom = box->y1 + ((((j + 1) * areaHeight) + grid->rows - 1) / grid->rows);
        if (bottom < top + 1)
            bottom = top + 1;
        for (int i = 0; i < grid->cols; i++) {
            int left = box->x1 + (i * areaWidth / grid->cols);
            int right = box->x1 + ((((i + 1) * areaWidth) + grid->cols - 1) / grid->cols);
            if (right < left + 1)
                right = left + 1;
            long sum = 0;
            for (int y = top; y < bottom; y++)
                for (int x = left; x < right; x++)
                    sum += picture->gray[(y * picture->w) + x];
            long level = ((sum / ((long)(bottom - top) * (right - left))) - LEVEL_FLOOR) * LEVEL_SCALE;
            level = level < 0 ? 0 : level / LEVEL_SPAN;   // AutoHotkey's floor and C's truncation differ only below 0
            grid->levels[(j * grid->cols) + i] = (uint8_t)(level > LEVEL_TOP ? LEVEL_TOP : level);
        }
    }
}

// The box around the pixels brighter than cutoff in area (columns x1..x2 - 1, rows y1..y2 - 1) into bright. With none,
// bright->x1 = area x2, x2 = area x1, y1 = area y2 and y2 = area y1 (x2 > x1 fails).
static __inline void BrightBox(const Picture *picture, const Box *area, int cutoff, Box *bright) {
    bright->x1 = area->x2, bright->y1 = area->y2, bright->x2 = area->x1, bright->y2 = area->y1;
    for (int y = area->y1; y < area->y2; y++)
        for (int x = area->x1; x < area->x2; x++)
            if (picture->gray[(y * picture->w) + x] > cutoff) {
                if (x < bright->x1)
                    bright->x1 = x;
                if (x + 1 > bright->x2)
                    bright->x2 = x + 1;
                if (y < bright->y1)
                    bright->y1 = y;
                if (y + 1 > bright->y2)
                    bright->y2 = y + 1;
            }
}

#endif
