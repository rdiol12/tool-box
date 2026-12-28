// PreferenceLoader compatibility
// Loads tweak preference bundles into Settings.app
// Tweaks ship a .plist in /Library/PreferenceLoader/Preferences/
// pointing to a .bundle with PSListController subclasses.

#ifndef PreferenceLoader_h
#define PreferenceLoader_h

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

@interface PLPreferenceEntry : NSObject
@property (nonatomic, strong) NSString *name;
@property (nonatomic, strong) NSString *label;
@property (nonatomic, strong, nullable) NSString *icon;
@property (nonatomic, strong, nullable) NSString *bundlePath;
@property (nonatomic, strong, nullable) NSString *plistPath;
@property (nonatomic, strong, nullable) NSString *detailControllerClass;
@property (nonatomic, strong, nullable) NSDictionary *entry;
@end

@interface PreferenceLoader : NSObject

/// Scan for installed tweak preference plists.
+ (NSArray<PLPreferenceEntry *> *)loadPreferenceEntries;

/// Preference loader plist directories.
+ (NSArray<NSString *> *)preferenceDirectories;

/// Load a preference bundle and return the principal class.
+ (nullable Class)loadBundleAtPath:(NSString *)path;

/// Read a tweak's stored preferences.
+ (nullable NSDictionary *)preferencesForIdentifier:(NSString *)identifier;

/// Write a tweak's preferences.
+ (BOOL)setPreferences:(NSDictionary *)prefs forIdentifier:(NSString *)identifier;

@end

NS_ASSUME_NONNULL_END

#endif
