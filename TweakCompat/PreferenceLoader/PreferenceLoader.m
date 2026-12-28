// PreferenceLoader — scans for tweak settings plists and loads their bundles.

#import "PreferenceLoader.h"

@implementation PLPreferenceEntry
@end

@implementation PreferenceLoader

+ (NSArray<NSString *> *)preferenceDirectories {
    return @[
        @"/var/jb/Library/PreferenceLoader/Preferences",
        @"/Library/PreferenceLoader/Preferences",
    ];
}

+ (NSArray<PLPreferenceEntry *> *)loadPreferenceEntries {
    NSMutableArray<PLPreferenceEntry *> *entries = [NSMutableArray new];
    NSFileManager *fm = [NSFileManager defaultManager];

    for (NSString *dir in [self preferenceDirectories]) {
        if (![fm fileExistsAtPath:dir]) continue;
        NSArray *files = [fm contentsOfDirectoryAtPath:dir error:nil];

        for (NSString *file in files) {
            if (![file.pathExtension isEqualToString:@"plist"]) continue;
            NSString *fullPath = [dir stringByAppendingPathComponent:file];
            NSDictionary *plist = [NSDictionary dictionaryWithContentsOfFile:fullPath];
            if (!plist) continue;

            NSDictionary *entryDict = plist[@"entry"];
            if (!entryDict) continue;

            PLPreferenceEntry *entry = [PLPreferenceEntry new];
            entry.name = [file stringByDeletingPathExtension];
            entry.label = entryDict[@"label"] ?: entry.name;
            entry.icon = entryDict[@"icon"];
            entry.plistPath = fullPath;
            entry.entry = entryDict;

            // Bundle path
            NSString *bundle = entryDict[@"bundle"];
            if (bundle) {
                // Check standard locations
                NSArray *bundleDirs = @[
                    @"/var/jb/Library/PreferenceBundles",
                    @"/Library/PreferenceBundles",
                ];
                for (NSString *bdir in bundleDirs) {
                    NSString *bpath = [bdir stringByAppendingPathComponent:
                                       [bundle stringByAppendingPathExtension:@"bundle"]];
                    if ([fm fileExistsAtPath:bpath]) {
                        entry.bundlePath = bpath;
                        break;
                    }
                }
            }

            entry.detailControllerClass = entryDict[@"detail"];

            [entries addObject:entry];
        }
    }

    // Sort alphabetically
    [entries sortUsingComparator:^NSComparisonResult(PLPreferenceEntry *a, PLPreferenceEntry *b) {
        return [a.label caseInsensitiveCompare:b.label];
    }];

    return entries;
}

+ (nullable Class)loadBundleAtPath:(NSString *)path {
    NSBundle *bundle = [NSBundle bundleWithPath:path];
    if (!bundle) return nil;

    NSError *error = nil;
    if (![bundle loadAndReturnError:&error]) {
        NSLog(@"[PreferenceLoader] Failed to load %@: %@", path, error);
        return nil;
    }

    return bundle.principalClass;
}

+ (nullable NSDictionary *)preferencesForIdentifier:(NSString *)identifier {
    NSString *path = [NSString stringWithFormat:
                      @"/var/mobile/Library/Preferences/%@.plist", identifier];
    return [NSDictionary dictionaryWithContentsOfFile:path];
}

+ (BOOL)setPreferences:(NSDictionary *)prefs forIdentifier:(NSString *)identifier {
    NSString *path = [NSString stringWithFormat:
                      @"/var/mobile/Library/Preferences/%@.plist", identifier];
    return [prefs writeToFile:path atomically:YES];
}

@end
