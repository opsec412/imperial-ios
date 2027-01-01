#pragma once
#import <Foundation/Foundation.h>

@interface SkinChanger : NSObject
+ (instancetype)shared;
- (void)installHooks;
- (NSInteger)forcedSkinForWeaponKey:(NSString*)key;   // -1 = none
- (void)setForcedSkin:(NSInteger)sid forWeaponKey:(NSString*)key;
- (NSArray<NSString*>*)knownWeaponKeys;
- (NSArray<NSNumber*>*)knownSkinIdsForWeaponKey:(NSString*)key;
@end
