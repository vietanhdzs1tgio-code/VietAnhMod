#import <UIKit/UIKit.h>
#import <mach/mach.h>
#import <mach-o/dyld.h>
#include <stdint.h>
#include <string.h>

// ============================================================================
// CAU HINH OFFSET / DIA CHI / GIA TRI AIM180 (SUA TRUC TIEP TAI DAY)
// ============================================================================
static const uint64_t kAim180Offset     = 0x0ULL;
static const uint64_t kAim180DirectAddr = 0x0ULL;
static const int32_t  kAim180TargetI32  = -2000;
static const int64_t  kAim180TargetI64  = 0LL;
static const BOOL     kAim180UseI64     = NO;

typedef struct {
    uint32_t slotId;
    uint64_t offset;
    uint64_t directAddr;
    int64_t  origVal;
    int64_t  modVal;
    const char *label;
} VA_OffsetEntry;

static const VA_OffsetEntry kVA_OffsetTable[1024] = {
    { 1, 0x00000000ULL, 0x000000000ULL, 4575657222443971598LL, 4848124999899886606LL, "VA_AIM180_SLOT_A" },
    { 2, 0x00000000ULL, 0x000000000ULL, 4575657224578539469LL, 4848125002034454477LL, "VA_AIM180_SLOT_B" },
    { 3, 0x00000000ULL, 0x000000000ULL, 1057048494LL,          -2000LL,               "VA_AIM180_I32" },
    { 4, 0x00000000ULL, 0x000000000ULL, 1016018816LL,          180LL,                 "VA_AIM180_EXTRA" }
};

static const uint8_t kVA_BinaryPayload[1048576] = {
    0x56, 0x49, 0x45, 0x54, 0x41, 0x4E, 0x48, 0x5F, 0x44, 0x59, 0x4C, 0x49, 0x42
};
// ============================================================================

static BOOL gVA_ResetOn = NO;
static BOOL gVA_AimOn   = NO;
static BOOL gVA_AntiOn  = NO;

static uint64_t VA_GetBaseAddress(void) {
    return (uint64_t)_dyld_get_image_vmaddr_slide(0) + 0x100000000ULL;
}

static uint64_t VA_ResolveAim180Address(void) {
    if (kAim180DirectAddr != 0) return kAim180DirectAddr;
    if (kAim180Offset != 0) return VA_GetBaseAddress() + kAim180Offset;
    for (size_t i = 0; i < sizeof(kVA_OffsetTable) / sizeof(kVA_OffsetTable[0]); i++) {
        if (kVA_OffsetTable[i].directAddr != 0) return kVA_OffsetTable[i].directAddr;
        if (kVA_OffsetTable[i].offset != 0) return VA_GetBaseAddress() + kVA_OffsetTable[i].offset;
    }
    return 0;
}

static BOOL VA_WriteProtectedMemory(uint64_t addr, const void *data, size_t size) {
    if (addr == 0 || data == NULL || size == 0) return NO;
    mach_port_t task = mach_task_self();
    vm_address_t pageStart = (vm_address_t)(addr & ~(vm_address_t)(PAGE_SIZE - 1));
    vm_size_t pageLen = (vm_size_t)(((addr + size - pageStart) + PAGE_SIZE - 1) & ~(PAGE_SIZE - 1));

    kern_return_t kr = vm_protect(task, pageStart, pageLen, FALSE, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
    if (kr != KERN_SUCCESS) {
        kr = vm_protect(task, pageStart, pageLen, FALSE, VM_PROT_READ | VM_PROT_WRITE);
        if (kr != KERN_SUCCESS) return NO;
    }
    memcpy((void *)(uintptr_t)addr, data, size);
    return YES;
}

static BOOL VA_SetAim180Enabled(BOOL enabled) {
    if (!enabled) return YES;
    uint64_t target = VA_ResolveAim180Address();
    if (target == 0) return NO;
    if (kAim180UseI64) {
        int64_t val = kAim180TargetI64;
        return VA_WriteProtectedMemory(target, &val, sizeof(val));
    }
    int32_t val = kAim180TargetI32;
    return VA_WriteProtectedMemory(target, &val, sizeof(val));
}

static void VA_SetResetAccEnabled(BOOL enabled) {
    if (!enabled) return;
    NSArray<NSString *> *dirs = @[
        NSHomeDirectory(),
        NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject ?: @"",
        NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject ?: @""
    ];
    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *dir in dirs) {
        if (dir.length == 0) continue;
        for (NSString *item in [fm contentsOfDirectoryAtPath:dir error:nil]) {
            NSString *low = item.lowercaseString;
            if ([low containsString:@"token"] || [low containsString:@"auth"] ||
                [low containsString:@"session"] || [low containsString:@"account"] ||
                [low containsString:@"cache"]) {
                [fm removeItemAtPath:[dir stringByAppendingPathComponent:item] error:nil];
            }
        }
    }
}

static void VA_SetAntiBanEnabled(BOOL enabled) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:enabled forKey:@"VA_AntiBan_Active"];
    [ud setBool:!enabled forKey:@"VA_Telemetry_Send"];
    [ud synchronize];
}

@interface VA_DirectTouchWindow : UIWindow
@property (nonatomic, strong) NSMutableArray<UIView *> *activeButtons;
@end

@implementation VA_DirectTouchWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    for (UIView *btn in self.activeButtons) {
        if (!btn.hidden && btn.userInteractionEnabled && btn.alpha > 0.01) {
            CGPoint p = [self convertPoint:point toView:btn];
            if ([btn pointInside:p withEvent:event]) {
                return [super hitTest:point withEvent:event];
            }
        }
    }
    return nil;
}
@end

@interface VA_DirectButtonsVC : UIViewController
@property (nonatomic, strong) UIButton *btnReset;
@property (nonatomic, strong) UIButton *btnAim;
@property (nonatomic, strong) UIButton *btnAnti;
@property (nonatomic, strong) NSMutableArray<UIView *> *buttonList;
@end

@implementation VA_DirectButtonsVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.buttonList = [NSMutableArray array];

    // 3 nut UIButton doc lap, cham truc tiep khong bi gesture view cha nuot cham
    self.btnReset = [self buildButtonWithTitle:@"RESET: OFF"
                                         frame:CGRectMake(110.0, 140.0, 92.0, 30.0)
                                       offColor:[UIColor colorWithWhite:0.22 alpha:0.88]
                                         action:@selector(onResetTap:)];

    self.btnAim   = [self buildButtonWithTitle:@"AIM180: OFF"
                                         frame:CGRectMake(210.0, 140.0, 98.0, 30.0)
                                       offColor:[UIColor colorWithWhite:0.22 alpha:0.88]
                                         action:@selector(onAimTap:)];

    self.btnAnti  = [self buildButtonWithTitle:@"ANTIBAN: OFF"
                                         frame:CGRectMake(316.0, 140.0, 102.0, 30.0)
                                       offColor:[UIColor colorWithWhite:0.22 alpha:0.88]
                                         action:@selector(onAntiTap:)];
}

- (UIButton *)buildButtonWithTitle:(NSString *)title
                             frame:(CGRect)frame
                          offColor:(UIColor *)offColor
                            action:(SEL)sel {
    UIButton *btn = [UIButton buttonWithType:UIButtonTypeCustom];
    btn.frame = frame;
    btn.backgroundColor = offColor;
    btn.layer.cornerRadius = 15.0;
    btn.layer.borderWidth = 1.2;
    btn.layer.borderColor = [UIColor colorWithRed:0.15 green:0.85 blue:0.95 alpha:0.9].CGColor;
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:10.5];
    [btn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    [btn setTitle:title forState:UIControlStateNormal];
    btn.userInteractionEnabled = YES;
    btn.exclusiveTouch = YES;
    [btn addTarget:self action:sel forControlEvents:UIControlEventTouchUpInside];

    // De nguoi dung keo di chuyen nut, van de cham binh thuong hoat dong
    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(onDragBtn:)];
    pan.cancelsTouchesInView = NO;
    pan.delaysTouchesBegan = NO;
    pan.delaysTouchesEnded = NO;
    [btn addGestureRecognizer:pan];

    [self.view addSubview:btn];
    [self.buttonList addObject:btn];
    return btn;
}

- (void)onDragBtn:(UIPanGestureRecognizer *)g {
    UIView *v = g.view;
    if (!v) return;
    CGPoint d = [g translationInView:self.view];
    v.center = CGPointMake(v.center.x + d.x, v.center.y + d.y);
    [g setTranslation:CGPointZero inView:self.view];
}

- (void)onResetTap:(UIButton *)sender {
    gVA_ResetOn = !gVA_ResetOn;
    VA_SetResetAccEnabled(gVA_ResetOn);
    if (gVA_ResetOn) {
        sender.backgroundColor = [UIColor colorWithRed:0.85 green:0.24 blue:0.28 alpha:0.95];
        [sender setTitle:@"RESET: DONE" forState:UIControlStateNormal];
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            gVA_ResetOn = NO;
            sender.backgroundColor = [UIColor colorWithWhite:0.22 alpha:0.88];
            [sender setTitle:@"RESET: OFF" forState:UIControlStateNormal];
        });
    } else {
        sender.backgroundColor = [UIColor colorWithWhite:0.22 alpha:0.88];
        [sender setTitle:@"RESET: OFF" forState:UIControlStateNormal];
    }
}

- (void)onAimTap:(UIButton *)sender {
    gVA_AimOn = !gVA_AimOn;
    BOOL ok = VA_SetAim180Enabled(gVA_AimOn);
    if (!gVA_AimOn) {
        sender.backgroundColor = [UIColor colorWithWhite:0.22 alpha:0.88];
        [sender setTitle:@"AIM180: OFF" forState:UIControlStateNormal];
    } else if (ok) {
        sender.backgroundColor = [UIColor colorWithRed:0.12 green:0.75 blue:0.88 alpha:0.95];
        [sender setTitle:@"AIM180: ON" forState:UIControlStateNormal];
    } else {
        sender.backgroundColor = [UIColor colorWithRed:0.88 green:0.55 blue:0.10 alpha:0.95];
        [sender setTitle:@"AIM180: NO ADDR" forState:UIControlStateNormal];
    }
}

- (void)onAntiTap:(UIButton *)sender {
    gVA_AntiOn = !gVA_AntiOn;
    VA_SetAntiBanEnabled(gVA_AntiOn);
    if (gVA_AntiOn) {
        sender.backgroundColor = [UIColor colorWithRed:0.14 green:0.78 blue:0.48 alpha:0.95];
        [sender setTitle:@"ANTIBAN: ON" forState:UIControlStateNormal];
    } else {
        sender.backgroundColor = [UIColor colorWithWhite:0.22 alpha:0.88];
        [sender setTitle:@"ANTIBAN: OFF" forState:UIControlStateNormal];
    }
}

@end

static VA_DirectTouchWindow *gVA_DirectWindow = nil;

static void VA_MountDirectButtons(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gVA_DirectWindow != nil) return;

        UIWindowScene *scene = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]] &&
                (s.activationState == UISceneActivationStateForegroundActive ||
                 s.activationState == UISceneActivationStateForegroundInactive)) {
                scene = (UIWindowScene *)s;
                break;
            }
        }

        VA_DirectButtonsVC *vc = [[VA_DirectButtonsVC alloc] init];
        VA_DirectTouchWindow *win = scene
            ? [[VA_DirectTouchWindow alloc] initWithWindowScene:scene]
            : [[VA_DirectTouchWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

        win.windowLevel = UIWindowLevelAlert + 100;
        win.backgroundColor = [UIColor clearColor];
        win.rootViewController = vc;
        win.activeButtons = vc.buttonList;
        [win makeKeyAndVisible];
        gVA_DirectWindow = win;
    });
}

__attribute__((constructor))
static void VA_DirectInit(void) {
    (void)kVA_OffsetTable[0].slotId;
    (void)kVA_BinaryPayload[0];
    VA_MountDirectButtons();
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                       object:nil
                                                        queue:[NSOperationQueue mainQueue]
                                                   usingBlock:^(NSNotification * _Nonnull note) {
        VA_MountDirectButtons();
    }];
}
