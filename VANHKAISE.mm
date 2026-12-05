#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const kVAKeyGameIdx     = @"va_v4_game_idx";
static NSString *const kVAKeyAimDragOn   = @"va_v4_aimdrag_on";
static NSString *const kVAKeyPowerVal    = @"va_v4_power_val";
static NSString *const kVAKeyOffsetHex   = @"va_v4_offset_hex";

@interface AimDragBundleVC : UIViewController <UITextFieldDelegate> {
    CAGradientLayer *_bgGrad;
    CAEmitterLayer *_particles;
    UIScrollView *_scroll;
    UISegmentedControl *_gameSeg;
    UISwitch *_aimDragSw;
    UISlider *_powerSlider;
    UILabel *_powerLbl;
    UITextField *_offsetField;
    UILabel *_pathLbl;
    UILabel *_statusLbl;
    NSArray<NSString *> *_gameBundles;
    NSArray<NSString *> *_gameSchemes;
}
@end

@implementation AimDragBundleVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.03 green:0.03 blue:0.08 alpha:1.0];
    _gameBundles = @[
        @"com.dts.freefiremax",
        @"com.dts.frefireth",
        @"freefirevn"
    ];
    _gameSchemes = @[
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
    CGFloat pad = 16.0;
    CGFloat cw = MAX(280.0, w - pad * 2.0);
    CGFloat y = 64.0;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 32)];
    title.text = @"VIETANH • AIMDRAG 3D";
    title.textColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    title.font = [UIFont monospacedSystemFontOfSize:20 weight:UIFontWeightBold];
    [_scroll addSubview:title];
    y += 40.0;

    // Chọn 1 trong 3 mục game
    UIView *cardGame = [self makeCard:CGRectMake(pad, y, cw, 98)];
    [_scroll addSubview:cardGame];

    UILabel *lblG = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, cw - 28, 22)];
    lblG.text = @"Mục Game (Bundle ID)";
    lblG.textColor = [UIColor whiteColor];
    lblG.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [cardGame addSubview:lblG];

    _gameSeg = [[UISegmentedControl alloc] initWithItems:@[@"freefiremax", @"frefireth", @"freefirevn"]];
    _gameSeg.frame = CGRectMake(14, 42, cw - 28, 36);
    [_gameSeg addTarget:self action:@selector(onSyncTriggered) forControlEvents:UIControlEventValueChanged];
    [cardGame addSubview:_gameSeg];
    y += 112.0;

    // Công tắc kích hoạt AimDrag + file
    UIView *cardSw = [self makeCard:CGRectMake(pad, y, cw, 64)];
    [_scroll addSubview:cardSw];

    UILabel *lblSw = [[UILabel alloc] initWithFrame:CGRectMake(14, 20, cw - 86, 24)];
    lblSw.text = @"Kích hoạt AimDrag & File";
    lblSw.textColor = [UIColor whiteColor];
    lblSw.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [cardSw addSubview:lblSw];

    _aimDragSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 65, 16, 51, 31)];
    _aimDragSw.onTintColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:1.0];
    [_aimDragSw addTarget:self action:@selector(onSyncTriggered) forControlEvents:UIControlEventValueChanged];
    [cardSw addSubview:_aimDragSw];
    y += 78.0;

    // Thanh mức AimDrag
    UIView *cardSl = [self makeCard:CGRectMake(pad, y, cw, 102)];
    [_scroll addSubview:cardSl];

    UILabel *lblP = [[UILabel alloc] initWithFrame:CGRectMake(14, 12, 160, 22)];
    lblP.text = @"Thông số AimDrag";
    lblP.textColor = [UIColor whiteColor];
    lblP.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [cardSl addSubview:lblP];

    _powerLbl = [[UILabel alloc] initWithFrame:CGRectMake(cw - 94, 12, 80, 22)];
    _powerLbl.textAlignment = NSTextAlignmentRight;
    _powerLbl.textColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    _powerLbl.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
    [cardSl addSubview:_powerLbl];

    _powerSlider = [[UISlider alloc] initWithFrame:CGRectMake(14, 48, cw - 28, 34)];
    _powerSlider.minimumValue = 0.0;
    _powerSlider.maximumValue = 100.0;
    _powerSlider.tintColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    [_powerSlider addTarget:self action:@selector(onSliderMoved) forControlEvents:UIControlEventValueChanged];
    [cardSl addSubview:_powerSlider];
    y += 116.0;

    // Ô Offset
    UIView *cardOff = [self makeCard:CGRectMake(pad, y, cw, 98)];
    [_scroll addSubview:cardOff];

    UILabel *lblO = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, cw - 28, 22)];
    lblO.text = @"Offset (VD: 0x01A2B3C4)";
    lblO.textColor = [UIColor whiteColor];
    lblO.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [cardOff addSubview:lblO];

    _offsetField = [[UITextField alloc] initWithFrame:CGRectMake(14, 42, cw - 28, 38)];
    _offsetField.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.14 alpha:0.95];
    _offsetField.textColor = [UIColor whiteColor];
    _offsetField.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightMedium];
    _offsetField.layer.cornerRadius = 8.0;
    _offsetField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 10, 38)];
    _offsetField.leftViewMode = UITextFieldViewModeAlways;
    _offsetField.returnKeyType = UIReturnKeyDone;
    _offsetField.delegate = self;
    [cardOff addSubview:_offsetField];
    y += 112.0;

    // Nút lưu & thử mở mục game đã chọn
    UIButton *btnSave = [UIButton buttonWithType:UIButtonTypeSystem];
    btnSave.frame = CGRectMake(pad, y, cw, 44);
    btnSave.backgroundColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    [btnSave setTitle:@"LƯU & KÍCH HOẠT FILE" forState:UIControlStateNormal];
    [btnSave setTitleColor:[UIColor colorWithRed:0.04 green:0.04 blue:0.10 alpha:1.0] forState:UIControlStateNormal];
    btnSave.titleLabel.font = [UIFont monospacedSystemFontOfSize:14 weight:UIFontWeightBold];
    btnSave.layer.cornerRadius = 10.0;
    [btnSave addTarget:self action:@selector(onSyncTriggered) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:btnSave];
    y += 54.0;

    UIButton *btnLaunch = [UIButton buttonWithType:UIButtonTypeSystem];
    btnLaunch.frame = CGRectMake(pad, y, cw, 42);
    btnLaunch.backgroundColor = [UIColor colorWithRed:0.16 green:0.08 blue:0.28 alpha:0.92];
    [btnLaunch setTitle:@"MỞ MỤC GAME ĐÃ CHỌN" forState:UIControlStateNormal];
    [btnLaunch setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    btnLaunch.titleLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    btnLaunch.layer.cornerRadius = 10.0;
    btnLaunch.layer.borderWidth = 1.0;
    btnLaunch.layer.borderColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:0.8].CGColor;
    [btnLaunch addTarget:self action:@selector(onLaunchSelectedGame) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:btnLaunch];
    y += 54.0;

    _pathLbl = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 74)];
    _pathLbl.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.14 alpha:0.88];
    _pathLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85];
    _pathLbl.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    _pathLbl.numberOfLines = 4;
    _pathLbl.layer.cornerRadius = 10.0;
    _pathLbl.layer.masksToBounds = YES;
    [_scroll addSubview:_pathLbl];
    y += 86.0;

    _statusLbl = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 82)];
    _statusLbl.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.14 alpha:0.88];
    _statusLbl.textColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
    _statusLbl.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightMedium];
    _statusLbl.numberOfLines = 4;
    _statusLbl.layer.cornerRadius = 10.0;
    _statusLbl.layer.masksToBounds = YES;
    [_scroll addSubview:_statusLbl];
    y += 100.0;

    _scroll.contentSize = CGSizeMake(w, y);
    [self loadInitialState];
}

- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    _bgGrad.frame = self.view.bounds;
    _particles.frame = self.view.bounds;
    _particles.emitterPosition = CGPointMake(CGRectGetMidX(self.view.bounds), CGRectGetMidY(self.view.bounds));
    _particles.emitterSize = CGSizeMake(CGRectGetWidth(self.view.bounds), CGRectGetHeight(self.view.bounds));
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

    CABasicAnimation *a1 = [CABasicAnimation animationWithKeyPath:@"startPoint"];
    a1.fromValue = [NSValue valueWithCGPoint:CGPointMake(0.0, 0.0)];
    a1.toValue = [NSValue valueWithCGPoint:CGPointMake(0.85, 0.25)];
    a1.duration = 6.0;
    a1.autoreverses = YES;
    a1.repeatCount = HUGE_VALF;
    [_bgGrad addAnimation:a1 forKey:@"gradStart"];

    UIGraphicsBeginImageContextWithOptions(CGSizeMake(14, 14), NO, 0.0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGContextSetFillColorWithColor(ctx, [UIColor whiteColor].CGColor);
    CGContextFillEllipseInRect(ctx, CGRectMake(2, 2, 10, 10));
    UIImage *dot = UIGraphicsGetImageFromCurrentImageContext();
    UIGraphicsEndImageContext();

    CAEmitterCell *cell = [CAEmitterCell emitterCell];
    cell.contents = (id)dot.CGImage;
    cell.birthRate = 18.0;
    cell.lifetime = 5.5;
    cell.velocity = 26.0;
    cell.velocityRange = 16.0;
    cell.emissionRange = M_PI * 2.0;
    cell.scale = 0.35;
    cell.scaleRange = 0.35;
    cell.alphaSpeed = -0.18;
    cell.color = [UIColor colorWithRed:0.35 green:0.92 blue:1.0 alpha:0.85].CGColor;

    _particles = [CAEmitterLayer layer];
    _particles.frame = self.view.bounds;
    _particles.emitterShape = kCAEmitterLayerRectangle;
    _particles.emitterCells = @[cell];
    [self.view.layer insertSublayer:_particles above:_bgGrad];
}

- (UIView *)makeCard:(CGRect)frame {
    UIView *v = [[UIView alloc] initWithFrame:frame];
    v.backgroundColor = [UIColor colorWithRed:0.08 green:0.09 blue:0.18 alpha:0.78];
    v.layer.cornerRadius = 12.0;
    v.layer.borderWidth = 1.0;
    v.layer.borderColor = [UIColor colorWithRed:0.35 green:0.85 blue:1.0 alpha:0.42].CGColor;
    return v;
}

- (NSString *)selectedBundleId {
    NSInteger idx = _gameSeg.selectedSegmentIndex;
    if (idx < 0 || idx >= (NSInteger)_gameBundles.count) {
        idx = 0;
    }
    return _gameBundles[(NSUInteger)idx];
}

- (NSString *)selectedScheme {
    NSInteger idx = _gameSeg.selectedSegmentIndex;
    if (idx < 0 || idx >= (NSInteger)_gameSchemes.count) {
        idx = 0;
    }
    return _gameSchemes[(NSUInteger)idx];
}

- (NSString *)avatarFolderPath {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    return [docs stringByAppendingPathComponent:@"contencache/Compulsory/ios/gameassetbundles/avatar"];
}

- (NSString *)profileFilePath {
    return [[self avatarFolderPath] stringByAppendingPathComponent:@"asset_profile.dat"];
}

- (void)loadInitialState {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSInteger idx = [ud integerForKey:kVAKeyGameIdx];
    if (idx < 0 || idx >= (NSInteger)_gameBundles.count) {
        idx = 0;
    }
    BOOL on = [ud boolForKey:kVAKeyAimDragOn];
    float powVal = [ud objectForKey:kVAKeyPowerVal] ? [ud floatForKey:kVAKeyPowerVal] : 50.0;
    NSString *off = [ud stringForKey:kVAKeyOffsetHex] ?: @"0x00000000";

    _gameSeg.selectedSegmentIndex = idx;
    _aimDragSw.on = on;
    _powerSlider.value = powVal;
    _powerLbl.text = [NSString stringWithFormat:@"%.0f%%", powVal];
    _offsetField.text = off;
    [self syncStateAndFile];
}

- (void)onSliderMoved {
    _powerLbl.text = [NSString stringWithFormat:@"%.0f%%", _powerSlider.value];
    [self syncStateAndFile];
}

- (void)onSyncTriggered {
    [self.view endEditing:YES];
    [self syncStateAndFile];
}

- (void)syncStateAndFile {
    NSString *bundle = [self selectedBundleId];
    NSString *dir = [self avatarFolderPath];
    NSString *file = [self profileFilePath];
    NSFileManager *fm = [NSFileManager defaultManager];
    NSError *err = nil;

    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&err];

    NSString *cleanOff = [_offsetField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]];
    if (cleanOff.length == 0) {
        cleanOff = @"0x00000000";
    }
    _offsetField.text = cleanOff;

    BOOL active = _aimDragSw.isOn;
    if (active) {
        NSString *payload = [NSString stringWithFormat:@"bundle=%@\nenabled=1\npower=%.0f\noffset=%@\n",
                             bundle, _powerSlider.value, cleanOff];
        [payload writeToFile:file atomically:YES encoding:NSUTF8StringEncoding error:&err];
    } else if ([fm fileExistsAtPath:file]) {
        [fm removeItemAtPath:file error:&err];
    }

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:_gameSeg.selectedSegmentIndex forKey:kVAKeyGameIdx];
    [ud setBool:active forKey:kVAKeyAimDragOn];
    [ud setFloat:_powerSlider.value forKey:kVAKeyPowerVal];
    [ud setObject:cleanOff forKey:kVAKeyOffsetHex];
    [ud synchronize];

    _pathLbl.text = [NSString stringWithFormat:@"Đích nội bộ app:\n%@", file];
    _statusLbl.text = [NSString stringWithFormat:@"Mục: %@\nTrạng thái: %@ (%.0f%%)\nFile: %@",
                       bundle,
                       active ? @"ĐÃ BẬT" : @"ĐÃ TẮT",
                       _powerSlider.value,
                       [fm fileExistsAtPath:file] ? @"ĐÃ KÍCH HOẠT" : @"ĐÃ GỠ"];
}

- (void)onLaunchSelectedGame {
    NSURL *url = [NSURL URLWithString:[self selectedScheme]];
    if (!url) {
        return;
    }
    [[UIApplication sharedApplication] openURL:url options:@{} completionHandler:^(BOOL success) {
        if (!success) {
            dispatch_async(dispatch_get_main_queue(), ^{
                self->_statusLbl.text = [NSString stringWithFormat:@"Mục: %@\nKhông mở trực tiếp được từ app riêng (iOS giới hạn sandbox/scheme).", [self selectedBundleId]];
            });
        }
    }];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    return YES;
}

@end

@interface AimDragBundleScene : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation AimDragBundleScene

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    (void)session;
    (void)connectionOptions;
    if (![scene isKindOfClass:[UIWindowScene class]]) {
        return;
    }
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    self.window.rootViewController = [[AimDragBundleVC alloc] init];
    [self.window makeKeyAndVisible];
}

@end

@interface AimDragBundleAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation AimDragBundleAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)application;
    (void)launchOptions;
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options {
    (void)application;
    (void)options;
    UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:@"Default" sessionRole:connectingSceneSession.role];
    c.delegateClass = [AimDragBundleScene class];
    return c;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AimDragBundleAppDelegate class]));
    }
}
