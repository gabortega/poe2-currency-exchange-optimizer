// Names.c - the two fonts of the Currency Exchange, read from individual glyphs at 1080p.
// Build-DLLs.cmd links both tables into Names.dll. Names.ahk supplies the normalised name band.
#include <intrin.h>
#include <stddef.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include <wchar.h>

#include "Glyph.h"
#include "Names.h"

#define SIDE_RANGE 6
#define SIDE_PAD (SIDE_RANGE + 1) // include the controller frame just outside the name
#define PAD_WIDTH 270
#define PAD_HEIGHT 32
#define SCREEN_LIFT 20
#define PAD_BRIGHT 130
#define PAD_MARGIN 4
#define KEYBOARD_WIDTH 182
#define KEYBOARD_HAVE 174
#define KEYBOARD_HEIGHT 40
#define GLYPH_ROWS 17U
#define GLYPH_WIDTH 18
#define GLYPH_ASCENT 13
#define KEYBOARD_START 4
#define KEYBOARD_LAST_START 9
#define KEYBOARD_INSET 6
#define LEVEL_FIRST 53
#define LEVEL_END 43 // pen at the final l in "(Level " at full size, including the six-column inset
#define KEYBOARD_FULL_BASE 26
#define KEYBOARD_TWO_LINES 30
#define GLYPH_BRIGHT 135
#define GLYPH_COST 7
#define STAR_LEFT 164
#define STAR_BOTTOM 19
#define STAR_TOP_LINE 18
#define STAR_BRIGHT 120
#define STAR_SAMPLE_ROW 5
#define STAR_SAMPLE_COLUMN 171
#define NAME_ROOM 192 // two lines, at least three columns per character

typedef struct {
    wchar_t letter;
    int width;
    uint64_t columns[GLYPH_WIDTH];
} FontGlyph;

#include "GamepadGlyphs.h"
#include "KeyboardGlyphs.h"

typedef struct {
    int score, previous;
    wchar_t letter;
} GlyphStep;

typedef struct {
    uint64_t ink, visible;
} GlyphColumn;

// The favourite star fades the right end of the first line. Ignore its opaque centre. In the fringe,
// undo the dimming measured against the same letters on the left side of the exchange.
static int LetterLight(const Picture *band, int x, int y) {
    enum { GAIN_SCALE = 10 };
    static const int gain[] = {15, 30, 30, 90};
    int value = band->gray[(y * band->w) + x];
    if (band->w != KEYBOARD_HAVE || x < STAR_LEFT || y >= STAR_BOTTOM)
        return value + SCREEN_LIFT;
    if (band->gray[(STAR_SAMPLE_ROW * band->w) + STAR_SAMPLE_COLUMN] > STAR_BRIGHT)
        return -1;
    // First covered column for each row across the points of the star.
    static const int edge[STAR_BOTTOM] = {170, 170, 170, 170, 170, 170, 170, 170, 165, 165,
                                          165, 168, 168, 168, 168, 168, KEYBOARD_HAVE, KEYBOARD_HAVE, KEYBOARD_HAVE,};
    if (x >= edge[y])
        return -1;
    int offset = x - STAR_LEFT, last = (int)_countof(gain) - 1;
    return value * gain[offset < last ? offset : last] / GAIN_SCALE;
}

typedef struct {
    GlyphColumn columns[PAD_WIDTH + 1];
    int prefix[PAD_WIDTH + 2];
    int start, first, partial, origin, last, limit, star, hardware, pad;
    int need; // a reading must score more than this to win (ReadLayouts): the leader less the other line's ink
} Line;

// Keep the same scoring on x64 processors without POPCNT.
static int SoftwareCount(uint64_t bits) {
    int count = 0;
    while (bits) {
        bits &= bits - 1U;
        count++;
    }
    return count;
}

// Three bit planes per column, as in Build-KeyNames.ahk's GlyphColumns.
static GlyphColumn ReadColumn(int x, const Picture *band, int baseline, int *bright) {
    enum { TOP = 3, LOW = 75, HIGH = 195 };
    GlyphColumn column = {0};
    for (unsigned row = 0; row < GLYPH_ROWS; row++) {
        int y = baseline - GLYPH_ASCENT + (int)row;
        if (y < (band->w == PAD_WIDTH ? 0 : TOP) || y >= band->h)
            continue;
        int value = LetterLight(band, x, y);
        if (value < 0)
            continue;
        uint64_t bit = UINT64_C(1) << row;
        column.visible |= bit | (bit << GLYPH_ROWS) | (bit << (2U * GLYPH_ROWS));
        if (value > PAD_BRIGHT + SCREEN_LIFT)
            *bright = 1;
        if (value > LOW)
            column.ink |= bit;
        if (value > GLYPH_BRIGHT)
            column.ink |= bit << GLYPH_ROWS;
        if (value > HIGH)
            column.ink |= bit << (2U * GLYPH_ROWS);
    }
    return column;
}

// Controller lines are centred separately. Start within a left bearing of the first bright column.
static void ReadColumns(const Picture *band, int baseline, Line *line) {
    int pad = band->w == PAD_WIDTH;
    line->pad = pad;
    line->limit = band->w + !pad;
    line->first = band->w;
    line->star = band->w == KEYBOARD_HAVE && baseline <= STAR_TOP_LINE;
    for (int x = pad ? 0 : KEYBOARD_START; x < band->w; x++) {
        int bright = 0;
        GlyphColumn column = ReadColumn(x, band, baseline, &bright);
        // A solid cursor can cover the label without leaving any dark gap. A letter never fills
        // the brightest plane from the ascent through two rows below the baseline.
        const uint64_t solid = (UINT64_C(1) << (GLYPH_ROWS - 1U)) - 1U;
        if (!pad && baseline >= KEYBOARD_TWO_LINES && x < LEVEL_END &&
            ((column.ink >> (2U * GLYPH_ROWS)) & solid) == solid)
            line->partial = 1;
        line->columns[x] = column;
        if (pad ? bright : column.ink != 0) {
            line->last = x;
            if (bright && x < line->first)
                line->first = x;
        }
        int count = line->hardware ? (int)__popcnt64(column.ink) : SoftwareCount(column.ink);
        line->prefix[x + 1] = line->prefix[x] + count;
    }
    line->prefix[band->w + 1] = line->prefix[band->w];
    // A covered keyboard prefix leaves the first visible letter farther right. Keep the missing part explicit.
    if (!pad && line->first > KEYBOARD_LAST_START && line->first < band->w)
        line->partial = 1;
    if (!pad && !line->partial)
        line->first = KEYBOARD_LAST_START;
    int left = line->first > PAD_MARGIN ? line->first - PAD_MARGIN : 0;
    line->start = pad || line->partial ? left : KEYBOARD_START;
}

static __forceinline int GlyphScore(const FontGlyph *glyph, int x, const Line *line, int score,
                                    const GlyphStep *leader) {
    for (int j = 0; j < glyph->width && score > leader->score; j++) {
        GlyphColumn column = line->columns[x + j];
        uint64_t bits = column.ink ^ (glyph->columns[j] & column.visible);
        score -= line->hardware ? (int)__popcnt64(bits) : SoftwareCount(bits);
    }
    return score;
}

// A capital I inside a word looks like a lower-case l in the keyboard font.
static int AllowedLetter(wchar_t letter, const Line *line, int wordStart) {
    return wordStart ? letter != L' ' : line->pad || letter != L'I';
}

static int LetterCost(const Line *line, int x) {
    return line->star && x >= STAR_LEFT ? 1 : GLYPH_COST;
}

// Best path to each pen position. The gain over leaving a span blank is its ink less the bits that
// disagree with the glyph. The per-letter cost discourages splitting a letter into several thin ones.
static int MatchLine(Line *line, const FontGlyph *glyphs, wchar_t *text) {
    GlyphStep steps[PAD_WIDTH + 2] = {0};
    int best = 0;
    for (int x = line->start; x <= line->last; x++) {
        if (x > line->first && !steps[x].score)
            continue;
        if (steps[x].score + line->prefix[line->limit] - line->prefix[x] <= line->need)
            continue; // even the ink left to the right can't lift a reading from here past the leader
        int wordStart = (!steps[x].score && !line->partial) || steps[x].letter == L' ';
        int offset = steps[x].score - line->prefix[x] - LetterCost(line, x);
        for (size_t i = 0; i < _countof(KeyboardGlyphs[0]); i++) {
            const FontGlyph *glyph = &glyphs[i];
            int next = x + glyph->width;
            if (next > line->limit || !AllowedLetter(glyph->letter, line, wordStart))
                continue;
            int score = GlyphScore(glyph, x, line, offset + line->prefix[next], &steps[next]);
            if (score <= steps[next].score)
                continue;
            steps[next] = (GlyphStep){score, x, glyph->letter};
            if (score > steps[best].score)
                best = next;
        }
    }
    int length = 0;
    for (int end = best; steps[end].letter; end = steps[end].previous) {
        line->origin = steps[end].previous;
        length++;
    }
    if (line->partial && length)
        *text++ = L'?';
    text[length] = 0;
    for (int end = best; steps[end].letter; end = steps[end].previous)
        text[--length] = steps[end].letter;
    return steps[best].score;
}

typedef struct {
    const FontGlyph *glyphs;
    int first, second;
} Layout;

// A reading of the band: its text, its score (the ink its glyphs explain, less the bits that disagree) and its quality,
// 0 for none, 1 for a guess, 2 when it explains more ink than it misses (Names.h).
typedef struct {
    wchar_t text[NAME_ROOM];
    int score, quality;
} Reading;

// The full-size "(Level " advances the pen from column 6 to 53. Check each digit and the closing
// bracket separately: a strong prefix must not pay for a missing digit in MatchLine's total.
static int VerifiedLevel(const Line *line, const wchar_t *digits) {
    if (*digits < L'1' || *digits > L'9')
        return 0;
    size_t count = wcsspn(digits, L"0123456789");
    if (wcscmp(digits + count, L")") != 0)
        return 0;
    int x = LEVEL_FIRST;
    for (size_t i = 0; i <= count; i++) {
        const FontGlyph *glyph = KeyboardGlyphs[0];
        size_t index = 0;
        while (index < _countof(KeyboardGlyphs[0]) && glyph[index].letter != digits[i])
            index++;
        if (index == _countof(KeyboardGlyphs[0]))
            return 0;
        int next = x + glyph[index].width;
        if (next > line->limit)
            return 0;
        int ink = line->prefix[next] - line->prefix[x];
        GlyphStep blank = {0};
        if (2 * GlyphScore(&glyph[index], x, line, ink, &blank) <= ink)
            return 0;
        x = next;
    }
    return 1;
}

static int MatchSecond(Line *line, const FontGlyph *glyphs, wchar_t *text, int origin) {
    if (!line->partial) {
        int score = MatchLine(line, glyphs, text);
        const wchar_t prefix[] = L"(Level ";
        size_t length = _countof(prefix) - 1;
        if (!line->pad && wcsncmp(text, prefix, length) == 0 && !VerifiedLevel(line, text + length))
            return 0;
        return score;
    }
    if (glyphs != KeyboardGlyphs[0])
        return 0;
    line->start = line->first = LEVEL_END;
    int score = MatchLine(line, glyphs, text);
    const wchar_t tail[] = L"?l ";
    size_t length = _countof(tail) - 1;
    if (score && wcsncmp(text, tail, length) == 0 && VerifiedLevel(line, text + length))
        return score;
    // Without the l, require the first line to confirm the inset. Never move right to find a digit:
    // a 3 starting at column 58 could be the surviving digit of 13.
    if (origin != KEYBOARD_INSET)
        return 0;
    line->start = line->first = LEVEL_FIRST;
    score = MatchLine(line, glyphs, text);
    return score && VerifiedLevel(line, text + 1) ? score : 0;
}

// Replaces reading only with one scoring higher: reading's score is the leader to beat (0 for none yet). No reading
// scores more than the ink of its lines, so a layout whose lines hold no more is skipped before any glyph is tried.
// Only a clear reading may suggest an unlisted item.
static void ReadLayouts(const Picture *band, const Layout *layouts, int count, Reading *reading) {
    int cpu[4];
    __cpuid(cpu, 1);
    const unsigned popcntBit = 23U;
    int hardware = ((unsigned)cpu[2] & (1U << popcntBit)) != 0;
    for (int i = 0; i < count; i++) {
        const Layout *layout = &layouts[i];
        wchar_t candidate[NAME_ROOM];
        Line top = {0}, bottom = {0};
        top.hardware = bottom.hardware = hardware;
        ReadColumns(band, layout->first, &top);
        int total = top.prefix[band->w];
        if (layout->second) {
            ReadColumns(band, layout->second, &bottom);
            total += bottom.prefix[band->w];
        }
        if (total <= reading->score)
            continue;
        top.need = reading->score - (total - top.prefix[band->w]);
        int score = MatchLine(&top, layout->glyphs, candidate);
        if (!score)
            continue;
        if (layout->second) {
            // Even a perfect second line cannot gain more than its visible ink.
            if (score + bottom.prefix[band->w] <= reading->score)
                continue;
            size_t length = wcslen(candidate);
            candidate[length] = L' ';
            bottom.need = reading->score - score;
            int second = MatchSecond(&bottom, layout->glyphs, &candidate[length + 1], top.origin);
            if (!second)
                continue;
            score += second;
        }
        if (score > reading->score) {
            reading->score = score;
            reading->quality = 1 + (!top.partial && !bottom.partial && 2 * score > total);
            wcscpy_s(reading->text, NAME_ROOM, candidate);
        }
    }
}

typedef void (*BandReader)(const Picture *band, Reading *reading);

// Two faint grooves and the highlight immediately before the keyboard text (columns 2..5).
static int KeyboardBorder(const uint8_t *pixel) {
    enum { MAX_ERROR = 16 };
    static const int border[][4] = {{13, 8, 3, 15}, {13, 8, 11, 39}}; // plain and highlighted
    int least = MAX_ERROR;
    for (size_t type = 0; type < _countof(border); type++) {
        int error = 0;
        for (int i = 0; i < (int)_countof(border[0]); i++)
            error += abs(pixel[i + 2] - border[type][i]);
        if (error < least)
            least = error;
    }
    return MAX_ERROR - least;
}

// Locate the frame once before trying the baselines so the star, bearing and level suffix move together.
static int BandLeft(const Picture *band, int width) {
    enum { SAMPLES = 12, EDGE = 20 };
    int first = (band->h - SAMPLES) / 2;
    int best = SIDE_PAD, high = 0;
    for (int x = SIDE_PAD - SIDE_RANGE; x <= SIDE_PAD + SIDE_RANGE; x++) {
        int score = 0;
        for (int row = 0; row < SAMPLES; row++) {
            const uint8_t *pixel = band->gray + ((ptrdiff_t)(row + first) * band->w) + x;
            if (width == PAD_WIDTH) {
                // Both controller boxes end at a step from dark background to a lighter frame.
                score += pixel[width - 1] < EDGE && pixel[width] >= EDGE;
            } else {
                score += KeyboardBorder(pixel);
            }
        }
        if (score > high || (score == high && abs(x - SIDE_PAD) < abs(best - SIDE_PAD))) {
            high = score;
            best = x;
        }
    }
    return best;
}

// The caller pads both ends equally in normalised rows. Try the centre first so it wins ties.
// Move the whole view, including the rows used to choose the layout and mask the star.
static int SearchBaselines(const Picture *tall, int height, BandReader reader, wchar_t *text) {
    if (tall->h < height || (tall->h - height) % 2)
        return 0;
    int width = tall->w - (2 * SIDE_PAD);
    if (height == PAD_HEIGHT ? width != PAD_WIDTH : width != KEYBOARD_WIDTH && width != KEYBOARD_HAVE)
        return 0;
    int left = BandLeft(tall, width), radius = (tall->h - height) / 2;
    uint8_t pixels[KEYBOARD_HEIGHT * PAD_WIDTH];
    Picture view = {pixels, width, height};
    Reading best = {0};
    for (int step = 0; step <= 2 * radius; step++) {
        int shift = (step + 1) / 2 * (step % 2 ? -1 : 1); // 0, -1, 1, -2, 2, ...: nearest first, so it wins ties
        for (int y = 0; y < height; y++) {
            const uint8_t *source = tall->gray + ((ptrdiff_t)(radius + shift + y) * tall->w) + left;
            memcpy_s(pixels + ((ptrdiff_t)y * width), (size_t)width, source, (size_t)width);
        }
        reader(&view, &best); // the leader so far: a height that can't beat it is skipped (ReadLayouts)
    }
    wcscpy_s(text, NAME_ROOM, best.text);
    return best.quality;
}

// A descender on a single keyboard line ends before row 30.
static void KeyboardBand(const Picture *band, Reading *reading) {
    static const Layout single = {KeyboardGlyphs[0], KEYBOARD_FULL_BASE, 0};
    static const Layout wrapped[] = {
        {KeyboardGlyphs[0], 17, 36}, {KeyboardGlyphs[1], 17, 35}, {KeyboardGlyphs[2], 17, 34},
        {KeyboardGlyphs[3], 17, 33}, {KeyboardGlyphs[4], 17, 32}, {KeyboardGlyphs[5], 18, 32},
    };
    if (band->h != KEYBOARD_HEIGHT || (band->w != KEYBOARD_WIDTH && band->w != KEYBOARD_HAVE))
        return;
    for (int y = KEYBOARD_TWO_LINES; y < KEYBOARD_HEIGHT; y++)
        for (int x = KEYBOARD_START; x < STAR_LEFT; x++)
            if (band->gray[(y * band->w) + x] > GLYPH_BRIGHT) {
                ReadLayouts(band, wrapped, (int)_countof(wrapped), reading);
                return;
            }
    ReadLayouts(band, &single, 1, reading);
}

// On the controller, isolated descenders light at most three pixels below a one-line name.
// A full bottom row lights at least 30 on the saved pictures.
static int Occupied(const Picture *band, int row) {
    enum { MIN_INK = 10 };
    int count = 0;
    for (int x = 0; x < band->w; x++)
        if (band->gray[(row * band->w) + x] > PAD_BRIGHT && ++count >= MIN_INK)
            return 1;
    return 0;
}

static void GamepadBand(const Picture *band, Reading *reading) {
    enum { TOP_LINE = 5, FULL_BOTTOM = 22, MIDDLE_BOTTOM = 21, SMALLEST = 5 };
    static const Layout full = {GamepadGlyphs[0], 23, 0};
    static const Layout middle[] = {
        {GamepadGlyphs[1], 22, 0}, {GamepadGlyphs[2], 22, 0}, {GamepadGlyphs[3], 22, 0}, {GamepadGlyphs[4], 22, 0},
    };
    static const Layout small = {GamepadGlyphs[SMALLEST], 21, 0};
    static const Layout wrapped = {GamepadGlyphs[SMALLEST], 13, 30};
    if (band->w != PAD_WIDTH || band->h != PAD_HEIGHT)
        return;
    if (Occupied(band, TOP_LINE))
        ReadLayouts(band, &wrapped, 1, reading);
    else if (Occupied(band, FULL_BOTTOM))
        ReadLayouts(band, &full, 1, reading);
    else if (Occupied(band, MIDDLE_BOTTOM))
        ReadLayouts(band, middle, (int)_countof(middle), reading);
    else
        ReadLayouts(band, &small, 1, reading);
}

int ReadKeyboardLetters(const Picture *band, wchar_t *text) {
    return SearchBaselines(band, KEYBOARD_HEIGHT, KeyboardBand, text);
}

int ReadGamepadLetters(const Picture *band, wchar_t *text) {
    return SearchBaselines(band, PAD_HEIGHT, GamepadBand, text);
}
