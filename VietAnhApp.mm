#import <UIKit/UIKit.h>
#import <Security/Security.h>
#import <mach/mach.h>
#import <mach-o/dyld.h>
#import <mach-o/getsect.h>
#import <sys/mman.h>
#import <sys/sysctl.h>
#import <unistd.h>
#import <libkern/OSCacheControl.h>
#import <stdint.h>
#import <string.h>
#import <math.h>

// ============================================================================
// VIETANH MENU DYLIB v6 (Objective-C++ / C / C++)
// - Gộp đầy đủ giá trị/địa chỉ từ bản HTML:
//   + Antena Tay (I64): 4575657222443971598 -> 4848124999899886606
//                       4575657224578539469 -> 4848125002034454477
//   + AIM180 (I32): 1057048494, 1054951342, 1053273620 -> -2000
//   + Đạn Thẳng (I32): 1016018816 -> 180
//   + Offset / Patch: freefireth @ 0x1EE45FC (200080D2C0035FD6 / 0xD65F03C0008000D2)
// - Có nút / công tắc ANTI-BAN (khóa ghi bộ nhớ, khôi phục byte gốc, dọn cache/log)
// - Có nút RESET ACC KHÁCH (xóa dữ liệu khách cục bộ Keychain/UserDefaults/Cache)
// - Chạm 3 ngón tay vào màn hình để bật/tắt menu + chạm xuyên qua khi ngoài menu
// ============================================================================

#define VA_TARGET_PROCESS_NAME      "freefireth"
#define VA_PATCH_OFFSET_01          0x01EE45FCULL
#define VA_SCAN_RANGE_START         0x100000000ULL
#define VA_SCAN_RANGE_END_I64       0x130000000ULL
#define VA_SCAN_RANGE_END_I32       0x160000000ULL

// Giá trị Antena Tay (I64)
static const int64_t kAntenaOrigA     = 4575657222443971598LL;
static const int64_t kAntenaModA      = 4848124999899886606LL;
static const int64_t kAntenaOrigB     = 4575657224578539469LL;
static const int64_t kAntenaModB      = 4848125002034454477LL;

// Giá trị AIM180 (I32)
static const int32_t kAim180Targets[] = { 1057048494, 1054951342, 1053273620 };
static const int32_t kAim180Value     = -2000;

// Giá trị Đạn Thẳng (I32)
static const int32_t kBulletOrigVal   = 1016018816;
static const int32_t kBulletModVal    = 180;

// Opcode arm64 tương ứng "200080D2C0035FD6" (mov x0, #0; ret)
static const uint64_t kPatchMovX0Ret  = 0xD65F03C0008000D2ULL;

typedef struct {
    CGFloat normX;
    CGFloat normY;
    float hp;
    float distance;
    BOOL isEnemy;
} VA_TrackedTarget;

#define VA_MAX_PATCH_SLOTS 16
#define VA_MAX_TRACKED_TARGETS 24

typedef struct {
    uintptr_t offset;
    uint64_t original_u64;
    BOOL has_backup;
    BOOL is_active;
} VA_PatchSlot;

static VA_PatchSlot g_patch_slots[VA_MAX_PATCH_SLOTS];
static int g_patch_slot_count = 0;

static BOOL g_antena_tay_on       = NO;
static BOOL g_aim180_on           = NO;
static BOOL g_dan_thang_on        = NO;
static BOOL g_offset_patch_on     = NO;
static BOOL g_esp_circle          = YES;
static BOOL g_esp_demo_targets    = YES;
static BOOL g_td_enabled          = YES;

// Mặc định OFF chế độ ghi bộ nhớ trực tiếp để tránh văng game khi chưa sẵn sàng test ghi
static BOOL g_mem_write_enabled   = NO;
// Nút / công tắc ANTI-BAN phía client
static BOOL g_antiban_on          = YES;
static BOOL g_three_finger_cooldown = NO;
static NSInteger g_wallpaper_theme_idx = 0;
static CGFloat g_esp_circle_radius = 76.0;
static NSTimeInterval g_radar_tick_phase = 0.0;

// ============================================================================
// LỚP KIỂM TRA & BẢO VỆ ANTI-BAN / KHÔI PHỤC DỮ LIỆU
// ============================================================================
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

static uint64_t va_get_text_segment_size(const struct mach_header_64 *hdr) {
    if (!hdr || hdr->magic != MH_MAGIC_64) return 0;
    const struct load_command *cmd = (const struct load_command *)((const uint8_t *)hdr + sizeof(struct mach_header_64));
    for (uint32_t i = 0; i < hdr->ncmds; i++) {
        if (cmd->cmd == LC_SEGMENT_64) {
            const struct segment_command_64 *seg = (const struct segment_command_64 *)cmd;
            if (strcmp(seg->segname, "__TEXT") == 0) {
                return (uint64_t)seg->vmsize;
            }
        }
        cmd = (const struct load_command *)((const uint8_t *)cmd + cmd->cmdsize);
    }
    return 0;
}

static BOOL va_is_debugger_present(void) {
    int mib[4] = { CTL_KERN, KERN_PROC, KERN_PROC_PID, getpid() };
    struct kinfo_proc info;
    memset(&info, 0, sizeof(info));
    size_t sz = sizeof(info);
    if (sysctl(mib, 4, &info, &sz, NULL, 0) != 0) return NO;
    return ((info.kp_proc.p_flag & P_TRACED) != 0);
}

static void va_flush_icache(void *addr, size_t len) {
#if defined(__APPLE__)
    sys_icache_invalidate(addr, len);
#endif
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
    NSString *cacheDir = NSSearchPathForDirectoriesInDomains(NSCachesDirectory, NSUserDomainMask, YES).firstObject;
    if (cacheDir.length > 0) {
        NSArray<NSString *> *cItems = [fm contentsOfDirectoryAtPath:cacheDir error:nil];
        for (NSString *item in cItems) {
            NSString *lower = item.lowercaseString;
            if ([lower containsString:@"log"] || [lower containsString:@"crash"] || [lower containsString:@"analytics"] || [lower containsString:@"tmp"]) {
                [fm removeItemAtPath:[cacheDir stringByAppendingPathComponent:item] error:nil];
            }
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

// Quét & thay thế giá trị trong dải địa chỉ (chỉ chạy khi g_mem_write_enabled == YES)
static int va_scan_and_replace_i64(uint64_t startAddr, uint64_t endAddr, int64_t findVal, int64_t replaceVal) {
    if (!g_mem_write_enabled || va_is_debugger_present()) return 0;
    int replaced = 0;
    mach_port_t task = mach_task_self();
    mach_vm_address_t addr = (mach_vm_address_t)startAddr;

    while (addr < (mach_vm_address_t)endAddr) {
        mach_vm_size_t size = 0;
        vm_region_basic_info_data_64_t info;
        mach_msg_type_number_t infoCount = VM_REGION_BASIC_INFO_COUNT_64;
        mach_port_t objName = MACH_PORT_NULL;

        kern_return_t kr = mach_vm_region(task, &addr, &size, VM_REGION_BASIC_INFO_64,
                                          (vm_region_info_t)&info, &infoCount, &objName);
        if (kr != KERN_SUCCESS) break;

        if (addr >= (mach_vm_address_t)endAddr) break;
        mach_vm_size_t regionEnd = addr + size;
        if (regionEnd > (mach_vm_address_t)endAddr) regionEnd = (mach_vm_address_t)endAddr;

        if ((info.protection & VM_PROT_READ) && (info.protection & VM_PROT_WRITE)) {
            for (mach_vm_address_t cur = addr; cur + sizeof(int64_t) <= regionEnd; cur += sizeof(int64_t)) {
                int64_t *p = (int64_t *)(uintptr_t)cur;
                if (*p == findVal) {
                    *p = replaceVal;
                    replaced++;
                }
            }
        }
        addr = regionEnd;
    }
    return replaced;
}

static int va_scan_and_replace_i32(uint64_t startAddr, uint64_t endAddr, int32_t findVal, int32_t replaceVal) {
    if (!g_mem_write_enabled || va_is_debugger_present()) return 0;
    int replaced = 0;
    mach_port_t task = mach_task_self();
    mach_vm_address_t addr = (mach_vm_address_t)startAddr;

    while (addr < (mach_vm_address_t)endAddr) {
        mach_vm_size_t size = 0;
        vm_region_basic_info_data_64_t info;
        mach_msg_type_number_t infoCount = VM_REGION_BASIC_INFO_COUNT_64;
        mach_port_t objName = MACH_PORT_NULL;

        kern_return_t kr = mach_vm_region(task, &addr, &size, VM_REGION_BASIC_INFO_64,
                                          (vm_region_info_t)&info, &infoCount, &objName);
        if (kr != KERN_SUCCESS) break;

        if (addr >= (mach_vm_address_t)endAddr) break;
        mach_vm_size_t regionEnd = addr + size;
        if (regionEnd > (mach_vm_address_t)endAddr) regionEnd = (mach_vm_address_t)endAddr;

        if ((info.protection & VM_PROT_READ) && (info.protection & VM_PROT_WRITE)) {
            for (mach_vm_address_t cur = addr; cur + sizeof(int32_t) <= regionEnd; cur += sizeof(int32_t)) {
                int32_t *p = (int32_t *)(uintptr_t)cur;
                if (*p == findVal) {
                    *p = replaceVal;
                    replaced++;
                }
            }
        }
        addr = regionEnd;
    }
    return replaced;
}

static VA_PatchSlot *va_find_or_create_slot(uintptr_t offset) {
    for (int i = 0; i < g_patch_slot_count; i++) {
        if (g_patch_slots[i].offset == offset) return &g_patch_slots[i];
    }
    if (g_patch_slot_count < VA_MAX_PATCH_SLOTS) {
        VA_PatchSlot *slot = &g_patch_slots[g_patch_slot_count++];
        memset(slot, 0, sizeof(VA_PatchSlot));
        slot->offset = offset;
        return slot;
    }
    return NULL;
}

static BOOL va_apply_offset_u64(uintptr_t offset, uint64_t newVal, BOOL enable) {
    if (!g_mem_write_enabled || va_is_debugger_present()) return NO;
    uintptr_t base = va_get_base(VA_TARGET_PROCESS_NAME);
    if (base == 0) return NO;

    const struct mach_header_64 *hdr = (const struct mach_header_64 *)base;
    uint64_t text_sz = va_get_text_segment_size(hdr);
    if (text_sz == 0 || (uint64_t)offset + sizeof(uint64_t) > text_sz) return NO;

    VA_PatchSlot *slot = va_find_or_create_slot(offset);
    if (!slot) return NO;

    uintptr_t addr = base + offset;
    uintptr_t page_sz = (uintptr_t)sysconf(_SC_PAGESIZE);
    if (page_sz == 0) page_sz = 16384;
    uintptr_t page = addr & ~(page_sz - 1);

    if (mprotect((void *)page, page_sz, PROT_READ | PROT_WRITE | PROT_EXEC) != 0) return NO;

    if (enable) {
        if (!slot->has_backup) {
            slot->original_u64 = *(volatile uint64_t *)addr;
            slot->has_backup = YES;
        }
        *(volatile uint64_t *)addr = newVal;
        slot->is_active = YES;
    } else if (slot->has_backup && slot->is_active) {
        *(volatile uint64_t *)addr = slot->original_u64;
        slot->is_active = NO;
    }

    mprotect((void *)page, page_sz, PROT_READ | PROT_EXEC);
    va_flush_icache((void *)addr, sizeof(uint64_t));
    return YES;
}

static void va_apply_antena_tay(BOOL enable, int *outCount) {
    int c1 = enable
        ? va_scan_and_replace_i64(VA_SCAN_RANGE_START, VA_SCAN_RANGE_END_I64, kAntenaOrigA, kAntenaModA)
        : va_scan_and_replace_i64(VA_SCAN_RANGE_START, VA_SCAN_RANGE_END_I64, kAntenaModA, kAntenaOrigA);
    int c2 = enable
        ? va_scan_and_replace_i64(VA_SCAN_RANGE_START, VA_SCAN_RANGE_END_I64, kAntenaOrigB, kAntenaModB)
        : va_scan_and_replace_i64(VA_SCAN_RANGE_START, VA_SCAN_RANGE_END_I64, kAntenaModB, kAntenaOrigB);
    if (outCount) *outCount = c1 + c2;
}

static int va_apply_aim180(void) {
    int total = 0;
    int nTargets = (int)(sizeof(kAim180Targets) / sizeof(kAim180Targets[0]));
    for (int i = 0; i < nTargets; i++) {
        total += va_scan_and_replace_i32(VA_SCAN_RANGE_START, VA_SCAN_RANGE_END_I32, kAim180Targets[i], kAim180Value);
    }
    return total;
}

static int va_apply_dan_thang(BOOL enable) {
    if (enable) {
        return va_scan_and_replace_i32(VA_SCAN_RANGE_START, VA_SCAN_RANGE_END_I32, kBulletOrigVal, kBulletModVal);
    }
    return va_scan_and_replace_i32(VA_SCAN_RANGE_START, VA_SCAN_RANGE_END_I32, kBulletModVal, kBulletOrigVal);
}

static void va_trigger_antiban(void) {
    g_antiban_on = YES;
    g_mem_write_enabled = NO;
    for (int i = 0; i < g_patch_slot_count; i++) {
        if (g_patch_slots[i].has_backup && g_patch_slots[i].is_active) {
            uintptr_t base = va_get_base(VA_TARGET_PROCESS_NAME);
            if (base != 0) {
                uintptr_t addr = base + g_patch_slots[i].offset;
                uintptr_t page_sz = (uintptr_t)sysconf(_SC_PAGESIZE);
                if (page_sz == 0) page_sz = 16384;
                uintptr_t page = addr & ~(page_sz - 1);
                if (mprotect((void *)page, page_sz, PROT_READ | PROT_WRITE | PROT_EXEC) == 0) {
                    *(volatile uint64_t *)addr = g_patch_slots[i].original_u64;
                    mprotect((void *)page, page_sz, PROT_READ | PROT_EXEC);
                    va_flush_icache((void *)addr, sizeof(uint64_t));
                }
            }
            g_patch_slots[i].is_active = NO;
        }
    }
    va_clean_temp_cache_files();
}

// ============================================================================
// RADAR / ESP DEMO + TD
// ============================================================================
static int va_collect_targets(VA_TrackedTarget *outArr, int maxCount, NSTimeInterval phase) {
    if (!outArr || maxCount <= 0 || !g_esp_demo_targets) return 0;
    struct DemoSpec { double baseAngle; double speed; double radiusFrac; float hp; float dist; };
    static const struct DemoSpec demos[] = {
        { 0.45,  0.55, 0.62,  92.0f, 34.0f },
        { 2.15, -0.38, 0.78,  58.0f, 52.0f },
        { 4.05,  0.48, 0.42, 100.0f, 19.0f },
        { 5.30, -0.62, 0.86,  35.0f, 67.0f }
    };
    int count = 0;
    int nDemo = (int)(sizeof(demos) / sizeof(demos[0]));
    for (int i = 0; i < nDemo && count < maxCount; i++) {
        double ang = demos[i].baseAngle + phase * demos[i].speed;
        double rFrac = demos[i].radiusFrac + 0.06 * sin(phase * 1.4 + i);
        rFrac = MAX(0.18, MIN(0.92, rFrac));
        outArr[count++] = (VA_TrackedTarget){ (CGFloat)(cos(ang) * rFrac), (CGFloat)(sin(ang) * rFrac), demos[i].hp, demos[i].dist, YES };
    }
    return count;
}

static int va_find_td_best_target_index(const VA_TrackedTarget *targets, int count) {
    if (!targets || count <= 0) return -1;
    int bestIdx = 0;
    CGFloat bestScore = hypot(targets[0].normX, targets[0].normY);
    for (int i = 1; i < count; i++) {
        CGFloat d = hypot(targets[i].normX, targets[i].normY);
        if (d < bestScore) {
            bestScore = d;
            bestIdx = i;
        }
    }
    return bestIdx;
}

@interface VA_EspCircleOverlayView : UIView
@property (nonatomic, assign) CGFloat circleRadius;
@property (nonatomic, assign) NSTimeInterval radarPhase;
@property (nonatomic, assign) BOOL tdEnabled;
@end

@implementation VA_EspCircleOverlayView

- (instancetype)initWithFrame:(CGRect)frame {
    self = [super initWithFrame:frame];
    if (self) {
        self.backgroundColor = UIColor.clearColor;
        self.userInteractionEnabled = NO;
        self.circleRadius = 76.0;
        self.tdEnabled = YES;
    }
    return self;
}

- (void)drawRect:(CGRect)rect {
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    if (!ctx) return;

    CGPoint center = CGPointMake(rect.size.width * 0.5, rect.size.height * 0.5);
    CGFloat r = MAX(28.0, MIN(self.circleRadius, MIN(rect.size.width, rect.size.height) * 0.45));

    CGContextSetLineWidth(ctx, 2.2);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.25 green:0.98 blue:1.0 alpha:0.94].CGColor);
    CGContextStrokeEllipseInRect(ctx, CGRectMake(center.x - r, center.y - r, r * 2.0, r * 2.0));

    VA_TrackedTarget targets[VA_MAX_TRACKED_TARGETS];
    int nTargets = va_collect_targets(targets, VA_MAX_TRACKED_TARGETS, self.radarPhase);
    int tdIdx = self.tdEnabled ? va_find_td_best_target_index(targets, nTargets) : -1;

    double sweepAng = self.radarPhase * 1.8;
    if (tdIdx >= 0 && tdIdx < nTargets) {
        sweepAng = atan2((double)targets[tdIdx].normY, (double)targets[tdIdx].normX);
    }
    CGPoint sweepEnd = CGPointMake(center.x + cos(sweepAng) * r, center.y + sin(sweepAng) * r);
    CGContextSetLineWidth(ctx, 1.5);
    CGContextSetStrokeColorWithColor(ctx, [UIColor colorWithRed:0.25 green:1.0 blue:0.65 alpha:0.80].CGColor);
    CGContextMoveToPoint(ctx, center.x, center.y);
    CGContextAddLineToPoint(ctx, sweepEnd.x, sweepEnd.y);
    CGContextStrokePath(ctx);

    for (int i = 0; i < nTargets; i++) {
        VA_TrackedTarget t = targets[i];
        BOOL isTd = (i == tdIdx);
        CGPoint pt = CGPointMake(center.x + t.normX * (r - 6.0), center.y + t.normY * (r - 6.0));
        CGFloat dotR = isTd ? 5.0 : 4.0;
        CGContextSetFillColorWithColor(ctx, [UIColor colorWithRed:1.0 green:0.20 blue:0.32 alpha:0.98].CGColor);
        CGContextFillEllipseInRect(ctx, CGRectMake(pt.x - dotR, pt.y - dotR, dotR * 2.0, dotR * 2.0));
    }
}
@end

@interface VA_PassThroughWindow : UIWindow
@property (nonatomic, weak) UIView *activePanel;
@property (nonatomic, weak) UIView *toggleBtn;
@property (nonatomic, copy) void (^onThreeFingerTrigger)(void);
@end

@implementation VA_PassThroughWindow
- (BOOL)canBecomeKeyWindow { return NO; }
- (void)sendEvent:(UIEvent *)event {
    if (event.type == UIEventTypeTouches) {
        NSSet<UITouch *> *allTouches = [event allTouches];
        if (allTouches.count >= 3 && !g_three_finger_cooldown) {
            BOOL anyBegan = NO;
            for (UITouch *t in allTouches) {
                if (t.phase == UITouchPhaseBegan) { anyBegan = YES; break; }
            }
            if (anyBegan) {
                g_three_finger_cooldown = YES;
                if (self.onThreeFingerTrigger) self.onThreeFingerTrigger();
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
    if (![self pointModeHit:point withEvent:event]) return nil;
    UIView *hit = [super hitTest:point withEvent:event];
    return hit == self ? nil : hit;
}
@end

@interface VA_MenuController : NSObject
@property (nonatomic, strong) VA_PassThroughWindow *overlayWin;
@property (nonatomic, strong) VA_EspCircleOverlayView *espCircleView;
@property (nonatomic, strong) NSTimer *radarTimer;
@property (nonatomic, strong) UIButton *floatingBtn;
@property (nonatomic, strong) UIView *panelView;
@property (nonatomic, strong) UIScrollView *scrollBody;
@property (nonatomic, strong) UIImageView *bgImageView;
@property (nonatomic, strong) UILabel *statusLbl;
@property (nonatomic, strong) UILabel *radiusValLbl;
@end

@implementation VA_MenuController
+ (instancetype)shared {
    static VA_MenuController *inst;
    static dispatch_once_t onceToken;
    dispatch_once(&onceToken, ^{ inst = [VA_MenuController new]; });
    return inst;
}

- (void)startRadarTimerIfNeeded {
    if (self.radarTimer) return;
    __weak typeof(self) weakSelf = self;
    self.radarTimer = [NSTimer scheduledTimerWithTimeInterval:0.06 repeats:YES block:^(NSTimer * _Nonnull timer) {
        g_radar_tick_phase += 0.06;
        if (g_esp_circle && weakSelf.espCircleView && !weakSelf.espCircleView.hidden) {
            weakSelf.espCircleView.radarPhase = g_radar_tick_phase;
            [weakSelf.espCircleView setNeedsDisplay];
        }
    }];
}

- (UIImage *)generateArtWallpaperWithIndex:(NSInteger)idx {
    CGSize sz = CGSizeMake(400, 520);
    UIGraphicsBeginImageContextWithOptions(sz, YES, 0);
    CGContextRef ctx = UIGraphicsGetCurrentContext();
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    NSArray *palettes = @[
        @[ (id)[UIColor colorWithRed:0.06 green:0.02 blue:0.18 alpha:1.0].CGColor,
           (id)[UIColor colorWithRed:0.32 green:0.05 blue:0.46 alpha:1.0].CGColor,
           (id)[UIColor colorWithRed:0.02 green:0.22 blue:0.36 alpha:1.0].CGColor ],
        @[ (id)[UIColor colorWithRed:0.04 green:0.05 blue:0.14 alpha:1.0].CGColor,
           (id)[UIColor colorWithRed:0.78 green:0.12 blue:0.38 alpha:1.0].CGColor,
           (id)[UIColor colorWithRed:0.95 green:0.55 blue:0.12 alpha:1.0].CGColor ]
    ];
    NSArray *colors = palettes[labs(idx) % palettes.count];
    CGGradientRef grad = CGGradientCreateWithColors(space, (__bridge CFArrayRef)colors, NULL);
    CGContextDrawLinearGradient(ctx, grad, CGPointMake(0, 0), CGPointMake(sz.width, sz.height), kCGGradientDrawsAfterEndLocation);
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
            if (ws.activationState == UISceneActivationStateForegroundActive) return ws;
            if (!fallback) fallback = ws;
        }
    }
    return fallback;
}

- (void)syncEspCircleOverlay {
    if (!self.espCircleView) return;
    self.espCircleView.hidden = !g_esp_circle;
    self.espCircleView.circleRadius = g_esp_circle_radius;
    self.espCircleView.radarPhase = g_radar_tick_phase;
    self.espCircleView.tdEnabled = g_td_enabled;
    [self.espCircleView setNeedsDisplay];
}

- (void)showMenu {
    [self startRadarTimerIfNeeded];
    if (self.overlayWin) {
        self.overlayWin.hidden = NO;
        [self syncEspCircleOverlay];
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
    self.overlayWin.onThreeFingerTrigger = ^{ [weakSelf togglePanel]; };

    UIViewController *rootVC = [UIViewController new];
    rootVC.view.backgroundColor = UIColor.clearColor;
    rootVC.view.frame = bounds;
    self.overlayWin.rootViewController = rootVC;

    CGFloat boxSide = MIN(bounds.size.width, bounds.size.height) * 0.76;
    self.espCircleView = [[VA_EspCircleOverlayView alloc] initWithFrame:CGRectMake((bounds.size.width - boxSide) * 0.5, (bounds.size.height - boxSide) * 0.5, boxSide, boxSide)];
    [self syncEspCircleOverlay];
    [rootVC.view addSubview:self.espCircleView];

    self.floatingBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    self.floatingBtn.frame = CGRectMake(18, 110, 82, 36);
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

    CGFloat w = MIN(364, bounds.size.width - 20);
    CGFloat h = MIN(420, bounds.size.height - 56);
    self.panelView = [[UIView alloc] initWithFrame:CGRectMake((bounds.size.width - w) / 2.0, 42, w, h)];
    self.panelView.layer.cornerRadius = 18;
    self.panelView.clipsToBounds = YES;
    self.panelView.layer.borderWidth = 1.6;
    self.panelView.layer.borderColor = [UIColor colorWithRed:0.38 green:0.98 blue:1.0 alpha:0.95].CGColor;
    self.panelView.hidden = YES;

    self.bgImageView = [[UIImageView alloc] initWithFrame:self.panelView.bounds];
    self.bgImageView.contentMode = UIViewContentModeScaleAspectFill;
    self.bgImageView.image = [self generateArtWallpaperWithIndex:g_wallpaper_theme_idx];
    [self.panelView addSubview:self.bgImageView];

    UIView *scrim = [[UIView alloc] initWithFrame:self.panelView.bounds];
    scrim.backgroundColor = [UIColor colorWithWhite:0.0 alpha:0.50];
    [self.panelView addSubview:scrim];

    UILabel *titleLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, 10, w - 122, 24)];
    titleLbl.text = @"VIETANH PRO MENU v6";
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

    self.scrollBody = [[UIScrollView alloc] initWithFrame:CGRectMake(10, 40, w - 20, h - 124)];
    self.scrollBody.showsVerticalScrollIndicator = YES;
    [self.panelView addSubview:self.scrollBody];

    CGFloat rowW = self.scrollBody.bounds.size.width;
    CGFloat y = 0;

    [self addSectionHeaderAtY:y text:@"CHỨC NĂNG TỪ OFFSET / VALUE" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"Antena Tay (I64)" tag:101 state:g_antena_tay_on width:rowW]; y += 36;
    [self addActionRowAtY:y title:@"AIM180 (I32 -> -2000)" btnTitle:@"KÍCH HOẠT" tag:102 width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Đạn Thẳng (1016018816 -> 180)" tag:103 state:g_dan_thang_on width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Patch 0x1EE45FC (freefireth)" tag:104 state:g_offset_patch_on width:rowW]; y += 40;

    [self addSectionHeaderAtY:y text:@"RADAR & ĐIỀU KHIỂN GHI" width:rowW]; y += 22;
    [self addSwitchRowAtY:y title:@"ESP Vòng Tròn" tag:199 state:g_esp_circle width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"TD Tự Động Khoá" tag:196 state:g_td_enabled width:rowW]; y += 36;
    [self addSwitchRowAtY:y title:@"Cho Phép Ghi Bộ Nhớ (Test)" tag:406 state:g_mem_write_enabled width:rowW]; y += 36;
    [self addCircleSizeSliderAtY:y width:rowW]; y += 44;

    self.scrollBody.contentSize = CGSizeMake(rowW, y);

    // Hàng nút dưới cùng: ANTI-BAN | RESET ACC | ẨN MENU
    CGFloat gap = 6.0;
    CGFloat btnW = (w - 28 - gap * 2) / 3.0;

    UIButton *antiBanBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    antiBanBtn.frame = CGRectMake(14, h - 74, btnW, 32);
    antiBanBtn.backgroundColor = [UIColor colorWithRed:0.10 green:0.68 blue:0.38 alpha:0.95];
    [antiBanBtn setTitle:@"ANTI-BAN" forState:UIControlStateNormal];
    [antiBanBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    antiBanBtn.titleLabel.font = [UIFont boldSystemFontOfSize:10];
    antiBanBtn.layer.cornerRadius = 9;
    [antiBanBtn addTarget:self action:@selector(onAntiBanTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:antiBanBtn];

    UIButton *resetBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    resetBtn.frame = CGRectMake(14 + btnW + gap, h - 74, btnW, 32);
    resetBtn.backgroundColor = [UIColor colorWithRed:0.12 green:0.58 blue:0.92 alpha:0.94];
    [resetBtn setTitle:@"RESET ACC" forState:UIControlStateNormal];
    [resetBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    resetBtn.titleLabel.font = [UIFont boldSystemFontOfSize:10];
    resetBtn.layer.cornerRadius = 9;
    [resetBtn addTarget:self action:@selector(onResetGuestTapped) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:resetBtn];

    UIButton *closeBtn = [UIButton buttonWithType:UIButtonTypeSystem];
    closeBtn.frame = CGRectMake(14 + (btnW + gap) * 2, h - 74, btnW, 32);
    closeBtn.backgroundColor = [UIColor colorWithRed:0.85 green:0.18 blue:0.45 alpha:0.94];
    [closeBtn setTitle:@"ẨN MENU" forState:UIControlStateNormal];
    [closeBtn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    closeBtn.titleLabel.font = [UIFont boldSystemFontOfSize:10];
    closeBtn.layer.cornerRadius = 9;
    [closeBtn addTarget:self action:@selector(togglePanel) forControlEvents:UIControlEventTouchUpInside];
    [self.panelView addSubview:closeBtn];

    self.statusLbl = [[UILabel alloc] initWithFrame:CGRectMake(14, h - 36, w - 28, 26)];
    self.statusLbl.text = @"3 ngón: Bật/Tắt | Ghi bộ nhớ: OFF (An toàn)";
    self.statusLbl.textColor = [UIColor colorWithRed:0.75 green:0.98 blue:1.0 alpha:0.95];
    self.statusLbl.font = [UIFont systemFontOfSize:10];
    self.statusLbl.textAlignment = NSTextAlignmentCenter;
    self.statusLbl.numberOfLines = 2;
    [self.panelView addSubview:self.statusLbl];

    [rootVC.view addSubview:self.panelView];
    self.overlayWin.activePanel = self.panelView;
}

- (void)addCircleSizeSliderAtY:(CGFloat)y width:(CGFloat)w {
    UIView *box = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 38)];
    box.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.68];
    box.layer.cornerRadius = 8;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 2, 130, 16)];
    lbl.text = @"Kích thước vòng ESP:";
    lbl.textColor = UIColor.whiteColor;
    lbl.font = [UIFont systemFontOfSize:10 weight:UIFontWeightMedium];
    [box addSubview:lbl];

    self.radiusValLbl = [[UILabel alloc] initWithFrame:CGRectMake(w - 76, 2, 66, 16)];
    self.radiusValLbl.text = [NSString stringWithFormat:@"%.0f px", g_esp_circle_radius];
    self.radiusValLbl.textColor = [UIColor colorWithRed:0.35 green:0.98 blue:1.0 alpha:1.0];
    self.radiusValLbl.font = [UIFont boldSystemFontOfSize:10];
    self.radiusValLbl.textAlignment = NSTextAlignmentRight;
    [box addSubview:self.radiusValLbl];

    UISlider *sl = [[UISlider alloc] initWithFrame:CGRectMake(10, 18, w - 20, 18)];
    sl.minimumValue = 28.0;
    sl.maximumValue = 165.0;
    sl.value = (float)g_esp_circle_radius;
    sl.minimumTrackTintColor = [UIColor colorWithRed:0.35 green:0.98 blue:1.0 alpha:1.0];
    [sl addTarget:self action:@selector(circleSliderChanged:) forControlEvents:UIControlEventValueChanged];
    [box addSubview:sl];

    [self.scrollBody addSubview:box];
}

- (void)circleSliderChanged:(UISlider *)sender {
    g_esp_circle_radius = sender.value;
    self.radiusValLbl.text = [NSString stringWithFormat:@"%.0f px", g_esp_circle_radius];
    [self syncEspCircleOverlay];
}

- (void)onAntiBanTapped {
    va_trigger_antiban();
    self.statusLbl.text = @"ANTI-BAN: Đã khôi phục patch, khóa ghi & dọn cache";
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

- (void)addActionRowAtY:(CGFloat)y title:(NSString *)title btnTitle:(NSString *)btnTitle tag:(NSInteger)tag width:(CGFloat)w {
    UIView *row = [[UIView alloc] initWithFrame:CGRectMake(0, y, w, 32)];
    row.backgroundColor = [UIColor colorWithWhite:0.1 alpha:0.68];
    row.layer.cornerRadius = 8;

    UILabel *lbl = [[UILabel alloc] initWithFrame:CGRectMake(10, 0, w - 96, 32)];
    lbl.text = title;
    lbl.textColor = UIColor.whiteColor;
    lbl.font = [UIFont systemFontOfSize:11 weight:UIFontWeightMedium];
    [row addSubview:lbl];

    UIButton *btn = [UIButton buttonWithType:UIButtonTypeSystem];
    btn.frame = CGRectMake(w - 84, 5, 76, 22);
    btn.backgroundColor = [UIColor colorWithRed:0.85 green:0.22 blue:0.35 alpha:0.92];
    [btn setTitle:btnTitle forState:UIControlStateNormal];
    [btn setTitleColor:UIColor.whiteColor forState:UIControlStateNormal];
    btn.titleLabel.font = [UIFont boldSystemFontOfSize:9.5];
    btn.layer.cornerRadius = 6;
    btn.tag = tag;
    [btn addTarget:self action:@selector(actionBtnTapped:) forControlEvents:UIControlEventTouchUpInside];
    [row addSubview:btn];

    [self.scrollBody addSubview:row];
}

- (void)actionBtnTapped:(UIButton *)sender {
    if (sender.tag == 102) {
        g_aim180_on = YES;
        int n = va_apply_aim180();
        self.statusLbl.text = g_mem_write_enabled
            ? [NSString stringWithFormat:@"AIM180: Đã sửa %d giá trị (-2000)", n]
            : @"AIM180: Đã đánh dấu (Bật Ghi Bộ Nhớ để quét)";
    }
}

- (void)switchChanged:(UISwitch *)sender {
    switch (sender.tag) {
        case 101: {
            g_antena_tay_on = sender.on;
            int cnt = 0;
            va_apply_antena_tay(g_antena_tay_on, &cnt);
            self.statusLbl.text = g_mem_write_enabled
                ? [NSString stringWithFormat:@"Antena Tay %@ (%d khớp)", g_antena_tay_on ? @"ON" : @"OFF", cnt]
                : [NSString stringWithFormat:@"Antena Tay %@ (Ghi bộ nhớ đang OFF)", g_antena_tay_on ? @"ON" : @"OFF"];
            break;
        }
        case 103: {
            g_dan_thang_on = sender.on;
            int cnt = va_apply_dan_thang(g_dan_thang_on);
            self.statusLbl.text = g_mem_write_enabled
                ? [NSString stringWithFormat:@"Đạn Thẳng %@ (%d khớp)", g_dan_thang_on ? @"ON" : @"OFF", cnt]
                : [NSString stringWithFormat:@"Đạn Thẳng %@ (Ghi bộ nhớ đang OFF)", g_dan_thang_on ? @"ON" : @"OFF"];
            break;
        }
        case 104: {
            g_offset_patch_on = sender.on;
            BOOL ok = va_apply_offset_u64(VA_PATCH_OFFSET_01, kPatchMovX0Ret, g_offset_patch_on);
            self.statusLbl.text = ok
                ? [NSString stringWithFormat:@"Patch 0x1EE45FC: %@", g_offset_patch_on ? @"ON" : @"OFF"]
                : @"Patch 0x1EE45FC: Chưa ghi (Cần bật Ghi Bộ Nhớ & khớp base)";
            break;
        }
        case 199:
            g_esp_circle = sender.on;
            [self syncEspCircleOverlay];
            break;
        case 196:
            g_td_enabled = sender.on;
            [self syncEspCircleOverlay];
            break;
        case 406:
            g_mem_write_enabled = sender.on;
            self.statusLbl.text = g_mem_write_enabled
                ? @"CẢNH BÁO: Ghi Bộ Nhớ ON (Dễ văng nếu sai địa chỉ)"
                : @"Ghi Bộ Nhớ OFF (An toàn)";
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

- (void)pickWallpaper {
    g_wallpaper_theme_idx += 1;
    self.bgImageView.image = [self generateArtWallpaperWithIndex:g_wallpaper_theme_idx];
    self.statusLbl.text = [NSString stringWithFormat:@"Đã đổi nền #%ld", (long)(g_wallpaper_theme_idx % 2) + 1];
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
    if (va_is_debugger_present()) {
        g_mem_write_enabled = NO;
    }
    va_clean_temp_cache_files();
    dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(2.0 * NSEC_PER_SEC)), dispatch_get_main_queue(), ^{
        va_watch_scene_notifications();
        [[VA_MenuController shared] showMenu];
    });
}
