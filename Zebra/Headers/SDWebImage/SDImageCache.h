#import <Foundation/Foundation.h>
@interface SDImageCache : NSObject
+ (nonnull instancetype)sharedImageCache;
- (void)clearMemory;
- (void)clearDiskOnCompletion:(void (^ _Nullable)(void))completion;
- (void)calculateSizeWithCompletionBlock:(void (^ _Nullable)(NSUInteger, NSUInteger))completionBlock;
@end
