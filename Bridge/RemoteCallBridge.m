//
//  RemoteCallBridge.m
//
//  C bridge for the Dashboard "RemoteCall" quick action. Kept in its own
//  translation unit so the heavy TaskRop/RemoteCall.h mach headers stay out
//  of krw_bridge.m. Declared in Bridge/Toolbox-Bridging-Header.h and called
//  from Swift (App/DashboardView.swift).
//

#import <Foundation/Foundation.h>
#import "RemoteCall.h"

// Provided by kexploit/krw_bridge.m
extern bool ds_is_ready(void);

static RemoteCall *g_dashboard_rc = nil;

int ds_remotecall_init(void) {
    if (!ds_is_ready()) {
        NSLog(@"[rc-bridge] ds_remotecall_init: exploit not ready");
        return -1;
    }
    if (g_dashboard_rc) return 0;
    RemoteCall *rc = [[RemoteCall alloc] initWithProcess:@"SpringBoard"
                                      useMigFilterBypass:NO];
    if (!rc) {
        NSString *err = [RemoteCall lastInitError];
        NSLog(@"[rc-bridge] ds_remotecall_init failed: %@", err ?: @"unknown");
        return -1;
    }
    g_dashboard_rc = rc;
    NSLog(@"[rc-bridge] ds_remotecall_init: RemoteCall to SpringBoard ready");
    return 0;
}

void ds_remotecall_fini(void) {
    if (g_dashboard_rc) {
        [g_dashboard_rc destroyRemoteCall];
        g_dashboard_rc = nil;
    }
}
