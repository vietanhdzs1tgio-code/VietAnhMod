#import <UIKit/UIKit.h>
#import <Security/Security.h>
#import <mach-o/dyld.h>
#import <sys/mman.h>
#import <stdint.h>
#import <string.h>

// ============================================================================
// VIETANH DYLIB SOURCE (Objective-C++ / C / C++)
// Biên dịch trực tiếp bằng clang++ trên GitHub Actions ra VietAnhDylib.dylib.
// ============================================================================

#define OFFSET_FEATURE_1 0x100100000ULL
#define OFFSET_FEATURE_2 0x100200000ULL
#define OFFSET_FEATURE_3 0x100300000ULL

static NSString *const kGitHubConfigRawURL = @"";

static BOOL g_feat1 = NO;
static BOOL g_feat2 = NO;
static BOOL g_feat3 = NO;
static BOOL g_antiban_guard = YES;
static BOOL g_three_finger_cooldown = NO;

static uintptr_t va_get_base(const char *img_name) {
    uint32_t count = _dyld_image_count();
    for (uint32_t i = 0; i < count; i++) {
        const char *name = _dyld_get_image_name(i);
        if (name && (!img_name || strstr(name, img_name))) {
            return (uintptr_t)_dyld_get_image_header(i);
        }
    }
    return (uintptr_t)_dyld_get_image_header(0);
}

static BOOL va_patch_u32(uintptr_t offset, uint32_t value) {
    if (!g_antiban_guard) return NO;
    uintptr_t base = va_get_base(NULL);
    uintptr_t addr = base + offset;
    uintptr_t page_sz = (uintptr_t)sysconf(_SC_PAGESIZE);
    uintptr_t page = addr & ~(page_sz - 1);

    if (mprotect((void *)page, page_sz, PROT_READ | PROT_WRITE | PROT_EXEC) != 0) {
        return NO;
    }
    *(volatile uint32_t *)addr = value;
    mprotect((void *)page, page_sz, PROT_READ | PROT_EXEC);
    sys_icache_invalidate((void *)addr, sizeof(uint32_t));
    return YES;
}

static void va_clear_keychain_class(CFTypeRef secClass) {
    NSDictionary *query = @{ (__bridge id)kSecClass: (__bridge id)secClass };
    SecItemDelete((__bridge CFDictionaryRef)query);
}

static void va_reset_guest_account(void) {
    NSString *bundleId = NSBundle.mainBundle.bundleIdentifier;
    if (bundleId) {
        [NSUserDefaults.standardUserDefaults removePersistentDomainForName:bundleId];
        [NSUserDefaults.standardUserDefaults synchronize];
    }
    va_clear_keychain_class(kSecClassGenericPassword);
    va_clear_keychain_class(kSecClassInternetPassword);

    NSFileManager *fm = NSFileManager.defaultManager;
    NSArray<NSNumber *> *dirs = @[ @(NSDocumentDirectory), @(NSCachesDirectory) ];
    for (NSNumber *d in dirs) {
        NSString *dirPath = NSSearchPathForDirectoriesInDomains((NSSearchPathDirectory)[d unsignedIntegerValue], NSUserDomainMask, YES).firstObject;
        if (!dirPath) continue;
        NSArray<NSString *> *items = [fm contentsOfDirectoryAtPath:dirPath error:nil];
        for (NSString *item in items) {
            if ([item isEqualToString:@"vietanh_menu_bg.png"]) continue;
            [fm removeItemAtPath:[dirPath stringByAppendingPathComponent:item] error:nil];
        }
    }
}

@interface VA_PassThroughWindow : UIWindow
@property (nonatomic, weak) UIView *activePanel;
@property (nonatomic, weak) UIView *toggleBtn;
@property (nonatomic, copy) void (^onThreeFingerTrigger)(void);
@end

@implementation VA_PassThroughWindow

- (void)sendEvent:(UIEvent *)event {
    if (event.type == UIEventTypeTouches) {
        NSSet<UITouch *> *allTouches = [event allTouches];
        if (allTouches.count >= 3 && !g_three_finger_cooldown) {
            BOOL anyBegan = NO;
            for (UITouch *t in allTouches) {
                if (t.phase == UITouchPhaseBegan) {
                    anyBegan = YES;
                    break;
                }
            }
            if (anyBegan) {
                g_three_finger_cooldown = YES;
                if (self.onThreeFingerTrigger) {
                    self.onThreeFingerTrigger();
                }
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.6 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                    g_three_finger_cooldown = NO;
                });
            }
        }
    }
    [super sendEvent:event];
}

- (BOOL)pointModeHit:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.toggleBtn && !self.toggleBtn.hidden) {
        CGPoint pBtn = [self.toggleBtn convertPoint:point fromView:self];
        if ([self.toggleBtn pointInside:pBtn withEvent:event]) return YES;
    }
    if (self.activePanel && !self.activePanel.hidden && self.activePanel.alpha > 0.01) {
        CGPoint pPanel = [self.activePanel convertPoint:point fromView:self];
        if ([self.activePanel pointInside:pPanel withEvent:event]) return YES;
    }
    return NO;
}

- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (![self pointModeHit:point withEvent:event]) {
        return nil;
    }
    return [super hitTest:point withEvent:event];
}
@end

@interface VA_MenuController : NSObject
@property (nonatomic, strong) VA_PassThroughWindow *overlayWin;
@property (nonatomic, strong) UIButton *floatingBtn;
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UIImageView *bgImageView;
@property (nonatomic, strong) UILabel *statusLbl;
@end

@implementation VA_MenuController

+ (instancetype)shared {
    static VA_MenuController *inst;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [VA_MenuController new];
    });
    return inst;
}

- (UIImage *)defaultNeonWallpaper {
    CGSize sz = CGSizeMake(360, 320);
    UIGraphicsBeginImageContextWithOptions(sz, YES, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    NSArray *colors = @[
        (id)[UIColor colorWithRed:0.06 green:0.03 blue:0.14 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.18 green:0.04 blue:0.28 alpha:1.0].CGColor,
        (id)[UIColor colorWithRed:0.03 green:0.12 blue:0.24 alpha:1.0].CGColor
    ];
    CGGradientRef grad = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, NULL);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, 0), CGPointMake(sz.width, sz.height), 0);
    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    CGGradientRelease(grad);
    CGColorSpaceRelease(space);
    UIGraphicsEndImageContext();
    return img;
}

- (void)showMenu {
    if (self.overlayWin) return;

    UIWindowScene *activeScene = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]] &&
            (scene.activationState == UISceneActivationStateForegroundActive ||
             scene.activationState == UISceneActivationStateForegroundInactive)) {
            activeScene = (UIWindowScene *)scene;
            break;
        }
    }

    CGRect bounds = activeScene ? activeScene.coordinateSpace.bounds : UIScreen.mainScreen.bounds;
    self.overlayWin = activeScene
        ? [[VA_PassThroughWindow alloc] initWithWindowScene:activeScene]
        : [[VA_PassThroughWindow alloc] initWithFrame:bounds];

    self.overlayWin.frame = bounds;
    self.overlayWin.windowLevel = UIWindowLevelAlert + 100;
    self.overlayWin.backgroundColor = UIColor.clearColor;
    self.overlayWin.hidden = NO;

    __weak typeof(self) weakSelf = self;
    self.overlayWin.onThreeFingerTrigger = ^{
        [weakSelf togglePanel];
    };

    UIViewController *rootVC = [UIViewController new];
    rootVC.view.backgroundColor = UIColor.clearColor;
    self.overlayWin.rootViewController = rootVC;

    self.floatingBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.floatingBtn.frame = CGRectMake(20, 120, 68, 36);
    self.floatingBtn.backgroundColor = [UIColor colorWithRed:0.08 green:0.08 blue:0.14 alpha:0.92];
    [self.floatingBtn setTitle:@"VIETANH" forState:UIControlStateNormal];
    [self.floatingBtn setTitleColor:[UIColor colorWithRed:0.35 green:0.95 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    self.floatingBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    self.floatingBtn.layer.cornerRadius = 12;
    self.floatingBtn.layer.borderWidth = 1.5;
    self.floatingBtn.layer.borderColor = [UIColor colorWithRed:0.85 green:0.25 blue:1.0 alpha:0.9].CGColor;
    [self.floatingBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.floatingBtn addGestureRecognizer:pan];
    [rootVC.view addSubview:self.floatingBtn];
    self.overlayWin.toggleBtn = self.floatingBtn;

    CGFloat w = MIN(340, bounds.size.width - 32);
    CGFloat h = 305;
    self.panelView = [[UIView alloc] initWithFrame:CGRectMake((bounds.size.width - w) / 2.0, 80, w, h)];
    self.panelView.layer.cornerRadius = 16;
    self.panelView.clipsToBounds = YES;
    self.panelView.layer.borderWidth = 1.5;
    self.panelView.layer.borderColor = [UIColor colorWithRed:0.35 green:0.95 blue:1.0 alpha:0.85].CGColor;
    self.panelView.hidden = YES;

    self.bgImageView = [[UIImageView alloc] initWithFrame:self.panelView.bounds];
    self.bgImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.bgImageView.image = [self loadSavedWallpaper] ?: [self defaultNeonWallpaper];
    [self.panelView addSubview:self.bgImageView];

    UIView *scrim = [[UIView alloc] initWithFrame:self.panelView.bounds];
    scrim.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.5];
    [self.panelView addSubview:scrim];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, w - 115, 24)];
    titleLbl.text = @"VIETANH MOD MENU";
    titleLbl.textColor = UIColor.whiteColor;
    titleLbl.font = [UIFont boldSystemFontOfSize:14];
    [self.panelView addSubview:titleLbl];

    UIButton *bgBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    bgBtn.frame = CGRectMake(w - 96, 10, 82, 24);
    [bgBtn setTitle:@"Đổi Ảnh Nền" forState:UIControlStateNormal];
    [bgBtn setTitleColor:[UIColor colorWithRed:1.0 green:0.85 blue:0.2 alpha:1.0] forState:UIControlStateNormal];
    bgBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    [bgBtn addTarget:self action:@selector(pickWallpaper) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:bgBtn];

    [self addSwitchRowAtY:42 title:@"Chức năng 1 (Offset 1)" tag:101 state:g_feat1 width:w];
    [self addSwitchRowAtY:80 title:@"Chức năng 2 (Offset 2)" tag:102 state:g_feat2 width:w];
    [self addSwitchRowAtY:118 title:@"Chức năng 3 (Offset 3)" tag:103 state:g_feat3 width:w];
    [self addSwitchRowAtY:156 title:@"Anti-Ban Guard" tag:104 state:g_antiban_guard width:w];

    UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    resetBtn.frame = CGRectMake(14, 198, w - 28, 34);
    resetBtn.backgroundColor = [UIColor colorWithRed:0.12 green:0.58 blue:0.92 alpha:0.92];
    [resetBtn setTitle:@"RESET ACC KHÁCH" forState:UIControlStateNormal];
    [resetBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    resetBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    resetBtn.layer.cornerRadius = 10;
    [resetBtn addTarget:self action:@selector(onResetGuestTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:resetBtn];

    self.statusLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 234, w - 28, 18)];
    self.statusLbl.text = @"Chạm 3 ngón tay để bật/tắt menu";
    self.statusLbl.textColor = [UIColor colorWithRed:0.75 green:0.95 blue:1.0 alpha:0.95];
    self.statusLbl.font = [UIFont systemFontOfSize:11];
    self.statusLbl.textAlignment = NSTextAlignmentCenter;
    [self.panelView addSubview:self.statusLbl];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(14, 256, w - 28, 34);
    closeBtn.backgroundColor = [UIColor colorWithRed:0.85 green:0.18 blue:0.45 alpha:0.92];
    [closeBtn setTitle:@"ẨN MENU" forState:UIControlStateNormal];
    [closeBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:12];
    closeBtn.layer.cornerRadius = 10;
    [closeBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:closeBtn];

    [rootVC.view addSubview:self.panelView];
    self.overlayWin.activePanel = self.panelView;

    [self fetchGitHubConfigIfNeeded];
}

- (void)fetchGitHubConfigIfNeeded {
    if (!kGitHubConfigRawURL || kGitHubConfigRawURL.length == 0) return;
    NSURL *url = [NSURL URLWithString:kGitHubConfigRawURL];
    if (!url) return;
    [[NSURLSession.sharedSession dataTaskWithURL:url completionHandler:^(NSData *data, NSURLResponse *resp, NSError *err) {
        if (err || !data) return;
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:nil];
        if (![obj isKindOfClass:[NSDictionary class]]) return;
        dispatch_async(dispatch_get_main_queue(), ^{
            NSString *notice = obj[@"notice"];
            if ([notice isKindOfClass:[NSString class]] && notice.length > 0) {
                self.statusLbl.text = notice;
            }
        });
    }] resume];
}

- (void)onResetGuestTapped {
    va_reset_guest_account();
    self.statusLbl.text = @"Đã xóa dữ liệu khách — hãy mở lại app";
}

- (void)addSwitchRowAtY:(CGFloat)y title:(NSString *)title tag:(NSInteger)tag state:(BOOL)state width:(CGFloat)w {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(14, y, w - 28, 32)];
    row.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.65];
    row.layer.cornerRadius = 8;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 0, row.bounds.size.width - 70, 32)];
    lbl.text = title;
    lbl.textColor = UIColor.whiteColor;
    lbl.font = [UIFont systemFontOfSize:12 weight:UIFontWeightMedium];
    [row addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(row.bounds.size.width - 58, 1, 50, 30)];
    sw.transform = CGAffineTransformMakeScale(0.8, 0.8);
    sw.tag = tag;
    sw.on = state;
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:sw];

    [self.panelView addSubview:row];
}

- (void)switchChanged:(UISwitch *)sender {
    switch (sender.tag) {
        case 101:
            g_feat1 = sender.on;
            if (g_feat1) va_patch_u32(OFFSET_FEATURE_1, 0xD65F03C0);
            break;
        case 102:
            g_feat2 = sender.on;
            if (g_feat2) va_patch_u32(OFFSET_FEATURE_2, 0xD65F03C0);
            break;
        case 103:
            g_feat3 = sender.on;
            if (g_feat3) va_patch_u32(OFFSET_FEATURE_3, 0xD65F03C0);
            break;
        case 104:
            g_antiban_guard = sender.on;
            break;
    }
}

- (void)togglePanel {
    self.panelView.hidden = !self.panelView.hidden;
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    CGPoint delta = [pan translationInView:self.overlayWin];
    CGPoint center = self.floatingBtn.center;
    center.x += delta.x;
    center.y += delta.y;
    self.floatingBtn.center = center;
    [pan setTranslation:CGPointZero inView:self.overlayWin];
}

- (NSString *)wallpaperPath {
    NSString *doc = NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject;
    return [doc stringByAppendingPathComponent:@"vietanh_menu_bg.png"];
}

- (UIImage *)loadSavedWallpaper {
    return [UIImage imageWithContentsOfFile:[self wallpaperPath]];
}

- (void)pickWallpaper {
    UIImage *img = [self loadSavedWallpaper];
    self.bgImageView.image = img ?: [self defaultNeonWallpaper];
}
@end

__attribute__((constructor))
static void va_dylib_entry(void) {
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        [[VA_MenuController shared] showMenu];
    });
}
