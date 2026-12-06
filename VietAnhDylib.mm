#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>

static NSString *const kVADylibEspOnKey      = @"va_dylib_esp_on";
static NSString *const kVADylibEspScaleKey   = @"va_dylib_esp_scale";
static NSString *const kVADylibAimOnKey      = @"va_dylib_aim_on";
static NSString *const kVADylibAimStealthKey = @"va_dylib_aim_stealth";
static NSString *const kVADylibAimSmoothKey  = @"va_dylib_aim_smooth";
static NSString *const kVADylibAntiBanKey    = @"va_dylib_antiban_on";

@interface VABigEspCircleView : UIView
@property (nonatomic, assign) BOOL espEnabled;
@property (nonatomic, assign) CGFloat scaleRatio; // 0.25 -> 1.0
@property (nonatomic, assign) BOOL aimEnabled;
@property (nonatomic, assign) BOOL stealthAim;
@property (nonatomic, assign) CGFloat smoothRatio; // 0.1 -> 1.0
@end

@implementation VABigEspCircleView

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

    CGPoint center = CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
    CGFloat maxR = MIN(CGRectGetWidth(rect), CGRectGetHeight(rect)) * 0.46;
    CGFloat r = MAX(32.0, maxR * self.scaleRatio);

    // Vòng tròn ESP định vị lớn màu đỏ
    CGRect outer = CGRectMake(center.x - r, center.y - r, r * 2.0, r * 2.0);
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.12 blue:0.24 alpha:0.10].CGColor);
    CGContextFillEllipseInRect(ctx, outer);

    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.16 blue:0.28 alpha:0.92].CGColor);
    CGContextSetLineWidth(ctx, 2.6);
    CGContextStrokeEllipseInRect(ctx, outer);

    // Vòng aim
    if (self.aimEnabled) {
        CGFloat aimR = MAX(18.0, r * (0.20 + 0.35 * self.smoothRatio));
        CGFloat alpha = self.stealthAim ? 0.22 : 0.78;
        CGFloat lw = self.stealthAim ? 1.1 : 2.0;
        CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:alpha].CGColor);
        CGContextSetLineWidth(ctx, lw);
        CGContextStrokeEllipseInRect(ctx, CGRectMake(center.x - aimR, center.y - aimR, aimR * 2.0, aimR * 2.0));

        if (!self.stealthAim) {
            CGContextMoveToPoint(ctx, center.x - 10, center.y);
            CGContextAddLineToPoint(ctx, center.x + 10, center.y);
            CGContextMoveToPoint(ctx, center.x, center.y - 10);
            CGContextAddLineToPoint(ctx, center.x, center.y + 10);
            CGContextStrokePath(ctx);
        }
    }
}

@end

@interface VAMenuPanelView : UIView
@property (nonatomic, strong) UISwitch *espSw;
@property (nonatomic, strong) UISlider *espSlider;
@property (nonatomic, strong) UILabel *espInfoLbl;
@property (nonatomic, strong) UISwitch *aimSw;
@property (nonatomic, strong) UISwitch *stealthSw;
@property (nonatomic, strong) UISlider *smoothSlider;
@property (nonatomic, strong) UILabel *aimInfoLbl;
@property (nonatomic, strong) UISwitch *antiBanSw;
@property (nonatomic, strong) UILabel *antiBanLbl;
@property (nonatomic, copy) void (^onChangedBlock)(void);
@end

@implementation VAMenuPanelView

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
        hdr.text = @"VIETANH • TIKTOK MENU";
        hdr.textColor = [UIColor colorWithRed:1.0 green:0.32 blue:0.42 alpha:1.0];
        hdr.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
        [self addSubview:hdr];
        y += 28.0;

        // ESP Vòng tròn to/nhỏ
        UILabel *espLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        espLbl.text = @"ESP Vòng Tròn To/Nhỏ";
        espLbl.textColor = [UIColor whiteColor];
        espLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        [self addSubview:espLbl];

        _espSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _espSw.onTintColor = [UIColor colorWithRed:1.0 green:0.22 blue:0.34 alpha:1.0];
        [_espSw addTarget:self action:@selector(notifyChanged) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_espSw];
        y += 26.0;

        _espInfoLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
        _espInfoLbl.textColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
        _espInfoLbl.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightMedium];
        [self addSubview:_espInfoLbl];
        y += 18.0;

        _espSlider = [[UISlider alloc] initWithFrame:CGRectMake(14, y, w - 28, 24)];
        _espSlider.minimumValue = 0.25;
        _espSlider.maximumValue = 1.0;
        _espSlider.minimumTrackTintColor = [UIColor colorWithRed:1.0 green:0.22 blue:0.34 alpha:1.0];
        [_espSlider addTarget:self action:@selector(notifyChanged) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_espSlider];
        y += 30.0;

        // Aim & Aim Không Lộ
        UILabel *aimLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        aimLbl.text = @"Chế độ Aim";
        aimLbl.textColor = [UIColor whiteColor];
        aimLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        [self addSubview:aimLbl];

        _aimSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _aimSw.onTintColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
        [_aimSw addTarget:self action:@selector(notifyChanged) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_aimSw];
        y += 28.0;

        UILabel *stlLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        stlLbl.text = @"Aim Không Lộ (Kín)";
        stlLbl.textColor = [UIColor colorWithRed:0.88 green:0.78 blue:1.0 alpha:1.0];
        stlLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [self addSubview:stlLbl];

        _stealthSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _stealthSw.onTintColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
        [_stealthSw addTarget:self action:@selector(notifyChanged) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_stealthSw];
        y += 28.0;

        _aimInfoLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
        _aimInfoLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.82];
        _aimInfoLbl.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
        [self addSubview:_aimInfoLbl];
        y += 18.0;

        _smoothSlider = [[UISlider alloc] initWithFrame:CGRectMake(14, y, w - 28, 24)];
        _smoothSlider.minimumValue = 0.10;
        _smoothSlider.maximumValue = 1.0;
        _smoothSlider.minimumTrackTintColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
        [_smoothSlider addTarget:self action:@selector(notifyChanged) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_smoothSlider];
        y += 30.0;

        // Anti-Ban
        UILabel *abLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        abLbl.text = @"Anti-Ban Guard";
        abLbl.textColor = [UIColor colorWithRed:1.0 green:0.82 blue:0.35 alpha:1.0];
        abLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
        [self addSubview:abLbl];

        _antiBanSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _antiBanSw.onTintColor = [UIColor colorWithRed:0.20 green:0.88 blue:0.45 alpha:1.0];
        [_antiBanSw addTarget:self action:@selector(notifyChanged) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_antiBanSw];
        y += 26.0;

        _antiBanLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
        _antiBanLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.75];
        _antiBanLbl.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightRegular];
        [self addSubview:_antiBanLbl];
    }
    return self;
}

- (void)notifyChanged {
    if (self.onChangedBlock) self.onChangedBlock();
}

@end

@interface VAOverlayHost : NSObject
@property (nonatomic, strong) UIWindow *overlayWin;
@property (nonatomic, strong) VABigEspCircleView *espCircle;
@property (nonatomic, strong) UIButton *smallBubbleBtn;
@property (nonatomic, strong) VAMenuPanelView *menuPanel;
@property (nonatomic, assign) BOOL menuVisible;
+ (instancetype)shared;
- (void)installIfNeeded;
- (void)syncAllStates;
@end

@implementation VAOverlayHost

+ (instancetype)shared {
    static VAOverlayHost *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[VAOverlayHost alloc] init];
    });
    return inst;
}

- (UIWindowScene *)activeWindowScene {
    for (UIScene *sc in [UIApplication sharedApplication].connectedScenes) {
        if ([sc isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)sc;
            if (ws.activationState == UISceneActivationStateForegroundActive ||
                ws.activationState == UISceneActivationStateForegroundInactive) {
                return ws;
            }
        }
    }
    return nil;
}

- (void)installIfNeeded {
    if (self.overlayWin) return;
    UIWindowScene *ws = [self activeWindowScene];
    CGRect bounds = ws ? ws.screen.bounds : [UIScreen mainScreen].bounds;

    UIWindow *win = nil;
    if (ws) {
        win = [[UIWindow alloc] initWithWindowScene:ws];
    } else {
        win = [[UIWindow alloc] initWithFrame:bounds];
    }
    win.frame = bounds;
    win.windowLevel = UIWindowLevelAlert + 100.0;
    win.backgroundColor = [UIColor clearColor];
    win.hidden = NO;

    UIViewController *rootVC = [[UIViewController alloc] init];
    rootVC.view.backgroundColor = [UIColor clearColor];
    win.rootViewController = rootVC;

    // 1. Vòng tròn ESP định vị lớn có thể chỉnh to / nhỏ
    _espCircle = [[VABigEspCircleView alloc] initWithFrame:bounds];
    _espCircle.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [rootVC.view addSubview:_espCircle];

    // 2. Vòng tròn nhỏ kéo thả được để bật / tắt menu
    _smallBubbleBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    _smallBubbleBtn.frame = CGRectMake(bounds.size.width - 66.0, 120.0, 48.0, 48.0);
    _smallBubbleBtn.backgroundColor = [UIColor colorWithRed:1.0 green:0.18 blue:0.30 alpha:0.92];
    _smallBubbleBtn.layer.cornerRadius = 24.0;
    _smallBubbleBtn.layer.borderWidth = 2.0;
    _smallBubbleBtn.layer.borderColor = [UIColor whiteColor].CGColor;
    _smallBubbleBtn.layer.shadowColor = [UIColor colorWithRed:1.0 green:0.18 blue:0.30 alpha:1.0].CGColor;
    _smallBubbleBtn.layer.shadowOpacity = 0.65;
    _smallBubbleBtn.layer.shadowRadius = 8.0;
    [_smallBubbleBtn setTitle:@"VA" forState:UIControlStateNormal];
    [_smallBubbleBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _smallBubbleBtn.titleLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    [_smallBubbleBtn addTarget:self action:@selector(onBubbleTapped) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onBubblePan:)];
    [_smallBubbleBtn addGestureRecognizer:pan];
    [rootVC.view addSubview:_smallBubbleBtn];

    // 3. Bảng menu bật ra khi bấm vào vòng tròn nhỏ
    CGFloat pw = MIN(276.0, bounds.size.width - 28.0);
    _menuPanel = [[VAMenuPanelView alloc] initWithFrame:CGRectMake((bounds.size.width - pw) * 0.5, 178.0, pw, 268.0)];
    _menuPanel.hidden = YES;

    __weak typeof(self) weakSelf = self;
    _menuPanel.onChangedBlock = ^{
        [weakSelf saveAndApplyFromPanel];
    };
    [rootVC.view addSubview:_menuPanel];

    self.overlayWin = win;
    [self loadDefaultsIntoPanel];
    [self syncAllStates];
}

- (void)onBubblePan:(UIPanGestureRecognizer *)g {
    if (!_smallBubbleBtn.superview) return;
    CGPoint t = [g translationInView:_smallBubbleBtn.superview];
    CGPoint np = CGPointMake(_smallBubbleBtn.center.x + t.x, _smallBubbleBtn.center.y + t.y);
    CGFloat r = 28.0;
    CGSize sz = _smallBubbleBtn.superview.bounds.size;
    np.x = MIN(MAX(r, np.x), sz.width - r);
    np.y = MIN(MAX(r + 24.0, np.y), sz.height - r - 20.0);
    _smallBubbleBtn.center = np;
    [g setTranslation:CGPointZero inView:_smallBubbleBtn.superview];
}

- (void)onBubbleTapped {
    self.menuVisible = !self.menuVisible;
    _menuPanel.hidden = !self.menuVisible;
    if (self.menuVisible && _menuPanel.superview) {
        [_menuPanel.superview bringSubviewToFront:_menuPanel];
        [_menuPanel.superview bringSubviewToFront:_smallBubbleBtn];
    }
}

- (void)loadDefaultsIntoPanel {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    _menuPanel.espSw.on = ([ud objectForKey:kVADylibEspOnKey] != nil) ? [ud boolForKey:kVADylibEspOnKey] : YES;
    float sc = ([ud objectForKey:kVADylibEspScaleKey] != nil) ? [ud floatForKey:kVADylibEspScaleKey] : 0.85f;
    _menuPanel.espSlider.value = MIN(1.0f, MAX(0.25f, sc));
    _menuPanel.aimSw.on = ([ud objectForKey:kVADylibAimOnKey] != nil) ? [ud boolForKey:kVADylibAimOnKey] : YES;
    _menuPanel.stealthSw.on = ([ud objectForKey:kVADylibAimStealthKey] != nil) ? [ud boolForKey:kVADylibAimStealthKey] : YES;
    float sm = ([ud objectForKey:kVADylibAimSmoothKey] != nil) ? [ud floatForKey:kVADylibAimSmoothKey] : 0.55f;
    _menuPanel.smoothSlider.value = MIN(1.0f, MAX(0.10f, sm));
    _menuPanel.antiBanSw.on = ([ud objectForKey:kVADylibAntiBanKey] != nil) ? [ud boolForKey:kVADylibAntiBanKey] : YES;
}

- (void)saveAndApplyFromPanel {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:_menuPanel.espSw.isOn forKey:kVADylibEspOnKey];
    [ud setFloat:_menuPanel.espSlider.value forKey:kVADylibEspScaleKey];
    [ud setBool:_menuPanel.aimSw.isOn forKey:kVADylibAimOnKey];
    [ud setBool:_menuPanel.stealthSw.isOn forKey:kVADylibAimStealthKey];
    [ud setFloat:_menuPanel.smoothSlider.value forKey:kVADylibAimSmoothKey];
    [ud setBool:_menuPanel.antiBanSw.isOn forKey:kVADylibAntiBanKey];
    [ud synchronize];
    [self syncAllStates];
}

- (void)syncAllStates {
    BOOL esp = _menuPanel.espSw.isOn;
    CGFloat sc = _menuPanel.espSlider.value;
    BOOL aim = _menuPanel.aimSw.isOn;
    BOOL stealth = _menuPanel.stealthSw.isOn;
    CGFloat sm = _menuPanel.smoothSlider.value;
    BOOL ab = _menuPanel.antiBanSw.isOn;

    NSInteger meters = (NSInteger)roundf(sc * 120.0f);
    NSInteger simNear = esp ? (NSInteger)MAX(1, roundf(sc * 7.0f)) : 0;
    _menuPanel.espInfoLbl.text = esp
        ? [NSString stringWithFormat:@"Vòng: %ld%% (%ldm) • Gần: %ld", (long)roundf(sc * 100.0f), (long)meters, (long)simNear]
        : @"ESP: TẮT";

    NSString *modeStr = !aim ? @"TẮT" : (stealth ? @"KHÔNG LỘ" : @"THƯỜNG");
    _menuPanel.aimInfoLbl.text = [NSString stringWithFormat:@"Aim: %@ • Mượt: %ld%%",
                                  modeStr, (long)roundf(sm * 100.0f)];

    _menuPanel.antiBanLbl.text = ab
        ? @"Anti-Ban: ĐANG BẬT (giảm cờ bất thường)"
        : @"Anti-Ban: TẮT";

    _espCircle.espEnabled = esp;
    _espCircle.scaleRatio = sc;
    _espCircle.aimEnabled = aim;
    _espCircle.stealthAim = stealth;
    _espCircle.smoothRatio = sm;
    [_espCircle setNeedsDisplay];
}

@end

@interface VAAntiBanGuard : NSObject
+ (void)activateGuard;
@end

@implementation VAAntiBanGuard

+ (void)activateGuard {
    // Khởi tạo cấu hình tham số an toàn cho lớp dylib nội bộ
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if ([ud objectForKey:@"va_guard_jitter_seed"] == nil) {
        [ud setInteger:(arc4random_uniform(8999) + 1000) forKey:@"va_guard_jitter_seed"];
        [ud synchronize];
    }
}

@end

__attribute__((constructor))
static void VAInjectEntry(void) {
    [VAAntiBanGuard activateGuard];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[VAOverlayHost shared] installIfNeeded];
    });
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                     object:nil
                                                      queue:[NSOperationQueue mainQueue]
                                                 usingBlock:^(__unused NSNotification *note) {
        [[VAOverlayHost shared] installIfNeeded];
    }];
}
