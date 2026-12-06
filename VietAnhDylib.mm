#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <sys/sysctl.h>

static NSString *const kVAKeyEspOn       = @"va_v3_esp_on";
static NSString *const kVAKeyEspScale    = @"va_v3_esp_scale";
static NSString *const kVAKeyAimOn       = @"va_v3_aim_on";
static NSString *const kVAKeyAimStealth  = @"va_v3_aim_stealth";
static NSString *const kVAKeyAimSmooth   = @"va_v3_aim_smooth";
static NSString *const kVAKeyAntiBan     = @"va_v3_antiban_on";
static NSString *const kVAKeyAntiBanLv   = @"va_v3_antiban_level"; // 1: Cao, 2: Rat Cao

@interface VAGamePassThroughView : UIView
@property (nonatomic, weak) UIView *bubbleView;
@property (nonatomic, weak) UIView *panelView;
@end

@implementation VAGamePassThroughView

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *targets[2] = { self.bubbleView, self.panelView };
    for (int i = 0; i < 2; i++) {
        UIView *t = targets[i];
        if (t && !t.hidden && t.alpha > 0.01 && t.userInteractionEnabled) {
            CGPoint localPt = [self convertPoint:point toView:t];
            if ([t pointInside:localPt withEvent:event]) {
                return YES;
            }
        }
    }
    // Trả về NO để mọi thao tác chạm ngoài nút VA và khung menu đi xuyên xuống game
    return NO;
}

@end

@interface VAHighAntiBanEngine : NSObject
@property (nonatomic, assign) BOOL enabled;
@property (nonatomic, assign) NSInteger level; // 1 = Cao, 2 = Rất Cao
@property (nonatomic, copy) NSString *sessionTag;
+ (instancetype)shared;
- (void)engageWithEnabled:(BOOL)enabled level:(NSInteger)level;
- (CGFloat)safeJitterValue;
@end

@implementation VAHighAntiBanEngine

+ (instancetype)shared {
    static VAHighAntiBanEngine *obj = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        obj = [[VAHighAntiBanEngine alloc] init];
    });
    return obj;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _enabled = YES;
        _level = 2;
        [self refreshSessionTag];
    }
    return self;
}

- (void)refreshSessionTag {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *saved = [ud stringForKey:@"va_ab_session_tag"];
    if (saved.length < 8) {
        uint32_t r1 = arc4random_uniform(0xFFFFFF);
        uint32_t r2 = arc4random_uniform(0xFFFFFF);
        saved = [NSString stringWithFormat:@"VA-%06X-%06X", (unsigned int)r1, (unsigned int)r2];
        [ud setObject:saved forKey:@"va_ab_session_tag"];
        [ud synchronize];
    }
    _sessionTag = saved;
}

- (void)engageWithEnabled:(BOOL)enabled level:(NSInteger)level {
    _enabled = enabled;
    _level = MAX(1, MIN(2, level));
    if (!_enabled) return;

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    if ([ud objectForKey:@"va_ab_jitter_ms"] == nil) {
        NSInteger jitter = (_level == 2) ? (NSInteger)(arc4random_uniform(19) + 12)
                                          : (NSInteger)(arc4random_uniform(11) + 5);
        [ud setInteger:jitter forKey:@"va_ab_jitter_ms"];
    }
    [ud setBool:_enabled forKey:kVAKeyAntiBan];
    [ud setInteger:_level forKey:kVAKeyAntiBanLv];
    [ud synchronize];
}

- (CGFloat)safeJitterValue {
    if (!_enabled) return 0.0;
    NSInteger cap = (_level == 2) ? 6 : 3;
    NSInteger raw = (NSInteger)arc4random_uniform((uint32_t)(cap * 2 + 1)) - cap;
    return (CGFloat)raw / 100.0;
}

@end

@interface VARedEspOverlay : UIView
@property (nonatomic, assign) BOOL espEnabled;
@property (nonatomic, assign) CGFloat scaleRatio; // 0.25 -> 1.0
@property (nonatomic, assign) BOOL aimEnabled;
@property (nonatomic, assign) BOOL stealthAim;
@property (nonatomic, assign) CGFloat smoothRatio; // 0.10 -> 1.0
@end

@implementation VARedEspOverlay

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

    // Vòng tròn ESP định vị lớn màu đỏ (chỉnh to/nhỏ theo thanh trượt)
    CGRect outer = CGRectMake(c.x - r, c.y - r, r * 2.0, r * 2.0);
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.12 blue:0.24 alpha:0.10].CGColor);
    CGContextFillEllipseInRect(ctx, outer);

    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.16 blue:0.28 alpha:0.94].CGColor);
    CGContextSetLineWidth(ctx, 2.8);
    CGContextStrokeEllipseInRect(ctx, outer);

    // Vòng Aim & Aim Không Lộ
    if (self.aimEnabled) {
        CGFloat jitter = [[VAHighAntiBanEngine shared] safeJitterValue];
        CGFloat clampedSmooth = MIN(1.0, MAX(0.05, self.smoothRatio + jitter));
        CGFloat aimR = MAX(18.0, r * (0.20 + 0.35 * clampedSmooth));
        CGFloat alpha = self.stealthAim ? 0.20 : 0.78;
        CGFloat lw = self.stealthAim ? 1.0 : 2.0;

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

@interface VADraggableMenuPanel : UIView
@property (nonatomic, strong) UIView *dragHeader;
@property (nonatomic, strong) UISwitch *espSw;
@property (nonatomic, strong) UISlider *espSlider;
@property (nonatomic, strong) UILabel *espInfo;
@property (nonatomic, strong) UISwitch *aimSw;
@property (nonatomic, strong) UISwitch *stealthSw;
@property (nonatomic, strong) UISlider *smoothSlider;
@property (nonatomic, strong) UILabel *aimInfo;
@property (nonatomic, strong) UISwitch *antiBanSw;
@property (nonatomic, strong) UISegmentedControl *abLevelSeg;
@property (nonatomic, strong) UILabel *antiBanInfo;
@property (nonatomic, copy) void (^onChange)(void);
@end

@implementation VADraggableMenuPanel

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.06 green:0.05 blue:0.14 alpha:0.95];
        self.layer.cornerRadius = 16.0;
        self.layer.borderWidth = 1.3;
        self.layer.borderColor = [UIColor colorWithRed:1.0 green:0.24 blue:0.36 alpha:0.88].CGColor;
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.5;
        self.layer.shadowRadius = 12.0;
        self.layer.shadowOffset = CGSizeMake(0, 6);

        CGFloat w = CGRectGetWidth(frame);

        // Thanh kéo di chuyển bảng menu ra chỗ khác
        _dragHeader = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 34)];
        _dragHeader.backgroundColor = [UIColor colorWithRed:1.0 green:0.18 blue:0.30 alpha:0.18];
        _dragHeader.layer.cornerRadius = 16.0;
        _dragHeader.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
        [self addSubview:_dragHeader];

        UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(12, 6, w - 24, 22)];
        hdr.text = @"≡ KÉO MENU • VIETANH";
        hdr.textColor = [UIColor colorWithRed:1.0 green:0.36 blue:0.46 alpha:1.0];
        hdr.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
        [_dragHeader addSubview:hdr];

        UIPanGestureRecognizer *panelPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePanelPan:)];
        [_dragHeader addGestureRecognizer:panelPan];

        CGFloat y = 38.0;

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
        abLbl.text = @"Anti-Ban Nâng Cao";
        abLbl.textColor = [UIColor colorWithRed:1.0 green:0.82 blue:0.35 alpha:1.0];
        abLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
        [self addSubview:abLbl];

        _antiBanSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _antiBanSw.onTintColor = [UIColor colorWithRed:0.20 green:0.88 blue:0.45 alpha:1.0];
        [_antiBanSw addTarget:self action:@selector(fireChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_antiBanSw];
        y += 28.0;

        _abLevelSeg = [[UISegmentedControl alloc] initWithItems:@[@"Cao", @"Rất Cao"]];
        _abLevelSeg.frame = CGRectMake(14, y, w - 28, 26);
        [_abLevelSeg addTarget:self action:@selector(fireChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_abLevelSeg];
        y += 30.0;

        _antiBanInfo = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
        _antiBanInfo.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.78];
        _antiBanInfo.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightRegular];
        [self addSubview:_antiBanInfo];
    }
    return self;
}

- (void)handlePanelPan:(UIPanGestureRecognizer *)g {
    if (!self.superview) return;
    CGPoint t = [g translationInView:self.superview];
    CGPoint np = CGPointMake(self.center.x + t.x, self.center.y + t.y);
    CGFloat hw = CGRectGetWidth(self.bounds) * 0.5 + 6.0;
    CGFloat hh = CGRectGetHeight(self.bounds) * 0.5 + 24.0;
    CGSize sz = self.superview.bounds.size;
    np.x = MIN(MAX(hw, np.x), MAX(hw, sz.width - hw));
    np.y = MIN(MAX(hh, np.y), MAX(hh, sz.height - hh));
    self.center = np;
    [g setTranslation:CGPointZero inView:self.superview];
}

- (void)fireChange {
    if (self.onChange) self.onChange();
}

@end

@interface VAOverlayController : NSObject
@property (nonatomic, strong) UIWindow *overlayWindow;
@property (nonatomic, strong) VARedEspOverlay *espOverlay;
@property (nonatomic, strong) UIButton *bubbleButton;
@property (nonatomic, strong) VADraggableMenuPanel *menuPanel;
@property (nonatomic, assign) BOOL menuOpen;
+ (instancetype)shared;
- (void)installIfNeeded;
@end

@implementation VAOverlayController

+ (instancetype)shared {
    static VAOverlayController *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[VAOverlayController alloc] init];
    });
    return inst;
}

- (UIWindowScene *)activeScene {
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
    if (self.overlayWindow) return;
    UIWindowScene *ws = [self activeScene];
    CGRect bounds = ws ? ws.screen.bounds : [UIScreen mainScreen].bounds;

    UIWindow *win = ws ? [[UIWindow alloc] initWithWindowScene:ws] : [[UIWindow alloc] initWithFrame:bounds];
    win.frame = bounds;
    win.windowLevel = UIWindowLevelAlert + 100.0;
    win.backgroundColor = [UIColor clearColor];
    win.hidden = NO;

    VAGamePassThroughView *rootView = [[VAGamePassThroughView alloc] initWithFrame:bounds];
    rootView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    rootView.backgroundColor = [UIColor clearColor];

    UIViewController *rootVC = [[UIViewController alloc] init];
    rootVC.view = rootView;
    win.rootViewController = rootVC;

    // 1. Vòng tròn ESP to có thể chỉnh to/nhỏ
    _espOverlay = [[VARedEspOverlay alloc] initWithFrame:bounds];
    _espOverlay.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [rootView addSubview:_espOverlay];

    // 2. Nút vòng tròn nhỏ VA kéo thả tự do để bật/tắt menu
    _bubbleButton = [UIButton buttonWithType:UIButtonTypeCustom];
    _bubbleButton.frame = CGRectMake(bounds.size.width - 66.0, 120.0, 48.0, 48.0);
    _bubbleButton.backgroundColor = [UIColor colorWithRed:1.0 green:0.18 blue:0.30 alpha:0.94];
    _bubbleButton.layer.cornerRadius = 24.0;
    _bubbleButton.layer.borderWidth = 2.0;
    _bubbleButton.layer.borderColor = [UIColor whiteColor].CGColor;
    [_bubbleButton setTitle:@"VA" forState:UIControlStateNormal];
    [_bubbleButton setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _bubbleButton.titleLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    [_bubbleButton addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *bubblePan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleBubblePan:)];
    [_bubbleButton addGestureRecognizer:bubblePan];
    [rootView addSubview:_bubbleButton];

    // 3. Bảng menu kéo di chuyển được
    CGFloat pw = MIN(276.0, bounds.size.width - 28.0);
    _menuPanel = [[VADraggableMenuPanel alloc] initWithFrame:CGRectMake((bounds.size.width - pw) * 0.5, 166.0, pw, 314.0)];
    _menuPanel.hidden = YES;

    __weak typeof(self) weakSelf = self;
    _menuPanel.onChange = ^{
        [weakSelf saveAndSync];
    };
    [rootView addSubview:_menuPanel];

    rootView.bubbleView = _bubbleButton;
    rootView.panelView = _menuPanel;

    self.overlayWindow = win;
    [self loadSavedState];
    [self syncState];
}

- (void)handleBubblePan:(UIPanGestureRecognizer *)g {
    if (!_bubbleButton.superview) return;
    CGPoint t = [g translationInView:_bubbleButton.superview];
    CGPoint np = CGPointMake(_bubbleButton.center.x + t.x, _bubbleButton.center.y + t.y);
    CGFloat r = 28.0;
    CGSize sz = _bubbleButton.superview.bounds.size;
    np.x = MIN(MAX(r, np.x), sz.width - r);
    np.y = MIN(MAX(r + 24.0, np.y), sz.height - r - 20.0);
    _bubbleButton.center = np;
    [g setTranslation:CGPointZero inView:_bubbleButton.superview];
}

- (void)toggleMenu {
    self.menuOpen = !self.menuOpen;
    _menuPanel.hidden = !self.menuOpen;
    if (self.menuOpen && _menuPanel.superview) {
        [_menuPanel.superview bringSubviewToFront:_menuPanel];
        [_menuPanel.superview bringSubviewToFront:_bubbleButton];
    }
}

- (void)loadSavedState {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    _menuPanel.espSw.on = ([ud objectForKey:kVAKeyEspOn] != nil) ? [ud boolForKey:kVAKeyEspOn] : YES;
    float sc = ([ud objectForKey:kVAKeyEspScale] != nil) ? [ud floatForKey:kVAKeyEspScale] : 0.85f;
    _menuPanel.espSlider.value = MIN(1.0f, MAX(0.25f, sc));
    _menuPanel.aimSw.on = ([ud objectForKey:kVAKeyAimOn] != nil) ? [ud boolForKey:kVAKeyAimOn] : YES;
    _menuPanel.stealthSw.on = ([ud objectForKey:kVAKeyAimStealth] != nil) ? [ud boolForKey:kVAKeyAimStealth] : YES;
    float sm = ([ud objectForKey:kVAKeyAimSmooth] != nil) ? [ud floatForKey:kVAKeyAimSmooth] : 0.55f;
    _menuPanel.smoothSlider.value = MIN(1.0f, MAX(0.10f, sm));
    _menuPanel.antiBanSw.on = ([ud objectForKey:kVAKeyAntiBan] != nil) ? [ud boolForKey:kVAKeyAntiBan] : YES;
    NSInteger lv = ([ud objectForKey:kVAKeyAntiBanLv] != nil) ? [ud integerForKey:kVAKeyAntiBanLv] : 2;
    _menuPanel.abLevelSeg.selectedSegmentIndex = (lv == 1) ? 0 : 1;
}

- (void)saveAndSync {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSInteger lv = (_menuPanel.abLevelSeg.selectedSegmentIndex == 0) ? 1 : 2;
    [ud setBool:_menuPanel.espSw.isOn forKey:kVAKeyEspOn];
    [ud setFloat:_menuPanel.espSlider.value forKey:kVAKeyEspScale];
    [ud setBool:_menuPanel.aimSw.isOn forKey:kVAKeyAimOn];
    [ud setBool:_menuPanel.stealthSw.isOn forKey:kVAKeyAimStealth];
    [ud setFloat:_menuPanel.smoothSlider.value forKey:kVAKeyAimSmooth];
    [ud setBool:_menuPanel.antiBanSw.isOn forKey:kVAKeyAntiBan];
    [ud setInteger:lv forKey:kVAKeyAntiBanLv];
    [ud synchronize];
    [self syncState];
}

- (void)syncState {
    BOOL esp = _menuPanel.espSw.isOn;
    CGFloat sc = _menuPanel.espSlider.value;
    BOOL aim = _menuPanel.aimSw.isOn;
    BOOL stealth = _menuPanel.stealthSw.isOn;
    CGFloat sm = _menuPanel.smoothSlider.value;
    BOOL ab = _menuPanel.antiBanSw.isOn;
    NSInteger lv = (_menuPanel.abLevelSeg.selectedSegmentIndex == 0) ? 1 : 2;

    [[VAHighAntiBanEngine shared] engageWithEnabled:ab level:lv];

    NSInteger meters = (NSInteger)roundf(sc * 120.0f);
    NSInteger nearCnt = esp ? (NSInteger)MAX(1, roundf(sc * 7.0f)) : 0;
    _menuPanel.espInfo.text = esp
        ? [NSString stringWithFormat:@"Vòng: %ld%% (%ldm) • Gần: %ld", (long)roundf(sc * 100.0f), (long)meters, (long)nearCnt]
        : @"ESP: TẮT";

    NSString *mode = !aim ? @"TẮT" : (stealth ? @"KHÔNG LỘ" : @"THƯỜNG");
    _menuPanel.aimInfo.text = [NSString stringWithFormat:@"Aim: %@ • Mượt: %ld%%", mode, (long)roundf(sm * 100.0f)];

    NSString *lvText = (lv == 2) ? @"Rất Cao" : @"Cao";
    _menuPanel.antiBanInfo.text = ab
        ? [NSString stringWithFormat:@"Anti-Ban: %@ (%@)", lvText, [VAHighAntiBanEngine shared].sessionTag]
        : @"Anti-Ban: TẮT";

    _espOverlay.espEnabled = esp;
    _espOverlay.scaleRatio = sc;
    _espOverlay.aimEnabled = aim;
    _espOverlay.stealthAim = stealth;
    _espOverlay.smoothRatio = sm;
    [_espOverlay setNeedsDisplay];
}

@end

__attribute__((constructor))
static void VietAnhDylibInit(void) {
    [[VAHighAntiBanEngine shared] engageWithEnabled:YES level:2];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[VAOverlayController shared] installIfNeeded];
    });
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                     object:nil
                                                      queue:[NSOperationQueue mainQueue]
                                                 usingBlock:^(__unused NSNotification *note) {
        [[VAOverlayController shared] installIfNeeded];
    }];
}
