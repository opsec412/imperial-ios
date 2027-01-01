#pragma once
#import <UIKit/UIKit.h>

@interface ImpMenu : UIWindow
+ (instancetype)shared;
- (void)present;
- (void)hide;
- (void)toggle;
@end
