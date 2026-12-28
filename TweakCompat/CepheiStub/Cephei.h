// Cephei/CepheiPrefs compatibility stubs
// Provides the minimum API surface so tweaks that depend on Cephei compile and run.
// Full Cephei has rich UI components — this stub covers the most-used APIs.

#ifndef Cephei_h
#define Cephei_h

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

// ---- HBPreferences (most commonly used Cephei API) ----

@interface HBPreferences : NSObject

+ (instancetype)preferencesForIdentifier:(NSString *)identifier;

- (nullable id)objectForKey:(NSString *)key;
- (void)setObject:(nullable id)value forKey:(NSString *)key;
- (BOOL)boolForKey:(NSString *)key;
- (void)setBool:(BOOL)value forKey:(NSString *)key;
- (NSInteger)integerForKey:(NSString *)key;
- (void)setInteger:(NSInteger)value forKey:(NSString *)key;
- (float)floatForKey:(NSString *)key;
- (void)setFloat:(float)value forKey:(NSString *)key;
- (double)doubleForKey:(NSString *)key;
- (void)setDouble:(double)value forKey:(NSString *)key;
- (nullable NSString *)stringForKey:(NSString *)key;

- (void)registerBool:(BOOL *)value default:(BOOL)defaultValue forKey:(NSString *)key;
- (void)registerInteger:(NSInteger *)value default:(NSInteger)defaultValue forKey:(NSString *)key;
- (void)registerFloat:(float *)value default:(float)defaultValue forKey:(NSString *)key;
- (void)registerDouble:(double *)value default:(double)defaultValue forKey:(NSString *)key;
- (void)registerObject:(id _Nullable __strong *)value default:(nullable id)defaultValue forKey:(NSString *)key;
- (void)registerDefaults:(NSDictionary<NSString *, id> *)defaults;

- (void)registerPreferenceChangeBlock:(void (^)(void))block;
- (void)registerPreferenceChangeBlock:(void (^)(NSString *key, id _Nullable value))block forKey:(NSString *)key;

@property (nonatomic, strong, readonly) NSString *identifier;

@end

// ---- HBAppearanceSettings ----

@interface HBAppearanceSettings : NSObject
@property (nonatomic, strong, nullable) UIColor *tintColor;
@property (nonatomic, strong, nullable) UIColor *navigationBarTintColor;
@property (nonatomic, strong, nullable) UIColor *navigationBarBackgroundColor;
@property (nonatomic, strong, nullable) UIColor *tableViewCellSeparatorColor;
@property (nonatomic, assign) BOOL translucentNavigationBar;
@end

// ---- HBListController (base class for tweak preference screens) ----

@interface HBListController : UITableViewController
@property (nonatomic, strong, nullable) HBAppearanceSettings *hb_appearanceSettings;
- (NSArray *)specifiers;
@end

NS_ASSUME_NONNULL_END

#endif
