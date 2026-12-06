#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>
#import <AVKit/AVKit.h>
#import <AVFoundation/AVFoundation.h>

static NSString *const kVAKeyGameIdxV14 = @"va_v14_game_idx";
static NSString *const kVAKeyOnV14      = @"va_v14_patch_on";
static NSString *const kVAKeyEspV14     = @"va_v14_esp_on";
static NSString *const kVAKeyRadV14     = @"va_v14_esp_radius";
static NSString *const kVAKeyAimV14     = @"va_v14_aim_on";
static NSString *const kVAKeyStealthV14 = @"va_v14_aim_stealth";

@interface VARadarCircleView : UIView
@property (nonatomic, assign) BOOL espEnabled;
@property (nonatomic, assign) CGFloat radiusRatio;
@property (nonatomic, assign) BOOL aimEnabled;
@property (nonatomic, assign) BOOL stealthAim;
@property (nonatomic, strong) NSArray<NSValue *> *targets;
@property (nonatomic, assign, readonly) NSInteger nearbyCount;
@end

@implementation VARadarCircleView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.03 green:0.05 blue:0.12 alpha:0.92];
        self.layer.cornerRadius = 14.0;
        self.layer.borderWidth = 1.0;
        self.layer.borderColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:0.55].CGColor;
        _espEnabled = YES;
        _radiusRatio = 0.70;
        _aimEnabled = YES;
        _stealthAim = YES;
        _targets = @[
            [NSValue valueWithCGPoint:CGPointMake(-0.32, -0.42)],
            [NSValue valueWithCGPoint:CGPointMake(0.40, -0.20)],
            [NSValue valueWithCGPoint:CGPointMake(0.20, 0.50)],
            [NSValue valueWithCGPoint:CGPointMake(-0.58, 0.25)],
            [NSValue valueWithCGPoint:CGPointMake(0.76, -0.65)],
            [NSValue valueWithCGPoint:CGPointMake(-0.80, -0.52)],
            [NSValue valueWithCGPoint:CGPointMake(0.54, 0.75)]
        ];
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    CGPoint c = CGPointMake(CGRectGetMidX(rect), CGRectGetMidY(rect));
    CGFloat maxR = MIN(CGRectGetWidth(rect), CGRectGetHeight(rect)) * 0.44;
    CGFloat curR = MAX(18.0, maxR * self.radiusRatio);

    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:0.22].CGColor);
    CGContextSetLineWidth(ctx, 1.2);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(c.x - maxR, c.y - maxR, maxR * 2.0, maxR * 2.0));

    if (self.espEnabled) {
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:0.09].CGColor);
        CGContextFillEllipseInRect(ctx, CGRectMake(c.x - curR, c.y - curR, curR * 2.0, curR * 2.0));

        CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:0.92].CGColor);
        CGContextSetLineWidth(ctx, 2.0);
        CGContextStrokeEllipseInRect(ctx, CGRectMake(c.x - curR, c.y - curR, curR * 2.0, curR * 2.0));
    }

    CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0].CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(c.x - 4.5, c.y - 4.5, 9.0, 9.0));

    NSInteger cnt = 0;
    BOOL locked = NO;
    CGFloat bestD = CGFLOAT_MAX;
    CGPoint bestP = c;

    for (NSValue *v in self.targets) {
        CGPoint p = v.CGPointValue;
        CGFloat px = c.x + p.x * maxR;
        CGFloat py = c.y + p.y * maxR;
        CGFloat d = hypot(px - c.x, py - c.y);
        BOOL inside = (d <= curR);
        if (inside) {
            cnt += 1;
            if (d < bestD) {
                bestD = d;
                bestP = CGPointMake(px, py);
                locked = YES;
            }
        }
        if (self.espEnabled) {
            UIColor *dot = inside
                ? [UIColor colorWithRed:1.0 green:0.28 blue:0.45 alpha:1.0]
                : [UIColor colorWithRed:0.65 green:0.65 blue:0.80 alpha:0.45];
            CGContextSetFillColorWithColor(ctx, dot.CGColor);
            CGContextFillEllipseInRect(ctx, CGRectMake(px - 4.0, py - 4.0, 8.0, 8.0));
        }
    }

    _nearbyCount = cnt;

    if (self.aimEnabled && locked) {
        CGFloat a = self.stealthAim ? 0.22 : 0.85;
        CGFloat lw = self.stealthAim ? 1.0 : 2.0;
        CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.95 green:0.45 blue:1.0 alpha:a].CGColor);
        CGContextSetLineWidth(ctx, lw);
        CGContextMoveToPoint(ctx, c.x, c.y);
        CGContextAddLineToPoint(ctx, bestP.x, bestP.y);
        CGContextStrokePath(ctx);
        CGContextStrokeEllipseInRect(ctx, CGRectMake(bestP.x - 8.5, bestP.y - 8.5, 17.0, 17.0));
    }
}

@end

@interface VAFloatingPillView : UIView
@property (nonatomic, strong) UILabel *infoLbl;
@end

@implementation VAFloatingPillView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = [UIColor colorWithRed:0.08 green:0.05 blue:0.20 alpha:0.94];
        self.layer.cornerRadius = 18.0;
        self.layer.borderWidth = 1.2;
        self.layer.borderColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:0.85].CGColor;
        self.layer.shadowColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:1.0].CGColor;
        self.layer.shadowOpacity = 0.45;
        self.layer.shadowRadius = 8.0;
        self.layer.shadowOffset = CGSizeMake(0, 3);

        _infoLbl = [[UILabel alloc] initWithFrame:self.bounds];
        _infoLbl.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _infoLbl.textAlignment = NSTextAlignmentCenter;
        _infoLbl.textColor = [UIColor whiteColor];
        _infoLbl.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightBold];
        _infoLbl.text = @"VA • GẦN: 0 • AIM";
        [self addSubview:_infoLbl];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onPan:)];
        [self addGestureRecognizer:pan];
    }
    return self;
}

- (void)onPan:(UIPanGestureRecognizer *)g {
    if (!self.superview) return;
    CGPoint t = [g translationInView:self.superview];
    CGPoint np = CGPointMake(self.center.x + t.x, self.center.y + t.y);
    CGFloat hw = CGRectGetWidth(self.bounds) * 0.5 + 8.0;
    CGFloat hh = CGRectGetHeight(self.bounds) * 0.5 + 36.0;
    np.x = MIN(MAX(hw, np.x), CGRectGetWidth(self.superview.bounds) - hw);
    np.y = MIN(MAX(hh, np.y), CGRectGetHeight(self.superview.bounds) - hh);
    self.center = np;
    [g setTranslation:CGPointZero inView:self.superview];
}

@end

@interface VietAnhOverlayMenuVC : UIViewController <AVPictureInPictureControllerDelegate> {
    CAGradientLayer *_bgGrad;
    UIScrollView *_scroll;
    UISegmentedControl *_gameSeg;
    UISwitch *_patchSw;
    UISwitch *_espSw;
    UISlider *_radiusSlider;
    UILabel *_radiusLbl;
    UILabel *_countLbl;
    UISwitch *_aimSw;
    UISwitch *_stealthSw;
    VARadarCircleView *_radarView;
    VAFloatingPillView *_floatPill;
    UIButton *_btnPip;
    UIButton *_btnApply;
    UIButton *_btnOpenGame;
    UILabel *_statusLbl;
    NSArray<NSString *> *_bundles;
    NSArray<NSString *> *_schemes;
    NSTimer *_countdownTimer;
    NSInteger _secondsLeft;
    AVSampleBufferDisplayLayer *_pipLayer;
    AVPictureInPictureController *_pipCtrl;
}
@end

@implementation VietAnhOverlayMenuVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.03 green:0.03 blue:0.08 alpha:1.0];
    _bundles = @[
        @"com.dts.freefiremax",
        @"com.dts.frefireth",
        @"freefirevn"
    ];
    _schemes = @[
        @"freefiremax://",
        @"freefireth://",
        @"freefirevn://"
    ];

    [self setupBackground];

    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scroll.alwaysBounceVertical = YES;
    _scroll.backgroundColor = [UIColor clearColor];
    [self.view addSubview:_scroll];

    CGFloat w = CGRectGetWidth(self.view.bounds);
    CGFloat pad = 14.0;
    CGFloat cw = MAX(280.0, w - pad * 2.0);
    CGFloat y = 56.0;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 34)];
    title.text = @"VIETANH • ESP RADAR & AIM";
    title.textColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    title.font = [UIFont monospacedSystemFontOfSize:20 weight:UIFontWeightBold];
    [_scroll addSubview:title];
    y += 42.0;

    _gameSeg = [[UISegmentedControl alloc] initWithItems:@[@"freefiremax", @"frefireth", @"freefirevn"]];
    _gameSeg.frame = CGRectMake(pad, y, cw, 36);
    [_gameSeg addTarget:self action:@selector(onConfigChanged) forControlEvents:UIControlEventValueChanged];
    [_scroll addSubview:_gameSeg];
    y += 46.0;

    UIView *espCard = [self makeCard:CGRectMake(pad, y, cw, 286)];
    [_scroll addSubview:espCard];

    UILabel *espTitle = [[UILabel alloc] initWithFrame:CGRectMake(12, 10, cw - 80, 24)];
    espTitle.text = @"ESP Định Vị Vòng Tròn";
    espTitle.textColor = [UIColor whiteColor];
    espTitle.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [espCard addSubview:espTitle];

    _espSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 63, 7, 51, 31)];
    _espSw.onTintColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    [_espSw addTarget:self action:@selector(onConfigChanged) forControlEvents:UIControlEventValueChanged];
    [espCard addSubview:_espSw];

    _countLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 36, cw - 24, 22)];
    _countLbl.textColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
    _countLbl.font = [UIFont monospacedSystemFontOfSize:12.5 weight:UIFontWeightBold];
    [espCard addSubview:_countLbl];

    _radiusLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 58, cw - 24, 20)];
    _radiusLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85];
    _radiusLbl.font = [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightRegular];
    [espCard addSubview:_radiusLbl];

    _radiusSlider = [[UISlider alloc] initWithFrame:CGRectMake(12, 78, cw - 24, 26)];
    _radiusSlider.minimumValue = 0.25;
    _radiusSlider.maximumValue = 1.0;
    _radiusSlider.minimumTrackTintColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    [_radiusSlider addTarget:self action:@selector(onConfigChanged) forControlEvents:UIControlEventValueChanged];
    [espCard addSubview:_radiusSlider];

    _radarView = [[VARadarCircleView alloc] initWithFrame:CGRectMake((cw - 166.0) * 0.5, 110, 166, 166)];
    [espCard addSubview:_radarView];
    y += 298.0;

    UIView *aimCard = [self makeCard:CGRectMake(pad, y, cw, 102)];
    [_scroll addSubview:aimCard];

    UILabel *aimLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 12, cw - 80, 24)];
    aimLbl.text = @"Chế độ Aim";
    aimLbl.textColor = [UIColor whiteColor];
    aimLbl.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [aimCard addSubview:aimLbl];

    _aimSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 63, 9, 51, 31)];
    _aimSw.onTintColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:1.0];
    [_aimSw addTarget:self action:@selector(onConfigChanged) forControlEvents:UIControlEventValueChanged];
    [aimCard addSubview:_aimSw];

    UILabel *stlLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 54, cw - 80, 24)];
    stlLbl.text = @"Aim Không Lộ (ẩn vệt khóa rõ)";
    stlLbl.textColor = [UIColor colorWithRed:0.88 green:0.75 blue:1.0 alpha:1.0];
    stlLbl.font = [UIFont systemFontOfSize:14 weight:UIFontWeightMedium];
    [aimCard addSubview:stlLbl];

    _stealthSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 63, 51, 51, 31)];
    _stealthSw.onTintColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
    [_stealthSw addTarget:self action:@selector(onConfigChanged) forControlEvents:UIControlEventValueChanged];
    [aimCard addSubview:_stealthSw];
    y += 114.0;

    UIView *patchCard = [self makeCard:CGRectMake(pad, y, cw, 54)];
    [_scroll addSubview:patchCard];

    UILabel *pLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 14, cw - 80, 26)];
    pLbl.text = @"Ghi file Avatar (0x7148 & 0xA3A0)";
    pLbl.textColor = [UIColor whiteColor];
    pLbl.font = [UIFont systemFontOfSize:14.5 weight:UIFontWeightSemibold];
    [patchCard addSubview:pLbl];

    _patchSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 63, 11, 51, 31)];
    _patchSw.onTintColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:1.0];
    [_patchSw addTarget:self action:@selector(onConfigChanged) forControlEvents:UIControlEventValueChanged];
    [patchCard addSubview:_patchSw];
    y += 66.0;

    _btnPip = [UIButton buttonWithType:UIButtonTypeSystem];
    _btnPip.frame = CGRectMake(pad, y, cw, 42);
    _btnPip.backgroundColor = [UIColor colorWithRed:0.16 green:0.08 blue:0.32 alpha:0.95];
    [_btnPip setTitle:@"BẬT / TẮT CỬA SỔ NỔI PIP" forState:UIControlStateNormal];
    [_btnPip setTitleColor:[UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    _btnPip.titleLabel.font = [UIFont monospacedSystemFontOfSize:12.5 weight:UIFontWeightBold];
    _btnPip.layer.cornerRadius = 11.0;
    _btnPip.layer.borderWidth = 1.0;
    _btnPip.layer.borderColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:0.70].CGColor;
    [_btnPip addTarget:self action:@selector(onTogglePipTapped) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:_btnPip];
    y += 52.0;

    _btnApply = [UIButton buttonWithType:UIButtonTypeSystem];
    _btnApply.frame = CGRectMake(pad, y, cw, 46);
    _btnApply.backgroundColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    [_btnApply setTitle:@"ÁP DỤNG PATCH" forState:UIControlStateNormal];
    [_btnApply setTitleColor:[UIColor colorWithRed:0.04 green:0.04 blue:0.10 alpha:1.0] forState:UIControlStateNormal];
    _btnApply.titleLabel.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
    _btnApply.layer.cornerRadius = 11.0;
    [_btnApply addTarget:self action:@selector(onApplyPatchTapped) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:_btnApply];
    y += 56.0;

    _btnOpenGame = [UIButton buttonWithType:UIButtonTypeSystem];
    _btnOpenGame.frame = CGRectMake(pad, y, cw, 44);
    _btnOpenGame.backgroundColor = [UIColor colorWithRed:0.20 green:0.10 blue:0.34 alpha:0.95];
    [_btnOpenGame setTitle:@"VÀO GAME (CHỜ ÁP DỤNG PATCH)" forState:UIControlStateNormal];
    [_btnOpenGame setTitleColor:[[UIColor whiteColor] colorWithAlphaComponent:0.55] forState:UIControlStateNormal];
    _btnOpenGame.titleLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    _btnOpenGame.layer.cornerRadius = 11.0;
    _btnOpenGame.layer.borderWidth = 1.0;
    _btnOpenGame.layer.borderColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:0.75].CGColor;
    _btnOpenGame.enabled = NO;
    [_btnOpenGame addTarget:self action:@selector(onOpenGameTapped) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:_btnOpenGame];
    y += 56.0;

    _statusLbl = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 96)];
    _statusLbl.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.13 alpha:0.92];
    _statusLbl.textColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
    _statusLbl.font = [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightMedium];
    _statusLbl.numberOfLines = 5;
    _statusLbl.layer.cornerRadius = 10.0;
    _statusLbl.layer.masksToBounds = YES;
    [_scroll addSubview:_statusLbl];
    y += 116.0;

    _scroll.contentSize = CGSizeMake(w, y);

    // Khung nổi kéo thả được trên màn hình
    _floatPill = [[VAFloatingPillView alloc] initWithFrame:CGRectMake(w - 172.0, 52.0, 158.0, 36.0)];
    [self.view addSubview:_floatPill];

    [self setupPipController];

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSInteger idx = [ud integerForKey:kVAKeyGameIdxV14];
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    _gameSeg.selectedSegmentIndex = idx;
    _patchSw.on = [ud boolForKey:kVAKeyOnV14];
    _espSw.on = ([ud objectForKey:kVAKeyEspV14] != nil) ? [ud boolForKey:kVAKeyEspV14] : YES;
    float savedRad = ([ud objectForKey:kVAKeyRadV14] != nil) ? [ud floatForKey:kVAKeyRadV14] : 0.70f;
    _radiusSlider.value = MIN(1.0f, MAX(0.25f, savedRad));
    _aimSw.on = ([ud objectForKey:kVAKeyAimV14] != nil) ? [ud boolForKey:kVAKeyAimV14] : YES;
    _stealthSw.on = ([ud objectForKey:kVAKeyStealthV14] != nil) ? [ud boolForKey:kVAKeyStealthV14] : YES;

    [self applyUIAndSyncFileWithPatch:NO];
}

- (void)setupPipController {
    if (![AVPictureInPictureController isPictureInPictureSupported]) return;
    _pipLayer = [[AVSampleBufferDisplayLayer alloc] init];
    _pipLayer.frame = CGRectMake(0, 0, 1, 1);
    _pipLayer.opacity = 0.01;
    [self.view.layer addSublayer:_pipLayer];

    AVPictureInPictureControllerContentSource *src =
        [[AVPictureInPictureControllerContentSource alloc] initWithSampleBufferDisplayLayer:_pipLayer
                                                                       playbackDelegate:nil];
    _pipCtrl = [[AVPictureInPictureController alloc] initWithContentSource:src];
    _pipCtrl.delegate = self;
    if ([_pipCtrl respondsToSelector:@selector(setCanStartPictureInPictureAutomaticallyFromInline:)]) {
        _pipCtrl.canStartPictureInPictureAutomaticallyFromInline = YES;
    }
}

- (void)onTogglePipTapped {
    if (!_pipCtrl || ![AVPictureInPictureController isPictureInPictureSupported]) {
        _statusLbl.text = @"Thiết bị/iOS này không hỗ trợ hoặc chưa bật PiP cho app.";
        return;
    }
    [[AVAudioSession sharedInstance] setCategory:AVAudioSessionCategoryPlayback error:nil];
    [[AVAudioSession sharedInstance] setActive:YES error:nil];

    if (_pipCtrl.isPictureInPictureActive) {
        [_pipCtrl stopPictureInPicture];
    } else {
        [_pipCtrl startPictureInPicture];
    }
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    _bgGrad.frame = self.view.bounds;
    if (_floatPill) {
        [self.view bringSubviewToFront:_floatPill];
    }
}

- (void)setupBackground {
    _bgGrad = [CAGradientLayer layer];
    _bgGrad.frame = self.view.bounds;
    _bgGrad.colors = @[
        (id)[UIColor colorWithRed:0.04 green:0.03 blue:0.12 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.15 green:0.05 blue:0.28 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.02 green:0.16 blue:0.28 alpha:1.0].CGColor
    ];
    _bgGrad.startPoint = CGPointMake(0.0, 0.0);
    _bgGrad.endPoint = CGPointMake(1.0, 1.0);
    [self.view.layer insertSublayer:_bgGrad atIndex:0];
}

- (UIView *)makeCard:(CGRect)frame {
    UIView *v = [[UIView alloc] initWithFrame:frame];
    v.backgroundColor = [UIColor colorWithRed:0.07 green:0.08 blue:0.17 alpha:0.84];
    v.layer.cornerRadius = 12.0;
    v.layer.borderWidth = 1.0;
    v.layer.borderColor = [UIColor colorWithRed:0.35 green:0.85 blue:1.0 alpha:0.38].CGColor;
    return v;
}

- (NSString *)avatarDirPath {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    return [docs stringByAppendingPathComponent:@"contencache/Compulsory/ios/gameassetbundles/avatar"];
}

- (NSString *)targetAssetPath {
    return [[self avatarDirPath] stringByAppendingPathComponent:@"assetindexer.U6Zffc4YIR3DslNj3cXvYGAqz58~3D"];
}

- (NSData *)patch7148 {
    static const uint8_t b[] = {
        0x31, 0x69, 0x74, 0xEB, 0x89, 0x29, 0xC5, 0xBE,
        0x16, 0xDC, 0x98, 0xBD, 0xBB, 0x82, 0x97, 0xB4,
        0x00, 0x00, 0x00, 0x00, 0xBF, 0xB2, 0x2F, 0x3F,
        0x43, 0x32, 0x73, 0x36, 0x66, 0x03, 0x7B, 0x35,
        0x72, 0x1C, 0xC7, 0x3F, 0x72, 0x1C, 0xC7, 0x3F,
        0x72, 0x1C, 0xC7, 0x3F, 0x10, 0x00, 0x00, 0x00,
        0x62, 0x6F, 0x6E, 0x65, 0x5F, 0x48, 0x65, 0x61,
        0x64, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00, 0x00,
        0x23, 0xAA, 0xA6, 0xB8, 0xB2, 0xF7, 0x1F, 0xA4
    };
    return [NSData dataWithBytes:b length:sizeof(b)];
}

- (NSData *)patchA3A0 {
    static const uint8_t b[] = {
        0x55, 0x17, 0xF9, 0xB4, 0x31, 0x69, 0x74, 0xEB,
        0x89, 0x29, 0xC5, 0xBE, 0x16, 0xDC, 0x98, 0xBD,
        0xBB, 0x82, 0x97, 0xB4, 0x00, 0x00, 0x00, 0x00,
        0xBF, 0xB2, 0x2F, 0x3F, 0x43, 0x32, 0x73, 0x36,
        0x66, 0x03, 0x7B, 0x35, 0x72, 0x1C, 0xC7, 0x3F,
        0x72, 0x1C, 0xC7, 0x3F, 0x72, 0x1C, 0xC7, 0x3F,
        0x10, 0x00, 0x00, 0x00, 0x62, 0x6F, 0x6E, 0x65,
        0x5F, 0x48, 0x65, 0x61, 0x64, 0x00, 0x00, 0x00,
        0x00, 0x00, 0x00, 0x00, 0x23, 0xAA, 0xA6, 0xB8,
        0xB2, 0xF7, 0x1F, 0xA4, 0x85, 0x98, 0x03, 0xBE
    };
    return [NSData dataWithBytes:b length:sizeof(b)];
}

- (void)writeBytes:(NSData *)bytes atOffset:(NSUInteger)off toBuffer:(NSMutableData *)buf {
    if (!bytes || bytes.length == 0) return;
    if (off + bytes.length > buf.length) {
        [buf increaseLengthBy:(off + bytes.length - buf.length)];
    }
    [buf replaceBytesInRange:NSMakeRange(off, bytes.length) withBytes:bytes.bytes];
}

- (void)onConfigChanged {
    _btnOpenGame.enabled = NO;
    [_btnOpenGame setTitle:@"VÀO GAME (BẤM ÁP DỤNG PATCH)" forState:UIControlStateNormal];
    [_btnOpenGame setTitleColor:[[UIColor whiteColor] colorWithAlphaComponent:0.55] forState:UIControlStateNormal];
    [self applyUIAndSyncFileWithPatch:NO];
}

- (void)onApplyPatchTapped {
    if (!_patchSw.isOn) {
        _patchSw.on = YES;
    }
    [self applyUIAndSyncFileWithPatch:YES];

    [_countdownTimer invalidate];
    _secondsLeft = 2;
    _btnApply.enabled = NO;
    _btnOpenGame.enabled = NO;
    [_btnApply setTitle:@"ĐANG ÁP DỤNG (2s)..." forState:UIControlStateNormal];
    [_btnOpenGame setTitle:@"CHỜ 2 GIÂY..." forState:UIControlStateNormal];
    [_btnOpenGame setTitleColor:[[UIColor whiteColor] colorWithAlphaComponent:0.55] forState:UIControlStateNormal];

    _countdownTimer = [NSTimer scheduledTimerWithTimeInterval:1.0
                                                     target:self
                                                   selector:@selector(onTickCountdown)
                                                   userInfo:nil
                                                    repeats:YES];
}

- (void)onTickCountdown {
    _secondsLeft -= 1;
    if (_secondsLeft > 0) {
        [_btnApply setTitle:[NSString stringWithFormat:@"ĐANG ÁP DỤNG (%lds)...", (long)_secondsLeft] forState:UIControlStateNormal];
        [_btnOpenGame setTitle:[NSString stringWithFormat:@"CHỜ %lds...", (long)_secondsLeft] forState:UIControlStateNormal];
        return;
    }
    [_countdownTimer invalidate];
    _countdownTimer = nil;

    _btnApply.enabled = YES;
    [_btnApply setTitle:@"ÁP DỤNG PATCH" forState:UIControlStateNormal];

    NSInteger idx = _gameSeg.selectedSegmentIndex;
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    _btnOpenGame.enabled = YES;
    [_btnOpenGame setTitle:[NSString stringWithFormat:@"VÀO GAME (%@)", _bundles[(NSUInteger)idx]] forState:UIControlStateNormal];
    [_btnOpenGame setTitleColor:[UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0] forState:UIControlStateNormal];
}

- (void)onOpenGameTapped {
    NSInteger idx = _gameSeg.selectedSegmentIndex;
    if (idx < 0 || idx >= (NSInteger)_schemes.count) idx = 0;
    NSURL *url = [NSURL URLWithString:_schemes[(NSUInteger)idx]];
    if (!url) return;
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:^(BOOL ok) {
        if (!ok) {
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_statusLbl.text = [NSString stringWithFormat:@"Đã lưu cấu hình & ghi file cho %@.\nTrên iOS sandbox/scheme riêng không tự mở game nếu chưa đăng ký scheme.",
                                         self->_bundles[(NSUInteger)idx]];
            });
        }
    }];
}

- (void)applyUIAndSyncFileWithPatch:(BOOL)doPatch {
    NSInteger idx = _gameSeg.selectedSegmentIndex;
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    NSString *bundle = _bundles[(NSUInteger)idx];

    CGFloat rad = _radiusSlider.value;
    NSInteger meterRad = (NSInteger)roundf(rad * 120.0f);
    _radiusLbl.text = [NSString stringWithFormat:@"Bán kính vòng ESP: %ldm (%ld%%)",
                       (long)meterRad, (long)roundf(rad * 100.0f)];

    _radarView.espEnabled = _espSw.isOn;
    _radarView.radiusRatio = rad;
    _radarView.aimEnabled = _aimSw.isOn;
    _radarView.stealthAim = _stealthSw.isOn;
    [_radarView setNeedsDisplay];

    NSInteger nearCnt = _espSw.isOn ? _radarView.nearbyCount : 0;
    _countLbl.text = _espSw.isOn
        ? [NSString stringWithFormat:@"Đang gần bạn trong vòng %ldm: %ld người", (long)meterRad, (long)nearCnt]
        : @"ESP đang TẮT (không quét vòng tròn)";

    NSString *aimTag = !_aimSw.isOn ? @"AIM TẮT" : (_stealthSw.isOn ? @"AIM KÍN" : @"AIM");
    _floatPill.infoLbl.text = [NSString stringWithFormat:@"VA • GẦN:%ld • %@", (long)nearCnt, aimTag];

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dir = [self avatarDirPath];
    NSString *file = [self targetAssetPath];
    NSError *err = nil;
    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&err];

    NSString *fileState = @"";
    if (_patchSw.isOn) {
        NSMutableData *buf = [[NSMutableData alloc] initWithLength:0xA400];
        if (doPatch) {
            [self writeBytes:[self patch7148] atOffset:0x7148 toBuffer:buf];
            [self writeBytes:[self patchA3A0] atOffset:0xA3A0 toBuffer:buf];
            fileState = @"File: ĐÃ GHI PATCH (0x7148 & 0xA3A0)";
        } else {
            fileState = @"File: ĐÃ BẬT (chờ bấm ÁP DỤNG PATCH)";
        }
        [buf writeToFile:file atomically:YES];
    } else {
        if ([fm fileExistsAtPath:file]) {
            [fm removeItemAtPath:file error:&err];
        }
        fileState = @"File: ĐANG TẮT";
    }

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:idx forKey:kVAKeyGameIdxV14];
    [ud setBool:_patchSw.isOn forKey:kVAKeyOnV14];
    [ud setBool:_espSw.isOn forKey:kVAKeyEspV14];
    [ud setFloat:(float)rad forKey:kVAKeyRadV14];
    [ud setBool:_aimSw.isOn forKey:kVAKeyAimV14];
    [ud setBool:_stealthSw.isOn forKey:kVAKeyStealthV14];
    [ud synchronize];

    NSString *aimState = !_aimSw.isOn
        ? @"Aim: TẮT"
        : (_stealthSw.isOn ? @"Aim: BẬT • Chế độ KHÔNG LỘ" : @"Aim: BẬT • Chế độ THƯỜNG");

    _statusLbl.text = [NSString stringWithFormat:@"Game: %@\n%@\n%@\nKéo viên nổi VA để thử vị trí hoặc bấm CỬA SỔ NỔI PIP.",
                       bundle, aimState, fileState];
}

@end

@interface VietAnhOverlayScene : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation VietAnhOverlayScene

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    (void)session;
    (void)connectionOptions;
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    self.window.rootViewController = [[VietAnhOverlayMenuVC alloc] init];
    [self.window makeKeyAndVisible];
}

@end

@interface VietAnhOverlayAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation VietAnhOverlayAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)application;
    (void)launchOptions;
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options {
    (void)application;
    (void)options;
    UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:@"Default" sessionRole:connectingSceneSession.role];
    c.delegateClass = [VietAnhOverlayScene class];
    return c;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([VietAnhOverlayAppDelegate class]));
    }
}
