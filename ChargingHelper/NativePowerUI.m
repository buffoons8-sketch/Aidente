#import "NativePowerUI.h"
#import <Foundation/Foundation.h>
#import <dlfcn.h>
#import <objc/runtime.h>
#import <notify.h>

// Private PowerUI ABI checked on macOS 27.2. Keep the bridge small and refuse
// unfamiliar signatures. Only the signed daemon can change the feature state.
@protocol AidenteLimitClient
- (instancetype)initWithClientName:(NSString *)name;
- (BOOL)isMCLSupported;
- (unsigned char)getMCLLimitWithError:(NSError **)error;
- (unsigned long long)isMCLCurrentlyEnabled:(NSError **)error;
- (BOOL)enableMCL:(NSError **)error;
- (BOOL)disableMCL:(NSError **)error;
@end

static id<AidenteLimitClient> connection(void) {
    static id<AidenteLimitClient> client;
    static dispatch_once_t once;
    dispatch_once(&once, ^{
        if (NSProcessInfo.processInfo.operatingSystemVersion.majorVersion != 27 ||
            !dlopen("/System/Library/PrivateFrameworks/PowerUI.framework/PowerUI", RTLD_NOW | RTLD_LOCAL)) return;
        Class cls = NSClassFromString(@"PowerUISmartChargeClient");
        NSDictionary *abi = @{@"initWithClientName:": @"@24@0:8@16", @"isMCLSupported": @"B16@0:8",
            @"getMCLLimitWithError:": @"C24@0:8^@16", @"isMCLCurrentlyEnabled:": @"Q24@0:8^@16",
            @"enableMCL:": @"B24@0:8^@16", @"disableMCL:": @"B24@0:8^@16"};
        for (NSString *key in abi) {
            Method method = class_getInstanceMethod(cls, NSSelectorFromString(key));
            if (!method || strcmp(method_getTypeEncoding(method), [abi[key] UTF8String]) != 0) return;
        }
        client = [(id<AidenteLimitClient>)[cls alloc] initWithClientName:@"Aidente"];
    });
    return client;
}

int AidenteReadLimit(void) {
    @try {
        id<AidenteLimitClient> client = connection();
        if (![client isMCLSupported]) return -1;
        NSError *error = nil;
        unsigned long long state = [client isMCLCurrentlyEnabled:&error];
        if (error || state > 1) return -1;
        if (!state) return 0;
        int value = [client getMCLLimitWithError:&error];
        return !error && value >= 1 && value <= 100 ? value : -1;
    } @catch (NSException *exception) { return -1; }
}

int AidenteSwitchLimit(int enabled) {
    if (geteuid() != 0) return -1;
    @try {
        id<AidenteLimitClient> client = connection();
        if (![client isMCLSupported]) return -1;
        NSError *error = nil;
        BOOL ok = enabled ? [client enableMCL:&error] : [client disableMCL:&error];
        return ok && !error ? 0 : -1;
    } @catch (NSException *exception) { return -1; }
}

int AidenteFullChargeOverride(void) {
    int token;
    if (notify_register_check("com.apple.system.powersources.chargingtofulloverride", &token)) return -1;
    uint64_t state = 0;
    int result = notify_get_state(token, &state);
    notify_cancel(token);
    return result ? -1 : state != 0;
}
