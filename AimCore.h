#pragma once
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
#import "Il2CppResolver.h"

typedef struct { float x, y, z; } v3_t;
typedef struct { float x, y; } v2_t;

@interface AimCore : NSObject
+ (instancetype)shared;
- (void)tick;                                   // called from LateUpdate hook
- (Il2CppObject*)findBestTarget;                // closest-to-crosshair enemy in FOV
- (v3_t)aimPointForTarget:(Il2CppObject*)p;     // head/bone world-pos
- (v3_t)silentRedirectFrom:(v3_t)origin to:(v3_t)target;  // new shot direction, no view snap
- (v2_t)worldToScreen:(v3_t)w;
- (NSArray<NSValue*>*)cachedEnemies;            // array of Il2CppObject* boxed
@end
