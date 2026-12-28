// Substitute compatibility — routes to our Substrate/fishhook implementation.

#import "substitute.h"
#import "substrate.h"
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int substitute_hook_functions(const struct substitute_function_hook *hooks,
                              size_t nhooks,
                              void *allocator,
                              int options) {
    if (!hooks || nhooks == 0) return SUBSTITUTE_ERR_UNKNOWN;
    for (size_t i = 0; i < nhooks; i++) {
        MSHookFunction(hooks[i].function, hooks[i].replacement, (void **)hooks[i].old_ptr);
    }
    return SUBSTITUTE_OK;
}

int substitute_hook_objc_message(Class klass, SEL selector,
                                 void *replacement, void **old_ptr,
                                 bool *created) {
    if (!klass || !selector) return SUBSTITUTE_ERR_UNKNOWN;
    MSHookMessageEx(klass, selector, (IMP)replacement, (IMP *)old_ptr);
    if (created) *created = false;
    return SUBSTITUTE_OK;
}

void *substitute_open_image(const char *path) {
    return MSGetImageByName(path);
}

void substitute_close_image(void *handle) {
    // dlclose is dangerous for already-loaded system images, skip
}

int substitute_find_private_syms(void *handle,
                                 const char **names,
                                 void **syms,
                                 size_t nsyms) {
    for (size_t i = 0; i < nsyms; i++) {
        syms[i] = MSFindSymbol(handle, names[i]);
    }
    return SUBSTITUTE_OK;
}
