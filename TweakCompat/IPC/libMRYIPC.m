// libMRYIPC — IPC via CFMessagePort for cross-process tweak communication.

#import "libMRYIPC.h"

@implementation MRYIPCCenter {
    NSString *_name;
    NSMutableDictionary<NSString *, id> *_targets;
    NSMutableDictionary<NSString *, NSString *> *_selectors;
    CFMessagePortRef _localPort;
}

+ (instancetype)centerNamed:(NSString *)name {
    MRYIPCCenter *center = [[MRYIPCCenter alloc] init];
    center->_name = [name copy];
    center->_targets = [NSMutableDictionary new];
    center->_selectors = [NSMutableDictionary new];
    return center;
}

- (void)addTarget:(id)target action:(SEL)action {
    NSString *key = NSStringFromSelector(action);
    _targets[key] = target;
    _selectors[key] = key;

    // Create local message port if not already
    if (!_localPort) {
        CFMessagePortContext ctx = { 0, (__bridge void *)self, NULL, NULL, NULL };
        _localPort = CFMessagePortCreateLocal(NULL,
                                               (__bridge CFStringRef)_name,
                                               _handleMessage,
                                               &ctx,
                                               NULL);
        if (_localPort) {
            CFRunLoopSourceRef source = CFMessagePortCreateRunLoopSource(NULL, _localPort, 0);
            CFRunLoopAddSource(CFRunLoopGetMain(), source, kCFRunLoopCommonModes);
            CFRelease(source);
        }
    }
}

- (void)addTarget:(id)target action:(SEL)action withSignature:(NSMethodSignature *)sig {
    [self addTarget:target action:action];
}

static CFDataRef _handleMessage(CFMessagePortRef port, SInt32 msgid,
                                 CFDataRef data, void *info) {
    MRYIPCCenter *self = (__bridge MRYIPCCenter *)info;
    if (!data) return NULL;

    NSDictionary *msg = [NSKeyedUnarchiver unarchivedObjectOfClass:[NSDictionary class]
                                                          fromData:(__bridge NSData *)data
                                                             error:nil];
    if (!msg) return NULL;

    NSString *selector = msg[@"selector"];
    NSDictionary *args = msg[@"arguments"];

    id target = self->_targets[selector];
    if (!target) return NULL;

    SEL sel = NSSelectorFromString(selector);
    if (![target respondsToSelector:sel]) return NULL;

#pragma clang diagnostic push
#pragma clang diagnostic ignored "-Warc-performSelector-leaks"
    id result = [target performSelector:sel withObject:args];
#pragma clang diagnostic pop

    if (result) {
        NSData *reply = [NSKeyedArchiver archivedDataWithRootObject:result
                                             requiringSecureCoding:NO
                                                            error:nil];
        return (__bridge_retained CFDataRef)reply;
    }
    return NULL;
}

- (void)callExternalMethod:(SEL)method withArguments:(NSDictionary *)args {
    [self callExternalMethod:method withArguments:args completion:nil];
}

- (nullable id)callExternalMethod:(SEL)method
                    withArguments:(NSDictionary *)args
                       completion:(void (^)(id))completion {
    CFMessagePortRef remote = CFMessagePortCreateRemote(NULL, (__bridge CFStringRef)_name);
    if (!remote) {
        if (completion) completion(nil);
        return nil;
    }

    NSDictionary *msg = @{
        @"selector": NSStringFromSelector(method),
        @"arguments": args ?: @{}
    };
    NSData *data = [NSKeyedArchiver archivedDataWithRootObject:msg
                                        requiringSecureCoding:NO
                                                       error:nil];

    CFDataRef reply = NULL;
    CFMessagePortSendRequest(remote, 0, (__bridge CFDataRef)data, 5.0, 5.0, kCFRunLoopDefaultMode, &reply);
    CFRelease(remote);

    id result = nil;
    if (reply) {
        result = [NSKeyedUnarchiver unarchivedObjectOfClass:[NSObject class]
                                                   fromData:(__bridge NSData *)reply
                                                      error:nil];
        CFRelease(reply);
    }

    if (completion) completion(result);
    return result;
}

@end
