// HBPreferences — reads/writes tweak preferences from plist files.

#import "Cephei.h"

@implementation HBPreferences {
    NSString *_identifier;
    NSMutableDictionary *_defaults;
    NSMutableDictionary *_cache;
    NSMutableArray<void (^)(void)> *_changeBlocks;
    NSMutableDictionary<NSString *, void (^)(NSString *, id)> *_keyBlocks;
}

+ (instancetype)preferencesForIdentifier:(NSString *)identifier {
    static NSMutableDictionary<NSString *, HBPreferences *> *instances;
    static dispatch_once_t token;
    dispatch_once(&token, ^{ instances = [NSMutableDictionary new]; });
    if (!instances[identifier]) {
        instances[identifier] = [[HBPreferences alloc] initWithIdentifier:identifier];
    }
    return instances[identifier];
}

- (instancetype)initWithIdentifier:(NSString *)identifier {
    self = [super init];
    if (self) {
        _identifier = [identifier copy];
        _defaults = [NSMutableDictionary new];
        _changeBlocks = [NSMutableArray new];
        _keyBlocks = [NSMutableDictionary new];
        [self _reload];
        // Watch for changes
        [[NSNotificationCenter defaultCenter] addObserver:self selector:@selector(_prefsChanged)
            name:[NSString stringWithFormat:@"%@.prefsChanged", _identifier] object:nil];
    }
    return self;
}

- (NSString *)_path {
    return [NSString stringWithFormat:@"/var/mobile/Library/Preferences/%@.plist", _identifier];
}

- (void)_reload {
    _cache = [[NSMutableDictionary alloc] initWithContentsOfFile:[self _path]] ?: [NSMutableDictionary new];
}

- (void)_save {
    NSMutableDictionary *merged = [_defaults mutableCopy];
    [merged addEntriesFromDictionary:_cache];
    [merged writeToFile:[self _path] atomically:YES];
}

- (void)_prefsChanged { [self _reload]; for (void (^b)(void) in _changeBlocks) b(); }

- (id)objectForKey:(NSString *)key { return _cache[key] ?: _defaults[key]; }
- (void)setObject:(id)value forKey:(NSString *)key {
    if (value) _cache[key] = value; else [_cache removeObjectForKey:key];
    [self _save];
    void (^kb)(NSString *, id) = _keyBlocks[key];
    if (kb) kb(key, value);
}
- (BOOL)boolForKey:(NSString *)key { return [[self objectForKey:key] boolValue]; }
- (void)setBool:(BOOL)value forKey:(NSString *)key { [self setObject:@(value) forKey:key]; }
- (NSInteger)integerForKey:(NSString *)key { return [[self objectForKey:key] integerValue]; }
- (void)setInteger:(NSInteger)value forKey:(NSString *)key { [self setObject:@(value) forKey:key]; }
- (float)floatForKey:(NSString *)key { return [[self objectForKey:key] floatValue]; }
- (void)setFloat:(float)value forKey:(NSString *)key { [self setObject:@(value) forKey:key]; }
- (double)doubleForKey:(NSString *)key { return [[self objectForKey:key] doubleValue]; }
- (void)setDouble:(double)value forKey:(NSString *)key { [self setObject:@(value) forKey:key]; }
- (NSString *)stringForKey:(NSString *)key { return [self objectForKey:key]; }

- (void)registerBool:(BOOL *)v default:(BOOL)d forKey:(NSString *)k { _defaults[k] = @(d); *v = [self boolForKey:k] ?: d; }
- (void)registerInteger:(NSInteger *)v default:(NSInteger)d forKey:(NSString *)k { _defaults[k] = @(d); *v = [self integerForKey:k] ?: d; }
- (void)registerFloat:(float *)v default:(float)d forKey:(NSString *)k { _defaults[k] = @(d); *v = [self floatForKey:k] ?: d; }
- (void)registerDouble:(double *)v default:(double)d forKey:(NSString *)k { _defaults[k] = @(d); *v = [self doubleForKey:k] ?: d; }
- (void)registerObject:(id __strong *)v default:(id)d forKey:(NSString *)k { if (d) _defaults[k] = d; *v = [self objectForKey:k] ?: d; }
- (void)registerDefaults:(NSDictionary *)defaults { [_defaults addEntriesFromDictionary:defaults]; }

- (void)registerPreferenceChangeBlock:(void (^)(void))block { [_changeBlocks addObject:[block copy]]; }
- (void)registerPreferenceChangeBlock:(void (^)(NSString *, id))block forKey:(NSString *)key { _keyBlocks[key] = [block copy]; }

@end

@implementation HBAppearanceSettings
@end

@implementation HBListController
- (NSArray *)specifiers { return @[]; }
@end
