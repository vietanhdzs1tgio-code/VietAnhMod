#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const kVAKeyPatchGameIdx = @"va_patch_game_idx";
static NSString *const kVAKeyPatchEnabled = @"va_patch_enabled";

@interface AimDragPatchVC : UIViewController {
    CAGradientLayer *_bgGrad;
    CAEmitterLayer *_particles;
    UIScrollView *_scroll;
    UISegmentedControl *_gameSeg;
    UISwitch *_patchSw;
    UILabel *_pathLbl;
    UILabel *_logLbl;
    NSArray<NSString *> *_bundles;
}
@end

@implementation AimDragPatchVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.03 green:0.03 blue:0.08 alpha:1.0];
    _bundles = @[
        @"com.dts.freefiremax",
        @"com.dts.frefireth",
        @"freefirevn"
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
    title.text = @"VIETANH • HEX PATCH 3D";
    title.textColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    title.font = [UIFont monospacedSystemFontOfSize:20 weight:UIFontWeightBold];
    [_scroll addSubview:title];
    y += 40.0;

    UIView *cardGame = [self makeCard:CGRectMake(pad, y, cw, 96)];
    [_scroll addSubview:cardGame];

    UILabel *lblG = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, cw - 28, 22)];
    lblG.text = @"Mục Game";
    lblG.textColor = [UIColor whiteColor];
    lblG.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [cardGame addSubview:lblG];

    _gameSeg = [[UISegmentedControl alloc] initWithItems:@[@"freefiremax", @"frefireth", @"freefirevn"]];
    _gameSeg.frame = CGRectMake(14, 42, cw - 28, 36);
    [_gameSeg addTarget:self action:@selector(onSync) forControlEvents:UIControlEventValueChanged];
    [cardGame addSubview:_gameSeg];
    y += 110.0;

    UIView *cardSw = [self makeCard:CGRectMake(pad, y, cw, 64)];
    [_scroll addSubview:cardSw];

    UILabel *lblSw = [[UILabel alloc] initWithFrame:CGRectMake(14, 20, cw - 86, 24)];
    lblSw.text = @"Bật / Tắt AimDrag & Patch";
    lblSw.textColor = [UIColor whiteColor];
    lblSw.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [cardSw addSubview:lblSw];

    _patchSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 65, 16, 51, 31)];
    _patchSw.onTintColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:1.0];
    [_patchSw addTarget:self action:@selector(onSync) forControlEvents:UIControlEventValueChanged];
    [cardSw addSubview:_patchSw];
    y += 78.0;

    UIButton *btnRun = [UIButton buttonWithType:UIButtonTypeSystem];
    btnRun.frame = CGRectMake(pad, y, cw, 44);
    btnRun.backgroundColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    [btnRun setTitle:@"ÁP DỤNG PATCH (0x7148 & 0xA3A0)" forState:UIControlStateNormal];
    [btnRun setTitleColor:[UIColor colorWithRed:0.04 green:0.04 blue:0.10 alpha:1.0] forState:UIControlStateNormal];
    btnRun.titleLabel.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightBold];
    btnRun.layer.cornerRadius = 10.0;
    [btnRun addTarget:self action:@selector(onSync) forControlEvents:UIControlEventTouchUpInside];
    [_scroll addSubview:btnRun];
    y += 56.0;

    _pathLbl = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 78)];
    _pathLbl.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.14 alpha:0.88];
    _pathLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.85];
    _pathLbl.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    _pathLbl.numberOfLines = 4;
    _pathLbl.layer.cornerRadius = 10.0;
    _pathLbl.layer.masksToBounds = YES;
    [_scroll addSubview:_pathLbl];
    y += 90.0;

    _logLbl = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 92)];
    _logLbl.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.14 alpha:0.88];
    _logLbl.textColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
    _logLbl.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightMedium];
    _logLbl.numberOfLines = 5;
    _logLbl.layer.cornerRadius = 10.0;
    _logLbl.layer.masksToBounds = YES;
    [_scroll addSubview:_logLbl];
    y += 110.0;

    _scroll.contentSize = CGSizeMake(w, y);

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSInteger idx = [ud integerForKey:kVAKeyPatchGameIdx];
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    _gameSeg.selectedSegmentIndex = idx;
    _patchSw.on = [ud boolForKey:kVAKeyPatchEnabled];
    [self applyState];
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

- (NSString *)avatarDirPath {
    NSString *docs = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    return [docs stringByAppendingPathComponent:@"contencache/Compulsory/ios/gameassetbundles/avatar"];
}

- (NSString *)targetAssetPath {
    return [[self avatarDirPath] stringByAppendingPathComponent:@"assetindexer.U6Zffc4YIR3DslNj3cXvYGAqz58~3D"];
}

- (NSData *)orig7148 {
    static const uint8_t b[] = {
        0x31, 0x69, 0x74, 0xEB, 0x4C, 0x7B, 0x5A, 0xBD,
        0x0A, 0x57, 0x66, 0xBB, 0x1E, 0x21, 0x48, 0xBA,
        0x2A, 0xC2, 0xCF, 0x3B, 0x96, 0xFB, 0x28, 0x3D,
        0xE8, 0xB1, 0x17, 0xBD, 0xE3, 0x99, 0x7F, 0x3F,
        0x04, 0x00, 0x80, 0x3F, 0x01, 0x00, 0x80, 0x3F,
        0xFC, 0xFF, 0x7F, 0x3F, 0x10, 0x00, 0x00, 0x00,
        0x62, 0x6F, 0x6E, 0x65, 0x5F, 0x4C, 0x65, 0x66,
        0x74, 0x5F, 0x57, 0x65, 0x61, 0x70, 0x6F, 0x6E,
        0x23, 0xAA, 0xA6, 0xB8, 0x46, 0x0A, 0xCD, 0x70
    };
    return [NSData dataWithBytes:b length:sizeof(b)];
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

- (NSData *)origA3A0 {
    static const uint8_t b[] = {
        0x55, 0x17, 0xF9, 0xB4, 0x31, 0x69, 0x74, 0xEB,
        0x47, 0x7B, 0x5A, 0xBD, 0xAE, 0x57, 0x66, 0xBB,
        0x5C, 0x1F, 0x48, 0xBA, 0x1B, 0xC0, 0xCF, 0x3B,
        0x9C, 0xFB, 0x28, 0x3D, 0xA2, 0xB1, 0x17, 0xBD,
        0xE4, 0x99, 0x7F, 0x3F, 0x04, 0x00, 0x80, 0x3F,
        0x00, 0x00, 0x80, 0x3F, 0xFE, 0xFF, 0x7F, 0x3F,
        0x10, 0x00, 0x00, 0x00, 0x62, 0x6F, 0x6E, 0x65,
        0x5F, 0x4C, 0x65, 0x66, 0x74, 0x5F, 0x57, 0x65,
        0x61, 0x70, 0x6F, 0x6E, 0x23, 0xAA, 0xA6, 0xB8,
        0x46, 0x0A, 0xCD, 0x70, 0x85, 0x98, 0x03, 0xBE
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
    if (off + bytes.length > buf.length) {
        NSUInteger need = off + bytes.length - buf.length;
        [buf increaseLengthBy:need];
    }
    [buf replaceBytesInRange:NSMakeRange(off, bytes.length) withBytes:bytes.bytes];
}

- (void)onSync {
    [self applyState];
}

- (void)applyState {
    NSInteger idx = _gameSeg.selectedSegmentIndex;
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    NSString *bundle = _bundles[(NSUInteger)idx];
    BOOL enabled = _patchSw.isOn;

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dir = [self avatarDirPath];
    NSString *file = [self targetAssetPath];
    NSError *err = nil;
    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&err];

    NSString *info = @"";
    if (enabled) {
        NSMutableData *buf = [fm fileExistsAtPath:file]
            ? [[NSMutableData alloc] initWithContentsOfFile:file]
            : [[NSMutableData alloc] initWithLength:0xA3A0 + [self patchA3A0].length];
        if (!buf) {
            buf = [[NSMutableData alloc] initWithLength:0xA3A0 + [self patchA3A0].length];
        }
        [self writeBytes:[self patch7148] atOffset:0x7148 toBuffer:buf];
        [self writeBytes:[self patchA3A0] atOffset:0xA3A0 toBuffer:buf];
        BOOL ok = [buf writeToFile:file atomically:YES];
        info = [NSString stringWithFormat:@"Game: %@\nTrạng thái: BẬT (0x7148 & 0xA3A0)\nGhi file: %@ (%lu bytes)",
                bundle, ok ? @"THÀNH CÔNG" : @"LỖI", (unsigned long)buf.length];
    } else {
        if ([fm fileExistsAtPath:file]) {
            [fm removeItemAtPath:file error:&err];
        }
        info = [NSString stringWithFormat:@"Game: %@\nTrạng thái: TẮT\nFile đích: ĐÃ XÓA / CHƯA TẠO", bundle];
    }

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:idx forKey:kVAKeyPatchGameIdx];
    [ud setBool:enabled forKey:kVAKeyPatchEnabled];
    [ud synchronize];

    _pathLbl.text = [NSString stringWithFormat:@"Đích:\n%@", file];
    _logLbl.text = info;
}

@end

@interface AimDragPatchScene : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation AimDragPatchScene

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    (void)session;
    (void)connectionOptions;
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    self.window.rootViewController = [[AimDragPatchVC alloc] init];
    [self.window makeKeyAndVisible];
}

@end

@interface AimDragPatchAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation AimDragPatchAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)application;
    (void)launchOptions;
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options {
    (void)application;
    (void)options;
    UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:@"Default" sessionRole:connectingSceneSession.role];
    c.delegateClass = [AimDragPatchScene class];
    return c;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([AimDragPatchAppDelegate class]));
    }
}
