// CydiaSubstrate compatibility implementation.
// Provides the Substrate API on top of fishhook + ObjC runtime.

#import "substrate.h"
#import "fishhook.h"
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <mach-o/dyld.h>
#import <mach/mach.h>
#import <sys/mman.h>
#import <libkern/OSCacheControl.h>

#pragma mark - MSHookFunction (inline hook via page patching)

// For arm64, we patch the first instructions of the target function
// to jump to our replacement, and create a trampoline for the original.

#if defined(__arm64__) || defined(__aarch64__)

// arm64 branch immediate encoding
static uint32_t make_b(int64_t offset) {
    // B instruction: 0x14000000 | (imm26)
    return 0x14000000 | ((uint32_t)((offset / 4) & 0x03FFFFFF));
}

// Build a trampoline: LDR X16, [PC, #8]; BR X16; <addr>
static void *create_trampoline(void *target) {
    // Allocate executable page
    vm_address_t page = 0;
    kern_return_t kr = vm_allocate(mach_task_self(), &page, PAGE_SIZE, VM_FLAGS_ANYWHERE);
    if (kr != KERN_SUCCESS) return NULL;

    // Make it RWX
    vm_protect(mach_task_self(), page, PAGE_SIZE, FALSE,
               VM_PROT_READ | VM_PROT_WRITE | VM_PROT_EXECUTE);

    uint32_t *code = (uint32_t *)page;
    uint64_t addr = (uint64_t)target;

    // Copy original instructions (we overwrote 4 bytes = 1 instruction with B)
    // For simplicity, copy first instruction then jump to target+4
    uint32_t *orig = (uint32_t *)target;
    code[0] = orig[0]; // original first instruction
    // LDR X16, #8
    code[1] = 0x58000050; // LDR X16, [PC, #8]
    // BR X16
    code[2] = 0xD61F0200;
    // Address of target + 4 (skip the patched instruction)
    uint64_t cont_addr = (uint64_t)target + 4;
    memcpy(&code[3], &cont_addr, 8);

    // Flush instruction cache
    sys_icache_invalidate((void *)page, PAGE_SIZE);

    return (void *)page;
}

void MSHookFunction(void *symbol, void *replace, void **result) {
    if (!symbol || !replace) return;

    // Try fishhook first (works for imported symbols)
    const char *name = NULL;
    Dl_info info;
    if (dladdr(symbol, &info) && info.dli_sname) {
        name = info.dli_sname;
        // Skip leading underscore
        if (name[0] == '_') name++;

        struct rebinding rebindings[] = {
            { name, replace, result }
        };
        if (rebind_symbols(rebindings, 1) == 0 && result && *result) {
            return; // fishhook succeeded
        }
    }

    // Fallback: inline patch (for non-imported / internal functions)
    if (result) {
        *result = create_trampoline(symbol);
    }

    // Make the target page writable
    uintptr_t page_start = (uintptr_t)symbol & ~(PAGE_SIZE - 1);
    vm_protect(mach_task_self(), page_start, PAGE_SIZE, FALSE,
               VM_PROT_READ | VM_PROT_WRITE | VM_PROT_EXECUTE);

    // Calculate relative offset for B instruction
    int64_t offset = (int64_t)replace - (int64_t)symbol;
    if (offset >= -128 * 1024 * 1024 && offset < 128 * 1024 * 1024) {
        // Within ±128MB: use direct branch
        uint32_t *patch = (uint32_t *)symbol;
        *patch = make_b(offset);
    } else {
        // Far jump: LDR X16, [PC, #8]; BR X16; <addr>
        uint32_t *patch = (uint32_t *)symbol;
        patch[0] = 0x58000050; // LDR X16, [PC, #8]
        patch[1] = 0xD61F0200; // BR X16
        memcpy(&patch[2], &replace, 8);
    }

    // Restore page protection
    vm_protect(mach_task_self(), page_start, PAGE_SIZE, FALSE,
               VM_PROT_READ | VM_PROT_EXECUTE);

    // Flush
    sys_icache_invalidate(symbol, 16);
}

#else
// Non-arm64 fallback (simulator, etc.)
void MSHookFunction(void *symbol, void *replace, void **result) {
    // Use fishhook only
    Dl_info info;
    if (!dladdr(symbol, &info) || !info.dli_sname) return;
    const char *name = info.dli_sname;
    if (name[0] == '_') name++;
    struct rebinding rebindings[] = {{ name, replace, result }};
    rebind_symbols(rebindings, 1);
}
#endif

#pragma mark - MSHookMessageEx (ObjC method swizzle)

void MSHookMessageEx(Class _class, SEL sel, IMP replace, IMP *result) {
    if (!_class || !sel || !replace) return;

    Method method = class_getInstanceMethod(_class, sel);
    if (!method) {
        // Try class method
        method = class_getClassMethod(_class, sel);
    }
    if (!method) return;

    // Store original IMP
    IMP original = method_getImplementation(method);
    if (result) *result = original;

    // Try to add the method first (in case it's inherited)
    const char *types = method_getTypeEncoding(method);
    if (class_addMethod(_class, sel, replace, types)) {
        // Method was inherited, we added our own — now get the super's IMP
        // which is already stored in `original`
    } else {
        // Method exists on this class, replace it
        method_setImplementation(method, replace);
    }
}

#pragma mark - MSHookClassPair

void MSHookClassPair(Class target, Class _class, Class _metaclass) {
    if (!target || !_class) return;

    unsigned int count = 0;
    Method *methods = class_copyMethodList(target, &count);
    for (unsigned int i = 0; i < count; i++) {
        SEL sel = method_getName(methods[i]);
        IMP imp = method_getImplementation(methods[i]);
        const char *types = method_getTypeEncoding(methods[i]);
        class_replaceMethod(_class, sel, imp, types);
    }
    free(methods);

    if (_metaclass) {
        Class targetMeta = object_getClass(target);
        methods = class_copyMethodList(targetMeta, &count);
        for (unsigned int i = 0; i < count; i++) {
            SEL sel = method_getName(methods[i]);
            IMP imp = method_getImplementation(methods[i]);
            const char *types = method_getTypeEncoding(methods[i]);
            class_replaceMethod(_metaclass, sel, imp, types);
        }
        free(methods);
    }
}

#pragma mark - MSGetImageByName / MSFindSymbol

void *MSGetImageByName(const char *name) {
    if (!name) return NULL;

    // Try exact path first
    void *handle = dlopen(name, RTLD_LAZY | RTLD_NOLOAD);
    if (handle) return handle;

    // Try matching by suffix in loaded images
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char *image_name = _dyld_get_image_name(i);
        if (image_name && strstr(image_name, name)) {
            return dlopen(image_name, RTLD_LAZY | RTLD_NOLOAD);
        }
    }
    return NULL;
}

void *MSFindSymbol(void *image, const char *name) {
    if (!name) return NULL;

    if (image) {
        return dlsym(image, name);
    }

    // Search all images
    return dlsym(RTLD_DEFAULT, name);
}
