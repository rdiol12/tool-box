//
//  Toolbox-Bridging-Header.h
//

@import UIKit;
#import <Foundation/Foundation.h>

// ---- Exploit core ----
#import "krw_bridge.h"
#import "offsets.h"
#import "offsets_profile.h"
#import "utils.h"
#import "vnode.h"
#import "apfs.h"
#import "vfs.h"
#import "sbx.h"
#import "rc.h"
#import "RemoteCall.h"
#import "rctest.h"
#import "decrypt.h"
#import "persistence.h"
#import "TrustCache.h"
#import "ProcessInjection.h"
#import "RootElevation.h"
#import "Bootstrap.h"
#import "AmfidBypass.h"
#import "AMFIDisable.h"
#import "KernelVarScanner.h"
#import "EnvironmentHook.h"
#import "MACFPatch.h"
#import "EntitlementPatch.h"
#import "DMAHelper.h"
#import "SPTMBypass.h"
#import "KernelPatches.h"
#import "ota.h"
#import "screentime.h"

// ---- Tweak compatibility ----
#import "PreferenceLoader.h"
#import "TweakFilter.h"

// ---- Hooking framework ----
#import "fishhook.h"
#import "substrate.h"
#import "libhooker.h"
#import "substitute.h"

// ---- Cyanide Home ----
#import "CHome.h"
// CYRemoteCompat.h can't be imported here (conflicts with CHRemote.h via CHome.h).
// Forward-declare only what Swift needs:
void cy_clear_external_proc(void);
void cy_clear_external_proc_preserving_theme(bool preserveTheme);
void cy_clear_external_proc_if_matches(RemoteCall * _Nullable proc, bool preserveTheme);
void cy_quiesce_external_proc(void);
void cy_resume_external_proc(void);
void cy_stop_all_status_overlays(void);
#import "TweakLoader.h"

// KRWBridge.h extras not in kexploit/krw_bridge.h
int ds_remotecall_init(void);
void ds_remotecall_fini(void);

// ---- Helpers ----
#import <zlib.h>

long findcachedataoff(const char *mgkey);
void LaraClearIconCache(void);

@interface UIDevice(Private)
+ (BOOL)_hasHomeButton;
@end

NS_ASSUME_NONNULL_BEGIN

@interface VarCleanBridge : NSObject
+ (NSDictionary *)loadRulesNamed:(NSString *)resourceName
                        inBundle:(NSBundle *)bundle
                           error:(NSError * _Nullable * _Nullable)error;
+ (BOOL)probePathExists:(NSString *)path
            isDirectory:(BOOL *)isDirectory
              isSymlink:(BOOL *)isSymlink;
@end

NS_ASSUME_NONNULL_END
