#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface VietAnhPassThroughWindow : UIWindow
@property (nonatomic, weak, nullable) UIView *bubbleView;
@property (nonatomic, weak, nullable) UIView *panelView;
@end

@implementation VietAnhPassThroughWindow

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.bubbleView && !self.bubbleView.hidden && self.bubbleView.alpha > 0.01) {
        CGPoint pt = [self convertPoint:point toView:self.bubbleView];
        if ([self.bubbleView pointInside:pt withEvent:event]) {
            return YES;
        }
    }
    if (self.panelView && !self.panelView.hidden && self.panelView.alpha > 0.01) {
        CGPoint pt = [self convertPoint:point toView:self.panelView];
        if ([self.panelView pointInside:pt withEvent:event]) {
            return YES;
        }
    }
    return NO;
}

@end

@interface VietAnhMenuController : NSObject
@property (nonatomic, strong, nullable) VietAnhPassThroughWindow *overlayWindow;
@property (nonatomic, strong, nullable) UIButton *bubbleBtn;
@property (nonatomic, strong, nullable) UIView *panelBox;
@property (nonatomic, strong, nullable) CAShapeLayer *ringLayer;
@property (nonatomic, assign) CGFloat ringRadius;
@property (nonatomic, assign) CGPoint dragOriginCenter;
@property (nonatomic, assign) BOOL movedDuringPan;
@property (nonatomic, assign) NSInteger retryCount;

+ (instancetype)shared;
- (void)scheduleMount;
- (void)togglePanel;
- (void)onPan:(UIPanGestureRecognizer *)pan;
- (void)onRadiusChange:(UISlider *)slider;
- (void)onToggleOption:(UIButton *)btn;
- (void)onResetGuest:(UIButton *)btn;
@end

@implementation VietAnhMenuController

+ (instancetype)shared {
    static VietAnhMenuController *sharedInstance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        sharedInstance = [[VietAnhMenuController alloc] init];
        sharedInstance.ringRadius = 85.0;
    });
    return sharedInstance;
}

- (UIWindowScene *)findActiveScene {
    for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            if (ws.activationState == UISceneActivationStateForegroundActive ||
                ws.activationState == UISceneActivationStateForegroundInactive) {
                return ws;
            }
        }
    }
    return nil;
}

- (void)scheduleMount {
    dispatch_async(dispatch_get_main_queue(), ^{
        [self tryMountWithRetry];
    });
}

- (void)tryMountWithRetry {
    @try {
        if (self.overlayWindow) {
            [self refreshRingPath];
            return;
        }

        UIWindowScene *scene = [self findActiveScene];
        if (!scene && self.retryCount < 20) {
            self.retryCount += 1;
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [self tryMountWithRetry];
            });
            return;
        }

        [self buildOverlayOnScene:scene];
    } @catch (__unused NSException *ex) {
    }
}

- (void)buildOverlayOnScene:(nullable UIWindowScene *)scene {
    CGRect bounds = scene ? scene.coordinateSpace.bounds : [UIScreen mainScreen].bounds;
    if (CGRectIsEmpty(bounds)) {
        bounds = [UIScreen mainScreen].bounds;
    }

    VietAnhPassThroughWindow *win = nil;
    if (scene) {
        win = [[VietAnhPassThroughWindow alloc] initWithWindowScene:scene];
        win.frame = bounds;
    } else {
        win = [[VietAnhPassThroughWindow alloc] initWithFrame:bounds];
    }

    win.windowLevel = UIWindowLevelAlert + 15;
    win.backgroundColor = [UIColor clearColor];
    win.hidden = NO;

    CAShapeLayer *ring = [CAShapeLayer layer];
    ring.strokeColor = [UIColor colorWithRed:0.0 green:0.95 blue:1.0 alpha:0.85].CGColor;
    ring.fillColor = [UIColor colorWithRed:0.0 green:0.95 blue:1.0 alpha:0.06].CGColor;
    ring.lineWidth = 1.5;
    [win.layer addSublayer:ring];
    self.ringLayer = ring;

    CGFloat bubbleSize = 44.0;
    UIButton *bubble = [UIButton buttonWithType:UIButtonTypeSystem];
    bubble.frame = CGRectMake(64.0, 96.0, bubbleSize, bubbleSize);
    bubble.layer.cornerRadius = bubbleSize * 0.5;
    bubble.clipsToBounds = YES;
    bubble.backgroundColor = [UIColor colorWithRed:0.07 green:0.09 blue:0.14 alpha:0.94];
    bubble.layer.borderWidth = 1.5;
    bubble.layer.borderColor = [UIColor colorWithRed:0.0 green:0.95 blue:1.0 alpha:0.9].CGColor;
    bubble.titleLabel.font = [UIFont boldSystemFontOfSize:11.0];
    [bubble setTitle:@"VA" forState:UIControlStateNormal];
    [bubble setTitleColor:[UIColor cyanColor] forState:UIControlStateNormal];
    [bubble addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *bubblePan = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                                action:@selector(onPan:)];
    [bubble addGestureRecognizer:bubblePan];
    [win addSubview:bubble];
    self.bubbleBtn = bubble;
    win.bubbleView = bubble;

    UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(118.0, 96.0, 232.0, 272.0)];
    panel.backgroundColor = [UIColor colorWithRed:0.09 green:0.10 blue:0.15 alpha:0.96];
    panel.layer.cornerRadius = 12.0;
    panel.layer.borderWidth = 1.0;
    panel.layer.borderColor = [UIColor colorWithRed:0.45 green:0.20 blue:0.95 alpha:0.75].CGColor;
    panel.hidden = YES;

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(12.0, 8.0, 208.0, 22.0)];
    titleLbl.text = @"VIETANH MENU • KEO DE DI CHUYEN";
    titleLbl.textColor = [UIColor colorWithWhite:0.88 alpha:1.0];
    titleLbl.font = [UIFont boldSystemFontOfSize:10.0];
    titleLbl.textAlignment = NSTextAlignmentCenter;
    titleLbl.userInteractionEnabled = YES;
    UIPanGestureRecognizer *panelPan = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                               action:@selector(onPan:)];
    [titleLbl addGestureRecognizer:panelPan];
    [panel addSubview:titleLbl];

    UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(14.0, 34.0, 204.0, 26.0)];
    slider.minimumValue = 20.0;
    slider.maximumValue = 220.0;
    slider.value = self.ringRadius;
    slider.minimumTrackTintColor = [UIColor cyanColor];
    [slider addTarget:self action:@selector(onRadiusChange:) forControlEvents:UIControlEventValueChanged];
    [panel addSubview:slider];

    NSArray<NSString *> *toggles = @[@"ESP Ring", @"Aim Head", @"Aim Body", @"Guard Mode"];
    for (NSInteger idx = 0; idx < (NSInteger)toggles.count; idx++) {
        UIButton *optBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        optBtn.frame = CGRectMake(14.0, 68.0 + idx * 38.0, 204.0, 32.0);
        optBtn.backgroundColor = [UIColor colorWithRed:0.16 green:0.17 blue:0.24 alpha:0.95];
        optBtn.layer.cornerRadius = 7.0;
        optBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
        [optBtn setTitle:[NSString stringWithFormat:@"%@ : OFF", toggles[idx]] forState:UIControlStateNormal];
        [optBtn setTitle:[NSString stringWithFormat:@"%@ : ON", toggles[idx]] forState:UIControlStateSelected];
        [optBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        [optBtn setTitleColor:[UIColor colorWithRed:0.2 green:1.0 blue:0.6 alpha:1.0] forState:UIControlStateSelected];
        [optBtn addTarget:self action:@selector(onToggleOption:) forControlEvents:UIControlEventTouchUpInside];
        [panel addSubview:optBtn];
    }

    UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeCustom];
    resetBtn.frame = CGRectMake(14.0, 68.0 + (NSInteger)toggles.count * 38.0, 204.0, 32.0);
    resetBtn.backgroundColor = [UIColor colorWithRed:0.45 green:0.16 blue:0.18 alpha:0.95];
    resetBtn.layer.cornerRadius = 7.0;
    resetBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
    [resetBtn setTitle:@"Reset Guest" forState:UIControlStateNormal];
    [resetBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [resetBtn addTarget:self action:@selector(onResetGuest:) forControlEvents:UIControlEventTouchUpInside];
    [panel addSubview:resetBtn];

    [win addSubview:panel];
    self.panelBox = panel;
    win.panelView = panel;
    self.overlayWindow = win;
    [self refreshRingPath];
}

- (void)refreshRingPath {
    if (!self.ringLayer || !self.overlayWindow) return;
    CGRect bounds = self.overlayWindow.bounds;
    self.ringLayer.frame = bounds;
    CGPoint mid = CGPointMake(CGRectGetMidX(bounds), CGRectGetMidY(bounds));
    UIBezierPath *circle = [UIBezierPath bezierPathWithArcCenter:mid
                                                          radius:self.ringRadius
                                                      startAngle:0.0
                                                        endAngle:M_PI * 2.0
                                                       clockwise:YES];
    self.ringLayer.path = circle.CGPath;
}

- (void)alignPanelNextToBubble {
    if (!self.panelBox || !self.bubbleBtn || !self.overlayWindow) return;
    CGRect bounds = self.overlayWindow.bounds;
    CGPoint bCenter = self.bubbleBtn.center;
    CGFloat w = self.panelBox.bounds.size.width;
    CGFloat h = self.panelBox.bounds.size.height;

    CGFloat x = bCenter.x + 34.0;
    if (x + w > bounds.size.width - 10.0) {
        x = bCenter.x - 34.0 - w;
    }
    x = MAX(10.0, MIN(bounds.size.width - w - 10.0, x));

    CGFloat y = bCenter.y - h * 0.5;
    y = MAX(10.0, MIN(bounds.size.height - h - 10.0, y));

    self.panelBox.frame = CGRectMake(x, y, w, h);
}

- (void)togglePanel {
    if (self.movedDuringPan) {
        self.movedDuringPan = NO;
        return;
    }
    BOOL shouldShow = self.panelBox.hidden;
    if (shouldShow) {
        [self alignPanelNextToBubble];
    }
    self.panelBox.hidden = !shouldShow;
}

- (void)onPan:(UIPanGestureRecognizer *)pan {
    UIView *target = ([pan.view isKindOfClass:[UIButton class]]) ? pan.view : self.panelBox;
    if (!target || !self.overlayWindow) return;

    CGPoint delta = [pan translationInView:self.overlayWindow];
    if (pan.state == UIGestureRecognizerStateBegan) {
        self.dragOriginCenter = target.center;
        self.movedDuringPan = NO;
    } else if (pan.state == UIGestureRecognizerStateChanged) {
        if (hypot(delta.x, delta.y) > 4.0) {
            self.movedDuringPan = YES;
        }
        CGFloat nextX = self.dragOriginCenter.x + delta.x;
        CGFloat nextY = self.dragOriginCenter.y + delta.y;

        CGFloat halfW = target.bounds.size.width * 0.5;
        CGFloat halfH = target.bounds.size.height * 0.5;
        CGRect bounds = self.overlayWindow.bounds;

        nextX = MAX(halfW + 6.0, MIN(bounds.size.width - halfW - 6.0, nextX));
        nextY = MAX(halfH + 6.0, MIN(bounds.size.height - halfH - 6.0, nextY));
        target.center = CGPointMake(nextX, nextY);

        if (target == self.bubbleBtn && !self.panelBox.hidden) {
            [self alignPanelNextToBubble];
        }
    } else if (pan.state == UIGestureRecognizerStateEnded ||
               pan.state == UIGestureRecognizerStateCancelled) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            self.movedDuringPan = NO;
        });
    }
}

- (void)onRadiusChange:(UISlider *)slider {
    self.ringRadius = slider.value;
    [self refreshRingPath];
}

- (void)onToggleOption:(UIButton *)btn {
    btn.selected = !btn.selected;
    btn.backgroundColor = btn.selected
        ? [UIColor colorWithRed:0.10 green:0.35 blue:0.28 alpha:0.95]
        : [UIColor colorWithRed:0.16 green:0.17 blue:0.24 alpha:0.95];
}

- (void)onResetGuest:(UIButton *)btn {
    @try {
        btn.enabled = NO;
        [btn setTitle:@"Resetting..." forState:UIControlStateNormal];

        NSString *bundleId = [[NSBundle mainBundle] bundleIdentifier];
        if (bundleId) {
            [[NSUserDefaults standardUserDefaults] removePersistentDomainForName:bundleId];
            [[NSUserDefaults standardUserDefaults] synchronize];
        }

        NSFileManager *fm = [NSFileManager defaultManager];
        NSArray<NSString *> *paths = @[
            NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject ?: @"",
            NSTemporaryDirectory()
        ];
        for (NSString *dir in paths) {
            if (dir.length == 0) continue;
            NSArray<NSString *> *items = [fm contentsOfDirectoryAtPath:dir error:nil];
            for (NSString *entry in items) {
                NSString *full = [dir stringByAppendingPathComponent:entry];
                [fm removeItemAtPath:full error:nil];
            }
        }

        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.5 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [btn setTitle:@"Reset Guest (OK)" forState:UIControlStateNormal];
            btn.enabled = YES;
        });
    } @catch (__unused NSException *ex) {
        btn.enabled = YES;
        [btn setTitle:@"Reset Guest" forState:UIControlStateNormal];
    }
}

@end

__attribute__((constructor))
static void vietAnhDylibEntry(void) {
    [[VietAnhMenuController shared] scheduleMount];
}
