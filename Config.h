#pragma once
#import <Foundation/Foundation.h>

@interface ImpConfig : NSObject

// Aim
@property (nonatomic) BOOL aimEnabled;
@property (nonatomic) BOOL aimSilent;           // redirect bullet, no view snap
@property (nonatomic) BOOL aimOnFireOnly;       // only while trigger held
@property (nonatomic) BOOL aimVisCheck;
@property (nonatomic) CGFloat aimFov;           // 1..180 degrees
@property (nonatomic) CGFloat aimSmooth;        // 1..20 (silent ignores)
@property (nonatomic) NSInteger aimBone;        // BONE_* enum

// ESP
@property (nonatomic) BOOL espEnabled;
@property (nonatomic) BOOL espBox;
@property (nonatomic) BOOL espSkeleton;
@property (nonatomic) BOOL espName;
@property (nonatomic) BOOL espDistance;
@property (nonatomic) BOOL espHealth;
@property (nonatomic) BOOL espSnapline;
@property (nonatomic) BOOL espHeadDot;
@property (nonatomic) BOOL espVisibleColorSplit;

// Skin changer
@property (nonatomic) BOOL skinEnabled;
@property (nonatomic, strong) NSMutableDictionary<NSString*, NSNumber*>* skinMap;  // weaponKey -> skinId

+ (instancetype)shared;
- (void)load;
- (void)save;
@end
