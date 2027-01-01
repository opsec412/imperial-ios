// Tweak.xm — dylib entry point. Fires on process load inside Standoff2.
// 1) Waits until UnityFramework has loaded its il2cpp runtime.
// 2) Boots the resolver, installs all il2cpp hooks, attaches ESP + menu.
// 3) Installs a global 3-finger-tap recognizer to toggle the menu.
#import <UIKit/UIKit.h>
#import "Il2CppResolver.h"
#import "Menu.h"
#import "ESP.h"
#import "Config.h"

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

    [Il2Cpp initialize];
    if (![Il2Cpp ready]) {
        NSLog(@"[IMP] il2cpp failed to initialize — aborting hook install");
        return;
    }

    [ImpHooks install];
    [ImpConfig.shared load];

    dispatch_async(dispatch_get_main_queue(), ^{
        // triple-finger tap anywhere toggles the menu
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
    @autoreleasepool {
        dispatch_async(dispatch_get_main_queue(), ^{
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.5 * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{ waitForUnityThenBoot(); });
        });
    }
}
