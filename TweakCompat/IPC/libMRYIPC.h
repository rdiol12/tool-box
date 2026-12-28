// libMRYIPC compatibility — simple IPC library used by some tweaks.
// Wraps NSXPCConnection for cross-process method calls.

#ifndef libMRYIPC_h
#define libMRYIPC_h

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Server-side: register a handler for IPC calls.
@interface MRYIPCCenter : NSObject

+ (instancetype)centerNamed:(NSString *)name;

/// Register a message handler (target receives selector with NSDictionary userInfo).
- (void)addTarget:(id)target action:(SEL)action;

/// Register a block handler.
- (void)addTarget:(id)target
           action:(SEL)action
    withSignature:(NSMethodSignature *)sig;

/// Send a message to the named center (one-way, no reply).
- (void)callExternalMethod:(SEL)method withArguments:(nullable NSDictionary *)args;

/// Send a message and get a reply.
- (nullable id)callExternalMethod:(SEL)method
                    withArguments:(nullable NSDictionary *)args
                       completion:(void (^ _Nullable)(id _Nullable result))completion;

@end

NS_ASSUME_NONNULL_END

#endif
