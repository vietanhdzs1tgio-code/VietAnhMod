#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#import <CoreGraphics/CoreGraphics.h>
#import <QuartzCore/QuartzCore.h>

static NSString *const kVAKeyHexGameIdx   = @"va_hex_v8_game_idx";
static NSString *const kVAKeyHexEnabled = @"va_hex_v8_enabled";

@interface VietAnhHexEditorVC : UIViewController <UITextFieldDelegate> {
    CAGradientLayer *_bgGrad;
    CAEmitterLayer *_particles;
    UIScrollView *_scroll;
    UISegmentedControl *_gameSeg;
    UISwitch *_patchSw;
    UITextField *_offInput;
    UITextView *_hexView;
    UILabel *_infoLbl;
    NSArray<NSString *> *_bundles;
    BOOL _forceOverwriteWithoutOrigMatch;
}
@end

@implementation VietAnhHexEditorVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.03 green:0.03 blue:0.08 alpha:1.0];
    _bundles = @[
        @"com.dts.freefiremax",
        @"com.dts.frefireth",
        @"freefirevn"
    ];
    _forceOverwriteWithoutOrigMatch = NO;

    [self setupBackground];

    _scroll = [[UIScrollView alloc] initWithFrame:self.view.bounds];
    _scroll.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _scroll.alwaysBounceVertical = YES;
    _scroll.backgroundColor = [UIColor clearColor];
    [self.view addSubview:_scroll];

    CGFloat w = CGRectGetWidth(self.view.bounds);
    CGFloat pad = 16.0;
    CGFloat cw = MAX(280.0, w - pad * 2.0);
    CGFloat y = 62.0;

    UILabel *title = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 30)];
    title.text = @"VIETANH • HEX PATCH 3D";
    title.textColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    title.font = [UIFont monospacedSystemFontOfSize:19 weight:UIFontWeightBold];
    [_scroll addSubview:title];
    y += 38.0;

    UIView *cardTop = [self makeCard:CGRectMake(pad, y, cw, 186)];
    [_scroll addSubview:cardTop];

    _gameSeg = [[UISegmentedControl alloc] initWithItems:@[@"freefiremax", @"frefireth", @"freefirevn"]];
    _gameSeg.frame = CGRectMake(12, 12, cw - 24, 34);
    [_gameSeg addTarget:self action:@selector(onSyncState) forControlEvents:UIControlEventValueChanged];
    [cardTop addSubview:_gameSeg];

    UILabel *lblSw = [[UILabel alloc] initWithFrame:CGRectMake(14, 56, cw - 86, 24)];
    lblSw.text = @"Kích hoạt Patch (Check gốc → Đè)";
    lblSw.textColor = [UIColor whiteColor];
    lblSw.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
    [cardTop addSubview:lblSw];

    _patchSw = [[UISwitch alloc] initWithFrame:CGRectMake(cw - 65, 53, 51, 31)];
    _patchSw.onTintColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:1.0];
    [_patchSw addTarget:self action:@selector(onSyncState) forControlEvents:UIControlEventValueChanged];
    [cardTop addSubview:_patchSw];

    UIButton *btnApply = [UIButton buttonWithType:UIButtonTypeSystem];
    btnApply.frame = CGRectMake(12, 94, cw - 24, 38);
    btnApply.backgroundColor = [UIColor colorWithRed:0.25 green:0.95 blue:1.0 alpha:1.0];
    [btnApply setTitle:@"TÌM BYTE GỐC & ĐÈ (7148 & A3A0)" forState:UIControlStateNormal];
    [btnApply setTitleColor:[UIColor colorWithRed:0.04 green:0.04 blue:0.10 alpha:1.0] forState:UIControlStateNormal];
    btnApply.titleLabel.font = [UIFont monospacedSystemFontOfSize:12.5 weight:UIFontWeightBold];
    btnApply.layer.cornerRadius = 8.0;
    [btnApply addTarget:self action:@selector(onStrictApply) forControlEvents:UIControlEventTouchUpInside];
    [cardTop addSubview:btnApply];

    UIButton *btnForce = [UIButton buttonWithType:UIButtonTypeSystem];
    btnForce.frame = CGRectMake(12, 138, cw - 24, 36);
    btnForce.backgroundColor = [UIColor colorWithRed:0.22 green:0.09 blue:0.36 alpha:0.95];
    [btnForce setTitle:@"ĐÈ THẲNG OFFSET (BỎ CHECK GỐC)" forState:UIControlStateNormal];
    [btnForce setTitleColor:[UIColor colorWithRed:0.92 green:0.72 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    btnForce.titleLabel.font = [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightBold];
    btnForce.layer.cornerRadius = 8.0;
    btnForce.layer.borderWidth = 1.0;
    btnForce.layer.borderColor = [UIColor colorWithRed:0.65 green:0.25 blue:1.0 alpha:0.75].CGColor;
    [btnForce addTarget:self action:@selector(onForceApply) forControlEvents:UIControlEventTouchUpInside];
    [cardTop addSubview:btnForce];
    y += 198.0;

    // Thanh nhảy offset trong Hex Editor
    UIView *cardJump = [self makeCard:CGRectMake(pad, y, cw, 54)];
    [_scroll addSubview:cardJump];

    _offInput = [[UITextField alloc] initWithFrame:CGRectMake(10, 9, cw - 154, 36)];
    _offInput.text = @"0x7148";
    _offInput.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.12 alpha:0.95];
    _offInput.textColor = [UIColor whiteColor];
    _offInput.font = [UIFont monospacedSystemFontOfSize:13 weight:UIFontWeightMedium];
    _offInput.layer.cornerRadius = 7.0;
    _offInput.leftView = [[UIView alloc] initWithFrame:CGRectMake(0, 0, 8, 36)];
    _offInput.leftViewMode = UITextFieldViewModeAlways;
    _offInput.returnKeyType = UIReturnKeyDone;
    _offInput.delegate = self;
    [cardJump addSubview:_offInput];

    UIButton *btn7148 = [UIButton buttonWithType:UIButtonTypeSystem];
    btn7148.frame = CGRectMake(cw - 136, 9, 62, 36);
    btn7148.backgroundColor = [UIColor colorWithRed:0.18 green:0.10 blue:0.32 alpha:0.95];
    [btn7148 setTitle:@"7148" forState:UIControlStateNormal];
    [btn7148 setTitleColor:[UIColor colorWithRed:0.35 green:0.95 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    btn7148.titleLabel.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightBold];
    btn7148.layer.cornerRadius = 7.0;
    [btn7148 addTarget:self action:@selector(onJump7148) forControlEvents:UIControlEventTouchUpInside];
    [cardJump addSubview:btn7148];

    UIButton *btnA3A0 = [UIButton buttonWithType:UIButtonTypeSystem];
    btnA3A0.frame = CGRectMake(cw - 68, 9, 58, 36);
    btnA3A0.backgroundColor = [UIColor colorWithRed:0.18 green:0.10 blue:0.32 alpha:0.95];
    [btnA3A0 setTitle:@"A3A0" forState:UIControlStateNormal];
    [btnA3A0 setTitleColor:[UIColor colorWithRed:0.85 green:0.55 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    btnA3A0.titleLabel.font = [UIFont monospacedSystemFontOfSize:12 weight:UIFontWeightBold];
    btnA3A0.layer.cornerRadius = 7.0;
    [btnA3A0 addTarget:self action:@selector(onJumpA3A0) forControlEvents:UIControlEventTouchUpInside];
    [cardJump addSubview:btnA3A0];
    y += 66.0;

    // Khung Hex ngay trong app
    _hexView = [[UITextView alloc] initWithFrame:CGRectMake(pad, y, cw, 224)];
    _hexView.backgroundColor = [UIColor colorWithRed:0.05 green:0.06 blue:0.12 alpha:0.92];
    _hexView.textColor = [UIColor colorWithRed:0.75 green:0.96 blue:1.0 alpha:1.0];
    _hexView.font = [UIFont monospacedSystemFontOfSize:10.5 weight:UIFontWeightRegular];
    _hexView.editable = NO;
    _hexView.layer.cornerRadius = 12.0;
    _hexView.layer.borderWidth = 1.0;
    _hexView.layer.borderColor = [UIColor colorWithRed:0.35 green:0.85 blue:1.0 alpha:0.42].CGColor;
    [_scroll addSubview:_hexView];
    y += 236.0;

    _infoLbl = [[UILabel alloc] initWithFrame:CGRectMake(pad, y, cw, 96)];
    _infoLbl.backgroundColor = [UIColor colorWithRed:0.06 green:0.07 blue:0.14 alpha:0.88];
    _infoLbl.textColor = [UIColor colorWithRed:0.45 green:1.0 blue:0.85 alpha:1.0];
    _infoLbl.font = [UIFont monospacedSystemFontOfSize:11.5 weight:UIFontWeightMedium];
    _infoLbl.numberOfLines = 5;
    _infoLbl.layer.cornerRadius = 10.0;
    _infoLbl.layer.masksToBounds = YES;
    [_scroll addSubview:_infoLbl];
    y += 116.0;

    _scroll.contentSize = CGSizeMake(w, y);

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    NSInteger idx = [ud integerForKey:kVAKeyHexGameIdx];
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    _gameSeg.selectedSegmentIndex = idx;
    _patchSw.on = [ud boolForKey:kVAKeyHexEnabled];
    [self applyAndRenderHexAtOffset:0x7148];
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

- (BOOL)matchOrig:(NSData *)orig patch:(NSData *)patch atOffset:(NSUInteger)off inBuffer:(NSMutableData *)buf force:(BOOL)force {
    if (off + orig.length > buf.length) {
        if (!force) return NO;
        [buf increaseLengthBy:(off + orig.length - buf.length)];
    }
    NSData *slice = [buf subdataWithRange:NSMakeRange(off, orig.length)];
    BOOL matched = [slice isEqualToData:orig] || [slice isEqualToData:patch];
    if (matched || force) {
        [buf replaceBytesInRange:NSMakeRange(off, patch.length) withBytes:patch.bytes];
        return YES;
    }
    return NO;
}

- (NSUInteger)parsedOffset {
    NSString *raw = [[_offInput.text stringByTrimmingCharactersInSet:[NSCharacterSet whitespaceAndNewlineCharacterSet]] uppercaseString];
    if ([raw hasPrefix:@"0X"]) raw = [raw substringFromIndex:2];
    NSScanner *sc = [NSScanner scannerWithString:raw];
    unsigned long long val = 0;
    if ([sc scanHexLongLong:&val]) return (NSUInteger)val;
    return 0x7148;
}

- (NSString *)formatHexDumpFromData:(NSData *)data startOffset:(NSUInteger)start length:(NSUInteger)len {
    if (!data || start >= data.length) {
        return @"Chưa có dữ liệu tại offset này (hãy bật Patch hoặc Đè thẳng).";
    }
    NSUInteger end = MIN(data.length, start + len);
    const uint8_t *p = (const uint8_t *)data.bytes;
    NSMutableString *out = [NSMutableString string];
    for (NSUInteger row = start; row < end; row += 8) {
        [out appendFormat:@"%08lX  ", (unsigned long)row];
        NSMutableString *ascii = [NSMutableString string];
        for (NSUInteger c = 0; c < 8; c++) {
            NSUInteger idx = row + c;
            if (idx < end) {
                uint8_t b = p[idx];
                [out appendFormat:@"%02X ", b];
                [ascii appendFormat:@"%c", (b >= 32 && b <= 126) ? (char)b : '.'];
            } else {
                [out appendString:@"   "];
                [ascii appendString:@" "];
            }
        }
        [out appendFormat:@" %@\n", ascii];
    }
    return out;
}

- (void)onJump7148 {
    _offInput.text = @"0x7148";
    [self.view endEditing:YES];
    [self applyAndRenderHexAtOffset:0x7148];
}

- (void)onJumpA3A0 {
    _offInput.text = @"0xA3A0";
    [self.view endEditing:YES];
    [self applyAndRenderHexAtOffset:0xA3A0];
}

- (void)onStrictApply {
    _forceOverwriteWithoutOrigMatch = NO;
    if (!_patchSw.isOn) _patchSw.on = YES;
    [self.view endEditing:YES];
    [self applyAndRenderHexAtOffset:[self parsedOffset]];
}

- (void)onForceApply {
    _forceOverwriteWithoutOrigMatch = YES;
    if (!_patchSw.isOn) _patchSw.on = YES;
    [self.view endEditing:YES];
    [self applyAndRenderHexAtOffset:[self parsedOffset]];
}

- (void)onSyncState {
    _forceOverwriteWithoutOrigMatch = NO;
    [self.view endEditing:YES];
    [self applyAndRenderHexAtOffset:[self parsedOffset]];
}

- (void)applyAndRenderHexAtOffset:(NSUInteger)off {
    NSInteger idx = _gameSeg.selectedSegmentIndex;
    if (idx < 0 || idx >= (NSInteger)_bundles.count) idx = 0;
    NSString *bundle = _bundles[(NSUInteger)idx];
    BOOL enabled = _patchSw.isOn;

    NSFileManager *fm = [NSFileManager defaultManager];
    NSString *dir = [self avatarDirPath];
    NSString *file = [self targetAssetPath];
    NSError *err = nil;
    [fm createDirectoryAtPath:dir withIntermediateDirectories:YES attributes:nil error:&err];

    NSData *currentData = nil;
    NSString *detail = @"";

    if (enabled) {
        NSMutableData *buf = [fm fileExistsAtPath:file]
            ? [[NSMutableData alloc] initWithContentsOfFile:file]
            : [[NSMutableData alloc] initWithLength:0xA3A0 + [self origA3A0].length];
        if (!buf) {
            buf = [[NSMutableData alloc] initWithLength:0xA3A0 + [self origA3A0].length];
        }

        // Đặt sẵn byte gốc nếu file mới tạo để mô phỏng tìm byte gốc rồi đè byte thay thế
        if (![fm fileExistsAtPath:file] && !_forceOverwriteWithoutOrigMatch) {
            [self writeBytes:[self orig7148] atOffset:0x7148 toBuffer:buf];
            [self writeBytes:[self origA3A0] atOffset:0xA3A0 toBuffer:buf];
        }

        BOOL ok7148 = [self matchOrig:[self orig7148]
                           patch:[self patch7148]
                        atOffset:0x7148
                        inBuffer:buf
                           force:_forceOverwriteWithoutOrigMatch];
        BOOL okA3A0 = [self matchOrig:[self origA3A0]
                           patch:[self patchA3A0]
                        atOffset:0xA3A0
                        inBuffer:buf
                           force:_forceOverwriteWithoutOrigMatch];

        [buf writeToFile:file atomically:YES];
        currentData = buf;
        detail = [NSString stringWithFormat:@"7148: %@ | A3A0: %@",
                  ok7148 ? @"KHỚP & ĐÃ ĐÈ" : @"KHÔNG KHỚP GỐC",
                  okA3A0 ? @"KHỚP & ĐÃ ĐÈ" : @"KHÔNG KHỚP GỐC"];
    } else {
        if ([fm fileExistsAtPath:file]) {
            [fm removeItemAtPath:file error:&err];
        }
        detail = @"File đích đang TẮT / ĐÃ GỠ";
    }

    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setInteger:idx forKey:kVAKeyHexGameIdx];
    [ud setBool:enabled forKey:kVAKeyHexEnabled];
    [ud synchronize];

    _hexView.text = [self formatHexDumpFromData:currentData startOffset:off length:80];
    _infoLbl.text = [NSString stringWithFormat:@"Game: %@ | Off: 0x%lX\n%@\nFile: %@",
                     bundle,
                     (unsigned long)off,
                     detail,
                     [fm fileExistsAtPath:file] ? @"assetindexer...3D (OK)" : @"Đã gỡ"];
}

- (void)writeBytes:(NSData *)bytes atOffset:(NSUInteger)off toBuffer:(NSMutableData *)buf {
    if (off + bytes.length > buf.length) {
        [buf increaseLengthBy:(off + bytes.length - buf.length)];
    }
    [buf replaceBytesInRange:NSMakeRange(off, bytes.length) withBytes:bytes.bytes];
}

- (BOOL)textFieldShouldReturn:(UITextField *)textField {
    [textField resignFirstResponder];
    [self applyAndRenderHexAtOffset:[self parsedOffset]];
    return YES;
}

@end

@interface VietAnhHexScene : UIResponder <UIWindowSceneDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation VietAnhHexScene

- (void)scene:(UIScene *)scene willConnectToSession:(UISceneSession *)session options:(UISceneConnectionOptions *)connectionOptions {
    (void)session;
    (void)connectionOptions;
    if (![scene isKindOfClass:[UIWindowScene class]]) return;
    UIWindowScene *ws = (UIWindowScene *)scene;
    self.window = [[UIWindow alloc] initWithWindowScene:ws];
    self.window.rootViewController = [[VietAnhHexEditorVC alloc] init];
    [self.window makeKeyAndVisible];
}

@end

@interface VietAnhHexAppDelegate : UIResponder <UIApplicationDelegate>
@property (strong, nonatomic) UIWindow *window;
@end

@implementation VietAnhHexAppDelegate

- (BOOL)application:(UIApplication *)application didFinishLaunchingWithOptions:(NSDictionary *)launchOptions {
    (void)application;
    (void)launchOptions;
    return YES;
}

- (UISceneConfiguration *)application:(UIApplication *)application configurationForConnectingSceneSession:(UISceneSession *)connectingSceneSession options:(UISceneConnectionOptions *)options {
    (void)application;
    (void)options;
    UISceneConfiguration *c = [[UISceneConfiguration alloc] initWithName:@"Default" sessionRole:connectingSceneSession.role];
    c.delegateClass = [VietAnhHexScene class];
    return c;
}

@end

int main(int argc, char *argv[]) {
    @autoreleasepool {
        return UIApplicationMain(argc, argv, nil, NSStringFromClass([VietAnhHexAppDelegate class]));
    }
}
