// Read-only PowerUI capability and status check. Never change any limit.
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#import <dlfcn.h>
#import <notify.h>

@protocol NativeChargeReader
- (instancetype)initWithClientName:(NSString *)name;
- (BOOL)isMCLSupported;
- (unsigned char)getMCLLimitWithError:(NSError **)error;
- (unsigned long long)isMCLCurrentlyEnabled:(NSError **)error;
- (NSArray *)availableChargeLimitsWithError:(NSError **)error;
@end

int main(void) {
    @autoreleasepool {
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 27 ||
            !dlopen("/System/Library/PrivateFrameworks/PowerUI.framework/PowerUI", RTLD_LOCAL | RTLD_NOW)) return 1;
        Class cls = NSClassFromString(@"PowerUISmartChargeClient");
        for (NSString *name in @[@"initWithClientName:", @"isMCLSupported", @"getMCLLimitWithError:",
                                 @"isMCLCurrentlyEnabled:", @"availableChargeLimitsWithError:", @"enableMCL:", @"disableMCL:"]) {
            Method method = class_getInstanceMethod(cls, NSSelectorFromString(name));
            if (!method) { printf("unavailable %s\n", name.UTF8String); return 2; }
            printf("%s %s\n", name.UTF8String, method_getTypeEncoding(method));
        }
        id<NativeChargeReader> reader = [(id<NativeChargeReader>)[cls alloc] initWithClientName:@"Aidente"];
        if (![reader isMCLSupported]) { puts("native limit unsupported"); return 3; }
        NSError *error = nil;
        NSArray *values = [reader availableChargeLimitsWithError:&error];
        if (error) { NSLog(@"%@", error); return 4; }
        printf("slider=%s\n", [values componentsJoinedByString:@","].UTF8String);
        int limit = [reader getMCLLimitWithError:&error];
        if (error) { NSLog(@"%@", error); return 5; }
        unsigned long long enabled = [reader isMCLCurrentlyEnabled:&error];
        if (error) { NSLog(@"%@", error); return 6; }
        printf("PowerUI enabled=%llu limit=%d\n", enabled, limit);
        int token;
        if (!notify_register_check("com.apple.system.powersources.chargingtofulloverride", &token)) {
            uint64_t flag = 0;
            if (!notify_get_state(token, &flag)) printf("fullChargeOverride=%llu\n", flag);
            notify_cancel(token);
        }
    }
    return 0;
}
