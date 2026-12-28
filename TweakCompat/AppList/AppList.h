// AppList compatibility — provides the API tweaks use to list/filter installed apps.

#ifndef AppList_h
#define AppList_h

#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

NS_ASSUME_NONNULL_BEGIN

@interface ALApplicationList : NSObject

+ (instancetype)sharedApplicationList;

/// All installed applications: { bundleID: displayName }
- (NSDictionary<NSString *, NSString *> *)applications;

/// Only user-installed applications.
- (NSDictionary<NSString *, NSString *> *)userApplications;

/// Only system (Apple) applications.
- (NSDictionary<NSString *, NSString *> *)systemApplications;

/// Get display name for a bundle ID.
- (nullable NSString *)valueForKeyPath:(NSString *)keyPath forDisplayIdentifier:(NSString *)bundleID;

/// Get the app icon (from SpringBoard cache or bundle).
- (nullable UIImage *)iconOfSize:(NSUInteger)size forDisplayIdentifier:(NSString *)bundleID;

/// Get icon with specific options.
- (nullable UIImage *)iconOfSize:(NSUInteger)size
            forDisplayIdentifier:(NSString *)bundleID
                       withScale:(CGFloat)scale;

@end

/// Table cell for app selection (used by tweak preference screens).
@interface ALCheckCell : UITableViewCell
@end

/// View controller for picking apps (used by PreferenceLoader).
@interface ALApplicationTableDataSource : NSObject <UITableViewDataSource>
@property (nonatomic, strong, nullable) NSString *sectionDescriptors;
- (void)setSectionDescriptorsFromPreferences:(NSString *)prefsIdentifier key:(NSString *)key;
@end

NS_ASSUME_NONNULL_END

#endif
