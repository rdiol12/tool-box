// RocketBootstrap — IPC via mach ports for tweak cross-process communication.

#import "rocketbootstrap.h"
#import <Foundation/Foundation.h>
#include <mach/mach.h>

// <bootstrap.h> / <servers/bootstrap.h> ship in the macOS SDK but not the iOS
// SDK; these symbols are still exported by libSystem at runtime, so declare
// them here (matching the externs used elsewhere, e.g. persistence.h).
extern mach_port_t bootstrap_port;
extern kern_return_t bootstrap_look_up(mach_port_t bp, const char *service_name, mach_port_t *sp);
extern kern_return_t bootstrap_register(mach_port_t bp, const char *service_name, mach_port_t sp);

kern_return_t rocketbootstrap_look_up(mach_port_t bp, const char *name, mach_port_t *sp) {
    // Use the standard bootstrap lookup
    // On jailbroken iOS, the bootstrap port is accessible
    return bootstrap_look_up(bp, name, sp);
}

kern_return_t rocketbootstrap_unlock(const char *name) {
    // Register the service name with the bootstrap server
    // This allows other processes to find it
    mach_port_t port = MACH_PORT_NULL;
    kern_return_t kr = mach_port_allocate(mach_task_self(), MACH_PORT_RIGHT_RECEIVE, &port);
    if (kr != KERN_SUCCESS) return kr;

    kr = mach_port_insert_right(mach_task_self(), port, port, MACH_MSG_TYPE_MAKE_SEND);
    if (kr != KERN_SUCCESS) return kr;

    return bootstrap_register(bootstrap_port, (char *)name, port);
}

CFMessagePortRef rocketbootstrap_cfmessageportcreateremote(CFAllocatorRef alloc, CFStringRef name) {
    return CFMessagePortCreateRemote(alloc, name);
}

CFMessagePortRef rocketbootstrap_cfmessageportcreatelocal(CFAllocatorRef alloc, CFStringRef name,
                                                          CFMessagePortCallBack callback,
                                                          CFMessagePortContext *context,
                                                          Boolean *shouldFreeInfo) {
    return CFMessagePortCreateLocal(alloc, name, callback, context, shouldFreeInfo);
}

void rocketbootstrap_distributedmessagingcenter_apply(id center) {
    // CPDistributedMessagingCenter compatibility
    // On jailbroken iOS this removes sandbox restrictions on the messaging center
    // With our sandbox escape this is essentially a no-op
}
