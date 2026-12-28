// fishhook — rebind symbols in Mach-O images at runtime.
// Based on Facebook's fishhook (BSD-3-Clause).
// Reimplemented for toolbox integration.

#ifndef fishhook_h
#define fishhook_h

#include <stddef.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

struct rebinding {
    const char *name;       // symbol name to rebind
    void *replacement;      // new function pointer
    void **replaced;        // out: original function pointer
};

/// Rebind symbols in all loaded images.
/// Returns 0 on success.
int rebind_symbols(struct rebinding rebindings[], size_t rebindings_nel);

/// Rebind symbols only in the specified image (by header).
int rebind_symbols_image(void *header, intptr_t slide,
                         struct rebinding rebindings[], size_t rebindings_nel);

#ifdef __cplusplus
}
#endif

#endif /* fishhook_h */
