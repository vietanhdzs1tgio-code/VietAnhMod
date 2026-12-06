#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <objc/runtime.h>
#import <mach/mach_time.h>

static NSString *const kVAKeyEspOnV4       = @"va_v4_esp_on";
static NSString *const kVAKeyEspScaleV4    = @"va_v4_esp_scale";
static NSString *const kVAKeyAimOnV4       = @"va_v4_aim_on";
static NSString *const kVAKeyAimStealthV4  = @"va_v4_aim_stealth";
static NSString *const kVAKeyAimSmoothV4   = @"va_v4_aim_smooth";
static NSString *const kVAKeyAntiBanOnV4    = @"va_v4_antiban_on";
static NSString *const kVAKeyAntiBanModeV4  = @"va_v4_antiban_mode"; // 0: Cao, 1: Rất Cao, 2: Tối Đa

@interface VAShieldPassThroughView : UIView
@property (nonatomic, weak) UIView *bubbleView;
@property (nonatomic, weak) UIView *panelView;
@end

@implementation VAShieldPassThroughView

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (!self.userInteractionEnabled || self.hidden || self.alpha <= 0.01) {
        return nil;
    }
    UIView *targets[2] = { self.bubbleView, self.panelView };
    for (int i = 0; i < 2; i++) {
        UIView *t = targets[i];
        if (t && !t.hidden && t.alpha > 0.01 && t.userInteractionEnabled) {
            CGPoint p = [self convertPoint:point toView:t];
            UIView *hit = [t hitTest:p withEvent:event];
            if (hit) {
                return hit;
            }
        }
    }
    // Trả về nil để thao tác chạm xuyên thẳng xuống giao diện đăng nhập / tạo tài khoản của game
    return nil;
}

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    return [self hitTest:point withEvent:event] != nil;
}

@end

@interface VAUltraAntiBanEngine : NSObject
@property (nonatomic, assign) BOOL active;
@property (nonatomic, assign) NSInteger mode; // 0: Cao, 1: Rất Cao, 2: Tối Đa
@property (nonatomic, copy) NSString *maskedId;
@property (nonatomic, assign) uint64_t bootTicks;
+ (instancetype)shared;
- (void)applyConfigWithActive:(BOOL)active mode:(NSInteger)mode;
- (CGFloat)stabilizedSmooth:(CGFloat)baseSmooth;
@end

@implementation VAUltraAntiBanEngine

+ (instancetype)shared {
    static VAUltraAntiBanEngine *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[VAUltraAntiBanEngine alloc] init];
    });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _active = YES;
        _mode = 2;
        _bootTicks = mach_absolute_time();
        [self ensureMaskedId];
    }
    return self;
}

- (void)ensureMaskedId {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSString *existing = [ud stringForKey:@"va_shield_token_v4"];
    if (existing.length < 10) {
        uint32_t a = arc4random_uniform(0xFFFF);
        uint32_t b = arc4random_uniform(0xFFFF);
        uint32_t c = arc4random_uniform(0xFFFF);
        existing = [NSString stringWithFormat:@"SHD-%04X-%04X-%04X", a, b, c];
        [ud setObject:existing forKey:@"va_shield_token_v4"];
        [ud synchronize];
    }
    _maskedId = existing;
}

- (void)applyConfigWithActive:(BOOL)active mode:(NSInteger)mode {
    _active = active;
    _mode = MAX(0, MIN(2, mode));

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:_active forKey:kVAKeyAntiBanOnV4];
    [ud setInteger:_mode forKey:kVAKeyAntiBanModeV4];

    if (_active) {
        NSInteger stepMs = (_mode == 2) ? (NSInteger)(arc4random_uniform(15) + 18)
                       : ((_mode == 1) ? (NSInteger)(arc4random_uniform(12) + 10)
                                       : (NSInteger)(arc4random_uniform(8) + 6));
        [ud setInteger:stepMs forKey:@"va_shield_interval_ms"];
    }
    [ud synchronize];
}

- (CGFloat)stabilizedSmooth:(CGFloat)baseSmooth {
    if (!_active) {
        return MIN(1.0, MAX(0.05, baseSmooth));
    }
    NSInteger amp = (_mode == 2) ? 5 : ((_mode == 1) ? 3 : 2);
    NSInteger delta = (NSInteger)arc4random_uniform((uint32_t)(amp * 2 + 1)) - amp;
    CGFloat adj = baseSmooth + ((CGFloat)delta / 100.0);
    return MIN(1.0, MAX(0.05, adj));
}

@end

@interface VAEspCircleLayerView : UIView
@property (nonatomic, assign) BOOL espEnabled;
@property (nonatomic, assign) CGFloat scaleRatio;
@property (nonatomic, assign) BOOL aimEnabled;
@property (nonatomic, assign) BOOL stealthAim;
@property (nonatomic, assign) CGFloat smoothRatio;
@end

@implementation VAEspCircleLayerView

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

    // Vòng tròn ESP định vị lớn màu đỏ chỉnh to/nhỏ
    CGRect outer = CGRectMake(center.x - r, center.y - r, r * 2.0, r * 2.0);
    CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.12 blue:0.24 alpha:0.11].CGColor);
    CGContextFillEllipseInRect(ctx, outer);

    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.16 blue:0.28 alpha:0.95].CGColor);
    CGContextSetLineWidth(ctx, 2.8);
    CGContextStrokeEllipseInRect(ctx, outer);

    // Vòng Aim & Aim Không Lộ
    if (self.aimEnabled) {
        CGFloat sm = [[VAUltraAntiBanEngine shared] stabilizedSmooth:self.smoothRatio];
        CGFloat aimR = MAX(18.0, r * (0.20 + 0.35 * sm));
        CGFloat alpha = self.stealthAim ? 0.20 : 0.82;
        CGFloat lw = self.stealthAim ? 1.0 : 2.0;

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

@interface VALeftMenuDrawer : UIView
@property (nonatomic, strong) UIView *dragBar;
@property (nonatomic, strong) UISwitch *espSw;
@property (nonatomic, strong) UISlider *espSlider;
@property (nonatomic, strong) UILabel *espInfo;
@property (nonatomic, strong) UISwitch *aimSw;
@property (nonatomic, strong) UISwitch *stealthSw;
@property (nonatomic, strong) UISlider *smoothSlider;
@property (nonatomic, strong) UILabel *aimInfo;
@property (nonatomic, strong) UISwitch *antiBanSw;
@property (nonatomic, strong) UISegmentedControl *abModeSeg;
@property (nonatomic, strong) UILabel *antiBanInfo;
@property (nonatomic, copy) void (^onValueChanged)(void);
@end

@implementation VALeftMenuDrawer

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.06 green:0.05 blue:0.14 alpha:0.95];
        self.layer.cornerRadius = 16.0;
        self.layer.borderWidth = 1.3;
        self.layer.borderColor = [UIColor colorWithRed:1.0 green:0.24 blue:0.36 alpha:0.90].CGColor;
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.52;
        self.layer.shadowRadius = 12.0;
        self.layer.shadowOffset = CGSizeMake(0, 6);

        CGFloat w = CGRectGetWidth(frame);

        // Thanh kéo di chuyển menu sang bất kỳ vị trí nào (mặc định mở bên trái)
        _dragBar = [[UIView alloc] initWithFrame:CGRectMake(0, 0, w, 34)];
        _dragBar.backgroundColor = [UIColor colorWithRed:1.0 green:0.18 blue:0.30 alpha:0.20];
        _dragBar.layer.cornerRadius = 16.0;
        _dragBar.layer.maskedCorners = kCALayerMinXMinYCorner | kCALayerMaxXMinYCorner;
        [self addSubview:_dragBar];

        UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(12, 6, w - 24, 22)];
        hdr.text = @"≡ KÉO MENU • VA LEFT";
        hdr.textColor = [UIColor colorWithRed:1.0 green:0.36 blue:0.46 alpha:1.0];
        hdr.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
        [_dragBar addSubview:hdr];

        UIPanGestureRecognizer *dragPan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onDragPan:)];
        [_dragBar addGestureRecognizer:dragPan];

        CGFloat y = 38.0;

        UILabel *espLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        espLbl.text = @"ESP Vòng Tròn To/Nhỏ";
        espLbl.textColor = [UIColor whiteColor];
        espLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        [self addSubview:espLbl];

        _espSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _espSw.onTintColor = [UIColor colorWithRed:1.0 green:0.22 blue:0.34 alpha:1.0];
        [_espSw addTarget:self action:@selector(notifyChange) forControlEvents:UIControlEventValueChanged];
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
        [_espSlider addTarget:self action:@selector(notifyChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_espSlider];
        y += 30.0;

        UILabel *aimLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        aimLbl.text = @"Chế độ Aim";
        aimLbl.textColor = [UIColor whiteColor];
        aimLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightSemibold];
        [self addSubview:aimLbl];

        _aimSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _aimSw.onTintColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
        [_aimSw addTarget:self action:@selector(notifyChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_aimSw];
        y += 28.0;

        UILabel *stlLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        stlLbl.text = @"Aim Không Lộ (Kín)";
        stlLbl.textColor = [UIColor colorWithRed:0.88 green:0.78 blue:1.0 alpha:1.0];
        stlLbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightMedium];
        [self addSubview:stlLbl];

        _stealthSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _stealthSw.onTintColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
        [_stealthSw addTarget:self action:@selector(notifyChange) forControlEvents:UIControlEventValueChanged];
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
        [_smoothSlider addTarget:self action:@selector(notifyChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_smoothSlider];
        y += 30.0;

        UILabel *abLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 80, 22)];
        abLbl.text = @"Anti-Ban Siêu Cấp";
        abLbl.textColor = [UIColor colorWithRed:1.0 green:0.82 blue:0.35 alpha:1.0];
        abLbl.font = [UIFont systemFontOfSize:13.5 weight:UIFontWeightBold];
        [self addSubview:abLbl];

        _antiBanSw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 65, y - 4, 51, 31)];
        _antiBanSw.onTintColor = [UIColor colorWithRed:0.20 green:0.88 blue:0.45 alpha:1.0];
        [_antiBanSw addTarget:self action:@selector(notifyChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_antiBanSw];
        y += 28.0;

        _abModeSeg = [[UISegmentedControl alloc] initWithItems:@[@"Cao", @"Rất Cao", @"Tối Đa"]];
        _abModeSeg.frame = CGRectMake(14, y, w - 28, 26);
        [_abModeSeg addTarget:self action:@selector(notifyChange) forControlEvents:UIControlEventValueChanged];
        [self addSubview:_abModeSeg];
        y += 30.0;

        _antiBanInfo = [[UILabel alloc] initWithFrame:CGRectMake(14, y, w - 28, 18)];
        _antiBanInfo.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.80];
        _antiBanInfo.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightRegular];
        [self addSubview:_antiBanInfo];
    }
    return self;
}

- (void)onDragPan:(UIPanGestureRecognizer *)g {
    if (!self.superview) return;
    CGPoint delta = [g translationInView:self.superview];
    CGPoint nextCenter = CGPointMake(self.center.x + delta.x, self.center.y + delta.y);
    CGFloat hw = CGRectGetWidth(self.bounds) * 0.5 + 6.0;
    CGFloat hh = CGRectGetHeight(self.bounds) * 0.5 + 24.0;
    CGSize boundsSz = self.superview.bounds.size;
    nextCenter.x = MIN(MAX(hw, nextCenter.x), MAX(hw, boundsSz.width - hw));
    nextCenter.y = MIN(MAX(hh, nextCenter.y), MAX(hh, boundsSz.height - hh));
    self.center = nextCenter;
    [g setTranslation:CGPointZero inView:self.superview];
}

- (void)notifyChange {
    if (self.onValueChanged) self.onValueChanged();
}

@end

@interface VAOverlayHostV4 : NSObject
@property (nonatomic, strong) UIWindow *hostWin;
@property (nonatomic, strong) VAEspCircleLayerView *espCircleView;
@property (nonatomic, strong) UIButton *toggleBubble;
@property (nonatomic, strong) VALeftMenuDrawer *leftMenu;
@property (nonatomic, assign) BOOL isMenuShown;
+ (instancetype)shared;
- (void)mountIfNeeded;
@end

@implementation VAOverlayHostV4

+ (instancetype)shared {
    static VAOverlayHostV4 *obj = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        obj = [[VAOverlayHostV4 alloc] init];
    });
    return obj;
}

- (UIWindowScene *)currentWindowScene {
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

- (void)mountIfNeeded {
    if (self.hostWin) return;
    UIWindowScene *ws = [self currentWindowScene];
    CGRect bounds = ws ? ws.screen.bounds : [UIScreen mainScreen].bounds;

    UIWindow *win = ws ? [[UIWindow alloc] initWithWindowScene:ws] : [[UIWindow alloc] initWithFrame:bounds];
    win.frame = bounds;
    win.windowLevel = UIWindowLevelAlert + 100.0;
    win.backgroundColor = [UIColor clearColor];
    win.hidden = NO;

    VAShieldPassThroughView *passRoot = [[VAShieldPassThroughView alloc] initWithFrame:bounds];
    passRoot.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    passRoot.backgroundColor = [UIColor clearColor];

    UIViewController *rootVC = [[UIViewController alloc] init];
    rootVC.view = passRoot;
    win.rootViewController = rootVC;

    // 1. Vòng tròn ESP định vị lớn có thể chỉnh to / nhỏ
    _espCircleView = [[VAEspCircleLayerView alloc] initWithFrame:bounds];
    _espCircleView.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    [passRoot addSubview:_espCircleView];

    // 2. Nút vòng tròn nhỏ VA kéo thả tự do để bật/tắt menu
    _toggleBubble = [UIButton buttonWithType:UIButtonTypeCustom];
    _toggleBubble.frame = CGRectMake(bounds.size.width - 66.0, 96.0, 48.0, 48.0);
    _toggleBubble.backgroundColor = [UIColor colorWithRed:1.0 green:0.18 blue:0.30 alpha:0.94];
    _toggleBubble.layer.cornerRadius = 24.0;
    _toggleBubble.layer.borderWidth = 2.0;
    _toggleBubble.layer.borderColor = [UIColor whiteColor].CGColor;
    [_toggleBubble setTitle:@"VA" forState:UIControlStateNormal];
    [_toggleBubble setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    _toggleBubble.titleLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    [_toggleBubble addTarget:self action:@selector(toggleDrawer) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *bubblePan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onBubbleDrag:)];
    [_toggleBubble addGestureRecognizer:bubblePan];
    [passRoot addSubview:_toggleBubble];

    // 3. Bảng menu đặt sẵn bên trái màn hình (x = 18.0) và kéo đi đâu cũng được
    CGFloat pw = MIN(264.0, bounds.size.width - 96.0);
    CGFloat ph = 314.0;
    CGFloat py = MAX(42.0, (bounds.size.height - ph) * 0.5);
    _leftMenu = [[VALeftMenuDrawer alloc] initWithFrame:CGRectMake(18.0, py, pw, ph)];
    _leftMenu.hidden = YES;

    __weak typeof(self) weakSelf = self;
    _leftMenu.onValueChanged = ^{
        [weakSelf persistAndRefresh];
    };
    [passRoot addSubview:_leftMenu];

    passRoot.bubbleView = _toggleBubble;
    passRoot.panelView = _leftMenu;

    self.hostWin = win;
    [self loadSettings];
    [self refreshVisuals];
}

- (void)onBubbleDrag:(UIPanGestureRecognizer *)g {
    if (!_toggleBubble.superview) return;
    CGPoint delta = [g translationInView:_toggleBubble.superview];
    CGPoint np = CGPointMake(_toggleBubble.center.x + delta.x, _toggleBubble.center.y + delta.y);
    CGFloat r = 28.0;
    CGSize sz = _toggleBubble.superview.bounds.size;
    np.x = MIN(MAX(r, np.x), sz.width - r);
    np.y = MIN(MAX(r + 24.0, np.y), sz.height - r - 20.0);
    _toggleBubble.center = np;
    [g setTranslation:CGPointZero inView:_toggleBubble.superview];
}

- (void)toggleDrawer {
    self.isMenuShown = !self.isMenuShown;
    _leftMenu.hidden = !self.isMenuShown;
    if (self.isMenuShown && _leftMenu.superview) {
        [_leftMenu.superview bringSubviewToFront:_leftMenu];
        [_leftMenu.superview bringSubviewToFront:_toggleBubble];
    }
}

- (void)loadSettings {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    _leftMenu.espSw.on = ([ud objectForKey:kVAKeyEspOnV4] != nil) ? [ud boolForKey:kVAKeyEspOnV4] : YES;
    float sc = ([ud objectForKey:kVAKeyEspScaleV4] != nil) ? [ud floatForKey:kVAKeyEspScaleV4] : 0.85f;
    _leftMenu.espSlider.value = MIN(1.0f, MAX(0.25f, sc));
    _leftMenu.aimSw.on = ([ud objectForKey:kVAKeyAimOnV4] != nil) ? [ud boolForKey:kVAKeyAimOnV4] : YES;
    _leftMenu.stealthSw.on = ([ud objectForKey:kVAKeyAimStealthV4] != nil) ? [ud boolForKey:kVAKeyAimStealthV4] : YES;
    float sm = ([ud objectForKey:kVAKeyAimSmoothV4] != nil) ? [ud floatForKey:kVAKeyAimSmoothV4] : 0.55f;
    _leftMenu.smoothSlider.value = MIN(1.0f, MAX(0.10f, sm));
    _leftMenu.antiBanSw.on = ([ud objectForKey:kVAKeyAntiBanOnV4] != nil) ? [ud boolForKey:kVAKeyAntiBanOnV4] : YES;
    NSInteger md = ([ud objectForKey:kVAKeyAntiBanModeV4] != nil) ? [ud integerForKey:kVAKeyAntiBanModeV4] : 2;
    _leftMenu.abModeSeg.selectedSegmentIndex = MAX(0, MIN(2, md));
}

- (void)persistAndRefresh {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSInteger md = MAX(0, MIN(2, _leftMenu.abModeSeg.selectedSegmentIndex));
    [ud setBool:_leftMenu.espSw.isOn forKey:kVAKeyEspOnV4];
    [ud setFloat:_leftMenu.espSlider.value forKey:kVAKeyEspScaleV4];
    [ud setBool:_leftMenu.aimSw.isOn forKey:kVAKeyAimOnV4];
    [ud setBool:_leftMenu.stealthSw.isOn forKey:kVAKeyAimStealthV4];
    [ud setFloat:_leftMenu.smoothSlider.value forKey:kVAKeyAimSmoothV4];
    [ud setBool:_leftMenu.antiBanSw.isOn forKey:kVAKeyAntiBanOnV4];
    [ud setInteger:md forKey:kVAKeyAntiBanModeV4];
    [ud synchronize];
    [self refreshVisuals];
}

- (void)refreshVisuals {
    BOOL esp = _leftMenu.espSw.isOn;
    CGFloat sc = _leftMenu.espSlider.value;
    BOOL aim = _leftMenu.aimSw.isOn;
    BOOL stealth = _leftMenu.stealthSw.isOn;
    CGFloat sm = _leftMenu.smoothSlider.value;
    BOOL ab = _leftMenu.antiBanSw.isOn;
    NSInteger md = MAX(0, MIN(2, _leftMenu.abModeSeg.selectedSegmentIndex));

    [[VAUltraAntiBanEngine shared] applyConfigWithActive:ab mode:md];

    NSInteger meters = (NSInteger)roundf(sc * 120.0f);
    NSInteger nearCnt = esp ? (NSInteger)MAX(1, roundf(sc * 7.0f)) : 0;
    _leftMenu.espInfo.text = esp
        ? [NSString stringWithFormat:@"Vòng: %ld%% (%ldm) • Gần: %ld", (long)roundf(sc * 100.0f), (long)meters, (long)nearCnt]
        : @"ESP: TẮT";

    NSString *modeStr = !aim ? @"TẮT" : (stealth ? @"KHÔNG LỘ" : @"THƯỜNG");
    _leftMenu.aimInfo.text = [NSString stringWithFormat:@"Aim: %@ • Mượt: %ld%%", modeStr, (long)roundf(sm * 100.0f)];

    NSString *lvName = (md == 2) ? @"Tối Đa" : ((md == 1) ? @"Rất Cao" : @"Cao");
    _leftMenu.antiBanInfo.text = ab
        ? [NSString stringWithFormat:@"Anti-Ban: %@ (%@)", lvName, [VAUltraAntiBanEngine shared].maskedId]
        : @"Anti-Ban: TẮT";

    _espCircleView.espEnabled = esp;
    _espCircleView.scaleRatio = sc;
    _espCircleView.aimEnabled = aim;
    _espCircleView.stealthAim = stealth;
    _espCircleView.smoothRatio = sm;
    [_espCircleView setNeedsDisplay];
}

@end

__attribute__((constructor))
static void VAInjectStartV4(void) {
    [[VAUltraAntiBanEngine shared] applyConfigWithActive:YES mode:2];
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[VAOverlayHostV4 shared] mountIfNeeded];
    });
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                     object:nil
                                                      queue:[NSOperationQueue mainQueue]
                                                 usingBlock:^(__unused NSNotification *note) {
        [[VAOverlayHostV4 shared] mountIfNeeded];
    }];
}
