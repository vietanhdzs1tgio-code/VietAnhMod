#import <UIKit/UIKit.h>
#import <mach/mach.h>
#import <mach-o/dyld.h>
#include <stdint.h>
#include <string.h>

// ============================================================================
// KHU VUC DIEN OFFSET / DIA CHI / GIA TRI AIM180 (SUA TRUC TIEP TAI DAY)
// ============================================================================
// Neu co offset tinh tu base binary (vd: 0x1EE45FC), dien vao kAim180Offset.
// Neu muon dung dia chi tuyet doi (vd: 0x101EE45FC), dien vao kAim180DirectAddr (khac 0).
static const uint64_t kAim180Offset     = 0x0ULL;
static const uint64_t kAim180DirectAddr = 0x0ULL;

// Gia tri Aim180 theo mau ban tung dung (I32 / I64)
static const int32_t  kAim180TargetI32  = -2000;
static const int64_t  kAim180TargetI64  = 0LL;
static const BOOL     kAim180UseI64     = NO;
// ============================================================================

static uint64_t VA_GetBaseAddress(void) {
    return (uint64_t)_dyld_get_image_vmaddr_slide(0) + 0x100000000ULL;
}

static BOOL VA_SafeWriteBytes(uint64_t address, const void *data, size_t size) {
    if (address == 0 || data == NULL || size == 0) return NO;
    mach_port_t task = mach_task_self();
    vm_address_t pageStart = (vm_address_t)(address & ~(vm_address_t)(PAGE_SIZE - 1));
    vm_size_t pageLen = (vm_size_t)(((address + size - pageStart) + PAGE_SIZE - 1) & ~(PAGE_SIZE - 1));

    kern_return_t kr = vm_protect(task, pageStart, pageLen, FALSE, VM_PROT_READ | VM_PROT_WRITE | VM_PROT_COPY);
    if (kr != KERN_SUCCESS) {
        kr = vm_protect(task, pageStart, pageLen, FALSE, VM_PROT_READ | VM_PROT_WRITE);
        if (kr != KERN_SUCCESS) return NO;
    }

    memcpy((void *)(uintptr_t)address, data, size);
    return YES;
}

static BOOL VA_ApplyAim180(BOOL enable) {
    if (!enable) return YES;

    uint64_t targetAddr = kAim180DirectAddr;
    if (targetAddr == 0) {
        if (kAim180Offset == 0) return NO;
        targetAddr = VA_GetBaseAddress() + kAim180Offset;
    }

    if (kAim180UseI64) {
        int64_t val = kAim180TargetI64;
        return VA_SafeWriteBytes(targetAddr, &val, sizeof(val));
    } else {
        int32_t val = kAim180TargetI32;
        return VA_SafeWriteBytes(targetAddr, &val, sizeof(val));
    }
}

static void VA_RunResetAccLocal(void) {
    NSArray<NSString *> *paths = @[
        NSHomeDirectory(),
        NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject ?: @"",
        NSSearchPathForDirectoriesInDomains(NSDocumentDirectory, NSUserDomainMask, YES).firstObject ?: @""
    ];

    NSFileManager *fm = [NSFileManager defaultManager];
    for (NSString *base in paths) {
        if (base.length == 0) continue;
        NSArray<NSString *> *items = [fm contentsOfDirectoryAtPath:base error:nil];
        for (NSString *name in items) {
            NSString *lower = name.lowercaseString;
            if ([lower containsString:@"token"] ||
                [lower containsString:@"auth"] ||
                [lower containsString:@"session"] ||
                [lower containsString:@"account"] ||
                [lower containsString:@"login"] ||
                [lower containsString:@"cache"]) {
                NSString *fullPath = [base stringByAppendingPathComponent:name];
                [fm removeItemAtPath:fullPath error:nil];
            }
        }
    }
}

static void VA_ApplyAntiBanFlags(BOOL enable) {
    NSUserDefaults *ud = [NSUserDefaults standardUserDefaults];
    [ud setBool:enable forKey:@"VA_AntiBan_Enabled"];
    [ud setBool:!enable forKey:@"VA_Telemetry_Active"];
    [ud setBool:!enable forKey:@"VA_CrashReport_Enabled"];
    [ud synchronize];
}

@interface VA_PassThroughWindow : UIWindow
@property (nonatomic, weak) UIView *interactiveCard;
@end

@implementation VA_PassThroughWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    if (self.interactiveCard && !self.interactiveCard.hidden) {
        CGPoint localPt = [self convertPoint:point toView:self.interactiveCard];
        if ([self.interactiveCard pointInside:localPt withEvent:event]) {
            return hit;
        }
    }
    return nil;
}
@end

@interface VA_CompactOverlayController : UIViewController
@property (nonatomic, strong) UIView *compactCard;
@property (nonatomic, strong) UIView *expandedBody;
@property (nonatomic, strong) UILabel *statusLabel;
@property (nonatomic, strong) UISwitch *resetSwitch;
@property (nonatomic, strong) UISwitch *aimSwitch;
@property (nonatomic, strong) UISwitch *antibanSwitch;
@property (nonatomic, assign) BOOL isCollapsed;
@end

@implementation VA_CompactOverlayController

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.isCollapsed = NO;

    CGFloat cardW = 248.0;
    CGFloat cardH = 178.0;
    self.compactCard = [[UIView alloc] initWithFrame:CGRectMake(14, 76, cardW, cardH)];
    self.compactCard.backgroundColor = [[UIColor blackColor] colorWithAlphaComponent:0.74];
    self.compactCard.layer.cornerRadius = 14.0;
    self.compactCard.layer.borderWidth = 1.0;
    self.compactCard.layer.borderColor = [[UIColor cyanColor] colorWithAlphaComponent:0.65].CGColor;
    [self.view addSubview:self.compactCard];

    UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDrag:)];
    [self.compactCard addGestureRecognizer:pan];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(12, 8, 156, 20)];
    titleLbl.text = @"VIETANH QUICK";
    titleLbl.textColor = [UIColor cyanColor];
    titleLbl.font = [UIFont boldSystemFontOfSize:12.5];
    [self.compactCard addSubview:titleLbl];

    UIButton *toggleBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    toggleBtn.frame = CGRectMake(cardW - 64, 6, 52, 22);
    [toggleBtn setTitle:@"Thu gọn" forState:UIControlStateNormal];
    [toggleBtn setTitleColor:[UIColor whiteColor] forState:UIControlStateNormal];
    toggleBtn.titleLabel.font = [UIFont boldSystemFontOfSize:10.5];
    toggleBtn.backgroundColor = [[UIColor whiteColor] colorWithAlphaComponent:0.14];
    toggleBtn.layer.cornerRadius = 7.0;
    [toggleBtn addTarget:self action:@selector(toggleCollapse:) forControlEvents:UIControlEventTouchUpInside];
    [self.compactCard addSubview:toggleBtn];

    self.statusLabel = [[UILabel alloc] initWithFrame:CGRectMake(12, 28, cardW - 24, 16)];
    self.statusLabel.text = @"Sẵn sàng | Chưa bật mục nào";
    self.statusLabel.textColor = [UIColor colorWithWhite:0.82 alpha:1.0];
    self.statusLabel.font = [UIFont systemFontOfSize:10.5];
    [self.compactCard addSubview:self.statusLabel];

    self.expandedBody = [[UIView alloc] initWithFrame:CGRectMake(0, 46, cardW, cardH - 46)];
    [self.compactCard addSubview:self.expandedBody];

    self.resetSwitch = [self addRowWithTitle:@"Reset Acc" y:4 action:@selector(onResetChanged:)];
    self.aimSwitch   = [self addRowWithTitle:@"Aim180" y:44 action:@selector(onAimChanged:)];
    self.antibanSwitch = [self addRowWithTitle:@"AntiBan" y:84 action:@selector(onAntiBanChanged:)];
}

- (UISwitch *)addRowWithTitle:(NSString *)title y:(CGFloat)y action:(SEL)sel {
    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(12, y, 140, 30)];
    lbl.text = title;
    lbl.textColor = [UIColor whiteColor];
    lbl.font = [UIFont systemFontOfSize:13 weight:UIFontWeightSemibold];
    [self.expandedBody addSubview:lbl];

    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectZero];
    sw.frame = CGRectMake(self.compactCard.bounds.size.width - sw.bounds.size.width - 12, y - 1, sw.bounds.size.width, sw.bounds.size.height);
    sw.transform = CGAffineTransformMakeScale(0.86, 0.86);
    [sw addTarget:self action:sel forControlEvents:UIControlEventValueChanged];
    [self.expandedBody addSubview:sw];
    return sw;
}

- (void)toggleCollapse:(UIButton *)sender {
    self.isCollapsed = !self.isCollapsed;
    self.expandedBody.hidden = self.isCollapsed;
    CGRect f = self.compactCard.frame;
    f.size.height = self.isCollapsed ? 52.0 : 178.0;
    self.compactCard.frame = f;
    [sender setTitle:(self.isCollapsed ? @"Mở" : @"Thu gọn") forState:UIControlStateNormal];
}

- (void)handleDrag:(UIPanGestureRecognizer *)pan {
    CGPoint delta = [pan translationInView:self.view];
    CGPoint center = self.compactCard.center;
    center.x += delta.x;
    center.y += delta.y;
    self.compactCard.center = center;
    [pan setTranslation:CGPointZero inView:self.view];
}

- (void)onResetChanged:(UISwitch *)sw {
    if (sw.isOn) {
        VA_RunResetAccLocal();
        self.statusLabel.text = @"Reset Acc: Đã dọn dữ liệu cục bộ";
        dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
            [sw setOn:NO animated:YES];
        });
    } else {
        self.statusLabel.text = @"Reset Acc: Tắt";
    }
}

- (void)onAimChanged:(UISwitch *)sw {
    BOOL ok = VA_ApplyAim180(sw.isOn);
    if (sw.isOn) {
        self.statusLabel.text = ok ? @"Aim180: Đã kích hoạt" : @"Aim180: Chưa điền Offset/Địa chỉ";
    } else {
        self.statusLabel.text = @"Aim180: Đã tắt";
    }
}

- (void)onAntiBanChanged:(UISwitch *)sw {
    VA_ApplyAntiBanFlags(sw.isOn);
    self.statusLabel.text = sw.isOn ? @"AntiBan: Đã bật cờ bảo vệ" : @"AntiBan: Đã tắt";
}

@end

static VA_PassThroughWindow *gVAOverlayWindow = nil;

static void VA_PresentOverlayWhenReady(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gVAOverlayWindow != nil) return;

        UIWindowScene *activeScene = nil;
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if ([scene isKindOfClass:[UIWindowScene class]] &&
                (scene.activationState == UISceneActivationStateForegroundActive ||
                 scene.activationState == UISceneActivationStateForegroundInactive)) {
                activeScene = (UIWindowScene *)scene;
                break;
            }
        }

        VA_CompactOverlayController *vc = [[VA_CompactOverlayController alloc] init];
        VA_PassThroughWindow *win = activeScene
            ? [[VA_PassThroughWindow alloc] initWithWindowScene:activeScene]
            : [[VA_PassThroughWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

        win.windowLevel = UIWindowLevelAlert + 100;
        win.backgroundColor = [UIColor clearColor];
        win.rootViewController = vc;
        win.interactiveCard = vc.compactCard;
        [win makeKeyAndVisible];
        gVAOverlayWindow = win;
    });
}

__attribute__((constructor))
static void VA_MiniMenuEntry(void) {
    VA_PresentOverlayWhenReady();
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                       object:nil
                                                        queue:[NSOperationQueue mainQueue]
                                                   usingBlock:^(NSNotification * _Nonnull note) {
        VA_PresentOverlayWhenReady();
    }];
}
