// Skin changer — hooks SkinApplier.ApplySkin(weapon, skinId) and
// SkinManager.GetSkinById(id) so any ApplySkin call for a given weapon key
// is redirected to the forced skin id from config.
#import "SkinChanger.h"
#import "Il2CppResolver.h"
#import "Offsets.h"
#import "Config.h"
#import <substrate.h>

typedef void (*applySkin_fn)(void* self, void* weapon, int32_t skinId);
typedef void* (*getSkinById_fn)(void* self, int32_t skinId);
typedef int32_t (*getSkinId_fn)(void* weapon);

static applySkin_fn   orig_applySkin = NULL;
static getSkinById_fn orig_getSkinById = NULL;

static Il2CppClass* g_clsSkinMgr = NULL;
static Il2CppClass* g_clsSkinApp = NULL;
static Il2CppClass* g_clsWeapon  = NULL;

// The known weapon/skin catalogue is seeded with common keys; it is extended
// at runtime as ApplySkin fires for weapons we have not seen yet.
static NSMutableDictionary<NSString*, NSMutableSet<NSNumber*>*>* g_catalogue;

static NSString* weaponKeyForInstance(void* weapon) {
    if (!weapon) return @"?";
    const char* n = [Il2Cpp objectClassName:weapon];
    return n ? [NSString stringWithUTF8String:n] : @"?";
}

static void hook_ApplySkin(void* self, void* weapon, int32_t skinId) {
    ImpConfig* c = ImpConfig.shared;
    if (c.skinEnabled && weapon) {
        NSString* key = weaponKeyForInstance(weapon);
        NSNumber* forced = c.skinMap[key];
        if (forced && forced.integerValue > 0) skinId = (int32_t)forced.integerValue;

        // catalogue learning
        if (!g_catalogue) g_catalogue = [NSMutableDictionary new];
        NSMutableSet* set = g_catalogue[key];
        if (!set) { set = [NSMutableSet new]; g_catalogue[key] = set; }
        [set addObject:@(skinId)];
    }
    orig_applySkin(self, weapon, skinId);
}

static void* hook_GetSkinById(void* self, int32_t skinId) {
    // no override here — ApplySkin is the one with the weapon context.
    return orig_getSkinById(self, skinId);
}

@implementation SkinChanger

+ (instancetype)shared {
    static SkinChanger* s; static dispatch_once_t o;
    dispatch_once(&o, ^{ s = [SkinChanger new]; });
    return s;
}

- (void)installHooks {
    if (![Il2Cpp ready]) return;
    g_clsSkinMgr = [Il2Cpp classFromName:NS_ROOT name:CLS_SKIN_MANAGER];
    g_clsSkinApp = [Il2Cpp classFromName:NS_ROOT name:CLS_SKIN_APPLIER];
    g_clsWeapon  = [Il2Cpp classFromName:NS_ROOT name:CLS_WEAPON];

    void* ptrApply = NULL;
    if (g_clsSkinApp) ptrApply = (void*)[Il2Cpp methodPtr:g_clsSkinApp name:M_SKIN_APPLY argc:2];
    if (!ptrApply && g_clsSkinMgr) ptrApply = (void*)[Il2Cpp methodPtr:g_clsSkinMgr name:M_SKIN_APPLY argc:2];
    if (ptrApply) {
        MSHookFunction(ptrApply, (void*)hook_ApplySkin, (void**)&orig_applySkin);
        NSLog(@"[IMP/skin] ApplySkin hooked at %p", ptrApply);
    } else {
        NSLog(@"[IMP/skin] ApplySkin not found");
    }

    if (g_clsSkinMgr) {
        void* ptrGet = (void*)[Il2Cpp methodPtr:g_clsSkinMgr name:M_SKIN_GET_BY_ID argc:1];
        if (ptrGet) MSHookFunction(ptrGet, (void*)hook_GetSkinById, (void**)&orig_getSkinById);
    }
}

- (NSInteger)forcedSkinForWeaponKey:(NSString*)key {
    NSNumber* n = ImpConfig.shared.skinMap[key];
    return n ? n.integerValue : -1;
}

- (void)setForcedSkin:(NSInteger)sid forWeaponKey:(NSString*)key {
    if (sid < 0) { [ImpConfig.shared.skinMap removeObjectForKey:key]; }
    else { ImpConfig.shared.skinMap[key] = @(sid); }
    [ImpConfig.shared save];
}

- (NSArray<NSString*>*)knownWeaponKeys {
    if (!g_catalogue) return @[];
    return [g_catalogue.allKeys sortedArrayUsingSelector:@selector(compare:)];
}

- (NSArray<NSNumber*>*)knownSkinIdsForWeaponKey:(NSString*)key {
    NSMutableSet* s = g_catalogue[key];
    if (!s) return @[];
    return [s.allObjects sortedArrayUsingSelector:@selector(compare:)];
}

@end
