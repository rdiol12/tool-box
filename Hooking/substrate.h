// CydiaSubstrate compatibility API
// Provides MSHookFunction, MSHookMessageEx, MSGetImageByName, MSFindSymbol
// so that existing Substrate-based tweaks can load and hook without modification.
//
// Implementation uses:
//   - fishhook for C function rebinding
//   - ObjC runtime (method_exchangeImplementations) for message hooking
//   - dlopen/dlsym for image/symbol lookup

#ifndef SUBSTRATE_H
#define SUBSTRATE_H

#include <objc/runtime.h>
#include <objc/message.h>
#include <dlfcn.h>

#ifdef __cplusplus
extern "C" {
#endif

// ---- MSHookFunction ----
// Hook a C function: replace `symbol` with `replace`, store original in `result`.
void MSHookFunction(void *symbol, void *replace, void **result);

// ---- MSHookMessageEx ----
// Hook an Objective-C message: replace the IMP for `sel` on `_class`,
// storing the original IMP in `result`.
void MSHookMessageEx(Class _class, SEL sel, IMP replace, IMP *result);

// ---- MSHookClassPair ----
// Copy all method hooks from `target` onto `_class`.
void MSHookClassPair(Class target, Class _class, Class _metaclass);

// ---- MSGetImageByName ----
// Return a handle to the named image (like dlopen but for already-loaded images).
void *MSGetImageByName(const char *name);

// ---- MSFindSymbol ----
// Find a symbol in the given image (or all images if image is NULL).
void *MSFindSymbol(void *image, const char *name);

// ---- Convenience macros (used by most tweaks) ----

#define MSHookMessage(cls, sel, imp, old) \
    MSHookMessageEx(cls, @selector(sel), (IMP)(imp), (IMP *)(old))

// Logos-style %hook support macros
#define _logos_register_hook(cls, sel, imp, old) \
    MSHookMessageEx(objc_getClass(#cls), @selector(sel), (IMP)imp, (IMP *)&old)

#ifdef __cplusplus
}
#endif

// ---- C++ helper (used by Logos-generated code) ----
#ifdef __cplusplus
namespace substrate {
    static inline void HookFunction(void *symbol, void *replace, void **result) {
        MSHookFunction(symbol, replace, result);
    }
    static inline void HookMessageEx(Class cls, SEL sel, IMP rep, IMP *res) {
        MSHookMessageEx(cls, sel, rep, res);
    }
}
#endif

#endif /* SUBSTRATE_H */
