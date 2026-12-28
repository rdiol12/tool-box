// RocketBootstrap compatibility — IPC framework for tweak inter-process communication.
// Provides mach port-based message passing between processes (e.g. a tweak in
// SpringBoard communicating with one in an app).

#ifndef rocketbootstrap_h
#define rocketbootstrap_h

#import <Foundation/Foundation.h>
#include <mach/mach.h>

#ifdef __cplusplus
extern "C" {
#endif

// Core bootstrap functions
kern_return_t rocketbootstrap_look_up(mach_port_t bp, const char *name, mach_port_t *sp);
kern_return_t rocketbootstrap_unlock(const char *name);

// CFMessagePort wrappers
CFMessagePortRef rocketbootstrap_cfmessageportcreateremote(CFAllocatorRef alloc, CFStringRef name);
CFMessagePortRef rocketbootstrap_cfmessageportcreatelocal(CFAllocatorRef alloc, CFStringRef name,
                                                          CFMessagePortCallBack callback,
                                                          CFMessagePortContext *context,
                                                          Boolean *shouldFreeInfo);

// Distributed notification observation
void rocketbootstrap_distributedmessagingcenter_apply(id center);

#ifdef __cplusplus
}
#endif

#endif
