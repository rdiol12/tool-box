// SDWebImage stub implementation — uses native URLSession
#import <UIKit/UIKit.h>
#import "SDWebImage/UIImageView+WebCache.h"
#import "SDWebImage/SDImageCache.h"
#import "SDWebImage/SDWebImageManager.h"

static NSCache *_imageCache;

@implementation UIImageView (WebCache)

+ (void)load {
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ _imageCache = [NSCache new]; _imageCache.countLimit = 100; });
}

- (void)sd_setImageWithURL:(NSURL *)url {
    [self sd_setImageWithURL:url placeholderImage:nil completed:nil];
}

- (void)sd_setImageWithURL:(NSURL *)url placeholderImage:(UIImage *)placeholder {
    [self sd_setImageWithURL:url placeholderImage:placeholder completed:nil];
}

- (void)sd_setImageWithURL:(NSURL *)url placeholderImage:(UIImage *)placeholder completed:(void (^)(UIImage *, NSError *, NSInteger, NSURL *))completedBlock {
    if (placeholder) self.image = placeholder;
    if (!url) return;
    UIImage *cached = [_imageCache objectForKey:url.absoluteString];
    if (cached) { self.image = cached; if (completedBlock) completedBlock(cached, nil, 0, url); return; }
    __weak typeof(self) weakSelf = self;
    [[[NSURLSession sharedSession] dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        if (data && !err) {
            UIImage *img = [UIImage imageWithData:data];
            if (img) {
                [_imageCache setObject:img forKey:url.absoluteString];
                dispatch_async(dispatch_get_main_queue(), ^{ weakSelf.image = img; if (completedBlock) completedBlock(img, nil, 0, url); });
            }
        }
    }] resume];
}

- (void)sd_cancelCurrentImageLoad {}

@end

@implementation SDImageCache
+ (instancetype)sharedImageCache { static SDImageCache *c; static dispatch_once_t t; dispatch_once(&t, ^{ c = [SDImageCache new]; }); return c; }
- (void)clearMemory { [_imageCache removeAllObjects]; }
- (void)clearDiskOnCompletion:(void (^)(void))completion { if (completion) completion(); }
- (void)calculateSizeWithCompletionBlock:(void (^)(NSUInteger, NSUInteger))block { if (block) block(0, 0); }
@end

@implementation SDWebImageManager
+ (instancetype)sharedManager { static SDWebImageManager *m; static dispatch_once_t t; dispatch_once(&t, ^{ m = [SDWebImageManager new]; }); return m; }
@end
