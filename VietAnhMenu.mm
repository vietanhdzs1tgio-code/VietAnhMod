#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

@interface VietAnhMenu : NSObject
+ (instancetype)shared;
- (void)installOverlaySafe;
- (void)togglePanel;
- (void)handlePan:(UIPanGestureRecognizer *)gesture;
- (void)radiusChanged:(UISlider *)slider;
- (void)toggleOption:(UIButton *)button;
@end

@interface VietAnhPassThroughWindow : UIWindow
@property (nonatomic, weak) UIView *interactiveBubble;
@property (nonatomic, weak) UIView *interactivePanel;
@end

@implementation VietAnhPassThroughWindow

- (BOOL)pointInside:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.interactiveBubble && !self.interactiveBubble.hidden) {
        CGPoint pBubble = [self convertPoint:point toView:self.interactiveBubble];
        if ([self.interactiveBubble pointInside:pBubble withEvent:event]) {
            return YES;
        }
    }
    if (self.interactivePanel && !self.interactivePanel.hidden) {
        CGPoint pPanel = [self convertPoint:point toView:self.interactivePanel];
        if ([self.interactivePanel pointInside:pPanel withEvent:event]) {
            return YES;
        }
    }
    return NO;
}

@end

@interface VietAnhMenu ()
@property (nonatomic, strong, nullable) VietAnhPassThroughWindow *overlayWindow;
@property (nonatomic, strong, nullable) UIButton *bubbleButton;
@property (nonatomic, strong, nullable) UIView *menuPanel;
@property (nonatomic, strong, nullable) CAShapeLayer *circleLayer;
@property (nonatomic, assign) CGFloat circleRadius;
@property (nonatomic, assign) CGPoint dragStartCenter;
@property (nonatomic, assign) BOOL didDrag;
@end

@implementation VietAnhMenu

+ (instancetype)shared {
    static VietAnhMenu *instance = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        instance = [[VietAnhMenu alloc] init];
        instance.circleRadius = 85.0;
    });
    return instance;
}

- (void)updateCirclePreview {
    if (!self.circleLayer || !self.overlayWindow) return;
    CGPoint center = CGPointMake(CGRectGetMidX(self.overlayWindow.bounds),
                                 CGRectGetMidY(self.overlayWindow.bounds));
    UIBezierPath *path = [UIBezierPath bezierPathWithArcCenter:center
                                                        radius:self.circleRadius
                                                    startAngle:0
                                                      endAngle:M_PI * 2
                                                     clockwise:YES];
    self.circleLayer.path = path.CGPath;
}

- (void)positionPanelNearBubble {
    if (!self.menuPanel || !self.bubbleButton || !self.overlayWindow) return;

    CGRect bounds = self.overlayWindow.bounds;
    CGPoint bCenter = self.bubbleButton.center;
    CGFloat panelW = self.menuPanel.bounds.size.width;
    CGFloat panelH = self.menuPanel.bounds.size.height;

    CGFloat x = bCenter.x + 34.0;
    if (x + panelW > bounds.size.width - 10.0) {
        x = bCenter.x - 34.0 - panelW;
    }
    x = MAX(10.0, MIN(bounds.size.width - panelW - 10.0, x));

    CGFloat y = bCenter.y - panelH * 0.5;
    y = MAX(10.0, MIN(bounds.size.height - panelH - 10.0, y));

    self.menuPanel.frame = CGRectMake(x, y, panelW, panelH);
}

- (void)installOverlaySafe {
    void (^buildBlock)(void) = ^{
        @try {
            if (self.overlayWindow) return;

            UIWindowScene *activeScene = nil;
            for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
                if ([scene isKindOfClass:[UIWindowScene class]] &&
                    scene.activationState == UISceneActivationStateForegroundActive) {
                    activeScene = (UIWindowScene *)scene;
                    break;
                }
            }

            CGRect screenBounds = [UIScreen mainScreen].bounds;
            VietAnhPassThroughWindow *win = nil;
            if (activeScene) {
                win = [[VietAnhPassThroughWindow alloc] initWithWindowScene:activeScene];
                win.frame = screenBounds;
            } else {
                win = [[VietAnhPassThroughWindow alloc] initWithFrame:screenBounds];
            }

            win.windowLevel = UIWindowLevelNormal + 50;
            win.backgroundColor = [UIColor clearColor];
            win.hidden = NO;

            CAShapeLayer *ring = [CAShapeLayer layer];
            ring.strokeColor = [UIColor colorWithRed:0.0 green:0.95 blue:1.0 alpha:0.85].CGColor;
            ring.fillColor = [UIColor colorWithRed:0.0 green:0.95 blue:1.0 alpha:0.06].CGColor;
            ring.lineWidth = 1.5;
            [win.layer addSublayer:ring];
            self.circleLayer = ring;

            CGFloat bubbleSize = 44.0;
            UIButton *bubble = [UIButton buttonWithType:UIButtonTypeSystem];
            bubble.frame = CGRectMake(24, 120, bubbleSize, bubbleSize);
            bubble.layer.cornerRadius = bubbleSize * 0.5;
            bubble.clipsToBounds = YES;
            bubble.backgroundColor = [UIColor colorWithRed:0.06 green:0.08 blue:0.13 alpha:0.92];
            bubble.layer.borderWidth = 1.5;
            bubble.layer.borderColor = [UIColor colorWithRed:0.0 green:0.95 blue:1.0 alpha:0.9].CGColor;
            bubble.titleLabel.font = [UIFont boldSystemFontOfSize:10];
            [bubble setTitle:@"VA" forState:UIControlStateNormal];
            [bubble setTitleColor:[UIColor cyanColor] forState:UIControlStateNormal];
            [bubble addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];

            UIPanGestureRecognizer *panBubble = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                                      action:@selector(handlePan:)];
            [bubble addGestureRecognizer:panBubble];
            [win addSubview:bubble];
            self.bubbleButton = bubble;
            win.interactiveBubble = bubble;

            UIView *panel = [[UIView alloc] initWithFrame:CGRectMake(76, 120, 232, 232)];
            panel.backgroundColor = [UIColor colorWithRed:0.09 green:0.10 blue:0.15 alpha:0.95];
            panel.layer.cornerRadius = 12;
            panel.layer.borderWidth = 1.0;
            panel.layer.borderColor = [UIColor colorWithRed:0.45 green:0.20 blue:0.95 alpha:0.75].CGColor;
            panel.hidden = YES;

            UILabel *header = [[UILabel alloc] initWithFrame:CGRectMake(12, 8, 208, 22)];
            header.text = @"VIETANH • KEO DE DI CHUYEN";
            header.textColor = [UIColor colorWithWhite:0.85 alpha:1.0];
            header.font = [UIFont boldSystemFontOfSize:10];
            header.textAlignment = NSTextAlignmentCenter;
            header.userInteractionEnabled = YES;
            UIPanGestureRecognizer *panPanel = [[UIPanGestureRecognizer alloc] initWithTarget:self
                                                                                     action:@selector(handlePan:)];
            [header addGestureRecognizer:panPanel];
            [panel addSubview:header];

            UISlider *slider = [[UISlider alloc] initWithFrame:CGRectMake(14, 34, 204, 26)];
            slider.minimumValue = 20.0;
            slider.maximumValue = 220.0;
            slider.value = self.circleRadius;
            slider.minimumTrackTintColor = [UIColor cyanColor];
            [slider addTarget:self action:@selector(radiusChanged:) forControlEvents:UIControlEventValueChanged];
            [panel addSubview:slider];

            NSArray<NSString *> *items = @[@"ESP Ring", @"Aim Head", @"Aim Body", @"Guard Mode"];
            for (NSInteger i = 0; i < (NSInteger)items.count; i++) {
                UIButton *opt = [UIButton buttonWithType:UIButtonTypeCustom];
                opt.frame = CGRectMake(14, 68 + i * 38, 204, 32);
                opt.backgroundColor = [UIColor colorWithRed:0.16 green:0.17 blue:0.24 alpha:0.95];
                opt.layer.cornerRadius = 7;
                opt.titleLabel.font = [UIFont boldSystemFontOfSize:12];
                [opt setTitle:[NSString stringWithFormat:@"%@ : OFF", items[i]] forState:UIControlStateNormal];
                [opt setTitle:[NSString stringWithFormat:@"%@ : ON", items[i]] forState:UIControlStateSelected];
                [opt setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
                [opt setTitleColor:[UIColor colorWithRed:0.2 green:1.0 blue:0.6 alpha:1.0] forState:UIControlStateSelected];
                [opt addTarget:self action:@selector(toggleOption:) forControlEvents:UIControlEventTouchUpInside];
                [panel addSubview:opt];
            }

            [win addSubview:panel];
            self.menuPanel = panel;
            win.interactivePanel = panel;
            self.overlayWindow = win;
            [self updateCirclePreview];
        } @catch (__unused NSException *ex) {
        }
    };

    if ([NSThread isMainThread]) {
        buildBlock();
    } else {
        dispatch_async(dispatch_get_main_queue(), buildBlock);
    }
}

- (void)togglePanel {
    if (self.didDrag) {
        self.didDrag = NO;
        return;
    }
    BOOL nextHidden = !self.menuPanel.hidden;
    if (!nextHidden) {
        [self positionPanelNearBubble];
    }
    self.menuPanel.hidden = nextHidden;
}

- (void)handlePan:(UIPanGestureRecognizer *)gesture {
    UIView *target = ([gesture.view isKindOfClass:[UIButton class]]) ? gesture.view : self.menuPanel;
    if (!target || !self.overlayWindow) return;

    CGPoint translation = [gesture translationInView:self.overlayWindow];
    if (gesture.state == UIGestureRecognizerStateBegan) {
        self.dragStartCenter = target.center;
        self.didDrag = NO;
    } else if (gesture.state == UIGestureRecognizerStateChanged) {
        if (hypot(translation.x, translation.y) > 4.0) {
            self.didDrag = YES;
        }
        CGFloat newX = self.dragStartCenter.x + translation.x;
        CGFloat newY = self.dragStartCenter.y + translation.y;

        CGFloat halfW = target.bounds.size.width * 0.5;
        CGFloat halfH = target.bounds.size.height * 0.5;
        CGRect bounds = self.overlayWindow.bounds;

        newX = MAX(halfW + 6, MIN(bounds.size.width - halfW - 6, newX));
        newY = MAX(halfH + 6, MIN(bounds.size.height - halfH - 6, newY));
        target.center = CGPointMake(newX, newY);

        if (target == self.bubbleButton && !self.menuPanel.hidden) {
            [self positionPanelNearBubble];
        }
    } else if (gesture.state == UIGestureRecognizerStateEnded ||
               gesture.state == UIGestureRecognizerStateCancelled) {
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.05 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            self.didDrag = NO;
        });
    }
}

- (void)radiusChanged:(UISlider *)slider {
    self.circleRadius = slider.value;
    [self updateCirclePreview];
}

- (void)toggleOption:(UIButton *)button {
    button.selected = !button.selected;
    button.backgroundColor = button.selected
        ? [UIColor colorWithRed:0.10 green:0.35 blue:0.28 alpha:0.95]
        : [UIColor colorWithRed:0.16 green:0.17 blue:0.24 alpha:0.95];
}

@end

__attribute__((constructor))
static void vietAnhMenuEntry(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[VietAnhMenu shared] installOverlaySafe];
    });
}
