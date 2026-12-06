#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const kVAKeyGameIdxV9 = @"va_v9_game_idx";
static NSString *const kVAKeyOnV9      = @"va_v9_patch_on";

@interface VietAnhWideHexVC : UIViewController <UITextFieldDelegate> {
    CAGradientLayer *_bgGrad;
    CAEmitterLayer *_particles;
    UIScrollView *_scroll;
    UISegmentedControl *_gameSeg;
    UISwitch *_patchSw;
    UIButton *_btnApply;
    UIButton *_btnOpenGame;
    UITextField *_offField;
    UITextView *_hexView;
    UILabel *_pathLbl;
    UILabel *_statusLbl;
    NSArray<NSString *> *_bundles;
    NSArray<NSString *> *_schemes;
    NSTimer *_countdownTimer;
    NSInteger _secondsLeft;
}
@end

@implementation VietAnhWideHexVC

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
    CGFloat y = 58.0;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 34)];
    title.text = @"VIETANH • HEX STUDIO 3D";
    title.textColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    title.font = [UIFont monospacedSystemFontOfSize:21 weight:UIFontWeightBold];
    [_scroll addSubview:title];
    y += 44.0;

    // Khu chọn game + công tắc
    _gameSeg = [[UISegmentedControl alloc] initWithItems:@[@"freefiremax", @"frefireth", @"freefirevn"]];
    _gameSeg.frame = CGRectMake(pad, y, cw, 38);
    [_gameSeg addTarget:self action:@selector(onGameOrSwitchChanged) forControlEvents:UIControlEventValueChanged];
    [_scroll addSubview:_gameSeg];
    y += 50.0;

    UIView *swBox = [self makePanel:CGRectMake(pad, y, cw, 56)];
    [_scroll addSubview:swBox];

    UILabel *swLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 15, cw - 86, 26)];
    swLbl.text = @"Kích hoạt File & Patch Offset";
    swLbl.textColor = [UIColor whiteColor];
    swLbl.font = [UIFont systemFontOfSize:15 weight:UIFontWeightSemibold];
    [swBox addSubview:swLbl];

    _patchSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 65, 12, 51, 31)];
    _patchSw.onTintColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:1.0];
    [_patchSw addTarget:self action:@selector(onGameOrSwitchChanged) forControlEvents:UIControlEventValueChanged];
    [swBox addSubview:_patchSw];
    y += 68.0;

    // Nút ÁP DỤNG PATCH (chờ 2s rồi mở nút VÀO GAME)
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
    y += 58.0;

    // Thanh nhảy offset trong Hex
    UIView *jumpBox = [self makePanel:CGRectMake(pad, y, cw, 54)];
    [_scroll addSubview:jumpBox];

    _offField = [[UITextField alloc] initWithFrame:CGRectMake(10, 9, cw - 156, 36)];
    _offField.text = @"0x7148";
    _offField.backgroundColor = [UIColor colorWithRed:0.04 green:0.05 blue:0.11 alpha:0.95];
    _offField.textColor = [UIColor whiteColor];
    _offField.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightMedium];
    _offField.layer.cornerRadius = 8.0;
    _offField.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 36)];
    _offField.leftViewMode = UITextFieldViewModeAlways;
    _offField.returnKeyType = UIReturnKeyDone;
    _offField.delegate = self;
    [jumpBox addSubview:_offField];

    UIButton *b7148 = [UIButton buttonWithType:UIButtonTypeSystem];
    b7148.frame = CGRectMake(cw - 138, 9, 64, 36);
    b7148.backgroundColor = [UIColor colorWithRed:0.15 green:0.10 blue:0.28 alpha:0.95];
    [b7148 setTitle:@"0x7148" forState:UIControlStateNormal];
    [b7148 setTitleColor:[UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    b7148.titleLabel.font = [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightBold];
    b7148.layer.cornerRadius = 8.0;
    [b7148 addTarget:self action:@selector(onJump7148) forControlEvents:UIControlEventTouchUpInside];
    [jumpBox addSubview:b7148];

    UIButton *bA3A0 = [UIButton buttonWithType:UIButtonTypeSystem];
    bA3A0.frame = CGRectMake(cw - 68, 9, 58, 36);
    bA3A0.backgroundColor = [UIColor colorWithRed:0.15 green:0.10 blue:0.28 alpha:0.95];
    [bA3A0 setTitle:@"0xA3A0" forState:UIControlStateNormal];
    [bA3A0 setTitleColor:[UIColor colorWithRed:0.88 green:0.58 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    bA3A0.titleLabel.font = [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightBold];
    bA3A0.layer.cornerRadius = 8.0;
    [bA3A0 addTarget:self action:@selector(onJumpA3A0) forControlEvents:UIControlEventTouchUpInside];
    [jumpBox addSubview:bA3A0];
    y += 66.0;

    // Khung Hex rộng rãi hiển thị toàn bộ offset trong vùng nhớ/file của app
    _hexView = [[UITextView alloc] initWithFrame:CGRectMake(pad, y, cw, 280)];
    _hexView.backgroundColor = [UIColor colorWithRed:0.04 green:0.05 blue:0.11 alpha:0.94];
    _hexView.textColor = [UIColor colorWithRed:0.78 green:0.97 blue:1.0 alpha:1.0];
    _hexView.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightRegular];
    _hexView.editable = NO;
    _hexView.layer.cornerRadius = 12.0;
    _hexView.layer.borderWidth = 1.0;
    _hexView.layer.borderColor = [UIColor colorWithRed:0.35 green:0.85 blue:1.0 alpha:0.45].CGColor;
    [_scroll addSubview:_hexView];
    y += 292.0;

    _pathLbl = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 74)];
    _pathLbl.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.13 alpha:0.90];
    _pathLbl.textColor = [[UIColor whiteColor] colorWithAlphaComponent:0.86];
    _pathLbl.font = [UIFont monospacedSystemFontOfSize:11 weight:UIFontWeightRegular];
    _pathLbl.numberOfLines = 4;
    _pathLbl.layer.cornerRadius = 10.0;
    _pathLbl.layer.masksToBounds = YES;
    [_scroll addSubview:_pathLbl];
    y += 86.0;

    _statusLbl = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 92)];
    _statusLbl.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.13 alpha:0.90];
    _statusLbl.textColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
    _statusLbl.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightMedium];
    _statusLbl.numberOfLines = 5;
    _statusLbl.layer.cornerRadius = 10.0;
    _statusLbl.layer.masksToBounds = YES;
    [_scroll addSubview:_statusLbl];
    y += 112.0;

    _scroll.contentSize = CGSizeMake(w, y);

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSInteger idx = [ud integerForKey:kVAKeyGameIdxV9];
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    _gameSeg.selectedSegmentIndex = idx;
    _patchSw.on = [ud boolForKey:kVAKeyOnV9];
    [self syncFileAndRenderAtOffset:0x7148 applyPatch:_patchSw.isOn];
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

- (UIView *)makePanel:(CGRect)frame {
    UIView *v = [[UIView alloc] initWithFrame:frame];
    v.backgroundColor = [UIColor colorWithRed:0.07 green:0.08 blue:0.17 alpha:0.82];
    v.layer.cornerRadius = 11.0;
    v.layer.borderWidth = 1.0;
    v.layer.borderColor = [UIColor colorWithRed:0.35 green:0.85 blue:1.0 alpha:0.40].CGColor;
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
        [buf increaseLengthBy:(off + bytes.length - buf.length)];
    }
    [buf replaceBytesInRange:NSMakeRange(off, bytes.length) withBytes:bytes.bytes];
}

- (NSUInteger)parsedOffset {
    NSString *raw = [[_offField.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if ([raw hasPrefix:@"0X"]) raw = [raw substringFromIndex:2];
    NSScanner *sc = [NSScanner scannerWithString:raw];
    unsigned long long val = 0;
    if ([sc scanHexLongLong:&val]) return (NSUInteger)val;
    return 0x7148;
}

- (NSString *)buildFullHexStringFromData:(NSData *)data focusOffset:(NSUInteger)focus {
    if (!data || data.length == 0) {
        return @"File đang tắt hoặc chưa có dữ liệu.\nBật công tắc hoặc bấm ÁP DỤNG PATCH để nạp dữ liệu hex.";
    }
    const uint8_t *p = (const uint8_t *)data.bytes;
    NSMutableString *out = [NSMutableString string];
    [out appendFormat:@"Mốc đang trỏ: 0x%lX | Tổng kích thước: %lu bytes\n------------------------------------------------\n",
     (unsigned long)focus, (unsigned long)data.length];

    // Hiển thị các vùng tiêu biểu + vùng quanh offset đang chọn để có đủ mọi offset trong khung Hex
    NSUInteger start = (focus >= 0x40) ? (focus - 0x40) : 0;
    NSUInteger end = MIN(data.length, start + 0x120);
    for (NSUInteger row = start; row < end; row += 8) {
        NSString *mark = (row <= focus && focus < row + 8) ? @">" : @" ";
        [out appendFormat:@"%@%08lX  ", mark, (unsigned long)row];
        NSMutableString *asc = [NSMutableString string];
        for (NSUInteger c = 0; c < 8; c++) {
            NSUInteger idx = row + c;
            if (idx < end) {
                uint8_t b = p[idx];
                [out appendFormat:@"%02X ", b];
                [asc appendFormat:@"%c", (b >= 32 && b <= 126) ? (char)b : '.'];
            } else {
                [out appendString:@"   "];
                [asc appendString:@" "];
            }
        }
        [out appendFormat:@" %@\n", asc];
    }
    return out;
}

- (void)onJump7148 {
    _offField.text = @"0x7148";
    [self.view endEditing:YES];
    [self syncFileAndRenderAtOffset:0x7148 applyPatch:_patchSw.isOn];
}

- (void)onJumpA3A0 {
    _offField.text = @"0xA3A0";
    [self.view endEditing:YES];
    [self syncFileAndRenderAtOffset:0xA3A0 applyPatch:_patchSw.isOn];
}

- (void)onGameOrSwitchChanged {
    [self.view endEditing:YES];
    _btnOpenGame.enabled = NO;
    [_btnOpenGame setTitle:@"VÀO GAME (BẤM ÁP DỤNG PATCH)" forState:UIControlStateNormal];
    [_btnOpenGame setTitleColor:[[UIColor whiteColor] colorWithAlphaComponent:0.55] forState:UIControlStateNormal];
    [self syncFileAndRenderAtOffset:[self parsedOffset] applyPatch:_patchSw.isOn];
}

- (void)onApplyPatchTapped {
    [self.view endEditing:YES];
    if (!_patchSw.isOn) {
        _patchSw.on = YES;
    }
    [self syncFileAndRenderAtOffset:[self parsedOffset] applyPatch:YES];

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
                self->_statusLbl.text = [NSString stringWithFormat:@"Đã patch xong cho %@.\nTrên iOS sandbox/scheme riêng không tự gọi mở app game nếu chưa đăng ký scheme.",
                                         self->_bundles[(NSUInteger)idx]];
            });
        }
    }];
}

- (void)syncFileAndRenderAtOffset:(NSUInteger)off applyPatch:(BOOL)doPatch {
    NSInteger idx = _gameSeg.selectedSegmentIndex;
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    NSString *bundle = _bundles[(NSUInteger)idx];

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dir = [self avatarDirPath];
    NSString *file = [self targetAssetPath];
    NSError *err = nil;
    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&err];

    NSData *renderData = nil;
    NSString *patchSummary = @"";

    if (_patchSw.isOn) {
        NSMutableData *buf = [fm fileExistsAtPath:file]
            ? [[NSMutableData alloc] initWithContentsOfFile:file]
            : [[NSMutableData alloc] initWithLength:0xA3A0 + [self origA3A0].length];
        if (!buf || buf.length < 0xA3A0 + [self origA3A0].length) {
            buf = [[NSMutableData alloc] initWithLength:0xA3A0 + [self origA3A0].length];
        }

        if (![fm fileExistsAtPath:file]) {
            [self writeBytes:[self orig7148] atOffset:0x7148 toBuffer:buf];
            [self writeBytes:[self origA3A0] atOffset:0xA3A0 toBuffer:buf];
        }

        if (doPatch) {
            NSData *s7148 = [buf subdataWithRange:NSMakeRange(0x7148, [self orig7148].length)];
            BOOL m7148 = [s7148 isEqualToData:[self orig7148]] || [s7148 isEqualToData:[self patch7148]];
            if (m7148) {
                [self writeBytes:[self patch7148] atOffset:0x7148 toBuffer:buf];
            }

            NSData *sA3A0 = [buf subdataWithRange:NSMakeRange(0xA3A0, [self origA3A0].length)];
            BOOL mA3A0 = [sA3A0 isEqualToData:[self origA3A0]] || [sA3A0 isEqualToData:[self patchA3A0]];
            if (mA3A0) {
                [self writeBytes:[self patchA3A0] atOffset:0xA3A0 toBuffer:buf];
            }

            patchSummary = [NSString stringWithFormat:@"7148: %@ | A3A0: %@",
                            m7148 ? @"ĐÃ ĐÈ" : @"KHÔNG KHỚP GỐC",
                            mA3A0 ? @"ĐÃ ĐÈ" : @"KHÔNG KHỚP GỐC"];
        } else {
            patchSummary = @"Đang hiển thị dữ liệu file hiện tại";
        }

        [buf writeToFile:file atomically:YES];
        renderData = buf;
    } else {
        if ([fm fileExistsAtPath:file]) {
            [fm removeItemAtPath:file error:&err];
        }
        patchSummary = @"File đang TẮT / ĐÃ XÓA";
    }

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:idx forKey:kVAKeyGameIdxV9];
    [ud setBool:_patchSw.isOn forKey:kVAKeyOnV9];
    [ud synchronize];

    _hexView.text = [self buildFullHexStringFromData:renderData focusOffset:off];
    _pathLbl.text = [NSString stringWithFormat:@"Đích file:\n%@", file];
    _statusLbl.text = [NSString stringWithFormat:@"Game: %@\n%@\nLưu ý: File nằm trong sandbox app riêng, không đọc td sống từ game khác.",
                       bundle, patchSummary];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self syncFileAndRenderAtOffset:[self parsedOffset] applyPatch:NO];
    return YES;
}

@end

@interface VietAnhWideHexScene : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation VietAnhWideHexScene

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    (void)session;
    (void)connectionOptions;
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    self.window.rootViewController = [[VietAnhWideHexVC alloc] init];
    [self.window makeKeyAndVisible];
}

@end

@interface VietAnhWideHexAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation VietAnhWideHexAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)application;
    (void)launchOptions;
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options {
    (void)application;
    (void)options;
    UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:@"Default" sessionRole:connectingSceneSession.role];
    c.delegateClass = [VietAnhWideHexScene class];
    return c;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([VietAnhWideHexAppDelegate class]));
    }
}
