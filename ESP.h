#pragma once
#import <UIKit/UIKit.h>

@interface ImpESPView : UIView
+ (instancetype)shared;
- (void)attachToKeyWindow;
@end
