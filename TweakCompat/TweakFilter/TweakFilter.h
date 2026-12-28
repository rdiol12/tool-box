// TweakFilter — reads .plist filter files alongside each .dylib
// and decides which tweaks to inject into which process.
//
// Filter plist format (MobileSubstrate standard):
// {
//   "Filter": {
//     "Bundles": ["com.apple.springboard"],     // inject if process matches
//     "Executables": ["SpringBoard"],            // by executable name
//     "Classes": ["SBIconController"],           // if class exists in process
//     "CoreFoundationVersion": [1600, 1700],     // CF version range
//     "Mode": "Any"                              // "Any" or "All" (default Any)
//   },
//   "Disabled": false
// }

#ifndef TweakFilter_h
#define TweakFilter_h

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface TweakFilterEntry : NSObject
@property (nonatomic, strong) NSString *dylibPath;
@property (nonatomic, strong) NSString *name;
@property (nonatomic, strong, nullable) NSArray<NSString *> *bundles;
@property (nonatomic, strong, nullable) NSArray<NSString *> *executables;
@property (nonatomic, strong, nullable) NSArray<NSString *> *classes;
@property (nonatomic, assign) double minCFVersion;
@property (nonatomic, assign) double maxCFVersion;
@property (nonatomic, assign) BOOL matchAll; // YES = all conditions must match
@property (nonatomic, assign) BOOL disabled;
@end

@interface TweakFilter : NSObject

/// Scan tweak directories and load all filter plists.
+ (NSArray<TweakFilterEntry *> *)loadAllFilters;

/// Get tweaks that should be injected into the given process.
+ (NSArray<TweakFilterEntry *> *)tweaksForBundleID:(NSString *)bundleID
                                    executableName:(NSString *)execName;

/// Check if a specific tweak should load in the current process.
+ (BOOL)shouldLoadTweak:(TweakFilterEntry *)entry
            forBundleID:(NSString *)bundleID
         executableName:(NSString *)execName;

/// Standard tweak directories to scan.
+ (NSArray<NSString *> *)tweakDirectories;

@end

NS_ASSUME_NONNULL_END

#endif
