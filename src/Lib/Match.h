// Match.h  -  what Match.dll exports (Match.c), and the records Core.ahk packs for it. AutoHotkey calls these by name
// (FuzzyMatcher, EditDistance in Core.ahk; Work in CoreTests.ahk); the declarations here are the DLL's interface.
#ifndef MATCH_H
#define MATCH_H

#include <wchar.h>

#define EXPORT __declspec(dllexport)

// A text and its length in UTF-16 units (16 bytes: TextPack in Core.ahk).
typedef struct {
    const wchar_t *chars;
    int length;
} Text;

// A name as Core.ahk's NameRecord packs it (48 bytes): text 0 the name, 1 its lowercase form, 2 its lowercase
// letters-only form (AlphaNumeric), with their lengths in UTF-16 units; first: the length of the first word of texts 1
// and 2.
typedef struct {
    const wchar_t *text[3];
    int length[3];
    int first[2];
} Name;

// The work of the distances since the last call of Work (16 bytes): the cells worked out, and the cells a full count
// of the same distances would need.
typedef struct {
    long long worked, full;
} WorkCount;

EXPORT void Work(WorkCount *count);
EXPORT int EditDistance(const Text *source, const Text *target, int limit);
EXPORT int FuzzyMatch(const Name *seen, double threshold, const Name *const *names, int count, int *unclear);

#endif
