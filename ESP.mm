#import "ESP.h"
#import "AimCore.h"
#import "Config.h"
#import "Offsets.h"

typedef int (*getHealth_fn)(void* inst);
static getHealth_fn fn_getHealth = NULL;
static Il2CppClass* g_clsPlayerE = NULL;
static BOOL g_healthResolved = NO;

extern "C" void* Imp_LocalPlayer(void);

@implementation ImpESPView {
    CADisplayLink* _link;
}

+ (instancetype)shared {
    static ImpESPView* s; static dispatch_once_t o;
    dispatch_once(&o, ^{
        s = [[ImpESPView alloc] initWithFrame:UIScreen.mainScreen.bounds];
        s.backgroundColor = UIColor.clearColor;
        s.userInteractionEnabled = NO;
        s.opaque = NO;
    });
    return s;
}

- (void)attachToKeyWindow {
    UIWindow* w = nil;
    for (UIWindowScene* sc in UIApplication.sharedApplication.connectedScenes) {
        if ([sc isKindOfClass:UIWindowScene.class]) {
            for (UIWindow* ww in sc.windows) if (ww.isKeyWindow) { w = ww; break; }
            if (!w) w = sc.windows.firstObject;
        }
    }
    if (!w) return;
    if (self.superview != w) {
        self.frame = w.bounds;
        [w addSubview:self];
        [w bringSubviewToFront:self];
    }
    if (!_link) {
        _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(tick)];
        _link.preferredFramesPerSecond = 120;
        [_link addToRunLoop:NSRunLoop.mainRunLoop forMode:NSRunLoopCommonModes];
    }
}

- (void)tick {
    if (!ImpConfig.shared.espEnabled) { self.hidden = YES; return; }
    self.hidden = NO;
    [self setNeedsDisplay];
}

static inline CGFloat dist3(v3_t a, v3_t b) {
    float dx = a.x - b.x, dy = a.y - b.y, dz = a.z - b.z;
    return sqrtf(dx*dx + dy*dy + dz*dz);
}

- (void)drawRect:(CGRect)rect {
    ImpConfig* c = ImpConfig.shared;
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    AimCore* aim = AimCore.shared;
    NSArray<NSValue*>* enemies = [aim cachedEnemies];
    void* local = Imp_LocalPlayer();
    v3_t myPos = {0, 0, 0};

    if (!g_healthResolved) {
        g_healthResolved = YES;
        g_clsPlayerE = [Il2Cpp classFromName:NS_ROOT name:CLS_PLAYER];
        if (g_clsPlayerE) {
            fn_getHealth = (getHealth_fn)[Il2Cpp methodPtr:g_clsPlayerE name:"get_Health" argc:0];
        }
    }

    for (NSValue* v in enemies) {
        void* p = v.pointerValue;
        if (!p || p == local) continue;

        v3_t head = [aim aimPointForTarget:p];
        v3_t feet = head; feet.y -= 1.8f;
        v2_t hs = [aim worldToScreen:head];
        v2_t fs = [aim worldToScreen:feet];
        if (hs.x <= 0 && hs.y <= 0) continue;
        if (hs.x > rect.size.width || hs.x < 0) continue;

        CGFloat h = fabsf(fs.y - hs.y);
        CGFloat w = h * 0.45;
        CGRect box = CGRectMake(hs.x - w/2, hs.y, w, h);

        UIColor* col = c.espVisibleColorSplit
            ? [UIColor colorWithRed:1.0 green:0.2 blue:0.4 alpha:1.0]
            : [UIColor colorWithRed:1.0 green:0.85 blue:0.1 alpha:1.0];
        CGContextSetStrokeColorWithColor(ctx, col.CGColor);
        CGContextSetLineWidth(ctx, 1.4);

        if (c.espBox) CGContextStrokeRect(ctx, box);

        if (c.espHeadDot) {
            CGContextSetFillColorWithColor(ctx, col.CGColor);
            CGContextFillEllipseInRect(ctx, CGRectMake(hs.x - 3, hs.y - 3, 6, 6));
        }

        if (c.espSnapline) {
            CGContextSetLineWidth(ctx, 1.0);
            CGContextMoveToPoint(ctx, rect.size.width * 0.5, rect.size.height);
            CGContextAddLineToPoint(ctx, hs.x, hs.y);
            CGContextStrokePath(ctx);
        }

        if (c.espName) {
            NSDictionary* attr = @{
                NSFontAttributeName: [UIFont boldSystemFontOfSize:10],
                NSForegroundColorAttributeName: UIColor.whiteColor,
                NSStrokeColorAttributeName: UIColor.blackColor,
                NSStrokeWidthAttributeName: @(-3),
            };
            [@"enemy" drawAtPoint:CGPointMake(box.origin.x, box.origin.y - 14) withAttributes:attr];
        }

        if (c.espDistance) {
            CGFloat dd = dist3(head, myPos);
            NSString* s = [NSString stringWithFormat:@"%.0fm", dd];
            NSDictionary* attr = @{
                NSFontAttributeName: [UIFont boldSystemFontOfSize:9],
                NSForegroundColorAttributeName: UIColor.whiteColor,
            };
            [s drawAtPoint:CGPointMake(box.origin.x + box.size.width + 2, box.origin.y) withAttributes:attr];
        }

        if (c.espHealth && fn_getHealth) {
            int hp = fn_getHealth(p);
            CGFloat pct = MAX(0, MIN(1, hp / 100.0));
            CGRect bgBar = CGRectMake(box.origin.x - 5, box.origin.y, 3, box.size.height);
            CGRect hpBar = CGRectMake(box.origin.x - 5, box.origin.y + box.size.height * (1 - pct), 3, box.size.height * pct);
            CGContextSetFillColorWithColor(ctx, UIColor.blackColor.CGColor);
            CGContextFillRect(ctx, bgBar);
            CGContextSetFillColorWithColor(ctx,
                [UIColor colorWithRed:1 - pct green:pct blue:0.0 alpha:1.0].CGColor);
            CGContextFillRect(ctx, hpBar);
        }
    }
}

@end
