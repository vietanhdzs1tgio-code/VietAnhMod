#import <UIKit/UIKit.h>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <string>
#include <vector>
#include <thread>
#include <chrono>
#include <atomic>
#include <mutex>
#include <random>
#include <sys/sysctl.h>
#include <unistd.h>

namespace unc_ff_ui {

enum AimBone : int {
    BONE_HEAD = 0,
    BONE_NECK = 1,
    BONE_BODY = 2
};

struct PatchDef {
    const char* key;
    const char* label;
    uint64_t rva;
    const char* hex_on;
    const char* hex_off;
    bool default_on;
};

static const PatchDef k_patches[] = {
    {"aimbot", "aimbot / aim silent", 0x0ULL, nullptr, nullptr, false},
    {"aimlock", "aimlock", 0x0ULL, nullptr, nullptr, false},
    {"headshot_assist", "headshot assist", 0x0ULL, nullptr, nullptr, false},
    {"run_shoot", "chay ban", 0xfa54e4ULL, "0100A0E31EFF2FE1", nullptr, false},
    {"fast_swap_1s", "doi vu khi 1s", 0xfb1374ULL, "0100A0E31EFF2FE1", nullptr, false},
    {"mod_v", "mod chu v", 0x157a450ULL, "0100A0E31EFF2FE1", nullptr, false},
    {"awm_crosshair", "tam awm", 0x1613880ULL, "0100A0E31EFF2FE1", nullptr, false},
    {"fast_medkit", "quan mau nhanh", 0x1ebac00ULL, "400F43E31EFF2FE1", nullptr, false},
    {"run_medkit", "chay quan mau", 0x2d78510ULL, "0100A0E31EFF2FE1", nullptr, false},
    {"camera_hacker", "camera hacker", 0xfbb300ULL, "0100A0E31EFF2FE1", nullptr, false},
    {"speed_hack", "speed hack", 0x1eb7a2cULL, "BD0F43E31EFF2FE1", nullptr, false},
    {"reset_guest", "reset guest", 0x14d6860ULL, "0100A0E31EFF2FE1", nullptr, false},
    {"ghost_hack", "ghost hack", 0x226c908ULL, "0000A0E31EFF2FE1", "F04F2DE91CB08DE2", false},
    {"dark_sky", "troi toi (0x30119c)", 0x30119cULL, "000080BF", nullptr, false},
    {"magic_bullet", "magic bullet (0x62d7dc)", 0x62d7dcULL, "9A99993F", nullptr, false},
    {"stone_wall_1", "xuyen da 1 (0xb797c8)", 0xb797c8ULL, "00000000", nullptr, false},
    {"stone_wall_2", "xuyen da 2 (0xb797d8)", 0xb797d8ULL, "00000000", nullptr, false},
    {"stone_wall_3", "xuyen da 3 (0xb79808)", 0xb79808ULL, "00000000", nullptr, false},
    {"white_body", "white body (0x1a11248)", 0x1a11248ULL, "00000000", nullptr, false},
    {"red_damage", "red damage numbers", 0x0ULL, nullptr, nullptr, false},
    {"antenna_head", "antenna dau", 0x0ULL, nullptr, nullptr, false},
    {"fps_60", "fps 60", 0x0ULL, nullptr, nullptr, false},
    {"hz_90", "hz 90", 0x0ULL, nullptr, nullptr, false},
    {"dpi_sens", "dpi sensitivity", 0x0ULL, nullptr, nullptr, true},
    {"antiban", "antiban guard", 0x4a5d53cULL, "0100A0E31EFF2FE1", nullptr, true}
};

constexpr size_t k_patch_count = sizeof(k_patches) / sizeof(k_patches[0]);

struct State {
    std::atomic<bool> running{false};
    std::atomic<bool> toggles[k_patch_count];
    std::atomic<int> aim_bone{BONE_HEAD};
    std::atomic<float> fov{150.0f};
    std::atomic<float> aim_range{200.0f};
    std::atomic<int> tick_min_ms{18};
    std::atomic<int> tick_max_ms{42};

    State() {
        for (size_t i = 0; i < k_patch_count; ++i) {
            toggles[i].store(k_patches[i].default_on);
        }
    }
};

static State g_state;
static std::mutex g_mtx;
static std::thread g_worker;

static int rand_int(int lo, int hi) {
    if (lo > hi) {
        int t = lo;
        lo = hi;
        hi = t;
    }
    static thread_local std::mt19937 rng{std::random_device{}()};
    std::uniform_int_distribution<int> d(lo, hi);
    return d(rng);
}

static bool is_traced() {
    int mib[4] = {CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid()};
    struct kinfo_proc info {};
    size_t len = sizeof(info);
    if (sysctl(mib, 4, &info, &len, nullptr, 0) != 0) return false;
    return (info.kp_proc.p_flag & P_TRACED) != 0;
}

static void scrub_env() {
    const char* keys[] = {
        "DYLD_INSERT_LIBRARIES",
        "DYLD_FORCE_FLAT_NAMESPACE",
        "_MSS",
        "FRIDA"
    };
    for (const char* k : keys) {
        unsetenv(k);
    }
}

static size_t find_idx(const char* key) {
    if (!key) return k_patch_count;
    for (size_t i = 0; i < k_patch_count; ++i) {
        if (std::strcmp(k_patches[i].key, key) == 0) return i;
    }
    return k_patch_count;
}

static void guard_tick() {
    size_t idx = find_idx("antiban");
    if (idx < k_patch_count && !g_state.toggles[idx].load()) return;
    scrub_env();
    if (is_traced()) {
        g_state.tick_min_ms.store(35);
        g_state.tick_max_ms.store(80);
    }
}

static void loop_fn() {
    uint64_t n = 0;
    while (g_state.running.load()) {
        ++n;
        if (n % 50 == 1) {
            guard_tick();
        }
        int lo = g_state.tick_min_ms.load();
        int hi = g_state.tick_max_ms.load();
        int d = rand_int(lo, hi);
        size_t ab_idx = find_idx("antiban");
        if (ab_idx < k_patch_count && g_state.toggles[ab_idx].load() && rand_int(1, 100) <= 6) {
            d += rand_int(15, 45);
        }
        std::this_thread::sleep_for(std::chrono::milliseconds(d));
    }
}

extern "C" void unc_ff_set_key_toggle(const char* key, int enabled) {
    size_t idx = find_idx(key);
    if (idx < k_patch_count) {
        g_state.toggles[idx].store(enabled != 0);
    }
}

extern "C" int unc_ff_get_key_toggle(const char* key) {
    size_t idx = find_idx(key);
    if (idx >= k_patch_count) return 0;
    return g_state.toggles[idx].load() ? 1 : 0;
}

} // namespace unc_ff_ui

@interface UncPassThroughWindow : UIWindow
@property (nonatomic, weak) UIView *bubbleView;
@property (nonatomic, weak) UIView *menuView;
@end

@implementation UncPassThroughWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    if (self.hidden || self.alpha <= 0.01) return nil;
    if (self.menuView && !self.menuView.hidden) {
        CGPoint pMenu = [self convertPoint:point toView:self.menuView];
        UIView *hitMenu = [self.menuView hitTest:pMenu withEvent:event];
        if (hitMenu) return hitMenu;
    }
    if (self.bubbleView && !self.bubbleView.hidden) {
        CGPoint pBubble = [self convertPoint:point toView:self.bubbleView];
        UIView *hitBubble = [self.bubbleView hitTest:pBubble withEvent:event];
        if (hitBubble) return hitBubble;
    }
    return nil;
}
@end

@interface UncMenuHost : NSObject
@property (nonatomic, strong) UncPassThroughWindow *overlayWin;
@property (nonatomic, strong) UIButton *bubbleBtn;
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UIView *navView;
@property (nonatomic, strong) UIScrollView *contentScroll;
@property (nonatomic, strong) NSMutableArray<UIButton *> *navButtons;
@property (nonatomic, assign) NSInteger activeTab;
@property (nonatomic, strong) UILabel *fovValLabel;
@property (nonatomic, strong) UILabel *rangeValLabel;
@property (nonatomic, strong) NSMutableArray<UIButton *> *boneButtons;
@end

@implementation UncMenuHost

+ (instancetype)shared {
    static UncMenuHost *inst = nil;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{
        inst = [[UncMenuHost alloc] init];
    });
    return inst;
}

- (void)installOverlay {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (self.overlayWin) return;
        UIWindowScene *scene = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]] &&
                (s.activationState == UISceneActivationStateForegroundActive ||
                 s.activationState == UISceneActivationStateForegroundInactive)) {
                scene = (UIWindowScene *)s;
                break;
            }
        }
        CGRect bounds = scene ? scene.coordinateSpace.bounds : [UIScreen mainScreen].bounds;
        UncPassThroughWindow *win = scene
            ? [[UncPassThroughWindow alloc] initWithWindowScene:scene]
            : [[UncPassThroughWindow alloc] initWithFrame:bounds];
        win.backgroundColor = [UIColor clearColor];
        win.windowLevel = UIWindowLevelAlert + 100.0;
        UIViewController *root = [[UIViewController alloc] init];
        root.view.backgroundColor = [UIColor clearColor];
        win.rootViewController = root;
        win.hidden = NO;

        UIButton *bubble = [UIButton buttonWithType:UIButtonTypeCustom];
        bubble.frame = CGRectMake(24.0, bounds.size.height * 0.5 - 26.0, 52.0, 52.0);
        bubble.backgroundColor = [UIColor colorWithRed:0.09 green:0.09 blue:0.11 alpha:0.94];
        bubble.layer.cornerRadius = 26.0;
        bubble.layer.borderWidth = 1.5;
        bubble.layer.borderColor = [UIColor colorWithRed:0.90 green:0.22 blue:0.22 alpha:0.95].CGColor;
        [bubble setTitle:@"UNC" forState:UIControlStateNormal];
        [bubble setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
        bubble.titleLabel.font = [UIFont boldSystemFontOfSize:12.0];
        [bubble addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handlePan:)];
        [bubble addGestureRecognizer:pan];
        [root.view addSubview:bubble];

        CGFloat pw = MIN(560.0, bounds.size.width - 40.0);
        CGFloat ph = MIN(340.0, bounds.size.height - 32.0);
        UIView *panel = [[UIView alloc] initWithFrame:CGRectMake((bounds.size.width - pw) * 0.5,
                                                                 (bounds.size.height - ph) * 0.5,
                                                                 pw, ph)];
        panel.backgroundColor = [UIColor colorWithRed:0.10 green:0.10 blue:0.11 alpha:0.97];
        panel.layer.cornerRadius = 12.0;
        panel.layer.borderWidth = 1.0;
        panel.layer.borderColor = [UIColor colorWithWhite:1.0 alpha:0.10].CGColor;
        panel.clipsToBounds = YES;
        panel.hidden = YES;
        [root.view addSubview:panel];

        CGFloat navW = 148.0;
        UIView *nav = [[UIView alloc] initWithFrame:CGRectMake(0, 0, navW, ph)];
        nav.backgroundColor = [UIColor colorWithRed:0.07 green:0.07 blue:0.08 alpha:1.0];
        [panel addSubview:nav];

        NSArray<NSString *> *tabs = @[@"aim silent", @"hien thi", @"cai dat"];
        self.navButtons = [NSMutableArray array];
        for (NSInteger i = 0; i < (NSInteger)tabs.count; ++i) {
            UIButton *tb = [UIButton buttonWithType:UIButtonTypeCustom];
            tb.frame = CGRectMake(8.0, 24.0 + i * 54.0, navW - 16.0, 44.0);
            tb.tag = i;
            tb.layer.cornerRadius = 8.0;
            tb.contentHorizontalAlignment = UIControlContentHorizontalAlignmentLeft;
            tb.titleEdgeInsets = UIEdgeInsetsMake(0, 12.0, 0, 0);
            tb.titleLabel.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightSemibold];
            [tb setTitle:tabs[i] forState:UIControlStateNormal];
            [tb addTarget:self action:@selector(selectTab:) forControlEvents:UIControlEventTouchUpInside];
            [nav addSubview:tb];
            [self.navButtons addObject:tb];
        }

        UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
        closeBtn.frame = CGRectMake(pw - 38.0, 8.0, 30.0, 30.0);
        [closeBtn setTitle:@"x" forState:UIControlStateNormal];
        [closeBtn setTitleColor:[UIColor lightGrayColor] forState:UIControlStateNormal];
        closeBtn.titleLabel.font = [UIFont systemFontOfSize:17.0 weight:UIFontWeightBold];
        [closeBtn addTarget:self action:@selector(toggleMenu) forControlEvents:UIControlEventTouchUpInside];
        [panel addSubview:closeBtn];

        UIScrollView *scroll = [[UIScrollView alloc] initWithFrame:CGRectMake(navW + 12.0, 42.0, pw - navW - 24.0, ph - 52.0)];
        scroll.showsVerticalScrollIndicator = YES;
        [panel addSubview:scroll];

        self.overlayWin = win;
        win.bubbleView = bubble;
        win.menuView = panel;
        self.bubbleBtn = bubble;
        self.panelView = panel;
        self.navView = nav;
        self.contentScroll = scroll;
        self.activeTab = 0;
        [self refreshNavStyles];
        [self rebuildTabContent];
    });
}

- (void)handlePan:(UIPanGestureRecognizer *)pan {
    UIView *v = pan.view;
    if (!v || !v.superview) return;
    CGPoint pt = [pan locationInView:v.superview];
    CGFloat hw = v.bounds.size.width * 0.5;
    CGFloat hh = v.bounds.size.height * 0.5;
    CGFloat cx = MIN(MAX(pt.x, hw + 8.0), v.superview.bounds.size.width - hw - 8.0);
    CGFloat cy = MIN(MAX(pt.y, hh + 8.0), v.superview.bounds.size.height - hh - 8.0);
    v.center = CGPointMake(cx, cy);
}

- (void)toggleMenu {
    if (!self.panelView) return;
    self.panelView.hidden = !self.panelView.hidden;
    if (!self.panelView.hidden) {
        [self rebuildTabContent];
    }
}

- (void)selectTab:(UIButton *)sender {
    self.activeTab = sender.tag;
    [self refreshNavStyles];
    [self rebuildTabContent];
}

- (void)refreshNavStyles {
    for (NSInteger i = 0; i < (NSInteger)self.navButtons.count; ++i) {
        UIButton *b = self.navButtons[i];
        BOOL sel = (i == self.activeTab);
        b.backgroundColor = sel ? [UIColor colorWithRed:0.18 green:0.18 blue:0.20 alpha:1.0]
                                : [UIColor clearColor];
        [b setTitleColor:(sel ? [UIColor whiteColor] : [UIColor colorWithWhite:0.65 alpha:1.0])
                forState:UIControlStateNormal];
    }
}

- (void)addToggleRow:(NSString *)title key:(const char *)key y:(CGFloat *)y w:(CGFloat)w {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, *y, w, 42.0)];
    row.backgroundColor = [UIColor colorWithRed:0.14 green:0.14 blue:0.16 alpha:1.0];
    row.layer.cornerRadius = 8.0;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(12.0, 0, w - 74.0, 42.0)];
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:13.0 weight:UIFontWeightMedium];
    [row addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectMake(w - 60.0, 5.5, 51.0, 31.0)];
    sw.onTintColor = [UIColor colorWithRed:0.85 green:0.20 blue:0.20 alpha:1.0];
    sw.on = (unc_ff_ui::unc_ff_get_key_toggle(key) != 0);
    sw.accessibilityIdentifier = [NSString stringWithUTF8String:key];
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    [row addSubview:sw];

    [self.contentScroll addSubview:row];
    *y += 48.0;
}

- (void)switchChanged:(UISwitch *)sw {
    const char *k = sw.accessibilityIdentifier.UTF8String;
    unc_ff_ui::unc_ff_set_key_toggle(k, sw.on ? 1 : 0);
}

- (void)boneSelected:(UIButton *)btn {
    unc_ff_ui::g_state.aim_bone.store((int)btn.tag);
    for (UIButton *b in self.boneButtons) {
        BOOL sel = (b.tag == btn.tag);
        b.backgroundColor = sel ? [UIColor colorWithRed:0.26 green:0.26 blue:0.29 alpha:1.0]
                                : [UIColor colorWithRed:0.13 green:0.13 blue:0.15 alpha:1.0];
        [b setTitleColor:(sel ? [UIColor whiteColor] : [UIColor lightGrayColor]) forState:UIControlStateNormal];
    }
}

- (void)fovChanged:(UISlider *)sl {
    unc_ff_ui::g_state.fov.store(sl.value);
    self.fovValLabel.text = [NSString stringWithFormat:@"%.0f", sl.value];
}

- (void)rangeChanged:(UISlider *)sl {
    unc_ff_ui::g_state.aim_range.store(sl.value);
    self.rangeValLabel.text = [NSString stringWithFormat:@"%.0f", sl.value];
}

- (void)rebuildTabContent {
    for (UIView *sub in self.contentScroll.subviews) {
        [sub removeFromSuperview];
    }
    CGFloat w = self.contentScroll.bounds.size.width;
    if (w <= 40.0) w = 360.0;
    CGFloat y = 4.0;

    UILabel *hdr = [[UILabel alloc] initWithFrame:CGRectMake(0, y, w, 24.0)];
    hdr.textColor = [UIColor whiteColor];
    hdr.font = [UIFont systemFontOfSize:15.0 weight:UIFontWeightBold];

    UILabel *sub = [[UILabel alloc] initWithFrame:CGRectMake(0, y + 22.0, w, 18.0)];
    sub.textColor = [UIColor colorWithWhite:0.65 alpha:1.0];
    sub.font = [UIFont systemFontOfSize:11.0];

    if (self.activeTab == 0) {
        hdr.text = @"aim silent";
        sub.text = @"dung aim silent co chung muc de giu on dinh.";
        [self.contentScroll addSubview:hdr];
        [self.contentScroll addSubview:sub];
        y += 46.0;

        [self addToggleRow:@"bat aim silent / aimbot" key:"aimbot" y:&y w:w];
        [self addToggleRow:@"aimlock" key:"aimlock" y:&y w:w];
        [self addToggleRow:@"headshot assist" key:"headshot_assist" y:&y w:w];
        [self addToggleRow:@"chay ban (0xfa54e4)" key:"run_shoot" y:&y w:w];
        [self addToggleRow:@"doi vu khi 1s (0xfb1374)" key:"fast_swap_1s" y:&y w:w];
        [self addToggleRow:@"magic bullet (0x62d7dc)" key:"magic_bullet" y:&y w:w];

        UILabel *boneLbl = [[UILabel alloc] initWithFrame:CGRectMake(0, y, w, 20.0)];
        boneLbl.text = @"vi tri ngam";
        boneLbl.textColor = [UIColor lightGrayColor];
        boneLbl.font = [UIFont systemFontOfSize:12.0];
        [self.contentScroll addSubview:boneLbl];
        y += 24.0;

        UIView *boneBox = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 36.0)];
        boneBox.backgroundColor = [UIColor colorWithRed:0.13 green:0.13 blue:0.15 alpha:1.0];
        boneBox.layer.cornerRadius = 8.0;
        NSArray<NSString *> *bones = @[@"dau", @"co", @"than"];
        self.boneButtons = [NSMutableArray array];
        CGFloat bw = w / 3.0;
        int curBone = unc_ff_ui::g_state.aim_bone.load();
        for (NSInteger i = 0; i < 3; ++i) {
            UIButton *bb = [UIButton buttonWithType:UIButtonTypeCustom];
            bb.frame = CGRectMake(i * bw + 2.0, 2.0, bw - 4.0, 32.0);
            bb.tag = i;
            bb.layer.cornerRadius = 6.0;
            bb.titleLabel.font = [UIFont systemFontOfSize:12.0 weight:UIFontWeightSemibold];
            [bb setTitle:bones[i] forState:UIControlStateNormal];
            BOOL sel = ((int)i == curBone);
            bb.backgroundColor = sel ? [UIColor colorWithRed:0.26 green:0.26 blue:0.29 alpha:1.0]
                                    : [UIColor clearColor];
            [bb setTitleColor:(sel ? [UIColor whiteColor] : [UIColor lightGrayColor]) forState:UIControlStateNormal];
            [bb addTarget:self action:@selector(boneSelected:) forControlEvents:UIControlEventTouchUpInside];
            [boneBox addSubview:bb];
            [self.boneButtons addObject:bb];
        }
        [self.contentScroll addSubview:boneBox];
        y += 44.0;

        UIView *fovCard = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 62.0)];
        fovCard.backgroundColor = [UIColor colorWithRed:0.14 green:0.14 blue:0.16 alpha:1.0];
        fovCard.layer.cornerRadius = 8.0;
        UILabel *fovTitle = [[UILabel alloc] initWithFrame:CGRectMake(12.0, 8.0, w * 0.6, 18.0)];
        fovTitle.text = @"vong fov";
        fovTitle.textColor = [UIColor whiteColor];
        fovTitle.font = [UIFont systemFontOfSize:13.0];
        [fovCard addSubview:fovTitle];

        self.fovValLabel = [[UILabel alloc] initWithFrame:CGRectMake(w - 64.0, 8.0, 52.0, 18.0)];
        self.fovValLabel.text = [NSString stringWithFormat:@"%.0f", unc_ff_ui::g_state.fov.load()];
        self.fovValLabel.textColor = [UIColor whiteColor];
        self.fovValLabel.textAlignment = NSTextAlignmentRight;
        self.fovValLabel.font = [UIFont monospacedDigitSystemFontOfSize:13.0 weight:UIFontWeightBold];
        [fovCard addSubview:self.fovValLabel];

        UISlider *fovSl = [[UISlider alloc] initWithFrame:CGRectMake(12.0, 30.0, w - 24.0, 24.0)];
        fovSl.minimumValue = 10.0;
        fovSl.maximumValue = 360.0;
        fovSl.value = unc_ff_ui::g_state.fov.load();
        fovSl.minimumTrackTintColor = [UIColor whiteColor];
        [fovSl addTarget:self action:@selector(fovChanged:) forControlEvents:UIControlEventValueChanged];
        [fovCard addSubview:fovSl];
        [self.contentScroll addSubview:fovCard];
        y += 68.0;

        UIView *rngCard = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 62.0)];
        rngCard.backgroundColor = [UIColor colorWithRed:0.14 green:0.14 blue:0.16 alpha:1.0];
        rngCard.layer.cornerRadius = 8.0;
        UILabel *rngTitle = [[UILabel alloc] initWithFrame:CGRectMake(12.0, 8.0, w * 0.6, 18.0)];
        rngTitle.text = @"tam aim (m)";
        rngTitle.textColor = [UIColor whiteColor];
        rngTitle.font = [UIFont systemFontOfSize:13.0];
        [rngCard addSubview:rngTitle];

        self.rangeValLabel = [[UILabel alloc] initWithFrame:CGRectMake(w - 64.0, 8.0, 52.0, 18.0)];
        self.rangeValLabel.text = [NSString stringWithFormat:@"%.0f", unc_ff_ui::g_state.aim_range.load()];
        self.rangeValLabel.textColor = [UIColor whiteColor];
        self.rangeValLabel.textAlignment = NSTextAlignmentRight;
        self.rangeValLabel.font = [UIFont monospacedDigitSystemFontOfSize:13.0 weight:UIFontWeightBold];
        [rngCard addSubview:self.rangeValLabel];

        UISlider *rngSl = [[UISlider alloc] initWithFrame:CGRectMake(12.0, 30.0, w - 24.0, 24.0)];
        rngSl.minimumValue = 20.0;
        rngSl.maximumValue = 500.0;
        rngSl.value = unc_ff_ui::g_state.aim_range.load();
        rngSl.minimumTrackTintColor = [UIColor whiteColor];
        [rngSl addTarget:self action:@selector(rangeChanged:) forControlEvents:UIControlEventValueChanged];
        [rngCard addSubview:rngSl];
        [self.contentScroll addSubview:rngCard];
        y += 68.0;
    } else if (self.activeTab == 1) {
        hdr.text = @"hien thi";
        sub.text = @"trang thai hien thi va khung nhin.";
        [self.contentScroll addSubview:hdr];
        [self.contentScroll addSubview:sub];
        y += 46.0;

        [self addToggleRow:@"troi toi (0x30119c)" key:"dark_sky" y:&y w:w];
        [self addToggleRow:@"white body (0x1a11248)" key:"white_body" y:&y w:w];
        [self addToggleRow:@"red damage numbers" key:"red_damage" y:&y w:w];
        [self addToggleRow:@"antenna dau" key:"antenna_head" y:&y w:w];
        [self addToggleRow:@"xuyen da 1 (0xb797c8)" key:"stone_wall_1" y:&y w:w];
        [self addToggleRow:@"xuyen da 2 (0xb797d8)" key:"stone_wall_2" y:&y w:w];
        [self addToggleRow:@"xuyen da 3 (0xb79808)" key:"stone_wall_3" y:&y w:w];
        [self addToggleRow:@"tam awm (0x1613880)" key:"awm_crosshair" y:&y w:w];
        [self addToggleRow:@"camera hacker (0xfbb300)" key:"camera_hacker" y:&y w:w];
    } else {
        hdr.text = @"cai dat";
        sub.text = @"chuyen dong, tien ich va antiban guard.";
        [self.contentScroll addSubview:hdr];
        [self.contentScroll addSubview:sub];
        y += 46.0;

        [self addToggleRow:@"antiban guard (0x4a5d53c)" key:"antiban" y:&y w:w];
        [self addToggleRow:@"dpi sensitivity" key:"dpi_sens" y:&y w:w];
        [self addToggleRow:@"fps 60" key:"fps_60" y:&y w:w];
        [self addToggleRow:@"hz 90" key:"hz_90" y:&y w:w];
        [self addToggleRow:@"speed hack (0x1eb7a2c)" key:"speed_hack" y:&y w:w];
        [self addToggleRow:@"ghost hack (0x226c908)" key:"ghost_hack" y:&y w:w];
        [self addToggleRow:@"quan mau nhanh (0x1ebac00)" key:"fast_medkit" y:&y w:w];
        [self addToggleRow:@"chay quan mau (0x2d78510)" key:"run_medkit" y:&y w:w];
        [self addToggleRow:@"mod chu v (0x157a450)" key:"mod_v" y:&y w:w];
        [self addToggleRow:@"reset guest (0x14d6860)" key:"reset_guest" y:&y w:w];
    }

    self.contentScroll.contentSize = CGSizeMake(w, y + 12.0);
}

@end

static void start_all() {
    std::lock_guard<std::mutex> lk(g_mtx);
    if (!unc_ff_ui::g_worker.joinable()) {
        unc_ff_ui::g_state.running.store(true);
        unc_ff_ui::g_worker = std::thread(unc_ff_ui::loop_fn);
    }
    [[UncMenuHost shared] installOverlay];
}

static void stop_all() {
    unc_ff_ui::g_state.running.store(false);
    std::lock_guard<std::mutex> lk(g_mtx);
    if (unc_ff_ui::g_worker.joinable()) {
        unc_ff_ui::g_worker.join();
    }
}

__attribute__((constructor))
static void unc_ff_ui_ctor() {
    start_all();
}

__attribute__((destructor))
static void unc_ff_ui_dtor() {
    stop_all();
}
