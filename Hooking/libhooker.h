// libhooker compatibility API
// Tweaks built against libhooker (coolstar's hooking framework)
// will find these symbols and work without recompilation.

#ifndef LIBHOOKER_H
#define LIBHOOKER_H

#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

enum LHOptions {
    LHOptionsNone = 0,
    LHOptionsDefault = 0,
};

struct LHFunctionHook {
    void *function;      // function to hook
    void *replacement;   // replacement function
    void *oldptr;        // pointer to store original
    int options;         // LHOptions
};

struct LHMemoryHook {
    void *destination;
    const void *source;
    size_t length;
};

/// Hook one or more functions.
int LHHookFunctions(struct LHFunctionHook *hooks, int count);

/// Hook memory (write arbitrary bytes).
int LHHookMemory(struct LHMemoryHook *hooks, int count);

/// Hook an Objective-C message.
void LHHookMessage(Class objcClass, SEL selector, void *replacement, void *old_ptr);

/// Check if libhooker is available.
bool LHIsImagePatched(const char *path);

/// Get libhooker version.
const char *LHGetVersion(void);

#ifdef __cplusplus
}
#endif

#endif /* LIBHOOKER_H */
