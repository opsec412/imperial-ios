#import "AimCore.h"
#import "Offsets.h"
#import "Config.h"
#import <UIKit/UIKit.h>
#import <math.h>

// il2cpp method signatures invoked via runtime_invoke.
typedef v3_t (*getPos_fn)(void* inst);
typedef v3_t (*getHead_fn)(void* inst);
typedef bool (*isDead_fn)(void* inst);
typedef bool (*isLocal_fn)(void* inst);
typedef bool (*isEnemy_fn)(void* inst, void* other);
typedef v3_t (*w2s_fn)(void* cam, v3_t world);
typedef void* (*getMainCam_fn)(void);
typedef void* (*getBone_fn)(void* inst, int boneIdx);
typedef v3_t (*transformGetPos_fn)(void* inst);

static Il2CppClass* g_clsPlayer = NULL;
static Il2CppClass* g_clsCamera = NULL;
static Il2CppClass* g_clsEntityMgr = NULL;
static Il2CppClass* g_clsUnityCam = NULL;
static Il2CppClass* g_clsTransform = NULL;

static getPos_fn        fn_getPos = NULL;
static getHead_fn       fn_getHead = NULL;
static isDead_fn        fn_isDead = NULL;
static isLocal_fn       fn_isLocal = NULL;
static isEnemy_fn       fn_isEnemy = NULL;
static w2s_fn           fn_w2s = NULL;
static getMainCam_fn    fn_getMain = NULL;
static getBone_fn       fn_getBone = NULL;
static transformGetPos_fn fn_transformPos = NULL;

static int32_t g_entityListOffset = -1;    // EntityManager._players field offset
static void* g_entityManagerInstance = NULL;   // singleton, set by hook
static void* g_localPlayerInstance = NULL;      // set by hook
static NSArray<NSValue*>* g_cachedEnemies = @[];

@implementation AimCore {
    dispatch_queue_t _q;
    v3_t _lastMuzzle;
    CFTimeInterval _lastTick;
}

+ (instancetype)shared {
    static AimCore* s; static dispatch_once_t o;
    dispatch_once(&o, ^{ s = [AimCore new]; });
    return s;
}

- (instancetype)init {
    if ((self = [super init])) {
        _q = dispatch_queue_create("com.olivia.imperial.aim", DISPATCH_QUEUE_SERIAL);
    }
    return self;
}

- (void)resolveSyms {
    if (g_clsPlayer) return;
    if (![Il2Cpp ready]) return;

    g_clsPlayer      = [Il2Cpp classFromName:NS_ROOT name:CLS_PLAYER];
    g_clsCamera      = [Il2Cpp classFromName:NS_ROOT name:CLS_CAMERA];
    g_clsEntityMgr   = [Il2Cpp classFromName:NS_ROOT name:CLS_ENTITY_MANAGER];
    g_clsUnityCam    = [Il2Cpp classFromImage:IMG_UNITY_ENGINE ns:"UnityEngine" name:CLS_UE_CAMERA];
    g_clsTransform   = [Il2Cpp classFromImage:IMG_UNITY_ENGINE ns:"UnityEngine" name:CLS_UE_TRANSFORM];

    if (g_clsPlayer) {
        fn_getPos   = (getPos_fn)   [Il2Cpp methodPtr:g_clsPlayer name:M_PLAYER_GET_POS argc:0];
        fn_getHead  = (getHead_fn)  [Il2Cpp methodPtr:g_clsPlayer name:M_PLAYER_GET_HEAD argc:0];
        fn_isDead   = (isDead_fn)   [Il2Cpp methodPtr:g_clsPlayer name:M_PLAYER_IS_DEAD argc:0];
        fn_isLocal  = (isLocal_fn)  [Il2Cpp methodPtr:g_clsPlayer name:M_PLAYER_IS_LOCAL argc:0];
        fn_isEnemy  = (isEnemy_fn)  [Il2Cpp methodPtr:g_clsPlayer name:M_PLAYER_IS_ENEMY argc:1];
        fn_getBone  = (getBone_fn)  [Il2Cpp methodPtr:g_clsPlayer name:M_PLAYER_GET_BONE argc:1];
    }
    if (g_clsUnityCam) {
        fn_w2s      = (w2s_fn)      [Il2Cpp methodPtr:g_clsUnityCam name:M_CAMERA_WORLD2SCREEN argc:1];
        fn_getMain  = (getMainCam_fn)[Il2Cpp methodPtr:g_clsUnityCam name:M_CAMERA_GET_MAIN argc:0];
    }
    if (g_clsTransform) {
        fn_transformPos = (transformGetPos_fn)[Il2Cpp methodPtr:g_clsTransform name:M_PLAYER_GET_POS argc:0];
    }
    if (g_clsEntityMgr) {
        g_entityListOffset = [Il2Cpp fieldOffset:g_clsEntityMgr name:F_ENTITY_LIST];
    }
    NSLog(@"[IMP/aim] resolved: Player=%p Camera=%p EntityMgr=%p UnityCam=%p",
          g_clsPlayer, g_clsCamera, g_clsEntityMgr, g_clsUnityCam);
}

// ---- entity list walker ----
// EntityManager._players is a System.Collections.Generic.List<PlayerController>.
// Its layout: [0..0x8]=vtable, [0x10]=_items (array), [0x18]=_size(int).
// We read _items: first 0x10 bytes = IL2CPP object header, then 0x18 = length,
// then 0x20 = first element.
typedef struct {
    void* klass;
    void* monitor;
    void* items;
    int32_t size;
    int32_t version;
} Il2CppList_t;

typedef struct {
    void* klass;
    void* monitor;
    uintptr_t bounds;
    uintptr_t max_length;
    void* vector[1];
} Il2CppArray_t;

- (NSArray<NSValue*>*)enumeratePlayers {
    if (!g_entityManagerInstance || g_entityListOffset < 0) return @[];
    uint8_t* mgr = (uint8_t*)g_entityManagerInstance;
    Il2CppList_t* list = *(Il2CppList_t**)(mgr + g_entityListOffset);
    if (!list) return @[];
    Il2CppArray_t* arr = (Il2CppArray_t*)list->items;
    if (!arr) return @[];
    int32_t n = list->size;
    NSMutableArray<NSValue*>* out = [NSMutableArray arrayWithCapacity:n];
    for (int32_t i = 0; i < n && i < 128; i++) {
        void* p = arr->vector[i];
        if (!p) continue;
        [out addObject:[NSValue valueWithPointer:p]];
    }
    return out;
}

- (NSArray<NSValue*>*)cachedEnemies { return g_cachedEnemies; }

- (v2_t)worldToScreen:(v3_t)w {
    v2_t out = {0,0};
    if (!fn_w2s || !fn_getMain) return out;
    void* cam = fn_getMain();
    if (!cam) return out;
    v3_t s = fn_w2s(cam, w);
    // Unity returns y flipped relative to UIKit coordinate space
    UIScreen* sc = UIScreen.mainScreen;
    CGFloat sh = sc.nativeBounds.size.height / sc.nativeScale;
    out.x = s.x;
    out.y = sh - s.y;
    return out;
}

- (v3_t)aimPointForTarget:(Il2CppObject*)p {
    v3_t zero = {0,0,0};
    if (!p) return zero;
    ImpConfig* c = ImpConfig.shared;
    if (c.aimBone == BONE_HEAD && fn_getHead) return fn_getHead(p);
    if (fn_getBone) {
        void* bone = fn_getBone(p, (int)c.aimBone);
        if (bone && fn_transformPos) return fn_transformPos(bone);
    }
    if (fn_getPos) return fn_getPos(p);
    return zero;
}

- (Il2CppObject*)findBestTarget {
    ImpConfig* c = ImpConfig.shared;
    [self resolveSyms];
    g_cachedEnemies = [self enumeratePlayers];
    if (!g_cachedEnemies.count) return NULL;

    UIScreen* sc = UIScreen.mainScreen;
    CGFloat sw = sc.nativeBounds.size.width / sc.nativeScale;
    CGFloat sh = sc.nativeBounds.size.height / sc.nativeScale;
    CGPoint crosshair = CGPointMake(sw * 0.5, sh * 0.5);
    CGFloat fovRad = c.aimFov * (M_PI / 180.0);
    // convert fov to on-screen pixel radius (camera vertical ~60deg default)
    CGFloat pxRadius = tanf(fovRad * 0.5f) / tanf(30.0f * (M_PI/180.0f)) * (sh * 0.5);

    Il2CppObject* best = NULL;
    CGFloat bestDist = CGFLOAT_MAX;
    for (NSValue* v in g_cachedEnemies) {
        void* p = v.pointerValue;
        if (!p || p == g_localPlayerInstance) continue;
        if (fn_isDead && fn_isDead(p)) continue;
        if (fn_isLocal && fn_isLocal(p)) continue;
        if (g_localPlayerInstance && fn_isEnemy && !fn_isEnemy(g_localPlayerInstance, p)) continue;

        v3_t aim = [self aimPointForTarget:p];
        v2_t s = [self worldToScreen:aim];
        if (s.x <= 0 || s.y <= 0 || s.x >= sw || s.y >= sh) continue;
        CGFloat dx = s.x - crosshair.x, dy = s.y - crosshair.y;
        CGFloat d = hypot(dx, dy);
        if (d > pxRadius) continue;
        if (d < bestDist) { bestDist = d; best = p; }
    }
    return best;
}

- (v3_t)silentRedirectFrom:(v3_t)origin to:(v3_t)target {
    v3_t d = { target.x - origin.x, target.y - origin.y, target.z - origin.z };
    float len = sqrtf(d.x*d.x + d.y*d.y + d.z*d.z);
    if (len < 1e-5f) return (v3_t){0,0,1};
    return (v3_t){ d.x/len, d.y/len, d.z/len };
}

- (void)tick {
    // called from LateUpdate hook — refresh cached enemies for ESP & aim pick
    [self resolveSyms];
    g_cachedEnemies = [self enumeratePlayers];
}

@end

// exported setters for Hooks.mm
extern "C" void Imp_SetEntityManagerInstance(void* inst) { g_entityManagerInstance = inst; }
extern "C" void Imp_SetLocalPlayerInstance(void* inst)  { g_localPlayerInstance = inst; }
extern "C" void* Imp_LocalPlayer(void) { return g_localPlayerInstance; }
