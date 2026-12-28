// TweakFilter — scan tweak directories, parse filter plists, match processes.

#import "TweakFilter.h"
#import <CoreFoundation/CoreFoundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>

@implementation TweakFilterEntry
@end

@implementation TweakFilter

+ (NSArray<NSString *> *)tweakDirectories {
    return @[
        @"/var/jb/Library/MobileSubstrate/DynamicLibraries",
        @"/Library/MobileSubstrate/DynamicLibraries",
        @"/var/jb/Library/TweakInject",
        @"/Library/TweakInject",
    ];
}

+ (NSArray<TweakFilterEntry *> *)loadAllFilters {
    NSMutableArray<TweakFilterEntry *> *entries = [NSMutableArray new];
    NSFileManager *fm = [NSFileManager defaultManager];

    for (NSString *dir in [self tweakDirectories]) {
        NSArray *files = [fm contentsOfDirectoryAtPath:dir error:nil];
        for (NSString *file in files) {
            if (![file.pathExtension isEqualToString:@"dylib"]) continue;
            if ([file hasSuffix:@".disabled"]) continue;

            NSString *dylibPath = [dir stringByAppendingPathComponent:file];
            NSString *plistName = [[file stringByDeletingPathExtension] stringByAppendingPathExtension:@"plist"];
            NSString *plistPath = [dir stringByAppendingPathComponent:plistName];

            TweakFilterEntry *entry = [TweakFilterEntry new];
            entry.dylibPath = dylibPath;
            entry.name = [file stringByDeletingPathExtension];
            entry.disabled = NO;
            entry.matchAll = NO;
            entry.minCFVersion = 0;
            entry.maxCFVersion = 0;

            if ([fm fileExistsAtPath:plistPath]) {
                NSDictionary *plist = [NSDictionary dictionaryWithContentsOfFile:plistPath];
                if (plist) {
                    NSDictionary *filter = plist[@"Filter"];
                    if (filter) {
                        entry.bundles = filter[@"Bundles"];
                        entry.executables = filter[@"Executables"];
                        entry.classes = filter[@"Classes"];

                        NSArray *cfRange = filter[@"CoreFoundationVersion"];
                        if (cfRange.count >= 1) entry.minCFVersion = [cfRange[0] doubleValue];
                        if (cfRange.count >= 2) entry.maxCFVersion = [cfRange[1] doubleValue];

                        NSString *mode = filter[@"Mode"];
                        entry.matchAll = [mode isEqualToString:@"All"];
                    }
                    if ([plist[@"Disabled"] boolValue]) {
                        entry.disabled = YES;
                    }
                }
            }
            // No plist = inject everywhere (global tweak)
            [entries addObject:entry];
        }
    }
    return entries;
}

+ (NSArray<TweakFilterEntry *> *)tweaksForBundleID:(NSString *)bundleID
                                    executableName:(NSString *)execName {
    NSMutableArray *matches = [NSMutableArray new];
    for (TweakFilterEntry *entry in [self loadAllFilters]) {
        if ([self shouldLoadTweak:entry forBundleID:bundleID executableName:execName]) {
            [matches addObject:entry];
        }
    }
    return matches;
}

+ (BOOL)shouldLoadTweak:(TweakFilterEntry *)entry
            forBundleID:(NSString *)bundleID
         executableName:(NSString *)execName {
    if (entry.disabled) return NO;

    // Check CF version
    if (entry.minCFVersion > 0 || entry.maxCFVersion > 0) {
        double cfVersion = kCFCoreFoundationVersionNumber;
        if (entry.minCFVersion > 0 && cfVersion < entry.minCFVersion) return NO;
        if (entry.maxCFVersion > 0 && cfVersion >= entry.maxCFVersion) return NO;
    }

    // No filter = global tweak (loads everywhere)
    if (!entry.bundles && !entry.executables && !entry.classes) return YES;

    BOOL bundleMatch = NO, execMatch = NO, classMatch = NO;
    BOOL hasBundles = entry.bundles.count > 0;
    BOOL hasExecs = entry.executables.count > 0;
    BOOL hasClasses = entry.classes.count > 0;

    if (hasBundles && bundleID) {
        bundleMatch = [entry.bundles containsObject:bundleID];
    }
    if (hasExecs && execName) {
        execMatch = [entry.executables containsObject:execName];
    }
    if (hasClasses) {
        for (NSString *cls in entry.classes) {
            if (objc_getClass(cls.UTF8String) != nil) {
                classMatch = YES;
                break;
            }
        }
    }

    if (entry.matchAll) {
        // All specified conditions must match
        if (hasBundles && !bundleMatch) return NO;
        if (hasExecs && !execMatch) return NO;
        if (hasClasses && !classMatch) return NO;
        return YES;
    } else {
        // Any condition matches
        return bundleMatch || execMatch || classMatch;
    }
}

@end
