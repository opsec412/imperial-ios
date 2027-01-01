#import <UIKit/UIKit.h>
#import "Il2CppResolver.h"
#import "Menu.h"
#import "ESP.h"
#import "Config.h"
#import "AntiDetect.h"

@interface ImpHooks : NSObject
+ (void)install;
@end

static void bootstrapOnce(void);

static void waitForUnityThenBoot(void) {
    static int tries = 0;
    void* h = dlopen("@executable_path/Frameworks/UnityFramework.framework/UnityFramework", RTLD_LAZY | RTLD_NOLOAD);
    if (!h) h = dlopen("@executable_path/Frameworks/UnityFramework.framework/UnityFramework", RTLD_NOW);
    bool gotDomain = h && dlsym(h, "il2cpp_domain_get");
    if (!gotDomain && tries++ < 300) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.2 * NSEC_PER_SEC)),
                       dispatch_get_main_queue(), ^{ waitForUnityThenBoot(); });
        return;
    }
    bootstrapOnce();
}

static void bootstrapOnce(void) {
    static BOOL done = NO;
    if (done) return;
    done = YES;

    [Il2Cpp bootstrap];
    if (![Il2Cpp ready]) {
        NSLog(@"[IMP] il2cpp failed to initialize — aborting hook install");
        return;
    }

    [ImpHooks install];
    [ImpConfig.shared load];

    dispatch_async(dispatch_get_main_queue(), ^{
        UITapGestureRecognizer* r = [[UITapGestureRecognizer alloc] initWithTarget:ImpMenu.shared action:@selector(toggle)];
        r.numberOfTouchesRequired = 3;
        r.cancelsTouchesInView = NO;
        for (UIWindowScene* sc in UIApplication.sharedApplication.connectedScenes) {
            if ([sc isKindOfClass:UIWindowScene.class]) {
                for (UIWindow* w in sc.windows) [w addGestureRecognizer:r];
            }
        }
        [ImpESPView.shared attachToKeyWindow];
        NSLog(@"[IMP] bench lit — menu: 3-finger tap");
    });
}

%ctor {
    // CRITICAL: AntiDetect installs SYNCHRONOUSLY at dylib load,
    // before Standoff2's anti-cheat can phone home.
    [AntiDetect install];

    @autoreleasepool {
        dispatch_async(dispatch_get_main_queue(), ^{
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ waitForUnityThenBoot(); });
        });
    }
}
