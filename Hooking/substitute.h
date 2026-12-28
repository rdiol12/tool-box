// Substitute compatibility API
// Tweaks built against Substitute (comex's hooking framework,
// used by Taurine, Odyssey, unc0ver) will find these symbols.

#ifndef SUBSTITUTE_H
#define SUBSTITUTE_H

#include <stdbool.h>
#include <stddef.h>

#ifdef __cplusplus
extern "C" {
#endif

// Hook record for SubHookFunctions
struct substitute_function_hook {
    void *function;      // function to hook
    void *replacement;   // replacement
    void *old_ptr;       // out: original function
    int options;         // reserved
};

// Hook result
enum substitute_error {
    SUBSTITUTE_OK = 0,
    SUBSTITUTE_ERR_UNKNOWN = 1,
    SUBSTITUTE_ERR_VM = 2,
};

/// Hook one or more functions. Returns SUBSTITUTE_OK on success.
int substitute_hook_functions(const struct substitute_function_hook *hooks,
                              size_t nhooks,
                              void *allocator, // unused, pass NULL
                              int options);

/// Hook an Objective-C message.
int substitute_hook_objc_message(Class klass, SEL selector,
                                 void *replacement, void **old_ptr,
                                 bool *created);

/// Get an image handle by name.
void *substitute_open_image(const char *path);

/// Close an image handle.
void substitute_close_image(void *handle);

/// Find a symbol in an image.
int substitute_find_private_syms(void *handle,
                                 const char **names,
                                 void **syms,
                                 size_t nsyms);

#ifdef __cplusplus
}
#endif

#endif /* SUBSTITUTE_H */
