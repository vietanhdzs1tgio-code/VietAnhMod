#import <UIKit/UIKit.h>
#import <Security/Security.h>
#import <mach-o/dyld.h>
#import <sys/mman.h>
#import <libkern/OSCacheControl.h>
#import <stdint.h>
#import <string.h>

// ============================================================================
// VIETANH MENU DYLIB (Objective-C++ / C / C++)
// ============================================================================

#define VA_ADDR_BASE_SAMPLE         0x100000000ULL
#define VA_OFFSET_ESP_BOX           0x00110010ULL
#define VA_OFFSET_ESP_LINE          0x00110020ULL
#define VA_OFFSET_ESP_HP            0x00110030ULL
#define VA_OFFSET_ESP_SKELETON      0x00110040ULL
#define VA_OFFSET_ESP_DISTANCE      0x00110050ULL

#define VA_OFFSET_AIM_ASSIST        0x00220010ULL
#define VA_OFFSET_AIM_FOV_RING      0x00220020ULL
#define VA_OFFSET_AIM_SMOOTH        0x00220030ULL
#define VA_OFFSET_AIM_TARGET_LOCK   0x00220040ULL
#define VA_OFFSET_RECOIL_CTRL       0x00220050ULL

#define VA_OFFSET_CAMERA_FOV        0x00330010ULL
#define VA_OFFSET_FPS_UNLOCK        0x00330020ULL
#define VA_OFFSET_SHADER_GLOW       0x00330030ULL
#define VA_OFFSET_TOUCH_BOOST       0x00330040ULL

#define VA_MAX_PATCH_SLOTS 32

typedef struct {
    uintptr_t offset;
    uint32_t original_val;
    uint32_t patched_val;
    BOOL has_backup;
    BOOL is_active;
} VA_PatchSlot;

static NSString *const kGitHubConfigRawURL = @"";

static VA_PatchSlot g_patch_slots[VA_MAX_PATCH_SLOTS];
static int g_patch_slot_count = 0;

static BOOL g_esp_box       = NO;
static BOOL g_esp_line      = NO;
static BOOL g_esp_hp        = NO;
static BOOL g_esp_skeleton  = NO;
static BOOL g_esp_distance  = NO;

static BOOL g_aim_assist    = NO;
static BOOL g_aim_fov_ring  = NO;
static BOOL g_aim_smooth    = NO;
static BOOL g_aim_lock      = NO;
static BOOL g_recoil_ctrl   = NO;

static BOOL g_camera_fov    = NO;
static BOOL g_fps_unlock    = NO;
static BOOL g_shader_glow   = NO;
static BOOL g_touch_boost   = NO;

static BOOL g_guard_enabled = YES;
static BOOL g_three_finger_cooldown = NO;
static NSInteger g_wallpaper_theme_idx = 0;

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

static void va_flush_icache(void *addr, size_t len) {
#if defined(__APPLE__)
    sys_icache_invalidate(addr, len);
#endif
}

static VA_PatchSlot *va_find_or_create_slot(uintptr_t offset) {
    for (int i = 0; i < g_patch_slot_count; i++) {
        if (g_patch_slots[i].offset == offset) {
            return &g_patch_slots[i];
        }
    }
    if (g_patch_slot_count < VA_MAX_PATCH_SLOTS) {
        VA_PatchSlot *slot = &g_patch_slots[g_patch_slot_count++];
        memset(slot, 0, sizeof(VA_PatchSlot));
        slot->offset = offset;
        return slot;
    }
    return NULL;
}

static BOOL va_is_valid_offset_range(uintptr_t offset) {
    if (offset == 0 || offset > 0x3FFFFFFFULL) return NO;
    if ((offset & 0x3ULL) != 0) return NO;
    return YES;
}

static BOOL va_write_u32_raw(uintptr_t addr, uint32_t value) {
    if (addr == 0) return NO;
    uintptr_t page_sz = (uintptr_t)sysconf(_SC_PAGESIZE);
    if (page_sz == 0) page_sz = 16384;
    uintptr_t page = addr & ~(page_sz - 1);

    if (mprotect((void *)page, page_sz, PROT_READ | PROT_WRITE | PROT_EXEC) != 0) {
        return NO;
    }
    *(volatile uint32_t *)addr = value;
    mprotect((void *)page, page_sz, PROT_READ | PROT_EXEC);
    va_flush_icache((void *)addr, sizeof(uint32_t));
    return YES;
}

static BOOL va_set_patch_state(uintptr_t offset, uint32_t enable_val, BOOL enable) {
    if (!g_guard_enabled) return NO;
    if (!va_is_valid_offset_range(offset)) return NO;

    uintptr_t base = va_get_base(NULL);
    if (base == 0) return NO;
    uintptr_t addr = base + offset;

    VA_PatchSlot *slot = va_find_or_create_slot(offset);
    if (!slot) return NO;

    if (enable) {
        if (!slot->has_backup) {
            slot->original_val = *(volatile uint32_t *)addr;
            slot->has_backup = YES;
        }
        slot->patched_val = enable_val;
        BOOL ok = va_write_u32_raw(addr, enable_val);
        slot->is_active = ok;
        return ok;
    } else {
        if (slot->has_backup && slot->is_active) {
            BOOL ok = va_write_u32_raw(addr, slot->original_val);
            slot->is_active = !ok;
            return ok;
        }
        slot->is_active = NO;
        return YES;
    }
}

static void va_restore_all_patches(void) {
    uintptr_t base = va_get_base(NULL);
    if (base == 0) return;
    for (int i = 0; i < g_patch_slot_count; i++) {
        VA_PatchSlot *slot = &g_patch_slots[i];
        if (slot->has_backup && slot->is_active) {
            va_write_u32_raw(base + slot->offset, slot->original_val);
            slot->is_active = NO;
        }
    }
}

static void va_clean_temp_cache_files(void) {
    NSFileManager *fm = NSFileManager.defaultManager;
    NSString *tmpDir = NSTemporaryDirectory();
    if (tmpDir.length > 0) {
        NSArray<NSString *> *tmpItems = [fm contentsOfDirectoryAtPath:tmpDir error:nil];
        for (NSString *item in tmpItems) {
            [fm removeItemAtPath:[tmpDir stringByAppendingPathComponent:item] error:nil];
        }
    }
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
    va_clean_temp_cache_files();
}

@interface VA_PassThroughWindow : UIWindow
@property (nonatomic, weak) UIView *activePanel;
@property (nonatomic, weak) UIView *toggleBtn;
@property (nonatomic, copy) void (^onThreeFingerTrigger)(void);
@end

@implementation VA_PassThroughWindow

- (BOOL)canBecomeKeyWindow {
    return NO;
}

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
                dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(0.55 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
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
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}
@end

@interface VA_MenuController : NSObject
@property (nonatomic, strong) VA_PassThroughWindow *overlayWin;
@property (nonatomic, strong) UIButton *floatingBtn;
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UIScrollView *scrollBody;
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

- (UIImage *)generateArtWallpaperWithIndex:(NSInteger)idx {
    CGSize sz = CGSizeMake(400, 480);
    UIGraphicsBeginImageContextWithOptions(sz, YES, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();

    NSArray *palettes = @[
        @[
            (id)[UIColor colorWithRed:0.06 green:0.02 blue:0.18 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.32 green:0.05 blue:0.46 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.02 green:0.22 blue:0.36 alpha:1.0].CGColor
        ],
        @[
            (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.14 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.78 green:0.12 blue:0.38 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.95 green:0.55 blue:0.12 alpha:1.0].CGColor
        ],
        @[
            (id)[UIColor colorWithRed:0.02 green:0.06 blue:0.16 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.05 green:0.48 blue:0.65 alpha:1.0].CGColor,
            (id)[UIColor colorWithRed:0.45 green:0.12 blue:0.75 alpha:1.0].CGColor
        ]
    ];

    NSArray *colors = palettes[labs(idx) % palettes.count];
    CGGradientRef grad = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, NULL);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, 0), CGPointMake(sz.width, sz.height), kCGGradientDrawsAfterEndLocation);

    CGContextSetLineWidth(ctx, 2.0);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.38 green:0.98 blue:1.0 alpha:0.28].CGColor);
    for (int i = 1; i <= 4; i++) {
        CGFloat r = i * 52.0;
        CGRect oval = CGRectMake(sz.width * 0.72 - r * 0.5, sz.height * 0.25 - r * 0.5, r, r);
        CGContextStrokeEllipseInRect(ctx, oval);
    }

    UIImage *img = UIGraphicsGetImageFromCurrentImageContext();
    CGGradientRelease(grad);
    CGColorSpaceRelease(space);
    UIGraphicsEndImageContext();
    return img;
}

- (UIWindowScene *)findBestScene {
    UIWindowScene *fallback = nil;
    for (UIScene *scene in UIApplication.sharedApplication.connectedScenes) {
        if ([scene isKindOfClass:[UIWindowScene class]]) {
            UIWindowScene *ws = (UIWindowScene *)scene;
            if (ws.activationState == UISceneActivationStateForegroundActive) {
                return ws;
            }
            if (!fallback) fallback = ws;
        }
    }
    return fallback;
}

- (void)showMenu {
    if (self.overlayWin) {
        self.overlayWin.hidden = NO;
        return;
    }

    UIWindowScene *activeScene = [self findBestScene];
    CGRect bounds = activeScene ? activeScene.coordinateSpace.bounds : UIScreen.mainScreen.bounds;

    self.overlayWin = activeScene
        ? [[VA_PassThroughWindow alloc] initWithWindowScene:activeScene]
        : [[VA_PassThroughWindow alloc] initWithFrame:bounds];

    self.overlayWin.frame = bounds;
    self.overlayWin.windowLevel = UIWindowLevelAlert + 200;
    self.overlayWin.backgroundColor = UIColor.clearColor;
    self.overlayWin.userInteractionEnabled = YES;
    self.overlayWin.hidden = NO;

    __weak typeof(self) weakSelf = self;
    self.overlayWin.onThreeFingerTrigger = ^{
        [weakSelf togglePanel];
    };

    UIViewController *rootVC = [UIViewController new];
    rootVC.view.backgroundColor = UIColor.clearColor;
    rootVC.view.frame = bounds;
    self.overlayWin.rootViewController = rootVC;

    self.floatingBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.floatingBtn.frame = CGRectMake(18, 110, 80, 36);
    self.floatingBtn.backgroundColor = [UIColor colorWithRed:0.08 green:0.06 blue:0.16 alpha:0.94];
    [self.floatingBtn setTitle:@"VIETANH" forState:UIControlStateNormal];
    [self.floatingBtn setTitleColor:[UIColor colorWithRed:0.35 green:0.98 blue:1.0 alpha:1.0] forState:UIControlStateNormal];
    self.floatingBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    self.floatingBtn.layer.cornerRadius = 12;
    self.floatingBtn.layer.borderWidth = 1.5;
    self.floatingBtn.layer.borderColor = [UIColor colorWithRed:0.92 green:0.25 blue:1.0 alpha:0.95].CGColor;
    [self.floatingBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
    [self.floatingBtn addGestureRecognizer:pan];
    [rootVC.view addSubview:self.floatingBtn];
    self.overlayWin.toggleBtn = self.floatingBtn;

    CGFloat w = MIN(360, bounds.size.width - 22);
    CGFloat h = MIN(395, bounds.size.height - 64);
    self.panelView = [[UIView alloc] initWithFrame:CGRectMake((bounds.size.width - w) / 2.0, 48, w, h)];
    self.panelView.layer.cornerRadius = 18;
    self.panelView.clipsToBounds = YES;
    self.panelView.layer.borderWidth = 1.6;
    self.panelView.layer.borderColor = [UIColor colorWithRed:0.38 green:0.98 blue:1.0 alpha:0.95].CGColor;
    self.panelView.hidden = YES;

    self.bgImageView = [[UIImageView alloc] initWithFrame:self.panelView.bounds];
    self.bgImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.bgImageView.image = [self loadSavedWallpaper] ?: [self generateArtWallpaperWithIndex:g_wallpaper_theme_idx];
    [self.panelView addSubview:self.bgImageView];

    UIView *scrim = [[UIView alloc] initWithFrame:self.panelView.bounds];
    scrim.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.48];
    [self.panelView addSubview:scrim];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, w - 122, 24)];
    titleLbl.text = @"VIETANH PRO MENU";
    titleLbl.textColor = UIColor.whiteColor;
    titleLbl.font = [UIFont boldSystemFontOfSize:14];
    [self.panelView addSubview:titleLbl];

    UIButton *bgBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    bgBtn.frame = CGRectMake(w - 104, 10, 90, 24);
    [bgBtn setTitle:@"Đổi Ảnh Nền" forState:UIControlStateNormal];
    [bgBtn setTitleColor:[UIColor colorWithRed:1.0 green:0.88 blue:0.25 alpha:1.0] forState:UIControlStateNormal];
    bgBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    [bgBtn addTarget:self action:@selector(pickWallpaper) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:bgBtn];

    self.scrollBody = [[UIScrollView alloc] initWithFrame:CGRectMake(10, 40, w - 20, h - 116)];
    self.scrollBody.showsVerticalScrollIndicator = YES;
    [self.panelView addSubview:self.scrollBody];

    CGFloat rowW = self.scrollBody.bounds.size.width;
    CGFloat y = 0;

    [self addSectionHeaderAtY:y text:@"ESP VISUAL" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"ESP Box (0x00110010)" tag:201 state:g_esp_box width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"ESP Line (0x00110020)" tag:202 state:g_esp_line width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"ESP Health / HP (0x00110030)" tag:203 state:g_esp_hp width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"ESP Skeleton (0x00110040)" tag:204 state:g_esp_skeleton width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"ESP Distance (0x00110050)" tag:205 state:g_esp_distance width:rowW]; y += 40;

    [self addSectionHeaderAtY:y text:@"AIM & COMBAT" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"Aim Assist (0x00220010)" tag:301 state:g_aim_assist width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Aim FOV Ring (0x00220020)" tag:302 state:g_aim_fov_ring width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Aim Smooth (0x00220030)" tag:303 state:g_aim_smooth width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Target Lock (0x00220040)" tag:304 state:g_aim_lock width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Recoil Control (0x00220050)" tag:305 state:g_recoil_ctrl width:rowW]; y += 40;

    [self addSectionHeaderAtY:y text:@"VISUAL & SAFETY GUARD" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"Camera FOV (0x00330010)" tag:401 state:g_camera_fov width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"FPS Unlock (0x00330020)" tag:402 state:g_fps_unlock width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Shader Glow (0x00330030)" tag:403 state:g_shader_glow width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Touch Boost (0x00330040)" tag:404 state:g_touch_boost width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Patch Guard & Restore" tag:405 state:g_guard_enabled width:rowW]; y += 40;

    self.scrollBody.contentSize = CGSizeMake(rowW, y);

    UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    resetBtn.frame = CGRectMake(14, h - 68, (w - 36) / 2.0, 32);
    resetBtn.backgroundColor = [UIColor colorWithRed:0.12 green:0.58 blue:0.92 alpha:0.94];
    [resetBtn setTitle:@"RESET ACC KHÁCH" forState:UIControlStateNormal];
    [resetBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    resetBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    resetBtn.layer.cornerRadius = 9;
    [resetBtn addTarget:self action:@selector(onResetGuestTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:resetBtn];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(14 + (w - 36) / 2.0 + 8, h - 68, (w - 36) / 2.0, 32);
    closeBtn.backgroundColor = [UIColor colorWithRed:0.85 green:0.18 blue:0.45 alpha:0.94];
    [closeBtn setTitle:@"ẨN MENU" forState:UIControlStateNormal];
    [closeBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:11];
    closeBtn.layer.cornerRadius = 9;
    [closeBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:closeBtn];

    self.statusLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, h - 32, w - 28, 22)];
    self.statusLbl.text = @"3 ngón: Bật/Tắt | Guard & Restore: ON";
    self.statusLbl.textColor = [UIColor colorWithRed:0.75 green:0.98 blue:1.0 alpha:0.95];
    self.statusLbl.font = [UIFont systemFontOfSize:10];
    self.statusLbl.textAlignment = NSTextAlignmentCenter;
    [self.panelView addSubview:self.statusLbl];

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

- (void)addSectionHeaderAtY:(CGFloat)y text:(NSString *)text width:(CGFloat)w {
    UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(4, y, w - 8, 18)];
    hdr.text = text;
    hdr.textColor = [UIColor colorWithRed:0.45 green:0.98 blue:1.0 alpha:0.95];
    hdr.font = [UIFont boldSystemFontOfSize:11];
    [self.scrollBody addSubview:hdr];
}

- (void)addSwitchRowAtY:(CGFloat)y title:(NSString *)title tag:(NSInteger)tag state:(BOOL)state width:(CGFloat)w {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 32)];
    row.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.68];
    row.layer.cornerRadius = 8;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 0, w - 68, 32)];
    lbl.text = title;
    lbl.textColor = UIColor.whiteColor;
    lbl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [row addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 56, 1, 50, 30)];
    sw.transform = CGAffineTransformMakeScale(0.78, 0.78);
    sw.tag = tag;
    sw.on = state;
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:sw];

    [self.scrollBody addSubview:row];
}

- (void)switchChanged:(UISwitch *)sender {
    switch (sender.tag) {
        case 201: g_esp_box      = sender.on; va_set_patch_state(VA_OFFSET_ESP_BOX,         0xD65F03C0, g_esp_box); break;
        case 202: g_esp_line     = sender.on; va_set_patch_state(VA_OFFSET_ESP_LINE,        0xD65F03C0, g_esp_line); break;
        case 203: g_esp_hp       = sender.on; va_set_patch_state(VA_OFFSET_ESP_HP,          0xD65F03C0, g_esp_hp); break;
        case 204: g_esp_skeleton = sender.on; va_set_patch_state(VA_OFFSET_ESP_SKELETON,    0xD65F03C0, g_esp_skeleton); break;
        case 205: g_esp_distance = sender.on; va_set_patch_state(VA_OFFSET_ESP_DISTANCE,    0xD65F03C0, g_esp_distance); break;
        case 301: g_aim_assist   = sender.on; va_set_patch_state(VA_OFFSET_AIM_ASSIST,      0xD65F03C0, g_aim_assist); break;
        case 302: g_aim_fov_ring = sender.on; va_set_patch_state(VA_OFFSET_AIM_FOV_RING,    0xD65F03C0, g_aim_fov_ring); break;
        case 303: g_aim_smooth   = sender.on; va_set_patch_state(VA_OFFSET_AIM_SMOOTH,      0xD65F03C0, g_aim_smooth); break;
        case 304: g_aim_lock     = sender.on; va_set_patch_state(VA_OFFSET_AIM_TARGET_LOCK, 0xD65F03C0, g_aim_lock); break;
        case 305: g_recoil_ctrl  = sender.on; va_set_patch_state(VA_OFFSET_RECOIL_CTRL,     0xD65F03C0, g_recoil_ctrl); break;
        case 401: g_camera_fov   = sender.on; va_set_patch_state(VA_OFFSET_CAMERA_FOV,      0xD65F03C0, g_camera_fov); break;
        case 402: g_fps_unlock   = sender.on; va_set_patch_state(VA_OFFSET_FPS_UNLOCK,      0xD65F03C0, g_fps_unlock); break;
        case 403: g_shader_glow  = sender.on; va_set_patch_state(VA_OFFSET_SHADER_GLOW,     0xD65F03C0, g_shader_glow); break;
        case 404: g_touch_boost  = sender.on; va_set_patch_state(VA_OFFSET_TOUCH_BOOST,     0xD65F03C0, g_touch_boost); break;
        case 405:
            g_guard_enabled = sender.on;
            if (!g_guard_enabled) {
                va_restore_all_patches();
                self.statusLbl.text = @"Guard OFF — Đã khôi phục byte gốc";
            } else {
                va_clean_temp_cache_files();
                self.statusLbl.text = @"Guard ON — Đã dọn cache tạm";
            }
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
    UIImage *saved = [self loadSavedWallpaper];
    if (saved) {
        self.bgImageView.image = saved;
        self.statusLbl.text = @"Đã nạp ảnh nền tùy chỉnh";
        return;
    }
    g_wallpaper_theme_idx += 1;
    self.bgImageView.image = [self generateArtWallpaperWithIndex:g_wallpaper_theme_idx];
    self.statusLbl.text = [NSString stringWithFormat:@"Đã đổi theme nền #%ld", (long)(g_wallpaper_theme_idx % 3) + 1];
}
@end

static void va_watch_scene_notifications(void) {
    NSNotificationCenter *nc = NSNotificationCenter.defaultCenter;
    [nc addObserverForName:UISceneWillEnterForegroundNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        [[VA_MenuController shared] showMenu];
    }];
    [nc addObserverForName:UIApplicationDidBecomeActiveNotification object:nil queue:[NSOperationQueue mainQueue] usingBlock:^(NSNotification *note) {
        [[VA_MenuController shared] showMenu];
    }];
}

__attribute__((constructor))
static void va_dylib_entry(void) {
    va_clean_temp_cache_files();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        va_watch_scene_notifications();
        [[VA_MenuController shared] showMenu];
    });
}
