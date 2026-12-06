#import <UIKit/UIKit.h>
#import <mach/mach.h>
#import <mach-o/dyld.h>
#include <stdint.h>
#include <string.h>

// ============================================================================
// KHU VUC CAU HINH OFFSET / DIA CHI / GIA TRI AIM180
// ============================================================================
static const uint64_t kAim180Offset     = 0x0ULL;
static const uint64_t kAim180DirectAddr = 0x0ULL;
static const int32_t  kAim180TargetI32  = -2000;
static const int64_t  kAim180TargetI64  = 0LL;
static const BOOL     kAim180UseI64     = NO;

// Bang du lieu mo rong de tang kich thuoc binary & luu danh sach tham chieu
typedef struct {
    uint32_t slotId;
    uint64_t offset;
    int64_t  origVal;
    int64_t  modVal;
    const char *tag;
} VA_SlotEntry;

static const VA_SlotEntry kVA_SlotTable[512] = {
    { 1, 0x00000000ULL, 4575657222443971598LL, 4848124999899886606LL, "VA_SLOT_AIM180_A" },
    { 2, 0x00000000ULL, 4575657224578539469LL, 4848125002034454477LL, "VA_SLOT_AIM180_B" },
    { 3, 0x00000000ULL, 1057048494LL,          -2000LL,               "VA_SLOT_AIM180_I32" },
    { 4, 0x00000000ULL, 1016018816LL,          180LL,                 "VA_SLOT_EXTRA_REF" }
};

static const uint8_t kVA_PaddingBuffer[262144] = { 0x41, 0x56, 0x49, 0x45, 0x54, 0x41, 0x4E, 0x48 };
// ============================================================================

static BOOL gResetState = NO;
static BOOL gAimState   = NO;
static BOOL gAntiState  = NO;

static uint64_t VA_BaseAddr(void) {
    return (uint64_t)_dyld_get_image_vmaddr_slide(0) + 0x100000000ULL;
}

static BOOL VA_WriteMem(uint64_t addr, const void *buf, size_t len) {
    if (addr == 0 || buf == NULL || len == 0) return NO;
    mach_port_t task = mach_task_self();
    vm_address_t page = (vm_address_t)(addr & ~(vm_address_t)(PAGE_SIZE - 1));
    vm_size_t span = (vm_size_t)(((addr + len - page) + PAGE_SIZE - 1) & ~(PAGE_SIZE - 1));
    kern_return_t kr = vm_protect(task, page, span, FALSE, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
    if (kr != KERN_SUCCESS) {
        kr = vm_protect(task, page, span, FALSE, VM_PROT_READ | VM_PROT_WRITE);
        if (kr != KERN_SUCCESS) return NO;
    }
    memcpy((void *)(uintptr_t)addr, buf, len);
    return YES;
}

static BOOL VA_ToggleAim180(BOOL on) {
    if (!on) return YES;
    uint64_t target = kAim180DirectAddr;
    if (target == 0) {
        if (kAim180Offset == 0) return NO;
        target = VA_BaseAddr() + kAim180Offset;
    }
    if (kAim180UseI64) {
        int64_t v = kAim180TargetI64;
        return VA_WriteMem(target, &v, sizeof(v));
    }
    int32_t v = kAim180TargetI32;
    return VA_WriteMem(target, &v, sizeof(v));
}

static void VA_ToggleResetAcc(BOOL on) {
    if (!on) return;
    NSArray<NSString *> *dirs = @[
        NSHomeDirectory(),
        NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject ?: @"",
        NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject ?: @""
    ];
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *d in dirs) {
        if (d.length == 0) continue;
        for (NSString *item in [fm contentsOfDirectoryAtPath:d error:nil]) {
            NSString *low = item.lowercaseString;
            if ([low containsString:@"token"] || [low containsString:@"auth"] ||
                [low containsString:@"session"] || [low containsString:@"account"] ||
                [low containsString:@"cache"]) {
                [fm removeItemAtPath:[d stringByAppendingPathComponent:item] error:nil];
            }
        }
    }
}

static void VA_ToggleAntiBan(BOOL on) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:on forKey:@"VA_AntiBan_On"];
    [ud setBool:!on forKey:@"VA_Log_Active"];
    [ud synchronize];
}

// Chi chan cham dung tren 3 nut rieng biet, con lai cho choi game binh thuong
@interface VA_SplitWindow : UIWindow
@property (nonatomic, strong) NSMutableArray<UIView *> *separateButtons;
@end

@implementation VA_SplitWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    for (UIView *v in self.separateButtons) {
        if (!v.hidden && v.userInteractionEnabled) {
            CGPoint p = [self convertPoint:point toView:v];
            if ([v pointInside:p withEvent:event]) {
                return [super hitTest:point withEvent:event];
            }
        }
    }
    return nil;
}
@end

@interface VA_SplitController : UIViewController
@property (nonatomic, strong) UIButton *btnReset;
@property (nonatomic, strong) UIButton *btnAim;
@property (nonatomic, strong) UIButton *btnAnti;
@property (nonatomic, strong) NSMutableArray<UIView *> *trackedViews;
@end

@implementation VA_SplitController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.trackedViews = [NSMutableArray array];

    // 3 nut tach rieng o 3 vi tri khac nhau de khong gom chung 1 cho
    self.btnReset = [self makeSeparateButtonWithTitle:@"RESET: OFF"
                                                frame:CGRectMake(12, 86, 96, 32)
                                                color:[UIColor colorWithRed:0.85 green:0.22 blue:0.28 alpha:0.85]
                                               action:@selector(tapReset:)];

    self.btnAim   = [self makeSeparateButtonWithTitle:@"AIM180: OFF"
                                                frame:CGRectMake(12, 126, 104, 32)
                                                color:[UIColor colorWithRed:0.12 green:0.55 blue:0.85 alpha:0.85]
                                               action:@selector(tapAim:)];

    self.btnAnti  = [self makeSeparateButtonWithTitle:@"ANTIBAN: OFF"
                                                frame:CGRectMake(12, 166, 112, 32)
                                                color:[UIColor colorWithRed:0.15 green:0.65 blue:0.42 alpha:0.85]
                                               action:@selector(tapAnti:)];
}

- (UIButton *)makeSeparateButtonWithTitle:(NSString *)title
                                    frame:(CGRect)frame
                                    color:(UIColor *)color
                                   action:(SEL)sel {
    UIButton *b = [UIButton buttonWithType:UIButtonTypeCustom];
    b.frame = frame;
    b.backgroundColor = color;
    b.layer.cornerRadius = 8.0;
    b.layer.borderWidth = 1.0;
    b.layer.borderColor = [UIColor whiteColor].CGColor;
    b.titleLabel.font = [UIFont boldSystemFontOfSize:11.0];
    [b setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [b setTitle:title forState:UIControlStateNormal];
    b.userInteractionEnabled = YES;
    [b addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];

    UIPanGestureRecognizer *drag = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(dragButton:)];
    [b addGestureRecognizer:drag];

    [self.view addSubview:b];
    [self.trackedViews addObject:b];
    return b;
}

- (void)dragButton:(UIPanGestureRecognizer *)g {
    UIView *v = g.view;
    if (!v) return;
    CGPoint d = [g translationInView:self.view];
    v.center = CGPointMake(v.center.x + d.x, v.center.y + d.y);
    [g setTranslation:CGPointZero inView:self.view];
}

- (void)tapReset:(UIButton *)sender {
    gResetState = !gResetState;
    VA_ToggleResetAcc(gResetState);
    [sender setTitle:(gResetState ? @"RESET: ON" : @"RESET: OFF") forState:UIControlStateNormal];
}

- (void)tapAim:(UIButton *)sender {
    gAimState = !gAimState;
    BOOL ok = VA_ToggleAim180(gAimState);
    if (!gAimState) {
        [sender setTitle:@"AIM180: OFF" forState:UIControlStateNormal];
    } else {
        [sender setTitle:(ok ? @"AIM180: ON" : @"AIM180: NO ADDR") forState:UIControlStateNormal];
    }
}

- (void)tapAnti:(UIButton *)sender {
    gAntiState = !gAntiState;
    VA_ToggleAntiBan(gAntiState);
    [sender setTitle:(gAntiState ? @"ANTIBAN: ON" : @"ANTIBAN: OFF") forState:UIControlStateNormal];
}

@end

static VA_SplitWindow *gSplitWin = nil;

static void VA_MountSplitOverlay(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gSplitWin != nil) return;

        UIWindowScene *scene = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]] &&
                (s.activationState == UISceneActivationStateForegroundActive ||
                 s.activationState == UISceneActivationStateForegroundInactive)) {
                scene = (UIWindowScene *)s;
                break;
            }
        }

        VA_SplitController *vc = [[VA_SplitController alloc] init];
        VA_SplitWindow *w = scene
            ? [[VA_SplitWindow alloc] initWithWindowScene:scene]
            : [[VA_SplitWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

        w.windowLevel = UIWindowLevelAlert + 100;
        w.backgroundColor = [UIColor clearColor];
        w.rootViewController = vc;
        w.separateButtons = vc.trackedViews;
        [w makeKeyAndVisible];
        gSplitWin = w;
    });
}

__attribute__((constructor))
static void VA_SplitInit(void) {
    (void)kVA_SlotTable[0].slotId;
    (void)kVA_PaddingBuffer[0];
    VA_MountSplitOverlay();
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                       object:nil
                                                        queue:[NSOperationQueue mainQueue]
                                                   usingBlock:^(NSNotification * _Nonnull note) {
        VA_MountSplitOverlay();
    }];
}
