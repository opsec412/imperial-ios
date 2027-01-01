// Floating overlay menu — draggable header, three tabs (Aim / ESP / Skins).
// Shown/hidden by 3-finger tap via UIGestureRecognizer on the key window.
#import <objc/runtime.h>
#import "Menu.h"
#import "Config.h"
#import "SkinChanger.h"
#import "Offsets.h"

static const CGFloat kW = 340;
static const CGFloat kH = 480;

@interface ImpToggle : UISwitch
@property (nonatomic, copy) void (^onChange)(BOOL);
@end
@implementation ImpToggle
- (instancetype)init { if ((self = [super init])) { [self addTarget:self action:@selector(_c) forControlEvents:UIControlEventValueChanged]; } return self; }
- (void)_c { if (self.onChange) self.onChange(self.isOn); }
@end

@interface ImpSlider : UISlider
@property (nonatomic, copy) void (^onChange)(CGFloat);
@end
@implementation ImpSlider
- (instancetype)init { if ((self = [super init])) { [self addTarget:self action:@selector(_c) forControlEvents:UIControlEventValueChanged]; } return self; }
- (void)_c { if (self.onChange) self.onChange(self.value); }
@end

@interface ImpMenuVC : UIViewController <UIGestureRecognizerDelegate>
@property (nonatomic, strong) UIView* card;
@property (nonatomic, strong) UIView* header;
@property (nonatomic, strong) UISegmentedControl* tabs;
@property (nonatomic, strong) UIScrollView* page;
@property (nonatomic, strong) NSMutableArray<UIView*>* pages;
@end

@implementation ImpMenuVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = UIColor.clearColor;

    self.card = [[UIView alloc] initWithFrame:CGRectMake(40, 80, kW, kH)];
    self.card.backgroundColor = [UIColor colorWithRed:0.06 green:0.06 blue:0.08 alpha:0.94];
    self.card.layer.cornerRadius = 14;
    self.card.layer.borderColor = [UIColor colorWithWhite:1 alpha:0.12].CGColor;
    self.card.layer.borderWidth = 1;
    [self.view addSubview:self.card];

    self.header = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kW, 42)];
    self.header.backgroundColor = [UIColor colorWithRed:0.12 green:0.12 blue:0.16 alpha:1];
    [self.card addSubview:self.header];

    UILabel* title = [[UILabel alloc] initWithFrame:CGRectMake(14, 0, kW-80, 42)];
    title.text = @"imperial · standoff2 · by olivia";
    title.textColor = UIColor.whiteColor;
    title.font = [UIFont boldSystemFontOfSize:13];
    [self.header addSubview:title];

    UIButton* close = [UIButton buttonWithType:UIButtonTypeSystem];
    close.frame = CGRectMake(kW-42, 0, 42, 42);
    [close setTitle:@"×" forState:UIControlStateNormal];
    close.titleLabel.font = [UIFont boldSystemFontOfSize:22];
    [close setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    [close addTarget:self action:@selector(hide) forControlEvents:UIControlEventTouchUpInside];
    [self.header addSubview:close];

    UIPanGestureRecognizer* pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(drag:)];
    [self.header addGestureRecognizer:pan];

    self.tabs = [[UISegmentedControl alloc] initWithItems:@[@"Aim", @"ESP", @"Skins"]];
    self.tabs.frame = CGRectMake(12, 52, kW-24, 30);
    self.tabs.selectedSegmentIndex = 0;
    [self.tabs addTarget:self action:@selector(tabChanged) forControlEvents:UIControlEventValueChanged];
    [self.card addSubview:self.tabs];

    self.page = [[UIScrollView alloc] initWithFrame:CGRectMake(0, 92, kW, kH-92)];
    [self.card addSubview:self.page];

    self.pages = [NSMutableArray new];
    [self.pages addObject:[self buildAim]];
    [self.pages addObject:[self buildESP]];
    [self.pages addObject:[self buildSkins]];

    [self tabChanged];
}

- (void)drag:(UIPanGestureRecognizer*)g {
    CGPoint t = [g translationInView:self.view];
    self.card.center = CGPointMake(self.card.center.x + t.x, self.card.center.y + t.y);
    [g setTranslation:CGPointZero inView:self.view];
}

- (void)hide { [ImpMenu.shared hide]; }

- (void)tabChanged {
    for (UIView* v in self.page.subviews) [v removeFromSuperview];
    UIView* p = self.pages[self.tabs.selectedSegmentIndex];
    p.frame = CGRectMake(0, 0, kW, p.frame.size.height);
    self.page.contentSize = CGSizeMake(kW, p.frame.size.height);
    [self.page addSubview:p];
}

// ---- helpers ----
- (UIView*)row:(NSString*)label withControl:(UIView*)ctl y:(CGFloat*)y {
    UIView* r = [[UIView alloc] initWithFrame:CGRectMake(12, *y, kW-24, 36)];
    UILabel* l = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, (kW-24)*0.55, 36)];
    l.text = label;
    l.textColor = UIColor.whiteColor;
    l.font = [UIFont systemFontOfSize:13];
    [r addSubview:l];
    ctl.frame = CGRectMake((kW-24)*0.55, 4, (kW-24)*0.45, 28);
    ctl.autoresizingMask = UIViewAutoresizingFlexibleWidth;
    [r addSubview:ctl];
    *y += 40;
    return r;
}

- (ImpToggle*)toggle:(BOOL)on onChange:(void(^)(BOOL))cb {
    ImpToggle* t = [ImpToggle new]; t.on = on; t.onChange = cb; return t;
}

- (ImpSlider*)slider:(float)v min:(float)lo max:(float)hi onChange:(void(^)(CGFloat))cb {
    ImpSlider* s = [ImpSlider new]; s.minimumValue = lo; s.maximumValue = hi; s.value = v; s.onChange = cb; return s;
}

- (UIView*)buildAim {
    ImpConfig* c = ImpConfig.shared;
    UIView* p = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kW, 400)];
    CGFloat y = 8;
    [p addSubview:[self row:@"Aimbot" withControl:[self toggle:c.aimEnabled onChange:^(BOOL v){ c.aimEnabled = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Silent aim" withControl:[self toggle:c.aimSilent onChange:^(BOOL v){ c.aimSilent = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Fire only" withControl:[self toggle:c.aimOnFireOnly onChange:^(BOOL v){ c.aimOnFireOnly = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Visibility check" withControl:[self toggle:c.aimVisCheck onChange:^(BOOL v){ c.aimVisCheck = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"FOV (deg)" withControl:[self slider:c.aimFov min:1 max:180 onChange:^(CGFloat v){ c.aimFov = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Smooth" withControl:[self slider:c.aimSmooth min:1 max:20 onChange:^(CGFloat v){ c.aimSmooth = v; [c save]; }] y:&y]];

    UISegmentedControl* bone = [[UISegmentedControl alloc] initWithItems:@[@"Head", @"Neck", @"Chest", @"Pelvis"]];
    NSInteger m = 0;
    switch (c.aimBone) { case BONE_HEAD: m=0; break; case BONE_NECK: m=1; break; case BONE_CHEST: m=2; break; case BONE_HIPS: m=3; break; }
    bone.selectedSegmentIndex = m;
    [bone addTarget:self action:@selector(_bone:) forControlEvents:UIControlEventValueChanged];
    [p addSubview:[self row:@"Bone" withControl:bone y:&y]];
    p.frame = CGRectMake(0, 0, kW, y + 20);
    return p;
}

- (void)_bone:(UISegmentedControl*)s {
    ImpConfig* c = ImpConfig.shared;
    switch (s.selectedSegmentIndex) {
        case 0: c.aimBone = BONE_HEAD; break;
        case 1: c.aimBone = BONE_NECK; break;
        case 2: c.aimBone = BONE_CHEST; break;
        case 3: c.aimBone = BONE_HIPS; break;
    }
    [c save];
}

- (UIView*)buildESP {
    ImpConfig* c = ImpConfig.shared;
    UIView* p = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kW, 400)];
    CGFloat y = 8;
    [p addSubview:[self row:@"ESP" withControl:[self toggle:c.espEnabled onChange:^(BOOL v){ c.espEnabled = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Box" withControl:[self toggle:c.espBox onChange:^(BOOL v){ c.espBox = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Skeleton" withControl:[self toggle:c.espSkeleton onChange:^(BOOL v){ c.espSkeleton = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Head dot" withControl:[self toggle:c.espHeadDot onChange:^(BOOL v){ c.espHeadDot = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Name" withControl:[self toggle:c.espName onChange:^(BOOL v){ c.espName = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Distance" withControl:[self toggle:c.espDistance onChange:^(BOOL v){ c.espDistance = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Health bar" withControl:[self toggle:c.espHealth onChange:^(BOOL v){ c.espHealth = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Snaplines" withControl:[self toggle:c.espSnapline onChange:^(BOOL v){ c.espSnapline = v; [c save]; }] y:&y]];
    [p addSubview:[self row:@"Color split vis" withControl:[self toggle:c.espVisibleColorSplit onChange:^(BOOL v){ c.espVisibleColorSplit = v; [c save]; }] y:&y]];
    p.frame = CGRectMake(0, 0, kW, y + 20);
    return p;
}

- (UIView*)buildSkins {
    ImpConfig* c = ImpConfig.shared;
    UIView* p = [[UIView alloc] initWithFrame:CGRectMake(0, 0, kW, 400)];
    CGFloat y = 8;
    [p addSubview:[self row:@"Skin changer" withControl:[self toggle:c.skinEnabled onChange:^(BOOL v){ c.skinEnabled = v; [c save]; }] y:&y]];

    UILabel* hint = [[UILabel alloc] initWithFrame:CGRectMake(12, y, kW-24, 40)];
    hint.text = @"Equipped weapons learn their skin IDs once you see them in-match. Edit the mapping below.";
    hint.numberOfLines = 2;
    hint.textColor = [UIColor colorWithWhite:1 alpha:0.6];
    hint.font = [UIFont systemFontOfSize:11];
    [p addSubview:hint];
    y += 48;

    NSArray* keys = [SkinChanger.shared knownWeaponKeys];
    if (keys.count == 0) keys = @[@"AK", @"AWP", @"M4A4", @"USP", @"Glock", @"Deagle", @"AUG", @"Knife"];
    for (NSString* k in keys) {
        UITextField* tf = [[UITextField alloc] init];
        tf.borderStyle = UITextBorderStyleRoundedRect;
        tf.placeholder = @"skin id (int)";
        tf.keyboardType = UIKeyboardTypeNumberPad;
        tf.textColor = UIColor.whiteColor;
        NSNumber* cur = c.skinMap[k];
        if (cur) tf.text = cur.stringValue;
        objc_setAssociatedObject(tf, "wkey", k, OBJC_ASSOCIATION_COPY_NONATOMIC);
        [tf addTarget:self action:@selector(_skinEdit:) forControlEvents:UIControlEventEditingChanged];
        [p addSubview:[self row:k withControl:tf y:&y]];
    }
    p.frame = CGRectMake(0, 0, kW, y + 20);
    return p;
}

- (void)_skinEdit:(UITextField*)tf {
    NSString* k = objc_getAssociatedObject(tf, "wkey");
    if (!k) return;
    NSInteger v = tf.text.integerValue;
    [SkinChanger.shared setForcedSkin:v forWeaponKey:k];
}

@end

@implementation ImpMenu {
    ImpMenuVC* _vc;
    UITapGestureRecognizer* _tripleTap;
}

+ (instancetype)shared {
    static ImpMenu* s; static dispatch_once_t o;
    dispatch_once(&o, ^{
        if (@available(iOS 13.0, *)) {
            UIWindowScene* scene = nil;
            for (UIWindowScene* sc in UIApplication.sharedApplication.connectedScenes) {
                if ([sc isKindOfClass:UIWindowScene.class]) { scene = sc; break; }
            }
            if (scene) s = [[ImpMenu alloc] initWithWindowScene:scene];
            else s = [[ImpMenu alloc] initWithFrame:UIScreen.mainScreen.bounds];
        } else {
            s = [[ImpMenu alloc] initWithFrame:UIScreen.mainScreen.bounds];
        }
        s.windowLevel = UIWindowLevelStatusBar + 100;
        s.hidden = YES;
        s.backgroundColor = UIColor.clearColor;
        s->_vc = [ImpMenuVC new];
        s.rootViewController = s->_vc;
    });
    return s;
}

- (void)present { self.hidden = NO; [self makeKeyAndVisible]; }
- (void)hide    { self.hidden = YES; }
- (void)toggle  { self.hidden ? [self present] : [self hide]; }

@end
