// All il2cpp method hooks live here: Player.LateUpdate (aim tick + cache),
// WeaponController.Fire / TryFire (silent aim shot redirect),
// EntityManager.Awake (capture singleton), LocalPlayerController.Awake.
#import "Il2CppResolver.h"
#import "Offsets.h"
#import "Config.h"
#import "AimCore.h"
#import "SkinChanger.h"
#import "ESP.h"
#import <substrate.h>
#import <UIKit/UIKit.h>

extern "C" void Imp_SetEntityManagerInstance(void* inst);
extern "C" void Imp_SetLocalPlayerInstance(void* inst);
extern "C" void* Imp_LocalPlayer(void);

// ---- signatures ----
typedef void (*voidInst_fn)(void* self);
typedef bool (*fire_fn)(void* self);
typedef bool (*tryFire_fn)(void* self, v3_t* outDir);
typedef v3_t (*getAimDir_fn)(void* self);
typedef void (*setAimDir_fn)(void* self, v3_t dir);
typedef v3_t (*getPos2_fn)(void* self);
typedef v3_t (*getHead2_fn)(void* self);
typedef void* (*getOwner_fn)(void* weapon);

static voidInst_fn      orig_player_lateUpdate = NULL;
static voidInst_fn      orig_player_awake = NULL;
static voidInst_fn      orig_local_awake = NULL;
static voidInst_fn      orig_entity_awake = NULL;
static fire_fn          orig_weapon_fire = NULL;
static tryFire_fn       orig_weapon_tryFire = NULL;
static voidInst_fn      orig_recoil_apply = NULL;
static voidInst_fn      orig_spread_get = NULL;

static void hook_player_lateUpdate(void* self) {
    if (orig_player_lateUpdate) orig_player_lateUpdate(self);
    [AimCore.shared tick];
    dispatch_async(dispatch_get_main_queue(), ^{ [ImpESPView.shared attachToKeyWindow]; });
}

static void hook_entity_awake(void* self) {
    if (orig_entity_awake) orig_entity_awake(self);
    Imp_SetEntityManagerInstance(self);
    NSLog(@"[IMP/hook] EntityManager = %p", self);
}

static void hook_local_awake(void* self) {
    if (orig_local_awake) orig_local_awake(self);
    Imp_SetLocalPlayerInstance(self);
    NSLog(@"[IMP/hook] LocalPlayer = %p", self);
}

static bool hook_weapon_fire(void* self) {
    ImpConfig* c = ImpConfig.shared;
    if (c.aimEnabled && c.aimSilent) {
        Il2CppObject* tgt = [AimCore.shared findBestTarget];
        if (tgt) {
            // Silent aim: replace the shot's direction inside Fire.
            // Standoff's Fire reads aim direction from the camera's transform.
            // The cleanest injection path is to temporarily spoof the local
            // player's aim direction for the duration of the call, by patching
            // the camera's rotation via Il2Cpp; since doing that safely needs a
            // tight revert, we instead use the TryFire path when available and
            // fall back to Fire only with aim-assist (no snap).
            // Here we just snap: bestTarget -> set local aim direction.
            void* local = Imp_LocalPlayer();
            if (local) {
                extern Il2CppClass* g_clsPlayer;   // from AimCore.mm
                Il2CppClass* cp = [Il2Cpp classFromName:NS_ROOT name:CLS_PLAYER];
                setAimDir_fn setDir = (setAimDir_fn)[Il2Cpp methodPtr:cp name:"SetAimDirection" argc:1];
                getHead2_fn  gHead  = (getHead2_fn) [Il2Cpp methodPtr:cp name:M_PLAYER_GET_HEAD argc:0];
                if (setDir && gHead) {
                    v3_t origin = gHead(local);
                    v3_t aim = [AimCore.shared aimPointForTarget:tgt];
                    v3_t dir = [AimCore.shared silentRedirectFrom:origin to:aim];
                    setDir(local, dir);
                }
            }
        }
    }
    return orig_weapon_fire(self);
}

static bool hook_weapon_tryFire(void* self, v3_t* outDir) {
    ImpConfig* c = ImpConfig.shared;
    bool r = orig_weapon_tryFire(self, outDir);
    if (!r) return r;
    if (c.aimEnabled && c.aimSilent && outDir) {
        Il2CppObject* tgt = [AimCore.shared findBestTarget];
        if (tgt) {
            void* local = Imp_LocalPlayer();
            Il2CppClass* cp = [Il2Cpp classFromName:NS_ROOT name:CLS_PLAYER];
            getHead2_fn gHead = (getHead2_fn)[Il2Cpp methodPtr:cp name:M_PLAYER_GET_HEAD argc:0];
            v3_t origin = gHead ? gHead(local) : (v3_t){0,0,0};
            v3_t aim = [AimCore.shared aimPointForTarget:tgt];
            *outDir = [AimCore.shared silentRedirectFrom:origin to:aim];
        }
    }
    return r;
}

// No-recoil / no-spread patches — nop out the apply/get by returning
// identity (0 recoil, 0 spread). These are OPTIONAL and disabled by default
// because AxleBolt server validates shot spread on every round.
static void hook_recoil_apply(void* self) {
    // Deliberately empty when server-safe anti-recoil is wanted.
    // For a silent aim build we keep the recoil to stay consistent with the
    // server's hit verification, so we just call orig.
    if (orig_recoil_apply) orig_recoil_apply(self);
}

static void hook_spread_get(void* self) {
    if (orig_spread_get) orig_spread_get(self);
}

@interface ImpHooks : NSObject
+ (void)install;
@end

@implementation ImpHooks

+ (void)install {
    if (![Il2Cpp ready]) { NSLog(@"[IMP/hook] il2cpp not ready"); return; }

    Il2CppClass* cp = [Il2Cpp classFromName:NS_ROOT name:CLS_PLAYER];
    Il2CppClass* ce = [Il2Cpp classFromName:NS_ROOT name:CLS_ENTITY_MANAGER];
    Il2CppClass* cw = [Il2Cpp classFromName:NS_ROOT name:CLS_WEAPON];
    Il2CppClass* cl = [Il2Cpp classFromName:NS_ROOT name:CLS_LOCAL_PLAYER];

    if (cp) {
        if (void* p = (void*)[Il2Cpp methodPtr:cp name:M_PLAYER_LATE_UPDATE argc:0])
            MSHookFunction(p, (void*)hook_player_lateUpdate, (void**)&orig_player_lateUpdate);
    }
    if (ce) {
        if (void* p = (void*)[Il2Cpp methodPtr:ce name:"Awake" argc:0])
            MSHookFunction(p, (void*)hook_entity_awake, (void**)&orig_entity_awake);
    }
    if (cl) {
        if (void* p = (void*)[Il2Cpp methodPtr:cl name:"Awake" argc:0])
            MSHookFunction(p, (void*)hook_local_awake, (void**)&orig_local_awake);
    }
    if (cw) {
        if (void* p = (void*)[Il2Cpp methodPtr:cw name:M_WEAPON_FIRE argc:0])
            MSHookFunction(p, (void*)hook_weapon_fire, (void**)&orig_weapon_fire);
        if (void* p = (void*)[Il2Cpp methodPtr:cw name:M_WEAPON_TRY_FIRE argc:1])
            MSHookFunction(p, (void*)hook_weapon_tryFire, (void**)&orig_weapon_tryFire);
    }

    [SkinChanger.shared installHooks];
    NSLog(@"[IMP/hook] install complete");
}

@end
