#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>

@interface VietAnhMenuVC : UIViewController {
    UIView *_card;
    UIStackView *_list;
    BOOL _collapsed;
    BOOL _s1;
    BOOL _s2;
    BOOL _s3;
    BOOL _s4;
}
@end

@implementation VietAnhMenuVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];

    _card = [[UIView alloc] initWithFrame:CGRectMake(16, 80, 272, 260)];
    _card.backgroundColor = [UIColor colorWithRed:0.07 green:0.08 blue:0.12 alpha:0.94];
    _card.layer.cornerRadius = 14.0;
    _card.layer.borderWidth = 1.0;
    _card.layer.borderColor = [[UIColor systemCyanColor] colorWithAlphaComponent:0.5].CGColor;

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [_card addGestureRecognizer:pan];
    [self.view addSubview:_card];

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, 160, 22)];
    title.text = @"VIETANH MENU";
    title.textColor = [UIColor whiteColor];
    title.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    [_card addSubview:title];

    UIButton *miniBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    miniBtn.frame = CGRectMake(198, 10, 60, 26);
    [miniBtn setTitle:@"Thu gọn" forState:UIControlStateNormal];
    [miniBtn setTitleColor:[UIColor systemCyanColor] forState:UIControlStateNormal];
    miniBtn.titleLabel.font = [UIFont systemFontOfSize:12 weight:UIFontWeightSemibold];
    [miniBtn addTarget:self action:@selector(toggleCollapse) forControlEvents:UIControlEventTouchUpInside];
    [_card addSubview:miniBtn];

    _list = [[UIStackView alloc] initWithFrame:CGRectMake(14, 44, 244, 200)];
    _list.axis = UILayoutConstraintAxisVertical;
    _list.spacing = 8;
    _list.distribution = UIStackViewDistributionFillEqually;
    [_card addSubview:_list];

    NSArray<NSString *> *names = @[
        @"AimKill 0.5s",
        @"Bay AutoKill",
        @"Thiên Không AutoKill",
        @"Chống Văng Giao Diện"
    ];

    for (NSInteger i = 0; i < (NSInteger)names.count; i++) {
        UIView *row = [[UIView alloc] init];
        row.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.05];
        row.layer.cornerRadius = 10.0;

        UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 11, 172, 20)];
        lbl.text = names[i];
        lbl.textColor = [UIColor whiteColor];
        lbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
        [row addSubview:lbl];

        UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(186, 5, 51, 31)];
        sw.tag = i;
        sw.onTintColor = [UIColor systemTealColor];
        if (i == 3) {
            _s4 = YES;
            sw.on = YES;
        }
        [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
        [row addSubview:sw];

        [_list addArrangedSubview:row];
    }
}

- (void)switchChanged:(UISwitch *)sender {
    BOOL val = sender.isOn;
    switch (sender.tag) {
        case 0: _s1 = val; break;
        case 1: _s2 = val; break;
        case 2: _s3 = val; break;
        case 3: _s4 = val; break;
        default: break;
    }
}

- (void)toggleCollapse {
    _collapsed = !_collapsed;
    _list.hidden = _collapsed;
    CGRect f = _card.frame;
    f.size.height = _collapsed ? 46 : 260;
    _card.frame = f;
}

- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    CGPoint delta = [gesture translationInView:self.view];
    CGFloat halfW = _card.bounds.size.width / 2.0;
    CGFloat halfH = _card.bounds.size.height / 2.0;

    CGFloat minX = CGRectGetMinX(self.view.bounds) + halfW + 8.0;
    CGFloat maxX = CGRectGetMaxX(self.view.bounds) - halfW - 8.0;
    CGFloat minY = CGRectGetMinY(self.view.bounds) + halfH + 8.0;
    CGFloat maxY = CGRectGetMaxY(self.view.bounds) - halfH - 8.0;

    CGFloat nextX = MIN(MAX(minX, _card.center.x + delta.x), maxX);
    CGFloat nextY = MIN(MAX(minY, _card.center.y + delta.y), maxY);

    _card.center = CGPointMake(nextX, nextY);
    [gesture setTranslation:CGPointZero inView:self.view];
}

@end

@interface VietAnhOverlayWindow : UIWindow
@end

@implementation VietAnhOverlayWindow

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    VietAnhMenuVC *vc = (VietAnhMenuVC *)self.rootViewController;
    if (![vc isKindOfClass:[VietAnhMenuVC class]]) {
        return NO;
    }
    UIView *card = [vc valueForKey:@"_card"];
    if (![card isKindOfClass:[UIView class]]) {
        return NO;
    }
    CGPoint pt = [vc.view convertPoint:point toView:card];
    return CGRectContainsPoint(card.bounds, pt);
}

@end

static VietAnhOverlayWindow *gOverlayWindow = nil;

static void PresentVietAnhMenu(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gOverlayWindow != nil) {
            return;
        }

        UIWindowScene *activeScene = nil;
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]] &&
                (scene.activationState == UISceneActivationStateForegroundActive ||
                 scene.activationState == UISceneActivationStateForegroundInactive)) {
                activeScene = (UIWindowScene *)scene;
                break;
            }
        }

        VietAnhOverlayWindow *win = nil;
        if (activeScene != nil) {
            win = [[VietAnhOverlayWindow alloc] initWithWindowScene:activeScene];
        } else {
            win = [[VietAnhOverlayWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];
        }

        win.windowLevel = UIWindowLevelStatusBar + 10.0;
        win.backgroundColor = [UIColor clearColor];
        win.rootViewController = [[VietAnhMenuVC alloc] init];
        win.hidden = NO;
        [win makeKeyAndVisible];
        gOverlayWindow = win;
    });
}

__attribute__((constructor))
static void OnVietAnhDylibLoaded(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        PresentVietAnhMenu();
    });
}
