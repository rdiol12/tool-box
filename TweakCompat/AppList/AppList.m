// AppList — lists installed apps for tweak preference screens.

#import "AppList.h"

@implementation ALApplicationList {
    NSMutableDictionary<NSString *, NSString *> *_cache;
}

+ (instancetype)sharedApplicationList {
    static ALApplicationList *shared;
    static dispatch_once_t token;
    dispatch_once(&token, ^{ shared = [[ALApplicationList alloc] init]; });
    return shared;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _cache = [NSMutableDictionary new];
        [self _scan];
    }
    return self;
}

- (void)_scan {
    NSFileManager *fm = [NSFileManager defaultManager];

    // User apps
    NSString *userBase = @"/var/containers/Bundle/Application";
    NSArray *userDirs = [fm contentsOfDirectoryAtPath:userBase error:nil];
    for (NSString *dir in userDirs) {
        NSString *full = [userBase stringByAppendingPathComponent:dir];
        NSArray *contents = [fm contentsOfDirectoryAtPath:full error:nil];
        for (NSString *item in contents) {
            if ([item hasSuffix:@".app"]) {
                NSString *plistPath = [[full stringByAppendingPathComponent:item]
                                       stringByAppendingPathComponent:@"Info.plist"];
                NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:plistPath];
                NSString *bundleID = info[@"CFBundleIdentifier"];
                NSString *name = info[@"CFBundleDisplayName"] ?: info[@"CFBundleName"] ?: [item stringByDeletingPathExtension];
                if (bundleID) _cache[bundleID] = name;
            }
        }
    }

    // System apps
    NSString *sysBase = @"/Applications";
    NSArray *sysApps = [fm contentsOfDirectoryAtPath:sysBase error:nil];
    for (NSString *app in sysApps) {
        if (![app hasSuffix:@".app"]) continue;
        NSString *plistPath = [[sysBase stringByAppendingPathComponent:app]
                               stringByAppendingPathComponent:@"Info.plist"];
        NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:plistPath];
        NSString *bundleID = info[@"CFBundleIdentifier"];
        NSString *name = info[@"CFBundleDisplayName"] ?: info[@"CFBundleName"] ?: [app stringByDeletingPathExtension];
        if (bundleID) _cache[bundleID] = name;
    }
}

- (NSDictionary<NSString *, NSString *> *)applications {
    return [_cache copy];
}

- (NSDictionary<NSString *, NSString *> *)userApplications {
    NSMutableDictionary *result = [NSMutableDictionary new];
    NSString *userBase = @"/var/containers/Bundle/Application";
    for (NSString *bid in _cache) {
        // Rough heuristic: Apple apps start with com.apple
        if (![bid hasPrefix:@"com.apple."]) {
            result[bid] = _cache[bid];
        }
    }
    return result;
}

- (NSDictionary<NSString *, NSString *> *)systemApplications {
    NSMutableDictionary *result = [NSMutableDictionary new];
    for (NSString *bid in _cache) {
        if ([bid hasPrefix:@"com.apple."]) {
            result[bid] = _cache[bid];
        }
    }
    return result;
}

- (nullable NSString *)valueForKeyPath:(NSString *)keyPath forDisplayIdentifier:(NSString *)bundleID {
    if ([keyPath isEqualToString:@"displayName"]) {
        return _cache[bundleID];
    }
    return nil;
}

- (nullable UIImage *)iconOfSize:(NSUInteger)size forDisplayIdentifier:(NSString *)bundleID {
    return [self iconOfSize:size forDisplayIdentifier:bundleID withScale:[UIScreen mainScreen].scale];
}

- (nullable UIImage *)iconOfSize:(NSUInteger)size forDisplayIdentifier:(NSString *)bundleID withScale:(CGFloat)scale {
    // Try to load from app bundle
    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *userBase = @"/var/containers/Bundle/Application";
    NSArray *dirs = [fm contentsOfDirectoryAtPath:userBase error:nil];
    for (NSString *dir in dirs) {
        NSString *full = [userBase stringByAppendingPathComponent:dir];
        NSArray *contents = [fm contentsOfDirectoryAtPath:full error:nil];
        for (NSString *item in contents) {
            if (![item hasSuffix:@".app"]) continue;
            NSString *appPath = [full stringByAppendingPathComponent:item];
            NSString *plistPath = [appPath stringByAppendingPathComponent:@"Info.plist"];
            NSDictionary *info = [NSDictionary dictionaryWithContentsOfFile:plistPath];
            if ([info[@"CFBundleIdentifier"] isEqualToString:bundleID]) {
                // Look for AppIcon
                NSString *iconFile = info[@"CFBundleIconFile"];
                if (iconFile) {
                    NSString *iconPath = [appPath stringByAppendingPathComponent:iconFile];
                    UIImage *icon = [UIImage imageWithContentsOfFile:iconPath];
                    if (icon) return icon;
                }
                // Try standard icon names
                for (NSString *name in @[@"AppIcon60x60@2x.png", @"AppIcon60x60@3x.png", @"Icon-60@2x.png"]) {
                    NSString *p = [appPath stringByAppendingPathComponent:name];
                    UIImage *icon = [UIImage imageWithContentsOfFile:p];
                    if (icon) return icon;
                }
            }
        }
    }
    return nil;
}

@end

@implementation ALCheckCell
- (instancetype)initWithStyle:(UITableViewCellStyle)style reuseIdentifier:(NSString *)reuseIdentifier {
    self = [super initWithStyle:style reuseIdentifier:reuseIdentifier];
    if (self) {
        self.accessoryType = UITableViewCellAccessoryCheckmark;
    }
    return self;
}
@end

@implementation ALApplicationTableDataSource
- (void)setSectionDescriptorsFromPreferences:(NSString *)prefsIdentifier key:(NSString *)key {}
- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section { return 0; }
- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    return [UITableViewCell new];
}
@end
