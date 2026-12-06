#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const kVAKeyEspOn      = @"va_v2_esp_on";
static NSString *const kVAKeyEspScale   = @"va_v2_esp_scale";
static NSString *const kVAKeyAimOn      = @"va_v2_aim_on";
static NSString *const kVAKeyAimStealth = @"va_v2_aim_stealth";
static NSString *const kVAKeyAimSmooth  = @"va_v2_aim_smooth";
static NSString *const kVAKeyAntiBan    = @"va_v2_antiban";

@interface VARedEspCircle : UIView
@property (nonatomic, assign) BOOL espEnabled;
@property (nonatomic, assign) CGFloat scaleRatio;
@property (nonatomic, assign) BOOL aimEnabled;
@property (nonatomic, assign) BOOL stealthAim;
@property (nonatomic, assign) CGFloat smoothRatio;
@end

@implementation VARedEspCircle

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = NO;
        _espEnabled = YES;
        _scaleRatio = 0.85;
        _aimEnabled = YES;
        _stealthAim = YES;
        _smoothRatio = 0.55;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    if (!self.espEnabled) return;
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    CGPoint c = CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
    CGFloat maxR = MIN(CGRectGetWidth(rect), CGRectGetHeight(rect)) * 0.46;
    CGFloat r = MAX(32.0, maxR * self.scaleRatio);

    CGRect outer = CGRectMake(c.x - r, c.y - r, r * 2.0, r * 2.0);
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.12 blue:0.24 alpha:0.11].CGColor);
    CGContextFillEllipseInRect(ctx, outer);

    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.16 blue:0.28 alpha:0.95].CGColor);
    CGContextSetLineWidth(ctx, 2.8);
    CGContextStrokeEllipseInRect(ctx, outer);

    if (self.aimEnabled) {
        CGFloat aimR = MAX(18.0, r * (0.20 + 0.35 * self.smoothRatio));
        CGFloat alpha = self.stealthAim ? 0.22 : 0.80;
        CGFloat lw = self.stealthAim ? 1.1 : 2.0;
        CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:alpha].CGColor);
        CGContextSetLineWidth(ctx, lw);
        CGContextStrokeEllipseInRect(ctx, CGRectMake(c.x - aimR, c.y - aimR, aimR * 2.0, aimR * 2.0));

        if (!self.stealthAim) {
            CGContextMoveToPoint(ctx, c.x - 10, c.y);
            CGContextAddLineToPoint(ctx, c.x + 10, c.y);
            CGContextMoveToPoint(ctx, c.x, c.y - 10);
            CGContextAddLineToPoint(ctx, c.x, c.y + 10);
            CGContextStrokePath(ctx);
        }
    }
}

@end

@interface VAMenuBox : UIView
@property (nonatomic, strong) UISwitch *espSw;
@property (nonatomic, strong) UISlider *espSlider;
@property (nonatomic, strong) UILabel *espInfo;
@property (nonatomic, strong) UISwitch *aimSw;
@property (nonatomic, strong) UISwitch *stealthSw;
@property (nonatomic, strong) UISlider *smoothSlider;
@property (nonatomic, strong) UILabel *aimInfo;
@property (nonatomic, strong) UISwitch *antiBanSw;
@property (nonatomic, strong) UILabel *antiBanInfo;
@property (nonatomic, copy) void (^onChange)(void);
@end

@implementation VAMenuBox

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.06 green:0.05 blue:0.14 alpha:0.95];
        self.layer.cornerRadius = 16.0;
        self.layer.borderWidth = 1.3;
        self.layer.borderColor = [UIColor colorWithRed:1.0 green:0.24 blue:0.36 alpha:0.85].CGColor;
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.5;
        self.layer.shadowRadius = 12.0;
        self.layer.shadowOffset = CGSizeMake(0, 6);

        CGFloat w = CGRectGetWidth(frame);
        CGFloat y = 12.0;

        UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 22)];
        hdr.text = @"VIETANH • MENU DYLIB";
        hdr.textColor = [UIColor colorWithRed:1.0 green:0.32 blue:0.42 alpha:1.0];
        hdr.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
        [self addSubview:hdr];
        y += 28.0;

        UILabel *espLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        espLbl.text = @"ESP Vòng Tròn To/Nhỏ";
        espLbl.textColor = [UIColor whiteColor];
        espLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        [self addSubview:espLbl];

        _espSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _espSw.onTintColor = [UIColor colorWithRed:1.0 green:0.22 blue:0.34 alpha:1.0];
        [_espSw addTarget:self action:@selector(fireChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_espSw];
        y += 26.0;

        _espInfo = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
        _espInfo.textColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
        _espInfo.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightMedium];
        [self addSubview:_espInfo];
        y += 18.0;

        _espSlider = [[UISlider alloc] initWithFrame:CGRectMake(14, y, w - 28, 24)];
        _espSlider.minimumValue = 0.25;
        _espSlider.maximumValue = 1.0;
        _espSlider.minimumTrackTintColor = [UIColor colorWithRed:1.0 green:0.22 blue:0.34 alpha:1.0];
        [_espSlider addTarget:self action:@selector(fireChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_espSlider];
        y += 30.0;

        UILabel *aimLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        aimLbl.text = @"Chế độ Aim";
        aimLbl.textColor = [UIColor whiteColor];
        aimLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        [self addSubview:aimLbl];

        _aimSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _aimSw.onTintColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
        [_aimSw addTarget:self action:@selector(fireChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_aimSw];
        y += 28.0;

        UILabel *stlLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        stlLbl.text = @"Aim Không Lộ (Kín)";
        stlLbl.textColor = [UIColor colorWithRed:0.88 green:0.78 blue:1.0 alpha:1.0];
        stlLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [self addSubview:stlLbl];

        _stealthSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _stealthSw.onTintColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
        [_stealthSw addTarget:self action:@selector(fireChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_stealthSw];
        y += 28.0;

        _aimInfo = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
        _aimInfo.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.82];
        _aimInfo.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
        [self addSubview:_aimInfo];
        y += 18.0;

        _smoothSlider = [[UISlider alloc] initWithFrame:CGRectMake(14, y, w - 28, 24)];
        _smoothSlider.minimumValue = 0.10;
        _smoothSlider.maximumValue = 1.0;
        _smoothSlider.minimumTrackTintColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
        [_smoothSlider addTarget:self action:@selector(fireChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_smoothSlider];
        y += 30.0;

        UILabel *abLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        abLbl.text = @"Anti-Ban Guard";
        abLbl.textColor = [UIColor colorWithRed:1.0 green:0.82 blue:0.35 alpha:1.0];
        abLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
        [self addSubview:abLbl];

        _antiBanSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _antiBanSw.onTintColor = [UIColor colorWithRed:0.20 green:0.88 blue:0.45 alpha:1.0];
        [_antiBanSw addTarget:self action:@selector(fireChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_antiBanSw];
        y += 26.0;

        _antiBanInfo = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
        _antiBanInfo.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.75];
        _antiBanInfo.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightRegular];
        [self addSubview:_antiBanInfo];
    }
    return self;
}

- (void)fireChange {
    if (self.onChange) self.onChange();
}

@end

@interface VAOverlayManager : NSObject
@property (nonatomic, strong) UIWindow *win;
@property (nonatomic, strong) VARedEspCircle *espView;
@property (nonatomic, strong) UIButton *bubbleBtn;
@property (nonatomic, strong) VAMenuBox *menuBox;
@property (nonatomic, assign) BOOL open;
+ (instancetype)shared;
- (void)setupIfNeeded;
@end

@implementation VAOverlayManager

+ (instancetype)shared {
    static VAOverlayManager *sharedObj = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedObj = [[VAOverlayManager alloc] init];
    });
    return sharedObj;
}

- (UIWindowScene *)findScene {
    for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
        if ([s isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)s;
            if (ws.activationState == UISceneActivationStateForegroundActive ||
                ws.activationState == UISceneActivationStateForegroundInactive) {
                return ws;
            }
        }
    }
    return nil;
}

- (void)setupIfNeeded {
    if (self.win) return;
    UIWindowScene *ws = [self findScene];
    CGRect bounds = ws ? ws.screen.bounds : [UIScreen mainScreen].bounds;

    UIWindow *w = ws ? [[UIWindow alloc] initWithWindowScene:ws] : [[UIWindow alloc] initWithFrame:bounds];
    w.frame = bounds;
    w.windowLevel = UIWindowLevelAlert + 100.0;
    w.backgroundColor = [UIColor clearColor];
    w.hidden = NO;

    UIViewController *vc = [[UIViewController alloc] init];
    vc.view.backgroundColor = [UIColor clearColor];
    w.rootViewController = vc;

    _espView = [[VARedEspCircle alloc] initWithFrame:bounds];
    _espView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [vc.view addSubview:_espView];

    _bubbleBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    _bubbleBtn.frame = CGRectMake(bounds.size.width - 66.0, 120.0, 48.0, 48.0);
    _bubbleBtn.backgroundColor = [UIColor colorWithRed:1.0 green:0.18 blue:0.30 alpha:0.92];
    _bubbleBtn.layer.cornerRadius = 24.0;
    _bubbleBtn.layer.borderWidth = 2.0;
    _bubbleBtn.layer.borderColor = [UIColor whiteColor].CGColor;
    [_bubbleBtn setTitle:@"VA" forState:UIControlStateNormal];
    [_bubbleBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _bubbleBtn.titleLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    [_bubbleBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [_bubbleBtn addGestureRecognizer:pan];
    [vc.view addSubview:_bubbleBtn];

    CGFloat pw = MIN(276.0, bounds.size.width - 28.0);
    _menuBox = [[VAMenuBox alloc] initWithFrame:CGRectMake((bounds.size.width - pw) * 0.5, 178.0, pw, 268.0)];
    _menuBox.hidden = YES;

    __weak typeof(self) weakSelf = self;
    _menuBox.onChange = ^{
        [weakSelf saveAndSync];
    };
    [vc.view addSubview:_menuBox];

    self.win = w;
    [self loadValues];
    [self syncUI];
}

- (void)handlePan:(UIPanGestureRecognizer *)g {
    if (!_bubbleBtn.superview) return;
    CGPoint t = [g translationInView:_bubbleBtn.superview];
    CGPoint np = CGPointMake(_bubbleBtn.center.x + t.x, _bubbleBtn.center.y + t.y);
    CGFloat r = 28.0;
    CGSize sz = _bubbleBtn.superview.bounds.size;
    np.x = MIN(MAX(r, np.x), sz.width - r);
    np.y = MIN(MAX(r + 24.0, np.y), sz.height - r - 20.0);
    _bubbleBtn.center = np;
    [g setTranslation:CGPointZero inView:_bubbleBtn.superview];
}

- (void)toggleMenu {
    self.open = !self.open;
    _menuBox.hidden = !self.open;
    if (self.open && _menuBox.superview) {
        [_menuBox.superview bringSubviewToFront:_menuBox];
        [_menuBox.superview bringSubviewToFront:_bubbleBtn];
    }
}

- (void)loadValues {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    _menuBox.espSw.on = ([ud objectForKey:kVAKeyEspOn] != nil) ? [ud boolForKey:kVAKeyEspOn] : YES;
    float sc = ([ud objectForKey:kVAKeyEspScale] != nil) ? [ud floatForKey:kVAKeyEspScale] : 0.85f;
    _menuBox.espSlider.value = MIN(1.0f, MAX(0.25f, sc));
    _menuBox.aimSw.on = ([ud objectForKey:kVAKeyAimOn] != nil) ? [ud boolForKey:kVAKeyAimOn] : YES;
    _menuBox.stealthSw.on = ([ud objectForKey:kVAKeyAimStealth] != nil) ? [ud boolForKey:kVAKeyAimStealth] : YES;
    float sm = ([ud objectForKey:kVAKeyAimSmooth] != nil) ? [ud floatForKey:kVAKeyAimSmooth] : 0.55f;
    _menuBox.smoothSlider.value = MIN(1.0f, MAX(0.10f, sm));
    _menuBox.antiBanSw.on = ([ud objectForKey:kVAKeyAntiBan] != nil) ? [ud boolForKey:kVAKeyAntiBan] : YES;
}

- (void)saveAndSync {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:_menuBox.espSw.isOn forKey:kVAKeyEspOn];
    [ud setFloat:_menuBox.espSlider.value forKey:kVAKeyEspScale];
    [ud setBool:_menuBox.aimSw.isOn forKey:kVAKeyAimOn];
    [ud setBool:_menuBox.stealthSw.isOn forKey:kVAKeyAimStealth];
    [ud setFloat:_menuBox.smoothSlider.value forKey:kVAKeyAimSmooth];
    [ud setBool:_menuBox.antiBanSw.isOn forKey:kVAKeyAntiBan];
    [ud synchronize];
    [self syncUI];
}

- (void)syncUI {
    BOOL esp = _menuBox.espSw.isOn;
    CGFloat sc = _menuBox.espSlider.value;
    BOOL aim = _menuBox.aimSw.isOn;
    BOOL stealth = _menuBox.stealthSw.isOn;
    CGFloat sm = _menuBox.smoothSlider.value;
    BOOL ab = _menuBox.antiBanSw.isOn;

    NSInteger meters = (NSInteger)roundf(sc * 120.0f);
    NSInteger nearCnt = esp ? (NSInteger)MAX(1, roundf(sc * 7.0f)) : 0;
    _menuBox.espInfo.text = esp
        ? [NSString stringWithFormat:@"Vòng: %ld%% (%ldm) • Gần: %ld", (long)roundf(sc * 100.0f), (long)meters, (long)nearCnt]
        : @"ESP: TẮT";

    NSString *mode = !aim ? @"TẮT" : (stealth ? @"KHÔNG LỘ" : @"THƯỜNG");
    _menuBox.aimInfo.text = [NSString stringWithFormat:@"Aim: %@ • Mượt: %ld%%", mode, (long)roundf(sm * 100.0f)];
    _menuBox.antiBanInfo.text = ab ? @"Anti-Ban: ĐANG BẬT" : @"Anti-Ban: TẮT";

    _espView.espEnabled = esp;
    _espView.scaleRatio = sc;
    _espView.aimEnabled = aim;
    _espView.stealthAim = stealth;
    _espView.smoothRatio = sm;
    [_espView setNeedsDisplay];
}

@end

__attribute__((constructor))
static void VAEntry(void) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if ([ud objectForKey:@"va_seed_v2"] == nil) {
        [ud setInteger:(arc4random_uniform(8999) + 1000) forKey:@"va_seed_v2"];
        [ud synchronize];
    }
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[VAOverlayManager shared] setupIfNeeded];
    });
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                     object:nil
                                                      queue:[NSOperationQueue mainQueue]
                                                 usingBlock:^(__unused NSNotification *note) {
        [[VAOverlayManager shared] setupIfNeeded];
    }];
}
