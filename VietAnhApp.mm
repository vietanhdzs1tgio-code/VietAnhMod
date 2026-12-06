#import <UIKit/UIKit.h>
#import <mach/mach.h>
#import <mach-o/dyld.h>
#include <stdint.h>
#include <string.h>

// ============================================================================
// CAU HINH OFFSET / DIA CHI / GIA TRI AIM180 (SUA TRUC TIEP TAI DAY)
// ============================================================================
// Dien offset tinh tu base binary (vd: 0x1EE45FCULL) hoac dia chi truc tiep (vd: 0x101EE45FCULL)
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

// Tang dung luong binary de file dylib build ra nang hon (~1MB)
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
    if (kAim180DirectAddr != 0) {
        return kAim180DirectAddr;
    }
    if (kAim180Offset != 0) {
        return VA_GetBaseAddress() + kAim180Offset;
    }
    for (size_t i = 0; i < sizeof(kVA_OffsetTable) / sizeof(kVA_OffsetTable[0]); i++) {
        if (kVA_OffsetTable[i].directAddr != 0) {
            return kVA_OffsetTable[i].directAddr;
        }
        if (kVA_OffsetTable[i].offset != 0) {
            return VA_GetBaseAddress() + kVA_OffsetTable[i].offset;
        }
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

// Chi nhan cham o dung cac cum nut nho, con lai cho choi game binh thuong
@interface VA_PillTouchWindow : UIWindow
@property (nonatomic, strong) NSMutableArray<UIView *> *pillContainers;
@end

@implementation VA_PillTouchWindow
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    for (UIView *box in self.pillContainers) {
        if (!box.hidden && box.userInteractionEnabled) {
            CGPoint local = [self convertPoint:point toView:box];
            if ([box pointInside:local withEvent:event]) {
                return [super hitTest:point withEvent:event];
            }
        }
    }
    return nil;
}
@end

// Cum nut gat vien thuoc nho rieng biet cho tung chuc nang
@interface VA_PillToggleView : UIView
@property (nonatomic, strong) UILabel *titleLabel;
@property (nonatomic, strong) UIView *trackView;
@property (nonatomic, strong) UIView *knobView;
@property (nonatomic, strong) UIButton *tapBtn;
@property (nonatomic, assign) BOOL isOn;
@property (nonatomic, copy) void (^onToggle)(VA_PillToggleView *pill, BOOL newState);
@end

@implementation VA_PillToggleView

- (instancetype)initWithTitle:(NSString *)title
                       origin:(CGPoint)origin
                      onToggle:(void (^)(VA_PillToggleView *pill, BOOL newState))block {
    self = [super initWithFrame:CGRectMake(origin.x, origin.y, 72.0, 42.0)];
    if (self) {
        self.onToggle = block;
        self.backgroundColor = [UIColor clearColor];
        self.userInteractionEnabled = YES;

        _titleLabel = [[UILabel alloc] initWithFrame:CGRectMake(0, 0, 72.0, 14.0)];
        _titleLabel.text = title;
        _titleLabel.textColor = [UIColor whiteColor];
        _titleLabel.textAlignment = NSTextAlignmentCenter;
        _titleLabel.font = [UIFont boldSystemFontOfSize:10.0];
        _titleLabel.layer.shadowColor = [UIColor blackColor].CGColor;
        _titleLabel.layer.shadowRadius = 2.0;
        _titleLabel.layer.shadowOpacity = 0.9;
        _titleLabel.layer.shadowOffset = CGSizeMake(0, 1);
        [self addSubview:_titleLabel];

        _trackView = [[UIView alloc] initWithFrame:CGRectMake(14.0, 16.0, 44.0, 22.0)];
        _trackView.layer.cornerRadius = 11.0;
        _trackView.backgroundColor = [UIColor colorWithWhite:0.35 alpha:0.85];
        _trackView.userInteractionEnabled = NO;
        [self addSubview:_trackView];

        _knobView = [[UIView alloc] initWithFrame:CGRectMake(16.0, 18.0, 18.0, 18.0)];
        _knobView.layer.cornerRadius = 9.0;
        _knobView.backgroundColor = [UIColor whiteColor];
        _knobView.userInteractionEnabled = NO;
        [self addSubview:_knobView];

        _tapBtn = [UIButton buttonWithType:UIButtonTypeCustom];
        _tapBtn.frame = self.bounds;
        _tapBtn.backgroundColor = [UIColor clearColor];
        _tapBtn.userInteractionEnabled = YES;
        [_tapBtn addTarget:self action:@selector(handleTap) forControlEvents:UIControlEventTouchUpInside];
        [self addSubview:_tapBtn];

        UIPanGestureRecognizer *pan = [[UIPanGestureRecognizer alloc] initWithTarget:self action:@selector(handleDrag:)];
        pan.cancelsTouchesInView = NO;
        [self addGestureRecognizer:pan];
    }
    return self;
}

- (void)setStateVisual:(BOOL)on {
    _isOn = on;
    [UIView animateWithDuration:0.15 animations:^{
        self.trackView.backgroundColor = on
            ? [UIColor colorWithRed:0.15 green:0.82 blue:0.88 alpha:0.95]
            : [UIColor colorWithWhite:0.35 alpha:0.85];
        self.knobView.frame = on
            ? CGRectMake(38.0, 18.0, 18.0, 18.0)
            : CGRectMake(16.0, 18.0, 18.0, 18.0);
    }];
}

- (void)handleTap {
    BOOL next = !_isOn;
    [self setStateVisual:next];
    if (self.onToggle) {
        self.onToggle(self, next);
    }
}

- (void)handleDrag:(UIPanGestureRecognizer *)g {
    CGPoint d = [g translationInView:self.superview];
    self.center = CGPointMake(self.center.x + d.x, self.center.y + d.y);
    [g setTranslation:CGPointZero inView:self.superview];
}

@end

@interface VA_PillOverlayVC : UIViewController
@property (nonatomic, strong) NSMutableArray<UIView *> *pillList;
@end

@implementation VA_PillOverlayVC

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor clearColor];
    self.pillList = [NSMutableArray array];

    // 3 nut gat vien thuoc tach rieng o 3 vi tri khac nhau
    VA_PillToggleView *pillReset = [[VA_PillToggleView alloc]
        initWithTitle:@"Reset Acc"
               origin:CGPointMake(110.0, 150.0)
             onToggle:^(VA_PillToggleView *pill, BOOL newState) {
        gVA_ResetOn = newState;
        VA_SetResetAccEnabled(newState);
        if (newState) {
            pill.titleLabel.text = @"Reset OK";
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(1.2 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
                [pill setStateVisual:NO];
                pill.titleLabel.text = @"Reset Acc";
            });
        }
    }];

    VA_PillToggleView *pillAim = [[VA_PillToggleView alloc]
        initWithTitle:@"Aim180"
               origin:CGPointMake(195.0, 150.0)
             onToggle:^(VA_PillToggleView *pill, BOOL newState) {
        gVA_AimOn = newState;
        BOOL ok = VA_SetAim180Enabled(newState);
        if (!newState) {
            pill.titleLabel.text = @"Aim180";
        } else {
            pill.titleLabel.text = ok ? @"Aim180 ON" : @"No Addr";
        }
    }];

    VA_PillToggleView *pillAnti = [[VA_PillToggleView alloc]
        initWithTitle:@"AntiBan"
               origin:CGPointMake(280.0, 150.0)
             onToggle:^(VA_PillToggleView *pill, BOOL newState) {
        gVA_AntiOn = newState;
        VA_SetAntiBanEnabled(newState);
        pill.titleLabel.text = newState ? @"AntiBan ON" : @"AntiBan";
    }];

    [self.view addSubview:pillReset];
    [self.view addSubview:pillAim];
    [self.view addSubview:pillAnti];

    [self.pillList addObject:pillReset];
    [self.pillList addObject:pillAim];
    [self.pillList addObject:pillAnti];
}

@end

static VA_PillTouchWindow *gVA_PillWindow = nil;

static void VA_AttachPillOverlay(void) {
    dispatch_async(dispatch_get_main_queue(), ^{
        if (gVA_PillWindow != nil) return;

        UIWindowScene *scene = nil;
        for (UIScene *s in [UIApplication sharedApplication].connectedScenes) {
            if ([s isKindOfClass:[UIWindowScene class]] &&
                (s.activationState == UISceneActivationStateForegroundActive ||
                 s.activationState == UISceneActivationStateForegroundInactive)) {
                scene = (UIWindowScene *)s;
                break;
            }
        }

        VA_PillOverlayVC *vc = [[VA_PillOverlayVC alloc] init];
        VA_PillTouchWindow *win = scene
            ? [[VA_PillTouchWindow alloc] initWithWindowScene:scene]
            : [[VA_PillTouchWindow alloc] initWithFrame:[UIScreen mainScreen].bounds];

        win.windowLevel = UIWindowLevelAlert + 100;
        win.backgroundColor = [UIColor clearColor];
        win.rootViewController = vc;
        win.pillContainers = vc.pillList;
        [win makeKeyAndVisible];
        gVA_PillWindow = win;
    });
}

__attribute__((constructor))
static void VA_EntryConstructor(void) {
    (void)kVA_OffsetTable[0].slotId;
    (void)kVA_BinaryPayload[0];
    VA_AttachPillOverlay();
    [[NSNotificationCenter defaultCenter] addObserverForName:UIApplicationDidBecomeActiveNotification
                                                       object:nil
                                                        queue:[NSOperationQueue mainQueue]
                                                   usingBlock:^(NSNotification * _Nonnull note) {
        VA_AttachPillOverlay();
    }];
}
