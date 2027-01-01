#import "Config.h"

static NSString* const kImpCfgKey = @"com.olivia.imperial.cfg";

@implementation ImpConfig

+ (instancetype)shared {
    static ImpConfig* s; static dispatch_once_t o;
    dispatch_once(&o, ^{ s = [ImpConfig new]; [s load]; });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        _aimEnabled = NO;
        _aimSilent = YES;
        _aimOnFireOnly = YES;
        _aimVisCheck = YES;
        _aimFov = 30.0;
        _aimSmooth = 6.0;
        _aimBone = 5; // head

        _espEnabled = YES;
        _espBox = YES;
        _espSkeleton = YES;
        _espName = YES;
        _espDistance = YES;
        _espHealth = YES;
        _espSnapline = NO;
        _espHeadDot = YES;
        _espVisibleColorSplit = YES;

        _skinEnabled = NO;
        _skinMap = [NSMutableDictionary new];
    }
    return self;
}

- (void)load {
    NSDictionary* d = [[NSUserDefaults standardUserDefaults] dictionaryForKey:kImpCfgKey];
    if (!d) return;
    #define G(k, sel) if (d[@#k] != nil) self.sel = [d[@#k] boolValue]
    #define GF(k, sel) if (d[@#k] != nil) self.sel = [d[@#k] doubleValue]
    #define GI(k, sel) if (d[@#k] != nil) self.sel = [d[@#k] integerValue]
    G(aimEnabled, aimEnabled); G(aimSilent, aimSilent); G(aimOnFireOnly, aimOnFireOnly);
    G(aimVisCheck, aimVisCheck); GF(aimFov, aimFov); GF(aimSmooth, aimSmooth); GI(aimBone, aimBone);
    G(espEnabled, espEnabled); G(espBox, espBox); G(espSkeleton, espSkeleton);
    G(espName, espName); G(espDistance, espDistance); G(espHealth, espHealth);
    G(espSnapline, espSnapline); G(espHeadDot, espHeadDot); G(espVisibleColorSplit, espVisibleColorSplit);
    G(skinEnabled, skinEnabled);
    if (d[@"skinMap"]) _skinMap = [(NSDictionary*)d[@"skinMap"] mutableCopy];
    #undef G
    #undef GF
    #undef GI
}

- (void)save {
    NSDictionary* d = @{
        @"aimEnabled": @(_aimEnabled), @"aimSilent": @(_aimSilent), @"aimOnFireOnly": @(_aimOnFireOnly),
        @"aimVisCheck": @(_aimVisCheck), @"aimFov": @(_aimFov), @"aimSmooth": @(_aimSmooth), @"aimBone": @(_aimBone),
        @"espEnabled": @(_espEnabled), @"espBox": @(_espBox), @"espSkeleton": @(_espSkeleton),
        @"espName": @(_espName), @"espDistance": @(_espDistance), @"espHealth": @(_espHealth),
        @"espSnapline": @(_espSnapline), @"espHeadDot": @(_espHeadDot), @"espVisibleColorSplit": @(_espVisibleColorSplit),
        @"skinEnabled": @(_skinEnabled), @"skinMap": _skinMap,
    };
    [[NSUserDefaults standardUserDefaults] setObject:d forKey:kImpCfgKey];
    [[NSUserDefaults standardUserDefaults] synchronize];
}

@end
