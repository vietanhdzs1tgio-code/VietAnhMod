#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

@interface VietAnhModVC : UIViewController {
    UIView *_panel;
    UIStackView *_list;
    UILabel *_statusLbl;
    CADisplayLink *_displayLink;
    BOOL _collapsed;
    BOOL _aimAssistOn;
    BOOL _fixLag144On;
    BOOL _noRecoilOn;
}
@end

@implementation VietAnhModVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    _panel = [[UIView alloc] initWithFrame:CGRectMake(16, 86, 276, 294)];
    _panel.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.10 alpha:0.95];
    _panel.layer.cornerRadius = 14.0;
    _panel.layer.borderWidth = 1.2;
    _panel.layer.borderColor = [UIColor systemCyanColor].CGColor;

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [_panel addGestureRecognizer:pan];
    [self.view addSubview:_panel];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, 175, 22)];
    title.text = @"VIETANH MOD • MENU";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    [_panel addSubview:title];

    UIButton *btnMini = [UIButton buttonWithType:UIButtonTypeSystem];
    btnMini.frame = CGRectMake(198, 10, 64, 26);
    [btnMini setTitle:@"Thu gọn" forState:UIControlStateNormal];
    [btnMini setTitleColor:[UIColor systemCyanColor] forState:UIControlStateNormal];
    btnMini.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [btnMini addTarget:self action:@selector(toggleCollapse:) forControlEvents:UIControlEventTouchUpInside];
    [_panel addSubview:btnMini];

    _statusLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 36, 248, 18)];
    _statusLbl.text = @"Trạng thái: Sẵn sàng";
    _statusLbl.textColor = [UIColor systemTealColor];
    _statusLbl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [_panel addSubview:_statusLbl];

    _list = [[UIStackView alloc] initWithFrame:CGRectMake(14, 60, 248, 218)];
    _list.axis = UILayoutConstraintAxisVertical;
    _list.spacing = 8;
    _list.distribution = UIStackViewDistributionFillEqually;
    [_panel addSubview:_list];

    NSArray<NSString *> *names = @[
        @"Bám Đầu Nhẹ Tâm",
        @"Fix Lag 144Hz",
        @"Fix Rung"
    ];

    for (NSInteger i = 0; i < (NSInteger)names.count; i++) {
        UIView *row = [[UIView alloc] init];
        row.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.06];
        row.layer.cornerRadius = 10.0;

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 14, 176, 22)];
        lbl.text = names[i];
        lbl.textColor = [UIColor whiteColor];
        lbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        [row addSubview:lbl];

        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(190, 9, 51, 31)];
        sw.tag = i;
        sw.onTintColor = [UIColor systemTealColor];
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        [row addSubview:sw];

        [_list addArrangedSubview:row];
    }
}

- (void)pulseFeedback {
    if (_noRecoilOn) {
        return;
    }
    UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [gen prepare];
    [gen impactOccurred];
}

- (void)updateHighRefreshLoop:(BOOL)enable {
    if (enable) {
        if (_displayLink == nil) {
            _displayLink = [CADisplayLink displayLinkWithTarget:self selector:@selector(onTick:)];
            if (@available(iOS 15.0, *)) {
                _displayLink.preferredFrameRateRange = CAFrameRateRangeMake(60, 144, 144);
            }
            [_displayLink addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        }
    } else {
        [_displayLink invalidate];
        _displayLink = nil;
    }
}

- (void)onTick:(CADisplayLink *)link {
    (void)link;
}

- (void)switchChanged:(UISwitch *)sender {
    BOOL on = sender.isOn;
    switch (sender.tag) {
        case 0:
            _aimAssistOn = on;
            _statusLbl.text = on ? @"Bám Đầu Nhẹ Tâm: ĐÃ BẬT" : @"Bám Đầu Nhẹ Tâm: ĐÃ TẮT";
            break;
        case 1:
            _fixLag144On = on;
            [self updateHighRefreshLoop:on];
            _statusLbl.text = on ? @"Fix Lag 144Hz: ĐÃ BẬT" : @"Fix Lag 144Hz: ĐÃ TẮT";
            break;
        case 2:
            _noRecoilOn = on;
            _statusLbl.text = on ? @"Fix Rung: ĐÃ BẬT (Tắt rung)" : @"Fix Rung: ĐÃ TẮT";
            break;
        default:
            break;
    }
    [self pulseFeedback];
}

- (void)toggleCollapse:(UIButton *)sender {
    _collapsed = !_collapsed;
    _list.hidden = _collapsed;
    _statusLbl.hidden = _collapsed;
    [sender setTitle:(_collapsed ? @"Mở" : @"Thu gọn") forState:UIControlStateNormal];

    CGRect frame = _panel.frame;
    frame.size.height = _collapsed ? 44 : 294;
    _panel.frame = frame;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint delta = [pan translationInView:self.view];
    CGFloat halfW = _panel.bounds.size.width / 2.0;
    CGFloat halfH = _panel.bounds.size.height / 2.0;

    CGFloat minX = CGRectGetMinX(self.view.bounds) + halfW + 8.0;
    CGFloat maxX = CGRectGetMaxX(self.view.bounds) - halfW - 8.0;
    CGFloat minY = CGRectGetMinY(self.view.bounds) + halfH + 8.0;
    CGFloat maxY = CGRectGetMaxY(self.view.bounds) - halfH - 8.0;

    CGFloat nextX = MIN(MAX(minX, _panel.center.x + delta.x), maxX);
    CGFloat nextY = MIN(MAX(minY, _panel.center.y + delta.y), maxY);

    _panel.center = CGPointMake(nextX, nextY);
    [pan setTranslation:CGPointZero inView:self.view];
}

@end

@interface VietAnhMenuWindow : UIWindow
@end

@implementation VietAnhMenuWindow

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    VietAnhModVC *vc = (VietAnhModVC *)self.rootViewController;
    if (![vc isKindOfClass:[VietAnhModVC class]]) {
        return NO;
    }
    UIView *panel = [vc valueForKey:@"_panel"];
    if (![panel isKindOfClass:[UIView class]]) {
        return NO;
    }
    CGPoint localPt = [vc.view convertPoint:point toView:panel];
    return CGRectContainsPoint(panel.bounds, localPt);
}

@end

static VietAnhMenuWindow *gMenuWindow = nil;

static void PresentVietAnhModMenu(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gMenuWindow != nil) {
            return;
        }

        UIWindowScene *scene = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]]) {
                scene = (UIWindowScene *)s;
                break;
            }
        }

        VietAnhMenuWindow *win = scene
            ? [[VietAnhMenuWindow alloc] initWithWindowScene:scene]
            : [[VietAnhMenuWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

        win.windowLevel = UIWindowLevelStatusBar + 10.0;
        win.backgroundColor = [UIColor clearColor];
        win.rootViewController = [[VietAnhModVC alloc] init];
        win.hidden = NO;
        [win makeKeyAndVisible];
        gMenuWindow = win;
    });
}

__attribute__((constructor))
static void VietAnhModEntry(void) {
    dispatch_after(
        dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)),
        dispatch_get_main_queue(),
        ^{ PresentVietAnhModMenu(); }
    );
}
