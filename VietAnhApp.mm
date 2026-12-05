#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const kVAKeyPull = @"va_v2_pull";
static NSString *const kVAKeyOffset = @"va_v2_offset";
static NSString *const kVAKeyRefresh = @"va_v2_refresh";
static NSString *const kVAKeyNoVib = @"va_v2_novib";

@interface VietAnhMainVC : UIViewController <UITextFieldDelegate> {
    UIScrollView *_scroll;
    UILabel *_pullVal;
    UISlider *_pullSlider;
    UITextField *_offsetField;
    UISwitch *_refreshSw;
    UISwitch *_noVibSw;
    UILabel *_statusBox;
    CADisplayLink *_link;
}
@end

@implementation VietAnhMainVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.04 green:0.05 blue:0.09 alpha:1.0];

    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scroll.alwaysBounceVertical = YES;
    [self.view addSubview:_scroll];

    CGFloat w = CGRectGetWidth(self.view.bounds);
    CGFloat pad = 16.0;
    CGFloat cw = MAX(280.0, w - pad * 2.0);
    CGFloat y = 64.0;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 30)];
    title.text = @"VIETANH MENU • v2";
    title.textColor = [UIColor systemCyanColor];
    title.font = [UIFont monospacedSystemFontOfSize:19 weight:UIFontWeightBold];
    [_scroll addSubview:title];
    y += 32.0;

    UILabel *desc = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 36)];
    desc.text = @"App cấu hình độc lập: chỉnh thông số, lưu offset tham chiếu & preset.";
    desc.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.72];
    desc.font = [UIFont systemFontOfSize:13 weight:UIFontWeightRegular];
    desc.numberOfLines = 2;
    [_scroll addSubview:desc];
    y += 46.0;

    UIView *cardPull = [self cardWithFrame:CGRectMake(pad, y, cw, 106)];
    [_scroll addSubview:cardPull];

    UILabel *lblPull = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, 170, 22)];
    lblPull.text = @"Độ Nhạy / Kéo Tâm";
    lblPull.textColor = [UIColor whiteColor];
    lblPull.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [cardPull addSubview:lblPull];

    _pullVal = [[UILabel alloc] initWithFrame:CGRectMake(cw - 94, 12, 80, 22)];
    _pullVal.textAlignment = NSTextAlignmentRight;
    _pullVal.textColor = [UIColor systemTealColor];
    _pullVal.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
    [cardPull addSubview:_pullVal];

    _pullSlider = [[UISlider alloc] initWithFrame:CGRectMake(14, 48, cw - 28, 34)];
    _pullSlider.minimumValue = 0.0;
    _pullSlider.maximumValue = 100.0;
    _pullSlider.tintColor = [UIColor systemCyanColor];
    [_pullSlider addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [cardPull addSubview:_pullSlider];
    y += 120.0;

    UIView *cardOffset = [self cardWithFrame:CGRectMake(pad, y, cw, 102)];
    [_scroll addSubview:cardOffset];

    UILabel *lblOffset = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, cw - 28, 22)];
    lblOffset.text = @"Offset Tham Chiếu (VD: 0x01A2B3C4)";
    lblOffset.textColor = [UIColor whiteColor];
    lblOffset.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [cardOffset addSubview:lblOffset];

    _offsetField = [[UITextField alloc] initWithFrame:CGRectMake(14, 44, cw - 28, 40)];
    _offsetField.backgroundColor = [UIColor colorWithRed:0.09 green:0.11 blue:0.17 alpha:1.0];
    _offsetField.textColor = [UIColor whiteColor];
    _offsetField.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightMedium];
    _offsetField.layer.cornerRadius = 8.0;
    _offsetField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 40)];
    _offsetField.leftViewMode = UITextFieldViewModeAlways;
    _offsetField.returnKeyType = UIReturnKeyDone;
    _offsetField.delegate = self;
    [cardOffset addSubview:_offsetField];
    y += 116.0;

    UIView *cardToggles = [self cardWithFrame:CGRectMake(pad, y, cw, 112)];
    [_scroll addSubview:cardToggles];

    UILabel *lblRef = [[UILabel alloc] initWithFrame:CGRectMake(14, 16, cw - 86, 24)];
    lblRef.text = @"Fix Lag / Frame Loop";
    lblRef.textColor = [UIColor whiteColor];
    lblRef.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [cardToggles addSubview:lblRef];

    _refreshSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 65, 13, 51, 31)];
    _refreshSw.onTintColor = [UIColor systemTealColor];
    [_refreshSw addTarget:self action:@selector(refreshChanged:) forControlEvents:UIControlEventValueChanged];
    [cardToggles addSubview:_refreshSw];

    UILabel *lblVib = [[UILabel alloc] initWithFrame:CGRectMake(14, 62, cw - 86, 24)];
    lblVib.text = @"Fix Rung (Tắt rung phản hồi)";
    lblVib.textColor = [UIColor whiteColor];
    lblVib.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [cardToggles addSubview:lblVib];

    _noVibSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 65, 59, 51, 31)];
    _noVibSw.onTintColor = [UIColor systemTealColor];
    [cardToggles addSubview:_noVibSw];
    y += 128.0;

    UIButton *btnSave = [UIButton buttonWithType:UIButtonTypeSystem];
    btnSave.frame = CGRectMake(pad, y, cw, 46);
    btnSave.backgroundColor = [UIColor systemCyanColor];
    [btnSave setTitle:@"LƯU CẤU HÌNH" forState:UIControlStateNormal];
    [btnSave setTitleColor:[UIColor blackColor] forState:UIControlStateNormal];
    btnSave.titleLabel.font = [UIFont monospacedSystemFontOfSize:15 weight:UIFontWeightBold];
    btnSave.layer.cornerRadius = 10.0;
    [btnSave addTarget:self action:@selector(saveConfig) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:btnSave];
    y += 58.0;

    _statusBox = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 78)];
    _statusBox.backgroundColor = [UIColor colorWithRed:0.08 green:0.10 blue:0.15 alpha:1.0];
    _statusBox.textColor = [UIColor systemTealColor];
    _statusBox.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightMedium];
    _statusBox.numberOfLines = 4;
    _statusBox.layer.cornerRadius = 10.0;
    _statusBox.layer.masksToBounds = YES;
    [_scroll addSubview:_statusBox];
    y += 96.0;

    _scroll.contentSize = CGSizeMake(w, y);
    [self loadConfig];
}

- (UIView *)cardWithFrame:(CGRect)frame {
    UIView *v = [[UIView alloc] initWithFrame:frame];
    v.backgroundColor = [UIColor colorWithRed:0.08 green:0.10 blue:0.16 alpha:0.95];
    v.layer.cornerRadius = 12.0;
    v.layer.borderWidth = 1.0;
    v.layer.borderColor = [[UIColor systemCyanColor] colorWithAlphaComponent:0.35].CGColor;
    return v;
}

- (void)loadConfig {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    float pull = [ud objectForKey:kVAKeyPull] ? [ud floatForKey:kVAKeyPull] : 50.0;
    NSString *offset = [ud stringForKey:kVAKeyOffset] ?: @"0x00000000";
    BOOL ref = [ud boolForKey:kVAKeyRefresh];
    BOOL noVib = [ud boolForKey:kVAKeyNoVib];

    _pullSlider.value = pull;
    _pullVal.text = [NSString stringWithFormat:@"%.0f%%", pull];
    _offsetField.text = offset;
    _refreshSw.on = ref;
    _noVibSw.on = noVib;

    [self setDisplayLinkEnabled:ref];
    _statusBox.text = [NSString stringWithFormat:@"Đã tải: Thông số %.0f%% | Offset %@\nLoop: %@",
                       pull, offset, ref ? @"BẬT" : @"TẮT"];
}

- (void)setDisplayLinkEnabled:(BOOL)enabled {
    if (enabled) {
        if (!_link) {
            _link = [CADisplayLink displayLinkWithTarget:self selector:@selector(onTick)];
            if (@available(iOS 15.0, *)) {
                _link.preferredFrameRateRange = CAFrameRateRangeMake(60, 120, 120);
            }
            [_link addToRunLoop:[NSRunLoop mainRunLoop] forMode:NSRunLoopCommonModes];
        }
    } else {
        [_link invalidate];
        _link = nil;
    }
}

- (void)onTick {
}

- (void)triggerHaptic {
    if (_noVibSw.isOn) {
        return;
    }
    UIImpactFeedbackGenerator *gen = [[UIImpactFeedbackGenerator alloc] initWithStyle:UIImpactFeedbackStyleLight];
    [gen prepare];
    [gen impactOccurred];
}

- (void)sliderChanged:(UISlider *)sender {
    _pullVal.text = [NSString stringWithFormat:@"%.0f%%", sender.value];
}

- (void)refreshChanged:(UISwitch *)sender {
    [self setDisplayLinkEnabled:sender.isOn];
    [self triggerHaptic];
}

- (void)saveConfig {
    [self.view endEditing:YES];
    NSString *cleanOffset = [_offsetField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (cleanOffset.length == 0) {
        cleanOffset = @"0x00000000";
    }

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setFloat:_pullSlider.value forKey:kVAKeyPull];
    [ud setObject:cleanOffset forKey:kVAKeyOffset];
    [ud setBool:_refreshSw.isOn forKey:kVAKeyRefresh];
    [ud setBool:_noVibSw.isOn forKey:kVAKeyNoVib];
    [ud synchronize];

    [self triggerHaptic];
    _statusBox.text = [NSString stringWithFormat:@"Đã lưu cấu hình!\nThông số: %.0f%% | Offset: %@\nFix rung: %@",
                       _pullSlider.value, cleanOffset, _noVibSw.isOn ? @"Bật" : @"Tắt"];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

@end

@interface VietAnhScene : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation VietAnhScene

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    (void)session;
    (void)connectionOptions;
    if (![scene isKindOfClass:[UIWindowScene class]]) {
        return;
    }
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    self.window.rootViewController = [[VietAnhMainVC alloc] init];
    [self.window makeKeyAndVisible];
}

@end

@interface VietAnhAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation VietAnhAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)application;
    (void)launchOptions;
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options {
    (void)application;
    (void)options;
    UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:@"Default" sessionRole:connectingSceneSession.role];
    c.delegateClass = [VietAnhScene class];
    return c;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([VietAnhAppDelegate class]));
    }
}
