// libhooker compatibility — routes to our Substrate/fishhook implementation.

#import "libhooker.h"
#import "substrate.h"
#import <Foundation/Foundation.h>
#import <mach/mach.h>
#import <sys/mman.h>

int LHHookFunctions(struct LHFunctionHook *hooks, int count) {
    if (!hooks || count <= 0) return -1;
    for (int i = 0; i < count; i++) {
        MSHookFunction(hooks[i].function, hooks[i].replacement, (void **)hooks[i].oldptr);
    }
    return 0;
}

int LHHookMemory(struct LHMemoryHook *hooks, int count) {
    if (!hooks || count <= 0) return -1;
    for (int i = 0; i < count; i++) {
        uintptr_t page = (uintptr_t)hooks[i].destination & ~(PAGE_SIZE - 1);
        vm_protect(mach_task_self(), page, PAGE_SIZE, FALSE,
                   VM_PROT_READ | VM_PROT_WRITE | VM_PROT_EXECUTE);
        memcpy(hooks[i].destination, hooks[i].source, hooks[i].length);
        vm_protect(mach_task_self(), page, PAGE_SIZE, FALSE,
                   VM_PROT_READ | VM_PROT_EXECUTE);
        sys_icache_invalidate(hooks[i].destination, hooks[i].length);
    }
    return 0;
}

void LHHookMessage(Class objcClass, SEL selector, void *replacement, void *old_ptr) {
    MSHookMessageEx(objcClass, selector, (IMP)replacement, (IMP *)old_ptr);
}

bool LHIsImagePatched(const char *path) {
    return true; // We support hooking in all images
}

const char *LHGetVersion(void) {
    return "1.0.0-toolbox";
}
